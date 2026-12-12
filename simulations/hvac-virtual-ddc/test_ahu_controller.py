"""Tests for the initial AHU DDC sequence foundation and normal stop."""
import unittest

from ahu_controller import (
    AHUController,
    AHUControllerConfig,
    AHUControllerInputs,
    OperatingMode,
)


class AHUControllerTests(unittest.TestCase):
    def occupied_inputs(self, **overrides):
        values = {
            "ahu_enable_request": True,
            "operating_mode_request": OperatingMode.OCCUPIED,
            "fan_speed_feedback_pct": 0.0,
            "duct_static_pressure_pa": 100.0,
            "supply_air_temperature_c": 20.0,
        }
        values.update(overrides)
        return AHUControllerInputs(**values)

    def test_master_enable_off_inhibits_fan(self):
        controller = AHUController()
        output = controller.step(
            AHUControllerInputs(operating_mode_request=OperatingMode.OCCUPIED), 1.0
        )
        self.assertFalse(output.fan_run_command)

    def test_occupied_enable_requests_fan_start(self):
        controller = AHUController()
        output = controller.step(self.occupied_inputs(), 1.0)
        self.assertTrue(output.fan_run_command)
        self.assertEqual(output.fan_speed_command_pct, controller.config.fan_start_speed_pct)
        self.assertFalse(output.fan_proven)

    def test_smoke_shutdown_blocks_fan(self):
        controller = AHUController()
        output = controller.step(self.occupied_inputs(smoke_shutdown_active=True), 1.0)
        self.assertFalse(output.fan_run_command)
        self.assertEqual(output.blocking_reason, "SMOKE_SHUTDOWN")

    def test_fan_proof_enables_pressure_and_temperature_loops(self):
        controller = AHUController()
        output = controller.step(self.occupied_inputs(fan_speed_feedback_pct=25.0), 1.0)
        self.assertTrue(output.fan_proven)
        self.assertTrue(output.duct_pressure_loop_active)
        self.assertTrue(output.supply_temperature_loop_active)
        self.assertGreater(output.cooling_valve_command_pct, 0.0)

    def test_pressure_below_setpoint_increases_speed_reference(self):
        low_controller = AHUController()
        high_controller = AHUController()
        low = low_controller.step(
            self.occupied_inputs(fan_speed_feedback_pct=30.0, duct_static_pressure_pa=100.0), 1.0
        )
        high = high_controller.step(
            self.occupied_inputs(fan_speed_feedback_pct=30.0, duct_static_pressure_pa=400.0), 1.0
        )
        self.assertGreater(low.fan_speed_command_pct, high.fan_speed_command_pct)

    def test_bad_duct_sensor_disables_pressure_loop(self):
        controller = AHUController()
        output = controller.step(
            self.occupied_inputs(fan_speed_feedback_pct=30.0, duct_pressure_quality_good=False), 1.0
        )
        self.assertFalse(output.duct_pressure_loop_active)
        self.assertTrue(output.critical_sensor_fault)

    def test_fan_fail_to_start_alarm_after_timeout(self):
        controller = AHUController()
        for _ in range(9):
            output = controller.step(self.occupied_inputs(), 1.0)
        self.assertTrue(output.fan_fail_to_start_alarm)

    def test_normal_stop_resets_run_loops_and_commands_shutdown_positions(self):
        config = AHUControllerConfig(
            outdoor_air_shutdown_position_pct=5.0,
            return_air_shutdown_position_pct=95.0,
            cooling_valve_shutdown_position_pct=2.0,
        )
        controller = AHUController(config)
        controller.step(self.occupied_inputs(fan_speed_feedback_pct=30.0), 1.0)

        output = controller.step(
            self.occupied_inputs(ahu_enable_request=False, fan_speed_feedback_pct=30.0),
            0.1,
        )

        self.assertFalse(output.fan_run_command)
        self.assertEqual(output.fan_speed_command_pct, 0.0)
        self.assertEqual(output.outdoor_air_damper_command_pct, 5.0)
        self.assertEqual(output.return_air_damper_command_pct, 95.0)
        self.assertEqual(output.cooling_valve_command_pct, 2.0)
        self.assertFalse(output.fan_proven)
        self.assertFalse(output.duct_pressure_loop_active)
        self.assertFalse(output.supply_temperature_loop_active)

    def test_unoccupied_mode_executes_normal_stop(self):
        controller = AHUController()
        controller.step(self.occupied_inputs(fan_speed_feedback_pct=30.0), 1.0)

        output = controller.step(
            self.occupied_inputs(
                operating_mode_request=OperatingMode.UNOCCUPIED,
                fan_speed_feedback_pct=30.0,
            ),
            0.1,
        )

        self.assertFalse(output.fan_run_command)
        self.assertEqual(output.fan_speed_command_pct, 0.0)
        self.assertEqual(output.outdoor_air_damper_command_pct,
                         controller.config.outdoor_air_shutdown_position_pct)
        self.assertFalse(output.duct_pressure_loop_active)

    def test_protective_inhibit_uses_configured_shutdown_commands(self):
        controller = AHUController()
        output = controller.step(
            self.occupied_inputs(high_static_trip=True), 0.1
        )
        self.assertFalse(output.fan_run_command)
        self.assertEqual(output.outdoor_air_damper_command_pct,
                         controller.config.outdoor_air_shutdown_position_pct)
        self.assertEqual(output.cooling_valve_command_pct,
                         controller.config.cooling_valve_shutdown_position_pct)


if __name__ == "__main__":
    unittest.main()
