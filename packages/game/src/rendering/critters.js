import { rmotion } from "../core/prefs.js";
import { TS, TW } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { CAM, scene } from "./scene.js";
import { THREE } from "./three.js";
import { gh } from "../world/terrain-queries.js";
import { ter, WLV } from "../world/terrain-state.js";

/* ---- small lives of the kingdom (#146 farm animals, #147 fishing boats) ----
   Drawing only, from the real clock: two sheep and three hens wander the pen of every finished farm, and a boat with a white sail goes
   round on the water off every finished fishing port. A few coloured boxes each, in one instanced mesh; nothing here is read by the
   simulation, reduced motion keeps them still. */
const PEN = ["", "#b8bcc4", "#4a7bd8", "#ffe9a0", "#7dffa0"],
  CAP = 600,
  VIEW = 70;
let mesh = null;
const o = new THREE.Object3D(),
  col = new THREE.Color(),
  SEA = new Map(); /* port sid -> the middle of its fishing ground [x, z], or null when no water was found */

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
let n = 0;
function box(x, y, z, sx, sy, sz, yaw, c) {
  if (n >= CAP) return;
  o.position.set(x, y, z);
  o.rotation.set(0, yaw, 0);
  o.scale.set(sx, sy, sz);
  o.updateMatrix();
  mesh.setMatrixAt(n, o.matrix);
  mesh.setColorAt(n++, col.set(c));
}
/* the water nearest to a port, and a point four tiles further out the same way */
function sea(s) {
  if (SEA.has(s.sid)) return SEA.get(s.sid);
  const cx = Math.floor(s.x / TS),
    cz = Math.floor(s.y / TS);
  let best = null;
  for (let r = 7; r <= 16 && !best; r++)
    for (let k = 0; k < 24; k++) {
      const a = (k / 24) * 6.2832,
        x = Math.round(cx + Math.cos(a) * r),
        z = Math.round(cz + Math.sin(a) * r);
      if (x > 1 && z > 1 && x < TW - 2 && ter[z * TW + x] === 1) {
        best = [cx + Math.cos(a) * (r + 4), cz + Math.sin(a) * (r + 4)];
        break;
      }
    }
  SEA.set(s.sid, best);
  return best;
}

export function critters() {
  if (!sessionState.started || sessionState.over || sessionState.showMap) {
    if (mesh) mesh.count = 0;
    if (!sessionState.started) SEA.clear();
    return;
  }
  if (!mesh) init();
  const T = rmotion() ? 0 : sessionState.clockT;
  n = 0;
  for (const s of sessionState.structs) {
    if (s.t !== 0 || s.prog < 1 || s.hp <= 0) continue;
    const x0 = s.x / TS,
      z0 = s.y / TS;
    if (Math.abs(x0 - CAM.x) > VIEW || Math.abs(z0 - CAM.z) > VIEW) continue;
    if (s.type === "farm") {
      /* the pen is east of the field in the model (blocks 11..15 by 10..15 of 16): turned with the farm */
      const th = ((s.hm ? 0 : s.rot | 0) * Math.PI) / 2,
        c = Math.cos(th),
        sn = Math.sin(th),
        at = (ox, oz) => [x0 + ox * c + oz * sn, z0 - ox * sn + oz * c];
      for (let i = 0; i < 5; i++) {
        const ph = s.sid * 1.7 + i * 2.3,
          ox = 5 + Math.sin(T * 0.23 + ph) * 1.2,
          oz = 4.6 + Math.cos(T * 0.19 + ph * 1.3) * 1.5,
          [x, z] = at(ox, oz),
          yaw = th + Math.cos(T * 0.23 + ph) * 1.5,
          y = (s.bh || gh(x, z)) + 0.05;
        if (i < 2) {
          box(x, y + 0.45, z, 0.6, 0.55, 0.95, yaw, "#f3efe6");
          box(x + Math.sin(yaw) * 0.55, y + 0.6, z + Math.cos(yaw) * 0.55, 0.32, 0.32, 0.32, yaw, "#3a3530");
        } else {
          box(
            x,
            y + 0.2 + Math.abs(Math.sin(T * 6 + ph)) * 0.05,
            z,
            0.26,
            0.28,
            0.36,
            yaw,
            i === 4 ? "#c9803a" : "#fbf6e6",
          );
          box(x + Math.sin(yaw) * 0.2, y + 0.42, z + Math.cos(yaw) * 0.2, 0.12, 0.14, 0.12, yaw, "#d9402e");
        }
      }
    } else if (s.type === "port") {
      const g = sea(s);
      if (!g) continue;
      const a = T * 0.18 + s.sid,
        x = g[0] + Math.cos(a) * 4,
        z = g[1] + Math.sin(a) * 2.6,
        yaw = Math.atan2(-Math.sin(a) * 4, Math.cos(a) * 2.6),
        y = WLV + 0.15 + Math.sin(T * 1.3 + s.sid) * 0.06;
      box(x, y, z, 0.9, 0.45, 2.4, yaw, "#7a5a34");
      box(x, y + 1.1, z, 0.12, 1.9, 0.12, yaw, "#4a3524");
      box(x, y + 1.25, z, 0.06, 1.3, 1.1, yaw, "#f3efe6");
    }
  }
  /* the pennon of a specialist (gameplay/unit-variants.js): a small coloured block over his head */
  for (const u of sessionState.units) {
    if (!u.vr || u.vr === 5 || u.t !== 0 || u.hp <= 0 || u.gar) continue;
    const x = u.x / TS,
      z = u.y / TS;
    if (Math.abs(x - CAM.x) > VIEW || Math.abs(z - CAM.z) > VIEW) continue;
    box(
      x,
      (u.dy != null ? u.dy : gh(x, z)) + 3.1 + Math.sin(T * 3 + u.uid) * 0.06,
      z,
      0.32,
      0.32,
      0.32,
      T + u.uid,
      PEN[u.vr] || "#ffffff",
    );
  }
  mesh.count = n;
  mesh.instanceMatrix.needsUpdate = true;
  if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
}
