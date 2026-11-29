import { roleHooks } from "./role-hooks.js";
import { lack } from "./economy.js";
import { snd } from "../audio/sound.js";
import { LPL, playersState } from "./players.js";
import { selectionState } from "./selection.js";
import { SH } from "./rules.js";
import { sessionState } from "./session.js";
import { wavesState } from "./waves.js";
import { puff, ring } from "../rendering/effects.js";
import { BTN, BTNH, GRN, GRNH } from "../ui/drawing.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { pill } from "../ui/minimap.js";

/* ================= TOWER UPGRADES (#119) =================
   A finished tower of the build menu (no engine on it) takes ONE upgrade, chosen for good: further reach, faster volleys or fire arrows.
   `up` on the structure (saved whole) says which: 1 reach (+8 tiles, ai/kingdoms.js towerReach), 2 rate (a volley every 1.1 s instead of
   1.7), 3 fire (half as much damage again). Paid and applied inside the simulation (lockstep command 'tu'); the buttons are a row under
   the King's while such a tower is selected. */
export const TUP = ["", "Reach +8", "Faster volleys", "Fire arrows"],
  TUP_G = 80,
  TUP_W = 60;
const mine = (s) =>
  s && s.type === "tower" && s.t === 0 && s.prog >= 1 && s.hp > 0 && !s.weapon && sessionState.structs.includes(s);

/* the wall catapult (#179): a finished wall piece of the player takes one for 60 wood and 40 stone (`cat` on the piece, saved whole);
   every 4.5 s it throws a stone at the thick of the horde between 4 and 16 tiles (gameplay/simulation.js). Command 'tu' with u = 4 */
export const CAT_W = 60,
  CAT_S = 40;
const wallOk = (s) =>
  s && s.type === "wall" && s.t === 0 && s.prog >= 1 && s.hp > 0 && sessionState.structs.includes(s);
function catapult0(c) {
  const s = sessionState.structs.find((q) => q.type === "wall" && q.tx === c.x && q.ty === c.y),
    R = sessionState.res;
  if (!wallOk(s) || (s.pl | 0) !== (playersState.CURPL | 0) || s.cat) return;
  if (R.w < CAT_W || R.s < CAT_S) {
    if ((playersState.CURPL | 0) === LPL()) {
      hudDisplayState.msgS = lack({ w: CAT_W, s: CAT_S });
      hudDisplayState.msgT = 3;
      snd("err");
    }
    return;
  }
  R.w -= CAT_W;
  R.s -= CAT_S;
  s.cat = 1;
  s.wcd = 2;
  s.aim = 0;
  roleHooks.remesh(s);
  puff(s.x, s.y, "#c9c9c9", 10, 70);
  snd("build", s.x, s.y);
}

export function towerUp0(c) {
  if ((c.u | 0) === 4) {
    catapult0(c);
    return;
  }
  const s = sessionState.structs.find((q) => q.type === "tower" && q.tx === c.x && q.ty === c.y),
    u = c.u | 0,
    R = sessionState.res;
  if (!mine(s) || (s.pl | 0) !== (playersState.CURPL | 0) || s.up || u < 1 || u > 3) return;
  if (R.g < TUP_G || R.w < TUP_W) {
    if ((playersState.CURPL | 0) === LPL()) {
      hudDisplayState.msgS = lack({ g: TUP_G, w: TUP_W });
      hudDisplayState.msgT = 3;
      snd("err");
    }
    return;
  }
  R.g -= TUP_G;
  R.w -= TUP_W;
  s.up = u;
  ring(s.x, s.y, u === 3 ? "#ff8a1f" : "#ffd23c", 22, 240);
  puff(s.x, s.y, u === 3 ? "#ff8a1f" : "#ffe9a0", 14, 90, { z: 3, vz: 2 });
  snd("build", s.x, s.y);
}

