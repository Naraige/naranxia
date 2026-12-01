import { bastionHas, lootChest, mercLeave } from "./economy.js";
import { baseTrait, BASES, campLabel } from "../ai/kingdoms.js";
import { evPush } from "./events.js";
import { bossSpawn, giftSpawn } from "../ai/wave-boss.js";
import { laneSpawnIdx, zcount } from "../ai/zombie-lanes.js";
import { snd } from "../audio/sound.js";
import { hyp, rnd } from "../core/math.js";
import { ach, profWave } from "./achievements.js";
import { duo } from "./achievements.js";
import { mkU } from "./entities.js";
import { kingWaveXp } from "./king-skills.js";
import { aliveC, LPL, playersState, plHas, setPl } from "./players.js";
import { roleHooks } from "./role-hooks.js";
import { pickLanes } from "./reset.js";
import { rulesState, TH, TS, TW } from "./rules.js";
import { D_, sessionState, simSeason } from "./session.js";
import { SW, swarmState, swPending, swQueue, swRunTo } from "./swarm.js";
import { MP } from "../multiplayer/session.js";
import { pref } from "../core/prefs.js";
import { puff, ring } from "../rendering/effects.js";
import { cheer, hudDisplayState, kingSay } from "../ui/hud-state.js";
import { mmss } from "../ui/minimap.js";
import { saveGame } from "../ui/save-menu.js";
import { ensureAround } from "../world/terrain.js";
import { ter, terrainState } from "../world/terrain-state.js";
import { freeTile, solid, solidAt } from "../world/traversal.js";

export const wavesState = {
  hordeT: -1e9,
  hordeOn: false,
  waveOn: false,
  burnAt: 0,
  hordeD: 1e9,
  nightLv: 0,
  nightCk: 0,
  waveST: -1e9,
  WAVEZ: 0,
};

let wmsg = "",
  wmsg2 = "";

/* ---- bounties (suggestion 228): from wave 2 each kingdom gets one task for the wave, drawn with the seeded random numbers, and is
   paid in gold when the wave is beaten with the task done. Kept on the castle (saved whole): [kind, target, kills at the start, time at
   the start, gold]. Kinds: 0 slay n zombies, 1 lose no building, 2 keep the castle above 90 %, 3 beat the wave within 3 minutes ---- */
export const BOUNTY = [
  "Slay {0} zombies this wave",
  "Lose no building this wave",
  "Keep the castle above 90 % of its life",
  "Beat the wave within 3 minutes",
];
export const bountyText = (b) => (b[0] === 0 ? BOUNTY[0].replace("{0}", b[1]) : BOUNTY[b[0]]);
/* ---- requests (suggestion 225): after a beaten wave, someone of the kingdom asks for goods; what is in store when the next wave starts
   is handed over and paid back in another good. On the castle (saved whole): [who, good asked, amount, good given, amount given] ---- */
export const REQW = ["The smith", "The miller", "The priest", "The captain"];
const REQG = { g: "gold", w: "wood", s: "stone", f: "food" };
const REQK = [
  ["s", "g", 1.6],
  ["w", "f", 2],
  ["f", "g", 1.6],
  ["g", "s", 1.2],
];
export const reqText = (r) => r && REQW[r[0]] + " asks for " + r[2] + " " + REQG[r[1]];
function reqOffer() {
  if (sessionState.peace) return;
  for (const c of aliveC()) {
    const i = Math.min(3, Math.floor(rnd(0, 4))),
      [a, b, k] = REQK[i],
      n = 40 + 10 * Math.min(12, sessionState.waveN);
    c.req = [i, a, n, b, Math.round(n * k)];
    if ((c.pl | 0) === LPL()) wmsg2 = wmsg2 || reqText(c.req) + " - Keep it in store when the next wave starts";
  }
}
function reqTake() {
  for (const c of aliveC()) {
    const r = c.req,
      R = playersState.RESP[c.pl | 0];
    if (!r || !R) continue;
    c.req = null;
    if ((R[r[1]] || 0) < r[2]) continue;
    R[r[1]] -= r[2];
    R[r[3]] = (R[r[3]] || 0) + r[4];
    if ((c.pl | 0) === LPL()) wmsg = wmsg || REQW[r[0]] + " thanks you: +" + r[4] + " " + REQG[r[3]];
  }
}
function bountyStart() {
  if (sessionState.waveN < 2 || sessionState.peace) return;
  for (const c of aliveC()) {
    const k = Math.min(3, Math.floor(rnd(0, 4)));
    c.bty = [
      k,
      k === 0 ? 40 + 15 * sessionState.waveN : 0,
      sessionState.kills | 0,
      sessionState.time,
      40 + 8 * sessionState.waveN,
      1,
    ];
  }
}
/* checked while the wave runs (kind 2 fails for good under 90 %) and when it is beaten; returns the gold paid to the local kingdom */
function bountyEnd() {
  let mine = 0;
  for (const c of aliveC()) {
    const b = c.bty;
    if (!b || !b[5]) continue;
    b[5] = 0;
    const ok =
      b[0] === 0
        ? (sessionState.kills | 0) - b[2] >= b[1]
        : b[0] === 1
          ? !((c.lossT || 0) > b[3])
          : b[0] === 2
            ? !b[6] && c.hp >= c.max * 0.9
            : sessionState.time - b[3] <= 180;
    if (!ok) continue;
    const R = playersState.RESP[c.pl | 0];
    if (R) R.g += b[4];
    if ((c.pl | 0) === LPL()) mine = b[4];
  }
  return mine;
}
export function bountyTick() {
  for (const c of aliveC()) if (c.bty && c.bty[5] && c.bty[0] === 2 && c.hp < c.max * 0.9) c.bty[6] = 1;
}

