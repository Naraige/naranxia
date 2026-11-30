import { sessionState } from "./session.js";
import { diagnosticsState } from "../debug/diagnostics.js";
import { LPL } from "./players.js";

/* ---- Minecraft-style advancements (toasts) ---- */
export const ACH = new Set(),
  TOASTS = [];

export const ACHD = {
  house: ["Home Sweet Home", "Build a house"],
  barracks: ["Call to Arms", "Build a barracks"],
  academy: ["Enchanter", "Build an academy"],
  farm: ["A Seedy Place", "Build a farm"],
  storage: ["Storage Box", "Build a storage"],
  tower: ["Watchtower", "Build a tower"],
  wall: ["Stone Wall", "Build a wall"],
  gate: ["Open Sesame", "Build a gate"],
  keep: ["Keep Calm", "Merge four towers into a keep"],
  move: ["Moving Day", "Move your castle"],
  w1: ["Survivor", "Survive your first wave"],
  w5: ["Night Watch", "Survive 5 waves"],
  w10: ["Monsters Hunted", "Survive 10 waves"],
  k1: ["Monster Hunter", "Slay a zombie"],
  k100: ["Zombie Slayer", "Slay 100 zombies"],
  k500: ["The End?", "Slay 500 zombies"],
  res: ["Getting an Upgrade", "Finish a research"],
  /* the hidden ones (#220): nothing announces them before they are earned */
  col: ["Giant Slayer", "Fell the Colossus"],
  fort: ["Bridge Warden", "Raise a bridge fort"],
  heir: ["Long Live the King", "An heir takes the crown"],
  egg: ["Hatchling", "The dragon egg hatches"],
  /* for two (#207): earned by both players of a co-op game, never alone */
  duo5: ["Shoulder to Shoulder", "Survive 5 waves in co-op"],
  duo10: ["Brothers in Arms", "Survive 10 waves in co-op"],
  gift: ["Supply Line", "A convoy reaches your partner"],
  race: ["Sky Courier", "Win a ring race in co-op"],
  colduo: ["Giants Fall Together", "Fell the Colossus in co-op"],
  /* more of them (suggestion 225) */
  w20: ["Unbreakable", "Survive 20 waves"],
  w30: ["Last Bastion", "Survive 30 waves"],
  k2000: ["Bane of the Dead", "Slay 2000 zombies"],
  flaw: ["Not a Scratch", "Beat a wave without losing a man"],
  boss: ["Boss Breaker", "Slay a wave boss"],
  wise: ["Wise King", "Learn four talents"],
  chest: ["Treasure Hunter", "Pick up a chest"],
};
/* how hard each one is, for the profile list (1 easy to 4 very hard); the hidden ones show only once earned */
export const ACHL = {
  house: 1,
  farm: 1,
  storage: 1,
  barracks: 1,
  wall: 1,
  tower: 1,
  gate: 1,
  k1: 1,
  w1: 1,
  academy: 1,
  res: 2,
  move: 2,
  keep: 2,
  w5: 2,
  k100: 2,
  chest: 2,
  boss: 2,
  gift: 2,
  duo5: 2,
  w10: 3,
  k500: 3,
  flaw: 3,
  wise: 3,
  heir: 3,
  fort: 3,
  egg: 3,
  duo10: 3,
  race: 3,
  w20: 4,
  w30: 4,
  k2000: 4,
  col: 4,
  colduo: 4,
};
export const ACHH = new Set(["col", "fort", "heir", "egg"]);
/* a co-op game: two kingdoms, or a King and a Dragon */
export const duo = () => !!(sessionState.SITE2 || sessionState.DRGP);

export function ach(k) {
  if (diagnosticsState.DEVU || sessionState.peace || ACH.has(k) || !ACHD[k]) return;
  ACH.add(k);
  {
    const o = profGet();
    if (!o.a.includes(k)) {
      o.a.push(k);
      profSet(o);
    }
  }
  TOASTS.push({ k, t: 0 });
  if (TOASTS.length > 3) TOASTS.shift();
}

export function achB(s) {
  if ((s.pl | 0) !== LPL()) return;
  ach(s.type);
}

/* ---- the profile (suggestions 248, 241, 167): totals of every game played on this machine, the advancements ever earned and the
   veterans who fell. localStorage 'dk_prof' only; the simulation never reads it ---- */
export const VETN = [
  "Aldric",
  "Bran",
  "Cedric",
  "Doran",
  "Edwin",
  "Fendrel",
  "Garrick",
  "Hugo",
  "Ivo",
  "Jory",
  "Kael",
  "Leofric",
  "Merek",
  "Nyle",
  "Osric",
  "Perrin",
  "Roderic",
  "Sigur",
  "Tobin",
  "Ulric",
  "Wace",
  "Yorick",
];
const PK = "dk_prof";
export function profGet() {
  const d = { g: 0, w: 0, k: 0, t: 0, bw: 0, a: [], f: [] };
  try {
    const o = JSON.parse(localStorage.getItem(PK) || "{}");
    return Object.assign(d, o && typeof o === "object" ? o : {});
  } catch {
    return d;
  }
}
function profSet(o) {
  try {
    localStorage.setItem(PK, JSON.stringify(o));
  } catch {
    /* the profile is optional */
  }
}
const PB = { k: 0, t: 0 };
/* the counts start again from here: a new game (reset) or a loaded one (restore) */
export function profBase() {
  PB.k = sessionState.kills | 0;
  PB.t = sessionState.time || 0;
}
/* a wave beaten: one more wave, the kills and the time since the last one; a game counts once its first wave is beaten */
export function profWave() {
  if (diagnosticsState.DEVU || sessionState.peace) return;
  const o = profGet();
  o.w++;
  if (sessionState.waveN === 1) o.g++;
  o.k += Math.max(0, (sessionState.kills | 0) - PB.k);
  o.t += Math.max(0, (sessionState.time || 0) - PB.t);
  o.bw = Math.max(o.bw | 0, sessionState.waveN);
  profBase();
  profSet(o);
}
/* the line of Kings (suggestion 249): a King of the local kingdom falls, his reign goes to the family tree (the last 20) */
export function profKing(u) {
  if (diagnosticsState.DEVU || sessionState.peace || (u.pl | 0) !== LPL()) return;
  const o = profGet();
  o.kg = o.kg || [];
  o.kg.unshift([0, u.kxp | 0, sessionState.waveN, (o.kn = (o.kn | 0) + 1)]);
  if (o.kg.length > 20) o.kg.length = 20;
  profSet(o);
}
/* a named veteran of the local kingdom (4 kills or more) falls: he goes to the hall of the fallen, the last 30 */
export function profFallen(u) {
  if (diagnosticsState.DEVU || sessionState.peace || u.t !== 0 || (u.xp | 0) < 4 || (u.pl | 0) !== LPL()) return;
  const o = profGet();
  o.f.unshift([VETN[(u.uid | 0) % VETN.length], u.type, u.xp | 0, sessionState.waveN]);
  if (o.f.length > 30) o.f.length = 30;
  profSet(o);
}
