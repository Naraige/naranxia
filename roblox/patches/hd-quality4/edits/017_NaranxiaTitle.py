SRC = open('/tmp/claude-0/rpwt/roblox/place_next/NaranxiaTitle.client.lua').read()
def cut(a, b, inc=False):
    i = SRC.index(a); j = SRC.index(b, i)
    return SRC[i:j + (len(b) if inc else 0)]
SCRIPT = 'NaranxiaTitle'
WHY = 'The title tells the heroes\' game: Update, Your hero (was Your kingdom), Leaderboard (this server\'s heroes and your best battle; it listed every player with the same wave), Heroes (was Gallery: a list of RTS units), Bestiary (who beats what, in hero classes), Statistics (your saved profile and the 12 achievements a hero can earn), Credits (no Three.js / PeerJS / Electron: this is Roblox). "Options" is "Settings" like the screen it opens. The title closes itself when the server has the hero in the lobby or in the battle (it could stay up over a running battle). The site picker (dead since the revamp, 220 lines) is removed, with the unused NaranxiaIcons require.'
TEST = 'Title: open each row of the menu card: no building, training or co-op anywhere. Studio: fire "play" on the server while the title is up -> the title closes itself within 2.5 s.'
STATS = r'''-- hd-quality4: the screens of the title tell the heroes' game from the player's saved profile (NaranxiaProfile's view, the attribute
-- "Profile") and from NaranxiaClasses / NaranxiaCatalog: one source for every name and number shown here.
local CL = require(game.ReplicatedStorage:WaitForChild("NaranxiaClasses"))
local function prof()
	local ok, v = pcall(function() return game:GetService("HttpService"):JSONDecode(lp:GetAttribute("Profile")) end)
	return (ok and type(v) == "table") and v or {}
end
local function levelOf(p, id)
	local e = type(p.classes) == "table" and p.classes[id]
	return CL.levelFor((type(e) == "table" and tonumber(e.xp)) or 0)
end
local function accOf(p)
	if tonumber(p.acc) then return tonumber(p.acc) end
	local lv = {}
	if type(p.classes) == "table" then for id in pairs(p.classes) do if CL.CLASSES[id] then lv[id] = levelOf(p, id) end end end
	return CL.accountLevel(lv)
end
local function classNow(p)
	local id = lp:GetAttribute("Class") or p.class
	return (type(id) == "string" and CL.CLASSES[id]) and id or CL.ORDER[1]
end
local function bestLine(p)
	local b = type(p.best) == "table" and p.best or {}
	local w, k = tonumber(b.wave) or 0, tonumber(b.kills) or 0
	if w <= 0 and k <= 0 then return "No battle yet: step into the portal!" end
	return "Best battle: " .. w .. (w == 1 and " wave held, " or " waves held, ") .. k .. " zombies slain"
end
-- how a class opens, in a few words
local function opens(c)
	if c.unlock.kind == "account" then return "Opens at account level " .. c.unlock.level end
	if c.unlock.kind == "gamepass" then return "Game pass" end
	return "Open from the start"
end
local function yourHero()
	local p = prof()
	local id = classNow(p)
	local _, tier = CL.tierFor(levelOf(p, id))
	local L = { "<b>" .. lp.DisplayName .. "</b>", "Class: " .. CL.CLASSES[id].name .. ", level " .. levelOf(p, id) .. " (" .. tier.name .. ")",
		"Account level " .. accOf(p) .. "   -   " .. (tonumber(p.coins) or 0) .. " coins", bestLine(p), "<b>Your classes</b>" }
	for _, cid in ipairs(CL.ORDER) do
		local c = CL.CLASSES[cid]
		local played = type(p.classes) == "table" and type(p.classes[cid]) == "table"
		table.insert(L, played and (c.name .. " - level " .. levelOf(p, cid)) or ('<font color="#948e80">' .. c.name .. " - " .. opens(c) .. "</font>"))
	end
	table.insert(L, '<font color="#b9a676">Change class at the Armoury, spend points at the Skill wheel, change looks at the Wardrobe.</font>')
	openPanel("Your hero", L)
end
local function heroes()
	local L = { #CL.ORDER .. " classes, three paths each" }
	for _, cid in ipairs(CL.ORDER) do
		local c = CL.CLASSES[cid]
		local paths = {}
		for i, sid in ipairs(c.specOrder) do paths[i] = c.specs[sid].name end
		table.insert(L, "<b>" .. c.name .. "</b>")
		table.insert(L, c.role)
		table.insert(L, '<font color="#9fe39f">Paths: ' .. table.concat(paths, ", ") .. "</font>")
		table.insert(L, '<font color="#a99c88">' .. opens(c) .. "</font>")
	end
	openPanel("Heroes", L)
end
local function statistics()
	local p = prof()
	local okC, CAT = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaCatalog", 5)) end)
	local ACH = (okC and type(CAT) == "table" and CAT.ACHIEVEMENTS) or {}
	local LV = { "Easy", "Medium", "Hard", "Very hard" }
	local own = "," .. (lp:GetAttribute("Ach") or "") .. ","
	local n, L = 0, {}
	for _, a in ipairs(ACH) do if own:find("," .. a[1] .. ",", 1, true) then n += 1 end end
	table.insert(L, "<b>Your hero</b>")
	table.insert(L, bestLine(p))
	table.insert(L, "Account level " .. accOf(p) .. "   -   " .. (tonumber(p.coins) or 0) .. " coins")
	table.insert(L, "<b>Achievements " .. n .. " / " .. #ACH .. "</b>")
	for lv = 1, 4 do
		table.insert(L, '<font color="#e9b93c">' .. LV[lv] .. "</font>")
		for _, a in ipairs(ACH) do
			if a[4] == lv then
				local has = own:find("," .. a[1] .. ",", 1, true) ~= nil
				table.insert(L, '<font color="' .. (has and "#9fe39f" or "#8f96a6") .. '">' .. a[2] .. " - " .. a[3] .. "</font>")
			end
		end
	end
	openPanel("Statistics", L)
end
local function openUpdate()
	openPanel("Update", { "<b>Heroes of the bastion</b>", "Everyone plays one hero, and the whole server defends the same castle.",
		"- Ten classes: Knight, Archer, Spearman, Bannerman, Engineer, Captain, Mage, Priest, King and Dragon.",
		"- A lobby with four altars: Armoury, Skill wheel, Wardrobe and Pass.",
		"- Step into the portal to join the battle, even when it has begun.",
		"- Every class has its own level. Each level gives one point for the Skill wheel.",
		"- When the castle falls, everyone goes back to the lobby and keeps what they earned." })
	lp:SetAttribute("SeenVer", GVER)
end
local function openLeaderboard()
	local w = State:GetAttribute("Wave") or 0
	local run = State:GetAttribute("Session") == "run"
	local L = { "<b>This server</b>", run and ("A battle is on: wave " .. math.max(1, w)) or "No battle right now: the portal is open" }
	local rows = {}
	for _, q in ipairs(Players:GetPlayers()) do
		local c = CL.CLASSES[q:GetAttribute("Class") or ""]
		table.insert(rows, { q:GetAttribute("Kills") or 0, q.DisplayName .. "   " .. (c and c.name or "Hero") .. ((q:GetAttribute("InGame") == true) and ("   " .. (q:GetAttribute("Kills") or 0) .. " zombies slain") or "   in the lobby") })
	end
	table.sort(rows, function(a, b) return a[1] > b[1] end)
	for i, r in ipairs(rows) do table.insert(L, i .. ". " .. r[2]) end
	table.insert(L, "<b>Your best</b>")
	table.insert(L, bestLine(prof()))
	openPanel("Leaderboard", L)
end
'''
EDITS = [
 ('-- Naranxia title screen and settings, laid out like the game (v109): logo, side menu, leaderboard, Play.', '-- Naranxia title screen, laid out like the game (v109): logo, side menu, leaderboard, Play. Its screens tell the heroes\' game (hd-quality4).'),
 ('local IC = require(game.ReplicatedStorage:WaitForChild("NaranxiaIcons"))\n', ''),
 ('local TIPS = { "Walk up to a stand in the lobby: Armoury, Skill wheel, Wardrobe, Pass", "Every class has its own level: one point for the skill wheel a level",\n\t"Three specialisations a class, each with its own weapon: the wheel decides which one you carry", "Resetting the skill wheel is free in the lobby",\n\t"Step into the portal to join the battle, even when it has begun", "When the castle falls, everyone goes back to the lobby with what he earned",\n\t"A fallen hero rises again at the castle: the wait grows with the waves", "Keys 1 to 9 use your abilities in the battle" }',
  'local TIPS = { "Walk up to an altar in the lobby and press E: Armoury, Skill wheel, Wardrobe, Pass", "Every class has its own level: each level gives one point for the Skill wheel",\n\t"Each class has three paths, each with its own weapon: the Skill wheel decides which one you carry", "Resetting the Skill wheel is free in the lobby",\n\t"Step into the portal to join the battle, even when it has begun", "When the castle falls, everyone goes back to the lobby and keeps what they earned",\n\t"A fallen hero rises again at the castle: the wait grows with the waves", "Hold the left click to strike; keys 1 to 4 use your abilities" }'),
 ('"Now with heroes!", "Ten classes!", "100x the swarm!", "Ten thousand zombies!"', '"Now with heroes!", "Ten classes!", "Play with friends!", "Ten thousand zombies!"'),
 ('-- a list screen of the menu template (kitScreen + key-hint footer): Update, Your kingdom, Bestiary, Statistics, Credits, Leaderboard, Load game', '-- a list screen of the menu template (kitScreen + key-hint footer): Update, Your hero, Leaderboard, Heroes, Bestiary, Statistics, Credits'),
 (cut('-- the game\'s bestiary (ui/title-menu.js BESTI)', 'local function bestiary()'),
  '-- the bestiary: name, what it does, which heroes beat it, and what the bastion tells of it (hd-quality4: in the heroes\' words)\n'
  'local BESTI = {\n'
  '\t\t{ "Zombie", "Slow and many. Any hero deals with it", "Weak to: everything" },\n'
  '\t\t{ "Husk", "The swarm: hundreds of them, they flow round walls", "Weak to: the Mage and every wide blow" },\n'
  '\t\t{ "Runner", "Fast, slips through gaps to the castle", "Weak to: the Archer and the Spearman" },\n'
  '\t\t{ "Brute", "Big and tough, breaks walls", "Weak to: the Spearman" },\n'
  '\t\t{ "Bomber", "Blows up at walls or when it dies (from wave 5)", "Weak to: the Archer: bring it down far from the walls" },\n'
  '\t\t{ "Acid spitter", "Its acid keeps burning heroes and walls (from wave 10)", "Weak to: the Archer; spread out" },\n'
  '\t\t{ "Miner", "Digs through cliffs, rock and woods (from wave 15)", "Weak to: heroes who watch the cliffs" },\n'
  '\t\t{ "Ram bearer", "Aims at gates and walls", "Weak to: the Knight, before it reaches the gate" },\n'
  '\t\t{ "Chieftain", "Leads the horde and makes it bolder", "Weak to: the King and the Captain" },\n'
  '\t\t{ "Boss", "Every tenth wave, with its own blows", "Weak to: the Spearman, and everyone together" },\n'
  '\t\t{ "Shield bearer", "Its shield halves arrows on the zombies around it (from wave 6)", "Weak to: the Knight and the Spearman", "Once a town guard. The shield kept its duty longer than the man." },\n'
  '\t\t{ "Shaman", "Raises the zombies around it again (from wave 9)", "Weak to: the Archer who strikes it first", "It does not speak. The dead answer it anyway." },\n'
  '\t\t{ "Giant carrier", "Four runners jump off its back when it falls (from wave 12)", "Weak to: the Spearman, with the Mage behind", "A porter of the old roads. Its load is hungrier now." },\n'
  '\t\t{ "Frozen dead", "Comes in winter, its blows slow you down", "Weak to: fire", "Winter did not stop them. It came with them." },\n'
  '\t\t{ "Crows of the dead", "Fly over the walls (from wave 8)", "Weak to: the Archer", "They ate well when the old world fell. They want more." }\n'
  '}\n'),
 (cut('-- ACHLIST: the game\'s list (gameplay/achievements.js ACHD, ACHL difficulty, ACHH hidden)', '\n-- settings: the whole screen is NaranxiaSettings'), STATS),
 ('{ "Your kingdom", function() openPanel("Your kingdom", { "<b>King " .. lp.DisplayName .. "</b>", "Its name and its banner fly over your castle, your men and the title army." }) end },', '{ "Your hero", yourHero },'),
 (cut('{ "Gallery", function() openPanel("Gallery", {', ' end },', True), '{ "Heroes", heroes },'),
 (cut('{ "Credits", function() openPanel("Credits", {', ' end } }', True),
  '{ "Credits", function() openPanel("Credits", { "<b>The game</b>", \'<font color="#e9b93c">Naranxia: Heroes of the bastion</font>\', "Made by Naraige (King Naraige) and Hammerdawn Studio.",\n'
  '\t\t"From the browser game Naranxia: the same last bastion, seen through the eyes of one hero.",\n'
  '\t\t"<b>Fonts</b>", "Press Start 2P and Inter (SIL Open Font Licence)",\n'
  '\t\t"<b>Thanks</b>", "To the players of the Naranxia clan, and to everyone who sent a bug report or an idea." }) end } }'),
 ('local key = { { "Options", "o", openSettings },', 'local key = { { "Settings", "o", openSettings },'),
 ('\t\t-- leaderboard card: title row and the top 10 (none kept on Roblox yet: "No record yet")\n', '\t\t-- leaderboard card: its row, and the player\'s best battle (his saved profile)\n'),
 ('\t\tK.T(UI, "No record yet", cx0 + 9, ly2 + rh + 10 + lbR / 2 - 5, 0.72, hex("c4a37a"))\n', '\t\tK.T(UI, (string.gsub(bestLine(prof()), "^Best battle: ", "Your best: ")), cx0 + 9, ly2 + rh + 10 + lbR / 2 - 5, 0.72, hex("c4a37a"), { w = cw - 18, fit = true })\n'),
 ('\t-- the title\'s keys (title-menu.js): Enter plays, O Options; Backspace closes a sub screen.', '\t-- the title\'s keys (title-menu.js): Enter plays, O Settings; Backspace closes a sub screen.'),
 (cut('\n-- SITEPICKER: choose where to found the kingdom', '-- (revamp: the site picker never opens: the server founds the kingdom itself at a good site, NaranxiaBastion)', True),
  '\n-- (revamp: there is no site picker: the server founds the kingdom itself at a good site, NaranxiaBastion; its 220 lines left with hd-quality4)\n'
  '-- hd-quality4: the title never stays over a hero. When the server has this player\'s hero in the lobby or in the battle while the title\n'
  '-- still shows ("play" reached the server by another way), the title closes itself as Play does. Two seconds of grace after it opens:\n'
  '-- Quit to title sends "hleave" and the hero is gone a moment later.\n'
  'task.spawn(function()\n'
  '\tlocal t0 = os.clock()\n'
  '\twhile gui.Parent do\n'
  '\t\ttask.wait(0.5)\n'
  '\t\tif lp:GetAttribute("Title") and root.Visible and os.clock() - t0 > 2\n'
  '\t\t\tand ((lp:GetAttribute("HeroId") or 0) ~= 0 or lp:GetAttribute("InGame") == true) then\n'
  '\t\t\tstart()\n'
  '\t\tend\n'
  '\tend\n'
  'end)'),
]
