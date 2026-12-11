# Student Terminology Glossary — BAS, HVAC and Industrial Automation

## How to use this glossary

This glossary explains common jargon used in the AHU/VAV design and the wider learning kit. Definitions are written for students entering building and industrial automation. A term can have a narrower manufacturer- or project-specific meaning; always check the applicable sequence, point schedule and equipment documentation.

## 1. Building automation and HVAC

| Term | Meaning | Why it matters |
|---|---|---|
| BAS — Building Automation System | Controllers, field devices, networks, supervisory software and operator interfaces used to monitor and control building services. | Describes the complete building-control system, not just the HMI. |
| BMS — Building Management System | Common alternative name for a BAS, often emphasizing supervisory monitoring and management. | Both terms appear in specifications and job descriptions. |
| HVAC | Heating, ventilation and air conditioning. | The mechanical systems controlled and monitored by the BAS. |
| AHU — Air Handling Unit | Central equipment that conditions and moves air through filters, coils, dampers and fans. | AHU-101 is the central plant in this learning example. |
| VAV — Variable Air Volume | An air-distribution strategy that varies the airflow delivered to a zone, commonly using a terminal damper. | A core multi-zone HVAC control concept. |
| VAV terminal / VAV box | A terminal assembly in a duct branch that measures and regulates airflow to a zone; it may include reheat. | Each terminal has local control responsibilities. |
| Single-duct system | A system in which one supply-air duct serves a terminal; the terminal varies airflow and may reheat the air. | This is the selected VAV arrangement. |
| Pressure-independent VAV | A VAV terminal that measures actual airflow and adjusts its damper to meet an airflow setpoint despite changes in upstream duct pressure. | Damper position alone is not proof of airflow. |
| DDC — Direct Digital Control | Digital control performed by a dedicated controller using sensor inputs, control logic and outputs. | Distinguishes local control from supervisory graphics and database functions. |
| DDC controller | Hardware or software that executes a local sequence and control loops. | AHU-101 and each VAV terminal have separate logical DDC controllers. |
| BAS supervisor | Supervisory layer for schedules, setpoints, alarms, trends, graphics and coordination. | It does not replace local fast control loops. |
| Zone | A space or group of spaces controlled to a common comfort or environmental requirement. | VAV airflow and zone temperature are related at this level. |
| Supply air (SA) | Air delivered from the AHU into the supply duct system. | Used in point names such as supply-air temperature. |
| Return air (RA) | Air returning from served spaces toward the AHU or exhaust/relief arrangement. | Its temperature affects mixed-air temperature. |
| Outdoor air (OA) | Ventilation air drawn from outdoors into the HVAC system. | OA quantity is a ventilation-control concern, not merely a damper percentage. |
| Mixed air (MA) | Mixture of outdoor air and return air upstream of downstream AHU components. | Its temperature depends on OA/RA flow and temperatures. |
| SAT — Supply-Air Temperature | Temperature of air leaving the AHU supply section or at the defined supply-air sensor location. | The legacy historian point is AHU-101 supply-air temperature. |
| RAT — Return-Air Temperature | Temperature measured in the return-air path. | Helps explain the air-mixing process. |
| OAT — Outdoor-Air Temperature | Temperature of outdoor air entering the AHU. | A process input to the mixing model. |
| MAT — Mixed-Air Temperature | Temperature after outdoor and return air mix. | Useful for understanding coil entering conditions and low-limit protection. |
| DAT — Discharge-Air Temperature | Temperature leaving a terminal or a defined discharge location. | VAV discharge temperature is not the same point as AHU SAT. |
| Reheat | Heating applied downstream, often at a VAV terminal, to warm primary air for a zone. | Reheat is locally controlled by the VAV DDC in this design. |
| Economizer | Strategy that uses suitable outdoor air for cooling when outdoor conditions permit. | An advanced AHU sequence, not assumed in the first simulator increment. |
| Ventilation minimum | Minimum outdoor-air quantity required by the selected design/sequence during a defined operating condition. | Express it as airflow, not inferred damper position. |
| AFMS — Airflow Measurement Station | Device or assembly that measures airflow, often using differential pressure and a calibrated relationship. | Provides outdoor-airflow feedback for the ventilation loop. |
| TAB — Testing, Adjusting and Balancing | Process of measuring and adjusting air and water system flows to meet design requirements. | Real airflow setpoints and terminal calibration depend on design and TAB. |

