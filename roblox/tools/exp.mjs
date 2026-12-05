globalThis.window = globalThis; globalThis.localStorage = { getItem: () => null, setItem() {} };
globalThis.document = { createElement: () => ({ getContext: () => null, style: {} }) };
const THREE = await import("../../node_modules/three/build/three.module.js"); globalThis.THREE = THREE;
await import("./out.mjs");
const E = globalThis.__EXP;
E.initializeKingdomTheme();
const fs = await import("fs");
const SOLID = new Set(["cube"]);
function enc(M) {
  if (M && M.M) M = M.M;
  const { w, h, l } = M; const vox = typeof M.vox === 'string' ? Uint8Array.from(Buffer.from(M.vox, 'base64')) : M.vox;
  const at = (x, y, z) => (x < 0 || y < 0 || z < 0 || x >= w || y >= h || z >= l) ? 0 : vox[(y * l + z) * w + x];
  const isSolid = (i) => i && M.defs[i - 1] && SOLID.has(M.defs[i - 1].k) && !(M.defs[i-1].t);
  // visible cells
  const vis = new Uint8Array(w * h * l);
  for (let y = 0; y < h; y++) for (let z = 0; z < l; z++) for (let x = 0; x < w; x++) {
    const i = at(x, y, z); if (!i) continue;
    if (!isSolid(i) || !isSolid(at(x+1,y,z)) || !isSolid(at(x-1,y,z)) || !isSolid(at(x,y+1,z)) || !isSolid(at(x,y-1,z)) || !isSolid(at(x,y,z+1)) || !isSolid(at(x,y,z-1))) vis[(y*l+z)*w+x] = 1;
  }
  const used = new Uint8Array(w * h * l);
  const boxes = [];
  for (let y = 0; y < h; y++) for (let z = 0; z < l; z++) for (let x = 0; x < w; x++) {
    const k = (y*l+z)*w+x; if (!vis[k] || used[k]) continue;
    const i = vox[k];
    const merge = isSolid(i);
    let dx = 1, dz = 1, dy = 1;
    if (merge) {
      while (x+dx < w && vis[(y*l+z)*w+x+dx] && !used[(y*l+z)*w+x+dx] && vox[(y*l+z)*w+x+dx] === i) dx++;
      outer: while (z+dz < l) { for (let a = 0; a < dx; a++) { const kk = (y*l+z+dz)*w+x+a; if (!vis[kk] || used[kk] || vox[kk] !== i) break outer; } dz++; }
      outer2: while (y+dy < h) { for (let c = 0; c < dz; c++) for (let a = 0; a < dx; a++) { const kk = ((y+dy)*l+z+c)*w+x+a; if (!vis[kk] || used[kk] || vox[kk] !== i) break outer2; } dy++; }
    }
    for (let b = 0; b < dy; b++) for (let c = 0; c < dz; c++) for (let a = 0; a < dx; a++) used[((y+b)*l+z+c)*w+x+a] = 1;
    boxes.push(x, y, z, dx, dy, dz, i);
  }
  const defs = M.defs.map(d => [d.k, d.c, d.facing || d.type || "", d.half || "", d.t ? 1 : 0, d.m || 0]);
  return { w, h, l, defs, boxes };
}
const out = {};
const kinds = new Set();
for (const [t, B] of Object.entries(E.VOXB)) {
  for (const tier of [0, 1]) {
    for (let v = 0; v < (B.variants || 1); v++) {
      try { let M = B.make(tier, v); if (M.M) M = M.M; out[`${t}:${tier}:${v}`] = enc(M); M.defs.forEach(d => kinds.add(d.k)); } catch (e) { console.error(t, tier, v, e.message); }
    }
  }
}
for (const t of [0, 1, 2]) { try { const W = E.wall(t, E.WALL_RUN, 0); out[`wall:${t}`] = enc(W); } catch (e) { console.error("wall", e.message); } }
for (const t of [0, 1]) {
  for (const [n, f] of [["tower", () => E.tower(t, false)], ["tower1", () => E.tower1(t, false)], ["keep", () => E.keep(t)], ["gate2", () => E.gate(t, 2)], ["gate3", () => E.gate(t, 3)]]) {
    try { let M = f(); if (M.M) M = M.M; out[`${n}:${t}`] = enc(M); M.defs.forEach(d => kinds.add(d.k)); } catch (e) { console.error(n, e.message); }
  }
}
const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
const c1 = (n) => B64[n];
const compact = {};
for (const [k, v] of Object.entries(out)) {
  let b = "";
  for (let i = 0; i < v.boxes.length; i += 7) { const a = v.boxes; b += c1(a[i]) + c1(a[i+1]) + c1(a[i+2]) + c1(a[i+3]-1) + c1(a[i+4]-1) + c1(a[i+5]-1) + c1(a[i+6] >> 6) + c1(a[i+6] & 63); }
  compact[k] = { w: v.w, h: v.h, l: v.l, d: v.defs, b };
}
const s = JSON.stringify(compact);
fs.writeFileSync("./models.json", s);
let nb = 0; for (const v of Object.values(out)) nb += v.boxes.length / 7;
console.log("models", Object.keys(out).length, "bytes", s.length, "boxes", nb, "kinds", [...kinds].join(","));
for (const [k, v] of Object.entries(out)) if (k.endsWith(":1:0") || k.startsWith("wall") || k.startsWith("tower") || k.startsWith("gate") || k.startsWith("keep")) console.log(k, v.w, v.h, v.l, v.boxes.length / 7);
