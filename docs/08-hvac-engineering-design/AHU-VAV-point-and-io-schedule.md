# AHU/VAV Point and Virtual I/O Schedule

## Status

**Status:** Detailed teaching point schedule; values requiring project design inputs remain configurable/TBD.  
**Equipment:** AHU-101, VAV-101 initially; template supports VAV-102 through VAV-104.  
**Internal units:** SI.  
**Initial HMI units:** °F, CFM, in. w.c.  
**Protocol:** Modbus TCP supervisory map defined separately.

This schedule distinguishes field-style I/O, controller state, supervisory requests, controller outputs, equipment feedback and alarms. A point may be simulated in software without implying that a physical device has been selected.

## 1. Point categories and naming

| Category | Meaning | Example |
|---|---|---|
| AI | Analog input measurement to a local controller | TT-104 supply-air temperature |
| AO | Analog output from a local controller | CHWV-101 cooling-valve command |
| BI | Binary input/status to a local controller | FS-101 freezestat trip |
| BO | Binary output from a local controller | VFD-101 run command |
| AV / BV | Internal analog/binary controller value | Active airflow setpoint, effective occupancy |
| Supervisory request | BAS command intent, not a physical output | AHU enable request |
| Alarm | Derived abnormal condition | Fan fail to start |

Use stable equipment IDs and lowercase snake_case point names. Keep instrument tags (TT-104) distinct from canonical point identifiers (AHU.supply_air_temperature).

## 2. AHU-101 analog inputs and measurements

| Tag / source | Canonical point | Controller owner | Internal type / unit | Purpose | Modbus exposure |
|---|---|---|---|---|---|
| TT-101 | `AHU.outdoor_air_temperature` | AHU DDC | float °C | Outdoor-air condition, mixing and economizer inputs | FC04 |
| TT-102 | `AHU.return_air_temperature` | AHU DDC | float °C | Return-air condition | FC04 |
| TT-103 | `AHU.mixed_air_temperature` | AHU DDC | float °C | Mixing performance and low-limit monitoring | FC04 |
| TT-104 | `AHU.supply_air_temperature` | AHU DDC | float °C internally; legacy wire/history °F | SAT control PV and HMI trend | FC04 legacy offset 0 |
| TT-105 | `AHU.preheat_leaving_air_temperature` | AHU DDC | float °C | Preheat performance / low-limit monitoring | FC04 |
| TT-106 | `AHU.cooling_leaving_air_temperature` | AHU DDC | float °C | Cooling-coil performance monitoring | FC04 |
| PDT-101 | `AHU.filter_differential_pressure` | AHU DDC | float Pa | Filter loading / maintenance alarm | FC04 |
| PDT-102 | `AHU.duct_static_pressure` | AHU DDC | float Pa | Supply fan pressure-loop PV | FC04 |
| AFMS-101 | `AHU.outdoor_airflow` | AHU DDC | float m³/s | Minimum outdoor-airflow control PV | FC04 |
| PDT-103 | `AHU.building_differential_pressure` | AHU DDC, conditional | float Pa | Building pressure monitoring/relief control if selected | FC04, conditional |
| VFD-101 | `AHU.fan_frequency_feedback` | AHU DDC | float Hz | Drive frequency feedback | FC04 |
| VFD-101 | `AHU.fan_speed_feedback` | AHU DDC | float % | Drive speed feedback | FC04 |
| VFD-101 | `AHU.fan_motor_current` | AHU DDC | float A | Drive/motor monitoring | FC04 |

The legacy SAT wire value is maintained exactly as the existing project implements it: FC04 offset 0 / reference 30001, raw positive UINT16 value divided by 10 gives °F. The internal controller value is converted to °C. Do not reinterpret or rewrite existing historian samples.

## 3. AHU-101 binary inputs and protective interfaces

