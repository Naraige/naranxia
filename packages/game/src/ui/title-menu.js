import { KING_OUTFIT_WAVE, KING_OUTFITS, kingOutfit, prestige, setKingOutfit } from "../core/prefs.js";
import { seasonalEvent } from "../core/seasonal-events.js";
import { AC, snd, sndOn, toggleSound } from "../audio/sound.js";
import { inputState } from "../input/state.js";
import { GNOTES } from "../core/version.js";
import { notesLines } from "../core/notes.js";
import { GVER } from "../core/version.js";
import { ACHD, ACHH, ACHL, profGet } from "../gameplay/achievements.js";
import { kxLv } from "../gameplay/rules.js";
import { quitGame, startGame } from "../gameplay/lifecycle.js";
import { sessionState } from "../gameplay/session.js";
import { drawFlag, drawLang, L, LANG, LANGS, languageState, T_, TC, tw } from "../i18n/language.js";
import { MP } from "../multiplayer/session.js";
import { bannerTile, gemSwatch, saveTheme } from "../rendering/kingdom-banner.js";
import { bannerIcon } from "../rendering/banner-icon.js";
import { retheme } from "../rendering/structures.js";
import { GALLERY, galleryState, TFADE, titleSceneState } from "../rendering/title-scene.js";
import { NAMES } from "./build-catalog.js";
import { SEAS, SEASC } from "../rendering/weather.js";
import { uiBtn } from "./build-menu.js";
import { canvasesState } from "./canvases.js";
import { BTN, BTNH, focusRing, gold, menuSkin } from "./drawing.js";
import { hudState, inR, U } from "./hud.js";
import { NAV, navAdd, navBegin, navEnd, navPoll } from "./menu-nav.js";
import { dIc, IC } from "./icons.js";
import { KNAMES, PAL, THEME, themeFresh } from "./kingdom-theme.js";
import { continueLast, drawSaves, saveMenuState, svPeek } from "./save-menu.js";
import { drawSettings, nmI, settingsBack, settingsState } from "./settings.js";
import { openPicker } from "./site-picker.js";
import { drawTitleWeather, lastRun, titleSeasonColor, titleWeatherLabel } from "./title-weather.js";
import { FFT } from "./typography.js";
import { curMode, drawModes, modeIcon, modeState, openModes, playMode } from "./mode-select.js";
import { footH, menuFooter } from "./menu-footer.js";
import { fireGlow, fxTitleSeen } from "./menu-fx.js";
import { closeGuide, drawGuide, guideState, openGuide } from "./video-guide.js";
import {
  bevelBtn,
  KC,
  kitCard,
  kitEnd,
  kitRow,
  kitScreen,
  listBegin,
  listEnd,
  newPill,
  pxText,
  pxW,
} from "./menu-kit.js";
import { hexBadge, tipBanner, titleBlur, titleEmbers, titleLogo, titleLogoW, titleVignette } from "./title-frame.js";

let TT0 = -1;
let scrKey = "main";
let notesOpen = false;
let recOpen = false;
/* the credits (review pass #249): who made the game and what it is built with */
let credOpen = false;
/* the bestiary (suggestions 192, 193) */
let bestOpen = false,
  statOpen = false;
const GALZ = { zombie: "Zombie", runner: "Runner", husk: "Husk", brute: "Brute" };
export const titleDebug = {
  rec(v) {
    recOpen = v;
  },
  cred(v) {
    credOpen = v;
  },
  notes(v) {
    notesOpen = v;
  },
  modes(v) {
    modeState.open = v;
  },
  best(v) {
    bestOpen = v;
  },
  stat(v) {
    statOpen = v;
  },
};

/* tip of the day: one of the tutorial lines, changing each day */
const TIPS = [
  "Right-click a tree, a rock or gold: your peasants gather it",
  "Build a house in the Town menu to raise your population limit",
  "Train a knight in the Train bar: knights fight the zombies",
  "Build walls or a tower in the Defense menu to hold the lanes",
  "Try a spike trap in the Defense menu: zombies on it get hurt",
  "Zombies follow the red lines: the top bar counts down to the wave",
  "Research Masonry at the Academy to build in stone",
];
const TIPN = ((Date.now() / 864e5) | 0) % TIPS.length;

/* "What's new" keeps its NEW pill until the notes of this version were opened once (localStorage dk_seenver; visual only) */
let seenVer;
const notesNew = () => {
  if (seenVer === undefined) {
    try {
      seenVer = localStorage.getItem("dk_seenver");
    } catch {
      seenVer = null;
    }
  }
  return !!GNOTES && seenVer !== GVER;
};
const openNotes = () => {
  notesOpen = true;
  seenVer = GVER;
  try {
    localStorage.setItem("dk_seenver", GVER);
  } catch {
    /* Keep the read marker for this session if storage is unavailable. */
  }
};

function titleBack(UW, UH) {
  const g = canvasesState.ctx,
    gr = g.createLinearGradient(0, 0, 0, UH);
  gr.addColorStop(0, "rgba(5,8,18,.5)");
  gr.addColorStop(0.3, "rgba(5,8,18,.1)");
  gr.addColorStop(0.6, "rgba(5,8,18,.14)");
  gr.addColorStop(1, "rgba(5,8,18,.72)");
  g.fillStyle = gr;
  g.fillRect(0, 0, UW, UH);
  titleVignette(UW, UH);
}

/* every menu screen is drawn with the menu skin (night-blue plates for the few old-style buttons left) and ends with the key-hint footer */
export function drawTitle(UW, UH) {
  menuSkin(true);
  try {
    drawTitleScreen(UW, UH);
  } finally {
    kitEnd();
    menuSkin(false);
  }
}

