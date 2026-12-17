# BAS & Industrial Automation Learning Kit

A documentation-first, hands-on learning environment for **Building Automation Systems (BAS)** and **Industrial Automation**.

The kit uses one protocol-neutral equipment model and progressively exposes it through industrial and building-automation communication protocols. The same process concepts should remain recognizable as the communication technology changes.

## Learning principle

> **One equipment model → multiple protocols → different clients and applications.**

We first define what each equipment item represents, which values it measures, which commands it accepts, and how it relates to other equipment. Protocol-specific mappings are added only after the common model is reviewed.

## Initial equipment library

The first release contains seven representative equipment models:

| Model ID | Equipment | Main domain |
|---|---|---|
| \`P-101\` | Pump | Industrial / BAS |
| \`VFD-101\` | Variable Frequency Drive | Industrial / BAS |
| \`VLV-101\` | Modulating / on-off valve | Industrial / BAS |
| \`T-101\` | Tank | Industrial process |
| \`AHU-101\` | Air Handling Unit | BAS / HVAC |
| \`VAV-101\` | Variable Air Volume terminal unit | BAS / HVAC |
| \`EM-101\` | Energy meter | Industrial / BAS |

These are **equipment templates and example instances**, not a claim that every real installation has the same points. Optional points and equipment variants are documented explicitly.

## Practical HVAC reference

The first realistic BAS application is a single-duct, pressure-independent VAV system:
- VFD-driven AHU supply fan;
- AHU duct static-pressure control;
- VAV terminal airflow control;
- zone temperature and occupancy;
- optional hot-water reheat.

The [AHU/VAV reference sequence](docs/01-common-object-model/north-american-hvac-reference-sequence.md) documents maintained fan enable, momentary reset/occupancy override events, controller I/O, feedback and the physical signal paths.

The [Canadian Commercial HVAC Engineering Design package](docs/08-hvac-engineering-design/README.md) expands this into a hypothetical Ontario office-building case study with four VAV terminals, an AHU instrument index, functional P&ID, sequence of operation, VAV instrumentation and a proposed CAD/document register. It is explicitly a preliminary learning design, not a construction specification.

The [laptop-only HVAC lab](exercises/hvac-laptop-lab.md) is designed around a virtual DDC controller, Modbus TCP server, Node.js Web HMI/SCADA and simulated process I/O. Students can program, operate, trend and troubleshoot the system without physical HVAC hardware. The current design specifications are the [AHU virtual system design](docs/08-hvac-engineering-design/AHU-101-virtual-system-design.md), [AHU DDC control sequence](docs/08-hvac-engineering-design/AHU-101-DDC-control-sequence.md), and [AHU/VAV Modbus TCP register map](docs/02-modbus-tcp/hvac-ahuvav-register-map.md).

The first executable exercise is [Milestone 1 — AHU temperature historian](exercises/milestone-1-ahu-temperature-pipeline.md): Python Modbus TCP simulator → Node-RED → PostgreSQL → Grafana. The integrated AHU/DDC and Modbus TCP lab can now be started with one command; see the run instructions below.

## Implementation milestones

- **Milestone 1 — Read-only AHU temperature historian:** implemented and tested. A simulated AHU supply-air temperature is read over Modbus TCP, converted to engineering units in Node-RED, and stored in PostgreSQL for later visualization and analysis.
- **Milestone 1 expansion — AHU/DDC/SCADA lab:** the virtual AHU/DDC runtime, read-only Node.js browser SCADA overview, and Modbus TCP server/client path are implemented. The Python Modbus adapter now exposes a 48-register FC04 block: 24 process/controller values at offsets 0-23 and their quality codes at offsets 24-47. The legacy SAT point at offset 0 remains UINT16 °F x 10, and the existing Node-RED FC04 offset 0/quantity 1 historian contract is preserved. The full block supports quality-aware reads while the legacy single-point request continues to reject invalid SAT. The Python-side 48-register expansion is implemented, CI-verified and locally accepted. The Node.js 48-point acquisition expansion and equipment-centred AHU HMI have been merged into \`main\` and locally accepted.
- **AHU 24-point historian preparation:** the Node.js SCADA exposes a read-only \`/api/telemetry\` snapshot endpoint with a per-acquisition ID. The 24-point historian mapping, value encodings, quality behavior and Node-RED batch-write flow are now implemented on the feature branch. The flow is disabled by default and targets only the disposable \`bas_learning_test\` database. It has not yet been run against PostgreSQL; the existing SAT-only historian remains unchanged.
- **Milestone 2 — Canonical equipment model and database design:** the seven YAML equipment templates, validation tooling, PostgreSQL DDL design and generated seed SQL are staged for review. Database execution, historian integration and protocol-address configuration remain deferred until the model is finalized and a separate implementation stage is authorized. Any future migration must preserve existing Milestone 1 history and must not alter the separate \`building_irrigation\` database.

### Run the integrated virtual AHU/DDC and Modbus TCP lab

With the project virtual environment active and \`pyModbusTCP==0.3.0\` installed:

\`\`\`powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
\`\`\`

The runner updates the AHU process/DDC every 100 ms by default and refreshes the full 48-register map. It listens on \`127.0.0.1:5020\` and stops cleanly with \`Ctrl+C\`. The default maximum accepted measurement age is 1 second. Optional settings include \`--cycle\`, \`--max-age\`, \`--duration\`, \`--host\` and \`--port\`; use \`python run_modbus_lab.py --help\` to see their values. Binding to an address other than loopback should be done only on a trusted, appropriately firewalled lab network.

### Run the virtual AHU Modbus TCP integration test

Stop the integrated runner before executing the test, because both use port 5020 by default. With the project virtual environment active and \`pyModbusTCP==0.3.0\` installed, run:

\`\`\`powershell
cd simulations/hvac-virtual-ddc
python test_modbus_tcp.py
\`\`\`

The test starts a local server at \`127.0.0.1:5020\`, connects a client using Unit ID 1, and exercises the read-only FC04 mapping:

| Item | Contract |
|---|---|
| Legacy function/address | FC04, offset 0, quantity 1 |
| Legacy representation | UINT16, Fahrenheit × 10 |
| Expanded function/address | FC04, offset 0, quantity 48 |
| Data block | Offsets 0-23: 24 process/controller values |
| Quality block | Offsets 24-47: quality for data offsets 0-23 |
| Quality encoding | 0 GOOD, 1 STALE, 2 COMMUNICATION_LOST, 3 SENSOR_FAULT, 4 OUT_OF_RANGE, 5 DISABLED |
| Reserved quality | 255 NOT_MAPPED |
| Invalid legacy SAT | Exception 2 — Illegal Data Address |
| Full-block invalid SAT | Raw value and its non-GOOD quality remain readable |
| Recovery | A new good sample restores GOOD quality and legacy readability |

The Unit ID 1 setting preserves the existing Node-RED client configuration. The existing Node-RED flow continues to read only FC04 offset 0, quantity 1, so its address, scaling and historian unit remain unchanged. The Node.js backend now reads the full 48-register block and streams decoded point values and quality to the equipment-centred browser HMI. Node-RED continues to read only the legacy SAT register. The exception-2 response for an unavailable legacy measurement is a deliberate behavior of this simulator, not a universal Modbus convention for sensor quality.

### Stage 5 — integrated AHU/Modbus/historian verification

Stage 5 verification is complete for the original single mapped supply-air-temperature point. The integrated runner was observed operating continuously while Node-RED polled the Modbus TCP server and inserted samples into the existing PostgreSQL historian. A synchronized check confirmed that the Python runtime temperature and historian value agreed (approximately 57.0 °F / 13.9 °C). The raw Modbus value uses the documented °F × 10 representation (for example, 570 represents 57.0 °F).

The permanent \`test_modbus_tcp.py\` regression test previously passed its end-to-end checks for a valid measurement, sensor-fault rejection, sensor recovery, stale-measurement rejection, and stale-data recovery. The expanded test now adds the 48-register block, signed mixed-air temperature and quality-code checks. The expanded Python implementation passed local acceptance and CI. No database migration or destructive database operation was required for this stage.

### Stage 6 — Node.js Modbus TCP SCADA acquisition

The Node.js browser SCADA backend acts as a read-only Modbus TCP client for AHU-101. It reads FC04, Unit ID 1, offset 0, quantity 48; decodes the 24 process/controller points and their companion quality codes; and streams normalized telemetry to the browser through Server-Sent Events. The temporary JSON child-process bridge has been removed from the Node.js SCADA runtime.

The HMI displays Modbus connection state, acquisition freshness, equipment-centred AHU process graphic, live point values, quality, status and the 24-point table. Regression tests cover the Modbus TCP client and register decoder. The browser does not communicate with Modbus directly; it receives telemetry from the Node.js backend. See \`scada/README.md\` for the two-terminal run procedure.

## Eight learning phases

1. **Common Equipment/Object Model** — equipment definitions, point semantics, units, relationships, and a machine-readable model.
2. **Modbus TCP** — client/server, coils, discrete inputs, input registers, holding registers, function codes, addressing, scaling, and read/write exercises.
3. **Modbus RTU / RS-485** — serial framing, baud rate, parity, termination, biasing, bus topology, addressing, and commissioning.
4. **BACnet/IP** — BACnet devices, objects, properties, services, discovery, and IP networking.
5. **BACnet MS/TP** — BACnet over RS-485, token passing, MAC addressing, baud rate, wiring, and network commissioning.
6. **EtherNet/IP (CIP)** — Common Industrial Protocol concepts, implicit and explicit messaging, CIP data types, tag-based access, device identity, and industrial Ethernet integration.
7. **OPC UA** — address space, nodes, data types, read/write, subscriptions, security, certificates, and information modeling.
8. **MQTT / Sparkplug B** — publish/subscribe, topics, payloads, birth/death state, edge nodes, broker connectivity, and IIoT integration.

The order is intentional: Modbus TCP provides an accessible first protocol; Modbus RTU introduces serial communications; BACnet develops BAS-specific object modeling over IP and MS/TP transports; EtherNet/IP introduces CIP-based industrial device communication before OPC UA and MQTT/Sparkplug B address broader interoperability and IIoT integration.

## Student terminology

The [BAS/HVAC student terminology glossary](docs/08-hvac-engineering-design/student-terminology-glossary.md) explains common acronyms and field jargon used in the equipment models, sequences, instrumentation, control loops, protocols and software architecture.

## Repository map

- \`docs/01-common-object-model/\` — equipment semantics and North American HVAC reference sequence.
- \`docs/02-modbus-tcp/\` onward — protocol-specific material, including Modbus, BACnet, EtherNet/IP, OPC UA and MQTT/Sparkplug B.
- \`docs/08-hvac-engineering-design/\` — Canadian commercial HVAC engineering case study and documentation package.
- \`models/equipment/\` — canonical, machine-readable YAML equipment templates.
- \`simulations/hvac-virtual-ddc/\` — active modular virtual AHU/DDC implementation.
- \`scada/\` — HMI/SCADA integration.
- \`flows/node-red/\` — importable Node-RED flows for historian exercises.
- \`exercises/\` — student labs and assessment material.

## Scope and engineering boundaries

- The canonical model is **protocol-neutral**. It does not contain Modbus addresses, BACnet object identifiers, OPC UA NodeIds, or MQTT topic names.
- A *point* is a meaningful supervisory request, controller output, state, setpoint, measurement, or alarm associated with equipment.
- A point's semantic meaning, data type, engineering unit, direction, ownership and command behavior must be defined before mapping it to a protocol.
- Maintained commands, momentary events and modulating outputs are different control behaviors.
- Command acceptance, controller output, equipment state and physical feedback are distinct concepts. A successful network write alone does not prove that equipment operated.
- The models are educational abstractions. They are not safety-rated control designs, certified equipment specifications, or substitutes for manufacturer documentation and project engineering.
- Real installations vary. Optional points, interlocks, operating modes, ranges and control sequences must be adapted to the actual equipment and application.
- The HVAC teaching interface uses North American customary units (for example °F, CFM and in. w.c.). Canadian projects may also use SI units; unit metadata must remain explicit, and conversions must occur at a documented interface boundary.

## Start here

Read [Phase 1 — Common Equipment/Object Model](docs/01-common-object-model/README.md), then review the [canonical data model](docs/01-common-object-model/canonical-data-model.md), the [AHU/VAV reference sequence](docs/01-common-object-model/north-american-hvac-reference-sequence.md), the [Canadian HVAC engineering package](docs/08-hvac-engineering-design/README.md), and the [laptop HVAC lab](exercises/hvac-laptop-lab.md).

## Project status

**Python AHU/DDC 48-register expansion: locally accepted and CI-verified. Node.js 48-point SCADA integration and equipment-centred AHU HMI: merged into \`main\` and locally accepted.** The 24-point historian flow is implemented on the feature branch and targets the existing `automation_platform.public.point_history` table; local end-to-end acceptance is still pending. VAV terminal integration, historical trends and expanded alarm/event views remain future work. Supervisory Modbus writes are not implemented.

The canonical model and initial HVAC register map are teaching drafts. Register mapping, instrument selections and executable simulator behavior will be validated as the hands-on labs and engineering documents are reviewed and implemented.
