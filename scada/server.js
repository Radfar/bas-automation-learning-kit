"use strict";

const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const { ModbusTcpClient } = require("./modbus_tcp_client");

const HOST = process.env.SCADA_HOST || "127.0.0.1";
const PORT = Number(process.env.SCADA_PORT || 3000);
const MODBUS_HOST = process.env.MODBUS_HOST || "127.0.0.1";
const MODBUS_PORT = Number(process.env.MODBUS_PORT || 5020);
const MODBUS_UNIT_ID = Number(process.env.MODBUS_UNIT_ID || 1);
const POLL_INTERVAL_MS = Number(process.env.MODBUS_POLL_INTERVAL_MS || 1000);
const MODBUS_TIMEOUT_MS = Number(process.env.MODBUS_TIMEOUT_MS || 3000);
const WEB_ROOT = path.join(__dirname, "web");

const clients = new Set();
let pollTimer = null;
let shuttingDown = false;
let connectionState = "DISCONNECTED";
let lastError = "Waiting for Modbus TCP server";
let lastSuccessfulRead = null;
let latestSnapshot = null;

const modbus = new ModbusTcpClient({
  host: MODBUS_HOST,
  port: MODBUS_PORT,
  unitId: MODBUS_UNIT_ID,
  timeoutMs: MODBUS_TIMEOUT_MS
});

const pointDefinitions = {
  fan_run_command: ["bool", "BO / DDC output"],
  fan_speed_command: ["%", "AO / DDC output"],
  fan_speed_feedback: ["%", "Feedback / process"],
  fan_proven: ["bool", "Derived DDC status"],
  duct_static_pressure: ["Pa", "AI / measurement"],
  supply_air_temperature: ["degF", "AI / Modbus input register"],
  cooling_valve_command: ["%", "AO / DDC output"],
  cooling_valve_position: ["%", "Feedback / process"],
  outdoor_air_damper_command: ["%", "AO / DDC output"],
  outdoor_air_damper_position: ["%", "Feedback / process"],
  return_air_damper_command: ["%", "AO / DDC output"],
  return_air_damper_position: ["%", "Feedback / process"],
  supply_airflow: ["m3/s", "AI / process model"],
  outdoor_airflow: ["m3/s", "AI / process model"],
  filter_differential_pressure: ["Pa", "AI / process model"],
  mixed_air_temperature: ["degC", "AI / process model"]
};

function createPoints() {
  return Object.fromEntries(
    Object.entries(pointDefinitions).map(([name, [unit]]) => [
      name, { value: null, unit, quality: "NOT_MAPPED" }
    ])
  );
}

function createSnapshot() {
  return {
    equipment_id: "AHU-101",
    timestamp: new Date().toISOString(),
    source_protocol: "Modbus TCP",
    communication: {
      state: connectionState,
      host: MODBUS_HOST,
      port: MODBUS_PORT,
      unit_id: MODBUS_UNIT_ID,
      last_successful_read: lastSuccessfulRead,
      error: lastError
    },
    quality: "STALE",
    mode: "NOT MAPPED",
    blocking_reason: "The current Modbus register map exposes supply-air temperature only.",
    alarms: { fan_fail_to_start: null, critical_sensor_fault: null },
    loops: { duct_pressure: null, supply_air_temperature: null },
    points: createPoints()
  };
}

function updateSnapshotFromRegister(registerValue) {
  const snapshot = createSnapshot();
  snapshot.points.supply_air_temperature = {
    value: registerValue / 10,
    raw_register: registerValue,
    unit: "degF",
    quality: "GOOD",
    register: "FC04 offset 0"
  };
  snapshot.quality = "GOOD";
  snapshot.timestamp = new Date().toISOString();
  snapshot.communication.state = "CONNECTED";
  snapshot.communication.last_successful_read = lastSuccessfulRead;
  snapshot.communication.error = "";
  latestSnapshot = snapshot;
}

function markReadFailure(error) {
  const transportConnected = Boolean(
    modbus.connected && modbus.socket && !modbus.socket.destroyed
  );
  connectionState = transportConnected ? "CONNECTED" : "DISCONNECTED";
  lastError = error.message || String(error);
  if (!latestSnapshot) latestSnapshot = createSnapshot();

  latestSnapshot.timestamp = new Date().toISOString();
  latestSnapshot.quality = "STALE";
  latestSnapshot.communication = {
    state: connectionState,
    host: MODBUS_HOST,
    port: MODBUS_PORT,
    unit_id: MODBUS_UNIT_ID,
    last_successful_read: lastSuccessfulRead,
    error: lastError
  };

  latestSnapshot.points.supply_air_temperature.quality =
    latestSnapshot.points.supply_air_temperature.value === null ? "BAD" : "STALE";
}

function broadcast(message) {
  const payload = "data: " + JSON.stringify(message) + "\n\n";
  for (const response of clients) response.write(payload);
}

