import { snd } from "../audio/sound.js";
import { TS } from "../gameplay/rules.js";
import { sel } from "../gameplay/selection.js";
import { sessionState } from "../gameplay/session.js";
import { mpChatI } from "../multiplayer/chat.js";
import { CAM } from "../rendering/scene.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { nameTyping } from "../ui/settings.js";
import { camMark, selSummary } from "./qol.js";

/* ---- control groups: Shift+1..9 recall, Ctrl+1..9 (or Shift+Alt+1..9) save ---- */
const CG = {};
/* the groups that hold someone alive, for the strip at the top of the screen (suggestion 77) */
export function cgList() {
  if (CG.cs !== sessionState.CS) return [];
  const out = [];
  for (let d = 1; d <= 9; d++) {
    const S = CG[d];
    if (!S || !S.length) continue;
    const n = sessionState.units.filter((u) => S.includes(u.uid) && u.hp > 0).length;
    if (n) out.push([d, n]);
  }
  return out;
}

export function initializeControlGroups() {
  addEventListener(
    "keydown",
    (e) => {
      if (!sessionState.started || sessionState.over || nameTyping() || document.activeElement === mpChatI) return;
      const m = /^Digit([1-9])$/.exec(e.code);
      if (!m || !(e.ctrlKey || e.shiftKey || e.metaKey)) return;
      const d = m[1];
      e.preventDefault();
      e.stopImmediatePropagation();
      /* the groups belong to one game: a new game (another castle) starts with none (#248) */
      if (CG.cs !== sessionState.CS) {
        for (const k in CG) delete CG[k];
        CG.cs = sessionState.CS;
      }
      if ((e.ctrlKey || e.metaKey) && e.shiftKey) {
        /* Ctrl + Shift + digit adds the selection to the group (#248) */
        const S = new Set(CG[d] || []);
        for (const u of sel()) S.add(u.uid);
        CG[d] = [...S];
        hudDisplayState.msgS = "Group " + d + " saved (" + S.size + ")";
        hudDisplayState.msgT = 2;
        snd("click");
      } else if (e.ctrlKey || e.metaKey || (e.shiftKey && e.altKey)) {
        const S = sel().map((u) => u.uid);
        CG[d] = S;
        hudDisplayState.msgS = "Group " + d + " saved (" + S.length + ")";
        hudDisplayState.msgT = 2;
        snd("click");
      } else {
        const S = new Set(CG[d] || []);
        const L = sessionState.units.filter((u) => S.has(u.uid) && u.hp > 0 && !u.gar);
        if (!L.length) {
          hudDisplayState.msgS = "Group " + d + " is empty";
          hudDisplayState.msgT = 2;
          return;
        }
        const again = CG.last === d && Date.now() - (CG.lt || 0) < 450;
        sessionState.units.forEach((u) => (u.sel = false));
        L.forEach((u) => (u.sel = true));
        sessionState.mode = null;
        CG.last = d;
        CG.lt = Date.now();
        if (again) {
          camMark();
          CAM.x = L[0].x / TS;
          CAM.z = L[0].y / TS;
        }
        hudDisplayState.msgS = "Group " + d + " - " + selSummary(L);
        hudDisplayState.msgT = 2;
        snd("select");
      }
    },
    true,
  );
}
