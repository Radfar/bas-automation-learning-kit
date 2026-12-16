from __future__ import annotations

import unittest
from pathlib import Path

from scripts.generate_equipment_model_seed import load_models, render_seed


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
