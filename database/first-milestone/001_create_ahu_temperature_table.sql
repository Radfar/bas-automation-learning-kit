-- Run in pgAdmin Query Tool against the bas_learning database.
CREATE TABLE IF NOT EXISTS public.point_history (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    recorded_at TIMESTAMPTZ NOT NULL,
    equipment_id TEXT NOT NULL,
    point_name TEXT NOT NULL,
    numeric_value DOUBLE PRECISION NOT NULL,
    engineering_unit TEXT NOT NULL,
    source_protocol TEXT NOT NULL DEFAULT 'Modbus TCP'
);

CREATE INDEX IF NOT EXISTS ix_point_history_equipment_point_time
    ON public.point_history (equipment_id, point_name, recorded_at DESC);

COMMENT ON TABLE public.point_history IS
    'Timestamped measurements collected for the BAS & Industrial Automation Learning Kit.';