export function wave() {
  const L0 = sessionState.nextL.slice();
  wave0();
  kingSay(
    sessionState.waveN % 5 === 3 && sessionState.waveN >= 8 ? "The moon is red... stand together!" : "To the walls!",
  );
  if (!MP.on && sessionState.waveN > 1) setTimeout(() => saveGame("Autosave", true), 400);
  /* the first blood moon comes at wave 8 (playtest #251: at wave 3 it more than doubled the horde, 1500 then 2900 then 6500 bodies,
     and the King found wave 3 nearly impossible); then every five waves as before */
  const bm = sessionState.waveN % 5 === 3 && sessionState.waveN >= 8,
    mc = sessionState.waveN % 4 === 2;
  if (bm) {
    for (const L of L0) {
      const an = spawnAnchor(L),
        p = an.p;
      let hk = 0;
      for (let i = 0, nE = Math.round((12 + sessionState.waveN * 5) * D_().zm * laneK(L, L0)); i < nE; i++) {
        if (i % 3 && swarmState.SWF > 0) {
          hk++;
          continue;
        }
        if (zcount() >= 720) break;
        const x = (p[0] + rnd(-5, 5)) * TS,
          y = (p[1] + rnd(-5, 5)) * TS;
        if (solidAt(x, y)) continue;
        const zu = mkU(1, i % 3 ? "husk" : "runner", x, y, null, L);
        zu.hp *= 1 + 0.05 * sessionState.waveN;
        zu.ph = an.ph;
        sessionState.units.push(zu);
      }
      if (hk) swQueue(L, an, hk * swarmState.SWF);
    }
    snd("bloodmoon");
    sessionState.bannerS2 = "BLOOD MOON - a bigger, faster horde! " + sessionState.bannerS2;
  }
  if (respite())
    sessionState.bannerS2 = "A RESPITE - a smaller horde, 40 gold when it is beaten. " + sessionState.bannerS2;
  bossSpawn(L0);
  giftSpawn(L0);
  if (mc) {
    const g = 40 + sessionState.waveN * 10,
      w = 30 + sessionState.waveN * 6,
      st = 20 + sessionState.waveN * 5;
    evPush({ k: "car", i: sessionState.waveN * 4 + 1, a: { g, w, s: st } });
  }
  const wn = sessionState.waveN;
  if (wn >= 7 && wn % 9 === 7) {
    for (const L of L0) {
      const an = spawnAnchor(L),
        p = an.p;
      for (let i = 0, nE = Math.round((6 + wn * 2) * D_().zm * laneK(L, L0)); i < nE; i++) {
        if (zcount() >= 720) break;
        const x = (p[0] + rnd(-5, 5)) * TS,
          y = (p[1] + rnd(-5, 5)) * TS;
        if (solidAt(x, y)) continue;
        const zu = mkU(1, "runner", x, y, null, L);
        zu.hp *= 1 + 0.03 * wn;
        zu.ph = an.ph;
        sessionState.units.push(zu);
      }
    }
    snd("wolves");
    sessionState.bannerS2 = "WOLF PACK - fast raiders from the wild! " + sessionState.bannerS2;
  }
  if (wn >= 8 && wn % 11 === 8) {
    for (const u of sessionState.units) if (u.t === 1 && u.lane >= 0) u.hp *= 1.15;
    const rg = 40 + wn * 8;
    for (let pi = 0; pi < playersState.RESP.length; pi++)
      playersState.RESP[pi].g += Math.round(rg * (bastionHas(pi, "embassy") ? 1.5 : 1));
    snd("eclipse");
    sessionState.bannerS2 =
      "ECLIPSE - the dead grow stronger, but relics fall: +" + rg + " gold. " + sessionState.bannerS2;
  }
  if (wn % 6 === 4) {
    const al = BASES.filter((b) => b.alive),
      cb = al.length ? al[wn % al.length] : null;
    evPush({
      k: "env",
      i: wn * 4 + 2,
      a: { g: 30 + wn * 6, f: 40 + wn * 5 },
      cn: cb ? campLabel(cb) : "",
      mu: cb && baseTrait(cb) === "merchant" ? 1.5 : 1,
    });
  }
  const EV =
    sessionState.waveN % 6 === 4
      ? null
      : sessionState.waveN % 7 === 5
        ? ["A meteor shower: rare stone falls near the walls", { s: 60 + sessionState.waveN * 8 }]
        : null;
  if (EV) {
    snd("meteor");
    for (let pi = 0; pi < playersState.RESP.length; pi++) {
      const R = playersState.RESP[pi],
        m = bastionHas(pi, "embassy") ? 1.5 : 1;
      for (const k in EV[1]) R[k] += Math.round(EV[1][k] * m);
    }
    const em =
      EV[0] +
      ": " +
      Object.entries(EV[1])
        .map(([k, v]) => "+" + v + " " + { g: "gold", w: "wood", s: "stone", f: "food" }[k])
        .join(", ");
    hudDisplayState.msgS =
      (hudDisplayState.msgT > 0 && (mc || ZNEW[sessionState.waveN]) ? hudDisplayState.msgS + "  --  " : "") + em;
    hudDisplayState.msgT = Math.max(hudDisplayState.msgT, 8);
  }
  if (wn === 30 || wn === 50) {
    const dm =
      wn === 30
        ? "The sky pales in the east. Dawn may still come: hold the bastion."
        : "Fifty waves. Even the rebels light fires in your honor.";
    hudDisplayState.msgS = (hudDisplayState.msgT > 0 ? hudDisplayState.msgS + "  --  " : "") + dm;
    hudDisplayState.msgT = Math.max(hudDisplayState.msgT, 10);
  }
  wavesState.WAVEZ = SW.n + swPending();
  for (const u of sessionState.units) if (u.t === 1 && u.lane >= 0) wavesState.WAVEZ++;
}

