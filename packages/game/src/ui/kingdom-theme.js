import { hex } from "../core/math.js";
import { languageState } from "../i18n/language-state.js";

export const PAL = [
  ["Azure", "#3f6fd0", "#8ab4ff"],
  ["Crimson", "#c8353a", "#ff9a8a"],
  ["Emerald", "#2f9a55", "#8be0a8"],
  ["Amber", "#d9a020", "#ffe08a"],
  ["Violet", "#7a48c8", "#c8a8ff"],
  ["Teal", "#1f9aa8", "#8ae8f0"],
  ["Ember", "#e0702a", "#ffc08a"],
  ["Night", "#3a3f4c", "#c4cad8"],
  ["Rose", "#d0507e", "#ffb0cc"],
  ["Forest", "#2c6a34", "#9ad49a"],
  ["Gold", "#c9a227", "#fff0a0"],
  ["Ivory", "#d8cfb8", "#fffaf0"],
  ["Sky", "#4aa8e0", "#c0e8ff"],
  ["Wine", "#7a2338", "#e08aa0"],
  /* the rare colours (suggestion 233): unlocked by advancements earned on this machine (ui/title-menu.js) */
  ["Obsidian", "#221d2c", "#9a90b8"],
  ["Silver", "#8e98a4", "#f0f4f8"],
];

export const KNAMES = [
  "Ashvale",
  "Brightmoor",
  "Crowhold",
  "Dunhaven",
  "Eldermere",
  "Frostmark",
  "Goldcrest",
  "Highwatch",
  "Ironvale",
  "Oakenshield",
  "Stormreach",
  "Whitecliff",
  "Redmere",
  "Silverfen",
];

export let THEME;

/* the kingdom being drawn: the player's own, unless a thing of the co-op partner or of a camp is being built (withTheme; who wears what is
   rendering/owner-theme.js). Every colour a model takes from the kingdom goes through thp / ths / thd / drawTheme */
let ACT = null;
export const drawTheme = () => ACT || THEME;
export const themeSig = () => (ACT ? ACT.c + "|" + ACT.c2 + "|" + ACT.p : "");
export const withTheme = (th, fn) => {
  const o = ACT;
  ACT = th || null;
  try {
    return fn();
  } finally {
    ACT = o;
  }
};

export const thp = () => PAL[drawTheme().c][1],
  ths = () => PAL[drawTheme().c][2],
  thd = () => {
    const h = hex(PAL[drawTheme().c][1]);
    return (
      "#" +
      h
        .map((v) =>
          Math.round(v * 0.72)
            .toString(16)
            .padStart(2, "0"),
        )
        .join("")
    );
  };

/* The kingdom: its name, its colour c and second colour c2 (PAL), and the pattern p of its banner (the 16 of rendering/banner-art.js PATS).
   A banner is made of patterns only: the emblem a kingdom once carried on it (e in older saved themes) is gone. v marks a theme saved since:
   an older one that showed the cross emblem on a plain field becomes the cross pattern, the banner it always had */
/* what else must hear that the kingdom was changed and saved: the co-op link sends it to the partner (multiplayer/lobby.js) */
let onSaved = null;
export const setThemeSaved = (fn) => {
  onSaved = fn;
};
/* the name of the king (THEME.k, 14 letters; Naraige when left empty) is written in every text by L() */
export const KING = "Naraige";
export const kingName = (v) =>
  String(v == null ? "" : v)
    .replace(/[^\p{L}\p{N} '.-]/gu, "")
    .trim()
    .slice(0, 14) || KING;
export const crownKing = () => {
  languageState.king = THEME.k && THEME.k !== KING ? THEME.k : null;
};
export const themeSaved = () => {
  fresh = false;
  crownKing();
  if (onSaved) onSaved();
};
/* no kingdom was saved on this machine yet: the title opens the profile screen (ui/title-menu.js) */
let fresh = true;
export const themeFresh = () => fresh;
export function initializeKingdomTheme() {
  THEME = { n: KNAMES[(Math.random() * KNAMES.length) | 0], k: KING, c: 0, c2: 10, p: 8, v: 2 };

  try {
    const t = JSON.parse(localStorage.getItem("dk_theme") || "null");
    fresh = !(t && typeof t.n === "string");
    if (t && typeof t.n === "string")
      THEME = {
        n: t.n.slice(0, 18),
        k: kingName(t.k),
        c: Math.abs(t.c | 0) % PAL.length,
        c2: t.c2 == null ? 10 : Math.abs(t.c2 | 0) % PAL.length,
        p: t.v !== 2 && !(t.p | 0) && !(t.e | 0) ? 8 : Math.abs(t.p | 0) % 16,
        v: 2,
      };
  } catch {
    /* Malformed or unavailable storage leaves the default kingdom theme. */
  }
  crownKing();
}
