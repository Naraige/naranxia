// Builds dist-free sfx recorder page: the game's audio/sound.js with its imports stubbed, plus __rec(name, sec) rendering one effect offline
// through the game's own graph (compressor, limiter, reverb), wind bed muted. Usage: node sfx_rec.mjs OUT.html  (then sfx_rec.py records)
import fs from "fs";
import { execFileSync } from "child_process";
const GAME = "/home/claude/naranxia/packages/game/src/audio/sound.js";
const out = process.argv[2];
const tmp = out + ".d";
fs.mkdirSync(tmp, { recursive: true });
let src = fs.readFileSync(GAME, "utf8").replace(/^import [^;]+;\n/gm, "");
src = 'import { mus, musBench, musTick, setMusicAudioState, hyp, REALR, TS, sessionState, languageState, dayK, CAM, seasonIdx, WX, hudDisplayState, convoyPanelState, modeState, saveMenuState, settingsState, troopPanelState } from "./stubs.js";\n' + src;
// recorder: one effect, master open from the start, music silent, wind bed off; BT = small lead-in so the attack is not cut
src += `
export async function __rec(n, sec) {
  const sr = 44100;
  AC = new OfflineAudioContext(2, Math.ceil(sr * sec), sr);
  graph();
  MG.gain.value = 1; MF.gain.value = 0;
  for (const g of WIND) g.gain.value = 0;
  BENCH = true; lastS = {}; lastP = {}; VO = []; bud = 0; budT = 0; BT = 0.01;
  const M = META[n], r = M && M[3];
  if (M) M[3] = 0; // the take at the sound's own pitch: Roblox adds the game's random pitch at play time
  snd(n);
  if (M) M[3] = r;
  BT = 0;
  const b = await AC.startRendering();
  BENCH = false;
  const L = b.getChannelData(0), R2 = b.getChannelData(1), m = new Float32Array(L.length);
  for (let i = 0; i < L.length; i++) m[i] = (L[i] + R2[i]) * 0.5;
  return m;
}
globalThis.__rec = __rec; globalThis.__names = () => Object.keys(SFX); globalThis.__meta = (n) => META[n] || DEF;
`;
fs.writeFileSync(tmp + "/sound.js", src);
fs.writeFileSync(tmp + "/stubs.js", `
export const mus = {}; export const musBench = () => {}; export const musTick = () => {}; export const setMusicAudioState = () => {};
export const hyp = (a, b) => Math.hypot(a, b); export const REALR = null; export const TS = 40;
export const sessionState = {}; export const languageState = {}; export const dayK = 1; export const CAM = { x: 0, z: 0, dist: 30, yaw: 0 };
export const seasonIdx = () => 0; export const WX = { w: [0, 0] }; export const hudDisplayState = {};
export const convoyPanelState = {}, modeState = {}, saveMenuState = {}, settingsState = {}, troopPanelState = {};
`);
execFileSync("/home/claude/naranxia/node_modules/.bin/esbuild", [tmp + "/sound.js", "--bundle", "--format=iife", "--outfile=" + tmp + "/b.js"]);
fs.writeFileSync(out, "<!doctype html><meta charset=utf-8><script>" + fs.readFileSync(tmp + "/b.js", "utf8") + "</script>");
console.log("wrote", out);
