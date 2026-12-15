"""Integration tests for the AHU lab runtime."""
import unittest

from runtime import AHULabRuntime
from ahu_controller import OperatingMode


class RuntimeTests(unittest.TestCase):
    def test_runtime_starts_fan_and_publishes_process_points(self):
        runtime = AHULabRuntime()
        for _ in range(100):
            snapshot = runtime.step(0.1)
        self.assertGreater(snapshot["process"]["fan_speed_feedback_pct"], 0.0)
        self.assertTrue(snapshot["controller"]["fan_proven"])
        self.assertIsNotNone(runtime.io.read("AHU.supply_air_temperature"))
        self.assertEqual(runtime.io.read("AHU.supply_air_temperature").unit, "degC")

        expected_points = {
            "AHU.fan_speed_feedback": "%",
            "AHU.outdoor_air_damper_position": "%",
            "AHU.return_air_damper_position": "%",
            "AHU.cooling_valve_position": "%",
            "AHU.supply_airflow": "m3/s",
            "AHU.outdoor_airflow": "m3/s",
            "AHU.duct_static_pressure": "Pa",
            "AHU.filter_differential_pressure": "Pa",
            "AHU.mixed_air_temperature": "degC",
            "AHU.supply_air_temperature": "degC",
        }
        for point_name, expected_unit in expected_points.items():
            with self.subTest(point=point_name):
                sample = runtime.io.read(point_name)
                self.assertIsNotNone(sample)
                self.assertEqual(sample.unit, expected_unit)

    def test_runtime_normal_stop_commands_fan_off_and_process_decelerates(self):
        runtime = AHULabRuntime()
        for _ in range(100):
            runtime.step(0.1)
        running_speed = runtime.process.state.fan_speed_feedback_pct
        self.assertGreater(running_speed, 0.0)

        runtime.commands["ahu_enable_request"] = False
        snapshot = runtime.step(0.1)

        self.assertFalse(snapshot["controller"]["fan_run_command"])
        self.assertEqual(snapshot["controller"]["fan_speed_command_pct"], 0.0)
        self.assertLess(snapshot["process"]["fan_speed_feedback_pct"], running_speed)

    def test_runtime_mode_change_to_unoccupied_stops_fan(self):
        runtime = AHULabRuntime()
        for _ in range(100):
            runtime.step(0.1)
        runtime.commands["operating_mode_request"] = OperatingMode.UNOCCUPIED
        snapshot = runtime.step(0.1)
        self.assertFalse(snapshot["controller"]["fan_run_command"])
        self.assertEqual(snapshot["controller"]["fan_speed_command_pct"], 0.0)

    def test_runtime_reset_command_is_passed_to_controller(self):
        runtime = AHULabRuntime()
        for _ in range(80):
            runtime.step(0.1)
        self.assertTrue(runtime.last_snapshot["controller"]["fan_proven"])

        # A reset with no latched alarm is rejected; it must not start/stop equipment.
        runtime.commands["reset_request"] = True
        snapshot = runtime.step(0.1)
        self.assertTrue(snapshot["controller"]["alarm_reset_rejected"])
        self.assertTrue(snapshot["controller"]["fan_run_command"])

    def test_runtime_rejects_nonpositive_elapsed_time(self):
        runtime = AHULabRuntime()
        with self.assertRaises(ValueError):
            runtime.step(0.0)


if __name__ == "__main__":
    unittest.main()
