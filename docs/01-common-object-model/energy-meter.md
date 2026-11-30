# Energy Meter — EM-101

## Purpose

EM-101 represents an electrical power/energy meter used for monitoring an electrical feeder or distribution point.

## Base points

| Point | Category | Type | Unit | External direction | Meaning |
|---|---|---|---|---|---|
| `voltage` | Measurement | real | V | read | RMS voltage; phase/line basis must be stated by the implementation |
| `current` | Measurement | real | A | read | RMS current; phase or aggregate basis must be stated |
| `frequency` | Measurement | real | Hz | read | Supply frequency |
| `active_power` | Measurement | real | kW | read | Active power |
| `power_factor` | Measurement | real | — | read | Power factor |
| `active_energy_import` | Measurement | real | kWh | read | Accumulated imported active energy |
| `demand` | Measurement | real | kW | read | Demand value; averaging/window method is implementation-specific |
| `communication_status` | Status | enum | — | read | Online, stale or unavailable state |
| `meter_fault` | Status/alarm | boolean | — | read | Meter/device fault summary, if available |

## Variant-dependent measurements

Three-phase meters may expose phase-specific voltage/current, reactive power, apparent power, power factor per phase, export energy, maximum demand, power quality and harmonics. These are extensions, not mandatory points in the base model.

## Behavior notes

- State whether voltage/current values are phase, line-to-line, line-to-neutral or aggregate values.
- State whether energy is import, export or net energy.
- Power factor is dimensionless; it is not a percentage.
- Demand depends on the meter's configured integration window and calculation method.
- The meter is a monitoring device in this model. Remote configuration and reset operations are intentionally excluded from the initial scope.

## Relationships

- `monitors` → configured electrical feeder or distribution point.
- The monitored feeder may supply AHU-101, P-101/VFD-101 or another load, depending on the exercise.
