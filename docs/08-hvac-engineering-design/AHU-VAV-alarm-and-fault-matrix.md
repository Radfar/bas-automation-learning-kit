# AHU/VAV Alarm and Fault Matrix

## Status

**Status:** Virtual-lab alarm design baseline.  
**Scope:** AHU-101 and VAV-101 initially.  
**Important:** Severity groupings below are for the learning HMI only. They are not a real-building alarm priority schedule or a fire/life-safety cause-and-effect matrix.

## 1. Alarm design rules

- An alarm is derived from a condition; do not confuse a raw status input with an alarm.
- Show the source point, equipment, active state, first-occurrence timestamp, current quality and acknowledgement state.
- Acknowledgement does not clear an active condition.
- Reset clears only eligible latched conditions after the cause has cleared.
- A reset command never overrides an active interlock or forces equipment to run.
- Use named configurable delays and thresholds. No real design thresholds are assumed in this learning document.
- Preserve all simultaneously active alarms; a summary alarm must not hide the underlying alarm.
- A communication failure or stale sensor is not a normal zero measurement.
- Alarm history and historian samples are separate concepts. Alarm transitions should be recorded as events in the application layer when the event model is implemented.

## 2. Learning severity groups

| Group | HMI label | Intended use |
|---|---|---|
| A | Critical / Protective Interface | Simulated protective input active or major equipment shutdown |
| B | High / Equipment Unavailable | Equipment cannot perform its intended function |
| C | Medium / Process Deviation | Process variable outside configured operating condition |
| D | Low / Maintenance or Advisory | Service indication or non-immediate maintenance condition |

These labels organize the simulator exercises only. Real alarm priorities require owner requirements, risk review, applicable standards and project-specific commissioning.

## 3. AHU-101 alarm matrix

| Alarm / condition | Source | Group | Latching | Simulated response | Reset / clear rule |
|---|---|---|---|---|---|
| Smoke shutdown active | SD-101 BI | A | Follows external interface state; retain event | Inhibit/stop normal fan operation; show external shutdown | Clears when external input clears; no BAS override |
| Freezestat trip | FS-101 BI | A | Follows simulated freezestat behavior | Apply configured freeze response: fan inhibit/stop, OA protective position, preheat protective output | Cause must clear; reset authority follows simulated device policy |
| High static trip | PSH-101 BI | A | Yes | Stop/inhibit fan; disable pressure loop | Cause clear plus accepted reset |
| VFD fault | VFD-101 BI | B | Yes in initial lab | Inhibit/stop fan; disable dependent loops | VFD fault clear plus accepted reset |
| Fan fail to start / proof lost | VFD running feedback and optional AFS proof | B | Yes | Remove run output per teaching sequence; inhibit automatic restart | Fan stopped, blocking causes clear, and accepted reset |
| Duct static-pressure sensor fault | PDT-102 quality/range | B/C | Active while bad; event retained | Disable pressure PID, prevent windup, use configured fallback and alarm | GOOD valid PV restored; reset only if configured as latched |
| Supply-air temperature sensor fault | TT-104 quality/range | B/C | Active while bad; event retained | Disable SAT PID and cooling demand; apply configured fallback | GOOD valid PV restored |
| Filter service | PDT-101 plus configured strategy | D | Non-latching by default | Maintenance indication; no automatic fan shutdown | Clears when modeled pressure/airflow criterion returns below reset threshold |
| Outdoor airflow low | AFMS-101 versus active minimum | C | Non-latching by default | Alarm after configured delay; ventilation loop continues corrective action if valid | Flow recovers above configured reset threshold for clear delay |
| AFMS sensor fault | AFMS-101 quality/range | B/C | Active while bad | Disable OA airflow PID; apply configured fallback damper strategy | Valid GOOD measurement restored |
| Preheat sensor/actuator fault | TT-105 / HWV-101 feedback if modeled | B/C | Configuration-dependent | Disable affected loop or use configured safe state; alarm | Cause clears; reset if latched |
| Building pressure fault | PDT-103, conditional | C | Active while bad | Disable relief PID; move relief damper to configured fallback | Valid GOOD measurement restored |
| Relief actuator deviation | Command vs feedback, conditional | C | Configurable | Alarm and stop closed-loop correction if feedback invalid | Feedback returns within configured deviation/debounce |
| General AHU alarm | Derived summary | Summary | Follows source alarms | No independent control action | Clears when all contributing alarms clear |

