# North American HVAC Reference Sequence — AHU-101 + VAV-101

## Purpose and scope

This document defines the reference HVAC plant for the hands-on exercises in this kit. It is based on common North American commercial HVAC control practice and public sequences from ASHRAE and institutional design standards.

The reference plant is a single-duct, variable-air-volume (VAV) air-handling system:
- one AHU with a VFD-driven supply fan;
- duct static-pressure sensing;
- one pressure-independent VAV terminal;
- zone temperature and airflow sensing;
- a modulating VAV damper;
- optional hot-water reheat.

The sequence is intentionally small enough to simulate on a laptop but realistic enough to teach the relationship between BAS supervisory points, local DDC control, physical I/O, equipment response and feedback.

This is a teaching reference, not a construction specification. Actual projects must follow the engineer-approved sequence, equipment submittals, applicable codes and safety requirements.

## 1. Architecture and control ownership

```text
                BAS / SCADA workstation
           schedules, setpoints, graphics, alarms
                         |
                   BACnet/IP
              (Modbus TCP in Phase 2 lab)
                         |
             +-----------+-----------+
             |                       |
       AHU DDC controller      VAV DDC controller
       - operating mode        - zone control
       - fan enable logic      - occupancy override timer
       - safeties/permissives  - airflow setpoint calculation
       - duct pressure loop    - airflow control loop
             |                       |
       DO / VFD run input       AO / damper actuator
       AO / VFD speed ref       optional AO / reheat valve
             |                       |
       Supply fan + AHU  --->  VAV terminal ---> Zone
             ^                       ^
             |                       |
       VFD run status           airflow + temperature
       duct pressure            damper feedback
```

In the reference BAS architecture, local DDC controllers own the fast equipment control loops. The BAS supervises and monitors them. BACnet/IP is a natural BAS integration protocol; Modbus TCP will be used in the first protocol lab to make the point-to-register mapping visible.

## 2. AHU supply-fan sequence

### 2.1 Operating modes

For the introductory lab, implement these modes:
- `OCCUPIED`
- `UNOCCUPIED`
- `WARMUP`
- `COOLDOWN`
- `SETUP`
- `SETBACK`

The fan-run requirement is determined by the active mode and the selected lab configuration. ASHRAE Guideline 36 describes supply-fan operation during cooldown, setup and occupied modes; systems with perimeter VAV reheat may also require operation in warmup or setback. The lab may begin with occupied-only operation and add the other modes as an advanced exercise.

### 2.2 Maintained run command

The AHU enable/run state is **maintained**, not a momentary Start pulse.

1. The BAS schedule and operator enable request provide supervisory intent.
2. The AHU controller evaluates the operating mode, local HOA selector, permissives and safety inputs.
3. If operation is required and permitted, the controller holds its supply-fan run output ON.
4. The output remains ON while the sequence requires operation.
5. When the operating mode no longer requires the fan, or a stop condition occurs, the controller turns the output OFF.

For the VFD hardwired-control variant, the controller's maintained digital output connects to the VFD run/enable input. The VFD's running status is returned as a separate input. Do not treat the run command as run proof.

### 2.3 Start proof and fault handling

The teaching controller should:
- start a configurable proof timer when the run output turns ON;
- expect the VFD running status and/or an independent airflow proof before the timer expires;
- raise a fan-fail-to-start alarm if proof is not received;
- inhibit or stop operation according to the simplified lab sequence.

A real project must define proof source, delay, retry/lockout behavior, alarm priority and operator reset policy. The laptop exercise uses a simulated proof input.

### 2.4 Fan speed and duct static pressure

Once the fan is proven, the controller enables a duct static-pressure loop. The controller compares measured duct static pressure with its setpoint and adjusts the VFD speed reference.

For a multi-zone VAV system, a later exercise can implement trim-and-respond reset based on VAV damper/request conditions. This is more realistic than treating fan speed as a fixed operator command.

### 2.5 Reset request

Alarm/fault reset is a **momentary request**. The controller detects the request, checks that the fault cause has cleared, attempts reset, and consumes/clears the request. A reset request does not override an active safety input.

## 3. VAV terminal sequence

### 3.1 Occupancy and override

The terminal follows its effective occupancy state. A local wall sensor/thermostat may have a temporary occupancy override button:
- the button press is a momentary event;
- the local controller starts a configurable override timer;
- the effective occupied state remains active while the timer is valid;
- when the timer expires, the terminal returns to the scheduled state unless another valid override occurs.

