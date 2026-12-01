/* Quality-of-life notices and HUD readouts (#248), visual only: they read the state of this machine and write the message line,
   never the simulation. Checked once a second; a notice never covers a message that is still showing. */
import { snd } from "../audio/sound.js";
import { lack, ok, popCap, popUsed } from "../gameplay/economy.js";
import { C, GCAP, T, TH, TS, TW } from "../gameplay/rules.js";
import { wpos } from "../rendering/camera.js";
import { amt, ter } from "../world/terrain-state.js";
import { visibleAt } from "./minimap.js";

const RESK = { 2: "Tree", 3: "Boulder", 4: "Gold vein" },
  RESN = { w: "Wood", s: "Stone", g: "Gold", f: "Food" };
import { pickStruct } from "../rendering/structures.js";
import { rangeOf } from "../ai/kingdoms.js";
import { inputState } from "../input/state.js";
import { LPL, playersState } from "../gameplay/players.js";
import { sessionState } from "../gameplay/session.js";
import { wavesState } from "../gameplay/waves.js";
import { L, LANG, LANGS, T_, tw } from "../i18n/language.js";
import { frame, TIPP, UIT } from "./drawing.js";
import { hudState, inR, U } from "./hud.js";
import { NAMES } from "./build-catalog.js";
import { wkOf, WKT } from "../ai/workplaces.js";
import { qpref } from "../input/qol.js";
import { scr } from "../rendering/camera.js";
import { SW } from "../gameplay/swarm.js";
import { canvasesState } from "./canvases.js";
import { cgList } from "../input/control-groups.js";
import { MP } from "../multiplayer/session.js";
import { stockYards } from "../rendering/structures.js";
import { ambient } from "../rendering/ambient.js";
import { prestige } from "../core/prefs.js";
import { kingViewState } from "../input/king-view.js";
import { CAM } from "../rendering/scene.js";
import { hudDisplayState } from "./hud-state.js";
import { settingsState } from "./panel-state.js";
import { KB, kdisp, nameTyping } from "./settings.js";
import { QUICK, quickLoad, saveGame } from "./save-menu.js";
import { build } from "../gameplay/construction.js";
import { selectionState } from "../gameplay/selection.js";

const N = {
  mx: -1,
  my: -1,
  mseen: false,
  moved: false,
  still: 0,
  built: new Map(),
  hn: 0,
  t: 0,
  popF: false,
  idleT: 0,
  w10: -1,
  fps: 0,
  fn: 0,
  ft: 0,
  res: null,
  resT: 0,
};

const say = (s, t) => {
  if (hudDisplayState.msgT > 0.3) return false;
  hudDisplayState.msgS = s;
  hudDisplayState.msgT = t || 3;
  return true;
};

const idleN = () => {
  let n = 0;
  for (const u of sessionState.units)
    if (
      u.t === 0 &&
      u.type === "peasant" &&
      (!MP.on || (u.pl | 0) === playersState.CURPL) &&
      !u.job &&
      !u.o &&
      !u.carry &&
      u.hp > 0 &&
      !u.shel &&
      !u.role
    )
      n++;
  return n;
};

/* the tab of the browser says where the game stands (#248): "Wave 3 - Naranxia", paused or not */
let title0 = "";
function titleTick() {
  if (!title0) title0 = document.title || "Naranxia";
  const t =
    sessionState.started && sessionState.inGame && !sessionState.over
      ? (sessionState.paused ? L("Paused") + " - " : "") + L("Wave") + " " + (sessionState.waveN | 0) + " - " + title0
      : title0;
  if (document.title !== t) document.title = t;
}

