import {
  bed,
  breast,
  cart,
  chimney,
  doorway,
  dormer,
  dummy,
  fenceCells,
  fenceLine,
  fenceRect,
  flowers,
  gabled,
  goods,
  hall,
  logPile,
  logWalls,
  model,
  palette,
  path,
  plankWalls,
  plinth,
  porch,
  rect,
  shrub,
  smallTree,
  spruce,
  stair,
  stoneWalls,
  well,
  windows,
} from "../voxel-kit.js";

/* ---- homes and the working buildings of the village: houses (three looks), farm, storehouse, granary, forester's lodge, orchard ---- */

/* look 0: a cottage under a long roof, a gabled bay over the door, a chimney breast on the east gable, a fenced front garden */
function cottage(P) {
  const vb = model(12, 20, 12),
    T = P.t,
    main = rect(1, 3, 9, 8),
    bay = rect(4, 8, 6, 10),
    M = hall(vb, P, {
      r: main,
      axis: "x",
      roof: false,
      gps: { south: [1, 4, 6, 9], north: [1, 4, 6, 9], east: [3, 8], west: [3, 5, 8] },
      ups: { south: [1, 4, 6, 9], north: [1, 4, 6, 9], east: [3, 8], west: [3, 5, 8] },
      gbrace: { north: [0, 2] },
      ubrace: { north: [1] },
    }),
    B = hall(vb, P, {
      r: bay,
      axis: "z",
      roof: false,
      feet: false,
      gps: { south: [4, 6] },
      ups: { south: [4, 6] },
      skip: { north: true },
    });
  gabled(vb, P, rect(4, 6, 6, 10), B.top, { alongX: false, prof: [1, 1, 2], finAt: "hi", crest: false });
  gabled(vb, P, main, M.top, { alongX: true, win: 2 });
  /* the door in the bay, windows either side */
  doorway(vb, P, "south", B.g("south"), 5, 1, { frame: T ? "polished_andesite" : false });
  vb.add(4, 3, 11, "lantern[hanging=true]");
  windows(
    vb,
    P,
    "south",
    M.g("south"),
    [
      [2, 2],
      [7, 2],
    ],
    2,
    2,
    T ? { sill: true, shutter: true } : { box: ["red", "yellow"] },
  );
  windows(
    vb,
    P,
    "north",
    M.g("north"),
    [
      [2, 2],
      [7, 2],
    ],
    2,
    2,
    T ? { sill: true } : {},
  );
  windows(vb, P, "west", M.g("west"), [[6, 2]], 2, 2, T ? { sill: true } : { box: "pink" });
  if (T) {
    windows(
      vb,
      P,
      "south",
      M.u("south"),
      [
        [2, 2],
        [7, 2],
      ],
      M.uy + 1,
      2,
      { box: ["red", "white"] },
    );
    windows(vb, P, "south", B.u("south"), [5], B.uy + 1, 2, { box: "yellow" });
    windows(
      vb,
      P,
      "north",
      M.u("north"),
      [
        [2, 2],
        [7, 2],
      ],
      M.uy + 1,
      2,
      {},
    );
    windows(vb, P, "west", M.u("west"), [4, [6, 2]], M.uy + 1, 2, {});
  }
  dormer(vb, P, "north", 5, 3, M.top + 1);
  breast(vb, P, "east", 10, 5, 6, 0, M.ridge + 1, { sh: M.top - 2 });
  /* the garden */
  path(vb, [[5, 11]], P.paving);
  fenceCells(
    vb,
    P.fence,
    [0, 1, 2, 3, 7, 8, 9, 10, 11].map((x) => [x, 11]),
  );
  vb.set(4, 0, 11, P.post).set(6, 0, 11, P.post).set(4, 1, 11, "lantern").set(6, 1, 11, "pot_red");
  bed(vb, 1, 9, 3, 10, ["flower_red", "grass_tuft", "flower_yellow", null, "flower_white", "shrub"]);
  bed(vb, 7, 9, 9, 10, ["shrub_pink", null, "flower_blue", "grass_tuft", null]);
  vb.add(11, 0, 8, "barrel").add(11, 0, 9, "barrel").add(11, 1, 8, "sacks");
  vb.add(0, 0, 9, "bench[facing=east]");
  shrub(vb, 0, 4);
  shrub(vb, 0, 6, "white");
  return vb.model();
}

/* look 1: a town house, its gable to the street. In stone the upper floor jetties out over the ground floor on three sides */
function townHouse(P) {
  const vb = model(12, 21, 12),
    T = P.t,
    Hh = hall(vb, P, {
      r: rect(2, 2, 9, 8),
      jet: { south: 1, east: 1, west: 1 },
      axis: "z",
      gps: { south: [2, 4, 6, 9], north: [2, 5, 9], east: [2, 5, 8], west: [2, 5, 8] },
      gbrace: { north: true, east: [0], west: [0] },
      ups: { south: [1, 4, 7, 10], north: [1, 4, 7, 10], east: [2, 6, 9], west: [2, 6, 9] },
      ubrace: { south: [1], north: true },
      roof: { prof: [1, 1, 2, 2, 2], win: 3 },
    }),
    gs = Hh.g("south");
  /* ground floor: the door between two posts, a small window and a large one */
  doorway(vb, P, "south", gs, 5, 1, { lantern: true, frame: T ? "polished_andesite" : false });
  windows(vb, P, "south", gs, [[7, 2]], 2, 2, T ? { sill: true } : { box: "red" });
  windows(vb, P, "south", gs, [3], 2, 2, T ? { sill: true } : {});
  windows(vb, P, "west", Hh.g("west"), [[6, 2]], 2, 2, T ? { sill: true } : { box: "yellow" });
  windows(vb, P, "east", Hh.g("east"), [[6, 2]], 2, 2, T ? { sill: true } : {});
  if (T) {
    /* the jettied floor */
    windows(
      vb,
      P,
      "south",
      Hh.u("south"),
      [
        [2, 2],
        [8, 2],
      ],
      Hh.uy + 1,
      2,
      { box: ["red", "yellow"] },
    );
    windows(vb, P, "west", Hh.u("west"), [4, [7, 2]], Hh.uy + 1, 2, { box: "pink" });
    windows(vb, P, "east", Hh.u("east"), [4, [7, 2]], Hh.uy + 1, 2, {});
    vb.set(5, Hh.uy, 9, "shield_red[facing=south]").set(6, Hh.uy, 9, "shield_blue[facing=south]");
    dormer(vb, P, "east", 5, 9, 10);
    dormer(vb, P, "west", 5, 2, 10);
    chimney(vb, P, 7, 3, 12, 17);
  } else {
    dormer(vb, P, "east", 5, 8, 5);
    chimney(vb, P, 7, 3, 7, 11);
  }
  /* the street */
  path(
    vb,
    [3, 4, 5, 6, 7, 8].flatMap((x) => [
      [x, 10],
      [x, 11],
    ]),
    P.paving,
  );
  vb.set(4, 3, gs + 1, "hanging_sign[facing=south]");
  vb.add(9, 0, 10, "barrel").add(10, 0, 9, "crate").add(10, 0, 10, "barrel").add(10, 1, 10, "sacks");
  vb.add(2, 0, 10, "pot_red").add(1, 0, 10, "bench[facing=east]");
  shrub(vb, 0, 4, "yellow");
  shrub(vb, 0, 6);
  flowers(vb, 0, 5, "red");
  bed(vb, 10, 3, 11, 6, ["grass_tuft", null, "flower_white", null, null]);
  fenceLine(vb, P.fence, 0, 8, 0, 9);
  return vb.model();
}

