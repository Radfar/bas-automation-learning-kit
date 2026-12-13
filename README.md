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
| `P-101` | Pump | Industrial / BAS |
| `VFD-101` | Variable Frequency Drive | Industrial / BAS |
| `VLV-101` | Modulating / on-off valve | Industrial / BAS |
| `T-101` | Tank | Industrial process |
| `AHU-101` | Air Handling Unit | BAS / HVAC |
| `VAV-101` | Variable Air Volume terminal unit | BAS / HVAC |
| `EM-101` | Energy meter | Industrial / BAS |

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
- **Milestone 1 expansion — AHU/DDC/SCADA lab:** the virtual AHU/DDC runtime, read-only Node.js browser SCADA overview, and Modbus TCP server/client path are implemented. The Modbus adapter exposes AHU supply-air temperature through FC04 input register 0 as an unsigned integer in °F × 10, validates measurement quality and freshness, and rejects unavailable points. The integrated runner, Modbus regression test, and live Node-RED → PostgreSQL historian path have been verified. Trends, alarms and approved supervisory controls remain future work. See the [Milestone 1 expansion plan](docs/milestone-1-expansion-plan.md) and [SCADA implementation notes](scada/README.md).
- **Milestone 2 — Database-backed canonical equipment model:** postponed until the expanded Milestone 1 is stable. It will introduce an equipment registry, protocol-neutral point definitions, separate protocol mappings, and a link from historical samples to canonical point IDs. Any migration must preserve the existing Milestone 1 history and must not alter the separate `building_irrigation` database.

### Run the integrated virtual AHU/DDC and Modbus TCP lab

The integrated runner, server and end-to-end client test are in `simulations/hvac-virtual-ddc/`. With the project virtual environment active and `pyModbusTCP==0.3.0` installed, start the continuously running AHU/DDC simulation and Modbus TCP server with:

```powershell
cd simulations/hvac-virtual-ddc
python run_modbus_lab.py
```

The runner updates the AHU process/DDC every 100 ms by default and refreshes the Modbus point from the latest supply-air temperature. It listens on `127.0.0.1:5020`, accepts the validated read-only mapping, and stops cleanly with `Ctrl+C`. The default maximum accepted measurement age is 1 second. Optional settings include `--cycle`, `--max-age`, `--duration`, `--host` and `--port`; use `python run_modbus_lab.py --help` to see their values. Binding to an address other than loopback should be done only on a trusted, appropriately firewalled lab network.

### Run the virtual AHU Modbus TCP integration test

Stop the integrated runner before executing the test, because both use port 5020 by default. With the project virtual environment active and `pyModbusTCP==0.3.0` installed, run:

```powershell
cd simulations/hvac-virtual-ddc
python test_modbus_tcp.py
```

The test starts a local server at `127.0.0.1:5020`, connects a client using Unit ID 1, and exercises the read-only FC04 mapping:

| Item | Contract |
|---|---|
| Function code | FC04 — Read Input Registers |
| Address / quantity | Offset 0 / 1 register |
| Data representation | UINT16, Fahrenheit × 10 |
| Valid measurement | Register is readable |
| Stale or faulted measurement | Exception 2 — Illegal Data Address |
| Recovery | A new good sample makes the register readable again |

The Unit ID 1 setting preserves the existing Node-RED client configuration. The current `pyModbusTCP` server implementation does not filter requests by Unit ID; the integrated runner binds to loopback (`127.0.0.1`) by default for this local learning exercise. The exception-2 response for an unavailable measurement is a deliberate behavior of this simulator, not a universal Modbus convention for sensor quality.

### Stage 5 — integrated AHU/Modbus/historian verification

Stage 5 verification is complete for the single mapped supply-air-temperature point. The integrated runner was observed operating continuously while Node-RED polled the Modbus TCP server and inserted samples into the existing PostgreSQL historian. A synchronized check confirmed that the Python runtime temperature and historian value agreed (approximately 57.0 °F / 13.9 °C). The raw Modbus value uses the documented °F × 10 representation (for example, 570 represents 57.0 °F).

