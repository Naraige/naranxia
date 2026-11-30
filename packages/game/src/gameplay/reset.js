import { dailyRule, DAILY, pref, prestige } from "../core/prefs.js";
import { eventId } from "../core/seasonal-events.js";
import { campsState } from "../ai/camps.js";
import { laneSpawnIdx, WSEE } from "../ai/zombie-lanes.js";
import { initAI } from "../ai/kingdoms.js";
import { RHAS, ROLE, workerRolesState } from "../ai/worker-roles.js";
import { PRES, SAPL, workplacesState } from "../ai/workplaces.js";
import { PUD, SCRT } from "../ai/zombies.js";
import { diagnosticsState } from "../debug/diagnostics.js";
import { ACH, profBase, TOASTS } from "./achievements.js";
import { castleRotAt, tfo } from "./construction.js";
import { ALERTS, LASTALERT, economyState, FAT, PBASE, PRICE, syncTradeC } from "./economy.js";
import { mk, spawn } from "./entities.js";
import { roleHooks } from "./role-hooks.js";
import { formationsState } from "./formations.js";
import { lightingState } from "./lighting.js";
import { BAD, playersState, setPl } from "./players.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { CLM, RL } from "./resources.js";
import { C, CHALF, CSZ, CWOOD, FOOD0, RALLY, RALLYC, RS, RS2, TS } from "./rules.js";
import { selectionState } from "./selection.js";
import { D_, sessionState } from "./session.js";
import { simulationState } from "./simulation.js";
import { gstReset } from "./statistics.js";
import { qReset } from "./quests.js";
import { evReset } from "./events.js";
import { swReset } from "./swarm.js";
import { wavesState } from "./waves.js";
import { objectivesState, objReset, SPK, SPKK, SPO } from "../multiplayer/objectives.js";
import { home } from "../rendering/camera.js";
import { fowReset } from "../rendering/fog.js";
import { ICR } from "../rendering/model-icons.js";
import { icoPart } from "../rendering/pixel-icons.js";
import { build3D } from "../rendering/structures.js";
import { calcFD } from "../world/connectivity.js";
import { GF } from "../world/pathfinding.js";
import { ensureAround, initWorld } from "../world/terrain.js";
import { terrainState } from "../world/terrain-state.js";
import { LVO } from "../world/traversal.js";

/* the lanes of a wave are drawn at random, but a lane whose far end is too near a castle (see laneSpawnIdx) only comes after the others: same draws, then a stable reorder */
const farFirst = (A) => {
  const sc = A.map((L) => (laneSpawnIdx(L).d >= WSEE ? 1e9 : laneSpawnIdx(L).d));
  return A.slice().sort((a, b) => sc[A.indexOf(b)] - sc[A.indexOf(a)]);
};
/* ---- a smarter enemy (#73): the horde scouts the defences ----
   One difficulty only (the King), but the horde no longer picks its roads blindly. Between two waves it sends scouts (#83, gameplay/waves.js):
   if one of them comes within sight of a castle and lives, the horde weighs every road by what guards its last 90 tiles (towers, ballistas and
   cannons count full, walls, gates and traps a little, the soldiers standing there too) and takes the least guarded ones first: a kingdom
   fortified on one side only is attacked on the other. If every scout is slain on the way, the horde comes blind, as it always did.
   Simulation state and the seeded RNG only, so both machines agree. */
const GUARD = { tower: 3, ballista: 5, cannon: 6, bastion: 4, wall: 0.25, gate: 0.5 };
export function laneGuard(L) {
  const R = terrainState.ROUTES[L];
  if (!R) return 0;
  const P = R.pts,
    n0 = Math.max(0, P.length - 60),
    near = (x, y) => {
      for (let i = n0; i < P.length; i += 4) {
        const dx = P[i][0] - x,
          dy = P[i][1] - y;
        if (dx * dx + dy * dy < 14 * 14) return true;
      }
      return false;
    };
  let g = 0;
  for (const s of sessionState.structs)
    if (s.hp > 0 && s.prog >= 1) {
      const w = GUARD[s.type] || (s.type.indexOf("trap") >= 0 ? 0.5 : 0);
      if (w && near(s.x / TS, s.y / TS)) g += w;
    }
  for (const u of sessionState.units)
    if (u.t === 0 && u.hp > 0 && u.type !== "peasant" && near(u.x / TS, u.y / TS)) g += 0.5;
  return g;
}
const weakFirst = (A) => {
  const g = A.map(laneGuard);
  return A.slice().sort((a, b) => g[A.indexOf(a)] - g[A.indexOf(b)]);
};
export function pickLanes(smart) {
  const order = (A) => (smart ? weakFirst(farFirst(A)) : farFirst(A)),
    n = Math.min(
      3,
      1 + (sessionState.waveN > 2 ? 1 : 0) + (sessionState.waveN > 6 ? 1 : 0) + (Math.random() < 0.25 ? 1 : 0),
    ),
    A = order([0, 1, 2].sort(() => Math.random() - 0.5)).slice(0, n);
  if (!sessionState.SITE2) return A;
  const n2 = Math.min(
    3,
    1 + (sessionState.waveN > 2 ? 1 : 0) + (sessionState.waveN > 6 ? 1 : 0) + (Math.random() < 0.25 ? 1 : 0),
  );
  return A.concat(order([3, 4, 5].sort(() => Math.random() - 0.5)).slice(0, n2));
}

