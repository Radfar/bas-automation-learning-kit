"""Run the virtual AHU/DDC runtime and Modbus TCP server together.

Run from this directory:
    python run_modbus_lab.py

The server binds to loopback by default and exposes the validated read-only
Modbus mapping implemented in modbus_server.py.
"""

import argparse
import time

from runtime import AHULabRuntime
from modbus_server import (
    HVACDataHandler,
    create_data_bank,
    create_modbus_server,
    start_modbus_server,
    stop_modbus_server,
    update_supply_air_temperature,
)


def parse_args():
    """Parse runtime and Modbus server settings."""
    parser = argparse.ArgumentParser(
        description="Run the virtual AHU/DDC and its Modbus TCP server"
    )
    parser.add_argument(
        "--cycle",
        type=float,
        default=0.1,
        help="nominal AHU/DDC update cycle in seconds (default: 0.1)",
    )
    parser.add_argument(
        "--max-age",
        type=float,
        default=1.0,
        help="maximum accepted measurement age in seconds (default: 1.0)",
    )
    parser.add_argument(
        "--duration",
        type=float,
        default=0.0,
        help="run duration in seconds; 0 means run until interrupted",
    )
    parser.add_argument(
        "--host",
        default="127.0.0.1",
        help="Modbus TCP bind address (default: 127.0.0.1)",
    )
    parser.add_argument(
        "--port",
        type=int,
        default=5020,
        help="Modbus TCP port (default: 5020)",
    )

    args = parser.parse_args()
    if args.cycle <= 0:
        parser.error("--cycle must be greater than zero")
    if args.max_age <= 0:
        parser.error("--max-age must be greater than zero")
    if args.duration < 0:
        parser.error("--duration cannot be negative")
    if not 1 <= args.port <= 65535:
        parser.error("--port must be between 1 and 65535")

    return args


def print_status(runtime, register_updated, server):
    """Print a concise one-second status line."""
    process = runtime.last_snapshot["process"]
    controller = runtime.last_snapshot["controller"]
    sat = process["supply_air_temperature_c"]

    if register_updated:
        modbus_status = "GOOD"
        temperature_f = sat * 9 / 5 + 32
        measurement = f"SAT={sat:.1f} degC / {temperature_f:.1f} degF"
    else:
        modbus_status = "UNAVAILABLE"
        measurement = f"SAT={sat:.1f} degC"

    print(
        f"mode={controller['resolved_mode']} "
        f"fan={process['fan_speed_feedback_pct']:.1f}% "
        f"duct={process['duct_static_pressure_pa']:.1f} Pa "
        f"{measurement} "
        f"Modbus-point={modbus_status} "
        f"server={server.host}:{server.port}"
    )


def main():
    args = parse_args()

    runtime = AHULabRuntime()
    data_bank = create_data_bank()
    handler = HVACDataHandler(data_bank)
    server = create_modbus_server(
        handler,
        host=args.host,
        port=args.port,
    )

    # Publish an initial valid sample before accepting client connections.
    runtime.step(args.cycle)
    if not update_supply_air_temperature(
        handler,
        runtime,
        max_age_s=args.max_age,
    ):
        raise RuntimeError("Initial supply-air temperature update failed")

    started_at = time.monotonic()
    previous_cycle = started_at
    next_cycle = started_at
    next_log = started_at

    try:
        start_modbus_server(server)
        print(
            f"Virtual AHU/DDC running; Modbus TCP listening on "
            f"{server.host}:{server.port}"
        )
        print("Read-only mapping: FC04, input register 0, UINT16 °F x 10")
        print("Press Ctrl+C to stop.")

        while args.duration == 0 or time.monotonic() - started_at < args.duration:
            cycle_start = time.monotonic()
            elapsed_s = cycle_start - previous_cycle

            if elapsed_s > 0:
                runtime.step(elapsed_s)
                register_updated = update_supply_air_temperature(
                    handler,
                    runtime,
                    max_age_s=args.max_age,
                )
                previous_cycle = cycle_start
            else:
                register_updated = handler.point_validity[
                    handler.SUPPLY_AIR_TEMPERATURE
                ]

            if cycle_start >= next_log:
                print_status(runtime, register_updated, server)
                next_log = cycle_start + 1.0

            # Schedule against monotonic deadlines to avoid accumulating
            # sleep-time drift. If a cycle overruns, start a fresh interval.
            next_cycle += args.cycle
            now = time.monotonic()
            if next_cycle <= now:
                next_cycle = now + args.cycle
            time.sleep(max(0.0, next_cycle - now))

    except KeyboardInterrupt:
        print("\nVirtual AHU/DDC runtime interrupted.")
    finally:
        stop_modbus_server(server)
        print("Modbus TCP server stopped.")


if __name__ == "__main__":
    main()
