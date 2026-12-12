"""AHU-101 local DDC sequence foundation.

This module contains supervisory-mode resolution, start permissives, fan proof,
and initial duct-pressure / supply-air-temperature loop integration. It is
educational software and is not safety-rated or suitable for live equipment.
"""
from dataclasses import dataclass
from enum import IntEnum

from pid import PIDConfig, PIDController


class OperatingMode(IntEnum):
    AUTO = 0
    UNOCCUPIED = 1
    OCCUPIED = 2
    STANDBY = 3


@dataclass
class AHUControllerConfig:
    duct_static_pressure_setpoint_pa: float = 250.0
    supply_air_temperature_setpoint_c: float = 13.0
    fan_start_speed_pct: float = 30.0
    fan_minimum_speed_pct: float = 20.0
    fan_proof_threshold_pct: float = 10.0
    fan_proof_timeout_s: float = 8.0
    fan_proof_loss_timeout_s: float = 2.0
    outdoor_air_start_position_pct: float = 20.0
    return_air_start_position_pct: float = 80.0
    # These are configurable teaching-profile shutdown commands, not assumed
    # actuator fail positions for real equipment.
    outdoor_air_shutdown_position_pct: float = 0.0
    return_air_shutdown_position_pct: float = 100.0
    cooling_valve_shutdown_position_pct: float = 0.0
    pressure_kp: float = 0.25
    pressure_ki: float = 0.015
    temperature_kp: float = 8.0
    temperature_ki: float = 0.12


@dataclass
class AHUControllerInputs:
    ahu_enable_request: bool = False
    operating_mode_request: OperatingMode = OperatingMode.AUTO
    auto_occupied: bool = False
    cooling_enable_request: bool = True
    smoke_shutdown_active: bool = False
    freeze_protection_active: bool = False
    high_static_trip: bool = False
    vfd_fault: bool = False
    fan_speed_feedback_pct: float = 0.0
    duct_static_pressure_pa: float = 0.0
    supply_air_temperature_c: float = 18.0
    duct_pressure_quality_good: bool = True
    supply_temperature_quality_good: bool = True
    reset_request: bool = False


@dataclass
class AHUControllerOutputs:
    resolved_mode: str = "OFF"
    fan_run_command: bool = False
    fan_speed_command_pct: float = 0.0
    outdoor_air_damper_command_pct: float = 0.0
    return_air_damper_command_pct: float = 100.0
    cooling_valve_command_pct: float = 0.0
    fan_proven: bool = False
    fan_fail_to_start_alarm: bool = False
    fan_fail_alarm_latched: bool = False
    alarm_reset_accepted: bool = False
    alarm_reset_rejected: bool = False
    duct_pressure_loop_active: bool = False
    supply_temperature_loop_active: bool = False
    critical_sensor_fault: bool = False
    blocking_reason: str = ""


