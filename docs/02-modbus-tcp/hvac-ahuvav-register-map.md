# AHU/VAV Modbus TCP Register Map — Teaching Draft

## Purpose

This is the first protocol mapping for the laptop-only AHU/VAV exercise. It maps selected canonical points to Modbus TCP data areas while preserving their engineering meaning and command behavior.

**This is an educational register allocation, not a manufacturer's register map or a final production interface.** Confirm the address convention, data representation and server behavior against the selected controller/runtime before implementing it.

## Client/server roles

- Modbus TCP server: the virtual DDC controller (CODESYS runtime in the primary lab).
- Modbus TCP client: the Node.js Web HMI/SCADA.
- Optional second client: a Modbus diagnostic utility for reading/writing test points.

The server owns the controller logic. The HMI writes supervisory requests and setpoints; it does not directly drive the simulated physical outputs.

## 1. Coils — read/write Boolean requests

| Reference | Zero-based offset | Canonical point | Behavior | Description |
|---|---:|---|---|---|
| 00001 | 0 | `AHU.ahu_enable_request` | Maintained | ON requests AHU operation; OFF removes the request |
| 00002 | 1 | `AHU.reset_request` | Momentary | Pulse ON, then return OFF; controller consumes rising edge |
| 00003 | 2 | `VAV.occupancy_override_request` | Momentary | Simulated local pushbutton event; controller starts override timer |

Function codes:
- FC01 — Read Coils
- FC05 — Write Single Coil
- FC15 — Write Multiple Coils

For the momentary requests, the lab client writes ON and then OFF. Use a configurable pulse width (250 ms for the initial lab) and confirm that the controller scan detects the rising edge. This is a lab implementation choice, not a universal HVAC pulse duration. Never leave a momentary request stuck ON.

## 2. Discrete Inputs — read-only Boolean status and controller outputs

| Reference | Zero-based offset | Canonical point | Description |
|---|---:|---|---|
| 10001 | 0 | `AHU.supply_fan_run_output` | State of the controller's maintained DO/run output |
| 10002 | 1 | `AHU.fan_running_status` | VFD running status / fan proof |
| 10003 | 2 | `AHU.fan_fault_status` | Fan or drive fault |
| 10004 | 3 | `VAV.occupied_status` | Effective occupied state after schedule/override |
| 10005 | 4 | `VAV.occupancy_override_active` | Temporary override timer is active |
| 10006 | 5 | `VAV.heating_status` | Reheat active, if fitted |

Function code:
- FC02 — Read Discrete Inputs

The controller output and equipment feedback are deliberately separate. For example, 10001 may be ON while 10002 remains OFF during a failed-start condition.

## 3. Input Registers — read-only analog values and diagnostics

All values in this table are unsigned 16-bit integers after scaling, except the operating-mode code. The teaching ranges are chosen to fit the 16-bit representation.

| Reference | Offset | Canonical point | Unit | Encoding |
|---|---:|---|---|---|
| 30001 | 0 | `AHU.operating_mode` | enum | 0=unoccupied, 1=occupied, 2=warmup, 3=cooldown, 4=setup, 5=setback |
| 30002 | 1 | `AHU.supply_air_temperature` | °F | value × 10 |
| 30003 | 2 | `AHU.return_air_temperature` | °F | value × 10 |
| 30004 | 3 | `AHU.supply_air_pressure` | in. w.c. | value × 1000 |
| 30005 | 4 | `AHU.fan_speed_feedback` | % | value × 10 |
| 30006 | 5 | `AHU.supply_airflow` | CFM | integer CFM |
| 30007 | 6 | `VAV.zone_temperature` | °F | value × 10 |
| 30008 | 7 | `VAV.airflow_setpoint` | CFM | integer CFM |
| 30009 | 8 | `VAV.airflow` | CFM | integer CFM |
| 30010 | 9 | `VAV.damper_output_command` | % | value × 10 |
| 30011 | 10 | `VAV.damper_position_feedback` | % | value × 10 |
| 30012 | 11 | `VAV.discharge_air_temperature` | °F | value × 10; optional reheat variant |

Function code:
- FC04 — Read Input Registers

For example, 72.5°F is transmitted as integer 725 and displayed as 72.5°F by dividing by 10. A duct static pressure of 0.65 in. w.c. is transmitted as 650 when multiplied by 1000.

## 4. Holding Registers — read/write setpoints

| Reference | Offset | Canonical point | Unit | Encoding |
|---|---:|---|---|---|
| 40001 | 0 | `AHU.supply_air_temperature_setpoint` | °F | value × 10 |
| 40002 | 1 | `AHU.supply_air_pressure_setpoint` | in. w.c. | value × 1000 |
| 40003 | 2 | `VAV.zone_temperature_setpoint` | °F | value × 10 |
| 40004 | 3 | `VAV.minimum_airflow_setpoint` | CFM | integer CFM |
| 40005 | 4 | `VAV.maximum_airflow_setpoint` | CFM | integer CFM |

Function codes:
- FC03 — Read Holding Registers
- FC06 — Write Single Holding Register
- FC16 — Write Multiple Holding Registers

Validate setpoint limits in the controller. In particular, minimum VAV airflow must not exceed maximum airflow.

## 5. Full signal path: AHU start

```text
Operator enables AHU in Web HMI
  -> FC05 writes Coil 00001 = ON
  -> DDC controller receives maintained enable request
  -> controller checks operating mode, HOA, permissives and safeties
  -> controller sets supply_fan_run_output = ON
  -> virtual DO / VFD run input becomes ON
  -> simulated fan starts
  -> VFD running feedback becomes ON
  -> Discrete Input 10002 becomes ON
  -> Web HMI displays FAN RUNNING
```

If the run feedback does not become ON before the proof timer expires, the controller raises a fan-fail-to-start alarm. The Modbus write may have succeeded even though the fan did not start.

## 6. Full signal path: VAV damper modulation

```text
Zone temperature changes
  -> VAV controller calculates active airflow setpoint
  -> airflow controller compares CFM setpoint with measured CFM
  -> controller changes damper output command
  -> simulated AO / actuator position changes
  -> virtual airflow changes
  -> airflow feedback is updated
  -> Input Registers 30008 and 30009 show target and measured CFM
  -> Web HMI trends airflow and damper position
```

The BAS writes the airflow limits and zone temperature setpoint. It does not directly write the local damper actuator output in the normal pressure-independent control exercise.

## 7. Addressing and implementation notes

- Reference notation such as 00001/10001/30001/40001 is conventional. Many libraries use the zero-based offsets shown in the tables.
- The function code determines the data area; do not prepend a reference prefix to the raw protocol offset unless the library explicitly requires it.
- The initial map uses 16-bit values. If a later point requires a 32-bit float, document register order, byte order, signedness and scaling explicitly.
- The map uses integer scaling for analog values to keep the first exercise focused. A production integration must follow the actual device's register representation.
- The server should reject writes to read-only feedback and controller-output points.
- Do not let the HMI and a second client issue conflicting writes to the same maintained command during an exercise.
