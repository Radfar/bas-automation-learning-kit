"""Directional tests for the simplified AHU process model."""
import unittest

from ahu_process import AHUProcessInputs, AHUProcessModel


class AHUProcessTests(unittest.TestCase):
    def advance(self, model, inputs, seconds=20.0, step=0.1):
        for _ in range(int(seconds / step)):
            model.step(inputs, step)

    def test_fan_speed_increase_raises_duct_pressure(self):
        model = AHUProcessModel()
        low = AHUProcessInputs(
            fan_run_command=True, fan_speed_command_pct=35,
            terminal_airflow_request_m3_s=0.5,
        )
        high = AHUProcessInputs(
            fan_run_command=True, fan_speed_command_pct=75,
            terminal_airflow_request_m3_s=0.5,
        )
        self.advance(model, low)
        low_pressure = model.state.duct_static_pressure_pa
        self.advance(model, high)
        self.assertGreater(model.state.duct_static_pressure_pa, low_pressure)

    def test_opening_outdoor_damper_increases_outdoor_airflow(self):
        model = AHUProcessModel()
        low_oa = AHUProcessInputs(
            fan_run_command=True, fan_speed_command_pct=70,
            outdoor_air_damper_command_pct=20,
            return_air_damper_command_pct=80,
            terminal_airflow_request_m3_s=1.0,
        )
        high_oa = AHUProcessInputs(
            fan_run_command=True, fan_speed_command_pct=70,
            outdoor_air_damper_command_pct=80,
            return_air_damper_command_pct=80,
            terminal_airflow_request_m3_s=1.0,
        )
        self.advance(model, low_oa)
        low_flow = model.state.outdoor_airflow_m3_s
        self.advance(model, high_oa)
        self.assertGreater(model.state.outdoor_airflow_m3_s, low_flow)

    def test_cooling_valve_reduces_supply_temperature_gradually(self):
        model = AHUProcessModel()
        base = AHUProcessInputs(
            fan_run_command=True, fan_speed_command_pct=65,
            outdoor_air_damper_command_pct=20,
            return_air_damper_command_pct=80,
            cooling_valve_command_pct=0,
            terminal_airflow_request_m3_s=1.0,
        )
        self.advance(model, base, seconds=60)
        before = model.state.supply_air_temperature_c
        cooling = AHUProcessInputs(**{**base.__dict__, "cooling_valve_command_pct": 70})
        model.step(cooling, 0.1)
        first_response = model.state.supply_air_temperature_c
        self.advance(model, cooling, seconds=60)
        final_response = model.state.supply_air_temperature_c
        self.assertLess(final_response, before)
        self.assertLess(abs(first_response - before), abs(final_response - before))

    def test_filter_loading_increases_differential_pressure(self):
        model = AHUProcessModel()
        inputs = AHUProcessInputs(
            fan_run_command=True, fan_speed_command_pct=80,
            terminal_airflow_request_m3_s=1.4,
        )
        self.advance(model, inputs)
        clean_dp = model.state.filter_differential_pressure_pa
        model.config.dirty_filter_multiplier = 2.0
        model.step(inputs, 0.1)
        self.assertGreater(model.state.filter_differential_pressure_pa, clean_dp)

    def test_invalid_time_step_is_rejected(self):
        model = AHUProcessModel()
        with self.assertRaises(ValueError):
            model.step(AHUProcessInputs(), 0)


if __name__ == "__main__":
    unittest.main()
