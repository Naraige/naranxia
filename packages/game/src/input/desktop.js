import { NAV } from "../ui/menu-nav.js";
import { questPanelState } from "../ui/quest-panel.js";
import { kitTouchCancel, kitTouchEnd, kitTouchMove, kitTouchStart, kitWheel } from "../ui/menu-kit.js";
import { rangeOf } from "../ai/kingdoms.js";
import { SAPL, wkOf, WKT } from "../ai/workplaces.js";
import { aInit, snd, toggleSound } from "../audio/sound.js";
import { backgroundLoopState } from "../core/background-loop.js";
import { hyp } from "../core/math.js";
import { build, constructionState, FORMS, placeErr, siteFit, tfo } from "../gameplay/construction.js";
import { army, buy } from "../gameplay/economy.js";
import { formationsState, order, setStance } from "../gameplay/formations.js";
import { kingSkill } from "../gameplay/king-skills.js";
import { roleHooks } from "../gameplay/role-hooks.js";
import { openMenu, startGame } from "../gameplay/lifecycle.js";
import { HOMEC, playersState, setTier } from "../gameplay/players.js";
import { bsz, C, ROTT, RS, T, TH, TS, TW, UPC } from "../gameplay/rules.js";
import { sel, selectionState, TRB } from "../gameplay/selection.js";
import { sessionState } from "../gameplay/session.js";
import { callWave } from "../gameplay/waves.js";
import { inputState, keys } from "./state.js";
import { camBack, camFwd, camMark, centreOf, qpref, selSummary, zoomGoal, zoomStop, zoomTo } from "./qol.js";
import { lobbyShow } from "../multiplayer/lobby.js";
import { setPause } from "../multiplayer/lockstep.js";
import { MP } from "../multiplayer/session.js";
import { home, scr, wpos } from "../rendering/camera.js";
import { puff } from "../rendering/effects.js";
import { PKL, pkLiveFocus } from "../rendering/live-site-preview.js";
import { rs } from "../rendering/resolution.js";
import { CAM, camera } from "../rendering/scene.js";
import { PK, pkSet, PKU } from "../rendering/site-picker.js";
import { pickStruct } from "../rendering/structures.js";
import { buildMenuState, cycleTab } from "../ui/build-menu.js";
import { BK, NAMES } from "../ui/build-catalog.js";
import { cv } from "../ui/canvases.js";
import { hudState, inR, mmRect, selIdle, selPeas } from "../ui/hud.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { isCode, KB, kbAct, kbCustom, kbPhys, layNote, nameTyping, saveKB } from "../ui/settings.js";
import { mmToWorld } from "../ui/minimap.js";
import { settingsState } from "../ui/panel-state.js";
import { confirmPick, openPicker, pkRotate, PVH, PVW, sitePickerState } from "../ui/site-picker.js";
import { occ } from "../world/terrain-state.js";

/* ---- input ---- */
const pos = (e) => {
  const r = cv.getBoundingClientRect();
  return { x: ((e.clientX - r.left) * cv.width) / r.width, y: ((e.clientY - r.top) * cv.height) / r.height };
};

/* a point of the minimap (canvas pixels) to the world tile it shows: the minimap is framed on the explored land (ui/minimap.js) */
/* a district in one placement (suggestion 120): the house where clicked, then a farm and a storage on the first free spots around it, each
   checked here and sent as an ordinary build (so co-op runs them as commands) */
const DOFF = [
  [13, 0],
  [-17, 0],
  [0, 13],
  [0, -17],
  [13, 13],
  [-17, -17],
  [13, -17],
  [-17, 13],
  [26, 0],
  [0, 26],
];
function districtAt(tx, ty) {
  if (placeErr("house", tx, ty) || siteFit("house", tx, ty) < 0) {
    build("house", tx, ty);
    return;
  }
  build("house", tx, ty);
  /* each spot must fit the ground (siteFit) and keep off the house and the spot taken before it: in co-op the builds are commands run
     later, so the ground does not show them yet (review #249: the storage always took the farm's spot and was refused) */
  const took = [[tx, ty, bsz("house")]];
  for (const t of ["farm", "storage"]) {
    const z = bsz(t),
      o = DOFF.find(
        ([dx, dy]) =>
          !placeErr(t, tx + dx, ty + dy) &&
          siteFit(t, tx + dx, ty + dy) >= 0 &&
          took.every(([x, y, w]) => tx + dx >= x + w || tx + dx + z <= x || ty + dy >= y + w || ty + dy + z <= y),
      );
    if (o) {
      build(t, tx + o[0], ty + o[1]);
      took.push([tx + o[0], ty + o[1], z]);
    }
  }
  constructionState.dist = false;
}
export function mmGo(p) {
  const w = mmToWorld((p.x - mmRect.x) / mmRect.w, (p.y - mmRect.y) / mmRect.h);
  if (!hudState.mmDrag) camMark();
  CAM.x = Math.max(2, Math.min(TW - 2, w.x));
  CAM.z = Math.max(2, Math.min(TH - 2, w.y));
}

