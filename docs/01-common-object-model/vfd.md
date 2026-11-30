# Variable Frequency Drive — VFD-101

## Purpose

VFD-101 represents a motor drive that controls motor speed/frequency and reports drive state and electrical operating values.

## Base points

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `enable_command` | Command | boolean | — | write | Request drive enable, subject to drive configuration |
| `start_command` | Command | boolean | — | write | Request drive run |
| `stop_command` | Command | boolean | — | write | Request drive stop |
| `fault_reset_command` | Command | boolean | — | write | Request reset after fault cause is cleared |
| `frequency_setpoint` | Setpoint | real | Hz | read_write | Requested output frequency |
| `ready_status` | Status | boolean | — | read | Drive ready indication |
| `running_status` | Status | boolean | — | read | Drive reports running |
| `fault_status` | Status | boolean | — | read | Drive fault summary |
| `frequency_feedback` | Measurement | real | Hz | read | Actual output frequency |
| `speed_feedback` | Measurement | real | % | read | Normalized motor speed feedback |
| `motor_current` | Measurement | real | A | read | Output/motor current as defined by the drive |
| `active_power` | Measurement | real | kW | read | Active power, if provided by drive |

## Behavior notes

- Enable/run command sequencing depends on the drive and control mode. The simulator will document one explicit teaching sequence.
- The drive's reported running state is distinct from a pump's process-level running state.
- Frequency and speed are not interchangeable: frequency is the electrical output frequency; speed may be normalized or measured motor speed.
- Current and power points are optional if not exposed by the selected drive model.

## Relationships

- `drives` → P-101 (example association)

This model does not define safety torque off, motor protection settings, ramp times or manufacturer-specific fault codes.
