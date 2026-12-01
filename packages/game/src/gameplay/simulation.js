import { siteK, throneK } from "./king-round.js";
import { updateCamps } from "../ai/camps.js";
import { updateRuins } from "./ruins.js";
import {
  aiUnit,
  BALR,
  baseTrait,
  BASES,
  campLabel,
  towerFort,
  towerReach,
  TRBR,
  updateHordes,
} from "../ai/kingdoms.js";
import { eventsTick, renownMul } from "./events.js";
import { RHAS, roleTick } from "../ai/worker-roles.js";
import { peasant, toLight } from "../ai/workers.js";
import { farmOff, saplTick, wkLive } from "../ai/workplaces.js";
import { zombieLanesState } from "../ai/zombie-lanes.js";
import { acidSplash, acidTick, fireTick, zDeathFx, zomb } from "../ai/zombies.js";
import { snd } from "../audio/sound.js";
import { dist, rnd } from "../core/math.js";
import { ach, achB, profFallen } from "./achievements.js";
import { cannonHit, castleFire, exposed, hit, reach } from "./combat.js";
import { constructionState, HEAL_R, HEAL_RATE, mergeTowers } from "./construction.js";
import { bastionHas, bossLoot, extraSim, finishResearch, lootTick, priceTick } from "./economy.js";
import { mkU, spawnPos } from "./entities.js";
import { capField, fgTick, fgUnit, garrison, garSlot, garTarget, royalEscort, ungar } from "./formations.js";
import { darkTick, lightingState, nightTick } from "./lighting.js";
import { chase, collide, eject, moveTo, walk } from "./movement.js";
import { CASTLES, HOMEC, killPl, LPL, morale, PCAS, playersState, setPl } from "./players.js";
import { DOGPACK, edgeDist, GRNG, RS, RS2, RT_TIME, rulesState, SH, T, TS, TW } from "./rules.js";
import { selectionState } from "./selection.js";
import { sessionState, simWeather } from "./session.js";
import { bossFell, giftGold } from "../ai/wave-boss.js";
import { kingGear, kingKillXp } from "./king-skills.js";
import { shelGo, shelState, shelTick } from "./shelter.js";
import { ugBuild, ugNear, UGU } from "./spatial-index.js";
import { kingFell, leaveSquad, royalSpawn, slotPos } from "./squads.js";
import { gstKill, saveBest } from "./statistics.js";
import { SW, swDense, swLine, SWP, swSplash, swUpdate, targetZ } from "./swarm.js";
import { demolish } from "./terraforming.js";
import { bountyTick, wave, wavesState, waveTick } from "./waves.js";
import { MP } from "../multiplayer/session.js";
import { effectsState, ember, puff, ring, shake, smoke, spark, vflash } from "../rendering/effects.js";
import { fowUpdate, VRN, vsnOf } from "../rendering/fog.js";
import { gtopOf } from "../rendering/models/fortifications.js";
import { refreshNear, rmStruct } from "../rendering/structures.js";
import { autoPaths } from "./auto-paths.js";
import { gh } from "../world/terrain-queries.js";
import { markP, markT } from "../world/terrain-invalidation.js";
import { mcCorpse } from "../rendering/unit-animation.js";
import { hudDisplayState, kingSay } from "../ui/hud-state.js";
import { calcFD } from "../world/connectivity.js";
import { mmTile } from "../world/minimap.js";
import { GF, mkG } from "../world/pathfinding.js";
import { gOK } from "../world/routes.js";
import { ensureAround } from "../world/terrain.js";
import { CH, HT, LAND, NCX, occ, stairs, ter } from "../world/terrain-state.js";
import { LVO, solid } from "../world/traversal.js";

export const simulationState = {
  SIMTK: 0,
  shelOn: false,
  shelRel: 0,
};

export const SEPM = new Map();
let SEPN = new Int32Array(1024);
const SEPDX = [1, 0.7071, 0, -0.7071, -1, -0.7071, 0, 0.7071],
  SEPDY = [0, 0.7071, 1, 0.7071, 0, -0.7071, -1, -0.7071];

const ENVCAPG = 700,
  ENVCAPF = 350;
