# Air Handling Unit — AHU-101

## Purpose

AHU-101 represents a central HVAC air-handling unit. The initial model focuses on fan operation, supply/return air measurements, supply-air control and basic filter/airflow alarms.

## Base points

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `start_command` | Command | boolean | — | write | Request AHU enable/start |
| `stop_command` | Command | boolean | — | write | Request AHU stop |
| `reset_command` | Command | boolean | — | write | Request reset of resettable faults |
| `mode` | Mode | enum | — | read_write | Off, manual or auto operating selection |
| `occupied_status` | Status | boolean | — | read | Occupancy schedule/state applied to AHU |
| `supply_air_temperature_setpoint` | Setpoint | real | °C | read_write | Target supply-air temperature |
| `supply_air_pressure_setpoint` | Setpoint | real | Pa | read_write | Target duct static pressure; optional control strategy |
| `fan_speed_setpoint` | Setpoint | real | % | read_write | Requested supply-fan speed when variable-speed control is fitted |
| `fan_running_status` | Status | boolean | — | read | Fan running state |
| `fan_fault_status` | Status | boolean | — | read | Fan/drive fault summary |
| `supply_air_temperature` | Measurement | real | °C | read | Supply-air temperature |
| `return_air_temperature` | Measurement | real | °C | read | Return-air temperature |
| `supply_air_pressure` | Measurement | real | Pa | read | Duct static pressure |
| `supply_airflow` | Measurement | real | m³/h | read | Supply airflow; optional |
| `filter_dirty_alarm` | Alarm | boolean | — | read | Filter differential-pressure or service alarm |

## Optional subsystem points

Heating-coil valve, cooling-coil valve, outdoor-air damper, return-air damper, mixed-air temperature, humidity, heat recovery, economizer and freeze protection are common extensions, but are not mandatory in the initial base template. Add them only when the exercise defines the corresponding physical component and sequence.

## Behavior notes

- The AHU fan may be associated with VFD-101, but this is an example relationship, not a required implementation.
- Occupancy is a schedule/control state; it is not the same as the AHU's manual/auto mode.
- Supply-air pressure control and supply-air temperature control are separate control loops.
- A real AHU sequence must define safeties, freeze protection, damper positions and heating/cooling interlocks. Those sequences are outside this generic point model.

## Relationships

- `supplies_air_to` → VAV-101 (example HVAC topology)
- `fan_driven_by` → VFD-101 (optional)
