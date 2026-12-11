# AHU-101 and VAV DDC Control Sequence — Virtual Lab

## Document status

**Status:** Detailed control-sequence baseline for the virtual lab.  
**Equipment:** AHU-101 and VAV-101 initially; the VAV sequence is reusable for VAV-102 through VAV-104.  
**Related references:** [Engineering Sequence of Operation](AHU-101-sequence-of-operation.md), [Command Semantics](AHU-VAV-command-semantics.md), [Controller Interface](AHU-VAV-controller-interface.md), [Virtual Process Model](AHU-VAV-virtual-process-model.md).

This document defines software behavior for the learning simulator. It is not a construction sequence, safety-rated logic, fire/life-safety sequence or real-equipment commissioning instruction.

## 1. Control ownership

### AHU-101 DDC

Owns:
- Operating mode resolution and master enable evaluation.
- AHU permissives and fan start/stop sequence.
- VFD run output, fan proof and fan-fail alarm.
- Supply-duct static-pressure PID and VFD speed reference.
- Supply-air temperature PID and chilled-water cooling valve.
- Minimum outdoor-airflow control using AFMS-101 when enabled.
- Outdoor/return damper coordination.
- Preheat/low-limit sequence when configured.
- Conditional relief-damper/building-pressure control.
- AHU alarms, latching and reset handling.

### Each VAV terminal DDC

Owns:
- Local zone temperature and occupancy state.
- Zone heating/cooling demand.
- Active airflow setpoint within local minimum/maximum limits.
- Pressure-independent airflow PID and terminal damper output.
- Optional local reheat sequence.
- Local sensor/actuator faults and zone alarms.

### BAS supervisor and clients

- Node.js SCADA provides operator controls, graphics, alarms and live values.
- Node-RED performs independent acquisition, validation and historian insertion.
- Neither client executes fast control loops.
- Controller-to-controller coordination uses the internal software interface, not Modbus polling.

## 2. Execution and control-cycle requirements

Separate the Python implementation into:
- `process_model`: fan, duct, mixing box, filter, coils, dampers, terminal airflow and zone response.
- `ddc_controller`: AHU and per-terminal VAV sequences, PID calculations, permissives and alarms.
- `virtual_io`: AI/AO/BI/BO values, quality and local fault injection.
- `modbus_interface`: point mapping, encoding, decoding and write validation.
- `runtime`: deterministic cyclic execution and immutable snapshot publication.

Use a monotonic clock. The control period and maximum integration step are configurable. Log missed cycles and prevent a long scheduler pause from causing one oversized process-model integration step.

Recommended logical cycle:
1. Acquire process measurements and simulated external inputs.
2. Validate point range, freshness and quality.
3. Resolve AHU and VAV operating modes.
4. Calculate AHU and VAV controller outputs from the current input snapshot.
5. Apply outputs to the virtual process model.
6. Advance the process model by the bounded time step.
7. Publish a consistent snapshot for Modbus and client applications.

The exact one-cycle ordering must be deterministic and tested. Avoid controller objects directly mutating another controller's state.

## 3. AHU operating mode and master enable

Use the [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md) as the authoritative definition.

- `ahu_enable_request` is the master supervisory enable/inhibit.
- `operating_mode_request` selects AUTO, UNOCCUPIED, OCCUPIED or STANDBY.
- AUTO follows a deterministic configurable simulated schedule.
- Resolved `operating_mode` is read-only controller state.
- In the initial profile, OCCUPIED requests normal fan operation; UNOCCUPIED and STANDBY do not request normal fan operation.
- Master enable OFF inhibits normal operation regardless of mode.
- Protective inputs and local permissives override normal demand.

WARMUP, COOLDOWN, SETUP and SETBACK are reserved for later stages. Do not report a mode as implemented until its sequence and tests exist.

## 4. AHU start, run and stop sequence

### 4.1 Start permissives