/* the kinds of the horde met in a game, kept in this browser for the bestiary of the title menu (suggestions 192, 193) */
function bestiaryTick() {
  if (!wavesState.waveOn) return;
  let s;
  try {
    s = new Set(JSON.parse(localStorage.getItem("dk_bst") || "[]"));
  } catch {
    return;
  }
  const n0 = s.size;
  if (SW.n) s.add("husk");
  if ((sessionState.WLD || []).some((e) => e[0] === 2)) s.add("crow");
  for (const u of sessionState.units)
    if (u.t === 1 && u.hp > 0) s.add(u.boss ? "boss" : u.chief ? "chief" : u.ram ? "ram" : u.zx ? "x_" + u.zx : u.type);
  if (s.size !== n0)
    try {
      localStorage.setItem("dk_bst", JSON.stringify([...s]));
    } catch {
      /* the bestiary stays as it was */
    }
}

function watch() {
  titleTick();
  bestiaryTick();
  if (!sessionState.started || sessionState.over || !sessionState.inGame || sessionState.paused) return;
  const on = qpref("rmd", true);
  /* the population is full: said once each time it fills */
  const p = LPL(),
    full = popUsed(p) >= popCap(p);
  if (full && !N.popF && on && say("Population limit reached: build houses for more", 4)) snd("err");
  N.popF = full;
  /* idle peasants: a reminder every minute while some stand idle */
  N.idleT += 1;
  if (on && N.idleT >= 60) {
    const n = idleN();
    if (n && say("Idle peasants - " + n + " - Press " + kdisp(KB.idle) + " to find them", 4)) N.idleT = 0;
    else if (!n) N.idleT = 0;
  }
  /* ten seconds before the wave */
  if (!wavesState.waveOn && !sessionState.peace && sessionState.waveT <= 10 && sessionState.waveT > 8) {
    if (N.w10 !== sessionState.waveN && on && say("The wave comes in 10 seconds", 3)) {
      N.w10 = sessionState.waveN;
      snd("horn");
    }
  }
  /* the King below a third of his life, the castle below half of its walls: told once each time they fall under it */
  const K = sessionState.units.find((u) => u.t === 0 && u.type === "king" && (!MP.on || (u.pl | 0) === p));
  const kl = K && K.hp > 0 && K.hp < T.king.hp * 0.33;
  if (kl && !N.kl && on && say("King Naraige is badly hurt - pull him back", 4)) snd("alarm");
  N.kl = kl;
  const cs = p === 1 && sessionState.CS2 ? sessionState.CS2 : sessionState.CS,
    cl = cs && cs.hp > 0 && cs.hp < cs.max * 0.5;
  if (cl && !N.cl && on && say("The castle is below half its strength", 4)) snd("alarm");
  N.cl = cl;
  /* a building of yours finished, or lost (walls, paths and torches are too many to tell) */
  const now = new Set();
  for (const s of sessionState.structs)
    if (s.t === 0 && (!MP.on || (s.pl | 0) === p) && !QUIET.has(s.type) && s.hp > 0) {
      now.add(s);
      if (s.prog >= 1 && N.built.has(s) && N.built.get(s)[0] < 1 && on)
        say((NAMES[s.type] || s.type) + " finished", 2.5);
    }
  if (N.built.size && on)
    for (const [s, v] of N.built)
      /* gone after being beaten down (a building pulled down by its owner was whole) */
      if (!now.has(s) && v[0] >= 1 && v[1] < 0.6 && s.type !== "castle") {
        if (say("Your " + (NAMES[s.type] || s.type).toLowerCase() + " was destroyed", 4)) snd("alarm");
        break;
      }
  N.built = new Map([...now].map((s) => [s, [s.prog, s.hp / (s.max || 1)]]));
}
const QUIET = new Set(["wall", "path", "torch", "gate", "spike", "tar", "net"]);

/* top left, under the bar: frames per second and the clock of the computer, when the options are on */
/* the tooltips wait for the pointer to rest half a second after it moved, and leave after eight seconds without a move,
   so a pointer left over the castle does not keep a box on the middle of the screen (review pass, #249) */
