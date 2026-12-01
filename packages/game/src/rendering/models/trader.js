import { VB } from "../voxel-build.js";

/* the traders of the market square (suggestion 145, rendering/ambient.js walks them): tiny people built like the Minecraft player, at half
   its pixels (a head of 4 blocks, a body 4 x 6 x 2, limbs 2 x 6 x 2), in the cloth of the market's kingdom (kingdom_cloth: thd, the partner's in
   co-op), each with his own hair and breeches; the second wears an apron, the third a straw hat. 8 x 18 x 6 blocks, facing +z, the feet at
   y 0 and the middle at (4, 3) */
export const TRADER = [
  { hair: "brown_wool", legs: "brown_wool" },
  { hair: "black_wool", legs: "gray_wool", apron: 1 },
  { hair: "orange_terracotta", legs: "blue_wool", hat: 1 },
];
export function traderModel(i) {
  const o = TRADER[i],
    vb = new VB(8, 18, 6),
    skin = "skin";
  vb.box(2, 0, 2, 3, 5, 3, o.legs).box(4, 0, 2, 5, 5, 3, o.legs);
  vb.box(2, 0, 2, 5, 0, 3, "spruce_planks");
  vb.box(2, 6, 2, 5, 11, 3, "kingdom_cloth").box(2, 6, 2, 5, 6, 3, "brown_wool");
  if (o.apron) vb.box(2, 3, 4, 5, 10, 4, "white_wool");
  for (const x of [0, 6]) vb.box(x, 6, 2, x + 1, 11, 3, "kingdom_cloth").box(x, 6, 2, x + 1, 7, 3, skin);
  vb.box(2, 12, 1, 5, 15, 4, skin).box(2, 15, 1, 5, 15, 4, o.hair).box(2, 12, 1, 5, 14, 1, o.hair);
  vb.set(2, 13, 4, "black_wool")
    .set(5, 13, 4, "black_wool")
    .set(3, 12, 4, "brown_terracotta")
    .set(4, 12, 4, "brown_terracotta");
  if (o.hat) vb.box(1, 16, 0, 6, 16, 5, "hay_block").box(2, 17, 1, 5, 17, 4, "hay_block");
  return vb.model();
}

/* the same trader in parts, so its limbs can swing (rendering/ambient.js): the body with the head, one leg (2 x 6 x 2, the foot at y 0) and
   one arm (2 x 6 x 2, the hand at y 0), each limb hung from its top */
export function traderParts(i) {
  const o = TRADER[i],
    skin = "skin",
    vb = new VB(8, 18, 6);
  vb.box(2, 6, 2, 5, 11, 3, "kingdom_cloth").box(2, 6, 2, 5, 6, 3, "brown_wool");
  if (o.apron) vb.box(2, 3, 4, 5, 10, 4, "white_wool");
  vb.box(2, 12, 1, 5, 15, 4, skin).box(2, 15, 1, 5, 15, 4, o.hair).box(2, 12, 1, 5, 14, 1, o.hair);
  vb.set(2, 13, 4, "black_wool")
    .set(5, 13, 4, "black_wool")
    .set(3, 12, 4, "brown_terracotta")
    .set(4, 12, 4, "brown_terracotta");
  if (o.hat) vb.box(1, 16, 0, 6, 16, 5, "hay_block").box(2, 17, 1, 5, 17, 4, "hay_block");
  const leg = new VB(2, 6, 2).box(0, 0, 0, 1, 5, 1, o.legs).box(0, 0, 0, 1, 0, 1, "spruce_planks"),
    arm = new VB(2, 6, 2).box(0, 0, 0, 1, 5, 1, "kingdom_cloth").box(0, 0, 0, 1, 1, 1, skin);
  return { body: vb.model(), leg: leg.model(), arm: arm.model() };
}
