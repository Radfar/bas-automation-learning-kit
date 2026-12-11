# AHU-101 Virtual System Design — Stage 1B–1D

## Document status

**Status:** Approved architecture baseline; detailed implementation specification in progress.  
**System:** AHU-101 with pressure-independent VAV terminals.  
**Purpose:** Define the virtual HVAC process and software boundaries for the laptop-only BAS lab.

This document supplements, rather than replaces, the [North American HVAC Reference Sequence](../01-common-object-model/north-american-hvac-reference-sequence.md), the [Canadian HVAC engineering design package](README.md), and the [laptop-only HVAC lab](../../exercises/hvac-laptop-lab.md).

This is a teaching model. It is not a construction specification, a certified controller design, or a substitute for project-specific mechanical/electrical engineering.

## 1. Design intent

Develop a virtual HVAC system that behaves like a simplified real air-handling application. The lab must model the process and its control responsibilities, not merely generate unrelated random sensor values.

The system shall support:

- A VFD-driven supply fan.
- Outdoor-air and return-air mixing dampers.
- Filter differential-pressure monitoring.
- Hydronic preheat and chilled-water cooling coil concepts.
- Supply-air temperature measurement and control.
- Supply-duct static-pressure measurement and control.
- One initial pressure-independent VAV terminal, with an architecture expandable to four terminals.
- Zone temperature, occupancy, airflow measurement and damper control.
- Optional VAV hot-water reheat.
- DDC operating modes, permissives, alarms and fault injection.
- Modbus TCP exposure for independent supervisory clients.
- A Node.js graphical SCADA and a separate Node-RED integration/acquisition workflow.

## 2. Reference process arrangement

The reference air path is:

```text
Outdoor air ---- OA damper ----+
                               |
                               v
                         Mixing section
                               ^
                               |
Return air ---- RA damper -----+
                               |
                               v
                         Filter bank
                               |
                         Preheat coil
                               |
                        Cooling coil
                               |
                     VFD-driven supply fan
                               |
                         Supply duct
                               |
                  +------------+------------+
                  |            |            |
                VAV-101      VAV-102      VAV-103 ... (future)
                  |            |            |
                Zone 101     Zone 102     Zone 103
                  +------------+------------+
                               |
                          Return air
```

The initial executable build may enable only VAV-101. The equipment model and point namespace must not prevent later addition of VAV-102 through VAV-104.

The selected reference design includes a return-air path and relief arrangement. A return fan is not assumed in the baseline. Chiller, boiler, pumps and central hydronic plant are outside the first AHU simulation boundary.

## 3. Software and control boundaries

| Layer | Initial implementation | Responsibility |
|---|---|---|
| Virtual process / plant | Python module | Air, fan, coil, damper, duct and zone response |
| Virtual DDCs | Python modules/classes | Separate AHU DDC and one local VAV DDC instance per terminal; modes, permissives, PID loops, sequencing, alarms and virtual I/O |
| Modbus TCP server | Python service | Expose controller points to clients; validate supervisory writes |
| Node.js SCADA backend | Node.js | Modbus client, application API, command validation, live data service |
| Node.js web HMI | Browser UI | AHU/VAV graphics, controller graphic, operator controls, alarms and trends |
| Node-RED | Existing Node-RED runtime | Integration experiments, independent polling, protocol diagnostics and historian acquisition |
| PostgreSQL | Existing `automation_platform` database | Historical point samples |
| Grafana | Existing Grafana instance | Historian trends and analytics |

The Python process model and DDC logic must be separate modules with defined interfaces, even if they initially run in one Python process. The AHU DDC and each VAV terminal DDC are separate controller instances. Initially, AHU/VAV coordination uses an internal software interface rather than Modbus polling for fast local control. This permits later replacement of virtual controllers with real controllers without rewriting the process model or SCADA.

### 3.1 Data paths

**Control and live supervisory path**

```text
Node.js Web HMI
    -> Node.js SCADA backend (Modbus TCP client)
    -> Python Modbus TCP server / virtual DDC
    -> virtual I/O and process model
    -> feedback returned to the HMI
```