class AHUController:
    """One AHU DDC instance. Process state is supplied as read-only inputs."""

    def __init__(self, config=None):
        self.config = config or AHUControllerConfig()
        self.pressure_pid = PIDController(PIDConfig(
            kp=self.config.pressure_kp,
            ki=self.config.pressure_ki,
            output_min=self.config.fan_minimum_speed_pct,
            output_max=100.0,
        ))
        self.temperature_pid = PIDController(PIDConfig(
            kp=self.config.temperature_kp,
            ki=self.config.temperature_ki,
            output_min=0.0,
            output_max=100.0,
            reverse_action=True,
        ))
        self.outputs = AHUControllerOutputs()
        self._fan_start_elapsed_s = 0.0
        self._fan_proof_loss_elapsed_s = 0.0
        self._fan_has_proven_this_run = False
        self._fan_fail_alarm_latched = False
        self._reset_request_previous = False

    @staticmethod
    def _resolve_mode(request, auto_occupied):
        try:
            mode = OperatingMode(request)
        except ValueError:
            raise ValueError("Unsupported AHU operating mode request")
        if mode == OperatingMode.AUTO:
            return "OCCUPIED" if auto_occupied else "UNOCCUPIED"
        if mode == OperatingMode.UNOCCUPIED:
            return "UNOCCUPIED"
        if mode == OperatingMode.OCCUPIED:
            return "OCCUPIED"
        return "STANDBY"

    def _apply_normal_stop_outputs(self):
        """Remove normal fan demand and place outputs at configured stop commands.

        The process model independently ramps the fan and actuators toward
        these commands. This method does not model actuator spring-return
        positions or real fire/freeze protective circuits.
        """
        c = self.config
        out = self.outputs
        self._fan_start_elapsed_s = 0.0
        out.fan_run_command = False
        out.fan_speed_command_pct = 0.0
        out.outdoor_air_damper_command_pct = c.outdoor_air_shutdown_position_pct
        out.return_air_damper_command_pct = c.return_air_shutdown_position_pct
        out.cooling_valve_command_pct = c.cooling_valve_shutdown_position_pct
        out.fan_proven = False
        out.fan_fail_to_start_alarm = self._fan_fail_alarm_latched
        out.fan_fail_alarm_latched = self._fan_fail_alarm_latched
        out.duct_pressure_loop_active = False
        out.supply_temperature_loop_active = False
        out.critical_sensor_fault = False
        self.pressure_pid.reset(0.0)
        self.temperature_pid.reset(0.0)

    def _trip_fan_failure(self):
        """Latch fan proof failure and remove the virtual VFD run command."""
        self._fan_fail_alarm_latched = True
        self.outputs.fan_fail_to_start_alarm = True
        self.outputs.fan_fail_alarm_latched = True
        self._apply_normal_stop_outputs()

    def _process_alarm_reset(self, inputs):
        """Accept one reset edge only after the fan has stopped and causes clear."""
        out = self.outputs
        out.alarm_reset_accepted = False
        out.alarm_reset_rejected = False
        reset_edge = inputs.reset_request and not self._reset_request_previous
        self._reset_request_previous = inputs.reset_request

        if not reset_edge:
            return

        if not self._fan_fail_alarm_latched:
            out.alarm_reset_rejected = True
            return

        blocking_fault_active = (
            inputs.smoke_shutdown_active
            or inputs.freeze_protection_active
            or inputs.high_static_trip
            or inputs.vfd_fault
        )
        fan_stopped = inputs.fan_speed_feedback_pct < self.config.fan_proof_threshold_pct
        if not blocking_fault_active and fan_stopped and not out.fan_run_command:
            self._fan_fail_alarm_latched = False
            out.fan_fail_to_start_alarm = False
            out.fan_fail_alarm_latched = False
            out.alarm_reset_accepted = True
            self._fan_start_elapsed_s = 0.0
            self._fan_proof_loss_elapsed_s = 0.0
            self._fan_has_proven_this_run = False
        else:
            out.alarm_reset_rejected = True

    def step(self, inputs: AHUControllerInputs, dt_s: float) -> AHUControllerOutputs:
        if dt_s <= 0:
            raise ValueError("dt_s must be greater than zero")

        c = self.config
        out = self.outputs
        out.resolved_mode = self._resolve_mode(
            inputs.operating_mode_request, inputs.auto_occupied
        )
        self._process_alarm_reset(inputs)

        blocking = []
        if inputs.smoke_shutdown_active:
            blocking.append("SMOKE_SHUTDOWN")
        if inputs.freeze_protection_active:
            blocking.append("FREEZESTAT")
        if inputs.high_static_trip:
            blocking.append("HIGH_STATIC")
        if inputs.vfd_fault:
            blocking.append("VFD_FAULT")

        normal_demand = inputs.ahu_enable_request and out.resolved_mode == "OCCUPIED"
        permitted = normal_demand and not blocking
        if self._fan_fail_alarm_latched:
            blocking.append("FAN_FAIL_LATCHED")
            permitted = False
        out.blocking_reason = ",".join(blocking)

        if not permitted:
            self._apply_normal_stop_outputs()
            out.fan_fail_to_start_alarm = self._fan_fail_alarm_latched
            out.fan_fail_alarm_latched = self._fan_fail_alarm_latched
            return out

        out.fan_run_command = True
        out.outdoor_air_damper_command_pct = c.outdoor_air_start_position_pct
        out.return_air_damper_command_pct = c.return_air_start_position_pct

        if inputs.fan_speed_feedback_pct >= c.fan_proof_threshold_pct:
            out.fan_proven = True
            self._fan_start_elapsed_s = 0.0
            self._fan_proof_loss_elapsed_s = 0.0
            self._fan_has_proven_this_run = True
        else:
            out.fan_proven = False
            if self._fan_has_proven_this_run:
                self._fan_proof_loss_elapsed_s += dt_s
                if self._fan_proof_loss_elapsed_s >= c.fan_proof_loss_timeout_s:
                    self._trip_fan_failure()
                    out.blocking_reason = "FAN_PROOF_LOST"
                    return out
            else:
                self._fan_start_elapsed_s += dt_s
                if self._fan_start_elapsed_s >= c.fan_proof_timeout_s:
                    self._trip_fan_failure()
                    out.blocking_reason = "FAN_FAIL_TO_START"
                    return out

        out.fan_fail_to_start_alarm = self._fan_fail_alarm_latched
        out.fan_fail_alarm_latched = self._fan_fail_alarm_latched

        if out.fan_proven and inputs.duct_pressure_quality_good:
            out.duct_pressure_loop_active = True
            out.fan_speed_command_pct = self.pressure_pid.step(
                c.duct_static_pressure_setpoint_pa,
                inputs.duct_static_pressure_pa,
                dt_s,
            )
        else:
            out.duct_pressure_loop_active = False
            out.fan_speed_command_pct = c.fan_start_speed_pct
            self.pressure_pid.reset(c.fan_start_speed_pct)

        if out.fan_proven and inputs.cooling_enable_request and inputs.supply_temperature_quality_good:
            out.supply_temperature_loop_active = True
            out.cooling_valve_command_pct = self.temperature_pid.step(
                c.supply_air_temperature_setpoint_c,
                inputs.supply_air_temperature_c,
                dt_s,
            )
        else:
            out.supply_temperature_loop_active = False
            out.cooling_valve_command_pct = 0.0
            self.temperature_pid.reset(0.0)

        out.critical_sensor_fault = (
            not inputs.duct_pressure_quality_good
            or not inputs.supply_temperature_quality_good
        )
        return out
