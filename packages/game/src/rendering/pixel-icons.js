import { hyp } from "../core/math.js";
import { REALR, rngf } from "../core/random.js";
import { FCELL, RS } from "../gameplay/rules.js";
import { FOWU } from "./fog.js";
import { bxc, newG, toGeo } from "./geometry.js";
import { matV } from "./materials.js";
import { icoInit, icons3D, icoShot, ICR, ICT, setIcons3DHandler } from "./model-icons.js";
import { ballHead, GEO, leafGeo, portcGeo, sGeo, trebArm } from "./models/structures.js";
import { DOG, dogGeo } from "./models/dog.js";
import { mkModel, SPAL, sprites } from "./models/unit-parts.js";
import { renderer } from "./scene.js";
import {
  addStairs,
  addStruct,
  build3D,
  buildStructMesh,
  setAddStairsHandler,
  setAddStructHandler,
  setBuild3DHandler,
  setBuildStructMeshHandler,
} from "./structures.js";
import { THREE } from "./three.js";
import { mcCorpse, setMcCorpseHandler } from "./unit-animation.js";
import { matUI } from "./unit-instances.js";
import { cvs } from "../ui/canvases.js";
import { arcIcon, epx, ICO_N, ICO_RT } from "../ui/drawing.js";
import { IC } from "../ui/icons.js";
import { thp, ths } from "../ui/kingdom-theme.js";

/* the doors of a gate, closed, for its picture (stone: the portcullis, timber: the two leaves; dw 2: the double gate's doors, twice as wide) */
const gateDoors = (w, stone, dw = 1) => {
  if (stone) {
    const m = new THREE.Mesh(portcGeo(), matV);
    m.scale.x = dw;
    w.add(m);
  } else
    for (const sd of [-1, 1]) {
      const m = new THREE.Mesh(leafGeo(sd), matV);
      m.position.x = sd * 2 * dw;
      m.scale.x = dw;
      w.add(m);
    }
};

/* ---- pictures put together from several fortification / building models (their geometry is reused, only placed) ---- */
const boxOf = (o) => {
  o.updateMatrixWorld(true);
  return new THREE.Box3().setFromObject(o);
};
/* moves o so that its box starts where the given edges say (x / z: the low edge wanted, or null to keep) */
const snap = (o, x, z, hiX, hiZ) => {
  const b = boxOf(o);
  if (x != null) o.position.x += hiX ? x - b.max.x : x - b.min.x;
  if (z != null) o.position.z += hiZ ? z - b.max.z : z - b.min.z;
};
/* the corner tower: a tower of one cell with a wall piece on each side of it, coming toward the camera (which looks from +x +z) so the
   tower rises behind the corner they make */
function cornerTower(st, tr) {
  const g = new THREE.Group(),
    tw = st("tower", 0, tr, null, { sz: FCELL }),
    a = st("wall", 10, tr),
    b = st("wall", 10, tr);
  g.add(tw, a, b);
  const bt = boxOf(tw),
    x0 = (bt.min.x + bt.max.x - FCELL) / 2,
    z0 = (bt.min.z + bt.max.z - FCELL) / 2;
  snap(a, x0 + FCELL, z0);
  b.rotation.y = Math.PI / 2;
  snap(b, x0, z0 + FCELL);
  return g;
}
/* the stairs of a wall piece (rendering/structures.js stairMesh): four steps up its front face to the walk */
function wallStairs(st, tr) {
  const w = st("wall", 10, tr),
    G = newG(),
    top = 5,
    col = tr ? [0.56, 0.56, 0.58] : [0.55, 0.41, 0.26],
    edge = tr ? [0.42, 0.42, 0.45] : [0.4, 0.29, 0.18],
    bw = boxOf(w);
  for (let i = 0; i < 4; i++) {
    const h = ((i + 1) * top) / 4,
      a = bw.min.x + ((i + 0.5) * (bw.max.x - bw.min.x)) / 4;
    bxc(G, a, 0, bw.max.z + 0.6, 1, h, 1.2, col);
    bxc(G, a, h - 0.12, bw.max.z + 0.6, 1.02, 0.12, 1.22, edge);
  }
  w.add(new THREE.Mesh(toGeo(G), matV));
  return w;
}
/* a district: the house, the farm and the storage one placement lays (input/desktop.js districtAt), side by side */
function district(st) {
  const g = new THREE.Group(),
    f = st("farm", 0, 1),
    h = st("house", 0, 0),
    s = st("storage", 0, 0);
  g.add(f, h, s);
  const bh = boxOf(h);
  snap(s, bh.max.x + 0.5, bh.min.z, false, false);
  snap(f, bh.min.x, bh.max.z + 0.5, false, false);
  return g;
}
/* the gold shield mark of reinforced stone (drawn over the picture, 20-pixel grid like the raise arrow) */
const UPMARK = ["KKKKKK", "KwgggK", "KggggK", "KgggdK", ".KgdK.", "..KK.."];

/* ================= Minecraft-style icons =================
   items  -> 16x16 pixel sprites with a dark outline (ingot, sword, armour, wheat, clock, map...)
   blocks -> isometric cubes (log, cobblestone, stone bricks, grass, TNT, piston, stairs, path)
   units  -> mob-head style heads; buildings -> isometric renders of the real medieval models */
function pc16(fn, _ol) {
  const c = cvs(16, 16),
    g = c.getContext("2d"),
    P = (x, y, col) => {
      if (x < 0 || y < 0 || x > 15 || y > 15) return;
      g.fillStyle = col;
      g.fillRect(x | 0, y | 0, 1, 1);
    },
    R = (x, y, w, h, col) => {
      g.fillStyle = col;
      g.fillRect(x, y, w, h);
    },
    L = (x0, y0, x1, y1, col) => {
      const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1;
      for (let k = 0; k <= n; k++)
        P(
          Math.round(x0 + ((x1 - x0) * k) / n),
          Math.round(y0 + ((y1 - y0) * k) / n),
          typeof col === "function" ? col(k, n) : col,
        );
    },
    Gd = (rows, pal, x0, y0) =>
      rows.forEach((r, j) => {
        for (let i = 0; i < r.length; i++) {
          const ch = r[i];
          if (ch !== "." && pal[ch]) P(x0 + i, y0 + j, pal[ch]);
        }
      }),
    C = (cx, cy, f) => {
      for (let y = 0; y < 16; y++)
        for (let x = 0; x < 16; x++) {
          const dx = x + 0.5 - cx,
            dy = y + 0.5 - cy,
            col = f(hyp(dx, dy), Math.atan2(dy, dx), dx, dy);
          if (col) P(x, y, col);
        }
    };
  fn({ P, R, L, Gd, C, g });
  const o = arcIcon(epx(epx(epx(c))), ICO_N);
  o.__px = true;
  return o;
}