let hovHit = "";
/* zoom (#248): eased over a few frames; from the wheel it closes in on the point under the cursor, and the option can turn the wheel round */
export function camZoom(d, cur) {
  if (cur && qpref("iz", false)) d = -d;
  if (roleHooks.zoom(d)) return;
  const d0 = zoomGoal(),
    d1 = Math.max(7, Math.min(160, d0 * (d > 0 ? 1.18 : 1 / 1.18)));
  let px = 0,
    pz = 0;
  if (cur && d1 !== d0) {
    const w = wpos();
    if (w && isFinite(w.x)) {
      const f = 1 - d1 / d0;
      px = (w.x / TS - CAM.x) * f;
      pz = (w.y / TS - CAM.z) * f;
    }
  }
  if (cur) zoomTo(d1, px, pz);
  else {
    /* the keys step at once */
    zoomStop();
    CAM.dist = d1;
  }
}

export function panCam(dx, dy) {
  const u = (2 * CAM.dist * Math.tan((camera.fov * Math.PI) / 360)) / cv.height,
    s = Math.sin(CAM.yaw),
    c = Math.cos(CAM.yaw),
    sp = Math.sin(CAM.pitch);
  CAM.x -= (dx * c - (dy * s) / sp) * u;
  CAM.z -= (-dx * s - (dy * c) / sp) * u;
}

export function pickUnit(p) {
  let b = null,
    bd = (inputState.touch ? 34 : 20) * inputState.DPR;
  for (const u of sessionState.units)
    if (u.t === 0 && !u.shel) {
      const q = scr(u.x / TS, (u.dy || 0) + 0.32, u.y / TS);
      if (!q.ok) continue;
      const dd = hyp(q.x - p.x, q.y - p.y);
      if (dd < bd) {
        bd = dd;
        b = u;
      }
    }
  return b;
}

let lastClk = 0,
  lastTy = "";
/* touch hit slop: small buttons get a 44 css px target; among several, the nearest centre wins. Hits with a tip wait for the finger to lift (a long press shows the tip instead). */
const TMIN = 44;
export function touchHit(p) {
  const m = TMIN * inputState.DPR,
    hs = hudState.uiHits;
  const ex = hs.find((h) => h.fn && inR(p, h));
  if (ex) return ex;
  let b = null,
    bd = 1e9;
  for (const h of hs) {
    if (!h.fn || (h.w >= m && h.h >= m)) continue;
    const w = Math.max(h.w, m),
      hh = Math.max(h.h, m),
      cx = h.x + h.w / 2,
      cy = h.y + h.h / 2;
    if (Math.abs(p.x - cx) <= w / 2 && Math.abs(p.y - cy) <= hh / 2) {
      const dd = Math.hypot(p.x - cx, p.y - cy);
      if (dd < bd) {
        bd = dd;
        b = h;
      }
    }
  }
  return b;
}
const lpClear = () => {
  const l = inputState.lp;
  if (l) clearTimeout(l.to);
  inputState.lp = null;
};
const hitKey = (h) => (h.x | 0) + "," + (h.y | 0) + "," + (h.w | 0);
const paint = () => {
  const w = wpos(),
    tx = Math.floor(w.x / TS),
    ty = Math.floor(w.y / TS);
  if ((sessionState.mode === "raise" || sessionState.mode === "dig") && tfo.has(ty * TW + tx)) return;
  build(sessionState.mode, tx, ty);
};

