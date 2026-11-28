import { roleHooks } from "./role-hooks.js";
import { snd } from "../audio/sound.js";
import { mkU } from "./entities.js";
import { LPL, playersState } from "./players.js";
import { TS } from "./rules.js";
import { sessionState } from "./session.js";
import { drBallDmg, drBallRad, drFire, drRad, drRoarT } from "./dragon-skills.js";
import { SW, swDense, swNear, swPending, swSlow, swSplash } from "./swarm.js";
import { puff, ring, shake } from "../rendering/effects.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { islandGate } from "../world/island.js";
import { gh } from "../world/terrain-queries.js";

/* ---- the Dragon role (co-op, v101) ----
   Before a co-op game each player chooses Castle or Dragon. The dragon rider founds nothing: he is player 2 without a castle and flies a
   dragon over his partner's kingdom. His own machine flies it (no delay in the hands) and sends where it is and where its breath lands a
   few times a second as a lockstep command ('dg'): both machines store the same whole numbers at the same tick, so the simulation stays
   the same on both. The simulation only burns what stands in the breath (dragonTick). `sessionState.DRG` is saved (SAVA) and so
   survives a resync. The horde does not attack the dragon. */
export const DRAGON = {
  dps: 85 /* damage a second to everything in the breath */,
  rad: TS * 2.6,
  reach: TS * 18 /* the breath cannot land further than this from the dragon */,
  cap: 18 /* swarm bodies burnt per tick at most */,
  flight: 0.7 /* seconds a fireball flies before it bursts */,
  ballCool: 6,
  roarCool: 18,
  roarRad: TS * 36,
  roarSlow: 0.35 /* walking speed of the horde in the roar */,
  ballCap: 70,
  /* the dragon can be hurt (#72): the horde claws it when it flies or stands low over them, spitters reach it higher up */
  hp: 220 /* at level 1; +25 a level, +10 % per Growth skill */,
  low: 600 /* under this height over the ground (hundredths of a tile) claws reach it */,
  claw: 14 /* life lost per second with the horde under it, +3 % a wave */,
  clawR: TS * 4.5,
  spitH: 1500,
  spitR: TS * 11,
  spit: 7 /* per spitter in reach, three at most */,
  calm: 4 /* seconds without a wound before it mends */,
  mend: 5 /* life per second, three times that landed by its castle */,
  down: 20 /* seconds out of the fight when it falls */,
  roost: 12 /* ... with a sanctuary standing (#79): the dragon's roost, where it also mends as fast as by its castle */,
  markT: 12 /* seconds the King's mark lasts (#80), its radius, what the fire gains inside it, the wait before the next */,
  markR: TS * 9,
  markK: 1.5,
  markCool: 30,
  /* the dive (#124): from the air it crushes what stands under it */
  diveCool: 14,
  diveR: TS * 5.5,
  diveDmg: 260,
  diveCap: 60,
  /* what it carries (#81): one soldier or peasant, taken and set down when it is low */
  carryR: TS * 4,
  carryLow: 300,
  /* the hunters (#82): winged things that come for the dragon from wave 6, from beyond the bridge */
  huntWave: 6,
  huntSpd: TS * 7.5,
  huntBite: 8,
  huntR: TS * 2.6,
  huntHp: 80,
  /* the dragon of a solo game (#126): hatched at wave 10 and flown by the simulation */
  eggWave: 10,
  aiSpd: TS * 9,
};
/* a finished sanctuary within 25 tiles (or any, with r = 0) */
function roost(x, y, r) {
  for (const s of sessionState.structs)
    if (s.t === 0 && s.type === "sanctuary" && s.hp > 0 && s.prog >= 1) {
      if (!r) return true;
      if ((s.x - x) * (s.x - x) + (s.y - y) * (s.y - y) < r * r) return true;
    }
  return false;
}
export const dragonMaxHp = (d) => Math.round((DRAGON.hp + 25 * ((d.lv || 1) - 1)) * (1 + 0.1 * (d.u ? d.u[5] : 0)));
const Z9 = [0, 0, 0, 0, 0, 0, 0, 0, 0];

