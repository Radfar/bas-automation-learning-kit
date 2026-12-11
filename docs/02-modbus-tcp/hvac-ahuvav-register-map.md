# AHU/VAV Modbus TCP Register Map — Teaching Draft v0.2

## Status and compatibility

**Status:** Proposed map for the expanded Python virtual DDC; validate against the server implementation before coding.  
**Endpoint:** `127.0.0.1:5020`, Unit ID `1`.  
**Protocol:** Modbus TCP.

This revision preserves the existing Milestone 1 point without changing its address or raw representation:

- `AHU-101.supply_air_temperature`
- FC04, Input Register offset 0, conventional reference 30001
- raw register / 10 = °F
- existing positive-temperature values remain unchanged (for example raw 552 = 55.2 °F).

The prior teaching draft assigned operating mode to offset 0. That assignment is superseded by this revision to preserve the working simulator, client test and historian pipeline.

This is an educational allocation, not a manufacturer's register map or a production interface. The process model and DDC use SI internally. This register map defines protocol wire representations; the Modbus adapter converts them to/from internal SI values. The initial HMI displays North American customary HVAC units. The future HMI unit-preference setting will convert values for display only. New historian points should be stored in their documented canonical SI units, while the existing legacy supply-air-temperature historian stream remains in °F.

## 1. Addressing rules

- Tables show conventional reference notation and zero-based protocol offsets.
- Function code selects the Modbus data area. Most client libraries expect the zero-based offset, not the reference number.
- All register values are 16-bit words.
- Unless stated otherwise, analog values use unsigned integer scaling.
- Temperature registers use signed 16-bit two's-complement representation, scaled by 10. For positive temperatures, the raw value is identical to the existing unsigned interpretation. Negative values are encoded as the signed integer's 16-bit two's-complement word.
- Values must be range-checked before encoding and after decoding.
- Do not silently change a point's engineering unit or scaling.

## 2. Coils — FC01 read / FC05 or FC15 write

These are supervisory requests. The DDC validates them and applies local sequencing and permissives.

| Reference | Offset | Canonical point | Behavior | Access / meaning |
|---|---:|---|---|---|
| 00001 | 0 | `AHU.ahu_enable_request` | Maintained | Read/write; request AHU operation |
| 00002 | 1 | `AHU.reset_request` | Momentary | Write request; pulse ON then OFF; controller consumes rising edge |
| 00003 | 2 | `AHU.cooling_enable_request` | Maintained | Read/write; permit cooling sequence |
| 00004 | 3 | `AHU.manual_mode_request` | Maintained | Optional future exercise; not required in first implementation |

Function codes:
- FC01 — Read Coils
- FC05 — Write Single Coil
- FC15 — Write Multiple Coils

For a momentary request, the client must pulse ON then OFF. The initial lab pulse width is configurable (250 ms is a starting test value, not a universal HVAC requirement). Never leave a momentary request stuck ON.

## 3. Discrete Inputs — FC02 read-only

These represent controller outputs, equipment feedback, local inputs and alarm states. They are not writable by the supervisory client.

| Reference | Offset | Canonical point | Meaning |
|---|---:|---|---|
| 10001 | 0 | `AHU.supply_fan_run_output` | DDC maintained output to virtual VFD run input |
| 10002 | 1 | `AHU.fan_running_status` | Simulated VFD running feedback |
| 10003 | 2 | `AHU.fan_fault_status` | VFD/fan fault summary |
| 10004 | 3 | `AHU.freeze_protection_active` | Simulated freeze-protection input/status |
| 10005 | 4 | `AHU.smoke_shutdown_active` | Simulated external smoke-shutdown input/status |
| 10006 | 5 | `AHU.fan_fail_to_start_alarm` | Fan proof timeout alarm |
| 10007 | 6 | `AHU.filter_dirty_alarm` | Filter service alarm |
| 10008 | 7 | `AHU.general_alarm_active` | General AHU alarm |
| 10009 | 8 | `AHU.cooling_enabled_status` | DDC cooling sequence enabled |
| 10010 | 9 | `AHU.occupied_status` | Effective occupied state |
| 10011 | 10 | `AHU.pressure_loop_active` | Duct static-pressure loop active |
| 10012 | 11 | `AHU.temperature_loop_active` | Supply-air temperature loop active |

Function code: FC02 — Read Discrete Inputs.

A controller run output ON with running feedback OFF is a valid failed-start test condition. Do not collapse output and feedback into one point.

## 4. Input Registers — FC04 read-only measurements and controller values

### 4.1 AHU-101