const MI_IRN = { i: "#c9ced6", w: "#f2f2f2", d: "#8a909c" },
  MI_STK = (k) => (k % 2 ? "#5a3f1c" : "#8a6a3a");

/* isometric block / model helpers (geometry built from 0..1 so the pixel shader's block grid lines up with the cube edges) */
function miMesh(G) {
  return new THREE.Mesh(toGeo(G), matV);
}

function miBlock(fn) {
  const G = newG();
  fn(G);
  return miMesh(G);
}

let MI_ISO;

function miShot(o, yaw, pitch) {
  return icoShot(o, yaw == null ? MI_ISO[0] : yaw, pitch == null ? MI_ISO[1] : pitch);
}

/* building renders: brighter light, slightly finer pixels so timber frames and roofs stay readable */
let MI_AMB = null;
function miShotB(obj, yaw, pitch, _n) {
  const R = ICR,
    cam = R.cam;
  if (!MI_AMB) {
    MI_AMB = new THREE.AmbientLight(0xffffff, 0.5);
    MI_AMB.visible = false;
    R.sc.add(MI_AMB);
  }
  MI_AMB.visible = true;
  R.sc.add(obj);
  obj.updateMatrixWorld(true);
  const bb = new THREE.Box3().setFromObject(obj),
    sp = bb.getBoundingSphere(new THREE.Sphere()),
    c = sp.center,
    r = Math.max(0.01, sp.radius),
    d = (r / Math.sin((cam.fov * Math.PI) / 360)) * 0.98;
  cam.position.set(
    c.x + Math.sin(yaw) * Math.cos(pitch) * d,
    c.y + Math.sin(pitch) * d,
    c.z + Math.cos(yaw) * Math.cos(pitch) * d,
  );
  cam.near = d * 0.05;
  cam.far = d * 4;
  cam.updateProjectionMatrix();
  cam.lookAt(c);
  const oc = new THREE.Color();
  renderer.getClearColor(oc);
  const oa = renderer.getClearAlpha();
  const fw0 = FOWU.fowP.value.w,
    fz0 = FOWU.fowP.value.z;
  FOWU.fowP.value.w = 0;
  FOWU.fowP.value.z = 0;
  renderer.setClearColor(0x000000, 0);
  renderer.setRenderTarget(R.rt);
  renderer.clear();
  renderer.render(R.sc, cam);
  renderer.readRenderTargetPixels(R.rt, 0, 0, ICO_RT, ICO_RT, R.buf);
  renderer.setRenderTarget(null);
  renderer.setClearColor(oc, oa);
  FOWU.fowP.value.w = fw0;
  FOWU.fowP.value.z = fz0;
  R.sc.remove(obj);
  MI_AMB.visible = false;
  const N2 = ICO_RT,
    cv2 = cvs(N2, N2),
    g = cv2.getContext("2d"),
    im = g.createImageData(N2, N2);
  for (let y = 0; y < N2; y++) {
    const sy = N2 - 1 - y;
    for (let x = 0; x < N2; x++) {
      const s0 = (sy * N2 + x) * 4,
        o = (y * N2 + x) * 4;
      im.data[o] = R.buf[s0];
      im.data[o + 1] = R.buf[s0 + 1];
      im.data[o + 2] = R.buf[s0 + 2];
      im.data[o + 3] = R.buf[s0 + 3];
    }
  }
  g.putImageData(im, 0, 0);
  return arcIcon(cv2, ICO_N);
}

function miOverlay(c, rows, pal, x0, y0) {
  const g = c.getContext("2d"),
    k = c.width / 20;
  rows.forEach((r, j) => {
    for (let i = 0; i < r.length; i++) {
      const ch = r[i];
      if (ch === "." || !pal[ch]) continue;
      g.fillStyle = pal[ch];
      g.fillRect((x0 + i) * k, (y0 + j) * k, Math.ceil(k), Math.ceil(k));
    }
  });
  return c;
}

function miHead(type, t) {
  const mdl = mkModel(type, t),
    g = new THREE.Group();
  g.add(new THREE.Mesh(mdl.head, matUI));
  if (mdl.parts)
    for (const p of mdl.parts)
      if (p.k === "plume") {
        const m = new THREE.Mesh(p.geo, matUI);
        m.position.set(p.x, p.y - mdl.neck, p.z);
        g.add(m);
      }
  return icoShot(g, 0.66, 0.4);
}

