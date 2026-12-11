# Canadian Commercial HVAC Engineering Design — Reference Project

## Purpose

This folder develops the repository's existing AHU/VAV learning example into a coordinated, documentation-first engineering case study. The reference is a **hypothetical Ontario commercial office building** using a central air-handling unit (AHU-101) and four pressure-independent single-duct VAV terminal units.

The design is intended for learning, portfolio development and protocol simulation. It is not a construction-ready design, a substitute for a professional engineer's sealed documents, or evidence of work performed on an operating Canadian building.

## 1. Reference design basis

| Item | Reference assumption | Design status |
|---|---|---|
| Jurisdiction | Ontario, Canada | Confirm project municipality and authority having jurisdiction (AHJ) |
| Building use | Commercial office | Hypothetical |
| Air system | Single-duct, multiple-zone VAV | Selected for learning case |
| AHU | One central AHU, AHU-101 | Selected |
| Supply fan | VFD-driven | Selected |
| Return arrangement | Return-air duct with modulating return-air damper; relief path with modulating relief damper | Selected concept; mechanical design to verify |
| Outdoor air | Motorized outdoor-air damper and airflow measurement station | Selected concept |
| Filtration | Filter bank with differential-pressure monitoring | Selected |
| Heating | Hydronic preheat coil in AHU; hydronic reheat at VAV terminals | Selected learning configuration; coil selection TBD |
| Cooling | Chilled-water cooling coil | Selected learning configuration; coil selection TBD |
| Terminal units | VAV-101 through VAV-104; pressure-independent airflow control | Selected |
| Terminal reheat | Hot-water reheat, subject to zone design | Included in reference sequence |
| BAS network | BACnet/IP supervisory integration; local DDC at AHU and VAVs | Reference architecture |
| Learning protocol | Modbus TCP mapping is an educational protocol exercise, not a claim that Modbus is the normal BAS field protocol for every device | Explicit boundary |
| Units | SI design data with North American customary equivalents where useful | Project convention |

### 1.1 System boundary

Included:
- AHU air path, mixing dampers, filter, hydronic coils and supply fan.
- AHU field instrumentation, safety/permissive interfaces and VFD points.
- Four VAV terminal controllers, airflow sensing, zone temperature and optional reheat.
- Outdoor-airflow measurement and minimum-ventilation control concept.
- Building-pressure monitoring/control concept using a relief damper, if required by the final mechanical design.
- BAS points, sequences, alarms, drawings and commissioning test cases.

Excluded from this first package:
- Chiller, boiler, cooling tower and central pumping-plant sizing or sequences.
- Full building duct sizing, diffuser selection, load calculations and energy modelling.
- Fire alarm and smoke-control system design.
- Stairwell pressurization, isolation rooms, laboratories and other critical-space pressure systems.
- Detailed electrical power distribution, short-circuit/coordination studies and code-compliant panel construction.

## 2. Functional system arrangement

The selected learning configuration is:

1. Outdoor air enters through a motorized outdoor-air damper and an airflow measurement station.
2. Return air enters the mixing box through a modulating return-air damper.
3. Mixed air passes through the filter bank, hydronic preheat coil and chilled-water cooling coil.
4. The VFD-driven supply fan delivers air to the main supply duct.
5. A duct static-pressure transmitter provides feedback to the AHU DDC controller.
6. Four pressure-independent VAV terminals regulate zone airflow. The VAV controllers use their own airflow pickup/sensor and zone temperature input.
7. Hot-water reheat is available at the VAV terminals where required by the zone design.
8. A relief damper provides the designed relief path. A building-to-outdoor differential-pressure transmitter is included only if the selected pressurization strategy uses direct pressure feedback.

**No return fan is assumed in this baseline.** If the mechanical design later selects a return fan, airflow tracking and return-fan control points must be added as a documented variant.

## 3. Engineering principles for instrumentation

- Every instrument must have a defined measurement purpose, location, engineering unit, signal/interface, controller owner, alarm/control use and commissioning check.
- Do not assign transmitter ranges or alarm thresholds before equipment selections, pressure-loss calculations, manufacturer data and the control sequence are available.
- A filter differential-pressure transmitter measures pressure drop across the filter. Its service threshold must be based on the selected filter's manufacturer data and the specified maintenance strategy.
- A duct static-pressure transmitter measures duct static pressure relative to its reference. Its location must represent the critical/index portion of the VAV distribution and avoid unsuitable turbulent locations.
- A VAV airflow pickup measures differential pressure across the terminal's flow-measuring element. The VAV controller converts that signal to airflow using the terminal manufacturer's calibration/flow coefficient.
- VFD run status, airflow proof and fan-performance monitoring are different concepts. Do not treat one as an automatic substitute for another.
- A freezestat and high-static limit may be hardwired protective devices. BAS graphics and alarms do not replace the required protective circuit.
- Fire alarm and smoke-control functions remain under the approved fire/life-safety design and authority having jurisdiction.

## 4. Controls architecture

