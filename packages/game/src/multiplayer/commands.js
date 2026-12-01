import { cancelTrain0 } from "../gameplay/economy.js";
import { repair0, roleAdj0 } from "../ai/worker-roles.js";
import { setSndHandler, snd } from "../audio/sound.js";
import { REALR } from "../core/random.js";
import { build, constructionState, setBuildHandler } from "../gameplay/construction.js";
import {
  setStartResearch2Handler,
  setStartResearchHandler,
  setTradeHandler,
  setTrainHandler,
  startResearch,
  startResearch2,
  trade,
  train,
} from "../gameplay/economy.js";
import { roleHooks } from "../gameplay/role-hooks.js";
import { formationsState, order, setOrderHandler, setSetStanceHandler, setStance } from "../gameplay/formations.js";
import { evCur, resolveEvent0, setEvChooseHandler } from "../gameplay/events.js";
import {
  kingOf,
  kingReset0,
  kingSkill0,
  kingTalent0,
  setKingResetHandler,
  setKingSkillHandler,
  setKingTalentHandler,
} from "../gameplay/king-skills.js";
import { CASTLES, LPL, partnerPl, playersState, setPl, setTier } from "../gameplay/players.js";
import { mkG } from "../world/pathfinding.js";
import { RN2, RS, RS2 } from "../gameplay/rules.js";
import { curB, sel, selectionState } from "../gameplay/selection.js";
import { qSetOn0, questsState } from "../gameplay/quests.js";
import { sessionState } from "../gameplay/session.js";
import {
  groupSel,
  kingRally,
  kingRecall,
  setGroupSelHandler,
  setUngroupSelHandler,
  ungroupSel,
} from "../gameplay/squads.js";
import { callWave, setCallWaveHandler } from "../gameplay/waves.js";
import { sendConvoy0 } from "./convoys.js";
import { MP } from "./session.js";
import { puff, setPuffHandler } from "../rendering/effects.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { confirmPick } from "../ui/site-picker.js";
import { pickGround } from "../rendering/camera.js";
import { inputState } from "../input/state.js";

/* visual helpers must never consume the shared simulation random stream */
let _puff;
let _snd;

export let _N;

const selIds = () => sel().map((u) => u.uid);
export const mpPush = (c) => {
  /* a spectator (#36) gives no orders */
  if (MP.spec) {
    hudDisplayState.msgS = "You are watching: you cannot give orders";
    hudDisplayState.msgT = 3;
    return;
  }
  MP.out.push(c);
};
const gated = () => MP.on && !MP.ex;

/* Placement log for the bug report (F8): the last 20 building commands as this machine ran them. Read only, never read by the simulation.
   A command carries the sender's player index (pl) and the tile under the sender's mouse (mt); the executor writes who it ran it for
   (cur), what it expected (ex), and the structure that came out (sid, tx, ty, owner). A guest placement on the wrong site shows here. */
export function plogAdd(e) {
  const L = MP.plog || (MP.plog = []);
  L.push(e);
  if (L.length > 20) L.shift();
}
const mouseTile = () => {
  try {
    const m = inputState.mouse;
    if (!m || m.x < 0) return null;
    const g = pickGround(m.x, m.y);
    return g ? [Math.floor(g.x), Math.floor(g.z)] : null;
  } catch (_e) {
    return null;
  }
};

export const repairB = function (sid) {
  if (gated()) {
    mpPush({ k: "rp", b: sid });
    return;
  }
  return repair0(sid);
};

export const sendConvoy = function (c) {
  if (gated()) {
    mpPush({ k: "cv", g: c.g | 0, w: c.w | 0, s: c.s | 0, f: c.f | 0 });
    return;
  }
  return sendConvoy0(c);
};

/* quest line on / off: shared in co-op, so it is a command; the solo choice is also the default of the next solo game */
export const questSwitch = function (on) {
  if (gated()) {
    mpPush({ k: "qs", on: on ? 1 : 0 });
    return;
  }
  if (!MP.on) {
    try {
      localStorage.setItem("dk_quests", on ? "1" : "0");
    } catch {
      /* The choice still applies to this run when storage is unavailable. */
    }
  }
  return qSetOn0(on);
};

