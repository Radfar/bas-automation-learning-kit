"use strict";

const byId = (id) => document.getElementById(id);

function formatValue(value, digits = 2) {
  if (value === null || value === undefined || value === "") return "—";
  if (typeof value === "boolean") return value ? "ON" : "OFF";
  if (typeof value === "number") return Number.isFinite(value) ? value.toFixed(digits) : "—";
  return String(value);
}

function point(data, key) {
  return data.points?.[key] || null;
}

function pointValue(data, key) {
  return point(data, key)?.value ?? null;
}

function qualityClass(quality) {
  if (quality === "GOOD") return "good";
  if (quality === "STALE") return "warn";
  if (["SENSOR_FAULT", "OUT_OF_RANGE", "COMMUNICATION_LOST", "UNKNOWN_QUALITY"].includes(quality)) return "bad";
  return "neutral";
}

function setPointText(id, data, key, digits = 2, suffix = "") {
  const element = byId(id);
  if (!element) return;
  const item = point(data, key);
  element.textContent = formatValue(item?.value, digits) + (item?.value === null || item?.value === undefined ? "" : suffix);
  element.className = qualityClass(item?.quality);
  element.title = item ? "Point quality: " + item.quality : "Point unavailable";
}

function setState(id, value, activeIsGood = true) {
  const element = byId(id);
  if (!element) return;
  element.textContent = value;
  if (value === "—" || value === "NOT AVAILABLE") {
    element.className = "neutral";
    return;
  }
  const active = value === "ON" || value === "ACTIVE" || value === "PROVEN";
  element.className = active ? (activeIsGood ? "good" : "bad") : (activeIsGood ? "bad" : "good");
}

function renderPoints(data) {
  const body = byId("point-table");
  body.replaceChildren();
  const entries = Object.entries(data.points || {});
  if (!entries.length) {
    const row = document.createElement("tr");
    const cell = document.createElement("td");
    cell.colSpan = 7;
    cell.className = "empty";
    cell.textContent = "No point definitions available";
    row.append(cell);
    body.append(row);
    return;
  }

  for (const [key, item] of entries) {
    const row = document.createElement("tr");
    const values = [key, item.category || "—", formatValue(item.value),
      item.raw_register === null || item.raw_register === undefined ? "—" : String(item.raw_register),
      item.unit || "—", item.quality || "UNKNOWN_QUALITY", item.register || "—"];
    values.forEach((value, index) => {
      const cell = document.createElement("td");
      cell.textContent = value;
      if (index === 5) {
        cell.className = "quality " + qualityClass(value);
        if (item.source_quality) cell.title = "Last source quality: " + item.source_quality;
      }
      row.append(cell);
    });
    body.append(row);
  }
}

