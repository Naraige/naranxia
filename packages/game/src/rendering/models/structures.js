import { BUILD_LOOK } from "./builds/homes.js";
import { playersState } from "../../gameplay/players.js";
import { simSeason } from "../../gameplay/session.js";
import {
  embassyGeo,
  forgeGeo,
  sappersGeo,
  warRoomGeo,
  beaconGeo,
  orchardGeo,
  bellGeo,
  granaryGeo,
  observatoryGeo,
  sanctuaryGeo,
} from "./bastion-buildings.js";
import { ROTT, TW } from "../../gameplay/rules.js";
import { BKB, matOfKind } from "../blocks.js";
import { THREE } from "../three.js";
import { bxc, geometryState, newG, toGeo } from "../geometry.js";
import {
  academyGeo,
  barracksGeo,
  farmGeo,
  foresterGeo,
  guildGeo,
  houseGeo,
  marketGeo,
  storageGeo,
  torchGeo,
  woodBarracksGeo,
} from "./buildings.js";
import { castleGeo, castleGeo5, keepGeo, woodCastleGeo, woodCastleGeo5 } from "./castles.js";
import {
  gateGeo,
  gateGeo3,
  towerGeo,
  towerGeo2,
  wallGeo,
  woodGateGeo,
  woodGateGeo3,
  woodTowerGeo,
  woodTowerGeo2,
  woodWallGeo,
} from "./fortifications.js";
import { PAL, themeSig, thp } from "../../ui/kingdom-theme.js";
import { gateLeaf, portcullis, wallLook } from "./builds/walls.js";
import { BPT, fortOf, VOXB } from "./voxel-buildings.js";
import { voxelGeo } from "../voxel-model.js";
import { gOK } from "../../world/routes.js";
import { occ } from "../../world/terrain-state.js";

export const structureModelsState = {
  BLU: undefined,
};

/* ---- structures: connected voxel models ---- */
const ST3 = "#979797",
  STD = "#5f5f5f",
  IRON = "#4a4a52";

/* a fortification stands on that tile (the pieces whose wall walks join) */
const FORTT = { wall: 1, gate: 1, tower: 1, keep: 1 };
export const isW = (tx, ty) => {
  const o = occ.get(ty * TW + tx);
  return !!o && !!FORTT[o.type];
};
/* the look of a wall piece, from the tiles it stands on and the fortifications around it (wallLook of builds/walls.js) */
export const wallLookOf = (s) => {
  const own = new Set();
  for (const [x, y] of s.tiles) own.add(y * TW + x);
  return wallLook(
    (i, j) => own.has((s.ty + j) * TW + s.tx + i),
    (i, j) => {
      const o = gOK(s.tx + i, s.ty + j) && occ.get((s.ty + j) * TW + s.tx + i);
      return !!o && o !== s && !!FORTT[o.type];
    },
  );
};

/* the doors of a gate, drawn apart from it because they move: a leaf of the timber gate (sd -1: hinged on the west post, 1: on the east one;
   it reaches two blocks toward the middle) and the portcullis of the stone gate, both about the middle of the gate's thickness */
export const leafGeo = (sd) =>
  GEO["gleaf" + sd] || (GEO["gleaf" + sd] = voxelGeo(gateLeaf(), { ox: sd < 0 ? 0 : -2, oz: -0.5, k: 1 }));
export const portcGeo = () => GEO.portc || (GEO.portc = voxelGeo(portcullis(), { ox: -2, oz: -0.5, k: 1 }));

export const WH = 1.7;
export const WT = 0.3;
export const DIRS = [
  [1, 0, -1],
  [2, 1, 0],
  [4, 0, 1],
  [8, -1, 0],
];

/* gate: 2 tiles long (local x -1..1), depth .8 */

/* ---- siege turrets ---- */
const WD = "#7a5230",
  WD2 = "#5a3a20",
  WD3 = "#92643a";

