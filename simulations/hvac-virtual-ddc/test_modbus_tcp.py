"""End-to-end Modbus TCP test for the virtual AHU/DDC.

Run from this directory:
    python test_modbus_tcp.py
"""

from pyModbusTCP.client import ModbusClient

from runtime import AHULabRuntime
from virtual_io import Quality
from modbus_server import (
    HVACDataHandler,
    create_data_bank,
    create_modbus_server,
    start_modbus_server,
    stop_modbus_server,
    update_supply_air_temperature,
)


HOST = "127.0.0.1"
PORT = 5020
UNIT_ID = 1
ILLEGAL_DATA_ADDRESS = 2


def read_register(client):
    """Read the single mapped FC04 input register."""
    return client.read_input_registers(0, 1)


def expect_modbus_exception(client, expected_code, description):
    """Assert that the FC04 request fails with the expected exception."""
    registers = read_register(client)

    if registers is not None:
        raise AssertionError(
            f"{description}: expected Modbus exception {expected_code}, "
            f"received registers {registers}"
        )

    if client.last_except != expected_code:
        raise AssertionError(
            f"{description}: expected exception {expected_code}, "
            f"received {client.last_except}"
        )

    print(f"PASS | {description} | Modbus exception {client.last_except}")


def main():
    runtime = AHULabRuntime()
    data_bank = create_data_bank()
    handler = HVACDataHandler(data_bank)

    runtime.step(0.1)
    if not update_supply_air_temperature(handler, runtime):
        raise RuntimeError("Initial supply-air temperature update failed")

    server = create_modbus_server(handler, host=HOST, port=PORT)
    client = ModbusClient(
        host=HOST,
        port=PORT,
        unit_id=UNIT_ID,
        timeout=5,
        auto_open=False,
        auto_close=False,
    )

    try:
        start_modbus_server(server)
        print(f"Server running: {server.host}:{server.port}")

        if not client.open():
            raise ConnectionError("Could not connect to the Modbus TCP server")

        print(f"Client connected; Unit ID: {client.unit_id}")

        # 1. A fresh, good measurement must be readable.
        registers = read_register(client)
        if registers is None or len(registers) != 1:
            raise AssertionError(
                f"Expected one readable input register; got {registers}. "
                f"Client exception: {client.last_except}"
            )

        expected_register = data_bank.get_input_registers(0, 1)
        if registers != expected_register:
            raise AssertionError(
                f"Client value {registers} does not match DataBank "
                f"value {expected_register}"
            )

        print(f"PASS | Valid measurement | FC04 register 0 = {registers[0]}")
        print(f"      Supply-air temperature = {registers[0] / 10:.1f} °F")

        # 2. A sensor fault must make the mapped point unavailable.
        point_name = handler.SUPPLY_AIR_TEMPERATURE
        runtime.io.inject_fault(point_name, Quality.SENSOR_FAULT)

        if update_supply_air_temperature(handler, runtime):
            raise AssertionError("Sensor-faulted measurement was accepted")

        expect_modbus_exception(
            client,
            ILLEGAL_DATA_ADDRESS,
            "Sensor fault makes point unavailable",
        )

        # 3. Clearing the fault and publishing a new sample must restore access.
        runtime.io.clear_fault(point_name)
        runtime.step(0.1)

        if not update_supply_air_temperature(handler, runtime):
            raise AssertionError("Supply-air temperature did not recover")

        registers = read_register(client)
        if registers is None or len(registers) != 1:
            raise AssertionError(
                f"Register did not become readable after recovery: {registers}"
            )

        print(f"PASS | Sensor recovery | FC04 register 0 = {registers[0]}")

        # 4. A deterministically stale sample must also become unavailable.
        sample = runtime.io.read(point_name)
        future_time = sample.timestamp_monotonic + 2.0

        if update_supply_air_temperature(
            handler,
            runtime,
            max_age_s=1.0,
            now=future_time,
        ):
            raise AssertionError("Stale measurement was accepted")

        expect_modbus_exception(
            client,
            ILLEGAL_DATA_ADDRESS,
            "Stale measurement makes point unavailable",
        )

        # 5. A subsequent fresh runtime sample must restore access again.
        runtime.step(0.1)

        if not update_supply_air_temperature(handler, runtime):
            raise AssertionError("Supply-air temperature did not recover from stale state")

        registers = read_register(client)
        if registers is None or len(registers) != 1:
            raise AssertionError(
                f"Register did not become readable after stale recovery: {registers}"
            )

        print(f"PASS | Stale-data recovery | FC04 register 0 = {registers[0]}")
        print("All Modbus TCP checks passed.")

    finally:
        client.close()
        stop_modbus_server(server)
        print("Server stopped.")


if __name__ == "__main__":
    main()