| Tag / source | Canonical point | Type | Meaning | Design / simulation note |
|---|---|---|---|---|
| VFD-101 | `AHU.fan_running_status` | BI | Drive reports running | Not proof of actual airflow |
| VFD-101 | `AHU.fan_fault_status` | BI | Drive fault summary | Local DDC inhibits normal fan command |
| FS-101 | `AHU.freeze_protection_active` | BI | Freezestat trip | Hardwired protective concept; software input is simulated |
| SD-101 | `AHU.smoke_shutdown_active` | BI | External smoke/fire shutdown status | Fire/life-safety system owns the real cause/effect |
| PSH-101 | `AHU.high_static_pressure_trip` | BI | Independent high-static limit contact | Protective input; setpoint and reset TBD by design |
| AFS-101 | `AHU.supply_airflow_proof` | BI | Optional independent airflow proof | Separate from VFD run status and duct static pressure |
| Internal diagnostic | `AHU.critical_sensor_fault` | BV | One or more critical AHU sensors invalid | Derived by DDC from point quality/range checks |

Do not expose these inputs as supervisory writable Modbus coils. Simulated fault injection is performed through a local development/test interface, not by writing to the operational point map.

## 4. AHU-101 analog outputs and binary outputs

| Device | Canonical point | Type | Internal unit | Purpose |
|---|---|---|---|---|
| VFD-101 | `AHU.supply_fan_run_output` | BO | bool | Maintained VFD run command |
| VFD-101 | `AHU.fan_speed_command` | AO | % | Duct static-pressure PID output |
| CHWV-101 | `AHU.cooling_valve_command` | AO | % | SAT cooling PID output |
| HWV-101 | `AHU.preheat_valve_command` | AO | % | Preheat/low-limit sequence output |
| OA damper actuator | `AHU.outdoor_air_damper_command` | AO | % | Minimum ventilation / later economizer |
| RA damper actuator | `AHU.return_air_damper_command` | AO | % | Mixing-box coordination |
| Relief damper actuator | `AHU.relief_damper_command` | AO | % | Conditional building-pressure relief control |

The virtual process model generates actuator position feedback separately, with configurable actuator travel/ramp and fault behavior. If a selected actuator has no independent position feedback, the HMI must label the displayed position as modeled position rather than measured feedback.

## 5. AHU controller values, modes and alarms

| Canonical point | Type / unit | Meaning |
|---|---|---|
| `AHU.operating_mode_request` | enum | BAS supervisory request: AUTO, UNOCCUPIED, OCCUPIED, STANDBY |
| `AHU.operating_mode` | enum | Resolved DDC mode |
| `AHU.occupied_status` | bool | Effective occupied state |
| `AHU.ahu_enable_request` | bool | Master supervisory enable/inhibit |
| `AHU.cooling_enable_request` | bool | Cooling sequence permission request |
| `AHU.duct_static_pressure_setpoint` | float Pa | Active pressure-loop setpoint |
| `AHU.supply_air_temperature_setpoint` | float °C | Active SAT setpoint |
| `AHU.minimum_outdoor_airflow_setpoint` | float m³/s | Minimum ventilation target; project design input |
| `AHU.pressure_loop_active` | bool | Pressure loop enabled and valid |
| `AHU.temperature_loop_active` | bool | SAT loop enabled and valid |
| `AHU.outdoor_airflow_loop_active` | bool | AFMS-based ventilation loop enabled |
| `AHU.fan_fail_to_start_alarm` | bool | Required start proof not received |
| `AHU.high_static_pressure_alarm` | bool | PSH-101 trip / high-static condition |
| `AHU.filter_dirty_alarm` | bool | Filter service condition |
| `AHU.outdoor_airflow_low_alarm` | bool | Measured OA flow below active minimum after delay |
| `AHU.freeze_protection_alarm` | bool | Freezestat trip |
| `AHU.smoke_shutdown_alarm` | bool | Smoke shutdown interface active |
| `AHU.general_alarm_active` | bool | Summary of active AHU alarms |

Filter alarm logic must account for airflow dependence and selected filter data. Do not enable a fixed threshold until a simulation threshold is explicitly configured and labelled as a teaching parameter.

## 6. VAV-101 local terminal inputs

