# Equipment Overview

This learning kit starts with seven representative equipment types selected to cover common industrial process functions and core BAS/HVAC applications.

| Model | Example instance | Domain | Primary learning purpose |
|---|---|---|---|
| Pump | P-101 | Industrial / BAS | Fluid movement, run request, permissives, feedback |
| VFD | VFD-101 | Industrial / BAS | Motor control, speed/frequency reference, drive status |
| Valve | VLV-101 | Industrial / BAS | On/off and modulating actuation, position feedback |
| Tank | T-101 | Industrial | Process variable, thresholds, alarms, level control |
| AHU | AHU-101 | BAS / HVAC | Air handling, fan, filters, temperatures, pressure, dampers and coils |
| VAV | VAV-101 | BAS / HVAC | Zone airflow control, zone temperature, damper and reheat |
| Energy meter | EM-101 | Industrial / BAS | Electrical measurements, demand and accumulated energy |

## Why these seven?

- **Pump + VFD + valve + tank** form a compact process-control example with commands, analog setpoints, measurements, interlocks and process response.
- **AHU + VAV** form a recognizable HVAC system spanning central air handling and terminal/zone control.
- **Energy meter** introduces electrical measurements and energy monitoring, which are useful across both domains.

## System relationships

The initial virtual plant contains two related subsystems:

### Water/process subsystem

```text
T-101 (source/storage tank)
       |
       v
P-101 (pump) ---- driven by ---- VFD-101
       |
       v
VLV-101 (process control / isolation valve)
       |
       v
Process destination (not a separate equipment template in this release)
```

The exact hydraulic arrangement is a teaching scenario, not a universal piping design. The valve may be placed on the discharge line for the selected exercise. The tank, pump, drive and valve are related by process topology, not by protocol addressing.

### HVAC subsystem

```text
AHU-101 ---- supplies conditioned air ----> VAV-101 ----> Zone-101
   |
   +---- supply fan / fan VFD relationship
```

The AHU and VAV have separate control functions. The AHU provides central air treatment and supply conditions; the VAV terminal regulates zone airflow and may provide reheat if that VAV variant includes a reheat coil. The VAV's local DDC owns the active airflow target and damper control loop; the BAS supervises zone and airflow-limit setpoints and monitors operation.

### Electrical monitoring

```text
EM-101 ---- measures an electrical distribution point / feeder
```

The meter's monitored feeder is a configurable relationship. It may measure a panel, AHU feeder, pump/VFD feeder, or another load. Do not assume that one meter independently measures every listed device.

## Variants and optional points

Real equipment differs by manufacturer, size, control strategy and installed options. For example:
- a pump may be fixed-speed or VFD-driven;
- a valve may be two-position or modulating;
- an AHU may include heating, cooling, heat recovery, economizer and/or humidification;
- a VAV may be cooling-only or include hot-water reheat;
- an energy meter may expose single-phase or three-phase values and different demand/energy registers.

The canonical YAML templates define base points and selected-variant additions/exclusions. A point marked required applies only when its base model or selected variant applies. A protocol mapping must not invent points that the selected equipment does not provide.

The machine-readable templates are the detailed equipment definitions. This overview and the canonical data-model document provide their shared engineering context; separate per-equipment Markdown pages are not currently maintained.
