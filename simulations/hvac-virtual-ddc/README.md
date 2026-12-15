# AHU Virtual Process Model and DDC/Modbus Lab

This folder contains the executable virtual AHU process, DDC control sequence,
virtual-I/O layer, and read-only Modbus TCP interface.

## Current implementation

- Deterministic AHU air-side process model with ten process measurements/feedback values.
- Separate DDC controller with fan start/proof logic, duct-pressure PID and supply-air-temperature PID.
- Virtual I/O samples with engineering units, monotonic timestamps, quality states, stale detection and local fault injection.
- Read-only Modbus TCP FC04 map containing 24 AHU process/controller values and 24 corresponding quality registers.
- Legacy SAT compatibility: FC04 offset 0, quantity 1 remains UINT16 Fahrenheit x 10 for the existing Node-RED historian.
- A full FC04 read from offset 0, quantity 48 returns the data block and quality block.
- A non-GOOD SAT value remains visible with its quality in a full-block read; the legacy single-register read continues to return Modbus exception 2.
- All write functions and other Modbus data areas are rejected.
- End-to-end regression test covers the legacy point, full register block, signed mixed-air temperature, quality reporting, sensor fault, stale data and recovery.

## Process and control model

The AHU process model includes:
- Separate process inputs and process state.
- Bounded fan, damper and valve movement.
- Simplified supply airflow and duct static-pressure dynamics.
- Outdoor/return-air mixing and outdoor-airflow response.
- Filter differential-pressure response.
- First-order cooling-coil / supply-air temperature response.

The DDC controller includes:
- Operating-mode resolution and master enable.
- Protective start permissives.
- Fan start timeout, fan-proof failure latch and proof-loss recovery timer.
- Momentary alarm-reset edge handling.
- Duct-pressure PID and supply-air-temperature cooling PID.
- Normal-stop behavior with configurable damper and cooling-valve shutdown commands.

The process model remains separate from DDC decisions and protocol mapping.

## Engineering boundaries

- Internal process values use SI units: °C, Pa and m³/s.
- Parameters are illustrative simulation-profile values, not real equipment selections or design setpoints.
- Shutdown commands are configurable teaching-profile values. They are not declarations of real actuator fail positions.
- The model is a simplified sensible-air model. It is not a psychrometric, fan-selection, duct-design, coil-selection or energy model.
- Process physics are kept separate from DDC decisions and protocol mapping.
- No connection to live equipment is supported or intended.
- The quality plausibility ranges in the Modbus adapter are simulator checks, not commissioned sensor ranges.

## Run the complete Python regression suite

From this directory, with the project Python environment active:

```powershell
python -m unittest discover -s . -p "test_*.py" -v
```

The suite covers process response, PID action/anti-windup, fan start/proof-loss trips, alarm latching/reset, DDC behavior, normal stop behavior, VirtualIO quality handling and runtime integration.

## Next implementation stages

1. Completed: fan start timeout, fan-proof-loss detection, latched fan-failure alarm, restart inhibition and reset-edge handling. VFD-fault/high-static latching and their reset behavior remain for a later protective-input stage.
2. Future: add remaining AHU process functions such as OA airflow control, damper coordination, filter service logic and preheat/freeze response.
3. Completed in this milestone: expose the ten process points and DDC snapshot through the 48-register read-only Modbus TCP map while preserving legacy FC04 offset 0.
4. Future: add VAV-101 process model and local VAV DDC.

## FC04 register map

All offsets are zero-based. Unit ID is 1. The server listens on
127.0.0.1:5020 by default.

| Offset | Point | Wire representation |
|---:|---|---|
| 0 | Supply-air temperature | UINT16, °F x 10 (legacy) |
| 1 | Mixed-air temperature | INT16, °C x 10 |
| 2 | Fan speed feedback | UINT16, % x 10 |
| 3 | Supply airflow | UINT16, m³/s x 1000 |
| 4 | Outdoor airflow | UINT16, m³/s x 1000 |
| 5 | Duct static pressure | UINT16, Pa |
| 6 | Filter differential pressure | UINT16, Pa |
| 7 | Cooling-valve position feedback | UINT16, % x 10 |
| 8 | Outdoor-air damper position feedback | UINT16, % x 10 |
| 9 | Return-air damper position feedback | UINT16, % x 10 |
| 10 | Fan run command | UINT16, 0/1 |
| 11 | Fan speed command | UINT16, % x 10 |
| 12 | Outdoor-air damper command | UINT16, % x 10 |
| 13 | Return-air damper command | UINT16, % x 10 |
| 14 | Cooling-valve command | UINT16, % x 10 |
| 15 | Fan proven | UINT16, 0/1 |
| 16 | Fan fail-to-start alarm | UINT16, 0/1 |
| 17 | Fan failure latched | UINT16, 0/1 |
| 18 | Alarm reset accepted | UINT16, 0/1 |
| 19 | Alarm reset rejected | UINT16, 0/1 |
| 20 | Duct-pressure loop active | UINT16, 0/1 |
| 21 | Supply-temperature loop active | UINT16, 0/1 |
| 22 | Critical sensor fault | UINT16, 0/1 |
| 23 | Resolved operating mode | UINT16 enum |

The quality code for data offset N is stored at offset N + 24:

| Quality code | Meaning |
|---:|---|
| 0 | GOOD |
| 1 | STALE |
| 2 | COMMUNICATION_LOST |
| 3 | SENSOR_FAULT |
| 4 | OUT_OF_RANGE |
| 5 | DISABLED |
| 255 | NOT_MAPPED (reserved) |

Resolved operating-mode codes are 0 UNKNOWN/invalid, 1 UNOCCUPIED,
2 OCCUPIED and 3 STANDBY. The current runtime publishes a resolved mode after
each controller cycle; the requested-mode enum is not transmitted in this point.

Quality is application-level metadata carried in the companion registers.
Process-point quality comes from VirtualIO freshness/fault state and adapter
range/unit validation. Controller snapshot points are GOOD when a current
runtime snapshot is available and pass encoding validation. A failed Modbus
connection is an acquisition-path communication condition, not proof that
every field sensor has failed.

Engineering ranges in the adapter are simulator plausibility limits, not
instrument selection or commissioning specifications.

## Run the integrated virtual AHU/DDC and Modbus TCP server

With the project virtual environment active and `pyModbusTCP==0.3.0`
installed:

```powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
```

The runtime updates at 100 ms by default. Stop it with Ctrl+C. Use
`python run_modbus_lab.py --help` for optional settings.

## Run the Modbus TCP regression test

Stop the integrated runner first because both use port 5020. Then run:

```powershell
cd simulations/hvac-virtual-ddc
python test_modbus_tcp.py
```

## Engineering boundaries

- Internal process values use SI units: °C, Pa and m³/s.
- The legacy SAT register remains in °F to preserve the existing Node-RED and historian contract.
- The mixed-air register uses signed INT16 encoding so negative temperatures can be represented.
- The quality register block reports point-level quality; Modbus transport availability is tracked separately by clients.
- Commands and controller outputs are exposed for monitoring only. No supervisory Modbus writes are implemented.
- Parameters and range checks are illustrative simulation-profile values, not real equipment selections.
- The model is not safety-rated and must not be connected to live equipment.
