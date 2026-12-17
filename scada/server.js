"use strict";

const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const { ModbusTcpClient } = require("./modbus_tcp_client");
const {
  decodeRegisters,
  createUnavailablePoints
} = require("./ahu_register_map");

const HOST = process.env.SCADA_HOST || "127.0.0.1";
const PORT = Number(process.env.SCADA_PORT || 3000);
const MODBUS_HOST = process.env.MODBUS_HOST || "127.0.0.1";
const MODBUS_PORT = Number(process.env.MODBUS_PORT || 5020);
const MODBUS_UNIT_ID = Number(process.env.MODBUS_UNIT_ID || 1);
const POLL_INTERVAL_MS = Number(process.env.MODBUS_POLL_INTERVAL_MS || 1000);
const MODBUS_TIMEOUT_MS = Number(process.env.MODBUS_TIMEOUT_MS || 3000);
const WEB_ROOT = path.join(__dirname, "web");
const REGISTER_START = 0;
const REGISTER_QUANTITY = 48;
const SCADA_INSTANCE_ID = Date.now().toString(36) + "-" + process.pid;
let snapshotSequence = 0;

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

function createSnapshot() {
  return {
    equipment_id: "AHU-101",
    timestamp: new Date().toISOString(),
    snapshot_id: null,
    source_protocol: "Modbus TCP",
    communication: {
      state: connectionState,
      host: MODBUS_HOST,
      port: MODBUS_PORT,
      unit_id: MODBUS_UNIT_ID,
      last_successful_read: lastSuccessfulRead,
      error: lastError
    },
    quality: "COMMUNICATION_LOST",
    mode: "UNKNOWN",
    alarms: {
      fan_fail_to_start: null,
      fan_failure_latched: null,
      alarm_reset_accepted: null,
      alarm_reset_rejected: null,
      critical_sensor_fault: null
    },
    loops: { duct_pressure: null, supply_air_temperature: null },
    points: createUnavailablePoints()
  };
}

function updateSnapshotFromRegisters(registers) {
  const snapshot = decodeRegisters(registers);
  snapshot.timestamp = new Date().toISOString();
  snapshot.snapshot_id = SCADA_INSTANCE_ID + ":" + (++snapshotSequence);
  snapshot.communication = {
    state: "CONNECTED",
    host: MODBUS_HOST,
    port: MODBUS_PORT,
    unit_id: MODBUS_UNIT_ID,
    last_successful_read: lastSuccessfulRead,
    error: ""
  };
  latestSnapshot = snapshot;
}

function markReadFailure(error) {
  const transportConnected = Boolean(
    modbus.connected && modbus.socket && !modbus.socket.destroyed
  );
  connectionState = transportConnected ? "CONNECTED" : "DISCONNECTED";
  lastError = error.message || String(error);
  if (!latestSnapshot) latestSnapshot = createSnapshot();

  // Keep the last successful sample timestamp and snapshot ID during read failures.
  latestSnapshot.communication = {
    state: connectionState,
    host: MODBUS_HOST,
    port: MODBUS_PORT,
    unit_id: MODBUS_UNIT_ID,
    last_successful_read: lastSuccessfulRead,
    error: lastError
  };

  if (lastSuccessfulRead) {
    for (const point of Object.values(latestSnapshot.points)) {
      if (point.value !== null && point.quality !== "DISABLED" &&
          point.quality !== "NOT_MAPPED") {
        point.source_quality = point.quality;
        point.quality = "STALE";
      }
    }
    latestSnapshot.quality = "STALE";
  } else {
    for (const point of Object.values(latestSnapshot.points)) {
      if (point.quality !== "DISABLED" && point.quality !== "NOT_MAPPED") {
        point.quality = "COMMUNICATION_LOST";
      }
    }
    latestSnapshot.quality = "COMMUNICATION_LOST";
  }
}

function broadcast(message) {
  const payload = "data: " + JSON.stringify(message) + "\n\n";
  for (const response of clients) response.write(payload);
}

function statusPayload() {
  return {
    connection: connectionState,
    protocol: "Modbus TCP",
    host: MODBUS_HOST,
    port: MODBUS_PORT,
    unit_id: MODBUS_UNIT_ID,
    last_successful_read: lastSuccessfulRead,
    error: lastError
  };
}

function broadcastStatus() {
  broadcast({ type: "status", data: statusPayload() });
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

  if (url.pathname === "/api/telemetry") {
    if (request.method !== "GET") {
      response.setHeader("Allow", "GET");
      return sendJson(response, 405, { error: "Method not allowed" });
    }
    if (!latestSnapshot || !latestSnapshot.snapshot_id) {
      return sendJson(response, 503, {
        error: "Telemetry not available",
        detail: "Waiting for the first successful Modbus acquisition"
      });
    }
    return sendJson(response, 200, latestSnapshot);
  }

  if (url.pathname === "/api/status") {
    return sendJson(response, 200, {
      ...statusPayload(),
      hasTelemetry: Boolean(lastSuccessfulRead)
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
      type: "status", data: statusPayload()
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
    const registers = await modbus.readInputRegisters(
      REGISTER_START, REGISTER_QUANTITY
    );
    if (!Array.isArray(registers) || registers.length !== REGISTER_QUANTITY) {
      throw new Error(
        "Unexpected FC04 response: expected " + REGISTER_QUANTITY + " input registers"
      );
    }

    lastSuccessfulRead = new Date().toISOString();
    connectionState = "CONNECTED";
    lastError = "";
    updateSnapshotFromRegisters(registers);
    latestSnapshot.communication.last_successful_read = lastSuccessfulRead;
    broadcastStatus();
    broadcast({ type: "telemetry", data: latestSnapshot });

    const nonGood = Object.values(latestSnapshot.points)
      .filter((point) => point.quality !== "GOOD").length;
    console.log(
      "MODBUS " + latestSnapshot.quality +
      " | AHU-101 FC04 offsets 0-47 | SAT=" +
      latestSnapshot.points.supply_air_temperature.value + " degF" +
      " | mode=" + latestSnapshot.mode +
      " | non-GOOD points=" + nonGood + "/24"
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
    " | Unit ID " + MODBUS_UNIT_ID +
    " | FC04 offset " + REGISTER_START + ", quantity " + REGISTER_QUANTITY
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
