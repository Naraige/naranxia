import { snd } from "../audio/sound.js";
import { prestigeUp } from "../core/prefs.js";
import { dist, rnd } from "../core/math.js";
import { zcount } from "./zombie-lanes.js";
import { solidAt } from "../world/traversal.js";
import { target } from "../gameplay/combat.js";
import { ach } from "../gameplay/achievements.js";
import { mkU } from "../gameplay/entities.js";
import { setLightShade } from "../gameplay/light-state.js";
import { edgeDist, T, TS } from "../gameplay/rules.js";
import { sessionState, simSeason } from "../gameplay/session.js";
import { spawnAnchor } from "../gameplay/waves.js";
import { TC } from "../i18n/language.js";
import { puff, ring, shake } from "../rendering/effects.js";
import { canvasesState } from "../ui/canvases.js";
import { hudDisplayState, kingSay } from "../ui/hud-state.js";

/* ================= WAVE BOSS (#7) =================
   Every 10th wave (10, 20, 30...) one giant brute joins the horde on the first route. It is a normal brute (flag `boss`, scale 1.6, much more
   hp) with a stomp every 6.5 s when something is within 3 tiles: it hurts every unit and building around it. All of it runs in the
   simulation with its own timer `bt` (sim time), so both co-op machines agree; the units keep the flag in saves (units are saved whole). */
/* named bosses (lore: the old world's fallen leaders), by order of appearance; the index is stored on the unit */
export const BOSSN = ["The Knight of Darkness", "The Bell-Bearer", "The Frost King", "The Hive Queen"];
/* legend shown on the banner when each boss appears (same order as BOSSN); text only, no effect on the simulation */
export const BOSSL = [
  "He swore to hold the light. The dark kept his oath, and kept him.",
  "He rang the last bell of the old world. The dead still answer.",
  "He ruled the northern snows. The cold still obeys him.",
  "She fed a whole city to her brood. The brood remembers.",
];
/* kingdom journal: sessionState.jrn = [[wave, kind (0 boss arrives, 1 boss falls), boss index], ...] (numbers only, saved in SAVA, absent = empty) */
export function jrnAdd(k, bn) {
  const J = sessionState.jrn || (sessionState.jrn = []);
  if (J.length < 200) J.push([sessionState.waveN | 0, k, bn | 0]);
}
export function bossFell(u) {
  jrnAdd(1, u.bn);
  if (u.col) {
    /* the end of the tale (#191, #222): the Colossus of wave 50 is down. The game goes on for whoever wants more */
    sessionState.bannerT = 12;
    sessionState.bannerS = "THE COLOSSUS HAS FALLEN";
    sessionState.bannerS2 = "Naranxia stands. A game by King Naraige - thank you for holding the walls";
    ach("col");
    if (sessionState.SITE2 || sessionState.DRGP) ach("colduo");
    snd("victory");
    if (!sessionState.SITE2 && !sessionState.DRGP && !sessionState.peace) {
      prestigeUp();
      hudDisplayState.msgS = "Prestige gained: your next solo games will be harder";
      hudDisplayState.msgT = 10;
    }
    return;
  }
  sessionState.bannerT = 4.5;
  sessionState.bannerS = "BOSS SLAIN";
  sessionState.bannerS2 = BOSSN[u.bn | 0] + " - has fallen";
}
export function bossSpawn(L0) {
  if (sessionState.waveN % 10 || sessionState.waveN < 10 || !L0.length) return;
  const L = L0[0],
    an = spawnAnchor(L),
    zu = mkU(1, "brute", an.p[0] * TS, an.p[1] * TS, null, L);
  zu.boss = 1;
  kingSay("A giant comes! Hold the line!");
  /* a short look at it as it comes (suggestion 186): the camera glides to the boss and back (ui/notices.js, visual only) */
  hudDisplayState.cine = { x: zu.x / TS, z: zu.y / TS, t: 3.2, b: null };
  zu.bn = (sessionState.waveN / 10 - 1) % BOSSN.length;
  zu.sv = 1.6;
  zu.hp *= 3.5 + sessionState.waveN * 0.25;
  if (sessionState.waveN === 50) {
    /* the Colossus (#191): three times the life of a boss of its wave, half as tall again; it rages at two thirds and at one third */
    zu.col = 1;
    zu.sv = 2.4;
    zu.hp *= 3;
  }
  zu.bmax = zu.hp;
  zu.ph = an.ph;
  sessionState.units.push(zu);
  jrnAdd(0, zu.bn);
  sessionState.bannerS2 = zu.col
    ? "The Colossus - the last of the old world walks to your walls"
    : BOSSN[zu.bn] + " - " + BOSSL[zu.bn];
  /* its own cry, heard from anywhere (suggestions 165, 183) */
  snd("bloodmoon");
  shake(0.3);
}