export const cancelTrain = function (sid, i) {
  if (gated()) {
    mpPush({ k: "cq", b: sid, i: i | 0 });
    return;
  }
  return cancelTrain0(sid, i);
};

export const ROLEK = new Set(["rb+", "rb-", "rr+", "rr-", "rt+", "rt-"]),
  roleAdj = function (r, d) {
    if (gated()) {
      mpPush({ k: "ro", r, d });
      return;
    }
    return roleAdj0(r, d);
  };

/* an order, and the patrol (#170): any order ends the patrol of the men it is given to; one given with `pa` makes the soldiers among
   them walk between where they stood and the place each was sent to (`pat` on the unit: both ends and which one he walks to),
   kept going by the simulation */
function orderP(w) {
  const S = sel().slice(),
    from = S.map((u) => [u.x | 0, u.y | 0]);
  /* one more stop on a patrol (suggestion 69, Alt+Shift): the men already patrolling add the point to their round and keep walking */
  if (w.pa && w.pp && S.some((u) => u.pat)) {
    for (const u of S) if (u.pat && u.pat.length < 17) u.pat.splice(u.pat.length - 1, 0, w.x | 0, w.y | 0);
    return;
  }
  for (const u of S) {
    u.pat = null;
    u.am = 0;
  }
  const r = _N.order(w);
  /* attack-move (suggestion 63): the soldiers stop to fight whatever they meet on the way (simulation.js) */
  if (w.am) for (const u of S) if (u.o && u.t === 0 && u.type !== "peasant") u.am = 1;
  if (w.pa)
    S.forEach((u, i) => {
      if (u.o && u.t === 0 && u.type !== "peasant" && u.type !== "king" && u.type !== "cannon")
        u.pat = [from[i][0], from[i][1], u.o.x | 0, u.o.y | 0, 1];
    });
  return r;
}

function withSel(S, fn) {
  const keep = sessionState.units.map((u) => u.sel);
  sessionState.units.forEach((u) => (u.sel = S.has(u.uid)));
  try {
    fn();
  } finally {
    sessionState.units.forEach((u, i) => (u.sel = keep[i]));
  }
}

/* King view: the camera keys walk the King. An ordinary move order for him alone, whatever is selected; whole numbers so both machines read the same point */
export function kingDrive0(w) {
  const k = kingOf(playersState.CURPL | 0);
  if (!k) return;
  k.spT = w.sp ? sessionState.time + 0.5 : 0;
  formationsState.quiet = 1;
  try {
    withSel(new Set([k.uid]), () => _N.order({ x: w.x, y: w.y }));
  } finally {
    formationsState.quiet = 0;
  }
}
/* every damaged building mended for wood (gameplay/tower-upgrades.js) */
export const repairAllCmd = function () {
  const c = { k: "ra" };
  if (gated()) {
    mpPush(c);
    return;
  }
  return roleHooks.repairSim();
};
/* the one upgrade of a tower (gameplay/tower-upgrades.js) */
export const towerUpCmd = function (s, u) {
  const c = { k: "tu", x: s.tx, y: s.ty, u };
  if (gated()) {
    mpPush(c);
    return;
  }
  return roleHooks.towerUpSim(c);
};
/* the King calls the soldiers around him to follow (m: 1) or tells them to hold where they stand (m: 0) */
export function kingRally0(c) {
  const k = kingOf(playersState.CURPL | 0);
  if (k) kingRally(k, !!c.m);
}
export const kingRallyCmd = function (m) {
  const c = { k: "ko", m: m ? 1 : 0 };
  if (gated()) {
    mpPush(c);
    return;
  }
  return kingRally0(c);
};
/* the King plants his banner where he stands (#158): for 30 s the men of his kingdom within 10 tiles strike a fifth harder; 75 s before
   the next. On the King (saved whole): kbx, kby where, kbt until when, kbc when he may plant again */
