import { roleHooks } from "./role-hooks.js";
import { snd } from "../audio/sound.js";
import { bastionHas } from "./economy.js";
import { LPL, playersState } from "./players.js";
import { T, TS } from "./rules.js";
import { sel } from "./selection.js";
import { sessionState } from "./session.js";
import { puff } from "../rendering/effects.js";
import { BTN, BTNH } from "../ui/drawing.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { pill } from "../ui/minimap.js";

/* ================= SPECIALISTS (#165 crossbowmen, #166 mages of light, #167 heavy shields, #172 field healers) =================
   Not new bodies: a trained soldier is made a specialist for gold, for good. `vr` on the unit (saved whole) says which, and a small
   coloured pennon over his head shows it (rendering/critters.js) until these four get models of their own.
     1 crossbowman, from an archer: he shoots half as often and strikes 2.6 times as hard, twice that again on brutes and bosses
     2 heavy shield, from a knight: he takes 45 % less and strikes 30 % less
     3 mage of light, from a bannerman: he carries a light of 10 tiles through the night (gameplay/lighting.js)
     4 field healer, from a bannerman: the men of his kingdom within 6 tiles regain 4 life a second
     5 rider (#132), from a knight, with a stable: on a horse, 1.9 times as fast, three times as hard on the scouts of the horde
   Paid and applied inside the simulation (lockstep command 'sv' with the unit ids); the buttons show while such soldiers are selected. */
export const VARS = [
  null,
  ["archer", "Crossbowman", 30, "#b8bcc4"],
  ["knight", "Heavy shield", 30, "#4a7bd8"],
  ["bannerman", "Mage of light", 40, "#ffe9a0"],
  ["bannerman", "Field healer", 40, "#7dffa0"],
  ["knight", "Rider", 60, "#c8962a", "stable"],
];

export function variant0(c) {
  const v = c.v | 0,
    V = VARS[v],
    pl = playersState.CURPL | 0,
    R = sessionState.res;
  if (!V || !Array.isArray(c.u)) return;
  let n = 0;
  for (const u of sessionState.units) {
    if (!c.u.includes(u.uid) || u.t !== 0 || (u.pl | 0) !== pl || u.hp <= 0 || u.vr || u.type !== V[0]) continue;
    if (V[4] && !bastionHas(pl, V[4])) break;
    if (R.g < V[2]) break;
    R.g -= V[2];
    u.vr = v;
    if (v === 5) u.hs = 1;
    puff(u.x, u.y, V[3], 8, 50);
    n++;
  }
  if (pl === LPL()) {
    hudDisplayState.msgS = n ? "Specialists trained" : "Not enough resources";
    hudDisplayState.msgT = 3;
    snd(n ? "build" : "err");
  }
}

/* the field healers at work, once a tick */
export function variantTick(dt) {
  for (const h of sessionState.units)
    if (h.vr === 4 && h.t === 0 && h.hp > 0)
      for (const a of sessionState.units)
        if (a.t === 0 && a.hp > 0 && a !== h && (a.pl | 0) === (h.pl | 0) && a.type in T) {
          const mx = T[a.type].hp;
          if (a.hp < mx && (a.x - h.x) * (a.x - h.x) + (a.y - h.y) * (a.y - h.y) < TS * 6 * (TS * 6))
            a.hp = Math.min(mx, a.hp + 4 * dt);
        }
}

export function variantBar(UW, y) {
  if (!sessionState.started || sessionState.over) return 0;
  const S = sel().filter((u) => u.t === 0 && !u.vr && (u.pl | 0) === LPL()),
    opts = [1, 2, 3, 4, 5].filter(
      (v) => S.some((u) => u.type === VARS[v][0]) && (!VARS[v][4] || bastionHas(LPL(), VARS[v][4])),
    );
  if (!opts.length) return 0;
  const w = Math.min(112, (UW - 30) / 2),
    n = opts.length,
    x0 = Math.round(UW / 2 - (w * n + 6 * (n - 1)) / 2),
    wt = Math.min(230, UW - 30);
  pill(
    Math.round(UW / 2 - wt / 2),
    y,
    wt,
    15,
    "Make specialists: 30 to 60 gold each",
    BTN,
    BTNH,
    () => {},
    null,
    0.66,
    false,
    false,
  );
  opts.forEach((v, i) => {
    const ids = S.filter((u) => u.type === VARS[v][0]).map((u) => u.uid);
    pill(
      x0 + i * (w + 6),
      y + 17,
      w,
      15,
      VARS[v][1],
      BTN,
      BTNH,
      () => roleHooks.variant(v, ids),
      null,
      0.64,
      false,
      sessionState.res.g < VARS[v][2],
    );
  });
  return 34;
}