export function update0(dt) {
  simulationState.SIMTK++;
  zombieLanesState.lfBud = 3;
  extraSim(dt);
  fgTick(dt);
  sessionState.time += dt;
  autoPaths();
  eventsTick();
  if (sessionState.inGame) fowUpdate(dt);
  if (RS.on) {
    RS.t += dt * throneK();
    if (RS.t >= RT_TIME) finishResearch();
    else {
      hudDisplayState.msgS = "Researching Masonry " + Math.floor((RS.t / RT_TIME) * 100) + "%";
      hudDisplayState.msgT = 1;
    }
  }
  updateCamps(dt);
  updateRuins(dt);
  if (sessionState.inGame) updateHordes(dt);
  sessionState.fdT -= dt;
  if (sessionState.fdDirty && sessionState.fdT <= 0) {
    calcFD();
    sessionState.fdT = 0.4;
  }
  /* the message line lasts longer or shorter with the option (#248) */
  if (hudDisplayState.msgT > 0) hudDisplayState.msgT -= dt / (hudDisplayState.msgK || 1);
  if (sessionState.bannerT > 0) sessionState.bannerT -= dt;
  if (sessionState.queue.length) {
    const seen = new Set();
    for (let i = 0; i < sessionState.queue.length; i++) {
      const q = sessionState.queue[i];
      if (q.b.type !== "castle" && !sessionState.structs.includes(q.b)) {
        setPl(q.b.pl | 0);
        q.b = HOMEC();
        setPl(LPL());
      }
      if (seen.has(q.b)) continue;
      seen.add(q.b);
      q.left -= dt * (bastionHas(q.b.pl | 0, "warroom") ? 1.15 : 1);
      if (q.left <= 0) {
        sessionState.queue.splice(i, 1);
        i--;
        /* a pack of war dogs comes out together */
        for (let k = q.type === "dog" ? DOGPACK : 1; k > 0; k--) {
          const p = spawnPos(q.b);
          setPl(q.b.pl | 0);
          const nu = mkU(0, q.type, p.x + (k - 1) * 9, p.y);
          sessionState.units.push(nu);
          if (nu.type === "king" || nu.type === "guard") royalSpawn(nu, q.b);
          {
            const RC = q.b.type === "castle" ? q.b.rally : null;
            if (RC && nu.type === "peasant") {
              const rtx = Math.floor(RC.x / TS),
                rty = Math.floor(RC.y / TS),
                rj = { 2: "w", 3: "s", 4: "g" }[ter[rty * TW + rtx]];
              if (rj && exposed(rtx, rty) && reach(rtx, rty)) {
                nu.job = rj;
                nu.tl = rty * TW + rtx;
              } else nu.o = { x: RC.x + rnd(-25, 25), y: RC.y + rnd(-25, 25), g: mkG(rtx, rty, p.x / TS, p.y / TS) };
            }
          }
          {
            const R = q.b.type === "barracks" ? q.b.rally : null;
            if (R && nu.type !== "peasant") {
              nu.o = {
                x: R.x + rnd(-25, 25),
                y: R.y + rnd(-25, 25),
                g: mkG(Math.floor(R.x / TS), Math.floor(R.y / TS), p.x / TS, p.y / TS),
              };
            }
          }
          setPl(LPL());
        }
        snd("spawn");
      }
    }
  }
  selectionState.pendB = false;
  for (const s of sessionState.structs) {
    if (s.dem && s.hp > 0) {
      selectionState.pendB = true;
      let w = 0;
      {
        const dr = TS * 1.6,
          Q = ugNear(0, s.x, s.y, s.rad * 1.42 + dr);
        for (let q = 0; q < Q.length; q++) {
          const u = UGU[Q[q]];
          if (u.t === 0 && u.type === "peasant" && u.job === "r" && !u.carry && edgeDist(s, u.x, u.y) < dr) w++;
        }
      }
      s.dp = (s.dp || 0) + dt * w * 1.4;
      if (!w) {
        s.at = (s.at || 0) - dt;
        if (s.at <= 0) {
          s.at = 2;
          let bu = null,
            bd = 1e12;
          if (!RHAS[s.pl | 0].b)
            for (const u of sessionState.units)
              if (
                u.t === 0 &&
                u.type === "peasant" &&
                u.hp > 0 &&
                !u.carry &&
                !u.gar &&
                (!MP.on || (u.pl | 0) === (s.pl | 0))
              ) {
                const d = dist(u.x, u.y, s.x, s.y);
                if (d < bd) {
                  bd = d;
                  bu = u;
                }
              }
          if (bu) {
            bu.job = "r";
            bu.o = null;
            bu.tl = -1;
          }
        }
      }
      if (w && Math.random() < 0.08) puff(s.x + rnd(-20, 20), s.y + rnd(-20, 20), "#b9a68a", 3, 50);
      if (s.dp >= Math.max(2.5, s.bt * 0.25)) demolish(s);
    }
  }
  for (const s of sessionState.structs)
    if (s.prog < 1) {
      if (!(s.unr > sessionState.time) && s.t === 0) selectionState.pendB = true;
      let w = 0;
      {
        /* peasants work from the edge of the site: its half width plus a tile and a half (a 2x2 site: the old 2.4 tiles) */
        const wr = TS * 1.6,
          Q = ugNear(0, s.x, s.y, s.rad * 1.42 + wr);
        for (let q = 0; q < Q.length; q++) {
          const u = UGU[Q[q]];
          if (u.t === 0 && u.type === "peasant" && u.job === "r" && !u.carry && edgeDist(s, u.x, u.y) < wr) w++;
        }
      }
      if (!w && s.t === 0 && !simulationState.shelOn && !(s.unr > sessionState.time)) {
        s.at = (s.at || 0) - dt;
        if (s.at <= 0) {
          s.at = 3;
          const p = s.pl | 0;
          let nb = 0,
            ns = 0;
          for (const q of sessionState.structs) if (q.t === 0 && (q.pl | 0) === p && q.prog < 1) ns++;
          for (const u of sessionState.units)
            if (u.t === 0 && u.type === "peasant" && u.hp > 0 && (u.pl | 0) === p && u.job === "r" && u.role !== "r")
              nb++;
          if (nb < Math.min(ns * 2, 6)) {
            let bu = null,
              bd = 1e12;
            for (const u of sessionState.units)
              if (
                u.t === 0 &&
                u.type === "peasant" &&
                u.hp > 0 &&
                (u.pl | 0) === p &&
                !u.carry &&
                !u.gar &&
                !u.shel &&
                !u.role &&
                !u.o &&
                u.job !== "f" &&
                u.job !== "p" &&
                u.job !== "r" &&
                u.job !== "t"
              ) {
                const d = dist(u.x, u.y, s.x, s.y);
                if (d < bd) {
                  bd = d;
                  bu = u;
                }
              }
            if (bu) {
              bu.job = "r";
              bu.tl = -1;
              bu.rb = s;
              bu.work = 0;
            }
          }
        }
      }
      const dp = ((dt * w * 1.4) / s.bt) * (w > 0 ? siteK(s) : 1);
      const pg0 = s.prog;
      s.prog = Math.min(1, s.prog + dp);
      if (w > 0 && s.prog < 1 && (simulationState.SIMTK + (s.tx | 0) * 7 + (s.ty | 0)) % 11 === 0)
        puff(s.x, s.y, "#d8cfbf", 3, 26, { soft: 1, T: 0.9, s: 0.3, z: 0.3, vz: 0.5, g: -0.2 });
      if (pg0 < 1 && s.prog >= 1 && s.t === 0) {
        achB(s);
        puff(s.x, s.y, "#ffe066", 16, 70, { T: 1.3, z: 0.4, vz: 3.2, g: -0.8, s: 0.08 });
        puff(s.x, s.y, "#d8cfbf", 8, 80, { soft: 1, T: 1.2, s: 0.45, z: 0.2, vz: 0.5, g: -0.2 });
        vflash(s.x, s.y, (s.bh || LAND) + 0.25, 1.4 + s.sz * 0.6, [1, 0.85, 0.45], 0.7, 1);
      }
      /* a sound at each quarter of the building (suggestion 145): frame of wood, then stone, then the roof */
      if (s.prog < 1 && (s.pl | 0) === LPL() && Math.floor(pg0 * 4) !== Math.floor(s.prog * 4))
        snd(["chop", "stone", "build"][Math.min(2, Math.floor(s.prog * 4) - 1)] || "build", s.x, s.y);
      if (pg0 < 1 && s.prog >= 1 && s.type === "storage") sessionState.fdDirty = true;
      /* a double gate finished: the King has a word for it (v107) */
      if (pg0 < 1 && s.prog >= 1 && s.t === 0 && s.type === "gate" && (s.gl | 0) >= 4 && (s.pl | 0) === LPL())
        kingSay(
          ((s.tx | 0) + (s.ty | 0)) % 2
            ? "Oak and iron, twice over. The dead will wait outside."
            : "A gate worthy of a kingdom. Let them knock.",
          5,
        );
      s.hp = Math.min(s.max, s.hp + s.max * dp * 0.88);
      if (s.prog >= 1 && s.hp > s.max * 0.97) s.hp = s.max;
    }
  ugBuild();
  for (const s of sessionState.structs) s.zq = 0;
  for (const u of sessionState.units) {
    u.buff =
      (u.chT > sessionState.time ? 1.8 : u.wcT > sessionState.time ? u.wcM || 1.35 : 1) *
      (u.t === 0 && RS2.done.era ? 1.1 : 1);
    u.cb = 0;
    if (u.t === 1 && u._tc && u._tc.b && !(u._tc.b.type in T)) u._tc.b.zq = (u._tc.b.zq || 0) + 1;
  }
  /* auras: the King and the captain (+ speed from the captain, suggestion 89), and the bannerman's cheer (suggestion 90) */
  for (const c of sessionState.units)
    if ((c.type === "captain" || c.type === "king" || c.type === "bannerman") && c.t === 0 && c.hp > 0) {
      const kg = c.type === "king",
        bm = c.type === "bannerman",
        R = (kg ? 10 : bm ? 6 : 8) * TS,
        bf = kg ? 1.35 : bm ? 1.15 : 1.25,
        Q = ugNear(0, c.x, c.y, R);
      for (let q = 0; q < Q.length; q++) {
        const a = UGU[Q[q]];
        if (a.t === 0 && a.hp > 0 && dist(a.x, a.y, c.x, c.y) < R) {
          a.buff = Math.max(a.buff, bf);
          if (c.type === "captain") a.cb = 2;
          else if (!a.cb) a.cb = 1;
        }
      }
    }
  shelState(dt);
  for (const u of sessionState.units) {
    u.cd -= dt;
    u.walk -= dt;
    u.hc -= dt;
    const d = T[u.type];
    const ck = ((u.x / TS / CH) | 0) + ((u.y / TS / CH) | 0) * NCX;
    if (ck !== u.ck) {
      u.ck = ck;
      if (u.t === 0 || u.lane >= 0 || !u.home) ensureAround((u.x / TS) | 0, (u.y / TS) | 0, 1);
    }
    u.sT -= dt;
    if (u.sT <= 0) {
      u.sT = 0.6;
      if (u.mv && dist(u.x, u.y, u.px, u.py) < 9) {
        u.det = 0.9;
        u.dir = Math.random() < 0.5 ? 1 : -1;
      }
      u.px = u.x;
      u.py = u.y;
      u.mv = false;
    }
    if (u.t === 0) {
      if (u.shel) {
        shelTick(u, dt);
        continue;
      }
      if (u.gar) {
        const s = u.gar;
        if (s.hp <= 0 || !sessionState.structs.includes(s)) {
          ungar(u);
          u.hp -= 8;
        } else {
          const j = s.garr.indexOf(u),
            sp = garSlot(s, j);
          u.x = sp.x;
          u.y = sp.y;
          u.gz = (s.bh || 0) + gtopOf(s);
          const [b] = targetZ(
            u,
            /* archers on a wall or a tower reach a fifth further (suggestions 47, 72) */
            u.type === "cannon"
              ? d.rng + 80
              : d.rng * GRNG[s.type] * (u.type === "archer" ? 1.2 : 1) * (simWeather() === 1 ? 0.85 : 1) + 20,
          );
          if (b && u.cd <= 0 && (b.type in T || u.type === "cannon")) hit(u, b);
          u.walk = 0;
        }
        continue;
      }
      if (u.goG) {
        const s = u.goG;
        if (!sessionState.structs.includes(s) || s.hp <= 0) u.goG = null;
        else if (
          s.tiles.some(([tx, ty]) => {
            const L = TS * ((u.o ? 1 : u.goR || 1) + 0.35);
            return Math.abs(u.x - (tx + 0.5) * TS) < L && Math.abs(u.y - (ty + 0.5) * TS) < L;
          })
        ) {
          u.goG = null;
          u.o = null;
          garrison(u, s);
          continue;
        } else if (!u.o) {
          const near = s.tiles.some(
            ([tx, ty]) => Math.abs(u.x - (tx + 0.5) * TS) < TS * 3.2 && Math.abs(u.y - (ty + 0.5) * TS) < TS * 3.2,
          );
          if (near) {
            u.goG = null;
            garrison(u, s);
            continue;
          }
          if ((u.goT = (u.goT || 0) + 1) <= 2) {
            const tp = garTarget(s, u);
            u.goR = tp.r;
            u.o = { x: tp.x, y: tp.y, g: mkG(Math.floor(tp.x / TS), Math.floor(tp.y / TS), u.x / TS, u.y / TS), f: 1 };
          } else {
            u.goG = null;
            u.goT = 0;
          }
        }
      }
      if (u.type === "peasant") {
        if (
          simulationState.shelOn &&
          u.nso &&
          !u.o &&
          !u.carry &&
          u.tl < 0 &&
          (u.noT || 0) > 0.6 &&
          (u.job === "w" || u.job === "s" || u.job === "g")
        )
          u.nso = 0;
        const sg = simulationState.shelOn && u.role !== "r" && (!u.nso || (!u.o && !u.job && !u.carry));
        if (u.onF && (sg || u.job !== "f" || u.o || !wkLive(u))) farmOff(u);
        if (sg) shelGo(u, dt);
        else peasant(u, dt);
        continue;
      }
      if (u.rg && u.cap && u.cap.hp > 0 && u.cap.type === "king" && !u.fg && royalEscort(u, d, dt)) continue;
      if (u.fg) {
        fgUnit(u, dt);
        continue;
      }
      if (u.o && u.o.f) {
        walk(u, dt);
        if (!u.o) {
          u.ret = false;
          u.gx = u.x;
          u.gy = u.y;
        }
        continue;
      }
      if (u.dk && !u.o && lightingState.LITL.length && (u.lgT = (u.lgT || 0) - dt) <= 0) {
        u.lgT = 1.5;
        toLight(u);
      }
      if (u.cap && !u.o && u.hc <= 0) {
        u.hc = 0.7;
        const C = u.cap,
          j = C.sq ? C.sq.indexOf(u) : -1;
        if (j >= 0) {
          const s = slotPos(C, j);
          /* the King's followers stand ahead of him: when that is inside a wall or a cliff (he faces it) they take the same place behind */
          if (C.type === "king" && !u.rg && solid(Math.floor(s.x / TS), Math.floor(s.y / TS))) {
            s.x = 2 * C.x - s.x;
            s.y = 2 * C.y - s.y;
          }
          if (dist(u.x, u.y, s.x, s.y) > 46) u.o = { x: s.x, y: s.y, g: capField(C) };
        }
      }
      const stn = u.stn || "agg",
        inR = (bd) => bd <= d.rng + d.r;
      if (stn === "hold") {
        u.o = null;
        const [b, bd] = targetZ(u, d.rng + d.r + 2);
        if (b) {
          u.face = Math.atan2(b.x - u.x, b.y - u.y);
          if (inR(bd) && u.cd <= 0) hit(u, b);
        }
        continue;
      }
      if (u.fpos && !u.o) {
        const P = u.fpos,
          [b, bd] = targetZ(u, d.rng + d.r + TS * 1.1);
        if (b && dist(b.x, b.y, P.x, P.y) < TS * 1.1 + d.rng + d.r) {
          if (inR(bd)) {
            if (u.cd <= 0) hit(u, b);
          } else if (stn === "def") {
            /* defensive: strike what comes into reach, never step out of the formation slot */
            if (dist(u.x, u.y, P.x, P.y) > 6) moveTo(u, P.x, P.y, dt);
            else u.face = Math.atan2(b.x - u.x, b.y - u.y);
          } else if (u.type !== "cannon" && u.type !== "archer" && dist(u.x, u.y, P.x, P.y) < TS * 0.7) chase(u, b, dt);
          else if (dist(u.x, u.y, P.x, P.y) > 6) moveTo(u, P.x, P.y, dt);
        } else if (dist(u.x, u.y, P.x, P.y) > 6) moveTo(u, P.x, P.y, dt);
        else u.face = P.fm;
        continue;
      }
      if (stn === "def") {
        if (u.gx === undefined) {
          u.gx = u.x;
          u.gy = u.y;
        }
        if (u.o && !u.ret) {
          const [b, bd] = targetZ(u, d.rng + d.r + 2);
          if (b && inR(bd)) {
            if (u.cd <= 0) hit(u, b);
          } else walk(u, dt);
          continue;
        }
        /* defensive: it fights where it stands (like Halt, but it walks back to its post when pushed off and obeys move orders); it no longer runs out after enemies */
        const [b, bd] = targetZ(u, d.rng + d.r + 2);
        if (b && inR(bd)) {
          u.o = null;
          u.ret = false;
          u.face = Math.atan2(b.x - u.x, b.y - u.y);
          if (u.cd <= 0) hit(u, b);
          continue;
        }
        if (u.o) {
          walk(u, dt);
          if (!u.o) u.ret = false;
          continue;
        }
        if (dist(u.x, u.y, u.gx, u.gy) > TS * 1.5) {
          u.o = { x: u.gx, y: u.gy, g: mkG(Math.floor(u.gx / TS), Math.floor(u.gy / TS), u.x / TS, u.y / TS) };
          u.ret = true;
        }
        continue;
      }
      const [b, bd] = targetZ(u, u.o ? 110 : u.type === "cannon" ? d.rng : TS * 8.5);
      if (b) {
        if (inR(bd)) {
          if (u.cd <= 0) hit(u, b);
        } else chase(u, b, dt);
      } else if (u.o) walk(u, dt);
      else if (u.type === "king" && u.fm !== undefined) u.face = u.fm;
    } else if (u.t === 2) aiUnit(u, d, dt);
    else zomb(u, d, dt);
  }
  swUpdate(dt);
  waveTick();
  nightTick(dt);
  darkTick(dt);
  priceTick(dt);
  saplTick(dt);
  roleTick(dt);
  acidTick(dt);
  fireTick(dt);
  for (const bm of sessionState.units)
    if (bm.type === "bannerman" && bm.t === 0 && bm.hp > 0) {
      bm.h2 = (bm.h2 || 0) - dt;
      let inj = null;
      const HQ = ugNear(0, bm.x, bm.y, HEAL_R, true).slice();
      for (let q = 0; q < HQ.length; q++) {
        const a = UGU[HQ[q]];
        if (a.t === 0 && a.hp > 0 && dist(a.x, a.y, bm.x, bm.y) < HEAL_R) {
          const mx = T[a.type].hp;
          a.cd -= dt * 0.2;
          if (a.hp < mx) {
            a.hp = Math.min(mx, a.hp + HEAL_RATE * dt);
            if (Math.random() < 0.2) inj = a;
          }
        }
      }
      if (bm.h2 <= 0 && inj) {
        bm.h2 = 0.4;
        puff(inj.x, inj.y, "#7dffa0", 2, 22);
        snd("heal", inj.x, inj.y);
      }
    }
  for (const en of sessionState.units)
    if (en.t === 0 && en.type === "envoy" && en.hp > 0 && !en.gar)
      for (const b of BASES) {
        if (!b.alive || (b.envT || 0) > sessionState.time || dist(b.x, b.y, en.x, en.y) > TS * 8) continue;
        if (baseTrait(b) === "wary" && !b.wrf) {
          b.wrf = 1;
          b.envT = sessionState.time + 60;
          snd("err");
          hudDisplayState.msgS = "The envoy is turned away by " + campLabel(b) + ": a wary camp needs a second visit";
          hudDisplayState.msgT = 6;
          break;
        }
        const pe = en.pl | 0,
          R = playersState.RESP[pe] || playersState.RESP[0],
          mm = (baseTrait(b) === "merchant" ? 1.5 : 1) * renownMul(pe),
          mu = Math.max(0.25, 1 - 0.25 * (b.envN | 0)),
          g = Math.min(
            Math.round((80 + Math.min(sessionState.waveN, 20) * 8) * mu * mm),
            Math.max(0, ENVCAPG - (b.envG | 0)),
          ),
          f = Math.min(
            Math.round((40 + Math.min(sessionState.waveN, 20) * 4) * mu * mm),
            Math.max(0, ENVCAPF - (b.envF | 0)),
          );
        /* tribute per camp: each visit pays 25 % less (floor 25 %) and a camp gives at most ENVCAPG gold and ENVCAPF food in all; fields absent in old saves = 0 */
        if (g <= 0 && f <= 0) {
          b.envT = sessionState.time + 300;
          hudDisplayState.msgS = "This rebel camp has nothing left to give";
          hudDisplayState.msgT = 5;
          continue;
        }
        R.g += g;
        R.f = (R.f || 0) + f;
        b.envN = (b.envN | 0) + 1;
        b.envG = (b.envG | 0) + g;
        b.envF = (b.envF | 0) + f;
        b.envT = sessionState.time + 300;
        en.hp = 0;
        en.nokill = true;
        snd("envoy");
        hudDisplayState.msgS = "Tribute of " + campLabel(b) + ": +" + g + " gold, +" + f + " food";
        hudDisplayState.msgT = 6;
        break;
      }
  for (const en of sessionState.units)
    if (en.t === 0 && en.type === "engineer" && en.hp > 0 && !en.gar)
      for (const x of sessionState.structs)
        if (
          x.t === 0 &&
          x.prog >= 1 &&
          x.hp > 0 &&
          (x.pl | 0) === (en.pl | 0) &&
          x.hp < (x.max || SH[x.type] || 0) &&
          dist(x.x, x.y, en.x, en.y) < TS * 3
        )
          x.hp = Math.min(x.max || SH[x.type], x.hp + dt * 12);
  for (const sp of sessionState.structs)
    if (sp.t === 0 && sp.type === "sappers" && sp.prog >= 1 && sp.hp > 0)
      for (const x of sessionState.structs)
        if (
          x !== sp &&
          x.t === 0 &&
          x.prog >= 1 &&
          x.hp > 0 &&
          (x.pl | 0) === (sp.pl | 0) &&
          x.hp < (x.max || SH[x.type] || 0) &&
          dist(x.x, x.y, sp.x, sp.y) < TS * 8
        )
          x.hp = Math.min(x.max || SH[x.type], x.hp + dt * 2);
  for (const so of sessionState.structs)
    if (so.t === 0 && so.type === "orchard" && so.prog >= 1 && so.hp > 0) {
      so.fw = (so.fw || 0) + dt;
      if (so.fw >= 6) {
        so.fw -= 6;
        playersState.RESP[so.pl | 0].f += 2;
        puff(so.x, so.y, "#f2d060", 3, 30, { T: 0.8, z: 0.4, vz: 1.4, g: -0.6, s: 0.06 });
      }
    }
  /* the King mends at home (#123): within 14 tiles of the middle of his own castle, 1.5 % of his life a second while he is not struck */
  for (const k of sessionState.units)
    if (k.type === "king" && k.t === 0 && k.hp > 0 && !(k.hurt > 0)) {
      const c = CASTLES()[k.pl | 0],
        mx = T.king.hp;
      if (c && c.hp > 0 && k.hp < mx && dist(k.x, k.y, c.x, c.y) < TS * 14)
        k.hp = Math.min(mx, k.hp + mx * (((k.kt | 0) >> 11) & 1 ? 0.03 : 0.015) * dt);
    }
  /* the King's mount (#121): with a stable in his kingdom he rides when he has not fought for 5 seconds (no blow given, no life
     lost), twice as fast (movement.js reads `hs`); a blow or a wound puts him back on foot */
  for (const k of sessionState.units)
    if (k.type === "king" && k.t === 0 && k.hp > 0) {
      if (k.cd > 0 || k.hp < (k.hq == null ? k.hp : k.hq)) k.ft = sessionState.time;
      k.hq = k.hp;
      k.hs = !k.gar && sessionState.time - (k.ft == null ? -99 : k.ft) > 5 && bastionHas(k.pl | 0, "stable") ? 1 : 0;
    }
  /* the losses that do not break the morale: walls, paths, traps */
  const NOMOR = { wall: 1, gate: 1, tower: 1, path: 1, trap: 1, spikes: 1 };
  /* once a second: a building of the kingdoms not struck for 20 s and out of a raid mends 0.4 % of its life (suggestion 13); every
     finished house brings a sixtieth of food, one a minute (suggestion 15) */
  if (Math.floor(sessionState.time) !== Math.floor(sessionState.time - dt))
    for (const s of sessionState.structs) {
      if (s.t !== 0 || s.prog < 1 || s.hp <= 0) continue;
      if (s.type === "house" && playersState.RESP[s.pl | 0]) playersState.RESP[s.pl | 0].f += 1 / 60;
      /* the King's rampart falls when its time is up (suggestion 210) */
      if (s.tmpT && s.tmpT <= sessionState.time && s.hp > 0) {
        s.hp = 0;
        s.noCrumble = true;
        continue;
      }
      /* the mercenaries hired at a tavern step out (suggestion 74, economy.js) */
      if (s.mq > 0) {
        const p0 = playersState.CURPL;
        setPl(s.pl | 0);
        for (; s.mq > 0; s.mq--) {
          const q = spawnPos(s),
            m = mkU(0, "knight", q.x, q.y);
          m.merc = 1;
          sessionState.units.push(m);
        }
        setPl(p0);
      }
      /* a barracks tends the wounded beside it: 3 % of their life a second (suggestion 67) */
      if (s.type === "barracks")
        for (const a of sessionState.units)
          if (
            a.t === 0 &&
            a.hp > 0 &&
            a.type !== "peasant" &&
            (a.pl | 0) === (s.pl | 0) &&
            edgeDist(s, a.x, a.y) < TS * 4
          ) {
            const mh = a.max || T[a.type].hp;
            if (a.hp < mh) a.hp = Math.min(mh, a.hp + mh * 0.03);
          }
      if (s.hp < s.max && !wavesState.waveOn && sessionState.time - (s.hitT == null ? -1e9 : s.hitT) > 20)
        s.hp = Math.min(s.max, s.hp + s.max * 0.004);
    }
  if (Math.floor(sessionState.time) !== Math.floor(sessionState.time - dt)) {
    lootTick();
    bountyTick();
    /* the militiamen of the call to arms go back to work (suggestion 103, king-skills.js) */
    for (const u of sessionState.units)
      if (u.milT && u.milT <= sessionState.time && u.hp > 0) {
        const f = u.hp / (u.max || T.spearman.hp);
        if (u.cap) leaveSquad(u);
        u.type = "peasant";
        u.max = undefined;
        u.hp = Math.max(1, T.peasant.hp * f);
        u.milT = 0;
        u.o = null;
        u.stn = undefined;
        u.am = 0;
        u.pat = null;
      }
    /* squires (suggestion 247): a soldier who has followed his King for two minutes becomes his squire, a tenth stronger for good */
    for (const k of sessionState.units)
      if (k.type === "king" && k.t === 0 && k.hp > 0 && k.sq)
        for (const u of k.sq)
          if (u.hp > 0 && !u.rg && !u.squ && (u.sqT = (u.sqT | 0) + 1) >= 120) {
            u.squ = 1;
            if ((u.pl | 0) === LPL()) {
              hudDisplayState.msgS = "A soldier becomes the King's squire";
              hudDisplayState.msgT = 3;
              kingSay("Walk beside me, squire.");
            }
          }
    /* morale comes back after five minutes without a loss (#270) */
    const c = PCAS(LPL());
    if (c && Math.floor(sessionState.time - (c.lossT || 0)) === 300) {
      hudDisplayState.msgS = "High morale: no building lost for 5 minutes - peasants work 10 % faster";
      hudDisplayState.msgT = 4;
    }
  }
  /* the badly wounded (under a quarter of their life), idle and out of reach of any foe, walk back to the nearest barracks of their
     kingdom to be tended (suggestion 66); the men on Halt keep their place. Once a second */
  if (Math.floor(sessionState.time) !== Math.floor(sessionState.time - dt))
    for (const u of sessionState.units) {
      if (
        u.t !== 0 ||
        u.hp <= 0 ||
        u.type === "peasant" ||
        u.type === "king" ||
        u.o ||
        u.gar ||
        u.shel ||
        u.stn === "hold"
      )
        continue;
      const mh = u.max || T[u.type].hp;
      if (u.hp >= mh * 0.25 || targetZ(u, TS * 5)[0]) continue;
      let b = null,
        bd = 1e9;
      for (const s of sessionState.structs)
        if (s.t === 0 && s.type === "barracks" && s.prog >= 1 && (s.pl | 0) === (u.pl | 0)) {
          const dd = dist(u.x, u.y, s.x, s.y);
          if (dd < bd) {
            bd = dd;
            b = s;
          }
        }
      if (b && edgeDist(b, u.x, u.y) > TS * 3) {
        u.o = { x: b.x, y: b.y, g: mkG(b.tx, b.ty, b.sz, b.sz) };
        u.ret = false;
      }
    }
  /* attack-move (suggestion 63), four times a second: a soldier on the march who sees a foe within his reach and three tiles drops
     the march and fights (his stance does the rest) */
  if (Math.floor(sessionState.time * 4) !== Math.floor((sessionState.time - dt) * 4))
    for (const u of sessionState.units)
      if (u.am && u.t === 0 && u.hp > 0) {
        if (!u.o) {
          u.am = 0;
          continue;
        }
        const [z] = targetZ(u, T[u.type].rng + TS * 3);
        if (z) {
          u.o = null;
          u.am = 0;
          u.stn = "agg";
        }
      }
  /* nobody stays inside the walls of a building (#245): looked at once a second, the men of the kingdoms on foot */
  if (Math.floor(sessionState.time) !== Math.floor(sessionState.time - dt))
    for (const u of sessionState.units)
      if (u.t === 0 && u.hp > 0 && !u.gar && !u.shel && !u.onF && !u.cap && !(u.dy > 0 && u.fl)) {
        const tx = Math.floor(u.x / TS),
          ty = Math.floor(u.y / TS);
        if (solid(tx, ty)) eject(u, tx, ty);
      }
  /* patrols (#170): a soldier with a patrol and no order walks to its other end; one that was drawn away (a fight, a push) goes back
     to the end he was walking to. Looked at once a second */
  if (Math.floor(sessionState.time) !== Math.floor(sessionState.time - dt))
    for (const u of sessionState.units)
      if (u.pat && u.t === 0 && u.hp > 0) {
        if (u.gar || u.cap || u.rg || u.shel) {
          u.pat = null;
          continue;
        }
        if (u.o) continue;
        /* the stops, then the one he walks to; with more than two stops he goes round them in order (suggestion 69) */
        const P = u.pat,
          L = P.length - 1,
          n = L >> 1;
        if (dist(u.x, u.y, P[P[L] * 2], P[P[L] * 2 + 1]) < TS * 2.5) P[L] = (P[L] + 1) % n;
        const ex = P[P[L] * 2],
          ey = P[P[L] * 2 + 1];
        u.o = { x: ex, y: ey, g: mkG(Math.floor(ex / TS), Math.floor(ey / TS), u.x / TS, u.y / TS) };
      }
  /* the legendary sword (#163), a quest in three steps kept on the King (`lq`): 1 a boss has fallen (its shard), 2 a royal forge stands in
     his kingdom, 3 he reaches level 3 and the sword is forged: from then his blows strike half as hard again (combat.js and
     king-strike.js read `lq === 3`). Looked at once a second */
  if (Math.floor(sessionState.time) !== Math.floor(sessionState.time - dt))
    for (const k of sessionState.units)
      if (k.type === "king" && k.t === 0 && k.hp > 0 && (k.lq | 0) < 3) {
        const q = k.lq | 0,
          ok =
            q === 0
              ? (sessionState.jrn || []).some((e) => e[1] === 1)
              : q === 1
                ? bastionHas(k.pl | 0, "forge")
                : (k.kxp | 0) >= 70;
        if (ok) {
          k.lq = q + 1;
          ring(k.x, k.y, "#ffd23c", 26, 300);
          if ((k.pl | 0) === LPL()) {
            sessionState.bannerT = 5;
            sessionState.bannerS = q === 2 ? "THE LEGENDARY SWORD IS FORGED" : "THE LEGENDARY SWORD";
            sessionState.bannerS2 =
              q === 0
                ? "A shard of the old blade lay in the boss. Build a royal forge"
                : q === 1
                  ? "The forge is ready. The King must reach level 3 to wield it"
                  : "The blows of the King strike half as hard again";
            snd("fanfare");
          }
        }
      }
  /* the planted banner of a King (#158): the men of his kingdom within 10 tiles of it are marked, a marked man strikes a fifth harder
     (gameplay/combat.js reads `kbu`); a ring shows it every second and a half */
  for (const k of sessionState.units)
    if (k.type === "king" && k.t === 0 && k.kbt > sessionState.time) {
      for (const a of sessionState.units)
        if (a.t === 0 && a.hp > 0 && (a.pl | 0) === (k.pl | 0) && dist(a.x, a.y, k.kbx, k.kby) < TS * 10)
          a.kbu = sessionState.time + 0.5;
      if (Math.floor(sessionState.time / 1.5) !== Math.floor((sessionState.time - dt) / 1.5)) {
        ring(k.kbx, k.kby, "#ffd23c", 30, 400);
        puff(k.kbx, k.kby, "#ffe9a0", 6, 40, { z: 3, vz: 2.5, g: -0.4 });
      }
    }
  /* between two waves the peasants mend what was struck (#180): while no wave is on, every damaged finished building of a kingdom that
     still has a peasant regains half a percent of its life a second. Nobody is seen walking to it */
  if (!wavesState.waveOn) {
    const has = [false, false];
    for (const a of sessionState.units) if (a.t === 0 && a.type === "peasant" && a.hp > 0) has[a.pl | 0] = true;
    for (const s of sessionState.structs)
      if (s.t === 0 && s.prog >= 1 && s.hp > 0 && has[s.pl | 0]) {
        const mx = s.max || SH[s.type] || 0;
        if (s.hp < mx) s.hp = Math.min(mx, s.hp + mx * 0.005 * dt);
      }
  }
  /* food spoils (#185): what a kingdom holds over 400, plus 400 a granary, rots at 2 a second */
  for (let p = 0; p < playersState.RESP.length; p++) {
    const Rp = playersState.RESP[p];
    if (!Rp || !(Rp.f > 400)) continue;
    let cap = 400;
    for (const s of sessionState.structs)
      if (s.t === 0 && s.type === "granary" && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === p) cap += 400;
    if (Rp.f > cap) Rp.f = Math.max(cap, Rp.f - 2 * dt);
  }
  /* houses grow by themselves (#140): every 4 minutes a finished house gains a level, two at most, and each level lodges 2 more
     (gameplay/economy.js popCap) */
  for (const so of sessionState.structs)
    if (so.t === 0 && so.type === "house" && so.prog >= 1 && so.hp > 0 && (so.lv | 0) < 2) {
      so.la = (so.la || 0) + dt;
      if (so.la >= 240) {
        so.la = 0;
        so.lv = (so.lv | 0) + 1;
        puff(so.x, so.y, "#ffe9a0", 10, 70, { z: 2, vz: 1.5 });
        if ((so.pl | 0) === LPL()) {
          hudDisplayState.msgS = "A house has grown: room for 2 more";
          hudDisplayState.msgT = 4;
        }
      }
    }
  /* the wounded go to the sanctuary by themselves (#138): an idle soldier under half his life walks to the nearest one of his kingdom
     (it heals in its radius). Looked at twice a second, a few units a tick */
  for (const a of sessionState.units)
    if (
      a.t === 0 &&
      a.hp > 0 &&
      !a.o &&
      !a.cap &&
      !a.gar &&
      a.type !== "peasant" &&
      a.type !== "king" &&
      a.type in T &&
      a.hp < T[a.type].hp * 0.5 &&
      ((a.uid + ((sessionState.time * 2) | 0)) & 7) === 0
    ) {
      let b = null,
        bd = 1e18;
      for (const s of sessionState.structs)
        if (s.t === 0 && s.type === "sanctuary" && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === (a.pl | 0)) {
          const q = (s.x - a.x) * (s.x - a.x) + (s.y - a.y) * (s.y - a.y);
          if (q < bd) {
            bd = q;
            b = s;
          }
        }
      if (b && bd > HEAL_R * HEAL_R * 0.5 && bd < TS * 120 * (TS * 120)) {
        const tx = b.x,
          ty = b.y + (b.sz / 2 + 2) * TS;
        a.o = { x: tx, y: ty, g: mkG(Math.floor(tx / TS), Math.floor(ty / TS), a.x / TS, a.y / TS) };
      }
    }
  /* the mine (#137): 2 stone every 6 s. The statue of the King (#139): the men of its kingdom within 12 tiles are marked, and a marked
     man takes 15 % less (gameplay/combat.js reads `stt`) */
  for (const so of sessionState.structs)
    if (so.t === 0 && so.prog >= 1 && so.hp > 0) {
      if (so.type === "sawmill") {
        /* the sawmill (#182): 2 wood every 6 s for each finished forester's hut of the kingdom within 16 tiles, three huts at most */
        so.fw = (so.fw || 0) + dt;
        if (so.fw >= 6) {
          so.fw -= 6;
          let n = 0;
          for (const q of sessionState.structs)
            if (q.type === "forester" && q.t === 0 && q.prog >= 1 && q.hp > 0 && (q.pl | 0) === (so.pl | 0) && n < 3)
              if (dist(q.x, q.y, so.x, so.y) < TS * 16) n++;
          if (n) {
            playersState.RESP[so.pl | 0].w += 2 * n;
            puff(so.x, so.y, "#c9a070", 3, 30, { T: 0.8, z: 0.4, vz: 1.4, g: -0.6, s: 0.06 });
          }
        }
      } else if (so.type === "magetower") {
        /* the mage tower (#176): every 6 s a bolt on the strongest of the big ones within 30 tiles, or on the thickest of the horde:
           420 to the one it strikes, 200 to forty bodies around */
        so.cd = (so.cd || 0) - dt;
        if (so.cd <= 0) {
          let b = null;
          for (const z of sessionState.units)
            if (z.t === 1 && z.hp > 0 && dist(z.x, z.y, so.x, so.y) < TS * 30 && (!b || z.hp > b.hp)) b = z;
          let tx = 0,
            ty = 0;
          if (b) {
            tx = b.x;
            ty = b.y;
          } else {
            const i = swDense(so.x, so.y, 0, TS * 30);
            if (i >= 0) {
              tx = SW.x[i];
              ty = SW.y[i];
            }
          }
          if (tx) {
            so.cd = 6;
            if (b) {
              b.hp -= 420;
              b.hurt = 0.3;
            }
            if (SW.n) swSplash(tx, ty, TS * 3.5, 200, 40);
            sessionState.fx.push({ x1: so.x, y1: so.y, x2: tx, y2: ty, t: 0.25, T: 0.25, a: true, f: 1 });
            ring(tx, ty, "#b46bff", 30, 300);
            puff(tx, ty, "#c77dff", 16, 120, { T: 0.6, z: 0.6, vz: 2, g: -1, s: 0.2 });
            snd("boom", tx, ty);
          } else so.cd = 0.5;
        }
      } else if (so.type === "mine") {
        so.fw = (so.fw || 0) + dt;
        if (so.fw >= 6) {
          so.fw -= 6;
          /* the vein runs thin (suggestion 123): after 400 loads (800 stone) a mine gives half, after 800 a quarter; pull it down and dig anew */
          so.mn = (so.mn || 0) + 1;
          playersState.RESP[so.pl | 0].s += so.mn > 400 ? (so.mn > 800 ? 0.5 : 1) : 2;
          if ((so.mn === 401 || so.mn === 801) && (so.pl | 0) === LPL()) {
            hudDisplayState.msgS = "A mine's vein runs thin - build a new one elsewhere";
            hudDisplayState.msgT = 4;
          }
          puff(so.x, so.y, "#b8b8b0", 3, 30, { T: 0.8, z: 0.4, vz: 1.4, g: -0.6, s: 0.06 });
        }
      } else if (so.type === "statue") {
        for (const a of sessionState.units)
          if (a.t === 0 && a.hp > 0 && (a.pl | 0) === (so.pl | 0) && dist(a.x, a.y, so.x, so.y) < TS * 12)
            a.stt = sessionState.time + 0.5;
      }
    }
  /* fishing port (#90): 3 food every 6 s */
  for (const so of sessionState.structs)
    if (so.t === 0 && so.type === "port" && so.prog >= 1 && so.hp > 0) {
      so.fw = (so.fw || 0) + dt;
      if (so.fw >= 6) {
        so.fw -= 6;
        playersState.RESP[so.pl | 0].f += 3;
        puff(so.x, so.y, "#8fd0ff", 3, 30, { T: 0.8, z: 0.4, vz: 1.4, g: -0.6, s: 0.06 });
      }
    }
  for (const sb of sessionState.structs)
    if (sb.t === 0 && (sb.type === "sanctuary" || sb.type === "bell") && sb.prog >= 1 && sb.hp > 0) {
      const R = sb.type === "bell" ? HEAL_R * 1.15 : HEAL_R;
      sb.h2 = (sb.h2 || 0) - dt;
      let inj = null;
      const HQ = ugNear(0, sb.x, sb.y, R, true).slice();
      for (let q = 0; q < HQ.length; q++) {
        const a = UGU[HQ[q]];
        if (a.t === 0 && a.hp > 0 && dist(a.x, a.y, sb.x, sb.y) < R) {
          if (sb.type === "bell") a.cd -= dt * 0.15;
          else {
            const mx = T[a.type].hp;
            if (a.hp < mx) {
              a.hp = Math.min(mx, a.hp + HEAL_RATE * dt * 0.8);
              inj = a;
            }
          }
        }
      }
      if (sb.h2 <= 0 && inj) {
        sb.h2 = 0.6;
        puff(inj.x, inj.y, "#ffe08a", 2, 22);
        snd("heal", inj.x, inj.y);
      }
    }
  for (const s of sessionState.structs)
    if (s.hp < (SH[s.type] || 1e9) * 0.5 && s.prog >= 1 && Math.random() < dt * 2.2) {
      smoke(s.x, s.y, (s.bh || 1) + 1);
      if (s.hp < (SH[s.type] || 1e9) * 0.25) ember(s.x, s.y);
    }
  for (const s of sessionState.structs)
    if (s.type === "tower" && s.prog >= 1 && !s.weapon) {
      s.cd -= dt;
      if (s.cd > 0) continue;
      const st = s.tier !== 0;
      let [b] = targetZ(s, towerReach(s));
      const own = !!b && b.t !== 0;
      /* linked towers (#181): a tower with nothing in its own reach joins the volley of a tower of its kingdom within 14 tiles that
         shot in the last two seconds, when that mark is no further than its reach and a quarter */
      if (!b || b.t === 0)
        for (const q of sessionState.structs)
          if (
            q !== s &&
            q.type === "tower" &&
            q.t === 0 &&
            (q.pl | 0) === (s.pl | 0) &&
            q.lt > sessionState.time - 2 &&
            /* only a tower that shot at a mark of its own: two towers lent each other their last mark and shot at the empty ground for
               ever (the King, v106: "tour buguée ne s'arrête pas de tirer") */
            q.lo &&
            dist(q.x, q.y, s.x, s.y) < TS * 14 &&
            dist(q.lx, q.ly, s.x, s.y) < towerReach(s) * 1.25
          ) {
            b = { x: q.lx, y: q.ly, t: 1, swarm: 1 };
            break;
          }
      if (!b || b.t === 0) {
        s.cd = 0.3;
        continue;
      }
      /* a volley in keeping with a tower of 8 tiles (#109): 9 arrows of 15 in wood, 12 of 17 in stone (were 5 of 11 and 6 of 12) */
      const n = (st ? 12 : 9) + (towerFort(s) ? 4 : 0),
        dm = (st ? 17 : 15) * (RS2.done.fletch ? 1.4 : 1) * (s.up === 3 ? 1.5 : 1),
        dd = dist(s.x, s.y, b.x, b.y) || 1,
        fl = Math.min(0.75, 0.36 + dd / 1400),
        sw = !(b.type in T),
        cx = b.x + (sw ? ((b.x - s.x) / dd) * TS * 0.9 : 0),
        cy = b.y + (sw ? ((b.y - s.y) / dd) * TS * 0.9 : 0);
      snd("arrow", s.x, s.y);
      for (let k = 0; k < n; k++) {
        const a = Math.random() * 6.2832,
          r = TS * (0.2 + 2.6 * Math.sqrt(Math.random())),
          t = fl + k * 0.035,
          x2 = k ? cx + Math.cos(a) * r : b.x,
          y2 = k ? cy + Math.sin(a) * r : b.y;
        sessionState.fx.push({
          x1: s.x,
          y1: s.y,
          x2,
          y2,
          t,
          T: t,
          a: true,
          arc: 1,
          tw: 1,
          dmg: dm,
          f: s.up === 3 ? 1 : 0,
        });
      }
      s.lx = b.x;
      s.ly = b.y;
      s.lt = sessionState.time;
      s.lo = own ? 1 : 0;
      s.cd = s.up === 2 ? 1.1 : 1.7; /* the tower upgrades (#119): 1 reach (towerReach), 2 rate, 3 fire */
    }
  /* can the owner of s see this spot? (sight of their own buildings and units, same on every machine) */
  function simSeen(pl, x, y) {
    for (const s of sessionState.structs)
      if (s.t === 0 && (s.pl | 0) === pl && s.prog >= 1) {
        const r = vsnOf(s) * TS;
        if (Math.abs(s.x - x) < r && Math.abs(s.y - y) < r && dist(s.x, s.y, x, y) < r) return true;
      }
    for (const u of sessionState.units)
      if (u.t === 0 && u.hp > 0 && !u.shel && (u.pl | 0) === pl) {
        const r = (VRN[u.type] || 9) * TS;
        if (Math.abs(u.x - x) < r && Math.abs(u.y - y) < r && dist(u.x, u.y, x, y) < r) return true;
      }
    return false;
  }
  /* the wall catapults (#179): a stone every 4.5 s on the thick of the horde between 4 and 16 tiles, where the kingdom sees it */
  for (const s of sessionState.structs)
    if (s.cat && s.type === "wall" && s.prog >= 1 && s.hp > 0) {
      s.wcd = (s.wcd || 0) - dt;
      s.rec = Math.max(0, (s.rec || 0) - dt);
      if (s.wcd > 0) continue;
      let tx = 0,
        ty = 0,
        ok = false;
      const i = SW.n ? swDense(s.x, s.y, TS * 4, TS * 16) : -1;
      if (i >= 0 && simSeen(s.pl | 0, SW.x[i], SW.y[i])) {
        tx = SW.x[i];
        ty = SW.y[i];
        ok = true;
      } else {
        let n = 0;
        for (const e of sessionState.units) {
          if (e.t !== 1 || e.hp <= 0 || ++n > 90) continue;
          const dd = dist(s.x, s.y, e.x, e.y);
          if (dd < TS * 4 || dd > TS * 16 || !simSeen(s.pl | 0, e.x, e.y)) continue;
          tx = e.x;
          ty = e.y;
          ok = true;
          break;
        }
      }
      if (!ok) {
        s.wcd = 0.5;
        continue;
      }
      s.aim = Math.atan2(tx - s.x, ty - s.y);
      s.rec = 0.5;
      s.wcd = 4.5;
      snd("trebl", s.x, s.y);
      const Rw = playersState.RESP[s.pl | 0],
        fire = s.amo && Rw && Rw.w >= 2;
      if (fire) Rw.w -= 2;
      sessionState.fx.push({
        k: "rock",
        x1: s.x,
        y1: s.y,
        x2: tx,
        y2: ty,
        t: 1.1,
        T: 1.1,
        a: true,
        h0: (s.bh || 0) + 6,
        r: 60,
        dmg: fire ? 28 : 38,
        fire: fire ? 1 : 0,
        done: 0,
      });
    }
  for (const s of sessionState.structs)
    if (s.weapon && s.prog >= 1) {
      s.wcd = (s.wcd || 0) - dt;
      s.rec = Math.max(0, (s.rec || 0) - dt);
      const tb = s.weapon === "trebuchet";
      if (s.wcd > 0) continue;
      const hh = (s.bh || 0) + (s.type === "tower" ? gtopOf(s) + 1.2 : 3.4);
      const spl = s.pl | 0,
        /* the engine of a tower reaches as far from the walls of the tower as it did from the old two-tile tower */
        wo = s.type === "tower" ? s.sz * 0.375 * TS : 0;
      let b = null;
      if (!tb) {
        [b] = targetZ(s, BALR + wo);
        if (b && (!(b.type in T) || !simSeen(spl, b.x, b.y))) b = null;
      } else {
        let bs = -1,
          n = 0;
        for (const e of sessionState.units) {
          if (e.t !== 1 || e.hp <= 0 || ++n > 90) continue;
          const dd = dist(s.x, s.y, e.x, e.y);
          if (dd < 240 + wo || dd > TRBR + wo || !simSeen(spl, e.x, e.y)) continue;
          let c = 0;
          for (const f of sessionState.units)
            if (f.t === 1 && Math.abs(f.x - e.x) < 110 && Math.abs(f.y - e.y) < 110 && dist(f.x, f.y, e.x, e.y) < 110)
              c++;
          if (c > bs) {
            bs = c;
            b = e;
          }
        }
      }
      if (!b && tb) {
        const i = swDense(s.x, s.y, 240 + wo, TRBR + wo);
        if (i >= 0 && simSeen(spl, SW.x[i], SW.y[i])) {
          SWP.x = SW.x[i];
          SWP.y = SW.y[i];
          SWP.swi = i;
          b = SWP;
        }
      }
      if (!b) {
        s.wcd = 0.5;
        continue;
      }
      s.aim = Math.atan2(b.x - s.x, b.y - s.y);
      s.rec = 0.5;
      if (tb) {
        s.wcd = 6.2;
        snd("trebl", s.x, s.y);
        ring(s.x, s.y, "#d8cfc0", 12, 150);
        shake(0.12);
        sessionState.fx.push({
          k: "rock",
          x1: s.x,
          y1: s.y,
          x2: b.x,
          y2: b.y,
          t: 1.5,
          T: 1.5,
          a: true,
          h0: hh,
          r: 110,
          dmg: 75,
          done: 0,
        });
      } else {
        s.wcd = 3.4;
        snd("bolt", s.x, s.y);
        vflash(s.x, s.y, (s.bh || 0) + 3.5, 1.3, [1, 0.85, 0.5], 0.22, 0);
        puff(s.x, s.y, "#ffe9a0", 5, 70, { T: 0.25, z: (s.bh || 0) + 3, vz: 0.5, s: 0.1 });
        const dx = Math.sin(s.aim),
          dy = Math.cos(s.aim),
          L = 760 + wo;
        sessionState.fx.push({
          k: "bolt",
          x1: s.x,
          y1: s.y,
          x2: s.x + dx * L,
          y2: s.y + dy * L,
          t: 0.35,
          T: 0.35,
          a: true,
          h0: hh,
        });
        for (const e of sessionState.units)
          if (e.t === 1 && e.hp > 0) {
            const rx = e.x - s.x,
              ry = e.y - s.y,
              pr = rx * dx + ry * dy;
            if (pr < 0 || pr > L) continue;
            const cr = Math.abs(rx * dy - ry * dx);
            if (cr < T[e.type].r + 10) {
              e.hp -= 70;
              puff(e.x, e.y, "#e55", 3, 50);
            }
          }
        swLine(s.x, s.y, s.x + dx * L, s.y + dy * L, 14, 70, 90);
      }
    }
  /* unit separation (spatial grid) */
  {
    const grid = SEPM;
    grid.clear();
    if (SEPN.length < sessionState.units.length) SEPN = new Int32Array(sessionState.units.length * 2);
    for (let i = sessionState.units.length - 1; i >= 0; i--) {
      const a = sessionState.units[i];
      a.gi = i;
      if (a.gar || a.onF) continue;
      const k = ((a.x / 48) | 0) * 4096 + ((a.y / 48) | 0),
        h = grid.get(k);
      SEPN[i] = h === undefined ? -1 : h;
      grid.set(k, i);
    }
    for (const a of sessionState.units) {
      if (a.gar || a.onF) continue;
      const cx = (a.x / 48) | 0,
        cy = (a.y / 48) | 0;
      for (let ox = -1; ox <= 1; ox++)
        for (let oy = -1; oy <= 1; oy++) {
          const h = grid.get((cx + ox) * 4096 + cy + oy);
          if (h === undefined) continue;
          for (let q = h; q >= 0; q = SEPN[q]) {
            const b = sessionState.units[q];
            if (b.gi <= a.gi) continue;
            /* the King and his own royal guards pass through each other (#99): a guard standing at his post counted triple and blocked the way of the King */
            if ((a.type === "king" && b.cap === a) || (b.type === "king" && a.cap === b)) continue;
            const m = (T[a.type].r + T[b.type].r) * 1.12;
            if (Math.abs(a.x - b.x) > m || Math.abs(a.y - b.y) > m) continue;
            let dd = dist(a.x, a.y, b.x, b.y);
            if (dd < m) {
              const pa = a.type === "peasant",
                pb2 = b.type === "peasant",
                sk = a.t === b.t && (pa || pb2) ? (pa && pb2 ? 0.2 : 0.45) : 1;
              let nx, ny;
              if (dd > 0) {
                nx = (b.x - a.x) / dd;
                ny = (b.y - a.y) / dd;
              } else {
                /* exactly on top of each other: a fixed direction from the two ranks, so neither stays stacked (no random number, same on both machines) */
                const d8 = (a.gi + b.gi) & 7;
                nx = SEPDX[d8];
                ny = SEPDY[d8];
                dd = 0;
              }
              /* body block: the push is shared by weight (radius squared), and a unit that holds its ground (not walking) counts triple, so a moving one cannot shove a front line aside */
              const wa = T[a.type].r * T[a.type].r * (a.mv ? 1 : 3),
                wb = T[b.type].r * T[b.type].r * (b.mv ? 1 : 3),
                tot = (m - dd) * sk,
                pA = (tot * wb) / (wa + wb),
                pB = (tot * wa) / (wa + wb);
              a.x -= nx * pA;
              a.y -= ny * pA;
              b.x += nx * pB;
              b.y += ny * pB;
            }
          }
        }
    }
  }
  zDeathFx();
  for (const u of sessionState.units) {
    collide(u);
    if (u.hp <= 0) {
      if (u.type === "king" && u.t === 0) kingFell(u);
      if (u.conv) {
        puff(u.x, u.y, "#b04bff", 10, 70);
        if (u.sq) {
          u.sq.forEach((f) => {
            f.cap = null;
          });
          u.sq = null;
        }
        leaveSquad(u);
        u.zk = u.type;
        u.t = 1;
        u.type = "zombie";
        u.hp = T.zombie.hp;
        u.conv = false;
        u.sel = false;
        u.o = null;
        u.carry = false;
        u.cd = 1;
        u.lane = -1;
        u.home = null;
        u.base = null;
        u.hh = null;
      } else if (u.nokill) {
        /* No-kill removals intentionally skip death effects, rewards, and statistics. */
      } else {
        if (!(typeof mcCorpse === "function" && mcCorpse(u)))
          puff(u.x, u.y, "#efefef", 8, 30, { T: 0.8, z: 0.35, vz: 1.4, g: -0.7, s: 0.12 });
        if (u.type === "brute") shake(0.25);
        snd("die", u.x, u.y);
        if (u.t === 0) {
          rulesState.GST.lost++;
          profFallen(u);
        }
        if (u.t === 1) {
          if (u.boss) {
            bossFell(u);
            /* the boss leaves a chest of gold where it fell, and its fall is seen slowly (suggestions 166, 197) */
            bossLoot(u.x, u.y);
            hudDisplayState.slowT = Math.max(hudDisplayState.slowT || 0, 1.2);
          }
          /* the giant carrying the dead (suggestion 171) lets four runners off its back as it falls */
          if (u.zx === "carrier")
            for (let i = 0; i < 4; i++) {
              const r = mkU(1, "runner", u.x + rnd(-30, 30), u.y + rnd(-30, 30), null, u.lane);
              r.ph = u.ph;
              sessionState.units.push(r);
            }
          kingKillXp(u);
          sessionState.kills++;
          gstKill(u);
          if (sessionState.kills === 1) ach("k1");
          if (sessionState.kills === 100) ach("k100");
          if (sessionState.kills === 500) ach("k500");
          if (sessionState.kills === 2000) ach("k2000");
          if (u.boss) {
            ach("boss");
            kingGear();
          }
          const gg = u.boss
            ? 400
            : u.type === "brute"
              ? 25
              : u.type === "miner"
                ? 8
                : u.type === "bomber"
                  ? 6
                  : u.type === "acid"
                    ? 5
                    : u.type === "runner"
                      ? 3
                      : u.type === "husk"
                        ? 1
                        : 2;
          playersState.RESP[killPl(u)].g += gg;
          puff(u.x, u.y, "#ffd23c", 3, 50);
          if (u.gift) {
            /* Winter Feast: the gift bearer pays the player who struck it down */
            playersState.RESP[killPl(u)].g += giftGold();
            puff(u.x, u.y, "#ffd23c", 14, 90, { T: 1, z: 0.8, vz: 2.4, g: 4, s: 0.14 });
            if (killPl(u) === LPL()) {
              hudDisplayState.msgS = "Gift bearer slain: +" + giftGold() + " gold";
              hudDisplayState.msgT = 3;
              snd("convoy");
            }
          }
        }
      }
    }
  }
  sessionState.units = sessionState.units.filter((u) => u.hp > 0);
  for (const u of sessionState.units) {
    if (u.cap && (u.cap.hp <= 0 || u.cap.t === 1)) {
      u.cap = null;
    }
    if (u.sq) u.sq = u.sq.filter((f) => f.hp > 0 && f.cap === u);
  }
  constructionState.mergeT -= dt;
  if (constructionState.mergeT <= 0) {
    constructionState.mergeT = 0.7;
    mergeTowers();
  }
  castleFire(dt);
  for (const s of sessionState.structs)
    if (s.hp <= 0) {
      if (s.t === 0 && s.prog >= 1 && s.type !== "castle" && !NOMOR[s.type]) {
        const c = PCAS(s.pl | 0);
        if (c) {
          if (morale(s.pl | 0) && (s.pl | 0) === LPL()) {
            hudDisplayState.msgS = "Morale lost: a building has fallen";
            hudDisplayState.msgT = 3;
          }
          c.lossT = sessionState.time;
        }
      }
      if (!s.noCrumble) {
        puff(s.x, s.y, "#9a9a9f", 22, 130, { T: 0.9, z: 0.5, vz: 3, g: 6, s: 0.18 });
        for (let k = 0; k < 6; k++) ember(s.x, s.y);
        ring(s.x, s.y, "#a89f90", 16, 160);
        shake(0.4);
        snd("crumble", s.x, s.y);
      }
      if (s.garr) s.garr.slice().forEach(ungar);
      rmStruct(s);
      sessionState.fdDirty = true;
      for (const [x, y] of s.tiles)
        if (occ.get(y * TW + x) === s) {
          occ.delete(y * TW + x);
          {
            const k = y * TW + x,
              lv = LVO.get(k);
            if (lv) {
              LVO.delete(k);
              if (HT[k] === lv.h && !stairs.has(k)) {
                HT[k] = lv.o;
                GF.clear();
              }
            }
          }
          for (const [a2, b2] of [
            [0, 0],
            [1, 0],
            [-1, 0],
            [0, 1],
            [0, -1],
          ])
            if (gOK(x + a2, y + b2)) {
              markT(x + a2, y + b2);
              markP(x + a2, y + b2);
            }
          mmTile(y * TW + x);
        }
      refreshNear(s);
    }
  sessionState.structs = sessionState.structs.filter((s) => s.hp > 0);
  sessionState.fx.forEach((f) => (f.t -= dt));
  for (const f of sessionState.fx)
    if (f.k === "rock" && f.t <= 0 && !f.done) {
      f.done = 1;
      snd("boom", f.x2, f.y2);
      vflash(f.x2, f.y2, gh(f.x2 / TS, f.y2 / TS) + 0.7, 3.4, [1, 0.6, 0.28], 0.6, 1);
      puff(f.x2, f.y2, "#8a7a5a", 20, 110, { T: 0.8, z: 0.3, vz: 4, g: 10, s: 0.15 });
      puff(f.x2, f.y2, "#ffb050", 10, 90, { T: 0.5, z: 0.5, vz: 3, g: 6, s: 0.12 });
      ring(f.x2, f.y2, "#e8d8b0", 24, 300);
      puff(f.x2, f.y2, "#4a4448", 6, 40, { soft: 1, T: 2.2, s: 0.7, z: 0.6, vz: 1.6, g: -0.25 });
      puff(f.x2, f.y2, "#8a7058", 5, 90, { soft: 1, T: 1.4, s: 0.5, z: 0.2, vz: 0.6, g: -0.1 });
      shake(0.3);
      for (const e of sessionState.units)
        if (e.t === 1 && e.hp > 0) {
          const dd = dist(e.x, e.y, f.x2, f.y2);
          if (dd < f.r) {
            e.hp -= f.dmg * (1 - (dd / f.r) * 0.5);
            if (f.fire) {
              e.burn = Math.max(e.burn || 0, 4);
              e.burnD = Math.max(e.burnD || 0, 8);
            }
          }
        }
      if (f.fire) puff(f.x2, f.y2, "#ff7a20", 16, 70, { T: 1.2, z: 0.3, vz: 2.5, g: -1, s: 0.14 });
      swSplash(f.x2, f.y2, f.r * (f.fire ? 1.15 : 1), f.dmg * 0.75, 600);
    }
  for (const f of sessionState.fx)
    if (f.k === "acid" && f.t <= 0 && !f.done) {
      f.done = 1;
      acidSplash(f.x2, f.y2, 0);
    } else if (f.k === "cball" && f.t <= 0 && !f.done) {
      f.done = 1;
      cannonHit(f);
    }
  for (const f of sessionState.fx)
    if (f.tw && f.t <= 0 && !f.done) {
      f.done = 1;
      let h = 0;
      for (const e of sessionState.units)
        if (
          e.t === 1 &&
          e.hp > 0 &&
          Math.abs(e.x - f.x2) < 30 &&
          Math.abs(e.y - f.y2) < 30 &&
          dist(e.x, e.y, f.x2, f.y2) < T[e.type].r + 12
        ) {
          e.hp -= f.dmg;
          e.hurt = 0.2;
          h = 1;
          break;
        }
      /* every tower arrow bites the crowd where it lands, a big one struck or not (#247: was 0.5 tile and 3 bodies, only on a miss) */
      swSplash(f.x2, f.y2, TS * (h ? 0.8 : 1.1), f.dmg, h ? 5 : 8);
      if (Math.random() < 0.3) spark(f.x2, f.y2, 0.5);
    }
  sessionState.fx = sessionState.fx.filter((f) => f.t > 0);
  for (const p of sessionState.pt) {
    p.x += p.vx * dt;
    p.y += p.vy * dt;
    if (p.z !== undefined) {
      p.z += p.vz * dt;
      p.vz -= p.g * dt;
      if (p.z < 0.05) {
        p.z = 0.05;
        /* a chip that comes down hard bounces once or twice before it lies still (#96); smoke and dust just settle */
        if (!p.soft && p.vz < -2.2) {
          p.vz = -p.vz * 0.38;
          p.vx *= 0.62;
          p.vy *= 0.62;
        } else {
          p.vz = 0;
          p.vx *= 0.8;
          p.vy *= 0.8;
        }
      }
    }
    /* smoke and dust billow out and slow down instead of sliding away at their first speed */
    if (p.soft) {
      const k = Math.max(0, 1 - 1.6 * dt);
      p.vx *= k;
      p.vy *= k;
    }
    p.t -= dt;
  }
  if (effectsState.shakeT > 0) effectsState.shakeT -= dt;
  sessionState.pt = sessionState.pt.filter((p) => p.t > 0);
  if (!wavesState.waveOn && !sessionState.peace) {
    sessionState.waveT -= dt;
    if (sessionState.waveT <= 0) {
      wavesState.waveST = sessionState.time;
      wave();
      wavesState.waveOn = wavesState.hordeOn = true;
      wavesState.hordeT = sessionState.time;
      sessionState.waveT = 0;
    }
  }
  setPl(LPL());
  if (sessionState.CS.hp <= 0 && (!sessionState.CS2 || sessionState.CS2.hp <= 0) && !sessionState.over) {
    sessionState.over = true;
    saveBest();
  }
}