function ballBase() {
  const G = newG();
  bxc(G, 0, 0, 0, 0.92, 0.14, 0.92, STD);
  bxc(G, 0, 0.14, 0, 0.84, 0.08, 0.84, "#6a4a28");
  for (let k = 0; k < 4; k++) {
    const a = (k * Math.PI) / 2;
    bxc(G, Math.cos(a) * 0.36, 0.0, Math.sin(a) * 0.36, 0.14, 0.18, 0.14, ST3);
  }
  bxc(G, 0, 0.22, 0, 0.26, 0.34, 0.26, WD2);
  bxc(G, 0, 0.54, 0, 0.4, 0.07, 0.4, IRON);
  [
    [0.38, -0.3],
    [-0.36, 0.34],
    [0.34, 0.36],
  ].forEach(([x, z]) => {
    bxc(G, x, 0.22, z, 0.22, 0.12, 0.26, "#b89a60");
    bxc(G, x, 0.34, z, 0.14, 0.07, 0.18, "#a88a50");
  });
  bxc(G, -0.36, 0.22, -0.36, 0.1, 0.28, 0.1, WD);
  bxc(G, 0.36, 0.22, -0.36, 0.1, 0.28, 0.1, WD);
  return toGeo(G);
}

export function ballBolt() {
  const G = newG();
  bxc(G, 0, 0.11, 0.12, 0.055, 0.055, 0.96, "#e8dcb8");
  bxc(G, 0, 0.11, 0.66, 0.09, 0.075, 0.14, "#d4dae6");
  bxc(G, 0, 0.11, 0.73, 0.05, 0.05, 0.08, "#f4f8ff");
  bxc(G, 0, 0.11, -0.3, 0.05, 0.06, 0.06, "#c04030");
  return toGeo(G);
}

export function ballHead() {
  const G = newG();
  bxc(G, 0, -0.07, 0, 0.15, 0.13, 1.04, WD3);
  bxc(G, 0, 0.06, 0.04, 0.07, 0.05, 0.86, IRON);
  bxc(G, 0, -0.12, 0.05, 0.1, 0.05, 0.8, WD2);
  bxc(G, 0, -0.04, 0.28, 0.34, 0.2, 0.17, WD2);
  bxc(G, 0, -0.04, 0.28, 0.38, 0.07, 0.19, IRON);
  [1, -1].forEach((sg) => {
    bxc(G, sg * 0.24, -0.02, 0.28, 0.2, 0.12, 0.13, WD);
    bxc(G, sg * 0.42, -0.01, 0.24, 0.18, 0.11, 0.12, WD3);
    bxc(G, sg * 0.57, 0, 0.15, 0.14, 0.1, 0.12, WD);
    bxc(G, sg * 0.66, 0, 0.05, 0.1, 0.1, 0.1, "#a89060");
    bxc(G, sg * 0.34, 0.04, 0.0, 0.62, 0.025, 0.04, "#efe6c8");
    bxc(G, sg * 0.62, 0.04, 0.1, 0.04, 0.025, 0.2, "#efe6c8");
    bxc(G, sg * 0.18, 0.04, -0.12, 0.34, 0.025, 0.04, "#efe6c8");
  });
  bxc(G, 0, -0.02, -0.46, 0.24, 0.2, 0.12, STD);
  bxc(G, 0, 0.05, -0.46, 0.34, 0.05, 0.05, IRON);
  bxc(G, 0.17, 0.05, -0.46, 0.05, 0.18, 0.05, WD);
  bxc(G, 0, 0.14, -0.38, 0.04, 0.34, 0.04, "#3a2f20");
  bxc(G, 0.1, 0.38, -0.38, 0.2, 0.1, 0.03, structureModelsState.BLU);
  bxc(G, 0.05, 0.3, -0.38, 0.1, 0.1, 0.03, structureModelsState.BLU);
  return toGeo(G);
}

