import { snd } from "../audio/sound.js";
import { dist } from "../core/math.js";
import { REALR } from "../core/random.js";
import { valid } from "./construction.js";
import { lack, ok, pay } from "./economy.js";
import { LPL, playersState } from "./players.js";
import { edgeDist, FCELL, RS2, TS, TW } from "./rules.js";
import { sessionState } from "./session.js";
import { ugNear, UGU } from "./spatial-index.js";
import { SW, swAny, swSplash } from "./swarm.js";
import { wavesState } from "./waves.js";
import { objectivesState, SPK, SPKK, SPO } from "../multiplayer/objectives.js";
import { TRV } from "./trap-state.js";
import { MP } from "../multiplayer/session.js";
import { puff } from "../rendering/effects.js";
import { scene } from "../rendering/scene.js";
import { gh } from "../world/terrain-queries.js";
import { THREE } from "../rendering/three.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { IC } from "../ui/icons.js";
import { gOK } from "../world/routes.js";
import { occ, ter } from "../world/terrain-state.js";

/* tile -> hp */
/* ================= SPIKE TRAPS AND BOILING OIL (#9) =================
   Spike trap (Defense menu, 10 gold + 15 wood): one tile, passable, zombies standing on it are hurt every 0.5 s until the trap breaks.
   Boiling oil (Academy research after Bastion walls): every finished wall, gate and tower scalds zombies within 1.3 tiles every 1.5 s.
   Both are simulation (timers in sim time, damage through the same lists the bombers use), traps are a Map tile -> hp saved with the game (SAVA). */
const SPKC = { g: 10, w: 15 },
  /* what each kind costs (and gives back): spikes, tar, net */
  TRAPC = [SPKC, { w: 10, g: 5 }, { w: 12, g: 4 }];

/* can a trap go on this tile (shared by the placement and its preview) */
export function spikeFree(tx, ty) {
  const i = ty * TW + tx;
  return gOK(tx, ty) && valid(tx, ty) && ter[i] !== 1 && !SPK.has(i) && !occ.has(i);
}

/* demolish tool on a trap: removed at once, 100 % of the cost back to the player who clicked (like a path tile).
   Runs inside the "b" command (build -> demolish), so both co-op machines do it at the same tick. */
export function removeSpike(tx, ty) {
  const i = ty * TW + tx;
  if (!SPK.has(i)) return false;
  const me = playersState.CURPL | 0,
    own = SPO.get(i);
  /* co-op: a trap belongs to the player who placed it; only he or the host (player 0) removes it. No owner (old save) = anyone. */
  if (MP.on && own !== undefined && own !== me && me !== 0) {
    if (me === LPL()) {
      hudDisplayState.msgS = "This trap belongs to your partner";
      hudDisplayState.msgT = 2;
      snd("err");
    }
    return true;
  }
  const kc = TRAPC[SPKK.get(i) === 2 ? 2 : SPKK.has(i) ? 1 : 0];
  SPK.delete(i);
  SPO.delete(i);
  SPKK.delete(i);
  objectivesState.SPKV++;
  /* the refund goes to the owner, so the host removing a guest's trap does not collect it */
  const R = playersState.RESP[own === undefined ? me : own | 0];
  for (const k in kc) R[k] += kc[k];
  puff((tx + 0.5) * TS, (ty + 0.5) * TS, "#8a7058", 6, 40, { T: 0.5, z: 0.1, vz: 0.8, g: 2, s: 0.1 });
  snd("click", (tx + 0.5) * TS, (ty + 0.5) * TS);
  if (!MP.on || playersState.CURPL === LPL()) {
    hudDisplayState.msgS = "Trap removed: resources recovered";
    hudDisplayState.msgT = 2;
  }
  return true;
}

export function placeSpike(tx, ty, kind = 0) {
  const SPKC = TRAPC[kind] || TRAPC[0];
  if (sessionState.over) return;
  const i = ty * TW + tx;
  if (!spikeFree(tx, ty)) {
    if (!MP.on || playersState.CURPL === LPL()) {
      hudDisplayState.msgS = "Cannot place a trap here";
      hudDisplayState.msgT = 2;
      snd("err");
    }
    return;
  }
  if (!ok(SPKC)) {
    if (!MP.on || playersState.CURPL === LPL()) {
      hudDisplayState.msgS = lack(SPKC);
      hudDisplayState.msgT = 2;
      snd("err");
    }
    return;
  }
  pay(SPKC);
  SPK.set(i, kind === 1 ? 60 : kind === 2 ? 6 : 120);
  if (kind) SPKK.set(i, kind);
  SPO.set(i, playersState.CURPL | 0);
  objectivesState.SPKV++;
  snd("build", (tx + 0.5) * TS, (ty + 0.5) * TS);
  puff((tx + 0.5) * TS, (ty + 0.5) * TS, "#8a7058", 6, 40, { T: 0.5, z: 0.1, vz: 0.8, g: 2, s: 0.1 });
}

