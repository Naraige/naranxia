import { throneK } from "./king-round.js";
import { snd } from "../audio/sound.js";
import { REALR } from "../core/random.js";
import { ach } from "./achievements.js";
import { build, constructionState } from "./construction.js";
import { HOMEC, LPL, perPl, playersState, plHas, setTier } from "./players.js";
import {
  C,
  CSTONE,
  CWOOD,
  POPBASE,
  POPHOUSE,
  POPMAX,
  RN2,
  ROTT,
  RPRE,
  rxLock,
  rxPair,
  rxPre,
  RS,
  RS2,
  RT2,
  SH,
  T,
  TH,
  TRAIN,
  TS,
  TW,
  UPC,
  DOGPACK,
  FCELL,
  FSZ,
} from "./rules.js";
import { curB, selectionState } from "./selection.js";
import { qNote } from "./quests.js";
import { sessionState } from "./session.js";
import { repairB } from "../multiplayer/commands.js";
import { MP } from "../multiplayer/session.js";
import { puff } from "../rendering/effects.js";
import { icoPart } from "../rendering/pixel-icons.js";
import { buildStructMesh, refreshNear } from "../rendering/structures.js";
import { hudDisplayState } from "../ui/hud-state.js";
import { occ } from "../world/terrain-state.js";
import { rnd } from "../core/math.js";
import { gOK } from "../world/routes.js";
import { solid } from "../world/traversal.js";

export const economyState = {
  priceT: 0,
  alertT: 0,
  farmT: 0,
};

/* ================= MARKET: sell wood / stone for gold, buy them back; prices move with every trade and drift back ================= */
/* wood a little cheaper at the market (suggestion 6, was 1) */
export const PBASE = { w: 0.8, s: 1.3, f: 0.8 },
  PRICE = { w: 0.8, s: 1.3, f: 0.8 },
  /* market fatigue: selling or bartering away the same resource in a row stacks (FAT 0..8), each step cuts the price harder and slows its recovery; FAT fades 0.1 per 5 s. In SAVA, absent in old saves = 0. */
  FAT = { w: 0, s: 0, f: 0 },
  FATMAX = 8,
  fatSell = (r) => Math.max(0.8, 0.95 - 0.012 * (FAT[r] || 0)),
  fatBarter = (r) => Math.max(0.85, 0.97 - 0.008 * (FAT[r] || 0)),
  fatUp = (r) => {
    FAT[r] = Math.min(FATMAX, (FAT[r] || 0) + 1);
  },
  TRADEK = new Set([
    "sellw",
    "sells",
    "buyw",
    "buys",
    "sellf",
    "buyf",
    "xws",
    "xwf",
    "xsw",
    "xsf",
    "xfw",
    "xfs",
    "merc",
  ]);
/* barter: 50 of one resource for another straight at the price ratio (90 %), better than selling then buying back (64 %); both prices move */
export const barterGet = (a, b) => Math.max(1, Math.floor(((50 * PRICE[a]) / PRICE[b]) * 0.9));

/* the Merchant King (talent 12): a tenth more when selling, a tenth less when buying */
const merch = () => plHas(playersState.CURPL | 0, 12);
export const tradeGain = (k) => Math.max(1, Math.round(50 * PRICE[k] * 0.8 * (merch() ? 1.1 : 1))),
  tradeCost = (k) => Math.max(1, Math.round(50 * PRICE[k] * 1.25 * (merch() ? 0.9 : 1)));

export function syncTradeC() {
  C.sellw = { w: 50 };
  C.sells = { s: 50 };
  C.sellf = { f: 50 };
  C.buyw = { g: tradeCost("w") };
  C.buys = { g: tradeCost("s") };
  C.buyf = { g: tradeCost("f") };
  for (const k of TRADEK) if (k[0] === "x") C[k] = { [k[1]]: 50 };
  C.merc = { g: 120 };
}