/* a generator: the start-up (core/boot.js) runs it in slices (a `yield` after each line of renders), mcIcons() runs it in one go */
function* mcIconsSteps() {
  if (!ICR) icoInit();
  const SW = sprites(),
    IC2 = {};
  /* ---------- items ---------- */
  IC2.coin = pc16(({ R, P }) => {
    R(5, 5, 8, 1, "#fff3a8");
    R(4, 6, 8, 1, "#ffe060");
    P(12, 6, "#d8a018");
    R(3, 7, 8, 3, "#f0b820");
    R(11, 7, 1, 3, "#c08a14");
    P(12, 7, "#b07a10");
    P(12, 8, "#a87410");
    R(3, 9, 8, 1, "#d09a18");
    P(6, 5, "#ffffff");
    P(7, 5, "#ffffff");
    R(4, 8, 3, 1, "#ffd45a");
  });
  IC2.heart = pc16(({ Gd }) =>
    Gd(
      [
        "..rrr...rrr..",
        ".rwwrr.rrrrr.",
        "rrwrrrrrrrrrr",
        "rrrrrrrrrrrrr",
        "rrrrrrrrrrrrd",
        ".rrrrrrrrrrd.",
        "..rrrrrrrrd..",
        "...rrrrrrd...",
        "....rrrrd....",
        ".....rrd.....",
        "......d......",
      ],
      { r: "#e81c1c", w: "#ffb0b0", d: "#a00e0e" },
      1,
      2,
    ),
  );
  const swd = (rows, pal) => pc16(({ Gd }) => Gd(rows, pal, 0, 0), false);
  IC2.sword = swd(SW.sword, SPAL);
  IC2.iron = IC2.sword;
  IC2.steel = swd(SW.sword, { ...SPAL, w: "#e0fffb", i: "#5ae6e0", d: "#24a49c" });
  IC2.tools = swd(SW.pick, SPAL);
  IC2.army = pc16(({ Gd }) => {
    Gd(
      SW.sword.map((r) => [...r].reverse().join("")),
      SPAL,
      0,
      0,
    );
    Gd(SW.sword, SPAL, 0, 0);
  }, false);
  IC2.dig = pc16(({ L, C }) => {
    C(11.5, 4.5, (r, a, dx, dy) =>
      Math.abs(dx) + Math.abs(dy) < 3.1 ? (dx + dy < -1 ? "#f2f2f2" : dx + dy < 1.2 ? "#c9ced6" : "#8a909c") : null,
    );
    L(2, 13, 8, 7, MI_STK);
  });
  IC2.fletch = pc16(({ L, P }) => {
    L(4, 11, 11, 4, "#8a6a3a");
    P(12, 3, "#4a4a4a");
    P(11, 3, "#7a7a7a");
    P(12, 4, "#7a7a7a");
    P(13, 2, "#9a9a9a");
    P(12, 2, "#5a5a5a");
    P(13, 3, "#5a5a5a");
    P(3, 12, "#f0f0f0");
    P(2, 12, "#d8d8d8");
    P(3, 13, "#d8d8d8");
    P(2, 13, "#f0f0f0");
    P(4, 12, "#c8c8c8");
    P(3, 11, "#c8c8c8");
    P(1, 14, "#e8e8e8");
    P(2, 11, "#e0e0e0");
    P(4, 13, "#e0e0e0");
  });
  IC2.harvest = pc16(({ Gd }) =>
    Gd(
      [
        ".....y......",
        "..y..Yy..y..",
        ".Yy..yY.yY..",
        ".yY..Yy.Yy..",
        ".Yy..yY.yY..",
        "..yG.Yy.yG..",
        "...G.GG.G...",
        "...G..G.G...",
        "....G.GG....",
        "....GGG.....",
        ".....G......",
        ".....G......",
        "....GGG.....",
        ".....G......",
      ],
      { y: "#e8c84a", Y: "#c8a030", G: "#7a8a2a" },
      2,
      1,
    ),
  );
  const CHP = [
    ".iii....iii.",
    "iwii....iiid",
    "iwiiiiiiiiid",
    "iwiiiiiiiiid",
    ".iiiiiiiiid.",
    ".iiiiiiiiid.",
    ".iiiiiiiiid.",
    ".iiiiiiiiid.",
    ".iiiiiiiiid.",
    ".dddddddddd.",
  ];
  IC2.plate = pc16(({ Gd }) => Gd(CHP, MI_IRN, 2, 3));
  IC2.mail = pc16(({ Gd, g }) => {
    Gd(CHP, { i: "#a2a2aa", w: "#d0d0d8", d: "#5e5e66" }, 2, 3);
    g.fillStyle = "#3a3a42";
    for (let y = 5; y < 12; y += 2) for (let x = 4 + ((y >> 1) & 1); x < 12; x += 2) g.fillRect(x, y, 1, 1);
  });
  IC2.bastion = pc16(({ Gd }) =>
    Gd(
      [
        "iiiiiiiiii",
        "iwwwccwwwi",
        "iwvwccwvwi",
        "iwvwccwvwi",
        "icccccccci",
        "icccccccci",
        "iwvwccwvwi",
        "iwvwccwvwi",
        "iwvwccwvwi",
        ".iwwccwwi.",
        "..iwccwi..",
        "...iiii...",
      ],
      { i: "#8a909c", w: "#a6844f", v: "#8a6a3a", c: thp() },
      3,
      2,
    ),
  );
  IC2.shield = IC2.bastion;
  IC2.drill = pc16(({ C, P }) => {
    C(8, 8, (r, a, dx, dy) =>
      r > 6.2 ? null : r > 5.0 ? (dx + dy < 0 ? "#ffe060" : "#c8962a") : dy < 0 ? "#4a8ad8" : "#3a2a1a",
    );
    P(6, 5, "#ffe060");
    P(7, 5, "#ffe060");
    P(6, 6, "#ffe060");
    P(7, 6, "#ffe060");
    P(10, 10, "#5a9a36");
    P(9, 11, "#5a9a36");
    P(8, 8, "#1a1a1a");
    P(8, 7, "#1a1a1a");
    P(8, 6, "#1a1a1a");
  });
  IC2.compass = pc16(({ C, L, P }) => {
    C(8, 8, (r, a, dx, dy) =>
      r > 6.2 ? null : r > 5.0 ? "#6a6a72" : r > 4.0 ? (dx + dy < 0 ? "#c8c8d0" : "#9a9aa2") : "#3a3a44",
    );
    L(8, 8, 11, 5, "#e02a2a");
    L(8, 8, 5, 11, "#e8e8e8");
    P(8, 8, "#1a1a1a");
  });
  IC2.gear = pc16(({ C }) =>
    C(8, 8, (r, a, dx, dy) => {
      const tooth = Math.cos(a * 8) > 0.15;
      if (r < 2.1) return null;
      if (r <= 4.9 || (r <= 6.6 && tooth)) return dx + dy < -1 ? "#e0e0e0" : dx + dy < 2 ? "#b8b8c0" : "#80808a";
      return null;
    }),
  );
  IC2.map = pc16(({ R, P }) => {
    R(2, 2, 12, 12, "#b8a070");
    R(3, 3, 10, 10, "#ece0b4");
    R(4, 4, 4, 3, "#7aa84a");
    R(9, 8, 3, 3, "#7aa84a");
    R(4, 9, 3, 3, "#5a8ad8");
    R(10, 4, 2, 2, "#5a8ad8");
    P(8, 6, "#a07040");
    P(7, 7, "#a07040");
    P(8, 8, "#a07040");
    P(10, 11, "#a07040");
    P(9, 6, "#c8282a");
    P(10, 6, "#c8282a");
  });
  IC2.dice = pc16(({ R }) => {
    R(3, 3, 10, 10, "#f4f4f4");
    R(12, 4, 1, 9, "#c8c8c8");
    R(4, 12, 9, 1, "#c8c8c8");
    for (const [x, y] of [
      [5, 5],
      [9, 9],
      [7, 7],
      [9, 5],
      [5, 9],
    ])
      R(x, y, 2, 2, "#1a1a1a");
  });
  IC2.menu = pc16(({ R }) => {
    for (const y of [4, 7, 10]) {
      R(3, y, 10, 2, "#f0f0f0");
      R(3, y + 1, 10, 1, "#c8c8c8");
    }
  });
  IC2.play = pc16(({ R }) => {
    for (let y = 3; y <= 12; y++) {
      const w = Math.round(Math.min(y - 3, 12 - y) * 1.6) + 1;
      R(5, y, w, 1, "#f0f0f0");
    }
  });
  IC2.pause = pc16(({ R }) => {
    R(4, 3, 3, 10, "#f0f0f0");
    R(9, 3, 3, 10, "#f0f0f0");
    R(6, 3, 1, 10, "#c8c8c8");
    R(11, 3, 1, 10, "#c8c8c8");
  });
  const spk = (R) => {
    R(2, 6, 3, 4, "#e0e0e0");
    R(5, 5, 1, 6, "#e0e0e0");
    R(6, 4, 1, 8, "#e0e0e0");
    R(7, 3, 1, 10, "#e0e0e0");
  };
  IC2.sound = pc16(({ R, C }) => {
    spk(R);
    C(7, 8, (r, a) => (Math.abs(a) < 0.9 && ((r > 2.6 && r < 3.6) || (r > 5.0 && r < 6.0)) ? "#e0e0e0" : null));
  });
  IC2.mute = pc16(({ R, L }) => {
    spk(R);
    L(10, 5, 14, 10, "#ff5555");
    L(14, 5, 10, 10, "#ff5555");
  });
  const mag = (C, R, plus) => {
    C(6.5, 6.5, (r) => (r > 4.4 ? null : r > 3.2 ? "#d0d0d0" : "#8ac8e8"));
    R(10, 10, 2, 2, "#7a5a2a");
    R(11, 11, 2, 2, "#7a5a2a");
    R(12, 12, 2, 2, "#5a3f1c");
    R(4, 6, 5, 1, "#ffffff");
    if (plus) R(6, 4, 1, 5, "#ffffff");
  };
  IC2.zoomIn = pc16(({ C, R }) => mag(C, R, true));
  IC2.zoomOut = pc16(({ C, R }) => mag(C, R, false));
  const arc = (C, R, P, dir) => {
    C(8, 9.5, (r, a) => {
      if (r < 3.3 || r > 4.9) return null;
      const deg = (a * 180) / Math.PI;
      return deg < -12 && deg > -168 ? "#f0f0f0" : null;
    });
    if (dir < 0) {
      R(2, 9, 5, 1, "#f0f0f0");
      R(3, 10, 3, 1, "#f0f0f0");
      P(4, 11, "#f0f0f0");
    } else {
      R(9, 9, 5, 1, "#f0f0f0");
      R(10, 10, 3, 1, "#f0f0f0");
      P(11, 11, "#f0f0f0");
    }
  };
  IC2.rotL = pc16(({ C, R, P }) => arc(C, R, P, -1));
  IC2.rotR = pc16(({ C, R, P }) => arc(C, R, P, 1));
  IC2.rotate = pc16(({ C, R, P: _P }) => {
    C(8, 8, (r, a) => {
      if (r < 3.6 || r > 5.2) return null;
      const deg = (a * 180) / Math.PI;
      return deg > -60 || deg < -100 ? "#f0f0f0" : null;
    });
    R(8, 1, 1, 6, "#f0f0f0");
    R(9, 2, 1, 4, "#f0f0f0");
    R(10, 3, 1, 2, "#f0f0f0");
  });
  IC2.close = pc16(({ R }) => {
    for (let k = 0; k < 9; k++) {
      R(3 + k, 3 + k, 2, 2, "#ff5555");
      R(11 - k, 3 + k, 2, 2, "#ff5555");
    }
  });
  IC2.cursor = pc16(({ Gd }) =>
    Gd(
      [
        "w.......",
        "ww......",
        "www.....",
        "wwww....",
        "wwwww...",
        "wwwwww..",
        "wwwwwww.",
        "wwwwwwww",
        "wwwww...",
        "ww.ww...",
        "w...ww..",
        "....ww..",
        ".....ww.",
      ],
      { w: "#ffffff" },
      4,
      1,
    ),
  );
  IC2.pan = pc16(({ R, P }) => {
    const c = "#f0f0f0";
    R(7, 4, 2, 8, c);
    R(4, 7, 8, 2, c);
    P(7, 2, c);
    P(8, 2, c);
    R(6, 3, 4, 1, c);
    R(5, 4, 6, 1, c);
    R(5, 11, 6, 1, c);
    R(6, 12, 4, 1, c);
    P(7, 13, c);
    P(8, 13, c);
    R(4, 5, 1, 6, c);
    R(3, 6, 1, 4, c);
    P(2, 7, c);
    P(2, 8, c);
    R(11, 5, 1, 6, c);
    R(12, 6, 1, 4, c);
    P(13, 7, c);
    P(13, 8, c);
  });
  const flag = (R, P, col, dk) => {
    R(4, 1, 1, 13, "#6b4a2a");
    R(3, 14, 3, 1, "#5a5a5a");
    R(5, 2, 6, 1, col);
    R(5, 3, 7, 1, col);
    R(5, 4, 8, 1, col);
    R(5, 5, 7, 1, col);
    R(5, 6, 6, 1, col);
    P(10, 3, dk);
    P(11, 4, dk);
    P(12, 4, dk);
    P(10, 5, dk);
    P(9, 6, dk);
    R(6, 4, 2, 1, "#ffffff");
  };
  IC2.rally = pc16(({ R, P }) => flag(R, P, "#55e070", "#2a9a40"));
  IC2.rallyc = pc16(({ R, P }) => flag(R, P, "#ffd23c", "#c8962a"));
  const ban = (R, P, col, dk) => {
    R(3, 1, 10, 1, "#8a6a3a");
    R(4, 2, 8, 10, col);
    R(11, 2, 1, 10, dk);
    P(4, 12, col);
    P(5, 12, col);
    P(7, 12, col);
    P(8, 12, col);
    P(10, 12, col);
    P(11, 12, dk);
    R(7, 13, 2, 2, "#6b4a2a");
    R(7, 4, 2, 6, "#f0f0f0");
    R(5, 6, 6, 2, "#f0f0f0");
  };
  IC2.bannerman = pc16(({ R, P }) => ban(R, P, thp(), ths()));
  const HLM = [".iiii.", "iwiiid", "iwiiid", "ii..dd", "i....d"];
  IC2.group = pc16(({ Gd }) => {
    Gd(HLM, MI_IRN, 5, 2);
    Gd(HLM, MI_IRN, 1, 9);
    Gd(HLM, MI_IRN, 9, 9);
  });
  IC2.ungroup = pc16(({ Gd }) => {
    Gd(HLM, MI_IRN, 1, 6);
    Gd(HLM, MI_IRN, 9, 6);
  });
  IC2.plus = pc16(({ R }) => {
    R(7, 3, 2, 10, "#f0f0f0");
    R(3, 7, 10, 2, "#f0f0f0");
  });
  IC2.minus = pc16(({ R }) => R(3, 7, 10, 2, "#f0f0f0"));
  IC2.ff = pc16(({ R }) => {
    for (let y = 3; y <= 12; y++) {
      const w = Math.round(Math.min(y - 3, 12 - y) * 1.0) + 1;
      R(2, y, w, 1, "#f0f0f0");
      R(8, y, w, 1, "#f0f0f0");
    }
  });
  IC2.clock = IC2.drill;
  IC2.crown = pc16(({ R, P }) => {
    R(2, 7, 12, 5, "#ffd23c");
    R(2, 11, 12, 1, "#c8962a");
    for (const x of [2, 7, 12]) {
      R(x, 4, 2, 3, "#ffd23c");
      P(x, 3, "#ffe060");
    }
    P(4, 6, "#ffd23c");
    P(10, 6, "#ffd23c");
    R(4, 9, 2, 1, "#c8282a");
    R(10, 9, 2, 1, "#3a6fd0");
    R(7, 9, 2, 1, "#55e070");
  });
  IC2.agg = pc16(({ Gd, P: _P }) => {
    Gd(SW.sword, { ...SPAL, w: "#ffe0e0", i: "#ff7a6a", d: "#c03a2a" }, 0, 0);
  }, false);
  IC2.def = IC2.shield;
  IC2.hold = pc16(({ Gd }) =>
    Gd(
      [
        "...h..h.....",
        "h..h..h.....",
        "h..h..h..h..",
        "h..h..h..h..",
        "hh.hh.hh.h..",
        "hhhhhhhhhh.h",
        "hhhhhhhhhhhh",
        "hhhhhhhhhhh.",
        "hhhhhhhhhhh.",
        ".hhhhhhhhhh.",
        ".hhhhhhhhh..",
        "..hhhhhhhh..",
        "..hhhhhhh...",
        "...dddddd...",
      ],
      { h: "#e8b88a", d: "#a8744a" },
      2,
      1,
    ),
  );
  IC2.stop = pc16(({ C, R }) => {
    C(8, 8, (r, a, dx, dy) =>
      Math.abs(dx) < 6.4 && Math.abs(dy) < 6.4 && Math.abs(dx) + Math.abs(dy) < 9
        ? Math.abs(dx) + Math.abs(dy) > 7.6 || Math.abs(dx) > 5.6 || Math.abs(dy) > 5.6
          ? "#8a1010"
          : "#e02a2a"
        : null,
    );
    R(4, 7, 8, 2, "#ffffff");
  });
  IC2.work = IC2.tools;
  IC2.bed = pc16(({ R }) => {
    R(1, 7, 4, 3, "#f4f4f4");
    R(1, 7, 4, 1, "#ffffff");
    R(5, 6, 10, 4, "#c8282a");
    R(5, 6, 10, 1, "#e04848");
    R(5, 9, 10, 1, "#9a1a1a");
    R(1, 10, 14, 2, "#a98450");
    R(1, 10, 14, 1, "#c8a060");
    R(1, 12, 2, 2, "#6b4a2a");
    R(13, 12, 2, 2, "#6b4a2a");
  });
  /* the traps and orders of v107, items drawn in pixels */
  IC2.spike = pc16(({ R, P }) => {
    R(1, 13, 14, 2, "#6b4a2a");
    R(1, 13, 14, 1, "#866043");
    for (const [x, h] of [
      [2, 7],
      [6, 10],
      [10, 8],
    ]) {
      R(x, 13 - h, 3, h, "#a6844f");
      R(x + 2, 13 - h, 1, h, "#7a5a34");
      P(x + 1, 12 - h, "#c8a46a");
      P(x + 1, 13 - h, "#d8d8dc");
      P(x, 13 - h, "#b8945f");
    }
  });
  /* tar pool: a barrel of pitch spilling into a black glossy pool */
  /* tar pool: a barrel of pitch spilling into a black glossy pool */
  IC2.tar = pc16(({ R, P, C }) => {
    C(9.5, 12.5, (r, a, dx, dy) =>
      Math.hypot(dx / 6.2, dy / 2.9) > 1 ? null : dy < -1.2 ? "#3a3026" : dy > 1.2 ? "#0e0a07" : "#1a140e",
    );
    R(9, 11, 3, 1, "#7a6a56");
    P(13, 12, "#5a4c3c");
    P(6, 13, "#4a3e30");
    R(1, 2, 5, 9, "#8a6a3a");
    R(1, 2, 1, 9, "#6b4a2a");
    R(5, 2, 1, 9, "#5a3f1c");
    R(3, 2, 1, 9, "#a6844f");
    R(1, 3, 5, 1, "#5c5c62");
    R(1, 8, 5, 1, "#5c5c62");
    R(2, 1, 3, 1, "#1a140e");
    R(5, 1, 2, 1, "#1a140e");
    R(6, 2, 1, 9, "#1a140e");
    P(6, 4, "#4a3e30");
  });
  IC2.net = pc16(({ L, P }) => {
    for (let k = 0; k <= 12; k += 4) {
      L(2 + k, 2, 2, 2 + k, "#c8a46a");
      L(14 - k, 14, 14, 14 - k, "#c8a46a");
      L(2 + k, 14, 2, 14 - k, "#a6844f");
      L(14 - k, 2, 14, 2 + k, "#a6844f");
    }
    for (let y = 2; y <= 14; y += 4) for (let x = 2; x <= 14; x += 4) P(x, y, "#6b4a2a");
    for (const [x, y] of [
      [2, 2],
      [14, 2],
      [2, 14],
      [14, 14],
    ])
      P(x, y, "#8a909c");
  });
  IC2.ammo = pc16(({ C, R, P }) => {
    const ball = (cx, cy) =>
      C(cx, cy, (r, a, dx, dy) =>
        r > 2.9 ? null : dx + dy < -1.2 ? "#b4b4b8" : dx + dy > 1.4 ? "#5c5c62" : "#8a8a90",
      );
    ball(5, 12);
    ball(11, 12);
    ball(8, 7.5);
    R(11, 3, 4, 3, "#8a4a2a");
    R(11, 3, 4, 1, "#a8603a");
    P(12, 2, "#ff9c2a");
    P(13, 1, "#ffd23c");
    P(13, 2, "#ff6a1a");
    P(14, 2, "#ffd23c");
  });
  IC2.move = pc16(({ R, P }) => {
    const c = "#ffd23c",
      d = "#c8962a";
    R(6, 6, 4, 4, "#a6844f");
    R(6, 6, 4, 1, "#c8a46a");
    R(9, 7, 1, 3, "#7a5a34");
    for (const [ax, ay, bx, by] of [
      [7, 1, 2, 4],
      [7, 11, 2, 4],
      [1, 7, 4, 2],
      [11, 7, 4, 2],
    ])
      R(ax, ay, bx, by, c);
    R(6, 2, 4, 1, c);
    R(6, 13, 4, 1, c);
    R(2, 6, 1, 4, c);
    R(13, 6, 1, 4, c);
    P(7, 0, d);
    P(8, 0, d);
    P(7, 15, d);
    P(8, 15, d);
    P(0, 7, d);
    P(0, 8, d);
    P(15, 7, d);
    P(15, 8, d);
  });
  /* ---------- blocks (isometric) ---------- */
  IC2.wood = miShot(
    miBlock((G) => {
      bxc(G, 0.5, 0, 0.5, 1, 1, 1, "#6b5030");
      for (const [x, w] of [
        [0.18, 0.07],
        [0.47, 0.05],
        [0.78, 0.08],
      ]) {
        bxc(G, x, 0.06, 1.0, w, 0.88, 0.006, "#4f3a22");
        bxc(G, 1.0, 0.06, x, 0.006, 0.88, w, "#4f3a22");
      }
      bxc(G, 0.5, 1.0, 0.5, 0.98, 0.006, 0.98, "#b8945f");
      bxc(G, 0.5, 1.004, 0.5, 0.7, 0.006, 0.7, "#9a7a48");
      bxc(G, 0.5, 1.008, 0.5, 0.42, 0.006, 0.42, "#b8945f");
      bxc(G, 0.5, 1.012, 0.5, 0.14, 0.006, 0.14, "#9a7a48");
    }),
  );
  yield;
  const cob = (G, base, sd) => {
    const R = rngf(sd || 91);
    bxc(G, 0.5, 0, 0.5, 1, 1, 1, base || "#7f7f7f");
    for (let k = 0; k < 21; k++) {
      const a = 0.12 + R() * 0.76,
        b = 0.12 + R() * 0.76,
        w = 0.12 + R() * 0.18,
        h = 0.1 + R() * 0.14,
        c = R() < 0.5 ? "#9c9c9c" : "#5c5c5c",
        f = k % 3;
      if (f === 0) bxc(G, a, b - h / 2, 1.0, w, h, 0.006, c);
      else if (f === 1) bxc(G, 1.0, b - h / 2, a, 0.006, h, w, c);
      else bxc(G, a, 1.0, b, w, 0.006, h, c);
    }
  };
  IC2.stone = miShot(miBlock((G) => cob(G)));
  yield;
  IC2.upgrade = miShot(
    miBlock((G) => {
      bxc(G, 0.5, 0, 0.5, 1, 1, 1, "#8f8f8f");
      const m = "#5e5e5e";
      for (const f of [0, 1]) {
        const F = (a, y, w, h) => (f ? bxc(G, 1.0, y, a, 0.006, h, w, m) : bxc(G, a, y, 1.0, w, h, 0.006, m));
        F(0.5, 0.48, 1, 0.04);
        F(0.5, 0.96, 1, 0.04);
        F(0.5, 0.5, 0.04, 0.48);
        F(0.25, 0, 0.04, 0.48);
        F(0.75, 0, 0.04, 0.48);
      }
      bxc(G, 0.5, 1.0, 0.5, 1, 0.006, 0.04, m);
      bxc(G, 0.5, 1.0, 0.5, 0.04, 0.006, 1, m);
      bxc(G, 0.25, 1.0, 0.25, 0.3, 0.008, 0.3, "#a0a0a0");
    }),
  );
  IC2.hammer = IC2.upgrade;
  yield;
  IC2.raise = miOverlay(
    miShot(
      miBlock((G) => {
        bxc(G, 0.5, 0, 0.5, 1, 1, 1, "#866043");
        bxc(G, 0.5, 1.0, 0.5, 1, 0.006, 1, "#5aa036");
        bxc(G, 0.5, 0.8, 0.5, 1.006, 0.2, 1.006, "#5aa036");
        for (const x of [0.15, 0.42, 0.7, 0.9]) {
          bxc(G, x, 0.7, 1.003, 0.08, 0.12, 0.006, "#5aa036");
          bxc(G, 1.003, 0.7, x, 0.006, 0.1, 0.08, "#5aa036");
        }
      }),
    ),
    ["..K..", ".KgK.", "KgggK", "KKgKK", ".KgK.", ".KKK."],
    { K: "#102010", g: "#55ff55" },
    14,
    0,
  );
  IC2.path = miShot(
    miBlock((G) => {
      bxc(G, 0.5, 0, 0.5, 1, 0.94, 1, "#866043");
      bxc(G, 0.5, 0.94, 0.5, 1, 0.006, 1, "#9b7a46");
      const R = rngf(7);
      for (let k = 0; k < 12; k++)
        bxc(G, 0.08 + R() * 0.84, 0.946, 0.08 + R() * 0.84, 0.08, 0.006, 0.08, R() < 0.5 ? "#b0905a" : "#7a5a34");
    }),
  );
  yield;
  IC2.ramp = miShot(
    miBlock((G) => {
      bxc(G, 0.5, 0, 0.5, 1, 0.5, 1, "#7f7f7f");
      bxc(G, 0.5, 0.5, 0.25, 1, 0.5, 0.5, "#8a8a8a");
    }),
  );
  yield;
  IC2.demolish = miShot(
    miBlock((G) => {
      bxc(G, 0.5, 0, 0.5, 1, 1, 1, "#c8282a");
      for (const x of [0.2, 0.6]) bxc(G, x, 0.08, 1.0, 0.04, 0.84, 0.006, "#a01818");
      bxc(G, 0.5, 0.33, 1.0, 1.002, 0.34, 0.008, "#f0f0f0");
      bxc(G, 1.0, 0.33, 0.5, 0.008, 0.34, 1.002, "#f0f0f0");
      for (const x of [0.22, 0.5, 0.78]) {
        bxc(G, x, 0.39, 1.004, 0.16, 0.22, 0.008, "#2a2a2a");
        bxc(G, 1.004, 0.39, x, 0.008, 0.22, 0.16, "#2a2a2a");
      }
      bxc(G, 0.5, 1.0, 0.5, 1, 0.006, 1, "#d6d6d6");
      bxc(G, 0.5, 1.004, 0.5, 0.34, 0.006, 0.34, "#5a5a5a");
      bxc(G, 0.5, 1.0, 0.5, 0.06, 0.12, 0.06, "#3a3a3a");
    }),
  );
  yield;
  IC2.movec = miShot(
    miBlock((G) => {
      cob(G, "#7a7a7a", 33);
      bxc(G, 0.5, 0.72, 0.5, 1.004, 0.28, 1.004, "#b8945f");
      bxc(G, 0.5, 1.0, 0.5, 1, 0.008, 1, "#c8a46a");
      bxc(G, 0.5, 1.006, 0.5, 0.36, 0.008, 0.36, "#9a9aa2");
      for (const x of [0.25, 0.5, 0.75]) {
        bxc(G, x, 0.72, 1.004, 0.02, 0.28, 0.008, "#8a6a3a");
        bxc(G, 1.004, 0.72, x, 0.008, 0.28, 0.02, "#8a6a3a");
      }
    }),
  );
  yield;
  /* ---------- heads ---------- */
  IC2.peasant = miHead("peasant", 0);
  yield;
  IC2.knight = miHead("knight", 0);
  yield;
  IC2.spearman = miHead("spearman", 0);
  yield;
  IC2.archer = miHead("archer", 0);
  yield;
  IC2.captain = miHead("captain", 0);
  yield;
  IC2.bannerman = miHead("bannerman", 0);
  yield;
  IC2.scout = miHead("scout", 0);
  yield;
  IC2.engineer = miHead("engineer", 0);
  yield;
  IC2.envoy = miHead("envoy", 0);
  yield;
  IC2.king = miHead("king", 0);
  yield;
  IC2.guard = miHead("guard", 0);
  yield;
  IC2.skull = miHead("zombie", 1);
  yield;
  IC2.brute = miHead("brute", 1);
  yield;
  IC2.runner = miHead("runner", 1);
  yield;
  /* the war dogs: the whole hound side on (a head alone reads as any beast), legs and harness in the kingdom's colours */
  {
    const D = dogGeo(),
      dg = new THREE.Group();
    dg.add(new THREE.Mesh(D.body, matUI));
    for (const z of DOG.lz)
      for (const x of DOG.legs) {
        const l = new THREE.Mesh(D.leg, matUI);
        l.position.set(x * 0.05, DOG.hip * 0.05, z * 0.05);
        dg.add(l);
      }
    IC2.dog = icoShot(dg, 1.05, 0.3);
  }
  yield;
  /* mercenaries: a hired knight, the gold coin of his pay on the corner */
  IC2.merc = miOverlay(
    miHead("knight", 0),
    [".KKK.", "KyyyK", "KywyK", "KyyyK", "KdddK", ".KKK."],
    { K: "#2a1a04", y: "#f0b820", w: "#fff3a8", d: "#b07a10" },
    14,
    0,
  );
  yield;
  IC2.idle = miOverlay(
    miHead("peasant", 0),
    ["KKKKK", "KzzzK", "KKzKK", "KzKKK", "KzzzK", "KKKKK"],
    { K: "#101018", z: "#ffffff" },
    14,
    0,
  );
  yield;
  /* ---------- buildings: renders of the medieval models ---------- */
  const tr = RS.done ? 1 : 0,
    SZI = { tower: 2, castle: 5 },
    st = (t, m, tier, ex, pr) => {
      const s = {
          type: t,
          t: 0,
          tier: tier == null ? 1 : tier,
          sz: SZI[t] || 1,
          gl: t === "gate" ? 3 : 0,
          tiles: [],
          ...pr,
        },
        w = new THREE.Group();
      w.add(new THREE.Mesh(sGeo(s, m || 0), matV));
      if (ex) ex(w);
      return w;
    };
  const yaw = 0.62,
    pit = 0.36,
    B = (o, p, n) => miShotB(o, yaw, p == null ? pit : p, n);
  yield;
  IC2.wall = B(st("wall", 10, tr), 0.3, 22);
  IC2.tower = B(st("tower", 0, tr), 0.3, 26);
  yield;
  IC2.gate = B(
    st("gate", 0, tr, (w) => {
      gateDoors(w, tr);
    }),
    0.3,
    24,
  );
  yield;
  /* the v107 fortifications, each its own picture: the double gate (four cells, doors twice as wide), the corner tower (a tower of one cell
     where two walls meet), the stairs up a wall, and reinforced stone (the andesite wall with a gold shield mark) */
  IC2.gate2 = B(
    st("gate", 0, tr, (w) => gateDoors(w, tr, 2), { gl: 4 }),
    0.3,
    24,
  );
  yield;
  IC2.tower1 = B(cornerTower(st, tr), 0.32, 26);
  yield;
  IC2.stair = B(wallStairs(st, tr), 0.34, 22);
  yield;
  IC2.reinforce = miOverlay(
    B(st("wall", 10, 1, null, { rf: 1 }), 0.3, 22),
    UPMARK,
    { K: "#2a1a04", g: "#ffd23c" },
    14,
    0,
  );
  yield;
  IC2.district = B(district(st), 0.42);
  yield;
  IC2.barracks = B(st("barracks", 0, tr));
  yield;
  IC2.farm = B(st("farm", 0, 1), 0.62);
  yield;
  IC2.house = B(st("house", 0, 0));
  yield;
  IC2.storage = B(st("storage", 0, 0));
  yield;
  IC2.academy = B(st("academy", 0, 0));
  yield;
  IC2.market = B(st("market", 0, 0));
  yield;
  IC2.forester = B(st("forester", 0, 0));
  yield;
  IC2.guild = B(st("guild", 0, 0));
  yield;
  IC2.observatory = B(st("observatory", 0, 0));
  yield;
  IC2.granary = B(st("granary", 0, 0));
  yield;
  IC2.bell = B(st("bell", 0, 0));
  yield;
  IC2.sanctuary = B(st("sanctuary", 0, 0));
  yield;
  IC2.beacon = B(st("beacon", 0, 0));
  yield;
  IC2.orchard = B(st("orchard", 0, 0));
  yield;
  IC2.port = B(st("port", 0, 0));
  yield;
  IC2.stable = B(st("stable", 0, 0));
  yield;
  IC2.magetower = B(st("magetower", 0, 0));
  yield;
  IC2.lighthouse = B(st("lighthouse", 0, 0));
  yield;
  IC2.sawmill = B(st("sawmill", 0, 0));
  yield;
  IC2.statue = B(st("statue", 0, 0));
  yield;
  IC2.mine = B(st("mine", 0, 0));
  yield;
  IC2.tavern = B(st("tavern", 0, 0));
  yield;
  IC2.mill = B(st("mill", 0, 0));
  yield;
  IC2.well = B(st("well", 0, 0));
  yield;
  IC2.bakery = B(st("bakery", 0, 0));
  yield;
  IC2.fountain = B(st("fountain", 0, 0));
  yield;
  IC2.bench = B(st("bench", 0, 0));
  yield;
  IC2.lamppost = B(st("lamppost", 0, 0));
  yield;
  IC2.hedge = B(st("hedge", 0, 0));
  yield;
  IC2.flowerbed = B(st("flowerbed", 0, 0));
  yield;
  IC2.forge = B(st("forge", 0, 0));
  yield;
  IC2.embassy = B(st("embassy", 0, 0));
  yield;
  IC2.warroom = B(st("warroom", 0, 0));
  yield;
  IC2.sappers = B(st("sappers", 0, 0));
  yield;
  IC2.torch = B(st("torch", 0, 1), 0.3, 22);
  yield;
  IC2.home = B(st("castle", 0, tr), 0.42);
  IC2.castle = IC2.home;
  IC2.keep = B(st("keep", 0, tr));
  yield;
  IC2.ballista = B(
    st("ballista", 0, 1, (w) => {
      const h = new THREE.Mesh(GEO.bh || (GEO.bh = ballHead()), matV);
      h.position.set(0, 0.6, 0);
      h.rotation.y = 0.5;
      w.add(h);
    }),
    0.45,
    24,
  );
  yield;
  IC2.trebuchet = B(
    st("trebuchet", 0, 1, (w) => {
      const a = new THREE.Mesh(GEO.ta || (GEO.ta = trebArm()), matV);
      a.position.set(1, 1.78, 1);
      a.rotation.y = 0.4;
      w.add(a);
    }),
    0.4,
    24,
  );
  yield;
  const door = (t) => (w) => {
    gateDoors(w, t);
  };
  for (const t of [0, 1]) {
    ICT[t].wall = B(st("wall", 10, t), 0.3, 22);
    yield;
    ICT[t].tower = B(st("tower", 0, t), 0.3, 26);
    yield;
    ICT[t].gate = B(st("gate", 0, t, door(t)), 0.3, 24);
    yield;
    ICT[t].barracks = B(st("barracks", 0, t));
    yield;
  }
  ICT[0].path = IC2.path;
  ICT[1].path = miShot(
    miBlock((G) => {
      bxc(G, 0.5, 0, 0.5, 1, 0.9, 1, "#7a7468");
      const R = rngf(11);
      for (let i = 0; i < 3; i++)
        for (let j = 0; j < 3; j++) {
          const c = ["#a9abb3", "#8e9098", "#b8bac2", "#9a9ca4"][(i + j * 2) % 4];
          bxc(G, 0.18 + i * 0.32, 0.9, 0.18 + j * 0.32, 0.28, 0.06 + R() * 0.03, 0.28, c);
        }
    }),
  );
  yield;
  for (const k in IC2) {
    if (IC2[k].__px && IC[k] && (IC[k].__vec || IC[k].__hd)) continue;
    IC[k] = IC2[k];
  }
  /* the v107 buttons had borrowed pictures (the traps took the bastion shield at start-up, traps.js): their own ones win */
  for (const k of [
    "gate2",
    "tower1",
    "stair",
    "reinforce",
    "district",
    "merc",
    "dog",
    "ammo",
    "move",
    "spike",
    "tar",
    "net",
  ])
    if (IC2[k]) IC[k] = IC2[k];
  /* Logistics (suggestion 20) shows the storage */
  if (!IC.logi) IC.logi = IC.storage || IC.tools;
  if (!IC.merc) IC.merc = IC.knight || IC.army;
  if (!IC.district) IC.district = IC.house;
  if (!IC.gate2) IC.gate2 = IC.gate;
  if (!IC.tower1) IC.tower1 = IC.tower;
  if (!IC.stair) IC.stair = IC.ramp || IC.wall;
  if (!IC.reinforce) IC.reinforce = IC.stoneup || IC.tier || IC.wall;
  if (!IC.ammo) IC.ammo = IC.fire || IC.trebuchet || IC.tower;
  if (!IC.tar) IC.tar = IC.spike;
  if (!IC.net) IC.net = IC.spike;
  if (!IC.move) IC.move = IC.rotate || IC.demolish;
}
function mcIcons() {
  for (const _ of mcIconsSteps());
}

