// Exports the props of the game's live world (rendering/terrain-props-blocks.js buildPropsB: block trees, rock and gold deposits,
// flowers, tufts, bushes, mushrooms, stumps, stones, ferns, reeds) as meshes, by running the game's own buildPropsB on a world of
// one prop at a time. The game draws its world props this way by default (blocksState on + decor, DBLK = 1 block per tile);
// rendering/terrain-props.js VAR/DEC (roblox/data/props.json) are only used by the title scene and the site picker.
// Encoding as props.json (roblox/tools/props.mjs): c = centre relative to the prop's foot (tile units), q = int16 positions
// relative to c in 1/1000 tile, t = u16 triangles, k = palette index per triangle, pal = hex colours exactly as the game writes them
// (the game renders with linear output, no sRGB conversion). Output: roblox/data/hd-model/propsb.json.
// Run from the naranxia checkout: node /tmp/claude-0/rpwt/roblox/tools/propsb.mjs
import fs from "fs";
import path from "path";
import { build } from "/home/claude/naranxia/node_modules/esbuild/lib/main.js";

const SRC = "/home/claude/naranxia/packages/game/src";
const OUT = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../data/hd-model/propsb.json");
const tmp = fs.mkdtempSync("/tmp/claude-0/propsb-");
fs.writeFileSync(
  tmp + "/entry.js",
  `export { buildPropsB } from "${SRC}/rendering/terrain-props-blocks.js";
export { setTerrainGridState, terrainState, LAND } from "${SRC}/world/terrain-state.js";
export { fb, hs } from "${SRC}/core/math.js";
export { TW, TH } from "${SRC}/gameplay/rules.js";`,
);
// the scene, materials and island are stubbed: buildPropsB hands its mesh to scene.add, which keeps it here
const stubs = {
  "scene.js": "export const scene = { add(m) { globalThis.__MESH = m; } }; export const SHADOWS = false;",
  "materials.js": "export const matV = {};",
  "island.js": "export const islandParapet = () => 0;",
};
await build({
  entryPoints: [tmp + "/entry.js"],
  bundle: true,
  format: "esm",
  platform: "node",
  outfile: tmp + "/out.mjs",
  logLevel: "error",
  plugins: [
    {
      name: "stub",
      setup(b) {
        b.onResolve({ filter: /(scene|materials|island)\.js$/ }, (a) => {
          const k = path.basename(a.path);
          return a.importer.endsWith("terrain-props-blocks.js") ? { path: k, namespace: "stub" } : undefined;
        });
        b.onLoad({ filter: /.*/, namespace: "stub" }, (a) => ({ contents: stubs[a.path], loader: "js" }));
      },
    },
  ],
});
globalThis.window = globalThis;
globalThis.localStorage = { getItem: () => null, setItem() {} };
globalThis.THREE = await import("/home/claude/naranxia/node_modules/three/build/three.module.js");
const G = await import(tmp + "/out.mjs");
const { TW, TH, LAND, fb, hs } = G;
G.terrainState.SEED = 1;
const HT = new Float32Array(TW * TH),
  ter = new Uint8Array(TW * TH).fill(5),
  pth = new Uint8Array(TW * TH),
  FLG = new Uint8Array(TW * TH);