export function bossStomp(u) {
  const R = TS * 3.4,
    x = u.x,
    y = u.y;
  snd("boom", x, y);
  ring(x, y, u.bn ? "#d8c090" : "#9a3cff", 22, 300);
  puff(x, y, u.bn ? "#8a7058" : "#3a1e5a", 14, 100, { T: 0.8, z: 0.3, vz: 3.4, g: 9, s: 0.15 });
  shake(0.4);
  for (const s of sessionState.structs)
    if (s.hp > 0 && s.t !== 1 && s.prog >= 1) {
      const dd = Math.max(0, edgeDist(s, x, y));
      if (dd < R)
        s.hp -=
          (70 + sessionState.waveN * 5) * (1 - (dd / R) * 0.6) * (s.type === "castle" || s.type === "keep" ? 0.5 : 1);
    }
  for (const e of sessionState.units)
    if (e.t === 0 && e.hp > 0 && !e.gar && !e.shel) {
      const dd = Math.max(0, dist(e.x, e.y, x, y) - T[e.type].r);
      if (dd < R) {
        e.hp -= (18 + sessionState.waveN * 1.2) * (1 - (dd / R) * 0.6) * (e.wcT > sessionState.time ? e.wcP || 1 : 1);
        e.hurt = 0.25;
      }
    }
}

/* each named boss has one more ability on its own timer `bs` (sim time, saved with the unit):
   0 Knight of Darkness dims every light within 7 tiles of him (bossShade, no timer: the dark veil walks with him), 1 Bell-Bearer calls 6 husks every 16 s, 2 Frost King chills troops within 6 tiles every 9 s,
   3 Hive Queen lays 4 runners every 12 s. Summons use the same seeded rnd as the wave spawns, so both co-op machines agree. */
function bossPower(u, dt) {
  u.bs = (u.bs || 8) - dt;
  if (u.bs > 0) return;
  const n = u.bn | 0,
    x = u.x,
    y = u.y,
    wn = sessionState.waveN;
  if (n === 0) {
    /* his power is the dark he carries (bossShade below, read by the lights of the night): the ring only shows how far it reaches */
    u.bs = 5;
    ring(x, y, "#9a3cff", 18, SHADE_R);
  } else if (n === 1 || n === 3) {
    u.bs = n === 1 ? 16 : 12;
    const k = n === 1 ? 6 : 4,
      ty = n === 1 ? "husk" : "runner";
    snd("boom", x, y);
    ring(x, y, n === 1 ? "#ffd070" : "#e070ff", 16, 260);
    for (let i = 0; i < k; i++) {
      const px = x + rnd(-TS * 2.2, TS * 2.2),
        py = y + rnd(-TS * 2.2, TS * 2.2);
      if (solidAt(px, py) || zcount() >= 720) continue;
      const z = mkU(1, ty, px, py, null, u.lane);
      z.hp *= 1 + 0.05 * wn;
      z.ph = u.ph;
      sessionState.units.push(z);
    }
  } else {
    u.bs = 9;
    ring(x, y, "#9ad8ff", 20, 320);
    puff(x, y, "#cfeaff", 10, 90, { T: 0.7, z: 0.3, vz: 2.2, g: 6, s: 0.14 });
    const R = TS * 6;
    for (const e of sessionState.units)
      if (e.t === 0 && e.hp > 0 && !e.gar && !e.shel && dist(e.x, e.y, x, y) < R) {
        e.hp -= (8 + wn * 0.8) * (e.wcT > sessionState.time ? e.wcP || 1 : 1);
        e.hurt = 0.25;
      }
  }
}

