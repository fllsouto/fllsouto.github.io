// Wind over crops: the pixel-art banner field (spec §6).
// Inspired by Filipe Deschamps's Doom fire algorithm playground (MIT):
// https://github.com/filipedeschamps/doom-fire-algorithm
// Pure module (no DOM, no Math.random): the live page (assets/js/banner.js) and the
// README GIF renderer (gh-portifolio/tools/banner/render.mjs) draw identical frames.

export const SETTINGS = Object.freeze({
  height: 320, pixelSize: 6, fps: 20, strength: 0.45, gustAmp: 1.7, gustWidth: 0.35,
  loopSeconds: 14, gustsPerLoop: 2, cropHeight: 0.7, density: 23, seed: 7,
});
export const LEVELS = 24;      // palette index 0 = background, 1..23 = stalk tips → base
export const GUST_TINT = 0.55; // how far a passing gust pulls a pixel toward the gust colour

export const PALETTES = Object.freeze({
  wheat: {
    light: { bg: "#fafafa", stops: ["#f1e4bd", "#d9b766", "#a67c1e", "#5b4a1c"], gust: "#fff6dc", text: "#101010" },
    dark: { bg: "#141414", stops: ["#f3dc8e", "#e0b84f", "#9c7c33", "#3a3018"], gust: "#fff6dc", text: "#f4f4f4" },
  },
});

const hex = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
export const mix = (a, b, k) => a.map((v, i) => Math.round(v + (b[i] - v) * k));

export function buildPalette(name, theme) {
  const p = PALETTES[name][theme];
  const stops = p.stops.map(hex);
  const colors = [hex(p.bg)];
  for (let i = 1; i < LEVELS; i++) {
    const pos = ((i - 1) / (LEVELS - 2)) * (stops.length - 1);
    const k = Math.floor(pos);
    colors.push(mix(stops[k], stops[Math.min(k + 1, stops.length - 1)], pos - k));
  }
  return { colors, gust: hex(p.gust), bg: p.bg, text: p.text };
}

// mulberry32: tiny seeded generator, so the field is identical on every render.
export function seededRandom(seed) {
  let a = seed | 0;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function gridSize(widthPx, s = SETTINGS) {
  return { cols: Math.ceil(widthPx / s.pixelSize), rows: Math.ceil(s.height / s.pixelSize) };
}

// Wind at horizontal position u (0 = left edge, 1 = right edge) and time t in seconds.
// Every term completes a whole number of cycles per loop, so t = loopSeconds equals t = 0.
export function wind(u, t, s = SETTINGS) {
  const p = (t / s.loopSeconds) % 1;
  const breeze = 0.35 + 0.35 * Math.sin(2 * Math.PI * (2 * u - 2 * p))
    + 0.15 * Math.sin(2 * Math.PI * (5 * u - 3 * p) + 1.3);
  const sigma = s.gustWidth;
  const center = -2 * sigma + (1 + 4 * sigma) * ((p * s.gustsPerLoop) % 1); // enters left, leaves right
  const gust = Math.exp(-(((u - center) / sigma) ** 2));
  return { force: s.strength * breeze + s.gustAmp * gust, gust };
}

export function createField(s, cols, rows) {
  const rand = seededRandom(s.seed + 1);
  const count = Math.round(((cols * s.pixelSize) / 100) * s.density);
  const stalks = [];
  for (let layer = 0; layer < 3; layer++) { // 0 = back (short, faint) … 2 = front (tall, strong)
    for (let i = 0; i < count; i++) {
      stalks.push({
        layer,
        x: rand() * cols,
        h: rows * s.cropHeight * (0.55 + 0.2 * layer + rand() * 0.25),
        lean: (rand() - 0.5) * 0.12,
        phase: rand() * Math.PI * 2,
      });
    }
  }
  return stalks;
}

const LAYER_LEVEL = [Math.floor(LEVELS * 0.35), Math.floor(LEVELS * 0.65), LEVELS - 1];

export function frame(field, t, s, cols, rows) {
  const indices = new Uint8Array(cols * rows);
  const p = (t / s.loopSeconds) % 1;
  for (const stalk of field) {
    const sway = 0.04 * Math.sin(2 * Math.PI * p * 3 + stalk.phase);
    const theta = stalk.lean + sway + (0.35 + 0.25 * stalk.layer) * wind(stalk.x / cols, t, s).force * 0.6;
    const level = LAYER_LEVEL[stalk.layer];
    const steps = Math.ceil(stalk.h * 1.5);
    for (let i = 0; i <= steps; i++) {
      const k = i / steps;
      const bend = theta * k * k; // bends more toward the tip
      const x = Math.round(stalk.x + stalk.h * k * Math.sin(bend));
      const y = Math.round(rows - 1 - stalk.h * k * Math.cos(bend));
      if (x < 0 || x >= cols || y < 0) continue;
      const value = k > 0.85 ? Math.max(1, level - 6) : level; // lighter grain head
      const at = y * cols + x;
      if (value > indices[at]) indices[at] = value;
    }
  }
  const gust = new Float32Array(cols);
  for (let c = 0; c < cols; c++) gust[c] = wind(c / cols, t, s).gust * GUST_TINT;
  return { indices, gust };
}

// tintSteps > 0 snaps the gust tint to that many steps (the GIF needs a fixed palette).
export function toRGBA({ indices, gust }, palette, cols, rows, out = new Uint8ClampedArray(cols * rows * 4), tintSteps = 0) {
  for (let col = 0; col < cols; col++) {
    let g = gust[col];
    if (tintSteps) g = (Math.round((g / GUST_TINT) * tintSteps) / tintSteps) * GUST_TINT;
    for (let row = 0; row < rows; row++) {
      const i = row * cols + col;
      const level = indices[i];
      const c = level ? mix(palette.colors[level], palette.gust, g) : palette.colors[0];
      const o = i * 4;
      out[o] = c[0]; out[o + 1] = c[1]; out[o + 2] = c[2]; out[o + 3] = 255;
    }
  }
  return out;
}
