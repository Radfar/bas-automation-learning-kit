# AHU/VAV Modbus TCP Register Map — Teaching Draft v0.3

## Status and compatibility

**Status:** Detailed design baseline; verify library behavior and implementation before deployment.  
**Endpoint:** `127.0.0.1:5020`, Unit ID `1`.  
**Protocol:** Modbus TCP.  
**System:** AHU-101 and VAV-101 initially; register blocks are reserved for later VAV terminals.

This revision preserves every previously assigned address from the v0.2 draft and adds points only in unused address ranges. The legacy point is immutable:

- `AHU-101.supply_air_temperature`
- FC04, offset 0, conventional reference 30001
- Existing wire value is a positive UINT16; raw / 10 = °F
- Existing Node-RED flow reads the raw value as an integer and divides by 10
- Existing PostgreSQL history remains in °F

Do not change the legacy data type, address, scaling, point name, historian unit, or existing rows.

This is an educational allocation, not a manufacturer's register map or a production interface.

> **Executable-lab implementation note:** the Python AHU/DDC simulator currently implements a deliberately smaller, approved 48-register FC04 block. Its active offsets 0-23 and quality offsets 24-47 are documented in [the AHU virtual-lab README](../../simulations/hvac-virtual-ddc/README.md). That executable map is the source of truth when testing the current simulator. The broader FC01/FC02/FC03/FC04 allocation below remains a future system-design draft; its FC04 offsets must not be assumed to match the currently running 48-register simulator. The legacy SAT at FC04 offset 0 remains UINT16 °F x 10 in both.


## 1. Addressing, units and encoding rules

- Tables show conventional reference notation and zero-based protocol offsets. Most libraries expect the zero-based offset.
- Modbus registers are 16-bit words.
- SI is the internal process/DDC engineering basis. The Modbus wire units below are explicit North American customary units for the initial learning interface.
- The protocol adapter converts wire values to/from SI. Node-RED converts new points to canonical SI before historian insertion.
- The existing SAT point is the exception: keep its established wire and historian representation in °F.
- Temperature points other than the legacy SAT use signed INT16 two's-complement, raw = °F × 10.
- Pressure points marked signed use signed INT16 two's-complement.
- Unsigned analog values use UINT16 and the stated scale.
- Percent values use UINT16, raw = % × 10.
- Validate finite values, range, enum and quality before encoding/after decoding. Never wrap an out-of-range value.
- Reserved or disabled addresses are not writable merely because they appear in a table.

Conversions at the protocol boundary:
- °F to °C: `(°F - 32) × 5 / 9`
- CFM to m³/s: `CFM / 2118.88`
- in. w.c. to Pa: `in. w.c. × 249.0889`

Use consistent conversion functions and unit metadata. Do not scatter conversion constants through controller logic.

## 2. Coils — FC01 read / FC05 or FC15 write

These are supervisory requests only. They are not direct controller outputs.

| Reference | Offset | Canonical point | Behavior | Status |
|---|---:|---|---|---|
| 00001 | 0 | `AHU.ahu_enable_request` | Maintained master enable/inhibit | Implement |
| 00002 | 1 | `AHU.reset_request` | Momentary rising-edge request; pulse ON then OFF | Implement |
| 00003 | 2 | `AHU.cooling_enable_request` | Maintained cooling permission request | Implement |
| 00004 | 3 | `AHU.manual_mode_request` | Reserved; reject writes until manual-mode semantics are implemented | Disabled |

Function codes:
- FC01 — Read Coils
- FC05 — Write Single Coil
- FC15 — Write Multiple Coils

The client must pulse reset ON then OFF. The controller consumes one rising edge; a held-ON request must not repeatedly reset alarms.

The AHU enable request is a master permission, not a fan start output. Effective fan demand is determined by the resolved mode and local permissives. See [command semantics](../08-hvac-engineering-design/AHU-VAV-command-semantics.md).

## 3. Discrete Inputs — FC02 read-only

Offsets 0–11 are retained from v0.2.