export function spawnAnchor(L) {
  const R = terrainState.ROUTES[L],
    i0 = laneSpawnIdx(L).i;
  for (let i = i0; i < R.pts.length; i += 2) {
    const p = R.pts[i];
    ensureAround(p[0] | 0, p[1] | 0, 1);
    const f = freeTile(p[0] | 0, p[1] | 0);
    if (f && !solid(f[0], f[1]) && (f[0] - (p[0] | 0)) ** 2 + (f[1] - (p[1] | 0)) ** 2 <= 16)
      return { p: [f[0] + 0.5, f[1] + 0.5], ph: Math.ceil(i / 3) };
  }
  return { p: R.pts[0], ph: 0 };
}

const laneK = (L, Ls) => {
  const n = Math.max(1, Ls.filter((q) => q >= 3 === L >= 3).length),
    b = Math.min(2.2, 1 + 0.15 * (sessionState.waveN - 1));
  return (b / n) * (1 + 0.15 * (n - 1));
};

function wave0() {
  /* what the scouts of the rest brought back (#83): 1 one of them saw the walls, the roads of this wave were re-picked by it */
  const knew = sessionState.scRep === 1;
  sessionState.scRep = 0;
  wavesState.k0 = sessionState.kills | 0;
  wavesState.d0 = sessionState.DRG ? sessionState.DRG.kills | 0 : 0;
  wavesState.l0 = rulesState.GST ? rulesState.GST.lost | 0 : 0;
  sessionState.waveN++;
  if (sessionState.waveN > 1) kingWaveXp();
  wmsg = "";
  if (sessionState.waveN === 2) ach("w1");
  if (sessionState.waveN === 6) {
    ach("w5");
    if (duo()) ach("duo5");
  }
  if (sessionState.waveN === 11) {
    ach("w10");
    if (duo()) ach("duo10");
  }
  bountyStart();
  reqTake();
  if (sessionState.waveN === 21) ach("w20");
  if (sessionState.waveN === 31) ach("w30");
  const df = D_();
  for (const L of sessionState.nextL) {
    const an = spawnAnchor(L),
      p = an.p;
    /* the first horde of a lane tears open its portal there; it stays for the rest of the game and every later wave of that lane comes out of it */
    if (!sessionState.portals.some((q) => q.L === L)) {
      sessionState.portals.push({ L, x: p[0], y: p[1], w: sessionState.waveN });
      wmsg = "A new portal tears open in the " + terrainState.ROUTES[L].dir;
      puff(p[0] * TS, p[1] * TS, "#b46bff", 40, 90, { T: 1.2, z: 1, vz: 3, g: -0.5, s: 0.2 });
      ring(p[0] * TS, p[1] * TS, "#b46bff", 26, 300);
    }
    const zf = (sessionState.SITE2 ? 0.8 : 1) * laneK(L, sessionState.nextL),
      /* the first five waves are fuller (#114): a kingdom now starts with five soldiers and towers that reach, v102 made them a walk */
      em =
        (EARLY[sessionState.waveN - 1] || 1) *
        (1 + 0.15 * ((sessionState.CS && sessionState.CS.pr) | 0)) *
        (respite() ? 0.6 : 1) *
        /* gentle difficulty (#403, solo option): the wave after a heavy loss is 15 % lighter */
        (sessionState.CS && sessionState.CS.adp === sessionState.waveN ? 0.85 : 1) *
        (sessionState.CS && sessionState.CS.dly === 4 ? 1.25 : 1),
      nh = Math.min(260, Math.round((16 + sessionState.waveN * 10) * df.zm * zf * em)),
      nz = Math.round(sessionState.waveN * 2.2 * df.zm * zf * em),
      nr = sessionState.waveN >= 3 ? Math.round(sessionState.waveN * 0.8 * df.zm * zf) : 0,
      nb =
        sessionState.waveN % 5 === 0
          ? Math.ceil((sessionState.waveN / 5) * df.zm * zf)
          : sessionState.waveN >= 12
            ? Math.round(((sessionState.waveN - 10) / 8) * df.zm * zf)
            : 0,
      nbm = sessionState.waveN >= 5 ? Math.round((1.5 + (sessionState.waveN - 5) * 0.45) * df.zm * zf) : 0,
      nac = sessionState.waveN >= 10 ? Math.round((2 + (sessionState.waveN - 10) * 0.5) * df.zm * zf) : 0,
      nmi = sessionState.waveN >= 15 ? Math.round((1 + (sessionState.waveN - 15) * 0.3) * df.zm * zf) : 0;
    const add = (type, c, sp) => {
      for (let i = 0; i < c; i++) {
        if (zcount() >= 720) break;
        const x = (p[0] + rnd(-sp, sp)) * TS,
          y = (p[1] + rnd(-sp, sp)) * TS;
        if (solidAt(x, y)) continue;
        const zu = mkU(1, type, x, y, null, L);
        zu.hp *= 1 + 0.05 * sessionState.waveN;
        zu.ph = an.ph;
        sessionState.units.push(zu);
      }
    };
    /* battering rams (#128), from wave 5 on the last road of the wave: huge, slow to fall, they break gates and walls five times as fast
       and hardly scratch anything else (gameplay/combat.js reads `ram`) */
    if (sessionState.waveN >= 5 && L === sessionState.nextL[sessionState.nextL.length - 1]) {
      const nr2 = Math.min(4, 1 + Math.floor((sessionState.waveN - 5) / 6));
      for (let i = 0; i < nr2 && zcount() < 720; i++) {
        const rm = mkU(1, "brute", (p[0] + rnd(-2, 2)) * TS, (p[1] + rnd(-2, 2)) * TS, null, L);
        rm.hp *= 1.5 * (1 + 0.05 * sessionState.waveN);
        rm.ram = 1;
        rm.sv = 1.25;
        rm.ph = an.ph;
        sessionState.units.push(rm);
      }
      if (!wmsg) wmsg = "Battering rams come for your gates";
    }
    /* the chieftain (#86): from wave 4 (#247; #114 had made it 3) one leads the horde on its first road; while he lives it keeps running much closer to the walls */
    if (sessionState.waveN >= 4 && L === sessionState.nextL[0] && zcount() < 720) {
      const ch = mkU(1, "brute", p[0] * TS, p[1] * TS, null, L);
      ch.hp *= 1.6 * (1 + 0.05 * sessionState.waveN);
      ch.chief = 1;
      ch.sv = 1.4; /* a head taller than a brute (drawing: rendering/swarm.js reads sv) */
      ch.ph = an.ph;
      sessionState.units.push(ch);
      if (!wmsg) wmsg = "A chieftain leads the horde: while he lives it runs to your walls";
      /* he has a name, the same on both machines (#131), and his entrance is announced */
      ch.cn = CHIEFS[(sessionState.waveN * 7 + L * 3) % CHIEFS.length];
      sessionState.bannerT = 4;
      sessionState.bannerS = ch.cn.toUpperCase();
      sessionState.bannerS2 = "A chieftain leads the horde";
    }
    const n0 = sessionState.units.length;
    if (swarmState.SWF > 0) swQueue(L, an, nh * swarmState.SWF);
    else add("husk", nh, 4.5);
    add("zombie", nz, 3);
    add("runner", nr, 3);
    add("brute", nb, 2);
    add("bomber", nbm, 3);
    add("acid", nac, 3);
    add("miner", nmi, 2);
    /* the special dead (suggestions 167, 171, 172, 173): shield bearers from wave 6, shamans from wave 9, giants carrying runners from wave 12,
       and in winter a share of the dead come frozen (zx on the unit, saved; ai/zombie-kinds.js) */
    {
      const w = sessionState.waveN,
        sp = (zx, type, n, hpK) => {
          for (let i = 0; i < n && zcount() < 720; i++) {
            const x = (p[0] + rnd(-3, 3)) * TS,
              y = (p[1] + rnd(-3, 3)) * TS;
            if (solidAt(x, y)) continue;
            const zu = mkU(1, type, x, y, null, L);
            zu.hp *= hpK * (1 + 0.05 * w);
            zu.zx = zx;
            zu.ph = an.ph;
            sessionState.units.push(zu);
          }
        };
      if (w >= 6) sp("shield", "zombie", Math.min(6, 1 + Math.floor((w - 6) / 4)), 3);
      if (w >= 9) sp("shaman", "zombie", Math.min(3, 1 + Math.floor((w - 9) / 6)), 1.5);
      if (w >= 12) sp("carrier", "brute", Math.min(3, 1 + Math.floor((w - 12) / 8)), 1.4);
      if (simSeason() === 3) sp("frost", "zombie", Math.min(14, 2 + Math.floor(w / 2)), 1.2);
    }
    let tbb = null,
      tci = 0;
    if (BASES.length) {
      const R = terrainState.ROUTES[L];
      let bd = 1e9;
      for (const b of BASES)
        if (b.alive) {
          let k = -1;
          for (let j = 0; j < R.wps.length; j++)
            if (hyp(R.wps[j][0] - b.tx, R.wps[j][1] - b.ty) < 44) {
              k = j;
              break;
            }
          if (k >= 0 && k < bd) {
            bd = k;
            tbb = b;
            tci = k;
          }
        }
    }
    if (tbb) {
      const wk = baseTrait(tbb) === "warlike" ? 1.25 : 1;
      for (let k = n0; k < sessionState.units.length; k++) {
        const zk = sessionState.units[k];
        zk.tb = tbb;
        zk.tcut = tci;
        if (wk > 1) zk.hp *= wk;
      }
      wmsg = "The horde turns on " + campLabel(tbb);
    }
  }
  snd("horn");
  sessionState.bannerT = 5;
  sessionState.bannerS = "WAVE " + sessionState.waveN;
  sessionState.bannerS2 =
    "Horde from " +
    sessionState.nextL.map((L) => terrainState.ROUTES[L].dir).join(" + ") +
    (sessionState.waveN % 5 === 0 ? "  -  BRUTES!" : "");
  const zn = ZNEW[sessionState.waveN];
  if (zn)
    sessionState.bannerS2 =
      "NEW ZOMBIES: " + zn[0] + "!  -  from " + sessionState.nextL.map((L) => terrainState.ROUTES[L].dir).join(" + ");
  sessionState.nextL = pickLanes();
  hudDisplayState.msgT = 0;
  if (knew) wmsg = "A scout saw your walls: the horde comes where you are least guarded";
  for (const c of aliveC()) swimmers(c);
  if (wmsg) {
    hudDisplayState.msgS = wmsg;
    hudDisplayState.msgT = 5;
  } else {
    const lc = aliveC().find((c) => (c.pl | 0) === LPL());
    if (lc && lc.bty && lc.bty[5]) {
      hudDisplayState.msgS = "Bounty - " + bountyText(lc.bty) + " - Reward: " + lc.bty[4] + " gold";
      hudDisplayState.msgT = 6;
    }
  }
  if (zn) {
    hudDisplayState.msgS = zn[0] + ": " + zn[1];
    hudDisplayState.msgT = 10;
  }
}