function drawTitleScreen(UW, UH) {
  if (!sessionState.inGame) fxTitleSeen();
  settingsState.nameBox = null;
  hudState.uiHits = [];
  hudState.uiRects = [U(0, 0, UW, UH)];
  const ig = sessionState.inGame,
    cx = UW / 2,
    fh = footH(UH),
    g = canvasesState.ctx;
  const sub =
    settingsState.settingsOpen ||
    saveMenuState.saveOpen ||
    languageState.langOpen ||
    settingsState.setupOpen ||
    settingsState.profOpen ||
    modeState.open ||
    notesOpen ||
    recOpen ||
    credOpen ||
    bestOpen ||
    statOpen ||
    galleryState.on;
  titleBlur(!ig && !sub);
  if (!ig && TFADE > 0.003 && !window.__cam) {
    g.fillStyle = "rgba(4,3,8," + (TFADE * 0.92).toFixed(3) + ")";
    g.fillRect(0, 0, UW, UH);
  }
  if (TT0 < 0) TT0 = performance.now();
  /* first launch on this machine: no kingdom saved yet, the player makes his before the menu */
  if (profFirst === undefined) {
    profFirst = themeFresh() && !ig && !(navigator.webdriver && !window.__nxBootReal);
    if (profFirst) {
      profNew = true;
      settingsState.profOpen = true;
    }
  }
  {
    const sk = settingsState.settingsOpen
      ? "set"
      : saveMenuState.saveOpen
        ? "sav"
        : languageState.langOpen
          ? "lng"
          : guideState.open
            ? "gui"
            : settingsState.setupOpen
              ? "new"
              : settingsState.profOpen
                ? "prof"
                : modeState.open
                  ? "mod"
                  : notesOpen
                    ? "not"
                    : recOpen
                      ? "rec"
                      : credOpen
                        ? "cred"
                        : bestOpen
                          ? "best"
                          : statOpen
                            ? "pst"
                            : "main";
    if (sk !== scrKey) {
      scrKey = sk;
      NAV.sel = -1;
    }
  }
  const FT = (back, sel) =>
    menuFooter(
      UW,
      UH,
      sel
        ? [
            ["Esc", "Back", back],
            ["Enter", "Select"],
          ]
        : [["Esc", "Back", back]],
    );
  /* list screens: rows take the keyboard / pad focus, the first Enter only shows it */
  const LS = (back, draw, sel) => {
    NAV.onEsc = back;
    navBegin(true);
    NAV.first = false;
    navPoll();
    draw(UW, UH, fh, back);
    kitEnd();
    FT(back, sel !== 0);
    navEnd();
  };
  if (settingsState.settingsOpen) {
    NAV.onEsc = null;
    navBegin(!settingsState.rebind);
    NAV.first = false;
    navPoll();
    drawSettings(UW, UH, fh, settingsBack);
    kitEnd();
    FT(settingsBack, 1);
    navEnd();
    return;
  }
  if (saveMenuState.saveOpen) {
    LS(() => {
      saveMenuState.saveOpen = false;
    }, drawSaves);
    return;
  }
  if (languageState.langOpen) {
    LS(() => {
      languageState.langOpen = false;
    }, drawLang);
    return;
  }
  if (settingsState.setupOpen && profileMade()) {
    /* the kingdom has its name and colours already (#113): straight to the choice of the site. "Your kingdom" on the title changes them */
    settingsState.setupOpen = false;
    openPicker();
    return;
  }
  if (settingsState.setupOpen) {
    const b = () => {
      settingsState.setupOpen = false;
    };
    NAV.onEsc = null;
    navBegin(true);
    navPoll();
    drawSetup(UW, UH, fh, b);
    kitEnd();
    FT(b, 1);
    navEnd();
    return;
  }
  if (settingsState.profOpen) {
    NAV.onEsc = null;
    navBegin(true);
    navPoll();
    drawProfile(UW, UH, fh, closeProfile);
    kitEnd();
    FT(closeProfile, 1);
    navEnd();
    return;
  }
  if (modeState.open) {
    drawModes(UW, UH, cx, () => {
      modeState.open = false;
    });
    navEnd();
    return;
  }
  if (guideState.open) {
    LS(closeGuide, drawGuide);
    return;
  }
  if (notesOpen) {
    LS(
      () => {
        notesOpen = false;
      },
      drawNotes,
      0,
    );
    return;
  }
  if (bestOpen) {
    LS(
      () => {
        bestOpen = false;
      },
      drawBestiary,
      0,
    );
    return;
  }
  if (statOpen) {
    LS(
      () => {
        statOpen = false;
      },
      drawPStats,
      0,
    );
    return;
  }
  if (credOpen) {
    LS(
      () => {
        credOpen = false;
      },
      drawCredits,
      0,
    );
    return;
  }
  if (recOpen) {
    LS(
      () => {
        recOpen = false;
      },
      drawRecords,
      0,
    );
    return;
  }
  if (galleryState.on && !ig) {
    /* the gallery (#221): the model turns in the title scene (rendering/title-scene.js); here its name and three buttons */
    const n = GALLERY.length,
      [kind, type] = GALLERY[galleryState.i],
      nm = kind === "x" ? type : L(kind === "z" ? GALZ[type] : type === "castle" ? "Castle" : NAMES[type] || type),
      go = (d) => () => {
        galleryState.dir = d;
        galleryState.i = (galleryState.i + d + n) % n;
        snd("click");
      },
      bw = 84,
      by2 = UH - 34;
    TC(L("Gallery"), UW / 2, 14, "#e9b93c", 1.3);
    TC(nm, UW / 2, 34, "#ffffff", 1.05);
    TC(galleryState.i + 1 + " / " + n, UW / 2, 50, "#b9b2a2", 0.85);
    bevelBtn(UW / 2 - bw * 1.5 - 8, by2, bw, 22, "Previous", "dark", go(-1), { sc: 0.9 });
    bevelBtn(UW / 2 - bw / 2, by2, bw, 22, "Back", "dark", () => (galleryState.on = false), { sc: 0.9 });
    bevelBtn(UW / 2 + bw / 2 + 8, by2, bw, 22, "Next", "go", go(1), { sc: 0.9 });
    return;
  }
  if (ig) {
    drawGameMenu(UW, UH, fh);
    return;
  }
  NAV.onEsc = null;
  navBegin(true);
  navPoll();
  titleBack(UW, UH);
  drawTitleWeather(UW, UH);
  fireGlow(UW, UH);
  drawLobby(UW, UH);
  navEnd();
  g.globalAlpha = 1;
}

/* ================= the lobby (title screen): tip banner on top, logo and counters on the left, season card on the right,
   the big Play button under the current-mode band at the bottom left, compact key buttons at the bottom right ================= */
