import { dist } from "../core/math.js";
import { C, CSTONE, CWOOD, DIR4, RS, TS } from "./rules.js";
import { sessionState } from "./session.js";
import { MP } from "../multiplayer/session.js";
import { CAM } from "../rendering/scene.js";

/* the most kingdoms a game can hold (#47, docs/COOP4.md). Every per-player table (stocks, roles, gold of the horde...) is sized by it and
   every loop over players runs to it or to the number of castles (NKING). Raised only when the lockstep carries more than one partner */
export const NPL = 2;
/* the routes of the horde: three per castle, lane L leads to the castle of kingdom LANEOWN(L) (world/routes.js) */
export const LPC = 3;
export const LANEOWN = (l) => (l >= 0 ? (l / LPC) | 0 : 0);
export const perPl = (f) => Array.from({ length: NPL }, (_, i) => f(i));

export const playersState = {
  BTIER: 1,
  CURPL: 0,
  RESP: perPl(() => ({ g: 0, w: 0, s: 0, f: 0 })),
};

export const BAD = new Map();
export const CASTLES = () => (sessionState.CS2 ? [sessionState.CS, sessionState.CS2] : [sessionState.CS]);
/* how many kingdoms hold a castle in this game (1 solo or with the dragon rider, 2 with two castles) */
export const NKING = () => CASTLES().length;
export const aliveC = () => CASTLES().filter((c) => c.hp > 0 && sessionState.structs.includes(c));
export const nearC = (x, y) => {
  let b = sessionState.CS,
    bd = 1e12;
  for (const c of aliveC()) {
    const d = (c.x - x) * (c.x - x) + (c.y - y) * (c.y - y);
    if (d < bd) {
      bd = d;
      b = c;
    }
  }
  return b;
};
export const stoneOn = () => RS.done && playersState.BTIER;
export function setTier(v) {
  playersState.BTIER = v ? 1 : 0;
  Object.assign(C, RS.done && playersState.BTIER ? CSTONE : CWOOD);
}
/* the local player's index. A guest whose partner left goes on alone as player 2 (MP.side): it used to fall back to 0 and found itself
   running the host's kingdom (resources, buildings, home key) for the rest of the game */
/* MP.swap: the host rides the dragon, so the guest holds the castle as player 1 and the host is player 2 */
/* a spectator of a co-op game (#36) is seen as player 0, the first castle */
/* the seat of a machine in the lockstep: 0 the host, 1.. the guests in the order they joined (MP.slot, 1 while there is only one) */
export const mySlot = () => (MP.host ? 0 : MP.slot || 1);
/* the kingdom played from a seat (MP.swap only exchanges the first two) */
export const slotPl = (s) => (MP.swap && s < 2 ? s ^ 1 : s);
/* the kingdom of the partner, while co-op holds two players: the one a remote command without an explicit player belongs to */
export const partnerPl = () => slotPl(1 - mySlot());
export const LPL = () => (MP.on ? (MP.spec ? 0 : slotPl(mySlot())) : MP.side | 0),
  setPl = (p) => {
    playersState.CURPL = p;
    sessionState.res = playersState.RESP[p];
  };

/* the castle of a kingdom (0 the host's, 1 the partner's); a kingdom without one (the dragon rider) is fed by the first */
export const PCAS = (pl) => CASTLES()[pl | 0] || sessionState.CS;
export const HOMEC = () => PCAS(playersState.CURPL);
/* the kingdom paid for a dead enemy: the owner of its lane, else the nearest castle (the first on a tie) */
export const killPl = (u) => {
  if (!sessionState.CS2 || !sessionState.SITE2) return 0;
  if (u.lane >= 0) return LANEOWN(u.lane);
  const C = CASTLES();
  let b = 0,
    bd = dist(u.x, u.y, C[0].x, C[0].y);
  for (let i = 1; i < C.length; i++) {
    const d = dist(u.x, u.y, C[i].x, C[i].y);
    if (d < bd) {
      bd = d;
      b = i;
    }
  }
  return b;
};
export const homeOf = (u) => {
  if (u.dpV === sessionState.ver && u.dp && u.dp.hp > 0) return u.dp;
  let b = null,
    bd = 1e12;
  for (const s of sessionState.structs)
    if (s.t === 0 && s.hp > 0 && s.prog >= 1 && (s.type === "castle" || s.type === "storage")) {
      const d = (s.x - u.x) * (s.x - u.x) + (s.y - u.y) * (s.y - u.y);
      if (d < bd) {
        bd = d;
        b = s;
      }
    }
  u.dp = b || nearC(u.x, u.y);
  u.dpV = sessionState.ver;
  return u.dp;
};
export const dpt = (h) => {
  if (h.type !== "castle") return h;
  const [dx, dy] = DIR4[(h.rot | 0) & 3],
    z = h.sz || 3;
  return dy
    ? { x: (h.tx + z / 2) * TS, y: (dy > 0 ? h.ty + z + 0.5 : h.ty - 0.5) * TS }
    : { x: (dx > 0 ? h.tx + z + 0.5 : h.tx - 0.5) * TS, y: (h.ty + z / 2) * TS };
};

/* does a kingdom's King know this talent (bit i of kt, gameplay/king-skills.js); read by the economy and the waves */
export const plHas = (pl, i) => {
  for (const u of sessionState.units || [])
    if (u.t === 0 && u.type === "king" && u.hp > 0 && !u.kdead && (u.pl | 0) === (pl | 0))
      return (((u.kt | 0) >> i) & 1) === 1;
  return false;
};
/* morale (#270): no building of the kingdom lost for five minutes, its peasants work a tenth faster. The time of the last loss is on the
   castle (saved whole) */
export const morale = (pl) => {
  const c = PCAS(pl | 0);
  return !!c && sessionState.time - (c.lossT || 0) > 300;
};
export const LC = (l) => PCAS(LANEOWN(l));

export const fdist = (x, y) => {
  if (!MP.on) return dist(CAM.x * TS, CAM.z * TS, x, y);
  let m = 1e12;
  for (const q of aliveC()) m = Math.min(m, dist(q.x, q.y, x, y));
  return m;
};
export const focus = () => (MP.on ? { x: sessionState.CS.x, y: sessionState.CS.y } : { x: CAM.x * TS, y: CAM.z * TS });