export function trebBase() {
  const G = newG();
  [0.34, 1.66].forEach((x) => {
    bxc(G, x, 0, 1, 0.16, 0.14, 1.8, WD2);
    bxc(G, x, 0.14, 0.3, 0.12, 0.12, 0.4, WD);
    bxc(G, x, 0.14, 1.7, 0.12, 0.12, 0.4, WD);
    [
      [0.3, -1],
      [1.7, 1],
    ].forEach(([z, _sg]) => {
      bxc(G, x, 0.14, z * 0.5 + 1 * 0.5, 0.14, 0.1, 0.14, WD);
    });
    for (let k = 0; k < 5; k++) {
      const t = k / 4;
      bxc(G, x, 0.14 + t * 1.55, 0.55 + t * 0.45 * 1 - 0.02, 0.12, 0.4, 0.12, WD);
      bxc(G, x, 0.14 + t * 1.55, 1.45 - t * 0.45 + 0.02, 0.12, 0.4, 0.12, WD);
    }
    bxc(G, x, 1.5, 1, 0.2, 0.34, 0.34, IRON);
  });
  bxc(G, 1, 0, 0.28, 1.5, 0.12, 0.14, WD2);
  bxc(G, 1, 0, 1.72, 1.5, 0.12, 0.14, WD2);
  bxc(G, 1, 0.14, 1, 1.4, 0.1, 0.1, WD);
  bxc(G, 1, 0.7, 0.78, 1.3, 0.08, 0.08, WD);
  bxc(G, 1, 0.7, 1.22, 1.3, 0.08, 0.08, WD);
  bxc(G, 1, 1.78, 1, 1.34, 0.12, 0.12, "#3a2f20");
  bxc(G, 1, 0, 1, 0.9, 0.06, 1.6, "#6a5a3a");
  [
    [0.3, 0.3],
    [1.7, 0.3],
    [0.3, 1.7],
    [1.7, 1.7],
  ].forEach(([x, z]) => {
    bxc(G, x, 0, z, 0.28, 0.28, 0.28, ST3);
  });
  bxc(G, 0.1, 0.14, 1.9, 0.2, 0.26, 0.2, "#b89a60");
  bxc(G, 1.9, 0.14, 0.1, 0.22, 0.18, 0.26, "#b89a60");
  [0.55, 1.45].forEach((z) => {
    bxc(G, 1.9, 0.0, z, 0.18, 0.28, 0.2, STD);
  });
  bxc(G, 1.5, 0.5, 1.82, 0.05, 0.34, 0.05, "#3a2f20");
  bxc(G, 1.65, 0.78, 1.82, 0.3, 0.1, 0.03, structureModelsState.BLU);
  return toGeo(G);
}

export function trebArm() {
  const G = newG();
  bxc(G, 0, -0.06, 0.36, 0.16, 0.16, 2.5, WD3);
  bxc(G, 0, -0.04, 1.3, 0.12, 0.12, 0.95, WD);
  bxc(G, 0, -0.1, -0.6, 0.2, 0.22, 0.5, WD2);
  bxc(G, 0, 0.0, 0.3, 0.34, 0.2, 0.2, IRON);
  bxc(G, 0, -0.12, 1.66, 0.05, 0.34, 0.05, "#d4c8a0");
  bxc(G, 0, -0.34, 1.7, 0.34, 0.18, 0.3, "#8a7a50");
  bxc(G, 0, -0.2, 1.7, 0.2, 0.2, 0.2, "#8a8d99");
  return toGeo(G);
}

export function trebCW() {
  const G = newG();
  bxc(G, 0, -0.62, 0, 0.12, 0.58, 0.12, IRON);
  bxc(G, 0, -0.72, 0, 0.9, 0.1, 0.1, IRON);
  bxc(G, 0, -1.2, 0, 0.8, 0.5, 0.56, STD);
  bxc(G, 0, -1.2, 0, 0.82, 0.12, 0.58, structureModelsState.BLU);
  bxc(G, 0, -0.86, 0, 0.84, 0.1, 0.6, ST3);
  bxc(G, 0, -1.58, 0, 0.82, 0.12, 0.58, structureModelsState.BLU);
  bxc(G, 0.42, -1.2, 0, 0.04, 0.2, 0.3, "#e0b030");
  return toGeo(G);
}

/* the geometries, by key. A key means one thing per kingdom drawn (roofs, banners and trims wear its colours): the kingdom of the player has
   its store, the co-op partner and each camp theirs (themeSig). clearGeo() empties them all when the kingdom changes its colours */
const GEOS = {};
const geoStore = () => GEOS[themeSig()] || (GEOS[themeSig()] = {});
export const GEO = new Proxy(
  {},
  {
    get: (_, k) => geoStore()[k],
    set: (_, k, v) => ((geoStore()[k] = v), true),
    has: (_, k) => k in geoStore(),
    deleteProperty: (_, k) => delete geoStore()[k],
  },
);
export const clearGeo = () => {
  for (const k in GEOS) delete GEOS[k];
};

/* ---- wooden tier models ---- */
export const ROPE = "#d9c28a";

/* ================= Minecraft-style small buildings (cobble, planks, logs, glass, stair roofs) ================= */
export const HAYC = "#d8b23a";

/* houses merge with aligned neighbours (bits: 1 N, 2 E, 4 S, 8 W): shared walls, one continuous roof */

export const CONNT = new Set(["storage", "barracks", "academy", "market"]);