/* look 2: a long house with a low kitchen wing in front, the door in their corner under a porch, a well and a kitchen garden in the yard */
function wingHouse(P) {
  const vb = model(12, 20, 12),
    T = P.t,
    main = rect(1, 1, 10, 6),
    wing = rect(6, 6, 10, 10),
    M = hall(vb, P, {
      r: main,
      axis: "x",
      roof: false,
      gps: { south: [1, 4, 6, 10], north: [1, 4, 7, 10], east: [1, 4, 6], west: [1, 4, 6] },
      ups: { south: [1, 4, 7, 10], north: [1, 4, 7, 10], east: [1, 4, 6], west: [1, 4, 6] },
      gbrace: { north: [1] },
      ubrace: { north: [1], south: [1] },
    }),
    Wg = hall(vb, P, {
      r: wing,
      axis: "z",
      up: 0,
      roof: false,
      feet: false,
      skip: { north: true },
      gps: { south: [6, 8, 10], east: [6, 8, 10], west: [6, 8, 10] },
    });
  gabled(vb, P, rect(6, T ? 7 : 4, 10, 10), Wg.top, {
    alongX: false,
    prof: [1],
    finAt: "hi",
    crest: false,
    win: 1,
    winH: 1,
  });
  gabled(vb, P, main, M.top, { alongX: true, win: 2 });
  /* the door in the corner, under a porch */
  doorway(vb, P, "south", M.g("south"), 3, 1, {});
  porch(vb, P, "south", 6, 3, 1, { d: 2, hw: 1, h: 3 });
  windows(vb, P, "south", Wg.g("south"), [7, 9], 2, 2, T ? { sill: true, shutter: true } : { box: "red" });
  windows(vb, P, "east", Wg.g("east"), [7, 9], 2, 2, T ? { sill: true } : {});
  windows(vb, P, "west", Wg.g("west"), [[8, 2]], 2, 2, T ? { sill: true } : { box: "yellow" });
  windows(
    vb,
    P,
    "north",
    M.g("north"),
    [
      [2, 2],
      [5, 2],
      [8, 2],
    ],
    2,
    2,
    T ? { sill: true } : {},
  );
  windows(vb, P, "west", M.g("west"), [[2, 2]], 2, 2, T ? { sill: true } : {});
  windows(vb, P, "east", M.g("east"), [[2, 2]], 2, 2, T ? { sill: true } : {});
  if (T) {
    windows(
      vb,
      P,
      "south",
      M.u("south"),
      [
        [2, 2],
        [8, 2],
      ],
      M.uy + 1,
      2,
      { box: ["red", "white"] },
    );
    windows(
      vb,
      P,
      "north",
      M.u("north"),
      [
        [2, 2],
        [8, 2],
      ],
      M.uy + 1,
      2,
      {},
    );
    windows(vb, P, "west", M.u("west"), [[2, 2]], M.uy + 1, 2, { box: "pink" });
    windows(vb, P, "east", M.u("east"), [[2, 2]], M.uy + 1, 2, {});
  }
  chimney(vb, P, 8, 2, M.top + 2, M.ridge + 1);
  dormer(vb, P, "north", 3, 1, M.top + 1);
  dormer(vb, P, "south", 3, 6, M.top + 1);
  /* the yard: well, vegetables, a fence */
  well(vb, P, 1, 9);
  path(
    vb,
    [
      [3, 7],
      [3, 8],
      [3, 9],
      [4, 9],
      [4, 10],
      [4, 11],
    ],
    P.paving,
  );
  for (const [x, c] of [
    [0, "cabbage"],
    [1, "carrot"],
    [2, "wheat"],
  ])
    vb.add(x, 0, 11, `crop_${c}`);
  vb.add(5, 0, 9, "barrel").add(5, 0, 10, "pot_yellow").add(5, 0, 11, "sacks");
  bed(vb, 11, 6, 11, 10, ["shrub", null, "flower_white", "grass_tuft"]);
  bed(vb, 0, 7, 0, 7, ["shrub_pink"]);
  return vb.model();
}

const HOUSE_STONE = ["red", "slate", "blue"];
export function house(t, look) {
  const v = (look | 0) % 3;
  const P = palette(t, t ? HOUSE_STONE[v] : v === 1 ? undefined : "thatch");
  return [cottage, townHouse, wingHouse][v](P);
}

/* the farm: a barn under a gambrel roof with a hay loft and a hoist, a cart shed under the same slope, fenced fields with a scarecrow, a pen with a hen house */
export function farm(t, sea = 1) {
  const P = palette(t, "thatch"),
    vb = model(16, 14, 16),
    T = P.t,
    barn = rect(1, 1, 8, 8),
    ps = { south: [3, 6], north: [3, 6], east: [4, 5], west: [4, 5] };
  plinth(vb, P, barn);
  if (T) {
    stoneWalls(vb, P, barn, 1, 3);
    plankWalls(vb, P, barn, 4, 5, { ps });
  } else plankWalls(vb, P, barn, 1, 5, { rail: 3, ps });
  gabled(vb, P, barn, 5, {
    alongX: false,
    prof: [2, 2, 1, 1],
    gable: (u, v, far) => {
      const a = Math.abs(u);
      if (v < 2) return null;
      if (v === 4) return P.bx;
      if (a === 1.5) return P.post;
      return a < 1 && v < 4 ? (far ? "hay_block" : P.pane) : P.plank;
    },
  });
  /* the barn doors, the hoist over them */
  doorway(vb, P, "south", 8, 4, 1, { wide: true, arch: true, frame: true, step: false });
  vb.set(4, 8, 9, P.bz).set(4, 8, 10, P.bz).set(4, 7, 10, "chain").set(4, 6, 10, "chain").set(4, 5, 10, "hay_block");
  windows(vb, P, "west", 1, [3, 6], 2, 1, T ? { sill: true } : {});
  vb.set(3, 3, 9, "sconce[facing=south]").set(6, 3, 9, "sconce[facing=south]");
  /* the cart shed: the roof of the barn runs on down over it */
  vb.shed({ x0: 10, x1: 13, z0: 1, z1: 8, y: 1, dir: "east", m: P.roof, t: P.trim });
  for (const z of [1, 4, 8]) vb.box(12, 0, z, 12, 1, z, P.fence);
  vb.set(10, 0, 2, "hay_block").set(10, 1, 2, "hay_block").set(11, 0, 2, "hay_block").set(10, 0, 3, "hay_block");
  cart(vb, P, 9, 5, "sacks");
  vb.set(10, 0, 7, "barrel").set(11, 0, 7, "sacks");
  /* the fields */
  fenceRect(vb, P.fence, 0, 10, 9, 15, 0, (x, z) => z === 10 && (x === 4 || x === 5));
  for (let x = 1; x <= 8; x++)
    for (let z = 11; z <= 14; z++)
      vb.set(
        x,
        0,
        z,
        x === 5
          ? "path"
          : /* the fields by season (suggestion 143): young greens in spring, ripe in summer, sheaves in autumn, bare earth in winter */
            BUILD_LOOK.fields !== 1 || sea === 1
            ? x < 5
              ? "crop_wheat"
              : z < 13
                ? "crop_cabbage"
                : "crop_carrot"
            : sea === 0
              ? "crop_cabbage"
              : sea === 2
                ? (x + z) % 3
                  ? "crop_wheat"
                  : "hay_block"
                : "path",
      );
  dummy(vb, P, 2, 12);
  path(
    vb,
    [
      [4, 9],
      [5, 9],
      [4, 10],
      [5, 10],
      [6, 9],
      [7, 9],
      [8, 9],
      [9, 9],
      [10, 9],
    ],
    "path",
  );
  vb.add(1, 0, 9, "hay_block").add(2, 0, 9, "hay_block").add(1, 1, 9, "hay_block").add(3, 0, 9, "basket_yellow");
  /* the pen: a trough, straw, a hen house on legs */
  fenceRect(vb, P.fence, 11, 10, 15, 15, 0, (x, z) => z === 10 && x === 13);
  vb.set(12, 0, 11, "water_low").set(12, 0, 12, "water_low").set(14, 0, 11, "hay_block");
  for (const [x, z] of [
    [13, 13],
    [14, 13],
    [13, 14],
    [14, 14],
  ])
    vb.set(x, 0, z, P.fence).set(x, 1, z, P.plank);
  for (const z of [13, 14]) vb.set(13, 2, z, stair(P.roof.st, "east")).set(14, 2, z, stair(P.roof.st, "west"));
  vb.set(12, 0, 14, "ladder[facing=west]");
  vb.add(14, 0, 9, "hay_block").add(15, 0, 9, "hay_block").add(15, 1, 9, "hay_block").add(13, 0, 9, "barrel");
  return vb.model();
}

