/* Playtest bot (#251): plays a solo game headless like an average player and reports each wave.
   usage: python3 tools/run.py tools/play/bot.js - 1280 720 1    (after npm run build; ~5 to 15 min for 45 game minutes)
   window.__SEED (world seed), __PLAN (build order), __CALL=1 (calls each wave early once the army is ready), __TEND (game seconds).
   Prints PLAY {...}: waves = [wave, seconds, soldiers at start, at end, lowest castle %, peasants start, end, buildings start, end],
   tl = every 2 min [t, wave, raid on, wave timer, zombies, wood, stone, gold, jobs of the peasants]. It is a probe, not a test. */
async () => {
  const SEED = window.__SEED || 7;
  let s = SEED;
  Math.random = () => {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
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
    "house",
    "tower",
    "farm",
    "house",
    "tower",
    "house",
    "barracks",
    "tower",
    "house",
    "farm",
    "tower",
    "house",
  ];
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
    if (window.__CALL && !waveOn && waveT > 60 && sold().length >= 6 + waveN * 2) {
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
      const ty = ["knight", "archer", "spearman", "archer"][sold().length % 4];
      const c = C[ty];
      if (Object.entries(c).every(([k, v]) => (R[k] || 0) >= v + (k === "f" ? 30 : 0))) train(ty);
      selB = null;
    }
  };
  const snap = () => ({
    hp: Math.round((CS.hp / CS.max) * 100),
    sol: sold().length,
    pea: peas().length,
    b: structs.filter((x) => x.t === 0 && x.prog >= 1).length,
    k: kills,
  });
  const T_END = window.__TEND || 2800;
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
    if (waveN !== lastW) {
      if (wv) log.push(wv);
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
  out.costs = { forester: C.forester, storage: C.storage, sawmill: C.sawmill };
  out.wt = peas().filter((u) => u.job === "w").length;
  throw Error("PLAY " + JSON.stringify(out));
};
