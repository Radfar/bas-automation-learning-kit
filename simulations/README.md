# Simulations

Future simulations will implement the canonical equipment templates and connect them into virtual process/HVAC systems. Simulation code is intentionally outside Phase 1.

Planned first scenarios:
- water process: tank, pump, VFD and valve;
- HVAC: AHU, VFD and VAV serving a zone;
- electrical monitoring: energy meter associated with a configured feeder.

The simulator must keep process/control behavior separate from protocol adapters so that one process can be exposed through multiple protocols.
