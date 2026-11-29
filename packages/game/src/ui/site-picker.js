import { pref } from "../core/prefs.js";
import { snd } from "../audio/sound.js";
import { ISL_R, ISL_SITE, bridgeRot, islandSiteMid, islandSiteN } from "../world/island.js";
import { startGame } from "../gameplay/lifecycle.js";
import { reset } from "../gameplay/reset.js";
import { TH, TW } from "../gameplay/rules.js";
import { sessionState, worldSizePref } from "../gameplay/session.js";
import { L, T_, TTL, TTS, twH } from "../i18n/language.js";
import { lobbyShow } from "../multiplayer/lobby.js";
import { MP } from "../multiplayer/session.js";
import { PKL, pkLiveFocus } from "../rendering/live-site-preview.js";
import { PK, pkFocus, pkInit, pkLeave } from "../rendering/site-picker.js";
import { cvs } from "./canvases.js";
import { BTN, BTNH, frame, menuSkin, PAN } from "./drawing.js";
import { bevelBtn } from "./menu-kit.js";
import { fxTitleSeen } from "./menu-fx.js";
import { hudState, U } from "./hud.js";
import { dIc, IC } from "./icons.js";
import { pill } from "./minimap.js";
import { camKeys, KB } from "./settings.js";
import { settingsState } from "./panel-state.js";
import { codedMap, dailyMap, mapCode, mapFromCode } from "../world/daily-map.js";
import { _bwat, baseHW } from "../world/terrain.js";
import { LAND, ROCKH, SNOW, terrainState } from "../world/terrain-state.js";

export const sitePickerState = {
  picking: false,
  pickPos: null,
  pvKey: -1,
  pickMsg: "",
};

/* ---- castle site picker ---- */
let pvC = null;
export let pvH = null;
export let pvW = null;
export const PVS = 3;
export let PVW;
export let PVH;

export function buildPreview() {
  sitePickerState.pvKey = terrainState.SEED;
  pvC = cvs(PVW, PVH);
  const g = pvC.getContext("2d"),
    im = g.createImageData(PVW, PVH);
  pvH = new Uint8Array(PVW * PVH);
  pvW = new Uint8Array(PVW * PVH);
  for (let y = 0; y < PVH; y++)
    for (let x = 0; x < PVW; x++) {
      const h = baseHW(Math.min(TW - 1, x * PVS + 1), Math.min(TH - 1, y * PVS + 1)),
        wt = _bwat,
        i = y * PVW + x;
      pvH[i] = h;
      pvW[i] = wt ? 1 : 0;
      let c;
      if (wt) c = [45, 111, 174];
      else if (h >= SNOW) c = [238, 242, 248];
      else if (h >= ROCKH) c = [138, 143, 153];
      else {
        const k = Math.max(0, Math.min(1, (h - LAND) / 24));
        c = [(79 + 60 * k) | 0, (157 - 20 * k) | 0, (69 + 30 * k) | 0];
      }
      if (x > 0 && y > 0 && !wt) {
        const d = (h - pvH[i - PVW - 1]) * 5;
        c = c.map((v) => Math.max(0, Math.min(255, v + d)));
      }
      im.data[i * 4] = c[0];
      im.data[i * 4 + 1] = c[1];
      im.data[i * 4 + 2] = c[2];
      im.data[i * 4 + 3] = 255;
    }
  g.putImageData(im, 0, 0);
}

let SITEM = null,
  SITEK = -1;