/* a research only changes a few icons: redraw just those (tier: the stone-able buildings, units: the soldier heads) */
export let icoPart = function icoPart(kind, i) {
  if (!ICR) icoInit();
  i = i | 0;
  const set = (k, v) => {
    if (v) IC[k] = v;
  };
  let J;
  if (kind === "tier") {
    const tr = RS.done ? 1 : 0,
      SZI = { tower: 2, castle: 5 },
      st = (t, m, tier, ex) => {
        const s = { type: t, t: 0, tier, sz: SZI[t] || 1, gl: t === "gate" ? 3 : 0, tiles: [] },
          w = new THREE.Group();
        w.add(new THREE.Mesh(sGeo(s, m || 0), matV));
        if (ex) ex(w);
        return w;
      },
      B = (o, p, n) => miShotB(o, 0.62, p == null ? 0.36 : p, n);
    J = [
      () => set("wall", B(st("wall", 10, tr), 0.3, 22)),
      () => set("tower", B(st("tower", 0, tr), 0.3, 26)),
      () =>
        set(
          "gate",
          B(
            st("gate", 0, tr, (w) => {
              gateDoors(w, tr);
            }),
            0.3,
            24,
          ),
        ),
      () => set("barracks", B(st("barracks", 0, tr))),
      () => {
        set("home", B(st("castle", 0, tr), 0.42));
        IC.castle = IC.home;
      },
      () => set("keep", B(st("keep", 0, tr))),
    ];
  } else
    J = ["knight", "spearman", "archer", "captain", "bannerman", "scout", "engineer", "envoy", "king", "guard"].map(
      (k) => () => set(k, miHead(k, 0)),
    );
  /* one icon per task so the redraw never holds a frame for long */
  if (i < J.length) {
    J[i]();
    if (i + 1 < J.length)
      setTimeout(() => {
        try {
          icoPart(kind, i + 1);
        } catch {
          /* One optional icon can fail without blocking the remaining refreshes. */
        }
      }, 20);
  }
};

