# AHU/VAV Virtual Process Model Specification

## Status

**Status:** Detailed model specification for the laptop simulation.  
**Initial active equipment:** AHU-101 and VAV-101.  
**Expansion:** Four VAV terminal instances using the same model/controller template.

The model is designed to demonstrate cause and effect for controls learning. It is not a psychrometric simulation, fan selection tool, duct-design calculation, coil-selection model, energy model or prediction of certified equipment performance.

## 1. Model architecture

Keep process state and controller state separate.

| Module | Owns | Must not own |
|---|---|---|
| AHU process model | Fan/duct/air temperatures/coil/damper/filter/relief process states | PID decisions, supervisory writes |
| VAV process model per terminal | Terminal airflow, actuator response, zone thermal response | Airflow PID, zone demand logic |
| Virtual I/O | AI/AO/BI/BO values, quality, timestamps, simulated faults | Process physics or control decisions |
| AHU DDC | AHU sequence, permissives, loops, outputs and alarms | Direct mutation of process state |
| VAV DDC per terminal | Zone demand, local airflow loop, damper/reheat outputs and alarms | AHU fan control |
| Modbus adapter | Wire encoding, scaling, validation and point exposure | Process calculations |
| Runtime | Deterministic cyclic scheduling and snapshot publication | Hidden global mutable state |

All internal process values use SI units.

## 2. Simulation time and determinism

- Use a configurable fixed nominal controller cycle.
- Measure actual elapsed time with a monotonic clock.
- Clamp an unusually long elapsed interval to a configured maximum integration step; log missed cycles.
- Use bounded integration steps for thermal and actuator dynamics.
- A simulation pause/resume must not create one enormous integration step.
- Seed any optional noise generator so tests can be repeated.
- Default process behavior should be deterministic; sensor noise is an optional test feature.
- Separate simulation time from wall-clock time. Wall-clock time is used only for external timestamps/logging.

The process update order is defined in the [controller interface](AHU-VAV-controller-interface.md).

## 3. AHU air-side model

### 3.1 Outdoor/return/mixed-air temperatures

Use a simplified sensible-temperature mixing balance:

`T_mix = (m_OA T_OA + m_RA T_RA) / (m_OA + m_RA)`

where:
- temperatures are in °C;
- mass flows are in kg/s;
- outdoor and return flows must be non-negative;
- if total flow is zero, retain a defined inactive-state value and mark the mixed-air measurement unavailable rather than divide by zero.

For a first teaching implementation, volumetric flow may be converted to mass flow using a configured constant air density. The model must document this approximation. It does not calculate humidity ratio, enthalpy, latent load or condensation.

The OA and RA damper positions influence their respective flow paths. A normalized damper-flow characteristic is acceptable initially; do not claim it represents a selected damper's certified performance.

### 3.2 Fan and duct

The fan process model receives:
- DDC run output;
- VFD speed reference;
- configured acceleration/deceleration rate;
- simulated VFD fault and optional proof fault.

Fan speed feedback follows a bounded actuator/ramp response, not an instantaneous step.

For teaching, approximate fan pressure capability as proportional to speed squared and airflow capability as proportional to speed. This is an affinity-law approximation. It is not a selected fan curve.

Supply-duct static pressure is a dynamic process state influenced by fan speed and the aggregate terminal flow/damper demand. Use a configured pressure-response coefficient and time constant. Keep the pressure bounded and physically directional:
- increasing fan speed at comparable terminal demand increases available duct static pressure;
- opening more terminal damper area at comparable fan speed tends to increase system airflow and reduce duct static pressure;
- closing terminal dampers tends to increase duct static pressure if fan speed is unchanged.

The AHU pressure PID adjusts VFD speed to maintain the active pressure setpoint. The initial implementation uses a fixed setpoint. VAV trim-and-respond reset is a later enhancement.

### 3.3 Terminal airflow relationship

Each VAV terminal's airflow depends on:
- upstream duct static pressure;
- damper effective opening;
- terminal resistance/calibration coefficient.

A simplified orifice-style relationship may be used:

`Q = C_v(position) × sqrt(max(ΔP, 0))`