/* the Knight of Darkness (bn 0) carries the dark: a light within SHADE_R of him (centre to centre) keeps SHADE_K of its radius, the
   castle and the keep excepted. Asked by lightSources (gameplay/lighting.js) twice a second; simulation state only */
const SHADE_R = TS * 7,
  SHADE_K = 0.55;
export function bossShade() {
  const B = [];
  for (const u of sessionState.units) if (u.boss && u.t === 1 && u.hp > 0 && !(u.bn | 0)) B.push(u);
  if (!B.length) return null;
  return (x, y) => {
    for (const u of B) if (dist(x, y, u.x, u.y) < SHADE_R) return SHADE_K;
    return 1;
  };
}

/* WINTER FEAST (sessionState.sev "winter"): gift bearers walk with the horde, one for every four waves and one more (six at most):
   a husk half as tall again with five times the life, that pays GIFT gold to the player who strikes it down. Simulation, with the
   seeded rnd of the wave; the sparkle that shows them is visual (puff). The unit keeps `gift` in saves. */
export const giftGold = () => 60 + sessionState.waveN * 6;
export function giftSpawn(L0) {
  if (sessionState.sev !== "winter" || !L0.length) return;
  const n = Math.min(6, 1 + ((sessionState.waveN / 4) | 0));
  for (let i = 0; i < n; i++) {
    const L = L0[i % L0.length],
      an = spawnAnchor(L),
      x = (an.p[0] + rnd(-4, 4)) * TS,
      y = (an.p[1] + rnd(-4, 4)) * TS;
    if (solidAt(x, y) || zcount() >= 720) continue;
    const z = mkU(1, "husk", x, y, null, L);
    z.gift = 1;
    z.sv = 1.5;
    z.hp *= 5 * (1 + 0.05 * sessionState.waveN);
    z.ph = an.ph;
    sessionState.units.push(z);
  }
  hudDisplayState.msgS = "Winter Feast - gift bearers walk with the horde, strike them down for gold";
  hudDisplayState.msgT = 6;
}
export function giftAI(u, dt) {
  u.gs = (u.gs || 0) - dt;
  if (u.gs > 0) return;
  u.gs = 0.5;
  puff(u.x, u.y, "#ffd23c", 2, 26, { T: 0.9, z: 1.1, vz: 1.2, g: -0.5, s: 0.11 });
  puff(u.x, u.y, "#e8f6ff", 1, 20, { T: 0.7, z: 1.3, vz: 0.8, g: -0.3, s: 0.09 });
}

/* the rages of the Colossus: at two thirds and at one third of its life six brutes rise around it and the ground shakes */
function colossus(u) {
  const ph = u.hp < u.bmax / 3 ? 2 : u.hp < (u.bmax * 2) / 3 ? 1 : 0;
  if ((u.cp | 0) >= ph) return;
  u.cp = ph;
  for (let i = 0; i < 6 && zcount() < 720; i++) {
    const a = (i / 6) * 6.2832,
      x = u.x + Math.cos(a) * TS * 4,
      y = u.y + Math.sin(a) * TS * 4;
    if (solidAt(x, y)) continue;
    const z = mkU(1, "brute", x, y, null, u.lane);
    z.hp *= 1 + 0.05 * sessionState.waveN;
    z.ph = u.ph;
    sessionState.units.push(z);
  }
  ring(u.x, u.y, "#b46bff", 44, 520);
  shake(0.4);
  snd("dragonroar", u.x, u.y);
  sessionState.bannerT = 4;
  sessionState.bannerS = "THE COLOSSUS RAGES";
  sessionState.bannerS2 = ph === 2 ? "One third of its life is left" : "Two thirds of its life are left";
}
/* the special dead (suggestions 167, 171): a shaman raises two dead every 6 s (twelve at most); the others act in gameplay/combat.js
   (shield bearer, frost) and gameplay/simulation.js (the giant's runners) */
