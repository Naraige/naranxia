SCRIPT = 'NaranxiaSteward'
WHY = 'One line (no AI, no movement): a hero\'s share of a chest or a camp is good news: it goes as Fx "ok" (green toast, coin sound) like every reward.'
TEST = 'Open a chest as a hero: a green "+N coins" line and the coin sound.'
OLD = '\t\t\tA.tell(h.plr, what .. ": +" .. coins .. " coins" .. ((xp > 0) and (", +" .. xp .. " xp") or ""))\n'
EDITS = [
 (OLD, '\t\t\tlocal line = what .. ": +" .. coins .. " coins" .. ((xp > 0) and (", +" .. xp .. " xp") or "")\n'
       '\t\t\tif A.fx then A.fx(h.plr, "ok", line) else A.tell(h.plr, line) end -- hd-quality4: good news (green, coin sound)\n'),
]