- AHU-101 has a local DDC controller responsible for AHU operating modes, safeties/permissives, fan control, duct static pressure and AHU temperature/ventilation loops.
- Each VAV terminal has a local controller responsible for zone temperature logic, airflow setpoint calculation, airflow control, damper actuation and optional reheat.
- The BAS supervises schedules, setpoints, alarms, trends, graphics and network integration.
- BACnet is the reference BAS integration protocol. The repository's Modbus TCP phase will expose the same canonical equipment semantics through a learning register map.
- Fast closed-loop control and protective functions remain local to the appropriate controller/hardwired circuit; they must not depend on a cloud connection or an HMI write.

## 5. Canadian code and standards workflow

For an Ontario project, the design team must confirm the code edition and amendments applicable to the permit/application date and the local AHJ. The Ontario 2024 Building Code Compendium is updated over time; the current online compendium notes amendments through July 22, 2026. Do not assume that a design reference or older PDF is the legally applicable text for a future project.

The design review should identify, as applicable:
- Ontario Building Code, including HVAC and ventilation provisions.
- Applicable National Energy Code for Buildings edition and provincial amendments.
- ANSI/ASHRAE 62.1 for ventilation and acceptable indoor air quality.
- ANSI/ASHRAE 90.1 or applicable energy-code pathway.
- ASHRAE Guideline 36 for high-performance sequences, selected to match the actual AHU/VAV configuration.
- ASHRAE Handbooks, HRAI guidance and SMACNA duct construction/installation guidance.
- CSA B214 where hydronic heating-system installation is in scope.
- Applicable fire alarm, smoke-control and integrated life-safety requirements, including the relevant ULC/CSA standards and AHJ direction.
- Project commissioning requirements; PSPC's office-building reference points to its commissioning manual and emphasizes point-to-point checks and functional testing of sequences.

This repository summarizes design intent for learning. It does not reproduce copyrighted standards or establish compliance.

## Student terminology

Students can use the [BAS/HVAC terminology glossary](student-terminology-glossary.md) alongside the engineering documents. It defines common equipment, instrumentation, control, commissioning and protocol jargon.

## 6. Documents in this folder

| Document | Purpose |
|---|---|
| [AHU-101 Instrument Index](AHU-101-instrument-index.md) / [CSV schedule](AHU-101-instrument-index.csv) | Instrument tags, location, function, signal, units and selection status |
| [AHU-101 Functional P&ID](AHU-101-functional-PID.md) | Air path, hydronic interfaces, instruments and control relationships |
| [AHU-101 Sequence of Operation](AHU-101-sequence-of-operation.md) | Reference engineering sequence, operating modes, control loops, safeties and alarms |
| [AHU-101 Virtual System Design](AHU-101-virtual-system-design.md) | Laptop process model, software architecture, DDC/SCADA boundaries and real-system migration strategy |
| [AHU-101 DDC Control Sequence](AHU-101-DDC-control-sequence.md) | Detailed AHU and local VAV control sequences, PID behavior, interlocks, alarms and tests |
| [Architecture Decision Record](architecture-decision-record.md) | Agreed controller boundaries, SI/customary unit policy, data paths and architecture decisions |
| [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md) | Supervisory command meaning, mode precedence, protective priority and reset behavior |
| [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md) | In-process AHU/VAV controller data contract and loss-of-data behavior |
| [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md) | Canonical points, virtual I/O ownership and register allocation summary |
| [AHU/VAV Virtual Process Model](AHU-VAV-virtual-process-model.md) | Process equations, dynamic response, assumptions, configuration and fault scenarios |
| [AHU/VAV Alarm and Fault Matrix](AHU-VAV-alarm-and-fault-matrix.md) | Alarm sources, severity groups, latching, simulated responses and reset tests |
| [VAV Terminal Instrumentation](VAV-terminal-instrumentation.md) | Pressure-independent airflow and zone-level points |
| [Drawing Register](drawing-register.md) | Proposed CAD and controls deliverables |
| [Engineering References](references.md) | Public Canadian, ASHRAE and manufacturer references |

## 7. Relationship to the virtual lab

The engineering reference package describes the hypothetical commercial HVAC system. The laptop implementation is specified separately in the [virtual system design](AHU-101-virtual-system-design.md), [DDC control sequence](AHU-101-DDC-control-sequence.md), and [Modbus TCP register map](../02-modbus-tcp/hvac-ahuvav-register-map.md). The virtual lab is a simplified educational model and must not be treated as a construction or commissioning design. The agreed software architecture, AHU/VAV controller responsibilities, unit policy, and implementation boundaries are consolidated in the [Architecture Decision Record](architecture-decision-record.md).

## 8. Next engineering decisions

The virtual-lab architecture and detailed software design baseline are documented. The following real-building engineering inputs remain TBD and must be established before treating the reference as a project-specific design:
- Building location and outdoor design conditions.
- Occupancy, zone areas, design population and ventilation calculations.
- AHU airflow, fan selection, external static pressure and duct layout.
- Filter type/stages and clean/final resistance.
- Coil capacities, entering/leaving water and air conditions, and valve selections.
- VAV minimum/maximum airflow and zone heating/cooling loads.
- Outdoor-air damper arrangement and selected airflow measurement method.
- Building pressurization strategy and relief/exhaust arrangement.
- Controller hardware, available I/O, actuator interfaces, network topology and point ownership.
- Alarm priorities, setpoints, time delays and functional test acceptance criteria.

Until those decisions exist, values marked **TBD by design / submittal** must remain unfilled rather than being replaced with invented defaults.
