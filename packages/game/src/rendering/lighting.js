import { hyp } from "../core/math.js";
import { nightSim } from "../gameplay/lighting.js";
import { DIR4, FCELL, TS } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { rmotion } from "../core/prefs.js";
import { _o, glow, smk } from "./effects.js";
import { FORT_TOP } from "./models/builds/walls.js";
import { LMU, NGU } from "./materials.js";
import { CAM, hemi, scene, sun } from "./scene.js";
import { THREE } from "./three.js";
import { gh } from "../world/terrain-queries.js";

/* ---- day / night ---- */
let SKYD;
let SKYN;
let SKYU;
let _sk;
let SUND;
let SUNU, MOON;

export let nightK = 0;
let lampT = 0;

function nightTarget() {
  if (!sessionState.inGame || !sessionState.started) return 0;
  return nightSim();
}

const LP = [];

let LAMPM;
let HALOM;

let LAMPS = [];

function lampList() {
  LAMPS = [];
  for (const s of sessionState.structs) {
    if (s.t !== 0 || s.prog < 1) continue;
    const b = s.bh || 0;
    if (s.type === "tower" || s.type === "keep") {
      if (s.sz > FCELL) {
        /* a great tower: the torches either side of its door (tiles from its middle, along its front and across), in timber the fire
           basket under the roof of its top */
        const [fx, fy] = DIR4[(s.rot | 0) & 3];
        for (const d of [-1.5, 1.5])
          LAMPS.push([s.x + (fx * 4.5 - fy * d) * TS, s.y + (fy * 4.5 + fx * d) * TS, b + 2.9, 1]);
        if (s.tier === 0 && !s.weapon)
          LAMPS.push([
            s.x - 0.5 * TS,
            s.y - 0.5 * TS,
            b + (s.type === "keep" ? FORT_TOP.keep : FORT_TOP.tower) + 0.8,
            1,
          ]);
      } else LAMPS.push([s.x, s.y, b + FORT_TOP.tower1 + 0.5, 1]);
    } else if (s.type === "gate") {
      /* the torches beside the arch, on both faces */
      for (const a of [-2.5, 2.5])
        for (const c of [-2.5, 2.5])
          LAMPS.push([s.x + (s.ax ? c : a) * TS, s.y + (s.ax ? a : c) * TS, b + 2.9, c > 0 ? 1 : 0.9]);
    } else if (s.type === "castle" && s.sz >= 12) {
      /* the block castle: the sconces either side of the gate and of the keep door (tiles from its middle, along its front and across) */
      const [fx, fy] = DIR4[(s.rot | 0) & 3];
      for (const [f, d, h, w] of [
        [9.4, -1.5, 3.7, 1],
        [9.4, 1.5, 3.7, 1],
        [2.4, -1.5, 3.7, 0.8],
        [2.4, 1.5, 3.7, 0.8],
      ])
        LAMPS.push([s.x + (fx * f - fy * d) * TS, s.y + (fy * f + fx * d) * TS, b + h, w]);
    } else if (s.type === "castle") {
      const [fx, fy] = DIR4[(s.rot | 0) & 3],
        st = s.tier !== 0;
      for (const [dx, dy] of [
        [-1, -1],
        [1, -1],
        [-1, 1],
        [1, 1],
      ]) {
        const fr = dx * fx + dy * fy > 0,
          big = s.sz >= 12,
          K = big ? s.sz / 2 - 3.5 : s.sz === 5 ? 1.9 : 1.04;
        if (st)
          LAMPS.push([
            s.x + dx * TS * K,
            s.y + dy * TS * K,
            b + (big ? 12.5 : s.sz === 5 ? (fr ? 6.2 : 6.9) : fr ? 5.85 : 6.6),
            1.1,
          ]);
        else if (fr)
          LAMPS.push([
            s.x + dx * TS * K * 1.04,
            s.y + dy * TS * K * 1.04,
            b + (big ? 12.5 : s.sz === 5 ? 3.1 : 2.69),
            0.9,
          ]);
      }
      const ox = (1.5 - 1.18) * TS;
      LAMPS.push(
        st
          ? [s.x - fx * ox, s.y - fy * ox, b + 8.85, 1.6]
          : [s.x - fx * 0.55 * TS, s.y - fy * 0.55 * TS, b + 3.44, 1.1],
      );
    } else if (s.type === "wall") {
      /* the fire basket some pieces carry on a merlon (set when the piece is drawn) */
      const L = s.o3 && s.o3.userData.lamp;
      if (L) LAMPS.push([L[0] * TS, L[1] * TS, L[2], 0.8]);
    } else if (s.type === "torch") LAMPS.push([s.x, s.y, b + 2.6, 0.85]);
    else if (s.type === "market") LAMPS.push([s.x, s.y, b + 1.5, 0.55]);
  }
}

