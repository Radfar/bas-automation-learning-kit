"use strict";

const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");

const flowPath = path.join(__dirname, "..", "flows", "node-red", "ahu-24-point-historian.json");
const flowNodes = JSON.parse(fs.readFileSync(flowPath, "utf8"));
const builderNode = flowNodes.find((entry) =>
  entry.type === "function" && entry.name === "Validate and build parameterized batch"
);
assert.ok(builderNode, "Node-RED batch builder function must exist");

const pointKeys = [
  "supply_air_temperature", "mixed_air_temperature", "fan_speed_feedback",
  "supply_airflow", "outdoor_airflow", "duct_static_pressure",
  "filter_differential_pressure", "cooling_valve_position",
  "outdoor_air_damper_position", "return_air_damper_position",
  "fan_run_command", "fan_speed_command", "outdoor_air_damper_command",
  "return_air_damper_command", "cooling_valve_command", "fan_proven",
  "fan_fail_to_start_alarm", "fan_failure_latched", "alarm_reset_accepted",
  "alarm_reset_rejected", "duct_pressure_loop_active",
  "supply_temperature_loop_active", "critical_sensor_fault", "operating_mode"
];

function makeSnapshot() {
  const points = {};
  for (const key of pointKeys) {
    const isBoolean = [
      "fan_run_command", "fan_proven", "fan_fail_to_start_alarm",
      "fan_failure_latched", "alarm_reset_accepted", "alarm_reset_rejected",
      "duct_pressure_loop_active", "supply_temperature_loop_active",
      "critical_sensor_fault"
    ].includes(key);
    const isEnum = key === "operating_mode";
    const unit = isBoolean ? "bool" : isEnum ? "enum" :
      key === "supply_air_temperature" ? "degF" :
      key === "mixed_air_temperature" ? "degC" :
      ["supply_airflow", "outdoor_airflow"].includes(key) ? "m3/s" :
      ["duct_static_pressure", "filter_differential_pressure"].includes(key) ? "Pa" : "%";
    points[key] = {
      value: isBoolean ? true : isEnum ? "OCCUPIED" : 42.5,
      raw_register: isEnum ? 2 : 425,
      unit,
      quality: "GOOD"
    };
  }
  return {
    equipment_id: "AHU-101",
    timestamp: "2026-12-17T10:00:00.000Z",
    snapshot_id: "test-instance:1",
    source_protocol: "Modbus TCP",
    communication: { state: "CONNECTED" },
    points
  };
}

function createFlowContext(initial = {}) {
  const values = new Map(Object.entries(initial));
  return {
    values,
    get(key) { return values.get(key); },
    set(key, value) { values.set(key, value); }
  };
}

function executeBuilder(snapshot, options = {}) {
  const flow = options.flow || createFlowContext();
  const msg = {
    statusCode: options.statusCode === undefined ? 200 : options.statusCode,
    payload: snapshot
  };
  const fn = vm.runInNewContext("(function (msg, flow, node) {\n" + builderNode.func + "\n})");
  const result = fn(msg, flow, { warn() {} });
  return { result, flow, msg };
}

test("builds one parameterized 24-point insert batch", () => {
  const snapshot = makeSnapshot();
  snapshot.points.fan_speed_feedback.quality = "STALE";
  const { result, flow } = executeBuilder(snapshot);
  const dbMessage = result[0];

  assert.ok(dbMessage);
  assert.equal(result[1], null);
  assert.equal(dbMessage.params.length, 24 * 7);
  assert.match(dbMessage.query, /INSERT INTO public\.point_history/);
  assert.match(dbMessage.query, /WHERE NOT EXISTS/);
  assert.match(dbMessage.query, /RETURNING equipment_id, point_name/);
  assert.equal((dbMessage.query.match(/\$\d+/g) || []).length, 24 * 7);
  assert.equal(dbMessage.params[2], "supply_air_temperature");
  assert.equal(dbMessage.params[10 * 7 + 2], "fan_run_command");
  assert.equal(dbMessage.params[10 * 7 + 3], 1);
  assert.equal(dbMessage.params[23 * 7 + 2], "operating_mode");
  assert.equal(dbMessage.params[23 * 7 + 3], 2);
  assert.equal(dbMessage.params[2 * 7 + 5], "STALE");
  assert.equal(flow.get("ahu24_inflight_snapshot_id"), "test-instance:1");
});

test("skips null points without fabricating zero values", () => {
  const snapshot = makeSnapshot();
  snapshot.points.filter_differential_pressure.value = null;
  snapshot.points.filter_differential_pressure.quality = "SENSOR_FAULT";
  const { result } = executeBuilder(snapshot);

  assert.ok(result[0]);
  assert.equal(result[0].params.length, 23 * 7);
  assert.equal(result[0]._ahu24.skippedPoints, 1);
  assert.equal(result[0].params.includes("filter_differential_pressure"), false);
});

test("does not create a database batch while Modbus communication is lost", () => {
  const snapshot = makeSnapshot();
  snapshot.communication.state = "DISCONNECTED";
  const { result, flow } = executeBuilder(snapshot);

  assert.equal(result[0], null);
  assert.match(result[1].payload.reason, /contract validation/);
  assert.equal(flow.get("ahu24_inflight_snapshot_id"), undefined);
});

test("does not process a snapshot already committed or in flight", () => {
  const snapshot = makeSnapshot();
  const committed = createFlowContext({
    ahu24_last_committed_snapshot_id: snapshot.snapshot_id
  });
  const first = executeBuilder(snapshot, { flow: committed });
  assert.equal(first.result[0], null);
  assert.match(first.result[1].payload.reason, /already committed/);

  const inFlight = createFlowContext({
    ahu24_inflight_snapshot_id: "another-instance:99"
  });
  const second = executeBuilder(snapshot, { flow: inFlight });
  assert.equal(second.result[0], null);
  assert.equal(second.result[1], null, "in-flight polls are silently suppressed");
});

test("treats HTTP 503 as not ready and does not write", () => {
  const { result, flow } = executeBuilder({ error: "Telemetry not available" }, {
    statusCode: 503
  });
  assert.equal(result[0], null);
  assert.match(result[1].payload.reason, /HTTP 503/);
  assert.equal(flow.get("ahu24_inflight_snapshot_id"), undefined);
});

test("uses the raw numeric operating-mode register and rejects malformed timestamps", () => {
  const snapshot = makeSnapshot();
  snapshot.timestamp = "not-a-timestamp";
  const { result } = executeBuilder(snapshot);
  assert.equal(result[0], null);
  assert.match(result[1].payload.reason, /contract validation/);
});


test("releases the in-flight lock on database errors even when custom message metadata is missing", () => {
  const errorNode = flowNodes.find((entry) =>
    entry.type === "function" && entry.name === "Release in-flight snapshot after database error"
  );
  assert.ok(errorNode, "database error handler must exist");

  const flow = createFlowContext({
    ahu24_inflight_snapshot_id: "test-instance:630"
  });
  const fn = vm.runInNewContext("(function (msg, flow) {\\n" + errorNode.func + "\\n})");
  const msg = {
    error: { message: "password authentication failed for user postgres" }
    // Deliberately omit msg._ahu24 to simulate an error path that drops it.
  };
  const result = fn(msg, flow);

  assert.equal(flow.get("ahu24_inflight_snapshot_id"), null);
  assert.equal(result.payload.event, "AHU-101 historian database error");
  assert.equal(result.payload.snapshot_id, "test-instance:630");
  assert.equal(result.payload.released_in_flight_snapshot_id, "test-instance:630");
  assert.match(result.payload.error, /password authentication failed/);
});