function render(data) {
  const mode = data.mode || "UNKNOWN";
  ["mode", "mode-side", "control-mode"].forEach((id) => { byId(id).textContent = mode; });
  byId("blocking").textContent = data.communication?.error || "Data quality: " + (data.quality || "UNKNOWN");

  const displays = [
    ["sat", "supply_air_temperature", 1, " °F"], ["sat-graphic", "supply_air_temperature", 1, " °F"],
    ["mat", "mixed_air_temperature", 1, " °C"], ["mat-graphic", "mixed_air_temperature", 1, " °C"],
    ["supply-airflow", "supply_airflow", 3, " m³/s"], ["supply-airflow-graphic", "supply_airflow", 3, " m³/s"],
    ["outdoor-airflow", "outdoor_airflow", 3, " m³/s"], ["duct-pressure", "duct_static_pressure", 0, " Pa"],
    ["filter-dp", "filter_differential_pressure", 0, " Pa"], ["filter-dp-graphic", "filter_differential_pressure", 0, " Pa"],
    ["oa-position", "outdoor_air_damper_position", 1, "%"], ["oa-position-graphic", "outdoor_air_damper_position", 1, "%"],
    ["ra-position", "return_air_damper_position", 1, "%"], ["oa-command", "outdoor_air_damper_command", 1, "%"],
    ["ra-command", "return_air_damper_command", 1, "%"], ["cooling-position", "cooling_valve_position", 1, "%"],
    ["cooling-command", "cooling_valve_command", 1, "%"], ["cooling-command-side", "cooling_valve_command", 1, "%"],
    ["fan-speed", "fan_speed_feedback", 1, "%"], ["fan-speed-side", "fan_speed_feedback", 1, "%"],
    ["fan-speed-command", "fan_speed_command", 1, "%"], ["fan-command", "fan_run_command", 0, ""],
    ["pressure-loop", "duct_pressure_loop_active", 0, ""], ["sat-loop", "supply_temperature_loop_active", 0, ""],
    ["feedback-fan-speed", "fan_speed_feedback", 1, "%"], ["feedback-oa", "outdoor_air_damper_position", 1, "%"],
    ["feedback-ra", "return_air_damper_position", 1, "%"], ["feedback-valve", "cooling_valve_position", 1, "%"],
    ["feedback-airflow", "supply_airflow", 3, " m³/s"], ["feedback-outdoor-airflow", "outdoor_airflow", 3, " m³/s"],
    ["control-fan-command", "fan_run_command", 0, ""], ["control-fan-speed", "fan_speed_command", 1, "%"],
    ["control-oa-command", "outdoor_air_damper_command", 1, "%"], ["control-ra-command", "return_air_damper_command", 1, "%"],
    ["control-valve-command", "cooling_valve_command", 1, "%"]
  ];
  displays.forEach(([id, key, digits, suffix]) => setPointText(id, data, key, digits, suffix));

  const fanProven = pointValue(data, "fan_proven");
  setState("status-run", formatValue(pointValue(data, "fan_run_command"), 0));
  setState("status-proof", fanProven === null ? "NOT AVAILABLE" : fanProven ? "PROVEN" : "NOT PROVEN");
  setState("status-fan-alarm", formatValue(pointValue(data, "fan_fail_to_start_alarm"), 0), false);
  setState("status-fan-latched", formatValue(pointValue(data, "fan_failure_latched"), 0), false);
  setState("status-sensor", formatValue(pointValue(data, "critical_sensor_fault"), 0), false);
  setState("status-pressure-loop", formatValue(pointValue(data, "duct_pressure_loop_active"), 0));
  setState("status-sat-loop", formatValue(pointValue(data, "supply_temperature_loop_active"), 0));
  setState("status-reset-accepted", formatValue(pointValue(data, "alarm_reset_accepted"), 0));
  setState("status-reset-rejected", formatValue(pointValue(data, "alarm_reset_rejected"), 0), false);

  const alarmValues = [
    pointValue(data, "fan_fail_to_start_alarm"),
    pointValue(data, "fan_failure_latched"),
    pointValue(data, "critical_sensor_fault")
  ];
  const alarmKnown = alarmValues.some((value) => value !== null);
  const hasAlarm = alarmValues.some((value) => value === true);
  byId("alarm-banner").classList.toggle("active", hasAlarm);
  byId("alarm-banner").classList.toggle("unavailable", !alarmKnown);
  byId("alarm-title").textContent = hasAlarm ? "AHU alarm active" : alarmKnown ? "No active mapped alarm" : "Alarm status unavailable";
  byId("alarm-detail").textContent = hasAlarm ? "One or more mapped AHU alarm points are active"
    : alarmKnown ? "Fan and critical-sensor alarm points are inactive" : "Alarm point values have not been acquired";

  renderPoints(data);
  const lastRead = data.communication?.last_successful_read;
  const updateText = lastRead ? new Date(lastRead).toLocaleTimeString() : "—";
  byId("last-update").textContent = updateText;
  byId("updated").textContent = lastRead ? "Last successful 48-register read: " + updateText : "No successful Modbus read yet";
}

function connection(state, detail = "") {
  const element = byId("connection");
  const connected = state === "CONNECTED";
  element.className = "connection " + (connected ? "online" : "offline");
  element.querySelector("span").textContent = connected ? "MODBUS LIVE" : "MODBUS " + state;
  if (detail) byId("blocking").textContent = detail;
}

const events = new EventSource("/api/stream");
events.onmessage = (event) => {
  const message = JSON.parse(event.data);
  if (message.type === "status") {
    connection(message.data.connection, message.data.error || "");
  } else if (message.type === "telemetry") {
    connection(message.data.communication?.state || "DISCONNECTED", message.data.communication?.error || "");
    render(message.data);
  }
};
events.onerror = () => connection("DISCONNECTED", "Waiting for Node.js SCADA stream");
