// Live banner on the portfolio page (spec §6.5, consumer 1): draws wind-field.js frames onto
// the hero canvas, follows the colour scheme, and shows one still frame under reduced motion.
import { SETTINGS, buildPalette, createField, frame, gridSize, toRGBA } from "./wind-field.js";

const canvas = document.getElementById("banner");
if (canvas) start(canvas);

function start(canvas) {
  const ctx = canvas.getContext("2d");
  const low = document.createElement("canvas");
  const lctx = low.getContext("2d");
  const darkScheme = matchMedia("(prefers-color-scheme: dark)");
  const reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
  const paletteFor = () => buildPalette("wheat", darkScheme.matches ? "dark" : "light");
  let palette = paletteFor();
  let cols, rows, field, image;
  let t = 0;
  let last = performance.now();

  function resize() {
    ({ cols, rows } = gridSize(canvas.parentElement.clientWidth));
    canvas.width = cols * SETTINGS.pixelSize; // whole 6px cells; .hero clips the overhang
    canvas.height = rows * SETTINGS.pixelSize;
    canvas.style.width = `${canvas.width}px`;
    canvas.style.height = `${canvas.height}px`;
    low.width = cols;
    low.height = rows;
    image = lctx.createImageData(cols, rows);
    field = createField(SETTINGS, cols, rows);
  }

  function draw() {
    toRGBA(frame(field, t, SETTINGS, cols, rows), palette, cols, rows, image.data);
    lctx.putImageData(image, 0, 0);
    ctx.imageSmoothingEnabled = false;
    ctx.drawImage(low, 0, 0, canvas.width, canvas.height);
  }

  function tick(now) {
    if (reducedMotion.matches) {
      last = now;
    } else if (now - last >= 1000 / SETTINGS.fps) {
      t += (now - last) / 1000;
      last = now;
      draw();
    }
    requestAnimationFrame(tick);
  }

  darkScheme.addEventListener("change", () => { palette = paletteFor(); draw(); });
  addEventListener("resize", () => { resize(); draw(); });
  resize();
  draw();
  requestAnimationFrame(tick);
}