function drawLobby(UW, UH) {
  const g = canvasesState.ctx,
    nar = UW < 480,
    low = UH < 300,
    m = nar ? 6 : 12,
    T = (performance.now() - TT0) / 1000,
    ent = (a, b) => {
      const v = Math.max(0, Math.min(1, (T - a) / (b - a)));
      return v * v * (3 - 2 * v);
    };
  titleEmbers(UW, UH);
  if (saveMenuState.last === undefined) {
    saveMenuState.last = null;
    svPeek();
  }
  /* --- top: tip of the day --- */
  g.globalAlpha = ent(0.5, 1.1);
  tipBanner(UW, nar ? 4 : 6, m, TIPS[TIPN], T_, tw);
  /* --- logo, splash line --- */
  const lh = nar ? Math.min(34, UH * 0.08) : low ? 26 : 40,
    lmax = nar ? UW - 2 * m - 16 : Math.min(UW * 0.42, 270),
    lw = titleLogoW("NARANXIA", lmax, lh),
    lx = nar ? Math.round(UW / 2 - lw / 2) : m + 8,
    ly = nar ? 26 : 30;
  g.globalAlpha = ent(0.05, 0.6);
  titleLogo("NARANXIA", lx + lw / 2, ly + lh / 2, lmax, lh);
  let y = ly + lh + (low ? 3 : 6);
  {
    const sp = L(MCSPL[Math.floor(sessionState.clockT / 7) % MCSPL.length]),
      a = 0.7 + 0.3 * Math.sin(sessionState.clockT * 2.3),
      S = nar ? 11 : 13;
    g.save();
    g.textAlign = nar ? "center" : "left";
    g.textBaseline = "top";
    g.font = "600 " + S + "px " + FFT;
    const sx = nar ? UW / 2 : lx + 2;
    g.fillStyle = "rgba(4,3,8,.75)";
    g.fillText(sp, sx + 1, y + 1.5);
    g.shadowColor = "rgba(60,190,255," + (0.85 * a).toFixed(3) + ")";
    g.shadowBlur = 6;
    g.fillStyle = "#c8f3ff";
    g.fillText(sp, sx, y);
    g.restore();
    y += S + (low ? 5 : 9);
    /* the seasonal event of the day (core/seasonal-events.js) */
    const ev = seasonalEvent();
    if (ev) {
      g.globalAlpha = ent(0.3, 0.9);
      (nar ? TC : T_)("Seasonal event - " + ev.name, sx, y - (low ? 3 : 5), ev.col, 0.85);
      y += low ? 9 : 11;
    }
  }
  /* --- counters with hexagon icons (wide screens) --- */
  g.globalAlpha = ent(0.3, 0.9);
  const best = sessionState.best,
    run = lastRun();
  if (!nar && !low && best && best.w > 0) {
    let x = lx + 2;
    const cnt = (ic, val, lab) => {
      hexBadge(x + 10, y + 11, 10, ic);
      const w1 = pxText(val, x + 25, y + 7, 13, "#ffe39a", { raw: true }),
        w2 = tw(lab, 0.72);
      T_(lab, x + 25, y + 14, "#b8c4d8", 0.72);
      x += 25 + Math.max(w1, w2) + 14;
    };
    cnt("crown", String(best.w), "Best wave");
    cnt("skull", String(best.k), "Zombies slain");
    if (run) cnt("glass", String(run.w), "Last game");
    if (prestige()) cnt("crown", String(prestige()), "Prestige");
  }
  /* --- season card: version, season of the last game, What's new / Records --- */
  const items = [
    [
      "Leaderboard",
      () => {
        recOpen = true;
      },
    ],
  ];
  items.push([
    "Gallery",
    () => {
      galleryState.on = true;
    },
  ]);
  items.push([
    "Bestiary",
    () => {
      bestOpen = true;
    },
  ]);
  items.push([
    "Statistics",
    () => {
      statOpen = true;
    },
  ]);
  items.push([
    "Credits",
    () => {
      credOpen = true;
    },
  ]);
  items.unshift(["Your kingdom", openProfile]);
  if (GNOTES) items.unshift(["Update", openNotes, notesNew()]);
  const cw = nar ? UW - 2 * m : Math.min(184, UW * 0.3),
    cx0 = nar ? m : UW - m - cw,
    cy0 = nar ? y + 2 : 30,
    rh = nar || low ? 16 : 18,
    lbR = 11;
  let ch = 31 + items.length * (rh + 2) + 5,
    lbN = 0,
    lbRuns = [];
  /* --- bottom left: Continue, mode band, Play --- */
  const pw = nar ? UW - 2 * m : Math.min(214, Math.max(170, UW * 0.33)),
    px = nar ? m : m + 6,
    ph = low ? 30 : nar ? 34 : 40,
    key = [
      [
        "Load game",
        "l",
        () => {
          saveMenuState.saveOpen = true;
          saveMenuState.svList = null;
        },
      ],
      ["Tutorial", "t", openGuide],
      [
        "Options",
        "o",
        () => {
          settingsState.settingsOpen = true;
        },
      ],
      [
        sndOn ? "Sound: on" : "Sound: off",
        "",
        () => {
          toggleSound();
        },
      ],
      [
        "",
        "",
        () => {
          languageState.langOpen = true;
        },
        1,
      ],
    ];
  if (window.NARX && window.NARX.desktop) key.push(["Exit to desktop", "", () => window.close()]);
  /* compact buttons: measured, then flowed in rows (right-aligned on wide screens, two columns on narrow ones) */
  const kh = low ? 18 : 20,
    kg = 4,
    avail = nar ? UW - 2 * m : UW - m - 6 - (px + pw + 14),
    kw = key.map((k) =>
      k[3]
        ? Math.ceil(tw(LANGS[LANG][0], 0.85)) + 36
        : Math.ceil(pxW(k[0], 10)) + 18 + (k[1] && !inputState.touch ? 20 : 0),
    ),
    rows = [];
  if (nar) {
    const hw = Math.floor((avail - kg) / 2);
    for (let i = 0; i < key.length; i += 2)
      rows.push(key.slice(i, i + 2).map((k, j, a) => [k, a.length === 1 ? avail : j ? avail - hw - kg : hw]));
  } else {
    let cur = [],
      wsum = 0;
    key.forEach((k, i) => {
      if (cur.length && wsum + kw[i] > avail) {
        rows.push(cur);
        cur = [];
        wsum = 0;
      }
      cur.push([k, kw[i]]);
      wsum += kw[i] + kg;
    });
    if (cur.length) rows.push(cur);
  }
  const kTop = UH - m - (nar ? 2 : 4) - rows.length * (kh + kg) + kg,
    py = nar ? kTop - 8 - ph : UH - m - 4 - ph,
    by = py - 21,
    cy1 = by - 28;
  if (!nar) {
    const ch2 = ch - (rh + 2),
      room = kTop - 8 - (cy0 + ch2 + 6) - (rh + 15);
    lbN = Math.min(10, Math.floor(room / lbR));
    if (lbN >= 3) {
      ch = ch2;
      lbRuns = topRuns().slice(0, lbN);
    } else lbN = 0;
  }
  g.globalAlpha = ent(0.35, 1);
  NAV.keys = {};
  if (saveMenuState.last) {
    const s = saveMenuState.last,
      wv = /^Wave (\d+)/.exec(String(s.name));
    bevelBtn(px, cy1, pw, 23, "Continue", "gold", continueLast, { sub: wv ? L("Wave " + wv[1]) : null });
  }
  {
    /* mode band: current mode | Change */
    const md = curMode(),
      k = navAdd(openModes, inR(inputState.mouse, U(px, by, pw, 17))),
      on = NAV.sel === k;
    g.fillStyle = "rgba(0,0,0,.4)";
    g.fillRect(px + 1, by + 2, pw, 17);
    g.fillStyle = on ? "rgba(30,36,54,.95)" : "rgba(10,12,20,.88)";
    g.fillRect(px, by, pw, 17);
    g.fillStyle = "rgba(184,149,76,.8)";
    g.fillRect(px, by, pw, 1);
    g.fillRect(px, by + 16, pw, 1);
    g.fillRect(px, by, 1, 17);
    g.fillRect(px + pw - 1, by, 1, 17);
    const chw = Math.min(pw * 0.45, Math.ceil(pxW("Change", 9, 500)) + 18);
    g.fillStyle = "rgba(184,149,76,.5)";
    g.fillRect(px + pw - chw - 1, by + 3, 1, 11);
    modeIcon(md.id, px + 11, by + 8.5, 0.8);
    pxText(md.name, px + 22, by + 9, 10, "#ffe39a", { max: pw - chw - 28 });
    pxText("Change", px + pw - chw / 2, by + 9, 9, on ? "#ffffff" : "#b8c4d8", { al: "center", max: chw - 6, wt: 500 });
    if (on) focusRing(px, by, pw, 17);
    hudState.uiHits.push({ ...U(px, by, pw, 17), fn: openModes, tip: null });
  }
  bevelBtn(px, py, pw, ph, "Play", "go", playMode, { sc: 1.05 });
  /* --- bottom right: compact buttons with key chips --- */
  g.globalAlpha = ent(0.5, 1.15);
  let kLeft = UW;
  rows.forEach((r, ri) => {
    const yy = kTop + ri * (kh + kg),
      tot = r.reduce((a, e) => a + e[1] + kg, -kg);
    let x = nar ? m : UW - m - 6 - tot;
    if (ri === rows.length - 1) kLeft = x;
    for (const [k, w] of r) {
      if (k[3])
        bevelBtn(x, yy, w, kh, LANGS[LANG][0], "dark", k[2], {
          raw: true,
          sc: 0.9,
          al: "left",
          icw: 1.4,
          ic: (X, Y, S) => drawFlag(LANGS[LANG][1], X, Y + 1, S * 1.4, S - 2),
        });
      else
        bevelBtn(x, yy, w, kh, k[0], "dark", k[2], {
          sc: 0.95,
          key: k[1] ? k[1].toUpperCase() : null,
          al: k[1] ? "left" : null,
        });
      if (k[1]) NAV.keys[k[1]] = k[2];
      x += w + kg;
    }
  });
  /* --- season card --- */
  g.globalAlpha = ent(0.3, 0.9);
  if (!nar || cy0 + ch < (saveMenuState.last ? cy1 : by) - 6) {
    kitCard(cx0, cy0, cw, ch);
    const si = run ? ((run.w / 4) | 0) % 4 : 0,
      wl = run ? titleWeatherLabel() : L(SEAS[0]),
      prog = run ? ((run.w % 4) + 1) / 4 : 0;
    pxText(GVER, cx0 + 8, cy0 + 9, 9, KC.gold, { raw: true });
    T_(wl, cx0 + cw - 8 - tw(wl, 0.78), cy0 + 5, run ? titleSeasonColor() : SEASC[0], 0.78);
    g.fillStyle = "#0c0d12";
    g.fillRect(cx0 + 8, cy0 + 18, cw - 16, 5);
    g.fillStyle = SEASC[si];
    g.fillRect(cx0 + 8, cy0 + 18, Math.round((cw - 16) * prog), 5);
    g.fillStyle = "rgba(255,255,255,.35)";
    g.fillRect(cx0 + 8, cy0 + 18, Math.round((cw - 16) * prog), 1);
    for (let i = 1; i < 4; i++) {
      g.fillStyle = "rgba(0,0,0,.5)";
      g.fillRect(cx0 + 8 + Math.round(((cw - 16) * i) / 4), cy0 + 18, 1, 5);
    }
    let ry = cy0 + 29;
    for (const it of items) {
      if (lbN && it[0] === "Leaderboard") continue;
      kitRow(cx0 + 5, ry, cw - 10, rh, {
        label: it[0],
        fn: it[1],
        sc: 0.82,
        right: it[2] ? (rx, yy, hh) => newPill(rx, yy + hh / 2, true) + 2 : null,
      });
      ry += rh + 2;
    }
    if (lbN) {
      /* leaderboard card: title row (opens the full screen) and a preview of the top 10 */
      const ly = cy0 + ch + 6,
        lh = rh + 10 + Math.max(1, lbRuns.length) * lbR + 5,
        open = () => {
          recOpen = true;
        };
      kitCard(cx0, ly, cw, lh);
      kitRow(cx0 + 5, ly + 4, cw - 10, rh, { label: "Leaderboard", fn: open, sc: 0.82 });
      g.fillStyle = "rgba(184,149,76,.35)";
      g.fillRect(cx0 + 8, ly + rh + 6, cw - 16, 1);
      let yy = ly + rh + 10 + lbR / 2;
      if (!lbRuns.length) T_("No record yet", cx0 + 9, yy - 5, "#c4a37a", 0.72);
      lbRuns.forEach((e, i) => {
        const c = i ? "#b8c4d8" : "#ffe39a",
          rw = pxText("#" + (i + 1), cx0 + 9, yy, 8, i ? "#8f96a6" : "#e9b93c", { raw: true }),
          ww = pxText("Wave " + e.w, cx0 + 30, yy, 8, c);
        void rw;
        pxText(e.n || e.k + "", cx0 + cw - 9, yy, 8, i ? "#c4a37a" : "#e9b93c", {
          raw: true,
          al: "right",
          max: cw - 48 - ww,
        });
        yy += lbR;
      });
      hudState.uiHits.push({ ...U(cx0, ly + rh + 6, cw, lh - rh - 6), fn: open, tip: null });
    }
  } else {
    /* very small screens: the three links as one row of compact buttons */
    const n = items.length,
      w1 = Math.floor((cw - kg * (n - 1)) / n);
    items.forEach((it, i) => bevelBtn(cx0 + i * (w1 + kg), cy0, w1, 16, it[0], "dark", it[1], { sc: 0.9 }));
  }
  /* --- hints --- */
  g.globalAlpha = ent(0.8, 1.4);
  const ms =
    AC && AC.state === "running" && sndOn ? "" : sndOn ? "Press any key or click for the music" : "Sound is off";
  if (ms && !nar) {
    const w = tw(ms, 0.72);
    if (w < avail) T_(ms, UW - m - 6 - w, kTop - 13, "#aab0bd", 0.72);
  }
  if (!nar && !inputState.touch && NAV.active && kLeft - (px + pw) > 190)
    menuFooter(
      UW,
      UH,
      [
        ["^v", "Move"],
        ["Enter", "Select"],
      ],
      { cy: UH - m - 4 - kh / 2, cx: (px + pw + kLeft) / 2, band: false },
    );
  g.globalAlpha = 1;
}

