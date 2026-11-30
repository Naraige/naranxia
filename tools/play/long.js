/* Long playtest (the King: "fais une partie longue et teste tout"): the bot of tools/play/bot.js, playing much longer and using what
   came with the suggestion lots: well, bakery, tavern and its mercenaries, fountain and decorations, research, war dogs, King skills,
   tar / net / spike traps, walls with a double gate, a corner tower and stairs, reinforced stone. Watches the crows, the special dead
   and the bosses, checks a save / load round trip in mid-game (same hashes after it), and draws real frames now and then so the
   models of the new things are built. usage: python3 tools/play/longrun.py tools/play/long.js (manual frames, prints a LONG line per wave), or tools/run.py (the live frame loop then runs too:
   for the save checks run it with manual frames, as the tests do) (window.__SEED, __TEND).
   (Base: the playtest bot (#251): plays a solo game headless like an average player and reports each wave.)
   window.__SEED (world seed), __PLAN (build order), __CALL=1 (calls each wave early once the army is ready), __TEND (game seconds), __TOUGH=0 (the castle can fall; by default it never drops under half).
   Prints PLAY {...}: waves = [wave, seconds, soldiers at start, at end, lowest castle %, peasants start, end, buildings start, end],
   tl = every 2 min [t, wave, raid on, wave timer, zombies, wood, stone, gold, jobs of the peasants]. It is a probe, not a test. */
