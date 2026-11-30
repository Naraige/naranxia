export const rulesState = {
  GST: { k: {}, g: 0, w: 0, s: 0, f: 0, lost: 0 },
};

const BSZ_CASTLE = 20;
export const TW = 2250,
  TH = 1250,
  TS = 40,
  W = TW * TS,
  H = TH * TS,
  N = TW * TH;

/* the body radius r (px) is 1.6 times the old one (v101): the units are drawn 1.75 times bigger (a player of 1.8 blocks), so they stand and fight
   one body apart; the reach of a melee blow is rng + r from the middle, the speeds and the ranged ranges are in tiles per second and tiles and stay */
export const T = {
  cannon: { r: 14, hp: 180, spd: 62, dmg: 45, rng: 640, cdt: 5.5, col: "#4a4a50" },
  peasant: { r: 8, hp: 30, spd: 120, col: "#d9a65a" },
  knight: { r: 16, hp: 130, spd: 110, dmg: 16, rng: 19, cdt: 0.8, col: "#4a7bd8" },
  archer: { r: 10, hp: 45, spd: 100, dmg: 9, rng: 160, cdt: 1, col: "#4caf50" },
  zombie: { r: 10, hp: 55, spd: 150, dmg: 7, rng: 10, cdt: 1.1, col: "#7fae5a" },
  bannerman: { r: 10, hp: 85, spd: 104, dmg: 5, rng: 16, cdt: 1.2, col: "#e8c040" },
  captain: { r: 14, hp: 230, spd: 108, dmg: 22, rng: 20, cdt: 0.85, col: "#f0b830" },
  runner: { r: 8, hp: 34, spd: 215, dmg: 5, rng: 10, cdt: 0.8, col: "#c8785a" },
  husk: { r: 6, hp: 24, spd: 158, dmg: 3, rng: 9, cdt: 1, col: "#9ab87a" },
  brute: { r: 18, hp: 430, spd: 112, dmg: 26, rng: 15, cdt: 1.5, col: "#5f8a4a" },
  king: { r: 18, hp: 950, spd: 100, dmg: 44, rng: 23, cdt: 0.9, col: "#3f6fd0" },
  guard: { r: 14, hp: 340, spd: 100, dmg: 26, rng: 37, cdt: 1.1, col: "#3f6fd0" },
};

export const C = {
  cannon: { g: 200, w: 80, s: 60, f: 40 },
  peasant: { g: 60, f: 25 },
  knight: { g: 150, s: 30, f: 40 },
  archer: { g: 120, w: 30, f: 30 },
  bannerman: { g: 110, w: 40, f: 35 },
  captain: { g: 220, s: 60, f: 60 },
  king: { g: 450, s: 120, f: 90 },
  guard: { g: 120, s: 20, f: 30 },
  wall: { w: 12 },
  gate: { w: 25 },
  gate2: { w: 40 },
  tower: { w: 50 },
  tower1: { w: 30 },
  barracks: { w: 100 },
  upgrade: { s: 200, w: 100 },
  ballista: { w: 100, s: 80 },
  trebuchet: { w: 160, s: 220 },
  raise: {},
  dig: {},
  ramp: {},
  demolish: {},
  tier: {},
  path: { w: 3 },
};

