"use strict";

const assert = require("node:assert/strict");
const net = require("node:net");
const test = require("node:test");
const { ModbusTcpClient } = require("./modbus_tcp_client");

async function withMockServer(responseFactory, run) {
  const server = net.createServer((socket) => {
    socket.on("data", (request) => socket.write(responseFactory(request)));
  });
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const address = server.address();
  const client = new ModbusTcpClient({
    host: "127.0.0.1", port: address.port, unitId: 1, timeoutMs: 1000
  });

  try {
    await client.connect();
    await run(client);
  } finally {
    client.close();
    await new Promise((resolve) => server.close(resolve));
  }
}

function successResponse(request, registerValue) {
  const response = Buffer.alloc(11);
  request.copy(response, 0, 0, 2);
  response.writeUInt16BE(0, 2);
  response.writeUInt16BE(5, 4);
  response.writeUInt8(request.readUInt8(6), 6);
  response.writeUInt8(0x04, 7);
  response.writeUInt8(2, 8);
  response.writeUInt16BE(registerValue, 9);
  return response;
}

function registerBlockResponse(request, values) {
  const byteCount = values.length * 2;
  const response = Buffer.alloc(9 + byteCount);
  request.copy(response, 0, 0, 2);
  response.writeUInt16BE(0, 2);
  response.writeUInt16BE(3 + byteCount, 4);
  response.writeUInt8(request.readUInt8(6), 6);
  response.writeUInt8(0x04, 7);
  response.writeUInt8(byteCount, 8);
  values.forEach((value, index) => response.writeUInt16BE(value, 9 + index * 2));
  return response;
}

function exceptionResponse(request, exceptionCode) {
  const response = Buffer.alloc(9);
  request.copy(response, 0, 0, 2);
  response.writeUInt16BE(0, 2);
  response.writeUInt16BE(3, 4);
  response.writeUInt8(request.readUInt8(6), 6);
  response.writeUInt8(0x84, 7);
  response.writeUInt8(exceptionCode, 8);
  return response;
}

test("reads one FC04 input register using Modbus TCP", async () => {
  await withMockServer(
    (request) => successResponse(request, 570),
    async (client) => {
      assert.deepEqual(await client.readInputRegisters(0, 1), [570]);
    }
  );
});

test("reads the complete 48-register AHU block in one FC04 request", async () => {
  const expected = Array.from({ length: 48 }, (_, index) => index * 10);
  let requestDetails;
  await withMockServer(
    (request) => {
      requestDetails = {
        functionCode: request.readUInt8(7),
        address: request.readUInt16BE(8),
        quantity: request.readUInt16BE(10)
      };
      return registerBlockResponse(request, expected);
    },
    async (client) => {
      const actual = await client.readInputRegisters(0, 48);
      assert.deepEqual(actual, expected);
      assert.deepEqual(requestDetails, { functionCode: 0x04, address: 0, quantity: 48 });
    }
  );
});

test("reports a Modbus exception response", async () => {
  await withMockServer(
    (request) => exceptionResponse(request, 2),
    async (client) => {
      await assert.rejects(client.readInputRegisters(0, 1), /FC04 exception code 2/);
    }
  );
});

test("rejects an invalid register quantity before sending", async () => {
  const client = new ModbusTcpClient();
  await assert.rejects(client.readInputRegisters(0, 126), /quantity must be 1\.\.125/);
});
