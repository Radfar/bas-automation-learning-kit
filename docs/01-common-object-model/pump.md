# Pump — P-101

## Purpose

P-101 represents a generic motor-driven pump in a water/process system. It demonstrates maintained run requests, operating modes, permissives, running feedback, faults and process measurements.

## Base points

| Point | Category | Type | Unit | External direction | Command behavior | Meaning |
|---|---|---|---|---|---|---|
| `run_enable_request` | Command | boolean | — | read_write | Maintained | Supervisory request for the pump to run while permitted |
| `reset_request` | Command | boolean | — | write | Momentary | Request reset of resettable latched faults |
| `mode` | Mode | enum | — | read_write | — | `manual` or `auto` selection |
| `speed_setpoint` | Setpoint | real | % | read_write | — | Requested process-level pump speed reference when variable-speed control is fitted |
| `controller_run_output` | Controller output | boolean | — | read | Controller internal | Maintained output to VFD run input or starter circuit |
| `running_status` | Status | boolean | — | read | — | Controller/equipment running state |
| `ready_status` | Status | boolean | — | read | — | Pump availability according to modeled status |
| `run_feedback` | Status/feedback | boolean | — | read | — | Run indication from configured feedback source |
| `fault_status` | Status | boolean | — | read | — | Active pump fault summary |
| `flow_rate` | Measurement | real | GPM | read | — | Measured or simulated process flow |
| `speed_feedback` | Measurement | real | % | read | — | Measured or simulated normalized speed |
| `low_flow_alarm` | Alarm | boolean | — | read | — | Flow below configured minimum under applicable running conditions |

## Behavior notes

- The supervisory run request is maintained: ON requests operation, OFF requests stop. It is not a one-scan Start pulse.
- The controller applies mode, permissives, interlocks, faults and stop conditions before driving the run output.
- `controller_run_output` is not proof that the pump is operating. Use VFD status and/or independent feedback.
- The VFD may be commanded by hardwired run input or by a separately selected fieldbus architecture. Do not enable competing command sources.
- `speed_setpoint` is a normalized process-level request. If the drive requires a frequency reference, the controller performs an explicitly configured conversion to Hz. Percent speed is not inherently equal to the same percentage of rated frequency.

## Relationships

- `driven_by` → VFD-101 (optional for fixed-speed pump)
- `takes_suction_from` → T-101 (example topology)
- `discharges_through` → VLV-101 (example topology)

This generic model is not a pump sizing, protection or safety specification.
