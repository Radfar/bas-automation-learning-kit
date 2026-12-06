# AHU-101 Sequence of Operation — Reference

## Status and application

This is a preliminary teaching sequence for the repository's hypothetical Ontario commercial-office AHU with four pressure-independent VAV terminals. It is structured around common North American DDC practice and ASHRAE Guideline 36 concepts, but it is not a verbatim reproduction of Guideline 36 and is not a construction specification.

The final sequence must be edited to match the selected equipment, ventilation calculations, fire/life-safety matrix, approved mechanical design, owner requirements and applicable code edition.

## 1. Control ownership

- **AHU DDC controller:** AHU operating mode, fan enable/permissives, fan proof, duct static-pressure loop, supply-air temperature loop, outdoor-airflow control, relief-damper/building-pressure loop if selected, and AHU alarms.
- **VAV local controllers:** zone temperature, active airflow setpoint, pressure-independent airflow loop, damper command and optional reheat.
- **BAS supervisor:** schedules, operator interface, approved setpoint adjustment, alarms, trends, graphics and system-level coordination.
- **Fire alarm / life safety:** owns its approved detection, smoke-control and cause-and-effect functions. BAS receives status/interface points as designed; it does not replace the fire-alarm system.

## 2. Operating modes

The project sequence shall define occupied, unoccupied, warmup, cooldown, setup and setback modes as applicable. For the learning model:
- Occupied: normal ventilation and zone comfort control.
- Unoccupied: fan and ventilation operation follow the approved setback/freeze-protection requirements.
- Warmup/cooldown: temporary operation to bring zones toward occupied setpoints.
- Setup: pre-occupancy operation where selected by the design.
- Setback: reduced heating/cooling protection where required.

The supply fan operating schedule must be coordinated with whether the system includes perimeter VAV reheat. Do not assume an occupied-only fan schedule is adequate for every VAV-reheat design.

## 3. Supply fan and VFD

1. The AHU controller determines the required operating state from schedule, supervisory enable, mode and local permissives.
2. If operation is required and all permissives are satisfied, the controller issues a maintained fan run command to VFD-101.
3. The VFD reports running status and fault status through the specified hardwired or network interface.
4. A configurable start-proof timer begins when the run command is issued.
5. If required run status and/or the specified independent airflow proof is not received before the timer expires, the controller generates a fan-fail-to-start alarm and performs the project-defined response.
6. The controller does not equate a run command with proof of airflow. VFD status, airflow proof and fan-performance diagnostics remain distinct signals.
7. On a normal stop, the controller stops the fan according to the approved shutdown sequence and places dampers/valves in their defined modes.

The independent proof method must be selected by the designer. AFS-101 is an optional airflow-proof switch if required by the approved sequence. A fan differential-pressure transmitter may be used for fan performance diagnostics, but it is not automatically the required run-proof device.

## 4. Supply duct static-pressure control

1. When the supply fan is enabled and operating, the AHU controller enables the duct static-pressure loop using PDT-102.
2. The loop modulates the VFD speed reference to maintain the active duct static-pressure setpoint.
3. The initial setpoint is established from the mechanical design and verified during testing, adjusting and balancing (TAB).
4. For the multi-zone VAV configuration, implement a trim-and-respond reset based on terminal requests/damper demand, following the selected Guideline 36 sequence and the actual number/type of VAV terminals.
5. Reset limits, trim/response increments, request thresholds, timing and fallback behavior must be documented and commissioned; do not insert arbitrary values into this reference.
6. If the pressure sensor fails or reports an implausible value, the controller shall use the project-approved fallback (e.g. a defined fixed pressure setpoint or controlled shutdown/alarm) and report the fault.

The pressure sensor must be installed at the engineered index/critical duct location. Sensor location and the initial pressure setpoint are linked to duct design and TAB results.

## 5. Supply-air temperature control

1. The AHU controller monitors TT-104.
2. The active supply-air temperature setpoint is determined by the approved operating mode and reset strategy.
3. In this reference configuration, the chilled-water valve is the normal AHU cooling/dehumidification control element. The hydronic preheat valve is used only as required by the approved preheat/freeze-protection strategy; it is not assumed to be the general zone-heating loop. Zone heating is primarily handled by the VAV terminal reheat sequence where reheat is installed. All coil control and low-limit constraints must match the selected equipment and approved design.
4. Coil leaving-air sensors TT-105/TT-106 are monitoring/diagnostic points unless the detailed sequence explicitly assigns them a control or limit function.
5. Sensor failure, valve command/feedback discrepancy (if feedback exists) and inability to maintain the setpoint generate alarms according to the approved alarm matrix.

## 6. Outdoor-air ventilation and economizer

1. Outdoor-air ventilation requirements are determined by the mechanical ventilation design and applicable code/standard pathway.
2. AFMS-101 measures outdoor airflow for the selected reference arrangement.
3. The controller modulates the outdoor-air and return-air dampers to maintain the required minimum outdoor airflow and to perform economizer operation when enabled by the approved sequence.
4. The measured airflow must be within the AFMS manufacturer's accuracy and installation conditions; airflow measurement station straight-run and velocity requirements must be observed.
5. Economizer enable/disable conditions, high/low outdoor-air limits, mixed-air low limit, damper minimum/maximum positions and failure responses are project-specific.
6. CO₂-based demand-controlled ventilation is included only where occupancy characteristics and the ventilation design justify it. CO₂ is not automatically required in every office zone.

