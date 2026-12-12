# AHU/VAV Supervisory Command Semantics

## Status

**Status:** Detailed design baseline for the virtual lab.  
**Applies to:** AHU-101 and VAV-101 initially; the same VAV contract applies to VAV-102 through VAV-104.

This document defines the meaning and precedence of supervisory requests. It does not define safety-rated behavior for real equipment.

## 1. Command classes

| Class | Example | Owner | Writable by HMI? | Meaning |
|---|---|---|---|---|
| Master enable/inhibit | AHU enable request | BAS supervisor requests; AHU DDC decides | Yes | Permission for normal scheduled operation; not a direct fan output |
| Operating mode request | Auto / Occupied / Unoccupied / Standby | BAS supervisor requests; AHU DDC resolves | Yes | Selects schedule/mode intent |
| Equipment enable | Cooling enable request | BAS supervisor requests; AHU DDC sequences | Yes | Permits the cooling sequence, subject to mode and interlocks |
| Setpoint | SAT SP, duct static SP, zone temperature SP | BAS supervisor writes; local DDC controls | Yes, within limits | Target value, not an actuator command |
| Momentary reset | Reset request | BAS supervisor requests; local DDC validates | Yes | Requests reset of eligible latched alarms |
| Controller output | Fan run output, valve/damper command | Local DDC | No | Result of local sequence/control |
| Feedback/status | VFD running, airflow, valve position | Simulated device/process | No | Reports modeled response |
| Protective input | Smoke shutdown, freezestat, high-static trip | External protective interface / simulation input | No | Inhibits or overrides normal operation |
| Alarm | Fan fail, sensor fault, low airflow | Local DDC | No | Derived abnormal condition |

A successful protocol write means only that the protocol layer accepted the request. The HMI must display the resulting DDC state separately.

## 2. AHU mode and enable precedence

### 2.1 Operating mode request

Holding Register 40005 / offset 4 is named `AHU.operating_mode_request` and uses this enum:

| Value | Mode | Definition |
|---:|---|---|
| 0 | AUTO | Follow the runtime's configured simulated schedule |
| 1 | UNOCCUPIED | Explicit unoccupied request |
| 2 | OCCUPIED | Explicit occupied request |
| 3 | STANDBY | Standby request; initially treated as unoccupied for fan scheduling |

The resolved mode is a read-only controller state exposed as `AHU.operating_mode`. It is not the same point as the supervisory request.

In the initial profile, AUTO resolves to OFF, UNOCCUPIED or OCCUPIED according to the simulated schedule; STANDBY resolves to the read-only STANDBY state but has no normal fan demand. The resolved-state enum uses 0 OFF, 1 UNOCCUPIED, 2 OCCUPIED, 3 WARMUP, 4 COOLDOWN, 5 SETUP, 6 SETBACK and 7 STANDBY. Reserved modes must not be reported as active until implemented.

In AUTO, the simulated schedule supplies the effective occupancy state. The first lab schedule must be configurable and deterministic (for example, a test profile can hold OCCUPIED continuously); do not rely on the computer's wall-clock schedule unless explicitly configured.

### 2.2 Master AHU enable request

Coil 00001 / offset 0 is `AHU.ahu_enable_request`. It is a master supervisory enable/inhibit:

- OFF: normal AHU operation is inhibited, regardless of occupancy mode.
- ON: the AHU DDC may operate according to the resolved mode and local permissives.
- It does not directly energize the fan output.
- It does not bypass smoke, freeze, high-static, VFD-fault, or sensor-fault handling.

The HMI should label this control **AHU Enable** or **AHU System Enable**, not **Fan Start**.

### 2.3 Initial fan-demand truth table

| AHU enable request | Resolved mode | Normal fan demand |
|---|---|---|
| OFF | Any | OFF |
| ON | OCCUPIED | ON, if permissives are healthy |
| ON | UNOCCUPIED | OFF in the initial lab profile |
| ON | STANDBY | OFF in the initial lab profile |
| ON | AUTO | Determined by simulated schedule; if schedule resolves OCCUPIED, ON |

Freeze-protection or other approved protective behavior is evaluated separately and may override normal demand according to the teaching scenario. The above table describes normal comfort/ventilation demand only.

## 3. AHU start/stop sequence

1. Resolve the requested operating mode.
2. Calculate normal fan demand from master enable and resolved mode.
3. Evaluate all protective inputs and equipment permissives.
4. If normal demand is ON and no blocking condition exists, execute the configured start sequence.
5. Assert `AHU.supply_fan_run_output`; this is the DDC's BO to the virtual VFD.
6. Ramp the fan model toward the current VFD speed reference.
7. Monitor VFD running feedback and optional independent airflow proof using separate timers/statuses.
8. If required proof is not received within its configured timeout, or is lost beyond its separate configured loss delay after a successful start, latch the fan-fail alarm, remove the run output and inhibit automatic restart.
9. On normal stop, remove the run output and allow the fan process model to ramp down.
10. Publish command, output, feedback, mode, permissive and alarm states independently.

