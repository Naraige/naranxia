import { eventId } from "../core/seasonal-events.js";
import { GVER } from "../core/version.js";
import { CSZ } from "../gameplay/rules.js";
import { sessionState, worldSizePref } from "../gameplay/session.js";
import { swarmState } from "../gameplay/swarm.js";
import { L } from "../i18n/language.js";
import { _N } from "./commands.js";
import { lobbyHost, lobbyJoin, lobbyWatch } from "./connection.js";
import { mpBegin, mpSend } from "./lockstep.js";
import { registryHide, registryList, registryOn } from "./registry.js";
import { MP } from "./session.js";
import { PAL, setThemeSaved, THEME } from "../ui/kingdom-theme.js";
import { partnerTheme } from "../rendering/owner-theme.js";
import { settingsState } from "../ui/panel-state.js";
import { openPicker, setConfirmPickHandler, sitePickerState } from "../ui/site-picker.js";
import { rollWorld, setRollWorldHandler } from "../world/terrain.js";
import { terrainState } from "../world/terrain-state.js";

/* the two castles may stand side by side: only their 5x5 walls and the 3 tiles in front of each door must not overlap */
export const sitesFar = (a, b) => !a || !b || Math.max(Math.abs(a.tx - b.tx), Math.abs(a.ty - b.ty)) >= 2 * CSZ + 4;

/* a solo (or left-over co-op) game is running while a co-op lobby is open: Play would replace it with a new world.
   The host must press Play twice (_runOk); the guest only gets a warning, since the host's "s" command starts the game on both machines. */
const runningGame = () => !!(sessionState.inGame && !sessionState.over && !MP.on);
let _runOk = false;

/* ---- lobby state ---- */
export function mpConnected() {
  _runOk = false;
  registryHide();
  MP.conn = true;
  MP.mine = null;
  MP.theirs = null;
  /* the name and the colours of this kingdom: the partner draws our men, roofs and banners in them (rendering/owner-theme.js).
     The profile is kept on each machine (dk_theme) and sent again whenever it is changed while the two are linked ("prof") */
  mpSend({ k: "hello", n: THEME.n, v: GVER, c: THEME.c, c2: THEME.c2, p: THEME.p });
  setThemeSaved(() => {
    if (MP.conn) mpSend({ k: "prof", n: THEME.n, c: THEME.c, c2: THEME.c2, p: THEME.p });
  });
  if (MP.host) mpWorldSync();
  lobbyRender();
  lobbyShow();
}

/* the one line on top during a co-op game: what is happening and what the player has to do. Nothing while the game runs: a short wait
   (under 1.5 s) for the partner's commands is not shown, and the line goes as soon as the game moves again */
export function mpBanner(now) {
  const nm = MP.pname || "Player",
    ws = MP.stall && !sessionState.paused ? (now - (MP.stallAt || now)) / 1000 : 0,
    quiet = (now - (MP.rxAt || now)) / 1000;
  /* a spectator (#36) */
  if (MP.spec)
    return !MP.specOk
      ? "Watching: joining the game, a few seconds"
      : ws >= 3
        ? "Watching: waiting for the players"
        : "Watching a co-op game: you cannot give orders";
  if (MP.rsy || MP.desync) return "Co-op: putting both games back in step, a few seconds (nothing to do)";
  if (ws >= 1.5 && quiet >= 30)
    return (
      "Co-op: connection lost with " +
      nm +
      " (" +
      Math.round(quiet) +
      " s). Open the menu to leave, or wait for it to come back"
    );
  if (ws >= 1.5 && quiet >= 6)
    return (
      "Co-op: no answer from " + nm + " for " + Math.round(quiet) + " s, the game goes on when the connection is back"
    );
  if (ws >= 1.5) return "Co-op: waiting for " + nm + ", " + Math.round(ws) + " s (slow connection or computer)";
  if (MP.rtt >= 250) return "Co-op: slow connection (" + MP.rtt + " ms)";
  return "";
}

