import { bootFrame } from "./boot.js";
import { aInit } from "../audio/sound.js";
import { diagnosticsState } from "../debug/diagnostics.js";
import { rmotion } from "./prefs.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { bugCapture } from "../debug/tools.js";
import { reset } from "../gameplay/reset.js";
import { TS } from "../gameplay/rules.js";
import { constructionState } from "../gameplay/construction.js";
import { formSlots } from "../gameplay/formations.js";
import { sel } from "../gameplay/selection.js";
import { sessionState } from "../gameplay/session.js";
import { LPL } from "../gameplay/players.js";
import { update } from "../gameplay/statistics.js";
import { roleHooks } from "../gameplay/role-hooks.js";
import { inputState, keys } from "../input/state.js";
import { camSpeed, edgePan, qpref, zoomFrame } from "../input/qol.js";
import { mpFrame } from "../multiplayer/lockstep.js";
import { drawPings, PINGS } from "../multiplayer/pings.js";
import { MP } from "../multiplayer/session.js";
import { pickGround, scr } from "../rendering/camera.js";
import { FOWU } from "../rendering/fog.js";
import { render3D } from "../rendering/frame.js";
import { nightK } from "../rendering/lighting.js";
import { PKL, renderPickLive } from "../rendering/live-site-preview.js";
import { icons3DSteps } from "../rendering/model-icons.js";
import { BLOOM, POST } from "../rendering/post-processing.js";
import { drsTick, rs } from "../rendering/resolution.js";
import { CAM, DRS, renderer, SHADOWS } from "../rendering/scene.js";
import { renderPick } from "../rendering/site-picker.js";
import { gh } from "../world/terrain-queries.js";
import { renderTitle } from "../rendering/title-scene.js";
import { canvasesState, cv, cw, cwx } from "../ui/canvases.js";
import { drawBars, drawUI, hudState, inR } from "../ui/hud.js";
import { minimapState, refreshMM } from "../ui/minimap.js";
import { KB, placeInput } from "../ui/settings.js";
import { sitePickerState } from "../ui/site-picker.js";
import { btnReset } from "../ui/typography.js";
import { bgGen, genChunk, rollWorld } from "../world/terrain.js";
import { genF, NCX, NCY, terrainState } from "../world/terrain-state.js";

export const frameLoopState = {
  CWD: 1,
  UIT: -1,
};

/* A frame that throws must not stop the loop (the game would freeze with no word to the player): the error is logged (the first ones, then now and then), a message tells the player once
   in a while that the game goes on, and the next frame is always scheduled. */
let frameErrors = 0,
  frameErrT = -1e9;
