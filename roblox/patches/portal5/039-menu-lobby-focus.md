# 039 menu and lobby, 100-player sim focused (points 1-5)
1. ONEGUIDE (NaranxiaKids): "Portal this way!" only while the hero is in the yard (|x - portal| < 46), never in passages/halls/rooms.
2. TITLESTRIP (NaranxiaWelcome): over the menu's Play button: coins, account level (min 1), "Daily chest ready", "Welcome quest n / 3"
   (else "Walk into the portal to defend the castle"); AbsolutePosition + GuiInset (it is counted under the top bar).
3. TRYCAM: NaranxiaUnitMesh sets lp attribute TryCam (front three-quarter view of the hero) after 0.7 s standing by a Wardrobe
   mannequin, clears it otherwise; NaranxiaKing eases its final camera to it (smoothstep, in 0.6 s, back in 0.4 s). Controls keep the
   old yaw. Not verified end to end in Studio (the hero's box follows the local walk, not drivable from the test bridge).
4. ALTARROOM (NaranxiaLobbyUI): each altar marker says "its room: west gate" / "east gate"; prompt moved 10 px down, marker 160 tall.
5. GATEPLAQUES (NaranxiaLobby): over each side gate's yard face (x = +-47.7, y 19.6, arch at 16): "ARMOURY - WARDROBE" /
   "SKILL WHEEL - PASS", "the rooms behind this gate".
+ Ivy pieces no longer hang inside the side gates' openings (|z| < 10).
- Verified in Studio Play: strip over Play (150 coins, Daily chest ready, Welcome quest 0 / 3); west plaque.
- Note: ServerStorage.NaranxiaBackup_pre6_0159 holds an old NaranxiaLobby; a by-name search found it once, restored at once.
