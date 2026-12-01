import { mmRot, visibleAt } from "./minimap.js";
import { cancelTrain } from "../multiplayer/commands.js";
import { bossBar } from "../ai/wave-boss.js";
import { wavePreview } from "../gameplay/wave-preview.js";
import { wkOf, WKT } from "../ai/workplaces.js";
import { snd, sndOn, toggleSound } from "../audio/sound.js";
import { backgroundLoopState } from "../core/background-loop.js";
import { UIDT } from "../core/frame-loop.js";
import { diagnosticsState, MSGL } from "../debug/diagnostics.js";
import { drawDev } from "../debug/tools.js";
import { ACHD, VETN, TOASTS } from "../gameplay/achievements.js";
import { popCap, popUsed } from "../gameplay/economy.js";
import { GEARN, kingBar } from "../gameplay/king-skills.js";
import { eventBar } from "./event-bar.js";
import { openMenu, playAgain } from "../gameplay/lifecycle.js";
import { aliveC, LPL, playersState, plHas } from "../gameplay/players.js";
import { GCAP, rulesState, T, TH, TS, TW } from "../gameplay/rules.js";
import { curB, sel, selectionState } from "../gameplay/selection.js";
import { sessionState } from "../gameplay/session.js";
import { simulationState } from "../gameplay/simulation.js";
import { gstBest, statisticsState } from "../gameplay/statistics.js";
import { SW, swPending } from "../gameplay/swarm.js";
import { bountyText, callWave, reqText, wavesState } from "../gameplay/waves.js";
import { L, T_, TC, TTL, TTS, tw, twH } from "../i18n/language.js";
import { camZoom } from "../input/desktop.js";
import { inputState, keys, QCYC } from "../input/state.js";
import { camMark, qpref } from "../input/qol.js";
import { cb, DAILY } from "../core/prefs.js";
import { setPause } from "../multiplayer/lockstep.js";
import { objBar } from "../multiplayer/objectives.js";
import { MP } from "../multiplayer/session.js";
import { home, scr } from "../rendering/camera.js";
import { CAM } from "../rendering/scene.js";
import { bannerIcon } from "../rendering/banner-icon.js";
import { UNITK } from "../rendering/unit-animation.js";
import { SEASC, seasonIdx, wxLabel } from "../rendering/weather.js";
import {
  CMP,
  costParts,
  drawCost,
  drawItem,
  drawTabs,
  menuItems,
  TABH,
  tabsWidth,
  tabState,
  uiBtn,
} from "./build-menu.js";
import { NAMES } from "./build-catalog.js";
import { roleHooks } from "../gameplay/role-hooks.js";
import { canvasesState, cv } from "./canvases.js";
import { convoyPanelState, drawConvoy } from "./convoy-panel.js";
import {
  BTN,
  BTNH,
  CHAT,
  frame,
  GRN,
  GRNH,
  hearts,
  INV,
  MAPF,
  menuSkin,
  PAN,
  RDB,
  SLOT,
  TIPP,
  UIT,
} from "./drawing.js";
import { HUDX, hudDisplayState, topBox } from "./hud-state.js";
import { dIc, IC } from "./icons.js";
import { PAL, THEME } from "./kingdom-theme.js";
import { ownerName, ownerTheme } from "../rendering/owner-theme.js";
import { bar, drawMapModal, drawWorld, mmss, pill } from "./minimap.js";
import { KB, kdisp, settingsDebug } from "./settings.js";
import { settingsState } from "./panel-state.js";
import { drawPicker, sitePickerState } from "./site-picker.js";
import { drawTitle } from "./title-menu.js";
import { guideWatch } from "./video-guide.js";
import { titleBlur } from "./title-frame.js";
import { bevelBtn, goldTitle, kitFrame } from "./menu-kit.js";
import { fxGameIn } from "./menu-fx.js";
import { drawUnitCard } from "./unit-card.js";
import { NAV, navBegin } from "./menu-nav.js";
import { drawTroops, PLUN, troopPanelState } from "./troop-panel.js";
import { hintBar } from "./tutorial.js";
import { questLog, questPanel } from "./quest-panel.js";
import { buildQueue } from "./quest-panel.js";
import { FF } from "./typography.js";
import { rollWorld } from "../world/terrain.js";
import { LAND, terrainState } from "../world/terrain-state.js";

const ZXN = { shield: "Shield bearer", shaman: "Shaman", carrier: "Giant carrier", frost: "Frozen dead" };
const ENAME = { zombie: "Zombie", runner: "Runner", husk: "Husk", brute: "Brute" };
export const hudState = {
  uiHits: [],
  uiRects: [],
  mmDrag: false,
};

/* ================= HUD, world map, title screen, input ================= */
export let mmRect = { x: 0, y: 0, w: 0, h: 0 };

export const U = (x, y, w, h) => ({
    x: x * hudDisplayState.UIS,
    y: y * hudDisplayState.UIS,
    w: w * hudDisplayState.UIS,
    h: h * hudDisplayState.UIS,
  }),
  inR = (p, r) => p.x >= r.x && p.x < r.x + r.w && p.y >= r.y && p.y < r.y + r.h;

function flow(L, x0, y0, w, noLab) {
  let x = x0,
    y = y0 + (CMP || noLab ? 0 : 9),
    rh = 0,
    mx = 0;
  for (const it of L) {
    if (it.under) {
      it.x = it.under.x;
      it.y = it.under.y + it.under.h + 3;
      it.lab = false;
      rh = Math.max(rh, it.y + it.h - y);
      continue;
    }
    if (it.br) {
      x = x0 + 9999;
    }
    if (it.gap !== undefined) {
      x += it.gap;
      continue;
    }
    if (x + it.w > x0 + w && x > x0) {
      x = x0;
      y += rh + (CMP ? 3 : 12);
      rh = 0;
    }
    it.x = x;
    it.y = y;
    it.lab = it.first && !noLab;
    x += it.w + 3;
    rh = Math.max(rh, it.h);
    mx = Math.max(mx, x - 3);
  }
  return { h: y + rh - y0, w: mx - x0 };
}

export const idleP = () =>
  sessionState.units.filter(
    (u) =>
      u.t === 0 &&
      (!MP.on || (u.pl | 0) === playersState.CURPL) &&
      u.type === "peasant" &&
      !u.job &&
      !u.o &&
      !u.carry &&
      u.hp > 0 &&
      !u.shel,
  );

export function selPeas() {
  const P = sessionState.units.filter(
    (u) => u.t === 0 && u.type === "peasant" && u.hp > 0 && !u.shel && (!MP.on || (u.pl | 0) === playersState.CURPL),
  );
  if (!P.length) return;
  sessionState.units.forEach((u) => (u.sel = false));
  P.forEach((u) => (u.sel = true));
  sessionState.mode = null;
  hudDisplayState.msgS = P.length + " peasants selected";
  hudDisplayState.msgT = 2;
}

/* the peasants on one kind of work (w wood, s stone, g gold, f food), from a click on its stock (#248) */
const JOBN = {
    w: "Woodcutter",
    s: "Stone miner",
    g: "Gold miner",
    f: "Farmer",
    p: "Farmer",
    r: "Repairer",
    b: "Builder",
    t: "Terraformer",
  },
  JOBR = { w: "Wood", s: "Stone", g: "Gold", f: "Food", p: "Food" };
export const HUD_LOOK = { cam: 0 };
export function selJob(j) {
  const P = sessionState.units.filter(
    (u) =>
      u.t === 0 &&
      u.type === "peasant" &&
      u.hp > 0 &&
      !u.shel &&
      (!MP.on || (u.pl | 0) === playersState.CURPL) &&
      (j === "f" ? u.job === "f" || u.job === "p" : u.job === j),
  );
  if (!P.length) {
    hudDisplayState.msgS = "Nobody works on it";
    hudDisplayState.msgT = 2;
    return;
  }
  sessionState.units.forEach((u) => (u.sel = false));
  P.forEach((u) => (u.sel = true));
  sessionState.mode = null;
  selectionState.selB = null;
  hudDisplayState.msgS = P.length + " x " + NAMES.peasant;
  hudDisplayState.msgT = 2;
}

