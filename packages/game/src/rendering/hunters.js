import { dragonlings } from "../gameplay/dragon.js";
import { TS } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { scene } from "./scene.js";
import { THREE } from "./three.js";
import { gh } from "../world/terrain-queries.js";

/* ---- the winged hunters of the dragon (#82, gameplay/dragon.js `fo`) ----
   Drawing only: each hunter is a dark body with two wings that beat, eight tiles over the ground, turned the way it flies. Three boxes a
   hunter in one instanced mesh; where they are comes from the simulation, the beat of the wings from the real clock. */
const MAX = 14;
let mesh = null;
const o = new THREE.Object3D(),
  last = new Map();

function init() {
  mesh = new THREE.InstancedMesh(
    new THREE.BoxGeometry(1, 1, 1),
    new THREE.MeshLambertMaterial({ color: 0x3a2350, emissive: 0x2a0f45 }),
    MAX * 3,
  );
  mesh.frustumCulled = false;
  mesh.count = 0;
  scene.add(mesh);
}

export function huntersDraw() {
  const d = sessionState.DRG,
    ok = sessionState.started && !sessionState.over && d,
    /* the hunters, then the two dragonlings of the castle (#200) drawn the same way, smaller */
    F = ok ? (d.fo || []).concat(dragonlings(d).map((p) => [p[0], p[1], 1, 2])) : null;
  if (!F || !F.length) {
    if (mesh) mesh.count = 0;
    last.clear();
    return;
  }
  if (!mesh) init();
  const T = sessionState.clockT;
  let n = 0;
  for (let i = 0; i < F.length && i < MAX; i++) {
    const h = F[i],
      x = h[0] / TS,
      z = h[1] / TS,
      y = gh(x, z) + 8 + Math.sin(T * 2 + i) * 0.4,
      p = last.get(i),
      yaw = p && (p[0] !== x || p[1] !== z) ? Math.atan2(x - p[0], z - p[1]) : p ? p[2] : 0,
      beat = Math.sin(T * 11 + i * 1.7) * 0.7;
    last.set(i, [x, z, yaw]);
    /* a dragon of the horde is two and a half times a hunter (#204), a dragonling half of one */
    const k = h[3] === 1 ? 2.5 : h[3] === 2 ? 0.55 : 1;
    /* body */
    o.position.set(x, y, z);
    o.rotation.set(0, yaw, 0);
    o.scale.set(0.7 * k, 0.6 * k, 1.9 * k);
    o.updateMatrix();
    mesh.setMatrixAt(n++, o.matrix);
    /* wings */
    for (const s of [-1, 1]) {
      o.position.set(x + Math.cos(yaw) * s * 1.3 * k, y + 0.2 + Math.abs(beat) * 0.5, z - Math.sin(yaw) * s * 1.3 * k);
      o.rotation.set(0, yaw, s * beat, "YXZ");
      o.scale.set(2.3 * k, 0.12, 1.3 * k);
      o.updateMatrix();
      mesh.setMatrixAt(n++, o.matrix);
    }
  }
  mesh.count = n;
  mesh.instanceMatrix.needsUpdate = true;
}