/* every preview cell where a castle may be founded (same rule as siteOK, computed at once with a summed-area table) */
export function siteMaskGet() {
  if (SITEK === terrainState.SEED && SITEM) return SITEM;
  if (sitePickerState.pvKey !== terrainState.SEED || !pvW) buildPreview();
  const W = PVW,
    H = PVH,
    W1 = W + 1,
    B = new Int32Array(W1 * (H + 1));
  for (let j = 0; j < H; j++) {
    let row = 0;
    for (let i = 0; i < W; i++) {
      const k = j * W + i;
      row += pvW[k] || pvH[k] >= ROCKH ? 1 : 0;
      B[(j + 1) * W1 + i + 1] = B[j * W1 + i + 1] + row;
    }
  }
  const M = new Uint8Array(W * H);
  for (let cy = 6; cy < H - 6; cy++)
    for (let cx = 6; cx < W - 6; cx++) {
      const tx = cx * PVS + 1,
        ty = cy * PVS + 1;
      if (tx < 140 || ty < 110 || tx > TW - 140 || ty > TH - 110 || islandSiteN(tx, ty) > ISL_SITE) continue;
      const x0 = cx - 2,
        x1 = cx + 3,
        y0 = cy - 2,
        y1 = cy + 3;
      if (B[y1 * W1 + x1] - B[y0 * W1 + x1] - B[y1 * W1 + x0] + B[y0 * W1 + x0] === 0) M[cy * W + cx] = 1;
    }
  SITEK = terrainState.SEED;
  return (SITEM = M);
}

export function siteOK(tx, ty) {
  if (tx < 140 || ty < 110 || tx > TW - 140 || ty > TH - 110 || islandSiteN(tx, ty) > ISL_SITE) return false;
  const cx = (tx / PVS) | 0,
    cy = (ty / PVS) | 0;
  for (let j = -2; j <= 2; j++)
    for (let i = -2; i <= 2; i++) {
      const x = cx + i,
        y = cy + j;
      if (x < 0 || y < 0 || x >= PVW || y >= PVH) return false;
      const k = y * PVW + x;
      if (pvW[k] || pvH[k] >= ROCKH) return false;
    }
  return true;
}

/* Land the random pick may use (v95 polish): the preview cells (water and mountain cells are walls, 4 neighbours) are labelled once per world and the
   biggest piece of land is kept. A start on a closed ledge or behind a river (about 1 world in 12) made the co-op convoy quest impossible and left the
   horde nothing to walk on; the random pick now re-rolls until the castle stands on that piece. Manual picks are not restricted. */
let SITEL = null,
  SITELK = -1,
  SITEBIG = 0;

function siteLand() {
  if (SITELK === terrainState.SEED && SITEL) return SITEL;
  if (sitePickerState.pvKey !== terrainState.SEED || !pvW) buildPreview();
  const n = PVW * PVH,
    L = new Int32Array(n),
    st = new Int32Array(n);
  const wall = (k) => pvW[k] || pvH[k] >= ROCKH;
  let id = 0,
    best = 0,
    bestN = 0;
  for (let k0 = 0; k0 < n; k0++) {
    if (L[k0] || wall(k0)) continue;
    id++;
    let sp = 0,
      cnt = 0;
    st[sp++] = k0;
    L[k0] = id;
    while (sp) {
      const k = st[--sp],
        x = k % PVW;
      cnt++;
      if (x > 0 && !L[k - 1] && !wall(k - 1)) ((L[k - 1] = id), (st[sp++] = k - 1));
      if (x < PVW - 1 && !L[k + 1] && !wall(k + 1)) ((L[k + 1] = id), (st[sp++] = k + 1));
      if (k >= PVW && !L[k - PVW] && !wall(k - PVW)) ((L[k - PVW] = id), (st[sp++] = k - PVW));
      if (k < n - PVW && !L[k + PVW] && !wall(k + PVW)) ((L[k + PVW] = id), (st[sp++] = k + PVW));
    }
    if (cnt > bestN) {
      bestN = cnt;
      best = id;
    }
  }
  SITELK = terrainState.SEED;
  SITEBIG = best;
  return (SITEL = L);
}

/* the castle's centre cell lies on the biggest piece of land */
export function siteOnMainland(tx, ty) {
  const L = siteLand();
  return L[((ty / PVS) | 0) * PVW + ((tx / PVS) | 0)] === SITEBIG;
}