function frameFailed(e) {
  frameErrors++;
  if (frameErrors <= 3 || frameErrors % 600 === 0) console.error("frame error #" + frameErrors, e);
  const now = performance.now();
  if (now - frameErrT > 20000) {
    frameErrT = now;
    hudDisplayState.msgS = "Something went wrong, but the game goes on. Save your game to be safe.";
    hudDisplayState.msgT = 6;
  }
}
function loop(ts) {
  try {
    frame(ts);
  } catch (e) {
    frameFailed(e);
  }
  requestAnimationFrame(loop);
}
/* one frame; warm = the hidden start-up frame that compiles the title shaders behind the launch splash */
function frame(ts, warm) {
  const lt0 = performance.now(),
    dt = Math.min(0.05, (ts - (sessionState.last || ts)) / 1000);
  sessionState.last = ts;
  sessionState.clockT += dt;
  if (sessionState.started) {
    /* camera speed option and Shift for twice as fast (#248) */
    const sp = CAM.dist * 0.9 * dt * camSpeed(),
      s = Math.sin(CAM.yaw),
      c = Math.cos(CAM.yaw);
    let fx_ = 0,
      fz = 0;
    if (roleHooks.frame(dt, keys)) {
      /* the keys walked the King */
    } else if (!sessionState.showMap) {
      if (keys[KB.up] || keys.arrowup) fz -= 1;
      if (keys[KB.down] || keys.arrowdown) fz += 1;
      if (keys[KB.left] || keys.arrowleft) fx_ -= 1;
      if (keys[KB.right] || keys.arrowright) fx_ += 1;
      if (!fx_ && !fz) {
        const ep = edgePan(cv.width, cv.height);
        fx_ = ep[0];
        fz = ep[1];
      }
      CAM.x += (fx_ * c + fz * s) * sp;
      CAM.z += (-fx_ * s + fz * c) * sp;
      const rk = keys.shift ? 3 : 1.5;
      if (keys[KB.rotL]) CAM.yaw -= dt * rk;
      if (keys[KB.rotR]) CAM.yaw += dt * rk;
    }
    zoomFrame(dt);
    if (!MP.on && !sessionState.over && !sessionState.paused && !sessionState.showMap) {
      /* the last blow of a wave is played slowly (#120): solo only (in co-op the lockstep keeps the time), not with reduced motion */
      let k = 1;
      if (hudDisplayState.slowT > 0) {
        hudDisplayState.slowT -= dt;
        if (!rmotion()) k = 0.3;
      }
      for (let i = 0; i < (k < 1 ? 1 : sessionState.spd); i++) update(dt * k);
    }
  }
  if (MP.on) mpFrame(dt);

  if (sessionState.started || sessionState.inGame) {
    if (!MP.on) {
      if (sessionState.started && window.requestIdleCallback) {
        if (!BGI && terrainState.GI < terrainState.GORD.length) {
          BGI = 1;
          requestIdleCallback(bgIdle, { timeout: 700 });
        }
      } else bgGen(sessionState.started ? 2.5 : 14);
    }
    if (sessionState.clockT - minimapState.mmT > (terrainState.genN < NCX * NCY ? 1.2 : 4)) {
      minimapState.mmT = sessionState.clockT;
      refreshMM();
    }
  }
  FOWU.fowP.value.w = sessionState.started && sessionState.inGame ? 1 : 0;
  FOWU.fowP.value.z = sessionState.started && sessionState.inGame ? nightK : 0;
  POST.U2.uVig.value = sessionState.started && sessionState.inGame ? 1 : 0;
  BLOOM.on = qpref("glow", window.innerWidth > 700);
  if (SHADOWS && ++SHF >= (DRS.lv >= 3 ? 3 : 2)) {
    SHF = 0;
    renderer.shadowMap.needsUpdate = true;
  }
  formPreview();
  if (sessionState.started) render3D(dt);
  else if (sitePickerState.picking) PKL.on ? renderPickLive(dt) : renderPick(dt);
  else if (sessionState.inGame && !sessionState.over) render3D(0);
  else renderTitle(dt);
  btnReset();
  {
    const hc = canvasesState.ctx;
    canvasesState.ctx = cwx;
    try {
      if (frameLoopState.CWD) {
        canvasesState.ctx.setTransform(1, 0, 0, 1, 0, 0);
        canvasesState.ctx.clearRect(0, 0, cw.width, cw.height);
        frameLoopState.CWD = 0;
      }
      if (sessionState.started) {
        frameLoopState.CWD = drawBars() | 0;
        if (inputState.ptr && inputState.ptr.fo && inputState.ptr.fo.w1 && inputState.ptr.m > 8) {
          frameLoopState.CWD = 1;
          const a = inputState.ptr.fo.w0,
            b = inputState.ptr.fo.w1,
            fm = Math.atan2(b.x - a.x, b.y - a.y);
          const P0 = scr(a.x / TS, gh(a.x / TS, a.y / TS) + 0.05, a.y / TS),
            P1 = scr(
              (a.x + Math.sin(fm) * TS * 2) / TS,
              gh(a.x / TS, a.y / TS) + 0.05,
              (a.y + Math.cos(fm) * TS * 2) / TS,
            );
          if (P0.ok && P1.ok) {
            canvasesState.ctx.strokeStyle = "#ffe14a";
            canvasesState.ctx.lineWidth = 2 * inputState.DPR;
            canvasesState.ctx.beginPath();
            canvasesState.ctx.moveTo(P0.x, P0.y);
            canvasesState.ctx.lineTo(P1.x, P1.y);
            canvasesState.ctx.stroke();
            const an = Math.atan2(P1.y - P0.y, P1.x - P0.x);
            canvasesState.ctx.beginPath();
            canvasesState.ctx.moveTo(P1.x, P1.y);
            canvasesState.ctx.lineTo(
              P1.x - Math.cos(an - 0.5) * 9 * inputState.DPR,
              P1.y - Math.sin(an - 0.5) * 9 * inputState.DPR,
            );
            canvasesState.ctx.lineTo(
              P1.x - Math.cos(an + 0.5) * 9 * inputState.DPR,
              P1.y - Math.sin(an + 0.5) * 9 * inputState.DPR,
            );
            canvasesState.ctx.closePath();
            canvasesState.ctx.fillStyle = "#ffe14a";
            canvasesState.ctx.fill();
          }
        }
        if (inputState.box) {
          frameLoopState.CWD = 1;
          canvasesState.ctx.strokeStyle = "#ffe14a";
          canvasesState.ctx.lineWidth = Math.max(1, inputState.DPR);
          canvasesState.ctx.fillStyle = "rgba(255,225,74,.15)";
          const x = Math.min(inputState.box.x1, inputState.box.x2),
            y = Math.min(inputState.box.y1, inputState.box.y2),
            w = Math.abs(inputState.box.x2 - inputState.box.x1),
            h = Math.abs(inputState.box.y2 - inputState.box.y1);
          canvasesState.ctx.fillRect(x, y, w, h);
          canvasesState.ctx.strokeRect(x + 0.5, y + 0.5, w, h);
          /* how many of your units the box holds, at its corner (#248) */
          let n = 0;
          for (const u of sessionState.units)
            if (u.t === 0 && !u.shel && (!MP.on || (u.pl | 0) === LPL())) {
              const q = scr(u.x / TS, (u.dy || 0) + 0.32, u.y / TS);
              if (q.ok && q.x >= x && q.x <= x + w && q.y >= y && q.y <= y + h) n++;
            }
          if (n) {
            const c = canvasesState.ctx,
              f = Math.round(11 * Math.max(1, inputState.DPR));
            c.font = "700 " + f + "px sans-serif";
            c.textAlign = "left";
            c.fillStyle = "#000";
            c.fillText(String(n), x + w + 5, y + h + f + 1);
            c.fillStyle = "#ffe14a";
            c.fillText(String(n), x + w + 4, y + h + f);
          }
        }
        if (PINGS.length) {
          frameLoopState.CWD = 1;
          drawPings();
        }
      }
    } finally {
      canvasesState.ctx = hc;
    }
  }
  if (!sessionState.started || frameLoopState.UIT < 0 || ts - frameLoopState.UIT >= 22 || ts < frameLoopState.UIT) {
    UIDT = frameLoopState.UIT >= 0 && ts > frameLoopState.UIT ? Math.min(0.1, (ts - frameLoopState.UIT) / 1000) : dt;
    frameLoopState.UIT = ts;
    canvasesState.ctx.setTransform(1, 0, 0, 1, 0, 0);
    canvasesState.ctx.clearRect(0, 0, cv.width, cv.height);
    drawUI();
  }
  placeInput();
  {
    const cu =
      sessionState.started && sessionState.mode
        ? "crosshair"
        : sessionState.started && inputState.panMode
          ? "grab"
          : "default";
    if (cu !== CUR0) {
      CUR0 = cu;
      cv.style.cursor = cu;
    }
  }
  if (!warm) drsTick(ts, lt0);
  if (diagnosticsState.BUGQ) bugCapture();
  if (!warm) bootFrame(performance.now() - lt0);
}

