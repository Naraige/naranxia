SCRIPT = 'NaranxiaHeroKit'
WHY = 'Numbers only (no movement, no replication): the hero life factor and the respawn rule are read from NaranxiaClasses, where the screens read them too (they were typed here, in NaranxiaBastion and in the comments of three screens).'
TEST = 'A level 1 Knight: 325 on the life bar and 325 in the Armoury. Fall at wave 4: "Back in 5".'
EDITS = [
 ('local HP_K = 2.5 -- KIDS (was 1)', 'local HP_K = C.HERO_LIFE or 2.5 -- KIDS (was 1; hd-quality4: the number lives in NaranxiaClasses)'),
 ('\tlocal t = math.min(12, 3 + 0.5 * A.wave()) * K.respawnK(h)\n', '\tlocal t = C.respawnTime(A.wave(), (h.st and h.st.respawn) or 0)\n'),
 ('A.tell(h.plr, "Ring race won: +" .. (10 + w) .. " coins, +" .. (30 + 5 * w) .. " xp")', 'A.fx(h.plr, "ok", "Ring race won: +" .. (10 + w) .. " coins, +" .. (30 + 5 * w) .. " xp")'),
 ('\tm.Name = "LobbyDragon"\n', '\tm.Name = "LobbyDragon"\n\tu.m.Name = "dragon" -- hd-quality4: the hidden box of a Dragon player in the lobby says what it is (it kept the name "knight"; it has no Type so that no soldier is drawn)\n'),
]