export function initializeDesktopInput() {
  cv.oncontextmenu = (e) => e.preventDefault();

  cv.addEventListener("pointercancel", () => {
    kitTouchCancel();
    lpClear();
    inputState.ptr = null;
    inputState.box = null;
    hudState.mmDrag = false;
    settingsState.sliderDrag = null;
  });
  addEventListener("mouseup", (e) => {
    roleHooks.mouse(e, false);
    if (e.target !== cv) {
      inputState.ptr = null;
      inputState.box = null;
      hudState.mmDrag = false;
    }
  });
  document.addEventListener("visibilitychange", () => {
    if (document.hidden) for (const k in keys) keys[k] = false;
  });

  cv.onpointerdown = (e) => {
    /* the mouse Back button: the camera returns to where it was before the last jump (#248) */
    if (e.button === 4 && sessionState.started) {
      e.preventDefault();
      camFwd();
      return;
    }
    if (e.button === 3 && sessionState.started) {
      e.preventDefault();
      if (!camBack()) {
        hudDisplayState.msgS = "No earlier view";
        hudDisplayState.msgT = 1.5;
      }
      return;
    }
    /* a double click of the wheel button sets the camera back north, at its usual tilt (#248) */
    if (e.button === 1 && sessionState.started) {
      const n = performance.now();
      if (n - (inputState.mdc || 0) < 400) {
        CAM.yaw = 0;
        CAM.pitch = 0.92;
        inputState.mdc = 0;
      } else inputState.mdc = n;
    }
    cv.setPointerCapture(e.pointerId);
    const p = pos(e);
    inputState.mouse = p;
    aInit();
    if (backgroundLoopState.autoPaused && sessionState.paused && sessionState.started && !MP.on) {
      sessionState.paused = false;
      backgroundLoopState.autoPaused = false;
      inputState.ptr = null;
      return;
    }
    const h = e.pointerType === "touch" ? touchHit(p) : hudState.uiHits.find((h) => h.fn && inR(p, h));
    if (e.pointerType === "touch" && !sessionState.started && kitTouchStart(p, h)) {
      inputState.ptr = null;
      return;
    }
    if (h && e.pointerType === "touch" && h.tip && !h.rfn) {
      lpClear();
      const l = { h, x: e.clientX, y: e.clientY, fired: false };
      l.to = setTimeout(() => {
        if (inputState.lp === l) {
          l.fired = true;
          hudState.tipKey = hitKey(h);
          hudState.tipT = performance.now() + 3200;
          snd("hover");
        }
      }, 480);
      inputState.lp = l;
      inputState.ptr = null;
      return;
    }
    if (h) {
      snd("click");
      inputState.uiDown = performance.now();
      (e.button === 2 && h.rfn ? h.rfn : h.fn)();
      inputState.ptr = null;
      return;
    }
    if (sitePickerState.picking) {
      if (!hudState.uiRects.some((r) => inR(p, r)))
        inputState.ptr = { x: e.clientX, y: e.clientY, m: 0, btn: e.button, pk: 1 };
      return;
    }
    if (!sessionState.started || sessionState.over || sessionState.showMap) return;
    if (inR(p, mmRect)) {
      /* right-click on the minimap sends the selected units there (#248) */
      if (e.button === 2 && sel().length && !sessionState.mode) {
        const w = mmToWorld((p.x - mmRect.x) / mmRect.w, (p.y - mmRect.y) / mmRect.h),
          w2 = { x: w.x * TS, y: w.y * TS };
        order(w2);
        snd("order");
        return;
      }
      mmGo(p);
      hudState.mmDrag = true;
      return;
    }
    if (hudState.uiRects.some((r) => inR(p, r))) return;
    if (roleHooks.mouse(e, true)) return;
    const fo = e.button === 2 && !sessionState.mode && sel().some((u) => u.type !== "peasant");
    inputState.ptr = {
      x: e.clientX,
      y: e.clientY,
      m: 0,
      alt: e.altKey,
      /* the wheel button drags the view along (#248); the right button still turns it */
      pan: (e.button === 0 && inputState.panMode) || e.button === 1,
      rot: e.button === 2 && !fo,
      shift: e.shiftKey,
      ctrl: e.ctrlKey || e.metaKey,
      fo: fo ? { w0: wpos(), w1: null } : null,
      sx: p.x,
      sy: p.y,
      btn: e.button,
    };
    inputState.box = null;
  };

  cv.onpointermove = (e) => {
    inputState.mouse = pos(e);
    if (kitTouchMove(inputState.mouse)) return;
    if (
      inputState.lp &&
      Math.hypot(e.clientX - inputState.lp.x, e.clientY - inputState.lp.y) > 12 &&
      !inputState.lp.fired
    )
      lpClear();
    if (e.pointerType === "mouse" && e.buttons === 0) {
      const hh = hudState.uiHits.find((h) => h.fn && h.tip && inR(inputState.mouse, h)),
        k = hh ? (hh.x | 0) + "," + (hh.y | 0) + "," + (hh.w | 0) : "";
      if (k !== hovHit) {
        hovHit = k;
        if (k) snd("hover");
      }
    }
    if (
      e.pointerType === "mouse" &&
      e.buttons === 0 &&
      (inputState.ptr || hudState.mmDrag || settingsState.sliderDrag)
    ) {
      inputState.ptr = null;
      inputState.box = null;
      hudState.mmDrag = false;
      settingsState.sliderDrag = null;
    }
    if (settingsState.sliderDrag) {
      settingsState.sliderDrag.set(
        Math.max(
          0,
          Math.min(
            1,
            (inputState.mouse.x / hudDisplayState.UIS - settingsState.sliderDrag.x) / settingsState.sliderDrag.w,
          ),
        ),
      );
      return;
    }
    if (hudState.mmDrag) {
      mmGo(inputState.mouse);
      return;
    }
    if (!inputState.ptr) return;
    const dx = e.clientX - inputState.ptr.x,
      dy = e.clientY - inputState.ptr.y,
      k = cv.width / cv.getBoundingClientRect().width;
    inputState.ptr.m += Math.abs(dx) + Math.abs(dy);
    inputState.ptr.x = e.clientX;
    inputState.ptr.y = e.clientY;
    if (inputState.ptr.pk && PKL.on) {
      if (inputState.ptr.m > 6) {
        if (inputState.ptr.btn === 0) panCam(dx * k, dy * k);
        else {
          CAM.yaw -= dx * 0.007;
          CAM.pitch = Math.max(CAM.pmin || 0.35, Math.min(1.38, CAM.pitch + dy * 0.005));
        }
      }
      return;
    }
    if (inputState.ptr.pk) {
      if (inputState.ptr.m > 6 && PK) {
        if (inputState.ptr.btn === 0) {
          const sp = PK.dist * 0.0012 * k;
          PK.tx -= (dx * Math.cos(PK.yaw) - (dy * Math.sin(PK.yaw)) / Math.max(0.3, Math.sin(PK.pitch))) * sp;
          PK.tz += (dx * Math.sin(PK.yaw) + (dy * Math.cos(PK.yaw)) / Math.max(0.3, Math.sin(PK.pitch))) * sp;
          PK.tx = Math.max(0, Math.min(PVW * PKU, PK.tx));
          PK.tz = Math.max(0, Math.min(PVH * PKU, PK.tz));
        } else {
          PK.yaw -= dx * 0.007;
          PK.pitch = Math.max(0.3, Math.min(1.45, PK.pitch + dy * 0.005));
        }
      }
      return;
    }

    if (inputState.ptr.fo) {
      if (inputState.ptr.m > 8) inputState.ptr.fo.w1 = wpos();
    } else if (inputState.ptr.rot) {
      if (inputState.ptr.m > 8) {
        CAM.yaw -= dx * 0.007;
        CAM.pitch = Math.max(CAM.pmin || 0.35, Math.min(1.38, CAM.pitch + dy * 0.005));
      }
    } else if (inputState.ptr.pan) {
      if (inputState.ptr.m > 8) panCam(dx * k, dy * k);
    } else if (inputState.ptr.m > 8) {
      if (
        /* walls are laid along the drag too, cell after cell (#248) */
        (sessionState.mode === "path" ||
          sessionState.mode === "wall" ||
          sessionState.mode === "raise" ||
          sessionState.mode === "dig" ||
          sessionState.mode === "upgrade" ||
          sessionState.mode === "spike" ||
          sessionState.mode === "tar" ||
          sessionState.mode === "net") &&
        !sessionState.over
      )
        paint();
      else
        inputState.box = {
          x1: inputState.ptr.sx,
          y1: inputState.ptr.sy,
          x2: inputState.mouse.x,
          y2: inputState.mouse.y,
        };
    }
  };

  cv.onpointerup = () => {
    hudState.mmDrag = false;
    if (kitTouchEnd()) return;
    if (inputState.lp) {
      const l = inputState.lp;
      lpClear();
      if (!l.fired) {
        snd("click");
        l.h.fn();
      }
      return;
    }
    if (inputState.ptr && inputState.ptr.pk && PKL.on) {
      if (inputState.ptr.m <= 6 && inputState.ptr.btn === 0 && PKL.hit) {
        pkSet(PKL.hit.tx, PKL.hit.ty, PKL.hit.ok);
        sitePickerState.pickMsg = PKL.hit.ok ? "" : "Pick dry, gentle land away from the edge of the world";
        snd("click");
      }
      inputState.ptr = null;
      return;
    }
    if (inputState.ptr && inputState.ptr.pk) {
      if (inputState.ptr.m <= 6 && inputState.ptr.btn === 0 && PK && PK.hit) {
        pkSet(PK.hit.tx, PK.hit.ty, PK.hit.ok);
        sitePickerState.pickMsg = PK.hit.ok ? "" : "Pick dry, gentle land away from the edge of the world";
        snd("click");
        PKL.on = true;
        pkLiveFocus(PK.hit.tx, PK.hit.ty);
      }
      inputState.ptr = null;
      return;
    }
    if (settingsState.sliderDrag) {
      settingsState.sliderDrag = null;
      snd("sword");
      return;
    }
    if (!inputState.ptr) return;
    if (inputState.ptr.fo && inputState.ptr.m > 8 && inputState.ptr.fo.w1) {
      const a = inputState.ptr.fo.w0,
        b = inputState.ptr.fo.w1,
        fm = Math.atan2(b.x - a.x, b.y - a.y),
        ft = constructionState.formType;
      if (!constructionState.formType) constructionState.formType = 1;
      formationsState.FORCEF = fm;
      try {
        order(a);
      } finally {
        formationsState.FORCEF = null;
        constructionState.formType = ft;
      }
      puff(a.x, a.y, "#ffe14a", 8, 40);
      inputState.ptr = null;
      buildMenuState.FPV = null;
      return;
    }
    if (inputState.ptr.m <= 8) {
      const w = wpos(),
        p = inputState.mouse;
      if (inputState.ptr.btn === 2) {
        if (sessionState.mode) {
          sessionState.mode = null;
        } else if (
          !sel().length &&
          selectionState.selB &&
          selectionState.selB.type === "barracks" &&
          selectionState.selB.t === 0
        ) {
          /* right-click with a barracks chosen sets its rally point, with the castle chosen the castle's (#248) */
          build("rally", Math.floor(w.x / TS), Math.floor(w.y / TS));
        } else if (!sel().length && selectionState.castleSel) {
          build("rallyc", Math.floor(w.x / TS), Math.floor(w.y / TS));
        } else if (sel().length) {
          const ps = pickStruct(p),
            w2 = ps && ps.t === 0 ? { x: ps.x, y: ps.y } : w;
          /* Alt: the soldiers walk between where they stand and there until another order (#170) */
          if (inputState.ptr.alt && !(ps && ps.t === 0)) {
            w2.pa = 1;
            /* Alt + Shift: one more stop on their patrol (suggestion 69) */
            if (inputState.ptr.shift && sel().some((u) => u.pat)) {
              w2.pp = 1;
              hudDisplayState.msgS = "Patrol: one more stop on their round";
            } else
              hudDisplayState.msgS =
                "Patrol: they walk between here and there until another order - Alt+Shift adds stops";
            hudDisplayState.msgT = 3;
          } else if (inputState.ptr.ctrl && !(ps && ps.t === 0)) {
            /* Ctrl + right-click: attack-move (suggestion 63) */
            w2.am = 1;
            hudDisplayState.msgS = "Attack-move: they fight whatever they meet on the way";
            hudDisplayState.msgT = 3;
          }
          order(w2);
          puff(w2.x, w2.y, w2.pa ? "#7be08a" : "#ffe14a", 8, 40);
        }
      } else if (sessionState.mode && !sessionState.over) {
        if (constructionState.dist && sessionState.mode === "house")
          districtAt(Math.floor(w.x / TS), Math.floor(w.y / TS));
        else build(sessionState.mode, Math.floor(w.x / TS), Math.floor(w.y / TS));
      } else {
        const b = pickUnit(p);
        if (b && inputState.ptr.shift) {
          /* Shift + click adds the unit to the selection or takes it out (#248) */
          snd("select");
          sessionState.mode = null;
          b.sel = !b.sel;
          selectionState.selB = null;
          selectionState.castleSel = false;
          const L = sel();
          hudDisplayState.msgS = L.length ? selSummary(L) : "";
          hudDisplayState.msgT = 2;
        } else if (b && inputState.ptr.ctrl) {
          /* Ctrl + click: every unit of that kind in the kingdom (#248) */
          snd("select");
          sessionState.mode = null;
          let n = 0;
          sessionState.units.forEach((u) => {
            u.sel = mine(u) && u.type === b.type && !u.gar && u.hp > 0;
            if (u.sel) n++;
          });
          selectionState.selB = null;
          selectionState.castleSel = false;
          hudDisplayState.msgS = n + " x " + (NAMES[b.type] || b.type);
          hudDisplayState.msgT = 2;
        } else if (b) {
          snd("select");
          sessionState.mode = null;
          const dbl = Date.now() - lastClk < (inputState.touch ? 520 : 380) && lastTy === b.type && !b.gar;
          lastClk = Date.now();
          lastTy = b.type;
          sessionState.units.forEach((u) => (u.sel = false));
          if (dbl) {
            sessionState.units.forEach((u) => {
              if (mine(u) && u.type === b.type && !u.gar) {
                const q = scr(u.x / TS, (u.dy || 0) + 0.32, u.y / TS);
                if (q.ok && q.x >= 0 && q.x <= cv.width && q.y >= 0 && q.y <= cv.height) u.sel = true;
              }
            });
            hudDisplayState.msgS = "All visible " + NAMES[b.type] + "s selected";
            hudDisplayState.msgT = 2;
          } else b.sel = true;
          if (b.rg && b.cap && !dbl) {
            b.cap.sel = true;
            if (b.cap.sq) b.cap.sq.forEach((f) => (f.sel = true));
          }
          if (b.sq) b.sq.forEach((f) => (f.sel = true));
          selectionState.selB = null;
          selectionState.castleSel = false;
        } else {
          const ps = pickStruct(p),
            o = ps || occ.get(Math.floor(w.y / TS) * TW + Math.floor(w.x / TS));
          /* Alt + click on a building of yours: place another of the same kind (suggestion 102) */
          if (inputState.ptr.alt && o && o.t === 0 && o.type !== "castle" && C[o.type] && !(o.type in T)) {
            sessionState.mode = null;
            buy(o.type);
            if (o.tier !== undefined && RS.done) setTier(!!o.tier);
            hudDisplayState.msgS = "Placing - " + (NAMES[o.type] || o.type);
            hudDisplayState.msgT = 2;
          } else if (
            o &&
            o.t === 0 &&
            (!MP.on || (o.pl | 0) === playersState.CURPL) &&
            o.prog < 1 &&
            o.hp > 0 &&
            !sel().length
          ) {
            selectionState.selB = o;
            selectionState.castleSel = false;
            selectionState.SELBS = [];
            snd("select");
            hudDisplayState.msgS =
              (NAMES[o.type] || o.type) + " - under construction - " + Math.floor(o.prog * 100) + " %";
            hudDisplayState.msgT = 4;
          } else if (o && o.t === 0 && (!MP.on || (o.pl | 0) === playersState.CURPL) && o.prog >= 1 && !sel().length) {
            /* a double click, or Ctrl + click (#248), takes every building of that kind */
            const dblB =
              ((Date.now() - selectionState.lastClkB < 380 && selectionState.lastTyB === o.type) ||
                inputState.ptr.ctrl) &&
              o.type !== "castle";
            selectionState.lastClkB = Date.now();
            selectionState.lastTyB = o.type;
            selectionState.SELBS = dblB
              ? sessionState.structs.filter(
                  (s) =>
                    s.t === 0 &&
                    s.type === o.type &&
                    s.prog >= 1 &&
                    s.hp > 0 &&
                    (!MP.on || (s.pl | 0) === playersState.CURPL),
                )
              : [];
            selectionState.selB = o === HOMEC() ? null : o;
            selectionState.castleSel = o === HOMEC();
            snd("select");
            hudDisplayState.msgS = !TRB.has(o.type)
              ? (NAMES[o.type] || o.type) +
                ": " +
                Math.ceil(o.hp) +
                " / " +
                o.max +
                " HP" +
                (o.hp < o.max ? " - press Repair" : "") +
                (WKT.has(o.type)
                  ? wkOf(o)
                    ? " - worked by a peasant"
                    : " - nobody works it: right-click it with a peasant"
                  : "") +
                (o.type === "forester"
                  ? ((n) => " - " + n + " sapling" + (n === 1 ? "" : "s") + " growing")(
                      [...SAPL.values()].filter((v) => v.s === o.sid).length,
                    )
                  : "")
              : o === HOMEC()
                ? "Castle: shoots arrows at zombies in range, trains peasants and builds" +
                  ((n) =>
                    n
                      ? " - " + n + " villager" + (n > 1 ? "s" : "") + " sheltering inside (Repair calls them out)"
                      : "")(sessionState.units.filter((u) => u.shel === o).length)
                : o.type === "guild"
                  ? "Builders guild: choose how many peasants build, repair and reshape the land"
                  : o.type === "academy"
                    ? "Academy: research upgrades here"
                    : o.type === "market"
                      ? "Market: sell wood, stone or food for gold, or buy them"
                      : "Barracks: train soldiers here";
            hudDisplayState.msgT = 3;
            {
              const rg = rangeOf(o);
              if (rg) hudDisplayState.msgS += " - range " + Math.round(rg.r) + " tiles";
            }
            if (selectionState.SELBS.length > 1) {
              hudDisplayState.msgS =
                "All your " +
                NAMES[o.type] +
                "s selected (" +
                selectionState.SELBS.length +
                ")" +
                (UPC[o.type] && selectionState.SELBS.some((s) => s.tier === 0)
                  ? " - Upgrade turns every wooden one to stone"
                  : "");
              hudDisplayState.msgT = 4;
            }
          } else if (sel().length) {
            const w2 = ps && ps.t === 0 ? { x: ps.x, y: ps.y } : w;
            order(w2);
            puff(w2.x, w2.y, "#ffe14a", 8, 40);
          } else {
            selectionState.selB = null;
            selectionState.castleSel = false;
            selectionState.SELBS = [];
          }
        }
      }
    } else if (!inputState.ptr.pan && !inputState.ptr.rot && inputState.box) {
      const x0 = Math.min(inputState.box.x1, inputState.box.x2),
        x1 = Math.max(inputState.box.x1, inputState.box.x2),
        y0 = Math.min(inputState.box.y1, inputState.box.y2),
        y1 = Math.max(inputState.box.y1, inputState.box.y2);
      sessionState.mode = null;
      selectionState.castleSel = false;
      /* Shift + box adds to the selection; a box of soldiers and peasants keeps the soldiers (a box of peasants only still takes them) (#248) */
      const add = inputState.ptr.shift,
        inB = [];
      sessionState.units.forEach((u) => {
        if (!mine(u) || u.shel) {
          u.sel = false;
          return;
        }
        const q = scr(u.x / TS, (u.dy || 0) + 0.32, u.y / TS);
        if (q.ok && q.x >= x0 && q.x <= x1 && q.y >= y0 && q.y <= y1) inB.push(u);
        else if (!add) u.sel = false;
      });
      const sol = inB.some((u) => u.type !== "peasant");
      for (const u of inB) if (!sol || u.type !== "peasant" || add) u.sel = true;
      if (!add) for (const u of inB) if (sol && u.type === "peasant") u.sel = false;
      if (inB.length) {
        selectionState.selB = null;
        selectionState.SELBS = [];
        hudDisplayState.msgS = selSummary(sel());
        hudDisplayState.msgT = 2;
      }
      sessionState.units.forEach((u) => {
        if (u.sel && u.rg && u.cap) u.cap.sel = true;
      });
      sessionState.units.forEach((u) => {
        if (u.sel && u.sq) u.sq.forEach((f) => (f.sel = true));
      });
    }
    inputState.ptr = null;
    inputState.box = null;
  };

  cv.onwheel = (e) => {
    e.preventDefault();
    inputState.mouse = pos(e);
    if (!sessionState.started && kitWheel(e.deltaY, inputState.mouse)) return;
    /* Ctrl + wheel turns the camera, Alt + wheel tilts it (#248) */
    /* Shift + wheel turns the building being placed (#248) */
    if (sessionState.started && sessionState.mode && e.shiftKey && ROTT.has(sessionState.mode)) {
      /* with Shift held the browser may report the wheel sideways */
      constructionState.buildRot = (constructionState.buildRot + ((e.deltaY || e.deltaX) > 0 ? 1 : 3)) & 3;
      hudDisplayState.msgS = "Rotated " + constructionState.buildRot * 90 + " deg";
      hudDisplayState.msgT = 1.5;
    } else if (sessionState.started && !sessionState.showMap && e.ctrlKey) CAM.yaw += e.deltaY > 0 ? 0.12 : -0.12;
    else if (sessionState.started && !sessionState.showMap && e.altKey)
      CAM.pitch = Math.max(CAM.pmin || 0.35, Math.min(1.38, CAM.pitch + (e.deltaY > 0 ? 0.06 : -0.06)));
    else if (sessionState.started && !sessionState.showMap) camZoom(e.deltaY > 0 ? 1 : -1, true);
    else if (sitePickerState.picking && PKL.on) camZoom(e.deltaY > 0 ? 1 : -1);
    else if (sitePickerState.picking && PK)
      PK.dist = Math.max(50, Math.min(900, PK.dist * (e.deltaY > 0 ? 1.15 : 1 / 1.15)));
  };

  /* The digit row is matched by the physical key (e.code Digit1..Digit0), not by the character: on AZERTY the row types & é " ' ( - è _ ç à
     and the digits need Shift, which belongs to the control groups. dg = the digit of an unshifted digit-row key. In game it stands for the
     key unless the typed character is itself a binding the player chose (a key saved from an AZERTY keyboard keeps working); when
     rebinding, a digit-row key that types a sign is stored as its digit, so the settings show the digit printed on the key.
     Letters (v94): camera, camera turn and select army are bound to physical keys ('KeyW'), every other action to the character typed;
     kbAct() finds the action (character first, then physical key). keys[] holds the characters held down and, for a physical binding,
     its code, which is what the camera reads (keys[KB.up]). A bound F key never reaches the browser (F3 find, F6 address bar, F7 caret).
     Hard-wired beside the settings, only when the key is bound to no action: p = pan mode, + and = zoom in, - zoom out, , idle workers. */
  addEventListener("keydown", (e) => {
    aInit();
    if (nameTyping()) return;
    let k = e.key.toLowerCase();
    const c = e.code || "";
    if (!e.ctrlKey && !e.altKey && !e.metaKey) layNote(c, e.key);
    if (/^f\d+$/.test(k) && kbAct(k, c)) e.preventDefault();
    const dg = !e.shiftKey && !e.ctrlKey && !e.altKey && !e.metaKey && /^Digit\d$/.test(e.code || "") ? e.code[5] : "";
    if (settingsState.rebind) {
      e.preventDefault();
      if (dg && !/^[a-z0-9]$/.test(k)) k = dg;
      if (k === "escape") {
        settingsState.rebind = null;
        return;
      }
      if (
        ["shift", "control", "alt", "altgraph", "meta", "dead", "capslock", "os", "unidentified", "process"].includes(k)
      )
        return;
      const R = settingsState.rebind,
        old = KB[R],
        nv = kbPhys(R) && isCode(c) ? c : k;
      for (const a in KB) if (a !== R && (KB[a] === k || KB[a] === c)) KB[a] = old;
      KB[R] = nv;
      settingsState.rebind = null;
      saveKB();
      return;
    }
    keys[k] = true;
    {
      const a0 = kbAct(k, c);
      if (a0 && isCode(KB[a0])) keys[KB[a0]] = true;
    }
    if (!sessionState.started) {
      if (k === "escape") {
        if (settingsState.settingsOpen) {
          settingsState.settingsOpen = false;
          if (settingsState.fromGame) {
            settingsState.fromGame = false;
            startGame();
          }
        } else if (sitePickerState.picking) {
          sitePickerState.picking = false;
          if (MP.conn) lobbyShow();
        } else if (settingsState.setupOpen) settingsState.setupOpen = false;
      } else if (k === "enter" && !settingsState.settingsOpen) {
        e.preventDefault();
        if (NAV.active && !sitePickerState.picking) return;
        if (sitePickerState.picking) confirmPick();
        else if (settingsState.setupOpen) openPicker();
        else if (sessionState.inGame) startGame();
        else settingsState.setupOpen = true;
      } else if (sitePickerState.picking && k === KB.rotate && !settingsState.settingsOpen) pkRotate();
      return;
    }
    if (sessionState.over) return;
    if (dg && k !== dg && !kbCustom(k)) k = dg;
    if ((k === "pagedown" || k === "pageup") && !e.ctrlKey && !e.altKey && !e.metaKey) {
      if (cycleTab(k === "pagedown" ? 1 : -1)) e.preventDefault();
      return;
    }
    if (k === "escape") {
      if (roleHooks.key(k)) return;
      /* a box being drawn is dropped first (#248) */
      if (inputState.box) {
        inputState.box = null;
        inputState.ptr = null;
        return;
      }
      if (questPanelState.log) questPanelState.log = false;
      else if (sessionState.showMap) sessionState.showMap = false;
      else if (sessionState.mode || sel().length) {
        sessionState.mode = null;
        sessionState.units.forEach((u) => (u.sel = false));
      } else if (selectionState.selB || selectionState.castleSel || selectionState.SELBS.length) {
        /* a selected building or the castle is dropped before Esc leaves for the main menu, as for a unit selection */
        selectionState.selB = null;
        selectionState.castleSel = false;
        selectionState.SELBS = [];
      } else if (buildMenuState.BCAT) buildMenuState.BCAT = null;
      else openMenu();
      return;
    }
    if (
      !e.ctrlKey &&
      !e.shiftKey &&
      !e.metaKey &&
      ["1", "2", "3", "4"].includes(k) &&
      sel().some((u) => u.type !== "peasant")
    ) {
      setStance(["agg", "def", "hold", "stop"][+k - 1]);
      return;
    }
    const a = kbAct(k, c);
    if (!a) {
      if (sessionState.showMap) return;
      if (k === "p") {
        inputState.panMode = !inputState.panMode;
        hudDisplayState.msgS = inputState.panMode ? "Pan mode: drag moves the camera" : "Select mode: drag draws a box";
        hudDisplayState.msgT = 2;
      } else if (k === "+" || k === "=") camZoom(-1);
      else if (k === "-") camZoom(1);
      else if (k === ",") selIdle();
      else if (k === "home") home();
      else if (k === "end") centreSel();
      return;
    }
    if ((k.length === 1 && !/[a-z0-9]/.test(k)) || /^f\d+$/.test(k)) e.preventDefault();
    if (a === "map") {
      sessionState.showMap = !sessionState.showMap;
      return;
    }
    /* the dragon rider commands nothing: Space is his take-off, the other keys do nothing */
    if (roleHooks.rider()) {
      if (roleHooks.key(k)) e.preventDefault();
      else if (a === "pause") e.preventDefault();
      return;
    }
    if (a === "cry" || a === "charge" || a === "heal" || a === "iron" || a === "arms" || a === "rmp") {
      kingSkill(a);
      return;
    }
    if (a === "follow" || a === "hold") {
      e.preventDefault();
      roleHooks.rally(a === "follow" ? 1 : 0);
      return;
    }
    if (a === "view") {
      roleHooks.viewToggle();
      return;
    }
    if (sessionState.showMap) return;
    if (
      BK.includes(a) ||
      a === "upgrade" ||
      a === "barracks" ||
      a === "farm" ||
      a === "storage" ||
      a === "house" ||
      a === "academy" ||
      a === "market" ||
      a === "forester" ||
      a === "guild" ||
      a === "torch" ||
      a === "rally" ||
      a === "rallyc" ||
      a === "movec" ||
      a === "ramp" ||
      a === "tier" ||
      a === "demolish" ||
      a === "raise" ||
      a === "dig" ||
      a === "ballista" ||
      a === "trebuchet"
    ) {
      buy(a);
      return;
    }
    if (a === "rotate") {
      if (sessionState.mode) {
        constructionState.buildRot = (constructionState.buildRot + 1) & 3;
        hudDisplayState.msgS = "Rotated " + constructionState.buildRot * 90 + " deg";
        hudDisplayState.msgT = 1.5;
      } else if (selectionState.selB && selectionState.selB.t === 0 && ROTT.has(selectionState.selB.type))
        build("rotate", selectionState.selB.tx, selectionState.selB.ty);
    } else if (a === "form") {
      constructionState.formType = (constructionState.formType + 1) % FORMS.length;
      hudDisplayState.msgS = "Formation: " + FORMS[constructionState.formType];
      hudDisplayState.msgT = 2;
    } else if (a === "sound") toggleSound();
    else if (a === "idle") selIdle();
    else if (a === "wave") callWave();
    else if (a === "home") home();
    else if (a === "army") army();
    else if (a === "peas") selPeas();
    else if (a === "pause") {
      setPause(!sessionState.paused);
      e.preventDefault();
    } else if (a === "speed") {
      if (!MP.on) {
        sessionState.spd = (sessionState.spd % 3) + 1;
        hudDisplayState.msgS = "Game speed x" + sessionState.spd;
        hudDisplayState.msgT = 1.5;
      }
    }
  });

  addEventListener("keyup", (e) => {
    const k = e.key.toLowerCase(),
      c = e.code || "";
    keys[k] = false;
    if (c) keys[c] = false;
    const a0 = kbAct(k, c);
    if (a0 && isCode(KB[a0])) keys[KB[a0]] = false;
  });

  addEventListener("resize", rs);
  /* the mouse left the window: no edge scrolling until it comes back (#248) */
  document.addEventListener("mouseleave", () => (inputState.out = true));
  document.addEventListener("mouseenter", () => (inputState.out = false));
  addEventListener("blur", () => (inputState.out = true));
  addEventListener("focus", () => (inputState.out = false));
}

/* a unit this machine may command */
const mine = (u) => u.t === 0 && (!MP.on || (u.pl | 0) === playersState.CURPL);

/* End: the camera goes to the selection, or to the selected building (#248) */
export function centreSel() {
  const L = sel();
  if (L.length || selectionState.selB) camMark();
  if (L.length) {
    const c = centreOf(L);
    CAM.x = c.x;
    CAM.z = c.y;
  } else if (selectionState.selB) {
    CAM.x = selectionState.selB.x / TS;
    CAM.z = selectionState.selB.y / TS;
  } else {
    hudDisplayState.msgS = "Nothing selected";
    hudDisplayState.msgT = 1.5;
  }
}