export let UIDT = 1 / 60;
let CUR0 = "";
let SHF = 0;
let BGI = 0;

function bgIdle(d) {
  BGI = 0;
  if (MP.on || !sessionState.started) return;
  const t0 = performance.now();
  while (
    terrainState.GI < terrainState.GORD.length &&
    (d.didTimeout ? performance.now() - t0 < 2.5 : d.timeRemaining() > 4)
  ) {
    const k = terrainState.GORD[terrainState.GI++];
    if (!genF[k]) genChunk(k % NCX, (k / NCX) | 0);
  }
}

/* start-up steps (core/boot.js): world and first icons, then the hidden warm-up frame, then the loop itself */
export function* initializeFrameLoop() {
  rs();
  rollWorld();
  yield;
  reset();
  yield;
  yield* icons3DSteps();
  aInit();
}
/* Formation slot preview (visual only): slots under the cursor while a formation is on, or along the right-button drag.
   render3D draws them (green on free ground, red when blocked); nothing here touches the simulation. */
function formPreview() {
  inputState.fslots = null;
  if (!sessionState.started || sessionState.over || sessionState.mode) return;
  const P = inputState.ptr,
    drag = P && P.fo && P.fo.w1 && P.m > 8;
  if (
    !drag &&
    (P ||
      !constructionState.formType ||
      inputState.mouse.x < 0 ||
      hudState.uiRects.some((r) => inR(inputState.mouse, r)))
  )
    return;
  const K = sel().find((u) => u.type === "king"),
    FM = sel().filter((u) => u.type !== "peasant" && !u.gar && u !== K);
  if (FM.length < (drag ? 2 : 3) && !(K && FM.length)) return;
  let w, fm;
  if (drag) {
    w = P.fo.w0;
    fm = Math.atan2(P.fo.w1.x - w.x, P.fo.w1.y - w.y);
  } else {
    const g = pickGround(inputState.mouse.x, inputState.mouse.y);
    if (!g) return;
    w = { x: g.x * TS, y: g.z * TS };
    let cx = 0,
      cy = 0;
    for (const u of FM) {
      cx += u.x;
      cy += u.y;
    }
    cx /= FM.length;
    cy /= FM.length;
    fm = Math.hypot(w.x - cx, w.y - cy) > 40 ? Math.atan2(w.x - cx, w.y - cy) : constructionState.lastFm;
  }
  if (K) w = { x: w.x - Math.sin(fm) * TS * 2.2, y: w.y - Math.cos(fm) * TS * 2.2 };
  const f0 = constructionState.formType;
  if (!f0) constructionState.formType = 1;
  try {
    inputState.fslots = [...formSlots(FM, w, fm).values()];
  } finally {
    constructionState.formType = f0;
  }
}

export function warmFrame() {
  frame(performance.now(), true);
  /* WebGL queues its work: read one pixel back so the shader compilation is really over before the cards move on */
  try {
    const gl = renderer.getContext();
    gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array(4));
  } catch {
    /* context lost */
  }
}
export function startFrameLoop() {
  requestAnimationFrame(loop);
}