/* ================= in-game menu (Esc): same template, the game stays visible behind a dark veil ================= */
function drawGameMenu(UW, UH, fh) {
  NAV.onEsc = startGame;
  navBegin(!MP.on);
  NAV.first = false;
  navPoll();
  const b = kitScreen(UW, UH, {
      key: "gm",
      title: "Game Menu",
      close: startGame,
      fh,
      maxW: 420,
      veil: "rgba(9,10,15,.88)",
    }),
    l = listBegin("gm", b.x, b.y + 1, b.w, b.h - 14);
  l.section("Game");
  l.row({ label: "Back to Game", fn: startGame }, 22);
  if (!MP.on || MP.host)
    l.row(
      {
        label: "Save / Load",
        fn: () => {
          saveMenuState.saveOpen = true;
          saveMenuState.svList = null;
        },
      },
      22,
    );
  l.row(
    {
      label: "Options",
      fn: () => {
        settingsState.settingsOpen = true;
      },
    },
    22,
  );
  /* the video guide: this menu already stops a solo game (started = false) and leaves the co-op lockstep running; the guide only draws */
  l.row({ label: "Guide", fn: openGuide }, 22);
  l.section("Sound");
  l.row(
    {
      label: "Sound",
      opts: [
        [
          "On",
          sndOn,
          () => {
            if (!sndOn) toggleSound();
          },
        ],
        [
          "Off",
          !sndOn,
          () => {
            if (sndOn) toggleSound();
          },
        ],
      ],
      fn: () => {
        toggleSound();
      },
    },
    22,
  );
  l.section("Session");
  l.row({ label: "Quit to title", danger: 1, fn: quitGame }, 22);
  listEnd();
  const ms =
    AC && AC.state === "running" && sndOn ? "" : sndOn ? "Press any key or click for the music" : "Sound is off";
  if (ms) T_(ms, b.x + 1, b.y + b.h - 9, "#948e80", 0.75);
  kitEnd();
  menuFooter(
    UW,
    UH,
    NAV.active
      ? [
          ["^v", "Move"],
          ["Enter", "Select"],
          ["Esc", "Back to Game", startGame],
        ]
      : [["Esc", "Back to Game", startGame]],
  );
  navEnd();
}

