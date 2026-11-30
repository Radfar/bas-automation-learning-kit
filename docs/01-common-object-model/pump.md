# Pump — P-101

## Purpose

P-101 represents a generic motor-driven pump in a water/process system. It demonstrates start/stop requests, operating modes, permissives, running feedback, faults and process measurements.

## Base points

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `start_command` | Command | boolean | — | write | Request pump start |
| `stop_command` | Command | boolean | — | write | Request pump stop |
| `reset_command` | Command | boolean | — | write | Request reset of resettable latched faults |
| `mode` | Mode | enum | — | read_write | `manual` or `auto` selection |
| `speed_setpoint` | Setpoint | real | % | read_write | Requested pump/motor speed reference when variable-speed control is fitted |
| `running_status` | Status | boolean | — | read | Controller/equipment running state |
| `ready_status` | Status | boolean | — | read | Pump is available to run according to modeled status |
| `run_feedback` | Measurement/status feedback | boolean | — | read | Run indication from the configured feedback source |
| `fault_status` | Status | boolean | — | read | Active pump fault summary |
| `flow_rate` | Measurement | real | L/min | read | Measured or simulated flow |
| `speed_feedback` | Measurement | real | % | read | Measured or simulated speed |
| `low_flow_alarm` | Alarm | boolean | — | read | Flow below configured minimum under applicable running conditions |

## Behavior notes

- Manual/automatic behavior is defined by the selected exercise.
- Auto mode requires a documented process demand and permissive logic.
- A start request does not bypass permissives, interlocks, faults or stop conditions.
- `running_status` is a controller/equipment state; `run_feedback` is a separate indication. Their source must be defined by the implementation.
- `speed_setpoint` is optional for a fixed-speed pump. It is used when a VFD or other variable-speed controller is present.

## Relationships

- `driven_by` → VFD-101 (optional for fixed-speed pump)
- `takes_suction_from` → T-101 (example topology)
- `discharges_through` → VLV-101 (example topology)

This generic model is not a pump sizing, protection or safety specification.