Before starting, evaluate:
- Master AHU enable and resolved operating mode.
- Smoke shutdown input.
- Freezestat input.
- High-static protective input.
- VFD fault status.
- Critical sensor quality required for the selected control sequence.
- Required actuator/process availability as configured.

If any blocking condition is active, keep the fan run output OFF, publish the blocking reason and maintain the relevant alarm.

### 4.2 Start

1. Determine normal fan demand from enable and resolved mode.
2. If demand is ON and permissives are healthy, command the OA/RA dampers to their configured start positions. Do not assume a universal position; it is a simulation configuration parameter.
3. Initialize the fan speed reference to its configured start/minimum value.
4. Assert `supply_fan_run_output` to the virtual VFD.
5. Ramp fan speed according to the configured drive acceleration rate.
6. Monitor VFD running feedback. If AFS-101 is selected as an additional independent proof, monitor it separately.
7. When required proof is received, mark the fan proven and enable the pressure loop.
8. Enable the outdoor-airflow loop when the fan and AFMS measurement are valid.
9. Enable the SAT loop when the fan is proven, the SAT sensor is valid and cooling is permitted.

VFD running status is not the same as airflow proof. Do not combine these points.

### 4.3 Failed start

- Start the configurable proof timer when the run output is asserted.
- If the required proof does not arrive before timeout, remove the run output according to the teaching response, latch `fan_fail_to_start_alarm`, and inhibit automatic restart.
- Require the cause to clear and a valid reset request before clearing the latched alarm.
- Keep the run output, VFD status, airflow proof and alarm separate in the HMI and historian.

### 4.4 Normal stop

- When normal fan demand becomes OFF, disable the pressure and SAT loops using their defined inactive behavior.
- Remove the run output and allow the fan model to decelerate.
- Move OA/RA/relief dampers and valves to their configured shutdown positions.
- Do not assume all valves/dampers fail closed or open; fail positions are configuration inputs tied to the selected teaching scenario.
- Preserve active alarms and quality states.

## 5. Supply-duct static-pressure control

- PV: PDT-102 measured duct static pressure (internal Pa).
- SP: supervisory setpoint converted from the Modbus wire unit to Pa.
- Output: VFD speed reference (0–100%).
- Enable only after the fan is proven and PDT-102 quality is GOOD.
- The PID output is limited to configured minimum and maximum speed.
- Verify control action: pressure below SP must increase speed reference; pressure above SP must reduce it.
- Disable/reset or track the integrator when the fan stops.
- On bad/stale PV, freeze or reset integral action, raise a sensor alarm and apply the configured fallback. Do not continue controlling on an invalid value.

The initial pressure loop uses a fixed operator-adjustable setpoint. VAV trim-and-respond reset based on terminal pressure requests is a later enhancement. The VAV-to-AHU demand interface is defined now so that the later strategy does not require redesign.

## 6. Supply-air temperature and cooling-coil control

- PV: TT-104 supply-air temperature.
- SP: active AHU SAT setpoint.
- Output: CHWV-101 cooling-valve command.
- Enable only when the fan is proven, TT-104 is valid, cooling enable is ON and the operating sequence permits cooling.
- When SAT is above the cooling setpoint, cooling demand increases.
- Valve command is limited to the configured 0–100% range.
- The virtual cooling coil has thermal lag; valve movement must not change SAT instantaneously.
- Valve command and modeled position feedback remain separate.
- On sensor fault, disable the affected PID, prevent integral windup, raise an alarm and apply the configured safe teaching state.
- Cooling enable OFF forces the cooling demand to its configured inactive state.

The initial SAT loop is a sensible-temperature teaching loop. It does not implement latent-load/dehumidification control or a full chilled-water plant sequence.

## 7. Outdoor-air ventilation and OA/RA damper control

When the AFMS-based ventilation option is enabled:

