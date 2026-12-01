import { ownerTheme } from "./owner-theme.js";
import { withTheme } from "../ui/kingdom-theme.js";
import { rmotion } from "../core/prefs.js";
import { snd } from "../audio/sound.js";
import { HEAL_R } from "../gameplay/construction.js";
import { T, TS } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { puff } from "./effects.js";
import { bxc, newG, toGeo } from "./geometry.js";
import { shdPose } from "./models/heraldry.js";
import { GEO } from "./models/structures.js";
import { HORSE, horseGeo } from "./models/horse.js";
import { DOG, dogGeo } from "./models/dog.js";
import { zKeyOf } from "./models/swarm.js";
import { pxCannon } from "./models/unit-accessories.js";
import { gearSig } from "./models/gear-style.js";
import { alv, PXON } from "./models/units.js";
import { scene, SHADOWS } from "./scene.js";
import { gh } from "../world/terrain-queries.js";
import { unitG } from "./terrain.js";
import { THREE } from "./three.js";
import { buildUnitGroup, CARRYG, lanceGeo, uiUMW, UL } from "./unit-instances.js";

/* units are drawn like a Minecraft player next to the blocks (v101): a block is one tile, a player 1.8 blocks (the model alone is 1.03 tiles); the title screen keeps its own framing */
export const UNITK = 1.75;

const T_C = (_u) => T.cannon.cdt;

export function cannonG() {
  if (PXON) return pxCannon();
  const G = newG(),
    WD = "#5e4026",
    WL = "#7a5532",
    IR = "#9a7438",
    IR2 = "#c09048",
    BR = "#2c2e33";
  for (const sx of [-1, 1]) {
    const x = sx * 0.27;
    bxc(G, x, 0.02, 0.36, 0.07, 0.4, 0.16, WD);
    bxc(G, x, 0.14, 0.36, 0.07, 0.16, 0.4, WD);
    bxc(G, x, 0.07, 0.36, 0.07, 0.3, 0.3, WL);
    bxc(G, x + sx * 0.04, 0.17, 0.36, 0.05, 0.1, 0.1, IR);
  }
  bxc(G, 0, 0.17, 0.36, 0.6, 0.06, 0.06, IR);
  bxc(G, 0, 0.2, 0.2, 0.36, 0.1, 0.5, WD);
  bxc(G, 0, 0.12, -0.1, 0.16, 0.08, 0.36, WD);
  bxc(G, 0, 0.08, -0.27, 0.2, 0.06, 0.08, IR);
  bxc(G, 0, 0.29, 0.3, 0.17, 0.17, 0.62, IR);
  bxc(G, 0, 0.27, 0.04, 0.22, 0.21, 0.14, IR2);
  bxc(G, 0, 0.31, -0.05, 0.08, 0.08, 0.06, IR);
  bxc(G, 0, 0.28, 0.62, 0.21, 0.21, 0.07, IR2);
  bxc(G, 0, 0.33, 0.66, 0.08, 0.08, 0.01, BR);
  for (const [x, z] of [
    [0.13, -0.06],
    [0.2, -0.02],
    [0.16, 0.04],
  ])
    bxc(G, x - 0.4, 0.01, z + 0.1, 0.07, 0.07, 0.07, BR);
  return toGeo(G);
}

/* visual only: gold sleeve stripes (0..3) from the promotion rank, soldiers of the player team */
const rkOf = (u) =>
  u.t === 0 && (u.type === "knight" || u.type === "archer")
    ? Math.min(3, ((u.xp || 0) / 4) | 0)
    : u.type === "king" && u.t === 0
      ? (u.gear | 0) & 7 /* the King's gear shows on his model (suggestion 236) */
      : 0;
const RSW_SINK = 0.04,
  RSW_K = 0.7,
  RSW_Z = 0.17;
/* the men are 23 voxels tall, not the 32 of the model the horse is drawn on: it is brought to their size */
const HS = 0.72;
function addHorse(g, th, look) {
  const H = withTheme(th, () => horseGeo(look)),
    mat = g.userData.mat,
    hb = new THREE.Mesh(H.body, mat),
    legs = [];
  hb.castShadow = SHADOWS;
  hb.scale.setScalar(HS);
  g.add(hb);
  for (const z of HORSE.lz)
    for (const x of HORSE.legs) {
      const l = new THREE.Mesh(H.leg, mat);
      l.castShadow = SHADOWS;
      l.scale.setScalar(HS);
      l.position.set(x * 0.05 * HS, HORSE.hip * 0.05 * HS, z * 0.05 * HS);
      g.add(l);
      legs.push(l);
    }
  g.userData.horse = legs;
}
function addDog(g, th) {
  const D = withTheme(th, () => dogGeo()),
    mat = g.userData.mat,
    ring = g.userData.ring;
  for (const o of g.children) if (o !== ring) o.visible = false;
  const db = new THREE.Group(),
    bm = new THREE.Mesh(D.body, mat),
    legs = [];
  bm.castShadow = SHADOWS;
  db.add(bm);
  const part = (geo, pv, parent, o) => {
    const m = new THREE.Mesh(geo, mat);
    m.castShadow = SHADOWS;
    m.position.set((pv[0] - (o ? o[0] : 0)) * 0.05, (pv[1] - (o ? o[1] : 0)) * 0.05, (pv[2] - (o ? o[2] : 0)) * 0.05);
    parent.add(m);
    return m;
  };
  const head = part(D.head, DOG.head, db);
  g.userData.dogH = head;
  g.userData.dogJ = part(D.jaw, DOG.jaw, head, DOG.head);
  g.userData.dogT = part(D.tail, DOG.tail, db);
  for (const z of DOG.lz)
    for (const x of DOG.legs) {
      const l = new THREE.Mesh(D.leg, mat);
      l.castShadow = SHADOWS;
      l.position.set(x * 0.05, DOG.hip * 0.05, z * 0.05);
      db.add(l);
      legs.push(l);
    }
  db.scale.setScalar(HS * 0.75);
  g.add(db);
  g.userData.dog = legs;
  g.userData.dogB = db;
}
function seat(d) {
  const up = HORSE.back * 0.05 * HS - d.mdl.hip + 0.03;
  d.body.position.y += up;
  for (const [l, s] of [
    [d.lL, -1],
    [d.lR, 1],
  ]) {
    l.position.set(s * (5 * HS + 0.4) * 0.05, d.mdl.hip + up, 0);
    l.rotation.set(-0.45, 0, 0);
  }
}
/* a man of the player's kingdom on a horse of the given look, standing still: for the gallery and the review boards */
export function riderPreview(type, look) {
  const g = buildUnitGroup(type, 0);
  addHorse(g, null, look);
  seat(g.userData);
  return g;
}