## 4. VAV-101 alarm matrix

| Alarm / condition | Source | Group | Latching | Simulated response | Reset / clear rule |
|---|---|---|---|---|---|
| Airflow sensor fault | Terminal airflow input quality/range | B | Active while bad | Disable airflow PID; apply configured damper fallback; keep alarm visible | Valid GOOD airflow restored |
| Low airflow | Measured airflow vs active SP/minimum | C | Non-latching by default | Alarm after configured delay; local controller continues only if PV is valid | Airflow recovers above reset threshold for clear delay |
| Zone temperature sensor fault | Zone sensor quality/range | B/C | Active while bad | Disable zone demand calculation based on invalid temperature; use configured local fallback | Valid GOOD temperature restored |
| Zone temperature deviation | Zone temperature vs occupied target/deadband | C | Non-latching by default | Alarm after configured occupied-mode delay | Temperature returns within reset band for clear delay |
| Damper actuator fault | Command vs modeled position feedback | B/C | Configurable | Mark airflow control degraded; local fallback | Feedback deviation clears or fault reset accepted |
| Reheat actuator fault | Reheat command vs feedback, when implemented | C | Configurable | Disable reheat output or use configured fallback; maintain local airflow control if valid | Cause clears and reset accepted if latched |
| AHU supply unavailable/stale | AHU-to-VAV snapshot | C | Active while stale/unavailable | Local VAV loop remains autonomous; HMI reports supply data unavailable | Fresh valid AHU snapshot received |
| VAV controller fault | Controller runtime/diagnostic | B | Yes if latched | Set configured terminal fallback and alarm | Cause clear plus reset where applicable |

## 5. Quality states versus alarms

Point quality and alarm state are not interchangeable.

| Quality state | Meaning | Example |
|---|---|---|
| GOOD | Valid, fresh value | TT-104 updating within expected interval |
| STALE | Value has not updated within configured freshness limit | AFMS value frozen due to no new sample |
| COMMUNICATION_LOST | Client/server or device path unavailable | Modbus server unavailable |
| SENSOR_FAULT | Device or simulated sensor fault | Out-of-range sensor diagnostic |
| OUT_OF_RANGE | Numeric value violates configured physical/simulation range | Negative airflow or impossible damper position |
| DISABLED / NOT_INSTALLED | Point is not active in the selected simulation profile | PDT-103 when relief pressure control is not selected |

An alarm may be generated from a quality transition (for example, critical sensor fault), but quality must remain separately visible to clients and historian logic.

## 6. Required alarm metadata

Each alarm/event record should include:
- Stable alarm ID.
- Equipment ID and source point.
- Alarm text and severity group.
- Active/inactive state.
- First active timestamp and last transition timestamp.
- Acknowledged state and acknowledgement user/context if implemented.
- Latched state.
- Clear/reset eligibility.
- Current source point quality.
- Optional operator note.

Do not change the existing `public.point_history` table to store alarm events. A separate event table or event stream may be designed later after the historian requirements are reviewed.

## 7. Required verification tests

- Each simulated fault activates only its intended alarm(s).
- Summary alarms follow underlying active alarms.
- Acknowledgement does not clear the condition.
- Reset while the cause is active is rejected.
- Reset after cause clears resets only the eligible latched alarm.
- A protective input cannot be overridden by an HMI enable request.
- Stale/invalid values do not create new GOOD historian samples.
- Conditional points marked DISABLED/NOT_INSTALLED are not presented as healthy live measurements.
- Simultaneous alarms remain independently visible.
- Alarm clear delay/hysteresis prevents rapid chattering where configured.

## 8. Related specifications

- [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md)
- [AHU-101 DDC Control Sequence](AHU-101-DDC-control-sequence.md)
- [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md)
- [AHU/VAV Virtual Process Model](AHU-VAV-virtual-process-model.md)