const capF = (s) => (s ? s.charAt(0).toUpperCase() + s.slice(1) : s);
function pointerRest(dt) {
  const m = inputState.mouse;
  if (Math.abs(m.x - N.mx) + Math.abs(m.y - N.my) > 3) {
    N.mx = m.x;
    N.my = m.y;
    if (N.mseen) N.moved = true;
    N.mseen = true;
    N.still = 0;
  } else N.still += dt;
  inputState.still = N.moved && !inputState.ptr ? N.still : -1;
  return inputState.still > 0.45 && inputState.still < 8;
}

/* ---- a starting bonus (suggestion 245): a new solo game opens on three cards drawn from six; the one picked is given at once and the
   cards stay for the first two minutes of the game. The castle keeps that it was chosen (saved whole). Never under browser automation (the tests) ---- */
const CARDS = [
  ["Full coffers", "+150 gold", (R) => (R.g += 150)],
  ["Timber", "+150 wood", (R) => (R.w += 150)],
  ["Quarry", "+120 stone", (R) => (R.s += 120)],
  ["Granary", "+150 food", (R) => (R.f = (R.f || 0) + 150)],
  ["Builders", "+80 wood and +60 stone", (R) => ((R.w += 80), (R.s += 60))],
  ["Merchant's purse", "+80 gold and +60 food", (R) => ((R.g += 80), (R.f = (R.f || 0) + 60))],
];
let cardSet = null;
function startCards(UW) {
  const c = sessionState.CS;
  if (
    !c ||
    c.card ||
    MP.on ||
    navigator.webdriver ||
    !sessionState.started ||
    sessionState.over ||
    sessionState.waveN > 0 ||
    sessionState.time > 120 ||
    sessionState.peace
  ) {
    if (c && c.card) cardSet = null;
    return;
  }
  if (!cardSet) {
    const I = [0, 1, 2, 3, 4, 5];
    for (let i = I.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [I[i], I[j]] = [I[j], I[i]];
    }
    /* prestige (suggestion 244): a kingdom that felled the Colossus once gets a fourth card */
    cardSet = I.slice(0, prestige() > 0 ? 4 : 3);
  }
  const W = 120,
    H = 64,
    gap = 10,
    x0 = Math.round(UW / 2 - (W * cardSet.length + gap * (cardSet.length - 1)) / 2),
    y0 = 156;
  T_(
    "Choose a starting bonus",
    Math.round(UW / 2 - tw(L("Choose a starting bonus"), 1.2) / 2),
    y0 - 22,
    "#ffe9b0",
    1.2,
  );
  cardSet.forEach((k, i) => {
    const [n, d, f] = CARDS[k],
      x = x0 + i * (W + gap),
      hv = inR(inputState.mouse, U(x, y0, W, H));
    frame(x, y0, W, H, TIPP, UIT.rad.small);
    if (hv) {
      const g = canvasesState.ctx;
      g.strokeStyle = "#ffe066";
      g.lineWidth = 1.5;
      g.strokeRect(x + 0.5, y0 + 0.5, W - 1, H - 1);
    }
    T_(n, x + 8, y0 + 10, "#ffe9b0", 1);
    T_(d, x + 8, y0 + 32, "#cfe8a0", 0.9);
    hudState.uiHits.push({
      ...U(x, y0, W, H),
      fn: () => {
        const R = playersState.RESP[0];
        if (R) f(R);
        c.card = k + 1;
        cardSet = null;
        snd("coin");
        hudDisplayState.msgS = n + " - " + d;
        hudDisplayState.msgT = 3;
      },
    });
  });
}

let voiced = 0;
/* words of t on lines no wider than mw (scale .85 of the pixel font) */
function wrapSay(t, mw) {
  const out = [];
  let cur = "";
  for (const wd of String(t).split(" ")) {
    const nx = cur ? cur + " " + wd : wd;
    if (cur && tw(nx, 0.85) > mw) {
      out.push(cur);
      cur = wd;
    } else cur = nx;
  }
  if (cur) out.push(cur);
  return out.length ? out : [""];
}