/* back to the first panel (host / join / public games), for a guest whose partner is gone: the lobby panel had no way out, so the page had to be reloaded */
export function lobbyHome() {
  if (!mpEl) return;
  for (const id of ["mpHostP", "mpJoinP", "mpPubP", "mpLobby", "mpBack"]) $m(id).style.display = "none";
  $m("mpHome").style.display = "block";
}

export function mpWorldSync() {
  if (MP.conn && MP.host) {
    MP.theirs = null;
    mpSend({ k: "w", seed: terrainState.SEED, gpr: terrainState.GPR, d: sessionState.diffI, ms: worldSizePref() });
    MP.mine = null;
    lobbyRender();
  }
}

let _rw;

/* roles (v101): 0 holds a castle, 1 rides the dragon (no castle to place). At least one castle. */
const rdyMe = () => MP.role === 1 || !!MP.mine,
  rdyThem = () => MP.prole === 1 || !!MP.theirs,
  twoDragons = () => MP.role === 1 && MP.prole === 1;

export function mpStart() {
  if (!MP.host || !rdyMe() || !rdyThem() || twoDragons()) return;
  const dr = MP.prole === 1 ? 1 : MP.role === 1 ? 2 : 0,
    site = dr === 2 ? MP.theirs : MP.mine,
    site2 = dr ? site : MP.theirs;
  if (MP.pver && MP.pver !== GVER) {
    lobbyNote(
      "Different versions (" +
        GVER +
        " and " +
        MP.pver +
        "): both players must run the same one - restart the launcher or reload the page",
    );
    return;
  }
  if (!dr && !sitesFar(MP.mine, MP.theirs)) {
    lobbyNote("The two castles are too close: one of you must move.");
    return;
  }
  if (runningGame() && !_runOk) {
    _runOk = true;
    lobbyNote("Press Play again to replace your running game with a new co-op game.");
    lobbyRender();
    return;
  }
  _runOk = false;
  const st = {
    k: "s",
    seed: terrainState.SEED,
    gpr: terrainState.GPR,
    cx: site.tx,
    cy: site.ty,
    cr: site.rot | 0,
    cx2: site2.tx,
    cy2: site2.ty,
    cr2: site2.rot | 0,
    dr,
    d: sessionState.diffI,
    ms: worldSizePref(),
    sw: swarmState.SWF,
    ev: eventId() /* the seasonal event of the host: both machines play it */,
  };
  mpSend(st);
  mpBegin(st);
}

/* ---- DOM window (same visual identity as the game) ---- */
let mpEl;

let mpHud;

export const $m = (id) => document.getElementById(id);

export function mpStatus(t) {
  $m("mpSt").textContent = t;
}

export function mpModal(v) {
  mpEl.style.display = v ? "flex" : "none";
}

export function lobbyNote(t) {
  mpStatus(t);
}

export function mpFallback(_v) {}

function pubLabel() {
  const on = $m("mpPub").checked;
  $m("mpPubT").textContent =
    (on ? "\uD83C\uDF10 " : "\uD83D\uDD12 ") +
    L(on ? "Public game: listed in the lobby" : "Private game: only with the code");
}

function lobbyTexts() {
  $m("mpBL").textContent = L("Public games");
  $m("mpPubH").textContent = L("Public games");
  pubLabel();
  $m("mpPubR").textContent = L("Refresh");
}

export function mpOpenJoin() {
  mpOpen();
  $m("mpBJ").click();
}

/* after a co-op game: back to the lobby with the same partner still connected. Lockstep stops, the host rolls a new map (rollWorld syncs it to the guest),
   both choose their castle again and the host presses Play. Each player's own button does it on their side, both see the end of the game at the same tick. */
