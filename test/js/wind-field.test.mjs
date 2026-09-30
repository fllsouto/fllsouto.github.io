import { test } from "node:test";
import assert from "node:assert/strict";
import { SETTINGS, LEVELS, buildPalette, createField, frame, gridSize, toRGBA, wind } from "../../assets/js/wind-field.js";

const { cols, rows } = gridSize(1014);
const field = createField(SETTINGS, cols, rows);

test("a 1014px README banner is 169 × 54 cells", () => {
  assert.deepEqual({ cols, rows }, { cols: 169, rows: 54 });
});

test("the same seed draws the same field", () => {
  assert.deepEqual(createField(SETTINGS, cols, rows), field);
});

test("frames are deterministic", () => {
  assert.deepEqual(frame(field, 3.2, SETTINGS, cols, rows), frame(field, 3.2, SETTINGS, cols, rows));
});

test("the loop is seamless: t = loopSeconds draws exactly t = 0", () => {
  assert.deepEqual(frame(field, SETTINGS.loopSeconds, SETTINGS, cols, rows).indices, frame(field, 0, SETTINGS, cols, rows).indices);
});

test("the field moves over time", () => {
  assert.notDeepEqual(frame(field, 1, SETTINGS, cols, rows).indices, frame(field, 0, SETTINGS, cols, rows).indices);
});

test("indices stay inside the palette and the field is not empty", () => {
  const { indices } = frame(field, 5, SETTINGS, cols, rows);
  assert.ok(Math.max(...indices) < LEVELS);
  assert.ok(indices.some((v) => v > 0));
});

test("palettes have 24 colours with the background first", () => {
  assert.deepEqual(buildPalette("wheat", "light").colors[0], [250, 250, 250]);
  assert.deepEqual(buildPalette("wheat", "dark").colors[0], [20, 20, 20]);
  for (const theme of ["light", "dark"]) assert.equal(buildPalette("wheat", theme).colors.length, LEVELS);
});

test("gusts travel left to right", () => {
  const peakTime = (u) => {
    let best = -1, bestT = 0;
    for (let t = 0; t < SETTINGS.loopSeconds / SETTINGS.gustsPerLoop; t += 0.05) {
      const { gust } = wind(u, t);
      if (gust > best) { best = gust; bestT = t; }
    }
    return bestT;
  };
  assert.ok(peakTime(0.2) < peakTime(0.8));
});

test("quantized tint keeps every pixel on a fixed set of colours", () => {
  const palette = buildPalette("wheat", "light");
  const rgba = toRGBA(frame(field, 2, SETTINGS, cols, rows), palette, cols, rows, undefined, 8);
  const colours = new Set();
  for (let i = 0; i < rgba.length; i += 4) colours.add(`${rgba[i]},${rgba[i + 1]},${rgba[i + 2]}`);
  assert.ok(colours.size <= 1 + (LEVELS - 1) * 9);
});