**Historian path**

```text
Python Modbus TCP server
    -> Node-RED Modbus client
    -> validation and engineering-unit conversion
    -> PostgreSQL: automation_platform.public.point_history
    -> Grafana
```

Node-RED may be used as an independent diagnostic client during tests. Avoid creating duplicate historian records by ensuring that only the designated acquisition flow writes a given sample stream.

Node.js and Node-RED are both clients; neither is the local DDC or the authoritative owner of fast control loops.

## 4. Virtual DDC and field I/O model

Represent controller I/O explicitly:

- AI: analog measurements such as temperature, pressure, airflow and current.
- AO: modulating outputs such as fan speed reference, valve command and damper command.
- BI: discrete feedback such as VFD run, fault, freezestat and smoke shutdown status.
- BO: maintained outputs such as VFD run enable and equipment enable.

For each point, preserve the distinction between:
1. supervisory request or setpoint;
2. DDC logic and internal state;
3. physical-style controller output;
4. simulated equipment response;
5. feedback/status;
6. alarm derived from abnormal behavior.

A simulated feedback value is model-generated. It is not independent physical proof.

## 5. Initial equipment and point groups

### AHU-101

- Operating mode and effective occupied state.
- AHU enable request and reset request.
- Supply-fan run output, VFD running feedback and VFD fault.
- Fan speed command, speed feedback and frequency.
- Supply-air, mixed-air, outdoor-air and return-air temperatures.
- Supply-duct static pressure.
- Filter differential pressure.
- Cooling-valve command and position feedback.
- Outdoor-air and return-air damper command/position.
- Freeze protection, smoke shutdown and general alarm status.
- Optional supply airflow and motor current.

### VAV-101 (first terminal)

- Zone temperature and zone temperature setpoint.
- Occupancy state and optional momentary override request.
- Minimum, maximum and active airflow setpoints.
- Measured airflow.
- Damper output and position feedback.
- Optional reheat valve command/feedback and discharge-air temperature.
- Low-airflow and zone-temperature-deviation alarms.

Additional VAV terminals shall use the same point template with distinct equipment IDs and zone relationships.

## 6. Process-model behavior

The process model shall be deterministic enough to test and explain, but dynamic enough to show cause and effect. Use configurable parameters and bounded time steps.

### 6.1 Fan and duct

- Fan speed follows the DDC VFD speed reference with a configurable ramp rate.
- Fan frequency is derived from the configured drive base frequency and normalized speed reference.
- Duct static pressure rises with fan speed and changes with terminal damper demand/airflow.
- Fan run feedback is generated separately from the run output and may be forced false for failed-start exercises.
- Fan fault injection shall stop or inhibit the simulated fan according to the exercise scenario.

A simplified fan affinity relationship may be used for teaching, but the model must identify it as an approximation and must not claim to predict a selected fan's certified curve.

### 6.2 Air temperatures and coils

- Outdoor-air, return-air and mixed-air temperatures are related through a configurable mixing calculation.
- Filter and duct sections may introduce configurable pressure losses.
- Coil response shall have a configurable thermal lag; valve movement must not change supply-air temperature instantaneously.
- Cooling-valve opening increases cooling effect within configured limits.
- Preheat/reheat behavior is optional and must be represented separately from cooling.
- Thermal behavior must remain bounded and use explicit units.

The first version may use a simplified lumped thermal model. It is not a psychrometric model and does not calculate latent load, condensation or coil performance from manufacturer data.

### 6.3 Filter

Filter differential pressure shall vary with airflow and a configurable filter-resistance factor. A dirty-filter scenario may increase the resistance factor. The service alarm threshold remains a configurable teaching parameter; it must not be presented as a real filter manufacturer's final resistance.

### 6.4 VAV and zone

- The VAV controller calculates an active airflow setpoint from zone demand, occupancy and minimum/maximum airflow limits.
- A local airflow loop modulates the terminal damper to maintain measured airflow at the active setpoint.
- Damper position affects terminal airflow; duct static pressure also affects the airflow relationship.
- Zone temperature responds gradually to supply-air conditions, airflow and a simplified zone load.
- Optional reheat is a separate heating effect and is not merged with primary-air damper control.