where `C_v` is a configurable terminal/damper flow coefficient that includes the required unit conversion and geometry. Do not invent a manufacturer-specific K-factor. The coefficient is a clearly named simulation parameter and must be calibrated for the teaching response.

The local VAV DDC reads modeled airflow and modulates damper position to track its active airflow setpoint.

### 3.4 Filter differential pressure

Model filter pressure drop as a function of airflow and a configurable resistance factor:

`ΔP_filter = K_filter × Q_total²`

This simplified quadratic relationship is for demonstrating trends. A dirty-filter test increases the resistance factor. The service alarm must use an explicitly configured teaching threshold or airflow-normalized rule; do not label it as a manufacturer's final resistance.

## 4. Coil and thermal response

### 4.1 General coil dynamics

Coil response must have a thermal lag. A change in valve command changes the target leaving-air condition; measured leaving-air temperature approaches that target over a configurable time constant.

Use a bounded first-order response:

`dT/dt = (T_target - T_current) / τ_coil`

The target temperature depends on:
- entering-air temperature;
- valve position;
- airflow;
- configured coil-effectiveness/response parameters.

Keep heating and cooling effects separate. Do not let the cooling valve produce heating or let the AHU cooling coil substitute for terminal reheat.

### 4.2 Cooling coil

- CHWV-101 command comes from the AHU SAT PID.
- Greater cooling-valve opening increases cooling effect within configured limits.
- Cooling is inhibited when the cooling enable request is OFF, the AHU sequence disallows cooling, or critical inputs are invalid.
- The supply-air temperature PV is TT-104.
- TT-106 is a coil performance/diagnostic measurement in the initial sequence unless later assigned a specific control function.

The model does not calculate chilled-water plant performance, coil bypass factor, latent cooling or condensate.

### 4.3 Preheat coil

- HWV-101 is modeled separately from CHWV-101.
- The initial preheat implementation demonstrates a configurable low-limit/preheat sequence using TT-105 and mixed-air/entering-air conditions.
- The low-limit target, enable conditions, valve protective position and trip response are configuration inputs marked TBD until a specific teaching scenario is selected.
- FS-101 remains a separate binary protective input. A software preheat loop does not replace the freezestat.

### 4.4 VAV reheat

- Reheat is local to the VAV terminal and controlled by that terminal's VAV DDC.
- Reheat valve movement affects terminal discharge-air temperature and zone thermal response with a lag.
- Reheat must be inhibited or limited when the terminal is not in an appropriate heating mode or when its configured permissives are not satisfied.
- Reheat is optional in the first airflow-control increment; its process state and point namespace are reserved for the subsequent reheat increment.

## 5. VAV zone thermal model

Use a first-order zone temperature model. A suitable conceptual energy balance is:

`C_zone × dT_zone/dt = Q_envelope + Q_internal + m_dot × c_p × (T_supply - T_zone) + Q_reheat`

where:
- `C_zone` is an effective zone thermal capacitance;
- `Q_envelope` represents heat transfer through the envelope;
- `Q_internal` represents configurable internal gains;
- `m_dot` is primary-air mass flow;
- `c_p` is air specific heat;
- `Q_reheat` represents the modeled terminal reheat contribution.

A simplified first-order approximation is acceptable for the first implementation. Every coefficient must be a named configuration parameter with units. The zone temperature must respond gradually and remain within configured simulation bounds.

The zone model is not a load calculation and does not establish a real room's heating/cooling capacity.

## 6. Actuator and sensor models

### 6.1 Actuators

Model each modulating actuator with:
- command input (0–100%);
- bounded position feedback (0–100%);
- configurable travel time or rate;
- optional stuck, slow, reversed or failed-feedback fault.

A commanded position and modeled position feedback are distinct. If a graphic displays a command only, label it as command, not feedback.

### 6.2 Sensors

Each sensor point carries:
- engineering value;
- unit;
- quality;
- sample timestamp;
- optional fault state.

Support fault injection for:
- stuck value;
- bias;
- out-of-range;
- stale/no update;
- communication unavailable.

Do not convert an invalid sensor into a plausible zero. Affected control loops must follow their documented fallback and alarm behavior.