export function kingBanner0() {
  const k = kingOf(playersState.CURPL | 0);
  if (!k || k.hp <= 0 || k.kbc > sessionState.time) return;
  k.kbx = k.x;
  k.kby = k.y;
  k.kbt = sessionState.time + 30;
  k.kbc = sessionState.time + 75;
  if ((playersState.CURPL | 0) === LPL()) snd("horn");
}
export const kingBannerCmd = function () {
  const c = { k: "kb" };
  if (gated()) {
    mpPush(c);
    return;
  }
  return kingBanner0();
};
/* soldiers made specialists (gameplay/unit-variants.js) */
export const variantCmd = function (v, ids) {
  const c = { k: "sv", v, u: ids.slice(0, 40) };
  if (gated()) {
    mpPush(c);
    return;
  }
  return roleHooks.variantSim(c);
};
/* a mark on the ground for the partner (#205, middle click): a ring in the world, a red dot on the compass and the minimap alert for 8 s
   on both machines. `mine`: the machine that sent it */
export function ping0(c, mine) {
  roleHooks.ping(c.x | 0, c.y | 0, mine);
}
export const pingCmd = function (x, y) {
  const c = { k: "pg", x: Math.round(x), y: Math.round(y) };
  if (gated()) {
    mpPush(c);
    return;
  }
  return ping0(c, true);
};
/* the drawbridge is raised (#133, gameplay/session.js drawUp) */
export function drawbridge0() {
  const c = sessionState.CS;
  if (!c || c.dwC > sessionState.time) return;
  c.dwT = sessionState.time + 20;
  c.dwC = sessionState.time + 150;
  hudDisplayState.msgS = "The drawbridge is up: the horde on the bridge is held for 20 s";
  hudDisplayState.msgT = 5;
  snd("horn");
}
export const drawbridgeCmd = function () {
  const c = { k: "dw" };
  if (gated()) {
    mpPush(c);
    return;
  }
  return drawbridge0();
};
/* the general recall: the army walks back to the castle */
export function kingRecall0() {
  const k = kingOf(playersState.CURPL | 0),
    c = CASTLES()[playersState.CURPL | 0];
  if (!k || !c) return;
  const n = kingRecall(k, c, mkG);
  if ((playersState.CURPL | 0) === LPL()) {
    hudDisplayState.msgS = n ? "The bell calls the army home" : "No soldier to call";
    hudDisplayState.msgT = 3;
    if (n) snd("horn");
  }
}
export const kingRecallCmd = function () {
  const c = { k: "kc" };
  if (gated()) {
    mpPush(c);
    return;
  }
  return kingRecall0();
};
/* the King strikes towards a point (King view, left click) */
export function kingStrike0(w) {
  const k = kingOf(playersState.CURPL | 0);
  if (k) roleHooks.kingStrike(k, w.x, w.y);
}
export const kingStrike = function (w) {
  const c = { k: "ka", x: Math.round(w.x), y: Math.round(w.y) };
  if (gated()) {
    mpPush(c);
    return;
  }
  return kingStrike0(c);
};
export const kingDrive = function (w) {
  const c = { k: "kd", x: Math.round(w.x), y: Math.round(w.y), sp: w.sp ? 1 : 0 };
  if (gated()) {
    mpPush(c);
    return;
  }
  return kingDrive0(c);
};

/* the dragon rider's machine tells where its dragon is (gameplay/dragon.js); alone (a test, a partner gone) the command runs at once */
export const dragonSend = function (c, k) {
  c.k = k || "dg";
  if (gated()) {
    mpPush(c);
    return;
  }
  return roleHooks.dragonSet(c);
};

/* c: the command; mine: sent by this machine; pl: the kingdom it belongs to (the lockstep and the spectators give it; without it a
   remote command is the partner's, which holds while co-op has two players) */