export function selIdle() {
  const I = idleP();
  if (!I.length) {
    hudDisplayState.msgS = "No idle peasants";
    hudDisplayState.msgT = 2;
    return;
  }
  sessionState.units.forEach((u) => (u.sel = false));
  sessionState.mode = null;
  I.forEach((u) => (u.sel = true));
  /* pressed again within 4 s: the camera goes on to the next idle peasant (#248) */
  const now = performance.now();
  QCYC.idle = now - QCYC.idleT < 4000 ? QCYC.idle + 1 : 0;
  QCYC.idleT = now;
  const f = I[QCYC.idle % I.length];
  camMark();
  CAM.x = f.x / TS;
  CAM.z = f.y / TS;
  hudDisplayState.msgS = I.length + " idle peasant" + (I.length > 1 ? "s" : "") + " selected";
  hudDisplayState.msgT = 3;
}

function drawEnd(UW, UH) {
  const g = canvasesState.ctx.createLinearGradient(0, 0, 0, UH);
  g.addColorStop(0, "rgba(9,10,15,.8)");
  g.addColorStop(0.5, "rgba(24,8,12,.8)");
  g.addColorStop(1, "rgba(120,20,24,.78)");
  canvasesState.ctx.fillStyle = g;
  canvasesState.ctx.fillRect(0, 0, UW, UH);
  {
    const m = UW < 420 ? 4 : 10;
    kitFrame(m, m, UW - 2 * m, UH - 2 * m, UW >= 420);
  }
  hudState.uiHits = [];
  hudState.uiRects = [U(0, 0, UW, UH)];
  const cx = UW / 2,
    pw = Math.min(220, UW - 16);
  /* look 5B, three tiers laid out from one cursor (no fixed offsets, so the lines never overlap): 1 title + score, 2 details, 3 actions */
  const G = rulesState.GST,
    SB = statisticsState.SBR,
    nr = SB ? SB.top.length : 0,
    sc1 = 1.6,
    H1 = Math.round(9 * 3 * 1.25 * 0.86) + 11 + 11 + 8 + Math.round(9 * sc1 * 1.25 * 0.88) + 4,
    WV = G.wv && G.wv.length > 1 ? G.wv.slice(-40) : null,
    H2 = 10 + 4 * 12 + (WV ? 26 : 0) + (SB ? 12 + nr * 11 + 4 : 0),
    H3 = 10 + 22 + 6 + 22;
  let y = Math.max(6, Math.round((UH - (H1 + H2 + H3)) / 2)),
    ts = 3;
  while (ts > 1.3 && twH("Your kingdom fell!", ts) > UW - 16) ts -= 0.2;
  /* tier 1: title, who fell, one line of ambience, then the score */
  goldTitle("Your kingdom fell!", cx, y, TTS(ts), "center", UW - 24);
  y += TTS(ts) + 4;
  TC(THEME.n + " has fallen to the horde", cx, y, "#e0e0e0", 1);
  y += 13;
  TC(
    [
      "The last light goes out. Only the walls remember.",
      "The rebels will tell it: the bastion held until the end.",
      "Dawn did not come. Not this time.",
      "The horde walks on. The old world was lost twice.",
      "The banner of King Naraige falls, but it can be raised again.",
      "Rise again, King. The bastion needs you.",
    ][sessionState.waveN % 6],
    cx,
    y,
    "#c9b89a",
    0.85,
  );
  y += 16;
  {
    const a = "Score: ",
      b = String(sessionState.waveN * 100 + sessionState.kills),
      w = tw(a, sc1) + tw(b, sc1);
    T_(a, cx - w / 2, y, "#ffffff", sc1);
    T_(b, cx - w / 2 + tw(a, sc1), y, "#ffff55", sc1);
    y += Math.round(9 * sc1 * 1.25 * 0.88) + 8;
  }
  /* tier 2: details */
  canvasesState.ctx.fillStyle = UIT.gold;
  canvasesState.ctx.fillRect(Math.round(cx - 60), Math.round(y), 120, 1);
  y += 7;
  TC(
    "Waves survived: " +
      sessionState.waveN +
      "    Zombies slain: " +
      sessionState.kills +
      "    Best: wave " +
      sessionState.best.w,
    cx,
    y,
    "#e0e0e0",
    0.85,
  );
  y += 12;
  TC(
    "Earned: " +
      Math.round(G.g) +
      " gold    " +
      Math.round(G.w) +
      " wood    " +
      Math.round(G.s) +
      " stone    " +
      Math.round(G.f) +
      " food",
    cx,
    y,
    "#f0dca8",
    0.8,
  );
  y += 12;
  {
    const bu = gstBest(),
      nm = bu ? (bu[0] === "other" ? "Towers and cannons" : L(NAMES[bu[0]] || bu[0])) : "-",
      a1 = "Best unit: ",
      c1 = bu ? "(" + bu[1] + " kills)" : "",
      w1 = tw(a1, 0.8) + tw(nm, 0.8) + (c1 ? tw(c1, 0.8) + 6 : 0) + 4;
    let xx = cx - w1 / 2;
    T_(a1, xx, y, "#c4a37a", 0.8);
    xx += tw(a1, 0.8);
    T_(nm, xx, y, "#ffffff", 0.8);
    xx += tw(nm, 0.8) + 4;
    if (c1) T_(c1, xx, y, "#ffff55", 0.8);
    y += 12;
    TC(
      "Units lost: " + G.lost + (G.kl > 1 ? "   King Lv " + G.kl + "  Talents " + (G.kn | 0) : ""),
      cx,
      y,
      "#c4a37a",
      0.8,
    );
    y += 12;
  }
  if (WV) {
    /* the waves of this game as bars (#154): how many fell in each, the last forty */
    const mx = Math.max(1, ...WV),
      bw = Math.max(2, Math.min(8, Math.floor((pw - 20) / WV.length) - 1)),
      x0 = Math.round(cx - (WV.length * (bw + 1)) / 2);
    WV.forEach((v, i) => {
      const h = Math.max(1, Math.round((v / mx) * 16));
      canvasesState.ctx.fillStyle = i === WV.length - 1 ? "#ff7a5a" : UIT.gold;
      canvasesState.ctx.fillRect(x0 + i * (bw + 1), Math.round(y + 16 - h), bw, h);
    });
    y += 19;
    TC("Zombies slain, wave by wave", cx, y, "#c4a37a", 0.62);
    y += 7;
  }
  if (SB) {
    y += 2;
    TC(
      (SB.daily ? "Daily map" : "This map") + " - " + (SB.rank === 0 ? "NEW RECORD!" : "Best runs"),
      cx,
      y,
      SB.rank === 0 ? "#ffff55" : "#f0dca8",
      0.8,
    );
    y += 12;
    SB.top.forEach((r, i) => {
      TC("#" + (i + 1) + "   Wave " + r.w + "   " + r.k + " kills", cx, y, i === SB.rank ? "#ffffff" : "#c4a37a", 0.78);
      y += 11;
    });
    y += 4;
  }
  /* tier 3: actions */
  canvasesState.ctx.fillStyle = UIT.gold;
  canvasesState.ctx.fillRect(Math.round(cx - 60), Math.round(y), 120, 1);
  y += 9;
  /* co-op: the partner is still connected, so the rematch goes back to the lobby with them; alone it opens the new game screen */
  bevelBtn(cx - pw / 2, y, pw, 24, MP.conn ? "Rematch" : "Play again", "go", playAgain, {
    nav: false,
    sc: 0.95,
  });
  bevelBtn(
    cx - pw / 2,
    y + 30,
    pw,
    22,
    "Title Screen",
    "dark",
    () => {
      sessionState.inGame = false;
      sessionState.over = false;
      sessionState.started = false;
      rollWorld();
    },
    { nav: false, sc: 0.9 },
  );
}

/* achievement toasts, top right, one under the other; a toast never lies on the message line, an event or hint bar, the raid / boss bars or the quest panel:
   it goes under those that reach it (boxes noted since the last call, so a bar drawn after the toasts counts one frame later) */