/* the storehouse: a long warehouse, a loading gable with a hoist over its great door, a dock stacked with goods, a lean-to full of barrels */
export function storage(t, lv = 3) {
  const P = palette(t, "slate"),
    vb = model(16, 22, 16),
    T = P.t,
    main = rect(1, 3, 12, 10),
    M = hall(vb, P, {
      r: main,
      axis: "x",
      roof: false,
      gh: 4,
      jet: { south: 1 },
      gps: { south: [1, 4, 5, 8, 9, 12], north: [1, 4, 7, 9, 12], east: [3, 6, 10], west: [3, 6, 10] },
      ups: { south: [1, 4, 5, 8, 9, 12], north: [1, 5, 8, 12], east: [3, 7, 11], west: [3, 7, 11] },
      gbrace: { north: [0, 3] },
      ubrace: { north: [0, 2] },
    }),
    zf = M.r1.z1;
  /* the loading gable, then the long roof */
  gabled(vb, P, rect(5, 7, 8, zf), M.top, {
    alongX: false,
    prof: [1, 1, 2],
    finAt: "hi",
    crest: false,
    gable: (u, v) => {
      const a = Math.abs(u);
      if (v < 1) return null;
      return v === 3 ? P.bx : a === 1.5 ? P.post : P.plank;
    },
  });
  gabled(vb, P, M.r1, M.top, { alongX: true, prof: [1, 1, 2, 2, 2], win: 3 });
  vb.set(6, M.top + 3, zf + 1, P.bz)
    .set(6, M.top + 3, zf + 2, P.bz)
    .set(6, M.top + 2, zf + 2, "chain")
    .set(6, M.top + 1, zf + 2, "chain")
    .set(6, M.top, zf + 2, "crate");
  /* the great door and the dock */
  doorway(vb, P, "south", M.g("south"), 6, 1, {
    wide: true,
    arch: true,
    frame: T ? "polished_andesite" : false,
    step: false,
  });
  windows(
    vb,
    P,
    "south",
    M.g("south"),
    [
      [2, 2],
      [10, 2],
    ],
    2,
    2,
    T ? { sill: true, shutter: true } : {},
  );
  windows(
    vb,
    P,
    "north",
    M.g("north"),
    [
      [5, 2],
      [10, 2],
    ],
    3,
    1,
    {},
  );
  windows(vb, P, "west", M.g("west"), [[7, 2]], 2, 2, T ? { sill: true } : {});
  if (T) {
    windows(
      vb,
      P,
      "south",
      M.u("south"),
      [
        [2, 2],
        [10, 2],
      ],
      M.uy + 1,
      2,
      { shutter: false },
    );
    windows(
      vb,
      P,
      "north",
      M.u("north"),
      [
        [2, 2],
        [6, 2],
        [9, 2],
      ],
      M.uy + 1,
      2,
      {},
    );
    windows(
      vb,
      P,
      "west",
      M.u("west"),
      [
        [4, 2],
        [8, 2],
      ],
      M.uy + 1,
      2,
      {},
    );
    windows(
      vb,
      P,
      "east",
      M.u("east"),
      [
        [4, 2],
        [8, 2],
      ],
      M.uy + 1,
      2,
      {},
    );
  }
  vb.box(4, 0, 11, 9, 0, 13, P.plank);
  vb.set(6, 0, 14, stair(P.wst, "north")).set(7, 0, 14, stair(P.wst, "north"));
  goods(vb, 4, 12, 5, 13, 1, ["crate", "barrel", "crate"]);
  goods(vb, 8, 12, 9, 13, 1, ["sacks", "crate", "barrel"]);
  vb.set(5, 3, 11, "lantern[hanging=true]").set(8, 3, 11, "lantern[hanging=true]");
  /* the lean-to against the east gable */
  vb.shed({ x0: 13, x1: 15, z0: 4, z1: 9, y: 2, dir: "east", m: P.roof, t: P.trim });
  for (const z of [4, 9]) vb.box(15, 0, z, 15, 1, z, P.fence);
  goods(vb, 13, 5, 14, 8, 0, ["barrel", "barrel", "crate", "sacks"]);
  /* the yard */
  cart(vb, P, 0, 12, "crate");
  logPile(vb, 11, 12, 4, "x", "spruce_log");
  vb.add(1, 0, 11, "barrel").add(2, 0, 11, "barrel").add(1, 1, 11, "barrel").add(3, 0, 11, "crate");
  vb.add(13, 0, 14, "crate").add(14, 0, 14, "crate").add(13, 1, 14, "sacks").add(15, 0, 13, "barrel");
  /* look 1, the King's 5B (suggestion 142): the yard fills with the stock of the kingdom, level 0 to 3 (rendering/models/structures.js) */
  if (BUILD_LOOK.storage === 1) {
    if (lv >= 1) vb.add(4, 0, 15, "sacks").add(5, 0, 15, "sacks").add(8, 0, 15, "heap_stone");
    if (lv >= 2) {
      logPile(vb, 11, 10, 4, "x", "spruce_log");
      vb.add(6, 0, 15, "sacks").add(9, 0, 15, "heap_stone").add(10, 0, 15, "heap_coal");
    }
    if (lv >= 3) {
      vb.box(0, 0, 14, 2, 1, 15, "stone_bricks").set(0, 2, 15, "stone_bricks").set(1, 2, 14, "smooth_stone");
      vb.add(5, 1, 15, "sacks");
      goods(vb, 13, 11, 15, 12, 0, ["crate", "barrel", "crate"]);
    }
  }
  return vb.model();
}

