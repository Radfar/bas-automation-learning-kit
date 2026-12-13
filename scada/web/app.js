"use strict";

const byId = (id) => document.getElementById(id);
function number(value, digits = 1) {
  if (value === null || value === undefined || value === "") return "—";
  return Number.isFinite(Number(value)) ? Number(value).toFixed(digits) : "—";
}
function stateText(value) {
  if (value === null || value === undefined) return "—";
  return value ? "ON" : "OFF";
}
function setState(id, value, activeIsGood = true) {
  const element = byId(id);
  element.textContent = value;
  if (value === "—" || value === "NOT MAPPED") {
    element.className = "neutral";
    return;
  }
  const active = value === "ON" || value === "ACTIVE";
  element.className = active
    ? (activeIsGood ? "good" : "bad")
    : (activeIsGood ? "bad" : "good");
}
function point(data, key) {
  return data.points?.[key]?.value ?? null;
}
function renderPoints(data) {
  const rows = [
    ["fan_run_command", "BO / DDC output", "bool"],
    ["fan_speed_command", "AO / DDC output", "%"],
    ["fan_speed_feedback", "Feedback / process", "%"],
    ["fan_proven", "Derived DDC status", "bool"],
    ["duct_static_pressure", "AI / measurement", "Pa"],
    ["supply_air_temperature", "AI / Modbus input register", "degF"],
    ["cooling_valve_command", "AO / DDC output", "%"],
    ["cooling_valve_position", "Feedback / process", "%"],
    ["outdoor_air_damper_command", "AO / DDC output", "%"],
    ["outdoor_air_damper_position", "Feedback / process", "%"],
    ["return_air_damper_command", "AO / DDC output", "%"],
    ["return_air_damper_position", "Feedback / process", "%"],
    ["supply_airflow", "AI / process model", "m3/s"],
    ["outdoor_airflow", "AI / process model", "m3/s"],
    ["filter_differential_pressure", "AI / process model", "Pa"],
    ["mixed_air_temperature", "AI / process model", "degC"]
  ];
  byId("point-table").innerHTML = rows.map(([key, category, defaultUnit]) => {
    const item = data.points?.[key] || {};
    const value = item.value;
    const display = typeof value === "boolean" ? stateText(value) : number(value, 2);
    const quality = item.quality || "NOT MAPPED";
    const qualityClass = quality === "GOOD" ? "good"
      : quality === "STALE" ? "warn"
        : quality === "BAD" ? "bad" : "neutral";
    const raw = item.raw_register === undefined ? "—" : item.raw_register;
    return "<tr><td>" + key + "</td><td>" + category + "</td><td>" +
      display + "</td><td>" + raw + "</td><td>" + (item.unit || defaultUnit) +
      "</td><td class=\"quality " + qualityClass + "\">" + quality + "</td></tr>";
  }).join("");
}
function render(data) {
  byId("mode").textContent = data.mode || "NOT MAPPED";
  byId("blocking").textContent = data.communication?.error ||
    data.blocking_reason ||
    "The current Modbus register map exposes supply-air temperature only.";
  byId("fan-speed").textContent = number(point(data, "fan_speed_feedback"));
  byId("fan-command").textContent = stateText(point(data, "fan_run_command"));
  byId("duct-pressure").textContent = number(point(data, "duct_static_pressure"));
  byId("pressure-loop").textContent = data.loops?.duct_pressure === null
    ? "NOT MAPPED" : data.loops?.duct_pressure ? "ACTIVE" : "INACTIVE";
  byId("sat").textContent = number(point(data, "supply_air_temperature"));
  byId("sat-loop").textContent = "NOT MAPPED";
  byId("cooling-position").textContent = number(point(data, "cooling_valve_position"));
  byId("cooling-command").textContent = number(point(data, "cooling_valve_command")) + "%";
  byId("oa-position").textContent = number(point(data, "outdoor_air_damper_position")) + "%";
  byId("oa-command").textContent = number(point(data, "outdoor_air_damper_command")) + "%";
  byId("ra-position").textContent = number(point(data, "return_air_damper_position")) + "%";
  byId("ra-command").textContent = number(point(data, "return_air_damper_command")) + "%";
  byId("filter-dp").textContent = number(point(data, "filter_differential_pressure")) + " Pa";
  byId("coil-position").textContent = number(point(data, "cooling_valve_position")) + "%";
  byId("fan-proof").textContent = point(data, "fan_proven") === null
    ? "NOT MAPPED" : point(data, "fan_proven") ? "PROVEN" : "NOT PROVEN";

  setState("status-run", stateText(point(data, "fan_run_command")));
  setState("status-proof", stateText(point(data, "fan_proven")));
  setState("status-fan-alarm", stateText(data.alarms?.fan_fail_to_start), false);
  setState("status-sensor", stateText(data.alarms?.critical_sensor_fault), false);
  setState("status-pressure-loop",
    data.loops?.duct_pressure === null ? "NOT MAPPED"
      : data.loops?.duct_pressure ? "ACTIVE" : "INACTIVE");
  setState("status-sat-loop", "NOT MAPPED");

  const alarmKnown = data.alarms &&
    (data.alarms.fan_fail_to_start !== null ||
     data.alarms.critical_sensor_fault !== null);
  const hasAlarm = Boolean(data.alarms?.fan_fail_to_start ||
    data.alarms?.critical_sensor_fault);
  byId("alarm-banner").classList.toggle("active", hasAlarm);
  byId("alarm-banner").classList.toggle("unavailable", !alarmKnown);
  byId("alarm-title").textContent = hasAlarm ? "AHU alarm active"
    : alarmKnown ? "No active alarm" : "Alarm points not mapped";
  byId("alarm-detail").textContent = hasAlarm
    ? "A mapped alarm point is active"
    : alarmKnown ? "No active mapped alarm"
      : "Alarm status is not available from the current Modbus map";

  renderPoints(data);
  byId("updated").textContent = data.communication?.last_successful_read
    ? "Last successful Modbus read: " +
      new Date(data.communication.last_successful_read).toLocaleTimeString()
    : "No successful Modbus read yet";
}
function connection(state, detail = "") {
  const el = byId("connection");
  const connected = state === "CONNECTED";
  el.className = "connection " + (connected ? "online" : "offline");
  el.querySelector("span").textContent =
    connected ? "MODBUS LIVE" : "MODBUS " + state;
  if (detail) byId("blocking").textContent = detail;
}
const events = new EventSource("/api/stream");
events.onmessage = (event) => {
  const message = JSON.parse(event.data);
  if (message.type === "status") {
    connection(message.data.connection, message.data.error || "");
  } else if (message.type === "telemetry") {
    connection(
      message.data.communication?.state || "DISCONNECTED",
      message.data.communication?.error || ""
    );
    render(message.data);
  }
};
events.onerror = () => connection("DISCONNECTED", "Waiting for Node.js SCADA stream");