/* ================= Records ================= */
/* the ten best games stored on this device (dk_sb), best score first */
let TOPR = null,
  TOPS = null;
function topRuns() {
  let raw = "";
  try {
    raw = localStorage.getItem("dk_sb") || "";
  } catch {
    /* Without storage, show no saved leaderboard for this session. */
  }
  if (TOPR && raw === TOPS) return TOPR;
  const runs = [];
  try {
    const all = JSON.parse(raw || "{}");
    for (const k in all) for (const e of all[k]) if (e && e.w >= 0) runs.push(e);
  } catch {
    /* Ignore malformed saved records and keep the visible list empty. */
  }
  runs.sort((a, b2) => b2.s - a.s);
  TOPS = raw;
  return (TOPR = runs.slice(0, 10));
}
function drawRecords(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, { key: "rec", title: "Leaderboard", close: back, fh, maxW: 460 }),
    l = listBegin("rec", b.x, b.y, b.w, b.h),
    bs = sessionState.best,
    r = lastRun();
  const runs = topRuns();
  if (!(bs && bs.w > 0) && !r && !runs.length) {
    l.gap(6);
    l.para("No record yet", "#c4a37a", 0.9);
  }
  if (runs.length) {
    l.section("Top 10 kingdoms");
    runs.forEach((e, i) =>
      l.row(
        {
          label: "Wave " + e.w + "   " + e.k + " kills",
          value: e.n || "",
          vcol: i ? "#c4a37a" : "#e9b93c",
          vsc: 0.8,
          tag: ["#" + (i + 1), i ? "#8f96a6" : "#e9b93c"],
          block: 1,
        },
        18,
      ),
    );
  }
  if (r) {
    l.section("Last game");
    l.row(
      {
        label: "Last game: wave " + r.w + "  -  " + r.k + " zombies slain",
        value: titleWeatherLabel(),
        vcol: titleSeasonColor(),
        vsc: 0.78,
        ic: (x, y, s) => hexBadge(x + s / 2, y + s / 2, s / 2 - 1, "glass"),
        block: 1,
      },
      22,
    );
  }
  listEnd();
}