/* the granary: a windmill on a round base with a gallery, its four sails to the south, and a grain loft raised on staddle stones out of reach of the rats */
export function granary(t) {
  const P = palette(t, "thatch"),
    vb = model(16, 22, 16),
    T = P.t,
    cx = 5.5,
    cz = 6.5,
    low = T ? P.wall : ["cobblestone", "cobblestone", "andesite", "mossy_cobblestone"],
    upw = T ? ["plaster", "plaster", "plaster", "plaster_dark"] : "spruce_planks";
  /* the tower: a wide base, a gallery on brackets, a slimmer shaft, a cap */
  for (let y = 0; y <= 5; y++) vb.disc(cx, cz, 3.5, y, y === 0 ? P.base : low);
  vb.disc(cx, cz, 3.5, 3, P.quoin, 2.45);
  vb.disc(cx, cz, 4.6, 5, P.wsl + "[type=top]", 3.5);
  for (let z = 1; z <= 11; z++)
    for (let x = 0; x <= 10; x++) {
      const d = (x + 0.5 - cx) ** 2 + (z + 0.5 - cz) ** 2;
      if (d <= 4.6 * 4.6 && d > 3.75 * 3.75) vb.set(x, 6, z, P.fence);
    }
  for (let y = 6; y <= 12; y++) vb.disc(cx, cz, 2.6, y, upw);
  for (const y of [6, 12]) vb.disc(cx, cz, 2.6, y, P.post, 1.55);
  vb.cone(cx, cz, 2.6, 13, P.roof, 1, 1, true, P.trim, P.fence);
  /* door and windows */
  vb.set(5, 1, 9, `${P.door}_door[facing=south,half=lower]`).set(5, 2, 9, `${P.door}_door[facing=south,half=upper]`);
  vb.set(5, 0, 10, stair(P.sst, "north"));
  vb.set(8, 2, 6, "window[north=true,south=true]").set(2, 2, 6, "window[north=true,south=true]");
  vb.set(7, 9, 6, "window[north=true,south=true]")
    .set(3, 9, 6, "window[north=true,south=true]")
    .set(5, 9, 4, "window[east=true,west=true]");
  /* the wind shaft and the four sails */
  vb.set(5, 11, 9, `${P.wood}_log[axis=z]`)
    .set(5, 11, 10, `${P.wood}_log[axis=z]`)
    .set(5, 11, 11, `${P.wood}_log[axis=z]`);
  /* with the turning sails (suggestion 138) they are a mesh of their own (rendering/ambient.js) */
  if (BUILD_LOOK.millfx !== 1)
    for (let i = 1; i <= 5; i++) {
      vb.set(5, 11 + i, 11, "sail[facing=south]").set(5, 11 - i, 11, "sail[facing=south]");
      vb.set(5 + i, 11, 11, "sail_h[facing=south]").set(5 - i, 11, 11, "sail_h[facing=south]");
    }
  /* the grain loft on staddle stones */
  const loft = rect(10, 3, 14, 8);
  for (const x of [10, 12, 14]) for (const z of [3, 6, 8]) vb.set(x, 0, z, P.wallb);
  vb.box(10, 1, 3, 14, 1, 8, P.plank);
  const L = hall(vb, P, {
    r: loft,
    y: 1,
    plinth: false,
    gh: 2,
    up: 0,
    ground: "frame",
    axis: "z",
    gps: { south: [10, 12, 14], north: [10, 12, 14], east: [3, 6, 8], west: [3, 6, 8] },
    roof: { prof: [1, 1, 2], crest: false },
  });
  vb.set(11, 2, L.g("south"), `${P.door}_door[facing=south,half=lower]`).set(
    11,
    3,
    L.g("south"),
    `${P.door}_door[facing=south,half=upper]`,
  );
  vb.set(11, 1, 9, stair(P.wst, "north")).set(11, 0, 10, stair(P.wst, "north"));
  windows(vb, P, "south", L.g("south"), [13], 3, 1, {});
  windows(vb, P, "east", L.g("east"), [[4, 2]], 3, 1, {});
  /* the yard: sacks, a millstone, a cart of grain, sheaves */
  vb.add(9, 0, 10, "millstone[facing=east]").add(1, 0, 10, "sacks").add(2, 0, 11, "sacks").add(1, 1, 10, "sacks");
  cart(vb, P, 11, 12, "sacks");
  vb.add(1, 0, 13, "hay_block").add(2, 0, 13, "hay_block").add(1, 1, 13, "hay_block").add(3, 0, 14, "barrel");
  path(
    vb,
    [
      [5, 11],
      [5, 12],
      [5, 13],
      [6, 13],
      [7, 13],
      [8, 13],
      [9, 13],
      [5, 14],
      [5, 15],
    ],
    P.paving,
  );
  for (const [x, z] of [
    [7, 15],
    [8, 15],
    [9, 15],
    [8, 14],
  ])
    vb.add(x, 0, z, "crop_wheat");
  bed(vb, 0, 1, 1, 3, ["grass_tuft", null, "flower_yellow", null]);
  return vb.model();
}

/* the forester's lodge: a cabin of crossed logs with a fieldstone chimney and a porch, a wood shed, a saw horse, stumps, piles and tall trees */
export function forester(t) {
  const P = palette(t, "green"),
    vb = model(16, 16, 16),
    lg = P.t ? "dark_oak_log" : "spruce_log",
    cab = rect(2, 3, 8, 8);
  plinth(vb, P, cab, 0, { feet: false });
  logWalls(vb, P, cab, 1, 4, lg);
  gabled(vb, P, cab, 4, { alongX: true, gable: (u, v) => (v >= 1 ? `${lg}[axis=z]` : null), end: 2, under: false });
  doorway(vb, P, "south", 8, 5, 1, { frame: false });
  porch(vb, P, "south", 8, 5, 1, { d: 2, hw: 1, h: 3 });
  windows(vb, P, "south", 8, [3, 7], 2, 1, { box: "white" });
  windows(vb, P, "north", 3, [4, 6], 2, 1, {});
  breast(vb, P, "west", 0, 5, 6, 0, 11, { block: ["cobblestone", "andesite", "mossy_cobblestone", "stone"], sh: 3 });
  /* the wood shed */
  vb.shed({ x0: 12, x1: 14, z0: 2, z1: 8, y: 2, dir: "east", m: P.roof, t: P.trim });
  for (const z of [2, 5, 8]) vb.box(14, 0, z, 14, 1, z, P.fence);
  for (const z of [2, 8]) vb.box(12, 0, z, 12, 3, z, P.fence);
  vb.box(12, 0, 3, 13, 1, 4, "oak_log[axis=x]")
    .box(12, 0, 6, 13, 0, 7, "birch_log[axis=x]")
    .set(12, 1, 6, "birch_log[axis=x]");
  vb.set(12, 2, 3, "oak_log[axis=x]");
  /* the saw horse, the chopping block, the piles */
  vb.set(5, 0, 12, P.fence).set(8, 0, 12, P.fence).box(4, 1, 12, 9, 1, 12, "stripped_oak_log[axis=x]");
  vb.set(2, 0, 12, "oak_log").set(1, 0, 14, "spruce_log").set(3, 0, 15, "oak_log");
  logPile(vb, 5, 14, 4, "x", "oak_log");
  logPile(vb, 11, 10, 3, "z", "birch_log");
  path(
    vb,
    [
      [5, 11],
      [5, 12],
      [5, 13],
    ],
    "path",
  );
  spruce(vb, 13, 13, 0, 5);
  spruce(vb, 11, 2, 0, 7);
  smallTree(vb, 2, 0, 0, 3);
  shrub(vb, 0, 10);
  shrub(vb, 9, 10, "white");
  bed(vb, 0, 11, 1, 13, ["fern", null, "grass_tuft", null, null]);
  return vb.model();
}

/* the fishing port (#90): a fisher's hut on a plank quay, a jetty on posts running out of its front, barrels, sacks and a lantern */
export function port(t) {
  const P = palette(t, "blue"),
    vb = model(12, 10, 12),
    hut = rect(1, 1, 7, 5),
    ps = { south: [3, 5], north: [3, 5], east: [3], west: [3] };
  vb.box(0, 0, 0, 11, 0, 7, P.plank);
  plinth(vb, P, hut);
  plankWalls(vb, P, hut, 1, 4, { ps });
  gabled(vb, P, hut, 4, { alongX: true });
  doorway(vb, P, "south", 5, 4, 1, { frame: true, step: false });
  windows(vb, P, "south", 5, [2, 6], 2, 1, {});
  /* the jetty */
  vb.box(3, 0, 8, 6, 0, 11, P.plank);
  for (const [x, z] of [
    [3, 8],
    [6, 8],
    [3, 11],
    [6, 11],
  ])
    vb.box(x, 0, z, x, 2, z, P.post);
  vb.set(6, 3, 11, "lantern");
  /* the catch and the gear on the quay */
  vb.set(9, 1, 2, "barrel").set(10, 1, 2, "barrel").set(9, 1, 3, "sacks").set(9, 2, 2, "barrel");
  vb.set(9, 1, 6, "hay_block").set(10, 1, 6, "basket_yellow");
  for (const z of [1, 4, 7]) vb.box(11, 1, z, 11, 2, z, P.fence);
  return vb.model();
}