export const TRAIN = {
    cannon: 30,
    peasant: 9,
    knight: 22,
    archer: 16,
    bannerman: 20,
    captain: 32,
    king: 40,
    guard: 18,
  },
  BT = { barracks: 40, wall: 8, gate: 14, tower: 34, ballista: 24, trebuchet: 46 },
  SZ = { trebuchet: 2 },
  /* footprint, in tiles per side, of the block-built buildings (one tile = 4 blocks; see rendering/models/voxel-buildings.js); the others keep 2 */
  BSZ = {
    castle: 20,
    house: 12,
    farm: 16,
    storage: 16,
    barracks: 24,
    academy: 20,
    market: 20,
    forester: 16,
    guild: 20,
    observatory: 16,
    granary: 16,
    bell: 12,
    sanctuary: 20,
    beacon: 12,
    orchard: 20,
    port: 12,
    stable: 12,
    magetower: 8,
    lighthouse: 8,
    sawmill: 12,
    statue: 8,
    mine: 12,
    tavern: 12,
    mill: 12,
    well: 6,
    bakery: 10,
    fountain: 6,
    bench: 4,
    lamppost: 4,
    hedge: 4,
    flowerbed: 4,
    embassy: 20,
    warroom: 20,
    sappers: 16,
    forge: 24,
  },
  /* the castle: its side in tiles and the offset of its corner from its centre tile */
  CSZ = BSZ_CASTLE,
  CHALF = BSZ_CASTLE >> 1,
  GCAP = { wall: 1, gate: 2, tower: 3 },
  /* reach of a garrison: times the archer's range (3 tiles). The buildings are block-built since v97 (a tower 8 tiles wide, the castle 20):
     the old reach (wall 7, tower 11 tiles from the middle) looked like nothing beside them (the King, #100: "x3"). Now 18 and 27 tiles: x2.5 */
  /* x1.25 more reach for every unit and garrison (the King, v106, #247) */
  GRNG = { wall: 7.5, gate: 7.5, tower: 11 },
  GTOP = { wall: 5, gate: 8, tower: 11 },
  /* the fortifications are laid on a grid of FCELL tiles, the scale of the block-built buildings: a wall piece is one cell (the free tiles of it),
     the tower of the build menu 2 x 2 cells (the camps raise towers of one cell), a gate 2 or 3 cells long and one cell thick with a passage
     FCELL tiles wide in its middle (the double gate, suggestion 110: 4 cells, a passage of 2), a keep 2 x 2 cells. FSZ: their side in tiles */
  FCELL = 4,
  FSZ = { wall: FCELL, tower: 2 * FCELL, keep: 2 * FCELL };
export const bsz = (type) => BSZ[type] || FSZ[type] || 2;
/* the corner of the grid cell a tile lies in */
export const fcell = (v) => v - (((v % FCELL) + FCELL) % FCELL);
/* is the tile (x, y) of a gate one of its posts (the ends beside the passage, solid for everybody)? */
export const gatePass = (o) => ((o.gl || 2) >= 4 ? 2 * FCELL : FCELL);
export const gatePost = (o, x, y) => {
  const a = o.ax ? y - o.ty : x - o.tx,
    w = gatePass(o),
    p = ((o.gl || 2) * FCELL - w) >> 1;
  return a < p || a >= p + w;
};
/* the sides of a footprint in tiles, along x and along y (a gate is longer than it is thick) */
export const footW = (s) => (s.type === "gate" ? (s.ax ? 1 : s.gl || 2) * FCELL : s.sz);
export const footD = (s) => (s.type === "gate" ? (s.ax ? s.gl || 2 : 1) * FCELL : s.sz);
/* one wall piece in five carries a fire basket: it lights the night (gameplay/lighting.js) and shows it (rendering/structures.js) */
export const lampWall = (s) => s.type === "wall" && ((s.tx >> 2) + (s.ty >> 2) * 3) % 5 === 0;
/* how far the point (x, y) is from the edge of a structure (negative inside a small one): the footprint of a block-built building or of a
   fortification (a square, the rectangle of a gate), the old circle (rad) for the one-tile pieces. With 20-tile sides a circle would leave
   the corners of a building out of reach */