ASHRAE Guideline 36 addenda distinguish OA damper arrangements and measurement methods. The final design must select a compatible combination rather than combining unrelated sensor/damper options.

## 7. Filter differential-pressure monitoring

1. PDT-101 measures differential pressure across the filter bank.
2. The controller trends filter ΔP and generates a filter service alarm using the approved filter-specific threshold/strategy.
3. The alarm threshold is taken from the selected filter manufacturer's published final resistance and owner maintenance requirements.
4. In a VAV system, filter pressure drop varies with airflow. The designer must decide whether to use airflow-normalized logic, a commissioned operating condition, or another approved strategy.
5. A filter alarm is a maintenance indication; it is not automatically a fan shutdown command.

## 8. Freeze protection

1. FS-101 is installed and wired as specified by the selected freezestat manufacturer and approved electrical/control design.
2. On a low-temperature trip, the hardwired protective circuit performs the engineered action. The BAS receives a status/alarm point where available.
3. The learning sequence may represent the typical protective intent: close outdoor-air path, stop/inhibit supply fan where required, drive the heating valve to its defined protective position and alarm.
4. The actual actions, valve fail position, fan response, manual/automatic reset and restart permissives must be confirmed by the mechanical engineer, controls designer, device manufacturer and AHJ as applicable.
5. Do not rely on software-only logic or a remote BAS connection for the required freeze-protection function.

## 9. Building pressure and relief damper

This section is conditional. It applies only if the mechanical design selects direct building-pressure control with a relief damper and PDT-103.

1. PDT-103 measures building pressure relative to a properly located outdoor static reference.
2. The controller modulates the relief damper to maintain the engineered pressure relationship when the AHU is in the applicable operating mode.
3. The pressure setpoint and alarm limits must be established from the building-envelope, exhaust, door-force, stack-effect and ventilation design.
4. The controller must account for sensor failure and operating modes. Do not use a pressure setpoint copied from another building.
5. If the project uses a different relief/return-fan arrangement, replace this section with the matching approved sequence.

PSPC's office-building reference calls for proper building pressurization and BAS alarm when pressurization falls below a predetermined low limit. It also notes negative pressure for certain exhaust/contaminant spaces. Those requirements do not imply one universal positive-pressure setpoint for all buildings.

## 10. VAV terminal sequence

For each VAV-101 through VAV-104:

1. The local controller reads zone temperature and effective occupancy.
2. It determines the active zone temperature setpoint and applicable airflow minimum/maximum limits.
3. It calculates the active airflow setpoint according to the selected single-duct pressure-independent sequence.
4. The terminal airflow pickup measures differential pressure across the manufacturer's flow-measuring element; the local controller calculates airflow using the terminal calibration/flow coefficient.
5. The local airflow loop modulates the primary-air damper to maintain the active airflow setpoint.
6. When heating is required and the terminal includes reheat, the controller sequences primary airflow and hot-water reheat according to the approved dual-maximum or other selected sequence.
7. The VAV controller exposes zone temperature, airflow, active setpoint, damper command/feedback (if supported), reheat command and alarm/status points to the BAS.
8. Low airflow, sensor failure, actuator fault and temperature deviation alarms use commissioned thresholds and delays.

## 11. Alarm and fault matrix — preliminary

| Alarm / condition | Source | Preliminary response | Notes |
|---|---|---|---|
| Supply fan fail to start | VFD status and AFS-101 if selected | Alarm; inhibit or stop according to approved sequence | Separate command and proof |
| VFD fault | VFD fault status | Alarm; stop/restart per drive and project logic | Reset only after cause cleared |
| High duct static pressure | PSH-101 and/or PDT-102 | Protective action per approved design; alarm | Independent limit contact where specified |
| Duct static pressure sensor fault | PDT-102 | Alarm; approved fallback | Define plausibility/failure detection |
| Dirty filter | PDT-101 | Maintenance alarm | Threshold from filter data and approved strategy |
| Low outdoor airflow | AFMS-101 | Alarm and corrective damper action | Ventilation design determines limit |
| Freezestat trip | FS-101 | Hardwired protective action and BAS alarm | Not software-only |
| Smoke/fire interface | SD-101 / fire alarm | Fire/life-safety cause-and-effect | Fire alarm authority owns action |
| Building pressure low/high | PDT-103 | Alarm and relief-damper response if selected | Setpoints are project-specific |
| VAV low airflow | VAV controller | Terminal alarm | Use commissioned min-flow and delay |
| Zone temperature deviation | VAV controller | BAS alarm after approved delay | Occupancy and deadband dependent |
| Sensor/network communication failure | Controller/device | Alarm and local fallback | Local loops must remain autonomous |

## 12. Commissioning / functional performance tests

At minimum, prepare and record:
- point-to-point checks for all physical and network points;
- calibration/verification of TT, PDT and AFMS devices;
- correct polarity and tubing connection for differential-pressure transmitters;
- filter ΔP trend at documented airflow conditions;
- fan start, proof timer, fault injection and reset test;
- duct static-pressure loop response and VFD direction;
- VAV airflow pickup calibration, minimum/maximum airflow and damper response;
- minimum outdoor-airflow measurement and damper control test;
- freeze-protection trip test under an approved safe procedure;
- relief/building-pressure test if that option is selected;
- BAS graphics, trends, alarms, schedules and operator permissions;
- sequence-by-sequence functional performance test and issue log.

PSPC's commissioning reference defines commissioning as verifying installation, functional testing and conformity to design intent; it specifically calls for point-to-point checks and detailed sequence testing. The project should maintain signed test records and a resolved issue log.
