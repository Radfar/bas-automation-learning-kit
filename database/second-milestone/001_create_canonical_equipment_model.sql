-- Milestone 2: canonical equipment, point definitions and protocol mappings
-- Target database: automation_platform
-- PostgreSQL 18+
--
-- Safe migration notes:
--   * Run this against automation_platform, not building_irrigation.
--   * Existing point_history rows are preserved.
--   * point_history.point_id is initially nullable; existing AHU-101 records
--     are backfilled where a matching canonical point exists.
--   * Protocol-specific encoding/scaling belongs in protocol_mapping.properties.

BEGIN;

CREATE TABLE IF NOT EXISTS public.equipment (
    equipment_id       VARCHAR(50) PRIMARY KEY,
    equipment_type     VARCHAR(40) NOT NULL,
    display_name       VARCHAR(120) NOT NULL,
    description        TEXT,
    location            VARCHAR(160),
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT ck_equipment_type CHECK (
        equipment_type IN (
            'PUMP', 'VFD', 'VALVE', 'TANK',
            'AHU', 'VAV', 'ENERGY_METER'
        )
    )
);

CREATE TABLE IF NOT EXISTS public.point_definition (
    point_id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_id        VARCHAR(50) NOT NULL
                        REFERENCES public.equipment(equipment_id)
                        ON UPDATE CASCADE ON DELETE RESTRICT,
    point_name          VARCHAR(100) NOT NULL,
    display_name        VARCHAR(120) NOT NULL,
    point_class         VARCHAR(20) NOT NULL,
    data_type           VARCHAR(20) NOT NULL,
    unit                VARCHAR(30),
    access_mode         VARCHAR(20) NOT NULL DEFAULT 'READ_ONLY',
    command_behavior    VARCHAR(20),
    description         TEXT,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT uq_point_equipment_name UNIQUE (equipment_id, point_name),
    CONSTRAINT ck_point_class CHECK (
        point_class IN ('MEASUREMENT', 'SETPOINT', 'COMMAND', 'STATUS', 'ALARM')
    ),
    CONSTRAINT ck_point_data_type CHECK (
        data_type IN (
            'BOOLEAN', 'INT16', 'UINT16', 'INT32', 'UINT32',
            'FLOAT32', 'FLOAT64', 'STRING', 'ENUM'
        )
    ),
    CONSTRAINT ck_point_access_mode CHECK (
        access_mode IN ('READ_ONLY', 'WRITE_ONLY', 'READ_WRITE')
    ),
    CONSTRAINT ck_point_command_behavior CHECK (
        command_behavior IS NULL OR
        command_behavior IN ('MAINTAINED', 'MOMENTARY', 'PULSE')
    ),
    CONSTRAINT ck_command_behavior_usage CHECK (
        point_class = 'COMMAND' OR command_behavior IS NULL
    )
);

CREATE INDEX IF NOT EXISTS idx_point_definition_equipment
    ON public.point_definition (equipment_id);

CREATE TABLE IF NOT EXISTS public.protocol_mapping (
    mapping_id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    point_id            BIGINT NOT NULL
                        REFERENCES public.point_definition(point_id)
                        ON UPDATE CASCADE ON DELETE CASCADE,
    protocol            VARCHAR(30) NOT NULL,
    endpoint_id         VARCHAR(100),
    address_type        VARCHAR(40) NOT NULL,
    address             VARCHAR(255) NOT NULL,
    properties          JSONB NOT NULL DEFAULT '{}'::JSONB,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    description         TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT ck_protocol_name CHECK (
        protocol IN (
            'MODBUS_TCP', 'MODBUS_RTU',
            'BACNET_IP', 'BACNET_MSTP',
            'ETHERNET_IP', 'OPC_UA', 'MQTT_SPARKPLUG_B'
        )
    ),
    CONSTRAINT uq_protocol_mapping
        UNIQUE (point_id, protocol, endpoint_id, address_type, address)
);

CREATE INDEX IF NOT EXISTS idx_protocol_mapping_point
    ON public.protocol_mapping (point_id);