1. The AHU DDC requires valid AFMS-101 airflow feedback and a proven fan.
2. The active minimum outdoor-airflow setpoint is supplied by approved configuration or supervisory setpoint.
3. The OA damper loop modulates the OA damper to maintain the measured minimum outdoor airflow.
4. The RA damper follows the configured mixing-box coordination strategy.
5. If measured outdoor airflow remains below the active minimum for the configured delay, raise `outdoor_airflow_low_alarm`.
6. If AFMS quality becomes invalid/stale, disable the airflow PID, raise a sensor alarm and apply the documented fallback damper position/strategy.
7. Economizer logic is a later enhancement and must not be inferred merely from the presence of outdoor-air temperature.

The initial model does not calculate code-required ventilation from occupancy, zone area or ventilation effectiveness. Minimum airflow, alarm thresholds, damper limits and timing remain explicit configuration inputs.

## 8. Filter differential-pressure monitoring

- PDT-101 measures pressure drop across the filter bank.
- Trend the measurement and relate it to total airflow.
- The virtual filter model increases pressure drop with airflow and a configurable resistance factor.
- A dirty-filter test increases the resistance factor.
- The maintenance alarm uses a configured teaching threshold or airflow-normalized rule.
- Do not shut down the fan solely for a dirty-filter maintenance alarm unless a separate approved teaching scenario explicitly requires it.
- Do not claim a simulated threshold is a manufacturer's final resistance.

## 9. Preheat and freeze-protection sequence

### 9.1 Preheat

- HWV-101 is controlled separately from the chilled-water cooling valve.
- The configured preheat/low-limit sequence uses TT-105 and the applicable entering/mixed-air condition.
- The preheat loop has a configurable target, enable condition, output limits and thermal lag.
- The target and tuning values remain profile parameters until a specific teaching scenario is selected.
- Preheat valve command and modeled position feedback are separate points.

### 9.2 Freezestat

- FS-101 is modeled as a separate binary protective input.
- When FS-101 trips, the virtual DDC applies the configured freeze-protection response: inhibit/stop fan, command the OA damper to its configured protective position, and command the preheat valve to its configured protective position where modeled.
- Raise and retain the freeze-protection alarm.
- A normal BAS reset must not bypass an active freezestat condition.
- The reset and restart behavior is explicitly a software teaching scenario. A real freezestat protective circuit and valve/fan response must be designed independently.

## 10. Relief damper and building pressure

This sequence is conditional on the reference design selecting direct building-pressure control.

- PDT-103 measures building-to-outdoor differential pressure.
- When the relief option is enabled and AHU operating conditions permit, the AHU DDC modulates the relief damper to maintain the configured building-pressure target.
- The relief loop is disabled if the fan is not operating or the pressure sensor is invalid.
- A pressure fault raises an alarm and moves the relief damper to its configured fallback position.
- Building pressure target, deadband, limits, response and fail position are configuration inputs, not universal constants.

If the final simulated plant does not enable this option, mark its points DISABLED/NOT_INSTALLED. Do not publish zero as a live measurement.

## 11. Protective inputs and interlocks

The teaching model includes:
- SD-101 smoke shutdown status.
- FS-101 freezestat trip.
- PSH-101 high-static limit.
- VFD fault.
- Optional AFS-101 airflow proof.
- Critical sensor quality faults.

The DDC shall inhibit normal fan operation on active smoke shutdown, freezestat trip, high-static trip or VFD fault. The high-static trip is latched until the cause clears and an authorized reset is accepted. All simultaneous active conditions remain visible.

This is not a real fire alarm cause-and-effect matrix. Actual fire/smoke control, freeze protection, high-static protective circuit, electrical protection and device reset authority are governed by the approved project design and AHJ.

## 12. VAV terminal control sequence

### 12.1 Inputs and local mode

