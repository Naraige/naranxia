async () => {
  /* the ideas batch of 2026-11-27: scouts and the horde that knows the weak side (#83, #84), the chieftain (#86), the King's round (#87),
     towers on high ground (#89), the wave summary (#94) */
  let s = 53;
  const RR = Math.random;
  Math.random = () => {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
  renderer.render = function () {};
  rollWorld();
  randomSite();
  pickPos = { tx: pickPos.tx, ty: pickPos.ty, ok: true };
  confirmPick();
  waveT = 1e9;
  const chk = (n, v) => window.__test.check(n, !!v);
  for (let i = 0; i < 10; i++) update(1 / 30);
  /* the King's round */
  const k = kingOf(0),
    p = units.find((u) => u.type === "peasant");
  p.x = k.x + TS * 3;
  p.y = k.y;
  update(1 / 30);
  chk("a peasant beside his King works a quarter faster", kingRound(p) === 1.25);
  p.x = k.x + TS * 20;
  update(1 / 30);
  chk("and at his usual pace far from him", kingRound(p) === 1);
  /* high ground */
  const f = { type: "tower", tx: CS.tx + 30, ty: CS.ty, sz: 2, tier: 0 },
    i = f.ty * TW + f.tx,
    h0 = HT[i];
  HT[i] = LAND;
  const r0 = towerReach(f);
  HT[i] = LAND + 4;
  const r4 = towerReach(f);
  HT[i] = LAND + 30;
  const r9 = towerReach(f);
  HT[i] = h0;
  chk("a tower four levels up reaches two tiles further", Math.abs(r4 - r0 - 2 * TS) < 0.01);
  chk("the gain stops at six levels", Math.abs(r9 - r0 - 3 * TS) < 0.01);
  /* scouts: they leave when the sun has burnt the stragglers */
  waveN = 2;
  nextL = [0];
  scRep = 0;
  wavesState.waveOn = false;
  wavesState.burnAt = time - 1;
  waveTick();
  const sc = units.filter((u) => u.sc);
  chk(
    "three scouts leave the portal after the wave",
    sc.length === 3 && sc.every((u) => u.type === "runner" && u.t === 1),
  );
  waveTick();
  chk("far from the castle they have seen nothing", scRep === 0);
  sc[0].x = CS.x + TS * 20;
  sc[0].y = CS.y;
  waveTick();
  chk("one that comes near a castle reports", scRep === 1 && !sc[0].sc && /scout/i.test(hudDisplayState.msgS));
  for (const u of sc) u.hp = 0;
  /* next rest: all three slain on the way */
  for (let n = 0; n < 5; n++) update(1 / 30);
  scRep = 0;
  wavesState.burnAt = time - 1;
  waveTick();
  const sc2 = units.filter((u) => u.sc && u.hp > 0);
  waveTick();
  for (const u of sc2) u.hp = 0;
  waveTick();
  chk("all scouts slain: the horde comes blind", sc2.length === 3 && scRep === 2 && /blind/.test(hudDisplayState.msgS));
  /* the chieftain, and what a wave that knew says */
  scRep = 1;
  waveN = 3;
  waveT = 0;
  wave();
  const ch = units.filter((u) => u.chief && u.hp > 0);
  chk("from wave 4 a chieftain leads the horde", waveN === 4 && ch.length === 1 && ch[0].type === "brute");
  chk("the wave that was scouted says so", /least guarded/.test(hudDisplayState.msgS) && scRep === 0);
  /* the bridge (#75, #76): 12 tiles across on the fortification grid, paved, and a gate closes it */
  const G = islandGate(),
    mid = (G.H + G.R - 30) / 2,
    mx = Math.round(G.cx + G.ex * mid),
    my = Math.round(G.cy + G.ey * mid);
  let wide = 0,
    paved = 0;
  ensureAround(mx, my, 2);
  for (let c = -10; c < 22; c++) {
    const x = G.ex ? mx : G.X0 + c,
      y = G.ex ? G.Y0 + c : my;
    if (islandBridge(x, y) === 1) {
      wide++;
      if (pth[y * TW + x] === 2 && ter[y * TW + x] === 0) paved++;
    }
  }
  chk("the bridge is 12 tiles across, on the grid of the walls", wide === 12 && G.X0 % 4 === 0 && G.Y0 % 4 === 0);
  chk("its deck is paved stone over the sea (" + paved + ")", paved === 12);
  for (const R of RESP) R.w = R.s = R.g = 9000;
  const n0 = structs.length;
  build("gate", G.ex ? mx : G.X0 + 6, G.ex ? G.Y0 + 6 : my);
  const gt = structs[n0];
  chk(
    "a gate can be laid across it",
    structs.length === n0 + 1 && gt.type === "gate" && islandBridge(gt.tx, gt.ty) === 1,
  );
  /* peaceful game (#93): the countdown stands still, no wave comes */
  const wn = waveN;
  wavesState.waveOn = false;
  peace = 1;
  waveT = 3;
  for (let n = 0; n < 200; n++) update(1 / 30);
  chk("in a peaceful game no wave ever comes", waveN === wn && waveT === 3 && !wavesState.waveOn);
  peace = 0;
  /* the King's orders (#116): the soldiers around him follow, then hold where they stand */
  {
    const K = kingOf(0),
      men = [0, 1, 2].map((i) => {
        const u = mkU(0, "knight", K.x + (i + 2) * TS, K.y + TS * 3);
        units.push(u);
        return u;
      });
    roleHooks.rally(1);
    chk(
      "follow me: the soldiers nearby fall in behind the King",
      men.every((u) => u.cap === K && K.sq.includes(u)),
    );
    const p0 = { x: K.x, y: K.y };
    for (let n = 0; n < 260; n++) {
      K.x += TS * 0.04; /* he is led east, a tile and a bit a second */
      K.face = Math.PI / 2;
      update(1 / 30);
    }
    const moved = Math.hypot(K.x - p0.x, K.y - p0.y) / TS,
      far = Math.max(...men.map((u) => Math.hypot(u.x - K.x, u.y - K.y) / TS));
    chk("they march with him (" + moved.toFixed(1) + " tiles, " + far.toFixed(1) + " behind)", moved > 6 && far < 8);
    roleHooks.rally(0);
    chk(
      "hold here: they leave him and hold their ground",
      men.every((u) => !u.cap && u.stn === "hold") && K.sq.every((u) => u.rg),
    );
  }
  /* a tower takes one upgrade (#119), and the squares of the bridgehead make it a fort (#77) */
  {
    res.g = res.w = res.s = 9999;
    const f = freeSite("tower", CS.tx + 30, CS.ty + 4, 14);
    build("tower", f[0], f[1]);
    const tw = structs[structs.length - 1];
    tw.prog = 1;
    const r0 = towerReach(tw),
      g0 = res.g;
    roleHooks.towerUp(tw, 1);
    chk(
      "a tower upgrade is paid and gives 8 tiles of reach",
      tw.up === 1 && res.g === g0 - 80 && Math.abs(towerReach(tw) - r0 - 8 * TS) < 0.01,
    );
    roleHooks.towerUp(tw, 3);
    chk("one upgrade only", tw.up === 1 && res.g === g0 - 80);
    const G = islandGate(),
      fx = G.hx - G.ey * 13,
      fy = G.hy + G.ex * 13,
      ft = { type: "tower", tx: Math.round(fx - 4), ty: Math.round(fy - 4), sz: 8, tier: 0 },
      off = {
        type: "tower",
        tx: ft.tx + 30 * Math.abs(G.ey) - 30 * G.ex,
        ty: ft.ty + 30 * Math.abs(G.ex) - 30 * G.ey,
        sz: 8,
        tier: 0,
      };
    chk("a tower on a square of the bridgehead is a fort", towerFort(ft) && !towerFort(off));
    chk(
      "the square is paved",
      (ensureAround(Math.round(fx), Math.round(fy), 2), pth[Math.round(fy) * TW + Math.round(fx)] === 2),
    );
  }
  /* specialists (#165 to #167, #172): paid once, the crossbowman strikes harder, the healer mends his neighbours */
  {
    res.g = 1000;
    const ar = mkU(0, "archer", CS.x + TS * 60, CS.y + TS * 6),
      bn = mkU(0, "bannerman", CS.x + TS * 60, CS.y + TS * 8),
      kn = mkU(0, "knight", CS.x + TS * 61, CS.y + TS * 8);
    units.push(ar, bn, kn);
    roleHooks.variant(1, [ar.uid]);
    roleHooks.variant(4, [bn.uid]);
    roleHooks.variant(2, [bn.uid]);
    chk("specialists are made for gold, once", ar.vr === 1 && bn.vr === 4 && res.g === 1000 - 30 - 40);
    kn.hp = 50;
    for (let n = 0; n < 60; n++) update(1 / 30);
    chk("a field healer mends the men around him (" + kn.hp.toFixed(0) + ")", kn.hp > 55);
    for (const u of [ar, bn, kn]) units.splice(units.indexOf(u), 1);
  }
  /* the King mends at home (#123), and only there */
  {
    const K = kingOf(0);
    K.x = CS.x + TS * 12;
    K.y = CS.y;
    K.hp = 200;
    K.hurt = 0;
    for (let n = 0; n < 60; n++) update(1 / 30);
    const home = K.hp;
    K.x = CS.x + TS * 40;
    K.hp = 200;
    for (let n = 0; n < 60; n++) update(1 / 30);
    chk(
      "the King mends near his castle (" + home.toFixed(0) + "), not far from it (" + K.hp.toFixed(0) + ")",
      home > 220 && K.hp < 205,
    );
  }
  /* solo (#126): the egg hatches at wave 10 and the dragon flies by itself to the horde */
  {
    chk("no dragon in a solo game before wave 10", !DRG);
    const w0 = waveN;
    waveN = 10;
    for (let i = units.length - 1; i >= 0; i--) if (units[i].t === 1) units.splice(i, 1);
    dragonTick(1 / 30);
    chk("at wave 10 the egg hatches", DRG && DRG.ai === 1 && !roleHooks.rider());
    SW.q.push({ ln: 0, x: CS.tx + 40, y: CS.ty + 10, ph: 65535, left: 30, rate: 600, hp: 500 });
    for (let n = 0; n < 240; n++) update(1 / 30);
    chk(
      "it flies to the horde and breathes on it",
      DRG.fl === 1 && DRG.f === 1 && Math.hypot(DRG.x - CS.x, DRG.y - CS.y) > TS * 15,
    );
    DRG = null;
    waveN = w0;
  }
  /* the legendary sword (#163): a boss fallen, a royal forge, a King of level 3 */
  {
    const K = units.find((u) => u.type === "king" && u.t === 0);
    K.hp = T.king.hp;
    K.x = CS.x;
    K.y = CS.y + TS * 14;
    for (let n = 0; n < 40; n++) update(1 / 30);
    const q0 = K.lq | 0;
    jrn = (jrn || []).concat([[waveN, 1, 0]]);
    for (let n = 0; n < 40; n++) update(1 / 30);
    const q1 = K.lq | 0;
    const f = freeSite("forge", CS.tx + 20, CS.ty + 30, 80);
    build("forge", f[0], f[1]);
    structs.filter((s) => s.type === "forge").pop().prog = 1;
    K.kxp = 70;
    for (let n = 0; n < 80; n++) update(1 / 30);
    chk(
      "the legendary sword: shard, forge, level 3 (" + q0 + " " + q1 + " " + K.lq + ")",
      q0 === 0 && q1 === 1 && K.lq === 3,
    );
  }
  /* patrols (#170): a soldier sent with `pa` walks to the place, comes back to where he stood, and stops at the next order */
  {
    for (let i = units.length - 1; i >= 0; i--) if (units[i].t === 1) units.splice(i, 1);
    units.forEach((u) => (u.sel = false));
    const s = mkU(0, "knight", CS.x - TS * 6, CS.y + TS * 30);
    units.push(s);
    s.sel = true;
    const x0 = s.x,
      bx = s.x + TS * 12;
    order({ x: bx, y: s.y, pa: 1 });
    let far = 0,
      back = 1e9;
    for (let n = 0; n < 900; n++) {
      update(1 / 30);
      if (s.x - x0 > far) far = s.x - x0;
      else if (far > TS * 9 && s.x - x0 < back) back = s.x - x0;
    }
    chk(
      "a patrol walks there and back (" + (far / TS).toFixed(1) + ", " + (back / TS).toFixed(1) + ")",
      !!s.pat && far > TS * 9 && back < TS * 3,
    );
    order({ x: s.x + TS * 2, y: s.y });
    chk("another order ends it", !s.pat);
    s.sel = false;
  }
  /* the stable (#121, #132): the King rides out of combat, a knight is made a rider */
  {
    for (let i = units.length - 1; i >= 0; i--) if (units[i].t === 1) units.splice(i, 1);
    const K = units.find((u) => u.type === "king" && u.t === 0);
    K.hp = T.king.hp;
    K.cd = 0;
    for (let n = 0; n < 200; n++) update(1 / 30);
    const kn = mkU(0, "knight", CS.x + TS * 8, CS.y + TS * 34);
    units.push(kn);
    const g0 = RESP[0].g;
    mpExec({ k: "sv", v: 5, u: [kn.uid] }, true);
    chk("no stable: the King walks and nobody is made a rider", !K.hs && !kn.vr && RESP[0].g === g0);
    const f = freeSite("stable", CS.tx - 20, CS.ty + 34, 80);
    build("stable", f[0], f[1]);
    structs.filter((s) => s.type === "stable").pop().prog = 1;
    RESP[0].g = Math.max(RESP[0].g, 500);
    const g1 = RESP[0].g;
    for (let n = 0; n < 40; n++) update(1 / 30);
    mpExec({ k: "sv", v: 5, u: [kn.uid] }, true);
    chk("with a stable the King rides out of combat", K.hs === 1);
    chk("a knight is made a rider for 60 gold", kn.vr === 5 && kn.hs === 1 && RESP[0].g <= g1 - 60);
    K.hp -= 30;
    update(1 / 30);
    chk("a wound puts the King back on foot", K.hs === 0);
  }
  /* wild animals (#208): a deer runs from a peasant, a knight beside it brings it down for 20 food; a wolf dies under the swords */
  {
    /* an open spot: the buildings raised above stand around here now, and a man set inside one is put out of it (#245) */
    const fsp = freeSite("house", CS.tx + 30, CS.ty + 40, 80),
      px = (fsp[0] + 6) * TS,
      py = (fsp[1] + 6) * TS,
      pe = mkU(0, "peasant", px, py);
    units.push(pe);
    for (const u of units)
      if (u.t === 0 && u.type !== "peasant" && Math.hypot(u.x - px, u.y - py) < TS * 60) {
        /* far away and out of the castle (a man set inside its walls is put out beside it, #245) */
        u.x = px - TS * 90;
        u.y = py;
        u.o = null;
        u.pat = null;
      }
    const dr = [0, px + TS * 3, py, 1, px + TS * 3, py, 0];
    WLD = [dr];
    let fledAt = -1;
    for (let n = 0; n < 60; n++) {
      update(1 / 30);
      if (fledAt < 0 && dr[6] === 1) fledAt = n;
    }
    const fled = fledAt >= 0;
    const kn = mkU(0, "knight", dr[1] + TS, dr[2]);
    units.push(kn);
    const f0 = RESP[0].f || 0;
    for (let n = 0; n < 40; n++) update(1 / 30);
    chk(
      "a deer runs from a peasant, a knight brings it down for 20 food (" +
        JSON.stringify(window.__dbg) +
        fled +
        " " +
        WLD.length +
        " " +
        ((RESP[0].f || 0) - f0) +
        ")",
      fled && !WLD.includes(dr) && (RESP[0].f || 0) >= f0 + 20,
    );
    const wf = [1, kn.x + TS, kn.y, 40, kn.x + TS, kn.y, 0];
    WLD = [wf];
    for (let n = 0; n < 40; n++) update(1 / 30);
    chk("a wolf beside a knight is wounded or dead (" + wf[3] + ")", !WLD.includes(wf) || wf[3] < 40);
  }
  Math.random = RR;
  return JSON.stringify({ ok: true });
};
