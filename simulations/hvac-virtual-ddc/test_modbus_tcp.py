"""End-to-end Modbus TCP regression test for the virtual AHU/DDC."""

from pyModbusTCP.client import ModbusClient

from runtime import AHULabRuntime
from virtual_io import Quality
from modbus_server import (
    HVACDataHandler,
    QUALITY_OFFSET,
    REGISTER_COUNT,
    create_data_bank,
    create_modbus_server,
    start_modbus_server,
    stop_modbus_server,
    update_ahu_registers,
    update_supply_air_temperature,
)


HOST = "127.0.0.1"
PORT = 5020
UNIT_ID = 1
ILLEGAL_DATA_ADDRESS = 2


def read_register(client):
    """Read the legacy single SAT register."""
    return client.read_input_registers(0, 1)


def read_complete_map(client):
    """Read all AHU data and quality registers in one FC04 request."""
    return client.read_input_registers(0, REGISTER_COUNT)


def expect_modbus_exception(client, expected_code, description):
    """Assert that the legacy SAT read fails with the expected exception."""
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
    if not update_ahu_registers(handler, runtime):
        raise RuntimeError("Initial AHU register update failed")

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

        # 1. Preserve the existing single-register Node-RED contract.
        registers = read_register(client)
        if registers is None or len(registers) != 1:
            raise AssertionError(
                f"Expected one readable SAT register; got {registers}. "
                f"Client exception: {client.last_except}"
            )
        expected_register = data_bank.get_input_registers(0, 1)
        if registers != expected_register:
            raise AssertionError(
                f"Client value {registers} does not match DataBank "
                f"value {expected_register}"
            )
        print(f"PASS | Legacy SAT | FC04 offset 0 = {registers[0]} ({registers[0] / 10:.1f} °F)")

        # 2. Read the complete 24-value + 24-quality map.
        full_map = read_complete_map(client)
        if full_map is None or len(full_map) != REGISTER_COUNT:
            raise AssertionError(f"Expected {REGISTER_COUNT} registers; got {full_map}")
        if full_map[QUALITY_OFFSET:QUALITY_OFFSET + 24] != [0] * 24:
            raise AssertionError(
                "All initial points should have GOOD quality; got "
                f"{full_map[QUALITY_OFFSET:QUALITY_OFFSET + 24]}"
            )
        if full_map[23] not in (1, 2, 3):
            raise AssertionError(f"Unexpected resolved-mode code: {full_map[23]}")
        print("PASS | Complete map | FC04 offsets 0-47 returned; all 24 qualities GOOD")

        # 3. Verify signed mixed-air temperature encoding is two's complement.
        mixed_air_raw = full_map[1]
        mixed_air_signed = mixed_air_raw if mixed_air_raw < 32768 else mixed_air_raw - 65536
        expected_mixed_air = round(runtime.process.state.mixed_air_temperature_c * 10)
        if mixed_air_signed != expected_mixed_air:
            raise AssertionError(
                f"Mixed-air INT16 mismatch: decoded {mixed_air_signed}, "
                f"expected {expected_mixed_air}"
            )
        print(f"PASS | Signed MAT encoding | {mixed_air_signed / 10:.1f} °C")

        # 4. Adapter range validation must detect an implausible process value.
        fan_sample = runtime.io.read("AHU.fan_speed_feedback")
        original_fan_speed = fan_sample.value
        fan_sample.value = 150.0
        if not update_ahu_registers(handler, runtime):
            raise AssertionError("SAT should remain GOOD during fan-range test")
        full_map = read_complete_map(client)
        fan_quality_offset = QUALITY_OFFSET + 2
        if full_map is None or full_map[fan_quality_offset] != 4:
            raise AssertionError(
                f"Expected fan-speed OUT_OF_RANGE quality 4; got {full_map}"
            )
        fan_sample.value = original_fan_speed
        if not update_ahu_registers(handler, runtime):
            raise AssertionError("Register map did not recover after range test")
        print("PASS | Range validation | fan-speed quality = OUT_OF_RANGE (4)")

        # 5. A sensor fault must appear in the quality block, while the
        # legacy single-register read continues to reject the unavailable SAT.
        point_name = handler.SUPPLY_AIR_TEMPERATURE
        runtime.io.inject_fault(point_name, Quality.SENSOR_FAULT)
        if update_ahu_registers(handler, runtime):
            raise AssertionError("Sensor-faulted SAT measurement was accepted")
        full_map = read_complete_map(client)
        if full_map is None or full_map[QUALITY_OFFSET] != 3:
            raise AssertionError(f"Expected SAT SENSOR_FAULT quality 3; got {full_map}")
        expect_modbus_exception(
            client, ILLEGAL_DATA_ADDRESS, "Legacy SAT read rejects sensor fault"
        )
        print("PASS | Quality block | SAT quality = SENSOR_FAULT (3)")

        # 5. OUT_OF_RANGE is a distinct quality state and is not reported GOOD.
        runtime.io.clear_fault(point_name)
        runtime.io.inject_fault(point_name, Quality.OUT_OF_RANGE)
        if update_ahu_registers(handler, runtime):
            raise AssertionError("OUT_OF_RANGE SAT measurement was accepted")
        full_map = read_complete_map(client)
        if full_map is None or full_map[QUALITY_OFFSET] != 4:
            raise AssertionError(f"Expected SAT OUT_OF_RANGE quality 4; got {full_map}")
        expect_modbus_exception(
            client, ILLEGAL_DATA_ADDRESS, "Legacy SAT read rejects out-of-range measurement"
        )
        print("PASS | Quality block | SAT quality = OUT_OF_RANGE (4)")

        # 6. Clearing the fault and publishing a new sample restores access.
        runtime.io.clear_fault(point_name)
        runtime.step(0.1)
        if not update_supply_air_temperature(handler, runtime):
            raise AssertionError("AHU register map did not recover after sensor fault")
        if read_register(client) is None:
            raise AssertionError("Legacy SAT register did not recover")
        print("PASS | Sensor recovery | SAT register readable again")

        # 7. A deterministically stale sample is visible in the quality block.
        sample = runtime.io.read(point_name)
        future_time = sample.timestamp_monotonic + 2.0
        if update_ahu_registers(handler, runtime, max_age_s=1.0, now=future_time):
            raise AssertionError("Stale SAT measurement was accepted")
        full_map = read_complete_map(client)
        if full_map is None or full_map[QUALITY_OFFSET] != 1:
            raise AssertionError(f"Expected SAT STALE quality 1; got {full_map}")
        expect_modbus_exception(
            client, ILLEGAL_DATA_ADDRESS, "Legacy SAT read rejects stale measurement"
        )
        print("PASS | Quality block | SAT quality = STALE (1)")

        # 8. A new fresh cycle restores GOOD quality and legacy readability.
        runtime.step(0.1)
        if not update_ahu_registers(handler, runtime):
            raise AssertionError("AHU register map did not recover from stale state")
        full_map = read_complete_map(client)
        if full_map is None or full_map[QUALITY_OFFSET] != 0:
            raise AssertionError(f"Expected recovered SAT GOOD quality 0; got {full_map}")
        if read_register(client) is None:
            raise AssertionError("Legacy SAT register did not recover after stale state")
        print("PASS | Stale-data recovery | SAT quality GOOD and legacy read restored")
        print("All AHU Modbus TCP checks passed.")

    finally:
        client.close()
        stop_modbus_server(server)
        print("Server stopped.")


if __name__ == "__main__":
    main()