/* the mill (#135): a watermill, since the granary already is the windmill: a mill house, its wheel in a trough at the east side, sacks */
export function mill(t) {
  const P = palette(t, "red"),
    vb = model(12, 10, 12),
    hut = rect(1, 2, 7, 7),
    ps = { south: [3, 5], north: [3, 5], east: [4], west: [4] };
  plinth(vb, P, hut);
  plankWalls(vb, P, hut, 1, 4, { ps });
  gabled(vb, P, hut, 4, { alongX: false });
  doorway(vb, P, "south", 7, 4, 1, { frame: true, step: false });
  windows(vb, P, "south", 7, [2, 6], 2, 1, {});
  /* the trough and the wheel */
  vb.box(9, 0, 1, 10, 0, 9, "water_low");
  if (BUILD_LOOK.millfx !== 1)
    for (const [y, z] of [
      [1, 4],
      [1, 5],
      [2, 3],
      [2, 6],
      [3, 4],
      [3, 5],
      [2, 4],
      [2, 5],
    ])
      vb.set(9, y, z, "wheel");
  vb.box(8, 2, 4, 8, 2, 5, P.post);
  vb.set(2, 1, 9, "sacks").set(3, 1, 9, "sacks").set(2, 2, 9, "sacks").set(5, 1, 9, "barrel");
  return vb.model();
}

/* the tavern (#136): a long house with its tables in front, barrels at the gable, lanterns at the door */
export function tavern(t) {
  const P = palette(t, "red"),
    vb = model(12, 10, 12),
    hut = rect(1, 1, 10, 6),
    ps = { south: [3, 5, 8], north: [3, 5, 8], east: [3], west: [3] };
  plinth(vb, P, hut);
  plankWalls(vb, P, hut, 1, 4, { ps });
  gabled(vb, P, hut, 4, { alongX: true });
  doorway(vb, P, "south", 6, 5, 1, { wide: true, frame: true, step: false });
  windows(vb, P, "south", 6, [2, 8], 2, 1, {});
  vb.set(4, 3, 7, "lantern").set(7, 3, 7, "lantern");
  for (const x of [2, 8])
    vb.set(x, 0, 9, "table")
      .set(x - 1, 0, 9, "stool")
      .set(x + 1, 0, 9, "stool")
      .set(x, 0, 10, "stool");
  vb.set(11, 0, 2, "barrel").set(11, 0, 3, "barrel").set(11, 1, 2, "barrel").set(5, 0, 10, "barrel");
  /* look 1 (suggestion 146): the sign over the door, lanterns on posts round the terrace, a brazier lit for the evening */
  if (BUILD_LOOK.tavern === 1) {
    vb.set(6, 4, 7, "hanging_sign[facing=south]");
    for (const [x, z] of [
      [0, 8],
      [10, 8],
      [0, 11],
      [10, 11],
    ])
      vb.box(x, 0, z, x, 1, z, P.fence).set(x, 2, z, "lantern");
    vb.set(5, 0, 9, "brazier");
  }
  return vb.model();
}

/* the mine (#137): a timbered mouth in a block of rock, the spoil beside it, a cart of ore */
export function mine(t) {
  if (BUILD_LOOK.mine === 2) return mine2(t);
  if (BUILD_LOOK.mine === 1) return mine1(t);
  const P = palette(t, "slate"),
    vb = model(12, 10, 12);
  vb.box(2, 0, 1, 9, 4, 6, "cobblestone")
    .box(3, 5, 2, 8, 5, 5, "cobblestone")
    .box(4, 6, 3, 7, 6, 4, "mossy_cobblestone");
  /* the mouth, shored with timber */
  vb.box(5, 0, 5, 6, 2, 6, 0);
  for (const x of [4, 7]) vb.box(x, 0, 6, x, 3, 6, P.post);
  vb.box(4, 3, 6, 7, 3, 6, P.bx);
  vb.set(4, 2, 7, "lantern");
  vb.box(5, 0, 7, 6, 0, 10, "path");
  vb.set(9, 0, 8, "cobblestone").set(10, 0, 8, "cobblestone").set(9, 1, 8, "cobblestone").set(9, 0, 9, "cobblestone");
  cart(vb, P, 2, 9, "sacks");
  return vb.model();
}

/* looks put on the board of the review pass (#250): 0 the old one, 1 the new one; the King chose 4B 5B (new mine and sawmill), then 1A 2A for
   the well and the bakery (look 0), 1B 2B for the fountain and the decorations (look 1), 1A 2B 3A 4A 5B for the academy, the tavern (lit,
   look 1), the statue, the mine and the storage (its yard fills with the stock, look 1) */
export const BUILD_LOOK = {
  statue: 0,
  mine: 1,
  sawmill: 1,
  well: 0,
  bakery: 0,
  fountain: 1,
  decor: 1,
  tavern: 1,
  storage: 1,
  academy: 0,
  pose: 0,
  millfx: 1,
  forgefx: 1,
  boats: 1,
  fields: 1,
  falcon: 1,
};

/* the statue of the King (#139): a stone figure on a stepped plinth, a crown of gold, his sword raised */
export function statue(t) {
  if (BUILD_LOOK.statue === 1) return statue1(t);
  const P = palette(t, "slate"),
    vb = model(8, 12, 8);
  void P;
  vb.box(1, 0, 1, 6, 0, 6, "stone_bricks")
    .box(2, 1, 2, 5, 1, 5, "stone_bricks")
    .box(3, 2, 3, 4, 2, 4, "polished_andesite");
  vb.box(3, 3, 3, 4, 4, 4, "stone").box(3, 5, 3, 4, 6, 4, "polished_andesite").box(3, 7, 3, 4, 7, 4, "stone");
  vb.box(3, 8, 3, 4, 8, 4, "gold_block");
  /* the arms: one at his side, one lifting the sword; with the pose of his main talent (suggestion 250, BUILD_LOOK.pose) the builder
     holds a hammer across, the scholar an open book in both hands */
  const pose = BUILD_LOOK.pose | 0;
  if (pose === 2) {
    vb.set(2, 6, 4, "stone").set(5, 6, 4, "stone").set(2, 6, 5, "stone").set(5, 6, 5, "stone");
    vb.set(3, 6, 5, "kingdom_tile").set(4, 6, 5, "calcite");
  } else if (pose === 1) {
    vb.set(2, 6, 3, "stone").set(2, 5, 3, "stone").set(5, 6, 4, "stone").set(5, 6, 5, "stone");
    vb.box(5, 5, 6, 5, 7, 6, "spruce_log").box(4, 8, 6, 6, 8, 6, "polished_andesite");
  } else {
    vb.set(2, 6, 3, "stone").set(2, 5, 3, "stone").set(5, 6, 4, "stone").set(5, 7, 4, "stone");
    vb.box(5, 8, 4, 5, 10, 4, "iron_bars[east=true,west=true]");
  }
  for (const [x, z] of [
    [1, 1],
    [6, 1],
    [1, 6],
    [6, 6],
  ])
    vb.set(x, 1, z, "lantern");
  return vb.model();
}

/* the statue, new look (#250): the King in white stone in the proportions of his men (legs, body, arms, head), his cloak in the
   colours of the kingdom, a gold crown and belt, the sword held up high; a plinth of three steps with lanterns at its corners */
