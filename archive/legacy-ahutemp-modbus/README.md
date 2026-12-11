# Archived Learning Exercise — AHU Temperature over Modbus TCP

**Status:** Preserved legacy exercise; not the active expanded AHU simulator.

This archive retains the original Milestone 1 learning exercise as a reproducible reference. It is intentionally kept separate from the new modular AHU process/DDC implementation.

## Learning objectives

- Run a small Python Modbus TCP server.
- Read an Input Register using FC04.
- Understand zero-based offset 0 versus conventional reference 30001.
- Convert a UINT16 raw value to °F using raw / 10.
- Acquire the point with Node-RED.
- Insert samples into PostgreSQL database `automation_platform`, table `public.point_history`.

## Archived contents

- `simulator/` — original Python server, read client test and pinned dependency.
- `node-red/ahu-temperature-to-postgres.json` — original Node-RED flow export.

## Simulator setup (Windows PowerShell)

Open a terminal in this directory:

```powershell
cd simulator
python --version
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python ahu_temperature_server.py
```

Open a second terminal in the same `simulator` directory, activate the environment and run:

```powershell
.\.venv\Scripts\Activate.ps1
python test_modbus_read.py
```

The Python launcher command `py -3` is not required. Use the installed `python` executable with `python -m ...`.

Default endpoint: `127.0.0.1:5020`, Unit ID 1. The server exposes FC04 Input Register offset 0 (reference 30001), with raw value equal to supply-air temperature in °F × 10.

## Node-RED flow restoration

1. Back up your current Node-RED flows before importing anything.
2. In Node-RED, use **Import** and select `node-red/ahu-temperature-to-postgres.json`.
3. Import it as a new flow/tab; do not overwrite or delete your current tabs.
4. Confirm the Modbus client points to `127.0.0.1:5020`.
5. Configure the PostgreSQL credentials locally. The export intentionally does not contain passwords.
6. Confirm that your local database is `automation_platform` and that the expected `public.point_history` table exists before deploying.
7. Deploy and verify the debug output and database insert.

The archived flow polls every second, reads FC04 offset 0, converts raw / 10 to `degF`, and inserts the AHU-101 `supply_air_temperature` sample. Do not import it into a running production/learning Node-RED instance without first reviewing its nodes and credentials.

## Relationship to the active implementation

The expanded simulator is under `simulations/hvac-virtual-ddc/`. It will eventually expose a compatible Modbus point while retaining the legacy contract:

- FC04 Input Register offset 0 / reference 30001.
- UINT16 raw representation.
- °F × 10 scaling for this legacy point.

The archived simulator and flow remain useful for learning and regression comparison. They are not deleted and are not the current runtime path.
