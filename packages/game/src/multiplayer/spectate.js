import { REALR } from "../core/random.js";
import { LPL, partnerPl } from "../gameplay/players.js";
import { sessionState } from "../gameplay/session.js";
import { update } from "../gameplay/statistics.js";
import { svEncode } from "../persistence/save-format.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { mpExec } from "./commands.js";
import { mpBegin, mpGen, mpHash, mpSend } from "./lockstep.js";
import { mpResApply } from "./resync.js";
import { MP } from "./session.js";

/* ================= Co-op: a third player watches (#36) =================
   The two players play in lockstep as before and never wait for anyone else. A spectator joins the host's room with "Watch":
   - the host keeps a list of spectators (MP.specs). At the edge of a tick, when one is new (or asks again), the host captures its game
     (the save format, captured at once, compressed after) with the state of the shared random stream, and sends it: start message,
     then the snapshot in chunks. Then, at every tick, it sends the commands of both players for that tick with the player each came
     from ("st"), and every 90 ticks its state hash ("sh");
   - the spectator starts a world from the start message, loads the snapshot at its tick, sets the random stream, and plays the ticks
     from the stream exactly as the players do (same commands, same order). It sends nothing but "hello" and, when its hash differs,
     "spq" for a new snapshot. It gives no orders (mpPush drops them), never pauses the game and is seen as player 0.
   The players' own resync (and the resume of a save) leaves the spectators behind on the old epoch: they get a new snapshot right after.
   Nothing here is read by the simulation of the players. */
const STEP = 1 / 30,
  CH = 48000;
/* q: the ticks to play; old: those played lately, kept 20 s: a snapshot taken a moment ago lands on a tick already played and needs them again */
const SP = { q: new Map(), old: new Map(), h: new Map(), buf: null, got: 0, meta: null, ready: false, asked: 0 };

/* ---- host side ---- */
const sendTo = (S, o) => {
  try {
    S.send(JSON.stringify(o));
  } catch {
    /* a spectator that is gone is taken off the list by its connection */
  }
};
export function specRelay(t, cm) {
  const s = JSON.stringify({
    k: "st",
    t,
    e: MP.ep,
    c: cm.map(([c, mine, pl]) => [c, pl == null ? (mine ? LPL() : partnerPl()) : pl]),
  });
  for (const S of MP.specs)
    if (S.live)
      try {
        S.send(s);
      } catch {
        /* see sendTo */
      }
}
export function specHash(t, h) {
  for (const S of MP.specs) if (S.live) sendTo(S, { k: "sh", t, e: MP.ep, h });
}
/* at the edge of a tick (lockstep.js, before the next one runs): a snapshot for every spectator that needs one */
export function specSnap() {
  if (!MP.on || !MP.st0 || MP.rsy) return;
  const W = MP.specs.filter((S) => S.want && !S.busy);
  if (!W.length) return;
  const T = MP.tick,
    e = MP.ep,
    r = MP.simR.get();
  for (const S of W) {
    S.want = false;
    S.busy = true;
    /* the relay starts now: the ticks from T on wait at the spectator until its snapshot is loaded */
    S.live = true;
  }
  svEncode().then(
    (obj) => {
      const txt = JSON.stringify(obj),
        n = Math.ceil(txt.length / CH);
      for (const S of W) {
        sendTo(S, { ...MP.st0, k: "s", spec: 1 });
        sendTo(S, { k: "sp0", t: T, e, r, n });
        for (let i = 0; i < n; i++) sendTo(S, { k: "sp1", e, i, d: txt.slice(i * CH, (i + 1) * CH) });
        S.busy = false;
      }
    },
    () => {
      for (const S of W) {
        S.busy = false;
        S.want = true;
      }
    },
  );
}
/* a spectator's connection (connection.js gives `send`, then calls `msg` with what it sends) */
export function specAdd(send) {
  const S = { send, want: true, busy: false, live: false, name: "" };
  MP.specs.push(S);
  return {
    msg(m) {
      if (m.k === "spq") S.want = true;
      else if (m.k === "hello") {
        S.name = String(m.n || "Player").slice(0, 24);
        hudDisplayState.msgS = S.name + " is watching your game";
        hudDisplayState.msgT = 5;
      }
    },
    gone() {
      MP.specs = MP.specs.filter((x) => x !== S);
    },
  };
}
/* the game ends for the spectators when the players' link is gone */
export function specEnd() {
  for (const S of MP.specs) sendTo(S, { k: "spx" });
  MP.specs = [];
}

