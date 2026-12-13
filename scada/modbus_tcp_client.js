"use strict";

const net = require("node:net");
const { EventEmitter } = require("node:events");

class ModbusTcpClient extends EventEmitter {
  constructor({ host = "127.0.0.1", port = 5020, unitId = 1, timeoutMs = 3000 } = {}) {
    super();
    this.host = host;
    this.port = port;
    this.unitId = unitId;
    this.timeoutMs = timeoutMs;
    this.socket = null;
    this.connected = false;
    this.connectPromise = null;
    this.receiveBuffer = Buffer.alloc(0);
    this.nextTransactionId = 1;
    this.pendingRequest = null;
  }

  connect() {
    if (this.connected && this.socket && !this.socket.destroyed) return Promise.resolve();
    if (this.connectPromise) return this.connectPromise;

    this.connectPromise = new Promise((resolve, reject) => {
      let settled = false;
      const socket = net.createConnection({ host: this.host, port: this.port });
      this.socket = socket;
      this.receiveBuffer = Buffer.alloc(0);

      const fail = (error) => {
        if (settled) return;
        settled = true;
        clearTimeout(connectTimer);
        this.connectPromise = null;
        reject(error);
      };

      const connectTimer = setTimeout(() => {
        socket.destroy();
        fail(new Error("Modbus TCP connection timed out at " + this.host + ":" + this.port));
      }, this.timeoutMs);

      socket.once("connect", () => {
        if (settled) return;
        settled = true;
        clearTimeout(connectTimer);
        this.connected = true;
        this.connectPromise = null;
        this.emit("connect");
        resolve();
      });
      socket.on("data", (chunk) => this.handleData(chunk));
      socket.on("error", (error) => {
        fail(error);
        this.handleDisconnect(error, socket);
      });
      socket.on("close", () =>
        this.handleDisconnect(new Error("Modbus TCP connection closed"), socket));
    });

    return this.connectPromise;
  }

  handleDisconnect(error, sourceSocket = null) {
    if (sourceSocket && this.socket !== sourceSocket) return;
    const wasConnected = this.connected;
    this.connected = false;
    this.socket = null;
    this.receiveBuffer = Buffer.alloc(0);

    if (this.pendingRequest) {
      clearTimeout(this.pendingRequest.timer);
      const pending = this.pendingRequest;
      this.pendingRequest = null;
      pending.reject(error);
    }
    if (wasConnected) this.emit("disconnect", error);
  }

  readInputRegisters(address, quantity = 1) {
    if (!Number.isInteger(address) || address < 0 || address > 65535) {
      return Promise.reject(new RangeError("Register address must be 0..65535"));
    }
    if (!Number.isInteger(quantity) || quantity < 1 || quantity > 125) {
      return Promise.reject(new RangeError("Register quantity must be 1..125"));
    }
    if (!this.connected || !this.socket || this.socket.destroyed) {
      return Promise.reject(new Error("Modbus TCP client is not connected"));
    }
    if (this.pendingRequest) {
      return Promise.reject(new Error("A Modbus request is already in progress"));
    }

    const transactionId = this.nextTransactionId;
    this.nextTransactionId = (this.nextTransactionId + 1) & 0xffff;
    const request = Buffer.alloc(12);
    request.writeUInt16BE(transactionId, 0);
    request.writeUInt16BE(0, 2);
    request.writeUInt16BE(6, 4);
    request.writeUInt8(this.unitId, 6);
    request.writeUInt8(0x04, 7);
    request.writeUInt16BE(address, 8);
    request.writeUInt16BE(quantity, 10);

    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => {
        if (!this.pendingRequest || this.pendingRequest.transactionId !== transactionId) return;
        this.pendingRequest = null;
        reject(new Error("Modbus FC04 response timed out"));
        if (this.socket) this.socket.destroy();
      }, this.timeoutMs);

      this.pendingRequest = { transactionId, quantity, resolve, reject, timer };
      this.socket.write(request, (error) => {
        if (!error) return;
        if (this.pendingRequest && this.pendingRequest.transactionId === transactionId) {
          clearTimeout(timer);
          this.pendingRequest = null;
          reject(error);
        }
        if (this.socket) this.socket.destroy();
      });
    });
  }

  handleData(chunk) {
    this.receiveBuffer = Buffer.concat([this.receiveBuffer, chunk]);
    while (this.receiveBuffer.length >= 7) {
      const protocolId = this.receiveBuffer.readUInt16BE(2);
      const length = this.receiveBuffer.readUInt16BE(4);
      if (protocolId !== 0 || length < 2 || length > 254) {
        const error = new Error("Invalid Modbus TCP MBAP header");
        this.emit("protocolError", error);
        if (this.socket) this.socket.destroy();
        return;
      }

      const frameLength = 6 + length;
      if (this.receiveBuffer.length < frameLength) return;
      const frame = this.receiveBuffer.subarray(0, frameLength);
      this.receiveBuffer = this.receiveBuffer.subarray(frameLength);
      this.handleFrame(frame);
    }
  }

  handleFrame(frame) {
    const pending = this.pendingRequest;
    if (!pending) return;

    const transactionId = frame.readUInt16BE(0);
    if (transactionId !== pending.transactionId) {
      const error = new Error("Unexpected Modbus transaction identifier");
      clearTimeout(pending.timer);
      this.pendingRequest = null;
      pending.reject(error);
      if (this.socket) this.socket.destroy();
      return;
    }

    const unitId = frame.readUInt8(6);
    const functionCode = frame.readUInt8(7);
    if (unitId !== this.unitId) {
      const error = new Error("Unexpected Modbus Unit ID: " + unitId);
      clearTimeout(pending.timer);
      this.pendingRequest = null;
      pending.reject(error);
      if (this.socket) this.socket.destroy();
      return;
    }

    clearTimeout(pending.timer);
    this.pendingRequest = null;

    if (functionCode === 0x84) {
      if (frame.length !== 9) {
        pending.reject(new Error("Malformed Modbus exception response"));
      } else {
        pending.reject(new Error(
          "Modbus exception response: FC04 exception code " + frame.readUInt8(8)
        ));
      }
      return;
    }
    if (functionCode !== 0x04) {
      pending.reject(new Error("Unexpected Modbus function code: " + functionCode));
      return;
    }

    if (frame.length < 9) {
      pending.reject(new Error("Malformed FC04 response"));
      return;
    }
    const byteCount = frame.readUInt8(8);
    if (byteCount !== pending.quantity * 2 || frame.length !== 9 + byteCount) {
      pending.reject(new Error("Invalid FC04 response byte count"));
      return;
    }

    const registers = [];
    for (let offset = 0; offset < byteCount; offset += 2) {
      registers.push(frame.readUInt16BE(9 + offset));
    }
    pending.resolve(registers);
  }

  close() {
    if (this.socket && !this.socket.destroyed) {
      this.socket.destroy();
    } else {
      this.handleDisconnect(new Error("Modbus TCP client closed"));
    }
  }
}

module.exports = { ModbusTcpClient };