CREATE INDEX IF NOT EXISTS idx_protocol_mapping_protocol_endpoint
    ON public.protocol_mapping (protocol, endpoint_id);

-- Extend the existing historian without deleting or rewriting its records.
ALTER TABLE public.point_history
    ADD COLUMN IF NOT EXISTS point_id BIGINT;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conname = 'fk_point_history_point_definition'
          AND conrelid = 'public.point_history'::regclass
    ) THEN
        ALTER TABLE public.point_history
            ADD CONSTRAINT fk_point_history_point_definition
            FOREIGN KEY (point_id)
            REFERENCES public.point_definition(point_id)
            ON UPDATE CASCADE
            ON DELETE RESTRICT;
    END IF;
END $$;

-- Initial equipment library.
INSERT INTO public.equipment
    (equipment_id, equipment_type, display_name, description)
VALUES
    ('P-101',   'PUMP',        'Pump P-101',          'Centrifugal or process pump model.'),
    ('VFD-101', 'VFD',         'VFD-101',             'Variable-frequency drive model.'),
    ('VLV-101', 'VALVE',       'Valve VLV-101',       'Modulating or on/off valve model.'),
    ('T-101',   'TANK',        'Tank T-101',          'Process or storage tank model.'),
    ('AHU-101', 'AHU',         'AHU-101',             'Air handling unit model.'),
    ('VAV-101', 'VAV',         'VAV-101',             'Variable air volume terminal unit model.'),
    ('EM-101',  'ENERGY_METER','Energy Meter EM-101', 'Electrical energy meter model.')
ON CONFLICT (equipment_id) DO UPDATE SET
    equipment_type = EXCLUDED.equipment_type,
    display_name = EXCLUDED.display_name,
    description = EXCLUDED.description,
    updated_at = NOW();

-- Starter canonical point library. Units are explicit engineering units;
-- raw protocol scaling and encoding are deliberately kept in protocol_mapping.
INSERT INTO public.point_definition
    (equipment_id, point_name, display_name, point_class, data_type, unit,
     access_mode, command_behavior, description)
