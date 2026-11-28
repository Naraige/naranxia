import { TS } from "../gameplay/rules.js";
import { sessionState, simSeason } from "../gameplay/session.js";
import { SW } from "../gameplay/swarm.js";
import { CAM, scene } from "./scene.js";
import { THREE } from "./three.js";
import { gh } from "../world/terrain-queries.js";

/* ---- tracks (#153) ----
   Drawing only: whoever walks leaves a mark behind him every 0.8 tile, flat on the ground, that fades in 45 seconds. In winter the marks
   are steps pressed in the snow (grey blue); in the other seasons only the horde marks the ground, grass trampled dark, so the road of
   a wave stays readable after it passed. One instanced mesh, a ring of 700 marks; the last place of each walker is kept beside the
   simulation (a WeakMap, the swarm by slot) and nothing here is read by it. */
const CAP = 700,
  LIFE = 45,
  STEP = TS * 0.8,
  VIEW = 80;
let mesh = null,
  head = 0,
  acc = 0;
const M = new Float32Array(CAP * 5) /* x, z, yaw, born, kind (1 snow, 2 trampled) */,
  LAST = new WeakMap(),
  SWL = new Float32Array(4096 * 2),
  o = new THREE.Object3D(),
  col = new THREE.Color();

function init() {
  mesh = new THREE.InstancedMesh(
    new THREE.BoxGeometry(1, 1, 1),
    new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.42, depthWrite: false }),
    CAP,
  );
  mesh.frustumCulled = false;
  /* the colours are sized from `count` when first set: before it goes to zero */
  mesh.setColorAt(0, col.set(0xffffff));
  mesh.count = 0;
  mesh.renderOrder = 1;
  scene.add(mesh);
}
function mark(x, y, px, py, kind) {
  const i = head * 5;
  M[i] = x / TS;
  M[i + 1] = y / TS;
  M[i + 2] = Math.atan2(x - px, y - py);
  M[i + 3] = sessionState.clockT;
  M[i + 4] = kind;
  head = (head + 1) % CAP;
}

export function tracks(dt) {
  if (!sessionState.started || sessionState.over || sessionState.showMap) {
    if (mesh) mesh.count = 0;
    if (!sessionState.started) M.fill(0);
    return;
  }
  if (!mesh) init();
  const snow = simSeason() === 3,
    now = sessionState.clockT;
  acc += dt;
  if (acc > 0.2) {
    acc = 0;
    for (const u of sessionState.units) {
      if (u.hp <= 0 || u.shel || u.gar || (u.dy || 0) - gh(u.x / TS, u.y / TS) > 0.6 || (!snow && u.t !== 1)) continue;
      if (Math.abs(u.x / TS - CAM.x) > VIEW || Math.abs(u.y / TS - CAM.z) > VIEW) continue;
      const l = LAST.get(u);
      if (!l) LAST.set(u, [u.x, u.y]);
      else if (Math.hypot(u.x - l[0], u.y - l[1]) > STEP) {
        mark(u.x, u.y, l[0], l[1], snow ? 1 : 2);
        l[0] = u.x;
        l[1] = u.y;
      }
    }
    /* the horde: one walker in six leaves marks, enough to draw its road */
    for (let i = 0; i < SW.n && i < 4096; i += 6) {
      const x = SW.x[i],
        y = SW.y[i];
      if (Math.abs(x / TS - CAM.x) > VIEW || Math.abs(y / TS - CAM.z) > VIEW) continue;
      const lx = SWL[i * 2],
        ly = SWL[i * 2 + 1],
        d = Math.hypot(x - lx, y - ly);
      if (d > STEP) {
        if (d < STEP * 4) mark(x, y, lx, ly, snow ? 1 : 2);
        SWL[i * 2] = x;
        SWL[i * 2 + 1] = y;
      }
    }
  }
  let n = 0;
  for (let k = 0; k < CAP; k++) {
    const i = k * 5,
      kind = M[i + 4];
    if (!kind) continue;
    const age = now - M[i + 3];
    if (age > LIFE || age < 0) {
      M[i + 4] = 0;
      continue;
    }
    const f = 1 - age / LIFE,
      s = kind === 1 ? 0.3 : 0.55;
    o.position.set(M[i], gh(M[i], M[i + 1]) + 0.03, M[i + 1]);
    o.rotation.set(0, M[i + 2], 0);
    o.scale.set(s * (0.5 + 0.5 * f), 0.02, s * 1.4 * (0.5 + 0.5 * f));
    o.updateMatrix();
    mesh.setMatrixAt(n, o.matrix);
    mesh.setColorAt(n++, col.set(kind === 1 ? 0x8fa3c0 : 0x3d5a2a).multiplyScalar(0.6 + 0.4 * f));
  }
  mesh.count = n;
  mesh.instanceMatrix.needsUpdate = true;
  if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
}
