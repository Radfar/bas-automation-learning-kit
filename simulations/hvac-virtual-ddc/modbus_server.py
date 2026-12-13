
"""Modbus TCP server for the virtual AHU/DDC learning project."""

from pyModbusTCP.server import DataBank, DataHandler
from pyModbusTCP.server import EXP_NONE, EXP_DATA_ADDRESS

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

    def __init__(self, data_bank):
        super().__init__(data_bank=data_bank)

    def read_i_regs(self, address, count, srv_info):
        """Allow only FC04, offset 0, quantity 1."""

        if address == 0 and count == 1:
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
