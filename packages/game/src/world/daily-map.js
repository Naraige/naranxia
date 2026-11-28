import { rngf } from "../core/random.js";
import { mpWorldSync } from "../multiplayer/lobby.js";
import { terrainState } from "./terrain-state.js";

/* ---- a map from a number: the daily map (the day), and the map codes players pass on (#219) ----
   terrainState.code is the number the map was made from, 0 when it was not made from one (rollWorld) */
export function dailyMap() {
  const d = Math.floor(Date.now() / 864e5);
  seedMap((d * 2654435761) % 4294967296);
}
/* a new map of the picker: a number is drawn, so the map has a code to copy */
export function codedMap() {
  seedMap(1 + Math.floor(Math.random() * 4294967294));
}
/* "NX-" and the number in base 36; null when the text is no code */
export const mapCode = () => (terrainState.code ? "NX-" + terrainState.code.toString(36).toUpperCase() : "");
export function mapFromCode(s) {
  const m = /^\s*NX-([0-9A-Z]{1,7})\s*$/i.exec(String(s || "")),
    n = m ? parseInt(m[1], 36) : 0;
  if (!(n > 0 && n < 4294967296)) return false;
  seedMap(n);
  return true;
}
function seedMap(n) {
  const R = rngf(n);
  terrainState.code = n;
  terrainState.SEED = R() * 500;
  terrainState.GPR = {
    fq: 0.009 + R() * 0.007,
    wl: 0.26 + R() * 0.05,
    mt: 0.58 + R() * 0.06,
    rv: 0.008 + R() * 0.006,
    rg: 0.93 + R() * 0.03,
    am: 0.6 + R() * 0.4,
    tr: 0.5 + R() * 0.2,
    gd: 0.8 + R() * 0.5,
    tc: 0.003 + R() * 0.01,
  };
  if (typeof mpWorldSync === "function") mpWorldSync();
}