/* the soldiers whose faces vary (suggestion 106) */
const FACET = new Set(["spearman", "archer", "guard", "bannerman"]);
export function mkUnit(u) {
  const g = buildUnitGroup(
      u.type === "cannon" ? "gunner" : u.type === "dog" ? "scout" : u.type,
      u.t === 2 ? 20 + (u.ci || 0) : u.t,
      zKeyOf(u) ||
        (u.type === "peasant" && u.t !== 1
          ? { v: (((u.uid | 0) * 2654435761) >>> 0) % 6, hint: "p" }
          : u.t === 0 && FACET.has(u.type)
            ? { v: (((u.uid | 0) * 2246822519) >>> 0) % 12, hint: "f" }
            : null),
      rkOf(u),
      u.t === 0 ? ownerTheme(u) : null,
    ),
    mdl = g.userData.mdl,
    mat = g.userData.mat;
  if (u.type === "cannon") {
    const s0 = (mdl.sc || 1.35) * UNITK,
      cn = new THREE.Mesh(GEO["cannonU" + gearSig()] || (GEO["cannonU" + gearSig()] = cannonG()), mat);
    cn.castShadow = SHADOWS;
    cn.scale.setScalar(0.8 / s0);
    cn.position.z = 0.26 / s0;
    g.add(cn);
    g.userData.cn = cn;
    g.userData.cnz = 0.26 / s0;
    const c2 = buildUnitGroup("gunner2", u.t, null, 0, u.t === 0 ? ownerTheme(u) : null),
      e2 = c2.userData;
    c2.remove(e2.ring);
    c2.traverse((o) => {
      if (o.isMesh) o.material = mat;
    });
    c2.position.set(0.36 / s0, 0, 0.34 / s0);
    c2.rotation.y = -0.35;
    g.add(c2);
    g.userData.c2 = c2;
  }
  /* a war dog: the man of the model is hidden (only his ring stays), a dog stands in his place (models/dog.js) */
  if (u.type === "dog") addDog(g, u.t === 0 ? ownerTheme(u) : null);
  if (u.type === "bannerman") {
    const au = new THREE.Mesh(
      GEO.auB || (GEO.auB = new THREE.RingGeometry(HEAL_R / TS / 1.35 / UNITK - 0.12, HEAL_R / TS / 1.35 / UNITK, 64)),
      new THREE.MeshBasicMaterial({
        color: 0x7dffa0,
        transparent: true,
        opacity: 0.4,
        side: THREE.DoubleSide,
        depthWrite: false,
      }),
    );
    au.rotation.x = -Math.PI / 2;
    au.position.y = 0.22;
    au.renderOrder = 1;
    g.add(au);
    const fill = new THREE.Mesh(
      GEO.auBf || (GEO.auBf = new THREE.CircleGeometry(HEAL_R / TS / 1.35 / UNITK, 48)),
      new THREE.MeshBasicMaterial({ color: 0x7dffa0, transparent: true, opacity: 0.09, depthWrite: false }),
    );
    fill.rotation.x = -Math.PI / 2;
    fill.position.y = 0.2;
    g.add(fill);
    g.userData.aura = au;
  }
  if (u.type === "king") {
    const R = 10 / 1.72 / UNITK,
      au = new THREE.Mesh(
        GEO.auK || (GEO.auK = new THREE.RingGeometry(R - 0.14, R, 72)),
        new THREE.MeshBasicMaterial({
          color: 0xffd23c,
          transparent: true,
          opacity: 0.38,
          side: THREE.DoubleSide,
          depthWrite: false,
        }),
      );
    au.rotation.x = -Math.PI / 2;
    au.position.y = 0.22;
    au.renderOrder = 1;
    g.add(au);
    const fill = new THREE.Mesh(
      GEO.auKf || (GEO.auKf = new THREE.CircleGeometry(R, 56)),
      new THREE.MeshBasicMaterial({ color: 0xffd23c, transparent: true, opacity: 0.06, depthWrite: false }),
    );
    fill.rotation.x = -Math.PI / 2;
    fill.position.y = 0.2;
    g.add(fill);
    g.userData.aura = au;
  }
  if (u.type === "captain") {
    const R = 8 / 1.35 / UNITK,
      au = new THREE.Mesh(
        GEO.auC || (GEO.auC = new THREE.RingGeometry(R - 0.14, R, 64)),
        new THREE.MeshBasicMaterial({
          color: 0xffd23c,
          transparent: true,
          opacity: 0.38,
          side: THREE.DoubleSide,
          depthWrite: false,
        }),
      );
    au.rotation.x = -Math.PI / 2;
    au.position.y = 0.22;
    au.renderOrder = 1;
    g.add(au);
    const fill = new THREE.Mesh(
      GEO.auCf || (GEO.auCf = new THREE.CircleGeometry(R, 48)),
      new THREE.MeshBasicMaterial({ color: 0xffd23c, transparent: true, opacity: 0.07, depthWrite: false }),
    );
    fill.rotation.x = -Math.PI / 2;
    fill.position.y = 0.2;
    g.add(fill);
    g.userData.aura = au;
  }
  /* mounted (#121 the King out of combat, #132 riders): the horse is part of the group, its body and four legs; the rider is lifted
     onto its back by animUnit */
  if (u.hs) addHorse(g, u.t === 0 ? ownerTheme(u) : null);
  /* a rider (#132) carries a lance, the spear of the spearmen, in place of the knight's sword */
  if (u.vr === 5 && g.userData.weap) {
    const lg = lanceGeo(mdl);
    if (lg) g.userData.weap.geometry = lg;
  }
  u.sv = u.sv || 0.95 + Math.random() * 0.1;
  const v = 0.93 + Math.random() * 0.12;
  mat.color.setRGB(v, v, v);
  {
    const s0 = (mdl.sc || 1.35) * u.sv * (u.ttl ? 1 : UNITK);
    g.scale.set(-s0, s0, s0);
    g.userData.sc = s0;
  }
  if (!u.ttl) {
    const ip = [];
    g.traverse((o) => {
      if (o.isMesh && o.material === mat) {
        o.layers.set(UL);
        ip.push(o);
      }
    });
    g.userData.ip = ip;
    g.updateMatrixWorld = uiUMW;
  }
  u.m = g;
  u.mt = u.t;
  u.mty = u.type;
  u.mal = u.t === 0 ? alv() : 0;
  u.mrk = rkOf(u);
  u.mhs = u.hs | 0;
  u.dy = gh(u.x / TS, u.y / TS);
  u.ap = Math.random() * 6;
  u.fa = u.face || 0;
  u.lph = 0;
  scene.add(g);
  unitG.set(u, g);
  return g;
}