## 2. Instruments, signals and control terminology

| Term | Meaning | Why it matters |
|---|---|---|
| Instrument tag | Unique identifier assigned to a sensor, switch, transmitter or final control element, such as TT-104. | Connects drawings, point schedules, I/O and alarm documentation. |
| Transmitter | Instrument that measures a physical variable and produces a signal representing it. | Examples include pressure and temperature transmitters. |
| Sensor | Element or device that detects a physical condition. | Sensor quality and failure affect control decisions. |
| Setpoint (SP) | Target value that a controller attempts to maintain. | Examples: duct static-pressure SP and SAT SP. |
| Process variable (PV) | Measured value used by a control loop. | The controller compares PV with SP. |
| Controller output (CO) / manipulated variable (MV) | Value calculated by a controller to influence the process. | A PID output may become a VFD speed reference or valve command. |
| Feedback | Measured indication of the actual state or response of equipment. | A run command is not proof that the fan is running. |
| Proof | Feedback condition used to confirm that an expected operation occurred. | VFD running status and independent airflow proof are distinct. |
| AI — Analog Input | Controller input representing a variable quantity, such as temperature or pressure. | Used for continuous sensor measurements. |
| AO — Analog Output | Controller output representing a variable quantity, such as a 0–100% valve command. | Used for modulating actuators. |
| BI — Binary Input | Controller input with discrete states, commonly ON/OFF. | Used for switches, run status and fault contacts. |
| BO — Binary Output | Controller output with discrete states, commonly ON/OFF. | Used for run enable or two-position commands. |
| DI / DO | Digital input / digital output; terminology often used similarly to BI / BO depending on vendor and industry. | Check the controller's I/O naming convention. |
| PID — Proportional-Integral-Derivative | Feedback-control algorithm that calculates output from control error and its accumulated/history behavior. | Used for duct pressure, temperature and airflow loops. |
| Proportional action (P) | Output responds to the present control error. | Larger error generally produces a larger proportional correction. |
| Integral action (I) | Output responds to accumulated error over time. | Helps remove steady-state offset, but can wind up. |
| Derivative action (D) | Output responds to the rate of change of the measured variable or error. | Can improve response but is sensitive to noisy measurements. |
| Direct-acting loop | Loop in which output increases as PV increases relative to SP, according to the chosen convention. | Document action relative to the actual controlled device. |
| Reverse-acting loop | Loop in which output decreases as PV increases relative to SP. | Commonly relevant to cooling-valve control; verify the software sign convention. |
| Deadband | Range around a target in which no change of operating demand is requested. | Helps avoid rapid switching or simultaneous heating/cooling. |
| Hysteresis | Different thresholds are used for switching ON and OFF. | Prevents chatter near one threshold. |
| Integral windup | Excessive accumulation in the integral term while output is saturated or the loop cannot control the process. | Anti-windup logic limits recovery problems. |
| Anti-windup | Method that prevents or limits integral accumulation when output limits prevent useful control action. | Required for robust PID implementation. |
| Bumpless transfer | Transition between control modes that avoids an abrupt output jump. | Important if manual/automatic transfer is implemented. |
| Loop tuning | Selecting controller gains and timing to obtain an acceptable response. | Simulation tuning values are not automatically suitable for real equipment. |
| First-order response | Dynamic response that approaches a target gradually, commonly described by a time constant. | Used to model actuator and coil lag. |
| Time constant (τ) | Parameter describing how quickly a first-order process approaches a new target. | Larger τ means a slower response. |
| Ramp rate | Maximum rate at which a value, such as fan speed, is allowed to change. | Prevents unrealistic instantaneous actuator movement. |
| Modulating control | Control in which an output can take a range of values, such as 0–100%. | Used for valves, dampers and VFD references. |
| Two-position control | Control with two commanded states, typically OPEN/CLOSED or ON/OFF. | Different from a modulating actuator. |