The initial lab can use VFD running status as the primary start proof. AFS-101 remains a separately modeled optional independent airflow-proof input; do not imply that VFD status proves airflow.

## 4. Protective-condition priority

The virtual DDC evaluates the following conditions ahead of normal requests. The priority is a software teaching hierarchy, not a real fire/life-safety cause-and-effect matrix.

1. External smoke shutdown input (SD-101): inhibit/stop normal fan operation and report the active interface.
2. Freezestat trip (FS-101): apply the configured freeze-protection teaching response, including fan inhibition, outdoor-air closure and preheat protective output where modeled.
3. High-static limit (PSH-101): stop/inhibit fan operation and latch the high-static alarm until the input clears and an authorized reset is accepted.
4. VFD fault: inhibit/stop fan operation and report drive fault.
5. Critical sensor fault: disable the affected control loop and use only its documented fallback; do not continue PID integration using invalid PV.
6. Normal AHU enable/mode requests and comfort-control loops.

If multiple conditions occur, all active conditions remain visible; clearing a higher-priority condition must not silently clear other alarms.

**Important:** In an actual building, fire alarm and freeze-protection actions are governed by approved hardwired circuits, code, the fire/life-safety design, device fail positions and the AHJ. This software hierarchy is only for simulation.

## 5. Reset semantics

Coil 00002 / offset 1 is `AHU.reset_request`:

- Momentary request; the client writes ON and then OFF.
- The DDC detects the rising edge once.
- A reset is accepted only when the associated resettable fault cause has cleared.
- Reset does not bypass an active interlock, restore AHU enable, or force equipment to run.
- A held-ON coil must not repeatedly reset alarms; the client must return it to OFF.
- The HMI reports reset accepted/rejected and the remaining active alarm conditions.

The initial implementation should support reset for latched fan-fail, VFD-fault simulation and high-static trip after their causes clear. Smoke and freezestat reset authority is not exposed as a normal supervisory reset unless the approved simulated device/reset model explicitly supports it.

## 6. Cooling enable and SAT setpoint

- Coil 00003 / offset 2 is `AHU.cooling_enable_request`.
- OFF prevents cooling-valve demand even if SAT is above setpoint.
- ON permits the AHU DDC to run the SAT cooling loop when the fan is proven and the sequence permits cooling.
- Holding Register 40001 / offset 0 is the SAT setpoint.
- The DDC validates the setpoint against configured minimum/maximum bounds before accepting it.
- The HMI shows requested setpoint, accepted setpoint, measured SAT and cooling-valve output separately.

The initial lab does not implement dehumidification control or a full economizer/chilled-water plant sequence.

## 7. VAV supervisory commands

Each VAV controller retains local authority over its airflow loop and damper.

The supervisor may write:
- Zone temperature setpoint.
- Minimum airflow limit.
- Maximum airflow limit.
- Optional occupancy override only after its timeout, cancellation and priority behavior are specified.

The supervisor must not directly write damper position or reheat-valve output in the automatic operating mode. Local VAV logic calculates active airflow demand and modulates the actuator.

For VAV-101, the local controller:
1. Resolves zone occupancy.
2. Applies configured zone temperature setpoint and deadband.
3. Determines heating/cooling demand.
4. Calculates an active airflow setpoint within minimum/maximum limits.
5. Controls primary airflow with the local damper loop.
6. Sequences optional reheat only when enabled and permitted by the selected terminal sequence.

## 8. Write validation and HMI behavior

The Modbus adapter must reject:
- Writes to FC02/FC04 read-only areas.
- Unknown or reserved addresses.
- Unsupported mode enum values.
- NaN/infinite or out-of-range engineering values after decoding.
- Writes to disabled features (manual fan mode, unimplemented reheat override, or unselected building-pressure control).

The HMI must distinguish at least:
- Requested value.
- Accepted/current setpoint.
- Effective mode.
- Controller output.
- Equipment feedback.
- Active permissive/interlock.
- Alarm and data quality.

Never present a successful write acknowledgement as proof of physical operation.

## 9. Related specifications

- [Architecture Decision Record](architecture-decision-record.md)
- [AHU DDC Control Sequence](AHU-101-DDC-control-sequence.md)
- [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md)
- [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md)
- [Modbus TCP Register Map](../../02-modbus-tcp/hvac-ahuvav-register-map.md)
