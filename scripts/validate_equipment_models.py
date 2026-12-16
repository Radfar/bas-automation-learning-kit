#!/usr/bin/env python3
"""Validate canonical equipment YAML files against the project JSON Schema."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Any

try:
    import yaml
    from jsonschema import Draft202012Validator
except ImportError as exc:  # pragma: no cover - exercised by CLI users
    raise SystemExit(
        "Missing development dependencies. Install them with: "
        "python -m pip install -r requirements-dev.txt"
    ) from exc


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SCHEMA = ROOT / "schemas" / "equipment-model.schema.json"
DEFAULT_MODELS = ROOT / "models" / "equipment"


class UniqueKeySafeLoader(yaml.SafeLoader):
    """Safe YAML loader that rejects duplicate mapping keys."""


def _construct_unique_mapping(loader: UniqueKeySafeLoader, node: yaml.MappingNode, deep: bool = False):
    mapping = {}
    for key_node, value_node in node.value:
        key = loader.construct_object(key_node, deep=deep)
        try:
            duplicate = key in mapping
        except TypeError as exc:
            raise yaml.constructor.ConstructorError(
                "while constructing a mapping", node.start_mark,
                "found an unhashable mapping key", key_node.start_mark
            ) from exc
        if duplicate:
            raise yaml.constructor.ConstructorError(
                "while constructing a mapping", node.start_mark,
                f"duplicate key {key!r}", key_node.start_mark
            )
        mapping[key] = loader.construct_object(value_node, deep=deep)
    return mapping


UniqueKeySafeLoader.add_constructor(
    yaml.resolver.BaseResolver.DEFAULT_MAPPING_TAG, _construct_unique_mapping
)


def load_yaml_file(path: Path) -> Any:
    with path.open("r", encoding="utf-8") as stream:
        return yaml.load(stream, Loader=UniqueKeySafeLoader)


def _pointer(parts: Any) -> str:
    if not parts:
        return "/"
    return "/" + "/".join(str(part).replace("~", "~0").replace("/", "~1") for part in parts)


def validate_document(document: Any, schema: dict, source: str = "<memory>") -> list[str]:
    """Return schema and engineering-semantic errors for one parsed model."""
    validator = Draft202012Validator(schema)
    errors = [
        f"{source}{_pointer(error.absolute_path)}: {error.message}"
        for error in sorted(validator.iter_errors(document), key=lambda item: list(map(str, item.absolute_path)))
    ]
    if not isinstance(document, dict):
        return errors

    base_points = document.get("points", [])
    base_by_name: dict[str, dict] = {}
    for index, point in enumerate(base_points if isinstance(base_points, list) else []):
        if not isinstance(point, dict):
            continue
        name = point.get("name")
        if not isinstance(name, str):
            continue
        if name in base_by_name:
            errors.append(f"{source}/points/{index}/name: duplicate base point name {name!r}")
        else:
            base_by_name[name] = point
        errors.extend(_validate_point_semantics(point, f"{source}/points/{index}"))

    variant_points = document.get("variant_points", {})
    variant_point_owner: dict[str, str] = {}
    if isinstance(variant_points, dict):
        for variant, points in variant_points.items():
            seen: set[str] = set()
            if not isinstance(points, list):
                continue
            for index, point in enumerate(points):
                if not isinstance(point, dict):
                    continue
                name = point.get("name")
                location = f"{source}/variant_points/{variant}/{index}"
                if isinstance(name, str):
                    if name in seen:
                        errors.append(f"{location}/name: duplicate point name {name!r} in variant {variant!r}")
                    if name in base_by_name:
                        errors.append(f"{location}/name: variant point {name!r} duplicates a base point")
                    previous_variant = variant_point_owner.get(name)
                    if previous_variant is not None and previous_variant != variant:
                        errors.append(
                            f"{location}/name: variant point {name!r} is also defined in variant "
                            f"{previous_variant!r}; point names must be unique across a model version"
                        )
                    else:
                        variant_point_owner[name] = variant
                    seen.add(name)
                errors.extend(_validate_point_semantics(point, location))

    declared_variants = set(variant_points) if isinstance(variant_points, dict) else set()
    variant_excludes = document.get("variant_excludes", {})
    if isinstance(variant_excludes, dict):
        declared_variants.update(variant_excludes)
    default_variant = document.get("variant")
    if default_variant is not None and default_variant not in declared_variants:
        errors.append(
            f"{source}/variant: default variant {default_variant!r} has no variant point/exclusion definition"
        )
    if isinstance(variant_excludes, dict):
        for variant, excluded_names in variant_excludes.items():
            if isinstance(variant_points, dict) and variant not in variant_points:
                errors.append(
                    f"{source}/variant_excludes/{variant}: exclusion list has no matching variant_points entry"
                )
            if isinstance(excluded_names, list):
                for index, name in enumerate(excluded_names):
                    if name not in base_by_name:
                        errors.append(
                            f"{source}/variant_excludes/{variant}/{index}: "
                            f"{name!r} is not defined in the base points"
                        )

    return errors


def _validate_point_semantics(point: dict, location: str) -> list[str]:
    errors: list[str] = []
    category = point.get("category")
    data_type = point.get("data_type")
    behavior = point.get("command_behavior")
    scope = point.get("access_scope")
    direction = point.get("direction")
    numeric_types = {"real", "integer"}

    if category == "command" and behavior not in {"maintained", "momentary"}:
        errors.append(f"{location}/command_behavior: command points must be maintained or momentary")
    elif category != "command":
        allowed = {"not_applicable"}
        if category == "controller_output" and data_type == "boolean":
            allowed.add("maintained")
        if behavior not in allowed:
            errors.append(
                f"{location}/command_behavior: non-command points must be not_applicable "
                "except Boolean controller outputs, which may be maintained"
            )

    if scope in {"controller_internal", "local_input"} and direction != "read":
        errors.append(
            f"{location}/direction: {scope} points must be read-only from the supervisory client's perspective"
        )

    value_range = point.get("range")
    if isinstance(value_range, list) and len(value_range) == 2:
        low, high = value_range
        numeric_low = isinstance(low, (int, float)) and not isinstance(low, bool)
        numeric_high = isinstance(high, (int, float)) and not isinstance(high, bool)
        if numeric_low and numeric_high and low > high:
            errors.append(f"{location}/range: minimum cannot exceed maximum")
        if data_type not in numeric_types:
            errors.append(f"{location}/range: range is only valid for real or integer points")

    if "values" in point and data_type != "enum":
        errors.append(f"{location}/values: allowed values are only valid for enum points")

    return errors


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Validate equipment YAML templates against the canonical model schema."
    )
    parser.add_argument("--schema", type=Path, default=DEFAULT_SCHEMA, help="JSON Schema file")
    parser.add_argument("--models-dir", type=Path, default=DEFAULT_MODELS, help="Directory containing equipment YAML files")
    args = parser.parse_args()

    import json

    try:
        schema = json.loads(args.schema.read_text(encoding="utf-8"))
        Draft202012Validator.check_schema(schema)
    except Exception as exc:
        print(f"ERROR: cannot load or validate schema {args.schema}: {exc}", file=sys.stderr)
        return 2

    paths = sorted([*args.models_dir.glob("*.yaml"), *args.models_dir.glob("*.yml")])
    if not paths:
        print(f"ERROR: no YAML equipment models found in {args.models_dir}", file=sys.stderr)
        return 2

    failed = False
    for path in paths:
        try:
            document = load_yaml_file(path)
            errors = validate_document(document, schema, str(path.relative_to(ROOT)))
            if isinstance(document, dict):
                expected_id = path.stem.replace("-", "_")
                actual_id = document.get("model_id")
                if actual_id != expected_id:
                    errors.append(
                        f"{path.relative_to(ROOT)}: model_id {actual_id!r} does not match "
                        f"filename-derived ID {expected_id!r}"
                    )
        except Exception as exc:
            errors = [f"{path.relative_to(ROOT)}: cannot parse YAML: {exc}"]

        if errors:
            failed = True
            print(f"FAIL {path.name}")
            for error in errors:
                print(f"  - {error}")
        else:
            base_count = len(document.get("points", []))
            variant_count = sum(len(items) for items in document.get("variant_points", {}).values())
            print(f"PASS {path.name}: {base_count} base points, {variant_count} variant points")

    if failed:
        print("Equipment model validation failed.")
        return 1
    print(f"All {len(paths)} equipment model file(s) passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
