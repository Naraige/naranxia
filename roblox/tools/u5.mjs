// Export every unit model of the game as real geometry (all meshes: body, head, limbs, capes, plumes, shield, weapon, tools)
// in the hierarchy of rendering/unit-instances.js buildUnitGroup. Output: units5.json
import "./stub.mjs";
import fs from "fs";
await import("/tmp/claude-0/rbx/out2.mjs");
const U = globalThis.__U;
for (const f of U.init) { try { f(); } catch (e) { console.error("init", e.message); } }
const toS = (c) => { const v = c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; return Math.max(0, Math.min(255, Math.round(v * 255))); };
const VX = 0.05, HANDY = -4.5;
const B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
// geometry -> { c: [cx,cy,cz] centre, q: base64 of int16 triples (positions relative to centre, units of 1/1000), t: triangle list as vertex indices (u16), k: colour index per triangle, pal: hex colours }
function enc(geo) {
  if (!geo || !geo.attributes || !geo.attributes.position || !geo.attributes.position.count) return null;
  const P = geo.attributes.position.array, C = geo.attributes.color ? geo.attributes.color.array : null;
  let I = geo.index ? Array.from(geo.index.array) : null;
  const n = P.length / 3;
  if (!I) { I = []; for (let i = 0; i < n; i++) I.push(i); }
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (let i = 0; i < n; i++) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], P[i * 3 + a]); mx[a] = Math.max(mx[a], P[i * 3 + a]); }
  const c = [0, 1, 2].map((a) => (mn[a] + mx[a]) / 2);
  const pal = [], palI = new Map();
  const tris = [], cols = [];
  for (let t = 0; t < I.length; t += 3) {
    let r = 0, g = 0, b = 0;
    for (let k = 0; k < 3; k++) { const v = I[t + k]; if (C) { r += C[v * 3]; g += C[v * 3 + 1]; b += C[v * 3 + 2]; } else { r += 0.8; g += 0.8; b += 0.8; } }
    const hex = [toS(r / 3), toS(g / 3), toS(b / 3)].map((x) => x.toString(16).padStart(2, "0")).join("");
    if (!palI.has(hex)) { palI.set(hex, pal.length); pal.push(hex); }
    tris.push(I[t], I[t + 1], I[t + 2]);
    cols.push(palI.get(hex));
  }
  const q = Buffer.alloc(n * 6);
  for (let i = 0; i < n; i++) for (let a = 0; a < 3; a++) q.writeInt16LE(Math.round((P[i * 3 + a] - c[a]) * 1000), (i * 3 + a) * 2);
  const tb = Buffer.alloc(tris.length * 2);
  tris.forEach((v, i) => tb.writeUInt16LE(v, i * 2));
  const kb = Buffer.from(cols.map((x) => Math.min(255, x)));
  return { c: c.map((x) => +x.toFixed(4)), n, q: q.toString("base64"), t: tb.toString("base64"), k: kb.toString("base64"), pal };
}
const TYPES = ["peasant", "archer", "knight", "captain", "bannerman", "guard", "king", "spearman", "scout", "engineer", "cannon", "zombie", "husk", "runner", "brute", "bomber", "acid", "miner", "dog"];
const out = {};
let total = 0;
for (const t of TYPES) {
  let r;
  try { r = U.mkModel(t, 0); } catch (e) { console.error(t, e.message); continue; }
  // meshes: name, parent, position, rotation (radians XYZ), geometry
  const M = [];
  const add = (name, parent, pos, rot, geo, hidden) => { const g = enc(geo); if (g) { M.push({ name, parent, pos: pos.map((x) => +x.toFixed(4)), rot: rot ? rot.map((x) => +x.toFixed(4)) : undefined, hidden: hidden ? 1 : undefined, g }); total += g.n; } };
  add("torso", "body", [0, -r.hip, 0], null, r.torso);
  add("head", "torso", [0, r.neck, 0], null, r.head);
  add("arm", "torso", [r.ax, r.sh, 0], null, r.arm);
  if (r.armL) add("armL", "torso", [-r.ax, r.sh, 0], null, r.armL);
  add("legL", "root", [-r.lx, r.hip, 0], null, r.leg);
  add("legR", "root", [r.lx, r.hip, 0], null, r.leg);
  if (r.armL && r.shield) add("shield", "armL", r.shp, [0.33, -0.14, 0], r.shield);
  if (r.parts) for (const p of r.parts) add(p.k, p.par || "torso", [p.x, p.y, p.z], null, p.geo);
  if (r.tools) for (const k of ["axe", "pick", "hammer", "hoe"]) add("tool_" + k, "arm", [0, HANDY * VX, 0.15 * VX], null, r.tools[k], true);
  if (r.weap) {
    const T2 = r.T, g = T2 && T2[r.weap];
    if (r.weap === "bow") { if (r.armL) add("weapon", "armL", [0, HANDY * VX, 0.1 * VX], null, g); }
    else add("weapon", "arm", [0, HANDY * VX, 0.15 * VX], null, g);
  }
  out[t] = { sc: r.sc, hip: r.hip, h: r.h, weap: r.weap || undefined, meshes: M };
  console.log(t, M.map((m) => m.name + ":" + m.g.n).join(" "));
}
fs.writeFileSync("/tmp/claude-0/rbx/units5.json", JSON.stringify(out));
console.log("total verts", total, "bytes", fs.statSync("/tmp/claude-0/rbx/units5.json").size);
process.exit(0);