export function qolHud(UW, dt) {
  const rest = pointerRest(dt);
  N.fn++;
  N.ft += dt;
  if (N.ft >= 0.5) {
    N.fps = Math.round(N.fn / N.ft);
    N.fn = 0;
    N.ft = 0;
  }
  /* the building under the pointer, four times a second, for its reach (rendering/frame.js draws it when nothing is selected) */
  if (++N.hn >= 15) {
    N.hn = 0;
    let h = null,
      hb = null;
    if (sessionState.started && !inputState.ptr && !inputState.touch && inputState.mouse.x >= 0 && qpref("utp", true)) {
      const s = pickStruct(inputState.mouse);
      if (s && s.t === 0 && (!MP.on || (s.pl | 0) === LPL())) hb = s;
      if (hb && s.prog >= 1 && rangeOf(s)) h = s;
    }
    inputState.hov = qpref("hrg", true) ? h : null;
    /* a tree, a boulder or a gold vein under the pointer: what is left of it */
    N.rs = null;
    if (
      !hb &&
      sessionState.started &&
      !inputState.ptr &&
      !inputState.touch &&
      inputState.mouse.x >= 0 &&
      qpref("utp", true)
    ) {
      const w = wpos();
      if (w && isFinite(w.x) && visibleAt(w.x, w.y)) {
        const tx = Math.floor(w.x / TS),
          ty = Math.floor(w.y / TS),
          i = ty * TW + tx;
        if (tx >= 0 && ty >= 0 && tx < TW && ty < TH && RESK[ter[i]] && amt[i] > 0) N.rs = [ter[i], amt[i]];
      }
    }
    N.hb = hb;
  }
  N.t += dt;
  if (N.t >= 1) {
    N.t = 0;
    watch();
  }
  const P = [];
  if (qpref("fps", false)) P.push(N.fps + " FPS");
  if (qpref("clk", false)) {
    const d = new Date();
    P.push(String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0"));
  }
  if (P.length) T_(P.join("   "), 4, (settingsState.TOPH || 24) + 3, "#d9c9a0", 0.75);
  /* what a building of yours is, under the pointer (#248): its name, its life, who works it and its reach */
  const B = N.hb;
  if (
    B &&
    rest &&
    !hudDisplayState.utip &&
    !sessionState.mode &&
    sessionState.structs.includes(B) &&
    !hudState.uiHits.some((h) => inR(inputState.mouse, h))
  ) {
    const ln = [capF(L(NAMES[B.type] || B.type))];
    if (B.prog < 1) ln.push(L("Under construction") + " " + Math.floor(B.prog * 100) + " %");
    else ln.push(L("Health") + ": " + Math.ceil(B.hp) + " / " + Math.ceil(B.max));
    if (B.prog >= 1 && WKT.has(B.type)) ln.push(L(wkOf(B) ? "Worked by a peasant" : "Nobody works it"));
    /* who stands on a wall or a tower, and what a barracks is training */
    if (B.prog >= 1 && GCAP[B.type])
      ln.push(L("Garrison") + ": " + (B.garr ? B.garr.length : 0) + " / " + (GCAP[B.type] + (B.st ? 2 : 0)));
    const q = sessionState.queue.find((x) => x.b === B);
    if (q)
      ln.push(L("Training") + ": " + L(NAMES[q.type] || q.type) + " " + Math.floor((1 - q.left / q.tot) * 100) + " %");
    const rg = B.prog >= 1 && rangeOf(B);
    if (rg) ln.push(L("Range") + ": " + Math.round(rg.r) + " " + L("tiles"));
    const w = Math.max(...ln.map((s) => tw(s, 0.9))) + 14,
      h = ln.length * 11 + 8,
      tx = Math.min(UW - w - 2, Math.max(2, Math.round(inputState.mouse.x / hudDisplayState.UIS) + 12)),
      ty = Math.max(26, Math.round(inputState.mouse.y / hudDisplayState.UIS) - h - 6);
    frame(tx, ty, w, h, TIPP, UIT.rad.small);
    ln.forEach((s, i) => T_(s, tx + 7, ty + 5 + i * 11, i ? "#aaaaaa" : "#ffe9b0", 0.9));
  }
  if (
    N.rs &&
    rest &&
    !N.hb &&
    !hudDisplayState.utip &&
    !sessionState.mode &&
    !hudState.uiHits.some((h) => inR(inputState.mouse, h))
  ) {
    const ln = [L(RESK[N.rs[0]]), L("Loads left") + ": " + N.rs[1]],
      w = Math.max(...ln.map((s) => tw(s, 0.9))) + 14,
      h = ln.length * 11 + 8,
      tx = Math.min(UW - w - 2, Math.max(2, Math.round(inputState.mouse.x / hudDisplayState.UIS) + 12)),
      ty = Math.max(26, Math.round(inputState.mouse.y / hudDisplayState.UIS) - h - 6);
    frame(tx, ty, w, h, TIPP, UIT.rad.small);
    ln.forEach((s, i) => T_(s, tx + 7, ty + 5 + i * 11, i ? "#aaaaaa" : "#cfe8a0", 0.9));
  }
  /* zombies out of sight during a raid: red marks on the edge of the screen, towards where they are (suggestion 182); one per
     sixteenth of the circle, the swarm sampled */
  if (wavesState.waveOn && !sessionState.over && qpref("osm", true)) {
    const W = canvasesState.ctx.canvas.width / hudDisplayState.UIS,
      H = canvasesState.ctx.canvas.height / hudDisplayState.UIS,
      cx = W / 2,
      cy = H / 2,
      seen = new Uint8Array(16),
      mark = (x, y) => {
        const q = scr(x / TS, 0.3, y / TS);
        if (!q.ok) return;
        const sx = q.x / hudDisplayState.UIS,
          sy = q.y / hudDisplayState.UIS;
        if (sx >= 0 && sy >= 0 && sx <= W && sy <= H) return;
        const a = Math.atan2(sy - cy, sx - cx),
          b = (((a / (Math.PI * 2)) * 16 + 16.5) | 0) % 16;
        if (seen[b]) return;
        seen[b] = 1;
        const k = Math.min((W / 2 - 14) / Math.abs(Math.cos(a) || 1e-6), (H / 2 - 30) / Math.abs(Math.sin(a) || 1e-6)),
          ex = cx + Math.cos(a) * k,
          ey = cy + Math.sin(a) * k,
          g = canvasesState.ctx;
        /* the HUD context is already scaled to UI units */
        g.save();
        g.translate(ex, ey);
        g.rotate(a);
        g.fillStyle = "rgba(255,60,50,.85)";
        g.beginPath();
        g.moveTo(9, 0);
        g.lineTo(-5, -6);
        g.lineTo(-5, 6);
        g.closePath();
        g.fill();
        g.restore();
      };
    for (const u of sessionState.units) if (u.t === 1 && u.hp > 0) mark(u.x, u.y);
    for (let i = 0; i < SW.n; i += 40) mark(SW.x[i], SW.y[i]);
  }
  stockYards(dt);
  ambient(dt);
  if (hudDisplayState.cheerT > 0) hudDisplayState.cheerT -= dt;
  /* the boss comes (suggestion 186): the camera glides to it for a moment, then back where it was; solo, view from above, with the option */
  {
    const c = hudDisplayState.cine;
    if (c) {
      if (MP.on || kingViewState.on || !qpref("bcam", true) || sessionState.paused) hudDisplayState.cine = null;
      else {
        if (!c.b) c.b = { x: CAM.x, z: CAM.z };
        c.t -= dt;
        const go = c.t > 0.9,
          tx = go ? c.x : c.b.x,
          tz = go ? c.z : c.b.z,
          k = Math.min(1, dt * 4);
        CAM.x += (tx - CAM.x) * k;
        CAM.z += (tz - CAM.z) * k;
        if (c.t <= 0) {
          CAM.x = c.b.x;
          CAM.z = c.b.z;
          hudDisplayState.cine = null;
        }
      }
    }
  }
  startCards(UW);
  /* the King speaks (suggestion 237): a bubble over his head; with the option, the browser's voice says it too (suggestion 238) */
  if (hudDisplayState.ksT > 0 && hudDisplayState.ksay) {
    if (voiced !== hudDisplayState.ksN) {
      voiced = hudDisplayState.ksN;
      if (qpref("voice", false) && window.speechSynthesis && !navigator.webdriver)
        try {
          const u = new SpeechSynthesisUtterance(L(hudDisplayState.ksay));
          u.lang =
            {
              gb: "en-GB",
              fr: "fr-FR",
              es: "es-ES",
              de: "de-DE",
              it: "it-IT",
              pt: "pt-PT",
              nl: "nl-NL",
              pl: "pl-PL",
              tr: "tr-TR",
            }[LANGS[LANG][1]] || "en-GB";
          u.pitch = 0.7;
          u.rate = 0.95;
          speechSynthesis.cancel();
          speechSynthesis.speak(u);
        } catch {
          /* no voice on this machine */
        }
    }
    hudDisplayState.ksT -= dt;
    const k = sessionState.units.find((u) => u.type === "king" && u.t === 0 && u.hp > 0 && (u.pl | 0) === LPL()),
      q = k && scr(k.x / TS, (k.dy || 0) + 2.8, k.y / TS);
    if (q && q.ok) {
      const S = hudDisplayState.UIS,
        sx = q.x / S,
        sy = q.y / S,
        /* a long saying (the story of the bastion) wraps on lines no wider than the screen allows (review pass, #249) */
        lines = wrapSay(L(hudDisplayState.ksay), Math.min(UW - 18, 280)),
        w = Math.ceil(Math.max(...lines.map((t) => tw(t, 0.85)))) + 14,
        bh = 6 + lines.length * 10,
        bx = Math.round(Math.max(2, Math.min(UW - w - 2, sx - w / 2))),
        by = Math.round(sy - 10 - bh),
        g = canvasesState.ctx,
        a = Math.min(1, hudDisplayState.ksT * 2);
      g.save();
      g.globalAlpha = a;
      g.fillStyle = "rgba(250,244,228,.94)";
      g.strokeStyle = "rgba(60,40,20,.6)";
      g.lineWidth = 1;
      g.beginPath();
      if (g.roundRect) g.roundRect(bx, by, w, bh, 5);
      else g.rect(bx, by, w, bh);
      g.fill();
      g.stroke();
      g.beginPath();
      g.moveTo(sx - 4, by + bh);
      g.lineTo(sx + 4, by + bh);
      g.lineTo(sx, by + bh + 6);
      g.closePath();
      g.fill();
      lines.forEach((t, i) => T_(t, bx + 7, by + 3 + i * 10, "#3a2a18", 0.85));
      g.restore();
    }
  }
  /* the control groups as small buttons under the top bar (suggestion 77): a click recalls the group, like Shift + its digit */
  {
    const G = cgList();
    let gx = 4;
    const gy = (settingsState.TOPH || 24) + (P.length ? 14 : 3);
    for (const [d, n] of G) {
      const s = d + " \u00b7 " + n,
        w = Math.ceil(tw(s, 0.75)) + 10;
      frame(gx, gy, w, 13, TIPP, 3);
      T_(s, gx + 5, gy + 2, "#ffe9b0", 0.75);
      hudState.uiHits.push({
        ...U(gx, gy, w, 13),
        fn: () => dispatchEvent(new KeyboardEvent("keydown", { code: "Digit" + d, key: String(d), shiftKey: true })),
        tip: ["Group " + d, "Click: select it, twice: go to it"],
      });
      gx += w + 3;
    }
  }
  /* placing something the kingdom cannot pay: what is missing, beside the pointer (#248) */
  /* and what it costs when it can be paid */
  const md = sessionState.mode;
  if (md && C[md] && Object.keys(C[md]).length && inputState.mouse.x >= 0 && !inputState.touch) {
    const can = ok(C[md]),
      s = can
        ? Object.entries(C[md])
            .filter(([, v]) => v > 0)
            .map(([k, v]) => v + " " + L(RESN[k] || k))
            .join("   ")
        : lack(C[md]).replace("Not enough resources - ", ""),
      x = Math.round(inputState.mouse.x / hudDisplayState.UIS) + 14,
      y = Math.round(inputState.mouse.y / hudDisplayState.UIS) + 14;
    if (s) T_(s, Math.min(x, UW - tw(s, 0.8) - 4), y, can ? "#bfe8a0" : "#ff8a7a", 0.8);
  }
  return UW;
}

/* keys added by #248, kept out of the input modules: quicksave and quickload, undo the last building, a guard before leaving the page */
export function initializeQolKeys() {
  hudDisplayState.msgK = qpref("msgk", 1);
  addEventListener("keydown", (e) => {
    if (nameTyping() || (document.activeElement && document.activeElement.tagName === "INPUT")) return;
    const k = e.key;
    /* Ctrl + S saves to the quicksave slot (never the browser's "save page"), Ctrl + Shift + S loads it; F5 stays the browser's reload */
    if ((e.ctrlKey || e.metaKey) && (k === "s" || k === "S")) {
      e.preventDefault();
      if (!sessionState.inGame || sessionState.over) return;
      if (e.shiftKey) quickLoad();
      else
        saveGame(QUICK, true).then(() => {
          hudDisplayState.msgS = "Quicksaved - Ctrl+Shift+S loads it";
          hudDisplayState.msgT = 2.5;
        });
      return;
    }
    /* Ctrl + A: the whole army (never the browser's "select all") */
    if ((e.ctrlKey || e.metaKey) && (k === "a" || k === "A") && sessionState.started && !sessionState.over) {
      e.preventDefault();
      let n = 0;
      for (const u of sessionState.units) {
        u.sel = u.t === 0 && u.type !== "peasant" && u.hp > 0 && !u.shel && !u.gar && (!MP.on || (u.pl | 0) === LPL());
        if (u.sel) n++;
      }
      selectionState.selB = null;
      sessionState.mode = null;
      hudDisplayState.msgS = n ? n + " x " + L("Soldiers") : "No soldiers";
      hudDisplayState.msgT = 2;
      return;
    }
    /* Ctrl + Z: the last building laid, still on its scaffold, is taken back and paid back */
    if ((e.ctrlKey || e.metaKey) && (k === "z" || k === "Z") && sessionState.started && !sessionState.over) {
      e.preventDefault();
      let b = null;
      for (const s of sessionState.structs)
        if (
          s.t === 0 &&
          s.prog < 1 &&
          s.hp > 0 &&
          s.type !== "castle" &&
          (!MP.on || (s.pl | 0) === LPL()) &&
          (!b || s.sid > b.sid)
        )
          b = s;
      if (!b) {
        hudDisplayState.msgS = "Nothing to take back";
        hudDisplayState.msgT = 2;
        return;
      }
      selectionState.selB = b;
      build("demolish", b.tx, b.ty);
      selectionState.selB = null;
      hudDisplayState.msgS = "Building taken back (refunded)";
      hudDisplayState.msgT = 2;
    }
  });
  /* the browser asks before the page is left during a game (the desktop launcher has its own close) */
  addEventListener("beforeunload", (e) => {
    if (window.NARX || !sessionState.inGame || sessionState.over || (sessionState.waveN | 0) < 1) return;
    e.preventDefault();
    e.returnValue = "";
  });
}
