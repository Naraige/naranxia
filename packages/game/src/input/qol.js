/* Quality-of-life helpers for the camera and the selection (the King, after v106: "fais-moi une centaine de QoL", #248).
   Input and drawing only: nothing here is read by the simulation, so the co-op lockstep never sees it. */
import { TS } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { NAMES } from "../ui/build-catalog.js";
import { CAM } from "../rendering/scene.js";
import { inputState, keys } from "./state.js";

/* options read every frame, cached a little like rmotion() (prefs.js) */
const PC = {};
export function qpref(k, d) {
  const n = performance.now(),
    c = PC[k];
  if (c && n - c.t < 500) return c.v;
  let v = d;
  try {
    const s = localStorage.getItem("dk_" + k);
    /* a stored 0 is a choice (King's panel "Full" is 0): only an empty or broken value takes the default */
    if (s !== null) v = typeof d === "number" ? (s === "" || isNaN(+s) ? d : +s) : s === "1";
  } catch {
    /* storage is optional: the default stands */
  }
  PC[k] = { v, t: n };
  return v;
}
export function qset(k, v) {
  try {
    localStorage.setItem("dk_" + k, typeof v === "number" ? String(v) : v ? "1" : "0");
  } catch {
    /* kept for this session only */
  }
  PC[k] = { v, t: performance.now() };
}

/* camera speed (Slow, Normal, Fast) and Shift held for twice as fast */
export const CAMSP = [
  ["Slow", 0.6],
  ["Normal", 1],
  ["Fast", 1.6],
];
export const camSpeed = () => qpref("csp", 1) * (keys.shift ? 2 : 1);

/* how long the message line stays (#248) */
export const MSGK = [
  ["Short", 0.6],
  ["Normal", 1],
  ["Long", 1.8],
];

/* smooth zoom: the wheel sets where the zoom goes, the frame eases towards it; the pan that keeps the point under the cursor in place
   is spread over the same frames */
const ZT = { d: 0, px: 0, pz: 0, on: false };
export function zoomTo(d, px, pz) {
  ZT.d = d;
  ZT.px += px || 0;
  ZT.pz += pz || 0;
  ZT.on = true;
}
export const zoomGoal = () => (ZT.on ? ZT.d : CAM.dist);
export function zoomStop() {
  ZT.on = false;
  ZT.px = ZT.pz = 0;
}
export function zoomFrame(dt) {
  if (!ZT.on) return;
  const f = Math.min(1, dt * 14);
  CAM.dist += (ZT.d - CAM.dist) * f;
  const ax = ZT.px * f,
    az = ZT.pz * f;
  CAM.x += ax;
  CAM.z += az;
  ZT.px -= ax;
  ZT.pz -= az;
  if (Math.abs(ZT.d - CAM.dist) < 0.02 && Math.abs(ZT.px) + Math.abs(ZT.pz) < 0.01) {
    CAM.dist = ZT.d;
    zoomStop();
  }
}

/* edge scrolling (an option, off by default): the mouse within 6 px of the edge of the window pans the camera */
export function edgePan(w, h) {
  if (!qpref("es", false) || inputState.out || inputState.touch || inputState.ptr) return [0, 0];
  const m = inputState.mouse,
    e = 6 * (inputState.DPR || 1);
  if (m.x < 0 || m.y < 0) return [0, 0];
  return [m.x < e ? -1 : m.x > w - e ? 1 : 0, m.y < e ? -1 : m.y > h - e ? 1 : 0];
}

/* where the camera was before a jump (Home, End, Tab, a group, the idle key): the mouse Back button returns there (#248) */
const CH = [];
export function camMark() {
  const l = CH[CH.length - 1];
  if (l && Math.abs(l.x - CAM.x) + Math.abs(l.z - CAM.z) < 2) return;
  CF.length = 0;
  CH.push({ x: CAM.x, z: CAM.z });
  if (CH.length > 12) CH.shift();
}
const CF = [];
export function camBack() {
  const l = CH.pop();
  if (!l) return false;
  zoomStop();
  CF.push({ x: CAM.x, z: CAM.z });
  CAM.x = l.x;
  CAM.z = l.z;
  return true;
}
/* the mouse Forward button goes back to where Back left */
export function camFwd() {
  const l = CF.pop();
  if (!l) return false;
  CH.push({ x: CAM.x, z: CAM.z });
  CAM.x = l.x;
  CAM.z = l.z;
  return true;
}

/* "4 x Knight - 2 x Archer": what a selection holds, for the message line */
export function selSummary(L) {
  const n = {};
  for (const u of L) n[u.type] = (n[u.type] || 0) + 1;
  return Object.keys(n)
    .sort((a, b) => n[b] - n[a])
    .slice(0, 4)
    .map((t) => n[t] + " x " + (NAMES[t] || t))
    .join(" - ");
}

/* the middle of a set of units, in tiles */
export function centreOf(L) {
  let x = 0,
    y = 0;
  for (const u of L) {
    x += u.x;
    y += u.y;
  }
  return { x: x / L.length / TS, y: y / L.length / TS };
}

export const qolReady = () => sessionState.started && !sessionState.over;