export function reset() {
  sessionState.jrn = [];
  sessionState.sev = sessionState.sevPick != null ? sessionState.sevPick : eventId();
  sessionState.sevPick = null;
  evReset();
  diagnosticsState.DEVU = false;
  diagnosticsState.devOpen = false;
  simulationState.SIMTK = 0;
  formationsState.FGS = [];
  formationsState.FORCEF = null;
  PUD.length = 0;
  SCRT.clear();
  LVO.clear();
  simulationState.shelOn = false;
  simulationState.shelRel = 0;
  for (const o of ROLE.concat(RHAS)) o.b = o.r = o.t = 0;
  workerRolesState.roleT = 0;
  SAPL.clear();
  PRES.clear();
  workplacesState.saplT = 0;
  swReset();
  wavesState.hordeT = -1e9;
  wavesState.hordeOn = false;
  wavesState.waveOn = false;
  wavesState.burnAt = 0;
  wavesState.hordeD = 1e9;
  wavesState.nightLv = 0;
  wavesState.nightCk = 0;
  wavesState.waveST = -1e9;
  lightingState.LITL = [];
  sessionState.WLD = [];
  sessionState.LOOT = [];
  lightingState.darkT = 0;
  Object.assign(PRICE, PBASE);
  FAT.w = FAT.s = FAT.f = 0;
  economyState.priceT = 0;
  syncTradeC();
  CLM.clear();
  ACH.clear();
  wavesState.WAVEZ = 0;
  TOASTS.length = 0;
  RALLY[0] = RALLY[1] = RALLYC[0] = RALLYC[1] = null;
  RS2.on = null;
  RS2.t = 0;
  RS2.ch = {};
  for (const k in RS2.done) RS2.done[k] = false;
  ALERTS.length = 0;
  LASTALERT.t = 0;
  economyState.alertT = 0;
  economyState.farmT = 0;
  sessionState.UID = 0;
  sessionState.SID = 0;
  BAD.clear();
  fowReset();
  RS.done = false;
  RS.on = false;
  RS.t = 0;
  Object.assign(C, CWOOD);
  playersState.BTIER = 1;
  selectionState.selB = null;
  if (ICR) {
    icoPart("tier");
    icoPart("units");
  }
  tfo.clear();
  campsState.campT = 0;
  sessionState.units = [];
  sessionState.structs = [];
  sessionState.fx = [];
  sessionState.pt = [];
  sessionState.queue = [];
  playersState.RESP = [
    { g: D_().g, w: 0, s: 0, f: FOOD0 },
    { g: D_().g, w: 0, s: 0, f: FOOD0 },
  ];
  setPl(0);
  sessionState.over = false;
  sessionState.time = 0;
  sessionState.waveT = sessionState.waveI = D_().first;
  sessionState.kills = 0;
  profBase();
  gstReset();
  objReset();
  qReset();
  sessionState.paused = false;
  sessionState.bannerT = 0;
  sessionState.waveN = 0;
  sessionState.mode = null;
  SPK.clear();
  SPO.clear();
  SPKK.clear();
  objectivesState.SPKV++;
  GF.clear();
  for (const k in RL) delete RL[k];
  initWorld();
  sessionState.CS2 = null;
  sessionState.CS = mk(0, "castle", terrainState.CX - CHALF, terrainState.CY - CHALF, CSZ, true);
  sessionState.CS.rot = castleRotAt(sessionState.CS, sessionState.CROT);
  /* prestige (#217): a solo game carries the prestige of this browser on its castle (saved); a co-op game has none */
  sessionState.CS.pr = sessionState.SITE2 || sessionState.DRGP ? 0 : prestige();
  /* the daily challenge (suggestion 52), solo with the option */
  sessionState.CS.dly = sessionState.SITE2 || sessionState.DRGP || !pref("dly", false) ? 0 : dailyRule();
  if (sessionState.CS.dly === 1) playersState.RESP[0].g += 300;
  if (sessionState.CS.dly) {
    hudDisplayState.msgS = "Rule of the day - " + DAILY[sessionState.CS.dly];
    hudDisplayState.msgT = 8;
  }
  if (sessionState.SITE2) {
    ensureAround(sessionState.SITE2.tx, sessionState.SITE2.ty, 3);
    setPl(1);
    sessionState.CS2 = mk(0, "castle", sessionState.SITE2.tx - CHALF, sessionState.SITE2.ty - CHALF, CSZ, true);
    sessionState.CS2.rot = castleRotAt(sessionState.CS2, sessionState.SITE2.rot | 0);
    setPl(0);
  }
  sessionState.nextL = pickLanes();
  sessionState.portals = [];
  calcFD();
  initAI();
  /* a kingdom starts with three peasants, two knights and three archers (#108), its King and his guards */
  const START = ["knight", "knight", "archer", "archer", "archer"];
  ["g", "w", "s"].forEach((j) => spawn(0, "peasant", 1, j));
  START.forEach((u) => spawn(0, u, 1));
  roleHooks.startKing(sessionState.CS);
  if (sessionState.CS2) {
    setPl(1);
    ["g", "w", "s"].forEach((j) => spawn(0, "peasant", 1, j, sessionState.CS2));
    START.forEach((u) => spawn(0, u, 1, undefined, sessionState.CS2));
    roleHooks.startKing(sessionState.CS2);
    setPl(0);
  }
  /* co-op with a dragon rider: player 2 has no castle, his dragon waits by his partner's */
  sessionState.DRG = sessionState.DRGP ? roleHooks.mkDragon(sessionState.CS) : null;
  build3D();
  home();
}
