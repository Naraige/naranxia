async () => {
  //@PRELUDE
  site(
    [
      "house",
      "farm",
      "house",
      "storage",
      "market",
      "tavern",
      "forge",
      "granary",
      "house",
      "fountain",
      "barracks",
      "farm",
    ],
    9,
  );
  army(["knight", "archer", "knight", "archer", "spearman", "spearman"], -3, 5, 3);
  explore(30);
  waveN = 12;
  settle(20);
  grown("market");
  calm(100);
  hideUI();
  look(CX + 2, CY + 5, 60, 0.9, -0.5);
  await quiet(8000);
  noToast();
  clean();
  render3D(0.05);
  Math.random = RR;
  return seasonIdx() + "/" + wxLabel();
};
