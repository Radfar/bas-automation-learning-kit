"""Educational AHU supply-air temperature Modbus TCP server.

FC04, Input Register offset 0 (reference 30001), degF x 10.
This is a simulated data source, not a live equipment controller.
"""
import argparse
import logging
import math
import signal
import time
from pyModbusTCP.server import ModbusServer


def main():
    parser = argparse.ArgumentParser(description="Virtual AHU temperature Modbus TCP server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=5020)
    parser.add_argument("--interval", type=float, default=1.0)
    parser.add_argument("--base-f", type=float, default=55.0)
    parser.add_argument("--amplitude-f", type=float, default=2.0)
    args = parser.parse_args()
    if args.interval <= 0:
        parser.error("--interval must be greater than zero")

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    server = ModbusServer(host=args.host, port=args.port, no_block=True, auto_open=True)
    running = True

    def stop_server(_signum, _frame):
        nonlocal running
        running = False

    signal.signal(signal.SIGINT, stop_server)
    if hasattr(signal, "SIGTERM"):
        signal.signal(signal.SIGTERM, stop_server)

    try:
        server.start()
        logging.info("Virtual AHU Modbus TCP server listening on %s:%s", args.host, args.port)
        logging.info("FC04 Input Register offset 0 / reference 30001 = supply-air temperature x10 degF")
        start = time.monotonic()
        while running:
            elapsed = time.monotonic() - start
            temperature_f = args.base_f + args.amplitude_f * math.sin(elapsed / 35.0)
            raw_value = int(round(temperature_f * 10))
            server.data_bank.set_input_registers(0, [raw_value])
            logging.info("AHU-101 supply air temperature: %.1f degF (raw %d)", raw_value / 10.0, raw_value)
            time.sleep(args.interval)
    finally:
        try:
            server.stop()
        except Exception:
            pass
        logging.info("Virtual AHU Modbus TCP server stopped")


if __name__ == "__main__":
    main()