const ZNEW = {
  5: ["BOMBERS", "they blow up at your walls, or when they die - shoot them from afar, ideally inside the horde"],
  10: ["ACID SPITTERS", "their acid keeps burning men and walls - spread your troops"],
  15: ["MINERS", "they dig through cliffs, rock and woods to open a way for the horde"],
};

/* a respite after each boss wave (suggestion 11): waves 6, 11, 16... bring 40 % fewer bodies and pay 40 gold more when beaten */
export const respite = (n = sessionState.waveN) => n > 5 && n % 5 === 1;

export let callWave = function callWave() {
  if (sessionState.over || !sessionState.inGame || sessionState.waveT < 8) return;
  if (wavesState.waveOn) {
    hudDisplayState.msgS = "Finish this wave first: the next one comes after the rest time";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  /* the bonus follows the time given up (suggestion 10): about a sixth of a gold a second at wave 1, more later */
  const b = Math.round(10 + sessionState.waveN * 4 + sessionState.waveT * (0.15 + 0.02 * sessionState.waveN));
  sessionState.res.g += b;
  sessionState.waveT = 0.01;
  hudDisplayState.msgS = "Wave called early: +" + b + " gold";
  hudDisplayState.msgT = 3;
};
/* ================= NIGHT & LIGHT =================
   one night per wave: it falls as the horde closes in on the base, lasts while the horde fights, dawns 25 s after it is beaten;
   the next wave only spawns once this one is finished, after the usual rest time;
   at night whatever stands outside the light is hurt by the darkness */

/* a point of the shore of the island seen from the castle c, in the direction a (tiles), three tiles inland; null when no sea that way */
function shore(c, a) {
  const cx = c.x / TS,
    cy = c.y / TS,
    dx = Math.cos(a),
    dy = Math.sin(a);
  for (let r = 20; r < 420; r += 2) {
    const x = Math.floor(cx + dx * r),
      y = Math.floor(cy + dy * r);
    if (x < 2 || y < 2 || x > TW - 3 || y > TH - 3) return null;
    if (ter[y * TW + x] === 1) {
      const f = freeTile(Math.floor(cx + dx * (r - 4)), Math.floor(cy + dy * (r - 4)));
      return f ? [f[0] + 0.5, f[1] + 0.5] : null;
    }
  }
  return null;
}
/* swimmers (#129): from wave 7 a small part of the horde does not take the bridge: it wades out of the sea on a shore of the island and
   goes straight for the castle. One group a wave, the direction drawn by the simulation's random stream */
function swimmers(c) {
  if (sessionState.waveN < 7 || swarmState.SWF <= 0) return;
  ensureAround(Math.floor(c.x / TS), Math.floor(c.y / TS), 3);
  const p = shore(c, rnd(0, 6.2832));
  if (!p) return;
  swQueue(sessionState.nextL[0], { p, ph: 65535 }, Math.round((8 + sessionState.waveN * 2) * swarmState.SWF));
  if (!wmsg) wmsg = "Some of the horde swims round the bridge";
}
/* a raid by day (#130): from wave 4, one rest in three, half a wave comes down the first road of the next wave when half the rest is
   spent. No night, no boss, no count: the rest goes on. `rdW` on the castle (saved whole) says the rest was drawn */
function dayRaid() {
  const c = sessionState.CS;
  if (!c || sessionState.peace || c.rdW === sessionState.waveN || sessionState.waveN < 4) return;
  if (wavesState.burnAt || sessionState.waveT > sessionState.waveI * 0.5 || sessionState.waveT < 30) return;
  c.rdW = sessionState.waveN;
  if (rnd(0, 1) > 0.34 || swarmState.SWF <= 0) return;
  const L = sessionState.nextL[0],
    an = spawnAnchor(L);
  swQueue(L, an, Math.round((16 + sessionState.waveN * 10) * 0.5 * swarmState.SWF));
  hudDisplayState.msgS = "A raid in broad daylight: part of the horde did not wait for the night";
  hudDisplayState.msgT = 7;
  snd("horn");
}
/* lighter since the King found wave 3 nearly impossible (v106, #247): were 1.8 1.7 1.55 1.4 1.2 */
/* playtest #251: a gold-starved kingdom with 12 soldiers fell at wave 3; the third wave is a touch lighter (was 1.25 1.15 1.05) */
const EARLY = [1.15, 1.05, 0.95, 1, 1];
/* proper names, the same in every language */
const CHIEFS = ["Gorrak", "Mordrun", "Vashka", "Uldrek", "Skarn", "Brakka", "Ythar", "Drogmar", "Hesk", "Tolvar"];
export const restT = () => 600 * D_().tm;

/* the wave is finished when only a handful of stragglers is left (2%, or after 15 min at worst): the rest timer starts, and at dawn the sun burns the stragglers */
export function waveTick() {
  let rem = SW.n + swPending(),
    chief = false,
    scouts = 0;
  for (const u of sessionState.units)
    if (u.t === 1 && u.lane >= 0) {
      rem++;
      if (u.hp > 0) {
        if (u.chief) chief = true;
        if (u.sc) {
          scouts++;
          if (scoutSees(u)) {
            /* it saw the walls: the horde re-picks the roads of the next wave by what guards them */
            u.sc = 0;
            if (!sessionState.scRep) {
              sessionState.scRep = 1;
              sessionState.nextL = pickLanes(true);
              hudDisplayState.msgS = "A scout saw your walls: the next horde will come where you are least guarded";
              hudDisplayState.msgT = 6;
              snd("horn");
            }
          }
        }
      }
    }
  swRunTo(chief ? 40 : 95);
  if (wavesState.scOut && !scouts && !sessionState.scRep) {
    sessionState.scRep = 2;
    hudDisplayState.msgS = "The scouts are slain: the next horde comes blind";
    hudDisplayState.msgT = 5;
  }
  wavesState.scOut = scouts > 0;
  wavesState.hordeOn =
    wavesState.waveOn &&
    (SW.q.length > 0 || rem > Math.max(6, wavesState.WAVEZ * 0.02)) &&
    sessionState.time - wavesState.waveST < 900;
  if (wavesState.hordeOn) wavesState.hordeT = sessionState.time;
  else if (wavesState.waveOn) {
    wavesState.waveOn = false;
    sessionState.waveT = sessionState.waveI = restT();
    wavesState.burnAt = sessionState.time + 25;
    sessionState.bannerT = 4;
    sessionState.bannerS = "WAVE " + sessionState.waveN + " BEATEN";
    sessionState.bannerS2 = "Dawn is coming - next wave in " + mmss(sessionState.waveT);
    snd("victory");
    hudDisplayState.slowT = 1.6;
    /* an heir (#162): a kingdom whose King has fallen and whose castle stands gets a new King, with his guards, when the wave is beaten */
    for (const c of aliveC()) {
      const pl = c.pl | 0;
      if (sessionState.units.some((u) => u.type === "king" && u.t === 0 && u.hp > 0 && (u.pl | 0) === pl)) continue;
      if (!c.kf || (sessionState.DRGP && pl === 1)) continue;
      c.kf = 0;
      const p0 = playersState.CURPL;
      setPl(pl);
      roleHooks.startKing(c);
      setPl(p0);
      if (c.kx0 > 0)
        for (const u of sessionState.units)
          if (u.type === "king" && u.t === 0 && u.hp > 0 && (u.pl | 0) === pl) {
            u.kxp = Math.floor(c.kx0 / 2);
            c.kx0 = 0;
          }
      /* the partner's heir is his own achievement and his own news (review #249) */
      if (!MP.on || pl === LPL()) {
        ach("heir");
        hudDisplayState.msgS = "An heir takes the crown - He learnt half of what his father knew";
        hudDisplayState.msgT = 6;
      }
    }
    /* the treasury pays (#187): 3 % of the gold of each kingdom when a wave is beaten, 60 at most */
    for (const Rp of playersState.RESP)
      if (Rp && Rp.g > 0)
        Rp.g += Math.min(
          60,
          Math.floor(Rp.g * 0.03),
        ); /* the frame loop plays the next moments slowly (solo, core/frame-loop.js) */
    /* what the wave cost (#94) */
    const kd = sessionState.DRG ? Math.max(0, (sessionState.DRG.kills | 0) - (wavesState.d0 | 0)) : 0,
      kl = Math.max(0, (sessionState.kills | 0) - (wavesState.k0 | 0)),
      lo = Math.max(0, (rulesState.GST ? rulesState.GST.lost | 0 : 0) - (wavesState.l0 | 0));
    if (rulesState.GST) (rulesState.GST.wv || (rulesState.GST.wv = [])).push(kl + kd);
    /* a wave beaten without a man lost pays each kingdom (suggestion 42) */
    const fl = lo === 0 && kl > 0 ? 20 + 5 * sessionState.waveN : 0;
    if (fl) {
      for (const Rp of playersState.RESP) if (Rp) Rp.g += fl;
      ach("flaw");
    }
    profWave();
    kingSay(fl ? "Not one man lost. Well fought!" : "Well fought! Rest while you can.");
    cheer();
    if (respite()) for (const Rp of playersState.RESP) if (Rp) Rp.g += 40;
    if (sessionState.CS && sessionState.CS.dly === 4 && playersState.RESP[0]) playersState.RESP[0].g += 50;
    /* the Treasurer King (talent 14): 25 gold for each wave beaten */
    playersState.RESP.forEach((Rp, pl) => {
      if (Rp && plHas(pl, 14)) Rp.g += 25;
    });
    if (!MP.on && sessionState.CS && pref("adp", false) && lo >= 8 + sessionState.waveN) {
      sessionState.CS.adp = sessionState.waveN + 1;
      wmsg2 = "Heavy losses: the next wave will be lighter";
    }
    lootChest();
    mercLeave();
    if (sessionState.waveN >= 1) reqOffer();
    const bp = bountyEnd();
    hudDisplayState.msgS =
      (sessionState.DRG
        ? "Wave " + sessionState.waveN + ": " + kl + " slain by the kingdom, " + kd + " by the dragon, " + lo + " lost"
        : "Wave " + sessionState.waveN + ": " + kl + " slain, " + lo + " lost") +
      (fl ? " - Flawless wave: +" + fl + " gold" : "") +
      (wmsg2 ? " - " + wmsg2 : "") +
      (bp ? " - Bounty done: +" + bp + " gold" : "");
    wmsg2 = "";
    hudDisplayState.msgT = 8;
  }
  if (!wavesState.waveOn) dayRaid();
  if (wavesState.burnAt && sessionState.time >= wavesState.burnAt) {
    wavesState.burnAt = 0;
    let nb = 0;
    for (let i = 0; i < SW.n; i++) {
      if (SW.hp[i] <= 0) continue;
      SW.hp[i] = 0;
      if (nb++ < 40) puff(SW.x[i], SW.y[i], "#ff9a3c", 3, 30, { T: 0.9, z: 0.5, vz: 2.4, g: -0.5, s: 0.1 });
    }
    for (const u of sessionState.units)
      if (u.t === 1 && u.lane >= 0 && u.hp > 0) {
        u.hp = 0;
        u.nokill = true;
        if (nb++ < 60) puff(u.x, u.y, "#ff9a3c", 6, 40, { T: 1, z: 0.6, vz: 2.6, g: -0.5, s: 0.12 });
      }
    if (nb) {
      hudDisplayState.msgS = "The sun burns the last zombies";
      hudDisplayState.msgT = 3;
    }
    scoutsOut();
  }
}

/* ---- scouts (#83): once the sun has burnt the stragglers, three runners leave the portal of the next wave's first road. One that comes
   within 26 tiles of a castle has seen the walls (the horde then picks its roads by their guard, gameplay/reset.js); kill all three on the
   way and the horde comes blind. They are ordinary runners otherwise. From the rest after wave 2. */
function scoutsOut() {
  if (sessionState.waveN < 2 || sessionState.over || !sessionState.nextL || !sessionState.nextL.length) return;
  const L = sessionState.nextL[0],
    an = spawnAnchor(L);
  for (let i = 0; i < 3; i++) {
    if (zcount() >= 720) break;
    const x = (an.p[0] + rnd(-2, 2)) * TS,
      y = (an.p[1] + rnd(-2, 2)) * TS;
    if (solidAt(x, y)) continue;
    const z = mkU(1, "runner", x, y, null, L);
    z.sc = 1;
    z.sv = 0.85;
    z.ph = an.ph;
    sessionState.units.push(z);
  }
}
function scoutSees(u) {
  const R = 26 * TS,
    dx = u.x - (terrainState.CX + 0.5) * TS,
    dy = u.y - (terrainState.CY + 0.5) * TS;
  if (dx * dx + dy * dy < R * R) return true;
  const s2 = sessionState.SITE2;
  if (!s2) return false;
  const ex = u.x - (s2.tx + 0.5) * TS,
    ey = u.y - (s2.ty + 0.5) * TS;
  return ex * ex + ey * ey < R * R;
}

export const smst = (a, b, x) => {
  const t = Math.max(0, Math.min(1, (x - a) / (b - a)));
  return t * t * (3 - 2 * t);
};

export function hordeDist() {
  const C = aliveC();
  let b = 1e18;
  if (!C.length) return 1e9;
  const st = Math.max(1, Math.ceil(SW.n / 700));
  for (let i = 0; i < SW.n; i += st)
    for (const c of C) {
      const dx = SW.x[i] - c.x,
        dy = SW.y[i] - c.y,
        d = dx * dx + dy * dy;
      if (d < b) b = d;
    }
  for (const u of sessionState.units)
    if (u.t === 1 && u.lane >= 0)
      for (const c of C) {
        const dx = u.x - c.x,
          dy = u.y - c.y,
          d = dx * dx + dy * dy;
        if (d < b) b = d;
      }
  return Math.sqrt(b) / TS;
}

export function setCallWaveHandler(handler) {
  callWave = handler;
}