| Tag / source | Canonical point | Type / internal unit | Purpose |
|---|---|---|---|
| Zone sensor | `VAV-101.zone_temperature` | float °C | Zone temperature input |
| Airflow pickup | `VAV-101.airflow` | float m³/s | Measured terminal airflow |
| Airflow pickup | `VAV-101.airflow_sensor_differential_pressure` | float Pa | Optional raw pickup differential pressure for teaching |
| Zone occupancy | `VAV-101.occupied_status` | bool | Local effective occupancy input |
| Damper actuator | `VAV-101.damper_position_feedback` | float % | Modeled terminal damper position |
| Reheat actuator | `VAV-101.reheat_valve_position_feedback` | float % | Optional modeled reheat valve position |
| Discharge sensor | `VAV-101.discharge_air_temperature` | float °C | Optional terminal discharge temperature |

The airflow pickup calculation uses a configurable terminal calibration/flow coefficient. Do not invent a manufacturer-specific K-factor. In the first simulation, a direct configurable airflow response may be used, with the measurement principle documented.

## 7. VAV-101 local outputs and controller values

| Canonical point | Type / internal unit | Owner | Meaning |
|---|---|---|---|
| `VAV-101.damper_output_command` | float % | VAV DDC | Local airflow PID output |
| `VAV-101.reheat_valve_command` | float % | VAV DDC | Local zone heating output; optional |
| `VAV-101.zone_temperature_setpoint` | float °C | VAV DDC target; supervisory adjustable | Zone comfort target |
| `VAV-101.minimum_airflow_setpoint` | float m³/s | VAV DDC configuration | Configured minimum airflow |
| `VAV-101.maximum_airflow_setpoint` | float m³/s | VAV DDC configuration | Configured maximum airflow |
| `VAV-101.active_airflow_setpoint` | float m³/s | VAV DDC | Calculated local airflow target |
| `VAV-101.heating_demand` | float % | VAV DDC | Normalized zone heating demand |
| `VAV-101.cooling_demand` | float % | VAV DDC | Normalized zone cooling demand |
| `VAV-101.effective_mode` | enum | VAV DDC | OFF, UNOCCUPIED, OCCUPIED, HEATING, COOLING |
| `VAV-101.low_airflow_alarm` | bool | VAV DDC | Airflow below active target/limit after configured delay |
| `VAV-101.zone_temperature_deviation_alarm` | bool | VAV DDC | Zone temperature outside configured deadband/delay |
| `VAV-101.sensor_fault` | bool | VAV DDC | Invalid or stale local sensor |
| `VAV-101.controller_fault` | bool | VAV DDC | Internal controller or actuator simulation fault |

The first VAV control implementation should use a single-duct pressure-independent airflow loop. Reheat is a separate optional increment; do not make reheat mandatory for the first airflow-control test.

## 8. Modbus address allocation summary

The full raw encoding is defined in [the Modbus register map](../../02-modbus-tcp/hvac-ahuvav-register-map.md). This summary is for point ownership and address allocation; the map is authoritative for wire scaling.

### 8.1 Existing AHU FC04 allocation — preserve

| FC04 offset | Reference | Point |
|---:|---:|---|
| 0 | 30001 | `AHU.supply_air_temperature` — immutable legacy point |
| 1–15 | 30002–30016 | Existing draft AHU measurements/status values; retain addresses |

### 8.2 New AHU FC04 allocation

| FC04 offset | Reference | Point |
|---:|---:|---|
| 16 | 30017 | `AHU.preheat_leaving_air_temperature` |
| 17 | 30018 | `AHU.cooling_leaving_air_temperature` |
| 18 | 30019 | `AHU.outdoor_airflow` |
| 19 | 30020 | `AHU.outdoor_air_damper_command` |
| 20 | 30021 | `AHU.return_air_damper_command` |
| 21 | 30022 | `AHU.relief_damper_command` |
| 22 | 30023 | `AHU.relief_damper_position_feedback` |
| 23 | 30024 | `AHU.preheat_valve_command` |
| 24 | 30025 | `AHU.preheat_valve_position_feedback` |
| 25 | 30026 | `AHU.building_differential_pressure` (conditional) |

### 8.3 VAV-101 FC04 allocation — existing reserved block plus extensions

