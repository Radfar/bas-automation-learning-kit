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
- Directional unit tests for the process model.

This is a process-model foundation, not yet the complete AHU DDC controller, VAV model, Modbus adapter or operator interface. Those will be added in subsequent stages.

## Engineering boundaries

- Internal values use SI units: °C, Pa and m³/s.
- Parameters are illustrative simulation-profile values, not real equipment selections or design setpoints.
- The model is a simplified sensible-air model. It is not a psychrometric, fan-selection, duct-design, coil-selection or energy model.
- Process physics are kept separate from DDC decisions and protocol mapping.
- No connection to live equipment is supported or intended.

## Run tests

From this directory:

```powershell
py -3 -m unittest -v
```

No third-party packages are required for this first process-model slice.

## Next implementation stages

1. Add virtual I/O with quality, timestamps and local fault injection.
2. Add AHU DDC mode resolution, permissives and fan sequencing.
3. Add pressure and SAT PID loops to the AHU controller.
4. Add the Modbus TCP adapter while preserving the legacy FC04 offset 0 point.
5. Add VAV-101 process model and local VAV DDC.
