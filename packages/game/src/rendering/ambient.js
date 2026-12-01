/* ---- life on the buildings (suggestions 138, 139, 140, 149): turning sails and water wheels, smoke and sparks at the forge, a boat
   on the water by the port. Visual only, behind the looks of BUILD_LOOK (models/builds/homes.js), driven by ui/notices.js each frame;
   nothing here touches the simulation ---- */
import { BUILD_LOOK } from "./models/builds/homes.js";
import { TS, TW } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { puff } from "./effects.js";
import { matV } from "./materials.js";
import { scene } from "./scene.js";
import { THREE } from "./three.js";
import { VB } from "./voxel-build.js";
import { voxelGeo } from "./voxel-model.js";
import { HT, WLV } from "../world/terrain-state.js";
import { FALC } from "./fog.js";
import { LPL } from "../gameplay/players.js";
import { snd } from "../audio/sound.js";
import { REALR } from "../core/random.js";
import { thd, withTheme } from "../ui/kingdom-theme.js";
import { ownerTheme } from "./owner-theme.js";
import { TRADER, traderModel } from "./models/trader.js";

const GEO = {};
/* the sails of the granary windmill: four arms of five blocks round a hub, turning about z */
function sailGeo() {
  if (GEO.sail) return GEO.sail;
  const vb = new VB(11, 11, 1);
  vb.set(5, 5, 0, "spruce_log[axis=z]");
  for (let i = 1; i <= 5; i++)
    vb.set(5, 5 + i, 0, "sail[facing=south]")
      .set(5, 5 - i, 0, "sail[facing=south]")
      .set(5 + i, 5, 0, "sail_h[facing=south]")
      .set(5 - i, 5, 0, "sail_h[facing=south]");
  const g = voxelGeo(vb.model(), { k: 1 });
  g.translate(-5.5, -5.5, -0.5);
  return (GEO.sail = g);
}
/* the water wheel of the mill: a ring of paddles turning about x */
function wheelGeo() {
  if (GEO.wheel) return GEO.wheel;
  const vb = new VB(1, 4, 4);
  for (const [y, z] of [
    [0, 1],
    [0, 2],
    [1, 0],
    [1, 3],
    [2, 0],
    [2, 3],
    [3, 1],
    [3, 2],
    [1, 1],
    [2, 2],
  ])
    vb.set(0, y, z, "wheel");
  const g = voxelGeo(vb.model(), { k: 1 });
  g.translate(-0.5, -2, -2);
  return (GEO.wheel = g);
}
/* a small boat: a hull of planks, a mast and a white sail */
function boatGeo() {
  if (GEO.boat) return GEO.boat;
  const vb = new VB(3, 4, 5);
  vb.box(0, 0, 1, 2, 0, 3, "spruce_planks").set(1, 0, 0, "spruce_planks").set(1, 0, 4, "spruce_planks");
  vb.box(0, 1, 1, 0, 1, 3, "spruce_planks").box(2, 1, 1, 2, 1, 3, "spruce_planks");
  vb.box(1, 1, 2, 1, 3, 2, "spruce_fence").box(1, 2, 1, 1, 3, 1, "white");
  const g = voxelGeo(vb.model(), { k: 0.5 });
  g.translate(-0.75, 0, -1.25);
  return (GEO.boat = g);
}
/* a part that turns, hung on the building's group (it rotates with the building) */
function spinner(s, key, geo, x, y, z) {
  const g = s.o3;
  if (!g || !g.children.length) return null;
  let m = g.userData[key];
  if (!m || m.parent !== g) {
    m = new THREE.Mesh(geo, matV);
    m.position.set(x, y, z);
    g.add(m);
    g.userData[key] = m;
  }
  return m;
}
/* the King's falcon (suggestion 241): a bird circling far round the local King, wide and slow; the fog lifts under it (rendering/fog.js) */
function falconGeo() {
  if (GEO.falcon) return GEO.falcon;
  const vb = new VB(5, 1, 3);
  vb.set(2, 0, 0, "dark_oak_planks").set(2, 0, 1, "spruce_planks").set(2, 0, 2, "dark_oak_planks");
  vb.set(0, 0, 1, "spruce_planks")
    .set(1, 0, 1, "dark_oak_planks")
    .set(3, 0, 1, "dark_oak_planks")
    .set(4, 0, 1, "spruce_planks");
  const g = voxelGeo(vb.model(), { k: 0.22 });
  g.translate(-0.55, 0, -0.33);
  return (GEO.falcon = g);
}
let FALM = null,
  falT = 0;
