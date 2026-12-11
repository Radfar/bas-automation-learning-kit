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
- An initial AHU DDC sequence: operating-mode resolution, master enable, protective start permissives, fan proof timeout, duct-pressure PID and SAT cooling PID.
- Unit tests for process response, PID action/anti-windup and AHU DDC behavior.

This is the first executable AHU process/DDC foundation, not yet the complete AHU sequence, VAV model, virtual I/O quality layer, Modbus adapter or operator interface. Those will be added in subsequent stages.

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
2. Complete AHU start/stop, fan proof recovery, alarm latching and protective-response tests.
3. Add remaining AHU process functions: OA airflow, damper coordination, filter service logic and preheat/freeze response.
4. Add the Modbus TCP adapter while preserving the legacy FC04 offset 0 point.
5. Add VAV-101 process model and local VAV DDC.