export let mpExec = function mpExec(c, mine, pl) {
  const m0 = hudDisplayState.msgS,
    mt0 = hudDisplayState.msgT,
    sl = selectionState.selB,
    fm = constructionState.formType,
    br = constructionState.buildRot;
  MP.ex = true;
  MP.rmt = !mine;
  MP.note = null;
  const xp = pl == null ? (mine ? LPL() : partnerPl()) : pl | 0;
  setPl(xp);
  try {
    switch (c.k) {
      case "o":
        constructionState.formType = c.f;
        formationsState.FORCEF = c.fa == null ? null : c.fa;
        try {
          withSel(new Set(c.i), () => {
            if (sel().length) orderP({ x: c.x, y: c.y, pa: c.pa, pp: c.pp, am: c.am });
          });
        } finally {
          formationsState.FORCEF = null;
        }
        break;
      case "b": {
        constructionState.buildRot = c.r;
        /* the gate length and tower size of the command; this machine's own choice is put back after it */
        const gl0 = constructionState.gateLen,
          tz0 = constructionState.towerSz;
        constructionState.gateLen = c.gl || 2;
        constructionState.towerSz = c.tz || 8;
        selectionState.selB = c.sb != null ? sessionState.structs.find((s) => s.sid === c.sb) || null : null;
        const bt0 = playersState.BTIER,
          n0 = sessionState.structs.length;
        setTier(c.ti === undefined ? 1 : c.ti);
        try {
          _N.build(c.t, c.x, c.y);
        } finally {
          setTier(bt0);
          constructionState.gateLen = gl0;
          constructionState.towerSz = tz0;
        }
        {
          const nw = sessionState.structs.length > n0 ? sessionState.structs[sessionState.structs.length - 1] : null;
          plogAdd({
            tk: MP.tick,
            ep: MP.ep | 0,
            mine: mine ? 1 : 0,
            t: c.t,
            x: c.x,
            y: c.y,
            pl: c.pl,
            ex: xp,
            cur: playersState.CURPL,
            mt: c.mt || null,
            s: nw ? [nw.sid, nw.tx, nw.ty, nw.pl | 0] : null,
            bad: c.pl !== undefined && c.pl !== xp ? 1 : 0,
          });
        }
        break;
      }
      case "t":
        selectionState.selB =
          sessionState.structs.find((s) => s.sid === c.b && (s.pl | 0) === playersState.CURPL) || null;
        _N.train(c.t);
        break;
      case "r": {
        const was = RS.on;
        _N.startResearch();
        if (!mine && !was && RS.on) MP.note = (MP.pname || "Your partner") + " started Masonry (shared)";
        break;
      }
      case "rp":
        repair0(c.b);
        break;
      case "w":
        _N.callWave();
        break;
      case "r2": {
        const was = RS2.on;
        _N.startResearch2(c.n);
        if (!mine && !was && RS2.on === c.n)
          MP.note = (MP.pname || "Your partner") + " started " + RN2[c.n] + " (shared)";
        break;
      }
      case "tr":
        _N.trade(c.n);
        break;
      case "ro":
        roleAdj0(c.r, c.d);
        break;
      case "g":
        withSel(new Set(c.i), () => _N.groupSel());
        break;
      case "u":
        withSel(new Set(c.i), () => _N.ungroupSel());
        break;
      case "st":
        withSel(new Set(c.i), () => _N.setStance(c.s));
        break;
      case "ks":
        kingSkill0(c.n);
        break;
      case "kt":
        kingTalent0(c.b);
        break;
      case "kr":
        kingReset0();
        break;
      case "kd":
        kingDrive0(c);
        break;
      case "ka":
        kingStrike0(c);
        break;
      case "ko":
        kingRally0(c);
        break;
      case "kc":
        kingRecall0();
        break;
      case "kb":
        kingBanner0();
        break;
      case "dw":
        drawbridge0();
        break;
      case "pg":
        ping0(c, mine);
        break;
      case "sv":
        roleHooks.variantSim(c);
        break;
      case "ra":
        roleHooks.repairSim();
        break;
      case "tu":
        roleHooks.towerUpSim(c);
        break;
      case "dg":
      case "dk":
      case "db":
      case "dr":
      case "km":
      case "dv":
      case "dc":
        roleHooks.dragonSet(c);
        break;
      case "cq":
        cancelTrain0(c.b, c.i);
        break;
      case "cv":
        sendConvoy0(c);
        break;
      case "qs": {
        const was = questsState.Q && questsState.Q.on;
        qSetOn0(c.on);
        if (!mine && questsState.Q && was !== questsState.Q.on)
          MP.note = (MP.pname || "Your partner") + (c.on ? " turned the quests on" : " turned the quests off");
        break;
      }
      case "ev":
        resolveEvent0(c.i | 0, c.c | 0);
        break;
    }
  } finally {
    MP.ex = false;
    MP.rmt = false;
    setPl(LPL());
    selectionState.selB = sl;
    constructionState.formType = fm;
    constructionState.buildRot = br;
    if (!mine) {
      hudDisplayState.msgS = m0;
      hudDisplayState.msgT = mt0;
      if (MP.note) {
        hudDisplayState.msgS = MP.note;
        hudDisplayState.msgT = 4;
        MP.note = null;
      }
    }
  }
};

