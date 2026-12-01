kingViewState.want = false;
kingViewState.on = false;
const site = (types, r0) =>
  types.forEach((t, i) => {
    const a = i * 2.39996,
      r = r0 + i * 0.9;
    const f = freeSite(t, Math.round(CS.tx + 2 + Math.cos(a) * r), Math.round(CS.ty + 2 + Math.sin(a) * r), 40);
    if (!f) return;
    build(t, f[0], f[1]);
    const st = structs.filter((x) => x.type === t).pop();
    if (st) {
      st.prog = 1;
      st.hp = st.max;
    }
  });
const hideUI = () => {
  for (const R of RESP) {
    R.g = 860;
    R.w = 640;
    R.s = 470;
    R.f = 320;
  }
  selB = null;
  questPanelState.log = false;
  QST.on = 0;
};
const clean = () => {
  const f = () => {
    try {
      bannerT = 0;
    } catch (e) {}
    try {
      EVS.cur = null;
    } catch (e) {}
    for (const s of structs) s.hp = s.max;
    for (const u of units) if (u.t !== 1 && u.hp > 0) u.hp = Math.max(u.hp, 1);
  };
  f();
  setInterval(f, 30);
};
