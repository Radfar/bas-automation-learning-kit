from __future__ import annotations

import copy
import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from validate_equipment_models import load_yaml_file, validate_document  # noqa: E402


SCHEMA = json.loads((ROOT / "schemas" / "equipment-model.schema.json").read_text(encoding="utf-8"))


class EquipmentModelValidationTests(unittest.TestCase):
    def test_all_repository_equipment_models_pass(self):
        model_files = sorted((ROOT / "models" / "equipment").glob("*.yaml"))
        self.assertEqual(len(model_files), 7, "Expected the seven initial equipment templates")

        for path in model_files:
            with self.subTest(model=path.name):
                document = load_yaml_file(path)
                self.assertEqual(document["model_id"], path.stem.replace("-", "_"))
                self.assertEqual(validate_document(document, SCHEMA, path.name), [])

    def test_command_requires_maintained_or_momentary_behavior(self):
        document = load_yaml_file(ROOT / "models" / "equipment" / "pump.yaml")
        document = copy.deepcopy(document)
        document["points"][0]["command_behavior"] = "not_applicable"

        errors = validate_document(document, SCHEMA, "pump.yaml")
        self.assertTrue(any("command points must be maintained or momentary" in error for error in errors))

    def test_local_input_must_be_read_only_to_supervisory_client(self):
        document = load_yaml_file(ROOT / "models" / "equipment" / "vav.yaml")
        document = copy.deepcopy(document)
        document["points"][1]["direction"] = "read_write"

        errors = validate_document(document, SCHEMA, "vav.yaml")
        self.assertTrue(any("local_input points must be read-only" in error for error in errors))

    def test_variant_exclusion_must_reference_a_base_point(self):
        document = load_yaml_file(ROOT / "models" / "equipment" / "valve.yaml")
        document = copy.deepcopy(document)
        document["variant_excludes"]["two_position"].append("missing_point")

        errors = validate_document(document, SCHEMA, "valve.yaml")
        self.assertTrue(any("is not defined in the base points" in error for error in errors))

    def test_variant_point_names_must_be_unique_across_variants(self):
        document = load_yaml_file(ROOT / "models" / "equipment" / "vav.yaml")
        document = copy.deepcopy(document)
        duplicate = copy.deepcopy(document["variant_points"]["hot_water_reheat"][0])
        duplicate["name"] = "reheat_valve_output_command"
        document["variant_points"]["electric_reheat"] = [duplicate]

        errors = validate_document(document, SCHEMA, "vav.yaml")
        self.assertTrue(any("point names must be unique across a model version" in error for error in errors))

    def test_default_variant_must_be_declared(self):
        document = load_yaml_file(ROOT / "models" / "equipment" / "valve.yaml")
        document = copy.deepcopy(document)
        document["variant"] = "unknown_variant"

        errors = validate_document(document, SCHEMA, "valve.yaml")
        self.assertTrue(any("has no variant point/exclusion definition" in error for error in errors))

    def test_duplicate_yaml_mapping_keys_are_rejected(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            path = Path(temp_dir) / "duplicate.yaml"
            path.write_text("model_id: pump\nmodel_id: vfd\n", encoding="utf-8")
            with self.assertRaises(Exception):
                load_yaml_file(path)


if __name__ == "__main__":
    unittest.main()