/* is the local player the dragon rider? (player 2 of a game with a dragon; DRGDEV lets a test fly it alone) */
export const dragonMine = () => !!sessionState.DRG && (LPL() === 1 || !!sessionState.DRGDEV);

/* the dragon starts on the ground in front of the castle door side */
export function mkDragon(c) {
  return {
    x: Math.round(c.x),
    y: Math.round(c.y + c.rad + TS * 9),
    a: 0,
    w: 3142 /* it faces its castle (#96): the camera behind it stands in the open, not inside the walls */,
    p: 0,
    f: 0,
    fl: 0,
    ax: 0,
    ay: 0,
    kills: 0,
    lv: 1 /* level, skill counts and look of the rider (command 'dk') */,
    u: Z9.slice(),
    lk: 0,
    fc: 0,
    cb: 0 /* seconds before the next fireball and the next roar */,
    cr: 0,
    rt: 0 /* seconds the roar still slows the horde, and where it was roared */,
    rx: 0,
    ry: 0,
    bl: [] /* fireballs in flight: [target x, target y, seconds flown, from x, from y, from height] */,
    g: 0 /* height over the ground under it, hundredths of a tile (sent by the rider) */,
    hp: DRAGON.hp,
    ht: 0 /* seconds since the last wound */,
    dn: 0 /* seconds it still lies out of the fight */,
    hx: Math.round(c.x) /* its castle: where it mends fastest and where it comes back */,
    hy: Math.round(c.y + c.rad + TS * 9),
    falls: 0,
    mk: null /* the King's mark: [x, y], seconds left, seconds before the next */,
    mt: 0,
    mc: 0,
  };
}

/* the commands of the rider: 'dg' position and breath, 'dk' level / skills / look, 'db' a fireball, 'dr' a roar */
export function dragonSet0(c) {
  if (c.k === "dk") return dragonSkills0(c);
  if (c.k === "db") return dragonBall0(c);
  if (c.k === "dr") return dragonRoar0(c);
  if (c.k === "km") return kingMark0(c);
  if (c.k === "dv") return dragonDive0();
  if (c.k === "dc") return dragonCarry0();
  return dragonPos0(c);
}

function dragonSkills0(c) {
  const d = sessionState.DRG;
  if (!d) return;
  const m0 = dragonMaxHp(d);
  d.lv = Math.max(1, Math.min(20, c.lv | 0));
  d.u = Z9.map((_, i) => Math.max(0, Math.min(9, (c.u && c.u[i]) | 0)));
  d.lk = Math.max(0, Math.min(7, c.lk | 0));
  d.fc = Math.max(0, Math.min(6, c.fc | 0));
  /* a level or a Growth skill raises its life by what the maximum gained */
  if (d.hp !== undefined) d.hp = Math.min(dragonMaxHp(d), d.hp + Math.max(0, dragonMaxHp(d) - m0));
}

function dragonBall0(c) {
  const d = sessionState.DRG;
  if (!d || !d.u || d.u[3] < 1 || d.cb > 0 || d.bl.length > 8 || d.dn > 0) return;
  d.cb = DRAGON.ballCool;
  let ax = (c.ax | 0) - d.x,
    ay = (c.ay | 0) - d.y;
  const l = Math.hypot(ax, ay);
  if (l > DRAGON.reach * 1.6) {
    ax = Math.round((ax / l) * DRAGON.reach * 1.6);
    ay = Math.round((ay / l) * DRAGON.reach * 1.6);
  }
  d.bl.push([d.x + ax, d.y + ay, 0, d.x, d.y, d.a]);
}

