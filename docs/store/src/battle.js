async () => {
  //@PRELUDE
  site(["house", "farm", "storage", "barracks", "tavern", "house", "forge", "farm"], 9);
  put(["tower", "tower", "tower", "tower"]);
  army(["knight", "archer", "spearman", "knight", "archer", "spearman", "knight", "archer"], -4, 3, 6);
  explore(30);
  settle(10);
  hideUI();
  /* a daylight fight for the effects (v109): cannon balls, catapult stones, fire arrows, blows and blasts in a loop */
  const X = cast.x + 8 * TS,
    Y = cast.y + 9 * TS;
  setInterval(() => {
    const r = Math.random,
      fx = window.fx;
    if (fx.length > 160) fx.splice(0, 40);
    fx.push({
      k: "cball",
      x1: X - 9 * TS,
      y1: Y - 4 * TS,
      x2: X + (r() * 8 - 4) * TS,
      y2: Y + r() * 4 * TS,
      h0: 3,
      t: 1.1,
      T: 1.1,
    });
    fx.push({
      k: "rock",
      x1: X + 10 * TS,
      y1: Y - 6 * TS,
      x2: X + (r() * 6 - 3) * TS,
      y2: Y + 2 * TS,
      h0: 4,
      t: 1.6,
      T: 1.6,
    });
    for (let i = 0; i < 4; i++)
      fx.push({
        a: 1,
        arc: 1,
        f: i % 2,
        x1: X + (i - 2) * 2 * TS,
        y1: Y - 8 * TS,
        x2: X + (r() * 10 - 5) * TS,
        y2: Y + r() * 5 * TS,
        t: 0.9,
        T: 0.9,
      });
    for (let i = 0; i < 5; i++) fx.push({ x2: X + (r() * 10 - 5) * TS, y2: Y + r() * 5 * TS, t: r() * 0.3, T: 0.3 });
    vflash(X + (r() * 8 - 4) * TS, Y + r() * 4 * TS, 1.2, 2.2, [1, 0.6, 0.25], 0.6, true);
  }, 350);
  clean();
  settle(4);
  look(CX + 8, CY + 10, 30, 0.9, 0.0);
  await quiet(4000);
  noToast();
  render3D(0.05);
  Math.random = RR;
  return JSON.stringify({ fx: window.fx.length });
};
