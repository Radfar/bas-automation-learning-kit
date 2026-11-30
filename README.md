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

The [laptop-only HVAC lab](exercises/hvac-laptop-lab.md) is designed around a virtual DDC controller, Modbus TCP server, Node.js Web HMI/SCADA and simulated process I/O. Students can program, operate, trend and troubleshoot the system without physical HVAC hardware.

## Seven learning phases

1. **Common Equipment/Object Model** — equipment definitions, point semantics, units, relationships, and a machine-readable model.
2. **Modbus TCP** — client/server, coils, discrete inputs, input registers, holding registers, function codes, addressing, scaling, and read/write exercises.
3. **Modbus RTU / RS-485** — serial framing, baud rate, parity, termination, biasing, bus topology, addressing, and commissioning.
4. **BACnet/IP** — BACnet devices, objects, properties, services, discovery, and IP networking.
5. **BACnet MS/TP** — BACnet over RS-485, token passing, MAC addressing, baud rate, wiring, and network commissioning.
6. **OPC UA** — address space, nodes, data types, read/write, subscriptions, security, certificates, and information modeling.
7. **MQTT / Sparkplug B** — publish/subscribe, topics, payloads, birth/death state, edge nodes, broker connectivity, and IIoT integration.

The order is intentional: Modbus TCP provides an accessible first protocol; Modbus RTU introduces serial communications; BACnet then develops BAS-specific object modeling over IP and MS/TP transports.

## Repository map

- `docs/01-common-object-model/` — equipment semantics and North American HVAC reference sequence.
- `models/equipment/` — canonical, machine-readable YAML equipment templates.
- `docs/02-modbus-tcp/` through `docs/07-mqtt-sparkplug/` — protocol-specific material.
- `simulations/` — virtual equipment/process simulators.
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
- HVAC examples use North American customary units where applicable, while preserving explicit unit metadata for SI integration.

## Start here

Read [Phase 1 — Common Equipment/Object Model](docs/01-common-object-model/README.md), then review the [canonical data model](docs/01-common-object-model/canonical-data-model.md), the [AHU/VAV reference sequence](docs/01-common-object-model/north-american-hvac-reference-sequence.md), and the [laptop HVAC lab](exercises/hvac-laptop-lab.md).

## Project status

**Current focus: Phase 1 revised draft and Phase 2 Modbus TCP mapping.**

The canonical model and initial HVAC register map are teaching drafts. Register mapping and executable simulator behavior will be validated as the hands-on labs are implemented.