function applyLamps() {
  const N = nightK;
  if (N < 0.02) {
    LAMPM.count = 0;
    HALOM.count = 0;
    LP.forEach((l) => (l.intensity = 0));
    return;
  }
  if (sessionState.clockT - lampT > 0.5) {
    lampT = sessionState.clockT;
    lampList();
  }
  const cx = CAM.x * TS,
    cy = CAM.z * TS,
    R = (CAM.dist * 1.8 + 30) * TS;
  let n = 0;
  const near = [];
  for (const L of LAMPS) {
    const dd = hyp(L[0] - cx, L[1] - cy);
    if (dd > R) continue;
    const fl = 1 + 0.12 * Math.sin(sessionState.clockT * 9 + L[0] * 0.01 + L[1] * 0.02);
    _o.position.set(L[0] / TS, L[2], L[1] / TS);
    _o.rotation.set(0, sessionState.clockT, 0);
    const sc = 0.11 * L[3] * N;
    _o.scale.set(sc, sc * 1.5, sc);
    _o.updateMatrix();
    LAMPM.setMatrixAt(n, _o.matrix);
    glow(L[0] / TS, L[2], L[1] / TS, 0.8 * L[3] * fl, 1, 0.66, 0.3, 0.7 * N);
    glow(L[0] / TS, L[2] - 0.2, L[1] / TS, 2.2 * L[3], 1, 0.5, 0.2, 0.09 * N * fl);
    /* the pool of warm light on the ground under it (v109): a soft additive disc, wider for a lamp set high */
    const gy = gh(L[0] / TS, L[1] / TS),
      pr = (2.2 + Math.min(4, Math.max(0, L[2] - gy) * 0.35)) * L[3] * (0.96 + 0.04 * fl);
    _o.position.set(L[0] / TS, gy + 0.07, L[1] / TS);
    _o.rotation.set(-Math.PI / 2, 0, 0);
    _o.scale.set(pr, pr, 1);
    _o.updateMatrix();
    HALOM.setMatrixAt(n, _o.matrix);
    n++;
    if (n >= 400) break;
    if (L[3] >= 1) near.push([dd, L]);
  }
  LAMPM.count = n;
  HALOM.count = n;
  HALOM.material.opacity = 0.34 * N;
  LAMPM.instanceMatrix.needsUpdate = true;
  HALOM.instanceMatrix.needsUpdate = true;
  near.sort((a, b) => a[0] - b[0]);
  for (let i = 0; i < 6; i++) {
    const l = LP[i],
      q = near[i];
    if (q) {
      l.position.set(q[1][0] / TS, q[1][2] + 0.4, q[1][1] / TS);
      l.intensity = (q[1][3] > 1 ? 0.58 : 0.4) * N * (1 + 0.1 * Math.sin(sessionState.clockT * 8 + i * 2));
    } else l.intensity = 0;
  }
}

/* chimney smoke (visual only, stateless: no particle is stored, the puffs are a function of the clock): finished buildings of the
   local kingdom near the camera smoke from the chimneys their model declares (geometry.userData.chim) */
let chimT = -1;
let CHIM = [];
const _cv = new THREE.Vector3();

