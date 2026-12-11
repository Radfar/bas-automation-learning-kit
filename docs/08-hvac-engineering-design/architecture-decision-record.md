# AHU/VAV Virtual Lab — Architecture Decision Record

## Status

**Status:** Detailed design baseline completed and approved; simulator implementation remains pending.  
**Applies to:** Milestone 1 expansion, Stage 1B onward.  
**System:** AHU-101 with pressure-independent VAV-101 through VAV-104.

This record consolidates the agreed architecture. Where an earlier draft conflicts with this record, this decision record governs until the affected detailed specification is revised.

## 1. System architecture

The lab will use the following logical architecture:

```text
                         Node.js Web HMI
                                |
                                v
                    Node.js SCADA backend
                       |              |
                 Modbus TCP       WebSocket/API
                       |              |
                       v              v
              Python Modbus server   Browser clients
                       |
                       v
                 Virtual DDC layer
                  /            \
             AHU DDC         VAV DDC instances
                                |
                                v
                       Virtual I/O interface
                                |
                                v
                       Virtual HVAC process
                                |
                                v
                         Process feedback

    Python Modbus server -> Node-RED acquisition -> PostgreSQL
                                                    |
                                                    v
                                                  Grafana
```

The Python process model, virtual I/O, and DDC logic are separate software responsibilities. They may initially run in one Python application, but their interfaces must remain explicit.

## 2. Controller responsibilities

### 2.1 AHU DDC — central air-handling controller

The AHU DDC owns:
- AHU operating mode and effective operating demand.
- AHU enable/permissive evaluation.
- Supply-fan sequencing, VFD run output, and fan proof.
- Supply-duct static-pressure control and fan-speed reference.
- AHU supply-air temperature control.
- Outdoor/return/relief damper sequences and ventilation functions as they are implemented.
- AHU-level alarms, interlocks, and reset handling.

### 2.2 VAV DDC — local VAV terminal controller

**VAV DDC means the local controller for an individual VAV terminal unit.** Each terminal has its own controller instance; VAV-101 is implemented first, and the same controller design is then instantiated for VAV-102 through VAV-104.

Each VAV controller owns:
- Zone temperature and occupancy inputs.
- Minimum, maximum, and active airflow setpoints.
- Local airflow control loop.
- Damper actuator command and position feedback.
- Optional terminal reheat control and discharge-air monitoring.
- Local zone alarms and status.

The AHU DDC does not directly modulate individual VAV dampers. It supplies the central air system and may use aggregated VAV demand for later static-pressure reset strategies. Each VAV controller independently regulates its terminal.

### 2.3 Controller-to-controller data exchange

Initially, AHU/VAV coordination will use a defined internal software interface within the virtual application. It will not depend on Modbus client polling for fast local control. The interface may later be mapped to BACnet or another suitable BAS integration protocol. Modbus TCP remains the learning interface for supervisory access and point acquisition.

## 3. Process, control, and protocol boundaries

- **Virtual process model:** Models air, fan, duct, dampers, filters, coils, terminal airflow, and zone thermal response.
- **Virtual I/O:** Separates AI/AO/BI/BO values and simulated equipment feedback from controller logic.
- **Virtual DDC:** Executes local sequences, PID loops, permissives, and alarms.
- **Modbus TCP server:** Publishes selected points and validates approved supervisory writes. It is not the control algorithm.
- **Node.js SCADA backend:** Acts as the Modbus client, validates operator requests, provides application APIs, and distributes live values.
- **Browser HMI:** Presents graphics and operator controls. It does not communicate directly with Modbus.
- **Node-RED:** Remains an independent acquisition, validation, protocol-diagnostic, and historian pipeline. It is not part of any fast control loop.
- **PostgreSQL:** Stores historical samples in the existing `automation_platform` database.
- **Grafana:** Provides historian trends and analytics.

The existing Node-RED flow remains the operational baseline. Do not replace it wholesale. Avoid duplicate historian records: only the designated acquisition flow should write a given point/sample stream. Node.js live polling must not also insert the same samples.

## 4. Engineering-unit policy

### 4.1 Internal engineering basis

The virtual process model and DDC calculations use SI units as their internal engineering basis. Point metadata must identify the canonical unit and any protocol/wire representation explicitly.

Typical internal HVAC units include:
- Temperature: °C
- Airflow: m³/s
- Pressure: Pa
- Differential pressure: Pa
- Electrical current: A
- Frequency: Hz
- Modulating position/speed: %

### 4.2 Modbus compatibility and wire representation

The Modbus register map defines the wire unit, raw data type, scaling, and signedness for every point. Conversion between Modbus representation and internal SI values occurs in the protocol adapter; values must never be silently reinterpreted.

The existing legacy point is immutable for compatibility:
- `AHU-101.supply_air_temperature`
- FC04, offset 0, reference 30001
- raw value / 10 = °F
- Existing positive raw values and historical `degF` records remain unchanged.