The momentary event is not the same point as the maintained occupied status.

### 3.2 Pressure-independent airflow control

The introductory VAV uses a pressure-independent terminal controller:

1. Read zone temperature and effective occupancy.
2. Apply the active occupied/unoccupied temperature setpoint and airflow limits.
3. Calculate an active airflow setpoint between minimum and maximum CFM limits.
4. Compare measured airflow with the active airflow setpoint.
5. Modulate the damper output to maintain the airflow setpoint.
6. Report airflow, zone temperature, damper output/feedback, setpoints and alarms to the BAS.

The zone temperature loop determines airflow demand. A separate airflow loop drives the damper. The zone temperature sensor does not directly command damper position in this pressure-independent sequence.

### 3.3 Optional hot-water reheat

The advanced variant adds a hot-water reheat coil and modulating valve. A dual-maximum sequence can reduce primary airflow toward the heating minimum and then modulate reheat to meet heating demand. The exact sequence, limits and discharge-air temperature protection are project-specific.

## 4. Maintained, momentary and modulating point classification

| Point/action | Behavior | Controller interpretation |
|---|---|---|
| AHU enable request | Maintained | Desired enable state |
| AHU supply-fan run output | Maintained | Physical run request to VFD/starter |
| VFD run enable | Maintained | Desired drive run state |
| Effective occupied status | Maintained state | Current schedule/override result |
| Local occupancy override button | Momentary event | Start temporary-occupancy timer |
| Alarm/fault reset | Momentary request | Attempt reset if cause is cleared |
| VAV airflow setpoint | Numeric setpoint | Active target for airflow loop |
| VAV damper output | Modulating | Analog actuator command |
| Reheat valve output | Modulating | Analog actuator command |

A Modbus coil write is not inherently momentary. The Modbus application must implement the event detection and clear behavior. For maintained points, the coil represents the desired ON/OFF state. In BACnet, commandable objects may also use priority arrays and relinquish behavior; that is covered in the BACnet phase.

## 5. Student signal-tracing exercises

Students should be able to trace each signal through the full system:

### Exercise A — AHU start

```text
BAS enable request (maintained)
  -> Modbus coil / BACnet command point
  -> AHU DDC logic
  -> permissives + HOA + safety evaluation
  -> controller DO
  -> VFD digital input
  -> VFD + supply fan
  -> VFD running status / airflow proof
  -> controller feedback point
  -> Modbus discrete input / BACnet status
  -> BAS graphic changes to RUNNING
```

### Exercise B — Temporary occupancy override

```text
Wall pushbutton (momentary)
  -> local controller digital input
  -> rising-edge detection
  -> temporary-occupancy timer
  -> effective occupied status (maintained for timer duration)
  -> VAV airflow/temperature sequence
  -> BAS displays override active and remaining time
```

### Exercise C — VAV cooling demand

```text
Zone temperature sensor
  -> local VAV controller
  -> zone temperature loop
  -> active airflow setpoint (CFM)
  -> airflow loop compares setpoint with measured airflow
  -> modulating damper output (e.g. 0-10 V)
  -> damper actuator moves
  -> airflow changes
  -> airflow sensor feedback
  -> BAS trend/graphic
```

## 6. Engineering references

- ASHRAE, [Guideline 36-2021 addenda](https://www.ashrae.org/technical-resources/standards-and-guidelines/standards-addenda) — high-performance HVAC sequences, including AHU fan operating modes and point schedules.
- ASHRAE Handbook, [Design and Application of Controls — Air-Handling Unit and VAV terminal controls](https://handbook.ashrae.org/Handbooks/A23/IP/A23_Ch48/a23_ch48_ip.aspx) — VAV airflow control, terminal operation and fan control context.
- University of Virginia, [VAV terminal unit with reheat control schematic and sequence](https://www.fm.virginia.edu/docs/bascontrols/scs-pdf/C21.pdf) — example of local terminal control, airflow measurement, damper actuator, reheat valve and occupancy override.
- Duke University, [Integrated Automation Control Sequences for HVAC](https://facilities.duke.edu/sites/default/files/25%2095%2000%20-%20Integrated%20Automation%20Control%20Sequences%20for%20HVAC.pdf) — institutional HVAC sequence examples.

These references demonstrate common design patterns, not one universal North American sequence.