export function mpRematch() {
  if (!MP.conn) return false;
  MP.on = false;
  MP.stall = false;
  MP.rsy = null;
  MP.desync = false;
  _runOk = false;
  MP.mine = null;
  MP.theirs = null;
  sessionState.over = false;
  sessionState.inGame = false;
  sessionState.started = false;
  settingsState.setupOpen = false;
  settingsState.settingsOpen = false;
  rollWorld();
  lobbyRender();
  mpOpen();
  lobbyNote(
    MP.host
      ? "New map rolled: both of you choose a castle, then press Play"
      : "Waiting for the host to start the rematch",
  );
  return true;
}

export function mpOpen() {
  lobbyTexts();
  mpModal(true);
  if (MP.conn) lobbyShow();
}

export function lobbyShow() {
  mpModal(true);
  $m("mpHostP").style.display = "none";
  $m("mpHome").style.display = "none";
  $m("mpJoinP").style.display = "none";
  $m("mpLobby").style.display = MP.conn || MP.code ? "block" : "none";
  $m("mpBack").style.display = "none";
  $m("mpPubP").style.display = "none";
  lobbyRender();
}

export function lobbyRender() {
  const L = $m("mpLobby");
  if (!L) return;
  $m("mpRoom").textContent = MP.code || "-----";
  const me = THEME.n || "You",
    row = (id, name, on, rdy, txt) => {
      const e = $m(id);
      e.className = "pl" + (on ? " on" : " off") + (rdy ? " rdy" : "");
      e.children[1].textContent = name;
      e.children[2].textContent = txt;
    },
    /* each player is listed under the colour of his own kingdom (his profile) */
    tint = (id, c) => {
      $m(id).style.borderLeft = c ? "5px solid " + c : "";
    },
    mineC = PAL[THEME.c][1],
    theirC = MP.conn ? PAL[partnerTheme().c][1] : "";
  /* what a row says: mine = the row of the local player */
  const rowText = (mine) =>
    (mine ? MP.role : MP.prole) === 1
      ? "Dragon rider - ready"
      : (mine ? MP.mine : MP.theirs)
        ? "Castle placed - ready"
        : "Choosing a castle site...";
  const hostN = MP.host ? me : MP.pname || "Host",
    guestN = MP.host ? MP.pname || "" : me;
  row("mpP1", hostN + " (host)", MP.host || MP.conn, MP.host ? rdyMe() : rdyThem(), rowText(MP.host));
  const g = MP.host ? MP.conn : true;
  row("mpP2", g ? guestN : "Waiting for player 2...", g, MP.host ? rdyThem() : rdyMe(), g ? rowText(!MP.host) : "");
  tint("mpP1", MP.host ? mineC : theirC);
  tint("mpP2", MP.host ? theirC : mineC);
  /* the badge of each kingdom (suggestion 251): its two colours on the dot before the name */
  const badge = (id, th) => {
    const d = $m(id).children[0];
    if (!d) return;
    d.style.background = th ? "linear-gradient(135deg," + PAL[th.c | 0][1] + " 50%," + PAL[th.c2 | 0][1] + " 50%)" : "";
    d.style.width = d.style.height = th ? "12px" : "";
    d.style.borderRadius = th ? "3px" : "";
  };
  badge(MP.host ? "mpP1" : "mpP2", THEME);
  badge(MP.host ? "mpP2" : "mpP1", MP.conn ? partnerTheme() : null);
  $m("mpSite").textContent = MP.mine ? "Change my castle site" : "Choose my castle site";
  $m("mpSite").disabled = !MP.conn;
  $m("mpSite").style.display = MP.role === 1 ? "none" : "inline-block";
  $m("mpRole").textContent = MP.role === 1 ? "Role: Dragon rider (change)" : "Role: Castle (change)";
  $m("mpRole").disabled = !MP.conn;
  const pb = $m("mpPlay");
  pb.style.display = MP.host ? "inline-block" : "none";
  const rd = MP.conn && rdyMe() && rdyThem() && !twoDragons();
  pb.disabled = !rd;
  if (!rd) _runOk = false;
  pb.textContent = rd
    ? _runOk
      ? "Play again to confirm"
      : "Play"
    : twoDragons()
      ? "Play (one of you must hold a castle)"
      : "Play (both players must place a castle)";
  if (!MP.host && rd) mpStatus("Waiting for the host to press Play...");
  if (MP.conn && runningGame() && !_runOk)
    mpStatus(
      MP.host
        ? "A game is running: Play will replace it with a new co-op game. Close this window to keep playing."
        : "A game is running: when the host presses Play, it will be replaced by a new co-op game.",
    );
}