/* the dive (#124): everything under the flying dragon is crushed, the hunters around it too */
function dragonDive0() {
  const d = sessionState.DRG;
  if (!d || d.dn > 0 || d.cv > 0 || !d.fl) return;
  d.cv = DRAGON.diveCool;
  burn(d.x, d.y, DRAGON.diveR, DRAGON.diveDmg * (1 + 0.03 * sessionState.waveN), DRAGON.diveCap, d);
  ring(d.x, d.y, "#ff8a1f", 40, 520);
  ring(d.x, d.y, "#ffe9a0", 24, 300);
  puff(d.x, d.y, "#c9b48a", 26, 160, { T: 0.9, z: 0.4, vz: 2.2, g: -1, s: 0.3 });
  shake(0.3);
  snd("boom", d.x, d.y);
}

/* it takes up the nearest free man of the kingdom, or sets down the one it carries (#81). Carried, he is out of the world: `cu` keeps
   what he is (plain numbers, saved with the dragon) and he is made again where he lands */
function dragonCarry0() {
  const d = sessionState.DRG;
  if (!d || d.dn > 0 || d.g > DRAGON.carryLow) return;
  if (d.cu) {
    const pl0 = sessionState.units.length,
      u = mkU(0, d.cu[0], d.x, d.y + TS * 2);
    u.pl = d.cu[2];
    u.hp = Math.min(u.hp, d.cu[1]);
    sessionState.units.push(u);
    d.cu = null;
    puff(u.x, u.y, "#ffe9a0", 8, 60);
    return pl0;
  }
  let b = -1,
    bd = DRAGON.carryR * DRAGON.carryR;
  for (let i = 0; i < sessionState.units.length; i++) {
    const u = sessionState.units[i];
    if (u.t !== 0 || u.hp <= 0 || u.cap || u.sq || u.gar || u.rg || u.type === "king" || u.type === "cannon") continue;
    const q = (u.x - d.x) * (u.x - d.x) + (u.y - d.y) * (u.y - d.y);
    if (q < bd) {
      bd = q;
      b = i;
    }
  }
  if (b < 0) return;
  const u = sessionState.units[b];
  d.cu = [u.type, Math.round(u.hp), u.pl | 0];
  u.sel = false;
  if (u.wk && u.wk.wk === u) u.wk.wk = null;
  sessionState.units.splice(b, 1);
  puff(d.x, d.y, "#ffe9a0", 8, 60);
}

/* the hunters (#82): [x, y, life]. A few more every wave from wave 6; they fly straight at the dragon and bite it when they reach it,
   the breath, the fireballs and the dive burn them (burn) */
function hunters(d, dt) {
  if (!d.fo) d.fo = [];
  if ((d.fw | 0) < sessionState.waveN) {
    d.fw = sessionState.waveN;
    if (sessionState.waveN >= DRAGON.huntWave) {
      const g = islandGate(),
        n = Math.min(5, 1 + Math.floor((sessionState.waveN - DRAGON.huntWave) / 5));
      /* a dragon of the horde (#204): every tenth wave from wave 30, far tougher, its bite three times a hunter's */
      if (sessionState.waveN >= 30 && sessionState.waveN % 10 === 0)
        d.fo.push([Math.round(g.x * TS), Math.round(g.y * TS), 1500 + 40 * sessionState.waveN, 1]);
      for (let i = 0; i < n; i++)
        d.fo.push([
          Math.round(g.x * TS + (i - n / 2) * TS * 3),
          Math.round(g.y * TS),
          DRAGON.huntHp + 6 * sessionState.waveN,
        ]);
      if (dragonMine()) {
        hudDisplayState.msgS = "Winged hunters come for the dragon";
        hudDisplayState.msgT = 5;
      }
    }
  }
  let bite = 0;
  for (let i = d.fo.length - 1; i >= 0; i--) {
    const h = d.fo[i];
    if (h[2] <= 0) {
      d.fo.splice(i, 1);
      d.kills++;
      puff(h[0], h[1], "#7a4fb0", 12, 120, { z: 7, vz: 0.5, g: 1.5 });
      continue;
    }
    if (d.dn > 0) continue;
    const dx = d.x - h[0],
      dy = d.y - h[1],
      l = Math.hypot(dx, dy);
    if (l < DRAGON.huntR * (h[3] ? 1.6 : 1)) bite += DRAGON.huntBite * (h[3] ? 3 : 1);
    else {
      h[0] += (dx / l) * DRAGON.huntSpd * dt;
      h[1] += (dy / l) * DRAGON.huntSpd * dt;
    }
  }
  return bite;
}