| FC04 offset | Reference | Point |
|---:|---:|---|
| 100 | 30101 | `VAV-101.zone_temperature` |
| 101 | 30102 | `VAV-101.active_airflow_setpoint` |
| 102 | 30103 | `VAV-101.airflow` |
| 103 | 30104 | `VAV-101.damper_output_command` |
| 104 | 30105 | `VAV-101.damper_position_feedback` |
| 105 | 30106 | `VAV-101.reheat_valve_command` |
| 106 | 30107 | `VAV-101.discharge_air_temperature` |
| 107 | 30108 | `VAV-101.reheat_valve_position_feedback` |
| 108 | 30109 | `VAV-101.heating_demand` |
| 109 | 30110 | `VAV-101.cooling_demand` |

### 8.4 Holding register additions

| Offset | Reference | Point | Access |
|---:|---:|---|---|
| 5 | 40006 | `AHU.minimum_outdoor_airflow_setpoint` | RW, only when AFMS control is enabled |
| 6 | 40007 | `AHU.building_pressure_setpoint` | RW, conditional on selected building-pressure strategy |
| 100 | 40101 | `VAV-101.zone_temperature_setpoint` | RW |
| 101 | 40102 | `VAV-101.minimum_airflow_setpoint` | RW within commissioned/configured bounds |
| 102 | 40103 | `VAV-101.maximum_airflow_setpoint` | RW within commissioned/configured bounds |

### 8.5 Discrete input additions

| FC02 offset | Reference | Point |
|---:|---:|---|
| 12 | 10013 | `AHU.high_static_pressure_trip` |
| 13 | 10014 | `AHU.supply_airflow_proof` (if AFS-101 selected) |
| 14 | 10015 | `AHU.outdoor_airflow_low_alarm` |
| 15 | 10016 | `AHU.preheat_sequence_active` |
| 16 | 10017 | `AHU.relief_control_active` |
| 17 | 10018 | `AHU.critical_sensor_fault` |
| 100 | 10101 | `VAV-101.occupied_status` |
| 101 | 10102 | `VAV-101.low_airflow_alarm` |
| 102 | 10103 | `VAV-101.zone_temperature_deviation_alarm` |
| 103 | 10104 | `VAV-101.reheat_active` |
| 104 | 10105 | `VAV-101.controller_fault` |

The existing FC02 offsets 0–11 are retained. The existing smoke and freeze status points remain at their current offsets in the Modbus map.

## 9. Point quality and historian policy

Every sample must carry:
- equipment ID;
- canonical point name;
- value;
- explicit unit;
- quality;
- source protocol;
- source timestamp or acquisition timestamp.

Required quality states: GOOD, STALE, COMMUNICATION_LOST, SENSOR_FAULT and OUT_OF_RANGE.

For the existing `AHU-101.supply_air_temperature` historian stream, continue writing °F to preserve the established series. New point samples are stored in the canonical SI unit documented above. The Node-RED flow must perform per-point conversion and validation before insert. Never write a failed read as a new GOOD sample.

## 10. Parameters that remain TBD

The following values must be supplied as named simulation configuration parameters and must not be hidden as unexplained constants:
- Fan base frequency, acceleration/deceleration rate, and proof timeout.
- Fan and duct response coefficients.
- Duct static-pressure setpoint and allowed operating limits.
- SAT setpoint, allowed range, and thermal response constants.
- Filter resistance model and dirty-filter alarm strategy.
- Minimum outdoor airflow and AFMS measurement range/accuracy.
- Damper actuator travel times and fail positions.
- Preheat enable/low-limit setpoint and valve protective position.
- Relief/building-pressure setpoint and limits, if selected.
- VAV minimum/maximum airflow, zone temperature setpoint/deadband, zone thermal time constant and load.
- Airflow sensor calibration/flow coefficient.
- Alarm thresholds, delays, latching and reset behavior.

## 11. Related specifications

- [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md)
- [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md)
- [AHU-101 DDC Control Sequence](AHU-101-DDC-control-sequence.md)
- [AHU/VAV Alarm and Fault Matrix](AHU-VAV-alarm-and-fault-matrix.md)
- [AHU-101 Virtual System Design](AHU-101-virtual-system-design.md)
- [Modbus TCP Register Map](../../02-modbus-tcp/hvac-ahuvav-register-map.md)
