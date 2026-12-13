"""Modbus TCP server and point mapping for the virtual AHU/DDC lab."""

from math import isfinite

from pyModbusTCP.server import DataBank, DataHandler, ModbusServer
from pyModbusTCP.server import EXP_DATA_ADDRESS

from virtual_io import Quality


def create_data_bank():
    """Create the Modbus data memory areas."""

    return DataBank(
        coils_size=200,
        d_inputs_size=200,
        h_regs_size=200,
        i_regs_size=200,
        virtual_mode=False,
    )


class HVACDataHandler(DataHandler):
    """Validate Modbus requests against the implemented register map."""

    SUPPLY_AIR_TEMPERATURE = "AHU.supply_air_temperature"

    def __init__(self, data_bank):
        super().__init__(data_bank=data_bank)

        # A point is unavailable until its first valid update.
        self.point_validity = {
            self.SUPPLY_AIR_TEMPERATURE: False
        }

    def set_point_validity(self, point_name, is_valid):
        """Update the read availability of a mapped point."""
        self.point_validity[point_name] = bool(is_valid)

    def read_i_regs(self, address, count, srv_info):
        """Allow FC04 offset 0 only when its measurement is valid."""

        if (
            address == 0
            and count == 1
            and self.point_validity[self.SUPPLY_AIR_TEMPERATURE]
        ):
            return super().read_i_regs(address, count, srv_info)

        return DataHandler.Return(exp_code=EXP_DATA_ADDRESS)

    def read_coils(self, address, count, srv_info):
        return DataHandler.Return(exp_code=EXP_DATA_ADDRESS)

    def read_d_inputs(self, address, count, srv_info):
        return DataHandler.Return(exp_code=EXP_DATA_ADDRESS)

    def read_h_regs(self, address, count, srv_info):
        return DataHandler.Return(exp_code=EXP_DATA_ADDRESS)

    def write_coils(self, address, bits_l, srv_info):
        return DataHandler.Return(exp_code=EXP_DATA_ADDRESS)

    def write_h_regs(self, address, words_l, srv_info):
        return DataHandler.Return(exp_code=EXP_DATA_ADDRESS)


def celsius_to_fahrenheit_x10(value_c):
    """Convert Celsius to a Modbus UINT16 value in Fahrenheit x 10."""

    if not isinstance(value_c, (int, float)) or not isfinite(value_c):
        raise ValueError("Temperature must be a finite numeric value")

    value_f_x10 = round((value_c * 9 / 5 + 32) * 10)

    if not 0 <= value_f_x10 <= 65535:
        raise ValueError("Converted temperature is outside the UINT16 range")

    return value_f_x10


def update_supply_air_temperature(data_handler, runtime, max_age_s=1.0, now=None):
    """Update FC04 offset 0 and maintain measurement validity."""

    point_name = data_handler.SUPPLY_AIR_TEMPERATURE

    sample = runtime.io.read(
        point_name,
        max_age_s=max_age_s,
        now=now,
    )

    # Reject missing, stale, faulty, or unexpected-unit measurements.
    if (
        sample is None
        or sample.quality != Quality.GOOD
        or sample.unit != "degC"
    ):
        data_handler.set_point_validity(point_name, False)
        return False

    try:
        register_value = celsius_to_fahrenheit_x10(sample.value)
    except ValueError:
        data_handler.set_point_validity(point_name, False)
        return False

    updated = data_handler.data_bank.set_input_registers(
        0,
        [register_value],
    )

    data_handler.set_point_validity(point_name, updated)

    return updated


def create_modbus_server(data_handler, host="127.0.0.1", port=5020):
    """Create a non-blocking Modbus TCP server with the custom handler."""

    return ModbusServer(
        host=host,
        port=port,
        no_block=True,
        data_hdl=data_handler,
    )


def start_modbus_server(server):
    """Start the Modbus TCP server, raising a useful error on bind failure."""

    if server.is_run:
        return

    try:
        server.start()
    except ModbusServer.NetworkError as exc:
        raise RuntimeError(
            f"Could not start Modbus TCP server on {server.host}:{server.port}"
        ) from exc


def stop_modbus_server(server):
    """Stop the Modbus TCP server if it is running."""

    if server.is_run:
        server.stop()