## 3. Sequences, interlocks and alarms

| Term | Meaning | Why it matters |
|---|---|---|
| Sequence of operation (SOO) | Written description of how equipment should operate under normal, abnormal and transitional conditions. | Behavioral specification for DDC programming and functional testing. |
| Operating mode | Defined operating state, such as OCCUPIED, UNOCCUPIED or STANDBY. | Mode changes which sequences and setpoints are active. |
| Occupied / unoccupied | Schedule-related states describing whether a space is expected to be in normal use. | They influence airflow, temperature and equipment operation. |
| Permissive | Condition that must be satisfied before an operation is allowed. | Healthy permissives allow a start request to proceed. |
| Interlock | Condition or logic relationship that prevents or constrains an operation to protect equipment or process. | A protective interlock takes priority over an operator request. |
| Inhibit | Condition or command that prevents an operation from being enabled. | Master inhibit is not necessarily the same as a normal stop command. |
| Protective trip | Condition that forces a defined protective response. | Smoke, freezestat and high-static inputs are not ordinary HMI commands. |
| Fail-safe state | State selected to reduce risk when a fault or loss of power/control occurs. | Must be determined by real project engineering, not guessed in a simulator. |
| Fail position | Physical position an actuator moves to on loss of power or signal, if designed to do so. | May be spring-return, fail-open, fail-closed or another specified behavior. |
| Alarm | Annunciated abnormal condition requiring operator awareness or action. | Priority, delay, latching and response should be defined. |
| Alarm delay | Configured period a condition must persist before an alarm is declared. | Helps reject brief transients. |
| Latching alarm | Alarm that remains active after the initiating condition clears until an authorized reset/acknowledgment sequence occurs. | Reset must not bypass an active protective condition. |
| Acknowledgment | Operator action confirming awareness of an alarm. | Acknowledging an alarm does not necessarily clear its cause. |
| Reset | Command to clear eligible latched conditions after the cause has cleared. | Reset is an event/pulse, not a maintained operating mode. |
| Override | Deliberate temporary or persistent deviation from normal automatic behavior. | Overrides need clear ownership, limits, indication and expiry rules. |
| Functional performance test (FPT) | Test demonstrating that a system performs its sequence under defined conditions. | Converts the sequence into verifiable acceptance checks. |
| Commissioning | Documented process of verifying and documenting that systems meet owner requirements and design intent. | Simulation tests are preparation, not real-building commissioning. |

## 4. Airside and mechanical terms