VALUES
    -- Pump P-101
    ('P-101','run_command','Run Command','COMMAND','BOOLEAN',NULL,'READ_WRITE','MAINTAINED','Maintained pump run request.'),
    ('P-101','run_feedback','Run Feedback','STATUS','BOOLEAN',NULL,'READ_ONLY',NULL,'Actual run status feedback.'),
    ('P-101','fault','Fault','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'Pump fault indication.'),
    ('P-101','flow_rate','Flow Rate','MEASUREMENT','FLOAT32','L/min','READ_ONLY',NULL,'Measured process flow rate.'),
    ('P-101','discharge_pressure','Discharge Pressure','MEASUREMENT','FLOAT32','kPa','READ_ONLY',NULL,'Measured discharge pressure.'),

    -- VFD-101
    ('VFD-101','run_command','Run Command','COMMAND','BOOLEAN',NULL,'READ_WRITE','MAINTAINED','Drive run request.'),
    ('VFD-101','frequency_setpoint','Frequency Setpoint','SETPOINT','FLOAT32','Hz','READ_WRITE',NULL,'Requested output frequency.'),
    ('VFD-101','output_frequency','Output Frequency','MEASUREMENT','FLOAT32','Hz','READ_ONLY',NULL,'Actual output frequency.'),
    ('VFD-101','motor_current','Motor Current','MEASUREMENT','FLOAT32','A','READ_ONLY',NULL,'Measured motor current.'),
    ('VFD-101','drive_running','Drive Running','STATUS','BOOLEAN',NULL,'READ_ONLY',NULL,'Drive running status.'),
    ('VFD-101','drive_fault','Drive Fault','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'Drive fault status.'),

    -- VLV-101
    ('VLV-101','position_setpoint','Position Setpoint','SETPOINT','FLOAT32','percent','READ_WRITE',NULL,'Requested valve position.'),
    ('VLV-101','position_feedback','Position Feedback','MEASUREMENT','FLOAT32','percent','READ_ONLY',NULL,'Measured valve position.'),
    ('VLV-101','open_command','Open Command','COMMAND','BOOLEAN',NULL,'READ_WRITE','MAINTAINED','Open request for on/off valve applications.'),
    ('VLV-101','closed_feedback','Closed Feedback','STATUS','BOOLEAN',NULL,'READ_ONLY',NULL,'Closed limit-switch feedback.'),

    -- T-101
    ('T-101','level','Level','MEASUREMENT','FLOAT32','percent','READ_ONLY',NULL,'Measured tank level.'),
    ('T-101','level_setpoint','Level Setpoint','SETPOINT','FLOAT32','percent','READ_WRITE',NULL,'Target tank level.'),
    ('T-101','high_level_alarm','High Level Alarm','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'High-level alarm state.'),
    ('T-101','low_level_alarm','Low Level Alarm','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'Low-level alarm state.'),

    -- AHU-101 (HVAC convention: degF, CFM and in. w.c.)
    ('AHU-101','supply_air_temperature','Supply Air Temperature','MEASUREMENT','FLOAT32','degF','READ_ONLY',NULL,'Measured supply-air temperature.'),
    ('AHU-101','supply_air_temperature_setpoint','Supply Air Temperature Setpoint','SETPOINT','FLOAT32','degF','READ_WRITE',NULL,'Supervisory supply-air temperature setpoint.'),
    ('AHU-101','supply_fan_run_command','Supply Fan Run Command','COMMAND','BOOLEAN',NULL,'READ_WRITE','MAINTAINED','Maintained supply-fan run request.'),
    ('AHU-101','supply_fan_run_feedback','Supply Fan Run Feedback','STATUS','BOOLEAN',NULL,'READ_ONLY',NULL,'Actual supply-fan run status.'),
    ('AHU-101','supply_fan_speed','Supply Fan Speed','MEASUREMENT','FLOAT32','percent','READ_ONLY',NULL,'Measured supply-fan speed.'),
    ('AHU-101','filter_differential_pressure','Filter Differential Pressure','MEASUREMENT','FLOAT32','in_wg','READ_ONLY',NULL,'Differential pressure across filter.'),
    ('AHU-101','cooling_valve_position','Cooling Valve Position','MEASUREMENT','FLOAT32','percent','READ_ONLY',NULL,'Cooling-coil valve position feedback.'),

    -- VAV-101
    ('VAV-101','airflow_setpoint','Airflow Setpoint','SETPOINT','FLOAT32','CFM','READ_WRITE',NULL,'Zone airflow target; local DDC performs the fast airflow loop.'),
    ('VAV-101','airflow_feedback','Airflow Feedback','MEASUREMENT','FLOAT32','CFM','READ_ONLY',NULL,'Measured VAV airflow.'),
    ('VAV-101','damper_position_setpoint','Damper Position Setpoint','SETPOINT','FLOAT32','percent','READ_WRITE',NULL,'Requested damper position where exposed by the controller.'),
    ('VAV-101','damper_position_feedback','Damper Position Feedback','MEASUREMENT','FLOAT32','percent','READ_ONLY',NULL,'Measured damper position.'),
    ('VAV-101','zone_temperature','Zone Temperature','MEASUREMENT','FLOAT32','degF','READ_ONLY',NULL,'Measured zone temperature.'),
    ('VAV-101','zone_temperature_setpoint','Zone Temperature Setpoint','SETPOINT','FLOAT32','degF','READ_WRITE',NULL,'Zone temperature target.'),
    ('VAV-101','reheat_valve_position_setpoint','Reheat Valve Position Setpoint','SETPOINT','FLOAT32','percent','READ_WRITE',NULL,'Requested reheat valve position.'),
    ('VAV-101','reheat_valve_position_feedback','Reheat Valve Position Feedback','MEASUREMENT','FLOAT32','percent','READ_ONLY',NULL,'Measured reheat valve position.'),
    ('VAV-101','occupied','Occupied','STATUS','BOOLEAN',NULL,'READ_ONLY',NULL,'Occupancy state.'),
    ('VAV-101','low_airflow_alarm','Low Airflow Alarm','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'Low airflow alarm.'),
    ('VAV-101','high_temperature_alarm','High Temperature Alarm','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'High zone temperature alarm.'),
    ('VAV-101','low_temperature_alarm','Low Temperature Alarm','ALARM','BOOLEAN',NULL,'READ_ONLY',NULL,'Low zone temperature alarm.'),

    -- EM-101
    ('EM-101','voltage','Voltage','MEASUREMENT','FLOAT32','V','READ_ONLY',NULL,'Measured electrical voltage.'),
    ('EM-101','current','Current','MEASUREMENT','FLOAT32','A','READ_ONLY',NULL,'Measured electrical current.'),
    ('EM-101','active_power','Active Power','MEASUREMENT','FLOAT32','kW','READ_ONLY',NULL,'Measured active power.'),
    ('EM-101','power_factor','Power Factor','MEASUREMENT','FLOAT32','1','READ_ONLY',NULL,'Measured power factor.'),
    ('EM-101','energy_import','Imported Energy','MEASUREMENT','FLOAT64','kWh','READ_ONLY',NULL,'Cumulative imported active energy.')
ON CONFLICT (equipment_id, point_name) DO UPDATE SET
    display_name = EXCLUDED.display_name,
    point_class = EXCLUDED.point_class,
    data_type = EXCLUDED.data_type,
    unit = EXCLUDED.unit,
    access_mode = EXCLUDED.access_mode,
    command_behavior = EXCLUDED.command_behavior,
    description = EXCLUDED.description,
    updated_at = NOW();

-- Preserve the working Milestone 1 Modbus TCP acquisition mapping.
-- Address "0" is the zero-based Input Register offset for reference 30001.
INSERT INTO public.protocol_mapping
    (point_id, protocol, endpoint_id, address_type, address, properties, description)
SELECT
    pd.point_id,
    'MODBUS_TCP',
    'AHU-101-MODBUS-TCP',
    'INPUT_REGISTER',
    '0',
    '{"function_code":4,"unit_id":1,"register_reference":30001,
      "register_offset":0,"wire_type":"UINT16","scale_factor":0.1,
      "raw_unit":"0.1 degF"}'::JSONB,
    'Milestone 1 Python Modbus TCP simulator; FC04, one input register.'
FROM public.point_definition AS pd
WHERE pd.equipment_id = 'AHU-101'
  AND pd.point_name = 'supply_air_temperature'
ON CONFLICT (point_id, protocol, endpoint_id, address_type, address)
DO UPDATE SET
    properties = EXCLUDED.properties,
    description = EXCLUDED.description,
    is_active = TRUE,
    updated_at = NOW();

-- Backfill the new FK for existing historian rows; no rows are deleted.
UPDATE public.point_history AS h
SET point_id = pd.point_id
FROM public.point_definition AS pd
WHERE h.point_id IS NULL
  AND h.equipment_id = pd.equipment_id
  AND h.point_name = pd.point_name;

CREATE INDEX IF NOT EXISTS idx_point_history_point_time
    ON public.point_history (point_id, recorded_at DESC)
    WHERE point_id IS NOT NULL;

COMMIT;

-- Verification queries (run after the migration):
-- SELECT equipment_type, COUNT(*) FROM public.equipment GROUP BY equipment_type ORDER BY equipment_type;
-- SELECT e.equipment_id, e.display_name, COUNT(pd.point_id) AS point_count
-- FROM public.equipment e LEFT JOIN public.point_definition pd USING (equipment_id)
-- GROUP BY e.equipment_id, e.display_name ORDER BY e.equipment_id;
-- SELECT COUNT(*) AS total_history_rows,
--        COUNT(point_id) AS linked_history_rows,
--        COUNT(*) - COUNT(point_id) AS unlinked_history_rows
-- FROM public.point_history;
-- SELECT pd.equipment_id, pd.point_name, pm.protocol, pm.address_type, pm.address, pm.properties
-- FROM public.protocol_mapping pm
-- JOIN public.point_definition pd USING (point_id);
