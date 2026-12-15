"""Deterministic cyclic runtime for the virtual AHU process/DDC lab."""
from dataclasses import asdict
import argparse
import time

from ahu_controller import AHUController, AHUControllerInputs, OperatingMode
from ahu_process import AHUProcessInputs, AHUProcessModel
from virtual_io import VirtualIO, Quality


class AHULabRuntime:
    def __init__(self, process=None, controller=None, virtual_io=None):
        self.process = process or AHUProcessModel()
        self.controller = controller or AHUController()
        self.io = virtual_io or VirtualIO()
        self.commands = {
            "ahu_enable_request": True,
            "operating_mode_request": OperatingMode.OCCUPIED,
            "cooling_enable_request": True,
            "reset_request": False,
        }
        self.terminal_airflow_request_m3_s = 1.2
        self.last_snapshot = {}

    def step(self, elapsed_s):
        if elapsed_s <= 0:
            raise ValueError("elapsed_s must be greater than zero")
        dt = min(float(elapsed_s), self.process.config.max_integration_step_s)
        process_state = self.process.state

        controller_inputs = AHUControllerInputs(
            ahu_enable_request=self.commands["ahu_enable_request"],
            operating_mode_request=self.commands["operating_mode_request"],
            cooling_enable_request=self.commands["cooling_enable_request"],
            reset_request=self.commands["reset_request"],
            fan_speed_feedback_pct=process_state.fan_speed_feedback_pct,
            duct_static_pressure_pa=process_state.duct_static_pressure_pa,
            supply_air_temperature_c=process_state.supply_air_temperature_c,
        )
        outputs = self.controller.step(controller_inputs, dt)

        process_inputs = AHUProcessInputs(
            fan_run_command=outputs.fan_run_command,
            fan_speed_command_pct=outputs.fan_speed_command_pct,
            outdoor_air_damper_command_pct=outputs.outdoor_air_damper_command_pct,
            return_air_damper_command_pct=outputs.return_air_damper_command_pct,
            cooling_valve_command_pct=outputs.cooling_valve_command_pct,
            terminal_airflow_request_m3_s=self.terminal_airflow_request_m3_s,
        )
        state = self.process.step(process_inputs, dt)

        # Publish all ten process measurements/feedback points through the
        # common virtual-I/O boundary. Internal engineering units remain SI.
        values = {
            "AHU.fan_speed_feedback": (state.fan_speed_feedback_pct, "%"),
            "AHU.outdoor_air_damper_position": (state.outdoor_air_damper_position_pct, "%"),
            "AHU.return_air_damper_position": (state.return_air_damper_position_pct, "%"),
            "AHU.cooling_valve_position": (state.cooling_valve_position_pct, "%"),
            "AHU.supply_airflow": (state.supply_airflow_m3_s, "m3/s"),
            "AHU.outdoor_airflow": (state.outdoor_airflow_m3_s, "m3/s"),
            "AHU.duct_static_pressure": (state.duct_static_pressure_pa, "Pa"),
            "AHU.filter_differential_pressure": (state.filter_differential_pressure_pa, "Pa"),
            "AHU.mixed_air_temperature": (state.mixed_air_temperature_c, "degC"),
            "AHU.supply_air_temperature": (state.supply_air_temperature_c, "degC"),
        }
        for name, (value, unit) in values.items():
            self.io.publish(name, value, unit, Quality.GOOD)

        self.last_snapshot = {
            "controller": asdict(outputs),
            "process": asdict(state),
        }
        return self.last_snapshot


def main():
    parser = argparse.ArgumentParser(description="Run the virtual AHU process/DDC loop")
    parser.add_argument("--cycle", type=float, default=0.1, help="nominal cycle in seconds")
    parser.add_argument("--duration", type=float, default=60.0, help="run duration in seconds; 0 means run until interrupted")
    args = parser.parse_args()
    if args.cycle <= 0 or args.duration < 0:
        parser.error("cycle must be positive and duration cannot be negative")

    runtime = AHULabRuntime()
    start = time.monotonic()
    next_log = start
    try:
        while args.duration == 0 or time.monotonic() - start < args.duration:
            cycle_start = time.monotonic()
            runtime.step(args.cycle)
            if cycle_start >= next_log:
                p = runtime.last_snapshot["process"]
                c = runtime.last_snapshot["controller"]
                print(
                    "mode={mode} fan={fan:.1f}% proven={proven} "
                    "duct={pressure:.1f} Pa SAT={sat:.1f} degC "
                    "cooling={cooling:.1f}%".format(
                        mode=c["resolved_mode"],
                        fan=p["fan_speed_feedback_pct"],
                        proven=c["fan_proven"],
                        pressure=p["duct_static_pressure_pa"],
                        sat=p["supply_air_temperature_c"],
                        cooling=c["cooling_valve_command_pct"],
                    )
                )
                next_log = cycle_start + 1.0
            remaining = args.cycle - (time.monotonic() - cycle_start)
            if remaining > 0:
                time.sleep(remaining)
    except KeyboardInterrupt:
        print("Virtual AHU runtime stopped.")


if __name__ == "__main__":
    main()
