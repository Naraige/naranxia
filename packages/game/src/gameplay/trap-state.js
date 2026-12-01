import { TS, TW } from "./rules.js";
/* spike traps: tile -> hp, and tile -> index of the player who placed it (leaf module, so the co-op hash can read them without an import cycle) */
export const SPK = new Map();
/* tile -> index of the player who placed the trap (co-op: only he or the host removes it). A trap with no entry (old save) has no owner: anyone. */
export const SPO = new Map();
/* tile -> kind of trap (suggestions 160, 161): 1 a pool of tar (the dead wade slowly; a fire arrow sets it alight), 2 a net (holds a dead
   2 s, six catches), 3 burning tar (burns what stands in it for 6 s, then is spent). No entry: spikes */
export const SPKK = new Map();
/* changes of kind not counted by the trap version of the objectives (a pool set alight): the look is redrawn when this moves */
export const TRV = { v: 0 };
/* a fire arrow lands at (x, y) (gameplay/combat.js): the tar within a tile of it catches fire, 12 half seconds of burning */
export function tarIgnite(x, y) {
  if (!SPKK.size) return false;
  const tx = Math.floor(x / TS),
    ty = Math.floor(y / TS);
  let lit = false;
  for (let dy = -1; dy <= 1; dy++)
    for (let dx = -1; dx <= 1; dx++) {
      const i = (ty + dy) * TW + tx + dx;
      if (SPKK.get(i) === 1) {
        SPKK.set(i, 3);
        SPK.set(i, 12);
        TRV.v++;
        lit = true;
      }
    }
  /* true when a pool caught fire: the caller plays the whoosh (this leaf module stays free of the audio) */
  return lit;
}
