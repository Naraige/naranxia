// hd-roblox-convert: exports the simulation constants the Roblox server ports (units, costs, gathering, farms, King levels)
// from the game's gameplay/rules.js to roblox/data/hd-roblox-convert/simk.json. Run from roblox/tools: node simk.mjs
// esbuild is taken from this worktree's node_modules, or from NX_ROOT (the game repo) when the worktree has none.
import fs from "fs";
import path from "path";
const here = path.dirname(new URL(import.meta.url).pathname);
const roots = [path.resolve(here, "../.."), process.env.NX_ROOT || "/home/claude/naranxia"];
const nm = roots.map((r) => path.join(r, "node_modules/esbuild/lib/main.js")).find((p) => fs.existsSync(p));
const { build } = await import(nm);
const src = path.resolve(here, "../../packages/game/src/gameplay/rules.js");
const out = path.join(here, "simk.out.mjs");
await build({ stdin: { contents: `export * from ${JSON.stringify(src)};`, resolveDir: here }, bundle: true, format: "esm", platform: "node", outfile: out, logLevel: "error", define: { __NX_VERSION__: '"dev"', __NX_NOTES__: '""' } });
globalThis.window = globalThis;
globalThis.localStorage = { getItem: () => null, setItem() {} };
const R = await import(out);
if (R.initializeRules) R.initializeRules();
const o = {
  TS: R.TS, T: R.T, C: R.C, TRAIN: R.TRAIN, GET: R.GET, WORK: R.WORK, FARMT: R.FARMT, FARMY: R.FARMY,
  POPBASE: R.POPBASE, POPHOUSE: R.POPHOUSE, POPMAX: R.POPMAX, SPEAR_BIG: R.SPEAR_BIG, KXL: R.KXL, RANKN: R.RANKN,
};
fs.writeFileSync(path.resolve(here, "../data/hd-roblox-convert/simk.json"), JSON.stringify(o));
fs.unlinkSync(out);
console.log(Object.keys(o).filter((k) => o[k] === undefined).join(",") || "all constants found");