function drawToasts(UW) {
  const BX = hudDisplayState.tbox;
  hudDisplayState.tbox = [];
  if (hudDisplayState.cbar) BX.push(hudDisplayState.cbar);
  if (hudDisplayState.qbox) BX.push(hudDisplayState.qbox);
  /* narrow screens: the quest panel is under them too */ let ty = settingsState.TOPH + 4;
  const TQ = (hudDisplayState.tq = { t: [], b: BX });
  /* read by tests/ui.js */ for (let i = 0; i < TOASTS.length; i++) {
    const o = TOASTS[i];
    o.t += UIDT;
    const T = o.t,
      sl = T < 0.35 ? 1 - T / 0.35 : T > 4.6 ? (T - 4.6) / 0.35 : 0;
    if (T > 4.95) {
      TOASTS.splice(i, 1);
      i--;
      continue;
    }
    const d = ACHD[o.k],
      w = Math.max(150, Math.max(tw(d[0], 0.9), twH("Achievement", 0.95)) + 40),
      h = 30,
      x = UW - w - 4 + sl * (w + 8);
    for (let k = 0; k < 4; k++)
      for (const b of BX)
        if (b[0] + b[2] > UW - w - 7 && ty < b[1] + b[3] + 2 && ty + h > b[1] - 2) ty = b[1] + b[3] + 3;
    const y = ty;
    ty += h + 4;
    TQ.t.push([UW - w - 4, y, w, h]);
    frame(x, y, w, h, PAN, 4);
    const ic =
      IC[
        o.k === "w1" || o.k === "w5" || o.k === "w10"
          ? "shield"
          : o.k === "k1" || o.k === "k100" || o.k === "k500"
            ? "sword"
            : o.k === "res"
              ? "upgrade"
              : o.k === "move"
                ? "home"
                : o.k === "keep"
                  ? "tower"
                  : o.k
      ] || IC.sword;
    if (ic) dIc(ic, x + 6, y + 7, 16);
    TTL("Achievement", x + 28, y + 4, 0.95);
    T_(d[0], x + 28, y + 17, "#ffffff", 0.85);
  }
}

/* ---- main HUD ---- (drawn with the menu skin of the title screen: night-blue bevel plates and gold borders, v101 #62) */
/* a visible button to call the next wave during the rest (#91; the key did it alone before): it shows the gold the call pays now */
function waveCallBar(UW, y) {
  if (
    wavesState.waveOn ||
    sessionState.peace ||
    !sessionState.inGame ||
    sessionState.waveT < 30 ||
    sessionState.waveN < 1 ||
    roleHooks.rider()
  )
    return 0;
  const b = Math.round((10 + sessionState.waveN * 4) * Math.max(1, sessionState.waveT / 200)),
    w = Math.min(210, UW - 16);
  pill(
    Math.round(UW / 2 - w / 2),
    y + 2,
    w,
    15,
    "Call the wave: +" + b + " gold",
    BTN,
    BTNH,
    () => callWave(),
    null,
    0.8,
  );
  return 19;
}

export function drawUI() {
  menuSkin(true);
  try {
    drawUIBody();
  } finally {
    menuSkin(false);
  }
}

