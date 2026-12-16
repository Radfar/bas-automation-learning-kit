from __future__ import annotations

import unittest
from pathlib import Path

from scripts.generate_equipment_model_seed import load_models, render_seed, resolve_instance_points


ROOT = Path(__file__).resolve().parents[1]


class EquipmentModelSeedGenerationTests(unittest.TestCase):
    def test_all_repository_models_generate_seed_sql(self):
        models = load_models(ROOT / "models" / "equipment")
        self.assertEqual(len(models), 7)

        sql = render_seed(models)
        self.assertEqual(sql.count("INSERT INTO public.equipment_model\n"), 7)
        self.assertIn("INSERT INTO public.point_definition", sql)
        self.assertIn("INSERT INTO public.equipment_model_variant_exclusion", sql)
        self.assertIn("INSERT INTO public.equipment_point", sql)
        self.assertIn("INSERT INTO public.equipment_model_relationship", sql)
        self.assertIn("'modulating', NULL, TRUE", sql)
        self.assertNotIn("INSERT INTO public.protocol_mapping", sql)
        self.assertIn("COMMIT;", sql)

    def test_instance_points_respect_selected_valve_variant(self):
        models = load_models(ROOT / "models" / "equipment")
        valve = next(model for _, model in models if model["model_id"] == "valve")

        modulating_names = {
            point["name"] for point in resolve_instance_points(valve, "modulating")
        }
        self.assertIn("position_setpoint", modulating_names)
        self.assertIn("position_feedback", modulating_names)
        self.assertNotIn("open_command", modulating_names)
        self.assertNotIn("close_command", modulating_names)
        self.assertNotIn("open_limit_status", modulating_names)

        two_position_names = {
            point["name"] for point in resolve_instance_points(valve, "two_position")
        }
        self.assertNotIn("position_setpoint", two_position_names)
        self.assertNotIn("position_feedback", two_position_names)
        self.assertIn("open_command", two_position_names)
        self.assertIn("close_command", two_position_names)
        self.assertIn("open_limit_status", two_position_names)

    def test_instance_without_selected_variant_gets_base_points_only(self):
        models = load_models(ROOT / "models" / "equipment")
        vav = next(model for _, model in models if model["model_id"] == "vav")

        point_names = {
            point["name"] for point in resolve_instance_points(vav, None)
        }
        self.assertIn("zone_temperature_setpoint", point_names)
        self.assertNotIn("reheat_valve_output_command", point_names)
        self.assertNotIn("reheat_valve_position_feedback", point_names)
        self.assertNotIn("discharge_air_temperature", point_names)

    def test_sql_text_escapes_single_quotes(self):
        model = {
            "model_id": "pump",
            "model_version": "1.0.0",
            "example_instance_id": "P-TEST",
            "display_name": "Test Pump",
            "domain": ["industrial_automation"],
            "description": "O'Reilly test model",
            "points": [
                {
                    "name": "running_status",
                    "category": "status",
                    "data_type": "boolean",
                    "unit": None,
                    "direction": "read",
                    "access_scope": "supervisory",
                    "command_behavior": "not_applicable",
                    "required": True,
                    "description": "Operator's status indication",
                }
            ],
            "relationships": [],
        }
        sql = render_seed([(ROOT / "models" / "equipment" / "pump.yaml", model)])
        self.assertIn("O''Reilly test model", sql)
        self.assertIn("Operator''s status indication", sql)


if __name__ == "__main__":
    unittest.main()
