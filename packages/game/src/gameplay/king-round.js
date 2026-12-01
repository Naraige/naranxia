import { CASTLES } from "./players.js";
import { TS } from "./rules.js";
import { sessionState } from "./session.js";

/* the King's round (#87): peasants within 12 tiles of their own King work a quarter faster. The Kings are looked up once per tick. */
const KR = { t: -1, K: [] };
export function kingRound(u) {
  if (KR.t !== sessionState.time) {
    KR.t = sessionState.time;
    KR.K.length = 0;
    for (const k of sessionState.units) if (k.t === 0 && k.type === "king" && k.hp > 0 && !k.kdead) KR.K.push(k);
  }
  for (const k of KR.K)
    if ((k.pl | 0) === (u.pl | 0)) {
      const dx = k.x - u.x,
        dy = k.y - u.y;
      if (dx * dx + dy * dy < 12 * TS * (12 * TS)) return ((k.kt | 0) >> 9) & 1 ? 1.4 : 1.25;
    }
  return 1;
}

/* the throne (#161): research goes a third faster while a King of the kingdom is at home, within 14 tiles of the middle of a castle */
export function throneK() {
  for (const k of sessionState.units)
    if (k.t === 0 && k.type === "king" && k.hp > 0 && !k.kdead)
      for (const c of CASTLES())
        if (c && c.hp > 0 && (k.x - c.x) * (k.x - c.x) + (k.y - c.y) * (k.y - c.y) < 14 * TS * (14 * TS))
          return ((k.kt | 0) >> 10) & 1 ? 1.6 : 1.33;
  return 1;
}

/* the Foreman (talent 9) also hurries the building sites within 12 tiles of him, a third faster (suggestion 168) */
export function siteK(s) {
  for (const k of sessionState.units)
    if (k.t === 0 && k.type === "king" && k.hp > 0 && !k.kdead && (k.pl | 0) === (s.pl | 0) && ((k.kt | 0) >> 9) & 1) {
      const dx = k.x - s.x,
        dy = k.y - s.y;
      if (dx * dx + dy * dy < 12 * TS * (12 * TS)) return 1.3;
    }
  return 1;
}
