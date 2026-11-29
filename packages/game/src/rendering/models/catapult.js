import { bxc, newG, toGeo } from "../geometry.js";
import { drawTheme, thp } from "../../ui/kingdom-theme.js";

/* ---- the wall catapult (#179): a light engine set on a wall piece ----
   Boxes, in tiles, its middle on the origin, throwing towards +z. Two looks (the King chooses on a board, CATA_LOOK): 0 a timber
   mangonel, its arm lying back with a bucket and a stone, rope on the windlass; 1 the same engine bound in iron behind a mantlet in the
   colours of the kingdom. */
export const CATA_LOOK = { v: 0 };
const CACHE = {};
export function catapultGeo(v) {
  v = v == null ? CATA_LOOK.v : v;
  const key = v + "|" + drawTheme().c;
  if (CACHE[key]) return CACHE[key];
  const G = newG(),
    W = v ? "#5a4028" : "#8a6238",
    D = v ? "#40301f" : "#6a4a2a",
    I = "#8a909c";
  /* the frame: two runners and three cross-beams */
  for (const s of [-1, 1]) bxc(G, s * 0.5, 0, 0, 0.2, 0.22, 2.2, W);
  for (const z of [-0.95, 0, 0.95]) bxc(G, 0, 0.06, z, 1.2, 0.18, 0.2, D);
  /* uprights, the bar the arm strikes, the windlass with its rope */
  for (const s of [-1, 1]) {
    bxc(G, s * 0.5, 0.2, 0.35, 0.18, 1.15, 0.2, W);
    bxc(G, s * 0.5, 0.2, -0.1, 0.14, 0.7, 0.14, D);
  }
  bxc(G, 0, 1.2, 0.35, 1.3, 0.2, 0.22, D);
  bxc(G, 0, 0.3, -0.85, 1.0, 0.2, 0.2, "#c9b88a");
  /* the arm is a piece of its own, hung on its axle (the origin of its geometry): it lies back to the rear with its bucket and its
     stone, and swings up to the bar when the engine throws (rendering/frame.js) */
  const A = newG();
  bxc(A, 0, -0.08, -0.75, 0.16, 0.16, 1.6, W);
  bxc(A, 0, -0.12, -1.55, 0.46, 0.14, 0.4, D);
  bxc(A, 0, 0.02, -1.55, 0.3, 0.26, 0.28, "#9a9aa0");
  if (v) {
    for (const z of [-0.95, 0.95]) bxc(G, 0, 0.05, z, 1.24, 0.2, 0.08, I);
    bxc(G, 0, 1.19, 0.35, 0.3, 0.22, 0.26, I);
    /* the mantlet: planks in the colours of the kingdom with an iron rim, an opening for the throw */
    for (const s of [-1, 1]) bxc(G, s * 0.48, 0.2, 1.12, 0.5, 1.3, 0.1, thp());
    bxc(G, 0, 1.2, 1.12, 1.5, 0.12, 0.12, I);
    bxc(G, 0, 0.2, 1.12, 1.5, 0.1, 0.12, I);
  }
  return (CACHE[key] = { base: toGeo(G), arm: toGeo(A) });
}