export function randomSite(mainOnly = true) {
  if (sitePickerState.pvKey !== terrainState.SEED) buildPreview();
  for (const main of mainOnly ? [true, false] : [false])
    for (let a = 0; a < 2000; a++) {
      const an = Math.random() * 6.2832,
        rr = Math.sqrt(Math.random()) * ISL_R * ISL_SITE,
        mid = islandSiteMid(),
        tx = Math.round(mid[0] + Math.cos(an) * rr),
        ty = Math.round(mid[1] + Math.sin(an) * rr);
      if (siteOK(tx, ty) && (!main || siteOnMainland(tx, ty))) {
        sitePickerState.pickPos = { tx, ty, ok: true };
        if (!sessionState.PKMAN) sessionState.PKROT = bridgeRot(tx, ty);
        return;
      }
    }
}

export function openPicker() {
  sitePickerState.picking = true;
  PKL.on = true;
  pkLeave();
  sitePickerState.pickPos = null;
  sitePickerState.pickMsg = "";
  sessionState.PKMAN = false;
  if (sitePickerState.pvKey !== terrainState.SEED) buildPreview();
  randomSite();
  if (!PK) pkInit();
  pkFocus();
  PK.dist = 400;
  if (sitePickerState.pickPos) pkLiveFocus(sitePickerState.pickPos.tx, sitePickerState.pickPos.ty);
}

export let confirmPick = function confirmPick() {
  if (!sitePickerState.pickPos || !sitePickerState.pickPos.ok) return;
  terrainState.CX = sitePickerState.pickPos.tx;
  terrainState.CY = sitePickerState.pickPos.ty;
  sessionState.CROT = sessionState.PKROT & 3;
  sitePickerState.picking = false;
  settingsState.setupOpen = false;
  MP.side = 0;
  sessionState.mapSize = worldSizePref();
  reset();
  sessionState.peace = !MP.on && pref("pz", false) ? 1 : 0;
  sessionState.inGame = false;
  startGame();
};

