import "./stub.mjs";
import fs from "fs";
await import("/tmp/claude-0/rbx/out2.mjs");
const U = globalThis.__U; for (const f of U.init) { try { f(); } catch (e) {} }
const toS = (c) => { const v = c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; return Math.max(0, Math.min(255, Math.round(v * 255))); };
// faces: [name, normal axis, sign, uAxis, vAxis]  (images: u to the right, v downwards)
const FACES = [["Right", 0, 1, 2, 1], ["Left", 0, -1, 2, 1], ["Top", 1, 1, 0, 2], ["Bottom", 1, -1, 0, 2], ["Back", 2, 1, 0, 1], ["Front", 2, -1, 0, 1]];
function faceImages(geo) {
  const P = geo.attributes.position.array, C = geo.attributes.color.array, N = geo.attributes.normal.array;
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (let i = 0; i < P.length; i += 3) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], P[i + a]); mx[a] = Math.max(mx[a], P[i + a]); }
  const cnt = new Map();
  for (let q = 0; q < P.length / 12; q++) for (let k = 1; k < 4; k++) for (let a = 0; a < 3; a++) { const e = Math.abs(P[(q * 4 + k) * 3 + a] - P[q * 12 + a]); if (e > 4e-3) { const r = Math.round(e * 2000); cnt.set(r, (cnt.get(r) || 0) + 1); } }
  let px = 1e9;
  { let best = 0, small = [...cnt.keys()].sort((a, b) => a - b); for (const r of small) { const c = cnt.get(r); if (c > best * 1.0 && r < (small[0] * 3)) { best = c; px = r / 2000; } } if (px > 1) px = small[0] / 2000; }
  const size = [0, 1, 2].map((a) => mx[a] - mn[a]);
  const res = size.map((s) => Math.min(40, Math.max(1, Math.round(s / px))));
  const imgs = {};
  for (const [nm, ax, sg, ua, va] of FACES) {
    const W = res[ua], H = res[va];
    const pix = new Array(W * H).fill(null), dep = new Float64Array(W * H).fill(-1e9);
    for (let q = 0; q < P.length / 12; q++) {
      const v = q * 4;
      if (Math.round(N[v * 3 + ax]) !== sg) continue;
      let c = [0, 0, 0], lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
      for (let k = 0; k < 4; k++) for (let a = 0; a < 3; a++) { const p = P[(v + k) * 3 + a]; lo[a] = Math.min(lo[a], p); hi[a] = Math.max(hi[a], p); if (k === 0) {} }
      for (let k = 0; k < 4; k++) for (let a = 0; a < 3; a++) c[a] += C[(v + k) * 3 + a] / 4;
      const d = sg * lo[ax];
      const u0 = Math.round((lo[ua] - mn[ua]) / px), u1 = Math.round((hi[ua] - mn[ua]) / px);
      const v0 = Math.round((hi[va] - mn[va]) / px), v1 = Math.round((lo[va] - mn[va]) / px);
      for (let u = Math.max(0, u0); u < Math.min(W, Math.max(u1, u0 + 1)); u++) for (let w = 0; w < H; w++) {
        // v image row: top row = highest coordinate for vertical faces, for top/bottom use z
        const coord = va === 1 ? (mx[1] - (w + 0.5) * px) : (mn[va] + (w + 0.5) * px);
        if (coord < lo[va] - 1e-6 || coord > hi[va] + 1e-6) continue;
        const i = w * W + u;
        if (d > dep[i]) { dep[i] = d; pix[i] = c; }
      }
    }
    // mirror so every image is seen from outside, u to the right
    const flipU = (nm === "Right" || nm === "Front" || nm === "Bottom") ? false : true;
    const out = new Array(W * H);
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) out[y * W + x] = pix[y * W + (flipU ? W - 1 - x : x)];
    imgs[nm] = { W, H, pix: out };
  }
  return { mn, mx, imgs };
}
const TYPES = ["peasant", "archer", "knight", "captain", "bannerman", "guard", "king", "spearman", "scout", "engineer", "cannon", "zombie", "husk", "runner", "brute", "bomber", "acid", "miner", "dog"];
const meta = {};
for (const t of TYPES) {
  const r = U.mkModel(t, 0);
  const pivots = { torso: [0, 0, 0], head: [0, r.neck, 0], arm: [r.ax, r.sh, 0], armL: [-r.ax, r.sh, 0], leg: [r.lx, r.hip, 0], legL: [-r.lx, r.hip, 0], shield: [-r.ax, r.sh, 0] };
  const parts = {}, atlasFaces = [];
  for (const k of ["torso", "head", "arm", "armL", "leg", "shield"]) {
    const g = r[k];
    if (!g || !g.attributes || !g.attributes.position || !g.attributes.position.count) continue;
    const fi = faceImages(g);
    parts[k] = { pivot: pivots[k], min: fi.mn, max: fi.mx };
    for (const [nm, im] of Object.entries(fi.imgs)) atlasFaces.push({ k, nm, ...im });
  }
  if (parts.leg) parts.legL = { pivot: pivots.legL, min: parts.leg.min, max: parts.leg.max, same: "leg" };
  // shelf packing into one atlas per unit type
  const AW = 128; let x = 0, y = 0, rowH = 0;
  atlasFaces.sort((a, b) => b.H - a.H);
  for (const f of atlasFaces) { if (x + f.W + 2 > AW) { x = 0; y += rowH; rowH = 0; } f.x = x + 1; f.y = y + 1; x += f.W + 2; rowH = Math.max(rowH, f.H + 2); }
  const AH = y + rowH;
  const rgba = Buffer.alloc(AW * AH * 4);
  for (const f of atlasFaces) {
    for (let j = -1; j <= f.H; j++) for (let i = -1; i <= f.W; i++) {
      const c = f.pix[Math.min(f.H-1,Math.max(0,j)) * f.W + Math.min(f.W-1,Math.max(0,i))]; const o = ((f.y + j) * AW + f.x + i) * 4;
      if (c) { rgba[o] = toS(c[0]); rgba[o + 1] = toS(c[1]); rgba[o + 2] = toS(c[2]); rgba[o + 3] = 255; }
    }
    (parts[f.k].faces = parts[f.k].faces || {})[f.nm] = [f.x, f.y, f.W, f.H];
  }
  fs.writeFileSync(`skins/${t}.rgba`, rgba);
  meta[t] = { sc: r.sc, atlas: [AW, AH], parts };
}
fs.writeFileSync("units.json", JSON.stringify(meta));
console.log("done", Object.keys(meta).length, JSON.stringify(meta.knight).length);
process.exit(0);
