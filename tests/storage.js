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
  Math.random = RR;
  return JSON.stringify({ ok: true });
};
