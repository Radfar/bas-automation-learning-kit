"""Quick connectivity test for the virtual AHU Modbus TCP server."""
import argparse
from pyModbusTCP.client import ModbusClient

parser = argparse.ArgumentParser()
parser.add_argument("--host", default="127.0.0.1")
parser.add_argument("--port", type=int, default=5020)
args = parser.parse_args()

client = ModbusClient(host=args.host, port=args.port, auto_open=True, timeout=3)
try:
    values = client.read_input_registers(0, 1)
    if values is None:
        raise SystemExit(f"Modbus read failed: {client.last_error} / {client.last_except}")
    raw = values[0]
    print(f"FC04 Input Register 30001 (offset 0): raw={raw}, temperature={raw / 10:.1f} degF")
finally:
    client.close()