export function towerBar(UW, y) {
  const s = selectionState.selB;
  /* a building being built, chosen with a click: cancel it, everything paid comes back (#242) */
  if (
    sessionState.started &&
    !sessionState.over &&
    s &&
    s.t === 0 &&
    s.prog < 1 &&
    s.hp > 0 &&
    sessionState.structs.includes(s) &&
    (s.pl | 0) === LPL()
  ) {
    const w = Math.min(230, UW - 30);
    pill(
      Math.round(UW / 2 - w / 2),
      y,
      w,
      15,
      "Cancel the building (refunded) [P]",
      BTN,
      BTNH,
      () => roleHooks.cancelB(s),
      null,
      0.68,
    );
    return 17;
  }
  if (sessionState.started && !sessionState.over && wallOk(s) && (s.pl | 0) === LPL()) {
    const w = Math.min(230, UW - 30);
    pill(
      Math.round(UW / 2 - w / 2),
      y,
      w,
      15,
      s.cat ? "Wall catapult" : "Wall catapult: 60 wood, 40 stone",
      s.cat ? GRN : BTN,
      s.cat ? GRNH : BTNH,
      () => {
        if (!s.cat) roleHooks.towerUp(s, 4);
      },
      null,
      0.68,
      !!s.cat,
      !s.cat && (sessionState.res.w < CAT_W || sessionState.res.s < CAT_S),
    );
    return 17;
  }
  if (!sessionState.started || sessionState.over || !mine(s) || (s.pl | 0) !== LPL()) return 0;
  const w = Math.min(74, (UW - 30) / 3),
    x0 = Math.round(UW / 2 - (w * 3 + 12) / 2);
  if (s.up) {
    pill(x0, y, w * 3 + 12, 15, TUP[s.up], GRN, GRNH, () => {}, null, 0.68, true, false);
    return 17;
  }
  const poor = sessionState.res.g < TUP_G || sessionState.res.w < TUP_W;
  pill(x0, y, w * 3 + 12, 15, "Tower upgrade: 80 gold, 60 wood", BTN, BTNH, () => {}, null, 0.68, false, false);
  for (let u = 1; u <= 3; u++)
    pill(
      x0 + (u - 1) * (w + 6),
      y + 17,
      w,
      15,
      TUP[u],
      BTN,
      BTNH,
      () => roleHooks.towerUp(s, u),
      null,
      0.66,
      false,
      poor,
    );
  return 34;
}

/* ================= REPAIR ALL (#214) =================
   One button, shown while a building of the player is selected and something of his kingdom is damaged: every finished building is made
   whole at once for 1 wood per 12 points of life (what the wood on hand can pay, the most damaged first). Lockstep command 'ra'. */
const hurt = (pl) =>
  sessionState.structs
    .filter((s) => s.t === 0 && (s.pl | 0) === pl && s.prog >= 1 && s.hp > 0 && s.hp < (s.max || SH[s.type] || 0))
    .sort((a, b) => a.hp / (a.max || SH[a.type]) - b.hp / (b.max || SH[b.type]) || a.sid - b.sid);
const bill = (L) => Math.ceil(L.reduce((n, s) => n + (s.max || SH[s.type]) - s.hp, 0) / 12);

export function repairAll0() {
  const pl = playersState.CURPL | 0,
    R = sessionState.res;
  let n = 0;
  for (const s of hurt(pl)) {
    const mx = s.max || SH[s.type],
      c = Math.ceil((mx - s.hp) / 12);
    if (R.w < c) continue;
    R.w -= c;
    s.hp = mx;
    n++;
    puff(s.x, s.y, "#7dffa0", 6, 60);
  }
  if (pl === LPL()) {
    hudDisplayState.msgS = n ? "Repaired" : "Not enough resources";
    hudDisplayState.msgT = 3;
    snd(n ? "build" : "err");
  }
}

export function repairBar(UW, y) {
  const s = selectionState.selB;
  if (!sessionState.started || sessionState.over || !s || s.t !== 0 || (s.pl | 0) !== LPL()) return 0;
  const L = hurt(LPL());
  if (!L.length) return 0;
  const w = Math.min(230, UW - 30),
    c = bill(L);
  pill(
    Math.round(UW / 2 - w / 2),
    y,
    w,
    15,
    "Repair all: " + c + " wood",
    BTN,
    BTNH,
    () => roleHooks.repairAll(),
    null,
    0.68,
    false,
    false,
  );
  return 17;
}

/* ================= THE DRAWBRIDGE (#133) =================
   One button while a wave is on (and while the bridge is up or resting): the bridge lifts for 20 s and what stands on it hardly moves.
   Either player of a co-op game may raise it. Lockstep command 'dw'. */
export function drawBar(UW, y) {
  const c = sessionState.CS;
  if (!sessionState.started || sessionState.over || !c) return 0;
  const up = Math.ceil((c.dwT || 0) - sessionState.time),
    cd = Math.ceil((c.dwC || 0) - sessionState.time);
  if (!wavesState.waveOn && up <= 0 && cd <= 0) return 0;
  const w = Math.min(230, UW - 30);
  pill(
    Math.round(UW / 2 - w / 2),
    y,
    w,
    15,
    up > 0 ? "The drawbridge is up " + up + "s" : cd > 0 ? "Drawbridge " + cd + "s" : "Raise the drawbridge",
    up > 0 ? GRN : BTN,
    up > 0 ? GRNH : BTNH,
    () => roleHooks.drawbridge(),
    null,
    0.68,
    up > 0,
    cd > 0 && up <= 0,
  );
  return 17;
}
