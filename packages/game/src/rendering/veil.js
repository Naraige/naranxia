import { rmotion } from "../core/prefs.js";
import { lightingState } from "../gameplay/light-state.js";
import { TH, TS, TW } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { wavesState } from "../gameplay/waves.js";
import { snd } from "../audio/sound.js";
import { nightK } from "./lighting.js";
import { CAM, camera, scene } from "./scene.js";
import { THREE } from "./three.js";
import { gh } from "../world/terrain-queries.js";

/* ---- the dark veil stands up (the King, v101, #110: "faire un voile violet en 3D plus imposant") ----
   The veil was a purple wash painted on the unlit ground (rendering/fog.js). Now it also rises: around every light of the deep night a
   wall of slow purple columns stands at the edge of the lit ground, tall where the light ends and lower further out, so the kingdom sits
   in a bowl of light with the veil towering around it. Drawing only (additive, no depth written), from the lights the simulation already
   keeps (lightingState.LITL) and the real clock; with reduced motion the columns stand still. */
const CAP = 1500,
  STEP = 3 /* tiles between two columns */,
  BAND = 12 /* how far beyond the light they stand */,
  CREEP = 3;
let mesh = null,
  amt = 0,
  creep = 0,
  told = false;
const o = new THREE.Object3D(),
  col = new THREE.Color();

/* the veil is a bank of mist: many large soft round puffs, always turned to the camera, that melt into each other (the King, v105: "le
   voile est toujours des vieux cônes il faut quelque chose de plus uniforme"). No edge anywhere: each puff is a round fade */
function puffTex() {
  const c = document.createElement("canvas");
  c.width = c.height = 64;
  const g = c.getContext("2d"),
    r = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  r.addColorStop(0, "rgba(255,255,255,1)");
  r.addColorStop(0.45, "rgba(255,255,255,.55)");
  r.addColorStop(1, "rgba(255,255,255,0)");
  g.fillStyle = r;
  g.fillRect(0, 0, 64, 64);
  const tx = new THREE.CanvasTexture(c);
  tx.minFilter = THREE.LinearFilter;
  return tx;
}
function init() {
  mesh = new THREE.InstancedMesh(
    new THREE.PlaneGeometry(1, 1),
    new THREE.MeshBasicMaterial({
      map: puffTex(),
      color: 0xffffff,
      transparent: true,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
      fog: false,
    }),
    CAP,
  );
  mesh.frustumCulled = false;
  mesh.renderOrder = 6;
  /* the colours are sized from `count` when first set: before it goes to zero */
  mesh.setColorAt(0, col.set(0xffffff));
  mesh.count = 0;
  scene.add(mesh);
}
const hash = (x, z) => {
  const s = Math.sin(x * 127.1 + z * 311.7) * 43758.5453;
  return s - Math.floor(s);
};

export function veil3D(dt) {
  const L = lightingState.LITL,
    on = sessionState.started && !sessionState.over && !sessionState.showMap && L.length > 0 && nightK > 0.4;
  amt += ((on ? 1 : 0) - amt) * Math.min(1, dt * 1.5);
  /* while the horde fights in the night the veil leans in over the edge of the light, up to CREEP tiles, and draws back when the wave is
     beaten (#118). Drawing only: the lit ground of the rules does not move */
  const push = on && wavesState.hordeOn && !sessionState.paused;
  creep += ((push ? CREEP : 0) - creep) * Math.min(1, dt * (push ? 0.05 : 0.5));
  if (push && !told) snd("veil");
  told = push;
  if (amt < 0.02) {
    if (mesh) mesh.count = 0;
    return;
  }
  if (!mesh) init();
  const T = rmotion() ? 0 : sessionState.clockT,
    R = Math.min(64, CAM.dist * 1.5 + 26),
    x0 = Math.floor((CAM.x - R) / STEP) * STEP,
    z0 = Math.floor((CAM.z - R) / STEP) * STEP;
  let n = 0;
  for (let z = z0; z <= CAM.z + R && n < CAP; z += STEP)
    for (let x = x0; x <= CAM.x + R && n < CAP; x += STEP) {
      if (x < 2 || z < 2 || x > TW - 3 || z > TH - 3) continue;
      const h1 = hash(x, z),
        h2 = hash(z + 9, x - 4),
        px = x + (h1 - 0.5) * STEP,
        pz = z + (h2 - 0.5) * STEP;
      /* how far outside the nearest light, in tiles (negative: lit) */
      let d = 1e9;
      for (let i = 0; i < L.length; i++) {
        const e = (Math.hypot(px * TS - L[i][0], pz * TS - L[i][1]) - L[i][2]) / TS;
        if (e < d) d = e;
        if (d < 0) break;
      }
      if (d < 0.5 - creep || d > BAND) continue;
      /* not between the buildings: a place with lights on three sides of it or more is inside the kingdom, a gap between two lit
         rounds, and no mist rises there (the King, v104) */
      if (d < 9) {
        let q = 0;
        for (let i = 0; i < L.length; i++) {
          const ex = L[i][0] - px * TS,
            ez = L[i][1] - pz * TS;
          if (ex * ex + ez * ez > (L[i][2] + 11 * TS) * (L[i][2] + 11 * TS)) continue;
          q |= Math.abs(ex) > Math.abs(ez) ? (ex > 0 ? 1 : 2) : ez > 0 ? 4 : 8;
        }
        if (q === 15 || q === 7 || q === 11 || q === 13 || q === 14 || q === 3 || q === 12) continue;
      }
      const k = 1 - Math.max(0, d) / BAND,
        w = Math.sin(T * 0.25 + h1 * 6.28) * 0.5 + 0.5,
        sz = (7 + 3 * h2) * (0.9 + 0.1 * w) * amt;
      o.position.set(
        px + Math.sin(T * 0.2 + h2 * 6.28) * 0.6,
        gh(px, pz) + 1.2 + 2.6 * k * (0.7 + 0.3 * h1),
        pz + Math.cos(T * 0.18 + h1 * 6.28) * 0.6,
      );
      o.quaternion.copy(camera.quaternion);
      o.scale.set(sz, sz * (0.8 + 0.4 * k), 1);
      o.updateMatrix();
      mesh.setMatrixAt(n, o.matrix);
      /* purple, deeper towards the light where the bank is thick, blue-black further out */
      const a = amt * (0.07 + 0.07 * k) * (0.9 + 0.1 * w);
      mesh.setColorAt(n, col.setRGB(a * (0.55 + 0.3 * k), a * (0.28 + 0.1 * k), a));
      n++;
    }
  mesh.count = n;
  mesh.instanceMatrix.needsUpdate = true;
  if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
}
