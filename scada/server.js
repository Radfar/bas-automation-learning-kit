"use strict";

const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const { spawn } = require("node:child_process");

const HOST = process.env.SCADA_HOST || "127.0.0.1";
const PORT = Number(process.env.SCADA_PORT || 3000);
const PYTHON = process.env.PYTHON_BIN || "python";
const WEB_ROOT = path.join(__dirname, "web");
const SIM_ROOT = path.join(__dirname, "..", "simulations", "hvac-virtual-ddc");

let latestSnapshot = null;
let simulatorState = "STARTING";
let simulatorError = "";
const clients = new Set();

const simulator = spawn(
  PYTHON,
  ["-u", "scada_stream.py", "--cycle", "0.1", "--publish-interval", "1"],
  { cwd: SIM_ROOT, stdio: ["ignore", "pipe", "pipe"], windowsHide: true }
);

let stdoutBuffer = "";
simulator.stdout.setEncoding("utf8");
simulator.stdout.on("data", (chunk) => {
  stdoutBuffer += chunk;
  const lines = stdoutBuffer.split(/\r?\n/);
  stdoutBuffer = lines.pop() || "";
  for (const line of lines) {
    if (!line.trim()) continue;
    try {
      latestSnapshot = JSON.parse(line);
      simulatorState = "RUNNING";
      simulatorError = "";
      broadcast({ type: "telemetry", data: latestSnapshot });
    } catch (error) {
      simulatorError = "Invalid telemetry JSON: " + error.message;
    }
  }
});

simulator.stderr.setEncoding("utf8");
simulator.stderr.on("data", (chunk) => {
  simulatorError = (simulatorError + chunk).slice(-2000);
});
simulator.on("error", (error) => {
  simulatorState = "ERROR";
  simulatorError = error.message;
  broadcastStatus();
});
simulator.on("exit", (code, signal) => {
  simulatorState = "STOPPED";
  simulatorError = code === 0 ? "" : "Simulator exited (code=" + code + ", signal=" + signal + ")";
  broadcastStatus();
});

function broadcast(message) {
  const payload = "data: " + JSON.stringify(message) + "\n\n";
  for (const response of clients) response.write(payload);
}

function broadcastStatus() {
  broadcast({
    type: "status",
    data: { simulator: simulatorState, error: simulatorError }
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
      simulator: simulatorState,
      error: simulatorError,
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
      data: { simulator: simulatorState, error: simulatorError }
    }) + "\n\n");
    if (latestSnapshot) {
      response.write("data: " + JSON.stringify({
        type: "telemetry",
        data: latestSnapshot
      }) + "\n\n");
    }
    request.on("close", () => clients.delete(response));
    return;
  }

  const requested = url.pathname === "/" ? "/index.html" : decodeURIComponent(url.pathname);
  const filePath = path.resolve(WEB_ROOT, "." + requested);
  if (!filePath.startsWith(WEB_ROOT + path.sep) && filePath !== path.join(WEB_ROOT, "index.html")) {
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

server.listen(PORT, HOST, () => {
  console.log("AHU-101 SCADA available at http://" + HOST + ":" + PORT);
  console.log("Read-only first slice. Press Ctrl+C to stop.");
});

function shutdown() {
  server.close();
  simulator.kill();
  for (const response of clients) response.end();
  process.exit(0);
}
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