export function setMpExecHandler(handler) {
  mpExec = handler;
}

export function initializeCommands() {
  _puff = puff;
  _snd = snd;

  setPuffHandler(function () {
    const m = Math.random;
    Math.random = REALR;
    try {
      return _puff.apply(null, arguments);
    } finally {
      Math.random = m;
    }
  });

  setSndHandler(function (n) {
    if (MP.ex && MP.rmt && (n === "err" || n === "click")) return;
    const m = Math.random;
    Math.random = REALR;
    try {
      return _snd.apply(null, arguments);
    } finally {
      Math.random = m;
    }
  });
  _N = {
    setStance,
    startResearch2,
    order,
    build,
    train,
    startResearch,
    callWave,
    groupSel,
    ungroupSel,
    confirmPick,
    trade,
  };

  setOrderHandler(function (w) {
    if (gated()) {
      mpPush({
        k: "o",
        i: selIds(),
        x: w.x,
        y: w.y,
        f: constructionState.formType,
        fa: formationsState.FORCEF,
        pa: w.pa ? 1 : 0,
        pp: w.pp ? 1 : 0,
        am: w.am ? 1 : 0,
      });
      return;
    }
    return orderP(w);
  });

  setBuildHandler(function (t, x, y) {
    if (gated()) {
      mpPush({
        k: "b",
        t,
        x,
        y,
        pl: LPL(),
        mt: mouseTile(),
        r: constructionState.buildRot,
        ti: playersState.BTIER,
        gl: constructionState.gateLen,
        tz: constructionState.towerSz,
        sb: selectionState.selB && sessionState.structs.includes(selectionState.selB) ? selectionState.selB.sid : null,
      });
      return;
    }
    return _N.build(t, x, y);
  });

  setTrainHandler(function (t) {
    if (gated()) {
      mpPush({ k: "t", t, b: curB().sid });
      return;
    }
    return _N.train(t);
  });

  setStartResearchHandler(function () {
    if (gated()) {
      mpPush({ k: "r" });
      return;
    }
    return _N.startResearch();
  });

  setStartResearch2Handler(function (k) {
    if (gated()) {
      mpPush({ k: "r2", n: k });
      return;
    }
    return _N.startResearch2(k);
  });

  setCallWaveHandler(function () {
    if (gated()) {
      mpPush({ k: "w" });
      return;
    }
    return _N.callWave();
  });

  setTradeHandler(function (k) {
    if (gated()) {
      mpPush({ k: "tr", n: k });
      return;
    }
    return _N.trade(k);
  });

  setEvChooseHandler(function (c) {
    const e = evCur();
    if (!e) return;
    if (gated()) {
      mpPush({ k: "ev", i: e.i, c: c | 0 });
      return;
    }
    return resolveEvent0(e.i, c);
  });

  setKingSkillHandler(function (n) {
    if (gated()) {
      mpPush({ k: "ks", n });
      return;
    }
    return kingSkill0(n);
  });

  setKingTalentHandler(function (b) {
    if (gated()) {
      mpPush({ k: "kt", b });
      return;
    }
    return kingTalent0(b);
  });

  setKingResetHandler(function () {
    if (gated()) {
      mpPush({ k: "kr" });
      return;
    }
    return kingReset0();
  });

  setSetStanceHandler(function (st) {
    if (gated()) {
      mpPush({ k: "st", i: selIds(), s: st });
      return;
    }
    return _N.setStance(st);
  });

  setGroupSelHandler(function () {
    if (gated()) {
      mpPush({ k: "g", i: selIds() });
      return;
    }
    return _N.groupSel();
  });

  setUngroupSelHandler(function () {
    if (gated()) {
      mpPush({ k: "u", i: selIds() });
      return;
    }
    return _N.ungroupSel();
  });
}