export function initializeLobbyState() {
  _rw = rollWorld;
  setRollWorldHandler(function () {
    _rw();
    if (MP.conn && MP.host && !MP.on) mpWorldSync();
  });

  setConfirmPickHandler(function () {
    if (!MP.conn) {
      sessionState.SITE2 = null;
      sessionState.DRGP = sessionState.DRGDEV ? 1 : 0;
      return _N.confirmPick();
    }
    if (!sitePickerState.pickPos || !sitePickerState.pickPos.ok) return;
    const me = { tx: sitePickerState.pickPos.tx, ty: sitePickerState.pickPos.ty };
    if (!sitesFar(me, MP.theirs)) {
      sitePickerState.pickMsg = "Your castles would overlap: move a little away from your partner";
      return;
    }
    me.rot = sessionState.PKROT & 3;
    MP.mine = me;
    mpSend({ k: "ready", cx: me.tx, cy: me.ty, r: me.rot });
    sitePickerState.picking = false;
    settingsState.setupOpen = false;
    lobbyRender();
    lobbyShow();
  });
}

/* ---- public games list ---- */
function pubBack() {
  $m("mpPubP").style.display = "none";
  $m("mpJoinP").style.display = "none";
  $m("mpHostP").style.display = "none";
  $m("mpHome").style.display = "block";
  $m("mpBack").style.display = "none";
}

export async function pubRefresh() {
  const box = $m("mpPubL"),
    note = (t) => {
      box.textContent = "";
      const d = document.createElement("div");
      d.className = "none";
      d.textContent = L(t);
      box.appendChild(d);
    };
  if (!registryOn()) {
    note("The public lobby is not set up yet: join with a code.");
    return;
  }
  note("Loading...");
  let list;
  try {
    list = await registryList();
  } catch {
    note("Could not reach the lobby. Check your connection and try again.");
    return;
  }
  if (!list.length) {
    note("No public game right now: host one!");
    return;
  }
  box.textContent = "";
  for (const g of list) {
    const r = document.createElement("div");
    r.className = "pg";
    const n = document.createElement("span");
    n.className = "nm";
    n.textContent = g.name || L("Nameless");
    const c = document.createElement("span");
    c.className = "cd2";
    c.textContent = g.code + (g.ver && g.ver !== GVER ? "  (" + g.ver + ")" : "");
    const b = document.createElement("button");
    b.className = "pri";
    b.textContent = L("Join");
    b.onclick = () => {
      $m("mpPubP").style.display = "none";
      lobbyJoin(g.code);
    };
    r.append(n, c, b);
    box.appendChild(r);
  }
}

