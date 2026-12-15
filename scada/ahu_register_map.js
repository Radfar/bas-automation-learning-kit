"use strict";

const QUALITY_CODES = Object.freeze({
  0: "GOOD",
  1: "STALE",
  2: "COMMUNICATION_LOST",
  3: "SENSOR_FAULT",
  4: "OUT_OF_RANGE",
  5: "DISABLED",
  255: "NOT_MAPPED"
});

const OPERATING_MODES = Object.freeze({
  0: "UNKNOWN",
  1: "UNOCCUPIED",
  2: "OCCUPIED",
  3: "STANDBY"
});

const POINT_DEFINITIONS = Object.freeze([
  { offset: 0, key: "supply_air_temperature", label: "Supply-air temperature", unit: "degF", category: "Measurement", scale: 10, type: "uint" },
  { offset: 1, key: "mixed_air_temperature", label: "Mixed-air temperature", unit: "degC", category: "Measurement", scale: 10, type: "int" },
  { offset: 2, key: "fan_speed_feedback", label: "Fan speed feedback", unit: "%", category: "Feedback", scale: 10, type: "uint" },
  { offset: 3, key: "supply_airflow", label: "Supply airflow", unit: "m3/s", category: "Measurement", scale: 1000, type: "uint" },
  { offset: 4, key: "outdoor_airflow", label: "Outdoor airflow", unit: "m3/s", category: "Measurement", scale: 1000, type: "uint" },
  { offset: 5, key: "duct_static_pressure", label: "Duct static pressure", unit: "Pa", category: "Measurement", scale: 1, type: "uint" },
  { offset: 6, key: "filter_differential_pressure", label: "Filter differential pressure", unit: "Pa", category: "Measurement", scale: 1, type: "uint" },
  { offset: 7, key: "cooling_valve_position", label: "Cooling-valve position", unit: "%", category: "Feedback", scale: 10, type: "uint" },
  { offset: 8, key: "outdoor_air_damper_position", label: "Outdoor-air damper position", unit: "%", category: "Feedback", scale: 10, type: "uint" },
  { offset: 9, key: "return_air_damper_position", label: "Return-air damper position", unit: "%", category: "Feedback", scale: 10, type: "uint" },
  { offset: 10, key: "fan_run_command", label: "Fan run command", unit: "bool", category: "Command", scale: 1, type: "bool" },
  { offset: 11, key: "fan_speed_command", label: "Fan speed command", unit: "%", category: "Command", scale: 10, type: "uint" },
  { offset: 12, key: "outdoor_air_damper_command", label: "Outdoor-air damper command", unit: "%", category: "Command", scale: 10, type: "uint" },
  { offset: 13, key: "return_air_damper_command", label: "Return-air damper command", unit: "%", category: "Command", scale: 10, type: "uint" },
  { offset: 14, key: "cooling_valve_command", label: "Cooling-valve command", unit: "%", category: "Command", scale: 10, type: "uint" },
  { offset: 15, key: "fan_proven", label: "Fan proven", unit: "bool", category: "Status", scale: 1, type: "bool" },
  { offset: 16, key: "fan_fail_to_start_alarm", label: "Fan fail-to-start alarm", unit: "bool", category: "Alarm", scale: 1, type: "bool" },
  { offset: 17, key: "fan_failure_latched", label: "Fan failure latched", unit: "bool", category: "Alarm", scale: 1, type: "bool" },
  { offset: 18, key: "alarm_reset_accepted", label: "Alarm reset accepted", unit: "bool", category: "Status", scale: 1, type: "bool" },
  { offset: 19, key: "alarm_reset_rejected", label: "Alarm reset rejected", unit: "bool", category: "Status", scale: 1, type: "bool" },
  { offset: 20, key: "duct_pressure_loop_active", label: "Duct-pressure loop active", unit: "bool", category: "Status", scale: 1, type: "bool" },
  { offset: 21, key: "supply_temperature_loop_active", label: "Supply-temperature loop active", unit: "bool", category: "Status", scale: 1, type: "bool" },
  { offset: 22, key: "critical_sensor_fault", label: "Critical sensor fault", unit: "bool", category: "Alarm", scale: 1, type: "bool" },
  { offset: 23, key: "operating_mode", label: "Resolved operating mode", unit: "enum", category: "Status", scale: 1, type: "enum" }
]);

