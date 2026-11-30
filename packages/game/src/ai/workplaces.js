import { simSeason } from "../gameplay/session.js";
import { dist } from "../core/math.js";
import { inDoor, tfo } from "../gameplay/construction.js";
import { moveTo, stepF } from "../gameplay/movement.js";
import { aliveC, BAD, playersState } from "../gameplay/players.js";
import { edgeDist, FARMT, FARMY, RS2, TH, TS, TW } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { leaveSquad } from "../gameplay/squads.js";
import { puff } from "../rendering/effects.js";
import { landChanged, markP } from "../world/terrain-invalidation.js";
import { ringOf, sameComp } from "../world/connectivity.js";
import { mmTile } from "../world/minimap.js";
import { gField } from "../world/pathfinding.js";
import { D4, gOK } from "../world/routes.js";
import { amt, occ, pth, stairs, ter } from "../world/terrain-state.js";
import { solid } from "../world/traversal.js";

export const workplacesState = {
  saplT: 0,
};

/* workplaces: a farm (and a forester's hut) is worked by one peasant. Idle peasants take a free one first;
   right-clicking it with a peasant assigns him. While farming, the peasant walks the furrows inside the field. */
export const WKT = new Set(["farm", "forester"]);
let FSPOT;

const wkJob = (s) => (s.type === "farm" ? "f" : "p");

export function wkOf(s) {
  const w = s.wk;
  return w && w.hp > 0 && w.wk === s && w.job === wkJob(s) ? w : null;
}

export function wkFree(u) {
  let b = null,
    bd = (70 * TS) ** 2;
  const ux = Math.floor(u.x / TS),
    uy = Math.floor(u.y / TS);
  for (const s of sessionState.structs) {
    if (s.t !== 0 || !WKT.has(s.type) || s.prog < 1 || s.hp <= 0 || (s.pl | 0) !== (u.pl | 0) || wkOf(s)) continue;
    const d = (s.x - u.x) ** 2 + (s.y - u.y) ** 2;
    if (d >= bd) continue;
    let ok = false;
    for (const [x, y] of ringOf(s))
      if (sameComp(ux, uy, x, y)) {
        ok = true;
        break;
      }
    if (ok) {
      bd = d;
      b = s;
    }
  }
  return b;
}

export function wkSet(u, s) {
  if (u.onF) farmOff(u);
  u.role = null;
  u.job = wkJob(s);
  u.wk = s;
  s.wk = u;
  u.tl = -1;
  u.o = null;
  u.rb = null;
  u.rk = 0;
  u.work = 0;
  u.fs = (u.uid | 0) & 3;
  u.pt = -1;
  leaveSquad(u);
}

function farmSpot(s, k) {
  const p = FSPOT[k & 3],
    th = ((s.hm ? 0 : s.rot | 0) * Math.PI) / 2,
    c = Math.cos(th),
    n = Math.sin(th),
    ox = p[0] - 1,
    oz = p[1] - 1;
  return { x: s.x + (ox * c + oz * n) * TS, y: s.y + (-ox * n + oz * c) * TS, f: p[2] + th };
}

export const wkLive = (u) => {
  const s = u.wk;
  return !!s && s.hp > 0 && s.prog >= 1 && sessionState.structs.includes(s);
};

/* leaving the field: step out onto the nearest free tile around it */
export function farmOff(u) {
  u.onF = 0;
  const s = u.wk;
  if (!s || !sessionState.structs.includes(s) || s.hp <= 0) return;
  let b = null,
    bd = 1e18;
  for (const [x, y] of ringOf(s)) {
    const px = (x + 0.5) * TS,
      py = (y + 0.5) * TS,
      d = (px - u.x) ** 2 + (py - u.y) ** 2;
    if (d < bd) {
      bd = d;
      b = [px, py];
    }
  }
  if (b) {
    u.x = b[0];
    u.y = b[1];
  }
}