| Term | Meaning | Why it matters |
|---|---|---|
| Duct static pressure | Pressure within a duct relative to a reference, excluding velocity pressure in the intended measurement convention. | The AHU fan loop maintains a configured duct static-pressure target. |
| Differential pressure (DP or ΔP) | Difference between pressure at two measurement points. | Used for filter pressure drop, airflow pickup and building pressure. |
| in. w.c. | Inches of water column, a customary unit of relatively low pressure used in HVAC. | Common in North American duct static-pressure specifications. |
| CFM | Cubic feet per minute, a customary volumetric airflow unit. | Common for AHU and VAV airflow values. |
| Damper | Movable blade assembly used to regulate or isolate airflow. | Damper position is an actuator state, not a direct airflow measurement. |
| Damper characteristic | Relationship between damper movement and the flow it can produce in a particular system. | A 50% command does not generally mean 50% airflow. |
| Filter loading | Accumulation of contaminants that increases resistance through a filter. | Usually causes filter differential pressure to rise at comparable airflow. |
| Coil | Heat exchanger through which air passes while a heating or cooling fluid transfers energy. | Heating and cooling coils have separate control and process effects. |
| Leaving-air temperature | Air temperature measured downstream of a coil or equipment section. | Identifies the location of a temperature measurement. |
| Fan affinity laws | Approximate relationships between fan speed, airflow, pressure and power for similar operating conditions. | Useful for simplified simulation, not a substitute for a selected fan curve. |
| System curve | Relationship between airflow and pressure loss in a duct/system network. | Explains why fan operating conditions change as dampers move. |
| Flow coefficient | Calibrated/model parameter relating pressure and actuator/terminal characteristics to flow. | Must not be presented as a manufacturer's value unless sourced. |
| Air density (ρ) | Mass of air per unit volume. | Used to convert volumetric airflow to mass flow in simplified energy balances. |
| Sensible heat | Heat transfer that changes temperature without representing moisture-content change. | The initial virtual process model is a simplified sensible model. |
| Psychrometrics | Study of moist-air properties and processes, including humidity ratio and enthalpy. | Explicitly outside the first simulator's simplified thermal model. |
| Trim-and-respond | Control strategy that adjusts a system setpoint based on downstream demand requests. | Advanced VAV/duct-pressure optimization, not part of the initial sequence. |

## 5. Networking, protocols and data integration

| Term | Meaning | Why it matters |
|---|---|---|
| Protocol | Defined set of rules for exchanging data between devices or software. | Modbus, BACnet, EtherNet/IP, OPC UA and MQTT serve different roles. |
| Client / server | Communication pattern in which a client requests services or data from a server. | Used by the Modbus TCP learning exercise. |
| Modbus TCP | Modbus messaging carried over TCP/IP Ethernet networks. | First protocol used to expose virtual equipment points. |
| Modbus RTU | Serial Modbus framing commonly used over RS-485. | Introduces serial bus wiring and timing considerations. |
| Function code (FC) | Modbus operation identifier, such as reading input registers or writing a coil. | Determines the type of data operation. |
| Coil | One-bit Modbus data item used for discrete read/write values. | Used for supervisory binary requests in this simulator. |
| Discrete input | One-bit Modbus read-only data item. | Used for status and protective-input indication. |
| Input register | 16-bit Modbus read-only register. | Used for measurements and controller status values. |
| Holding register | 16-bit Modbus register that can be read and, where permitted, written. | Used for selected supervisory setpoints and requests. |
| Register offset | Zero-based address supplied to most Modbus libraries. | Not always the same notation as a conventional 3xxxx/4xxxx reference. |
| Unit ID | Modbus TCP field commonly used to identify a downstream device or gateway target. | Must match server/client configuration. |
| Scaling | Mathematical conversion between a transmitted raw value and an engineering value. | Example: legacy SAT raw value divided by 10 gives °F. |
| Engineering unit | Unit in which a measurement or setpoint is expressed, such as °C, Pa, CFM or %. | A numeric value without a unit is ambiguous. |
| Signed / unsigned integer | Numeric encodings that represent negative and non-negative values, or only non-negative values. | Signed temperature values need correct two's-complement decoding. |
| Endianness / word order | Byte or word ordering used when multi-register values are encoded. | Must be defined for 32-bit and floating-point values. |
| Polling | Repeatedly requesting values at a configured interval. | Poll rate affects network load and historian volume. |
| Subscription | Mechanism where a client receives updates when values change or at a configured reporting interval. | Common in OPC UA and some BACnet workflows. |
| Timeout | Maximum time a client waits for a response before declaring a request unsuccessful. | A timeout must not be interpreted as a valid zero value. |
| Stale data | Value that has not been refreshed within the required freshness period. | Old values must not continue to appear as live GOOD data. |
| Data quality | Metadata describing whether a value is valid, current, uncertain, faulty or unavailable. | Quality is as important as the numeric value. |
| Historian | System that stores time-stamped process data for trends and analysis. | PostgreSQL is the learning historian backend. |
| SCADA | Supervisory Control and Data Acquisition; software for monitoring, operator interaction, alarms and data acquisition. | The Node.js SCADA is a supervisory client, not the local DDC. |
| HMI | Human-Machine Interface; the operator-facing graphics and controls. | Displays values and provides approved supervisory requests. |
| Node-RED | Flow-based tool for connecting devices, APIs, databases and messaging systems. | Used for independent acquisition and historian integration. |
| MQTT | Lightweight publish/subscribe messaging protocol. | Used in the wider IIoT learning roadmap. |
| BACnet | Building-automation communication protocol with standardized objects and services. | Reference BAS integration protocol in the HVAC case study. |
| OPC UA | Industrial interoperability architecture with a typed address space and security mechanisms. | Supports structured data exchange beyond simple register maps. |
| Sparkplug B | Specification defining MQTT topic namespaces and payload/state conventions for industrial data. | Adds structured edge-node/device state semantics to MQTT. |

