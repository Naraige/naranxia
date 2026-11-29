async () => {
  /* a peasant with a load beside a storage puts it down there (v104: the storage is 16 tiles wide and nobody reached its middle,
     so nothing was ever put down at one, #226) */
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
  for (const R of RESP) {
    R.w = 500;
    R.s = 500;
    R.g = 500;
  }
  const fs = freeSite("storage", CS.tx + 50, CS.ty + 10, 80);
  build("storage", fs[0], fs[1]);
  const st = structs.filter((q) => q.type === "storage").pop();
  st.prog = 1;
  fdDirty = true;
  for (let n = 0; n < 30; n++) update(1 / 30);
  const pe = mkU(0, "peasant", st.x, st.y + TS * (st.sz / 2 + 4));
  units.push(pe);
  pe.carry = true;
  pe.cj = "w";
  pe.job = "w";
  const w0 = RESP[0].w;
  let got = -1;
  for (let n = 0; n < 600 && got < 0; n++) {
    update(1 / 30);
    if (!pe.carry) got = Math.hypot(pe.x - st.x, pe.y - st.y) / TS;
  }
  chk(
    "the load is put down beside the storage (" + got.toFixed(1) + " tiles from its middle)",
    got > 0 && got < st.sz / 2 + 2,
  );
  chk("and the wood is counted", RESP[0].w > w0);
  /* roads follow a turned castle (#232): the road of a house starts again from the new door, the old one is taken up */
  {
    const c = CS,
      DIR = [
        [0, 1],
        [1, 0],
        [0, -1],
        [-1, 0],
      ],
      front = (r) => {
        const [dx, dy] = DIR[r & 3],
          z = c.sz,
          a = 10;
        return dy ? [c.tx + a, dy > 0 ? c.ty + z + 1 : c.ty - 2] : [dx > 0 ? c.tx + z + 1 : c.tx - 2, c.ty + a];
      };
    const hs = structs.filter((q) => q.type === "storage" || q.type === "house");
    for (let n = 0; n < 60; n++) update(1 / 30);
    const r0 = c.rot & 3,
      f0 = front(r0),
      paved0 = pth[f0[1] * TW + f0[0]] > 0;
    let turned = false;
    for (let k = 0; k < 3 && !turned; k++) {
      build("rotate", c.tx + 5, c.ty + 5);
      turned = (c.rot & 3) !== r0;
    }
    for (let n = 0; n < 90; n++) update(1 / 30);
    const f1 = front(c.rot & 3);
    chk(
      "a turned castle: the road leaves from its new door, not the old one (" +
        [paved0, turned, pth[f1[1] * TW + f1[0]], pth[f0[1] * TW + f0[0]]] +
        ")",
      paved0 && turned && pth[f1[1] * TW + f1[0]] > 0 && !pth[f0[1] * TW + f0[0]] && hs.every((q) => q.lnk),
    );
  }
  /* the forester plants (#235: a hut 16 tiles wide had all its planting ground under its own walls) */
  {
    const ff = freeSite("forester", CS.tx - 40, CS.ty + 10, 80);
    build("forester", ff[0], ff[1]);
    structs.filter((q) => q.type === "forester").pop().prog = 1;
    fdDirty = true;
    for (const u of units)
      if (u.type === "peasant") {
        u.job = null;
        u.o = null;
        u.carry = false;
      }
    const n0 = SAPL.size;
    for (let n = 0; n < 30 * 60; n++) update(1 / 30);
    chk("the forester plants trees (" + (SAPL.size - n0) + " in a minute)", SAPL.size - n0 >= 3);
  }
  /* nobody stays inside a building (#245): a knight set down in the middle of the storage is out within two seconds */
  {
    const kn = mkU(0, "knight", st.x, st.y);
    units.push(kn);
    for (let n = 0; n < 60; n++) update(1 / 30);
    chk("a man inside a building is set outside it", !occ.has(Math.floor(kn.y / TS) * TW + Math.floor(kn.x / TS)));
    units.splice(units.indexOf(kn), 1);
  }
  Math.random = RR;
  return JSON.stringify({ ok: true });
};
