async () => {
  //@PRELUDE
  site(
    ["house", "farm", "farm", "well", "bakery", "farm", "house", "storage", "granary", "mill", "house", "tavern"],
    9,
  );
  explore(30);
  waveN = 8;
  settle(20);
  grown("market");
  calm(120);
  hideUI();
  look(CX - 2, CY + 5, 60, 0.9, 0.9);
  await quiet(8000);
  noToast();
  clean();
  render3D(0.05);
  Math.random = RR;
  return seasonIdx() + "/" + wxLabel();
};