## 6. Software architecture and testing

| Term | Meaning | Why it matters |
|---|---|---|
| Process model | Software that approximates how physical equipment and environment respond to inputs. | It simulates the plant, not the controller's decisions. |
| DDC logic / controller model | Software that reads inputs, evaluates sequences and calculates outputs. | Kept separate from process physics in this project. |
| Virtual I/O | Simulated AI/AO/BI/BO interfaces between controller and process. | Makes signal ownership and fault injection explicit. |
| Adapter | Software component translating between an internal model and an external protocol/interface. | The Modbus adapter must not contain HVAC process physics. |
| Runtime | Scheduler and coordinator that executes the simulation/control cycle. | Provides deterministic update ordering and timing. |
| Snapshot | Consistent published set of point values from one simulation cycle. | Clients should not see a mixture of values from different cycles. |
| Deterministic simulation | Simulation that produces repeatable results for the same initial conditions and inputs. | Essential for automated tests and student exercises. |
| Regression test | Test checking previously working behavior after code changes. | Protects the legacy SAT register and existing pipeline. |
| Unit test | Focused test of one function or software component. | Used for PID, scaling and process-model behavior. |
| Integration test | Test of multiple components working together. | Used for Modbus, Node-RED and database paths. |
| Fault injection | Deliberately introducing a simulated fault to test system response. | Faults are injected locally, not through normal operator points. |
| Configuration profile | Named collection of parameters for a particular simulation scenario. | Example values are training assumptions, not real design data. |
| Brownfield system | Existing operational installation that is being upgraded or integrated. | Requires careful access planning and protection of existing operation. |
| Read-only integration | Integration approach that observes data without issuing control writes. | Preferred first step when connecting to operational systems. |

## 7. Tag and point naming examples

| Example | Interpretation |
|---|---|
| AHU-101 | Equipment identifier: Air Handling Unit number 101. |
| VAV-101 | Equipment identifier: VAV terminal number 101. |
| TT-104 | Temperature transmitter tag; exact service/location is defined by the instrument index. |
| PDT-103 | Differential-pressure transmitter tag; exact service is defined by the instrument index. |
| FS-101 | Freezestat / freeze-protection switch tag. |
| PSH-101 | Pressure switch, high setpoint; used for the high-static protective input in the design. |
| AFS-101 | Airflow proving switch/tag in the reference point schedule. |
| CHWV-101 | Chilled-water valve serving the AHU cooling coil. |
| HWV-101 | Hot-water valve serving the AHU preheat coil. |

## 8. Learning note

When you encounter an unfamiliar acronym or phrase in a drawing, point schedule, sequence, register map or job description:

1. Identify the physical equipment or software layer it belongs to.
2. Determine whether it is a measurement, command, status, alarm, mode or calculated value.
3. Identify who owns it: field device, local DDC, supervisory BAS, protocol adapter or historian.
4. Check its unit, range, update behavior and quality requirements.
5. Trace how it moves through the system from physical process to controller, protocol, HMI and historian.

Understanding where a term belongs in the control architecture is more valuable than memorizing acronyms alone.
