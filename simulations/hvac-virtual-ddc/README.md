# AHU Virtual Process Model — First Implementation Slice

This folder contains the first modular implementation slice for the expanded Milestone 1 HVAC lab.

## Current scope

- A deterministic, configurable AHU air-side process model.
- Separate process inputs and process state.
- Bounded fan, damper and valve movement.
- Simplified supply airflow and duct static-pressure dynamics.
- Outdoor/return-air mixing and outdoor-airflow response.
- Filter differential-pressure response.
- First-order cooling-coil / supply-air temperature response.
- A reusable PID component with output limits and conditional-integral anti-windup.
- An initial AHU DDC sequence: operating-mode resolution, master enable, protective start permissives, fan start timeout, latched fan-proof failure, proof-loss recovery timer, momentary alarm reset, duct-pressure PID and SAT cooling PID.
- Normal stop behavior: remove fan run/speed commands, disable control loops, reset PID state, and command configurable OA/RA damper and cooling-valve shutdown positions.
- A cyclic runtime that connects controller outputs to the process model and publishes a consistent virtual-I/O snapshot.
- Virtual I/O samples with engineering units, monotonic timestamps, quality states, stale detection and local fault injection.
- Unit and integration tests for process response, PID action/anti-windup, fan start/proof-loss trips, alarm latching/reset, DDC behavior, normal stop behavior, quality handling and runtime integration.

This is still an incremental AHU process/DDC foundation, not yet the complete AHU sequence, VAV model, Modbus adapter or operator interface. Those will be added in subsequent stages.

## Engineering boundaries

- Internal values use SI units: °C, Pa and m³/s.
- Parameters are illustrative simulation-profile values, not real equipment selections or design setpoints.
- Shutdown commands are configurable teaching-profile values. They are not declarations of real actuator fail positions.
- The model is a simplified sensible-air model. It is not a psychrometric, fan-selection, duct-design, coil-selection or energy model.
- Process physics are kept separate from DDC decisions and protocol mapping.
- No connection to live equipment is supported or intended.

## Run tests

From this directory:

```powershell
python -m unittest discover -s . -p "test_*.py" -v
```

No third-party packages are required for this first process-model slice.

## Next implementation stages

1. Completed: fan start timeout, fan-proof-loss detection, latched fan-failure alarm, restart inhibition and reset-edge handling. VFD-fault/high-static latching and their reset behavior remain for the later protective-input stage.
2. Add remaining AHU process functions: OA airflow control, damper coordination, filter service logic and preheat/freeze response.
3. Add the Modbus TCP adapter while preserving the legacy FC04 offset 0 point.
4. Add VAV-101 process model and local VAV DDC.
