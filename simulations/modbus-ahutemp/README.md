# Virtual AHU Temperature Modbus Server

This Python program provides the Modbus TCP data source for Milestone 1.

- TCP endpoint: 127.0.0.1:5020
- Function code: FC04 (Read Input Registers)
- Zero-based register offset: 0
- Conventional reference: 30001
- Data: supply-air temperature in degF x 10
- Default simulated range: approximately 53–57 degF

See [Milestone 1 instructions](../../exercises/milestone-1-ahu-temperature-pipeline.md) for setup, Node-RED, PostgreSQL and Grafana configuration.

## Quick start

\`\`\`powershell
py -3 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python ahu_temperature_server.py
\`\`\`

Run \`python test_modbus_read.py\` from a second terminal to verify FC04 communication.

This is a localhost-only educational simulator. It is not a controller for live equipment.
