"""Integration tests for the AHU lab runtime."""
import unittest

from runtime import AHULabRuntime


class RuntimeTests(unittest.TestCase):
    def test_runtime_starts_fan_and_publishes_process_points(self):
        runtime = AHULabRuntime()
        for _ in range(100):
            snapshot = runtime.step(0.1)
        self.assertGreater(snapshot["process"]["fan_speed_feedback_pct"], 0.0)
        self.assertTrue(snapshot["controller"]["fan_proven"])
        self.assertIsNotNone(runtime.io.read("AHU.supply_air_temperature"))
        self.assertEqual(runtime.io.read("AHU.supply_air_temperature").unit, "degC")

    def test_runtime_rejects_nonpositive_elapsed_time(self):
        runtime = AHULabRuntime()
        with self.assertRaises(ValueError):
            runtime.step(0.0)


if __name__ == "__main__":
    unittest.main()