function drawUIBody() {
  canvasesState.ctx.setTransform(hudDisplayState.UIS, 0, 0, hudDisplayState.UIS, 0, 0);
  canvasesState.ctx.imageSmoothingEnabled = true;
  hudState.uiHits = [];
  hudState.uiRects = [];
  hudDisplayState.utip = false;
  const UW = Math.floor(cv.width / hudDisplayState.UIS),
    UH = Math.floor(cv.height / hudDisplayState.UIS);
  guideWatch();
  if (!sessionState.started) {
    if (sitePickerState.picking) {
      titleBlur(false);
      if (NAV.active) navBegin(false);
      NAV.onEsc = null;
      drawPicker(UW, UH);
    } else drawTitle(UW, UH);
    canvasesState.ctx.setTransform(1, 0, 0, 1, 0, 0);
    return;
  }
  titleBlur(false);
  if (NAV.active) {
    navBegin(false);
    NAV.onEsc = null;
  }
  frame(-3, -3, UW + 6, 27, CHAT, 0);
  hudState.uiRects.push(U(0, 0, UW, 24));
  /* right cluster: menu / pause / speed */
  let rx = UW - 5;
  const tb = (w, ic, fn, tip, on) => {
    rx -= w;
    uiBtn(rx, 3, w, 17, BTN, BTNH, fn, tip, (x, y, W2, _H2) => dIc(ic, x + (W2 - 12) / 2, y + 2.5, 12), on);
    rx -= 3;
  };
  tb(18, IC.menu, openMenu, ["Main menu [Esc]"]);
  tb(
    18,
    IC.army,
    () => {
      troopPanelState.troopsOpen = !troopPanelState.troopsOpen;
      snd("click");
    },
    ["Troops [F2]", "Every unit and what it is doing"],
    troopPanelState.troopsOpen,
  );
  tb(
    18,
    IC.gear,
    () => {
      openMenu();
      settingsState.settingsOpen = true;
      settingsState.fromGame = true;
    },
    ["Settings"],
  );
  tb(
    18,
    sessionState.paused ? IC.play : IC.pause,
    () => {
      setPause(!sessionState.paused);
    },
    ["Pause [Space]"],
    sessionState.paused,
  );
  tb(18, sndOn ? IC.sound : IC.mute, toggleSound, ["Sound on/off [O]", "Right-click: the sound settings"]);
  /* right-click on the sound button opens the sound settings (#248) */
  hudState.uiHits[hudState.uiHits.length - 1].rfn = () => {
    openMenu();
    settingsState.settingsOpen = true;
    settingsState.fromGame = true;
    settingsDebug.tab(1);
  };
  rx -= 21;
  uiBtn(
    rx,
    3,
    21,
    17,
    BTN,
    BTNH,
    () => {
      if (!MP.on) sessionState.spd = (sessionState.spd % 3) + 1;
    },
    ["Game speed [F]", "Right-click: slower"],
    (x, y, W2) => TC("x" + sessionState.spd, x + W2 / 2, y + 4, sessionState.spd > 1 ? "#ffd23c" : "#fff", 0.95),
    sessionState.spd > 1,
  );
  /* right-click on the speed button goes the other way (#248) */
  hudState.uiHits[hudState.uiHits.length - 1].rfn = () => {
    if (!MP.on) sessionState.spd = ((sessionState.spd + 1) % 3) + 1;
  };
  rx -= 6;
  const wp = [
    ["Wave " + sessionState.waveN, "#d9b8ff"],
    [
      wavesState.waveOn
        ? wavesState.nightLv >= 0.5
          ? "Night"
          : wavesState.hordeD < 5000
            ? "Horde " + Math.round(wavesState.hordeD) + " tiles"
            : "Horde"
        : sessionState.peace
          ? "Peaceful"
          : "Next " + mmss(sessionState.waveT),
      wavesState.waveOn
        ? wavesState.nightLv >= 0.5
          ? "#9fb4ff"
          : "#ffb38a"
        : sessionState.waveT < 10 && ((sessionState.clockT * 3) | 0) % 2
          ? "#ff8a8a"
          : "#ffffff",
    ],
    [sessionState.nextL.map((L) => terrainState.ROUTES[L].dir).join(" "), "#ff7a7a"],
    [wxLabel(), SEASC[seasonIdx()]],
  ];
  const WPV = wavePreview();
  if (WPV.ev.length) wp.push([WPV.ev[0], "#ffcf6a"]);
  let wwid = 0;
  wp.forEach((p) => (wwid += tw(p[0], 0.95) + 10));
  /* wide screens: the block must leave the left 42 % to the stocks. When it is too long (long season or event name, translations) the
    weather goes first, then the last parts one by one (event, season, directions); the wave and its countdown always stay (the whole block used to vanish) */
  if (UW >= 560) {
    const fits = () => rx - wwid > UW * 0.42,
      se = wp[3];
    if (!fits() && se[0].indexOf(" - ") > 0) {
      wwid -= tw(se[0], 0.95);
      se[0] = se[0].split(" - ")[0];
      wwid += tw(se[0], 0.95);
    } /* first the weather after the season */
    while (wp.length > 2 && !fits()) {
      wwid -= tw(wp.pop()[0], 0.95) + 10;
    }
  }
  /* narrow screens (touch scale): when the wave texts would run under the buttons they get their own strip below them */
  const wrap = UW < 560 && wwid + (UW - rx) > UW - 8,
    ex = wrap ? 14 : 0;
  if (wrap) frame(3, 22, UW - 6, 15, CHAT, 6);
  if (UW < 560 || rx - wwid > UW * 0.42 || wp.length <= 2) {
    let x = UW < 560 ? 6 : rx - wwid;
    const wy = wrap ? 25 : 7;
    wp.forEach((p) => {
      const w0 = tw(p[0], 0.95) + 10;
      if (wrap && x + w0 > UW - 6) return;
      T_(p[0], x, wy, p[1], 0.95);
      x += w0;
    });
    if (UW >= 560) rx -= wwid + 4;
    hudState.uiHits.push({
      ...U(UW < 560 ? 6 : rx, wrap ? 22 : 3, wrap ? UW - 12 : wwid, wrap ? 15 : 17),
      tip: ["Next wave", "Zombies come along the red lines", "Wave " + WPV.n + " brings:"].concat(
        WPV.kinds,
        WPV.ev.length ? ["Event:"].concat(WPV.ev, WPV.boss ? [WPV.boss] : []) : [],
        /* the two waves after it, in a line each (suggestion 151) */
        /* the Strategist King (talent 13) sees two more */
        (plHas(LPL(), 13) ? [1, 2, 3, 4] : [1, 2]).map((d) => {
          const P = wavePreview(WPV.n + d),
            nw = P.kinds.filter((k) => !WPV.kinds.includes(k));
          return "Wave " + P.n + " - " + (P.ev.length ? P.ev.join(" - ") : nw.length ? nw.join(" - ") : "Same horde");
        }),
        /* the bounty of this wave (suggestion 228) */
        (() => {
          const c = aliveC().find((q) => (q.pl | 0) === LPL()),
            b = c && c.bty;
          return b && b[5] ? ["Bounty", bountyText(b), "Reward: " + b[4] + " gold"] : [];
        })(),
        /* a request of someone of the kingdom (suggestion 225) */
        (() => {
          const c = aliveC().find((q) => (q.pl | 0) === LPL());
          return c && c.req ? ["Request", reqText(c.req)] : [];
        })(),
        sessionState.CS && sessionState.CS.dly ? ["Rule of the day", DAILY[sessionState.CS.dly]] : [],
        ["Click: to the portals one after another"],
      ),
      /* a click goes to the portals of the hordes, one after another (#248) */
      fn: () => {
        const P = sessionState.portals || [];
        if (!P.length) {
          hudDisplayState.msgS = "No portal yet";
          hudDisplayState.msgT = 2;
          return;
        }
        QCYC.portal = ((QCYC.portal | 0) + 1) % P.length;
        camMark();
        CAM.x = P[QCYC.portal].x;
        CAM.z = P[QCYC.portal].y;
      },
    });
  }
  let x = 6;
  {
    const nmw = Math.min(90, tw(THEME.n, 0.9) + 4);
    if (UW >= 560) {
      canvasesState.ctx.drawImage(bannerIcon(), x, 2, 13, 19.5);
      T_(THEME.n, x + 17, 7, "#fff", 0.9);
      hudState.uiHits.push({
        ...U(x, 2, 17 + nmw, 20),
        tip: ["Your kingdom", "Banner on your castle, towers and gates"],
      });
      x += 21 + nmw;
    }
  }
  const two = UW < 560;
  settingsState.TOPH = two ? 46 + ex : 28;
  let ry = 3;
  if (two) {
    hudState.uiRects.push(U(0, 22, UW, 19 + ex));
    frame(3, 22 + ex, UW - 6, 19, CHAT, 6);
    x = 9;
    rx = UW - 6;
    ry = 23 + ex;
  }
  /* big stocks: 12345 -> 12.3k, 1234567 -> 1.2M when the full number would push the next stock out of the bar (v101: stocks used to vanish) */
  const shortN = (v) => {
    const a = Math.abs(v);
    if (a >= 1e6) return (v / 1e6).toFixed(a >= 1e7 ? 0 : 1) + "M";
    if (a >= 1e4) return (v / 1e3).toFixed(a >= 1e5 ? 0 : 1) + "k";
    return String(v);
  };
  const stocks = [sessionState.res.g, sessionState.res.w, sessionState.res.s, Math.floor(sessionState.res.f || 0)],
    pop0 = popUsed(LPL()) + "/" + popCap(LPL()),
    need =
      stocks.reduce((a, v) => a + 16 + tw(v) + 10, 0) +
      62 +
      (16 + tw(pop0) + 10) +
      (16 + tw(sessionState.units.filter((u) => u.t === 1).length + SW.n) + 10) +
      (16 + tw(sessionState.kills) + 10),
    compact = x + need > rx - 4;
  /* a short row (the King's bar takes the middle of the top): the items stand closer */
  const gap = compact ? 6 : 10;
  const item = (ic, s, col, tip, fn) => {
    let n = 16 + tw(s) + gap;
    if (typeof s === "number" && compact && Math.abs(s) >= 1e4) {
      tip = tip.concat([String(s)]);
      s = shortN(s);
      n = 16 + tw(s) + gap;
    }
    if (x + n > rx - 4) return;
    dIc(ic, x, ry + 2, 13);
    T_(s, x + 16, ry + 3.5, col);
    hudState.uiHits.push(fn ? { ...U(x, ry, n - 4, 17), tip, fn } : { ...U(x, ry, n - 4, 17), tip });
    x += n;
  };
  /* a click on a stock selects the peasants who bring it in (#248) */
  item(IC.coin, sessionState.res.g, "#ffd23c", ["Gold", "Click: select the gold miners"], () => selJob("g"));
  item(IC.wood, sessionState.res.w, "#e8b27a", ["Wood", "Click: select the woodcutters"], () => selJob("w"));
  item(IC.stone, sessionState.res.s, "#d4dae6", ["Stone", "Click: select the stone miners"], () => selJob("s"));
  item(
    IC.food,
    Math.floor(sessionState.res.f || 0),
    "#f2c14e",
    ["Food", "Farms make it while a peasant works them", "Every unit costs food to train", "Click: select the farmers"],
    () => selJob("f"),
  );
  {
    const hf =
      Math.max(0, sessionState.CS.hp + (sessionState.CS2 ? sessionState.CS2.hp : 0)) /
      (sessionState.CS.max + (sessionState.CS2 ? sessionState.CS2.max : 0));
    /* the population comes before the castle's hearts: with the King's bar on top the row is short, and the population went out of it
       (the King, v105: "on ne voit plus la limite de population"). The hearts take the small bar when they would push it out */
    const popW = 16 + tw(pop0) + gap;
    if (x + 86 + popW < rx - 4) {
      hearts(x, ry + 4.5, hf, 10);
      hudState.uiHits.push({
        ...U(x, ry, 80, 17),
        tip: ["Castle health", "Do not let it fall", "Click: back to the castle"],
        fn: home,
      });
      x += 86;
    } else if (x + 62 + popW < rx - 4) {
      dIc(IC.heart, x, ry + 2, 13);
      bar(x + 16, ry + 4.5, 38, hf, "#ff6a6a", "#c01f2f");
      hudState.uiHits.push({
        ...U(x, ry, 56, 17),
        tip: ["Castle health", "Do not let it fall", "Click: back to the castle"],
        fn: home,
      });
      x += 62;
    } else if (x + 38 + popW < rx - 4) {
      dIc(IC.heart, x, ry + 2, 13);
      bar(x + 16, ry + 4.5, 18, hf, "#ff6a6a", "#c01f2f");
      hudState.uiHits.push({
        ...U(x, ry, 36, 17),
        tip: ["Castle health", "Do not let it fall", "Click: back to the castle"],
        fn: home,
      });
      x += 38;
    }
  }
  {
    const pu = popUsed(LPL()),
      pc = popCap(LPL());
    item(
      IC.bed,
      pu + "/" + pc,
      /* orange from 90 % (suggestion 18), red when full */
      pu >= pc ? "#ff8a7a" : pu >= pc * 0.9 ? "#ffb35c" : "#f2e2c0",
      [
        "Population",
        "Houses raise the limit (+6 each)",
        "and every new unit costs food",
        "Click: select every peasant",
      ],
      selPeas,
    );
  }
  item(
    IC.skull,
    sessionState.units.filter((u) => u.t === 1).length + SW.n,
    "#c4ee98",
    ["Zombies alive", "Click: to the last attack"],
    () => dispatchEvent(new KeyboardEvent("keydown", { key: "Tab" })),
  );
  item(IC.sword, sessionState.kills, "#fbf0dc", ["Zombies slain"]);
  /* build menu */
  /* the dragon rider builds nothing: no menu */
  const rider = roleHooks.rider(),
    ML = rider ? [] : menuItems(),
    tbo = tabState.on && !rider,
    narrow = UW < 340,
    mw = narrow ? 100 : 150,
    mh = Math.round((mw * TH) / TW),
    availW = narrow ? UW - 8 : UW - mw - 30,
    f0 = flow(ML, 0, 0, availW - 8, tbo),
    ph = f0.h + 10,
    py = UH - ph - 6,
    pw = Math.max(f0.w + 10, tbo ? tabsWidth() + 10 : 0),
    px = narrow ? 4 : Math.max(4, (UW - mw - 18 - pw) >> 1);
  flow(ML, px + 5, py + 5, availW - 8, tbo);
  if (!rider) {
    frame(px, py, pw, ph, INV, 6);
    hudState.uiRects.push(U(px, py, pw, ph));
  }
  if (tbo) drawTabs(px, py, pw);
  for (const it of ML) if (it.gap === undefined) drawItem(it);
  const S2 = sel(),
    tbh = tbo ? TABH : 0;
  let sy = py - 4 - tbh;
  const QB = sessionState.queue.filter((q) => q.b === curB());
  if (QB.length) sy -= 22;
  if (narrow) {
    const yb0 = py - mh - 9 - 3 - 19 - 19;
    sy = Math.min(sy, yb0 - 3);
  }
  if (S2.length && !sessionState.over) {
    const cnt = {};
    S2.forEach((u) => (cnt[u.type] = (cnt[u.type] || 0) + 1));
    const txt = Object.entries(cnt)
        .map(([k, v]) => v + " " + L(v > 1 ? PLUN[k] || NAMES[k] : NAMES[k]))
        .join(", "),
      hint = S2.some((u) => u.type === "archer")
        ? "Right-click a wall, gate or tower to garrison"
        : S2.some((u) => u.type === "peasant")
          ? "Right-click a resource to harvest, a building to repair"
          : S2.some((u) => u.type === "captain")
            ? "[G] group nearby soldiers behind the captain"
            : "Right-click to move or attack, Alt + right-click to patrol",
      w = Math.max(tw(txt, 0.9), tw(hint, 0.78)) + 14;
    frame(px, sy - 26, w, 26, CHAT, 5);
    T_(txt, px + 7, sy - 22, "#ffff55", 0.9);
    T_(hint, px + 7, sy - 11, "#e0e0e0", 0.78);
    hudState.uiRects.push(U(px, sy - 26, w, 26));
  }
  if (QB.length)
    QB.forEach((q, i) => {
      const bx = px + i * 20,
        by = py - 23 - tbh;
      frame(bx, by, 18, 18, SLOT, 4);
      dIc(IC[q.type], bx + 2, by + 1.5, 14);
      canvasesState.ctx.fillStyle = "#000";
      canvasesState.ctx.fillRect(bx + 2, by + 14, 14, 3);
      if (i === 0) {
        canvasesState.ctx.fillStyle = "#55ff55";
        canvasesState.ctx.fillRect(bx + 2, by + 14, Math.max(1, Math.round(14 * (1 - q.left / q.tot))), 2);
      }
      hudState.uiHits.push({
        ...U(bx, by, 18, 18),
        fn: () => {},
        rfn: () => cancelTrain(q.b.sid, i),
        /* the name and the time left in the tip (#248) */
        tip: [
          NAMES[q.type] || q.type,
          i === 0 ? "Ready in " + Math.ceil(q.left) + " s" : "Takes " + Math.ceil(q.tot) + " s",
          "Right-click to cancel",
          "Refunds the full cost",
        ],
      });
    });
  /* minimap = world map */
  const mx2 = UW - mw - 9,
    my2 = narrow ? py - mh - 9 : UH - mh - 9;
  frame(mx2 - 4, my2 - 4, mw + 8, mh + 8, MAPF, 5);
  /* in the close view of the King the map is round and turns with the camera, what he faces on top (#210) */
  mmRot.a = roleHooks.close() ? CAM.yaw + Math.PI : 0;
  if (mmRot.a) {
    const g = canvasesState.ctx,
      cx = mx2 + mw / 2,
      cy = my2 + mh / 2;
    g.save();
    g.beginPath();
    g.arc(cx, cy, Math.min(mw, mh) / 2, 0, 6.2832);
    g.clip();
    g.translate(cx, cy);
    g.rotate(mmRot.a);
    g.translate(-cx, -cy);
  }
  drawWorld(mx2, my2, mw, mh, false);
  if (mmRot.a) {
    canvasesState.ctx.restore();
    mmRot.a = 0;
  }
  mmRect = U(mx2, my2, mw, mh);
  hudState.uiRects.push(U(mx2 - 3, my2 - 3, mw + 6, mh + 6));
  const bw2 = (mw + 6 - 3) / 2,
    ya = my2 - 3 - 19;
  uiBtn(
    mx2 - 3,
    ya,
    bw2,
    17,
    GRN,
    GRNH,
    home,
    ["Back to base [H]", "Centers the camera on your castle"],
    (x, y, _w) => {
      dIc(IC.compass, x + 4, y + 2.5, 12);
      T_("Base", x + 19, y + 4, "#fff", 0.95);
    },
  );
  uiBtn(
    mx2 - 3 + bw2 + 3,
    ya,
    bw2,
    17,
    BTN,
    BTNH,
    () => {
      sessionState.showMap = true;
    },
    ["World map [M]", "See the whole world, spawns and routes"],
    (x, y, _w) => {
      dIc(IC.map, x + 4, y + 2.5, 12);
      T_("Map", x + 19, y + 4, "#fff", 0.95);
    },
  );
  /* HUD_LOOK.cam (board of the review pass #250): 0 the four camera buttons over the map, 1 none of them with a mouse (the wheel,
     Ctrl + wheel and the keys do it; a touch screen keeps them) */
  const camB = !HUD_LOOK.cam || inputState.touch,
    qw = (mw + 6 - 9) / 4,
    yb = camB ? ya - 19 : ya;
  if (camB)
    [
      [IC.zoomIn, () => camZoom(-1), "Zoom in"],
      [IC.zoomOut, () => camZoom(1), "Zoom out"],
      [
        IC.rotL,
        () => {
          CAM.yaw += 0.4;
        },
        "Turn camera left [" + kdisp(KB.rotL) + "]",
      ],
      [
        IC.rotR,
        () => {
          CAM.yaw -= 0.4;
        },
        "Turn camera right [" + kdisp(KB.rotR) + "]",
      ],
    ].forEach(([ic, fn, t], i) =>
      uiBtn(mx2 - 3 + i * (qw + 3), yb, qw, 17, BTN, BTNH, fn, [t], (x, y, w) =>
        dIc(ic, x + (w - 12) / 2, y + 2.5, 12),
      ),
    );
  /* zombies still on the island during a raid, on the map (suggestion 181) */
  if (wavesState.waveOn && !sessionState.over) {
    let rem = SW.n + swPending();
    for (const u of sessionState.units) if (u.t === 1 && u.hp > 0) rem++;
    if (rem > 0) {
      const s = String(rem),
        w = tw(s, 0.8) + 22;
      canvasesState.ctx.fillStyle = "rgba(0,0,0,.6)";
      canvasesState.ctx.fillRect(mx2 + 2, my2 + mh - 16, w, 14);
      dIc(IC.skull, mx2 + 4, my2 + mh - 15, 12);
      T_(s, mx2 + 19, my2 + mh - 13, "#c4ee98", 0.8);
    }
  }
  /* the card starts under the centre bars (King's panel, hints, the message line) where it would reach them: last frame's band;
     when there is no room left under them it stays at the top as before (review #249) */
  if (!narrow) {
    const cb = hudDisplayState.cbar,
      cx = UW - Math.min(210, Math.round(UW * 0.34)) - 8,
      low = cb && cx < cb[0] + cb[2] + 4 ? cb[1] + cb[3] + 20 : 0;
    if (!(low && drawUnitCard(UW, UH, low, yb - 8))) drawUnitCard(UW, UH, settingsState.TOPH + 18, yb - 8);
  }
  /* touch: floating camera (one-finger pan on/off) and cancel (build mode, selection) buttons, 44 css px, left edge */
  if (inputState.touch && !sessionState.showMap && !sessionState.over) {
    const fz = Math.max(24, Math.ceil((44 * inputState.DPR) / hudDisplayState.UIS)),
      fy0 = Math.round(UH * 0.36),
      can = !!(sessionState.mode || sel().length);
    uiBtn(
      4,
      fy0,
      fz,
      fz,
      BTN,
      BTNH,
      () => {
        inputState.panMode = !inputState.panMode;
        hudDisplayState.msgS = inputState.panMode ? "Pan mode: drag moves the camera" : "Select mode: drag draws a box";
        hudDisplayState.msgT = 2;
      },
      ["Move camera", "One finger drags the view"],
      (x, y, w, h) => dIc(IC.pan, x + (w - 14) / 2, y + (h - 14) / 2, 14),
      inputState.panMode,
    );
    if (can)
      uiBtn(
        4,
        fy0 + fz + 4,
        fz,
        fz,
        RDB,
        BTNH,
        () => {
          sessionState.mode = null;
          for (const u of sessionState.units) u.sel = false;
          selectionState.selB = null;
          selectionState.castleSel = false;
          inputState.panMode = false;
        },
        ["Cancel", "Clear build mode and selection"],
        (x, y, w, h) => dIc(IC.close, x + (w - 14) / 2, y + (h - 14) / 2, 14),
      );
  }
  if (troopPanelState.troopsOpen) drawTroops(UW, UH);
  if (convoyPanelState.convoyOpen) drawConvoy(UW, UH);
  if (diagnosticsState.devOpen) drawDev(UW, UH);
  questPanel(UW, UH);
  buildQueue(UW, UH);
  /* banners & hints */
  let bossY = 0;
  if (wavesState.WAVEZ > 0 && !sessionState.over) {
    let rem = SW.n + swPending();
    for (const u of sessionState.units) if (u.t === 1 && u.lane >= 0) rem++;
    if (rem > 0) {
      const bw = Math.min(182, UW - 40),
        bx = Math.round((UW - bw) / 2),
        by = settingsState.TOPH + 13;
      TC("Raid - Wave " + sessionState.waveN + "  (" + rem + " left)", UW / 2, settingsState.TOPH + 2, "#ffffff", 0.85);
      canvasesState.ctx.fillStyle = "#000";
      canvasesState.ctx.fillRect(bx - 1, by - 1, bw + 2, 7);
      canvasesState.ctx.fillStyle = "#4a0e0e";
      canvasesState.ctx.fillRect(bx, by, bw, 5);
      const fw = Math.max(1, Math.round(bw * Math.min(1, rem / wavesState.WAVEZ)));
      canvasesState.ctx.fillStyle = "#d81e1e";
      canvasesState.ctx.fillRect(bx, by, fw, 5);
      canvasesState.ctx.fillStyle = "#ff6a6a";
      canvasesState.ctx.fillRect(bx, by, fw, 1);
      canvasesState.ctx.fillStyle = "rgba(0,0,0,.35)";
      for (let k = 1; k < 10; k++) canvasesState.ctx.fillRect(bx + Math.round((bw * k) / 10), by, 1, 5);
      bossY = 22;
    } else wavesState.WAVEZ = 0;
  }
  if (!sessionState.over) bossY += bossBar(UW, settingsState.TOPH + bossY);
  bossY += objBar(UW, settingsState.TOPH + bossY);
  bossY += kingBar(UW, settingsState.TOPH + bossY);
  bossY += roleHooks.towerBar(UW, settingsState.TOPH + bossY);
  bossY += roleHooks.bar(UW, settingsState.TOPH + bossY);
  if (!sessionState.over) bossY += waveCallBar(UW, settingsState.TOPH + bossY);
  bossY += hintBar(UW, settingsState.TOPH + bossY);
  if (!sessionState.over) bossY += eventBar(UW, settingsState.TOPH + bossY);
  /* where the quest panel (left, 184 wide) reaches the centre bars, it sits under them next frame, one message line lower */
  hudDisplayState.barsH = bossY > 0 && Math.min(184, UW - 8) + 10 > UW / 2 - 116 ? bossY + 20 : 0;
  /* the band taken by those centre bars, as wide as the King's six skills (the quest marker keeps its arrows off it) */
  hudDisplayState.cbar = bossY > 0 ? [UW / 2 - 130, settingsState.TOPH, 260, bossY] : null;
  if (!sessionState.over) {
    const msg = sessionState.mode
      ? "Place " +
        NAMES[
          sessionState.mode === "gate" && hudDisplayState.gate2
            ? "gate2"
            : sessionState.mode === "tower" && hudDisplayState.tower1
              ? "tower1"
              : sessionState.mode
        ] +
        (sessionState.mode === "gate"
          ? hudDisplayState.gate2
            ? " - 16 tiles: two towers and a wide passage, [R] rotates"
            : " - 12 tiles: two towers and a passage, [R] rotates"
          : sessionState.mode === "movec"
            ? " - click the new centre of your castle"
            : sessionState.mode === "ballista" || sessionState.mode === "trebuchet"
              ? " on a tower - [R] sets facing"
              : sessionState.mode === "raise" || sessionState.mode === "dig"
                ? " - paint tiles"
                : sessionState.mode === "ramp"
                  ? " - one block that climbs 1 level, [R] turns it"
                  : sessionState.mode === "demolish"
                    ? " - click a building"
                    : sessionState.mode === "upgrade"
                      ? " - click or drag over wood buildings"
                      : "") +
        " - click a tile - right-click or Esc cancels"
      : hudDisplayState.msgT > 0
        ? hudDisplayState.msgS
        : sessionState.time < 30
          ? "Select peasants, then right-click a tree, rock or gold to harvest"
          : "";
    if (hudDisplayState.msgT > 0 && hudDisplayState.msgS && hudDisplayState.msgS !== MSGL[MSGL.length - 1]) {
      MSGL.push(hudDisplayState.msgS);
      if (MSGL.length > 25) MSGL.shift();
    }
    if (msg && sessionState.bannerT <= 0) {
      canvasesState.ctx.globalAlpha =
        sessionState.mode || hudDisplayState.msgT > 0 ? 1 : Math.min(1, (18 - sessionState.time) / 3);
      const my = settingsState.TOPH + bossY,
        qb = hudDisplayState.qbox,
        lx = qb && my < qb[1] + qb[3] + 2 && my + 16 > qb[1] - 2 && UW - qb[0] - qb[2] >= 210 ? qb[0] + qb[2] + 3 : 0;
      /* beside the quest panel when it would cover it */ let ms = 0.95;
      while (ms > 0.55 && tw(msg, ms) + 16 > UW - 6 - lx) ms -= 0.05;
      const w = tw(msg, ms) + 16,
        mx = Math.max(Math.round((UW - w) / 2), lx);
      frame(mx, my, w, 16, CHAT, 8);
      TC(msg, mx + w / 2, my + 4, "#ffffff", ms);
      canvasesState.ctx.globalAlpha = 1;
      topBox(mx, my, w, 16);
    }
    if (sessionState.bannerT > 0) {
      canvasesState.ctx.globalAlpha = Math.min(1, sessionState.bannerT * 1.2);
      let bs = 3.4;
      while (bs > 1.6 && tw(sessionState.bannerS, bs) > UW - 20) bs -= 0.2;
      let b2 = 1.15;
      while (b2 > 0.6 && tw(sessionState.bannerS2, b2) > UW - 20) b2 -= 0.05;
      /* under the raid bars and the event bar (a caravan or envoys come with the wave: the banner used to lie on their two buttons) */ let yb =
        Math.max(settingsState.TOPH + 8, UH * 0.2);
      for (const b of hudDisplayState.tbox)
        if (b[3] >= 30 && b[1] < yb + 9 * bs && b[1] + b[3] + 5 > yb) yb = b[1] + b[3] + 5;
      /* and under the centre bars (King, dragon gauges, call-wave button): with the dragon's three rows they reach lower than a fifth of the screen (#95) */
      const cb = hudDisplayState.cbar;
      if (cb && yb < cb[1] + cb[3] + 6) yb = cb[1] + cb[3] + 6;
      hudDisplayState.bny = yb;
      TC(sessionState.bannerS, UW / 2, yb, "#ff5555", bs);
      TC(sessionState.bannerS2, UW / 2, yb + 9 * bs + 6, "#ffff55", b2);
      canvasesState.ctx.globalAlpha = 1;
    }
    if (sessionState.paused) {
      canvasesState.ctx.fillStyle = "rgba(0,0,0,.35)";
      canvasesState.ctx.fillRect(0, 0, UW, UH);
      TC("Game Paused", UW / 2, UH * 0.36, "#ffffff", 2.2);
      TC(
        backgroundLoopState.autoPaused ? "Click anywhere or press Space to resume" : "Press Space to resume",
        UW / 2,
        UH * 0.36 + 28,
        "#a0a0a0",
        0.95,
      );
    }
  }
  const hv = inputState.touch
    ? hudState.tipKey && performance.now() < hudState.tipT
      ? hudState.uiHits.find((h) => h.tip && (h.x | 0) + "," + (h.y | 0) + "," + (h.w | 0) === hudState.tipKey)
      : null
    : hudState.uiHits.find((h) => h.tip && inR(inputState.mouse, h));
  if (hv && !sessionState.over && !sessionState.showMap) {
    const ln = hv.tip,
      cpp = hv.cost ? costParts(hv.cost) : null,
      cw0 = cpp ? cpp.reduce((q, p) => q + tw(p[0], 0.9) + 12, 0) : 0,
      w = Math.max(cw0, ...ln.map((s) => tw(s, 0.9))) + 14,
      h = ln.length * 11 + 8;
    const tx = Math.min(UW - w - 2, Math.max(2, Math.round(hv.x / hudDisplayState.UIS)));
    let ty = Math.round(hv.y / hudDisplayState.UIS) - h - 4;
    if (ty < 26) ty = Math.round((hv.y + hv.h) / hudDisplayState.UIS) + 4;
    frame(tx, ty, w, h, TIPP, UIT.rad.small);
    ln.forEach((s, i) => {
      if (cpp && i === ln.length - 1) {
        drawCost(cpp, tx + 7, ty + 5 + i * 11, w - 14, 0.9, 9);
      } else T_(s, tx + 7, ty + 5 + i * 11, i ? "#aaaaaa" : "#ffffff", 0.9);
    });
  }
  /* what an enemy is, under the pointer (#215): its name, its life and its blow; only what the kingdom sees, never on touch */
  if (
    !hv &&
    !inputState.touch &&
    !sessionState.over &&
    !sessionState.showMap &&
    qpref("utp", true) &&
    !hudState.uiHits.some((h) => inR(inputState.mouse, h))
  ) {
    let b = null,
      bd = 22 * inputState.DPR;
    /* and one of yours (#248): its name, its life, its blow and its reach */
    for (const u of sessionState.units)
      if (
        ((u.t === 1 && visibleAt(u.x, u.y)) ||
          (u.t === 0 && !u.shel && !u.gar && inputState.still > 0.45 && inputState.still < 8)) &&
        u.hp > 0
      ) {
        const q = scr(u.x / TS, (u.dy || 0) + 0.4, u.y / TS);
        if (!q.ok) continue;
        const dd = Math.hypot(q.x - inputState.mouse.x, q.y - inputState.mouse.y);
        if (dd < bd) {
          bd = dd;
          b = u;
        }
      }
    if (b) {
      const d = T[b.type],
        own = b.t === 0,
        ln = [
          own
            ? (L(NAMES[b.type] || b.type) || "").replace(/^./, (c) => c.toUpperCase())
            : L(
                b.boss ? "Boss" : b.chief ? "Chieftain" : b.ram ? "Ram bearer" : ZXN[b.zx] || ENAME[b.type] || "Zombie",
              ),
          L("Health") + ": " + Math.ceil(b.hp) + " / " + Math.max(Math.ceil(b.hp), b.max || d.hp),
          L("Damage") + ": " + Math.round(b.dmg || d.dmg || 0),
        ];
      if (d.rng >= 40) ln.push(L("Range") + ": " + Math.round(d.rng / TS) + " " + L("tiles"));
      /* his kills, and a name once he is a veteran of four (suggestions 60, 97) */
      if (own && b.type !== "peasant" && b.type !== "king" && b.xp > 0) {
        ln.push(L("Kills") + ": " + b.xp);
        if (b.xp >= 4) ln[0] = VETN[(b.uid | 0) % VETN.length] + " - " + ln[0];
      }
      /* the King's gear won on the bosses (suggestion 236) */
      if (b.squ) ln.push(L("Squire of the King"));
      if (own && b.merc) ln.push(L("Mercenary"));
      if (own && b.milT) ln.push(L("Militiaman"));
      if (b.type === "king" && b.gear) GEARN.forEach((n, i) => (b.gear >> i) & 1 && ln.push(L(n)));
      /* the stance of a soldier of yours */
      if (own && b.type !== "peasant" && b.stn) ln.push(L(NAMES[b.stn] || b.stn));
      /* what a peasant of yours is doing, and what he carries */
      if (own && b.type === "peasant") {
        ln.push(L(b.role ? JOBN[b.role] || "Builder" : JOBN[b.job] || (b.o ? "Walking" : "Idle")));
        if (b.carry && JOBR[b.cj]) ln.push(L("Carrying " + JOBR[b.cj]));
      }
      /* out of sight, in the fog, an enemy is only a shape (suggestion 189) */
      if (!own && b.t === 1 && !visibleAt(b.x, b.y)) ln.splice(0, ln.length, L("Something moves in the fog"));
      hudDisplayState.utip = true;
      const w = Math.max(...ln.map((s) => tw(s, 0.9))) + 14,
        h = ln.length * 11 + 8,
        tx = Math.min(UW - w - 2, Math.max(2, Math.round(inputState.mouse.x / hudDisplayState.UIS) + 12)),
        ty = Math.max(26, Math.round(inputState.mouse.y / hudDisplayState.UIS) - h - 6);
      frame(tx, ty, w, h, TIPP, UIT.rad.small);
      ln.forEach((s, i) => T_(s, tx + 7, ty + 5 + i * 11, i ? "#aaaaaa" : own ? "#9fe39f" : "#e0a0ff", 0.9));
    }
  }
  drawToasts(UW);
  for (const f of HUDX) f(UW, UIDT);
  fxGameIn(UW, UH);
  if (sessionState.showMap) drawMapModal(UW, UH);
  else {
    questLog(UW, UH);
    roleHooks.panel(UW, UH);
  }
  if (sessionState.over) drawEnd(UW, UH);
  canvasesState.ctx.setTransform(1, 0, 0, 1, 0, 0);
}