function broadcastStatus() {
  broadcast({
    type: "status",
    data: {
      connection: connectionState,
      protocol: "Modbus TCP",
      host: MODBUS_HOST,
      port: MODBUS_PORT,
      unit_id: MODBUS_UNIT_ID,
      last_successful_read: lastSuccessfulRead,
      error: lastError
    }
  });
}

function sendJson(response, status, value) {
  response.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store"
  });
  response.end(JSON.stringify(value));
}

const MIME = {
  ".html": "text/html; charset=utf-8",
  ".css": "text/css; charset=utf-8",
  ".js": "text/javascript; charset=utf-8",
  ".svg": "image/svg+xml"
};

const server = http.createServer((request, response) => {
  const url = new URL(request.url, "http://" + request.headers.host);

  if (url.pathname === "/api/status") {
    return sendJson(response, 200, {
      connection: connectionState,
      protocol: "Modbus TCP",
      host: MODBUS_HOST,
      port: MODBUS_PORT,
      unit_id: MODBUS_UNIT_ID,
      last_successful_read: lastSuccessfulRead,
      error: lastError,
      hasTelemetry: Boolean(latestSnapshot)
    });
  }

  if (url.pathname === "/api/stream") {
    response.writeHead(200, {
      "Content-Type": "text/event-stream",
      "Cache-Control": "no-cache",
      Connection: "keep-alive",
      "X-Accel-Buffering": "no"
    });
    response.write("retry: 2000\n\n");
    clients.add(response);
    response.write("data: " + JSON.stringify({
      type: "status",
      data: {
        connection: connectionState,
        protocol: "Modbus TCP",
        host: MODBUS_HOST,
        port: MODBUS_PORT,
        unit_id: MODBUS_UNIT_ID,
        last_successful_read: lastSuccessfulRead,
        error: lastError
      }
    }) + "\n\n");
    if (latestSnapshot) {
      response.write("data: " + JSON.stringify({
        type: "telemetry", data: latestSnapshot
      }) + "\n\n");
    }
    request.on("close", () => clients.delete(response));
    return;
  }

  const requested = url.pathname === "/" ? "/index.html" : decodeURIComponent(url.pathname);
  const filePath = path.resolve(WEB_ROOT, "." + requested);
  if (!filePath.startsWith(WEB_ROOT + path.sep) &&
      filePath !== path.join(WEB_ROOT, "index.html")) {
    return sendJson(response, 403, { error: "Forbidden" });
  }

  fs.readFile(filePath, (error, content) => {
    if (error) return sendJson(response, 404, { error: "Not found" });
    response.writeHead(200, {
      "Content-Type": MIME[path.extname(filePath)] || "application/octet-stream",
      "Cache-Control": "no-store"
    });
    response.end(content);
  });
});

async function pollModbus() {
  if (shuttingDown) return;

  try {
    await modbus.connect();
    const registers = await modbus.readInputRegisters(0, 1);
    if (!Array.isArray(registers) || registers.length !== 1) {
      throw new Error("Unexpected FC04 response: expected one input register");
    }

    lastSuccessfulRead = new Date().toISOString();
    connectionState = "CONNECTED";
    lastError = "";
    updateSnapshotFromRegister(registers[0]);
    broadcastStatus();
    broadcast({ type: "telemetry", data: latestSnapshot });
    console.log(
      "MODBUS GOOD | AHU-101 supply_air_temperature=" +
      (registers[0] / 10).toFixed(1) + " degF | raw=" + registers[0]
    );
  } catch (error) {
    markReadFailure(error);
    broadcastStatus();
    broadcast({ type: "telemetry", data: latestSnapshot });
    console.error("MODBUS " + connectionState + " | " + lastError);
  }

  if (!shuttingDown) pollTimer = setTimeout(pollModbus, POLL_INTERVAL_MS);
}

modbus.on("connect", () => {
  console.log("Modbus TCP connected: " + MODBUS_HOST + ":" + MODBUS_PORT);
});
modbus.on("disconnect", (error) => {
  if (shuttingDown) return;
  connectionState = "DISCONNECTED";
  lastError = error.message;
  broadcastStatus();
});

server.listen(PORT, HOST, () => {
  console.log("AHU-101 Node.js SCADA available at http://" + HOST + ":" + PORT);
  console.log(
    "Modbus TCP target: " + MODBUS_HOST + ":" + MODBUS_PORT +
    " | Unit ID " + MODBUS_UNIT_ID + " | FC04 offset 0, quantity 1"
  );
  console.log("Read-only SCADA. Waiting for Modbus data...");
  pollModbus();
});

function shutdown() {
  if (shuttingDown) return;
  shuttingDown = true;
  if (pollTimer) clearTimeout(pollTimer);
  modbus.close();
  for (const response of clients) response.end();
  server.close(() => process.exit(0));
}
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