function signedInt16(raw) {
  return raw >= 0x8000 ? raw - 0x10000 : raw;
}

function decodeRaw(definition, raw) {
  if (definition.type === "bool") {
    if (raw !== 0 && raw !== 1) {
      return { value: null, invalid: true };
    }
    return { value: raw === 1, invalid: false };
  }
  if (definition.type === "enum") {
    return {
      value: OPERATING_MODES[raw] || "UNKNOWN",
      invalid: !Object.prototype.hasOwnProperty.call(OPERATING_MODES, raw)
    };
  }
  const engineeringRaw = definition.type === "int" ? signedInt16(raw) : raw;
  return { value: engineeringRaw / definition.scale, invalid: false };
}

function aggregateQuality(points) {
  const qualities = Object.values(points).map((point) => point.quality);
  if (qualities.every((quality) => quality === "GOOD")) return "GOOD";
  if (qualities.includes("COMMUNICATION_LOST")) return "COMMUNICATION_LOST";
  if (qualities.includes("SENSOR_FAULT") || qualities.includes("OUT_OF_RANGE")) return "DEGRADED";
  if (qualities.includes("STALE")) return "STALE";
  if (qualities.includes("DISABLED")) return "PARTIAL";
  return "DEGRADED";
}

function decodeRegisters(registers) {
  if (!Array.isArray(registers) || registers.length !== 48) {
    throw new RangeError("AHU register block must contain exactly 48 registers");
  }
  if (registers.some((value) => !Number.isInteger(value) || value < 0 || value > 0xffff)) {
    throw new RangeError("Every Modbus register must be a UINT16 value");
  }

  const points = {};
  for (const definition of POINT_DEFINITIONS) {
    const raw = registers[definition.offset];
    const qualityCode = registers[definition.offset + 24];
    let quality = QUALITY_CODES[qualityCode] || "UNKNOWN_QUALITY";
    const decoded = decodeRaw(definition, raw);
    if (decoded.invalid && quality === "GOOD") quality = "OUT_OF_RANGE";

    points[definition.key] = {
      value: quality === "DISABLED" || quality === "NOT_MAPPED" ||
        quality === "COMMUNICATION_LOST" ? null : decoded.value,
      raw_register: raw,
      unit: definition.unit,
      category: definition.category,
      label: definition.label,
      quality,
      quality_code: qualityCode,
      register: "FC04 offset " + definition.offset,
      quality_register: "FC04 offset " + (definition.offset + 24)
    };
  }

  const modePoint = points.operating_mode;
  const mode = modePoint.value || "UNKNOWN";
  const alarms = {
    fan_fail_to_start: points.fan_fail_to_start_alarm.value,
    fan_failure_latched: points.fan_failure_latched.value,
    alarm_reset_accepted: points.alarm_reset_accepted.value,
    alarm_reset_rejected: points.alarm_reset_rejected.value,
    critical_sensor_fault: points.critical_sensor_fault.value
  };
  const loops = {
    duct_pressure: points.duct_pressure_loop_active.value,
    supply_air_temperature: points.supply_temperature_loop_active.value
  };

  return {
    equipment_id: "AHU-101",
    source_protocol: "Modbus TCP",
    mode,
    quality: aggregateQuality(points),
    alarms,
    loops,
    points
  };
}

function createUnavailablePoints(quality = "COMMUNICATION_LOST") {
  return Object.fromEntries(POINT_DEFINITIONS.map((definition) => [
    definition.key,
    {
      value: null,
      raw_register: null,
      unit: definition.unit,
      category: definition.category,
      label: definition.label,
      quality,
      quality_code: null,
      register: "FC04 offset " + definition.offset,
      quality_register: "FC04 offset " + (definition.offset + 24)
    }
  ]));
}

module.exports = {
  QUALITY_CODES,
  OPERATING_MODES,
  POINT_DEFINITIONS,
  decodeRegisters,
  createUnavailablePoints,
  aggregateQuality
};