function statue1(t) {
  void t;
  const vb = model(8, 20, 8),
    W = "calcite";
  vb.box(0, 0, 0, 7, 0, 7, "stone_bricks").box(1, 1, 1, 6, 1, 6, "polished_andesite");
  vb.box(1, 1, 6, 6, 1, 6, "gold_block");
  /* his men's proportions: legs two wide, the body four, the head a cube as wide as the body */
  vb.box(2, 2, 3, 3, 5, 4, "smooth_stone").box(4, 2, 3, 5, 5, 4, "smooth_stone");
  vb.box(2, 6, 3, 5, 9, 4, W).box(2, 6, 3, 5, 6, 4, "gold_block");
  vb.box(2, 10, 2, 5, 13, 5, W);
  /* the eyes and the beard carved in the face */
  vb.set(3, 12, 5, "polished_andesite").set(4, 12, 5, "polished_andesite").box(3, 10, 5, 4, 10, 5, "smooth_stone");
  /* the crown: a ring of gold round the top of the head, points at its corners */
  for (let x = 2; x <= 5; x++) vb.set(x, 14, 2, "gold_block").set(x, 14, 5, "gold_block");
  vb.box(2, 14, 3, 2, 14, 4, "gold_block").box(5, 14, 3, 5, 14, 4, "gold_block");
  for (const [x, z] of [
    [2, 2],
    [5, 2],
    [2, 5],
    [5, 5],
  ])
    vb.set(x, 15, z, "gold_block");
  /* the cloak at his back, in his colours */
  vb.box(2, 3, 2, 5, 9, 2, "kingdom_tile");
  /* one arm down, the other raised with the sword */
  vb.box(1, 6, 3, 1, 9, 4, W).box(6, 9, 3, 6, 12, 4, W);
  vb.set(6, 13, 4, "gold_block").set(6, 13, 3, "gold_block");
  vb.box(6, 14, 4, 6, 18, 4, "iron_bars[north=true,south=true]");
  for (const [x, z] of [
    [0, 0],
    [7, 0],
    [0, 7],
    [7, 7],
  ])
    vb.set(x, 1, z, "lantern");
  return vb.model();
}

/* the quarry, look 2 (suggestion 141): a pit cut in steps into the rock, a crane of timber over it, blocks waiting on a sledge */
function mine2(t) {
  const P = palette(t, "slate"),
    vb = model(12, 8, 12);
  vb.box(0, 0, 0, 11, 3, 11, "stone");
  vb.box(2, 3, 2, 9, 3, 9, 0).box(3, 2, 3, 8, 2, 8, 0).box(4, 1, 4, 7, 1, 7, 0).box(5, 0, 5, 6, 0, 6, "gravel");
  vb.box(2, 3, 9, 9, 3, 9, "andesite").box(3, 2, 8, 8, 2, 8, "andesite");
  /* the crane */
  vb.box(10, 4, 1, 10, 7, 1, P.post)
    .box(6, 7, 1, 10, 7, 1, P.bx)
    .box(6, 5, 1, 6, 6, 1, "chain")
    .set(6, 4, 1, "stone_bricks");
  /* blocks on a sledge, a heap of stone on the rim */
  vb.box(1, 4, 9, 2, 4, 10, P.plank)
    .set(1, 5, 9, "stone_bricks")
    .set(2, 5, 10, "stone_bricks")
    .set(1, 5, 10, "smooth_stone");
  vb.set(9, 4, 10, "lantern").set(3, 4, 1, "heap_stone").set(4, 4, 1, "heap_stone");
  return vb.model();
}

/* the mine, new look (#250): the same rock with a wooden head frame and its wheel over the mouth, rails of planks out of it,
   a heap of spoil with gold glinting in it */
function mine1(t) {
  const P = palette(t, "slate"),
    vb = model(12, 12, 12);
  vb.box(1, 0, 1, 10, 3, 6, "cobblestone")
    .box(2, 4, 1, 9, 5, 5, "cobblestone")
    .box(3, 6, 2, 8, 6, 4, "mossy_cobblestone")
    .box(4, 7, 2, 6, 7, 3, "andesite");
  vb.box(4, 0, 6, 7, 2, 6, 0).box(5, 0, 5, 6, 1, 5, 0);
  /* the head frame: two legs, a beam, the wheel */
  for (const x of [3, 8]) vb.box(x, 0, 7, x, 5, 7, P.post);
  vb.box(3, 3, 7, 8, 3, 7, P.bx).box(3, 6, 7, 8, 6, 7, P.bx);
  vb.set(5, 7, 7, "wheel").set(6, 7, 7, "wheel").set(5, 8, 7, "wheel").set(6, 8, 7, "wheel");
  vb.box(5, 4, 7, 6, 5, 7, "chain");
  vb.set(3, 2, 8, "lantern").set(8, 2, 8, "lantern");
  /* the rails and a cart of ore */
  vb.box(5, 0, 7, 6, 0, 11, P.plank);
  cart(vb, P, 1, 9, "sacks");
  /* the spoil heap, gold in it */
  vb.box(9, 0, 8, 11, 0, 10, "gravel").box(9, 1, 9, 10, 1, 10, "gravel").set(11, 1, 9, "gravel");
  vb.set(10, 1, 8, "gold_block").set(9, 2, 10, "gold_block");
  return vb.model();
}

/* the sawmill (#182): an open shed over the saw bench, logs waiting on one side, planks stacked on the other */
export function sawmill(t) {
  if (BUILD_LOOK.sawmill === 1) return sawmill1(t);
  const P = palette(t, "red"),
    vb = model(12, 10, 12);
  vb.box(1, 0, 2, 8, 0, 7, P.plank);
  for (const [x, z] of [
    [1, 2],
    [8, 2],
    [1, 7],
    [8, 7],
  ])
    vb.box(x, 1, z, x, 4, z, P.post);
  gabled(vb, P, rect(1, 2, 8, 7), 4, { alongX: true });
  vb.box(3, 1, 4, 6, 1, 5, P.bx)
    .set(4, 2, 4, "iron_bars[east=true,west=true]")
    .set(5, 2, 4, "iron_bars[east=true,west=true]");
  vb.box(10, 0, 2, 11, 0, 6, "spruce_log").box(10, 1, 3, 11, 1, 5, "spruce_log").set(10, 2, 4, "spruce_log");
  vb.box(2, 0, 9, 5, 0, 10, P.plank).box(2, 1, 9, 4, 1, 10, P.plank);
  return vb.model();
}

/* the sawmill, new look (#250): plank walls on two sides, a round saw blade turning in its bench with a log on it, a water wheel
   driving it from the side, logs waiting under a lean-to, planks stacked by the road */
function sawmill1(t) {
  const P = palette(t, "red"),
    vb = model(12, 10, 12),
    shed = rect(1, 2, 8, 7);
  plinth(vb, P, shed);
  vb.box(1, 1, 2, 8, 3, 2, P.plank).box(1, 1, 2, 1, 3, 7, P.plank);
  for (const [x, z] of [
    [8, 7],
    [1, 7],
    [8, 2],
  ])
    vb.box(x, 1, z, x, 4, z, P.post);
  gabled(vb, P, shed, 4, { alongX: true });
  /* the bench, a log lying on it, the blade upright through it */
  vb.box(3, 1, 4, 7, 1, 5, P.bx);
  vb.box(3, 2, 4, 5, 2, 4, "spruce_log");
  vb.set(6, 2, 4, "wheel").set(6, 3, 4, "wheel").set(6, 2, 5, "wheel").set(6, 3, 5, "wheel");
  /* the water wheel in its race on the east side */
  vb.box(9, 0, 3, 10, 0, 6, "water_low");
  for (const [y, z] of [
    [1, 4],
    [1, 5],
    [2, 3],
    [2, 6],
    [3, 4],
    [3, 5],
    [2, 4],
    [2, 5],
  ])
    vb.set(9, y, z, "wheel");
  vb.box(8, 2, 4, 8, 2, 5, P.post);
  /* logs under a lean-to, planks by the road */
  vb.box(1, 0, 9, 4, 0, 10, "spruce_log").box(1, 1, 9, 3, 1, 10, "spruce_log");
  vb.box(6, 0, 9, 9, 0, 10, P.plank).box(6, 1, 9, 8, 1, 10, P.plank).box(7, 2, 9, 8, 2, 10, P.plank);
  vb.set(11, 0, 1, "barrel").set(11, 0, 2, "barrel");
  return vb.model();
}

