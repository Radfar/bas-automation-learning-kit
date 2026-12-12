"""Read-only JSON telemetry stream for the first browser SCADA slice.

This is a temporary local integration adapter. The intended protocol path is
Python DDC -> Modbus TCP -> Node.js SCADA backend. This adapter lets students
see real process/DDC values in the browser before the Modbus server is built.
"""
import argparse
import json
import time
from datetime import datetime, timezone

from runtime import AHULabRuntime


def build_snapshot(runtime):
    snapshot = runtime.last_snapshot
    controller = snapshot["controller"]
    process = snapshot["process"]

    points = {
        "fan_run_command": {
            "value": controller["fan_run_command"], "unit": "bool"
        },
        "fan_speed_command": {
            "value": controller["fan_speed_command_pct"], "unit": "%"
        },
        "fan_speed_feedback": {
            "value": process["fan_speed_feedback_pct"], "unit": "%"
        },
        "fan_proven": {
            "value": controller["fan_proven"], "unit": "bool"
        },
        "duct_static_pressure": {
            "value": process["duct_static_pressure_pa"], "unit": "Pa"
        },
        "supply_air_temperature": {
            "value": process["supply_air_temperature_c"], "unit": "degC"
        },
        "cooling_valve_command": {
            "value": controller["cooling_valve_command_pct"], "unit": "%"
        },
        "cooling_valve_position": {
            "value": process["cooling_valve_position_pct"], "unit": "%"
        },
        "outdoor_air_damper_command": {
            "value": controller["outdoor_air_damper_command_pct"], "unit": "%"
        },
        "outdoor_air_damper_position": {
            "value": process["outdoor_air_damper_position_pct"], "unit": "%"
        },
        "return_air_damper_command": {
            "value": controller["return_air_damper_command_pct"], "unit": "%"
        },
        "return_air_damper_position": {
            "value": process["return_air_damper_position_pct"], "unit": "%"
        },
        "supply_airflow": {
            "value": process["supply_airflow_m3_s"], "unit": "m3/s"
        },
        "outdoor_airflow": {
            "value": process["outdoor_airflow_m3_s"], "unit": "m3/s"
        },
        "filter_differential_pressure": {
            "value": process["filter_differential_pressure_pa"], "unit": "Pa"
        },
        "mixed_air_temperature": {
            "value": process["mixed_air_temperature_c"], "unit": "degC"
        },
    }
    return {
        "equipment_id": "AHU-101",
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "quality": "GOOD",
        "mode": controller["resolved_mode"],
        "blocking_reason": controller["blocking_reason"],
        "alarms": {
            "fan_fail_to_start": controller["fan_fail_to_start_alarm"],
            "fan_fail_latched": controller["fan_fail_alarm_latched"],
            "critical_sensor_fault": controller["critical_sensor_fault"],
        },
        "loops": {
            "duct_pressure": controller["duct_pressure_loop_active"],
            "supply_air_temperature": controller["supply_temperature_loop_active"],
        },
        "reset": {
            "accepted": controller["alarm_reset_accepted"],
            "rejected": controller["alarm_reset_rejected"],
        },
        "points": points,
        "limitations": {
            "fan_proof": "Derived from fan speed feedback threshold; not independent airflow proof.",
            "data_path": "Temporary local JSON stream; Modbus TCP adapter is planned next.",
        },
    }


def main():
    parser = argparse.ArgumentParser(description="Stream AHU-101 telemetry as JSON lines")
    parser.add_argument("--cycle", type=float, default=0.1)
    parser.add_argument("--publish-interval", type=float, default=1.0)
    args = parser.parse_args()
    if args.cycle <= 0 or args.publish_interval <= 0:
        parser.error("cycle and publish interval must be positive")

    runtime = AHULabRuntime()
    next_publish = time.monotonic()
    try:
        while True:
            cycle_start = time.monotonic()
            runtime.step(args.cycle)
            now = time.monotonic()
            if now >= next_publish:
                print(json.dumps(build_snapshot(runtime), separators=(",", ":")), flush=True)
                next_publish = now + args.publish_interval
            remaining = args.cycle - (time.monotonic() - cycle_start)
            if remaining > 0:
                time.sleep(remaining)
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
