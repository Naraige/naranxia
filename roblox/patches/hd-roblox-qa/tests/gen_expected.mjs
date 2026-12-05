// Builds the Studio test scripts of hd-roblox-qa: each tests/src/NN_*.lua body gets an `E` table of the game's own numbers,
// read from the game's modules (packages/game/src), and is written as tests/NN_*.lua, ready to paste into Studio's command bar.
// Run from anywhere: `node roblox/patches/hd-roblox-qa/tests/gen_expected.mjs`
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
const here = path.dirname(fileURLToPath(import.meta.url));
const src = path.join(here, "../../../../packages/game/src");
const R = await import(path.join(src, "gameplay/rules.js"));
const BC = await import(path.join(src, "ui/build-catalog.js"));
R.initializeRules();
const txt = (f) => fs.readFileSync(path.join(src, f), "utf8");

// ---- unit numbers (px in the game; the test converts to studs: 1 tile = 40 px = 4 studs) ----
const ZNAME = { husk: "Husk", zombie: "Zombie", runner: "Runner", brute: "Brute", bomber: "Bomber", acid: "Acid spitter", miner: "Miner" };
const units = {};
for (const t of new Set([...Object.keys(R.T), ...Object.keys(R.TRAIN)])) {
  const d = R.T[t] || {};
  units[t] = { hp: d.hp, dmg: d.dmg, cdt: d.cdt, spd: d.spd, rng: d.rng, r: d.r, train: R.TRAIN[t], cost: R.C[t], name: BC.NAMES[t] || ZNAME[t] };
}
// ---- buildings: cost, hit points, build time, footprint in tiles ----
const builds = {};
for (const t of new Set([...Object.keys(R.SH), ...Object.keys(R.BT), ...Object.keys(R.BSZ), "gate2", "tower1", "keep"])) {
  builds[t] = { cost: R.C[t], hp: R.SH[t], bt: R.BT[t], size: R.bsz(t), name: BC.NAMES[t] };
}
builds.castle.name = "Castle";
// ---- research ----
const research = {};
for (const k of Object.keys(R.RT2)) research[k] = { cost: R.C[k], t: R.RT2[k], name: R.RN2[k], pre: R.RPRE[k] };
research.masonry = { cost: R.C.upgrade, t: R.RT_TIME, name: "Masonry" };
// ---- scalars (session.js DIFFS, waves.js EARLY / restT) ----
const diff = txt("gameplay/session.js").match(/DIFFS = \[\{ n: "Normal", zm: ([\d.]+), tm: ([\d.]+), g: (\d+), first: (\d+) \}\]/);
const EARLY = JSON.parse(txt("gameplay/waves.js").match(/\bEARLY\s*=\s*(\[[^\]]*\])/)[1]);
const scalars = {
  START: { g: +diff[3], w: 0, s: 0, f: R.FOOD0 },
  FIRST_WAVE: +diff[4], REST: 600 * +diff[2], POPBASE: R.POPBASE, POPHOUSE: R.POPHOUSE, POPMAX: R.POPMAX, WORK: R.WORK,
  GET: R.GET, EARLY, GRANARY_POP: 4, ZCAP: 720, SWF: 100,
};
// the game's starting army (gameplay/reset.js START + three peasants, core/roles.js startKing: the King and two guards)
const startUnits = { peasant: 3, knight: 2, archer: 3, king: 1, guard: 2 };
// ---- weather of each wave (rendering/weather.js wxKindFor, copied with its JS integer semantics) ----
function wxKindFor(w) {
  w |= 0;
  if (w < 1) return 0;
  const s = ((w / 4) | 0) % 4,
    h = ((w * 2654435761 + s * 40503) >>> 0) % 100;
  if (s === 0) return h < 38 ? 1 : h < 48 ? 2 : 0;
  if (s === 1) return h < 12 ? 2 : h < 22 ? 1 : 0;
  if (s === 2) return h < 30 ? 2 : h < 60 ? 1 : 0;
  return h < 55 ? 3 : h < 65 ? 2 : 0;
}
const weather = [];
for (let w = 1; w <= 200; w++) weather.push(wxKindFor(w));
// ---- wave composition (gameplay/waves.js spawn, normal difficulty, n lanes on one side, no respite / daily modifiers) ----
function waveFor(w, n) {
  const b = Math.min(2.2, 1 + 0.15 * (w - 1)),
    zf = (b / n) * (1 + 0.15 * (n - 1)),
    em = EARLY[w - 1] || 1,
    season = ((w / 4) | 0) % 4;
  const lane = {
    husk: Math.min(260, Math.round((16 + w * 10) * zf * em)) * scalars.SWF,
    zombie: Math.round(w * 2.2 * zf * em),
    runner: w >= 3 ? Math.round(w * 0.8 * zf) : 0,
    brute: w % 5 === 0 ? Math.ceil((w / 5) * zf) : w >= 12 ? Math.round(((w - 10) / 8) * zf) : 0,
    bomber: w >= 5 ? Math.round((1.5 + (w - 5) * 0.45) * zf) : 0,
    acid: w >= 10 ? Math.round((2 + (w - 10) * 0.5) * zf) : 0,
    miner: w >= 15 ? Math.round((1 + (w - 15) * 0.3) * zf) : 0,
    shield: w >= 6 ? Math.min(6, 1 + Math.floor((w - 6) / 4)) : 0,
    shaman: w >= 9 ? Math.min(3, 1 + Math.floor((w - 9) / 6)) : 0,
    carrier: w >= 12 ? Math.min(3, 1 + Math.floor((w - 12) / 8)) : 0,
    frost: season === 3 ? Math.min(14, 2 + Math.floor(w / 2)) : 0,
  };
  const all = {};
  for (const k in lane) all[k] = lane[k] * n;
  all.chief = w >= 4 ? 1 : 0;
  all.ram = w >= 5 ? Math.min(4, 1 + Math.floor((w - 5) / 6)) : 0;
  all.boss = w >= 10 && w % 10 === 0 ? 1 : 0;
  all.hpk = +(1 + 0.05 * w).toFixed(2);
  all.events = [
    w % 5 === 3 && w >= 8 ? "blood moon" : null,
    w >= 7 && w % 9 === 7 ? "wolf pack" : null,
    w >= 8 && w % 11 === 8 ? "eclipse" : null,
    w % 7 === 5 && w % 6 !== 4 ? "meteor shower" : null,
    w % 4 === 2 ? "caravan" : null,
    w % 6 === 4 ? "envoys" : null,
  ].filter(Boolean).join(", ");
  return all;
}
const waves = [];
for (let w = 1; w <= 50; w++) waves.push([1, 2, 3].map((n) => waveFor(w, n)));
// the game's lane count before the 25 % chance of one more (gameplay/reset.js pickLanes)
const lanesBase = [];
for (let w = 1; w <= 50; w++) lanesBase.push(Math.min(3, 1 + (w > 2 ? 1 : 0) + (w > 6 ? 1 : 0)));
// caravan goods (gameplay/waves.js) and envoy tribute
const events = { car: { g: [40, 10], w: [30, 6], s: [20, 5] }, env: { g: [30, 6], f: [40, 5] } };
// ---- names and card lists ----
const buildCards = Object.values(BC.BCATS).flatMap((c) => c[1]);
const trainable = Object.keys(R.TRAIN);
const KSK = {};
for (const m of txt("gameplay/king-skills.js").matchAll(/(\w+): \{ cd: ([\d.]+), name: "([^"]+)"/g)) KSK[m[1]] = { cd: +m[2], name: m[3] };

const E = { units, builds, research, scalars, startUnits, weather, waves, lanesBase, events, buildCards, trainable, KSK, KXL: R.KXL };

// ---- JSON -> Luau table literal ----
function lua(v, ind = "") {
  if (v === null || v === undefined) return "nil";
  if (typeof v === "number") return Number.isFinite(v) ? String(v) : "0";
  if (typeof v === "boolean") return String(v);
  if (typeof v === "string") return JSON.stringify(v);
  const n = ind + "\t";
  if (Array.isArray(v)) {
    const flat = v.every((x) => typeof x !== "object" || x === null);
    if (flat) return "{ " + v.map((x) => lua(x)).join(", ") + " }";
    return "{\n" + v.map((x) => n + lua(x, n)).join(",\n") + "\n" + ind + "}";
  }
  const ks = Object.keys(v).filter((k) => v[k] !== undefined);
  const key = (k) => (/^[A-Za-z_][A-Za-z0-9_]*$/.test(k) ? k : "[" + JSON.stringify(k) + "]");
  const small = ks.every((k) => typeof v[k] !== "object" || v[k] === null);
  if (small) return "{ " + ks.map((k) => key(k) + " = " + lua(v[k])).join(", ") + " }";
  return "{\n" + ks.map((k) => n + key(k) + " = " + lua(v[k], n)).join(",\n") + "\n" + ind + "}";
}
// each body says on its second line which tables it needs ("-- needs: units builds"), so a pasted script stays small
for (const f of fs.readdirSync(path.join(here, "src")).sort()) {
  if (!f.endsWith(".lua")) continue;
  const body = fs.readFileSync(path.join(here, "src", f), "utf8");
  const [first, ...rest] = body.split("\n");
  const want = ((rest[0] || "").match(/^-- needs: (.*)$/) || [, Object.keys(E).join(" ")])[1].trim().split(/\s+/);
  const sub = {};
  for (const k of want) sub[k] = E[k];
  const head = "-- E: the game's numbers, generated by gen_expected.mjs from packages/game/src (do not edit by hand)\nlocal E = " + lua(sub) + "\n\n";
  fs.writeFileSync(path.join(here, f), first + "\n" + head + rest.join("\n"));
  console.log("wrote", f);
}
