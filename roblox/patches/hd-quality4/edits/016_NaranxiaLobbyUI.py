SRC = open('/tmp/claude-0/rpwt/roblox/place_next/NaranxiaLobbyUI.client.lua').read()
def cut(a, b):
    i = SRC.index(a); j = SRC.index(b, i)
    return SRC[i:j]
SCRIPT = 'NaranxiaLobbyUI'
WHY = 'One voice (hero, Game pass, skills that are learned, altars), one truth (the Armoury and the Skill wheel show the health and the damage the hero really has in the battle, from NaranxiaClasses.heroLife; slot names and pass steps come from the catalogue, the local copies are gone), good news in green and refusals in red, a panel that rises into place, and no "Soon" left on any sign.'
TEST = 'Armoury: Knight level 1 shows Health 325, the same as his life bar. Buy an item: green line. Take a skill without points: red line. Wheel: "Learn 1 more Guardian skill first".'
EDITS = [
 ('local STATUS, STATUST = "", 0\n', 'local STATUS, STATUST, STATUSG = "", 0, false -- the line under the content: what the server answered, and whether it is good news\n'),
 ('local function say(t) STATUS, STATUST = t or "", os.clock() if statusL and statusL.Parent then statusL.Text = STATUS end end',
  'local function say(t, good)\n\tSTATUS, STATUST, STATUSG = t or "", os.clock(), good == true\n\tif statusL and statusL.Parent then statusL.Text = STATUS statusL.TextColor3 = STATUSG and GOOD or BAD end\nend'),
 # slot names: the catalogue's
 ('local SLOTNAME = { helmet = "Helmet", cape = "Cape", weapon = "Weapon", banner = "Banner", trail = "Trail", emote = "Emote", colors = "Colours" }\n',
  '-- the name of a slot is the catalogue\'s (hd-quality4: the copy kept here said Weapon / Trail / Emote where the server said Weapon finish / Footsteps / Victory emote)\n'
  'local function slotName(s) return (CAT and type(CAT.SLOT_NAMES) == "table" and CAT.SLOT_NAMES[s]) or tostring(s) end\n'),
 ('{ label = SLOTNAME[s] or s, value = it and "On" or ""', '{ label = slotName(s), value = it and "On" or ""'),
 ('it and (SLOTNAME[it.slot] or tostring(it.slot)) or "Look"', 'it and slotName(it.slot) or "Look"'),
 ('\tK.goldTitle(h, "Soon", b.x + b.w / 2, b.y + b.h / 2 - 30, 26, "center", 300)\n', '\tK.goldTitle(h, "Not ready yet", b.x + b.w / 2, b.y + b.h / 2 - 30, 22, "center", 300)\n'),
 ('\treturn "Gamepass", why\n', '\treturn "Game pass", why\n'),
 # the Armoury: real numbers beside the bars
 ('\tlocal mx, bs = statMax(), c.base\n\tlocal rows = { { "hp", "Health", (bs.hp or 0) / mx.hp, hex("6fcf78") }, { "damage", "Damage", (bs.damage or 0) / mx.damage, hex("ee7a52") },\n',
  '\tlocal mx, bs = statMax(), c.base\n'
  '\t-- hd-quality4: beside each bar the number this hero really has in the battle, at his level and with his skills (the life bar\'s own)\n'
  '\tlocal st = C.statsFor(sel, lv, takenOf(p, sel))\n'
  '\tlocal rows = { { "hp", "Health", (bs.hp or 0) / mx.hp, hex("6fcf78"), st and C.heroLife(sel, st) }, { "damage", "Damage", (bs.damage or 0) / mx.damage, hex("ee7a52"), st and st.damage },\n'),
 ('\t\tK.bar(h, b.x + 78, yy + 3, half - 80, 8, r[3], r[4])\n',
  '\t\tK.bar(h, b.x + 78, yy + 3, half - 80 - (r[5] and 36 or 0), 8, r[3], r[4])\n'
  '\t\tif r[5] then px(h, num(r[5]), b.x + half - 2, yy + 7, 9, K.KC.txt, { al = "right", max = 32 }) end\n'),
 ('note, nc = "This is the unit you take into the battle", GOOD', 'note, nc = "This is the hero you take into the battle", GOOD'),
 ('\telseif lock == "Gamepass" then\n', '\telseif lock == "Game pass" then\n'),
 ('\t\t\tnote, nc = "Gamepass class", K.KC.gold\n', '\t\t\tnote, nc = "Game pass class", K.KC.gold\n'),
 ('\t\t\tK.plate(h, bx, by, bw, bh, "Gamepass", "off", nil, { dis = true })\n\t\t\tnote, nc = "Gamepass class: not on sale yet", BAD\n',
  '\t\t\tK.plate(h, bx, by, bw, bh, "Game pass", "off", nil, { dis = true })\n\t\t\tnote, nc = "Game pass class: not on sale yet", BAD\n'),
 ('note, nc = "Your account level: " .. accOf(p) .. " (the levels of all your classes)", BAD', 'note, nc = "Your account level is " .. accOf(p) .. ": it adds up the levels of all your classes", BAD'),
 # the wheel's words
 ('\t\treturn "Take first: " .. (n and n.name or "the node before it")\n', '\t\treturn "Learn first: " .. (n and n.name or "the skill before it")\n'),
 ('\t\treturn "Ring " .. node.ring .. " opens with " .. gate .. " " .. c.specs[node.spec].name .. " nodes of the rings before (you hold " .. below .. ")"\n',
  '\t\tlocal more = math.max(1, gate - below)\n\t\treturn "Learn " .. more .. " more " .. c.specs[node.spec].name .. (more == 1 and " skill" or " skills") .. " first"\n'),
 (cut('-- the lines of the build\'s summary: label, value before, value after\n', 'local function buildWheel(h, b, p)\n'), ''),
 ('\t\t\tif #plan == 0 then say("Nothing to take") return end\n', '\t\t\tif #plan == 0 then say("Nothing to learn") return end\n'),
 ('\t-- ---- the skill under the pointer (or the one clicked): its icon, its name, what it does, what it costs ----\n',
  '\t-- hd-quality4: what this build really has in the battle (the number on the life bar, the damage of one hit)\n'
  '\tdo\n'
  '\t\tlocal st = C.statsFor(cid, lv, taken)\n'
  '\t\tif st and y + 28 <= ly + sh then\n'
  '\t\t\ty = y + 5\n'
  '\t\t\tlocal rows2 = { { "hp", "Health", C.heroLife(cid, st) }, { "damage", "Damage", st.damage } }\n'
  '\t\t\tfor i = 1, 2 do\n'
  '\t\t\t\tlocal ic = icon(h, rows2[i][1], lx + 2, y - 1, 10, 2)\n'
  '\t\t\t\ttxt(h, rows2[i][2], lx + (ic and 15 or 2), y, 0.9, K.KC.txt, { w = sw - 62, fit = true })\n'
  '\t\t\t\ttxt(h, num(rows2[i][3]), lx + sw - 2, y, 0.9, GOOD, { al = "right", w = 44 })\n'
  '\t\t\t\ty = y + 11\n'
  '\t\t\tend\n'
  '\t\tend\n'
  '\tend\n'
  '\t-- ---- the skill under the pointer (or the one clicked): its icon, its name, what it does, what it costs ----\n'),
 ('\t\tlocal line, lc = "Click to take", K.KC.gold\n\t\tif taken[id] then line, lc = "Taken", GOOD', '\t\tlocal line, lc = "Click to learn", K.KC.gold\n\t\tif taken[id] then line, lc = "Learned", GOOD'),
 ('\t\t\tif spent == 0 then say("Nothing to reset") return end\n', '\t\t\tif spent == 0 then say("Nothing to reset", true) return end\n'),
 ('\t\t\t\tsay("Reset is free: click Confirm to take every point back")\n', '\t\t\t\tsay("Reset is free: click Confirm to get every point back", true)\n'),
 ('\tif not CAT then soon(h, b, "The wardrobe opens as soon as the catalogue is there.") return end\n', '\tif not CAT then soon(h, b, "The Wardrobe is not ready yet. Come back in a moment!") return end\n'),
 # the pass: the catalogue's steps
 (cut('-- the xp that opens each tier, as a running total', 'local function rewardLook(r)\n'), ''),
 ('soon(h, b, "The pass opens as soon as its season is there.") return end', 'soon(h, b, "The Pass is not ready yet. Come back in a moment!") return end'),
 ('\tlocal steps = passSteps(P)\n', '\t-- the catalogue\'s tiers hold the total pass xp that opens each of them (NaranxiaCatalog.tierFor reads the same field)\n\tlocal steps = {}\n\tfor i = 1, #P.tiers do steps[i] = tonumber(tbl(P.tiers[i]).xp) or 0 end\n'),
 # the screen
 ('\tlocal veil = K.new("TextButton", { Size = K.U2(UW, UH), BackgroundColor3 = BLACK,', '\tlocal veil = K.new("TextButton", { Position = K.U2(0, -8), Size = K.U2(UW, UH + 16), BackgroundColor3 = BLACK,'),
 ('statusL = txt(holder, (os.clock() - STATUST < 6) and STATUS or "", x0 + pw / 2, y0 + ph - 20, 0.95, BAD,', 'statusL = txt(holder, (os.clock() - STATUST < 6) and STATUS or "", x0 + pw / 2, y0 + ph - 20, 0.95, STATUSG and GOOD or BAD,'),
 ('\t\tsoon(holder, b, "This screen could not be drawn: " .. tostring(err))\n', '\t\tsoon(holder, b, "This screen has a problem. Close it and open it again.")\n'),
 ('\tlp:SetAttribute("HeroMenu", name)\n\tgui.Enabled = true\n\tbuild()\n', '\tlp:SetAttribute("HeroMenu", name)\n\tgui.Enabled = true\n\tbuild()\n\tif holder then K.slideIn(holder) end -- hd-quality4: the panel rises into place\n'),
 ('\t\tif kind ~= "msg" or not OPEN or type(a) ~= "string" then return end\n', '\t\tif (kind ~= "msg" and kind ~= "ok") or not OPEN or type(a) ~= "string" then return end -- "ok": good news (NaranxiaProfile)\n'),
 ('\t\t-- a refusal: what was shown as done is taken back\n\t\tV.pend, V.claim = {}, {}\n\t\tsay(t)\n', '\t\t-- a refusal: what was shown as done is taken back\n\t\tif kind == "msg" then V.pend, V.claim = {}, {} end\n\t\tsay(t, kind == "ok")\n'),
 ('\t\t\t\tif labs[2] and labs[2].Text == "Soon" then labs[2].Text = "" end\n', '\t\t\t\tif labs[2] then labs[2].Text = "" end -- no second line of an older yard under an altar\'s name\n'),
]
