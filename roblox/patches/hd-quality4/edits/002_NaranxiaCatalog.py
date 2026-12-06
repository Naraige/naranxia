SCRIPT = 'NaranxiaCatalog'
WHY = 'Two item texts said "your kingdom" (a hero has colours, not a kingdom). The achievements the heroes\' game keeps (the server still gives the RTS ones when the steward builds a house: those are not shown any more). One list for the title\'s Statistics and for the toasts.'
TEST = 'Title > Statistics lists 12 achievements about waves, zombies, bosses and chests; no "Build a house".'
EDITS = [
 ('"A tall plume in your kingdom\'s colour."', '"A tall plume in your colours."'),
 ('"Half a cape in your kingdom\'s colour."', '"Half a cape in your colours."'),
 ('\treturn true, "ok"\nend\n\nreturn M',
  '\treturn true, "ok"\nend\n\n'
  '-- hd-quality4: the achievements a hero can earn (ids and names are the server\'s ACHD; the words are the heroes\' game\'s).\n'
  '-- { id, name, what to do, difficulty 1..4 }. Everyone on the server earns them together.\n'
  'M.ACHIEVEMENTS = {\n'
  '\t{ "w1", "Survivor", "Hold your first wave", 1 }, { "k1", "Monster Hunter", "Slay a zombie", 1 },\n'
  '\t{ "w5", "Night Watch", "Hold 5 waves", 2 }, { "k100", "Zombie Slayer", "Slay 100 zombies together", 2 },\n'
  '\t{ "boss", "Boss Breaker", "Beat a wave boss", 2 }, { "chest", "Treasure Hunter", "Open a chest", 2 },\n'
  '\t{ "w10", "Monsters Hunted", "Hold 10 waves", 3 }, { "k500", "The End?", "Slay 500 zombies together", 3 },\n'
  '\t{ "w20", "Unbreakable", "Hold 20 waves", 4 }, { "w30", "Last Bastion", "Hold 30 waves", 4 },\n'
  '\t{ "k2000", "Bane of the Dead", "Slay 2000 zombies together", 4 }, { "col", "Giant Slayer", "Beat the Colossus", 4 },\n'
  '}\n'
  '-- by name, for the toast (the server sends the name)\n'
  'M.ACH_BY_NAME = {}\n'
  'for i = 1, #M.ACHIEVEMENTS do\n'
  '\tM.ACH_BY_NAME[M.ACHIEVEMENTS[i][2]] = M.ACHIEVEMENTS[i]\n'
  'end\n\n'
  'return M'),
]