The permanent `test_modbus_tcp.py` regression test also passed its end-to-end checks for a valid measurement, sensor-fault rejection, sensor recovery, stale-measurement rejection, and stale-data recovery. This verifies the current temperature data path; it does not yet represent a complete multi-point AHU or VAV integration. No database migration or destructive database operation is required for this stage.


### Stage 6 — Node.js Modbus TCP SCADA acquisition

The Node.js browser SCADA backend now acts as a Modbus TCP client. It polls AHU-101 supply-air temperature using FC04, Unit ID 1, offset 0, quantity 1, converts the UINT16 °F × 10 value to °F, and streams the acquired data to the browser through Server-Sent Events. The temporary JSON child-process bridge has been removed from the Node.js SCADA runtime.

The HMI displays Modbus connection state, last successful acquisition, point quality and the raw register value. The current Modbus map exposes only supply-air temperature; other AHU points are explicitly marked NOT MAPPED rather than being represented by unverified values. The Node.js client has a permanent mock-server regression test at scada/test_modbus_tcp_client.js. Local execution and acceptance testing remain required. See scada/README.md for the two-terminal run procedure.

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

- `docs/01-common-object-model/` — equipment semantics and North American HVAC reference sequence.
- `docs/02-modbus-tcp/` onward — protocol-specific material, including Modbus, BACnet, EtherNet/IP, OPC UA and MQTT/Sparkplug B.
- `docs/08-hvac-engineering-design/` — Canadian commercial HVAC engineering case study and documentation package.
- `models/equipment/` — canonical, machine-readable YAML equipment templates.
- `simulations/hvac-virtual-ddc/` — active modular virtual AHU/DDC implementation.
- `archive/legacy-ahutemp-modbus/` — preserved original Modbus temperature simulator and Node-RED historian exercise.
- `physical/` — optional physical-device experiments. ESP32 is an IoT/edge extension, not a replacement for industrial DDC/PLC hardware.
- `scada/` — HMI/SCADA integration.
- `exercises/` — student labs and assessment material.

## Scope and engineering boundaries

- The canonical model is **protocol-neutral**. It does not contain Modbus addresses, BACnet object identifiers, OPC UA NodeIds, or MQTT topic names.
- A *point* is a meaningful supervisory request, controller output, state, measurement, setpoint, or alarm associated with equipment.
- A point's semantic meaning, data type, engineering unit, direction, ownership and command behavior must be defined before mapping it to a protocol.
- Maintained commands, momentary events and modulating outputs are different control behaviors.
- Command acceptance, controller output, equipment state and physical feedback are distinct concepts. A successful network write alone does not prove that equipment operated.
- The models are educational abstractions. They are not safety-rated control designs, certified equipment specifications, or substitutes for manufacturer documentation and project engineering.
- Real installations vary. Optional points, interlocks, operating modes, ranges and control sequences must be adapted to the actual equipment and application.
- The HVAC teaching interface uses North American customary units (for example °F, CFM and in. w.c.). Canadian projects may also use SI units; unit metadata must remain explicit, and conversions must occur at a documented interface boundary.

## Start here

Read [Phase 1 — Common Equipment/Object Model](docs/01-common-object-model/README.md), then review the [canonical data model](docs/01-common-object-model/canonical-data-model.md), the [AHU/VAV reference sequence](docs/01-common-object-model/north-american-hvac-reference-sequence.md), the [Canadian HVAC engineering package](docs/08-hvac-engineering-design/README.md), and the [laptop HVAC lab](exercises/hvac-laptop-lab.md).

## Project status

**Stage 6 implementation ready for local acceptance — the virtual AHU/DDC runtime, read-only Modbus TCP temperature point, Node.js Modbus TCP SCADA acquisition path, and independent Node-RED → PostgreSQL historian path are implemented. The current Node.js SCADA integration exposes one verified point; local Node.js client and browser acceptance testing remains to be completed. Multi-point AHU/VAV data, trends, alarms and approved supervisory control remain future work.**

The canonical model and initial HVAC register map are teaching drafts. Register mapping, instrument selections and executable simulator behavior will be validated as the hands-on labs and engineering documents are reviewed and implemented.