async () => {
  const SEED = window.__SEED || 7;
  let s = SEED;
  Math.random = () => {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
  const RR = renderer.render;
  renderer.render = function () {};
  rollWorld();
  randomSite();
  pickPos = { tx: pickPos.tx, ty: pickPos.ty, ok: true };
  confirmPick();
  const R = RESP[0],
    ctx = CS.tx + 10,
    cty = CS.ty + 10;
  const PLAN = window.__PLAN || [
    "house",
    "farm",
    "barracks",
    "house",
    "tower",
    "farm",
    "well",
    "house",
    "market",
    "academy",
    "tower",
    "bakery",
    "farm",
    "tavern",
    "house",
    "barracks",
    "tower",
    "forge",
    "granary",
    "fountain",
    "house",
    "farm",
    "tower",
    "storage",
    "house",
    "bench",
    "lamppost",
    "tower",
    "house",
  ];
  const F = {
    crowMax: 0,
    zx: {},
    boss: 0,
    dogs: 0,
    mercs: 0,
    skills: {},
    research: [],
    forts: {},
    traps: 0,
    saves: [],
    frames: 0,
    frameErr: [],
  };
  let pi = 0,
    t = 0,
    lastW = waveN,
    log = [],
    wv = null,
    errs = [];
  const mine = (u) => u.t === 0;
  const peas = () => units.filter((u) => mine(u) && u.type === "peasant" && u.hp > 0);
  const sold = () => units.filter((u) => mine(u) && u.type !== "peasant" && u.type !== "king" && u.hp > 0);
  const nearest = (k) => {
    let best = null,
      bd = 1e9;
    for (let r = 2; r < 45 && !best; r++)
      for (let dy = -r; dy <= r; dy++)
        for (let dx = -r; dx <= r; dx++) {
          if (Math.abs(dx) !== r && Math.abs(dy) !== r) continue;
          const x = ctx + dx,
            y = cty + dy;
          if (x < 1 || y < 1 || x >= TW - 1 || y >= TH - 1) continue;
          if (ter[y * TW + x] === k) {
            const d = dx * dx + dy * dy;
            if (d < bd) {
              bd = d;
              best = [x, y];
            }
          }
        }
    return best;
  };
  const send = (L, x, y) => {
    for (const u of units) u.sel = false;
    for (const u of L) u.sel = true;
    try {
      order({ x: (x + 0.5) * TS, y: (y + 0.5) * TS });
    } catch (e) {
      errs.push(String(e).slice(0, 80));
    }
    for (const u of units) u.sel = false;
  };
  const idle = () => peas().filter((u) => !u.job && !u.o && !u.carry && !u.shel && !u.role);
  const act = () => {
    /* sites without builders */
    for (const st of structs)
      if (st.t === 0 && st.prog < 1 && st.type !== "castle") {
        const b = peas().filter(
          (u) => u.job === "b" && u.o && Math.abs(u.o.x - st.x) + Math.abs(u.o.y - st.y) < TS * 8,
        );
        if (b.length < 2) {
          const I = idle()
            .concat(peas().filter((u) => u.job === "s"))
            .slice(0, 2 - b.length);
          if (I.length) send(I, st.tx + 1, st.ty + 1);
        }
      }
    /* idle peasants to work: farms first (one each), then wood, stone, gold */
    for (const u of idle()) {
      const farms = structs.filter((x) => x.t === 0 && x.type === "farm" && x.prog >= 1);
      const fN = peas().filter((p) => p.job === "f" || p.job === "p").length;
      const cnt = (j) => peas().filter((p) => p.job === j).length;
      let tgt;
      if (fN < farms.length) {
        const f = farms[fN];
        tgt = [f.tx + 1, f.ty + 1];
      } else {
        const need = {
          2: (R.w | 0) + cnt("w") * 60,
          3: (R.s | 0) * 2 + cnt("s") * 60,
          4: (R.g | 0) * 0.8 + cnt("g") * 60,
        };
        const j = [2, 4, 3].sort((a, b) => need[a] - need[b])[0];
        tgt = nearest(j) || nearest(2);
      }
      if (tgt) send([u], tgt[0], tgt[1]);
    }
    /* next building of the plan */
    const pending = structs.some((x) => x.t === 0 && x.prog < 1 && x.type !== "castle");
    if (pi < PLAN.length && !pending) {
      const ty = PLAN[pi],
        c = C[ty] || {};
      if (Object.entries(c).every(([k, v]) => (R[k] || 0) >= v)) {
        const ring = 8 + (pi % 4) * 4,
          a = pi * 2.1;
        const f = freeSite(ty, Math.round(ctx + Math.cos(a) * ring), Math.round(cty + Math.sin(a) * ring), 40);
        if (f) {
          const n0 = structs.length;
          build(ty, f[0], f[1]);
          if (structs.length > n0) pi++;
          else pi++;
        } else pi++;
      }
    }
    /* the player calls the next wave early once the army is ready and no site is pending (the gold bonus) */
    if (
      window.__CALL &&
      !waveOn &&
      waveT > 60 &&
      sold().length >= 8 + waveN * 3 &&
      pi >= Math.min(PLAN.length, 4 + waveN * 2)
    ) {
      try {
        callWave();
      } catch (e) {
        errs.push("call " + String(e).slice(0, 60));
      }
    }
    /* training */
    const P = peas().length;
    selB = null;
    if (P < 14 && (R.f || 0) >= 60 && queue.length < 2) train("peasant");
    const bar = structs.filter((x) => x.t === 0 && x.type === "barracks" && x.prog >= 1);
    for (const b of bar) {
      if (queue.filter((q) => q.b === b).length >= 2) continue;
      selB = b;
      const ty = ["knight", "archer", "spearman", "archer", "dog"][sold().length % 5];
      const c = C[ty];
      if (Object.entries(c).every(([k, v]) => (R[k] || 0) >= v + (k === "f" ? 30 : 0))) {
        const q0 = queue.length;
        train(ty);
        if (ty === "dog" && queue.length > q0) F.dogs += 3;
      }
      selB = null;
    }
    extras();
  };
  const own = (ty) => structs.find((x) => x.t === 0 && x.type === ty && x.prog >= 1 && x.hp > 0);
  let fortDone = false,
    trapsDone = false,
    sk = 0;
  const extras = () => {
    /* window.__TOUGH: the castle cannot fall (the bot builds no ring of walls), so the run reaches the late waves and what they bring */
    if (window.__TOUGH ?? 1) CS.hp = Math.max(CS.hp, CS.max * 0.5);
    /* research at the academy, Masonry first */
    const ac = own("academy");
    if (ac && !RS2.on) {
      selB = ac;
      if (!RS.done && !RS.on && R.s >= 200 && R.w >= 100) buy("upgrade");
      else
        for (const k of [
          "drill",
          "iron",
          "plate",
          "fletch",
          "tools",
          "logi",
          "fire",
          "steel",
          "bastion",
          "mail",
          "era",
        ])
          if (!RS2.done[k] && (RS2.on || 0) === 0) {
            const n0 = RS2.on;
            buy(k);
            if (RS2.on && RS2.on !== n0) {
              F.research.push(k + "@" + waveN);
              break;
            }
          }
      selB = null;
    }
    /* mercenaries at the tavern during a wave */
    const tv = own("tavern");
    if (tv && waveOn && R.g > 400 && t % 30 === 0) {
      selB = tv;
      const n0 = units.filter((u) => u.merc).length;
      buy("merc");
      if (units.filter((u) => u.merc).length > n0 || (tv.mq && tv.mq.length)) F.mercs++;
      selB = null;
    }
    /* King skills during a wave, one every 20 s in turn; a fallen King is summoned again at the castle */
    const K = units.find((u) => u.t === 0 && u.type === "king" && u.hp > 0);
    if (!K && !queue.some((q) => q.type === "king") && R.g >= 500 && t % 30 === 0) {
      selB = CS;
      train("king");
      selB = null;
      F.kings = (F.kings | 0) + 1;
    }
    if (K && waveOn && t % 20 === 0) {
      const n = ["cry", "heal", "iron", "charge", "arms", "rmp"][sk++ % 6];
      try {
        kingSkill(n);
        F.skills[n] = (F.skills[n] || 0) + 1;
      } catch (e) {
        errs.push("skill " + n + " " + String(e).slice(0, 60));
      }
    }
    /* from wave 3: a wall south of the castle with a double gate, a corner tower and stairs; traps in front of it */
    if (!fortDone && waveN >= 3 && !waveOn && R.w >= 250) {
      fortDone = true;
      const y0 = CS.ty + 44 - ((CS.ty + 44) % 4),
        x0 = CS.tx - 16 - ((CS.tx - 16) % 4);
      for (let i = 0; i < 12; i++) build("wall", x0 + i * 4, y0);
      for (let j = 1; j < 4; j++) build("wall", x0, y0 - j * 4);
      for (const q of structs) if (q.type === "wall" && q.t === 0) q.prog = Math.max(q.prog, 1);
      buy("gate2");
      build("gate", x0 + 24, y0 + 1);
      buy("tower1");
      build("tower", x0 + 1, y0 + 1);
      buy("tower");
      buy("gate");
      const w = structs.find((q) => q.type === "wall" && q.t === 0 && q.ty === y0 && q.tx === x0 + 8);
      if (w) {
        selB = w;
        buy("stair");
        selB = null;
      }
      F.forts = {
        walls: structs.filter((q) => q.type === "wall" && q.t === 0).length,
        gate2: structs.filter((q) => q.type === "gate" && q.gl === 4).length,
        tower1: structs.filter((q) => q.type === "tower" && q.sz === 4 && q.t === 0).length,
        stair: structs.filter((q) => q.st).length,
      };
    }
    if (!trapsDone && waveN >= 4 && !waveOn && R.g >= 200 && R.w >= 200) {
      trapsDone = true;
      const y1 = CS.ty + 52;
      ["spike", "tar", "net", "spike", "tar", "net"].forEach((k, i) => build(k, CS.tx - 6 + i * 3, y1));
      F.traps = SPK.size;
    }
    /* reinforce the stone walls once Bastion walls is known */
    if (RS2.done.bastion && t % 60 === 0) {
      const w = structs.find((q) => q.type === "wall" && q.t === 0 && q.tier === 1 && !q.rf && q.prog >= 1);
      if (w && R.s > 300) {
        selB = w;
        buy("reinforce");
        selB = null;
        if (w.rf) F.reinf = (F.reinf | 0) + 1;
      }
    }
    /* what the horde brings */
    F.crowMax = Math.max(F.crowMax, (WLD || []).filter((e) => e[0] === 2).length);
    for (const u of units) {
      if (u.t === 1 && u.zx && !u._seen) {
        u._seen = 1;
        F.zx[u.zx] = (F.zx[u.zx] | 0) + 1;
      }
      if (u.t === 1 && u.boss && !u._bs) {
        u._bs = 1;
        F.boss++;
      }
    }
  };
  /* window.__PROBE: on the first save, find the first tick and the first fields where the loaded game parts from the saved one */
  const digest = () => {
    const D = {
      R: JSON.stringify(RESP.map((r) => [r.g, r.w, r.s, r.f].map((v) => Math.round(v * 100)))),
      SW: SW.n,
      u: [],
    };
    for (const u of units) {
      const o = {};
      for (const k in u) {
        const v = u[k];
        if (v === null || typeof v === "number" || typeof v === "string" || typeof v === "boolean") o[k] = v;
      }
      for (const k of [
        "m",
        "sel",
        "dy",
        "ap",
        "fa",
        "gwr",
        "kwr",
        "lph",
        "mal",
        "mhs",
        "mrk",
        "mt",
        "mty",
        "sr",
        "sv",
        "atk",
        "hurt",
        "_seen",
        "_bs",
        "ver",
        "pfS",
      ])
        delete o[k];
      D.u.push(o);
    }
    return D;
  };
  const probe = async () => {
    const txt = await svPack(),
      s0 = s;
    const A = [];
    for (let i = 0; i < 40; i++) {
      update(0.1);
      A.push(digest());
    }
    await svApply(txt);
    s = s0;
    for (let i = 0; i < 40; i++) {
      update(0.1);
      const B = digest(),
        a = A[i],
        out = [];
      if (a.R !== B.R) out.push(["R", a.R, B.R]);
      if (a.SW !== B.SW) out.push(["SW", a.SW, B.SW]);
      if (a.u.length !== B.u.length) out.push(["n", a.u.length, B.u.length]);
      for (let j = 0; j < Math.min(a.u.length, B.u.length) && out.length < 12; j++)
        for (const k of new Set([...Object.keys(a.u[j]), ...Object.keys(B.u[j])]))
          if (a.u[j][k] !== B.u[j][k] && out.length < 12) out.push([j, a.u[j].type, k, a.u[j][k], B.u[j][k]]);
      if (out.length) {
        console.log("PROBE tick " + i + " wave " + waveN + " " + JSON.stringify(out));
        return;
      }
    }
    console.log("PROBE same for 40 ticks");
  };
  /* a save in mid-game: the loaded game must go on with the same hashes */
  const roundTrip = async () => {
    if (window.__PROBE) return probe();
    try {
      /* the same random draws on both sides (the solo simulation draws from Math.random, here the bot's seeded one) */
      const txt = await svPack(),
        s0 = s;
      for (let i = 0; i < 60; i++) update(0.1);
      const a = mpHash();
      await svApply(txt);
      s = s0;
      for (let i = 0; i < 60; i++) update(0.1);
      const b = mpHash();
      F.saves.push([waveN, String(a) === String(b), Math.round(txt.length / 1024)]);
    } catch (e) {
      F.saves.push([waveN, "err " + String(e).slice(0, 80)]);
    }
  };
  /* real frames: the models of what stands are built and drawn */
  const frames = (n) => {
    renderer.render = RR;
    try {
      for (let i = 0; i < n; i++) {
        CAM.x = CS.x / TS + (i % 3) * 6;
        CAM.z = CS.y / TS + 20;
        render3D(0.05);
        F.frames++;
      }
    } catch (e) {
      F.frameErr.push(String(e).slice(0, 120));
    }
    renderer.render = function () {};
  };
  const snap = () => ({
    hp: Math.round((CS.hp / CS.max) * 100),
    sol: sold().length,
    pea: peas().length,
    b: structs.filter((x) => x.t === 0 && x.prog >= 1).length,
    k: kills,
  });
  const T_END = window.__TEND || 16000;
  const tripAt = new Set([8, 12, 16]);
  let lastTrip = 0,
    lastFrame = 0;
  while (t < T_END && !over) {
    for (let i = 0; i < 20; i++) {
      try {
        update(0.1);
      } catch (e) {
        errs.push(String(e).slice(0, 120));
      }
    }
    t += 2;
    if (t % 120 === 0)
      (window.__TL = window.__TL || []).push([
        t,
        waveN,
        waveOn ? 1 : 0,
        Math.round(waveT),
        SW.n + units.filter((u) => u.t === 1).length,
        R.w | 0,
        R.s | 0,
        R.g | 0,
        peas()
          .map((u) => (u.job || "-") + (u.o ? "o" : "") + (u.carry ? "c" : "") + (u.role || ""))
          .join(" "),
      ]);
    try {
      act();
    } catch (e) {
      errs.push("bot " + String(e).slice(0, 120));
    }
    if (tripAt.has(waveN) && lastTrip !== waveN && waveOn) {
      lastTrip = waveN;
      await roundTrip();
    }
    if (waveN !== lastFrame && waveN % 4 === 0) {
      lastFrame = waveN;
      frames(3);
    }
    if (waveN !== lastW) {
      if (wv) log.push(wv);
      console.log(
        "LONG " +
          JSON.stringify({
            t,
            w: waveN,
            hp: Math.round((CS.hp / CS.max) * 100),
            sol: sold().length,
            pea: peas().length,
            crows: F.crowMax,
            zx: F.zx,
            boss: F.boss,
            saves: F.saves,
            errs: errs.length,
          }),
      );
      wv = { w: waveN, t0: t, start: snap(), minHp: 100, res0: { g: R.g | 0, w: R.w | 0, s: R.s | 0, f: R.f | 0 } };
      lastW = waveN;
    }
    if (wv) {
      wv.minHp = Math.min(wv.minHp, snap().hp);
      if (!waveOn && !wv.end) {
        wv.end = snap();
        wv.dur = t - wv.t0;
      }
    }
  }
  if (wv) log.push(wv);
  const out = {
    seed: SEED,
    t,
    over: !!over,
    waveN,
    plan: pi,
    fin: snap(),
    res: { g: R.g | 0, w: R.w | 0, s: R.s | 0, f: R.f | 0 },
    errs: errs.slice(0, 5),
    tl: window.__TL,
    waves: log.map((w) => [
      w.w,
      w.dur || -1,
      w.start.sol,
      (w.end || {}).sol,
      w.minHp,
      w.start.pea,
      (w.end || {}).pea,
      w.start.b,
      (w.end || {}).b,
    ]),
  };
  out.tl = undefined;
  out.F = F;
  out.types = {};
  for (const u of units) if (u.t === 0 && u.hp > 0) out.types[u.type] = (out.types[u.type] | 0) + 1;
  out.builds = {};
  for (const s of structs) if (s.t === 0 && s.prog >= 1) out.builds[s.type] = (out.builds[s.type] | 0) + 1;
  throw Error("PLAY " + JSON.stringify(out));
};