Each VAV DDC reads:
- Zone temperature.
- Local occupancy/effective schedule state.
- Measured terminal airflow.
- AHU supply availability/status from the internal controller interface.
- Configured zone temperature target, deadband, airflow minimum and maximum.
- Optional discharge-air temperature and reheat feedback.

A VAV terminal remains locally autonomous. Loss of Node.js, Node-RED, PostgreSQL, Grafana or Modbus communication does not stop its local airflow loop.

### 12.2 Zone demand and airflow setpoint

For the initial teaching sequence:
- Occupied mode uses the configured zone temperature target and deadband.
- Cooling demand is calculated when zone temperature rises above the cooling side of the deadband.
- Heating demand is calculated when zone temperature falls below the heating side of the deadband.
- In neutral/deadband operation, the active airflow setpoint is the configured minimum.
- During cooling demand, the active airflow setpoint is reset between minimum and maximum airflow according to normalized cooling demand.
- During heating demand in the initial reheat profile, primary airflow remains at the configured minimum and local reheat modulates to meet the zone heating demand.
- In unoccupied mode, use the configured unoccupied airflow/reheat behavior; the initial profile may set airflow to its configured unoccupied minimum or closed position.

This is a deliberately simple single-duct VAV-with-reheat teaching sequence. A dual-maximum sequence, ventilation reset and Guideline 36 trim-and-respond behavior may be added as separate advanced exercises; do not imply they are already implemented.

### 12.3 Pressure-independent airflow loop

- PV: local measured VAV airflow.
- SP: active airflow setpoint calculated by the VAV DDC.
- Output: local terminal damper command (0–100%).
- Enable when the terminal is in an operating mode requiring airflow and local airflow sensor quality is GOOD.
- Verify action: measured airflow below SP causes damper command to increase; airflow above SP causes it to decrease.
- Damper travel/feedback has configurable dynamics.
- On bad/stale airflow input, disable the airflow PID, prevent integral windup, raise a local sensor alarm and apply the configured fallback damper position.
- The controller must not assume a fixed airflow for a given damper position because duct static pressure varies.

### 12.4 Reheat

When the optional reheat stage is enabled:
- Reheat is controlled by the local VAV DDC, not the AHU DDC.
- It is permitted only in the selected heating mode and subject to configured airflow/temperature permissives.
- Reheat valve command is limited to 0–100%.
- Discharge-air and zone temperatures respond gradually to valve movement.
- Reheat is disabled in cooling mode.
- A reheat actuator/feedback fault raises a local alarm.
- The reheat valve output must not be treated as proof of valve position or delivered heat.

## 13. PID implementation requirements

Use a reusable PID component with:
- configurable P/I/D terms and update period;
- output limits;
- integral anti-windup;
- derivative-on-measurement or filtered derivative;
- explicit direct/reverse action;
- manual/automatic handling only if manual mode is implemented;
- bumpless transfer if manual/automatic transfer is implemented;
- integrator handling on loop disable, bad PV or mode transition;
- PV, SP, output, mode, quality and loop-active visibility.

Initial tuning values are simulation parameters only. Use controlled tests to tune the virtual process. Do not claim simulated gains are suitable for real HVAC equipment.

Required action checks:
- Duct pressure below SP -> fan speed reference increases.
- SAT above SP with cooling enabled -> cooling valve command increases.
- OA airflow below minimum -> OA damper command increases.
- VAV airflow below active SP -> terminal damper command increases.
- Zone temperature below heating band with reheat enabled -> reheat command increases.

## 14. Alarms and reset behavior

Initial AHU alarms:
- Fan fail to start.
- VFD fault.
- Duct static-pressure sensor fault.
- SAT sensor fault.
- Filter dirty/service.
- Low outdoor airflow.
- Freezestat active.
- Smoke shutdown active.
- High-static trip.
- Building-pressure sensor fault (conditional).
- Preheat/cooling valve deviation (only if feedback is modeled).
- General AHU alarm.