export function zxAI(u, dt) {
  if (u.zx !== "shaman") return;
  if ((u.rT = (u.rT == null ? 4 : u.rT) - dt) > 0 || (u.rn | 0) >= 12) return;
  u.rT = 6;
  for (let i = 0; i < 2 && zcount() < 720; i++) {
    const x = u.x + rnd(-50, 50),
      y = u.y + rnd(-50, 50);
    if (solidAt(x, y)) continue;
    const z = mkU(1, "zombie", x, y, null, u.lane);
    z.ph = u.ph;
    sessionState.units.push(z);
    u.rn = (u.rn | 0) + 1;
  }
  puff(u.x, u.y, "#9a6bff", 10, 60, { T: 0.8, z: 1, vz: 2, g: -0.5, s: 0.12 });
  snd("chant", u.x, u.y);
}
/* the boss of each season (suggestion 173): every 9 s a power of the season round him: spring roots that hold the men (slowed),
   summer fire that burns them, autumn four runners called, winter a frost that slows everyone within 7 tiles */
function seasonPower(u, dt) {
  if ((u.sbT = (u.sbT == null ? 6 : u.sbT) - dt) > 0) return;
  u.sbT = 9;
  const s = simSeason(),
    R = TS * (s === 3 ? 7 : 5);
  if (s === 2) {
    for (let i = 0; i < 4 && zcount() < 720; i++) {
      const x = u.x + rnd(-70, 70),
        y = u.y + rnd(-70, 70);
      if (solidAt(x, y)) continue;
      const z = mkU(1, "runner", x, y, null, u.lane);
      z.ph = u.ph;
      sessionState.units.push(z);
    }
    ring(u.x, u.y, "#d08a3a", 24, 260);
    return;
  }
  for (const m of sessionState.units)
    if (m.t === 0 && m.hp > 0 && dist(m.x, m.y, u.x, u.y) < R) {
      if (s === 1) m.hp -= 14;
      else m.frT = sessionState.time + (s === 3 ? 3 : 2.5);
    }
  ring(u.x, u.y, ["#5fc04a", "#ff6a20", "#d08a3a", "#a8e0ff"][s], R / 1.4, 320);
  if (s === 3) snd("frost", u.x, u.y);
  puff(u.x, u.y, ["#5fc04a", "#ff6a20", "#d08a3a", "#e8f6ff"][s], 18, R * 0.8, {
    T: 0.9,
    z: 0.6,
    vz: 1.5,
    g: 0.5,
    s: 0.14,
  });
}
export function bossAI(u, dt) {
  if (u.col) colossus(u);
  bossPower(u, dt);
  if (!u.col) seasonPower(u, dt);
  u.bt = (u.bt || 3) - dt;
  if (u.bt > 0) return;
  const [b] = target(u, TS * 3, 0);
  if (b) {
    u.bt = 6.5;
    bossStomp(u);
  } else u.bt = 0.4;
}

export function bossBar(UW, y) {
  let b = null;
  for (const u of sessionState.units)
    if (u.boss && u.hp > 0) {
      b = u;
      break;
    }
  if (!b) return 0;
  const bw = Math.min(240, UW - 40),
    bx = Math.round((UW - bw) / 2),
    by = y + 11;
  TC(BOSSN[b.bn | 0] || "BOSS", UW / 2, y + 1, "#e9b6ff", 0.85);
  canvasesState.ctx.fillStyle = "#000";
  canvasesState.ctx.fillRect(bx - 1, by - 1, bw + 2, 8);
  canvasesState.ctx.fillStyle = "#2a0e3c";
  canvasesState.ctx.fillRect(bx, by, bw, 6);
  const fw = Math.max(1, Math.round(bw * Math.max(0, Math.min(1, b.hp / (b.bmax || b.hp)))));
  canvasesState.ctx.fillStyle = "#a63cff";
  canvasesState.ctx.fillRect(bx, by, fw, 6);
  canvasesState.ctx.fillStyle = "#d9a0ff";
  canvasesState.ctx.fillRect(bx, by, fw, 1);
  return 20;
}

setLightShade(bossShade);
