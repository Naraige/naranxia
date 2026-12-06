SCRIPT = 'NaranxiaBastion'
WHY = 'Text and one number only (no movement, no replication): the respawn rule is NaranxiaClasses\'; the fallback yard\'s signs lose "Soon"; the portal\'s refusal says the same words as the portal and the lobby line.'
TEST = 'Press PLAY while the new world is made: "The portal is closed: a new world is rising".'
EDITS = [
 ('\tlocal d = math.min(12, 3 + 0.5 * A.wave()) * KIT.respawnK(h)\n', '\tlocal d = CLS.respawnTime(A.wave(), (h.st and h.st.respawn) or 0)\n'),
 ('sign(b, s[3], "Soon", 16, 5, 6)', 'sign(b, s[3], "", 16, 5, 6)'),
 ('then tell(h, "The portal is closed while a new world rises") return end', 'then tell(h, "The portal is closed: a new world is rising") return end'),
 ('else tell(h, "The portal is closed while a new world rises") end', 'else tell(h, "The portal is closed: a new world is rising") end'),
 ('" already wears the crown: you fight as a knight")', '" already wears the crown: you fight as a Knight")'),
 ('elseif M.session == "over" then t = "The castle has fallen"\n', 'elseif M.session == "over" then t = "The castle has fallen!"\n'),
]