/* ================= What's new ================= */
const BESTI = [
  ["zombie", "Zombie", "Slow and many. Any soldier deals with it", "Weak to: everything"],
  ["husk", "Husk", "The swarm: hundreds of them, they flow round walls", "Weak to: towers and splash damage"],
  ["runner", "Runner", "Fast, goes for peasants and gaps", "Weak to: archers and spearmen"],
  ["brute", "Brute", "Big and tough, breaks walls", "Weak to: spearmen and the cannon"],
  ["bomber", "Bomber", "Blows up at walls or when it dies (from wave 5)", "Weak to: archers, kill it far from walls"],
  ["acid", "Acid spitter", "Its acid keeps burning men and walls (from wave 10)", "Weak to: spread troops, archers"],
  ["miner", "Miner", "Digs through cliffs, rock and woods (from wave 15)", "Weak to: towers watching the cliffs"],
  ["ram", "Ram bearer", "Aims at gates and walls", "Weak to: knights before it reaches the gate"],
  ["chief", "Chieftain", "Leads the horde and makes it bolder", "Weak to: the King and his charge"],
  ["boss", "Boss", "Every tenth wave, with its own blows", "Weak to: spearmen, the cannon, the King's charge"],
  /* a fifth line, where there is one, is what the bastion tells of them (v107) */
  [
    "x_shield",
    "Shield bearer",
    "Its shield halves arrows on the dead around it (from wave 6)",
    "Weak to: knights and spearmen",
    "Once a town guard. The shield kept its duty longer than the man.",
  ],
  [
    "x_shaman",
    "Shaman",
    "Raises the dead around it (from wave 9)",
    "Weak to: archers who strike it first",
    "It does not speak. The dead answer it anyway.",
  ],
  [
    "x_carrier",
    "Giant carrier",
    "Four runners jump off its back when it falls (from wave 12)",
    "Weak to: the cannon, with spearmen behind",
    "A porter of the old roads. Its load is hungrier now.",
  ],
  [
    "x_frost",
    "Frozen dead",
    "Comes in winter, its blows slow your men",
    "Weak to: fire and the cannon",
    "Winter did not stop them. It came with them.",
  ],
  [
    "crow",
    "Crows of the dead",
    "Fly over walls to peck at your peasants (from wave 8)",
    "Weak to: archers, and soldiers close by",
    "They ate well when the old world fell. They want more.",
  ],
];
function drawBestiary(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, { key: "best", title: "Bestiary", close: back, fh, maxW: 460 }),
    l = listBegin("best", b.x, b.y, b.w, b.h);
  let met;
  try {
    met = new Set(JSON.parse(localStorage.getItem("dk_bst") || "[]"));
  } catch {
    met = new Set();
  }
  l.para(met.size + " / " + BESTI.length, "#c4a37a", 0.85);
  for (const [k, n, d, w, f] of BESTI) {
    l.section(met.has(k) ? n : "???");
    if (met.has(k)) {
      l.para(d, "#ead8ba", 0.85);
      l.para(w, "#9fe39f", 0.8);
      if (f) l.para(f, "#a99c88", 0.78);
    } else l.para("Not met yet", "#7c7f8a", 0.82);
  }
  listEnd();
}

/* the profile (suggestions 248, 225, 241): totals of every game on this machine, the advancements by difficulty, the fallen veterans */
const ACHLN = ["", "Easy", "Medium", "Hard", "Very hard"];
const roman = (n) => {
  let r = "";
  for (const [v, c] of [
    [1000, "M"],
    [900, "CM"],
    [500, "D"],
    [400, "CD"],
    [100, "C"],
    [90, "XC"],
    [50, "L"],
    [40, "XL"],
    [10, "X"],
    [9, "IX"],
    [5, "V"],
    [4, "IV"],
    [1, "I"],
  ])
    while (n >= v) {
      r += c;
      n -= v;
    }
  return r;
};
function drawPStats(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, { key: "pst", title: "Statistics", close: back, fh, maxW: 480 }),
    l = listBegin("pst", b.x, b.y, b.w, b.h),
    o = profGet(),
    got = new Set(o.a);
  l.section("Totals");
  l.para("Games played: " + o.g, "#ead8ba", 0.88, 1);
  l.para("Waves beaten: " + o.w, "#ead8ba", 0.88, 1);
  l.para("Zombies slain: " + o.k, "#ead8ba", 0.88, 1);
  l.para("Best wave: " + o.bw, "#ead8ba", 0.88, 1);
  l.para("Time played: " + Math.floor(o.t / 3600) + " h " + (Math.floor(o.t / 60) % 60) + " min", "#ead8ba", 0.88, 1);
  const all = Object.keys(ACHD);
  l.section("Advancements " + all.filter((k) => got.has(k)).length + " / " + all.length);
  for (let lv = 1; lv <= 4; lv++) {
    l.para(ACHLN[lv], "#e9b93c", 0.86);
    for (const k of all)
      if ((ACHL[k] || 2) === lv) {
        const h = got.has(k);
        if (!h && ACHH.has(k)) l.para("??? - Hidden", "#7c7f8a", 0.8, 1);
        else l.para(ACHD[k][0] + " - " + ACHD[k][1], h ? "#9fe39f" : "#8f96a6", 0.8, 1);
      }
  }
  l.section("The line of Kings");
  if (!(o.kg && o.kg.length)) l.para("No King has fallen yet", "#7c7f8a", 0.82);
  for (const [, xp, w, n] of o.kg || [])
    l.para(roman(n) + " - Level " + kxLv(xp) + " - Fell at wave " + w, "#e9d9a0", 0.8, 1);
  l.section("The fallen");
  if (!o.f.length) l.para("No veteran has fallen yet", "#7c7f8a", 0.82);
  for (const [n, t, x, w] of o.f)
    l.para(n + " - " + (NAMES[t] || t) + " - " + x + " kills - Wave " + w, "#ead8ba", 0.8, 1);
  listEnd();
}

function drawCredits(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, { key: "cred", title: "Credits", close: back, fh, maxW: 460 }),
    l = listBegin("cred", b.x, b.y, b.w, b.h);
  l.section("The game");
  l.para("Naranxia " + GVER, "#e9b93c", 0.9);
  l.para("Made by Naraige (King Naraige).", "#ead8ba", 0.92);
  l.para("A last bastion against the horde, alone or with a friend.", "#c4a37a", 0.85);
  l.section("Built with");
  l.para("Three.js for the 3D world (MIT licence)", "#ead8ba", 0.85, 1);
  l.para("PeerJS for co-op between two computers (MIT licence)", "#ead8ba", 0.85, 1);
  l.para("Electron for the desktop launcher (MIT licence)", "#ead8ba", 0.85, 1);
  l.para("Inter and Pixelify Sans fonts (SIL Open Font Licence)", "#ead8ba", 0.85, 1);
  l.section("Thanks");
  l.para("To the players of the Naranxia clan, and to everyone who sent a bug report or an idea.", "#ead8ba", 0.85);
  listEnd();
}

