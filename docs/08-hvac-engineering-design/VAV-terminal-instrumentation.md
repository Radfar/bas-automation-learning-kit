# VAV Terminal Instrumentation — VAV-101 to VAV-104

## 1. Reference terminal type

Each terminal is a **single-duct, pressure-independent VAV terminal** with:
- primary-air inlet and calibrated airflow-measuring element;
- differential-pressure pickup/sensor (integral or specified by terminal manufacturer);
- modulating damper and actuator;
- local DDC controller;
- zone temperature sensor;
- optional hot-water reheat coil and modulating valve.

This is a selected learning configuration, not a universal VAV arrangement. Fan-powered, dual-duct, series/parallel and cooling-only terminals require different point sets and sequences.

## 2. How the airflow measurement works

The terminal's flow-measuring element creates a differential pressure related to airflow. The local controller reads the sensor and calculates airflow using the terminal manufacturer's calibration data or flow coefficient.

Conceptual relationship:

`Airflow = K \times \sqrt{\Delta P}`

where:
- `Airflow` is the calculated volume flow;
- `ΔP` is differential pressure across the terminal's flow-measuring element;
- `K` is the terminal-specific calibration coefficient.

The coefficient and units must come from the selected VAV terminal/controller documentation. Do not use a generic coefficient across different terminal sizes or manufacturers.

This sensor is not the same as the AHU main-duct static-pressure transmitter:
- **AHU duct static pressure:** maintains adequate pressure in the main duct and drives the supply fan VFD.
- **VAV airflow differential pressure:** measures airflow through an individual terminal and drives that terminal's damper loop.

## 3. Per-terminal point list

Repeat this point set for VAV-101, VAV-102, VAV-103 and VAV-104.

| Point | Type | Unit | Source / ownership | Required for reference |
|---|---|---|---|---|
| Zone temperature | Measurement | °C (°F display optional) | Zone sensor / VAV controller | Yes |
| Zone temperature setpoint | Setpoint | °C (°F display optional) | Local sequence; BAS adjustment if permitted | Yes |
| Effective occupancy | Status | Boolean | Schedule / override logic | Yes |
| Measured airflow | Measurement | L/s (CFM display optional) | Local controller calculation from terminal ΔP | Yes |
| Active airflow setpoint | Setpoint | L/s (CFM display optional) | VAV controller sequence | Yes |
| Minimum airflow limit | Configuration | L/s | Design / balancing value | Yes |
| Maximum cooling airflow limit | Configuration | L/s | Design / balancing value | Yes |
| Damper command | Controller output | % | VAV controller to actuator | Yes |
| Damper position feedback | Measurement | % | Actuator, if supported | Optional |
| Reheat valve command | Controller output | % | VAV controller to valve actuator | Where reheat is installed |
| Reheat valve feedback | Measurement | % | Actuator, if supported | Optional |
| Discharge-air temperature | Measurement | °C | Sensor downstream of reheat coil | Optional |
| Zone CO₂ | Measurement | ppm | Zone sensor | Only where DCV is justified |
| Airflow sensor fault | Alarm/status | Boolean | VAV controller | Yes, if controller exposes it |
| Zone temperature alarm | Alarm/status | Boolean | VAV controller/BAS | Setpoint and delay commissioned |

## 4. Terminal control sequence

1. Determine effective occupancy from the approved schedule and any permitted local override.
2. Select the occupied/unoccupied zone temperature setpoint.
3. Determine zone operating state (heating, cooling or deadband).
4. Calculate the active airflow setpoint from the approved sequence and design minimum/maximum airflow limits.
5. Compare measured airflow with active airflow setpoint.
6. Modulate the damper to maintain airflow.
7. If reheat is installed and heating demand exists, sequence airflow and reheat valve using the selected terminal control strategy.
8. Report status, measurements, setpoints, alarms and permitted overrides to the BAS.

The exact heating/cooling sequence, minimum ventilation contribution, reheat limits, discharge-air limits and occupancy logic must be selected from the project design and applicable sequence.

## 5. Integration and commissioning

- Prefer a local VAV controller with autonomous terminal control; BAS communication loss must not disable the local loop.
- BACnet MS/TP or BACnet/IP is commonly used for VAV controller integration; confirm the selected product's BTL listing, profile, objects and network requirements.
- Verify tubing orientation and sensor connection to the terminal's high/low pressure ports.
- Verify terminal size, flow coefficient, calibration and units.
- Balance and commission minimum and maximum airflow values.
- Test airflow response at several operating points and verify damper action is correct.
- Verify zone sensor calibration and setpoint behavior.
- Test reheat sequence and valve operation where installed.
- Verify communication failure behavior, alarm reporting and BAS trends.

## 6. Important distinction for the portfolio

A VAV box is not just a damper with a room thermostat. It is a local airflow-control system. The portfolio should demonstrate the complete loop:

`Zone temperature → airflow setpoint calculation → airflow feedback → damper control → measured airflow`

The AHU then responds to the aggregate demand of the terminal units through its duct static-pressure reset strategy.
