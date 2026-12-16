#!/usr/bin/env python3
"""Generate PostgreSQL seed SQL from the canonical equipment YAML templates.

The generated SQL is a reviewable staging artifact. This script never connects
to PostgreSQL and never executes SQL.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

import yaml


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_MODELS = ROOT / "models" / "equipment"
DEFAULT_OUTPUT = ROOT / "database" / "second-milestone" / "002_seed_canonical_equipment_models.sql"

EQUIPMENT_TYPES = {
    "ahu": "AHU",
    "vav": "VAV",
    "pump": "PUMP",
    "vfd": "VFD",
    "valve": "VALVE",
    "tank": "TANK",
    "energy_meter": "ENERGY_METER",
}


def sql_text(value: str) -> str:
    """Return a safely quoted PostgreSQL text literal."""
    return "'" + value.replace("'", "''") + "'"


def sql_json(value: Any) -> str:
    """Serialize a Python value as a PostgreSQL JSONB literal."""
    return sql_text(json.dumps(value, ensure_ascii=False, separators=(",", ":"))) + "::jsonb"


def sql_bool(value: bool) -> str:
    return "TRUE" if value else "FALSE"


def sql_number(value: int | float | None) -> str:
    return "NULL" if value is None else str(value)


def load_models(models_dir: Path) -> list[tuple[Path, dict[str, Any]]]:
    models = []
    for path in sorted([*models_dir.glob("*.yaml"), *models_dir.glob("*.yml")]):
        with path.open("r", encoding="utf-8") as stream:
            model = yaml.safe_load(stream)
        if not isinstance(model, dict):
            raise ValueError(f"{path.name}: YAML root must be a mapping")
        expected_id = path.stem.replace("-", "_")
        if model.get("model_id") != expected_id:
            raise ValueError(
                f"{path.name}: model_id {model.get('model_id')!r} "
                f"does not match filename-derived ID {expected_id!r}"
            )
        if model["model_id"] not in EQUIPMENT_TYPES:
            raise ValueError(f"{path.name}: no equipment_type mapping for {model['model_id']!r}")
        models.append((path, model))
    if not models:
        raise ValueError(f"No YAML equipment models found in {models_dir}")
    return models


def render_seed(models: list[tuple[Path, dict[str, Any]]]) -> str:
    lines = [
        "-- Generated from models/equipment/*.yaml by scripts/generate_equipment_model_seed.py",
        "-- Review this file before any execution. It contains model templates and example instances only.",
        "-- It does not configure protocol addresses or modify the historian.",
        "",
        "BEGIN;",
        "",
    ]

    for path, model in models:
        model_id = model["model_id"]
        version = model["model_version"]
        lines.extend([
            f"INSERT INTO public.equipment_model",
            "    (model_id, model_version, display_name, domain, description, source_path)",
            "VALUES",
            "    ("
            + ", ".join([
                sql_text(model_id),
                sql_text(version),
                sql_text(model["display_name"]),
                sql_json(model["domain"]),
                sql_text(model["description"]),
                sql_text(path.relative_to(ROOT).as_posix()),
            ])
            + ")",
            "ON CONFLICT (model_id, model_version) DO UPDATE SET",
            "    display_name = EXCLUDED.display_name,",
            "    domain = EXCLUDED.domain,",
            "    description = EXCLUDED.description,",
            "    source_path = EXCLUDED.source_path,",
            "    updated_at = NOW();",
            "",
        ])

        variant_keys = set(model.get("variant_points", {})) | set(model.get("variant_excludes", {}))
        default_variant = model.get("variant")
        if default_variant:
            variant_keys.add(default_variant)

        for variant_key in sorted(variant_keys):
            is_default = variant_key == default_variant
            lines.extend([
                "INSERT INTO public.equipment_model_variant",
                "    (model_id, model_version, variant_key, description, is_default)",
                "VALUES",
                "    ("
                + ", ".join([
                    sql_text(model_id),
                    sql_text(version),
                    sql_text(variant_key),
                    "NULL",
                    sql_bool(is_default),
                ])
                + ")",
                "ON CONFLICT (model_id, model_version, variant_key) DO UPDATE SET",
                "    description = EXCLUDED.description,",
                "    is_default = EXCLUDED.is_default;",
                "",
            ])

        all_points: list[tuple[str | None, dict[str, Any]]] = [
            (None, point) for point in model.get("points", [])
        ]
        for variant_key, points in sorted(model.get("variant_points", {}).items()):
            all_points.extend((variant_key, point) for point in points)

        for variant_key, point in all_points:
            value_range = point.get("range", [None, None])
            if len(value_range) != 2:
                raise ValueError(f"{model_id}.{point.get('name')}: range must contain two values")
            enum_values = point.get("values")
            lines.extend([
                "INSERT INTO public.point_definition",
                "    (model_id, model_version, point_name, category, semantic_data_type, unit,",
                "     direction, access_scope, command_behavior, is_required, range_min, range_max,",
                "     enum_values, variant_key, description)",
                "VALUES",
                "    ("
                + ", ".join([
                    sql_text(model_id),
                    sql_text(version),
                    sql_text(point["name"]),
                    sql_text(point["category"]),
                    sql_text(point["data_type"]),
                    "NULL" if point.get("unit") is None else sql_text(point["unit"]),
                    sql_text(point["direction"]),
                    sql_text(point["access_scope"]),
                    sql_text(point["command_behavior"]),
                    sql_bool(point["required"]),
                    sql_number(value_range[0]),
                    sql_number(value_range[1]),
                    "NULL" if enum_values is None else sql_json(enum_values),
                    "NULL" if variant_key is None else sql_text(variant_key),
                    sql_text(point["description"]),
                ])
                + ")",
                "ON CONFLICT (model_id, model_version, point_name) DO UPDATE SET",
                "    category = EXCLUDED.category,",
                "    semantic_data_type = EXCLUDED.semantic_data_type,",
                "    unit = EXCLUDED.unit,",
                "    direction = EXCLUDED.direction,",
                "    access_scope = EXCLUDED.access_scope,",
                "    command_behavior = EXCLUDED.command_behavior,",
                "    is_required = EXCLUDED.is_required,",
                "    range_min = EXCLUDED.range_min,",
                "    range_max = EXCLUDED.range_max,",
                "    enum_values = EXCLUDED.enum_values,",
                "    variant_key = EXCLUDED.variant_key,",
                "    description = EXCLUDED.description,",
                "    updated_at = NOW();",
                "",
            ])

        for variant_key, excluded_names in sorted(model.get("variant_excludes", {}).items()):
            for point_name in excluded_names:
                lines.extend([
                    "INSERT INTO public.equipment_model_variant_exclusion",
                    "    (model_id, model_version, variant_key, point_name)",
                    "VALUES",
                    "    ("
                    + ", ".join([
                        sql_text(model_id),
                        sql_text(version),
                        sql_text(variant_key),
                        sql_text(point_name),
                    ])
                    + ")",
                    "ON CONFLICT DO NOTHING;",
                    "",
                ])

        example_id = model["example_instance_id"]
        selected_variant = default_variant
        lines.extend([
            "INSERT INTO public.equipment",
            "    (equipment_id, equipment_type, model_id, model_version, selected_variant, display_name, description)",
            "VALUES",
            "    ("
            + ", ".join([
                sql_text(example_id),
                sql_text(EQUIPMENT_TYPES[model_id]),
                sql_text(model_id),
                sql_text(version),
                "NULL" if selected_variant is None else sql_text(selected_variant),
                sql_text(model["display_name"]),
                sql_text(model["description"]),
            ])
            + ")",
            "ON CONFLICT (equipment_id) DO UPDATE SET",
            "    equipment_type = EXCLUDED.equipment_type,",
            "    model_id = EXCLUDED.model_id,",
            "    model_version = EXCLUDED.model_version,",
            "    selected_variant = EXCLUDED.selected_variant,",
            "    display_name = EXCLUDED.display_name,",
            "    description = EXCLUDED.description,",
            "    updated_at = NOW();",
            "",
        ])

        for _, point in all_points:
            lines.extend([
                "INSERT INTO public.equipment_point (equipment_id, model_id, model_version, point_id)",
                "SELECT "
                + ", ".join([
                    sql_text(example_id),
                    sql_text(model_id),
                    sql_text(version),
                    "pd.point_id",
                ]),
                "FROM public.point_definition AS pd",
                "WHERE pd.model_id = "
                + sql_text(model_id)
                + " AND pd.model_version = "
                + sql_text(version)
                + " AND pd.point_name = "
                + sql_text(point["name"]),
                "ON CONFLICT (equipment_id, point_id) DO NOTHING;",
                "",
            ])

        for relationship in model.get("relationships", []):
            lines.extend([
                "INSERT INTO public.equipment_model_relationship",
                "    (model_id, model_version, relationship_type, target_reference, is_required)",
                "VALUES",
                "    ("
                + ", ".join([
                    sql_text(model_id),
                    sql_text(version),
                    sql_text(relationship["type"]),
                    sql_text(relationship["target"]),
                    sql_bool(relationship["required"]),
                ])
                + ")",
                "ON CONFLICT (model_id, model_version, relationship_type, target_reference)",
                "DO UPDATE SET is_required = EXCLUDED.is_required;",
                "",
            ])

    lines.extend(["COMMIT;", ""])
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate reviewable PostgreSQL seed SQL from canonical equipment YAML."
    )
    parser.add_argument("--models-dir", type=Path, default=DEFAULT_MODELS)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    args = parser.parse_args()

    try:
        models = load_models(args.models_dir)
        sql = render_seed(models)
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(sql, encoding="utf-8", newline="\n")
    except Exception as exc:
        parser.exit(2, f"ERROR: {exc}\n")

    print(f"Generated {args.output} from {len(models)} equipment model(s).")
    print("This command only writes a SQL file; it does not connect to or modify PostgreSQL.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
