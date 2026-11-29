import { bugReport, devToggle } from "../debug/tools.js";
import { build } from "../gameplay/construction.js";
import { ALERTS, LASTALERT } from "../gameplay/economy.js";
import { TS } from "../gameplay/rules.js";
import { selectionState } from "../gameplay/selection.js";
import { sessionState } from "../gameplay/session.js";
import { mpChatI } from "../multiplayer/chat.js";
import { CAM } from "../rendering/scene.js";
import { QCYC } from "./state.js";
import { camMark } from "./qol.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { openMenu } from "../gameplay/lifecycle.js";
import { nameTyping, settingsDebug, settingsState } from "../ui/settings.js";
import { troopPanelState } from "../ui/troop-panel.js";

export function initializeShortcuts() {
  /* Esc closes the troop panel first (#248) */
  addEventListener(
    "keydown",
    (e) => {
      if (e.key === "Escape" && sessionState.started && troopPanelState.troopsOpen && !nameTyping()) {
        troopPanelState.troopsOpen = false;
        e.stopImmediatePropagation();
      }
    },
    true,
  );
  /* ---- Tab: jump to the last attack ---- */
  addEventListener("keydown", (e) => {
    if (e.key === "F8" && document.activeElement !== mpChatI && !nameTyping()) {
      e.preventDefault();
      bugReport();
      return;
    }
    if (e.key === "F1" && document.activeElement !== mpChatI && !nameTyping()) {
      e.preventDefault();
      if (sessionState.started && !settingsState.settingsOpen) {
        openMenu();
        settingsState.fromGame = true;
      }
      settingsState.settingsOpen = true;
      settingsDebug.tab(3);
      return;
    }
    if (e.key === "F10") {
      e.preventDefault();
      devToggle();
      return;
    }
    if (
      (e.key === "F2" || e.key === "²" || e.key === "`") &&
      sessionState.started &&
      document.activeElement !== mpChatI &&
      !nameTyping()
    ) {
      e.preventDefault();
      troopPanelState.troopsOpen = !troopPanelState.troopsOpen;
    }
  });

  addEventListener("keydown", (e) => {
    if (e.key === "Tab" && sessionState.started) {
      e.preventDefault();
      /* each press within 4 s goes one attack further back (#248) */
      const now = performance.now();
      QCYC.alert = now - QCYC.alertT < 4000 ? QCYC.alert + 1 : 0;
      QCYC.alertT = now;
      const a =
        ALERTS[ALERTS.length - 1 - (ALERTS.length ? QCYC.alert % ALERTS.length : 0)] ||
        (LASTALERT.t > 0 ? LASTALERT : null);
      if (a) {
        camMark();
        CAM.x = a.x / TS;
        CAM.z = a.y / TS;
      } else {
        hudDisplayState.msgS = "No recent attack";
        hudDisplayState.msgT = 2;
      }
    }
  });
}

export function initializeBuildShortcuts() {
  addEventListener("keydown", (e) => {
    if (
      (e.key === "Delete" || e.key === "Backspace") &&
      sessionState.inGame &&
      !sessionState.over &&
      selectionState.selB &&
      sessionState.structs.includes(selectionState.selB) &&
      selectionState.selB.t === 0 &&
      selectionState.selB.type !== "castle" &&
      document.activeElement === document.body
    ) {
      e.preventDefault();
      build("demolish", selectionState.selB.tx, selectionState.selB.ty);
    }
  });

  addEventListener("keydown", (_e) => {
    if (!sessionState.started || sessionState.over || nameTyping()) return;
  });
}