function drawNotes(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, { key: "not", title: "Update", close: back, fh, maxW: 500 }),
    l = listBegin("not", b.x, b.y, b.w, b.h);
  /* **Title** lines are section headings, the others paragraphs (a bullet when written with a dash); no Markdown marker is drawn.
    Each line is one translation key, looked up whole (tools/textaudit.mjs --notes refuses a release with a line left in English) */
  l.section(GVER);
  for (const it of notesLines(GNOTES)) it.h ? l.section(it.t) : l.para(it.t, "#ead8ba", 0.88, it.b);
  listEnd();
}

const MCSPL = [
  "Survive the night!",
  "Also try Co-op!",
  "Hold the line!",
  "100% blocky!",
  "Mind the swarm!",
  "Build towers!",
  "Zombies hate walls!",
  "Protect the castle!",
  "Now with keeps!",
  "Gold! Wood! Stone!",
  "100x the swarm!",
  "Ten thousand zombies!",
  "Red eyes in the dark!",
  "The last bastion of humanity",
  "Rebel camps watch from afar",
  "Hold the last light",
];

/* the collection (suggestions 232, 233): the last four patterns and the two rare colours are earned with advancements (the profile counts
   those ever earned on this machine). Returns how many are needed, 0 when open */
const advN = () => profGet().a.length;
const patLock = (i) => {
  const need = i >= 12 ? (i - 11) * 4 : 0;
  return need && advN() < need ? need : 0;
};
const colLock = (i) => {
  const need = i === 14 ? 10 : i === 15 ? 20 : 0;
  return need && advN() < need ? need : 0;
};
const lockTip = (n) => "Unlocked with " + n + " advancements (" + advN() + " so far)";
/* a locked swatch only answers with a sound: its tooltip says how to earn it */
function lockSay(n) {
  void n;
  snd("err");
}
function lockMark(x, y, w, h, on) {
  if (!on) return;
  const g = canvasesState.ctx;
  g.fillStyle = "rgba(10,8,14,.62)";
  g.fillRect(x, y, w, h);
  /* a little padlock */
  const cx = x + w / 2,
    cy = y + h / 2;
  g.strokeStyle = "#d8c08a";
  g.lineWidth = 1;
  g.strokeRect(cx - 1.6, cy - 3.6, 3.2, 2.6);
  g.fillStyle = "#d8c08a";
  g.fillRect(cx - 2.6, cy - 1.2, 5.2, 4);
}
/* the patterns of a banner, in the order of PATS (rendering/banner-art.js) */
const PATN = [
  "Plain",
  "Per pale",
  "Chevron",
  "Bend",
  "Quarterly",
  "Fess",
  "Bordure",
  "Saltire",
  "Cross",
  "Pale",
  "Lozenge",
  "Roundel",
  "Per bend",
  "Pile",
  "Checky",
  "Gradient",
];

/* the card where a kingdom is made: its banner as it will hang, its name, its two colours and its pattern. Used by the profile screen
   (first launch, "Your kingdom" on the title) and by New kingdom. Every change is saved and redraws the world and the title scene.
   Returns its height */
function kingdomCard(b, y, small) {
  const pw = b.w;
  const eh = small ? 86 : 138;
  kitCard(b.x, y, pw, eh);
  const bnx = b.x + 10,
    bnh = eh - 14,
    bnw = (bnh * 2) / 3;
  canvasesState.ctx.imageSmoothingEnabled = true;
  canvasesState.ctx.drawImage(bannerIcon(1), bnx, y + 7, bnw, bnh);
  const ex = bnx + bnw + 10,
    ew = b.x + pw - 10 - ex;
  T_("Your kingdom", ex, y + 5, "#c4a37a", 0.8);
  const fy = y + 15,
    /* the name of the kingdom, the dice, then the name of its king */
    nw = Math.floor((ew - 28) * 0.56),
    kx = ex + nw + 28;
  T_("Your king", kx, y + 5, "#c4a37a", 0.8);
  settingsState.nameBox = { x: ex, y: fy, w: nw, h: 15 };
  settingsState.kingBox = { x: kx, y: fy, w: ex + ew - kx, h: 15 };
  uiBtn(
    ex + nw + 3,
    fy,
    22,
    15,
    BTN,
    BTNH,
    () => {
      THEME.n = KNAMES[(Math.random() * KNAMES.length) | 0];
      nmI.value = THEME.n;
      saveTheme();
    },
    ["Random name"],
    (x, yy, _w) => dIc(IC.dice, x + 4, yy + 1.5, 12),
  );
  const LW = small ? 0 : 58,
    rx = ex + LW,
    rw = ew - LW,
    /* a row of n tiles sz wide and th high (square when th is left out), wrapped on the width of the card */
    row = (lab, n, yy, sz, draw, sel, pick, tip, th = sz) => {
      if (LW) T_(lab, ex, yy + (th - 9 * 0.72) / 2, "#c4a37a", 0.72);
      const per = Math.max(1, Math.floor((rw + 2.5) / (sz + 2.5)));
      for (let i = 0; i < n; i++) {
        const sx2 = rx + (i % per) * (sz + 2.5),
          sy = yy + ((i / per) | 0) * (th + 3);
        draw(sx2, sy, sz, i);
        if (i === sel) gold(sx2 - 1, sy - 1, sz + 2, th + 2, 4);
        hudState.uiHits.push({
          ...U(sx2, sy, sz, th),
          fn: () => {
            pick(i);
            saveTheme();
            retheme();
          },
          tip: tip(i),
        });
      }
      return Math.ceil(n / per) * (th + 3);
    };
  /* the rows share the height the card has left: a little air between them when it is the large card */
  const gp = small ? 0 : 5;
  let ry = fy + 20;
  const sw = Math.max(8, Math.min(15, (rw + 2.5) / PAL.length - 2.5));
  ry += row(
    "Colour",
    PAL.length,
    ry,
    sw,
    (x, yy, sz, i) => {
      gemSwatch(x, yy, sz, PAL[i][1]);
      lockMark(x, yy, sz, sz, colLock(i) && THEME.c !== i);
    },
    THEME.c,
    (i) => {
      if (colLock(i) && THEME.c !== i) return lockSay(colLock(i));
      THEME.c = i;
    },
    (i) => (colLock(i) && THEME.c !== i ? [PAL[i][0] + " colours", lockTip(colLock(i))] : [PAL[i][0] + " colours"]),
  );
  ry += gp;
  if (!small)
    ry += row(
      "2nd colour",
      PAL.length,
      ry,
      sw,
      (x, yy, sz, i) => {
        gemSwatch(x, yy, sz, PAL[i][1]);
        canvasesState.ctx.save();
        canvasesState.ctx.beginPath();
        canvasesState.ctx.arc(x + sz / 2, yy + sz / 2, sz / 2 - 0.3, 0, 6.283);
        canvasesState.ctx.clip();
        canvasesState.ctx.fillStyle = PAL[THEME.c][1];
        canvasesState.ctx.fillRect(x, yy, sz / 2, sz);
        canvasesState.ctx.restore();
        canvasesState.ctx.beginPath();
        canvasesState.ctx.arc(x + sz / 2, yy + sz / 2, sz / 2 - 0.3, 0, 6.283);
        canvasesState.ctx.lineWidth = 0.9;
        canvasesState.ctx.strokeStyle = "#c99a3a";
        canvasesState.ctx.stroke();
      },
      THEME.c2,
      (i) => {
        if (colLock(i) && THEME.c2 !== i) return lockSay(colLock(i));
        THEME.c2 = i;
      },
      (i) =>
        colLock(i) && THEME.c2 !== i
          ? ["Pattern colour: " + PAL[i][0], lockTip(colLock(i))]
          : ["Pattern colour: " + PAL[i][0]],
    );
  ry += gp;
  /* the pattern: the 16 banners the two colours can make, each drawn as it will hang (rendering/banner-art.js), as large as the card allows */
  {
    const pwd = Math.max(7, Math.min(sw + 3, (rw + 2.5) / PATN.length - 2.5, (y + eh - 5 - ry) / 2));
    row(
      "Pattern",
      PATN.length,
      ry,
      pwd,
      (x, yy, sz, i) => {
        canvasesState.ctx.imageSmoothingEnabled = false;
        canvasesState.ctx.drawImage(bannerTile(i), x, yy, sz, sz * 2);
        canvasesState.ctx.imageSmoothingEnabled = true;
        lockMark(x, yy, sz, sz * 2, patLock(i) && (THEME.p | 0) !== i);
      },
      THEME.p | 0,
      (i) => {
        if (patLock(i) && (THEME.p | 0) !== i) return lockSay(patLock(i));
        THEME.p = i;
      },
      (i) => (patLock(i) && (THEME.p | 0) !== i ? [PATN[i], lockTip(patLock(i))] : [PATN[i]]),
      pwd * 2,
    );
  }
  return eh;
}

