/* small yes/no player options kept in localStorage (key dk_<name>) */
export const pref = (k, d) => {
  try {
    const v = localStorage.getItem("dk_" + k);
    return v === null ? d : v === "1";
  } catch {
    return d;
  }
};
export const setPref = (k, v) => {
  try {
    localStorage.setItem("dk_" + k, v ? "1" : "0");
  } catch {
    /* Storage is optional; keep the preference in memory for this session. */
  }
};

/* reduce motion, cached for the per-frame callers (camera shake, weather particles, fireflies, lightning) */
let _rm = false,
  _rmT = -1e9;
export const rmotion = () => {
  const n = performance.now();
  if (n - _rmT > 400) {
    _rmT = n;
    _rm = pref("rm", false);
  }
  return _rm;
};

/* colour-blind palette (visual only, never read by the simulation): cached like rmotion; cb(normal,alt) picks a colour */
let _cb = false,
  _cbT = -1e9;
export const cbOn = () => {
  const n = performance.now();
  if (n - _cbT > 400) {
    _cbT = n;
    _cb = pref("cb", false);
  }
  return _cb;
};
export const cbSet = (v) => {
  setPref("cb", v);
  _cb = v;
  _cbT = performance.now();
};
export const cb = (a, b) => (cbOn() ? b : a);

/* prestige (#217): how many times the Colossus of wave 50 was felled in a solo game on this browser, nine at most. Each one makes the
   hordes of the next solo games 15 % larger (gameplay/reset.js copies it on the castle, so the simulation reads a saved number) */
export const prestige = () => {
  try {
    return Math.max(0, Math.min(9, +localStorage.getItem("dk_prest") || 0));
  } catch {
    return 0;
  }
};
/* the outfit of the King (#122): 0 royal, 1 gilded, 2 obsidian, 3 ivory; a choice of this machine, drawing only. Ivory is the one
   the King wears until the player picks another (board answer 6D); royal and ivory are open from the start */
export const KING_OUTFITS = ["Royal", "Gilded", "Obsidian", "Ivory"],
  KING_OUTFIT_WAVE = [0, 10, 20, 0];
export const kingOutfit = () => {
  try {
    const v = localStorage.getItem("dk_ko");
    return v == null ? 3 : Math.max(0, Math.min(3, +v || 0));
  } catch {
    return 3;
  }
};
export const setKingOutfit = (v) => {
  try {
    localStorage.setItem("dk_ko", String(v | 0));
  } catch {
    /* without storage the King keeps his royal outfit */
  }
};
export const prestigeUp = () => {
  try {
    localStorage.setItem("dk_prest", String(Math.min(9, prestige() + 1)));
  } catch {
    /* without storage the prestige is not kept */
  }
};

/* the autosave interval in minutes (#248) */
export const ASI = [1, 3, 5, 10];
export const asMin = () => {
  try {
    const v = +localStorage.getItem("dk_asi");
    return ASI.includes(v) ? v : 3;
  } catch {
    return 3;
  }
};

/* the daily challenge (suggestion 52): one special rule a day, the same for everyone on that date. Read by gameplay/reset.js at the start of
   a solo game with the option on and copied on the castle (saved), so the simulation never reads the clock. 1 rich kingdom, 2 swift dead,
   3 iron walls, 4 great hordes */
export const DAILY = [
  "",
  "Rich kingdom: +300 gold to start",
  "Swift dead: the horde runs 15 % faster",
  "Iron walls: zombies bite fortifications half as often",
  "Great hordes: a quarter more zombies, 50 more gold a wave",
];
export const dailyRule = () => {
  const d = new Date(),
    n = d.getFullYear() * 10000 + (d.getMonth() + 1) * 100 + d.getDate();
  return ((Math.imul(n, 2654435761) >>> 0) % 4) + 1;
};