export const edgeDist = (s, x, y) => {
  if (s.gate) {
    const l = ((s.gl || 2) * FCELL * TS) / 2,
      t = (FCELL * TS) / 2;
    return Math.hypot(Math.max(0, Math.abs(x - s.x) - (s.ax ? t : l)), Math.max(0, Math.abs(y - s.y) - (s.ax ? l : t)));
  }
  if (s.sz >= 3) {
    const h = (s.sz * TS) / 2;
    return Math.hypot(Math.max(0, Math.abs(x - s.x) - h), Math.max(0, Math.abs(y - s.y) - h));
  }
  return Math.hypot(x - s.x, y - s.y) - (s.rad || 20);
};
/* the largest half-diagonal a structure can have, for searches that start from structure centres */
export const SRMAX = 12 * 1.42 * TS;

export const CWOOD = {
    wall: { w: 12 },
    gate: { w: 25 },
    gate2: { w: 40 },
    tower1: { w: 30 },
    tower: { w: 50 },
    barracks: { w: 100 },
    path: { w: 3 },
  },
  CSTONE = {
    wall: { s: 30 },
    gate: { w: 30, s: 40 },
    gate2: { w: 48, s: 64 },
    tower1: { w: 50, s: 75 },
    tower: { w: 80, s: 120 },
    barracks: { w: 70, s: 90 },
    path: { s: 2 },
  },
  RS = { done: false, on: false, t: 0 },
  RT_TIME = 45,
  UPC = {
    barracks: { s: 70 },
    wall: { s: 30 },
    gate: { s: 70 },
    tower: { s: 140, w: 20 },
    castle: { s: 300, w: 100 },
    house: { s: 40 },
    farm: { s: 20 },
    storage: { s: 40 },
    academy: { s: 80 },
    market: { s: 60 },
    forester: { s: 30 },
    guild: { s: 60 },
  },
  SH = { wall: 400, tower: 520, gate: 360, barracks: 700, castle: 3000, ballista: 260, trebuchet: 420 },
  /* playtest #251: three woodcutters brought 48 wood a minute while a house costs 50 and a barracks 100; wood and stone per load
     raised (were 8 and 7) and a cut shortened (was 4.5 s) */
  GET = { g: 10, w: 12, s: 9 },
  CODE = { g: 4, w: 2, s: 3 },
  WORK = 3.5;

/* what one load brings to a depot (suggestions 7 and 20): Logistics makes it half as big again, a storage takes a sixth more (the short trip
   is its point) */
export const loadOf = (j, dep) => GET[j] * (RS2.done.logi ? 1.5 : 1) * (dep && dep.type === "storage" ? 1.15 : 1);

export const RS2 = {
    on: null,
    t: 0,
    ch: {},
    done: {
      iron: false,
      plate: false,
      drill: false,
      steel: false,
      mail: false,
      tools: false,
      logi: false,
      harvest: false,
      fletch: false,
      fire: false,
      bastion: false,
      oil: false,
      era: false,
    },
  },
  RT2 = {
    iron: 40,
    plate: 50,
    drill: 35,
    steel: 60,
    mail: 70,
    tools: 30,
    /* Logistics (suggestion 20): a load is half as big again */
    logi: 35,
    harvest: 40,
    fletch: 45,
    fire: 50,
    bastion: 60,
    oil: 55,
    era: 70,
  },
  RN2 = {
    iron: "Iron weapons",
    plate: "Plate armor",
    drill: "Drill training",
    steel: "Steel weapons",
    mail: "Chain mail",
    tools: "Better tools",
    logi: "Logistics",
    harvest: "Crop rotation",
    fletch: "Fletching",
    fire: "Fire arrows",
    bastion: "Bastion walls",
    oil: "Boiling oil",
    era: "Iron age",
  },
  RPRE = { steel: "iron", mail: "plate", fire: "fletch", bastion: "masonry", oil: "bastion", era: "steel" },
  /* exclusive branches: choosing one forbids the other (choice kept in RS2.ch, absent in old saves; a save that already has both keeps both). Iron age opens after either steel or chain mail. */
  RXOR = [
    ["steel", "mail"],
    ["fire", "oil"],
    ["harvest", "tools"],
  ],
  RALT = { era: "mail" };
