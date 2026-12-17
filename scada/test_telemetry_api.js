"use strict";

const assert = require("node:assert/strict");
const net = require("node:net");
const { spawn } = require("node:child_process");
const path = require("node:path");
const test = require("node:test");

async function listenOnEphemeralPort(server) {
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(0, "127.0.0.1", resolve);
  });
  return server.address().port;
}

async function unusedPort() {
  const server = net.createServer();
  const port = await listenOnEphemeralPort(server);
  await new Promise((resolve) => server.close(resolve));
  return port;
}

function createModbusResponse(request) {
  const quantity = request.readUInt16BE(10);
  const byteCount = quantity * 2;
  const response = Buffer.alloc(9 + byteCount);
  request.copy(response, 0, 0, 2);
  response.writeUInt16BE(0, 2);
  response.writeUInt16BE(3 + byteCount, 4);
  response.writeUInt8(request.readUInt8(6), 6);
  response.writeUInt8(0x04, 7);
  response.writeUInt8(byteCount, 8);

  const registers = Array(quantity).fill(0);
  registers[0] = 572;
  registers[1] = 0xff6a;
  registers[10] = 1;
  registers[15] = 1;
  registers[23] = 2;
  registers[24] = 0;
  registers.forEach((value, index) => {
    response.writeUInt16BE(value, 9 + index * 2);
  });
  return response;
}

test("read-only telemetry API publishes a decoded 24-point snapshot", async (t) => {
  const modbusPort = await unusedPort();
  const scadaPort = await unusedPort();
  const modbusServer = net.createServer((socket) => {
    let receiveBuffer = Buffer.alloc(0);

    socket.on("error", (error) => {
      console.error("[Mock Modbus socket error]", error);
    });

    socket.on("close", (hadError) => {
      console.error("[Mock Modbus socket closed]", { hadError });
    });

    socket.on("data", (chunk) => {
      receiveBuffer = Buffer.concat([receiveBuffer, chunk]);
      while (receiveBuffer.length >= 7) {
        const mbapLength = receiveBuffer.readUInt16BE(4);
        const frameLength = 6 + mbapLength;
        if (receiveBuffer.length < frameLength) return;
        const request = receiveBuffer.subarray(0, frameLength);
        receiveBuffer = receiveBuffer.subarray(frameLength);
        if (request.length === 12 && request.readUInt8(7) === 0x04) {
          socket.write(createModbusResponse(request));
        } else {
          console.error("[Mock Modbus unexpected request]", {
            length: request.length,
            transactionId: request.readUInt16BE(0),
            protocolId: request.readUInt16BE(2),
            mbapLength: request.readUInt16BE(4),
            unitId: request.readUInt8(6),
            functionCode: request.readUInt8(7),
            hex: request.toString("hex")
          });

          socket.destroy();
          return;
        }
      }
    });
  });
  await new Promise((resolve, reject) => {
    modbusServer.once("error", reject);
    modbusServer.listen(modbusPort, "127.0.0.1", resolve);
  });

  const child = spawn(process.execPath, [path.join(__dirname, "server.js")], {
    cwd: path.resolve(__dirname, ".."),
    env: {
      ...process.env,
      SCADA_HOST: "127.0.0.1",
      SCADA_PORT: String(scadaPort),
      MODBUS_HOST: "127.0.0.1",
      MODBUS_PORT: String(modbusPort),
      MODBUS_POLL_INTERVAL_MS: "1000",
      MODBUS_TIMEOUT_MS: "1000"
    },
    stdio: ["ignore", "pipe", "pipe"]
  });

  child.stdout.on("data", (data) => {
    console.log("[SCADA stdout]", data.toString().trim());
  });

  child.stderr.on("data", (data) => {
    console.error("[SCADA stderr]", data.toString().trim());
  });

  child.on("exit", (code, signal) => {
    console.error("[SCADA exit]", { code, signal });
  });

  t.after(async () => {
    if (child.exitCode === null) {
      const exited = new Promise((resolve) => child.once("exit", resolve));
      child.kill("SIGTERM");
      await Promise.race([
        exited,
        new Promise((resolve) => setTimeout(resolve, 2000))
      ]);
    }
    if (modbusServer.listening) {
      await new Promise((resolve) => modbusServer.close(resolve));
    }
  });

  const url = "http://127.0.0.1:" + scadaPort + "/api/telemetry";
  let response;
  for (let attempt = 0; attempt < 50; attempt += 1) {
    if (child.exitCode !== null) {
      throw new Error("SCADA child process exited before API became ready");
    }
    try {
      response = await fetch(url);
      if (response.status === 200) break;
    } catch {
      // The HTTP listener may not have started yet.
    }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }

  assert.ok(response, "SCADA API should respond");
  assert.equal(response.status, 200);
  const snapshot = await response.json();
  assert.equal(snapshot.equipment_id, "AHU-101");
  assert.equal(snapshot.communication.state, "CONNECTED");
  assert.equal(Object.keys(snapshot.points).length, 24);
  assert.equal(snapshot.points.supply_air_temperature.value, 57.2);
  assert.equal(snapshot.points.fan_run_command.value, true);
  assert.equal(snapshot.mode, "OCCUPIED");
  assert.match(snapshot.snapshot_id, /:/);

  const repeated = await fetch(url);
  const repeatedSnapshot = await repeated.json();
  assert.equal(repeatedSnapshot.snapshot_id, snapshot.snapshot_id);

  const rejectedMethod = await fetch(url, { method: "POST" });
  assert.equal(rejectedMethod.status, 405);
  assert.equal(rejectedMethod.headers.get("allow"), "GET");
});