/* ---- spectator side ---- */
export function specMsg(m) {
  MP.rxAt = performance.now();
  if (m.k === "st") SP.q.set(m.e + ":" + m.t, m.c);
  else if (m.k === "sh") SP.h.set(m.e + ":" + m.t, m.h);
  else if (m.k === "s") {
    if (!MP.on) {
      MP.spec = true;
      mpBegin(m);
      MP.spec = true;
    }
  } else if (m.k === "sp0") {
    SP.meta = { t: m.t, ep: m.e, r: m.r };
    SP.buf = new Array(m.n);
    SP.got = 0;
    SP.ready = false;
  } else if (m.k === "sp1" && SP.buf && SP.meta && m.e === SP.meta.ep && SP.buf[m.i] === undefined) {
    SP.buf[m.i] = m.d;
    if (++SP.got === SP.buf.length) {
      const txt = SP.buf.join(""),
        M = { ep: SP.meta.ep, t: SP.meta.t, sd: 1, r: SP.meta.r };
      SP.buf = null;
      mpResApply(txt, M).then(
        () => {
          for (const [k, c] of SP.old) if (!SP.q.has(k)) SP.q.set(k, c);
          SP.old.clear();
          for (const k of [...SP.q.keys()]) {
            const [e, t] = k.split(":").map(Number);
            if (e !== M.ep || t < M.t) SP.q.delete(k);
          }
          SP.ready = true;
          MP.specOk = true;
          hudDisplayState.msgS = "You are watching: you cannot give orders";
          hudDisplayState.msgT = 6;
        },
        () => specAsk(),
      );
    }
  } else if (m.k === "hello") MP.pname = String(m.n || "Player").slice(0, 24);
  else if (m.k === "spx") MP.specLost && MP.specLost();
}
function specAsk() {
  const now = performance.now();
  if (now - SP.asked < 4000) return;
  SP.asked = now;
  SP.ready = false;
  MP.specOk = false;
  mpSend({ k: "spq" });
}
export function specFrame(dt) {
  if (sessionState.over || !SP.ready) return;
  MP.acc = Math.min(1, MP.acc + dt);
  /* behind the players (a slow load, a slow machine): catch up faster */
  const far = SP.q.has(MP.ep + ":" + (MP.tick + 45)),
    lim = far ? 40 : 8;
  let n = 0;
  while ((MP.acc >= STEP || far) && n < lim) {
    const k = MP.ep + ":" + MP.tick,
      c = SP.q.get(k);
    if (!c) {
      MP.stall = true;
      break;
    }
    MP.stall = false;
    SP.q.delete(k);
    SP.old.set(k, c);
    SP.old.delete(MP.ep + ":" + (MP.tick - 600));
    Math.random = MP.simR;
    try {
      mpGen();
      for (const [cmd, p] of c) mpExec(cmd, p === LPL(), p);
      update(STEP);
    } finally {
      Math.random = REALR;
    }
    MP.tick++;
    MP.acc = Math.max(0, MP.acc - STEP);
    n++;
    const hk = MP.ep + ":" + MP.tick;
    if (SP.h.has(hk)) {
      const ok = SP.h.get(hk) === mpHash();
      SP.h.delete(hk);
      if (!ok) {
        MP.dsN = (MP.dsN | 0) + 1;
        specAsk();
        return;
      }
    }
  }
}
export function initializeSpectate() {
  MP.specs = [];
  MP.spec = false;
  MP.specOk = false;
  MP.specSnap = specSnap;
  MP.specRelay = specRelay;
  MP.specHash = specHash;
  MP.specFrame = specFrame;
  MP.specEnd = specEnd;
  /* for connection.js, which cannot import this module */
  MP.specAdd = specAdd;
  MP.specMsg = specMsg;
  /* what the spectator holds (the bug report and the tests read it) */
  MP.specSP = SP;
}