export function drawPicker(UW, UH) {
  menuSkin(true);
  try {
    drawPickerIn(UW, UH);
  } finally {
    menuSkin(false);
  }
}
function drawPickerIn(UW, UH) {
  if (!sessionState.inGame) fxTitleSeen();
  settingsState.nameBox = null;
  if (sitePickerState.pvKey !== terrainState.SEED) buildPreview();
  hudState.uiHits = [];
  const pw = Math.min(UW - 12, 600),
    px = (UW - pw) / 2,
    ph = 50,
    py = UH - ph - 6;
  hudState.uiRects = [U(px, 5, pw, 22), U(px, py, pw, ph)];
  const rw = pw >= 420 ? 112 : 0;
  frame(px, 5, pw, 22, PAN, 6);
  dIc(IC.home, px + 8, 8, 15);
  {
    const s = "Choose where to found your kingdom";
    let sc = 1.12;
    while (sc > 0.7 && twH(s, sc) > pw - (pw >= 300 ? 132 : 34) - rw) sc -= 0.04;
    TTL(s, px + 26, 16 - TTS(sc) / 2, sc);
  }
  if (pw >= 300)
    pill(
      px + pw - 96,
      7,
      90,
      18,
      PKL.on ? "World map" : "Castle view",
      BTN,
      BTNH,
      () => {
        PKL.on = !PKL.on;
        if (PKL.on) pkLeave();
        if (PKL.on && sitePickerState.pickPos) pkLiveFocus(sitePickerState.pickPos.tx, sitePickerState.pickPos.ty);
        else if (PK) pkFocus();
      },
      IC.map,
      0.8,
    );
  if (rw)
    pill(
      px + pw - 96 - rw,
      7,
      rw - 6,
      18,
      "Turn castle [" + KB.rotate.toUpperCase() + "]",
      BTN,
      BTNH,
      pkRotate,
      IC.rotate || null,
      0.8,
    );
  frame(px, py, pw, ph, PAN, 6);
  const by = py + 7,
    bw = Math.min(92, (pw - 24) / 4);
  pill(
    px + 8,
    by,
    bw,
    18,
    "Random spot",
    BTN,
    BTNH,
    () => {
      randomSite();
      pkFocus();
      sitePickerState.pickMsg = "";
    },
    IC.dice,
    0.85,
  );
  if (!(MP.conn && !MP.host))
    pill(
      px + 8 + bw + 5,
      by,
      bw,
      18,
      "New map",
      BTN,
      BTNH,
      () => {
        codedMap();
        randomSite();
        pkFocus();
        sitePickerState.pickMsg = "";
      },
      IC.map,
      0.85,
    );
  pill(
    px + 8 + (bw + 5) * 2,
    by,
    bw,
    18,
    "Back",
    BTN,
    BTNH,
    () => {
      sitePickerState.picking = false;
      if (MP.conn) lobbyShow();
    },
    null,
    0.85,
  );
  if (pw >= 560 && !(MP.conn && !MP.host))
    pill(
      px + 8 + (bw + 5) * 3,
      by,
      bw,
      18,
      "Daily map",
      BTN,
      BTNH,
      () => {
        dailyMap();
        randomSite();
        pkFocus();
        sitePickerState.pickMsg = "";
      },
      IC.map,
      0.85,
    );
  /* the code of this map (#219): copy it for a friend, paste one to play the same island. Not for the guest of a co-op game */
  if (pw >= 560 && !(MP.conn && !MP.host)) {
    const cw = Math.min(150, bw * 1.6),
      cy = by - 22,
      told = (s) => {
        sitePickerState.pickMsg = s;
      };
    pill(
      px + 8,
      cy,
      cw,
      16,
      mapCode() ? "Copy map code" : "New map: then copy its code",
      BTN,
      BTNH,
      () => {
        if (!mapCode()) return;
        try {
          navigator.clipboard.writeText(mapCode()).then(
            () => told("Map code copied"),
            () => told("Could not reach the clipboard"),
          );
        } catch {
          told("Could not reach the clipboard");
        }
      },
      null,
      0.72,
      false,
      !mapCode(),
    );
    pill(
      px + 8 + cw + 5,
      cy,
      cw,
      16,
      "Paste map code",
      BTN,
      BTNH,
      () => {
        try {
          navigator.clipboard.readText().then(
            (s) => {
              if (!mapFromCode(s)) return told("No map code in the clipboard");
              randomSite();
              pkFocus();
              told("");
            },
            () => told("Could not reach the clipboard"),
          );
        } catch {
          told("Could not reach the clipboard");
        }
      },
      null,
      0.72,
    );
  }
  const sw = Math.max(44, Math.min(140, pw - 16 - (bw + 5) * (pw >= 560 ? 4 : 3)));
  bevelBtn(px + pw - 8 - sw, by - 1, sw, 20, MP.conn ? "Place my castle" : "Found kingdom", "go", confirmPick, {
    nav: false,
    sc: 0.9,
    dis: !(sitePickerState.pickPos && sitePickerState.pickPos.ok),
  });
  const hv = PKL.on ? PKL.hit : PK && PK.hit;
  T_(
    sitePickerState.pickMsg ||
      (hv
        ? hv.ok
          ? "Good site - click to place your castle here"
          : "Not suitable: needs dry, gentle land away from the edge"
        : "Map #" + ((terrainState.SEED * 1000) | 0)),
    px + 8,
    py + 31,
    sitePickerState.pickMsg ? "#ff9a9a" : hv && hv.ok ? "#9ff0b0" : "#b59773",
    0.8,
  );
  T_(
    PKL.on
      ? L("Click to place the castle  -  drag / WASD: move   Right drag: rotate   Wheel: zoom").replace(
          /WASD|ZQSD/,
          camKeys(),
        )
      : "Left drag: move   Right drag: rotate   Wheel: zoom",
    px + 8,
    py + 40,
    "#b59773",
    0.7,
  );
}

/* turn the castle a quarter turn while choosing its site (its door faces the new side) */
export function pkRotate() {
  sessionState.PKROT = (sessionState.PKROT + 1) & 3;
  sessionState.PKMAN = true;
  snd("click");
  sitePickerState.pickMsg = "";
}

export function setConfirmPickHandler(handler) {
  confirmPick = handler;
}

export function initializeSitePickerMenu() {
  PVW = Math.ceil(TW / PVS);
  PVH = Math.ceil(TH / PVS);
}