export const rxPair = (k) => RXOR.findIndex((p) => p.includes(k));
/* the research that locks k out, or null */
export function rxLock(k) {
  const i = rxPair(k);
  if (i < 0) return null;
  const o = RXOR[i][0] === k ? RXOR[i][1] : RXOR[i][0],
    c = RS2.ch && RS2.ch[i];
  if (c && c !== k) return c;
  return RS2.done[o] || RS2.on === o ? o : null;
}
export function rxPre(k) {
  const q = RPRE[k];
  if (!q) return true;
  if (q === "masonry") return !!RS.done;
  return !!(RS2.done[q] || (RALT[k] && RS2.done[RALT[k]]));
}
export const ROTT = new Set([
    "barracks",
    "farm",
    "storage",
    "house",
    "academy",
    "market",
    "forester",
    "guild",
    "observatory",
    "granary",
    "bell",
    "sanctuary",
    "beacon",
    "orchard",
    "port",
    "stable",
    "magetower",
    "lighthouse",
    "sawmill",
    "statue",
    "mine",
    "tavern",
    "mill",
    "well",
    "bakery",
    "fountain",
    "bench",
    "lamppost",
    "hedge",
    "flowerbed",
    "forge",
    "embassy",
    "warroom",
    "sappers",
    "tower",
    "keep",
    "castle",
  ]),
  DIR4 = [
    [0, 1],
    [1, 0],
    [0, -1],
    [-1, 0],
  ];

export const FOOD0 = 150,
  FARMT = 6,
  FARMY = 6,
  POPBASE = 18,
  POPHOUSE = 6,
  POPMAX = 120,
  RALLY = [null, null],
  RALLYC = [null, null],
  RANKN = ["", "Veteran", "Elite", "Champion"];
export const LH = new WeakMap();
/* war dogs trained together by one order of the barracks */
export const DOGPACK = 3;
/* damage multiplier of a spearman against big targets (brute, wave boss) */
export const SPEAR_BIG = 1.6;

