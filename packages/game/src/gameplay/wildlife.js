import { snd } from "../audio/sound.js";
import { rnd } from "../core/math.js";
import { REALR } from "../core/random.js";
import { lightingState, litAt } from "./light-state.js";
import { CASTLES, playersState } from "./players.js";
import { TH, TS, TW } from "./rules.js";
import { sessionState } from "./session.js";
import { puff } from "../rendering/effects.js";
import { solid } from "../world/traversal.js";
import { SW } from "./swarm.js";
import { hudDisplayState, kingSay } from "../ui/hud-state.js";

/* ================= WILD ANIMALS (#208) =================
   Not units: a short list in the simulation (`sessionState.WLD`, saved), each [kind, x, y, hp, tx, ty, flee].
     deer (kind 0): up to six graze far from the castles; they run from the men of a kingdom that come within 6 tiles. A soldier or a King
       within 2.2 tiles, or an archer within 7, brings one down: 20 food for his kingdom.
     wolves (kind 1): while the night is deep a pack gathers (2, one more every five waves, 8 at most) and goes for the peasants, then for
       anyone; a wolf bites what stands within 1.2 tiles (12 a second) but never steps into the light, and soldiers kill it (8 food).
       At dawn the pack is gone.
     crows of the dead (kind 2, suggestion 158): from wave 8, while the horde is out, they rise from its ranks (2, one more every four
       waves, 8 at most) and fly straight over walls and rocks to the peasants, then to anyone; a crow pecks what it reaches (6 a second).
       Archers within 7 tiles and soldiers within 1.5 bring them down; they fly off when the horde is gone.
   They walk in straight lines and stop at what is solid. The random draws are those of the simulation; decisions twice a second,
   steps every tick. The drawing is rendering/wildlife.js. */
const DEER = 6,
  K = 0,
  X = 1,
  Y = 2,
  HP = 3,
  TX = 4,
  TY = 5,
  FL = 6;

const farFromCastles = (x, y, d) => CASTLES().every((c) => !c || Math.hypot(c.x - x, c.y - y) > d);
function place(dmin, dmax) {
  const cs = CASTLES().filter((c) => c && c.hp > 0);
  if (!cs.length) return null;
  for (let n = 0; n < 12; n++) {
    const c = cs[Math.floor(rnd(0, cs.length)) % cs.length],
      a = rnd(0, 6.2832),
      r = rnd(dmin, dmax) * TS,
      x = c.x + Math.cos(a) * r,
      y = c.y + Math.sin(a) * r,
      tx = Math.floor(x / TS),
      ty = Math.floor(y / TS);
    if (tx < 3 || ty < 3 || tx > TW - 4 || ty > TH - 4 || solid(tx, ty)) continue;
    if (!farFromCastles(x, y, dmin * TS * 0.9) || litAt(x, y)) continue;
    return [x, y];
  }
  return null;
}
const soldier = (u) => u.t === 0 && u.hp > 0 && !u.shel && u.type !== "peasant" && u.type !== "cannon";