/* ================= Your kingdom: the profile, made at the first launch =================
   The name and the banner of the player, kept on this machine (dk_theme). The title scene shows through the veil, so the army behind
   changes its colours and banners while they are chosen. Under browser automation (the tests) it is never opened by itself */
let profFirst;
function drawProfile(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, {
      key: "prof",
      title: profNew ? "Create your kingdom" : "Your kingdom",
      close: back,
      fh,
      maxW: 440,
      veil: "rgba(6,5,10,.42)",
    }),
    small = b.h < 190,
    cx = b.x + b.w / 2;
  let y = b.y + 2;
  y += kingdomCard(b, y, small) + 8;
  {
    const s = "Its name and its banner fly over your castle, your men and the title army.";
    let sc = 0.85;
    while (sc > 0.6 && tw(s, sc) > b.w) sc -= 0.03;
    TC(s, cx, y + 2, "#c4a37a", sc);
    y += 18;
  }
  /* the outfit of the King (#122): one button that goes through those the best wave has opened */
  if (!profNew && !small) {
    const best = (topRuns()[0] || { w: 0 }).w | 0,
      cur = kingOutfit(),
      nx = [1, 2, 3, 0].map((d) => (cur + d) % 4).find((v) => best >= KING_OUTFIT_WAVE[v]),
      lock = KING_OUTFIT_WAVE.find((w) => w > best);
    bevelBtn(
      b.x,
      y + 2,
      b.w,
      20,
      L("King's outfit") +
        ": " +
        L(KING_OUTFITS[cur]) +
        (lock ? "   (" + L("next at wave {0}").replace("{0}", lock) + ")" : ""),
      "dark",
      () => {
        if (nx !== cur) {
          setKingOutfit(nx);
          titleSceneState.titleDirty = true;
          snd("click");
        }
      },
      { sc: 0.85, raw: true },
    );
    y += 26;
  }
  const bh = small ? 22 : 26;
  bevelBtn(b.x, Math.min(b.y + b.h - bh - 2, y + 4), b.w, bh, profNew ? "Found the kingdom" : "Done", "go", back, {
    sc: 0.95,
  });
}
let profNew = false;
const openProfile = () => {
  settingsState.profOpen = true;
};
const closeProfile = () => {
  settingsState.profOpen = false;
  profNew = false;
  saveTheme();
};

/* ================= New kingdom ================= */
const profileMade = () => {
  try {
    return !!localStorage.getItem("dk_theme");
  } catch {
    return false;
  }
};
function drawSetup(UW, UH, fh, back) {
  const b = kitScreen(UW, UH, { key: "new", title: "New kingdom", close: back, fh, maxW: 440 }),
    small = b.h < 190,
    pw = b.w,
    cx = b.x + pw / 2;
  let y = b.y + 2;
  const eh = kingdomCard(b, y, small);
  y += eh + 8;
  {
    const s = "Long calm between waves, then a slow swarm. It grows stronger each wave.";
    let sc = 0.85;
    while (sc > 0.64 && tw(s, sc) > pw) sc -= 0.03;
    if (tw(s, sc) <= pw) {
      TC(s, cx, y + 2, "#c4a37a", sc);
      y += 18;
    } else {
      const q = s.split(". ");
      TC(q[0] + ".", cx, y, "#c4a37a", 0.8);
      TC(q[1], cx, y + 11, "#c4a37a", 0.8);
      y += 26;
    }
  }
  const bh = small ? 22 : 28,
    byy = Math.min(b.y + b.h - bh - 2, y + 4),
    bw1 = Math.round(pw * 0.3),
    bw2 = pw - bw1 - 8;
  bevelBtn(
    b.x + bw1 + 8,
    byy,
    bw2,
    bh,
    "Choose site",
    "go",
    () => {
      saveTheme(); /* the profile is made: the next game does not ask again */
      openPicker();
    },
    { sc: 0.95 },
  );
  bevelBtn(b.x, byy, bw1, bh, "Back", "dark", back, { sc: 0.85 });
}