function mergeMask(s) {
  const T = s.type,
    tx = s.tx,
    ty = s.ty,
    P = s.pl | 0,
    q = (x, y, ex, ey) => {
      if (!gOK(x, y)) return false;
      const o = occ.get(y * TW + x);
      return !!o && o !== s && o.type === T && o.t === 0 && (o.pl | 0) === P && o.tx === ex && o.ty === ey;
    };
  return (
    (q(tx, ty - 1, tx, ty - 2) ? 1 : 0) |
    (q(tx + 2, ty, tx + 2, ty) ? 2 : 0) |
    (q(tx, ty + 2, tx, ty + 2) ? 4 : 0) |
    (q(tx - 1, ty, tx - 2, ty) ? 8 : 0)
  );
}

export function scafGeo(w, d, h) {
  const G = newG(),
    P = "#9a6a38",
    Q = "#6f4a24",
    B = "#c9a36a";
  const x = w / 2 + 0.08,
    z = d / 2 + 0.08;
  [
    [-x, -z],
    [x, -z],
    [-x, z],
    [x, z],
  ].forEach(([a, b]) => bxc(G, a, 0, b, 0.1, h, 0.1, Q));
  for (let y = 0.55; y < h; y += 0.65) {
    bxc(G, 0, y, z, 2 * x, 0.06, 0.07, P);
    bxc(G, 0, y, -z, 2 * x, 0.06, 0.07, P);
    bxc(G, x, y, 0, 0.07, 0.06, 2 * z, P);
    bxc(G, -x, y, 0, 0.07, 0.06, 2 * z, P);
  }
  for (let y = 1.1; y < h; y += 1.3) {
    bxc(G, 0, y, z + 0.06, 2 * x, 0.05, 0.18, B);
    bxc(G, 0, y, -z - 0.06, 2 * x, 0.05, 0.18, B);
  }
  const dz = z + 0.01;
  for (let y = 0; y + 1.3 < h; y += 1.3) {
    const n = Math.max(2, Math.round((x * 2) / 0.5));
    for (let k = 0; k < n; k++) {
      const a = -x + ((k + 0.5) * 2 * x) / n;
      bxc(G, a, y + 0.55, dz, 0.05, 0.7, 0.05, P);
    }
  }
  return toGeo(G);
}

/* the block-built buildings: one cached geometry per type and tier, drawn at 1/BPT tile per block, filling the footprint from its corner */
/* the same geometry for a building turned a quarter: the textures are drawn in world space, so only the lying logs must change kind
   (a beam along x in the model lies along z in the world). Positions, normals, colours and faces are shared, not copied */
export function turnedLogs(g) {
  const m = g.getAttribute("mat");
  if (!m) return g;
  const a = new Float32Array(m.array),
    X = matOfKind(BKB.logX),
    Z = matOfKind(BKB.logZ);
  for (let i = 0; i < a.length; i++)
    if (a[i] === X) a[i] = Z;
    else if (a[i] === Z) a[i] = X;
  const t = new THREE.BufferGeometry();
  for (const k of ["position", "normal", "color"]) t.setAttribute(k, g.getAttribute(k));
  t.setAttribute("mat", new THREE.Float32BufferAttribute(a, 1));
  t.setIndex(g.getIndex());
  t.boundingSphere = g.boundingSphere;
  return t;
}
const turned = (s) => ((ROTT.has(s.type) && !s.hm ? s.rot | 0 : 0) & 1) === 1;

/* what hangs on a block building without being made of blocks (the marks of its model: cloth banners), kept by the same key as its geometry */
const MARKS = {};
/* the storage shows its stock (the King's 5B, suggestion 142): its yard has piles by how much its kingdom holds, 0 to 3 */
export const stockLvl = (s) => {
  const R = playersState.RESP[s.pl | 0];
  if (!R) return 0;
  const n = (R.w || 0) + (R.s || 0) + (R.f || 0);
  return n < 150 ? 0 : n < 400 ? 1 : n < 900 ? 2 : 3;
};
const voxKey = (s) => {
  const B = VOXB[s.type],
    v =
      s.type === "storage" && BUILD_LOOK.storage === 1
        ? stockLvl(s)
        : s.type === "farm" && BUILD_LOOK.fields === 1
          ? simSeason()
          : s.type === "castle" && BUILD_LOOK.fields === 1
            ? +(simSeason() === 0)
            : B.variants
              ? ((((s.tx | 0) * 7 + (s.ty | 0) * 13) % B.variants) + B.variants) % B.variants
              : 0;
  return [B, v, "vx" + s.type + (s.tier === 0 ? "w" : "s") + v];
};
/* a banner marked for a wall hangs ON a wall (#104): when the blocks behind its crossbar are air (the wall stands back behind posts or
   under a jetty) the mark moves in, up to two blocks, until full blocks carry it. Returns the mark to use */