| Reference | Offset | Canonical point | Meaning |
|---|---:|---|---|
| 10001 | 0 | `AHU.supply_fan_run_output` | DDC BO to virtual VFD run input |
| 10002 | 1 | `AHU.fan_running_status` | Simulated VFD running feedback |
| 10003 | 2 | `AHU.fan_fault_status` | VFD/fan fault summary |
| 10004 | 3 | `AHU.freeze_protection_active` | FS-101 simulated protective input |
| 10005 | 4 | `AHU.smoke_shutdown_active` | SD-101 simulated external shutdown input |
| 10006 | 5 | `AHU.fan_fail_to_start_alarm` | Fan proof timeout alarm |
| 10007 | 6 | `AHU.filter_dirty_alarm` | Filter service alarm |
| 10008 | 7 | `AHU.general_alarm_active` | General AHU alarm |
| 10009 | 8 | `AHU.cooling_enabled_status` | DDC cooling sequence enabled |
| 10010 | 9 | `AHU.occupied_status` | Effective occupied state |
| 10011 | 10 | `AHU.pressure_loop_active` | Duct static-pressure loop active |
| 10012 | 11 | `AHU.temperature_loop_active` | SAT loop active |
| 10013 | 12 | `AHU.high_static_pressure_trip` | PSH-101 high-static protective contact |
| 10014 | 13 | `AHU.supply_airflow_proof` | AFS-101 independent airflow proof; optional |
| 10015 | 14 | `AHU.outdoor_airflow_low_alarm` | AFMS-101 below minimum airflow after delay |
| 10016 | 15 | `AHU.preheat_sequence_active` | Preheat sequence currently active |
| 10017 | 16 | `AHU.relief_control_active` | Conditional relief/building-pressure loop active |
| 10018 | 17 | `AHU.critical_sensor_fault` | Critical AHU sensor quality/range fault |
| 10101 | 100 | `VAV-101.occupied_status` | Local effective zone occupancy |
| 10102 | 101 | `VAV-101.low_airflow_alarm` | Terminal airflow below active target/limit after delay |
| 10103 | 102 | `VAV-101.zone_temperature_deviation_alarm` | Zone temperature deviation after configured delay |
| 10104 | 103 | `VAV-101.reheat_active` | Local reheat sequence active |
| 10105 | 104 | `VAV-101.controller_fault` | Local VAV controller/actuator simulation fault |

Function code: FC02 — Read Discrete Inputs.

Do not expose protective inputs as supervisory writable coils. Fault injection is performed through a local development/test interface. VFD running status, AFS airflow proof and duct static pressure are separate concepts.

## 4. Input Registers — FC04 read-only measurements and controller values

### 4.1 AHU-101 legacy and existing allocation

Offsets 0–15 are retained. The legacy offset 0 representation is specifically UINT16 to match the existing simulator/client/history.

| Reference | Offset | Canonical point | Wire type / encoding | Wire unit |
|---|---:|---|---|---|
| 30001 | 0 | `AHU.supply_air_temperature` | UINT16, raw = °F × 10; legacy immutable | °F |
| 30002 | 1 | `AHU.return_air_temperature` | INT16, raw = °F × 10 | °F |
| 30003 | 2 | `AHU.outdoor_air_temperature` | INT16, raw = °F × 10 | °F |
| 30004 | 3 | `AHU.mixed_air_temperature` | INT16, raw = °F × 10 | °F |
| 30005 | 4 | `AHU.duct_static_pressure` | UINT16, raw = in. w.c. × 1000 | in. w.c. |
| 30006 | 5 | `AHU.filter_differential_pressure` | UINT16, raw = in. w.c. × 1000 | in. w.c. |
| 30007 | 6 | `AHU.fan_speed_command` | UINT16, raw = % × 10 | % |
| 30008 | 7 | `AHU.fan_speed_feedback` | UINT16, raw = % × 10 | % |
| 30009 | 8 | `AHU.fan_frequency_feedback` | UINT16, raw = Hz × 10 | Hz |
| 30010 | 9 | `AHU.cooling_valve_command` | UINT16, raw = % × 10 | % |
| 30011 | 10 | `AHU.cooling_valve_position_feedback` | UINT16, raw = % × 10 | % |
| 30012 | 11 | `AHU.outdoor_air_damper_position` | UINT16, raw = % × 10 | % |
| 30013 | 12 | `AHU.return_air_damper_position` | UINT16, raw = % × 10 | % |
| 30014 | 13 | `AHU.supply_airflow` | UINT16, integer CFM | CFM |
| 30015 | 14 | `AHU.fan_motor_current` | UINT16, raw = A × 10 | A |
| 30016 | 15 | `AHU.operating_mode` | UINT16 enum; resolved controller state | — |

Resolved operating-mode enum:
- 0 = OFF
- 1 = UNOCCUPIED
- 2 = OCCUPIED
- 3 = WARMUP (reserved future)
- 4 = COOLDOWN (reserved future)
- 5 = SETUP (reserved future)
- 6 = SETBACK (reserved future)
- 7 = STANDBY (initial profile maps normal fan demand to OFF)

