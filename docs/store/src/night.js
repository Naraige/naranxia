async () => {
  //@PRELUDE
  site(["house", "farm", "storage", "barracks", "tavern", "house", "forge", "farm"], 9);
  put(["tower", "tower", "tower", "tower"]);
  army(
    [
      "knight",
      "archer",
      "spearman",
      "knight",
      "archer",
      "spearman",
      "knight",
      "archer",
      "knight",
      "archer",
      "spearman",
      "spearman",
    ],
    -4,
    3,
    6,
  );
  explore(30);
  settle(10);
  grown("market");
  hideUI();
  startWave(7);
  let k = 0;
  for (let i = 0; i < SW.n && i < 260; i++) {
    SW.x[i] = cast.x + (((i * 37) % 23) - 11) * TS;
    SW.y[i] = cast.y + (9 + ((i * 53) % 6)) * TS;
  }
  for (const u of units)
    if (u.t === 1 && (k < 80 || u.boss)) {
      const a = k++;
      u.x = cast.x + (((a * 37) % 19) - 9) * TS;
      u.y = cast.y + (8 + ((a * 53) % 5)) * TS;
    }
  clean();
  settle(4);
  look(CX, CY + 6, 42, 0.95, 0.0);
  await quiet(14000);
  noToast();
  clean();
  render3D(0.05);
  Math.random = RR;
  return JSON.stringify({
    z: units.filter((u) => u.t === 1).length,
    boss: !!units.find((u) => u.boss),
    nightK: +nightK.toFixed(2),
  });
};