const BNTHIN = new Set(
  "pane small skip fence torch lamp trapdoor sign vine tuft shrub pot post stake blades sail sail_h wheel rack shield wbox table stool sacks rows".split(
    " ",
  ),
);
const BNOUT = { south: [0, 1], north: [0, -1], east: [1, 0], west: [-1, 0] };
function settle(M, m) {
  const F = BNOUT[m.face];
  if (m.t !== "wall" || !F) return m;
  const at = (x, y, z) =>
      x < 0 || y < 0 || z < 0 || x >= M.w || y >= M.h || z >= M.l ? 0 : M.vox[(y * M.l + z) * M.w + x],
    full = (i) => !!i && !BNTHIN.has(M.defs[i - 1].k);
  /* asked at the middle of the cloth (2.5 blocks long at k = 1): a banner hung from the edge of a jetty had the beam behind its crossbar
     and a block of air behind all the rest */
  const y = Math.floor(m.y - 1.25 * (m.k || 1));
  for (let d = 0; d <= 3; d++) {
    /* the two cells behind the middle of the cloth, d blocks in */
    const px = m.x - F[0] * (d + 0.5),
      pz = m.z - F[1] * (d + 0.5),
      a = F[0] ? at(Math.floor(px), y, Math.floor(pz - 0.4)) : at(Math.floor(px - 0.4), y, Math.floor(pz)),
      b = F[0] ? at(Math.floor(px), y, Math.floor(pz + 0.4)) : at(Math.floor(px + 0.4), y, Math.floor(pz));
    if (full(a) || full(b)) return d ? { ...m, x: m.x - F[0] * d, z: m.z - F[1] * d } : m;
    /* something thin stands there (the bars over a gate, a window): the banner hangs in front of it, and is brought in to it when the
       mark was further out (a window of a floor set back above a ledge: the cloth floated two blocks before it, v104) */
    if (a || b) return d ? { ...m, x: m.x - F[0] * d, z: m.z - F[1] * d } : m;
  }
  return m;
}
const voxModel = (B, v, s, k) => {
  const M = B.make(s.tier === 0 ? 0 : 1, v);
  MARKS[k] = (M.marks || []).map((m) => settle(M, m));
  return M;
};
function voxGeo(s) {
  const [B, v, k] = voxKey(s),
    kt = turned(s) ? k + "t" : k;
  if (GEO[kt]) return GEO[kt];
  const g = GEO[k] || (GEO[k] = voxelGeo(voxModel(B, v, s, k), { ox: B.ox || 0, oz: B.oz || 0, k: 1 / BPT }));
  return kt === k ? g : (GEO[kt] = turnedLogs(g));
}
/* the marks of the model of a block building, in blocks from the corner of its footprint (the model is built once, with its geometry) */
/* for the tests: every banner of every block building, with what stands right behind its cloth at its top, middle and foot */
export function bannerAudit() {
  const out = [];
  for (const type in VOXB)
    for (const tier of [0, 1])
      for (let v = 0; v < (VOXB[type].variants || 1); v++) {
        const M = VOXB[type].make(tier, v);
        for (const m0 of M.marks || []) {
          const m = settle(M, m0),
            F = BNOUT[m.face];
          if (m.t !== "wall" || !F) continue;
          const at = (x, y, z) =>
            x < 0 || y < 0 || z < 0 || x >= M.w || y >= M.h || z >= M.l ? 0 : M.vox[(y * M.l + z) * M.w + x];
          const touch = [0.2, 1.25, 2.3].map((f) => {
            const y = Math.floor(m.y - f * (m.k || 1)),
              px = m.x - F[0] * 0.5,
              pz = m.z - F[1] * 0.5;
            return !!(F[0]
              ? at(Math.floor(px), y, Math.floor(pz - 0.4)) || at(Math.floor(px), y, Math.floor(pz + 0.4))
              : at(Math.floor(px - 0.4), y, Math.floor(pz)) || at(Math.floor(px + 0.4), y, Math.floor(pz)));
          });
          out.push([
            type,
            tier,
            v,
            m0.face,
            +m0.x.toFixed(1),
            +m0.y.toFixed(1),
            +m0.z.toFixed(1),
            +(m.x - m0.x).toFixed(1),
            +(m.z - m0.z).toFixed(1),
            touch.map((b) => (b ? 1 : 0)).join(""),
          ]);
        }
      }
  return out;
}
export function voxMarks(s) {
  if (!VOXB[s.type]) return [];
  const [B, v, k] = voxKey(s);
  if (!MARKS[k]) voxModel(B, v, s, k);
  return MARKS[k];
}