export const angd = (a, b) => {
  let d = b - a;
  while (d > Math.PI) d -= 2 * Math.PI;
  while (d < -Math.PI) d += 2 * Math.PI;
  return d;
};

const ATKT = 0.35;

export const sat = (t) => Math.max(0, Math.min(1, t));
export const easeO = (t) => 1 - (1 - t) * (1 - t);
const CHOPC = { t: "#9d7a50", w: "#8b5a2b", s: "#cfd6e2", g: "#ffd23c", f: "#8a6a3a", p: "#6a5a3a" };

/* the barracks of the kingdoms this frame, for the drills */
const BBY = { f: -1, B: [] };
function byBarracks(u, frame) {
  if (BBY.f !== frame) {
    BBY.f = frame;
    BBY.B.length = 0;
    /* no drill while the dead are about */
    if (sessionState.units.some((z) => z.t === 1 && z.hp > 0)) return false;
    for (const s of sessionState.structs)
      if (s.type === "barracks" && s.t === 0 && s.prog >= 1 && s.hp > 0) BBY.B.push(s);
  }
  for (const s of BBY.B) if (Math.abs(s.x - u.x) < TS * 14 && Math.abs(s.y - u.y) < TS * 14) return true;
  return false;
}
/* the Kings walking this frame, for the salute */
const KBY = { f: -1, K: [] };
function kingBy(u, frame) {
  if (KBY.f !== frame) {
    KBY.f = frame;
    KBY.K.length = 0;
    for (const k of sessionState.units) if (k.type === "king" && k.t === 0 && k.hp > 0 && k.walk > 0) KBY.K.push(k);
  }
  for (const k of KBY.K)
    if ((k.pl | 0) === (u.pl | 0) && Math.abs(k.x - u.x) < TS * 3 && Math.abs(k.y - u.y) < TS * 3) return true;
  return false;
}
export function animUnit(u, dt, anyDmg, frame) {
  let g = u.m;
  if (
    g &&
    !u.ttl &&
    (u.mt !== u.t ||
      u.mty !== u.type ||
      (u.t === 0 && u.mal !== alv()) ||
      u.mrk !== rkOf(u) ||
      (u.mhs | 0) !== (u.hs | 0))
  ) {
    scene.remove(g);
    if (g.userData.mat) g.userData.mat.dispose();
    unitG.delete(u);
    g = null;
  }
  if (!g) g = mkUnit(u);
  const d = g.userData,
    ty = u.type,
    z = u.t === 1,
    wl = u.walk > 0,
    T = sessionState.clockT + u.ph0;
  d.frame = frame;
  if (u.atk > 0) u.atk -= dt;
  if (u.hurt > 0) u.hurt -= dt;
  const fast = ty === "runner",
    heavy = ty === "brute" || ty === "bomber",
    armored = ty === "knight" || ty === "captain" || ty === "king" || ty === "guard";
  if (u.rg && u.cap && wl && u.cap.walk > 0 && u.cap.m) u.ap = u.cap.ap;
  u.ap +=
    dt *
    (wl ? (z ? (fast ? 14 : heavy ? 4.6 : 6.4) : armored ? 7.6 : 9.5) : 0) *
    (u.ttl ? 1 : 1.25) *
    (0.94 + (u.uid % 7) * 0.02);
  u.dy += ((u.gar || u.onF ? u.gz : gh(u.x / TS, u.y / TS)) - u.dy) * Math.min(1, dt * (u.gar ? 6 : 12));
  u.fa += angd(u.fa, u.face || 0) * Math.min(1, dt * 12);
  const k = Math.min(1, dt * 16),
    sw = wl ? Math.sin(u.ap) * (z ? (fast ? 0.95 : 0.55) : armored ? 0.65 : 0.85) : 0,
    ab = wl ? Math.abs(Math.sin(u.ap)) : 0;
  /* attack / work phases */
  const atk = u.atk > 0 ? 1 - u.atk / ATKT : -1,
    work =
      ty === "peasant" &&
      (!u.t || u.t === 2) &&
      !wl &&
      !u.carry &&
      (u.job === "r" ? anyDmg && !u.o : u.work > 0 && !u.o);
  let ar, al, lean, headX, headZ;
  let twist = 0,
    lunge = 0,
    headY = 0,
    sway = 0,
    wr = 0;
  if (wl) {
    ar = sw * 0.85;
    al = -sw * 0.85;
    sway = Math.sin(u.ap) * (z ? 0.1 : 0.045);
    lean = z ? 0.2 : fast ? 0.26 : heavy ? 0.12 : 0.06;
    twist = Math.sin(u.ap) * 0.1;
    headX = z ? 0.3 : 0.02;
    headZ = z ? Math.sin(u.ap * 0.5) * 0.2 + 0.18 : 0;
  } else {
    ar = Math.sin(T * 1.3) * 0.05;
    al = -Math.sin(T * 1.3) * 0.05;
    lean = z ? 0.18 : 0;
    headY = Math.sin(T * 0.6) * 0.3 * (atk < 0 ? 1 : 0);
    headX = z ? 0.34 + Math.sin(T * 1.7) * 0.05 : Math.sin(T * 0.9) * 0.03;
    headZ = z ? 0.22 : 0;
  }
  if (z) {
    ar = -1.45 + (wl ? Math.sin(u.ap * 0.9) * 0.18 : Math.sin(T * 1.8) * 0.1);
    al = -1.35 - (wl ? Math.sin(u.ap * 0.9 + 1) * 0.18 : Math.sin(T * 1.6) * 0.1);
    const zr = (u.uid * 2654435761) >>> 0;
    ar += ((zr & 15) / 15 - 0.5) * 0.36;
    al += (((zr >> 4) & 15) / 15 - 0.5) * 0.36;
    if ((zr >> 8) % 9 === 0) al = -0.28 + Math.sin(T * 1.6) * 0.06;
    else if ((zr >> 12) % 11 === 0) ar = -0.24 + Math.sin(T * 1.4) * 0.06;
    headZ += (((zr >> 16) & 15) / 15 - 0.5) * 0.34;
  }
  if (ty === "brute") {
    if (wl) {
      const s2 = Math.sin(u.ap);
      ar = -0.42 - s2 * 0.62;
      al = -0.42 + s2 * 0.62;
      lean = 0.58 + Math.abs(Math.cos(u.ap)) * 0.06;
      sway = s2 * 0.07;
      headX = -0.42;
      headZ = 0;
    } else {
      ar = -0.3 + Math.sin(T * 1.6) * 0.05;
      al = -0.3 - Math.sin(T * 1.5) * 0.05;
      lean = 0.5;
      headX = -0.36 + Math.sin(T * 1.7) * 0.04;
      headZ = 0;
    }
  }
  if (ty === "archer") {
    al = -1.28;
    ar = wl ? -sw * 0.6 - 0.2 : -0.45;
    lean = 0;
  }
  if (armored || ty === "bannerman") {
    al = d.shd
      ? -0.3 + (wl ? -sw * 0.14 : Math.sin(T * 1.3) * 0.02)
      : wl
        ? -sw * (armored ? 0.25 : 0.7)
        : -Math.sin(T * 1.3) * 0.03;
  }
  if (armored && u.atk <= 0) ar = -0.75 + (wl ? Math.sin(u.ap * 0.9) * 0.07 : Math.sin(T * 1.3) * 0.04);
  if (atk >= 0) {
    const p = atk;
    if (ty === "archer") {
      const dr = p < 0.55 ? easeO(p / 0.55) : 1 - ((p - 0.55) / 0.45) * 0.6;
      ar = -1.35 - 0.1 * dr;
      al = -1.46;
      twist = 0.5 * dr;
      lean = -0.05 * dr;
      if (p > 0.55 && p < 0.7) lean = -0.12;
      headY = -0.35 * dr;
    } else if (z) {
      const t = p < 0.25 ? easeO(p / 0.25) : p < 0.55 ? 1 - ((p - 0.25) / 0.3) * 1.6 : -0.6 * (1 - (p - 0.55) / 0.45);
      ar = -1.45 - 0.55 * Math.max(0, t) + Math.max(0, -t) * 1.3;
      al = ar + 0.1;
      lean = 0.18 + 0.25 * (p > 0.25 && p < 0.6 ? 1 : 0);
      lunge = p > 0.25 && p < 0.6 ? 0.1 : 0;
      headX = 0.5;
    } else {
      const wu = p < 0.25,
        st = p >= 0.25 && p < 0.5,
        t = wu ? easeO(p / 0.25) : st ? (p - 0.25) / 0.25 : 1 - (p - 0.5) / 0.5;
      ar = wu ? -0.2 - 2.3 * t : st ? -2.5 + 3.0 * t : 0.5 * (1 - (p - 0.5) / 0.5) * 1;
      al = wu ? -0.5 * t : st ? -0.5 + 0.7 * t : 0;
      wr = wu ? 0.55 * t : st ? 0.55 - 1.05 * t : -0.5 * (1 - (p - 0.5) / 0.5);
      twist = wu ? 0.35 * t : st ? 0.35 - 0.8 * t : -0.45 * (1 - (p - 0.5) / 0.5);
      lean = wu ? -0.12 * t : st ? -0.12 + 0.5 * t : 0.38 * (1 - (p - 0.5) / 0.5);
      lunge = st ? 0.14 * t : p >= 0.5 ? 0.14 * (1 - (p - 0.5) / 0.5) : 0;
      headX = st ? 0.2 : 0;
    }
  }
  if (ty === "cannon") {
    ar = -1.15 + (wl ? Math.sin(u.ap) * 0.05 : 0);
    al = ar;
    lean = wl ? 0.28 : 0.1;
    twist = 0;
    lunge = 0;
    headX = 0;
  }
  if (ty === "guard" || ty === "spearman") {
    if (wl) d.wasW = 1;
    else if (d.wasW) {
      d.wasW = 0;
      d.pst = sessionState.clockT;
    }
    if (atk < 0) {
      if (wl) {
        ar = -0.3 + Math.sin(u.ap * 0.9) * 0.05;
        u.gwr = ty === "guard" ? -1.12 : -1.58;
      } else {
        ar = -0.14 + Math.sin(T * 1.2) * 0.01;
        u.gwr = -1.43;
        headX = -0.03;
        headY = 0;
        lean = -0.02;
        const pk = sessionState.clockT - (d.pst || -9);
        if (pk < 0.55) {
          const e = Math.sin(Math.min(1, pk / 0.55) * Math.PI);
          ar -= 0.26 * e;
          u.gwr -= 0.06 * e;
        }
      }
    } else {
      const p = atk,
        wu = p < 0.3,
        th = p >= 0.3 && p < 0.55,
        t = wu ? easeO(p / 0.3) : th ? (p - 0.3) / 0.25 : 1 - (p - 0.55) / 0.45;
      if (wu) {
        ar = -0.36 - 0.24 * t;
        u.gwr = -1.28 + 1.53 * t;
        lunge = 0;
        lean = 0;
      } else if (th) {
        ar = -0.6 - 0.95 * t;
        u.gwr = 0.25 + 1.25 * t;
        lunge = 0.16 * t;
        lean = 0.14 * t;
      } else {
        ar = -0.36 - 1.19 * t;
        u.gwr = -1.28 + 2.78 * t;
        lunge = 0.16 * t;
        lean = 0.14 * t;
      }
      twist = 0;
    }
  }
  let arz = 0,
    alz = 0,
    wy = 0;
  if (ty === "king") {
    if (atk >= 0) d.kcb = sessionState.clockT;
    const rest = !wl && atk < 0 && sessionState.clockT - (d.kcb || -99) > 2.2;
    if (rest) {
      const b = Math.sin(T * 1.1) * 0.015;
      /* the hands meet on the pommel, side by side: at 0.52 both arms reached the middle and went through each other (#101) */
      ar = -0.6 + b;
      al = -0.48 + b;
      arz = -0.4;
      alz = 0.3;
      wy = 0.451;
      u.kwr = 2.133 - b;
      lean = -0.03;
      headX = -0.06 + Math.sin(T * 0.5) * 0.02;
      headY = Math.sin(T * 0.37) * 0.16;
    } else if (atk < 0) {
      ar = -0.8 + (wl ? Math.sin(u.ap * 0.9) * 0.05 : Math.sin(T * 1.3) * 0.03);
      u.kwr = -1.4;
      al = wl ? -sw * 0.3 : -0.1;
    } else u.kwr = null;
  }
  let sr = 0;
  if (d.shd && atk >= 0 && !z) {
    sr = atk < 0.25 ? easeO(atk / 0.25) : atk < 0.6 ? 1 : 1 - (atk - 0.6) / 0.4;
    al = -0.3 - 0.55 * sr;
  }
  /* peasant work cycle */
  let tool = null;
  if (ty === "peasant" && (!u.t || u.t === 2)) {
    const jb = u.job;
    tool =
      jb === "w"
        ? "axe"
        : jb === "s" || jb === "g" || jb === "t"
          ? "pick"
          : jb === "r"
            ? "hammer"
            : jb === "f" || jb === "p"
              ? "hoe"
              : null;
    if (u.carry) tool = null;
    if (work) {
      const ph = (T * (jb === "r" ? 1.7 : 1.15)) % 1,
        pr = u.lph;
      const wu = ph < 0.55,
        st = ph >= 0.55 && ph < 0.72,
        t = wu ? easeO(ph / 0.55) : st ? (ph - 0.55) / 0.17 : 1 - (ph - 0.72) / 0.28;
      if (jb === "r") {
        const hs = Math.sin(ph * Math.PI * 2) ** 2;
        ar = -0.9 - 0.8 * hs;
        wr = 0.5 * hs - 0.2;
        lean = 0.12;
        al = -0.5;
      } else {
        wr = wu ? 0.6 * t : st ? 0.6 - 1.1 * t : -0.5 * (1 - (ph - 0.72) / 0.28);
        ar = wu ? -0.4 - 2.0 * t : st ? -2.4 + 3.0 * t : 0.6 * (1 - (ph - 0.72) / 0.28);
        al = ar * 0.6;
        lean = wu ? -0.1 * t : st ? -0.1 + 0.4 * t : 0.3 * (1 - (ph - 0.72) / 0.28);
        twist = wu ? 0.2 * t : st ? 0.2 - 0.4 * t : -0.2 * (1 - (ph - 0.72) / 0.28);
      }
      headX = 0.15;
      if (pr < 0.62 && ph >= 0.62) {
        const tx2 = Math.sin(u.fa) * 18,
          ty2 = Math.cos(u.fa) * 18;
        puff(u.x + tx2, u.y + ty2, jb === "r" ? "#d9c9a0" : CHOPC[jb] || "#ccc", 3, 34);
        snd(
          jb === "w" ? "chop" : jb === "r" ? "build" : jb === "t" || jb === "f" || jb === "p" ? "dirt" : "mine",
          u.x,
          u.y,
        );
      }
      u.lph = ph;
    } else u.lph = 0;
  }
  /* hurt flash */
  const hp_ = u.hurt > 0 ? Math.min(1, u.hurt / 0.2) : 0,
    hf = hp_ * 0.75,
    hrm = rmotion();
  if (hp_ > 0.7 && !hrm) d.mat.emissive.setRGB(0.8, 0.7, 0.7);
  else d.mat.emissive.setRGB(hf, hf * 0.25, hf * 0.25);
  /* impact: short recoil opposite to facing + squash (visual only, in the group matrix, never u.x/u.y) */
  let rc_ = 0;
  if (hp_ > 0 && !hrm && !u.ttl) {
    rc_ = Math.sin((1 - hp_) * Math.PI * 0.9 + 0.2) * (heavy || u.bn != null ? 0.4 : 1);
  }
  const sq_ = rc_ > 0 ? rc_ : 0;
  if (sq_ > 0 || d.sqz) {
    const s0 = d.sc || g.scale.y,
      q = sq_ * 0.07;
    g.scale.set(-s0 * (1 + q * 0.6), s0 * (1 - q), s0 * (1 + q * 0.6));
    d.sqz = sq_ > 0;
  }
  /* after a beaten wave the men at rest raise their arm and hop (suggestion 108); they salute their King as he walks by (109) */
  let hop = 0;
  if (u.t === 0 && !wl && atk < 0 && !u.gar && ty !== "cannon" && ty !== "king" && ty !== "peasant" && !rmotion()) {
    if (hudDisplayState.cheerT > 0) {
      ar = -2.9 + Math.sin(T * 9) * 0.15;
      hop = Math.max(0, Math.sin(T * 7)) * 0.22;
    } else if (kingBy(u, frame)) ar = -2.45;
    /* in peace the men at rest by their barracks train: sword drills (suggestion 147) */ else if (byBarracks(u, frame))
      ar = -1.3 + Math.sin(T * 5 + (u.uid | 0)) * 1.1;
  }
  /* apply pose */
  g.position.set(
    u.x / TS + Math.sin(u.fa) * (lunge - rc_ * 0.05),
    u.dy + hop,
    u.y / TS + Math.cos(u.fa) * (lunge - rc_ * 0.05),
  );
  g.rotation.y = u.fa;
  d.lL.rotation.x += (sw - d.lL.rotation.x) * k;
  d.lR.rotation.x += (-sw - d.lR.rotation.x) * k;
  const br = Math.sin(T * 2.1) * 0.006;
  d.body.position.y = d.mdl.hip + (wl ? ab * 0.03 * (heavy ? 1.8 : 1) : br);
  d.body.rotation.x += (lean - d.body.rotation.x) * k;
  d.body.rotation.y += (twist - d.body.rotation.y) * k;
  d.body.rotation.z += (sway - d.body.rotation.z) * k;
  d.head.rotation.x += (headX - d.head.rotation.x) * k;
  d.head.rotation.y += (headY - d.head.rotation.y) * Math.min(1, dt * 6);
  d.head.rotation.z += (headZ - d.head.rotation.z) * k;
  const ka = Math.min(1, dt * (ty === "king" && atk < 0 ? 7 : 22));
  d.arm.rotation.x += (ar - d.arm.rotation.x) * ka;
  if (d.armL) d.armL.rotation.x += (al - d.armL.rotation.x) * ka;
  if (d.shd) {
    u.sr = (u.sr || 0) + (sr - (u.sr || 0)) * Math.min(1, dt * 14);
    d.armL.rotation.z += (0.2 * u.sr - d.armL.rotation.z) * ka;
    shdPose(d, u.sr);
  }
  if (ty === "king") {
    /* at rest the King leans on his sword: a sword of its own, planted upright before him, the point in the ground and the hilt under his
       hands (the King, v105: "épée mal positionné": the sword in his hand slanted across his legs). The sword of the hand comes back with
       the first step or blow */
    const rest = atk < 0 && !wl && sessionState.clockT - (d.kcb || -99) > 2.2;
    if (d.weap) {
      if (!d.rsw && rest) {
        d.rsw = new THREE.Mesh(d.weap.geometry, d.weap.material);
        d.rsw.rotation.set(Math.PI / 2, Math.PI / 2, 0, "YXZ");
        d.rsw.castShadow = SHADOWS;
        /* the size of the sword in the hand (the arm and the body are scaled), and its point on the ground */
        const a = new THREE.Vector3(),
          b = new THREE.Vector3();
        g.updateMatrixWorld(true);
        d.weap.getWorldScale(a);
        g.getWorldScale(b);
        /* a little shorter than in the hand, so the pommel comes to his hands and not to his chin */
        const k = (a.x / b.x) * RSW_K;
        d.rsw.scale.setScalar(k);
        if (!d.weap.geometry.boundingBox) d.weap.geometry.computeBoundingBox();
        d.rsw.userData.y = d.weap.geometry.boundingBox.max.z * k - RSW_SINK;
        g.add(d.rsw);
      }
      if (d.rsw) {
        d.rsw.position.set(0, d.rsw.userData.y, RSW_Z);
        d.rsw.visible = rest;
      }
      d.weap.visible = !rest;
    }
    const kz = Math.min(1, dt * 7);
    d.arm.rotation.z += (arz - d.arm.rotation.z) * kz;
    if (d.armL) d.armL.rotation.z += (alz - d.armL.rotation.z) * kz;
    if (d.weap) d.weap.rotation.y += (wy - d.weap.rotation.y) * kz;
  } else if (d.arm.rotation.z !== 0) d.arm.rotation.z *= 0.8;
  d.ring.visible = !!u.sel;
  for (const kk in d.tools) d.tools[kk].visible = tool === kk;
  if (ty === "archer" && atk >= 0) wr = 0;
  else if (ty === "guard" || ty === "spearman") wr = u.gwr;
  else if (ty === "king" && u.kwr != null) wr = u.kwr;
  else if (armored && atk < 0) wr = 0.18 + (wl ? Math.sin(u.ap * 0.9) * 0.06 : 0);
  d.wr += (wr - d.wr) * Math.min(1, dt * (ty === "king" && atk < 0 ? 7 : 20));
  if (tool && d.tools[tool]) d.tools[tool].rotation.x = d.wr;
  if (d.weap && ty !== "archer") d.weap.rotation.x = d.wr;
  if (u.carry && u.cj) {
    d.carry.visible = true;
    if (d.carry.geometry !== CARRYG[u.cj]) d.carry.geometry = CARRYG[u.cj];
  } else d.carry.visible = false;
  const X = d.ex;
  if (X.cape)
    X.cape.rotation.x =
      0.1 + (wl ? 0.22 + 0.22 * Math.abs(Math.sin(u.ap)) : 0) + Math.sin(T * 1.5) * 0.04 + (atk >= 0 ? 0.35 : 0);
  if (X.cape2)
    X.cape2.rotation.x =
      -0.07 +
      (wl ? 0.12 + 0.16 * Math.abs(Math.sin(u.ap + 0.7)) : 0) +
      Math.sin(T * 1.5 - 0.9) * 0.05 +
      (atk >= 0 ? 0.2 : 0);
  if (X.plume) {
    X.plume.rotation.x = -0.15 - (wl ? 0.4 : 0) + Math.sin(T * 3) * 0.07;
    X.plume.rotation.z = Math.sin(T * 2.2) * 0.08 + (wl ? Math.sin(u.ap) * 0.12 : 0);
  }
  if (X.pen) {
    X.pen.rotation.y = Math.sin(T * 4.2) * 0.3 - 0.1;
    X.pen.rotation.z = Math.sin(T * 3) * 0.06;
    if (X.tip) X.tip.rotation.y = Math.sin(T * 4.2 - 1.3) * 0.55;
  }
  if (X.ban) {
    X.ban.rotation.x = 0.05 + Math.sin(T * 2.4) * 0.05 + (wl ? 0.12 : 0);
    X.ban.rotation.z = Math.sin(T * 1.8) * 0.05;
    if (X.ban2) {
      X.ban2.rotation.x = 0.07 + Math.sin(T * 2.4 - 1.1) * 0.07 + (wl ? 0.07 : 0);
      X.ban2.rotation.y = Math.sin(T * 1.7 - 0.6) * 0.06;
    }
    if (X.ban3) {
      X.ban3.rotation.x = 0.1 + Math.sin(T * 2.4 - 2.2) * 0.1 + (wl ? 0.09 : 0);
      X.ban3.rotation.y = Math.sin(T * 1.7 - 1.3) * 0.1;
    }
  }
  if (d.aura) d.aura.material.opacity = 0.32 + 0.1 * Math.sin(sessionState.clockT * 3);
  if (ty === "cannon") {
    const rc = atk >= 0 ? Math.max(0, 1 - atk * 2.2) : 0;
    d.cn.position.z = d.cnz - (rc * 0.14) / (d.sc || 1);
    d.cn.rotation.x = -rc * 0.06;
    const e2 = d.c2.userData;
    e2.lL.rotation.x = d.lR.rotation.x;
    e2.lR.rotation.x = d.lL.rotation.x;
    const rl = !wl && atk < 0 && u.cd > 0.6,
      a2 = wl ? -1.0 : atk >= 0 ? -1.6 + atk : rl ? -1.3 + Math.sin(T * 6.5) * 0.42 : -0.35 + Math.sin(T * 1.4) * 0.05;
    e2.arm.rotation.x += (a2 - e2.arm.rotation.x) * ka;
    if (e2.armL) e2.armL.rotation.x += ((wl ? -1.0 : -0.2) - e2.armL.rotation.x) * ka;
    e2.body.rotation.x = wl ? 0.2 : atk >= 0 ? -0.08 : rl ? 0.18 + Math.sin(T * 6.5) * 0.06 : 0;
    if (rl && u.cd > T_C(u) * 0.75 && Math.random() < 0.08)
      puff(u.x + Math.sin(u.fa) * 16, u.y + Math.cos(u.fa) * 16, "#bbb4aa", 1, 10, {
        soft: 1,
        T: 1.2,
        s: 0.25,
        z: 0.45,
        vz: 0.4,
        g: -0.1,
      });
    e2.head.rotation.y = Math.sin(T * 0.5) * 0.3;
  }
  /* the dog trots on two diagonals, its head nodding twice a stride; at rest it pants, looks about and wags its tail;
     it bites with the head: drawn back with the jaw open, then thrust down and snapped shut, the body lunging behind it */
  if (d.dog) {
    const gp = u.ap * 1.6,
      gait = wl ? Math.sin(gp) * 0.75 : 0,
      calm = rmotion(),
      seed = (u.uid | 0) * 1.7;
    d.dog.forEach((l, i) => (l.rotation.x = i === 0 || i === 3 ? gait : -gait));
    let hx = 0,
      hy = 0,
      hz = 0,
      jw = 0,
      lz = 0,
      lx = 0,
      tw = 0,
      tx = 0,
      by = 0;
    if (atk >= 0) {
      /* 0 to .3 wind-up, .3 to .45 strike, then recover */
      const a = Math.min(1, atk * 1.6);
      if (a < 0.3) {
        const e = a / 0.3;
        hx = -0.35 * e;
        jw = 0.7 * e;
        lz = -0.03 * e;
      } else if (a < 0.45) {
        const e = (a - 0.3) / 0.15;
        hx = -0.35 + 0.8 * e;
        hz = 0.07 * e;
        jw = 0.7 * (1 - e);
        lz = -0.03 + 0.17 * e;
        lx = 0.12 * e;
      } else {
        const e = 1 - (a - 0.45) / 0.55;
        hx = 0.45 * e;
        hz = 0.07 * e;
        jw = e > 0.6 ? 0 : 0.12 * Math.sin(e * 20);
        lz = 0.14 * e;
        lx = 0.12 * e;
      }
      tx = 0.25;
      tw = calm ? 0 : Math.sin(T * 22) * 0.15;
    } else if (wl) {
      hx = Math.sin(gp * 2) * 0.1 + 0.05;
      by = Math.abs(Math.sin(gp)) * 0.025;
      tw = Math.sin(gp) * 0.25;
      tx = -0.1;
      jw = 0.12;
    } else if (!calm) {
      hy = Math.sin(T * 0.6 + seed) * 0.35 + Math.sin(T * 1.7 + seed) * 0.1;
      hx = Math.sin(T * 0.9 + seed) * 0.06;
      jw = 0.2 + Math.sin(T * 9) * 0.08;
      tw = Math.sin(T * 13 + seed) * 0.55;
      by = Math.sin(T * 9) * 0.004;
    }
    d.dogB.position.z = lz;
    d.dogB.position.y = by;
    d.dogB.rotation.x = lx;
    d.dogH.rotation.set(hx, hy, 0);
    d.dogH.position.z = DOG.head[2] * 0.05 + hz;
    d.dogJ.rotation.x = jw;
    d.dogT.rotation.set(tx, tw, 0);
  }
  /* in the saddle: the rider sits ten voxels up, his legs astride and forward; the horse walks on two diagonals */
  if (d.horse) {
    const gait = wl ? Math.sin(u.ap * 1.3) * 0.55 : 0;
    seat(d);
    d.horse.forEach((l, i) => (l.rotation.x = i === 0 || i === 3 ? gait : -gait));
  }
}

