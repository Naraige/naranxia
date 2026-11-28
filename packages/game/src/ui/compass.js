import { ALERTS } from "../gameplay/economy.js";
import { kingOf } from "../gameplay/king-skills.js";
import { LPL } from "../gameplay/players.js";
import { TS } from "../gameplay/rules.js";
import { sessionState } from "../gameplay/session.js";
import { kingViewState } from "../input/king-view.js";
import { CAM } from "../rendering/scene.js";
import { canvasesState } from "./canvases.js";
import { islandGate } from "../world/island.js";

/* ---- the compass of the King view (#211) and the side of the attack (#212) ----
   A thin strip under the King's buttons while the player walks his King: where his castle (gold), the bridge (grey) and the portals of
   the horde (purple) lie, seen from where he stands and turned with the camera; what is behind him sits at the ends of the strip. When
   something of the kingdom is struck, a red mark shows its direction and a red arrow blinks at the end of the strip on that side.
   Drawing only. Returns the height it took. */
const W = 220,
  H = 9;
/* the close view of the King is on: the minimap turns with the camera then (#210, ui/hud.js) */
export const kingClose = () => kingViewState.on && sessionState.started && !sessionState.over;

export function compassBar(UW, y) {
  if (!kingViewState.on || !sessionState.started || sessionState.over) return 0;
  const k = kingOf(LPL()),
    c = canvasesState.ctx;
  if (!k) return 0;
  const x0 = Math.round(UW / 2 - W / 2),
    kx = k.x / TS,
    kz = k.y / TS,
    head = CAM.yaw + Math.PI,
    at = (tx, tz) => {
      let r = Math.atan2(tx - kx, tz - kz) - head;
      while (r > Math.PI) r -= 6.2832;
      while (r < -Math.PI) r += 6.2832;
      /* the camera looks along -x of the screen when the angle grows: mirrored */
      return -r;
    },
    px = (r) => Math.round(x0 + W / 2 + Math.max(-1, Math.min(1, r / 1.6)) * (W / 2 - 3)),
    mark = (r, col, s) => {
      c.fillStyle = col;
      c.fillRect(px(r) - (s >> 1), y + ((H - s) >> 1), s, s);
    };
  c.fillStyle = "rgba(8,8,12,.72)";
  c.fillRect(x0 - 1, y - 1, W + 2, H + 2);
  c.fillStyle = "rgba(255,246,220,.35)";
  c.fillRect(Math.round(x0 + W / 2), y, 1, H);
  const g = islandGate(),
    cs = sessionState.CS;
  mark(at(g.hx, g.hy), "#b8bcc4", 5);
  for (const p of sessionState.portals || []) mark(at(p.x, p.y), "#b46bff", 5);
  if (cs) mark(at(cs.x / TS, cs.y / TS), "#f2d23a", 7);
  /* the attack */
  let side = 0;
  for (const a of ALERTS) {
    if (!(a.t > 0)) continue;
    const r = at(a.x / TS, a.y / TS);
    mark(r, "#ff4a3a", 5);
    if (Math.abs(r) > 0.5) side = r < 0 ? -1 : 1;
  }
  if (side && Math.sin(sessionState.clockT * 9) > -0.2) {
    const ax = side < 0 ? x0 - 12 : x0 + W + 12;
    c.fillStyle = "#ff4a3a";
    c.beginPath();
    c.moveTo(ax + side * 7, y + H / 2);
    c.lineTo(ax - side * 3, y - 3);
    c.lineTo(ax - side * 3, y + H + 3);
    c.closePath();
    c.fill();
  }
  return H + 5;
}
