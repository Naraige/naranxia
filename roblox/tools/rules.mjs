// Exports the game's numbers (packages/game/src/gameplay/rules.js and a few constants of waves.js, session.js, king-skills.js,
// workplaces.js) to roblox/data/rules.json. rules.js has no imports, so plain node reads it: `node roblox/tools/rules.mjs`.
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
const here = path.dirname(fileURLToPath(import.meta.url));
const src = path.join(here, "../../packages/game/src");
const R = await import(path.join(src, "gameplay/rules.js"));
R.initializeRules();
// constants that are not exported by their module: read from the source text (a plain array or number literal)
const txt = (f) => fs.readFileSync(path.join(src, f), "utf8");
const arr = (f, name) => JSON.parse(txt(f).match(new RegExp("\\b" + name + "\\s*=\\s*(\\[[^\\]]*\\])"))[1]);
const ksk = {};
for (const m of txt("gameplay/king-skills.js").matchAll(/(\w+): \{ cd: ([\d.]+), name: "([^"]+)"/g)) ksk[m[1]] = { cd: +m[2], name: m[3] };
const diff = txt("gameplay/session.js").match(/DIFFS = \[\{ n: "Normal", zm: ([\d.]+), tm: ([\d.]+), g: (\d+), first: (\d+) \}\]/);
const o = {
  C: R.C, BT: R.BT, SH: R.SH, BSZ: R.BSZ, T: R.T, TRAIN: R.TRAIN, RT2: R.RT2, RN2: R.RN2, RPRE: R.RPRE,
  // added for the Roblox simulation (hd-gameplay): economy, start, waves, King
  TS: R.TS, GET: R.GET, WORK: R.WORK, CWOOD: R.CWOOD, CSTONE: R.CSTONE, UPC: R.UPC, RT_TIME: R.RT_TIME, MASONRY: R.C.upgrade,
  RXOR: R.RXOR, FOOD0: R.FOOD0, FARMT: R.FARMT, FARMY: R.FARMY, POPBASE: R.POPBASE, POPHOUSE: R.POPHOUSE, POPMAX: R.POPMAX,
  GRANARY_POP: 4, POP_OF: { cannon: 2, king: 2, guard: 0 }, DOGPACK: R.DOGPACK, SPEAR_BIG: R.SPEAR_BIG, KXL: R.KXL,
  START: { g: +diff[3], w: 0, s: 0, f: R.FOOD0 },
  START_UNITS: ["peasant:g", "peasant:w", "peasant:s", "knight", "knight", "archer", "archer", "archer"],
  FIRST_WAVE: +diff[4], REST: 600 * +diff[2], ZM: +diff[1],
  // zombies of the units list walk at spd x SLOWK; the swarm husks at SWSP px/s (gameplay/swarm.js)
  SLOWK: +txt("rendering/effects.js").match(/SLOWK = ([\d.]+)/)[1], SWSP: +txt("gameplay/swarm.js").match(/SWSP = ([\d.]+)/)[1],
  EARLY: arr("gameplay/waves.js", "EARLY"), SEASF: arr("ai/workplaces.js", "SEASF"), KSK: ksk,
};
const out = path.join(here, "../data/rules.json");
fs.writeFileSync(out, JSON.stringify(o));
console.log("wrote", out, Object.keys(o).length, "tables");