### 4.2 Additional AHU-101 measurements and outputs

| Reference | Offset | Canonical point | Wire type / encoding | Wire unit |
|---|---:|---|---|---|
| 30017 | 16 | `AHU.preheat_leaving_air_temperature` | INT16, raw = °F × 10 | °F |
| 30018 | 17 | `AHU.cooling_leaving_air_temperature` | INT16, raw = °F × 10 | °F |
| 30019 | 18 | `AHU.outdoor_airflow` | UINT16, integer CFM | CFM |
| 30020 | 19 | `AHU.outdoor_air_damper_command` | UINT16, raw = % × 10 | % |
| 30021 | 20 | `AHU.return_air_damper_command` | UINT16, raw = % × 10 | % |
| 30022 | 21 | `AHU.relief_damper_command` | UINT16, raw = % × 10 | % |
| 30023 | 22 | `AHU.relief_damper_position_feedback` | UINT16, raw = % × 10 | % |
| 30024 | 23 | `AHU.preheat_valve_command` | UINT16, raw = % × 10 | % |
| 30025 | 24 | `AHU.preheat_valve_position_feedback` | UINT16, raw = % × 10 | % |
| 30026 | 25 | `AHU.building_differential_pressure` | INT16, raw = in. w.c. × 1000 | in. w.c. |

Offset 25 is conditional and is valid only if the building-pressure measurement/control option is enabled. Do not substitute an invented zero value for an uninstalled/disabled point; publish a suitable quality state in the client application.

### 4.3 VAV-101 measurements and controller values

Offsets 100–106 are retained from the earlier reserved block. New points extend that block.

| Reference | Offset | Canonical point | Wire type / encoding | Wire unit |
|---|---:|---|---|---|
| 30101 | 100 | `VAV-101.zone_temperature` | INT16, raw = °F × 10 | °F |
| 30102 | 101 | `VAV-101.active_airflow_setpoint` | UINT16, integer CFM | CFM |
| 30103 | 102 | `VAV-101.airflow` | UINT16, integer CFM | CFM |
| 30104 | 103 | `VAV-101.damper_output_command` | UINT16, raw = % × 10 | % |
| 30105 | 104 | `VAV-101.damper_position_feedback` | UINT16, raw = % × 10 | % |
| 30106 | 105 | `VAV-101.reheat_valve_command` | UINT16, raw = % × 10 | % |
| 30107 | 106 | `VAV-101.discharge_air_temperature` | INT16, raw = °F × 10 | °F |
| 30108 | 107 | `VAV-101.reheat_valve_position_feedback` | UINT16, raw = % × 10 | % |
| 30109 | 108 | `VAV-101.heating_demand` | UINT16, raw = % × 10 | % |
| 30110 | 109 | `VAV-101.cooling_demand` | UINT16, raw = % × 10 | % |

For VAV-102 through VAV-104, allocate equivalent 10-register blocks at offsets 120, 140 and 160 respectively, preserving the same point order. Their use is reserved until those terminal instances are implemented.

Function code: FC04 — Read Input Registers.

## 5. Holding Registers — FC03 read / FC06 or FC16 write

Holding registers contain supervisory setpoints/requests. The DDC validates all writes against configured bounds and feature-enable state.

### 5.1 AHU-101

| Reference | Offset | Canonical point | Wire encoding | Wire unit / enum | Status |
|---|---:|---|---|---|---|
| 40001 | 0 | `AHU.supply_air_temperature_setpoint` | INT16, °F × 10 | °F | RW |
| 40002 | 1 | `AHU.duct_static_pressure_setpoint` | UINT16, in. w.c. × 1000 | in. w.c. | RW |
| 40003 | 2 | `AHU.filter_dirty_alarm_threshold` | UINT16, in. w.c. × 1000 | in. w.c. | Reserved/disabled pending airflow-normalized alarm strategy |
| 40004 | 3 | `AHU.fan_speed_manual_reference` | UINT16, % × 10 | % | Reserved/disabled; manual mode not implemented |
| 40005 | 4 | `AHU.operating_mode_request` | UINT16 enum | 0 AUTO; 1 UNOCCUPIED; 2 OCCUPIED; 3 STANDBY | RW |
| 40006 | 5 | `AHU.minimum_outdoor_airflow_setpoint` | UINT16, integer CFM | CFM | RW only when AFMS control enabled |
| 40007 | 6 | `AHU.building_pressure_setpoint` | INT16, in. w.c. × 1000 | in. w.c. | Conditional RW only when PDT-103 relief strategy enabled |

