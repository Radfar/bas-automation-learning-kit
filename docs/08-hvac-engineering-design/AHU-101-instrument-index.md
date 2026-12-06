# AHU-101 Instrument Index

## Document status

**Reference design / preliminary instrument index.** Tags and functions are proposed for the learning project. Instrument ranges, exact locations, alarm thresholds, power supplies and final signal interfaces remain subject to design calculations, selected equipment, vendor submittals and controller I/O capability.

A spreadsheet-ready version is available as [AHU-101-instrument-index.csv](AHU-101-instrument-index.csv).

## 1. Tagging convention

The tags below use common functional letter conventions for readability:
- **TT** — temperature transmitter
- **PDT** — differential-pressure transmitter
- **PSH** — pressure switch, high
- **FS** — freezestat / low-temperature limit switch
- **AFMS** — airflow measurement station
- **AFS** — airflow switch / independent airflow proof (where selected)
- **SD** — duct smoke detector / fire-alarm interface
- **VFD** — variable-frequency drive

This is a project learning convention, not a claim that the list is a complete ISA-5.1-compliant instrument specification. Final project tag rules and symbol legends must be approved and used consistently across drawings.

## 2. AHU-101 instrument schedule

| Tag | Device / service | Measurement or action | Proposed location | Interface to DDC/BAS | Status |
|---|---|---|---|---|---|
| TT-101 | Outdoor-air temperature | Outdoor dry-bulb temperature | Outdoor-air intake, representative shaded location upstream of mixing | AI; thermistor, RTD transmitter or network point per selected device | Core |
| TT-102 | Return-air temperature | Return-air temperature | Return-air duct upstream of mixing box | AI | Core |
| TT-103 | Mixed-air temperature | Mixed-air temperature | Downstream of mixing dampers where air is adequately mixed | AI; averaging element if duct geometry/mixing requires | Core |
| TT-104 | Supply-air temperature | Supply-air temperature for AHU control and monitoring | Supply duct downstream of coils and fan, at a representative location | AI | Core |
| TT-105 | Preheat-coil leaving-air temperature | Preheat performance / low-temperature monitoring | Downstream of preheat coil | AI | Optional monitoring point; freeze protection remains separate |
| TT-106 | Cooling-coil leaving-air temperature | Cooling/dehumidification performance | Downstream of cooling coil, before downstream components that materially alter temperature | AI | Optional monitoring point |
| PDT-101 | Filter differential pressure | Pressure drop across filter bank | High and low pressure pickup points on opposite sides of filter bank | AI; 4–20 mA or 0–10 V per controller/device selection | Recommended |
| PDT-102 | Supply-duct static pressure | Main supply-duct static pressure relative to reference | Main supply duct at engineered index/critical location serving VAVs; avoid elbows, transitions and other disturbed flow regions | AI; differential-pressure transmitter, high port to duct and reference port to suitable reference location | Core for VAV fan pressure loop |
| PSH-101 | High duct static-pressure limit | Independent high-pressure trip/alarm contact | Supply duct at location selected by mechanical/control designer | DI; hardwired protective contact as designed | Recommended protective device; setpoint and reset philosophy TBD |
| AFMS-101 | Outdoor-airflow measurement station | Measured outdoor airflow | Outdoor-air duct in a manufacturer-approved straight/measurement section, coordinated with damper and mixing-box geometry | AI or approved network interface | Core for this reference's measured minimum-OA strategy |
| PDT-103 | Building-to-outdoor differential pressure | Building pressure relative to outdoor reference | Representative building pressure pickup and suitable outdoor static reference | AI; low-range differential-pressure transmitter | Conditional: only if direct building-pressure control/monitoring is selected |
| FS-101 | Low-temperature freezestat | Low-limit trip across heating/preheat coil face | Capillary/element arranged per manufacturer across the coil face | DI; hardwired safety/permissive circuit, plus BAS status where available | Core for this cold-climate learning configuration |
| SD-101 | Duct smoke detector interface | Smoke alarm / shutdown status | Location and sampling arrangement by fire-protection design | DI/status interface from approved fire-alarm system | Conditional on fire/life-safety design; not a BAS-designed detector circuit |
| AFS-101 | Supply airflow proof switch | Independent airflow-proving contact, if selected by the design | Supply fan discharge / supply duct at a manufacturer-approved representative location | DI; dry contact per device/controller design | Optional; use only when the approved fan-proof strategy requires it |
| VFD-101 | Supply fan drive interface | Run command, run status, fault, speed reference and speed feedback | AHU electrical/control panel and supply fan | DO/DI/AO/AI or approved network points, per drive and DDC design | Core |

### Notes on instrument selection

1. **Pressure ranges are deliberately TBD.** Select the filter transmitter range from the selected filter's clean and final resistance data. Select the duct-pressure range from calculated/commissioned operating pressure and controller resolution. Select the building-pressure range from the engineered building pressurization strategy.
2. **Do not use a fixed dirty-filter threshold without context.** The filter manufacturer's final recommended resistance and the owner's maintenance strategy govern the alarm. In VAV operation, filter pressure drop changes with airflow; the control strategy should account for operating airflow or use an appropriate commissioned alarm method.
3. **Duct static pressure, fan run status and airflow proof are different.** PDT-102 is the feedback for the supply duct static-pressure loop. VFD-101 provides drive status. AFS-101 is an optional independent airflow-proof switch where required by the approved sequence. A separate fan inlet/outlet pressure measurement may be added for diagnostics or fan-performance monitoring, but is not automatically a run-proof device.
4. **Outdoor airflow measurement method matters.** This reference uses an airflow measurement station (AFMS). ASHRAE Guideline 36 addenda distinguish configurations using a dedicated minimum-OA damper and differential-pressure measurement from configurations using an AFMS. A single common minimum-OA/economizer damper should not be paired with the unsupported single-common-damper/ΔP arrangement described in the cited addendum.
5. **Building pressure is conditional.** Do not add a building differential-pressure loop merely because a sensor is available. The mechanical design must establish the desired pressure relationship, reference location, relief path, operating modes, limits and response to doors/weather/stack effect.
6. **Freezestat is not an ordinary analog temperature point.** The protective action and reset method must follow the selected device, approved sequence and applicable design requirements. BAS monitoring is supplementary.
7. **Smoke-control interfaces are life-safety interfaces.** The fire alarm/smoke-control design and AHJ determine detector placement, cause-and-effect and equipment shutdown/operation. Do not implement these functions as ordinary software-only BAS logic.

