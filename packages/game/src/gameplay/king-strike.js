import { snd } from "../audio/sound.js";
import { SH, T, TS } from "./rules.js";
import { sessionState } from "./session.js";
import { SW, swSplash } from "./swarm.js";
import { puff, vflash } from "../rendering/effects.js";
import { gh } from "../world/terrain-queries.js";

/* wired through gameplay/role-hooks.js (core/roles.js), like the dragon, so the command module does not import the swarm */
/* ---- the King's own blow (#97) ----
   In the King view the player strikes himself: the King turns to the point given and sweeps what stands within a tile and a half in front
   of him, the horde's bodies (four at most) and the big ones alike, for a quarter more than his usual blow. His ordinary cooldown rules it, so
   clicking faster gains nothing; when he is left alone he still fights by himself as before. */
export function kingStrikeSim(k, x, y) {
  if (!k || k.hp <= 0 || k.kdead || k.cd > 0) return false;
  const d = T.king,
    fa = Math.atan2(x - k.x, y - k.y),
    px = k.x + Math.sin(fa) * TS * 1.3,
    py = k.y + Math.cos(fa) * TS * 1.3,
    R = TS * 1.7,
    /* chained blows (suggestion 239): each blow within 2 s of the last one adds to the chain; the third strikes wider and half as
       hard again, and the chain starts over */
    ch = (k.cmb = sessionState.time - (k.cmbT || -9) < d.cdt + 1.2 ? ((k.cmb | 0) % 3) + 1 : 1) === 3,
    dm = d.dmg * 1.25 * (k.lq === 3 ? 1.5 : 1) * ((k.gear | 0) & 1 ? 1.15 : 1) * (ch ? 1.6 : 1);
  k.cmbT = sessionState.time;
  k.face = fa;
  k.atk = 0.25;
  k.cd = d.cdt;
  const R2 = ch ? R * 1.4 : R;
  let n = SW.n ? swSplash(px, py, R2, dm, ch ? 7 : 4) : 0;
  for (const z of sessionState.units)
    if (z.t === 1 && z.hp > 0 && (z.x - px) * (z.x - px) + (z.y - py) * (z.y - py) < R2 * R2) {
      z.hp -= dm;
      z.hurt = 0.25;
      n++;
    }
  /* his blow mends what is his (#160): a damaged wall, gate or building of his kingdom in front of him gains 40 */
  for (const s of sessionState.structs)
    if (s.t === 0 && (s.pl | 0) === (k.pl | 0) && s.prog >= 1 && s.hp > 0 && s.hp < (s.max || SH[s.type] || 0)) {
      const h = (s.sz || 2) * TS * 0.5 + R;
      if (Math.abs(s.x - px) < h && Math.abs(s.y - py) < h) {
        s.hp = Math.min(s.max || SH[s.type], s.hp + (((k.kt | 0) >> 8) & 1 ? 100 : 40));
        puff(s.x, s.y, "#7dffa0", 4, 50);
      }
    }
  snd("sword", k.x, k.y);
  if (ch) puff(px, py, "#ffd040", 12, 150, { T: 0.35, z: 0.9, vz: 1.2, g: 0, s: 0.12 });
  puff(px, py, "#ffe9a0", 6, 110, { T: 0.22, z: 0.9, vz: 0.6, g: 0, s: 0.09 });
  if (n) vflash(px, py, gh(px / TS, py / TS) + 0.9, 1.4, [1, 0.92, 0.7], 0.14);
  return true;
}
