import "./stub.mjs";
import fs from "fs";
await import("/tmp/claude-0/rbx/out3.mjs");
const P = globalThis.__P;
for (const f of P.init) { try { f(); } catch (e) { console.error("init", e.message); } }
P.TP.initializeTerrainProps();
const toS = (c) => { const v = c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; return Math.max(0, Math.min(255, Math.round(v * 255))); };
function enc(geo) {
  if (!geo || !geo.attributes || !geo.attributes.position || !geo.attributes.position.count) return null;
  const Pp = geo.attributes.position.array, C = geo.attributes.color ? geo.attributes.color.array : null;
  let I = geo.index ? Array.from(geo.index.array) : null;
  const n = Pp.length / 3;
  if (!I) { I = []; for (let i = 0; i < n; i++) I.push(i); }
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (let i = 0; i < n; i++) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], Pp[i * 3 + a]); mx[a] = Math.max(mx[a], Pp[i * 3 + a]); }
  const c = [0, 1, 2].map((a) => (mn[a] + mx[a]) / 2);
  const pal = [], palI = new Map(), tris = [], cols = [];
  for (let t = 0; t < I.length; t += 3) {
    let r = 0, g = 0, b = 0;
    for (let k = 0; k < 3; k++) { const v = I[t + k]; if (C) { r += C[v * 3]; g += C[v * 3 + 1]; b += C[v * 3 + 2]; } else { r += 0.8; g += 0.8; b += 0.8; } }
    const hex = [toS(r / 3), toS(g / 3), toS(b / 3)].map((x) => x.toString(16).padStart(2, "0")).join("");
    if (!palI.has(hex)) { palI.set(hex, pal.length); pal.push(hex); }
    tris.push(I[t], I[t + 1], I[t + 2]); cols.push(palI.get(hex));
  }
  const q = Buffer.alloc(n * 6);
  for (let i = 0; i < n; i++) for (let a = 0; a < 3; a++) q.writeInt16LE(Math.round((Pp[i * 3 + a] - c[a]) * 1000), (i * 3 + a) * 2);
  const tb = Buffer.alloc(tris.length * 2); tris.forEach((v, i) => tb.writeUInt16LE(v, i * 2));
  const kb = Buffer.from(cols.map((x) => Math.min(255, x)));
  return { c: c.map((x) => +x.toFixed(4)), n, q: q.toString("base64"), t: tb.toString("base64"), k: kb.toString("base64"), pal, ext: mx.map((v, a) => +(v - mn[a]).toFixed(3)) };
}
const V = P.TP.VAR, D = P.TP.DEC;
const out = {};
let tot = 0;
const put = (name, g) => { const e = enc(g); if (e) { out[name] = e; tot += e.n; console.log(name, e.n, e.pal.length, e.ext.join("x")); } };
V.t.forEach((g, i) => put("tree" + i, g));
V.r.forEach((g, i) => put("rock" + i, g));
V.g.forEach((g, i) => put("gold" + i, g));
D.b.forEach((g, i) => put("bush" + i, g));
D.f.forEach((g, i) => put("flower" + i, g));
fs.writeFileSync("/tmp/claude-0/rbx/props.json", JSON.stringify(out));
console.log("total", tot, fs.statSync("/tmp/claude-0/rbx/props.json").size);
process.exit(0);
