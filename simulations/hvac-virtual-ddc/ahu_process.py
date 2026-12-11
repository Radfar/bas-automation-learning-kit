"""Simplified AHU air-side process model for the laptop learning lab.

This module models process response only. It does not execute DDC sequences,
PID decisions, protocol mapping, alarms or supervisory command validation.
All internal engineering values use SI units.
"""
from dataclasses import dataclass


@dataclass
class AHUProcessConfig:
    nominal_supply_airflow_m3_s: float = 2.0
    nominal_fan_pressure_pa: float = 700.0
    system_resistance_pa: float = 430.0
    clean_filter_k_pa_per_m6_s2: float = 18.0
    dirty_filter_multiplier: float = 1.0
    max_cooling_delta_c: float = 12.0
    fan_ramp_pct_s: float = 20.0
    actuator_ramp_pct_s: float = 25.0
    airflow_time_constant_s: float = 2.0
    pressure_time_constant_s: float = 2.5
    coil_time_constant_s: float = 45.0
    max_integration_step_s: float = 0.25
    outdoor_air_temperature_c: float = 5.0
    return_air_temperature_c: float = 22.0
    initial_supply_air_temperature_c: float = 18.0

    def validate(self):
        positive = (
            self.nominal_supply_airflow_m3_s,
            self.nominal_fan_pressure_pa,
            self.airflow_time_constant_s,
            self.pressure_time_constant_s,
            self.coil_time_constant_s,
            self.max_integration_step_s,
            self.fan_ramp_pct_s,
            self.actuator_ramp_pct_s,
        )
        if any(value <= 0 for value in positive):
            raise ValueError("Process capacities, rates and time constants must be positive")
        if self.dirty_filter_multiplier < 1.0:
            raise ValueError("dirty_filter_multiplier must be at least 1.0")


@dataclass
class AHUProcessInputs:
    fan_run_command: bool = False
    fan_speed_command_pct: float = 0.0
    outdoor_air_damper_command_pct: float = 0.0
    return_air_damper_command_pct: float = 100.0
    cooling_valve_command_pct: float = 0.0
    terminal_airflow_request_m3_s: float = 1.2


@dataclass
class AHUProcessState:
    fan_speed_feedback_pct: float = 0.0
    outdoor_air_damper_position_pct: float = 0.0
    return_air_damper_position_pct: float = 100.0
    cooling_valve_position_pct: float = 0.0
    supply_airflow_m3_s: float = 0.0
    outdoor_airflow_m3_s: float = 0.0
    duct_static_pressure_pa: float = 0.0
    filter_differential_pressure_pa: float = 0.0
    mixed_air_temperature_c: float = 22.0
    supply_air_temperature_c: float = 18.0


def _clamp_pct(value: float) -> float:
    return max(0.0, min(100.0, float(value)))


def _approach(current: float, target: float, dt_s: float, tau_s: float) -> float:
    return current + (target - current) * min(1.0, dt_s / tau_s)


def _ramp(current: float, target: float, rate_pct_s: float, dt_s: float) -> float:
    delta = target - current
    maximum = rate_pct_s * dt_s
    if abs(delta) <= maximum:
        return target
    return current + (maximum if delta > 0 else -maximum)


class AHUProcessModel:
    """Deterministic, configurable teaching model of an AHU air path."""

    def __init__(self, config=None):
        self.config = config or AHUProcessConfig()
        self.config.validate()
        self.state = AHUProcessState(
            mixed_air_temperature_c=self.config.return_air_temperature_c,
            supply_air_temperature_c=self.config.initial_supply_air_temperature_c,
        )

    def step(self, inputs: AHUProcessInputs, dt_s: float) -> AHUProcessState:
        if dt_s <= 0:
            raise ValueError("dt_s must be greater than zero")
        dt = min(float(dt_s), self.config.max_integration_step_s)
        c = self.config
        s = self.state

        fan_target = _clamp_pct(inputs.fan_speed_command_pct) if inputs.fan_run_command else 0.0
        s.fan_speed_feedback_pct = _ramp(
            s.fan_speed_feedback_pct, fan_target, c.fan_ramp_pct_s, dt
        )
        s.outdoor_air_damper_position_pct = _ramp(
            s.outdoor_air_damper_position_pct,
            _clamp_pct(inputs.outdoor_air_damper_command_pct),
            c.actuator_ramp_pct_s, dt
        )
        s.return_air_damper_position_pct = _ramp(
            s.return_air_damper_position_pct,
            _clamp_pct(inputs.return_air_damper_command_pct),
            c.actuator_ramp_pct_s, dt
        )
        s.cooling_valve_position_pct = _ramp(
            s.cooling_valve_position_pct,
            _clamp_pct(inputs.cooling_valve_command_pct),
            c.actuator_ramp_pct_s, dt
        )

        speed_fraction = s.fan_speed_feedback_pct / 100.0
        requested_flow = max(0.0, float(inputs.terminal_airflow_request_m3_s))
        flow_capacity = c.nominal_supply_airflow_m3_s * speed_fraction
        airflow_target = min(requested_flow, flow_capacity)
        s.supply_airflow_m3_s = _approach(
            s.supply_airflow_m3_s, airflow_target, dt, c.airflow_time_constant_s
        )

        flow_fraction = s.supply_airflow_m3_s / c.nominal_supply_airflow_m3_s
        pressure_target = max(
            0.0,
            c.nominal_fan_pressure_pa * speed_fraction ** 2
            - c.system_resistance_pa * flow_fraction ** 2,
        )
        s.duct_static_pressure_pa = _approach(
            s.duct_static_pressure_pa, pressure_target, dt, c.pressure_time_constant_s
        )

        # A normalized conductance is used only to demonstrate mixing behavior.
        oa_conductance = (s.outdoor_air_damper_position_pct / 100.0) ** 1.5
        ra_conductance = (s.return_air_damper_position_pct / 100.0) ** 1.5
        total_conductance = oa_conductance + ra_conductance
        oa_fraction = oa_conductance / total_conductance if total_conductance > 0 else 0.0
        s.outdoor_airflow_m3_s = s.supply_airflow_m3_s * oa_fraction
        ra_flow = max(0.0, s.supply_airflow_m3_s - s.outdoor_airflow_m3_s)

        if s.supply_airflow_m3_s > 1e-9:
            s.mixed_air_temperature_c = (
                s.outdoor_airflow_m3_s * c.outdoor_air_temperature_c
                + ra_flow * c.return_air_temperature_c
            ) / s.supply_airflow_m3_s

        s.filter_differential_pressure_pa = (
            c.clean_filter_k_pa_per_m6_s2
            * c.dirty_filter_multiplier
            * s.supply_airflow_m3_s ** 2
        )

        cooling_fraction = s.cooling_valve_position_pct / 100.0
        coil_target_c = s.mixed_air_temperature_c - c.max_cooling_delta_c * cooling_fraction
        s.supply_air_temperature_c = _approach(
            s.supply_air_temperature_c, coil_target_c, dt, c.coil_time_constant_s
        )
        return s