export function sGeo(s, m) {
  if (VOXB[s.type]) return voxGeo(s);
  {
    const F = fortOf(s, m, s.type === "tower" && !!s.weapon);
    if (F) {
      if (GEO["vf" + F.k]) return GEO["vf" + F.k];
      const B = F.make();
      return (GEO["vf" + F.k] = voxelGeo(B.M, { ox: B.o, oz: B.oz === undefined ? B.o : B.oz, k: 1 / BPT }));
    }
  }
  const MG =
      s.type === "house" ||
      s.type === "farm" ||
      s.type === "storage" ||
      s.type === "barracks" ||
      s.type === "academy" ||
      s.type === "market",
    hm = MG ? mergeMask(s) : 0;
  s.hm = hm;
  const op = s.type === "tower" && !!s.weapon,
    sv = structureModelsState.BLU,
    fx = s.t === 2 ? "f" + s.ci : "";
  if (s.t === 2) structureModelsState.BLU = PAL[s.ci][1];
  try {
    const fixed =
        s.type === "castle" ||
        s.type === "barracks" ||
        s.type === "farm" ||
        s.type === "storage" ||
        s.type === "house" ||
        s.type === "academy" ||
        s.type === "market" ||
        s.type === "forester" ||
        s.type === "guild" ||
        s.type === "torch" ||
        s.type === "keep" ||
        s.type === "gate" ||
        s.type === "ballista" ||
        s.type === "trebuchet",
      wd = s.tier === 0 && s.type !== "ballista" && s.type !== "trebuchet" && s.type !== "torch",
      WDF = { wall: 1, gate: 1, tower: 1, castle: 1, barracks: 1, keep: 1 },
      k =
        s.type +
        (fixed ? (hm ? "m" + hm : "") : m) +
        fx +
        (wd ? "w" : "") +
        (op ? "o" : "") +
        (s.sz === 5 ? "5" : "") +
        (s.type === "tower" && s.sz === 2 ? "2" : "") +
        (s.type === "gate" && s.gl === 3 ? "3" : "");
    if (wd && !WDF[s.type] && !GEO[k]) {
      const wi = k.lastIndexOf("w"),
        kS = k.slice(0, wi) + k.slice(wi + 1),
        old = GEO[kS];
      delete GEO[kS];
      geometryState.WOODY = true;
      try {
        GEO[k] = sGeo({ ...s, tier: 1 }, m);
      } finally {
        geometryState.WOODY = false;
        if (old) GEO[kS] = old;
        else delete GEO[kS];
      }
      return GEO[k];
    }
    return (
      GEO[k] ||
      (GEO[k] = wd
        ? {
            wall: woodWallGeo,
            tower: s.sz === 2 ? woodTowerGeo2 : woodTowerGeo,
            gate: s.gl === 3 ? woodGateGeo3 : woodGateGeo,
            castle: s.sz === 5 ? woodCastleGeo5 : woodCastleGeo,
            barracks: woodBarracksGeo,
            keep: () => keepGeo(true),
          }[s.type](MG ? hm : m, op)
        : {
            wall: wallGeo,
            tower: s.sz === 2 ? towerGeo2 : towerGeo,
            gate: s.gl === 3 ? gateGeo3 : gateGeo,
            castle: s.sz === 5 ? castleGeo5 : castleGeo,
            barracks: barracksGeo,
            farm: farmGeo,
            storage: storageGeo,
            house: houseGeo,
            academy: academyGeo,
            market: marketGeo,
            forester: foresterGeo,
            observatory: observatoryGeo,
            beacon: beaconGeo,
            forge: forgeGeo,
            embassy: embassyGeo,
            warroom: warRoomGeo,
            sappers: sappersGeo,
            orchard: orchardGeo,
            granary: granaryGeo,
            bell: bellGeo,
            sanctuary: sanctuaryGeo,
            guild: guildGeo,
            torch: torchGeo,
            keep: () => keepGeo(false),
            ballista: ballBase,
            trebuchet: trebBase,
          }[s.type](MG ? hm : m, op))
    );
  } finally {
    structureModelsState.BLU = sv;
  }
}

export function initializeStructureModels() {
  structureModelsState.BLU = thp();
}
