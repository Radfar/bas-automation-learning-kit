# AHU-101 DDC Control Sequence — Virtual Lab Implementation

## Document status

**Status:** Design baseline for the Python virtual DDC.  
**Related engineering reference:** [AHU-101 Sequence of Operation](AHU-101-sequence-of-operation.md).  
**Related system design:** [AHU-101 Virtual System Design](AHU-101-virtual-system-design.md).

This document translates the wider reference sequence into an incremental laptop-lab implementation. It does not replace the project-specific sequence required for real equipment.

## 1. Controller responsibility

The virtual AHU DDC (central AHU controller) shall own:
- operating mode and effective occupancy state;
- AHU enable/permissive evaluation;
- supply-fan run output and start proof;
- duct static-pressure PID loop and VFD speed reference;
- supply-air temperature PID loop and cooling-valve output;
- damper/valve output limits and sequencing;
- alarm state and reset handling;
- publication of read-only status, outputs and measurements.

Each VAV terminal has a separate local VAV DDC instance; it owns that terminal's zone-demand calculation, airflow setpoint, airflow PID loop, damper output and optional reheat. The AHU DDC does not directly control individual VAV dampers. AHU/VAV coordination initially uses an internal software interface, not Modbus polling for fast local control. The Node.js SCADA may request enable, change permitted setpoints and request a reset. It shall not execute the fast PID loops. Node-RED shall not be part of the control loop.

## 2. Software execution model

Separate the Python implementation into logical modules:

- `process_model`: virtual fan, duct, mixing box, filter, coils, dampers and zone response.
- `ddc_controller`: operating modes, permissives, PID calculations, sequencing and alarms.
- `virtual_io`: AI/AO/BI/BO values and fault injection.
- `modbus_interface`: maps supervisory points to Modbus data areas and validates writes.
- `runtime`: executes a bounded, periodic update cycle and handles shutdown/logging.

The process model must not read Modbus registers directly. The DDC exchanges values with the process through the virtual-I/O interface. The Modbus layer exposes selected supervisory points and accepts only approved requests/setpoints.

Use a monotonic clock for controller timing. The loop period must be configurable and measured; missed cycles should be logged rather than silently accumulating timing drift.

## 3. Operating modes

The reference modes are:
- `UNOCCUPIED`
- `OCCUPIED`
- `WARMUP`
- `COOLDOWN`
- `SETUP`
- `SETBACK`

For the first executable version, implement `OFF`, `UNOCCUPIED` and `OCCUPIED`; add warmup, cooldown, setup and setback only after the basic sequence is tested. The mode value is controller state, not a direct fan command.

The occupied/unoccupied schedule is initially simulated/configurable. A BAS enable request is supervisory intent; the DDC determines whether operation is required and permitted.

## 4. AHU enable and supply-fan sequence

1. Receive the maintained `ahu_enable_request`.
2. Determine whether the selected operating mode requires the AHU.
3. Evaluate local HOA state if modeled, simulated permissives, freeze protection, smoke shutdown and VFD availability.
4. If enabled and permitted, assert the maintained `supply_fan_run_output`.
5. Ramp the fan model toward the commanded speed reference.
6. Start a configurable proof timer and wait for the modeled VFD running status / selected fan proof.
7. If proof is not received before timeout, raise `fan_fail_to_start_alarm`, remove the run output or apply the configured teaching response, and inhibit automatic restart until the cause is cleared and reset policy is satisfied.
8. On a normal stop, remove the run output and ramp the fan down according to the configured stop behavior.

The run output, VFD running feedback, airflow proof (if modeled) and fan fault are separate points. A command write is not run proof.

For fault-injection exercises, allow the simulated running feedback to be forced OFF while the run output remains ON. This must cause the proof timer and alarm logic to operate.

## 5. Duct static-pressure control

- Enable the pressure loop only when the AHU fan is enabled and proven running.
- Process variable (PV): measured supply-duct static pressure.
- Setpoint (SP): supervisory duct static-pressure setpoint.
- Output: DDC-generated VFD speed reference, limited to configured minimum and maximum values.
- The process model converts the speed reference into fan response and duct pressure.
- On fan stop, the loop output shall be placed in its defined inactive state.
- On sensor failure or implausible input, raise a sensor alarm and apply a documented fallback mode; do not continue integrating a bad PV.

The first lab version uses a fixed, operator-adjustable pressure setpoint. Trim-and-respond reset based on VAV damper demand is a later enhancement and must be documented as such.

## 6. Supply-air temperature control

- PV: supply-air temperature sensor.
- SP: supervisory supply-air temperature setpoint.
- Output: DDC-generated cooling-valve command.
- Cooling is enabled only when the AHU operating sequence permits it and the cooling enable is true.
- Valve command is limited to the configured 0–100% range.
- The virtual cooling coil changes supply-air temperature gradually according to valve position, airflow and configurable thermal response.
- On sensor failure, raise a fault and place the loop in the configured safe teaching state.
- Valve command and valve position feedback remain separate points.