export function initializeLobby() {
  mpEl = document.createElement("div");
  mpEl.id = "mp";
  mpEl.style.display = "none";

  mpEl.appendChild(document.getElementById("coop-lobby-template").content.cloneNode(true));

  document.body.appendChild(mpEl);
  mpHud = document.createElement("div");
  mpHud.id = "mpHud";
  document.body.appendChild(mpHud);

  $m("mpBH").onclick = () => {
    $m("mpHome").style.display = "none";
    $m("mpHostP").style.display = "block";
    $m("mpBack").style.display = "inline-block";
    $m("mpHCode").focus();
  };

  $m("mpMk").onclick = () => {
    $m("mpHostP").style.display = "none";
    $m("mpBack").style.display = "none";
    lobbyHost($m("mpHCode").value);
  };

  $m("mpHCode").addEventListener("keydown", (e) => {
    e.stopPropagation();
    if (e.key === "Enter") $m("mpMk").click();
  });

  $m("mpBJ").onclick = () => {
    $m("mpHome").style.display = "none";
    $m("mpJoinP").style.display = "block";
    $m("mpBack").style.display = "inline-block";
    $m("mpCode").focus();
  };

  $m("mpBL").onclick = () => {
    $m("mpHome").style.display = "none";
    $m("mpPubP").style.display = "block";
    $m("mpBack").style.display = "inline-block";
    pubRefresh();
  };

  $m("mpPubR").onclick = pubRefresh;

  $m("mpPub").onchange = pubLabel;

  $m("mpBack").onclick = pubBack;

  $m("mpGo").onclick = () => lobbyJoin($m("mpCode").value);
  /* watch the game of that room without playing (#36) */
  $m("mpWatch").onclick = () => lobbyWatch($m("mpCode").value);
  /* the room code travels by the clipboard: Copy beside the code of the host, Paste beside the field of the guest */
  const flash = (b, t) => {
    const was = b.dataset.t || (b.dataset.t = "Copy");
    b.textContent = t;
    clearTimeout(b._ft);
    b._ft = setTimeout(() => {
      b.textContent = was;
    }, 1600);
  };
  $m("mpCopy").onclick = async () => {
    const b = $m("mpCopy"),
      code = MP.code || "";
    if (!code) return;
    let ok;
    try {
      await navigator.clipboard.writeText(code);
      ok = true;
    } catch {
      /* no clipboard permission (an embedded page): the old way, through a selected field */
      const t = document.createElement("textarea");
      t.value = code;
      t.style.cssText = "position:fixed;opacity:0;left:-99px";
      document.body.appendChild(t);
      t.select();
      try {
        ok = document.execCommand("copy");
      } catch {
        ok = false;
      }
      t.remove();
    }
    flash(b, ok ? "Copied!" : "Select the code and press Ctrl+C");
  };
  $m("mpPaste").dataset.t = "Paste";
  $m("mpPaste").onclick = async () => {
    try {
      const v = (await navigator.clipboard.readText()).replace(/\s+/g, "").slice(0, 16);
      if (v) {
        $m("mpCode").value = v.toUpperCase();
        $m("mpCode").focus();
        return;
      }
    } catch {
      /* the browser keeps the clipboard to itself: the keyboard still pastes */
    }
    $m("mpCode").focus();
    mpStatus("Click the field and press Ctrl+V to paste the code");
  };

  $m("mpCode").addEventListener("keydown", (e) => {
    e.stopPropagation();
    if (e.key === "Enter") lobbyJoin($m("mpCode").value);
  });

  $m("mpClose").onclick = () => mpModal(false);

  $m("mpSite").onclick = () => {
    mpModal(false);
    settingsState.setupOpen = false;
    settingsState.settingsOpen = false;
    openPicker();
    sitePickerState.pickMsg = MP.host ? "" : "Choose where YOUR castle will stand";
  };

  $m("mpPlay").onclick = mpStart;
  $m("mpRole").onclick = () => {
    if (!MP.conn) return;
    MP.role = MP.role === 1 ? 0 : 1;
    mpSend({ k: "role", r: MP.role });
    lobbyRender();
  };

  setInterval(() => {
    if (MP.on) mpSend({ k: "pg", t: performance.now() });
  }, 2000);
  setInterval(() => {
    let t = "";
    if (MP.on) t = mpBanner(performance.now());
    else if (MP.conn && sitePickerState.picking) {
      t =
        "Co-op lobby - " +
        (MP.mine ? "your castle: placed" : "choose your castle site") +
        " | " +
        (MP.pname || "partner") +
        ": " +
        (MP.theirs ? "ready" : "choosing...");
    } else if (MP.conn && !MP.host && sessionState.started === false && MP.mine && MP.theirs)
      t = "Waiting for the host to press Play";
    if (t !== mpHud._t) {
      mpHud._t = t;
      mpHud.textContent = t;
      mpHud.style.display = t ? "block" : "none";
    }
  }, 300);
}
