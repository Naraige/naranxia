import { sessionState } from "../gameplay/session.js";
import { nightK } from "./lighting.js";
import { camera, scene } from "./scene.js";
import { THREE } from "./three.js";

/* ---- the night sky (#149): stars and a moon ----
   Drawing only: a dome of 700 stars and a pale moon that fade in with the night and stay around the camera. They are seen when the view
   is low enough to show the sky (the King view, the dragon). The colours of dawn and dusk are not part of this. */
let stars = null,
  moon = null;
function init() {
  const N = 700,
    p = new Float32Array(N * 3);
  let s = 12345;
  const R = () => ((s = (s * 16807) % 2147483647) - 1) / 2147483646;
  for (let i = 0; i < N; i++) {
    /* the upper half of a sphere, a little denser near the top */
    const a = R() * 6.2832,
      e = Math.asin(0.08 + R() * 0.92),
      r = 380;
    p[i * 3] = Math.cos(a) * Math.cos(e) * r;
    p[i * 3 + 1] = Math.sin(e) * r;
    p[i * 3 + 2] = Math.sin(a) * Math.cos(e) * r;
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute("position", new THREE.BufferAttribute(p, 3));
  stars = new THREE.Points(
    g,
    new THREE.PointsMaterial({
      color: 0xe8ecff,
      size: 2.2,
      sizeAttenuation: false,
      transparent: true,
      opacity: 0,
      depthWrite: false,
      fog: false,
    }),
  );
  stars.frustumCulled = false;
  stars.renderOrder = -5;
  moon = new THREE.Mesh(
    new THREE.SphereGeometry(16, 12, 10),
    new THREE.MeshBasicMaterial({ color: 0xf2f0dc, transparent: true, opacity: 0, depthWrite: false, fog: false }),
  );
  moon.renderOrder = -4;
  scene.add(stars);
  scene.add(moon);
}
export function nightSky() {
  const k = sessionState.started && !sessionState.over ? Math.max(0, Math.min(1, (nightK - 0.25) / 0.5)) : 0;
  if (k <= 0) {
    if (stars) stars.visible = moon.visible = false;
    return;
  }
  if (!stars) init();
  stars.visible = moon.visible = true;
  stars.material.opacity = 0.9 * k;
  moon.material.opacity = k;
  stars.position.copy(camera.position);
  moon.position.set(camera.position.x - 200, camera.position.y + 150, camera.position.z - 250);
}
