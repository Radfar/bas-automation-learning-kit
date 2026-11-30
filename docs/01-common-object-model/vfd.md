# Variable Frequency Drive — VFD-101

## Purpose

VFD-101 represents a motor drive that controls motor speed/frequency and reports drive state and electrical operating values.

## Points for direct fieldbus-control variant

| Point | Category | Type | Unit | External direction | Command behavior | Meaning |
|---|---|---|---|---|---|---|
| `run_enable_command` | Command | boolean | — | read_write | Maintained | Request drive run while enabled and permitted |
| `fault_reset_request` | Command | boolean | — | write | Momentary | Request reset after fault cause has cleared |
| `frequency_setpoint` | Setpoint | real | Hz | read_write | — | Requested output frequency |
| `ready_status` | Status | boolean | — | read | — | Drive ready indication |
| `running_status` | Status | boolean | — | read | — | Drive reports running |
| `fault_status` | Status | boolean | — | read | — | Drive fault summary |
| `frequency_feedback` | Measurement | real | Hz | read | — | Actual output frequency |
| `speed_feedback` | Measurement | real | % | read | — | Normalized motor speed feedback |
| `motor_current` | Measurement | real | A | read | — | Output/motor current as defined by the drive |
| `active_power` | Measurement | real | kW | read | — | Active power, if provided by drive |

## Command architecture

In the primary pump/HVAC teaching architecture, the PLC/DDC controller owns the run sequence and sends a maintained hardwired run output to the VFD digital input. The supervisory client does not independently command the VFD at the same time.

The direct fieldbus-control variant is a separate exercise: a Modbus/BACnet/other client writes the drive's maintained run-enable point and frequency setpoint, then reads drive status and feedback. Only one control source is active at a time.

A reset request is an event, not a maintained operating state. The controller/drive interface must detect and clear it according to the selected drive's documented behavior.

## Behavior notes

- Enable/run sequencing depends on drive configuration and control mode. The lab will define one explicit sequence.
- The drive's reported running state is distinct from the pump's process-level running state.
- Frequency and speed are not interchangeable: frequency is the electrical output frequency; speed may be normalized or measured motor speed.
- Current and power points are optional if not exposed by the selected drive model.

## Relationships

- `drives` → P-101 (example association)

This model does not define safety torque off, motor protection settings, ramp times or manufacturer-specific fault codes.
