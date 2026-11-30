# Tank — T-101

## Purpose

T-101 represents a vessel or storage tank used to demonstrate continuous process measurement, threshold detection, alarms and level-based control.

## Base points

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `level` | Measurement | real | % | read | Current level as percentage of configured usable span |
| `low_level_setpoint` | Setpoint | real | % | read_write | Low-level threshold used by the selected control/alarm strategy |
| `high_level_setpoint` | Setpoint | real | % | read_write | High-level threshold used by the selected control/alarm strategy |
| `low_level_status` | Status | boolean | — | read | Level is at/below configured low threshold |
| `high_level_status` | Status | boolean | — | read | Level is at/above configured high threshold |
| `low_level_alarm` | Alarm | boolean | — | read | Low-level alarm condition |
| `high_level_alarm` | Alarm | boolean | — | read | High-level alarm condition |
| `temperature` | Measurement | real | °C | read | Liquid temperature; optional point |

## Behavior notes

- The percentage is relative to the tank's configured usable measurement span; it is not a volume unless tank geometry and calibration are defined.
- Low/high thresholds must be validated so low is less than high.
- Hysteresis and alarm delay are control/alarm configuration, not implied by the point names.
- The tank itself does not issue pump commands in this model; a controller uses tank level and other conditions to determine demand.

## Relationships

- P-101 `takes_suction_from` → T-101 in the example process topology.