Other points must have explicit wire-unit definitions in the register map before implementation. The current teaching map uses North American customary HVAC representations for its initial HMI-facing values; the adapter converts these to SI for internal process/control use.

### 4.3 Historian and HMI presentation

- Preserve all existing historian records and their recorded units.
- The legacy supply-air-temperature stream remains in °F.
- New historian points must store an explicit unit with each sample; new points should be normalized to their documented canonical SI unit by the acquisition/conversion stage.
- The HMI initially defaults to North American customary display units: °F, CFM, and in. w.c.
- After the core project is complete, add a user setting for preferred display units. The HMI converts from canonical values at the presentation boundary. Changing the display preference must not rewrite Modbus registers or historian records.
- Grafana panels must use the unit appropriate to the stored series and must not mix values with different units without explicit conversion.

## 5. Full engineering reference versus staged simulation

The engineering reference remains the complete hypothetical commercial AHU/VAV system. It includes:
- Outdoor-air and return-air dampers and a relief-air arrangement.
- Outdoor-airflow measurement station (AFMS-101).
- Filter differential-pressure monitoring.
- Hydronic preheat and chilled-water cooling coils.
- VFD-driven supply fan and duct static-pressure control.
- High-static pressure protection (PSH-101), freezestat (FS-101), and external smoke shutdown interface (SD-101).
- Four pressure-independent VAV terminals with local controllers and optional hot-water reheat.

The executable lab will implement this scope incrementally. A component being deferred from an early stage does not remove it from the engineering reference. The point list and Modbus allocation for each deferred component must be specified before that component is implemented. Do not invent field ranges, alarm thresholds, or equipment performance data where the engineering design basis is still TBD.

## 6. Command, output, feedback, and alarm semantics

Every controllable equipment function must distinguish:
1. Supervisory request or setpoint.
2. DDC decision/state after evaluating mode and permissives.
3. Controller output (BO/AO).
4. Simulated equipment response.
5. Independent-style feedback/status.
6. Alarm derived from abnormal behavior.

A successful Modbus write confirms protocol-layer acceptance only. It does not prove that the DDC granted the request or that equipment operated. Local controller interlocks take priority over supervisory requests. Fire/life-safety and other required protective functions remain outside this educational controller's authority.

The precedence between occupancy scheduling/mode requests and the maintained AHU enable request is defined in the [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md). The AHU enable request is a master permission, while the mode request selects schedule/mode intent; neither is a direct fan output.

The point-level I/O ownership and register allocation are documented in the [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md), the process equations and simulation assumptions in the [Virtual Process Model](AHU-VAV-virtual-process-model.md), and the in-process controller contract in the [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md).\n\n## 7. Staged implementation

1. Preserve and regression-test the existing AHU temperature pipeline.
2. Build the AHU process model, virtual I/O, and AHU DDC foundation.
3. Add fan sequencing, feedback, and fault behavior.
4. Add duct static-pressure process response and PID.
5. Add cooling-coil response and supply-air-temperature PID.
6. Add the remaining AHU reference functions in planned increments: dampers, ventilation/AFMS, filter, preheat, relief, and protective-status simulations.
7. Add VAV-101 process model and its own local VAV controller.
8. Validate AHU/VAV coordination and add VAV-102 through VAV-104 using the same controller template.
9. Connect the Node.js HMI to the stable supervisory interface.
10. Mature Node-RED quality handling, historian acquisition, PostgreSQL queries, and Grafana dashboards.

Each stage requires documented points, units, register mapping, repeatable tests, and verification before the next stage begins.

## 8. Preservation and safety constraints

- Preserve the existing `automation_platform.public.point_history` table and all records.
- Do not drop, truncate, recreate, or rewrite the historian table.
- Do not modify the separate `building_irrigation` database.
- Preserve FC04 offset 0 / reference 30001 exactly.
- Keep the existing Node-RED acquisition flow operational and make only incremental, verified changes.
- All process values and equipment responses are simulated. Do not connect this lab to live HVAC, fire/life-safety, or industrial control equipment.

## 9. Related specifications

- [Virtual system design](AHU-101-virtual-system-design.md)
- [AHU DDC control sequence](AHU-101-DDC-control-sequence.md)
- [Engineering reference package](README.md)
- [AHU/VAV Modbus TCP register map](../../02-modbus-tcp/hvac-ahuvav-register-map.md)\n- [AHU/VAV Command Semantics](AHU-VAV-command-semantics.md)\n- [AHU/VAV Controller Interface](AHU-VAV-controller-interface.md)\n- [AHU/VAV Point and I/O Schedule](AHU-VAV-point-and-io-schedule.md)\n- [AHU/VAV Virtual Process Model](AHU-VAV-virtual-process-model.md)
- [AHU/VAV Alarm and Fault Matrix](AHU-VAV-alarm-and-fault-matrix.md)
- [Milestone 1 expansion plan](../milestone-1-expansion-plan.md)