/* the seasons count (#189): the fields give double in summer and nothing in winter */
const SEASF = [1, 2, 1, 0];
/* a finished mill of the same kingdom within 16 tiles of the farm (#135) */
/* the well (suggestion 136): a farm within r tiles of one of its kingdom's wells brings a tenth more; the bakery (137): a fifth more for
   each bakery of the kingdom, two at most */
function nearT(f, type, r) {
  for (const s of sessionState.structs)
    if (
      s.type === type &&
      s.t === 0 &&
      s.prog >= 1 &&
      s.hp > 0 &&
      (s.pl | 0) === (f.pl | 0) &&
      dist(s.x, s.y, f.x, f.y) < TS * r
    )
      return true;
  return false;
}
function bakeK(pl) {
  let n = 0;
  for (const s of sessionState.structs)
    if (s.type === "bakery" && s.t === 0 && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === pl) n++;
  return 1 + 0.2 * Math.min(2, n);
}
function millNear(f) {
  for (const s of sessionState.structs)
    if (
      s.type === "mill" &&
      s.t === 0 &&
      s.prog >= 1 &&
      s.hp > 0 &&
      (s.pl | 0) === (f.pl | 0) &&
      dist(s.x, s.y, f.x, f.y) < TS * 16
    )
      return true;
  return false;
}
export function farmer(u, dt) {
  const s = u.wk;
  if (!wkLive(u)) {
    u.job = null;
    u.wk = null;
    return;
  }
  const o = wkOf(s);
  if (o && o !== u) {
    u.job = null;
    u.wk = null;
    return;
  }
  s.wk = u;
  if (!u.onF) {
    if (
      u.x > (s.tx - 0.7) * TS &&
      u.x < (s.tx + s.sz + 0.7) * TS &&
      u.y > (s.ty - 0.7) * TS &&
      u.y < (s.ty + s.sz + 0.7) * TS
    ) {
      u.onF = 1;
      u.work = 0;
    } else {
      u.work = 0;
      stepF(u, gField("s" + s.ty * TW + s.tx, s.tx, s.ty, s.sz), s.x, s.y, dt);
      return;
    }
  }
  u.gz = (s.bh || 0) + 0.1;
  const p = farmSpot(s, u.fs | 0);
  if (dist(u.x, u.y, p.x, p.y) > 3) {
    moveTo(u, p.x, p.y, dt * 0.55);
    u.work = 0;
  } else {
    u.work += dt;
    u.face = p.f;
    if (u.work > 3.4) {
      u.work = 0;
      u.fs = ((u.fs | 0) + 1) & 3;
    }
  }
  s.fw = (s.fw || 0) + dt;
  if (s.fw >= FARMT) {
    s.fw -= FARMT;
    playersState.RESP[u.pl | 0].f +=
      FARMY *
      (RS2.done.harvest ? 1.5 : 1) *
      (millNear(s) ? 2 : 1) *
      SEASF[simSeason()] *
      (nearT(s, "well", 8) ? 1.1 : 1) *
      bakeK(s.pl | 0);
    puff(s.x, s.y, "#f2d060", 5, 36, { T: 0.8, z: 0.4, vz: 1.6, g: -0.6, s: 0.07 });
  }
}

/* saplings: tile -> {t: planted at, s: hut}. Every 4th tile of a sparse pattern, never beside a building, a road, a ramp
   or near a castle, so forests stay walkable; a sapling becomes a tree (3 wood harvests) after GROWT seconds */
export const SAPL = new Map();
export const PRES = new Map();
export const GROWT = 75;
export const FOR_R = 7;
const FOR_MAX = 10;

