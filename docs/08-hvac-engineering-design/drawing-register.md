# HVAC Engineering Drawing Register — Reference Project

## 1. Proposed drawing and document set

| Document ID | Title | Primary content | Preferred tool / format |
|---|---|---|---|
| G-001 | Design Basis and General Notes | Scope, codes, design criteria, units, abbreviations | Word / PDF |
| M-001 | HVAC System Schematic | Overall AHU, VAV, return and relief arrangement | AutoCAD / PDF |
| M-101 | AHU-101 General Arrangement | AHU sections, access, service clearances and equipment tags | AutoCAD or Revit / PDF |
| P-101 | AHU-101 Functional P&ID | Air path, hydronic coil interfaces, instruments and control links | AutoCAD / PDF |
| P-201 | Hydronic Coil Piping Schematic | CHW/HW coil connections, valves, vents, drains and balancing items | AutoCAD / PDF |
| I-001 | Instrument Index | Tag, service, location, range, signal, controller and alarm | Excel / CSV |
| I-002 | Instrument Datasheets | Selected manufacturer/model and technical specification | Excel / PDF |
| C-101 | AHU Control Schematic | DDC controller, field devices, VFD and interlocks | AutoCAD / SOLIDWORKS Electrical |
| C-201 | VAV Control Schematic | VAV controller, airflow sensor, damper and reheat | AutoCAD |
| E-101 | AHU Control Panel Schematic | Power/control separation, controller I/O and terminal references | SOLIDWORKS Electrical / AutoCAD |
| E-102 | AHU Panel Layout | Enclosure, controller, power supplies, relays and terminals | SOLIDWORKS Electrical 3D |
| E-103 | Wiring / Terminal Diagrams | Field wiring, terminal numbers and cable references | SOLIDWORKS Electrical / AutoCAD |
| B-101 | BAS Network Architecture | Supervisory server, controllers, BACnet network and integration boundaries | Visio / draw.io |
| B-102 | BAS Point Schedule | BACnet objects, units, writable status, alarm/trend requirements | Excel |
| B-103 | I/O Schedule | Physical controller I/O and channel allocation | Excel |
| B-104 | Alarm Matrix | Alarm source, priority, delay, response and reset | Excel |
| SOO-101 | Sequence of Operation | Operating modes, loops, safeties and alarms | Word / PDF |
| TAB-101 | TAB Schedule / Report | Design and measured airflow, water flow and balancing results | Excel / PDF |
| Cx-101 | Functional Performance Test | Step-by-step test procedure and acceptance criteria | Excel / PDF |
| AB-001 | As-Built Set | Verified final drawings and point schedules | Native CAD + PDF |

## 2. Software responsibilities

- **AutoCAD:** primary 2D engineering drawing environment for P&IDs, control schematics, layouts and field coordination.
- **SOLIDWORKS Electrical:** electrical schematics, control-panel schematics, terminal/wire documentation and (with the appropriate product/licence) 3D cabinet integration.
- **SOLIDWORKS 3D CAD:** useful for equipment/enclosure assemblies and mechanical details; it is not the default replacement for HVAC BIM authoring.
- **Revit MEP:** BIM-based duct, pipe, equipment and multi-discipline coordination where the project uses Revit.
- **Excel:** schedules, indexes, I/O lists, point lists, alarm matrices, TAB and commissioning records.
- **Word:** basis of design, sequences, specifications, reports and commissioning narratives.
- **draw.io / Visio:** BAS network architecture and control-system block diagrams.

Use the native authoring application for the formal drawing. A Markdown/Mermaid diagram in this repository is a functional review aid, not a substitute for the issued CAD/BIM deliverable.

## 3. Drawing quality and revision controls

Each issued drawing should include:
- project name and project number;
- drawing number, title and discipline;
- revision, date, status and revision description;
- drawn/checked/approved fields as appropriate;
- scale where applicable, units and north/orientation reference where relevant;
- legend, abbreviations and instrument tag conventions;
- cross-references to schedules, sequences and specifications;
- design status (concept, design development, issued for review, issued for construction, record/as-built);
- source file and PDF export controlled under the project revision process.

Do not label a learning drawing "Issued for Construction" or "As-Built". Use "Preliminary / Learning Reference" until the document has passed the appropriate real project review and verification process.
