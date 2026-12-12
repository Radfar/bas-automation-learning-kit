"use strict";

const byId = (id) => document.getElementById(id);
const history = { fan: [], pressure: [], sat: [] };
const MAX_POINTS = 60;

function number(value, digits = 1) {
  return Number.isFinite(Number(value)) ? Number(value).toFixed(digits) : "—";
}
function stateText(value) { return value ? "ON" : "OFF"; }
function setState(id, value, activeIsGood = true) {
  const element = byId(id);
  const active = value === "ON" || value === "ACTIVE";
  element.textContent = value;
  element.className = active
    ? (activeIsGood ? "good" : "bad")
    : (activeIsGood ? "bad" : "good");
}
function point(data, key) { return data.points[key].value; }
function addHistory(key, value) {
  history[key].push(Number(value));
  if (history[key].length > MAX_POINTS) history[key].shift();
}
function renderPoints(data) {
  const rows = [
    ["fan_run_command", "BO / DDC output", "bool"],
    ["fan_speed_command", "AO / DDC output", "%"],
    ["fan_speed_feedback", "Feedback / process", "%"],
    ["fan_proven", "Derived DDC status", "bool"],
    ["duct_static_pressure", "AI / measurement", "Pa"],
    ["supply_air_temperature", "AI / measurement", "degC"],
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
  byId("point-table").innerHTML = rows.map(([key, category, unit]) => {
    const value = data.points[key].value;
    const display = typeof value === "boolean" ? stateText(value) : number(value, 2);
    return "<tr><td>" + key + "</td><td>" + category + "</td><td>" + display +
      "</td><td>" + unit + "</td><td class=\"quality\">GOOD</td></tr>";
  }).join("");
}
function render(data) {
  byId("mode").textContent = data.mode;
  byId("blocking").textContent = data.blocking_reason || "No active blocking condition";
  byId("fan-speed").textContent = number(point(data, "fan_speed_feedback"));
  byId("fan-command").textContent = stateText(point(data, "fan_run_command"));
  byId("duct-pressure").textContent = number(point(data, "duct_static_pressure"));
  byId("pressure-loop").textContent = data.loops.duct_pressure ? "ACTIVE" : "INACTIVE";
  byId("sat").textContent = number(point(data, "supply_air_temperature"));
  byId("sat-loop").textContent = data.loops.supply_air_temperature ? "ACTIVE" : "INACTIVE";
  byId("cooling-position").textContent = number(point(data, "cooling_valve_position"));
  byId("cooling-command").textContent = number(point(data, "cooling_valve_command")) + "%";
  byId("oa-position").textContent = number(point(data, "outdoor_air_damper_position")) + "%";
  byId("oa-command").textContent = number(point(data, "outdoor_air_damper_command")) + "%";
  byId("ra-position").textContent = number(point(data, "return_air_damper_position")) + "%";
  byId("ra-command").textContent = number(point(data, "return_air_damper_command")) + "%";
  byId("filter-dp").textContent = number(point(data, "filter_differential_pressure")) + " Pa";
  byId("coil-position").textContent = number(point(data, "cooling_valve_position")) + "%";
  byId("fan-proof").textContent = point(data, "fan_proven") ? "PROVEN" : "NOT PROVEN";

  setState("status-run", stateText(point(data, "fan_run_command")));
  setState("status-proof", stateText(point(data, "fan_proven")));
  setState("status-fan-alarm", stateText(data.alarms.fan_fail_to_start), false);
  setState("status-sensor", stateText(data.alarms.critical_sensor_fault), false);
  setState("status-pressure-loop", data.loops.duct_pressure ? "ACTIVE" : "INACTIVE");
  setState("status-sat-loop", data.loops.supply_air_temperature ? "ACTIVE" : "INACTIVE");

  const hasAlarm = data.alarms.fan_fail_to_start || data.alarms.critical_sensor_fault;
  byId("alarm-banner").classList.toggle("active", hasAlarm);
  byId("alarm-title").textContent = hasAlarm ? "AHU alarm active" : "No active alarm";
  byId("alarm-detail").textContent = data.alarms.fan_fail_to_start
    ? "Fan proof failure is latched" : data.alarms.critical_sensor_fault
      ? "One or more critical sensor inputs are invalid" : "DDC alarm summary";

  addHistory("fan", point(data, "fan_speed_feedback"));
  addHistory("pressure", point(data, "duct_static_pressure"));
  addHistory("sat", point(data, "supply_air_temperature"));
  renderPoints(data);
  byId("updated").textContent = "Last update: " + new Date(data.timestamp).toLocaleTimeString();
}
function connection(state, detail = "") {
  const el = byId("connection");
  el.className = "connection " + (state === "RUNNING" ? "online" : "offline");
  el.querySelector("span").textContent = state === "RUNNING" ? "SIMULATOR LIVE" : state;
  if (detail) byId("blocking").textContent = detail;
}

const events = new EventSource("/api/stream");
events.onmessage = (event) => {
  const message = JSON.parse(event.data);
  if (message.type === "status") {
    connection(message.data.simulator, message.data.error || "");
  } else if (message.type === "telemetry") {
    connection("RUNNING");
    render(message.data);
  }
};
events.onerror = () => connection("DISCONNECTED", "Waiting for simulator connection");