The first version implements cooling-only SAT control. Preheat and economizer logic are separate later increments. Do not use the AHU cooling valve as the VAV zone-heating control.

## 7. PID implementation requirements

Both loops shall use a reusable PID implementation with:
- configurable proportional, integral and derivative terms;
- configurable update interval;
- output minimum and maximum;
- integral anti-windup;
- derivative filtering or derivative-on-measurement;
- manual/automatic mode handling with bumpless transfer if manual mode is implemented;
- output tracking/reset when the loop is disabled;
- PV/SP/output visibility for HMI and historian;
- clear indication of controller mode and loop status.

Initial tuning values are simulation parameters, not real equipment tuning recommendations. Begin with conservative proportional/integral behavior and tune against the virtual process response. Do not claim that simulated gains are suitable for a real AHU.

The sign/action of each loop must be verified:
- If duct pressure is below SP, the fan speed reference should increase.
- If supply-air temperature is above the cooling SP and cooling is enabled, the cooling output should increase.

## 8. Interlocks and permissives

The teaching model shall demonstrate at least:
- AHU enable request OFF inhibits fan operation.
- Smoke shutdown active inhibits/stops the fan.
- Freeze protection active applies the configured teaching shutdown/protection response.
- VFD fault inhibits fan run and raises an alarm.
- Failed fan proof raises a fail-to-start alarm.
- Invalid or stale critical sensor input disables the affected loop and raises a fault.
- Cooling enable OFF prevents cooling-valve demand.

These are simplified software demonstrations. Real smoke/fire and freeze-protection functions may require independent hardwired circuits and approved cause-and-effect logic. The virtual DDC is not a safety-rated controller.

## 9. Alarm and reset behavior

Initial alarms:
- fan fail to start;
- VFD fault;
- duct static-pressure sensor fault;
- supply-air temperature sensor fault;
- filter dirty/service;
- freeze protection active;
- smoke shutdown active;
- cooling-valve command/feedback deviation (only if feedback is modeled);
- general AHU alarm.

Alarm reset is a momentary request. The controller must check that the cause has cleared before clearing a resettable alarm. A reset request shall not bypass an active interlock or clear an active condition.

Alarm thresholds, delays and priorities remain configurable teaching parameters until a specific real design basis is available.

## 10. Modbus command semantics

- `ahu_enable_request`: maintained supervisory request.
- `reset_request`: momentary request; client pulses ON then OFF and controller consumes the rising edge.
- `cooling_enable_request`: maintained request, subject to DDC permissives.
- Setpoints: writable supervisory values within controller-enforced limits.
- PID outputs, controller DO/AO states, equipment feedback and alarms: read-only to the supervisory client.

The Modbus server shall reject writes to read-only points and out-of-range values. A successful Modbus write confirms only that the request was accepted by the protocol layer; it does not prove that the DDC granted it or the equipment responded.

## 11. Verification tests

| Test | Stimulus | Expected result |
|---|---|---|
| Normal start | Enable request ON, permissives healthy | Run output ON; fan accelerates; run feedback proves |
| Normal stop | Enable request OFF | Run output OFF; fan decelerates |
| Failed start | Force run feedback OFF | Proof timer expires; fail-to-start alarm |
| VFD fault | Assert simulated VFD fault | Fan inhibited/stopped; fault alarm |
| Smoke shutdown | Assert simulated smoke input | Fan run inhibited/stopped |
| Freeze protection | Assert simulated freeze input | Configured protection response and alarm |
| Pressure loop | Lower duct pressure below SP | PID increases fan reference |
| SAT loop | Raise SAT above SP with cooling enabled | PID increases cooling-valve command; SAT falls gradually |
| Cooling disabled | Disable cooling | Cooling command inhibited |
| Bad sensor | Mark PV invalid/stale | Loop enters fault/fallback; alarm visible |
| Reset request | Clear cause, pulse reset | Resettable alarm clears; active interlock remains |

Tests must be repeatable and record PV, SP, output, status, quality and timestamps.

## 12. Implementation stages

1. Preserve legacy supply-air temperature register and test.
2. Introduce modular process model and virtual I/O without changing the existing Modbus point.
3. Add fan sequencing and feedback.
4. Add duct static-pressure process response and PID.
5. Add cooling-valve process response and SAT PID.
6. Add permissives, fault injection and alarm handling.
7. Add VAV controller and zone model in the next stage.
8. Connect Node.js SCADA to the stable Modbus interface.
9. Keep Node-RED historian acquisition read-only and validate all inserted samples.

## 13. Safety boundary

All controller outputs and process feedback are simulated. Do not connect this virtual DDC to live actuators, VFDs, life-safety systems or building networks. Real control sequences, PID tuning, safeties, interlocks and commissioning procedures require qualified project-specific engineering.
