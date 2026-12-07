-- Naranxia title screen, laid out like the game (v109): logo, side menu, leaderboard, Play. Its screens tell the heroes' game (hd-quality4).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local CFG = require(NX:WaitForChild("Config"))
local LG = require(game.ReplicatedStorage:WaitForChild("NaranxiaLang"))
lp:SetAttribute("Title", true)
task.spawn(function() local h = lp:WaitForChild("PlayerGui"):WaitForChild("NaranxiaHUD", 30) if h and lp:GetAttribute("Title") then h.Enabled = false end end)

-- the game's menu kit (ui/menu-kit.js, drawing.js menuSkin): every position below is the game's own, in design units (640 x 360 at 1280 x 720)
local K = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))
local hex = K.hex
local GVER = "v109"
-- the languages (NaranxiaLang, required at the top: cycles the 9 languages, names kept in their own language)
local function langName() return LG and LG.name() or "English" end
local function langFlag() return LG and LG.flag() or "gb" end
local function langNext() end -- English only

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaTitle"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
-- UIPOLISH: input kinds. A touch screen shows no key chips nor key hints; a gamepad reads its own buttons in the hints
local TOUCH = UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true
local function pad() return string.sub(UIS:GetLastInputType().Name, 1, 7) == "Gamepad" end
-- UIPOLISH: a pressed button sinks one design pixel and clicks (the kit draws the hover; the press is drawn here)
local function pressFx(b)
	if not b then return b end
	local base
	b.MouseButton1Down:Connect(function() base = base or b.Position b.Position = base + UDim2.fromOffset(0, 2) end) -- (its click is NaranxiaSound's, on every button)
	local function up() if base then b.Position = base base = nil end end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	return b
end

-- title backdrop (title-menu.js titleBack): night gradient, darker at the top and much darker at the bottom
local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(5, 8, 18), BorderSizePixel = 0 }, gui)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0.9), NumberSequenceKeypoint.new(0.6, 0.86), NumberSequenceKeypoint.new(1, 0.28) }) }, shade)
local root = K.root(gui, "CanvasGroup")

local TIPS = { "Walk up to an altar in the lobby and press E: Armoury, Skill wheel, Wardrobe, Pass", "Every class has its own level: each level gives one point for the Skill wheel",
	"Each class has three paths, each with its own weapon: the Skill wheel decides which one you carry", "Resetting the Skill wheel is free in the lobby",
	"Step into the portal to join the battle, even when it has begun", "When the castle falls, everyone goes back to the lobby and keeps what they earned",
	"A fallen hero rises again at the castle: the wait grows with the waves", "Hold the left click to strike; keys 1 to 4 use your abilities" }
