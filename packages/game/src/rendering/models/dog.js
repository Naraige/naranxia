import { bxc, newG, toGeo } from "../geometry.js";
import { drawTheme, thp, ths } from "../../ui/kingdom-theme.js";

/* ---- the war dog (suggestion 57) ----
   Built like the horse (models/horse.js): boxes on the grid of the Minecraft model (1 voxel = .05 tile), a body and one leg geometry
   so the four legs swing. A brown hound with a pale chest, a leather harness with a cloth in the colours of the kingdom and an iron
   studded collar. Forward is +z, like the men. The head (with its lower jaw) and the tail are geometries of their own, hung from
   their pivots (DOG.head, DOG.jaw inside the head, DOG.tail, in voxels), so the head bobs and bites and the tail wags. */
const VX = 0.05;
export const DOG = {
  hip: 6,
  legs: [-1.8, 1.8],
  lz: [4.2, -4.2],
  head: [0, 10.4, 5.4],
  jaw: [0, 10.8, 8.9],
  tail: [0, 10.5, -5.5],
};
const CACHE = {};
export function dogGeo() {
  const key = drawTheme().c;
  if (CACHE[key]) return CACHE[key];
  const c = "#8a6644",
    d = "#5e4430",
    pale = "#dccbaa",
    P1 = thp(),
    P2 = ths(),
    G = newG(),
    LG = newG(),
    HG = newG(),
    JG = newG(),
    TG = newG(),
    b = (g, cx, y, cz, w, h, dd, k, o) =>
      bxc(
        g,
        (cx - (o ? o[0] : 0)) * VX,
        (y - (o ? o[1] : 0)) * VX,
        (cz - (o ? o[2] : 0)) * VX,
        w * VX,
        h * VX,
        dd * VX,
        k,
      ),
    H = DOG.head,
    J = DOG.jaw,
    TL = DOG.tail;
  /* body, chest ruff, belly (y is the bottom of each box) */
  b(G, 0, 6, -0.6, 5.4, 5, 11, c);
  b(G, 0, 6.2, 3.4, 6.4, 6.2, 4.4, c);
  b(G, 0, 5.7, 2.6, 4.4, 1.2, 3.6, pale);
  /* head (around its neck pivot): skull, upper muzzle, the red of the mouth seen when the jaw opens, nose, ears, eyes */
  b(HG, 0, 9.6, 7, 5, 5, 4.4, c, H);
  b(HG, 0, 10.8, 10.4, 3, 1.4, 3, pale, H);
  b(HG, 0, 10.45, 10.2, 2.5, 0.35, 2.5, "#6a1c1c", H);
  b(HG, 0, 11.3, 11.95, 1.4, 1, 0.3, "#1c1410", H);
  for (const s of [-1, 1]) {
    b(HG, s * 1.7, 14.6, 6.6, 1.4, 1.8, 1, d, H);
    b(HG, s * 2.55, 12.3, 8.6, 0.2, 0.9, 0.9, "#141010", H);
  }
  /* lower jaw (around its hinge) with two fangs */
  b(JG, 0, 9.7, 10.3, 2.8, 1.1, 2.8, "#cbb894", J);
  for (const s of [-1, 1]) b(JG, s * 0.9, 10.8, 11.3, 0.4, 0.5, 0.4, "#f4efe2", J);
  /* tail (around its root), raised in two steps */
  b(TG, 0, 9.8, -6.8, 1.4, 1.4, 2.6, d, TL);
  b(TG, 0, 10.6, -8, 1.4, 2.2, 1.4, d, TL);
  /* harness: a saddle cloth of the kingdom edged with the second colour, leather straps */
  b(G, 0, 11, -1.2, 5.8, 0.6, 6, P1);
  b(G, 0, 10.9, -1.2, 6, 0.5, 6.4, P2);
  b(G, 0, 6, 1.6, 5.7, 5.2, 0.9, "#4a301c");
  /* iron collar with studs */
  b(G, 0, 10.2, 4.9, 5.6, 1.4, 1.6, "#3a3c42");
  for (const s of [-1, 0, 1]) b(G, s * 1.8, 10.6, 5.8, 0.6, 0.6, 0.4, "#c9ced8");
  /* one leg, hung from its hip (y = 0 at the hip) */
  b(LG, 0, -5.4, 0, 1.8, 5.4, 1.8, c);
  b(LG, 0, -6, 0.2, 2, 0.9, 2.3, d);
  return (CACHE[key] = { body: toGeo(G), leg: toGeo(LG), head: toGeo(HG), jaw: toGeo(JG), tail: toGeo(TG) });
}