/* mercenaries (suggestion 74): a tavern of the kingdom hires three knights for 120 gold; they fight until the next wave is beaten,
   then take their pay and leave. Once per wave. Runs inside the trade command ('tr'), so both co-op machines do it at the same tick */
const MERCG = 120;
function hireMerc() {
  const p = playersState.CURPL | 0,
    R = playersState.RESP[p],
    tv = sessionState.structs.find(
      (s) => s.t === 0 && s.type === "tavern" && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === p,
    ),
    me = p === LPL();
  const say = (m) => {
    if (!me) return;
    hudDisplayState.msgS = m;
    hudDisplayState.msgT = 3;
  };
  if (!tv) return say("Build a tavern to hire mercenaries");
  /* once between two beaten waves (mercLeave clears it): with the wave number a hire in the rest and another once the wave had begun
     (waveN goes up at its start) put six in one fight, and a hire during a wave barred the next one (review #249) */
  if (tv.mercW) return say("The mercenaries are already hired for this wave");
  if (!R || R.g < MERCG) {
    if (me) snd("err");
    return say("You need " + MERCG + " gold to hire mercenaries");
  }
  R.g -= MERCG;
  tv.mercW = 1;
  /* they come out of the tavern within a second (simulation.js, once a second; on the tavern, so a save keeps them) */
  tv.mq = 3;
  if (me) snd("merc", tv.x, tv.y);
  say("Three mercenaries join you until the next wave is beaten");
}
/* the wave is beaten: the mercenaries leave */
export function mercLeave() {
  for (const s of sessionState.structs) if (s.mercW) s.mercW = 0;
  for (const u of sessionState.units)
    if (u.merc && u.hp > 0) {
      puff(u.x, u.y, "#e9d9a0", 6, 30, { T: 0.8, z: 0.5, vz: 1.5, g: -0.5, s: 0.1 });
      u.hp = 0;
      u.nokill = 1;
    }
}

function hasMarket(p) {
  p |= 0;
  for (const s of sessionState.structs)
    if (s.t === 0 && s.type === "market" && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === p) return true;
  return false;
}

