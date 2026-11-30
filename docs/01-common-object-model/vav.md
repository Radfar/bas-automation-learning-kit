# Variable Air Volume Terminal — VAV-101

## Purpose

VAV-101 represents a terminal unit that varies supply airflow to a zone. It is included because VAV terminals are common in commercial HVAC and provide a useful example of BACnet-oriented BAS control.

## Base points

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `occupied_status` | Status | boolean | — | read | Zone/terminal occupancy state |
| `zone_temperature_setpoint` | Setpoint | real | °C | read_write | Active zone temperature target |
| `minimum_airflow_setpoint` | Setpoint | real | m³/h | read_write | Minimum airflow target/limit |
| `maximum_airflow_setpoint` | Setpoint | real | m³/h | read_write | Maximum airflow target/limit |
| `zone_temperature` | Measurement | real | °C | read | Zone temperature |
| `airflow` | Measurement | real | m³/h | read | Measured or simulated terminal airflow |
| `damper_position` | Measurement | real | % | read | Actual/modelled damper position |
| `heating_status` | Status | boolean | — | read | Reheat/heating is active, if fitted |
| `cooling_status` | Status | boolean | — | read | Cooling demand/state, if modeled |
| `low_airflow_alarm` | Alarm | boolean | — | read | Airflow below configured criterion |
| `temperature_deviation_alarm` | Alarm | boolean | — | read | Zone temperature outside configured alarm band |

## Optional reheat variant

A VAV terminal with a reheat coil may add:
- `reheat_valve_position_setpoint` — real, %, read/write;
- `reheat_valve_position_feedback` — real, %, read;
- `reheat_output_status` — Boolean, read.

These points are optional because not all VAV terminals include reheat.

## Behavior notes

- The terminal typically modulates its damper to regulate airflow according to the active control sequence.
- Minimum and maximum airflow setpoints must be validated so minimum does not exceed maximum.
- Zone temperature control may reset airflow demand and/or enable reheat depending on the selected VAV type and sequence.
- `damper_position` is feedback/measurement, not automatically the same as a supervisory command. The controller may calculate the damper output internally.
- A VAV is a terminal unit; it does not replace the AHU that supplies conditioned air.

## Relationships

- `receives_supply_air_from` → AHU-101
- `serves` → ZONE-101 (zone is a contextual entity, not one of the seven equipment templates)
