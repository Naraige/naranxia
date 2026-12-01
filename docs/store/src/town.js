async () => {
  //@PRELUDE
  site(
    [
      "house",
      "farm",
      "house",
      "well",
      "bakery",
      "farm",
      "storage",
      "market",
      "tavern",
      "forge",
      "granary",
      "house",
      "academy",
      "fountain",
      "barracks",
      "house",
      "farm",
      "mill",
    ],
    9,
  );
  army(["knight", "archer", "spearman", "knight", "archer", "spearman"], -3, 5, 3);
  explore(30);
  settle(20);
  grown("market");
  calm(110);
  hideUI();
  look(CX, CY + 6, 75, 1.0, 0.4);
  await quiet(6000);
  noToast();
  clean();
  render3D(0.05);
  Math.random = RR;
  return structs.length + " structs";
};