local TIPN = (os.time() // 86400) % #TIPS + 1
local MCSPL = { "Survive the night!", "Pick your class!", "Hold the line!", "100% blocky!", "Mind the swarm!", "Spin the wheel!", "Zombies hate walls!", "Protect the castle!",
	"Now with heroes!", "Ten classes!", "Play with friends!", "Ten thousand zombies!", "Red eyes in the dark!", "The last bastion of humanity", "Hold the last light" } -- (no rebel camps in the heroes' game)
local SEASC = { hex("9be07a"), hex("ffd86a"), hex("ff9a4a"), hex("bfe4ff") }
local function pxW(t, S) return #t * S * 0.57 end

local overlay -- the open sub screen
-- UIPOLISH: the gui's attribute Overlay tells NaranxiaWelcome's title strip to step aside while a sub screen covers the menu
local function closeOverlay() if overlay then overlay:Destroy() overlay = nil end gui:SetAttribute("Overlay", false) end
local function UWH() return K.UW(root), 360 end
-- a list screen of the menu template (kitScreen + key-hint footer): Update, Your hero, Leaderboard, Heroes, Bestiary, Statistics, Credits
local function openPanel(title, lines)
	closeOverlay()
	local UW, UH = UWH()
	overlay = K.box(root, 0, 0, UW, UH)
	local b = K.screen(overlay, UW, UH, { title = title, close = closeOverlay, fh = 20, ver = GVER })
	local sc = new("ScrollingFrame", { Position = K.U2(b.x, b.y + 1), Size = K.U2(b.w, b.h - 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		ScrollBarImageColor3 = K.KC.goldD, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, overlay)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
	-- UIPOLISH: room for the scroll bar on the right and under the last line; an empty list says so
	new("UIPadding", { PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 16) }, sc)
	if #lines == 0 then lines = { '<font color="#948e80">Nothing here yet.</font>' } end
	local ts = K.fontPx(0.9)
	for i, l in ipairs(lines) do
		-- UIPOLISH: a line that opens in bold is a heading: gold, a size up, with air above it (one hierarchy for every list screen)
		local head = string.sub(l, 1, 3) == "<b>"
		local t = new("TextLabel", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = l, RichText = true, TextWrapped = true,
			FontFace = head and K.BODYB or K.BODY, TextSize = head and math.round(ts * 1.12) or ts, TextColor3 = head and K.KC.gold or K.KC.txt,
			TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i }, sc)
		if head and i > 1 then new("UIPadding", { PaddingTop = UDim.new(0, 8) }, t) end
	end
	if not TOUCH then K.footer(overlay, UW, UH, { { pad() and "B" or "Esc", "Back" } }) end
	gui:SetAttribute("Overlay", true)
	K.slideIn(overlay)
	return overlay
end
-- the bestiary: name, what it does, which heroes beat it, and what the bastion tells of it (hd-quality4: in the heroes' words)
local BESTI = {
		{ "Zombie", "Slow and many. Any hero deals with it", "Weak to: everything" },
		{ "Husk", "The swarm: hundreds of them, they flow round walls", "Weak to: the Mage and every wide blow" },
		{ "Runner", "Fast, slips through gaps to the castle", "Weak to: the Archer and the Spearman" },
		{ "Brute", "Big and tough, breaks walls", "Weak to: the Spearman" },
		{ "Bomber", "Blows up at walls or when it dies (from wave 5)", "Weak to: the Archer: bring it down far from the walls" },
		{ "Acid spitter", "Its acid keeps burning heroes and walls (from wave 10)", "Weak to: the Archer; spread out" },
		{ "Miner", "Digs through cliffs, rock and woods (from wave 15)", "Weak to: heroes who watch the cliffs" },
		{ "Ram bearer", "Aims at gates and walls", "Weak to: the Knight, before it reaches the gate" },
		{ "Chieftain", "Leads the horde and makes it bolder", "Weak to: the King and the Captain" },
		{ "Boss", "Every tenth wave, with its own blows", "Weak to: the Spearman, and everyone together" },
		{ "Shield bearer", "Its shield halves arrows on the zombies around it (from wave 6)", "Weak to: the Knight and the Spearman", "Once a town guard. The shield kept its duty longer than the man." },
		{ "Shaman", "Raises the zombies around it again (from wave 9)", "Weak to: the Archer who strikes it first", "It does not speak. The dead answer it anyway." },
		{ "Giant carrier", "Four runners jump off its back when it falls (from wave 12)", "Weak to: the Spearman, with the Mage behind", "A porter of the old roads. Its load is hungrier now." },
		{ "Frozen dead", "Comes in winter, its blows slow you down", "Weak to: fire", "Winter did not stop them. It came with them." },
		{ "Crows of the dead", "Fly over the walls (from wave 8)", "Weak to: the Archer", "They ate well when the old world fell. They want more." }
}
local function bestiary()
	local L = { #BESTI .. " / " .. #BESTI }
	for _, b in ipairs(BESTI) do
		table.insert(L, "<b>" .. b[1] .. "</b>")
		table.insert(L, b[2])
		table.insert(L, '<font color="#9fe39f">' .. b[3] .. "</font>")
		if b[4] then table.insert(L, '<font color="#a99c88">' .. b[4] .. "</font>") end
	end
	return L
end
-- hd-quality4: the screens of the title tell the heroes' game from the player's saved profile (NaranxiaProfile's view, the attribute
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
	if w <= 0 and k <= 0 then return "No battle yet: press Play, then walk into the portal" end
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
	openPanel("Classes", L)
end
local function statistics()
	local p = prof()
	local okC, CAT = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaCatalog", 5)) end)
	local ACH = (okC and type(CAT) == "table" and CAT.ACHIEVEMENTS) or {}
	local LV = { "Easy", "Medium", "Hard", "Very hard" }
	local own = "," .. (lp:GetAttribute("Ach") or "") .. ","
	local n, L = 0, {}
	for _, a in ipairs(ACH) do if own:find("," .. a[1] .. ",", 1, true) then n += 1 end end
	-- MENU500: the hero's own lines live in "Your hero"; this screen is the achievements only
	local _ = p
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
	openPanel("Achievements", L)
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
		table.insert(rows, { q:GetAttribute("Kills") or 0, q.DisplayName .. "   " .. (c and c.name or "Hero") .. ((q:GetAttribute("InGame") == true) and ("   " .. (q:GetAttribute("Kills") or 0) .. " zombies slain") or "   in the lobby"), q == lp, q.DisplayName })
	end
	-- UIPOLISH: a stable order (kills, then name) and the player's own row in gold
	table.sort(rows, function(a, b) if a[1] ~= b[1] then return a[1] > b[1] end return a[4] < b[4] end)
	for i, r in ipairs(rows) do table.insert(L, r[3] and ('<font color="#f0cd73">' .. i .. ". " .. r[2] .. "   (you)</font>") or (i .. ". " .. r[2])) end
	table.insert(L, "<b>Your best</b>")
	table.insert(L, bestLine(prof()))
	openPanel("Leaderboard", L)
end

-- settings: the whole screen is NaranxiaSettings (every row of the game's settings, kept per player); the title opens it
local PREF = { sound = true }
local settings = nil
local function applyPrefs()
	lp:SetAttribute("Sound", PREF.sound)
	game:GetService("SoundService"):SetAttribute("Muted", not PREF.sound)
end
local function openSettings() lp:SetAttribute("OpenSettings", true) end
local function settingsOpen() local g = lp.PlayerGui:FindFirstChild("NaranxiaSettings") return g and g.Enabled end

-- the lobby (title-menu.js drawLobby): tip banner, logo and splash line, season card, leaderboard card, Play, compact key buttons
local play, playL
local soundL
local UI
local start -- defined below
local function build()
	if UI then UI:Destroy() end
	local UW, UH = UWH()
	UI = K.box(root, 0, 0, UW, UH)
	local m = 12
	-- top: tip of the day
	K.tipBanner(UI, UW, 6, m, TIPS[TIPN])
	-- logo, splash line
	local lh, lmax = 40, math.min(UW * 0.42, 270)
	local lx, ly = m + 8, 30
	local nc = 55
	local lw = nc * math.max(0.5, math.floor(math.min(lmax / (nc + 1), lh / 7.9) * 2) / 2)
	K.logo(UI, "NARANXIA", lx + lw / 2, ly + lh / 2, lmax, lh)
	local y = ly + lh + 6
	do
		-- UIPOLISH: the splash never runs under the season card on a narrow window: its box ends before the card and the words shrink to fit
		local spW = math.max(120, math.min(320, UW - math.min(184, UW * 0.3) - m - lx - 18))
		local function sp(dx, dy, c, tr)
			local l = new("TextLabel", { Position = K.U2(lx + 2 + dx, y + dy), Size = K.U2(spW, 16), BackgroundTransparency = 1, Text = MCSPL[2], FontFace = K.BODYS, TextSize = 26,
				TextScaled = true, TextColor3 = c, TextTransparency = tr, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, UI)
			new("UITextSizeConstraint", { MaxTextSize = 26, MinTextSize = 12 }, l)
			return l
		end
		local s1 = sp(1, 1.5, hex("040308"), 0.25)
		local s2 = sp(0, 0, hex("ffec7a"), 0) -- VIEW5000: the splash in the gold of the logo, as the block game's own
		local glow = new("UIStroke", { Color = Color3.fromRGB(255, 150, 40), Thickness = 2, Transparency = 0.6 }, s2)
		-- the splash changes every 7 s and its blue glow breathes (0.7 + 0.3 sin 2.3 t)
		task.spawn(function()
			while s2.Parent do
				local t = os.clock()
				local tx = MCSPL[math.floor(t / 7) % #MCSPL + 1]
				s1.Text, s2.Text = tx, tx
				glow.Transparency = 1 - 0.5 * (0.7 + 0.3 * math.sin(t * 2.3))
				task.wait(0.1)
			end
		end)
	end
	-- season card (VIEW5000: every row with its icon of the game's HUD)
	local ROWIC = { Update = "bell", ["Your hero"] = "knight", Classes = "sword", Bestiary = "skull", Achievements = "statue", Credits = "hammer", Leaderboard = "crown" }
	local items = { { "Update", openUpdate, lp:GetAttribute("SeenVer") ~= GVER }, { "Your hero", yourHero },
		-- MENU500 (500 players' reviews: "Heroes or Your hero?", "Statistics says what Your hero says"): Classes, Achievements
		{ "Leaderboard", openLeaderboard }, { "Classes", heroes },
		{ "Bestiary", function() openPanel("Bestiary", bestiary()) end }, { "Achievements", statistics },
		{ "Credits", function() openPanel("Credits", { "<b>The game</b>", '<font color="#e9b93c">Naranxia: Heroes of the bastion</font>', "Made by Naraige (King Naraige) and Hammerdawn Studio.",
		"From the browser game Naranxia: the same last bastion, seen through the eyes of one hero.",
		"<b>Fonts</b>", "Press Start 2P and Inter (SIL Open Font Licence)",
		"<b>Thanks</b>", "To the players of the Naranxia clan, and to everyone who sent a bug report or an idea." }) end } }
	local cw = math.min(184, UW * 0.3)
	local cx0, cy0, rh, lbR = UW - m - cw, 30, 18, 11
	local ch = 31 + #items * (rh + 2) + 5
	local lbN = 0
	-- bottom left: mode band, Play; bottom right: compact buttons flowed in rows
	local pw = math.min(214, math.max(170, UW * 0.33))
	local px, ph = m + 6, 40
	local key = { { "Settings", "o", openSettings },
		{ PREF.sound and "Sound: on" or "Sound: off", "", function() end, false, "sound" } } -- English only: no language button
	local kh, kg = 20, 4
	local avail = UW - m - 6 - (px + pw + 14)
	local kw = {}
	for i, k in ipairs(key) do kw[i] = k[4] and (math.ceil(#k[1] * 5.3) + 36) or (math.ceil(pxW(k[1], 10)) + 18 + (k[2] ~= "" and 20 or 0)) end
	local rows, cur, wsum = {}, {}, 0
	for i, k in ipairs(key) do
		if #cur > 0 and wsum + kw[i] > avail then table.insert(rows, cur) cur, wsum = {}, 0 end
		table.insert(cur, { k, kw[i] })
		wsum += kw[i] + kg
	end
	if #cur > 0 then table.insert(rows, cur) end
	local kTop = UH - m - 4 - #rows * (kh + kg) + kg
	local py = UH - m - 4 - ph
	local by = py - 21
	do
		local ch2 = ch - (rh + 2)
		local room = kTop - 8 - (cy0 + ch2 + 6) - (rh + 15)
		lbN = math.min(10, math.floor(room / lbR))
		if lbN >= 3 then ch = ch2 else lbN = 0 end
	end
	play, playL = K.bevelBtn(UI, px, py, pw, ph, "Play", "go", function() start() end, { sc = 1.05 })
	pressFx(play)
	-- compact buttons with key chips, right-aligned rows
	local kLeft = UW
	for ri, r in ipairs(rows) do
		local yy = kTop + (ri - 1) * (kh + kg)
		local tot = -kg
		for _, e in ipairs(r) do tot += e[2] + kg end
		local x = UW - m - 6 - tot
		if ri == #rows then kLeft = x end
		for _, e in ipairs(r) do
			local k, w = e[1], e[2]
			if k[4] then
				local b0, ll = K.bevelBtn(UI, x, yy, w, kh, k[1], "dark", k[3], { sc = 0.9, al = "left", icw = 1.4, flag = langFlag() })
				ll:SetAttribute("NoL", true)
				pressFx(b0)
			else
				-- UIPOLISH: no key chip on a touch screen (there is no O key to press)
				local chip = k[2] ~= "" and not TOUCH
				local b0, l = K.bevelBtn(UI, x, yy, w, kh, k[1], "dark", k[5] == "sound" and function()
					PREF.sound = not PREF.sound
					applyPrefs()
					if soundL then soundL.Text = PREF.sound and "Sound: on" or "Sound: off" end
				end or k[3], { sc = 0.95, key = chip and string.upper(k[2]) or nil, al = chip and "left" or nil })
				pressFx(b0)
				if k[5] == "sound" then soundL = l end
			end
			x += w + kg
		end
	end
	-- season card: version, season, the season bar, the menu rows
	K.kitCard(UI, cx0, cy0, cw, ch)
	-- MENU500 (500 players' reviews: "the version twice", "Spring? the bar never moves"): the card's head is the Pass season and how far
	-- he stands in it, the bar filled to his tier (the version is the screen's own line, top left)
	local pt, pfrac = 0, 0
	do
		local okC, CATP = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaCatalog", 5)) end)
		local pp = prof()
		local pxp = type(pp.pass) == "table" and tonumber(pp.pass.xp) or 0
		if okC and type(CATP) == "table" and CATP.PASS then
			local T = CATP.PASS.tiers
			local nextXp
			pt, nextXp = CATP.tierFor(pxp)
			local prev = (T[pt] and T[pt].xp) or 0
			pfrac = (pt + (nextXp and math.clamp((pxp - prev) / math.max(1, nextXp - prev), 0, 1) or 0)) / math.max(1, #T)
		end
	end
	K.px(UI, "SEASON 1", cx0 + 8, cy0 + 9, 9, K.KC.gold, { max = 80 })
	K.T(UI, "Pass tier " .. pt .. " / 30", cx0 + cw - 8, cy0 + 5, 0.72, SEASC[2], { al = "right", w = 110 })
	K.R(UI, cx0 + 7, cy0 + 17, cw - 14, 7, hex("6a5426")) -- VIEW5000: a gold rim, so the empty bar shows
	K.R(UI, cx0 + 8, cy0 + 18, cw - 16, 5, hex("0c0d12"))
	if pfrac > 0 then K.R(UI, cx0 + 8, cy0 + 18, math.max(1, math.round((cw - 16) * pfrac)), 5, K.KC.gold) end
	for i = 1, 3 do K.R(UI, cx0 + 8 + math.round((cw - 16) * i / 4), cy0 + 18, 1, 5, Color3.new(0, 0, 0), 0.5) end
	local ry = cy0 + 29
	for _, it in ipairs(items) do
		if not (lbN > 0 and it[1] == "Leaderboard") then
			local row = K.kitRow(UI, cx0 + 5, ry, cw - 10, rh, { label = it[1], fn = it[2], sc = 0.82, icon = ROWIC[it[1]] })
			pressFx(row)
			if it[3] then K.newPill(row, cw - 10 - 8, rh / 2, true) end
			ry += rh + 2
		end
	end
	if lbN > 0 then
		-- leaderboard card: its row, and the player's best battle (his saved profile)
		local ly2 = cy0 + ch + 6
		local lh2 = rh + 10 + 1 * lbR + 5
		K.kitCard(UI, cx0, ly2, cw, lh2)
		pressFx((K.kitRow(UI, cx0 + 5, ly2 + 4, cw - 10, rh, { label = "Leaderboard", fn = openLeaderboard, sc = 0.82, icon = ROWIC.Leaderboard }))) -- UIPOLISH: its icon, as every row
		K.R(UI, cx0 + 8, ly2 + rh + 6, cw - 16, 1, K.KC.goldD, 0.35)
		K.T(UI, (string.gsub(bestLine(prof()), "^Best battle: ", "Your best: ")), cx0 + 9, ly2 + rh + 10 + lbR / 2 - 5, 0.72, hex("c4a37a"), { w = cw - 18, fit = true })
	end
	-- key hints between Play and the buttons
	-- UIPOLISH: the hints say what the keys really do here (there is no up / down choice on this screen): Enter plays, O opens Settings
	if kLeft - (px + pw) > 190 and not TOUCH then
		K.footer(UI, UW, UH, pad() and { { "A", "Play" } } or { { "Enter", "Play" }, { "O", "Settings" } }, { cy = UH - m - 4 - kh / 2, cx = (px + pw + kLeft) / 2, band = false })
	end
end
build()
if LG then LG.Changed:Connect(function() if root.Visible then build() end end) end
-- MENU500: the season card and the best battle are read from his profile: drawn again when it arrives or changes
do
	local lastP = nil
	lp:GetAttributeChangedSignal("Profile"):Connect(function()
		local raw = lp:GetAttribute("Profile")
		if raw == lastP or not root.Visible then return end
		lastP = raw
		task.defer(function() if root.Visible then build() end end)
	end)
end
root:GetAttributeChangedSignal("UW"):Connect(function() if root.Visible then build() end end)
-- UIPOLISH: the key hints follow the last device used (keyboard or gamepad)
do
	local wasPad = pad()
	UIS.LastInputTypeChanged:Connect(function()
		local now = pad()
		if now ~= wasPad then wasPad = now if root.Visible and not overlay then build() end end
	end)
end

-- leaving the title: the menu fades as one layer (CanvasGroup), the dusk shade after it
-- UIPOLISH (bug): start waits 0.6 s for the fade; a second Enter, click or the watcher below in that time sent "play" twice
local leaving = false
function start()
	if leaving or not gui.Enabled or not root.Visible then return end
	leaving = true
	Cmd:FireServer("play")
	closeOverlay()
	TS:Create(shade, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	TS:Create(root, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
	task.wait(0.6)
	root.Visible = false; shade.Visible = false
	lp:SetAttribute("Title", false)
	local h = lp.PlayerGui:FindFirstChild("NaranxiaHUD") if h then h.Enabled = true end
	leaving = false
end
UIS.InputBegan:Connect(function(io, gpe)
	if gpe then return end
	-- the title's keys (title-menu.js): Enter plays, O Settings; Backspace closes a sub screen. In game the keys are NaranxiaClient's
	-- UIPOLISH: a gamepad too: A or Start plays, B closes a sub screen
	if settingsOpen() then return end
	local kc = io.KeyCode
	if kc == Enum.KeyCode.Escape or kc == Enum.KeyCode.Backspace or kc == Enum.KeyCode.ButtonB then
		if overlay then closeOverlay() end
	elseif lp:GetAttribute("Title") then
		if kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter or ((kc == Enum.KeyCode.ButtonA or kc == Enum.KeyCode.ButtonStart) and not overlay) then start()
		elseif io.KeyCode == Enum.KeyCode.O and not overlay then openSettings()
		end
	end
end)
-- a game already running on the server: the title stays until Play, the world keeps going
applyPrefs()

-- KEEPHUDOFF: the HUD stays hidden while the title is open
local HIDDENBYPICK = {}
game:GetService("RunService").Heartbeat:Connect(function()
	if lp:GetAttribute("Title") then local h = lp.PlayerGui:FindFirstChild("NaranxiaHUD") if h and h.Enabled then h.Enabled = false end end
	if lp:GetAttribute("Picking") then
		for _, g in ipairs(lp.PlayerGui:GetChildren()) do
			if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "NaranxiaPicker" and g.Name ~= "NaranxiaTitle" then g.Enabled = false HIDDENBYPICK[g] = true end
		end
	elseif next(HIDDENBYPICK) and not lp:GetAttribute("Title") then
		for g in pairs(HIDDENBYPICK) do if g.Parent then g.Enabled = true end end
		HIDDENBYPICK = {}
	end
end)

-- a game already running: Play joins it
local function playLabel() if playL then playL.Text = "Play" end end
State:GetAttributeChangedSignal("Started"):Connect(playLabel)
playLabel()

-- (revamp: there is no site picker: the server founds the kingdom itself at a good site, NaranxiaBastion; its 220 lines left with hd-quality4)
-- hd-quality4: the title never stays over a hero. When the server has this player's hero in the lobby or in the battle while the title
-- still shows ("play" reached the server by another way), the title closes itself as Play does. Two seconds of grace after it opens:
-- Quit to title sends "hleave" and the hero is gone a moment later.
task.spawn(function()
	local t0 = os.clock()
	while gui.Parent do
		task.wait(0.5)
		if lp:GetAttribute("Title") and root.Visible and os.clock() - t0 > 2
			and ((lp:GetAttribute("HeroId") or 0) ~= 0 or lp:GetAttribute("InGame") == true) then
			start()
		end
	end
end)