export function setIcoPartHandler(handler) {
  icoPart = handler;
}

export function* initializePixelIcons() {
  MI_ISO = [Math.PI / 4, 0.58];

  /* every later 3D-icon refresh (research done, new kingdom colour) re-applies the Minecraft set */
  {
    const _i3 = icons3D;
    setIcons3DHandler(function () {
      try {
        _i3();
      } catch {
        /* Continue with the Minecraft icon refresh if the previous refresh fails. */
      }
      try {
        mcIcons();
      } catch (e) {
        console.error("mcIcons", e);
      }
    });
  }

  try {
    yield* mcIconsSteps();
  } catch (e) {
    console.error("mcIcons", e);
  }

  /* three.js draws every object's UUID from Math.random: whatever builds meshes must use the real random, never the shared co-op stream
     (otherwise a cached geometry on one machine and a fresh one on the other would split the two simulations) */
  {
    const viz = (f) =>
      function () {
        const m = Math.random;
        Math.random = REALR;
        try {
          return f.apply(this, arguments);
        } finally {
          Math.random = m;
        }
      };
    setAddStructHandler(viz(addStruct));
    setBuildStructMeshHandler(viz(buildStructMesh));
    if (typeof mcCorpse === "function") setMcCorpseHandler(viz(mcCorpse));
    setBuild3DHandler(viz(build3D));
    setIcons3DHandler(viz(icons3D));
    icoPart = viz(icoPart);
    if (typeof addStairs === "function") setAddStairsHandler(viz(addStairs));
  }
}