## 7. Control ownership

- AHU DDC owns AHU mode, fan sequencing, fan proof, duct static-pressure control, AHU temperature control, permissives and AHU alarms.
- Each VAV DDC owns zone demand calculation, active airflow setpoint, airflow loop, damper output and optional reheat.
- BAS/SCADA owns schedules, graphics, approved supervisory requests/setpoints, alarm presentation, trends and operator interaction.
- Fire/life-safety functions remain outside the teaching controller's authority. The lab may simulate an external smoke shutdown input to demonstrate an interlock, but it does not implement or replace a fire alarm system.

## 8. Units and numeric representation

The virtual process model and DDC calculations use SI units internally (for example °C, m³/s and Pa). The Modbus register map defines an explicit wire unit, raw type and scaling for each point; the protocol adapter converts between the wire representation and internal SI values.

The initial HMI displays North American customary HVAC units (°F, CFM and in. w.c.). After the core project is complete, a settings menu will allow the user to select display units. Conversion occurs at the presentation boundary. Changing a display preference must not rewrite Modbus values or historian records.

Preserve all existing historian records and their recorded units. The existing legacy supply-air-temperature historian stream remains in °F. New historian points should be normalized to their documented canonical SI unit by the acquisition/conversion stage, with the unit stored explicitly for every sample.

The legacy supply-air temperature point remains:
- Equipment: `AHU-101`
- Point: `supply_air_temperature`
- Modbus TCP FC04, offset 0 (reference 30001)
- 16-bit positive UINT16 register; raw value divided by 10 gives °F
- Existing positive-temperature values and historical values retain their current representation.

## 9. Graphical presentation

The Node.js HMI shall provide:

1. System overview.
2. Animated AHU process graphic.
3. DDC controller / I/O graphic.
4. PID loop faceplates.
5. VAV terminal and zone graphic.
6. Alarm summary and alarm history.
7. Live values and historical trends.
8. Communication and point-quality diagnostics.

Graphics should display measured values, setpoints, controller outputs, equipment feedback and alarms as distinct attributes. Animation is for visualization; it must not imply a physical state when feedback is unavailable or stale.

The DDC graphic may be inspired by the general appearance of commercial DDC panels, but it must be an original training graphic. Do not use Johnson Controls logos, proprietary product artwork or imply that the virtual controller is a genuine Johnson Controls product.

## 10. Real-equipment migration boundary

The virtual process and virtual DDC are replaceable components. The canonical point semantics, supervisory application and historian interface should remain stable.

A future real-system integration must:
- identify the actual controller and approved protocol/interface;
- begin with authorized read-only access;
- validate point names, units, scaling, status semantics and update rates;
- confirm network segmentation and access controls;
- avoid writes to the live controller until separately authorized and reviewed;
- keep local control and protective functions autonomous if the supervisory network or historian fails.

## 11. Safety and scope

All process values, outputs, interlocks and faults in this lab are simulated. Do not connect this Python server or student HMI to live building controls or life-safety systems. Real protective circuits, smoke control, freeze protection, electrical protection, actuator fail positions and alarm priorities require project-specific design and commissioning.

## 12. Detailed design specifications\n\n- [Architecture Decision Record](architecture-decision-record.md)\n- [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md)\n- [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md)\n- [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md)\n- [AHU/VAV Virtual Process Model](AHU-VAV-virtual-process-model.md)\n\n## 13. Related specifications

- [AHU-101 DDC Control Sequence](AHU-101-DDC-control-sequence.md)
- [AHU/VAV Modbus TCP Register Map](../../02-modbus-tcp/hvac-ahuvav-register-map.md)
- [AHU-101 engineering sequence](AHU-101-sequence-of-operation.md)
- [Functional P&ID](AHU-101-functional-PID.md)
- [Instrument Index](AHU-101-instrument-index.md)
- [Laptop-only HVAC lab](../../exercises/hvac-laptop-lab.md)