/* the stable (#121, #132): a long shed open to the south, three stalls under a lean roof in the colours of the kingdom, hay and a
   trough in the yard, a fenced paddock beside it */
export function stable(t) {
  const P = palette(t, "red"),
    vb = model(12, 10, 12),
    shed = rect(1, 1, 8, 5);
  plinth(vb, P, shed);
  vb.box(1, 1, 1, 8, 4, 1, P.plank).box(1, 1, 1, 1, 4, 5, P.plank).box(8, 1, 1, 8, 4, 5, P.plank);
  for (const x of [1, 3, 6, 8]) vb.box(x, 1, 5, x, 4, 5, P.post);
  for (const x of [3, 6]) vb.box(x, 1, 2, x, 2, 4, P.plank);
  gabled(vb, P, rect(0, 0, 9, 6), 5, { alongX: true });
  vb.set(2, 1, 2, "hay_block").set(7, 1, 2, "hay_block").set(4, 1, 2, "hay_block");
  /* the yard: trough, hay, and the paddock */
  vb.box(2, 0, 8, 4, 0, 8, "water_low").set(1, 0, 8, P.post).set(5, 0, 8, P.post);
  vb.set(7, 0, 8, "hay_block").set(7, 1, 8, "hay_block").set(8, 0, 8, "hay_block");
  for (let z = 7; z <= 11; z++)
    vb.set(10, 0, z, `${P.wood || "spruce"}_fence`).set(11, 0, 11, `${P.wood || "spruce"}_fence`);
  for (let x = 1; x <= 9; x++) vb.set(x, 0, 11, `${P.wood || "spruce"}_fence`);
  return vb.model();
}

/* the lighthouse (#178): a tall round tower, a lantern room at its top */
export function lighthouse(t) {
  const P = palette(t, "blue"),
    vb = model(8, 20, 8);
  for (let y = 0; y <= 12; y++)
    vb.disc(4, 4, y < 3 ? 2.6 : 2.1, y, y % 4 === 3 ? P.quoin || "stone_bricks" : "stone_bricks");
  vb.disc(4, 4, 2.9, 13, P.plank);
  for (const [x, z] of [
    [3, 3],
    [4, 3],
    [3, 4],
    [4, 4],
  ])
    vb.set(x, 14, z, "lantern").set(x, 15, z, "brazier");
  for (const [x, z] of [
    [2, 2],
    [5, 2],
    [2, 5],
    [5, 5],
  ])
    vb.box(x, 14, z, x, 16, z, P.post);
  vb.cone(4, 4, 2.9, 17, P.roof, [1, 2], 1, false, P.trim, [P.fin]);
  return vb.model();
}

/* the mage tower (#176): a slender tower of dark stone, a steep roof in the colours of the kingdom, braziers at its foot */
export function magetower(t) {
  const P = palette(t, "blue"),
    vb = model(8, 20, 8);
  for (let y = 0; y <= 11; y++) vb.disc(4, 4, y > 8 ? 2.7 : 2, y, y % 3 === 2 ? "mossy_cobblestone" : "cobblestone");
  /* barred windows in the round wall itself (the wall spans the cells 2 to 5): the grate of z = 6 hung in the air beside it (#234) */
  vb.set(3, 6, 5, "iron_bars[east=true,west=true]").set(4, 6, 5, "iron_bars[east=true,west=true]");
  /* a door at its foot, on the front, under an arch of stone, and narrow windows on the other sides (the King, v105: the mage tower
     had no door, its stepped round wall looked like stairs to nowhere) */
  doorway(vb, P, "south", 6, 3, 0, { wide: true, arch: true, step: false, frame: "stone_bricks", lantern: true });
  vb.set(2, 6, 3, "iron_bars[north=true,south=true]").set(5, 6, 4, "iron_bars[north=true,south=true]");
  vb.set(4, 6, 2, "iron_bars[east=true,west=true]");
  vb.cone(4, 4, 2.8, 12, P.roof, [2, 3, 3], 1, false, P.trim, [P.fin]);
  for (const [x, z] of [
    [1, 1],
    [6, 1],
    [1, 6],
    [6, 6],
  ])
    vb.set(x, 0, z, "stone_bricks").set(x, 1, z, "brazier");
  return vb.model();
}

/* the orchard: apple and cherry trees in rows inside a low wall with an arched gate, beehives, baskets, a ladder, a press house */
export function orchard(t) {
  const P = palette(t, "red"),
    vb = model(20, 12, 20),
    T = P.t,
    wl = T ? "stone_brick_wall" : "spruce_fence",
    pier = T ? "stone_bricks" : P.post;
  [
    [3, 3, 0],
    [7, 3, 1],
    [3, 8, 0],
    [7, 8, 0],
    [13, 8, 1],
    [17, 8, 0],
    [3, 13, 1],
    [7, 13, 0],
    [13, 13, 0],
    [17, 13, 0],
  ].forEach(([x, z, k]) =>
    k ? smallTree(vb, x, z, 0, 3, "cherry_leaves", "oak_log") : smallTree(vb, x, z, 0, 3, "apple_leaves", "oak_log"),
  );
  /* the wall, its piers and the arch over the gate */
  fenceRect(vb, wl, 0, 0, 19, 19, 0, (x, z) => z === 19 && x >= 9 && x <= 10);
  for (const [x, z] of [
    [0, 0],
    [19, 0],
    [0, 19],
    [19, 19],
    [0, 10],
    [19, 10],
    [10, 0],
  ])
    vb.box(x, 0, z, x, 1, z, pier);
  for (const x of [8, 11]) vb.box(x, 0, 19, x, 3, 19, pier);
  vb.set(8, 4, 19, stair(P.roof.st, "east"))
    .set(11, 4, 19, stair(P.roof.st, "west"))
    .set(9, 4, 19, P.roof.sl + "[type=top]")
    .set(10, 4, 19, P.roof.sl + "[type=top]")
    .set(9, 3, 19, "lantern[hanging=true]");
  path(
    vb,
    [...Array(13).keys()].flatMap((i) => [
      [9, 18 - i],
      [10, 18 - i],
    ]),
    "path",
  );
  /* the press house */
  const Hh = hall(vb, P, {
    r: rect(12, 1, 17, 5),
    axis: "x",
    up: 0,
    feet: false,
    gps: { south: [12, 14, 17], north: [12, 14, 17], east: [1, 5], west: [1, 3, 5] },
    roof: { prof: [1, 1, 2], crest: false },
  });
  doorway(vb, P, "west", Hh.g("west"), 2, 1, { step: false });
  windows(vb, P, "south", Hh.g("south"), [13, [15, 2]], 2, 2, { box: "red" });
  vb.add(11, 0, 4, "barrel")
    .add(11, 0, 5, "barrel")
    .add(11, 1, 4, "basket_red")
    .add(12, 0, 6, "table")
    .add(13, 0, 6, "barrel");
  /* hives, baskets, a ladder */
  for (const x of [12, 14, 16]) vb.set(x, 0, 17, P.fence).set(x, 1, 17, "beehive");
  vb.add(5, 0, 5, "basket_red").add(2, 0, 10, "basket_red").add(15, 0, 11, "basket_red").add(8, 0, 15, "basket_yellow");
  vb.add(6, 0, 8, "ladder[facing=west]").add(6, 1, 8, "ladder[facing=west]");
  vb.add(2, 0, 17, "bench[facing=south]").add(4, 0, 17, "crate").add(5, 0, 17, "sacks");
  bed(vb, 1, 16, 7, 18, [null, "grass_tuft", null, "flower_white", null, null, "flower_yellow"]);
  bed(vb, 12, 15, 18, 16, [null, "grass_tuft", null, null, "flower_pink"]);
  return vb.model();
}