function falcon(t) {
  const k = sessionState.units.find(
    (u) => u.type === "king" && u.t === 0 && u.hp > 0 && !u.kdead && (u.pl | 0) === LPL(),
  );
  if (!k || BUILD_LOOK.falcon !== 1) {
    FALC.on = false;
    if (FALM) FALM.visible = false;
    return;
  }
  if (!FALM) {
    FALM = new THREE.Mesh(falconGeo(), matV);
    scene.add(FALM);
  }
  const a = t * 0.3,
    r = 12 + Math.sin(t * 0.13) * 4,
    x = k.x / TS + Math.cos(a) * r,
    z = k.y / TS + Math.sin(a) * r;
  FALM.visible = true;
  FALM.position.set(x, (k.dy || 0) + 9 + Math.sin(t * 1.7) * 0.4, z);
  FALM.rotation.y = -a;
  FALM.rotation.z = Math.sin(t * 6) * 0.15;
  FALC.on = true;
  FALC.x = x * TS;
  FALC.y = z * TS;
  /* a cry now and then, 25 to 60 s apart (visual clock and REALR: sound only) */
  if (!falT || t < falT - 60) falT = t + 10 + REALR() * 20;
  else if (t >= falT) {
    falT = t + 25 + REALR() * 35;
    snd("falcon", FALC.x, FALC.y);
  }
}
/* traders on the market square (suggestion 145): little Minecraft people (models/trader.js) in the cloth of the market's kingdom, walking to
   and fro between the stalls. One geometry per look and kingdom colour */
const TRK = 0.072;
function traderGeo(i) {
  const k = "tr" + i + thd();
  if (GEO[k]) return GEO[k];
  const g = voxelGeo(traderModel(i), { k: TRK });
  g.translate(-4 * TRK, 0, -3 * TRK);
  return (GEO[k] = g);
}
const TRADERS = new Map();
function traders(s, t) {
  let L = TRADERS.get(s);
  if (!L) {
    L = TRADER.map(() => {
      const m = new THREE.Mesh(undefined, matV);
      scene.add(m);
      return m;
    });
    TRADERS.set(s, L);
  }
  const cx = s.tx + s.sz / 2,
    cz = s.ty + s.sz / 2;
  withTheme(ownerTheme(s), () =>
    L.forEach((m, i) => {
      const geo = traderGeo(i);
      if (m.geometry !== geo) m.geometry = geo;
    }),
  );
  L.forEach((m, i) => {
    const ph = t * 0.35 + i * 2.1,
      x = cx + Math.sin(ph) * 5,
      z = cz + 8.6 + (i - 1) * 0.7;
    m.position.set(x, (s.bh || 0) + Math.abs(Math.sin(t * 6 + i)) * 0.05, z);
    m.rotation.y = Math.cos(ph) > 0 ? Math.PI / 2 : -Math.PI / 2;
    m.visible = true;
  });
}
const BOATS = new Map();
let fxT = 0;
export function ambient(dt) {
  if (!sessionState.started || sessionState.paused) return;
  const t = sessionState.clockT || 0,
    puffs = (fxT -= dt) <= 0;
  if (puffs) fxT = 0.2;
  falcon(t);
  for (const s of sessionState.structs) {
    if (!s.o3 || s.prog < 1 || s.hp <= 0) continue;
    if (BUILD_LOOK.millfx === 1 && s.type === "granary") {
      const m = spinner(s, "sails", sailGeo(), 5.5 - 8, 11.5, 11.5 - 8);
      if (m) m.rotation.z = t * 0.9;
    } else if (BUILD_LOOK.millfx === 1 && s.type === "mill") {
      const m = spinner(s, "wheel", wheelGeo(), 9.5 - 6, 2.5, 5 - 6);
      if (m) m.rotation.x = -t * 1.4;
    } else if (BUILD_LOOK.forgefx === 1 && s.type === "forge" && puffs) {
      puff(s.x, s.y, "#5a5450", 2, 40, { soft: 1, T: 3, s: 1.1, z: 3, vz: 1.4, g: -0.15 });
      puff(s.x + TS * 2, s.y + TS * 4, "#ffb040", 5, 50, { T: 0.6, z: 1, vz: 2.6, g: 5, s: 0.16 });
    } else if (BUILD_LOOK.boats === 1 && s.type === "market") {
      traders(s, t);
    } else if (BUILD_LOOK.boats === 1 && s.type === "port" && !BOATS.has(s)) {
      /* the boat sails round the nearest open water within 12 tiles */
      let best = null;
      for (let dy = -12; dy <= 12; dy++)
        for (let dx = -12; dx <= 12; dx++) {
          const x = Math.floor(s.x / TS) + dx,
            y = Math.floor(s.y / TS) + dy;
          if (x < 0 || y < 0 || x >= TW || y >= TW || !(HT[y * TW + x] < WLV - 0.5)) continue;
          const d = dx * dx + dy * dy;
          if (!best || d < best.d) best = { x: x + 0.5, y: y + 0.5, d };
        }
      const m = new THREE.Mesh(boatGeo(), matV);
      scene.add(m);
      BOATS.set(s, { m, w: best });
    }
  }
  for (const [s, L] of TRADERS)
    if (!sessionState.structs.includes(s) || s.hp <= 0 || !s.o3) {
      for (const m of L) scene.remove(m);
      TRADERS.delete(s);
    }
  for (const [s, b] of BOATS) {
    if (!sessionState.structs.includes(s) || s.hp <= 0) {
      scene.remove(b.m);
      BOATS.delete(s);
      continue;
    }
    /* a port with no open water near it keeps its entry (no boat), so the water is not looked for again every frame */
    if (!b.w || BUILD_LOOK.boats !== 1) {
      b.m.visible = false;
      continue;
    }
    const a = t * 0.25;
    b.m.visible = true;
    b.m.position.set(b.w.x + Math.cos(a) * 1.5, WLV + Math.sin(t * 2) * 0.05, b.w.y + Math.sin(a) * 1.5);
    b.m.rotation.y = -a;
  }
}