export function initializeRules() {
  /* cinematic state (declared early: reset() touches it) */

  Object.assign(T, {
    bomber: { r: 11, hp: 90, spd: 120, dmg: 4, rng: 10, cdt: 1.2, col: "#a08a3a" },
    acid: { r: 10, hp: 60, spd: 135, dmg: 6, rng: 115, cdt: 2.4, col: "#9ac23a" },
    miner: { r: 10, hp: 120, spd: 140, dmg: 10, rng: 10, cdt: 1.1, col: "#8a6a4a" },
  });

  Object.assign(C, {
    storage: { w: 40 },
    ramp: {},
    farm: { w: 60 },
    iron: { g: 200, s: 60 },
    plate: { g: 260, s: 120 },
    drill: { g: 180, w: 80 },
  });
  Object.assign(CWOOD, { farm: { w: 60 }, storage: { w: 40 } });
  Object.assign(CSTONE, { farm: { w: 50, s: 20 }, storage: { w: 30, s: 15 } });
  Object.assign(BT, { farm: 26, storage: 20 });
  Object.assign(SH, { farm: 260, storage: 300 });

  Object.assign(C, {
    steel: { g: 320, s: 120 },
    mail: { g: 380, s: 160 },
    tools: { g: 100, w: 120 },
    logi: { g: 120, w: 80 },
    harvest: { g: 150, w: 100 },
    fletch: { g: 200, w: 120 },
    fire: { g: 260, w: 160 },
    bastion: { g: 300, s: 200 },
    oil: { g: 320, s: 180 },
    era: { g: 450, s: 250, w: 150 },
    spike: { g: 10, w: 15 },
    tar: { w: 10, g: 5 },
    net: { w: 12, g: 4 },
    house: { w: 50 },
    rally: {},
    rallyc: {},
    repair: {},
    academy: { g: 80, w: 120 },
  });
  Object.assign(CWOOD, { house: { w: 50 }, academy: { g: 80, w: 120 } });
  Object.assign(CSTONE, { house: { w: 40, s: 20 }, academy: { g: 80, w: 80, s: 40 } });
  Object.assign(BT, { house: 22, academy: 40 });
  Object.assign(SH, { house: 280, academy: 420 });

  Object.assign(C, { market: { w: 120 }, torch: { w: 10 } });
  Object.assign(BT, { market: 30, torch: 6 });
  Object.assign(SH, { market: 320, torch: 90 });

  Object.assign(C, { forester: { w: 45 }, guild: { w: 90, g: 40 } });
  Object.assign(BT, { forester: 20, guild: 32 });
  Object.assign(SH, { forester: 260, guild: 420 });

  /* last-bastion buildings: observatory sees far, granary +4 population, bell = nearby troops attack 15% faster, sanctuary heals nearby troops */
  Object.assign(C, {
    observatory: { w: 60, s: 80 },
    granary: { w: 70, s: 20 },
    bell: { w: 50, g: 30 },
    sanctuary: { s: 90, g: 60 },
  });
  Object.assign(BT, { observatory: 30, granary: 22, bell: 18, sanctuary: 36 });
  Object.assign(SH, { observatory: 380, granary: 300, bell: 240, sanctuary: 360 });
  /* watch beacon: wide light at night and a far view; orchard: a trickle of food without a peasant */
  Object.assign(C, { beacon: { w: 40, s: 60 }, orchard: { w: 60 } });
  Object.assign(BT, { beacon: 20, orchard: 24 });
  Object.assign(SH, { beacon: 280, orchard: 200 });
  /* fishing port (#90): food from the coast without a peasant, more than an orchard; it must stand by the water */
  Object.assign(C, { port: { w: 80 } });
  Object.assign(BT, { port: 24 });
  Object.assign(SH, { port: 240 });
  /* #135 mill, #136 tavern, #137 mine, #139 statue of the King */
  Object.assign(C, { mill: { w: 90, s: 20 }, tavern: { w: 100 }, mine: { w: 80, g: 40 }, statue: { s: 120, g: 80 } });
  Object.assign(BT, { mill: 26, tavern: 26, mine: 28, statue: 30 });
  Object.assign(SH, { mill: 260, tavern: 260, mine: 300, statue: 400 });
  /* suggestions 136, 137: the well and the bakery */
  Object.assign(C, { well: { s: 40, w: 20 }, bakery: { w: 70, s: 40 } });
  Object.assign(BT, { well: 16, bakery: 24 });
  Object.assign(SH, { well: 180, bakery: 240 });
  /* suggestions 151, 152, 154: the fountain and the small decorations (the street lamp lights the road) */
  Object.assign(C, {
    fountain: { s: 60 },
    bench: { w: 8 },
    lamppost: { w: 6, s: 4 },
    hedge: { w: 4 },
    flowerbed: { w: 4 },
  });
  Object.assign(BT, { fountain: 14, bench: 4, lamppost: 4, hedge: 3, flowerbed: 3 });
  Object.assign(SH, { fountain: 160, bench: 40, lamppost: 40, hedge: 30, flowerbed: 30 });
  /* #182 sawmill, #178 lighthouse, #176 mage tower */
  Object.assign(C, { sawmill: { w: 60, s: 30 }, lighthouse: { s: 140, w: 40 }, magetower: { s: 160, g: 120 } });
  Object.assign(BT, { sawmill: 24, lighthouse: 34, magetower: 36 });
  Object.assign(SH, { sawmill: 240, lighthouse: 320, magetower: 340 });
  /* #121 #132 the stable: the King rides, knights are made riders */
  C.stable = { w: 120, g: 80 };
  BT.stable = 30;
  SH.stable = 300;
  /* forge: troops +8% damage; embassy: tribute and caravans +50%; war room: training 15% faster; sappers: nearby buildings repair themselves */
  Object.assign(C, {
    forge: { s: 100, g: 80 },
    embassy: { w: 80, g: 100 },
    warroom: { w: 90, s: 60, g: 60 },
    sappers: { w: 70, s: 40 },
  });
  Object.assign(BT, { forge: 36, embassy: 32, warroom: 34, sappers: 24 });
  Object.assign(SH, { forge: 380, embassy: 320, warroom: 340, sappers: 260 });

  /* new units: scout (fast, far-seeing, trained at barracks), engineer (no weapon, repairs buildings fast) */
  Object.assign(T, {
    scout: { r: 5, hp: 40, spd: 155, dmg: 5, rng: 17, cdt: 1.2, col: "#7fb0a0" },
    engineer: { r: 5, hp: 50, spd: 110, dmg: 2, rng: 12, cdt: 1.6, col: "#d8b04a" },
    envoy: { r: 5, hp: 45, spd: 120, dmg: 1, rng: 10, cdt: 2, col: "#d9d2c0" },
  });
  /* spearman: cheap line holder (barracks, from the start). Reach 36 against the knight's 14: he strikes over a front rank; SPEAR_BIG against brutes and bosses; no stone in his cost */
  Object.assign(T, { spearman: { r: 11, hp: 85, spd: 108, dmg: 11, rng: 48, cdt: 1, col: "#5a8fd0" } });
  Object.assign(C, { spearman: { g: 90, w: 30, f: 25 } });
  Object.assign(TRAIN, { spearman: 15 });
  Object.assign(C, { scout: { g: 40, f: 20 }, engineer: { g: 70, w: 40, s: 20 }, envoy: { g: 80, f: 20 } });
  Object.assign(TRAIN, { scout: 10, engineer: 14, envoy: 12 });
  /* war dogs (suggestion 57): trained at the barracks in packs of three (one queue item, DOGPACK units, DOGPACK of population);
     fast, fragile biters, cheap in gold, no wood or stone */
  Object.assign(T, { dog: { r: 6, hp: 42, spd: 165, dmg: 7, rng: 12, cdt: 0.7, col: "#a07a50" } });
  Object.assign(C, { dog: { g: 75, f: 45 } });
  Object.assign(TRAIN, { dog: 14 });

  Object.assign(C, { movec: { g: 100, w: 150 }, rotate: {} });
  Object.assign(SZ, { keep: FSZ.keep });
  Object.assign(SH, { keep: 2400 });
  Object.assign(BT, { keep: 30 });
  Object.assign(GCAP, { keep: 12, tower: 4 });
  Object.assign(GRNG, { keep: 13 });
  Object.assign(GTOP, { keep: 15 });
  UPC.keep = { s: 360, w: 80 };
  /* the buildings are 12 to 24 tiles wide since the block buildings and the horde is thousands strong: they fell in a moment (the King,
     v105: "les bâtiments sont beaucoup trop faibles pour la taille et le nombre de zombies"). Three times the life for the buildings,
     twice for the fortifications and the siege engines, half as much again for the castle and the keep (#238) */
  for (const k in SH)
    SH[k] = Math.round(
      SH[k] *
        (k === "castle" || k === "keep"
          ? 1.5
          : k === "wall" || k === "tower" || k === "gate" || k === "ballista" || k === "trebuchet" || k === "torch"
            ? 2
            : 3),
    );
}

/* rival kingdoms (rebel camps) founded per world: the King removed them (v101, #51); UI hides what needs a camp */
export const AIK_N = 0;

/* the King's experience for levels 2 to 7 (gameplay/king-skills.js); here so the menus can read a level without the King's module */
export const KXL = [0, 25, 70, 140, 240, 360, 500];
export const kxLv = (x) => {
  let l = 1;
  for (let i = 1; i < KXL.length; i++) if ((x | 0) >= KXL[i]) l = i + 1;
  return l;
};

/* the King's rampart is built by construction.js, which hands its builder here at start: king-skills.js calls it without importing it */
export const skillHooks = { rampart: () => 0 };
