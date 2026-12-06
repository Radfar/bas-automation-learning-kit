# AHU-101 Functional P&ID — Reference Drawing

## Drawing status

**Functional / learning P&ID concept, not a CAD construction drawing.** This diagram defines the intended process path and key instrument/control relationships. The approved project drawing must be produced in the selected CAD tool, use the project's approved symbol/tag legend, show duct and pipe sizes where applicable, and be coordinated with mechanical schedules and equipment submittals.

## 1. Air-side functional diagram

```mermaid
flowchart LR
    OA[Outdoor Air] --> OAD[OA Damper]
    OAD --> AFMS[AFMS-101<br/>Outdoor Airflow]
    AFMS --> MIX[Mixing Box]
    RA[Return Air from Zones] --> RAD[Return Air Damper]
    RAD --> MIX
    MIX --> FIL[Filter Bank]
    FIL --> PH[Hydronic Preheat Coil]
    PH --> CC[Chilled-Water Cooling Coil]
    CC --> SF[Supply Fan<br/>VFD-101]
    SF --> DSP[Main Supply Duct]
    DSP --> V1[VAV-101]
    DSP --> V2[VAV-102]
    DSP --> V3[VAV-103]
    DSP --> V4[VAV-104]
    V1 --> Z1[Zone 101]
    V2 --> Z2[Zone 102]
    V3 --> Z3[Zone 103]
    V4 --> Z4[Zone 104]
    Z1 --> RET[Return Duct]
    Z2 --> RET
    Z3 --> RET
    Z4 --> RET
    RET --> RAD
    RET --> REL[Relief Damper]
    REL --> EXH[Relief / Exhaust to Outdoors]

    PDT101[PDT-101<br/>Filter ΔP] -.-> FIL
    TT101[TT-101<br/>Outdoor Air Temp] -.-> OA
    TT102[TT-102<br/>Return Air Temp] -.-> RET
    TT103[TT-103<br/>Mixed Air Temp] -.-> MIX
    TT104[TT-104<br/>Supply Air Temp] -.-> DSP
    PDT102[PDT-102<br/>Duct Static Pressure] -.-> DSP
    PSH101[PSH-101<br/>High Static Limit] -.-> DSP
    AFS101[AFS-101<br/>Airflow Proof<br/>Optional] -.-> DSP
    PDT103[PDT-103<br/>Building ΔP<br/>Conditional] -.-> REL
    FS101[FS-101<br/>Freezestat] -.-> PH
    SD101[SD-101<br/>Fire Alarm Interface] -.-> DSP
```

The drawing is schematic: it is not to scale and does not establish duct geometry, component spacing, pressure class, access clearances or final sensor insertion locations.

## 2. Hydronic coil interfaces

```mermaid
flowchart LR
    CHWS[CHW Supply] --> CHWV[CHWV-101<br/>Modulating Valve] --> CHWCOIL[Cooling Coil] --> CHWR[CHW Return]
    HWS[HW Supply] --> HWV[HWV-101<br/>Modulating Valve] --> HWCOIL[Preheat Coil] --> HWR[HW Return]
    TT201[TT-201<br/>CHW Entering] -.-> CHWS
    TT202[TT-202<br/>CHW Leaving] -.-> CHWR
    TT203[TT-203<br/>HW Entering] -.-> HWS
    TT204[TT-204<br/>HW Leaving] -.-> HWR
```

The chilled-water and heating-water plants are outside this first AHU package. Valve sizing, authority, coil selection, flow rates, balancing, strainers, isolation, vents, drains, pressure ratings and hydronic code requirements belong to the mechanical design and equipment submittals.

## 3. Instrument connection details to show on the CAD drawing

### PDT-101 — filter differential pressure

- Provide one pressure pickup upstream and one downstream of the filter bank.
- Connect the transmitter high (+) port to the upstream/higher-pressure pickup and low (−) port to the downstream pickup, subject to the actual sensor's installation instructions.
- Show pressure tubing, pickup points, transmitter location and service access.
- Define the alarm from the selected filter manufacturer's final resistance and the approved maintenance/control strategy.
- In VAV operation, consider airflow dependence when interpreting filter ΔP.

### PDT-102 — supply duct static pressure

- Use a duct static-pressure pickup and transmitter referenced to a suitable reference pressure.
- Locate it at the engineered index/critical point of the VAV supply distribution, generally downstream in the main duct and upstream of the terminal(s) it is intended to represent.
- Avoid locating the pickup immediately adjacent to elbows, transitions, dampers, fan discharge disturbances or other unsuitable turbulent regions.
- Show the exact duct station on the coordinated mechanical layout; do not rely on a generic distance rule.
- The signal is the feedback for the AHU supply-fan static-pressure loop.

### AFMS-101 — outdoor airflow

- Show the airflow measurement station in the outdoor-air duct and coordinate it with damper position, duct geometry and the manufacturer's required installation conditions.
- Identify the measurement range, output, airflow units and commissioned correction/calibration factor in the instrument datasheet.
- This reference uses a measured outdoor-airflow strategy. The final damper arrangement and airflow measurement method must be selected together.

### PDT-103 — building pressure (conditional)

- Use a low-range differential-pressure transmitter between a representative building reference point and a properly located outdoor static-pressure reference.
- Protect the outdoor reference from direct wind and local pressure disturbances using a suitable engineered static reference.
- Include only if direct building-pressure monitoring/control is part of the mechanical design.
- Show the relief damper/control relationship and the pressure setpoint/limits only after the design team establishes the building pressure objective.

### FS-101 — freezestat

- Show the low-temperature limit device at the preheat/heating coil, installed per the device manufacturer's instructions and coil geometry.
- Show its hardwired protective contact path separately from the BAS analog temperature points.
- Document trip, reset and post-trip actions in the approved sequence and electrical schematic.

### AFS-101, PSH-101 and SD-101

- AFS-101 is an optional independent airflow-proof switch. Its need and location depend on the selected fan-proof strategy and device installation requirements; it is not the same as the VFD run-status contact.
- PSH-101

- PSH-101 is a high-static limit device with a protective contact path defined by the project engineer. It is not simply another analog pressure trend.
- SD-101 is a fire-alarm/life-safety interface. Detector type, location, shutdown matrix and reset authority are governed by the approved fire-protection design and AHJ.

## 4. P&ID legend

| Symbol / notation | Meaning |
|---|---|
| Solid arrow | Air or water process flow |
| Dashed arrow | Instrument sensing / control relationship |
| TT | Temperature transmitter |
| PDT | Differential-pressure transmitter |
| PSH | High-pressure switch |
| FS | Freezestat / low-temperature limit |
| AFMS | Airflow measurement station |
| AFS | Airflow proof switch |
| VFD | Variable-frequency drive |
| CHWV / HWV | Chilled-water / heating-water control valve |
| VAV | Variable-air-volume terminal unit |
| SD | Duct smoke detector / fire-alarm interface |

## 5. Drawing coordination requirements

The final CAD P&ID and coordinated mechanical drawing should identify:
- AHU casing sections and access doors;
- damper and filter arrangement;
- coil sequence and water connections;
- fan and VFD relationship;
- all instrument tags and sensing connections;
- duct and pipe flow directions;
- control valve and actuator fail position where specified;
- hardwired protective interlocks;
- controller panel / DDC references;
- drawing cross-references, revision, units and design status.

For the portfolio, export the approved drawing to PDF and include the native editable CAD source. The functional diagram in this Markdown file is a review aid, not a replacement for the formal drawing.
