# 037 welcome quest, daily chest, starter coins, touch hints (100-player sim, points 1-3)
- NaranxiaProfile: new profile 150 coins; daily = {d, s}; intro bitmask (1 altar, 2 try, 4 portal; 15 done, +100 coins once);
  old saved profiles without intro count as done; view adds daily, intro, day (server's day number). Ops "daily", "intro"
  (routed by NaranxiaServer HOPS and NaranxiaBastion).
- NaranxiaLobby chunk DailyChest at (20,-22) across from the King's dais: plinth, plank chest, lid, latch, gold corners, part DailyChest.
- NaranxiaWelcome (new LocalScript, NEW.json): welcome card (ticks), chest sparkle while available, action button by the chest
  (E / tap, shows tomorrow when taken). Portal step sent when InGame turns true; altar step from NaranxiaLobbyUI open(); try step from
  NaranxiaUnitMesh tryUi().
- NaranxiaKids: touch hints (stick, tap the sign, attack/ability buttons; no Tab-mouse hint).
- Action buttons raised to 178 px from the bottom (clear of the "Walk into the portal" line).
- Verified in Studio Play: coins 150 -> chest +50 (day 1) -> intro altar ticked -> all three +100 = 300, card hides; chest button
  shows "opens again tomorrow" after the claim.