export let trade = function trade(k) {
  if (sessionState.over || !TRADEK.has(k)) return;
  if (k === "merc") return hireMerc();
  if (!hasMarket(playersState.CURPL)) {
    hudDisplayState.msgS = "Build a Market to trade";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  const r = k[k.length - 1],
    nm = r === "w" ? "wood" : r === "f" ? "food" : "stone";
  if (k[0] === "x") {
    const a = k[1],
      b = k[2],
      na = a === "w" ? "wood" : a === "f" ? "food" : "stone",
      nb = b === "w" ? "wood" : b === "f" ? "food" : "stone";
    if (sessionState.res[a] < 50) {
      hudDisplayState.msgS = "You need 50 " + na + " to sell";
      hudDisplayState.msgT = 2.5;
      snd("err");
      return;
    }
    const n = barterGet(a, b);
    sessionState.res[a] -= 50;
    sessionState.res[b] += n;
    PRICE[a] = Math.max(0.3, PRICE[a] * fatBarter(a));
    fatUp(a);
    PRICE[b] = Math.min(4, PRICE[b] * 1.03);
    hudDisplayState.msgS = "Swapped 50 " + na + " for " + n + " " + nb;
    hudDisplayState.msgT = 2.5;
    snd("coin");
    syncTradeC();
    qNote("tr");
    return;
  }
  if (k[0] === "s") {
    if (sessionState.res[r] < 50) {
      hudDisplayState.msgS = "You need 50 " + nm + " to sell";
      hudDisplayState.msgT = 2.5;
      snd("err");
      return;
    }
    const g = tradeGain(r);
    sessionState.res[r] -= 50;
    sessionState.res.g += g;
    PRICE[r] = Math.max(0.3, PRICE[r] * fatSell(r));
    fatUp(r);
    hudDisplayState.msgS = "Sold 50 " + nm + " for " + g + " gold";
  } else {
    const c = tradeCost(r);
    if (sessionState.res.g < c) {
      hudDisplayState.msgS = "You need " + c + " gold to buy 50 " + nm;
      hudDisplayState.msgT = 2.5;
      snd("err");
      return;
    }
    sessionState.res.g -= c;
    sessionState.res[r] += 50;
    PRICE[r] = Math.min(4, PRICE[r] * 1.05);
    hudDisplayState.msgS = "Bought 50 " + nm + " for " + c + " gold";
  }
  hudDisplayState.msgT = 2.5;
  snd("coin");
  syncTradeC();
  qNote("tr");
};

export function priceTick(dt) {
  economyState.priceT -= dt;
  if (economyState.priceT > 0) return;
  economyState.priceT = 5;
  let ch = 0;
  for (const k in PBASE) {
    const d = PBASE[k] - PRICE[k],
      fa = FAT[k] || 0;
    if (Math.abs(d) > 0.002) {
      PRICE[k] += (d * 0.12) / (1 + 0.5 * fa);
      ch = 1;
    }
    if (fa > 0) FAT[k] = Math.max(0, fa - 0.1);
  }
  if (ch) syncTradeC();
}

export function hasAcademy(p) {
  p |= 0;
  for (const s of sessionState.structs)
    if (s.t === 0 && s.type === "academy" && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === p) return true;
  return false;
}

/* the King takes two places (suggestion 48, was 3) */
export const popOf = (t) => (t === "cannon" ? 2 : t === "king" ? 2 : t === "guard" ? 0 : 1);
/* the population a queued order will take: a pack of war dogs is DOGPACK of them */
const popQ = (t) => (t === "dog" ? DOGPACK : popOf(t));

/* the king of player p (one at most) and what the castle offers: the king, or a guard to refill his escort */
export const royalOf = (p) => {
  p |= 0;
  for (const k of sessionState.units) if (k.t === 0 && k.type === "king" && k.hp > 0 && (k.pl | 0) === p) return k;
  return null;
};

export function royalBtns() {
  const p = playersState.CURPL | 0,
    K = royalOf(p);
  if (!K) return sessionState.queue.some((q) => q.type === "king" && (q.b.pl | 0) === p) ? [] : ["king"];
  const n =
    (K.sq ? K.sq.length : 0) + sessionState.queue.filter((q) => q.type === "guard" && (q.b.pl | 0) === p).length;
  return n < 2 ? ["guard"] : [];
}

export function popUsed(p) {
  p |= 0;
  let n = 0;
  for (const u of sessionState.units) if (u.t === 0 && u.hp > 0 && (u.pl | 0) === p) n += popOf(u.type);
  for (const q of sessionState.queue) if ((q.b.pl | 0) === p) n += popQ(q.type);
  return n;
}

export function popCap(p) {
  p |= 0;
  let n = 0;
  for (const s of sessionState.structs)
    if (s.t === 0 && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === p) {
      if (s.type === "house") n += POPHOUSE + 2 * (s.lv | 0);
      else if (s.type === "granary") n += 4;
    }
  return Math.min(POPMAX, POPBASE + n);
}

export let train = function train(type) {
  const b = curB();
  if (b.type === "academy" || b.type === "market" || b.type === "guild") return;
  if (type === "cannon" && !RS.done) {
    hudDisplayState.msgS = "The cannon needs Masonry";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  /* the King is never kept out by the population limit: a full army must not leave the kingdom without its King (long playtest) */
  if (type !== "king" && !sessionState.over && popUsed(playersState.CURPL) + popQ(type) > popCap(playersState.CURPL)) {
    hudDisplayState.msgS = "Population limit: build houses";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (type === "king" || type === "guard") {
    if (b.type !== "castle") {
      hudDisplayState.msgS = "The king is summoned at your castle";
      hudDisplayState.msgT = 3;
      snd("err");
      return;
    }
    const p = playersState.CURPL | 0,
      K = royalOf(p);
    if (type === "king" && (K || sessionState.queue.some((q) => q.type === "king" && (q.b.pl | 0) === p))) {
      hudDisplayState.msgS = "Your kingdom already has a king";
      hudDisplayState.msgT = 3;
      snd("err");
      return;
    }
    if (type === "guard") {
      if (!K) {
        hudDisplayState.msgS = "Royal guards serve King Naraige: summon him first";
        hudDisplayState.msgT = 3;
        snd("err");
        return;
      }
      if (
        (K.sq ? K.sq.length : 0) + sessionState.queue.filter((q) => q.type === "guard" && (q.b.pl | 0) === p).length >=
        2
      ) {
        hudDisplayState.msgS = "King Naraige already has his 2 royal guards";
        hudDisplayState.msgT = 3;
        snd("err");
        return;
      }
    }
  } else if (type !== "peasant" && b.type === "castle") {
    hudDisplayState.msgS = "Units are trained in a Barracks: build one, then click it";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (sessionState.over) return;
  if (sessionState.queue.filter((q) => q.b === b).length >= 6) {
    if (playersState.CURPL === LPL()) {
      hudDisplayState.msgS = "The queue of this building is full (6)";
      hudDisplayState.msgT = 2.5;
      snd("err");
    }
    return;
  }
  if (!ok(C[type])) {
    if ((C[type].f || 0) > (sessionState.res.f || 0) && playersState.CURPL === LPL()) {
      hudDisplayState.msgS = "Not enough food: build farms and put a peasant on each";
      hudDisplayState.msgT = 3;
      snd("err");
    } else lackSay(C[type]);
    return;
  }
  pay(C[type]);
  const tt =
    TRAIN[type] *
    (b.type === "castle" ? 1 : 0.65) *
    (RS2.done.drill ? 0.75 : 1) *
    (plHas(playersState.CURPL | 0, 15) ? 0.8 : 1); /* the Quartermaster King (talent 15) */
  sessionState.queue.push({ type, left: tt, tot: tt, b });
};

/* does this player own a finished building of this type? cached per sim tick (and per structs array) */
let bhc = { tk: -1, arr: null, n: -1, h: perPl(() => ({})) };
export function bastionHas(p, type) {
  const tk = sessionState.time,
    sa = sessionState.structs;
  if (bhc.tk !== tk || bhc.arr !== sa || bhc.n !== sa.length) {
    bhc = { tk, arr: sa, n: sa.length, h: perPl(() => ({})) };
    for (const s of sa)
      if (s.t === 0 && s.prog >= 1 && s.hp > 0) (bhc.h[s.pl | 0] || (bhc.h[s.pl | 0] = {}))[s.type] = 1;
  }
  const o = bhc.h[p | 0];
  return !!(o && o[type]);
}
/* same answer without the cache: for code run from mpExec (player commands), where the cache of the previous tick may or may not have been refilled by the UI on this machine */
export function bastionHasNow(p, type) {
  for (const s of sessionState.structs)
    if (s.t === 0 && s.prog >= 1 && s.hp > 0 && (s.pl | 0) === (p | 0) && s.type === type) return true;
  return false;
}
/* cancel the i-th queued unit of building sid (this player's): full refund */
export function cancelTrain0(sid, i) {
  const b = sessionState.structs.find((s) => s.sid === sid && (s.pl | 0) === playersState.CURPL);
  if (!b) return;
  let n = -1,
    qi = -1;
  sessionState.queue.forEach((q, j) => {
    if (q.b === b && ++n === i) qi = j;
  });
  if (qi < 0) return;
  const q = sessionState.queue[qi];
  for (const [k, v] of Object.entries(C[q.type])) sessionState.res[k] += v;
  sessionState.queue.splice(qi, 1);
}
/* what is missing to pay c, for the message line (#248): "Not enough resources - 30 Wood missing - 10 Stone missing" */
const RESN = { w: "Wood", s: "Stone", g: "Gold", f: "Food" };
export function lack(c) {
  const P = Object.entries(c || {})
    .filter(([k, v]) => (sessionState.res[k] || 0) < v)
    .map(([k, v]) => Math.ceil(v - (sessionState.res[k] || 0)) + " " + (RESN[k] || k) + " missing");
  return "Not enough resources" + (P.length ? " - " + P.join(" - ") : "");
}
/* the same, said to this machine's player only (the command of the other one runs here too in co-op) */
export function lackSay(c) {
  if (playersState.CURPL !== LPL()) return;
  hudDisplayState.msgS = lack(c);
  hudDisplayState.msgT = 3;
  snd("err");
}
export const ok = (c) => Object.entries(c).every(([k, v]) => sessionState.res[k] >= v),
  pay = (c) => Object.entries(c).forEach(([k, v]) => (sessionState.res[k] -= v));
export const ALERTS = [];
/* where the last alert faded, kept 60 s so Tab still jumps there after the 5 s marker is gone (visual only, not saved) */
export const LASTALERT = { x: 0, y: 0, t: 0 };

export let startResearch2 = function startResearch2(k) {
  if (sessionState.over || RS2.done[k]) return;
  if (RS2.on) {
    hudDisplayState.msgS = "One research at a time: " + RN2[RS2.on] + " is in progress";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (!hasAcademy(playersState.CURPL)) {
    hudDisplayState.msgS = "Build an Academy to research";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (!rxPre(k)) {
    hudDisplayState.msgS = RN2[k] + " needs " + (RPRE[k] === "masonry" ? "Masonry" : RN2[RPRE[k]]);
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  const lk = rxLock(k);
  if (lk) {
    hudDisplayState.msgS = RN2[k] + " is closed: you chose " + RN2[lk];
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (!ok(C[k])) {
    hudDisplayState.msgS = RN2[k] + " is too expensive";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  pay(C[k]);
  RS2.on = k;
  RS2.t = 0;
  {
    const xi = rxPair(k);
    if (xi >= 0) {
      if (!RS2.ch) RS2.ch = {};
      RS2.ch[xi] = k;
    }
  }
  snd("build");
  hudDisplayState.msgS = "Researching " + RN2[k] + "...";
  hudDisplayState.msgT = 3;
};

export function extraSim(dt) {
  {
    for (const s of sessionState.structs)
      if (
        s.rally &&
        s.t === 0 &&
        (s.pl | 0) === LPL() &&
        (s.type !== "barracks" || s === selectionState.selB) &&
        REALR() < dt * 0.9
      )
        puff(s.rally.x, s.rally.y, "#7dffa0", 2, 26);
  }
  if (economyState.alertT > 0) economyState.alertT -= dt;
  for (let i = ALERTS.length - 1; i >= 0; i--) {
    ALERTS[i].t -= dt;
    if (ALERTS[i].t <= 0) {
      LASTALERT.x = ALERTS[i].x;
      LASTALERT.y = ALERTS[i].y;
      LASTALERT.t = 60;
      ALERTS.splice(i, 1);
    }
  }
  if (LASTALERT.t > 0) LASTALERT.t -= dt;
  if (RS2.on) {
    RS2.t += dt * throneK();
    if (RS2.t >= RT2[RS2.on]) {
      const k = RS2.on;
      RS2.done[k] = true;
      if (k === "plate" || k === "mail")
        setTimeout(() => {
          try {
            icoPart("units");
          } catch {
            /* Icon refresh is optional; the research state is already committed. */
          }
        }, 0);
      ach("res");
      RS2.on = null;
      snd("fanfare");
      sessionState.bannerT = 4;
      sessionState.bannerS = RN2[k].toUpperCase();
      sessionState.bannerS2 = {
        iron: "Your soldiers hit 25% harder",
        plate: "Your side takes 22% less damage",
        drill: "Units train 25% faster",
        steel: "Your soldiers hit 20% harder again",
        mail: "Your side takes 15% less damage again",
        tools: "Peasants gather 33% faster",
        logi: "Peasants carry 50% more",
        harvest: "Farms yield 50% more food",
        fletch: "Archers and towers hit 25-40% harder",
        fire: "Archers set zombies on fire",
        bastion: "Buildings have 40% more strength",
        oil: "Walls, gates and towers scald zombies next to them",
        era: "Iron age: your units hit 10% harder, buildings slowly mend",
      }[k];
    } else {
      hudDisplayState.msgS = "Researching " + RN2[RS2.on] + " " + Math.floor((RS2.t / RT2[RS2.on]) * 100) + "%";
      hudDisplayState.msgT = 1;
    }
  }
}

export let startResearch = function startResearch() {
  if (RS.done || RS.on || sessionState.over) return;
  if (!hasAcademy(playersState.CURPL)) {
    hudDisplayState.msgS = "Build an Academy to research";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (!ok(C.upgrade)) {
    hudDisplayState.msgS = "Masonry needs 200 stone and 100 wood";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  pay(C.upgrade);
  RS.on = true;
  RS.t = 0;
  snd("build");
  hudDisplayState.msgS = "Researching Masonry...";
  hudDisplayState.msgT = 3;
};

export function finishResearch() {
  ach("res");
  RS.done = true;
  RS.on = false;
  Object.assign(C, playersState.BTIER ? CSTONE : CWOOD);
  setTimeout(() => {
    try {
      icoPart("tier");
    } catch {
      /* Icon refresh is optional; the research state is already committed. */
    }
  }, 0);
  snd("horn");
  sessionState.bannerT = 5;
  sessionState.bannerS = "STONE AGE";
  sessionState.bannerS2 = "Select a building and press Upgrade, or use the Stone upgrade tool";
}

export function doUpgrade(tx, ty) {
  const o = occ.get(ty * TW + tx);
  if (!o || o.t !== 0 || o.tier !== 0 || o.prog < 1) return;
  if (!RS.done) {
    hudDisplayState.msgS = "Stone upgrades need Masonry (Academy)";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  const c = UPC[o.type];
  if (!c) return;
  if (!ok(c)) {
    hudDisplayState.msgS = lack(c).replace("Not enough resources", "Not enough resources to upgrade");
    hudDisplayState.msgT = 2;
    snd("err");
    return;
  }
  pay(c);
  const r = o.hp / o.max;
  /* a wooden fortification stands half as long as stone (entities.js): doubled, a corner tower, a double gate or a bridge fort keep
     their own share of a tower's or gate's life (review #249: they all took the plain one) */
  o.max = FORTT.has(o.type) ? Math.round(o.max * 2) : SH[o.type];
  o.hp = Math.round(o.max * r);
  o.tier = 1;
  buildStructMesh(o);
  refreshNear(o);
  puff(o.x, o.y, "#d9d9d9", 12, 80);
  snd("build", o.x, o.y);
}

const FORTT = new Set(["wall", "gate", "tower"]);
/* a keep is made of four towers merged (construction.js), never bought: moving it lost it (review #249) */
const NOMOVE = new Set(["castle", "wall", "gate", "tower", "keep", "path", "bridge", "spike", "tar", "net"]);
export function buy(k) {
  if (sessionState.over) return;
  if (k !== "district") constructionState.dist = false;
  if (
    k === "demolish" &&
    selectionState.selB &&
    sessionState.structs.includes(selectionState.selB) &&
    selectionState.selB !== HOMEC() &&
    selectionState.selB.type !== "castle"
  ) {
    build("demolish", selectionState.selB.tx, selectionState.selB.ty);
    return;
  }
  /* move a building (suggestion 155): it is taken down (all it cost comes back) and the same building is to be placed again at once;
     the small cost is the time to build it anew */
  if (k === "move") {
    const s = selectionState.selB;
    if (s && s.t === 0 && s.prog >= 1 && sessionState.structs.includes(s) && !NOMOVE.has(s.type) && s !== HOMEC()) {
      const ty = s.type;
      build("relocate", s.tx, s.ty);
      selectionState.selB = null;
      buy(ty);
      hudDisplayState.msgS = "Relocating - choose the new place";
      hudDisplayState.msgT = 3;
    }
    return;
  }
  /* the corner tower (suggestion 114): a tower of one cell, placed like a tower */
  if (k === "tower" || k === "tower1") {
    const was = sessionState.mode === "tower" && constructionState.towerSz === FCELL;
    constructionState.towerSz = k === "tower1" ? FCELL : FSZ.tower;
    hudDisplayState.tower1 = k === "tower1";
    if (k === "tower1" || was) {
      sessionState.units.forEach((u) => (u.sel = false));
      sessionState.mode = "tower";
      snd("click");
      return;
    }
  }
  /* the double gate (suggestion 110): a gate four cells long, placed like a gate */
  if (k === "gate" && sessionState.mode === "gate" && constructionState.gateLen === 4) {
    constructionState.gateLen = 3;
    hudDisplayState.gate2 = false;
    snd("click");
    return;
  }
  if (k === "gate" || k === "gate2") {
    constructionState.gateLen = k === "gate2" ? 4 : 3;
    hudDisplayState.gate2 = k === "gate2";
  }
  if (k === "gate2") {
    sessionState.units.forEach((u) => (u.sel = false));
    sessionState.mode = "gate";
    snd("click");
    return;
  }
  /* a district (suggestion 120): placing a house brings a farm and a storage with it (input/desktop.js) */
  if (k === "district") {
    buy("house");
    if (sessionState.mode === "house") {
      constructionState.dist = true;
      hudDisplayState.msgS = "District: place the house, a farm and a storage come with it";
      hudDisplayState.msgT = 3;
    }
    return;
  }
  if (k === "stair") {
    const s = selectionState.selB;
    if (s) build("stair", s.tx, s.ty);
    return;
  }
  if (k === "reinforce") {
    const s = selectionState.selB;
    if (s) build("reinforce", s.tx, s.ty);
    return;
  }
  if (k === "ammo") {
    const s = selectionState.selB;
    if (s && s.cat) build("ammo", s.tx, s.ty);
    return;
  }
  if (k === "repair") {
    const s = selectionState.selB && sessionState.structs.includes(selectionState.selB) ? selectionState.selB : HOMEC();
    if (s) repairB(s.sid);
    return;
  }
  if (TRADEK.has(k)) {
    trade(k);
    return;
  }
  if (k === "rotate") {
    if (selectionState.selB && selectionState.selB.t === 0 && ROTT.has(selectionState.selB.type))
      build("rotate", selectionState.selB.tx, selectionState.selB.ty);
    return;
  }
  if (k === "tier") {
    if (!RS.done) {
      hudDisplayState.msgS = "Stone needs Masonry";
      hudDisplayState.msgT = 3;
      snd("err");
      return;
    }
    setTier(!playersState.BTIER);
    hudDisplayState.msgS = "New buildings: " + (playersState.BTIER ? "stone" : "wood");
    hudDisplayState.msgT = 2;
    snd("click");
    return;
  }
  if (k === "upgrade") {
    startResearch();
    return;
  }
  if (k in RT2) {
    startResearch2(k);
    return;
  }
  if ((k === "ballista" || k === "trebuchet") && !RS.done) {
    hudDisplayState.msgS = "Siege weapons need Masonry";
    hudDisplayState.msgT = 3;
    snd("err");
    return;
  }
  if (k in T) {
    sessionState.mode = null;
    snd("click");
    train(k);
  } else {
    sessionState.units.forEach((u) => (u.sel = false));
    /* a new building starts with its door to the castle; R turns it while it is being placed (#237) */
    if (sessionState.mode !== k && ROTT.has(k)) constructionState.buildRot = 0;
    sessionState.mode = sessionState.mode === k ? null : k;
  }
}

export function army() {
  sessionState.units.forEach(
    (u) => (u.sel = u.t === 0 && u.type !== "peasant" && (!MP.on || (u.pl | 0) === playersState.CURPL)),
  );
}

export function setTrainHandler(handler) {
  train = handler;
}

export function setStartResearchHandler(handler) {
  startResearch = handler;
}

export function setStartResearch2Handler(handler) {
  startResearch2 = handler;
}

export function setTradeHandler(handler) {
  trade = handler;
}

export function initializeEconomy() {
  syncTradeC();
}

/* ---- loot on the ground (suggestions 21 and 22): a slain zombie sometimes drops a few gold coins, and after each beaten wave a chest
   waits somewhere on the island. A man of the kingdoms who walks within a tile and a half takes it for his kingdom.
   Simulation state (sessionState.LOOT, saved in SAVA): seeded rolls only, checked once a second in a stable order. ---- */
const LOOTL = () => sessionState.LOOT || (sessionState.LOOT = []);
const COINT = 120,
  CHESTT = 360;

/* a zombie of the wave died at x, y: one in twenty-five drops coins */
export function lootDrop(x, y) {
  if (rnd(0, 1) > 0.04 || LOOTL().length > 40) return;
  LOOTL().push({ x, y, k: "g", n: 8 + Math.round(sessionState.waveN * 1.5), r: "g", t: sessionState.time });
}

/* a beaten wave leaves a chest 15 to 35 tiles from the castle, on open ground */
export function lootChest() {
  const c = sessionState.CS;
  if (!c) return;
  for (let i = 0; i < 30; i++) {
    const a = rnd(0, Math.PI * 2),
      r = rnd(15, 35),
      tx = Math.floor(c.x / TS + Math.cos(a) * r),
      ty = Math.floor(c.y / TS + Math.sin(a) * r);
    if (tx < 2 || ty < 2 || tx >= TW - 2 || ty >= TH - 2 || solid(tx, ty) || !gOK(tx, ty)) continue;
    const res = ["g", "w", "s"][sessionState.waveN % 3];
    LOOTL().push({
      x: (tx + 0.5) * TS,
      y: (ty + 0.5) * TS,
      k: "c",
      n: 50 + 10 * sessionState.waveN,
      r: res,
      t: sessionState.time,
    });
    hudDisplayState.msgS = "A chest was left on the island - send a man to pick it up";
    hudDisplayState.msgT = 4;
    return;
  }
}

/* once a second: loot taken by the nearest man of a kingdom, old coins gone */
export function lootTick() {
  const A = LOOTL();
  if (!A.length) return;
  for (let i = A.length - 1; i >= 0; i--) {
    const o = A[i];
    if (sessionState.time - o.t > (o.k === "c" ? CHESTT : COINT)) {
      A.splice(i, 1);
      continue;
    }
    let by = null;
    for (const u of sessionState.units)
      if (u.t === 0 && u.hp > 0 && !u.shel && Math.abs(u.x - o.x) < TS * 1.5 && Math.abs(u.y - o.y) < TS * 1.5) {
        by = u;
        break;
      }
    if (!by) continue;
    const R = playersState.RESP[by.pl | 0];
    if (R) R[o.r] = (R[o.r] || 0) + o.n;
    A.splice(i, 1);
    if ((by.pl | 0) === LPL()) {
      snd("coin", o.x, o.y);
      if (o.k === "c") {
        hudDisplayState.msgS = "Chest opened: +" + o.n + " " + { g: "Gold", w: "Wood", s: "Stone" }[o.r];
        hudDisplayState.msgT = 3;
        ach("chest");
      }
    }
  }
}

/* the chest a boss leaves where it fell (suggestion 166) */
export function bossLoot(x, y) {
  LOOTL().push({ x, y, k: "c", n: 200 + 10 * sessionState.waveN, r: "g", t: sessionState.time });
}