/* ---- Minecraft death: tip over sideways, turn red, then poof ---- */
export const CORPSES = [];

export let mcCorpse = function mcCorpse(u) {
  const g = u.m;
  if (!g) return false;
  unitG.delete(u);
  u.m = null;
  if (!g.visible) {
    g.visible = true;
    g.position.set(u.x / TS, gh(u.x / TS, u.y / TS), u.y / TS);
  }
  g.rotation.order = "YXZ";
  const d = g.userData;
  if (d.ring) d.ring.visible = false;
  if (d.aura) d.aura.visible = false;
  CORPSES.push({ g, t: 0, dir: Math.random() < 0.5 ? 1 : -1, x: u.x, y: u.y, z: u.t === 1, big: u.type === "brute" });
  while (CORPSES.length > 48) {
    const o = CORPSES.shift();
    scene.remove(o.g);
    if (o.g.userData.mat) o.g.userData.mat.dispose();
  }
  return true;
};

export function animCorpses(dt) {
  for (let i = CORPSES.length - 1; i >= 0; i--) {
    const c = CORPSES[i];
    c.t += dt;
    const p = Math.min(1, c.t / 0.5),
      e = p * p * (3 - 2 * p);
    c.g.rotation.z = c.dir * 1.5708 * e;
    const m = c.g.userData.mat;
    if (m && m.emissive) m.emissive.setRGB(0.6, 0, 0);
    if (c.t > 1.0) {
      const n = c.big ? 16 : 9;
      puff(c.x, c.y, "#efefef", n, c.big ? 44 : 30, { T: 0.85, z: 0.35, vz: 1.5, g: -0.7, s: c.big ? 0.2 : 0.13 });
      puff(c.x, c.y, "#bdbdbd", n >> 1, 24, { T: 0.7, z: 0.25, vz: 1.0, g: -0.5, s: 0.1 });
      if (c.z) {
        puff(c.x, c.y, "#b8f040", 2, 22, { T: 1.4, z: 0.3, vz: 2.4, g: 3.4, s: 0.08 });
        puff(c.x, c.y, "#f0ff60", 1, 18, { T: 1.4, z: 0.3, vz: 2.6, g: 3.4, s: 0.07 });
      }
      scene.remove(c.g);
      if (m) m.dispose();
      CORPSES.splice(i, 1);
    }
  }
}
/* ---- death animation (legacy, unused) ---- */

export function setMcCorpseHandler(handler) {
  mcCorpse = handler;
}