/* the dragon of a solo game (#126) flies itself: to the thickest of the horde within 70 tiles of its castle, breath on when it is over it,
   home and down when there is nothing to burn. Whole numbers like the rider's command, all inside the simulation */
function selfFly(d, dt) {
  d.lv = Math.max(1, Math.min(20, 1 + Math.floor((sessionState.waveN - DRAGON.eggWave) / 2)));
  const i = swDense(d.hx, d.hy, 0, TS * 70);
  let tx = d.hx,
    ty = d.hy,
    fight = false;
  if (i >= 0) {
    tx = SW.x[i];
    ty = SW.y[i];
    fight = true;
  }
  const dx = tx - d.x,
    dy = ty - d.y,
    l = Math.hypot(dx, dy),
    near = fight ? TS * 8 : TS * 1.5;
  if (l > near) {
    const s = Math.min(l - near, DRAGON.aiSpd * dt);
    d.x += (dx / l) * s;
    d.y += (dy / l) * s;
    d.w = Math.round(Math.atan2(dx, dy) * 1000);
  }
  const air = fight || l > TS * 3;
  d.fl = air ? 1 : 0;
  d.g = air ? 900 : 0;
  d.a = air ? Math.round((gh(d.x / TS, d.y / TS) + 9) * 100) : 0;
  d.f = fight && l < TS * 14 ? 1 : 0;
  d.ax = Math.round(tx);
  d.ay = Math.round(ty);
}

/* where the two dragonlings fly now: a ring of 12 tiles around the dragon's castle, from the clock of the simulation (the drawing asks
   the same function, rendering/hunters.js) */
export function dragonlings(d) {
  if (!d || sessionState.waveN < 12) return [];
  const a = sessionState.time * 0.5;
  return [0, Math.PI].map((o) => [d.hx + Math.cos(a + o) * TS * 12, d.hy + Math.sin(a + o) * TS * 12]);
}

/* the King marks the ground where he stands (#80): for a while the dragon's breath and fireballs burn half again as hard there */
function kingMark0(c) {
  const d = sessionState.DRG;
  if (!d || d.mc > 0) return;
  d.mk = [c.x | 0, c.y | 0];
  d.mt = DRAGON.markT;
  d.mc = DRAGON.markCool;
}

function dragonRoar0() {
  const d = sessionState.DRG;
  if (!d || !d.u || d.u[4] < 1 || d.cr > 0 || d.dn > 0) return;
  d.cr = DRAGON.roarCool;
  d.rt = drRoarT(d.u);
  d.rx = d.x;
  d.ry = d.y;
  /* the roar flushes the scouts out (#199): each one alive is shown on the map for a while */
  for (const z of sessionState.units)
    if (z.t === 1 && z.hp > 0 && z.sc) {
      ring(z.x, z.y, "#ff5a4a", 30, 420);
      ring(z.x, z.y, "#ffd23c", 18, 260);
    }
}

/* 'dg' command: whole numbers only. x, y world units; a height above sea in hundredths of a tile; w yaw, p pitch in thousandths of a
   radian; f breath on; fl in flight; ax, ay where the breath lands */