Initial VAV alarms:
- Low airflow.
- Zone temperature deviation.
- Zone temperature sensor fault.
- Airflow sensor fault.
- Damper actuator/feedback fault (if feedback is modeled).
- Reheat valve fault (when reheat is implemented).
- AHU supply data unavailable/stale.
- VAV controller fault.

Alarm thresholds, delays, priorities and latching are named configuration values. Reset clears only eligible latched alarms whose cause has cleared. Reset never bypasses an active interlock.

## 15. Verification tests

| Test | Stimulus | Expected result |
|---|---|---|
| AHU normal start | Enable ON, mode OCCUPIED, permissives healthy | Run output ON, fan ramps, proof received |
| Master inhibit | Enable OFF while occupied | Normal fan demand OFF |
| Mode request | Change OCCUPIED to UNOCCUPIED | Effective mode updates and normal fan demand stops |
| Failed start | Force VFD running feedback OFF | Proof timeout and fan-fail alarm |
| VFD fault | Assert simulated VFD fault | Fan inhibited/stopped and fault alarm |
| Smoke input | Assert SD-101 | Normal fan operation inhibited and status alarmed |
| Freeze input | Assert FS-101 | Configured freeze response and alarm |
| High static | Assert PSH-101 | Fan inhibited/stopped; latched high-static alarm |
| Pressure PID | Lower duct pressure below SP | VFD speed reference increases |
| SAT PID | Raise SAT above SP with cooling enabled | Cooling valve increases; SAT falls gradually |
| Cooling disabled | Cooling enable OFF | Cooling command inhibited |
| OA airflow | Lower OA airflow below SP | OA damper command increases |
| Filter loading | Increase filter resistance | Filter ΔP increases at comparable airflow |
| Relief control | Enable conditional option and vary building pressure | Relief damper moves in correct direction |
| VAV cooling | Raise zone temperature above cooling band | Active airflow SP rises within min/max |
| VAV airflow loop | Reduce airflow below active SP | Damper command increases |
| VAV heating | Lower zone temperature below heating band | Reheat demand increases in reheat profile |
| Sensor fault | Mark a critical PV stale/invalid | Affected loop disabled/fallback and alarm visible |
| Reset | Clear cause and pulse reset | Eligible latched alarm clears; active interlock remains |

Tests must be repeatable and record PV, SP, output, mode, quality, timestamps and alarm transitions.

## 16. Implementation stages

1. Regression-test the legacy SAT register and Node-RED-to-PostgreSQL path.
2. Add modular process model, virtual I/O and AHU DDC foundation.
3. Add fan sequencing, feedback and VFD fault/fan-proof tests.
4. Add duct pressure process response and PID.
5. Add cooling-coil response and SAT PID.
6. Add OA/RA dampers, AFMS ventilation loop and filter behavior.
7. Add preheat/FS-101, PSH-101 and SD-101 simulation inputs and alarm behavior.
8. Add conditional relief/building-pressure model if the selected profile enables it.
9. Add VAV-101 process model and local airflow controller.
10. Add optional VAV reheat.
11. Instantiate VAV-102 through VAV-104 and implement aggregated terminal-demand reporting.
12. Connect Node.js SCADA to the stable supervisory map.
13. Extend Node-RED historian acquisition with per-point conversion, validation and quality handling.

Do not combine all stages into one untestable implementation. Preserve the existing working pipeline at every stage.

## 17. Alarm matrix reference

The alarm sources, severity groups, latching, simulated responses and reset/clear rules are defined in the [AHU/VAV Alarm and Fault Matrix](AHU-VAV-alarm-and-fault-matrix.md).

## 18. Safety boundary

All controller outputs, process feedback, protective inputs and fault scenarios are simulated. Do not connect this virtual DDC to live actuators, VFDs, fire/life-safety systems or building networks. Real sequences, PID tuning, safeties, interlocks, actuator fail positions and commissioning procedures require qualified project-specific engineering.