### 5.2 VAV-101

| Reference | Offset | Canonical point | Wire encoding | Wire unit | Status |
|---|---:|---|---|---|---|
| 40101 | 100 | `VAV-101.zone_temperature_setpoint` | INT16, °F × 10 | °F | RW |
| 40102 | 101 | `VAV-101.minimum_airflow_setpoint` | UINT16, integer CFM | CFM | RW within configured commissioned bounds |
| 40103 | 102 | `VAV-101.maximum_airflow_setpoint` | UINT16, integer CFM | CFM | RW within configured commissioned bounds |

For VAV-102 through VAV-104, reserve equivalent three-register blocks at offsets 120, 140 and 160. Do not expose them as active writable points until the corresponding VAV exists.

Function codes:
- FC03 — Read Holding Registers
- FC06 — Write Single Holding Register
- FC16 — Write Multiple Holding Registers

The first implementation should enable only the AHU setpoints required for the implemented loops. Outdoor-airflow and building-pressure setpoints are enabled only after their associated process/control functions are implemented. Reserved registers must reject writes.

## 6. Command, output and feedback rules

- FC01/FC03 contain supervisory requests and setpoints.
- FC02/FC04 are read-only to supervisory clients.
- Controller outputs and simulated equipment feedback are not writable by the HMI.
- `AHU.ahu_enable_request` is a master permission, not a direct fan start command.
- `AHU.operating_mode_request` is distinct from resolved `AHU.operating_mode`.
- Local DDC interlocks take priority over supervisory requests.
- A successful Modbus write proves protocol acceptance only; it does not prove DDC grant or equipment operation.
- Fault injection is performed locally by the simulator/test harness, not by writing protective input points over Modbus.

## 7. Data quality, freshness and historian behavior

Modbus values alone do not carry the full quality/timestamp model. The server and clients maintain application-layer timestamps and quality.

Required quality states:
- GOOD
- STALE
- COMMUNICATION_LOST
- SENSOR_FAULT
- OUT_OF_RANGE
- DISABLED / NOT_INSTALLED (for conditional points)

A client must not keep presenting an old value as live after communication loss. Node-RED must not insert a new GOOD sample when a poll fails, a value is invalid, or the point is disabled.

Historian unit policy:
- Existing `AHU-101.supply_air_temperature` samples remain in `degF`.
- New points are converted by Node-RED to their canonical SI units before insertion (for example `degC`, `Pa`, `m3/s`, `A`, `Hz`, `%`).
- Every inserted sample carries the matching explicit unit.
- Do not alter, migrate destructively, or rewrite existing rows in `automation_platform.public.point_history`.

Node.js live polling must not also write the same samples to PostgreSQL. Node-RED remains the designated historian writer for this stream.

## 8. Verification and acceptance

Before declaring this map implemented:

1. Verify the Python Modbus library supports the required coils, discrete inputs, input registers and holding registers.
2. Regression-test FC04 offset 0 against the existing simulator and Node-RED flow; raw values and degF history must remain identical.
3. Test FC02/FC04 reads, including the expanded AHU and VAV blocks.
4. Test FC01/FC03 reads and approved FC05/FC06 writes.
5. Verify rejected writes to read-only areas, reserved addresses, disabled features and out-of-range values.
6. Verify enum validation and reset rising-edge behavior.
7. Test signed temperature and signed building-pressure encoding, including negative values.
8. Test SI conversion against known reference calculations.
9. Confirm Node-RED inserts new points in canonical SI units without duplicate samples or destructive schema changes.
10. Confirm Node.js live values and write acknowledgements distinguish request, DDC state, output and feedback.
11. Confirm communication loss/stale quality is visible and never logged as a new GOOD sample.

## 9. Related specifications

- [AHU/VAV Command Semantics](../08-hvac-engineering-design/AHU-VAV-command-semantics.md)
- [AHU/VAV Controller Interface](../08-hvac-engineering-design/AHU-VAV-controller-interface.md)
- [AHU/VAV Point and I/O Schedule](../08-hvac-engineering-design/AHU-VAV-point-and-io-schedule.md)
- [AHU-101 Virtual System Design](../08-hvac-engineering-design/AHU-101-virtual-system-design.md)
- [AHU-101 DDC Control Sequence](../08-hvac-engineering-design/AHU-101-DDC-control-sequence.md)
- [AHU/VAV Alarm and Fault Matrix](../08-hvac-engineering-design/AHU-VAV-alarm-and-fault-matrix.md)