function dragonPos0(c) {
  const d = sessionState.DRG;
  if (!d || d.dn > 0) return; /* down: it lies where the simulation laid it */
  d.x = c.x | 0;
  d.y = c.y | 0;
  d.a = c.a | 0;
  d.g = Math.max(0, c.g | 0);
  d.w = c.w | 0;
  d.p = c.p | 0;
  d.fl = c.fl ? 1 : 0;
  d.f = c.f ? 1 : 0;
  let ax = (c.ax | 0) - d.x,
    ay = (c.ay | 0) - d.y;
  const l = Math.hypot(ax, ay);
  if (l > DRAGON.reach) {
    ax = Math.round((ax / l) * DRAGON.reach);
    ay = Math.round((ay / l) * DRAGON.reach);
  }
  d.ax = d.x + ax;
  d.ay = d.y + ay;
}

/* everything the burst of a fireball or the breath does to the bodies standing in a disc */
function burn(x, y, R, dm, cap, d) {
  if (d.mt > 0 && d.mk && (x - d.mk[0]) * (x - d.mk[0]) + (y - d.mk[1]) * (y - d.mk[1]) < DRAGON.markR * DRAGON.markR)
    dm *= DRAGON.markK;
  if (SW.n) d.kills += swSplash(x, y, R, dm, cap);
  for (const z of sessionState.units)
    if (z.t === 1 && z.hp > 0) {
      const dx = z.x - x,
        dy = z.y - y,
        q = dx * dx + dy * dy;
      if (q < R * R) {
        z.hp -= dm * (1 - (Math.sqrt(q) / R) * 0.5);
        z.hurt = 0.25;
      }
    }
  /* the hunters in the fire (they fly: a wider disc counts for them) */
  if (d.fo) for (const h of d.fo) if ((h[0] - x) * (h[0] - x) + (h[1] - y) * (h[1] - y) < R * R * 4) h[2] -= dm;
}

/* what hurts the dragon, how it mends, and its fall (#72). Old saves have no life yet: it starts whole. */
function wounds(d, dt, bite) {
  const max = dragonMaxHp(d);
  if (d.hp === undefined) {
    d.hp = max;
    d.ht = d.dn = d.g = d.falls = 0;
    d.hx = d.x;
    d.hy = d.y;
  }
  if (d.dn > 0) {
    d.dn = Math.max(0, d.dn - dt);
    if (d.dn === 0) d.hp = Math.round(max * 0.6);
    return;
  }
  let hit = bite || 0;
  if (d.g < DRAGON.low) {
    let foe = SW.n > 0 && swNear(d.x, d.y, DRAGON.clawR) >= 0;
    if (!foe)
      for (const z of sessionState.units)
        if (
          z.t === 1 &&
          z.hp > 0 &&
          (z.x - d.x) * (z.x - d.x) + (z.y - d.y) * (z.y - d.y) < DRAGON.clawR * DRAGON.clawR
        ) {
          foe = true;
          break;
        }
    if (foe) hit += DRAGON.claw * (1 + 0.03 * sessionState.waveN);
  }
  if (d.g < DRAGON.spitH) {
    let n = 0;
    for (const z of sessionState.units)
      if (z.t === 1 && z.hp > 0 && z.type === "acid" && n < 3) {
        const dx = z.x - d.x,
          dy = z.y - d.y;
        if (dx * dx + dy * dy < DRAGON.spitR * DRAGON.spitR) n++;
      }
    hit += n * DRAGON.spit;
  }
  if (hit > 0) {
    d.hp -= hit * dt;
    d.ht = 0;
    if (d.hp <= 0) {
      /* it falls: carried back before its castle, out of the fight for a while */
      d.hp = 0;
      d.dn = roost(0, 0, 0) ? DRAGON.roost : DRAGON.down;
      d.falls = (d.falls | 0) + 1;
      d.f = d.fl = 0;
      d.x = d.hx;
      d.y = d.hy;
      d.a = d.g = 0;
      d.bl.length = 0;
    }
    return;
  }
  d.ht += dt;
  if (d.ht > DRAGON.calm && d.hp < max) {
    const home =
      !d.fl &&
      ((d.x - d.hx) * (d.x - d.hx) + (d.y - d.hy) * (d.y - d.hy) < TS * 25 * (TS * 25) || roost(d.x, d.y, TS * 25));
    d.hp = Math.min(max, d.hp + DRAGON.mend * (home ? 3 : 1) * dt);
  }
}