/* Periodic ticks are decided from sessionState.time alone (like ruins): module-level accumulators were outside SAVA and reset(),
   so each co-op machine (and every resync or load) started at a different phase. true when a multiple of `per` was crossed this tick. */
function edge(dt, per) {
  return Math.floor(sessionState.time / per) !== Math.floor((sessionState.time - dt) / per);
}

/* tar, net and burning tar, every half second; true when the trap is spent */
function otherTrap(i, kd, x, y, hp, dm) {
  const Q = ugNear(1, x, y, TS * 0.7);
  if (kd === 3) {
    for (let q = 0; q < Q.length; q++) {
      const z = UGU[Q[q]];
      if (z.t === 1 && z.hp > 0 && dist(z.x, z.y, x, y) < TS * 0.7) {
        z.hp -= dm * 1.6;
        z.hurt = 0.25;
      }
    }
    swSplash(x, y, TS * 0.7, dm * 1.6, 40);
    puff(x, y, "#ff7a20", 4, 30, { T: 0.6, z: 0.2, vz: 1.6, g: -0.6, s: 0.12 });
    SPK.set(i, hp - 1);
    return hp - 1 <= 0;
  }
  for (let q = 0; q < Q.length; q++) {
    const z = UGU[Q[q]];
    if (z.t !== 1 || z.hp <= 0 || dist(z.x, z.y, x, y) >= TS * 0.7) continue;
    if (kd === 1) z.tarT = sessionState.time + 0.7;
    else if (kd === 2 && !(z.netCd > sessionState.time)) {
      z.netT = sessionState.time + 2;
      z.netCd = sessionState.time + 6;
      snd("net", x, y);
      hp--;
      SPK.set(i, hp);
      if (hp <= 0) return true;
    }
  }
  /* a net over the swarm (it slows to a crawl on it, swarm.js): one catch every half second it holds some */
  if (kd === 2 && swAny(x, y, TS * 0.7)) {
    hp--;
    SPK.set(i, hp);
    if (hp <= 0) return true;
  }
  return false;
}
export function trapTick(dt) {
  if (SPK.size) {
    if (edge(dt, 0.5)) {
      const dm = (14 + 0.5 * sessionState.waveN) * 0.5,
        dead = [];
      for (const [i, hp] of SPK) {
        const x = ((i % TW) + 0.5) * TS,
          y = (((i / TW) | 0) + 0.5) * TS,
          kd = SPKK.get(i) | 0;
        if (kd) {
          if (otherTrap(i, kd, x, y, hp, dm)) dead.push(i);
          continue;
        }
        let n = 0;
        const Q = ugNear(1, x, y, TS * 0.62);
        for (let q = 0; q < Q.length; q++) {
          const z = UGU[Q[q]];
          if (z.t === 1 && z.hp > 0 && dist(z.x, z.y, x, y) < TS * 0.62) {
            z.hp -= dm;
            z.hurt = 0.25;
            n++;
          }
        }
        /* a body of the swarm wears the pit 2, a zombie 7 (balance study after v107: 7 for each of up to 40 bodies broke a pit of 120 in
           its first half second, one blow of about 8, nothing killed) */
        const ns = swSplash(x, y, TS * 0.6, dm, 40) || 0;
        if (n || ns) {
          puff(x, y, "#c8ccd4", 3, 30, { T: 0.3, z: 0.2, vz: 1, g: -0.4, s: 0.08 });
          const nh = hp - n * 7 - ns * 2;
          if (nh <= 0) dead.push(i);
          else SPK.set(i, nh);
        }
      }
      if (dead.length) {
        for (const i of dead) {
          SPK.delete(i);
          SPO.delete(i);
          SPKK.delete(i);
        }
        objectivesState.SPKV++;
      }
    }
  }
  if (RS2.done.oil && (wavesState.waveOn || SW.n)) {
    if (edge(dt, 0.25)) {
      const dm = 12 + 0.5 * sessionState.waveN;
      for (const s of sessionState.structs) {
        if (s.t !== 0 || s.prog < 1 || s.hp <= 0 || !(s.type === "wall" || s.type === "gate" || s.type === "tower"))
          continue;
        if ((s.ot || 0) > sessionState.time) continue;
        s.ot = sessionState.time + 1.5 + ((s.sid | 0) % 8) * 0.04;
        /* 1.3 tiles from its walls: the search starts at the middle of the piece, half a diagonal away */
        const far = TS * 1.3 + (s.rad || 20) * 1.42,
          Q = ugNear(1, s.x, s.y, far);
        let n = 0;
        for (let q = 0; q < Q.length; q++) {
          const z = UGU[Q[q]];
          if (z.t === 1 && z.hp > 0 && edgeDist(s, z.x, z.y) < TS * 1.3) {
            z.hp -= dm;
            z.hurt = 0.25;
            n++;
          }
        }
        /* the swarm is scalded in a circle: the half width of the piece (the half thickness of a gate) plus the same 1.3 tiles */
        n += swSplash(s.x, s.y, TS * 1.3 + (s.gate ? (FCELL * TS) / 2 : s.rad || 20), dm, 40) || 0;
        if (n) {
          puff(s.x, s.y, "#ffb040", 4, 40, { T: 0.4, z: 0.8, vz: 1.2, g: 3, s: 0.1 });
          if (REALR() < 0.4) snd("sizzle", s.x, s.y);
        }
      }
    }
  }
}