export function drawBars() {
  canvasesState.ctx.setTransform(1, 0, 0, 1, 0, 0);
  const k = Math.max(1, inputState.DPR);
  let drew = 0;
  const bar2 = (x, y, w, f, c) => {
    drew = 1;
    const cx = canvasesState.ctx,
      x0 = Math.round(x - w / 2),
      y0 = Math.round(y),
      h = 2 * k + 1,
      SEG = 10,
      gap = Math.max(1, Math.round(k * 0.75));
    /* pixel segments (10 cells) with a bevel: outline, dark well, lit top edge, shaded bottom edge */
    cx.fillStyle = "#000";
    cx.fillRect(x0 - 1, y0 - 1, w + 2, h + 2);
    cx.fillStyle = "#2b2b2b";
    cx.fillRect(x0, y0, w, h);
    const ff = Math.max(0, Math.min(1, f)),
      n = ff <= 0 ? 0 : Math.max(1, Math.ceil(ff * SEG - 1e-6)),
      sw = (w - gap * (SEG - 1)) / SEG;
    for (let i = 0; i < n; i++) {
      const sx = Math.round(x0 + i * (sw + gap)),
        ex = Math.round(x0 + i * (sw + gap) + sw),
        cw = Math.max(1, ex - sx);
      cx.fillStyle = c;
      cx.fillRect(sx, y0, cw, h);
      cx.fillStyle = "rgba(255,255,255,.38)";
      cx.fillRect(sx, y0, cw, Math.max(1, Math.round(k * 0.6)));
      cx.fillStyle = "rgba(0,0,0,.32)";
      cx.fillRect(sx, y0 + h - Math.max(1, Math.round(k * 0.6)), cw, Math.max(1, Math.round(k * 0.6)));
    }
  };
  /* bars: the hurt, the selected ones always, and every unit with the option "Health bars: Always" (#248) */
  /* Alt held shows them all for a moment */
  const allB = qpref("hba", false) || keys.alt;
  for (const u of sessionState.units) {
    const m = T[u.type].hp;
    if ((u.hp >= m && !u.sel && !(allB && u.t === 0)) || u.hp <= 0 || u.shel) continue;
    const md = u.m && u.m.userData.mdl,
      q = scr(u.x / TS, (u.dy || 0) + (md ? md.h * (md.sc || 1.35) * UNITK : 0.8) + 0.1, u.y / TS);
    if (q.ok)
      bar2(
        q.x,
        q.y,
        (u.type === "brute" ? 26 : 16) * k,
        u.hp / m,
        u.t === 1 ? cb("#c66bff", "#cc79a7") : u.t === 2 ? cb("#e8c040", "#f0e442") : cb("#6fdc6f", "#56b4e9"),
      );
  }
  /* loot on the ground (suggestions 21, 22): gold coins and chests, bobbing a little */
  if (sessionState.LOOT && sessionState.LOOT.length) {
    const cx = canvasesState.ctx,
      bob = Math.sin(performance.now() / 300) * 2 * k;
    for (const o of sessionState.LOOT) {
      if (!visibleAt(o.x, o.y)) continue;
      const q = scr(o.x / TS, 0.25, o.y / TS);
      if (!q.ok) continue;
      drew = 1;
      if (o.k === "c") {
        cx.fillStyle = "#000";
        cx.fillRect(q.x - 7 * k, q.y - 6 * k + bob, 14 * k, 11 * k);
        cx.fillStyle = "#8a5a2b";
        cx.fillRect(q.x - 6 * k, q.y - 5 * k + bob, 12 * k, 9 * k);
        cx.fillStyle = "#e9b93c";
        cx.fillRect(q.x - 6 * k, q.y - 2 * k + bob, 12 * k, 2 * k);
        cx.fillRect(q.x - 1 * k, q.y - 3 * k + bob, 2 * k, 4 * k);
      } else {
        cx.fillStyle = "#000";
        cx.beginPath();
        cx.arc(q.x, q.y + bob, 4.5 * k, 0, 6.283);
        cx.fill();
        cx.fillStyle = "#ffd23c";
        cx.beginPath();
        cx.arc(q.x, q.y + bob, 3.5 * k, 0, 6.283);
        cx.fill();
        cx.fillStyle = "#fff3b0";
        cx.fillRect(q.x - 1 * k, q.y - 2 * k + bob, 1.5 * k, 1.5 * k);
      }
    }
  }
  /* where the selected units are going (#248): a faint line to a small cross, forty units at most */
  if (qpref("dst", true)) {
    let n = 0;
    const cx = canvasesState.ctx;
    for (const u of sessionState.units) {
      if (!u.sel || u.t !== 0 || !u.o || u.pat || !isFinite(u.o.x) || n >= 40) continue;
      if (Math.abs(u.o.x - u.x) + Math.abs(u.o.y - u.y) < TS * 2) continue;
      const a = scr(u.x / TS, (u.dy || 0) + 0.05, u.y / TS),
        b = scr(u.o.x / TS, (u.dy || 0) + 0.05, u.o.y / TS);
      if (!a.ok || !b.ok) continue;
      n++;
      drew = 1;
      cx.strokeStyle = "rgba(255,225,74,.35)";
      cx.lineWidth = Math.max(1, k * 0.8);
      cx.beginPath();
      cx.moveTo(a.x, a.y);
      cx.lineTo(b.x, b.y);
      cx.stroke();
      cx.strokeStyle = "rgba(255,225,74,.85)";
      const r = 3 * k;
      cx.beginPath();
      cx.moveTo(b.x - r, b.y - r);
      cx.lineTo(b.x + r, b.y + r);
      cx.moveTo(b.x + r, b.y - r);
      cx.lineTo(b.x - r, b.y + r);
      cx.stroke();
    }
  }
  /* the patrol of a selected soldier (#170): a dashed line through its stops, closed when there are more than two (suggestion 69) */
  for (const u of sessionState.units)
    if (u.sel && u.pat && u.t === 0) {
      const n = (u.pat.length - 1) >> 1,
        Q = [];
      for (let i = 0; i < n; i++) Q.push(scr(u.pat[i * 2] / TS, (u.dy || 0) + 0.1, u.pat[i * 2 + 1] / TS));
      if (Q.some((q) => !q.ok)) continue;
      const cx = canvasesState.ctx;
      drew = 1;
      cx.strokeStyle = "rgba(123,224,138,.8)";
      cx.lineWidth = Math.max(1, k);
      cx.setLineDash([4 * k, 4 * k]);
      cx.beginPath();
      cx.moveTo(Q[0].x, Q[0].y);
      for (let i = 1; i < n; i++) cx.lineTo(Q[i].x, Q[i].y);
      if (n > 2) cx.closePath();
      cx.stroke();
      cx.setLineDash([]);
    }
  {
    let n0 = 0;
    for (const u of sessionState.units) if (u.shel) n0++;
    if (n0)
      for (const c of aliveC()) {
        let n = 0;
        for (const u of sessionState.units) if (u.shel === c) n++;
        if (!n) continue;
        const q = scr(c.x / TS, (c.bh || LAND) + (c.tier !== 0 ? 6.7 : 5.7), c.y / TS);
        if (q.ok) {
          drew = 1;
          canvasesState.ctx.font = Math.round(9 * k * 1.75) + "px " + FF;
          canvasesState.ctx.textAlign = "center";
          const t = L(n + " inside");
          canvasesState.ctx.fillStyle = "rgba(0,0,0,.65)";
          canvasesState.ctx.fillText(t, q.x + 1, q.y + 1);
          canvasesState.ctx.fillStyle = "#ffe08a";
          canvasesState.ctx.fillText(t, q.x, q.y);
        }
      }
  }
  if (!simulationState.shelOn)
    for (const s of sessionState.structs) {
      if (s.t !== 0 || s.prog < 1 || s.hp <= 0 || !WKT.has(s.type) || (MP.on && (s.pl | 0) !== LPL()) || wkOf(s))
        continue;
      const q = scr(s.x / TS, (s.bh || LAND) + 1.4, s.y / TS);
      if (q.ok) {
        drew = 1;
        canvasesState.ctx.font = Math.round(8 * k * 1.75) + "px " + FF;
        canvasesState.ctx.textAlign = "center";
        canvasesState.ctx.fillStyle = "rgba(0,0,0,.65)";
        canvasesState.ctx.fillText(L("no worker"), q.x + 1, q.y + 1);
        canvasesState.ctx.fillStyle = "#ffb070";
        canvasesState.ctx.fillText(L("no worker"), q.x, q.y);
      }
    }
  for (const s of sessionState.structs) {
    /* co-op: the name of its kingdom over each castle, in the colour of that kingdom */
    if (MP.on && s.type === "castle" && s.t === 0) {
      const q = scr(s.x / TS, (s.bh || LAND) + 32, s.y / TS);
      if (q.ok) {
        const th = ownerTheme(s) || THEME,
          nm = ownerName(s);
        drew = 1;
        canvasesState.ctx.font = "bold " + Math.round(9 * k * 1.9) + "px " + FF;
        canvasesState.ctx.textAlign = "center";
        canvasesState.ctx.lineWidth = 3;
        canvasesState.ctx.strokeStyle = "rgba(0,0,0,.8)";
        canvasesState.ctx.strokeText(nm, q.x, q.y);
        canvasesState.ctx.fillStyle = PAL[th.c][2];
        canvasesState.ctx.fillText(nm, q.x, q.y);
      }
    }
    if (s.garr && s.garr.length) {
      const q = scr(s.x / TS, (s.bh || LAND) + ((s.o3 && s.o3.userData.mh) || 2.1) + 0.6, s.y / TS);
      if (q.ok) {
        drew = 1;
        canvasesState.ctx.font = Math.round(9 * k * 1.75) + "px " + FF;
        canvasesState.ctx.textAlign = "center";
        canvasesState.ctx.fillStyle = "rgba(0,0,0,.65)";
        canvasesState.ctx.fillText(s.garr.length + "/" + (GCAP[s.type] + (s.st ? 2 : 0)), q.x + 1, q.y + 1);
        canvasesState.ctx.fillStyle = "#9fe870";
        canvasesState.ctx.fillText(s.garr.length + "/" + (GCAP[s.type] + (s.st ? 2 : 0)), q.x, q.y);
      }
    }
    if (s.hp >= s.max && s.prog >= 1) continue;
    const q = scr(
      s.x / TS,
      (s.bh || LAND) +
        /* the fortifications say how tall they stand (rendering/structures.js) */
        ((s.o3 && s.o3.userData.mh && s.o3.userData.mh + 0.9) ||
          {
            tower: 4.9,
            wall: 2.2,
            gate: 2.6,
            ballista: 1.6,
            trebuchet: 3.6,
            house: 3.3,
            barracks: 3.2,
            storage: 2.5,
            academy: 3.6,
            market: 2.7,
            forester: 2.4,
            guild: 3.2,
            observatory: 3.5,
            granary: 2.8,
            bell: 2.8,
            sanctuary: 2.8,
            beacon: 3.6,
            orchard: 2.6,
            port: 2.6,
            stable: 2.6,
            magetower: 2.6,
            lighthouse: 2.6,
            sawmill: 2.6,
            statue: 2.6,
            mine: 2.6,
            tavern: 2.6,
            mill: 2.6,
            well: 2,
            bakery: 2.6,
            fountain: 1.6,
            bench: 1.6,
            lamppost: 1.6,
            hedge: 1.6,
            flowerbed: 1.6,
            forge: 3.2,
            embassy: 3.0,
            warroom: 3.1,
            sappers: 2.8,
            torch: 1.9,
            farm: 1.0,
            keep: 5.2,
            castle: s.tier !== 0 ? 6.2 : 5.2,
          }[s.type] ||
          6.7),
      s.y / TS,
    );
    if (!q.ok) continue;
    if (s.prog < 1) bar2(q.x, q.y, (s.sz >= 3 ? 44 + (s.sz - 3) * 10 : 24) * k, s.prog, "#ffd23c");
    else bar2(q.x, q.y, (s.sz >= 3 ? 44 + (s.sz - 3) * 10 : 24) * k, s.hp / s.max, cb("#6fdc6f", "#56b4e9"));
  }
  return drew;
}
