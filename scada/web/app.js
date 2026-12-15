"use strict";

const byId = (id) => document.getElementById(id);

function formatValue(value, digits = 2) {
  if (value === null || value === undefined || value === "") return "—";
  if (typeof value === "boolean") return value ? "ON" : "OFF";
  if (typeof value === "number") return Number.isFinite(value) ? value.toFixed(digits) : "—";
  return String(value);
}

function setState(id, value, activeIsGood = true) {
  const element = byId(id);
  element.textContent = value;
  if (value === "—" || value === "NOT AVAILABLE") {
    element.className = "neutral";
    return;
  }
  const active = value === "ON" || value === "ACTIVE" || value === "PROVEN";
  element.className = active
    ? (activeIsGood ? "good" : "bad")
    : (activeIsGood ? "bad" : "good");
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
  if (["SENSOR_FAULT", "OUT_OF_RANGE", "COMMUNICATION_LOST", "UNKNOWN_QUALITY"].includes(quality)) {
    return "bad";
  }
  return "neutral";
}

function renderPoints(data) {
  const body = byId("point-table");
  body.replaceChildren();
  const entries = Object.entries(data.points || {});
  if (entries.length === 0) {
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
    const values = [
      key,
      item.category || "—",
      formatValue(item.value),
      item.raw_register === null || item.raw_register === undefined
        ? "—" : String(item.raw_register),
      item.unit || "—",
      item.quality || "UNKNOWN_QUALITY",
      item.register || "—"
    ];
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
  byId("mode").textContent = data.mode || "UNKNOWN";
  byId("blocking").textContent = data.communication?.error ||
    "Data quality: " + (data.quality || "UNKNOWN");

  byId("fan-speed").textContent = formatValue(pointValue(data, "fan_speed_feedback"), 1);
  byId("fan-command").textContent = formatValue(pointValue(data, "fan_run_command"), 0);
  byId("duct-pressure").textContent = formatValue(pointValue(data, "duct_static_pressure"), 0);
  byId("pressure-loop").textContent = formatValue(pointValue(data, "duct_pressure_loop_active"), 0);
  byId("sat").textContent = formatValue(pointValue(data, "supply_air_temperature"), 1);
  byId("sat-loop").textContent = formatValue(pointValue(data, "supply_temperature_loop_active"), 0);
  byId("cooling-position").textContent = formatValue(pointValue(data, "cooling_valve_position"), 1);
  byId("cooling-command").textContent = formatValue(pointValue(data, "cooling_valve_command"), 1) + "%";
  byId("oa-position").textContent = formatValue(pointValue(data, "outdoor_air_damper_position"), 1) + "%";
  byId("oa-command").textContent = formatValue(pointValue(data, "outdoor_air_damper_command"), 1) + "%";
  byId("ra-position").textContent = formatValue(pointValue(data, "return_air_damper_position"), 1) + "%";
  byId("ra-command").textContent = formatValue(pointValue(data, "return_air_damper_command"), 1) + "%";
  byId("filter-dp").textContent = formatValue(pointValue(data, "filter_differential_pressure"), 0) + " Pa";
  byId("coil-position").textContent = formatValue(pointValue(data, "cooling_valve_position"), 1) + "%";
  const fanProven = pointValue(data, "fan_proven");
  byId("fan-proof").textContent = fanProven === null
    ? "NOT AVAILABLE" : fanProven ? "PROVEN" : "NOT PROVEN";

  setState("status-run", formatValue(pointValue(data, "fan_run_command"), 0));
  setState("status-proof", fanProven === null ? "NOT AVAILABLE" : fanProven ? "PROVEN" : "NOT PROVEN");
  setState("status-fan-alarm",
    formatValue(pointValue(data, "fan_fail_to_start_alarm"), 0), false);
  setState("status-fan-latched",
    formatValue(pointValue(data, "fan_failure_latched"), 0), false);
  setState("status-sensor",
    formatValue(pointValue(data, "critical_sensor_fault"), 0), false);
  setState("status-pressure-loop",
    formatValue(pointValue(data, "duct_pressure_loop_active"), 0));
  setState("status-sat-loop",
    formatValue(pointValue(data, "supply_temperature_loop_active"), 0));
  setState("status-reset-accepted",
    formatValue(pointValue(data, "alarm_reset_accepted"), 0));
  setState("status-reset-rejected",
    formatValue(pointValue(data, "alarm_reset_rejected"), 0), false);

  const alarmValues = [
    pointValue(data, "fan_fail_to_start_alarm"),
    pointValue(data, "fan_failure_latched"),
    pointValue(data, "critical_sensor_fault")
  ];
  const alarmKnown = alarmValues.some((value) => value !== null);
  const hasAlarm = alarmValues.some((value) => value === true);
  byId("alarm-banner").classList.toggle("active", hasAlarm);
  byId("alarm-banner").classList.toggle("unavailable", !alarmKnown);
  byId("alarm-title").textContent = hasAlarm ? "AHU alarm active"
    : alarmKnown ? "No active mapped alarm" : "Alarm status unavailable";
  byId("alarm-detail").textContent = hasAlarm
    ? "One or more mapped AHU alarm points are active"
    : alarmKnown ? "Fan and critical-sensor alarm points are inactive"
      : "Alarm point values have not been acquired";

  renderPoints(data);
  byId("updated").textContent = data.communication?.last_successful_read
    ? "Last successful 48-register read: " +
      new Date(data.communication.last_successful_read).toLocaleTimeString()
    : "No successful Modbus read yet";
}

function connection(state, detail = "") {
  const element = byId("connection");
  const connected = state === "CONNECTED";
  element.className = "connection " + (connected ? "online" : "offline");
  element.querySelector("span").textContent =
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
