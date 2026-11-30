# Laptop-Only Hands-On HVAC Lab

## Objective

Give students a practical BAS/DDC experience without requiring a physical AHU, VAV box, actuator, VFD or sensor. Students will build and operate a virtual AHU + VAV system, inspect controller logic, write/read protocol points, observe simulated physical I/O and troubleshoot faults.

The laptop lab is not a substitute for electrical wiring, commissioning or live equipment experience. It is a safe first step before optional hardware exercises.

## Recommended software architecture

### Main learning path — CODESYS-based

```text
       Student workstation
  +-----------------------------+
  | Web HMI / SCADA (browser)   |
  | - AHU graphic               |
  | - VAV graphic               |
  | - trends / alarms           |
  | - operator controls         |
  +--------------+--------------+
                 |
          Modbus TCP client
                 |
  +--------------v--------------+
  | CODESYS Control Win runtime |
  | DDC-style controller logic  |
  | - AHU operating modes       |
  | - fan permissives/proof     |
  | - duct pressure PID         |
  | - VAV airflow loop          |
  | - occupancy override timer  |
  | - simulated I/O             |
  | Modbus TCP server*          |
  +--------------+--------------+
                 |
          virtual process model
  +--------------v--------------+
  | Simulated AHU + VAV plant   |
  | fan, duct pressure, airflow|
  | damper, zone temperature    |
  | optional reheat             |
  +-----------------------------+

* Requires a compatible Modbus TCP server implementation/package.
```

Use CODESYS Structured Text for controller logic and simulated I/O. The Web HMI is a separate Modbus TCP client. This exposes a real client/server boundary rather than reading and writing internal variables directly.

**Licensing check:** CODESYS Control Win is the runtime target, but the official CODESYS Modbus TCP Server SL is a separately licensed product. Check whether the required server device/package is already available and licensed in the student's installation before making it a mandatory dependency. See the [official CODESYS Modbus TCP Server SL product page](https://store.codesys.com/en/codesys-modbus-tcp-device-sl.html) and [CODESYS server project instructions](https://content.helpme-codesys.com/en/CODESYS%204/_c4_task_create_modbustcp_server_project.html).

### Free-software fallback

If a student does not have the CODESYS Modbus server capability, use a Python-based virtual DDC controller/process model with a Modbus TCP server and keep the Node.js Web HMI as a separate Modbus TCP client. This preserves the same point model, register map and troubleshooting exercises. CODESYS can remain an optional Structured Text controller implementation rather than a mandatory licensed dependency.

The important architecture is the separation of:
1. supervisory HMI/client;
2. controller logic;
3. Modbus TCP server interface;
4. virtual physical process and I/O.

## Laptop-only components

| Component | Role | Student experience |
|---|---|---|
| CODESYS Control Win | Optional virtual DDC/PLC runtime | Program controller logic in Structured Text |
| CODESYS Modbus TCP Server SL or equivalent | Exposes controller points | Inspect coils, discrete inputs and registers |
| Python virtual DDC/server | Free-software alternative | Run controller sequence and virtual process |
| Node.js Web HMI/SCADA | Supervisory client | Operate AHU/VAV and view status/trends |
| Modbus diagnostic client | Independent test client | Read/write protocol points and verify raw values |
| Optional UaExpert / BACnet explorer in later phases | Protocol client tools | Discover and inspect objects/nodes |

The first Modbus TCP lab should use the Web HMI as the normal operator interface and a protocol diagnostic client as a second independent client. This helps students see that protocol data is not the same thing as the HMI graphic.

## Lab sequence

### Lab 1 — Understand the system

- Identify AHU, supply fan, VFD, duct pressure sensor, VAV terminal, airflow sensor, damper actuator and zone temperature sensor.
- Separate supervisory requests, controller outputs, equipment response and feedback.
- Identify which controller owns each loop.

### Lab 2 — Maintained AHU enable

- Set the AHU enable request ON from the HMI.
- Inspect the corresponding Modbus coil.
- Observe the controller's operating mode, HOA state and permissive logic.
- Observe the maintained fan run output.
- Confirm VFD running status and fan proof.
- Set the request OFF and observe the shutdown sequence.

### Lab 3 — Troubleshoot a failed start

- Enable the AHU but force the simulated VFD running feedback OFF.
- Observe the proof timer.
- Verify the fan-fail-to-start alarm.
- Restore feedback and perform a momentary reset after the fault cause is cleared.
- Explain why a successful Modbus write is not proof that the fan started.

### Lab 4 — Momentary occupancy override

- Press the simulated local override button once.
- Observe the momentary event and its reset/consumption.
- Observe the temporary-occupancy timer and maintained effective occupied status.
- Change the timer duration and test expiry.

### Lab 5 — VAV pressure-independent airflow control

- Change the zone temperature and occupied setpoint.
- Observe the active airflow setpoint between minimum and maximum CFM.
- Observe the airflow loop modulate damper output.
- Change duct static pressure and observe how the AHU/VAV relationship affects terminal airflow.
- Trend zone temperature, airflow setpoint, measured airflow and damper position.

### Lab 6 — Optional reheat

- Enable the hot-water reheat variant.
- Apply a heating demand.
- Observe airflow reset and reheat valve modulation.
- Verify that controller output, valve position feedback and heating status are separate points.

### Lab 7 — Protocol mapping

- Map each supervisory point to a Modbus coil, discrete input, input register or holding register.
- Read/write points using function codes.
- Compare the raw register value with the HMI engineering value and scaling.
- Use a second Modbus client to monitor the same server.
- Repeat the same equipment model with BACnet objects in the BACnet phase.

## Required observations and deliverables

Each student should submit:
1. A system block diagram with controller boundaries.
2. A point list identifying ownership, direction, unit and command behavior.
3. A Modbus TCP register map with zero-based offsets and reference notation.
4. A screenshot of the AHU/VAV HMI while running.
5. A trend showing zone temperature, airflow setpoint, airflow feedback and damper output.
6. A fault-injection result showing fan command ON but run proof OFF.
7. A short explanation of maintained versus momentary commands.

## Safety and realism

- All I/O in this lab is simulated.
- Do not connect the laptop exercise to live building controls or life-safety systems.
- Real AHU/VAV safeties, smoke control, freeze protection, electrical protection and actuator fail positions require project-specific engineering.
- The simulated 0-10 V damper output is illustrative. Actual actuator input may be 2-10 V, PWM, floating-point or another specified interface.
- Use US customary HVAC display units: °F, CFM and in. w.c. Keep unit metadata explicit for later SI conversion.