/* the well (suggestion 136): its farms within 8 tiles bring a tenth more food. Look 0: a stone ring under a little roof in the
   kingdom's colours, posts, the winch and its chain, a bucket; look 1: a wide open well of dressed stone with a crank, a trough of
   water beside it and flowers */
export function wellB(t) {
  const P = palette(t, "slate"),
    vb = model(6, 7, 6);
  if (BUILD_LOOK.well === 1) {
    vb.box(1, 0, 1, 4, 0, 4, "stone_bricks").box(2, 0, 2, 3, 0, 3, "water");
    vb.box(1, 1, 1, 1, 3, 1, "stone_brick_wall").box(4, 1, 4, 4, 3, 4, "stone_brick_wall");
    vb.box(1, 4, 1, 4, 4, 1, P.bx).box(4, 4, 2, 4, 4, 4, P.bz);
    vb.set(2, 3, 1, "chain").set(5, 0, 1, "grindstone");
    vb.box(0, 0, 5, 2, 0, 5, "water_low").set(3, 0, 5, "barrel");
    flowers(vb, 5, 3, "red");
    flowers(vb, 5, 4, "yellow");
    flowers(vb, 0, 3, "blue");
    return vb.model();
  }
  vb.box(1, 0, 1, 4, 0, 4, "path");
  well(vb, P, 2, 2, 0);
  vb.set(4, 0, 4, "pot_blue").set(4, 0, 1, "barrel").set(0, 0, 4, "sacks");
  return vb.model();
}

/* the bakery (suggestion 137): it bakes the grain of the kingdom's farms into bread, a fifth more food from every farm (two at most).
   Look 0: a stone house with a big brick oven against its side and a tall chimney; look 1: a timber house with a round oven of bricks
   in the yard and a stall of bread */
export function bakery(t) {
  const P = palette(t, "red"),
    vb = model(10, 10, 10);
  if (BUILD_LOOK.bakery === 1) {
    const hut = rect(1, 1, 6, 8);
    plinth(vb, P, hut);
    plankWalls(vb, P, hut, 1, 4, { ps: { south: [3], north: [3], east: [4], west: [4] } });
    gabled(vb, P, hut, 4, {});
    doorway(vb, P, "south", 8, 3, 1, { frame: true, step: false });
    windows(vb, P, "east", 6, [3, 6], 2, 1, {});
    /* the round oven in the yard */
    vb.box(7, 0, 1, 9, 1, 3, "bricks").box(8, 2, 1, 8, 2, 3, "bricks").set(8, 1, 3, "fire").set(8, 3, 1, "bricks");
    /* the stall of bread */
    vb.set(7, 0, 7, "table").set(8, 0, 7, "table").set(7, 1, 7, "basket_yellow").set(8, 1, 7, "basket_yellow");
    vb.set(9, 0, 8, "hay_block").set(9, 0, 9, "sacks").set(8, 0, 9, "sacks");
    return vb.model();
  }
  const hut = rect(1, 1, 7, 8);
  plinth(vb, P, hut);
  stoneWalls(vb, P, hut, 1, 4, {});
  gabled(vb, P, hut, 4, { alongX: true });
  doorway(vb, P, "south", 8, 4, 1, { frame: true, step: false });
  windows(vb, P, "south", 8, [2, 6], 2, 1, {});
  /* the oven against the east wall, its fire showing, the chimney above the roof */
  vb.box(8, 0, 3, 9, 2, 6, "bricks").set(9, 1, 4, "fire").set(9, 1, 5, "fire");
  chimney(vb, P, 8, 4, 3, 8, { block: "bricks" });
  vb.set(9, 0, 8, "sacks").set(9, 0, 9, "sacks").set(8, 0, 9, "barrel").set(0, 0, 9, "hay_block");
  return vb.model();
}

/* the fountain of the kingdom square (suggestion 151). Look 0: a square basin of stone with a pillar pouring from a little upper bowl;
   look 1: a low round basin with a column of the kingdom's colours, flowers and benches at its sides */
export function fountain(t) {
  const P = palette(t, "slate"),
    vb = model(6, 6, 6);
  if (BUILD_LOOK.fountain === 1) {
    vb.box(0, 0, 1, 5, 0, 4, "stone_bricks").box(1, 0, 0, 4, 0, 5, "stone_bricks");
    vb.box(1, 0, 1, 4, 0, 4, "water");
    vb.box(2, 0, 2, 3, 2, 3, "polished_andesite")
      .box(2, 3, 2, 3, 3, 3, "kingdom_tile")
      .box(2, 4, 2, 3, 4, 3, "water_low");
    flowers(vb, 0, 0, "red");
    flowers(vb, 5, 5, "yellow");
    flowers(vb, 5, 0, "white");
    flowers(vb, 0, 5, "pink");
    return vb.model();
  }
  vb.box(0, 0, 0, 5, 0, 5, P.base).box(0, 1, 0, 5, 1, 5, "stone_bricks").box(1, 1, 1, 4, 1, 4, "water");
  vb.box(2, 1, 2, 3, 3, 3, "stone_bricks").box(2, 4, 2, 3, 4, 3, "water");
  vb.set(2, 5, 2, "stone_brick_slab[type=bottom]").set(3, 5, 3, "stone_brick_slab[type=bottom]");
  return vb.model();
}

/* small decorations (suggestion 152), four tiles each: a bench, a street lamp (it lights the road at night, gameplay/lighting.js),
   a hedge, a bed of flowers. Look 0 in wood and green, look 1 in stone and iron */
export function bench(t) {
  void t;
  const vb = model(4, 3, 4);
  if (BUILD_LOOK.decor === 1) {
    vb.box(1, 0, 2, 2, 0, 2, "stone_brick_slab[type=top]")
      .set(0, 0, 2, "stone_brick_wall")
      .set(3, 0, 2, "stone_brick_wall");
    vb.set(0, 0, 3, "pot_red").set(3, 0, 0, "pot_yellow");
    return vb.model();
  }
  vb.set(1, 0, 2, "bench[facing=north]").set(2, 0, 2, "bench[facing=north]");
  shrub(vb, 0, 3);
  flowers(vb, 3, 3, "yellow");
  return vb.model();
}
export function lamppost(t) {
  void t;
  const vb = model(4, 6, 4);
  if (BUILD_LOOK.decor === 1) {
    vb.set(1, 0, 1, "stone_bricks").box(1, 1, 1, 1, 3, 1, "iron_bars").set(1, 4, 1, "lantern");
    vb.set(2, 4, 1, "chain");
    return vb.model();
  }
  vb.box(1, 0, 1, 1, 3, 1, "spruce_fence").set(1, 4, 1, "lantern").set(2, 3, 1, "spruce_fence");
  return vb.model();
}
export function hedge(t) {
  void t;
  const vb = model(4, 2, 4);
  const sh = BUILD_LOOK.decor === 1 ? "shrub_white" : "shrub";
  for (let x = 0; x < 4; x++) vb.add(x, 0, 1, sh).add(x, 0, 2, sh);
  if (BUILD_LOOK.decor === 1) vb.set(0, 0, 0, "pot_blue").set(3, 0, 3, "pot_blue");
  return vb.model();
}
export function flowerbed(t) {
  void t;
  const vb = model(4, 2, 4),
    st = BUILD_LOOK.decor === 1;
  for (let x = 0; x < 4; x++)
    for (let z = 0; z < 4; z++)
      if (x === 0 || z === 0 || x === 3 || z === 3)
        vb.set(x, 0, z, st ? "stone_brick_slab[type=bottom]" : "spruce_slab[type=bottom]");
  bed(vb, 1, 1, 2, 2, ["flower_red", "flower_yellow", "flower_white", "flower_pink"]);
  return vb.model();
}
