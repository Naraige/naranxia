import { rmotion } from "../core/prefs.js";
import { TS } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { CAM, scene } from "./scene.js";
import { THREE } from "./three.js";
import { gh } from "../world/terrain-queries.js";

/* ---- the wild animals (#208, gameplay/wildlife.js) ----
   Drawing only: each deer or wolf of the simulation is a few boxes in one instanced mesh, turned the way it walks, its legs moving
   from the real clock. Two looks each (the King chooses on a board, WILD_LOOK): deer 0 red deer with antlers and a pale rump,
   1 fallow deer, lighter, spotted, small antlers; wolf 0 grey wolf with a pale chest, 1 black wolf with ember eyes. */
export const WILD_LOOK = { deer: 0, wolf: 0 };
const CAP = 900,
  VIEW = 75;
let mesh = null,
  n = 0;
const o = new THREE.Object3D(),
  col = new THREE.Color(),
  LAST = new WeakMap();

function init() {
  mesh = new THREE.InstancedMesh(
    new THREE.BoxGeometry(1, 1, 1),
    new THREE.MeshLambertMaterial({ color: 0xffffff }),
    CAP,
  );
  mesh.frustumCulled = false;
  /* the colours are sized from `count` when first set: before it goes to zero */
  mesh.setColorAt(0, col.set(0xffffff));
  mesh.count = 0;
  scene.add(mesh);
}
/* a box of the animal: (fx forward, y up, sx sideways) from its feet, turned by its heading */
let BX = 0,
  BY = 0,
  BZ = 0,
  BS = 0,
  BC = 0;