function plantOK(i) {
  const x = i % TW,
    y = (i / TW) | 0;
  if (x < 2 || y < 2 || x >= TW - 2 || y >= TH - 2 || !gOK(x, y) || ter[i] !== 0 || SAPL.has(i) || inDoor(x, y))
    return false;
  for (let dy = -1; dy <= 1; dy++)
    for (let dx = -1; dx <= 1; dx++) {
      const j = i + dy * TW + dx;
      if (occ.has(j) || stairs.has(j) || pth[j] || tfo.has(j)) return false;
    }
  /* natural-looking woods: never side by side, one diagonal neighbour at most, a few trees around, and every free tile beside stays open on two sides */
  const tr = (j) => ter[j] === 2 || SAPL.has(j) || pLive(j);
  for (const [dx, dy] of D4) if (tr(i + dy * TW + dx)) return false;
  let nd = 0;
  for (const dx of [-1, 1]) for (const dy of [-1, 1]) if (tr(i + dy * TW + dx)) nd++;
  if (nd > 1) return false;
  let nt = 0;
  for (let dy = -2; dy <= 2; dy++) for (let dx = -2; dx <= 2; dx++) if ((dx || dy) && tr(i + dy * TW + dx)) nt++;
  if (nt > 4) return false;
  for (const [dx, dy] of D4) {
    const nx = x + dx,
      ny = y + dy,
      n = ny * TW + nx;
    if (solid(nx, ny)) continue;
    let op = 0;
    for (const [ax, ay] of D4) {
      const m = n + ay * TW + ax;
      if (m !== i && !solid(nx + ax, ny + ay) && !SAPL.has(m) && !pLive(m)) op++;
    }
    if (op < 2) return false;
  }
  for (const c of aliveC()) if (Math.abs(x - c.tx - 1) <= 4 && Math.abs(y - c.ty - 1) <= 4) return false;
  return true;
}

const pLive = (j) => {
  const r = PRES.get(j);
  return !!r && r.hp > 0 && r.pt === j;
};

function plantPick(u, s) {
  const cx = s.tx + (s.sz >> 1),
    cy = s.ty + (s.sz >> 1),
    ux = Math.floor(u.x / TS),
    uy = Math.floor(u.y / TS),
    C = [],
    /* FOR_R tiles beyond the walls of the hut: counted from its middle, 7 tiles fell inside a hut 16 tiles wide since the block
       buildings, and the forester never planted a tree (the King, v105: "le forestier ne fonctionne pas") */
    R = FOR_R + (s.sz >> 1);
  for (let dy = -R; dy <= R; dy++)
    for (let dx = -R; dx <= R; dx++) {
      const r2 = dx * dx + dy * dy;
      if (r2 > R * R + 2) continue;
      /* not on the building or its walls */
      if (cx + dx >= s.tx - 1 && cx + dx <= s.tx + s.sz && cy + dy >= s.ty - 1 && cy + dy <= s.ty + s.sz) continue;
      const i = (cy + dy) * TW + cx + dx;
      const rv = PRES.get(i);
      if (rv && rv !== u && rv.hp > 0 && rv.pt === i) continue;
      if (BAD.get(i) > sessionState.time) continue;
      if (plantOK(i)) C.push(i);
    }
  /* the King's suggestion #279: spots within 6 tiles of a tree his woodcutters are felling come first, so the grove regrows where it is cut */
  const W = [];
  for (const v of sessionState.units)
    if (v.job === "w" && v.tl >= 0 && v.hp > 0 && (v.pl | 0) === (s.pl | 0)) W.push(v.tl % TW, (v.tl / TW) | 0);
  if (W.length) {
    const nr = (i) => {
      const x = i % TW,
        y = (i / TW) | 0;
      for (let k = 0; k < W.length; k += 2) if (Math.abs(W[k] - x) <= 6 && Math.abs(W[k + 1] - y) <= 6) return true;
      return false;
    };
    const N = C.filter(nr);
    if (N.length) {
      const r = pickWalk(N, ux, uy);
      if (r >= 0) return r;
    }
  }
  return pickWalk(C, ux, uy);
}
function pickWalk(C, ux, uy) {
  /* a random spot among the free ones, the first he can walk to */
  for (let n = C.length; n > 0; n--) {
    const k = Math.floor(Math.random() * n),
      i = C[k];
    C[k] = C[n - 1];
    const x = i % TW,
      y = (i / TW) | 0;
    if (D4.some(([ax, ay]) => !solid(x + ax, y + ay) && sameComp(ux, uy, x + ax, y + ay))) return i;
  }
  return -1;
}