## 7. Outdoor airflow, relief and damper model

### 7.1 Outdoor airflow

AFMS-101 reports modeled outdoor airflow. The AHU DDC modulates the OA damper to maintain a configured minimum outdoor-airflow setpoint when the ventilation sequence is active.

The setpoint and permitted limits are design/configuration inputs; no universal ventilation flow is assumed. The first implementation does not calculate code-required ventilation from occupancy, zone area or ventilation effectiveness.

The RA damper is coordinated with the OA damper through a configurable mixing-box strategy. Do not assume that RA damper position is always exactly 100% minus OA damper position; the relationship depends on damper arrangement and relief path.

### 7.2 Relief damper

The relief damper and PDT-103 building-pressure loop are conditional. If enabled:
- the process model represents a relief airflow path;
- the AHU DDC controls relief damper position from building differential pressure;
- the setpoint and limits are configuration inputs;
- sensor failure disables the loop and raises a quality/alarm state.

If the building-pressure option is not configured, publish the points as DISABLED/NOT_INSTALLED and do not simulate an active control loop.

## 8. Required fault scenarios

At minimum, support repeatable scenarios for:
- VFD fault;
- fan running feedback failed;
- optional airflow proof failed;
- high-static switch trip;
- freezestat trip;
- smoke shutdown input;
- duct static-pressure sensor failure/stale;
- SAT sensor failure/stale;
- AFMS low-flow or sensor failure;
- filter resistance increase;
- damper actuator stuck/slow;
- VAV airflow sensor failure;
- VAV zone temperature sensor failure;
- VAV damper actuator failure;
- reheat valve failure (when reheat is implemented);
- Modbus client communication loss.

Fault injection is local to the simulator/test harness and must not be exposed as writable operational points to normal HMI users.

## 9. Parameters and configuration schema

Keep all physical/response assumptions in a configuration file or typed configuration object, grouped by equipment. At minimum:

| Group | Parameters |
|---|---|
| Runtime | Nominal cycle, max integration step, deterministic seed |
| Air | Reference density, specific heat, mixing/flow response parameters |
| Fan | Base frequency, ramp rates, pressure/flow coefficients, proof timeout |
| Duct | Static-pressure response coefficient and time constant |
| Filter | Clean resistance factor, dirty resistance multiplier, alarm strategy |
| Coils | Thermal time constants, effectiveness/response parameters, permitted valve ranges |
| Dampers | Travel rates, flow characteristics, fail positions where explicitly configured |
| AFMS | Measurement range, accuracy/noise option, minimum OA setpoint |
| Relief | Enable flag, building-pressure target/limits, actuator dynamics |
| VAV terminal | Flow coefficient, min/max airflow, actuator rate, zone capacitance, envelope/internal gains |
| Reheat | Enable flag, valve dynamics, heating response and local limits |
| Sensors | Valid ranges, update intervals, bias/stuck/stale fault configuration |

Do not silently populate design TBDs with values copied from another building. For a runnable training profile, provide clearly labelled example values in a separate simulation profile and state that they are not real design values.

## 10. Verification properties

Automated tests must verify directional relationships, not only exact numbers:
- fan speed increase raises modeled fan pressure capability;
- greater terminal opening increases terminal airflow at the same upstream pressure;
- increased aggregate airflow affects duct pressure in the expected direction;
- filter resistance increase raises filter differential pressure at comparable airflow;
- OA damper opening increases modeled outdoor airflow under comparable conditions;
- cooling-valve opening reduces leaving-air temperature gradually;
- preheat/reheat opening increases the associated leaving/discharge-air temperature gradually;
- greater primary airflow increases the influence of supply-air temperature on zone temperature;
- invalid/stale sensors do not drive PID calculations as GOOD values;
- disabled conditional equipment is not reported as healthy/zero-valued live equipment.

## 11. Related specifications

- [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md)
- [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md)
- [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md)
- [AHU DDC Control Sequence](AHU-101-DDC-control-sequence.md)
- [AHU/VAV Modbus TCP Register Map](../../02-modbus-tcp/hvac-ahuvav-register-map.md)