function box(f, y, s, lf, h, ws, c, rot) {
  if (n >= CAP) return;
  o.position.set(BX + BS * f + BC * s, BY + y + h / 2, BZ + BC * f - BS * s);
  o.rotation.set(rot || 0, Math.atan2(BS, BC), 0, "YXZ");
  o.scale.set(ws, h, lf);
  o.updateMatrix();
  mesh.setMatrixAt(n, o.matrix);
  mesh.setColorAt(n++, col.set(c));
}
function deer(v, sw) {
  const c = v ? "#c79a62" : "#8a5a34",
    d = v ? "#a67c48" : "#6e4526",
    pale = v ? "#f1e6cf" : "#e3d3b4";
  box(0, 0.62, 0, 1.15, 0.5, 0.46, c);
  box(0, 0.6, 0, 0.9, 0.16, 0.48, pale);
  box(-0.56, 0.78, 0, 0.1, 0.3, 0.3, pale);
  box(0.6, 0.98, 0, 0.26, 0.56, 0.26, c);
  box(0.82, 1.42, 0, 0.5, 0.28, 0.3, c);
  box(1.08, 1.4, 0, 0.14, 0.16, 0.2, "#2a1c14");
  for (const s of [-1, 1]) {
    box(0.66, 1.68, s * 0.17, 0.1, 0.16, 0.08, d);
    if (v) {
      box(0.6, 1.72, s * 0.1, 0.07, 0.22, 0.07, "#d9cfb8");
      box(-0.1 + s * 0.14, 1.1, s * 0.2, 0.1, 0.03, 0.1, pale);
      box(0.24 - s * 0.1, 1.1, s * 0.12, 0.1, 0.03, 0.1, pale);
    } else {
      box(0.6, 1.72, s * 0.12, 0.07, 0.34, 0.07, "#d9cfb8");
      box(0.6, 2.0, s * 0.24, 0.07, 0.07, 0.2, "#d9cfb8");
      box(0.6, 2.02, s * 0.36, 0.07, 0.2, 0.07, "#d9cfb8");
      box(0.74, 1.9, s * 0.12, 0.2, 0.07, 0.07, "#d9cfb8");
    }
    for (const f of [0.42, -0.42]) box(f + (f > 0 === s > 0 ? sw : -sw) * 0.22, 0, s * 0.15, 0.13, 0.64, 0.13, d);
  }
}
function wolf(v, sw) {
  const c = v ? "#26262c" : "#8b9099",
    d = v ? "#17171b" : "#666b74",
    pale = v ? "#3a3a42" : "#d9dbe0";
  box(0, 0.42, 0, 1.0, 0.36, 0.38, c);
  box(0.36, 0.4, 0, 0.36, 0.2, 0.4, pale);
  box(0.42, 0.62, 0, 0.36, 0.3, 0.44, c);
  box(0.72, 0.66, 0, 0.36, 0.32, 0.36, c);
  box(0.98, 0.62, 0, 0.26, 0.16, 0.2, d);
  box(-0.66, 0.5, 0, 0.5, 0.14, 0.14, d, 0.5);
  for (const s of [-1, 1]) {
    box(0.66, 0.98, s * 0.12, 0.08, 0.16, 0.1, d);
    box(0.9, 0.84, s * 0.1, 0.03, 0.06, 0.06, v ? "#ff7a2a" : "#f2d24a");
    for (const f of [0.36, -0.36]) box(f + (f > 0 === s > 0 ? sw : -sw) * 0.2, 0, s * 0.13, 0.12, 0.44, 0.12, d);
  }
}
/* a crow of the dead (suggestion 158): black, a grey beak, red eyes; fl is the flap (-1..1), the outer feathers rise and fall */
function crow(fl) {
  const k = 0.7,
    bb = (f, y, sd, lf, h, ws, cc) => box(f * k, y * k, sd * k, lf * k, h * k, ws * k, cc);
  const c = "#17171c",
    d = "#2a2a33";
  bb(0, 0, 0, 0.62, 0.22, 0.24, c);
  bb(0.36, 0.06, 0, 0.22, 0.22, 0.22, c);
  bb(0.54, 0.1, 0, 0.16, 0.07, 0.08, "#8a8a80");
  bb(-0.4, 0.04, 0, 0.26, 0.05, 0.22, d);
  for (const s of [-1, 1]) {
    bb(0.42, 0.14, s * 0.1, 0.05, 0.05, 0.03, "#e03030");
    bb(0.02, 0.14 + fl * 0.06, s * 0.3, 0.32, 0.04, 0.36, d);
    bb(-0.02, 0.14 + fl * 0.2, s * 0.62, 0.26, 0.04, 0.3, c);
  }
}
/* one animal at a place of the world (tiles), for the game and for the review boards */
export function drawWild(kind, look, x, z, yaw, sw, y) {
  BX = x;
  BZ = z;
  BY = y == null ? gh(x, z) : y;
  BS = Math.sin(yaw);
  BC = Math.cos(yaw);
  if (kind === 2) crow(sw);
  else (kind ? wolf : deer)(look, sw);
}

export function wildlife() {
  if (!sessionState.started || sessionState.over || sessionState.showMap) {
    if (mesh) mesh.count = 0;
    return;
  }
  if (!mesh) init();
  n = 0;
  const T = rmotion() ? 0 : sessionState.clockT;
  for (const e of sessionState.WLD || []) {
    const x = e[1] / TS,
      z = e[2] / TS;
    if (Math.abs(x - CAM.x) > VIEW || Math.abs(z - CAM.z) > VIEW) continue;
    const mv = Math.hypot(e[4] - e[1], e[5] - e[2]) > 3,
      l = LAST.get(e),
      yaw = mv ? Math.atan2(e[4] - e[1], e[5] - e[2]) : l || 0;
    LAST.set(e, yaw);
    if (e[0] === 2) {
      const fl = Math.sin(T * 13 + x * 3);
      drawWild(2, 0, x, z, yaw, fl, gh(x, z) + (mv ? 2.6 : 1.2) + fl * 0.08);
      continue;
    }
    drawWild(
      e[0],
      e[0] ? WILD_LOOK.wolf : WILD_LOOK.deer,
      x,
      z,
      yaw,
      mv ? Math.sin(T * (e[0] || e[6] ? 14 : 6) + x) : 0,
    );
  }
  mesh.count = n;
  mesh.instanceMatrix.needsUpdate = true;
  if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
}
