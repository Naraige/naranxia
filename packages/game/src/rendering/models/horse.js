import { bxc, newG, toGeo } from "../geometry.js";
import { drawTheme, thp, ths } from "../../ui/kingdom-theme.js";

/* ---- the horse (#121 the King's mount, #132 riders) ----
   Built the way the men are: boxes on the grid of the Minecraft model (1 voxel = .05 tile, the horse of that game for its proportions:
   barrel 10 x 10 x 22, legs 11 tall, stepped neck, long head), a body and one leg geometry so the four legs swing. Three looks (the
   King chooses on a board): 0 bay horse with a leather saddle and a blanket in the colours of the kingdom, 1 war horse under a
   caparison in those colours with an iron chanfron, 2 white horse with gold tack and a plume. Forward is +z, like the men. */
const VX = 0.05;
export const HORSE_LOOK = { v: 0 };
/* where things are, in voxels: the height of the back (the rider sits there) and the four hips */
export const HORSE = { back: 21, hip: 11, legs: [-3.2, 3.2], lz: [8.3, -8.3] };
const COAT = [
  { c: "#7a4a2a", d: "#5e3820", m: "#241610", sock: "#e8e2d4", hoof: "#2a2019", nose: "#3a2418" },
  { c: "#4a3a30", d: "#382b23", m: "#17110d", sock: null, hoof: "#1c1613", nose: "#2a201b" },
  { c: "#ebe7dc", d: "#d2ccbd", m: "#c9c2b0", sock: null, hoof: "#6a6258", nose: "#b9a79a" },
];
const CACHE = {};

export function horseGeo(v) {
  v = v == null ? HORSE_LOOK.v : v;
  const key = v + "|" + drawTheme().c;
  if (CACHE[key]) return CACHE[key];
  const K = COAT[v],
    P1 = thp(),
    P2 = ths(),
    G = newG(),
    LG = newG(),
    b = (g, cx, y, cz, w, h, d, c) => bxc(g, cx * VX, y * VX, cz * VX, w * VX, h * VX, d * VX, c);
  /* barrel, chest and croup */
  b(G, 0, 11, 0, 10, 10, 22, K.c);
  b(G, 0, 11.6, 0, 10.4, 3, 18, K.d);
  /* neck, stepped forward and up, and the mane along it */
  b(G, 0, 17, 10, 4.6, 8, 6, K.c);
  b(G, 0, 22, 12.4, 4.2, 7, 5, K.c);
  b(G, 0, 19, 7.2, 1.6, 11, 1.8, K.m);
  b(G, 0, 28, 10.4, 1.6, 3.4, 2.2, K.m);
  /* head: skull, muzzle, ears, eyes */
  b(G, 0, 26, 16.2, 6, 6, 7, K.c);
  b(G, 0, 25.6, 21, 4.6, 4.6, 4.4, K.c);
  b(G, 0, 25.6, 23, 4.7, 2.2, 0.8, K.nose);
  for (const s of [-1, 1]) {
    b(G, s * 1.9, 32, 13.6, 1.3, 2.6, 1.1, K.c);
    b(G, s * 3.02, 29.2, 17.4, 0.3, 1.3, 1.3, "#0e0c0c");
  }
  /* tail */
  b(G, 0, 15, -11.6, 2.4, 6, 1.8, K.m);
  b(G, 0, 9, -12.6, 2.8, 7, 2, K.m);
  if (v === 0) {
    b(G, 0, 28.6, 19.8, 1.6, 3.2, 0.5, "#efe9dc");
    /* blanket in the colours of the kingdom, leather saddle with a cantle, girth, reins */
    b(G, 0, 21, -1, 10.8, 0.7, 10, P1);
    b(G, 0, 20.4, -1, 11, 0.7, 10.4, P2);
    b(G, 0, 21.7, -1, 7.6, 1.2, 7.6, "#6a4424");
    b(G, 0, 22.9, -4.6, 7.6, 1.6, 1.4, "#553519");
    b(G, 0, 22.9, 2.4, 5, 1.2, 1.2, "#553519");
    b(G, 0, 10.8, -1, 10.6, 10.4, 1.4, "#553519");
  } else if (v === 1) {
    /* the caparison: cloth over the barrel that hangs to the knees, a band of the second colour at its hem, the chest covered */
    b(G, 0, 6, -1, 11.6, 15.6, 21, P1);
    b(G, 0, 6, -1, 11.8, 2, 21.2, P2);
    b(G, 0, 12.5, 10.2, 11.6, 9.1, 2.6, P1);
    b(G, 0, 16, 10.6, 6, 9, 5.6, P1);
    b(G, 0, 16, 10.7, 6.2, 1.4, 5.8, P2);
    /* iron chanfron on the face, saddle with a high cantle */
    b(G, 0, 28.4, 18, 4.4, 3.8, 6.4, "#aeb4bf");
    b(G, 0, 31.6, 16.4, 1.4, 1.6, 1.4, "#8a909c");
    b(G, 0, 21.7, -1, 7.6, 1.2, 7.6, "#3a2a1c");
    b(G, 0, 22.9, -4.8, 7.8, 2.6, 1.4, "#2c2016");
    b(G, 0, 22.9, 2.6, 5.4, 1.8, 1.2, "#2c2016");
  } else {
    /* gold tack: blanket of the kingdom edged with gold, white leather saddle, gold browband and a plume of the kingdom */
    b(G, 0, 21, -1, 11.2, 0.7, 11.4, "#ffd23c");
    b(G, 0, 21.1, -1, 10.6, 0.7, 10.4, P1);
    b(G, 0, 21.8, -1, 7.6, 1.2, 7.6, "#f4efe2");
    b(G, 0, 23, -4.6, 7.6, 1.6, 1.4, "#ffd23c");
    b(G, 0, 23, 2.4, 5, 1.2, 1.2, "#ffd23c");
    b(G, 0, 30.4, 15.6, 6.3, 0.9, 1, "#ffd23c");
    b(G, 0, 25.2, 19.4, 4.9, 0.8, 0.9, "#ffd23c");
    b(G, 0, 32, 15.8, 1.2, 3.4, 1.2, P1);
    b(G, 0, 16.4, 9.6, 10.6, 1.4, 1.2, "#ffd23c");
  }
  /* reins from the bit to the saddle bow */
  if (v !== 1) for (const s of [-1, 1]) b(G, s * 2.9, 24.4, 10.6, 0.4, 0.5, 17, v === 2 ? "#ffd23c" : "#3a2414");
  /* one leg, hung from its hip (y = 0 at the hip): thigh, cannon, hoof */
  b(LG, 0, -6, 0, 3.6, 6, 3.6, K.c);
  b(LG, 0, -9.4, 0, 3.1, 3.4, 3.1, K.sock || K.c);
  b(LG, 0, -11, 0, 3.5, 1.6, 3.5, K.hoof);
  return (CACHE[key] = { body: toGeo(G), leg: toGeo(LG) });
}
