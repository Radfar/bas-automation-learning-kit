"use strict";

const assert = require("node:assert/strict");
const test = require("node:test");
const {
  POINT_DEFINITIONS,
  decodeRegisters,
  createUnavailablePoints
} = require("./ahu_register_map");

function nominalRegisters() {
  const registers = Array(48).fill(0);
  for (let offset = 24; offset < 48; offset += 1) registers[offset] = 0;
  registers[0] = 591;
  registers[1] = 0xff6a; // -15.0 degC
  registers[2] = 652;
  registers[3] = 1250;
  registers[4] = 420;
  registers[5] = 248;
  registers[6] = 110;
  registers[7] = 755;
  registers[8] = 650;
  registers[9] = 350;
  registers[10] = 1;
  registers[11] = 650;
  registers[12] = 800;
  registers[13] = 200;
  registers[14] = 350;
  registers[15] = 1;
  registers[16] = 0;
  registers[17] = 0;
  registers[18] = 0;
  registers[19] = 0;
  registers[20] = 1;
  registers[21] = 1;
  registers[22] = 0;
  registers[23] = 2;
  return registers;
}

test("decodes all 24 points from the 48-register FC04 block", () => {
  const snapshot = decodeRegisters(nominalRegisters());
  assert.equal(Object.keys(snapshot.points).length, 24);
  assert.equal(snapshot.quality, "GOOD");
  assert.equal(snapshot.points.supply_air_temperature.value, 59.1);
  assert.equal(snapshot.points.mixed_air_temperature.value, -15);
  assert.equal(snapshot.points.fan_speed_feedback.value, 65.2);
  assert.equal(snapshot.points.supply_airflow.value, 1.25);
  assert.equal(snapshot.points.outdoor_airflow.value, 0.42);
  assert.equal(snapshot.points.duct_static_pressure.value, 248);
  assert.equal(snapshot.points.fan_run_command.value, true);
  assert.equal(snapshot.points.duct_pressure_loop_active.value, true);
  assert.equal(snapshot.mode, "OCCUPIED");
  assert.equal(snapshot.points.supply_air_temperature.quality_register, "FC04 offset 24");
});

test("maps each companion quality code to its named point", () => {
  const registers = nominalRegisters();
  registers[24] = 1;
  registers[25] = 3;
  registers[26] = 4;
  registers[27] = 5;
  registers[28] = 2;
  registers[29] = 255;
  const snapshot = decodeRegisters(registers);
  assert.equal(snapshot.points.supply_air_temperature.quality, "STALE");
  assert.equal(snapshot.points.mixed_air_temperature.quality, "SENSOR_FAULT");
  assert.equal(snapshot.points.fan_speed_feedback.quality, "OUT_OF_RANGE");
  assert.equal(snapshot.points.supply_airflow.quality, "DISABLED");
  assert.equal(snapshot.points.supply_airflow.value, null);
  assert.equal(snapshot.points.outdoor_airflow.quality, "COMMUNICATION_LOST");
  assert.equal(snapshot.points.outdoor_airflow.value, null);
  assert.equal(snapshot.points.duct_static_pressure.quality, "NOT_MAPPED");
});

test("flags invalid boolean encoding even if source quality says GOOD", () => {
  const registers = nominalRegisters();
  registers[10] = 2;
  const snapshot = decodeRegisters(registers);
  assert.equal(snapshot.points.fan_run_command.value, null);
  assert.equal(snapshot.points.fan_run_command.quality, "OUT_OF_RANGE");
});

test("rejects incomplete or invalid register blocks", () => {
  assert.throws(() => decodeRegisters(Array(47).fill(0)), /exactly 48/);
  const invalid = nominalRegisters();
  invalid[4] = 65536;
  assert.throws(() => decodeRegisters(invalid), /UINT16/);
});

test("creates an unavailable point set without marking mapped points NOT_MAPPED", () => {
  const points = createUnavailablePoints();
  assert.equal(Object.keys(points).length, POINT_DEFINITIONS.length);
  assert.equal(points.supply_air_temperature.value, null);
  assert.equal(points.supply_air_temperature.quality, "COMMUNICATION_LOST");
  assert.equal(points.supply_air_temperature.quality_code, null);
});