/* ring races (#197): after each wave five rings hang in the sky around the dragon's home, placed from the wave number alone. A ridden
   dragon that flies through them in order within 60 seconds of the first (4 tiles in plan) earns gold for every kingdom; one race a
   wave, gone when the next horde walks. `rc` on the dragon: the ring to take and the time left; `rw`: the wave already raced */
export const RACE_N = 5;
export function raceRings(d) {
  const w = sessionState.waveN | 0,
    out = [];
  for (let i = 0; i < RACE_N; i++) {
    const a = w * 2.4 + i * 1.3,
      r = TS * (15 + 6 * (i % 2));
    out.push([Math.round(d.hx + Math.cos(a) * r), Math.round(d.hy + Math.sin(a) * r)]);
  }
  return out;
}
function race(d, dt) {
  if (d.ai) return;
  const calm = (sessionState.waveN | 0) >= 1 && SW.n === 0 && !swPending();
  if (!calm) {
    d.rc = null;
    return;
  }
  if (!d.rc) {
    if (d.rw === sessionState.waveN) return;
    d.rw = sessionState.waveN;
    d.rc = [0, 60];
    if (dragonMine()) {
      hudDisplayState.msgS = "Ring race: fly through the five rings in the sky for gold";
      hudDisplayState.msgT = 6;
    }
    return;
  }
  const rc = d.rc;
  if (rc[0] > 0) rc[1] -= dt;
  if (rc[1] <= 0) {
    d.rc = null;
    if (dragonMine()) {
      hudDisplayState.msgS = "The race is lost: too slow";
      hudDisplayState.msgT = 4;
    }
    return;
  }
  const g = raceRings(d)[rc[0]];
  if (d.fl && (d.x - g[0]) * (d.x - g[0]) + (d.y - g[1]) * (d.y - g[1]) < TS * 4 * (TS * 4)) {
    rc[0]++;
    ring(g[0], g[1], "#ffd23c", 30, 320);
    snd("coin", g[0], g[1]);
    if (rc[0] >= RACE_N) {
      const gold = 60 + 10 * Math.min(24, sessionState.waveN | 0);
      for (const r of playersState.RESP) r.g += gold;
      d.rc = null;
      sessionState.bannerT = 4;
      if (sessionState.DRGP) roleHooks.ach("race");
      sessionState.bannerS = "RING RACE WON";
      sessionState.bannerS2 = "+" + gold + " gold";
      snd("fanfare");
    }
  }
}