## 3. Hydronic coil monitoring points

These are monitoring points for the AHU coil circuits; they do not define the central plant or pump-control design.

| Tag | Device / service | Location | Interface | Status |
|---|---|---|---|---|
| TT-201 | Chilled-water entering temperature | Cooling-coil entering water connection | AI | Optional monitoring |
| TT-202 | Chilled-water leaving temperature | Cooling-coil leaving water connection | AI | Optional monitoring |
| TT-203 | Heating-water entering temperature | Preheat-coil entering water connection | AI | Optional monitoring |
| TT-204 | Heating-water leaving temperature | Preheat-coil leaving water connection | AI | Optional monitoring |
| CHWV-101 | Chilled-water control valve | Cooling-coil branch | AO command; position feedback only if provided | Core modulating control device |
| HWV-101 | Heating-water control valve | Preheat-coil branch | AO command; position feedback only if provided | Core modulating control device |

Water-side flow measurement, coil differential pressure, balancing valves, strainers, isolation valves, drain/vent points and PICV selection are mechanical design/submittal items. Add BAS points only where the sequence, energy monitoring or commissioning scope requires them.

## 4. VAV terminal points

Four terminal units are included: VAV-101, VAV-102, VAV-103 and VAV-104. Each terminal is pressure-independent and has a local DDC controller.

| Point / device | Function | Physical source / destination | BAS representation |
|---|---|---|---|
| Zone temperature | Space temperature feedback | Room sensor connected to local VAV controller | Network AI / analog value |
| Zone temperature setpoint | Active occupied/unoccupied setpoint | Local sequence with BAS supervisory adjustment where permitted | Network AV |
| Airflow pickup / ΔP sensor | Differential pressure across VAV flow-measuring element | Integral or manufacturer-specified terminal pickup and sensor | Local controller input; airflow value exposed to BAS |
| Measured airflow | Calculated terminal airflow | VAV controller using manufacturer calibration/flow coefficient | Network AI / analog value, CFM or L/s |
| Airflow setpoint | Active minimum/maximum/temperature-reset airflow target | VAV control sequence | Network AV |
| Damper command | Modulating primary-air damper output | Local VAV controller to actuator | Network AO/AV |
| Damper position feedback | Actual position if supported by actuator/controller | Actuator feedback | Optional network AI/AV |
| Reheat valve command | Modulating hot-water reheat | Local VAV controller to valve actuator | Network AO/AV |
| Reheat discharge temperature | Optional discharge-air monitoring | Sensor downstream of reheat coil | Optional network AI |
| Occupancy state | Effective occupied/unoccupied state | Schedule and approved local override logic | Network BI/BV |
| Zone CO₂ | Demand-controlled ventilation input where justified | Occupied zone sensor | Conditional network AI |

## 5. Signal and unit conventions

The final signal must match the selected sensor, controller input module and wiring specification. Typical interfaces include:
- Temperature: thermistor/RTD input, 0–10 V, 4–20 mA or approved network sensor.
- Pressure and airflow transmitters: commonly 0–10 V or 4–20 mA, subject to device/controller selection.
- Switches and protective contacts: dry contact / DI as specified.
- Modulating actuators: 0–10 V, 2–10 V, floating-point, PWM or network command as specified by actuator and controller.
- VFD: hardwired run/status/speed interface or approved BACnet/Modbus integration, with command ownership and fallback behavior documented.

Use SI as the primary engineering basis (Pa, kPa, °C, L/s) and include customary equivalents (in. w.c., °F, CFM) where helpful for North American product literature and field work. Never store a numeric value without its unit and scaling metadata.

## 6. Required datasheet fields

For every selected instrument, complete:
- tag, service and equipment reference;
- manufacturer/model and approved equal, if specified;
- measurement principle and range;
- normal operating range and maximum allowable pressure/temperature;
- accuracy, repeatability and response time where relevant;
- output signal, power supply and electrical termination;
- process connection, tubing/probe and mounting details;
- enclosure/environmental rating;
- calibration/commissioning method;
- controller input/channel and BAS object reference;
- alarm/control function and setpoint source;
- drawing and specification references.

## 7. Commissioning checks

- Verify each tag and physical location against the approved drawing.
- Verify pressure tubing polarity: high and low ports are connected to the intended pressure pickup points.
- Verify zero, span, engineering units and controller scaling for each transmitter.
- Verify filter ΔP at representative operating airflow and compare with approved filter data.
- Verify duct static pressure at the selected index location and confirm the pressure loop responds in the correct direction.
- Verify outdoor airflow station installation orientation, straight-run requirements, calibration/factor and BAS scaling.
- Verify freezestat trip/reset and associated hardwired actions under an approved test procedure.
- Verify VAV airflow pickup tubing, terminal calibration, minimum/maximum airflow and damper response.
- Verify BAS values, trends, alarm routing and point-to-point documentation.

## References

See [Engineering References](references.md) for the Canadian code, PSPC, ASHRAE and manufacturer sources supporting this preliminary schedule.
