/* Fortified playtest (balance study after v107): the bot of tools/play/long.js, playing like a decent player instead of an average one:
   a square ring of walls around the town (pieces built by the peasants, not handed over), a gate in the middle of each side, big towers
   on the corners and beside the gates, archers garrisoned (towers first, then gates, then walls, nearest the coming lanes first), the melee
   gathered behind the gate of the first lane, research (Masonry then the rest), walls turned to stone and reinforced, spike / tar / net
   traps topped up on every route just outside the ring. The castle CAN fall (no __TOUGH help). It measures, per wave, what the horde
   was and what it cost.
   usage: npm run build; python3 tools/play/longrun.py tools/play/fort.js   (window.__SEED world seed, __WMAX last wave to play, __RG room left around the town, __RINGAT plan step that lays the ring)
   Prints FORT {...} once per wave: w wave, zpk peak bodies on the map, hp lowest castle %, sol soldiers start>end, pea peasants, b town
   buildings start>end, f fortification pieces start>end, gar men garrisoned, inR peak dead inside the ring, cr crows peak, zx special dead
   seen, bs bosses, trap use (spike durability spent, tar / net holds), k kills. Ends with PLAY {...} (it is a probe, not a test). */
async () => {
  const SEED = window.__SEED || 7,
    WMAX = window.__WMAX || 13;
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
  /* the ring: a square on the grid of the fortifications (4 tiles) around what stands once the core of the town is up (the block-built
     buildings are big: a house 12 tiles, a barracks 24), with __RG tiles of room left for the later buildings */
  const g4 = (v) => v - (((v % 4) + 4) % 4);
  let X0 = 0,
    Y0 = 0,
    X1 = 0,
    Y1 = 0,
    ringOn = false,
    mx = 0,
    my = 0,
    WALLQ = [],
    GATES = [],
    TOWERS = [];
  const inRing = (x, y) => ringOn && x > X0 + 3 && x < X1 && y > Y0 + 3 && y < Y1;
  const entry = (L) => {
    const W = ROUTES[L].wps;
    for (const p of W) if (Math.max(Math.abs(p[0] - ctx), Math.abs(p[1] - cty)) < 70) return p;
    return W[W.length - 1];
  };
  const ENT = ROUTES.map((_, L) => entry(L));
  const dEnt = (x, y) => Math.min(...ENT.map((p) => Math.hypot(p[0] - x, p[1] - y)));
  const setRing = () => {
    const M = window.__RG || 12;
    let a = CS.tx,
      b = CS.ty,
      c = CS.tx + 20,
      d = CS.ty + 20;
    for (const q of structs)
      if (q.t === 0 && q.tiles && q.type !== "castle")
        for (const [x, y] of q.tiles) {
          a = Math.min(a, x);
          b = Math.min(b, y);
          c = Math.max(c, x + 1);
          d = Math.max(d, y + 1);
        }
    X0 = g4(a - M);
    Y0 = g4(b - M);
    X1 = g4(c + M + 3);
    Y1 = g4(d + M + 3);
    ringOn = true;
    WALLQ = [];
    for (let x = X0; x <= X1; x += 4) WALLQ.push([x, Y0], [x, Y1]);
    for (let y = Y0 + 4; y < Y1; y += 4) WALLQ.push([X0, y], [X1, y]);
    /* lanes first: the pieces nearest the routes the dead walk are laid first */
    WALLQ.sort((p, q) => dEnt(p[0], p[1]) - dEnt(q[0], q[1]));
    mx = g4((X0 + X1) / 2);
    my = g4((Y0 + Y1) / 2);
    /* gates (rot: 0 along x on the north and south sides, 1 along y on the east and west sides) */
    GATES = [
      [mx, Y0, 0],
      [mx, Y1, 0],
      [X0, my, 1],
      [X1, my, 1],
    ];
    /* big towers (2 x 2 cells): the cursor (a + 4, b + 4) lays the one whose top left cell is (a, b); the corners, then one beside each gate */
    TOWERS = [
      [X0 + 4, Y0 + 4],
      [X1, Y0 + 4],
      [X0 + 4, Y1],
      [X1, Y1],
      [mx - 8, Y0 + 4],
      [mx + 12, Y1],
      [X0 + 4, my + 12],
      [X1, my - 8],
    ];
    F.ring = [X1 - X0, Y1 - Y0, WALLQ.length, waveN];
  };
  const PLAN = window.__PLAN || [
    "house",
    "farm",
    "barracks",
    "academy",
    "house",
    "farm",
    "well",
    "house",
    "market",
    "bakery",
    "house",
    "farm",
    "barracks",
    "house",
    "forge",
    "house",
    "tavern",
    "granary",
    "house",
    "farm",
    "storage",
    "house",
  ];
  const FORT = new Set(["wall", "gate", "tower"]),
    RINGAT = window.__RINGAT || 6;
  const GCAP = { wall: 1, gate: 2, tower: 3 },
    SPIKES = new Set();
  let pi = 0,
    t = 0,
    wq = 0,
    gq = 0,
    tq = 0,
    lastW = waveN,
    sk = 0,
    errs = [];
  const F = {
    placed: [],
    planMiss: 0,
    wallFail: 0,
    gateOk: 0,
    towerOk: 0,
    research: [],
    kings: 0,
    up: 0,
    rf: 0,
    trapsLaid: 0,
  };
  const mine = (u) => u.t === 0;
  const peas = () => units.filter((u) => mine(u) && u.type === "peasant" && u.hp > 0);
  const sold = () => units.filter((u) => mine(u) && u.type !== "peasant" && u.type !== "king" && u.hp > 0);
  const nearest = (k) => {
    let best = null,
      bd = 1e9;
    for (let r = 2; r < 50 && !best; r++)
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
  const has = (c, extra = 0) => Object.entries(c).every(([k, v]) => (R[k] || 0) >= v + extra);
  const idle = () => peas().filter((u) => !u.job && !u.o && !u.carry && !u.shel && !u.role);
  const forts = () => structs.filter((q) => q.t === 0 && FORT.has(q.type) && q.hp > 0);
  const town = () => structs.filter((q) => q.t === 0 && !FORT.has(q.type) && q.prog >= 1 && q.hp > 0);
  const trainAll = () => {
    /* training: peasants to 16 (+1 a wave, 20 at most), then soldiers, archers until the garrisons are full */
    const P = peas().length;
    selB = null;
    if (P < 16 + Math.min(4, waveN) && (R.f || 0) >= 60 && queue.length < 2) train("peasant");
    const S = sold(),
      slots = forts()
        .filter((q) => q.prog >= 1)
        .reduce((a, q) => a + (GCAP[q.type] || 0), 0),
      arch = S.filter((u) => u.type === "archer").length;
    for (const b of structs.filter((x) => x.t === 0 && x.type === "barracks" && x.prog >= 1)) {
      if (queue.filter((q) => q.b === b).length >= (R.g > 600 ? 4 : 2)) continue;
      selB = b;
      /* archers until the garrisons are full (two in three), else melee; the first one affordable of the wished order */
      const mel = ["knight", "spearman", "knight", "dog"][S.length % 4],
        wish =
          arch < Math.max(4, Math.min(slots, 6 + waveN * 2)) && S.length % 3 !== 2
            ? ["archer", mel, "spearman", "dog"]
            : [mel, "archer", "spearman", "dog"],
        ty = wish.find((k) => C[k] && has(C[k], 30));
      if (ty) train(ty);
      selB = null;
    }
  };
  /* the army comes before the walls: wood for walls only above what the next soldiers need while the army is short */
  const wres = () => (sold().length < 8 + waveN * 3 ? 70 : 20);
  const act = () => {
    trainAll();
    /* sites: two builders each, three on the fortifications while no wave is out */
    for (const st of structs)
      if (st.t === 0 && st.prog < 1 && st.type !== "castle") {
        const want = FORT.has(st.type) ? 1 : 2;
        const b = peas().filter(
          (u) => u.job === "b" && u.o && Math.abs(u.o.x - st.x) + Math.abs(u.o.y - st.y) < TS * 6,
        );
        if (b.length < want) {
          /* idle peasants first, then the gatherers of the good the kingdom has most of */
          const rich = { w: R.w | 0, s: (R.s | 0) * 2, g: R.g | 0 },
            jk = { w: "w", s: "s", g: "g" },
            most = Object.keys(rich).sort((p, q) => rich[q] - rich[p]),
            I = idle()
              .concat(...most.map((k) => peas().filter((u) => u.job === jk[k] && !u.carry)))
              .slice(0, want - b.length);
          if (I.length) send(I, st.tx + 1, st.ty + 1);
        }
      }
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
          2: (R.w | 0) * 0.7 + cnt("w") * 60,
          3: (R.s | 0) * (RS.done ? 1.5 : 3) + cnt("s") * 60,
          4: (R.g | 0) * 0.8 + cnt("g") * 60,
        };
        const j = [2, 4, 3].sort((a, b) => need[a] - need[b])[0];
        tgt = nearest(j) || nearest(2);
      }
      if (tgt) send([u], tgt[0], tgt[1]);
    }
    /* every 30 s two gatherers move from the good in plenty to the one that runs short (gold for the army, wood for the walls, stone) */
    if (t % 30 === 0) {
      const lvl = { w: (R.w | 0) / 1.5, g: R.g | 0, s: (R.s | 0) * (RS.done ? 1 : 2) },
        ks = Object.keys(lvl).sort((p, q) => lvl[p] - lvl[q]),
        lo = ks[0],
        hi = ks[2];
      if (lvl[hi] > 250 && lvl[lo] < lvl[hi] / 3) {
        const tgt = nearest({ w: 2, s: 3, g: 4 }[lo]);
        const M = peas()
          .filter((u) => u.job === hi && !u.carry)
          .slice(0, 2);
        if (tgt && M.length) send(M, tgt[0], tgt[1]);
      }
    }
    const sites = structs.filter((x) => x.t === 0 && x.prog < 1 && x.type !== "castle");
    /* the ring once the first three buildings stand: up to five pieces on the ground at a time */
    const fsites = sites.filter((x) => FORT.has(x.type)).length;
    if (!ringOn && (pi >= RINGAT || waveN >= 3)) setRing();
    if (ringOn && fsites < 5) {
      for (let n = 0; n < 5 - fsites && wq < WALLQ.length && has(C.wall, wres()); n++) {
        const [x, y] = WALLQ[wq++],
          n0 = structs.length;
        build("wall", x, y);
        if (structs.length === n0) F.wallFail++;
      }
      if (wq >= WALLQ.length && gq < GATES.length && has(C.gate, wres())) {
        const [x, y, r] = GATES[gq++],
          r0 = constructionState.buildRot,
          n0 = structs.length;
        constructionState.buildRot = r;
        build("gate", x + (r ? 0 : 2), y + (r ? 2 : 0));
        constructionState.buildRot = r0;
        if (
          structs.length !== n0 ||
          forts().some((q) => q.type === "gate" && Math.abs(q.tx - x) < 8 && Math.abs(q.ty - y) < 8)
        )
          F.gateOk++;
      }
      if (gq >= GATES.length && tq < TOWERS.length && has(C.tower, wres())) {
        const [x, y] = TOWERS[tq++],
          k0 = forts().filter((q) => q.type === "tower").length;
        build("tower", x, y);
        if (forts().filter((q) => q.type === "tower").length > k0) F.towerOk++;
      }
    }
    /* the next town building, inside the ring */
    const pending = sites.some((x) => !FORT.has(x.type));
    /* a fallen barracks is built again before anything else */
    const noBar = !structs.some((x) => x.t === 0 && x.type === "barracks" && x.hp > 0);
    if (noBar && pi > 2 && PLAN[pi] !== "barracks") {
      PLAN.splice(pi, 0, "barracks");
      F.rebar = (F.rebar | 0) + 1;
    }
    if (pi < PLAN.length && !pending) {
      const ty = PLAN[pi],
        c = C[ty] || {};
      if (has(c)) {
        /* before the ring: around the castle as tools/play/long.js does; after it: a free site inside the walls */
        const z = BSZ[ty] || 2;
        let done = false;
        if (!ringOn) {
          const ring = 16 + (pi % 3) * 6,
            a = pi * 2.1;
          const f = freeSite(ty, Math.round(ctx + Math.cos(a) * ring), Math.round(cty + Math.sin(a) * ring), 40);
          if (f) {
            const n0 = structs.length;
            build(ty, f[0], f[1]);
            done = structs.length > n0;
          }
        }
        for (let k = 0; k < 24 && !done && ringOn; k++) {
          const a = pi * 2.1 + k * 0.9,
            hx = (X1 - X0) / 2 - z - 4,
            hy = (Y1 - Y0) / 2 - z - 4,
            fr = 0.45 + (k % 4) * 0.15;
          const f = freeSite(
            ty,
            Math.round((X0 + X1) / 2 + Math.cos(a) * hx * fr - z / 2),
            Math.round((Y0 + Y1) / 2 + Math.sin(a) * hy * fr - z / 2),
            6,
          );
          if (f && inRing(f[0] - 1, f[1] - 1) && inRing(f[0] + z + 1, f[1] + z + 1)) {
            const n0 = structs.length;
            build(ty, f[0], f[1]);
            done = structs.length > n0;
          }
        }
        if (done) F.placed.push(ty + "@" + waveN);
        if (done || ++F.planMiss % 40 === 0) pi++;
      }
    }
    extras();
  };
  const own = (ty) => structs.find((x) => x.t === 0 && x.type === ty && x.prog >= 1 && x.hp > 0);
  const garrisonAll = () => {
    const A = sold().filter((u) => u.type === "archer" && !u.gar && !u.goG);
    if (!A.length) return;
    const lanes = (nextL || []).map((L) => ENT[L]).filter(Boolean),
      dl = (q) => (lanes.length ? Math.min(...lanes.map((p) => Math.hypot(p[0] - q.tx, p[1] - q.ty))) : 0),
      pri = { tower: 0, gate: 1, wall: 2 };
    const G = forts()
      .filter((q) => q.prog >= 1 && (q.garr || []).length < GCAP[q.type] && !q.tmpT)
      .sort((a, b) => pri[a.type] - pri[b.type] || dl(a) - dl(b));
    for (const q of G) {
      if (!A.length) break;
      const room = GCAP[q.type] - (q.garr || []).length - units.filter((v) => v.goG === q).length;
      if (room <= 0) continue;
      const L = A.splice(0, room);
      send(L, q.tiles[0][0], q.tiles[0][1]);
    }
  };
  const TRAPS = ["spike", "tar", "net"];
  const trapAll = () => {
    /* keep three traps on every route, four to ten tiles outside the ring */
    for (const W of ROUTES.map((r) => r.wps)) {
      const out = (p, m) => p[0] < X0 - m || p[0] > X1 + 4 + m || p[1] < Y0 - m || p[1] > Y1 + 4 + m;
      const k = W.findIndex((p) => !out(p, 12) && out(p, 3));
      if (k < 0) continue;
      for (let i = 0; i < 3; i++) {
        const p = W[Math.min(W.length - 1, k + i)],
          tx = Math.floor(p[0]),
          ty = Math.floor(p[1]),
          key = ty * TW + tx;
        if (SPK.has(key)) continue;
        const c = C[TRAPS[i]];
        if (!has(c, 60)) return;
        build(TRAPS[i], tx, ty);
        if (SPK.has(key)) {
          F.trapsLaid++;
          if (i === 0) SPIKES.add(key);
        }
      }
    }
  };
  const extras = () => {
    const ac = own("academy");
    /* research once the army is fit for the next wave (it costs gold the soldiers need) */
    if (ac && !RS2.on && (sold().length >= 6 + waveN * 2 || R.g > 500)) {
      selB = ac;
      if (!RS.done && !RS.on && R.s >= 200 && R.w >= 100) buy("upgrade");
      else if (RS.done)
        for (const k of [
          "drill",
          "fletch",
          "bastion",
          "iron",
          "tools",
          "oil",
          "plate",
          "logi",
          "fire",
          "steel",
          "mail",
          "era",
        ])
          if (!RS2.done[k]) {
            buy(k);
            if (RS2.on) {
              F.research.push(k + "@" + waveN);
            }
            break;
          }
      selB = null;
    }
    const K = units.find((u) => u.t === 0 && u.type === "king" && u.hp > 0);
    if (!K && !queue.some((q) => q.type === "king") && R.g >= 500 && t % 30 === 0) {
      selB = CS;
      train("king");
      selB = null;
      F.kings++;
    }
    if (K && waveOn && t % 20 === 0) {
      try {
        kingSkill(["cry", "heal", "iron", "charge", "arms"][sk++ % 5]);
      } catch (e) {
        errs.push("skill " + String(e).slice(0, 60));
      }
    }
    if (t % 10 === 0) garrisonAll();
    /* fallen pieces of the ring are laid again between the waves */
    if (ringOn && wq >= WALLQ.length && !waveOn && t % 20 === 0)
      for (const [x, y] of WALLQ) {
        if (!has(C.wall, wres())) break;
        let o = false;
        for (let j = 0; j < 4 && !o; j++) for (let i = 0; i < 4 && !o; i++) o = occ.has((y + j) * TW + x + i);
        if (o) continue;
        const n0 = structs.length;
        build("wall", x, y);
        if (structs.length > n0) F.relaid = (F.relaid | 0) + 1;
      }
    if (!waveOn && t % 20 === 0 && ringOn && wq >= WALLQ.length) trapAll();
    /* stone: towers and gates first, then the walls nearest the lanes; reinforced once Bastion walls is known */
    if (RS.done && !waveOn && t % 6 === 0) {
      const pri = { tower: 0, gate: 1, wall: 2 };
      const q = forts()
        .filter((q) => q.prog >= 1 && q.tier === 0)
        .sort((a, b) => pri[a.type] - pri[b.type] || dEnt(a.tx, a.ty) - dEnt(b.tx, b.ty))[0];
      if (q && R.s >= 60 + ((UPC && UPC[q.type] && UPC[q.type].s) || 30)) {
        build("upgrade", q.tiles[0][0], q.tiles[0][1]);
        if (q.tier === 1) F.up++;
      }
    }
    if (RS2.done.bastion && !waveOn && t % 10 === 0 && R.s > 250) {
      const w = forts().find((q) => q.tier === 1 && !q.rf && q.prog >= 1);
      if (w) {
        build("reinforce", w.tx, w.ty);
        if (w.rf) F.rf++;
      }
    }
    /* the melee waits behind the gate nearest the first lane at the start of a wave */
    if (waveOn && wv && !wv.mel && nextL && nextL.length) {
      wv.mel = 1;
      const e = ENT[nextL[0]] || [ctx, cty],
        dd = Math.max(1, Math.hypot(e[0] - ctx, e[1] - cty)),
        gx = Math.round(ctx + ((e[0] - ctx) * 30) / dd),
        gy = Math.round(cty + ((e[1] - cty) * 30) / dd);
      send(
        sold().filter((u) => u.type !== "archer" && !u.gar),
        ringOn ? Math.max(X0 + 6, Math.min(X1 - 3, gx)) : gx,
        ringOn ? Math.max(Y0 + 6, Math.min(Y1 - 3, gy)) : gy,
      );
    }
  };
  const snap = () => ({
    hp: Math.round((CS.hp / CS.max) * 100),
    sol: sold().length,
    pea: peas().length,
    b: town().length,
    f: forts().filter((q) => q.prog >= 1).length,
    k: kills,
  });
  const trapState = () => {
    let sp = 0;
    for (const i of SPIKES) sp += SPK.get(i) || 0;
    return sp;
  };
  const OUT = [];
  let wv = null;
  const T_END = window.__TEND || 20000;
  while (t < T_END && !over && waveN <= WMAX) {
    const sp0 = trapState();
    for (let i = 0; i < 20; i++) {
      try {
        update(0.1);
      } catch (e) {
        errs.push(String(e).slice(0, 120));
      }
    }
    t += 2;
    if (t % 300 === 0)
      console.log(
        "TICK " +
          JSON.stringify([t, waveN, pi, wq, F.ring, R.w | 0, R.g | 0, R.s | 0, R.f | 0, sold().length, peas().length]),
      );
    try {
      act();
    } catch (e) {
      errs.push("bot " + String(e).slice(0, 120));
    }
    if (waveN !== lastW) {
      if (wv) OUT.push(wv);
      if (wv) console.log("FORT " + JSON.stringify(wv));
      /* holes in the ring: tiles of the wall band the dead can walk on (ramps, steep ground where no piece stands, a fallen piece) */
      let gaps = 0;
      if (ringOn) {
        const open = (x, y) => !solidFor(x, y, true);
        for (let x = X0; x < X1 + 4; x++)
          for (const y0 of [Y0, Y1]) {
            let o = 0;
            for (let j = 0; j < 4; j++) if (open(x, y0 + j)) o++;
            if (o === 4) gaps++;
          }
        for (let y = Y0 + 4; y < Y1; y++)
          for (const x0 of [X0, X1]) {
            let o = 0;
            for (let j = 0; j < 4; j++) if (open(x0 + j, y)) o++;
            if (o === 4) gaps++;
          }
      }
      wv = {
        gaps,
        w: waveN,
        t0: t,
        lanes: (nextL || []).length,
        zpk: 0,
        hp: 100,
        s0: snap(),
        gar: 0,
        inR: 0,
        cr: 0,
        zx: {},
        bs: 0,
        spk: 0,
        tar: 0,
        net: 0,
        lostF: 0,
      };
      lastW = waveN;
    }
    if (wv) {
      const sn = snap();
      wv.hp = Math.min(wv.hp, sn.hp);
      const Z = units.filter((u) => u.t === 1 && u.hp > 0 && u.lane >= 0);
      wv.zpk = Math.max(wv.zpk, SW.n + Z.length);
      let inr = Z.filter((u) => inRing(u.x / TS, u.y / TS)).length;
      for (let i = 0; i < SW.n; i += 7) if (SW.hp[i] > 0 && inRing(SW.x[i] / TS, SW.y[i] / TS)) inr += 7;
      wv.inR = Math.max(wv.inR, inr);
      wv.gar = Math.max(wv.gar, sold().filter((u) => u.gar).length);
      wv.cr = Math.max(wv.cr, (WLD || []).filter((e) => e[0] === 2).length);
      for (const u of Z) {
        if (u.zx && !u._seen) {
          u._seen = 1;
          wv.zx[u.zx] = (wv.zx[u.zx] | 0) + 1;
        }
        if (u.boss && !u._bs) {
          u._bs = 1;
          wv.bs++;
        }
        if (u.tarT > time && !u._tr) {
          u._tr = 1;
          wv.tar++;
        }
        if (u.netT > time && !u._nt) {
          u._nt = 1;
          wv.net++;
        }
      }
      wv.spk += Math.max(0, sp0 - trapState());
      if (!waveOn && !wv.s1 && t - wv.t0 > 10) {
        wv.s1 = snap();
        wv.dur = t - wv.t0;
      }
    }
  }
  if (wv) {
    wv.s1 = wv.s1 || snap();
    OUT.push(wv);
    console.log("FORT " + JSON.stringify(wv));
  }
  const out = {
    seed: SEED,
    t,
    over: !!over,
    waveN,
    plan: pi,
    ring: [X0, Y0, X1, Y1, WALLQ.length],
    F,
    res: { g: R.g | 0, w: R.w | 0, s: R.s | 0, f: R.f | 0 },
    errs: errs.slice(0, 5),
    nerr: errs.length,
    types: {},
    builds: {},
    rows: OUT.map((w) => [
      w.w,
      w.dur || -1,
      w.zpk,
      w.hp,
      w.s0.sol + ">" + (w.s1 || {}).sol,
      w.s0.b + ">" + (w.s1 || {}).b,
      w.s0.f + ">" + (w.s1 || {}).f,
      w.gar,
      w.inR,
    ]),
  };
  for (const u of units) if (u.t === 0 && u.hp > 0) out.types[u.type] = (out.types[u.type] | 0) + 1;
  for (const q of structs) if (q.t === 0 && q.prog >= 1) out.builds[q.type] = (out.builds[q.type] | 0) + 1;
  throw Error("PLAY " + JSON.stringify(out));
};