export function dragonTick(dt) {
  if (!sessionState.DRG) {
    /* solo (#126): the egg in the castle hatches at wave 10 and the dragon flies for the kingdom by itself */
    if (
      sessionState.inGame &&
      !sessionState.over &&
      !sessionState.SITE2 &&
      !sessionState.DRGP &&
      sessionState.CS &&
      sessionState.CS.hp > 0 &&
      sessionState.waveN >= DRAGON.eggWave
    ) {
      sessionState.DRG = mkDragon(sessionState.CS);
      sessionState.DRG.ai = 1;
      sessionState.bannerT = 5;
      roleHooks.ach("egg");
      sessionState.bannerS = "THE EGG HAS HATCHED";
      sessionState.bannerS2 = "A dragon flies for your kingdom";
      snd("dragonroar", sessionState.CS.x, sessionState.CS.y);
    }
    return;
  }
  const d = sessionState.DRG;
  const u = d.u || Z9,
    lv = d.lv || 1;
  d.mt = Math.max(0, (d.mt || 0) - dt);
  d.mc = Math.max(0, (d.mc || 0) - dt);
  d.cb = Math.max(0, (d.cb || 0) - dt);
  d.cr = Math.max(0, (d.cr || 0) - dt);
  /* the roar: the horde in its disc walks slower while it lasts */
  if (d.rt > 0) {
    d.rt = Math.max(0, d.rt - dt);
    swSlow(d.rx, d.ry, DRAGON.roarRad, DRAGON.roarSlow);
    /* the big ones (bosses, brutes: units, not swarm bodies) are slowed too: marked for a moment, movement.js reads the mark */
    const R2 = DRAGON.roarRad * DRAGON.roarRad;
    for (const z of sessionState.units)
      if (z.t === 1 && z.hp > 0 && (z.x - d.rx) * (z.x - d.rx) + (z.y - d.ry) * (z.y - d.ry) < R2)
        z.rsl = sessionState.time + 0.3;
  } else swSlow(0, 0, 0, 1);
  if (sessionState.over) return;
  d.cv = Math.max(0, (d.cv || 0) - dt);
  if (d.ai && !(d.dn > 0)) selfFly(d, dt);
  race(d, dt);
  wounds(d, dt, hunters(d, dt));
  /* on the ground it fights with claws and tail (#202): what stands within 3.5 tiles of a landed dragon is torn, 50 a second */
  if (!d.fl && !(d.dn > 0)) burn(d.x, d.y, TS * 3.5, 50 * (1 + 0.03 * sessionState.waveN) * dt, 8, d);
  /* the dragonlings (#200): two small dragons circle its castle from wave 12 on; every 2 s each burns the nearest of the horde within
     10 tiles of itself */
  if (sessionState.waveN >= 12) {
    d.dl = (d.dl || 0) - dt;
    if (d.dl <= 0) {
      d.dl = 2;
      for (const p of dragonlings(d)) {
        const i = SW.n ? swNear(p[0], p[1], TS * 10) : -1;
        if (i >= 0) {
          d.kills += swSplash(SW.x[i], SW.y[i], TS * 2, 70, 6);
          puff(SW.x[i], SW.y[i], "#ff8a1f", 6, 60, { T: 0.5, z: 0.5, vz: 1.5, g: -0.6, s: 0.12 });
        }
      }
    }
  }
  /* fireballs burst where they were thrown */
  if (d.bl && d.bl.length) {
    const wv = 1 + 0.03 * sessionState.waveN;
    for (let i = d.bl.length - 1; i >= 0; i--) {
      const b = d.bl[i];
      b[2] += dt;
      if (b[2] < DRAGON.flight) continue;
      d.bl.splice(i, 1);
      burn(b[0], b[1], TS * drBallRad(u), drBallDmg(u) * wv, DRAGON.ballCap, d);
    }
  }
  /* an archer in the saddle (#196): the one it carries shoots from its back, an arrow a second at what is nearest under it */
  if (d.cu && d.cu[0] === "archer" && !(d.dn > 0)) {
    d.sa = (d.sa || 0) - dt;
    if (d.sa <= 0) {
      const i = SW.n ? swNear(d.x, d.y, TS * 14) : -1;
      if (i >= 0) {
        d.sa = 1;
        d.kills += swSplash(SW.x[i], SW.y[i], TS * 0.8, 12, 1);
        sessionState.fx.push({
          x1: d.x,
          y1: d.y,
          x2: SW.x[i],
          y2: SW.y[i],
          t: 0.3,
          T: 0.3,
          a: true,
          h0: (d.a | 0) / 100,
        });
      } else d.sa = 0.3;
    }
  }
  if (!d.f || d.dn > 0) return;
  /* height counts (#203): low over the horde the breath burns up to 30 % harder, from high up 30 % less (and nothing claws it there) */
  const alt = Math.max(0.7, Math.min(1.3, 1.3 - (d.g | 0) / 3000)),
    dm = DRAGON.dps * (1 + 0.03 * sessionState.waveN) * drFire(u, lv) * alt * dt;
  burn(d.ax, d.ay, DRAGON.rad * drRad(u), dm, DRAGON.cap, d);
}