| Reference | Offset | Canonical point | Type / encoding | Unit |
|---|---:|---|---|---|
| 30001 | 0 | `AHU.supply_air_temperature` | INT16, raw = °F × 10 | °F |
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
| 30016 | 15 | `AHU.operating_mode` | UINT16 enum | — |

Operating-mode enum:
- 0 = OFF
- 1 = UNOCCUPIED
- 2 = OCCUPIED
- 3 = WARMUP
- 4 = COOLDOWN
- 5 = SETUP
- 6 = SETBACK

### 4.2 VAV-101 (reserved for Stage 1C)

| Reference | Offset | Canonical point | Type / encoding | Unit |
|---|---:|---|---|---|
| 30101 | 100 | `VAV-101.zone_temperature` | INT16, raw = °F × 10 | °F |
| 30102 | 101 | `VAV-101.airflow_setpoint` | UINT16, integer CFM | CFM |
| 30103 | 102 | `VAV-101.airflow` | UINT16, integer CFM | CFM |
| 30104 | 103 | `VAV-101.damper_output_command` | UINT16, raw = % × 10 | % |
| 30105 | 104 | `VAV-101.damper_position_feedback` | UINT16, raw = % × 10 | % |
| 30106 | 105 | `VAV-101.reheat_valve_command` | UINT16, raw = % × 10 | % |
| 30107 | 106 | `VAV-101.discharge_air_temperature` | INT16, raw = °F × 10 | °F |

These offsets are reserved for the later VAV stage. They are not part of the first AHU expansion.

Function code: FC04 — Read Input Registers.

## 5. Holding Registers — FC03 read / FC06 or FC16 write

These are supervisory setpoints and configuration values. The DDC must validate every write against configured limits.

| Reference | Offset | Canonical point | Encoding | Unit |
|---|---:|---|---|---|
| 40001 | 0 | `AHU.supply_air_temperature_setpoint` | °F × 10 | °F |
| 40002 | 1 | `AHU.duct_static_pressure_setpoint` | in. w.c. × 1000 | in. w.c. |
| 40003 | 2 | `AHU.filter_dirty_alarm_threshold` | in. w.c. × 1000 | in. w.c. |
| 40004 | 3 | `AHU.fan_speed_manual_reference` | % × 10; reserved for manual-mode exercise | % |
| 40005 | 4 | `AHU.occupied_mode_request` | UINT16 enum | — |

Occupied-mode request enum:
- 0 = UNOCCUPIED
- 1 = OCCUPIED
- 2 = STANDBY

The first implementation should expose only the setpoints needed for the automatic control exercises. Manual speed reference and configurable alarm thresholds may remain disabled until their operating semantics are implemented and tested.

Function codes:
- FC03 — Read Holding Registers
- FC06 — Write Single Holding Register
- FC16 — Write Multiple Holding Registers

## 6. Data quality and communication behavior

Modbus register values alone do not fully describe quality or freshness. The DDC/server and clients must maintain timestamps and quality metadata in their application layer.

At minimum, distinguish:
- GOOD/current;
- STALE;
- COMMUNICATION_LOST / unavailable;
- SENSOR_FAULT;
- OUT_OF_RANGE.

A client must not keep presenting an old value as live after communication loss. Node-RED must not insert a new GOOD historian sample when a Modbus poll fails or returns invalid data.

## 7. Access and control rules

- FC02 and FC04 areas are read-only to supervisory clients.
- Only explicitly listed coils and holding registers may be written.
- The server validates type, range and enum values.
- Controller outputs and equipment feedback are never direct supervisory write targets.
- Local DDC interlocks take priority over supervisory requests.
- A successful Modbus write does not prove that the controller granted the request or the equipment operated.
- Do not connect this teaching map to live building equipment.

## 8. Implementation and acceptance

Before declaring this map implemented:
1. Confirm the Python Modbus library supports the required coils, discrete inputs, input registers and holding registers.
2. Verify offset 0 still returns the legacy supply-air temperature value.
3. Test FC02, FC04, FC01 and FC03 reads.
4. Test approved writes to the enable request and setpoints.
5. Verify rejected writes to read-only areas and out-of-range values.
6. Confirm command/output/feedback separation during normal start and failed-start tests.
7. Confirm Node-RED scaling and PostgreSQL insertion without changing the existing history table.
8. Confirm Node.js live display and command handling against the same interface.

## 9. Related specifications

- [AHU-101 Virtual System Design](../08-hvac-engineering-design/AHU-101-virtual-system-design.md)
- [AHU-101 DDC Control Sequence](../08-hvac-engineering-design/AHU-101-DDC-control-sequence.md)
- [Canonical Data Model](../01-common-object-model/canonical-data-model.md)