export function wildTick(dt) {
  if (!sessionState.started || sessionState.over) return;
  const W = sessionState.WLD || (sessionState.WLD = []),
    night = lightingState.LITL.length > 0,
    t = sessionState.time,
    half = Math.floor(t * 2) !== Math.floor((t - dt) * 2);
  /* steps */
  for (const e of W) {
    const dx = e[TX] - e[X],
      dy = e[TY] - e[Y],
      d = Math.hypot(dx, dy);
    if (d < 2) continue;
    const st = Math.min(d, (e[K] === 2 ? 125 : e[K] ? 135 : e[FL] ? 150 : 45) * dt),
      nx = e[X] + (dx / d) * st,
      ny = e[Y] + (dy / d) * st;
    if (e[K] !== 2 && (solid(Math.floor(nx / TS), Math.floor(ny / TS)) || (e[K] === 1 && litAt(nx, ny)))) {
      e[TX] = e[X];
      e[TY] = e[Y];
      continue;
    }
    e[X] = nx;
    e[Y] = ny;
  }
  if (!half) return;
  /* who comes, who goes */
  const sec = Math.floor(t);
  if (Math.floor(t * 2) % 2 === 0) {
    if (sec % 20 === 0 && W.filter((e) => e[K] === 0).length < DEER) {
      const p = place(34, 60);
      if (p) W.push([0, p[0], p[1], 1, p[0], p[1], 0]);
    }
    if (night && !sessionState.peace && sec % 6 === 0) {
      const max = Math.min(8, 2 + (((sessionState.waveN | 0) / 5) | 0));
      if (W.filter((e) => e[K] === 1).length < max) {
        const p = place(30, 44);
        if (p) W.push([1, p[0], p[1], 40, p[0], p[1], 0]);
      }
    }
    /* the crows rise from the horde */
    if (SW.n > 0 && (sessionState.waveN | 0) >= 8 && sec % 5 === 0) {
      const max = Math.min(8, 2 + ((((sessionState.waveN | 0) - 8) / 4) | 0)),
        n = W.filter((e) => e[K] === 2).length;
      if (n < max) {
        const j = Math.floor(rnd(0, SW.n)) % SW.n;
        W.push([2, SW.x[j], SW.y[j], 14 + (sessionState.waveN | 0) * 0.5, SW.x[j], SW.y[j], 0]);
        snd("crow", SW.x[j], SW.y[j]);
        if (!n) {
          hudDisplayState.msgS = "Crows of the dead fly over the walls: archers bring them down";
          hudDisplayState.msgT = 4;
          kingSay(
            (sessionState.waveN | 0) % 2
              ? "The sky goes black. Guard the peasants!"
              : "Crows! Archers, bring them down!",
          );
        }
      }
    }
  }
  const U = sessionState.units;
  for (let i = W.length - 1; i >= 0; i--) {
    const e = W[i];
    if ((e[K] === 1 && !night) || (e[K] === 2 && !SW.n)) {
      W.splice(i, 1);
      continue;
    }
    /* the nearest man of a kingdom, the nearest peasant, and what the soldiers around do to it */
    let near = null,
      nd = 1e18,
      pea = null,
      pd = 1e18,
      hit = 0,
      by = null;
    for (const u of U) {
      if (u.t !== 0 || u.hp <= 0 || u.shel) continue;
      const d2 = (u.x - e[X]) * (u.x - e[X]) + (u.y - e[Y]) * (u.y - e[Y]);
      if (d2 < nd) {
        nd = d2;
        near = u;
      }
      if (u.type === "peasant" && d2 < pd) {
        pd = d2;
        pea = u;
      }
      if (soldier(u)) {
        const r = u.type === "archer" ? TS * 7 : e[K] === 2 ? TS * 1.5 : TS * 2.2;
        if (d2 < r * r && hit < 3) {
          hit++;
          by = by || u;
          if (u.type === "archer")
            sessionState.fx.push({ x1: u.x, y1: u.y, x2: e[X], y2: e[Y], t: 0.2, T: 0.2, a: true, f: 0 });
        }
      }
    }
    if (hit) {
      e[HP] -= e[K] ? hit * 7 : 1;
      if (e[HP] <= 0 && e[K] === 2) {
        puff(e[X], e[Y], "#1c1c22", 8, 50, { z: 2.6 });
        W.splice(i, 1);
        continue;
      }
      if (e[HP] <= 0) {
        const R = playersState.RESP[by.pl | 0] || playersState.RESP[0];
        R.f = (R.f || 0) + (e[K] ? 8 : 20);
        puff(e[X], e[Y], e[K] ? "#8a8f98" : "#a8703a", 8, 50);
        W.splice(i, 1);
        continue;
      }
    }
    if (e[K] === 0) {
      if (near && nd < TS * 6 * (TS * 6)) {
        const d = Math.sqrt(nd) || 1;
        e[TX] = e[X] + ((e[X] - near.x) / d) * TS * 9;
        e[TY] = e[Y] + ((e[Y] - near.y) / d) * TS * 9;
        e[FL] = 1;
      } else {
        const idle = Math.hypot(e[TX] - e[X], e[TY] - e[Y]) < 3;
        if (idle) e[FL] = 0;
        if (idle && rnd(0, 1) < 0.15) {
          e[TX] = e[X] + rnd(-5, 5) * TS;
          e[TY] = e[Y] + rnd(-5, 5) * TS;
        }
      }
    } else {
      const v = pea && pd < TS * 45 * (TS * 45) ? pea : near;
      if (v) {
        e[TX] = v.x;
        e[TY] = v.y;
        if ((v.x - e[X]) * (v.x - e[X]) + (v.y - e[Y]) * (v.y - e[Y]) < TS * 1.2 * (TS * 1.2)) {
          v.hp -= e[K] === 2 ? 3 : 6;
          v.hurt = 0.25;
          /* sound only (REALR, never the simulation's chance): a peck, now and then a caw */
          if (e[K] === 2) snd(REALR() < 0.15 ? "crow" : "peck", e[X], e[Y]);
        }
      }
    }
  }
}