G.setTerrainGridState(Math.ceil(TW / 32), Math.ceil(TH / 32), HT, ter, new Uint16Array(TW * TH), pth, FLG, new Uint8Array(1), null, null, null);
const H = LAND + 2;
const hx = (c) => c.map((v) => Math.max(0, Math.min(255, Math.round(v * 255))).toString(16).padStart(2, "0")).join("");
// one prop: set its tiles, run the game's chunk builder, encode the mesh relative to the foot, clear the tiles
function grab(tiles, foot) {
  for (const [x, y, v] of tiles) { ter[y * TW + x] = v; HT[y * TW + x] = H; }
  globalThis.__MESH = null;
  const [x, y] = tiles[0];
  G.buildPropsB(Math.floor(x / 32), Math.floor(y / 32));
  for (const [x2, y2] of tiles) { ter[y2 * TW + x2] = 5; HT[y2 * TW + x2] = 0; }
  const m = globalThis.__MESH;
  if (!m) return null;
  const g = m.geometry, P = g.attributes.position.array, C = g.attributes.color.array, I = g.index.array, n = P.length / 3;
  const mn = [1e9, 1e9, 1e9], mx = [-1e9, -1e9, -1e9];
  for (let i = 0; i < n; i++) for (let a = 0; a < 3; a++) { mn[a] = Math.min(mn[a], P[i * 3 + a]); mx[a] = Math.max(mx[a], P[i * 3 + a]); }
  const c = [0, 1, 2].map((a) => (mn[a] + mx[a]) / 2);
  const pal = [], palI = new Map(), cols = [];
  for (let t = 0; t < I.length; t += 3) {
    const s = [0, 1, 2].map((a) => (C[I[t] * 3 + a] + C[I[t + 1] * 3 + a] + C[I[t + 2] * 3 + a]) / 3);
    const h = hx(s);
    if (!palI.has(h)) { palI.set(h, pal.length); pal.push(h); }
    cols.push(palI.get(h));
  }
  if (pal.length > 255) throw new Error("palette over 255");
  const q = Buffer.alloc(n * 6);
  for (let i = 0; i < n; i++) for (let a = 0; a < 3; a++) q.writeInt16LE(Math.round((P[i * 3 + a] - c[a]) * 1000), (i * 3 + a) * 2);
  const tb = Buffer.alloc(I.length * 2);
  for (let i = 0; i < I.length; i++) tb.writeUInt16LE(I[i], i * 2);
  return {
    c: c.map((v, a) => +(v - foot[a]).toFixed(4)),
    n, q: q.toString("base64"), t: tb.toString("base64"), k: Buffer.from(cols).toString("base64"), pal,
    ext: mx.map((v, a) => +(v - mn[a]).toFixed(3)),
  };
}
const out = {};
const put = (name, e) => { if (e) { out[name] = e; console.log(name, e.n, e.pal.length, e.ext.join("x")); } else console.error("empty", name); };
// tiles well inside their chunk, so a crown (up to two blocks round the trunk) stays in the chunk that draws it
const inner = function* () {
  for (let y = 40; y < TH - 40; y++) for (let x = 40; x < TW - 40; x++) { const a = x % 32, b = y % 32; if (a >= 4 && a <= 27 && b >= 4 && b <= 27) yield [x, y]; }
};
// trees: species as the game picks it (noise patch, one in ten swapped), build v 0..5; two trees of each (their leaves differ by hash)
const want = new Map();
for (let sp = 0; sp < 3; sp++) for (let v = 0; v < 6; v++) want.set(sp * 6 + v, 2);
for (const [x, y] of inner()) {
  if (!want.size) break;
  const f = fb(x * 0.045, y * 0.045, G.terrainState.SEED + 610), r = hs(x, y, 7), v = (hs(x, y, 4) * 6) | 0;
  let sp = H - LAND >= 7 || f > 0.64 ? 2 : f < 0.34 ? 1 : 0;
  if (r < 0.1) sp = (sp + 1 + (((r * 30) | 0) % 2)) % 3;
  const k = sp * 6 + v, left = want.get(k);
  if (!left) continue;
  put(`tree${sp}_${v}_${2 - left}`, grab([[x, y, 2]], [x + 0.5, H, y + 0.5]));
  if (left > 1) want.set(k, left - 1); else want.delete(k);
}
// deposits: two by two tiles of rock or gold ore, foot at their middle corner; palettes and boulders by tile hash as in the game
const dep = (name, v, cnt) => {
  let i = 0;
  for (const [x, y] of inner()) {
    if (i >= cnt) break;
    if (x % 7 || y % 11) continue; // spread the samples (each tile's hash picks its own look)
    put(name + i, grab([[x, y, v], [x + 1, y, v], [x, y + 1, v], [x + 1, y + 1, v]], [x + 1, H, y + 1]));
    i++;
  }
};
dep("rock", 3, 6);
dep("gold", 4, 3);
// meadow plants: the game's q thresholds of a free grass tile; the kinds and their sub-looks by the same hashes
const PL = [
  ["flower", 0, 0.016, (x, y) => (hs(x, y, 202) * 5) | 0, 5],
  ["tuft", 0.016, 0.032, null, 2],
  ["bush", 0.032, 0.043, (x, y) => ((hs(x, y, 204) * 3) | 0) + (hs(x, y, 68) < 0.34 ? 3 : 0), 6],
  ["mush", 0.043, 0.047, null, 1],
  ["stump", 0.047, 0.051, (x, y) => (fb(x * 0.03, y * 0.03, G.terrainState.SEED + 88) > 0.45 ? 0 : -1), 1],
  ["stones", 0.051, 0.056, null, 3],
  ["fern", 0.056, 0.06, null, 1],
];
for (const [name, lo, hi, sub, cnt] of PL) {
  const got = new Set();
  for (const [x, y] of inner()) {
    if (got.size >= cnt) break;
    const q = hs(x, y, 201);
    if (q < lo || q >= hi) continue;
    const s = sub ? sub(x, y) : got.size;
    if (s < 0 || got.has(s)) continue;
    got.add(s);
    put(name + s, grab([[x, y, 0]], [x + 0.5, H, y + 0.5]));
  }
}
// reeds: a grass tile beside water
{
  for (const [x, y] of inner()) {
    if (hs(x, y, 201) >= 0.045) continue;
    put("reed0", grab([[x, y, 0], [x + 1, y, 1]], [x + 0.5, H, y + 0.5]));
    break;
  }
}
fs.writeFileSync(OUT, JSON.stringify(out));
console.log("props", Object.keys(out).length, "bytes", fs.statSync(OUT).size);
fs.rmSync(tmp, { recursive: true, force: true });
process.exit(0);