/* ---- look: dark pit with five spikes, one instanced mesh each (rebuilt only when the traps change) ---- */
let PITC = null;
let SPKM = null,
  SPKP = null,
  SPKS = -1;

export function spkSync() {
  if (!SPK.size && !SPKM) return;
  if (SPKS === objectivesState.SPKV * 4096 + TRV.v && SPKM) return;
  if (!SPKM) {
    SPKM = new THREE.InstancedMesh(
      new THREE.ConeGeometry(0.06, 0.34, 4),
      new THREE.MeshLambertMaterial({ color: 0xaab0ba }),
      1500,
    );
    SPKP = new THREE.InstancedMesh(
      new THREE.CylinderGeometry(0.46, 0.46, 0.02, 10),
      new THREE.MeshLambertMaterial({ color: 0xffffff }),
      300,
    );
    SPKM.name = "trapSpikes";
    SPKP.name = "trapPits";
    for (const m of [SPKM, SPKP]) {
      m.frustumCulled = false;
      m.count = 0;
      scene.add(m);
    }
  }
  SPKS = objectivesState.SPKV * 4096 + TRV.v;
  if (!PITC) PITC = [0x2e2218, 0x0c0b0a, 0x8a6a3a, 0xff6a1a].map((c) => new THREE.Color(c));
  const o = new THREE.Object3D(),
    offs = [
      [0, 0],
      [0.22, 0.2],
      [-0.22, 0.2],
      [0.2, -0.22],
      [-0.2, -0.2],
    ];
  let n = 0,
    p = 0;
  for (const i of SPK.keys()) {
    if (p >= 300 || n + 5 > 1500) break;
    const x = (i % TW) + 0.5,
      z = ((i / TW) | 0) + 0.5,
      h = gh(x, z);
    o.rotation.set(0, 0, 0);
    o.scale.set(1, 1, 1);
    o.position.set(x, h + 0.012, z);
    o.updateMatrix();
    /* the pit of each kind (suggestion 160): spikes in dark earth, black tar, a brown net, tar on fire */
    const kd = SPKK.get(i) | 0;
    SPKP.setColorAt(p, PITC[kd]);
    SPKP.setMatrixAt(p++, o.matrix);
    if (kd) continue;
    for (const [a, b] of offs) {
      o.position.set(x + a, h + 0.17, z + b);
      o.updateMatrix();
      SPKM.setMatrixAt(n++, o.matrix);
    }
  }
  SPKM.count = n;
  SPKP.count = p;
  SPKM.instanceMatrix.needsUpdate = true;
  SPKP.instanceMatrix.needsUpdate = true;
  if (SPKP.instanceColor) SPKP.instanceColor.needsUpdate = true;
}

/* ---- placement preview: translucent pit with five spikes (visual only, no simulation state) ---- */
let SPKG = null;

export function spkGhost(tx, ty, good) {
  if (!SPKG) {
    SPKG = new THREE.Group();
    SPKG.userData.m = new THREE.MeshLambertMaterial({
      color: 0xaab0ba,
      transparent: true,
      opacity: 0.7,
      depthWrite: false,
    });
    const pit = new THREE.Mesh(new THREE.CylinderGeometry(0.46, 0.46, 0.02, 10), SPKG.userData.m);
    SPKG.add(pit);
    for (const [a, b] of [
      [0, 0],
      [0.22, 0.2],
      [-0.22, 0.2],
      [0.2, -0.22],
      [-0.2, -0.2],
    ]) {
      const c = new THREE.Mesh(new THREE.ConeGeometry(0.06, 0.34, 4), SPKG.userData.m);
      c.position.set(a, 0.17, b);
      SPKG.add(c);
    }
    SPKG.renderOrder = 5;
    scene.add(SPKG);
  }
  SPKG.userData.m.color.set(good ? 0x9dff9d : 0xff6a6a);
  SPKG.position.set(tx + 0.5, gh(tx + 0.5, ty + 0.5) + 0.012, ty + 0.5);
  SPKG.visible = true;
}

export function spkGhostHide() {
  if (SPKG) SPKG.visible = false;
}

export function eraTick(dt) {
  if (!RS2.done.era) return;
  if (!edge(dt, 2)) return;
  for (const s of sessionState.structs)
    if (s.t === 0 && s.prog >= 1 && s.hp > 0 && s.hp < s.max) s.hp = Math.min(s.max, s.hp + s.max * 0.01);
}

export function initializeTraps() {
  IC.era = IC.steel || IC.iron;
  IC.oil = IC.fire;
  /* the pixel stakes of rendering/pixel-icons.js win when they are drawn first */
  if (!IC.spike || IC.spike === IC.bastion) IC.spike = IC.bastion || IC.torch;
}