function chimneySmoke() {
  if (!sessionState.inGame || !sessionState.started || rmotion()) return;
  const T = sessionState.clockT;
  if (T - chimT > 0.7 || T < chimT) {
    chimT = T;
    CHIM = [];
    const cx = CAM.x * TS,
      cy = CAM.z * TS,
      R = (CAM.dist * 1.3 + 14) * TS;
    for (const s of sessionState.structs) {
      if (CHIM.length >= 90) break;
      if (s.t !== 0 || s.prog < 1 || s.hp <= 0 || !s.o3 || Math.abs(s.x - cx) > R || Math.abs(s.y - cy) > R) continue;
      let me = s.o3.children[0];
      if (me && !me.isMesh) me = me.children[0];
      const ch = me && me.geometry && me.geometry.userData.chim;
      if (!ch) continue;
      for (const c of ch) {
        _cv.set(c[0], c[1], c[2]);
        me.localToWorld(_cv);
        CHIM.push([_cv.x, _cv.y, _cv.z]);
      }
    }
  }
  const g = 0.78 - 0.4 * nightK;
  for (let i = 0; i < CHIM.length; i++) {
    const c = CHIM[i],
      ph = c[0] * 1.7 + c[2] * 2.3;
    for (let k = 0; k < 3; k++) {
      const t = (T * 0.22 + ph + k / 3) % 1;
      smk(
        c[0] + t * 0.34 + Math.sin(ph + t * 5) * 0.05,
        c[1] + t * 1.25,
        c[2] + Math.cos(ph * 3 + t * 4) * 0.05,
        0.13 + t * 0.34,
        g,
        g,
        g * 1.03,
        (1 - t) * 0.42 * Math.min(1, t * 6),
        ph + t,
      );
    }
  }
}

export function applyDay(dt) {
  chimneySmoke();
  const tg = nightTarget();
  nightK += (tg - nightK) * Math.min(1, (dt || 0.016) * 1.4);
  const N = nightK,
    sm = 1 - N,
    dusk = Math.pow(Math.sin(N * Math.PI), 2);
  _sk
    .copy(SKYN)
    .lerp(SKYD, sm)
    .lerp(SKYU, dusk * 0.45);
  scene.background.copy(_sk);
  scene.fog.color.copy(_sk);
  hemi.intensity = (0.34 + 0.28 * sm) * 1.06;
  sun.intensity = (0.12 + 0.66 * sm) * 1.19;
  LMU.value = hemi.intensity + sun.intensity;
  NGU.value = N;
  /* by night the sun light is the moon's: cold and blue, so shapes still read in the dark (v109) */
  sun.color
    .copy(SUND)
    .lerp(SUNU, dusk * 0.7)
    .lerp(MOON, N * 0.75);
  dayK = sm;
  applyLamps();
}

export let dayK = 1;

export function initializeSceneLighting() {
  SKYD = new THREE.Color(0xb9d2ee);
  SKYN = new THREE.Color(0x141c3c);
  SKYU = new THREE.Color(0xf0a070);
  _sk = new THREE.Color();
  SUND = new THREE.Color(0xe6f0ff);
  SUNU = new THREE.Color(0xff9a60);
  MOON = new THREE.Color(0x8fa8ff);

  for (let i = 0; i < 6; i++) {
    const l = new THREE.PointLight(0xff9a48, 0, 17, 2);
    l.position.set(0, -50, 0);
    scene.add(l);
    LP.push(l);
  }
  LAMPM = new THREE.InstancedMesh(
    new THREE.OctahedronGeometry(1, 0),
    new THREE.MeshBasicMaterial({ color: 0xffc070 }),
    400,
  );
  /* ground light pools: a disc with a soft radial falloff (canvas texture) */
  const pc = document.createElement("canvas");
  pc.width = pc.height = 64;
  const px = pc.getContext("2d"),
    gr = px.createRadialGradient(32, 32, 0, 32, 32, 32);
  gr.addColorStop(0, "rgba(255,255,255,1)");
  gr.addColorStop(0.45, "rgba(255,255,255,0.55)");
  gr.addColorStop(1, "rgba(255,255,255,0)");
  px.fillStyle = gr;
  px.fillRect(0, 0, 64, 64);
  HALOM = new THREE.InstancedMesh(
    new THREE.PlaneGeometry(2, 2),
    new THREE.MeshBasicMaterial({
      color: 0xffa050,
      map: new THREE.CanvasTexture(pc),
      transparent: true,
      opacity: 0.3,
      depthWrite: false,
      blending: THREE.AdditiveBlending,
    }),
    400,
  );
  HALOM.renderOrder = 2;

  [LAMPM, HALOM].forEach((m) => {
    m.frustumCulled = false;
    m.count = 0;
    scene.add(m);
  });
}