export function relPt(u) {
  if (u.pt >= 0 && PRES.get(u.pt) === u) PRES.delete(u.pt);
  u.pt = -1;
}

function forHome(u, s, dt) {
  u.work = 0;
  if (edgeDist(s, u.x, u.y) > TS * 1.2) stepF(u, gField("s" + s.ty * TW + s.tx, s.tx, s.ty, s.sz), s.x, s.y, dt);
}

export function forester(u, dt) {
  const s = u.wk;
  if (!wkLive(u)) {
    relPt(u);
    u.job = null;
    u.wk = null;
    return;
  }
  const o = wkOf(s);
  if (o && o !== u) {
    relPt(u);
    u.job = null;
    u.wk = null;
    return;
  }
  s.wk = u;
  if (u.pt >= 0 && (PRES.get(u.pt) !== u || !plantOK(u.pt))) relPt(u);
  if (!(u.pt >= 0)) {
    u.pt = -1;
    u.pwT = (u.pwT || 0) - dt;
    if (u.pwT > 0) {
      forHome(u, s, dt);
      return;
    }
    let n = 0;
    for (const v of SAPL.values()) if (v.s === s.sid) n++;
    if (n >= FOR_MAX) {
      u.pwT = 4;
      forHome(u, s, dt);
      return;
    }
    u.pt = plantPick(u, s);
    if (u.pt < 0) {
      u.pwT = 5;
      forHome(u, s, dt);
      return;
    }
    PRES.set(u.pt, u);
  }
  const x = u.pt % TW,
    y = (u.pt / TW) | 0,
    px = (x + 0.5) * TS,
    py = (y + 0.5) * TS;
  if (dist(u.x, u.y, px, py) < 36) {
    u.work += dt;
    u.face = Math.atan2(px - u.x, py - u.y);
    if (u.work > 3) {
      u.work = 0;
      SAPL.set(u.pt, { t: sessionState.time, s: s.sid });
      PRES.delete(u.pt);
      u.pt = -1;
      u.pwT = 1;
      puff(px, py, "#6fbe52", 5, 26);
    }
  } else {
    u.work = 0;
    stepF(u, gField("p" + u.pt, x, y, 1), px, py, dt);
  }
}

/* saplings grow once a second; a sapling whose tile was taken dies, one that is stood on waits */
export function saplTick(dt) {
  workplacesState.saplT += dt;
  if (workplacesState.saplT < 1) return;
  workplacesState.saplT = 0;
  if (!SAPL.size) return;
  for (const [i, v] of SAPL) {
    const x = i % TW,
      y = (i / TW) | 0;
    if (ter[i] !== 0 || occ.has(i) || pth[i] || stairs.has(i)) {
      SAPL.delete(i);
      continue;
    }
    /* trees grow faster in summer, slower in winter (suggestion 39) */
    if (sessionState.time - v.t < GROWT * [1, 0.8, 1.2, 1.6][simSeason()]) continue;
    let busy = false;
    for (const u of sessionState.units)
      if (u.hp > 0 && !u.gar && Math.floor(u.x / TS) === x && Math.floor(u.y / TS) === y) {
        busy = true;
        break;
      }
    if (busy) continue;
    SAPL.delete(i);
    ter[i] = 2;
    amt[i] = 3;
    mmTile(i);
    markP(x, y);
    landChanged(x, y);
    sessionState.fdDirty = true;
  }
}

export function initializeWorkplaces() {
  /* the furrows of the block-built farm (16 tiles, models/builds/homes.js): the field is south-west of its middle, its path at x = 5.
     Tiles from the middle of the farm, plus one (farmSpot takes it off). The old spots were those of the farm of 2 tiles: all four fell
     inside the barn, and the farmer was never seen (#112) */
  FSPOT = [
    [-1.5, 4.7, 0],
    [-1.5, 7.3, Math.PI],
    [-4.5, 7.3, Math.PI],
    [-4.5, 4.7, 0],
  ];
}
