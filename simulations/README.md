# Simulations

The active virtual equipment/process implementation is developed in `hvac-virtual-ddc/`. It separates the simulated AHU process, virtual DDC control, virtual I/O and runtime so that protocol adapters can be added without embedding protocol behavior in the process model.

## Active implementation

- `hvac-virtual-ddc/` — modular AHU process/DDC foundation; the current Milestone 1 expansion work.

## Preserved legacy exercise

The original single-point AHU temperature Modbus TCP simulator is retained in [`archive/legacy-ahutemp-modbus/`](../archive/legacy-ahutemp-modbus/README.md), together with its original Node-RED-to-PostgreSQL flow export.

That archived exercise remains available for students to learn basic Modbus TCP acquisition and for later regression comparison. It is not the active expanded simulator.

## Planned scenarios

- HVAC: AHU, VFD and VAV serving a zone.
- Water process: tank, pump, VFD and valve.
- Electrical monitoring: energy meter associated with a configured feeder.

The simulator must keep process/control behavior separate from protocol adapters so that one process can be exposed through multiple protocols.
