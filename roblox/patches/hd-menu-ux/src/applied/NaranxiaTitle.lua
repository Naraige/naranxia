-- Naranxia title screen and settings, laid out like the game (v109): logo, side menu, leaderboard, Play.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local CFG = require(NX:WaitForChild("Config"))
lp:SetAttribute("Title", true)
task.spawn(function() local h = lp:WaitForChild("PlayerGui"):WaitForChild("NaranxiaHUD", 30) if h and lp:GetAttribute("Title") then h.Enabled = false end end)

-- the game's menu kit (ui/menu-kit.js, drawing.js menuSkin): every position below is the game's own, in design units (640 x 360 at 1280 x 720)
local K = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))
local hex = K.hex
local GVER = "v109"
local GREEN = Color3.fromRGB(78, 178, 60)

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

-- title backdrop (title-menu.js titleBack): night gradient, darker at the top and much darker at the bottom
local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(5, 8, 18), BorderSizePixel = 0 }, gui)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0.9), NumberSequenceKeypoint.new(0.6, 0.86), NumberSequenceKeypoint.new(1, 0.28) }) }, shade)
local root = K.root(gui, "CanvasGroup")

local TIPS = { "Right-click a tree, a rock or gold: your peasants gather it", "Build a house in the Town menu to raise your population limit",
	"Train a knight in the Train bar: knights fight the zombies", "Build walls or a tower in the Defense menu to hold the lanes",
	"Try a spike trap in the Defense menu: zombies on it get hurt", "Zombies follow the red lines: the top bar counts down to the wave",
	"Research Masonry at the Academy to build in stone" }
local TIPN = (os.time() // 86400) % #TIPS + 1
local MCSPL = { "Survive the night!", "Also try Co-op!", "Hold the line!", "100% blocky!", "Mind the swarm!", "Build towers!", "Zombies hate walls!", "Protect the castle!",
	"Now with keeps!", "Gold! Wood! Stone!", "100x the swarm!", "Ten thousand zombies!", "Red eyes in the dark!", "The last bastion of humanity", "Rebel camps watch from afar", "Hold the last light" }
local SEASC = { hex("9be07a"), hex("ffd86a"), hex("ff9a4a"), hex("bfe4ff") }
local function pxW(t, S) return #t * S * 0.57 end

local overlay -- the open sub screen
local function closeOverlay() if overlay then overlay:Destroy() overlay = nil end end
local function UWH() return K.UW(root), 360 end
-- a list screen of the menu template (kitScreen + key-hint footer): Update, Your kingdom, Bestiary, Statistics, Credits, Leaderboard, Load game
local function openPanel(title, lines)
	closeOverlay()
	local UW, UH = UWH()
	overlay = K.box(root, 0, 0, UW, UH)
	local b = K.screen(overlay, UW, UH, { title = title, close = closeOverlay, fh = 20, ver = GVER })
	local sc = new("ScrollingFrame", { Position = K.U2(b.x, b.y + 1), Size = K.U2(b.w, b.h - 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		ScrollBarImageColor3 = K.KC.goldD, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, overlay)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
	local ts = K.fontPx(0.9)
	for i, l in ipairs(lines) do
		local t = new("TextLabel", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Text = l, RichText = true, TextWrapped = true,
			FontFace = K.BODY, TextSize = ts, TextColor3 = K.KC.txt, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = i }, sc)
		local _ = t
	end
	K.footer(overlay, UW, UH, { { "Esc", "Back" } })
	return overlay
end
local function bestiary()
	local L = {}
	for _, t in ipairs({ "zombie", "husk", "runner", "brute" }) do
		local u = CFG.UNITS[t]
		if u then table.insert(L, string.format("<b>%s</b>   health %d   damage %s   speed %s", (u.name or t), u.hp or 0, tostring(u.dmg or 0), tostring(u.spd or 0))) end
	end
	table.insert(L, "Husks come in every wave, runners from wave 3, a brute every fifth wave.")
	return L
end
local function statistics()
	local ACH = { { "house", "Home Sweet Home" }, { "farm", "A Seedy Place" }, { "storage", "Storage Box" }, { "barracks", "Call to Arms" }, { "wall", "Stone Wall" }, { "tower", "Watchtower" },
		{ "gate", "Open Sesame" }, { "k1", "Monster Hunter" }, { "w1", "Survivor" }, { "academy", "Enchanter" }, { "res", "Getting an Upgrade" }, { "w5", "Night Watch" }, { "k100", "Zombie Slayer" },
		{ "chest", "Treasure Hunter" }, { "boss", "Boss Breaker" }, { "duo5", "Shoulder to Shoulder" }, { "w10", "Monsters Hunted" }, { "k500", "The End?" }, { "flaw", "Not a Scratch" },
		{ "wise", "Wise King" }, { "heir", "Long Live the King" }, { "egg", "Hatchling" }, { "duo10", "Brothers in Arms" }, { "w20", "Unbreakable" }, { "w30", "Last Bastion" },
		{ "k2000", "Bane of the Dead" }, { "col", "Giant Slayer" } }
	local HID = { col = true, heir = true, egg = true }
	local own = "," .. (lp:GetAttribute("Ach") or "") .. ","
	local n, L = 0, {}
	for _, a in ipairs(ACH) do
		local has = own:find("," .. a[1] .. ",", 1, true) ~= nil
		if has then n += 1 end
		if has then table.insert(L, '<font color="#8fe07a">[x]</font> ' .. a[2]) elseif not HID[a[1]] then table.insert(L, '<font color="#777788">[ ] ' .. a[2] .. "</font>") end
	end
	table.insert(L, 1, "Waves held: " .. tostring(State:GetAttribute("Wave") or 0) .. "   Dead slain: " .. tostring(State:GetAttribute("Kills") or 0))
	table.insert(L, 2, "<b>Advancements " .. n .. "/" .. #ACH .. "</b>")
	openPanel("Statistics", L)
end
local function openUpdate()
	openPanel("Update", { "<b>v109</b>  A brighter, richer look: glowing fire and light, warm light at night and stronger effects.",
		"- Fire, lamps, magic and blasts now glow.", "- Lamps and torches cast warm pools of light on the ground at night, and the moon lights the land in blue.",
		"- Blasts come in layers: a fireball, sparks thrown out and rising smoke.", "- Blows land with a flash and sparks; cannon balls trail smoke and thrown stones shed dust." })
	lp:SetAttribute("SeenVer", GVER)
end
local function openLeaderboard()
	local L = {}
	for _, p in ipairs(Players:GetPlayers()) do table.insert(L, p.DisplayName .. "   wave " .. tostring(State:GetAttribute("Wave") or 0)) end
	openPanel("Leaderboard", L)
end

-- settings (settings.js drawSettings): the screen template with three tabs, sections and rows with On / Off chips
local PREF = { quests = true, help = true, shadows = true, sound = true, camspeed = 2, edge = false }
local settings
local setTab = 1
local function applyPrefs()
	Lighting.GlobalShadows = PREF.shadows
	lp:SetAttribute("Help", PREF.help); lp:SetAttribute("Quests", PREF.quests); lp:SetAttribute("CamSpeed", PREF.camspeed); lp:SetAttribute("Sound", PREF.sound)
	game:GetService("SoundService").AmbientReverb = Enum.ReverbType.NoReverb
	for _, s in ipairs(workspace:GetDescendants()) do if s:IsA("Sound") then s.Volume = PREF.sound and 0.5 or 0 end end
end
local ONOFF = { { "On", true }, { "Off", false } }
local TABS = {
	{ "Game", { { "General" }, { "Language", "English" }, { "Quests", ONOFF, "quests" }, { "Help text", ONOFF, "help" } } },
	{ "Display & sound", { { "Display" }, { "Shadows", ONOFF, "shadows" }, { "Sound" }, { "Sound", ONOFF, "sound" } } },
	{ "Controls", { { "Camera" }, { "Camera speed", { { "Slow", 1 }, { "Normal", 2 }, { "Fast", 3 } }, "camspeed" }, { "Mouse and fixed keys" }, { "Move the view", "WASD / arrows" }, { "Turn", "Q  E" },
		{ "Zoom", "Mouse wheel" }, { "Rotate a building", "R" }, { "Select", "Left drag" }, { "Order", "Right click" } } },
}
local function openSettings()
	if settings then settings:Destroy() end
	-- the settings live in their own full-screen gui so they also open over the HUD in game (gear button)
	local sg = new("ScreenGui", { Name = "NaranxiaSettings", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 80, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp.PlayerGui)
	settings = sg
	local sroot = K.root(sg)
	local UW, UH = K.UW(sroot), 360
	local function close() if settings then settings:Destroy() settings = nil end end
	local tabs = {}
	for i, t in ipairs(TABS) do tabs[i] = { t[1], function() if i ~= setTab then setTab = i openSettings() end end } end
	local b = K.screen(sroot, UW, UH, { title = "Settings", close = close, fh = 20, maxW = setTab == 3 and 620 or 500, tabs = tabs, tab = setTab, ver = GVER })
	local list = new("ScrollingFrame", { Position = K.U2(b.x, b.y + 1), Size = K.U2(b.w + 6, b.h - 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		ScrollBarImageColor3 = K.KC.goldD, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, sroot)
	local y = 0
	for i, r in ipairs(TABS[setTab][2]) do
		if #r == 1 then
			if i > 1 then y += 5 end
			K.section(list, 0, y, b.w, r[1])
			y += 14
		elseif type(r[2]) == "string" then
			K.kitRow(list, 0, y, b.w, 20, { label = r[1], value = r[2] })
			y += 23
		else
			local key = r[3]
			if PREF[key] == nil then PREF[key] = false end
			local opts, api = {}, nil
			for k, o in ipairs(r[2]) do
				opts[k] = { o[1], PREF[key] == o[2], function(ix) PREF[key] = r[2][ix][2] applyPrefs() if api then api.choose(ix) end end }
			end
			local _, a = K.kitRow(list, 0, y, b.w, 20, { label = r[1], opts = opts, fn = function()
				-- a click on the row steps to the next choice, like the game
				local ix = 1
				for k, o in ipairs(r[2]) do if PREF[key] == o[2] then ix = k % #r[2] + 1 end end
				PREF[key] = r[2][ix][2] applyPrefs() if api then api.choose(ix) end
			end })
			api = a
			y += 23
		end
	end
	K.footer(sroot, UW, UH, { { "Esc", "Back" }, { "Enter", "Select" } })
end
lp:SetAttribute("OpenSettings", false)
lp:GetAttributeChangedSignal("OpenSettings"):Connect(function() if lp:GetAttribute("OpenSettings") then lp:SetAttribute("OpenSettings", false) openSettings() end end)

-- the lobby (title-menu.js drawLobby): tip banner, logo and splash line, season card, leaderboard card, mode band and Play, compact key buttons
local modes = { { "Solo", "solo" }, { "Co-op", "coop" }, { "Dragon", "dragon" } }
local mi = (#Players:GetPlayers() > 1) and 2 or 1
local play, playL
local soundL
local UI
-- the little pixel figures of the mode band (mode-select.js icon)
local function modeIcon(p, id, cx, cy, u)
	local function fig(x, y, body)
		K.R(p, x - 3 * u, y - 1 * u, 6 * u, 15 * u, hex("1a0f08"))
		K.R(p, x - 2 * u, y, 4 * u, 4 * u, hex("d9a46c"))
		K.R(p, x - 2.5 * u, y + 4 * u, 5 * u, 8 * u, body)
		K.R(p, x - 2.5 * u, y + 4 * u, 5 * u, u, Color3.new(1, 1, 1), 0.22)
	end
	if id == "coop" then fig(cx - 5 * u, cy - 7 * u, hex("2f6fd6")) fig(cx + 5 * u, cy - 7 * u, hex("d6932f"))
	elseif id == "dragon" then fig(cx, cy - 7 * u, hex("3fa64a"))
	else fig(cx, cy - 7 * u, hex("2f6fd6")) end
end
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
		local function sp(dx, dy, c, tr)
			return new("TextLabel", { Position = K.U2(lx + 2 + dx, y + dy), Size = K.U2(320, 16), BackgroundTransparency = 1, Text = MCSPL[2], FontFace = K.BODYS, TextSize = 26,
				TextColor3 = c, TextTransparency = tr, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, UI)
		end
		local s1 = sp(1, 1.5, hex("040308"), 0.25)
		local s2 = sp(0, 0, hex("c8f3ff"), 0)
		local glow = new("UIStroke", { Color = Color3.fromRGB(60, 190, 255), Thickness = 2, Transparency = 0.6 }, s2)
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
	-- season card
	local items = { { "Update", openUpdate, lp:GetAttribute("SeenVer") ~= GVER }, { "Your kingdom", function() openPanel("Your kingdom", { "<b>King " .. lp.DisplayName .. "</b>", "Your colours: blue and gold.", "Hold the castle, raise houses, farms and walls, and train an army against the dead." }) end },
		{ "Leaderboard", openLeaderboard }, { "Gallery", function() openPanel("Gallery", { "Every unit and building of Naranxia is built block by block from the game's own models.", "Peasant, archer, knight, captain, bannerman, guard, King, spearman, scout, engineer, cannon." }) end },
		{ "Bestiary", function() openPanel("Bestiary", bestiary()) end }, { "Statistics", statistics },
		{ "Credits", function() openPanel("Credits", { "<b>Naranxia</b> by King Naraige.", "Hammerdawn Studio.", "Roblox edition of the browser game." }) end } }
	local cw = math.min(184, UW * 0.3)
	local cx0, cy0, rh, lbR = UW - m - cw, 30, 18, 11
	local ch = 31 + #items * (rh + 2) + 5
	local lbN = 0
	-- bottom left: mode band, Play; bottom right: compact buttons flowed in rows
	local pw = math.min(214, math.max(170, UW * 0.33))
	local px, ph = m + 6, 40
	local key = { { "Load game", "l", function() openPanel("Load game", { "Your kingdom lives on this server: when you come back, the castle and everything you built are still standing.", "Saves of the browser game cannot be opened here." }) end },
		{ "Tutorial", "t", function() lp:SetAttribute("OpenGuide", true) end }, { "Options", "o", openSettings },
		{ PREF.sound and "Sound: on" or "Sound: off", "", function() end, false, "sound" }, { "English", "", function() openPanel("Language", { "English" }) end, true } }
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
	-- mode band: current mode | Change
	do
		local band = new("TextButton", { Position = K.U2(px, by), Size = K.U2(pw + 1, 19), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, UI)
		K.R(band, 1, 2, pw, 17, Color3.new(0, 0, 0), 0.4)
		local body = K.R(band, 0, 0, pw, 17, Color3.fromRGB(10, 12, 20), 0.88)
		local gd = K.KC.goldD
		K.R(band, 0, 0, pw, 1, gd, 0.8) K.R(band, 0, 16, pw, 1, gd, 0.8) K.R(band, 0, 0, 1, 17, gd, 0.8) K.R(band, pw - 1, 0, 1, 17, gd, 0.8)
		local chw = math.min(pw * 0.45, math.ceil(pxW("Change", 9)) + 18)
		K.R(band, pw - chw - 1, 3, 1, 11, gd, 0.5)
		local ic = K.box(band, 0, 0, 0, 0)
		modeIcon(ic, modes[mi][2], 11, 8.5, 0.8)
		local ml = K.px(band, modes[mi][1], 22, 9, 10, hex("ffe39a"), { max = pw - chw - 28 })
		local cl = K.px(band, "Change", pw - chw / 2, 9, 9, hex("b8c4d8"), { al = "center", max = chw - 6 })
		band.MouseEnter:Connect(function() body.BackgroundColor3 = Color3.fromRGB(30, 36, 54) body.BackgroundTransparency = 0.05 cl.TextColor3 = Color3.new(1, 1, 1) end)
		band.MouseLeave:Connect(function() body.BackgroundColor3 = Color3.fromRGB(10, 12, 20) body.BackgroundTransparency = 0.12 cl.TextColor3 = hex("b8c4d8") end)
		band.MouseButton1Click:Connect(function()
			mi = mi % #modes + 1
			ml.Text = modes[mi][1]
			ic:ClearAllChildren()
			modeIcon(ic, modes[mi][2], 11, 8.5, 0.8)
		end)
	end
	play, playL = K.bevelBtn(UI, px, py, pw, ph, State:GetAttribute("Started") and "Join the kingdom" or "Play", "go", function() start() end, { sc = 1.05 })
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
				K.bevelBtn(UI, x, yy, w, kh, k[1], "dark", k[3], { sc = 0.9, al = "left", icw = 1.4, flag = "gb" })
			else
				local _, l = K.bevelBtn(UI, x, yy, w, kh, k[1], "dark", k[5] == "sound" and function()
					PREF.sound = not PREF.sound
					applyPrefs()
					if soundL then soundL.Text = PREF.sound and "Sound: on" or "Sound: off" end
				end or k[3], { sc = 0.95, key = k[2] ~= "" and string.upper(k[2]) or nil, al = k[2] ~= "" and "left" or nil })
				if k[5] == "sound" then soundL = l end
			end
			x += w + kg
		end
	end
	-- season card: version, season, the season bar, the menu rows
	K.kitCard(UI, cx0, cy0, cw, ch)
	K.px(UI, GVER, cx0 + 8, cy0 + 9, 9, K.KC.gold, { max = 60 })
	K.T(UI, "Spring", cx0 + cw - 8, cy0 + 5, 0.78, SEASC[1], { al = "right", w = 100 })
	K.R(UI, cx0 + 8, cy0 + 18, cw - 16, 5, hex("0c0d12"))
	for i = 1, 3 do K.R(UI, cx0 + 8 + math.round((cw - 16) * i / 4), cy0 + 18, 1, 5, Color3.new(0, 0, 0), 0.5) end
	local ry = cy0 + 29
	for _, it in ipairs(items) do
		if not (lbN > 0 and it[1] == "Leaderboard") then
			local row = K.kitRow(UI, cx0 + 5, ry, cw - 10, rh, { label = it[1], fn = it[2], sc = 0.82 })
			if it[3] then K.newPill(row, cw - 10 - 8, rh / 2, true) end
			ry += rh + 2
		end
	end
	if lbN > 0 then
		-- leaderboard card: title row and the top 10 (none kept on Roblox yet: "No record yet")
		local ly2 = cy0 + ch + 6
		local lh2 = rh + 10 + 1 * lbR + 5
		K.kitCard(UI, cx0, ly2, cw, lh2)
		K.kitRow(UI, cx0 + 5, ly2 + 4, cw - 10, rh, { label = "Leaderboard", fn = openLeaderboard, sc = 0.82 })
		K.R(UI, cx0 + 8, ly2 + rh + 6, cw - 16, 1, K.KC.goldD, 0.35)
		K.T(UI, "No record yet", cx0 + 9, ly2 + rh + 10 + lbR / 2 - 5, 0.72, hex("c4a37a"))
	end
	-- key hints between Play and the buttons
	if kLeft - (px + pw) > 190 and not UIS.TouchEnabled then
		K.footer(UI, UW, UH, { { "^v", "Move" }, { "Enter", "Select" } }, { cy = UH - m - 4 - kh / 2, cx = (px + pw + kLeft) / 2, band = false })
	end
end
build()
root:GetAttributeChangedSignal("UW"):Connect(function() if root.Visible then build() end end)

-- leaving the title: the menu fades as one layer (CanvasGroup), the dusk shade after it
function start()
	if not gui.Enabled or not root.Visible then return end
	Cmd:FireServer("play")
	if modes[mi][2] == "dragon" then Cmd:FireServer("role", "dragon") end
	closeOverlay()
	TS:Create(shade, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	TS:Create(root, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
	task.wait(0.6)
	root.Visible = false; shade.Visible = false
	lp:SetAttribute("Title", false)
	local h = lp.PlayerGui:FindFirstChild("NaranxiaHUD") if h then h.Enabled = true end
end
UIS.InputBegan:Connect(function(io, gpe)
	if gpe then return end
	if io.KeyCode == Enum.KeyCode.Escape or io.KeyCode == Enum.KeyCode.Backspace then
		if settings then settings:Destroy() settings = nil elseif overlay then closeOverlay() elseif not lp:GetAttribute("Title") then openSettings() end
	elseif lp:GetAttribute("Title") and io.KeyCode ~= Enum.KeyCode.O then
		if io.KeyCode == Enum.KeyCode.Return then start()
		elseif io.KeyCode == Enum.KeyCode.T and not overlay and not settings then lp:SetAttribute("OpenGuide", true)
		elseif io.KeyCode == Enum.KeyCode.L and not overlay and not settings then openPanel("Load game", { "Your kingdom lives on this server: when you come back, the castle and everything you built are still standing.", "Saves of the browser game cannot be opened here." })
		end
	elseif io.KeyCode == Enum.KeyCode.O and not settings then
		openSettings()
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
local function playLabel() if playL then playL.Text = State:GetAttribute("Started") and "Join the kingdom" or "Play" end end
State:GetAttributeChangedSignal("Started"):Connect(playLabel)
playLabel()

-- SITEPICKER: choose where to found the kingdom (game ui/site-picker.js drawPicker: title strip with Turn castle / World map, bottom panel with
-- the map code pills, Random spot, New map, Back, Daily map, Found kingdom, the Map # line and the hint)
local picker
local function b36(n)
	local d, s = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ", ""
	n = math.floor(n)
	repeat local r = n % 36 s = d:sub(r + 1, r + 1) .. s n = n // 36 until n == 0
	return s
end
local function mapCode() local n = State:GetAttribute("MapCode") return (n and n > 0) and ("NX-" .. b36(n)) or "" end
local function fromCode(s)
	local c = string.match(string.upper(tostring(s or "")), "^%s*NX%-([0-9A-Z]+)%s*$")
	if not c or #c > 7 then return nil end
	local n = tonumber(c, 36)
	if n and n > 0 and n < 4294967296 then return n end
	return nil
end
local function openPicker()
	if State:GetAttribute("Founded") or (State:GetAttribute("Wave") or 0) > 0 then return end
	lp:SetAttribute("KingCam", false)
	lp:SetAttribute("Picking", true)
	picker = new("ScreenGui", { Name = "NaranxiaPicker", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp.PlayerGui)
	local proot = K.root(picker)
	local ghost = Instance.new("Part")
	ghost.Anchored = true; ghost.CanCollide = false; ghost.CanQuery = false; ghost.Transparency = 0.5; ghost.Color = Color3.fromRGB(90, 220, 90)
	ghost.Size = Vector3.new(80, 2, 80); ghost.Material = Enum.Material.SmoothPlastic; ghost.Parent = workspace
	-- the door side of the castle (Turn castle turns it a quarter turn)
	local door = Instance.new("Part")
	door.Anchored = true; door.CanCollide = false; door.CanQuery = false; door.Transparency = 0.3; door.Color = Color3.fromRGB(240, 205, 115)
	door.Size = Vector3.new(16, 2.4, 6); door.Material = Enum.Material.SmoothPlastic; door.Parent = ghost
	local cp = State:GetAttribute("CastlePos") or Vector3.zero
	local spot = Vector3.new(cp.X, cp.Y, cp.Z)
	local rot = 0
	local PC = { t = spot, yaw = 0, pitch = 0.9, dist = 260, world = false }
	local msgT = "" -- pickMsg: a red line in place of Map # (clipboard, bad site)
	local function place()
		local cf = CFrame.new(spot + Vector3.new(0, 1, 0)) * CFrame.Angles(0, -rot * math.pi / 2, 0)
		ghost.CFrame = cf
		door.CFrame = cf * CFrame.new(0, 0.3, 40)
	end
	place()
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
	local function refreshRp() rp.FilterDescendantsInstances = { workspace:FindFirstChild("VoxelWorld") } end
	refreshRp()
	local function randomSite()
		for _ = 1, 40 do
			local a, r = math.random() * 6.28, math.random() * 500
			local o = Vector3.new(cp.X + math.cos(a) * r, 600, cp.Z + math.sin(a) * r)
			local h = workspace:Raycast(o, Vector3.new(0, -1200, 0), rp)
			if h and h.Normal.Y > 0.95 then spot = h.Position place() PC.t = spot break end
		end
	end

	local UW, UH
	local UIp
	local mapL, hintL, codeA, worldA
	local function setMsg(s) msgT = s or "" end
	-- the code box: Roblox cannot read or write the clipboard, so the code shows in a text box (Ctrl+C / Ctrl+V)
	local function codeBox(text, editable, onDone)
		local old = proot:FindFirstChild("CodeBox") if old then old:Destroy() end
		local pw = math.min(UW - 12, 600)
		local px = (UW - pw) / 2
		local tb = new("TextBox", { Name = "CodeBox", Position = K.U2(px + 8, UH - 50 - 6 - 22 - 22), Size = K.U2(150 * 2 + 5, 18), BackgroundColor3 = hex("12141b"), BorderSizePixel = 0,
			Text = text, PlaceholderText = "NX-...", ClearTextOnFocus = false, TextEditable = true, FontFace = K.PIX, TextSize = 14, TextColor3 = hex("f2e4c4") }, proot)
		new("UIStroke", { Color = hex("c9a24f"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tb)
		tb:CaptureFocus()
		tb.SelectionStart = 1
		tb.CursorPosition = #tb.Text + 1
		tb.FocusLost:Connect(function(enter)
			if onDone and enter then onDone(tb.Text) end
			tb:Destroy()
		end)
	end
	local function buildUI()
		if UIp then UIp:Destroy() end
		UW, UH = K.UW(proot), 360
		UIp = K.box(proot, 0, 0, UW, UH)
		local pw = math.min(UW - 12, 600)
		local px, ph = (UW - pw) / 2, 50
		local py = UH - ph - 6
		local rw = pw >= 420 and 112 or 0
		-- title strip
		K.panFrame(UIp, px, 5, pw, 22)
		K.icon(UIp, "home", px + 8, 8, 15)
		K.px(UIp, "Choose where to found your kingdom", px + 26, 16, 11, K.KC.gold, { max = pw - (pw >= 300 and 132 or 34) - rw })
		if pw >= 300 then
			local _, _, a = K.plate(UIp, px + pw - 96, 7, 90, 18, PC.world and "Castle view" or "World map", "rest", function()
				PC.world = not PC.world
				if worldA then worldA.text(PC.world and "Castle view" or "World map") end
			end, { icon = "map", sc = 0.8 })
			worldA = a
		end
		if rw > 0 then
			K.plate(UIp, px + pw - 96 - rw, 7, rw - 6, 18, "Turn castle [R]", "rest", function() rot = (rot + 1) % 4 place() setMsg("") end, { icon = "rotate", sc = 0.8 })
		end
		-- bottom panel
		K.panFrame(UIp, px, py, pw, ph)
		local by = py + 7
		local bw = math.min(92, (pw - 24) / 4)
		K.plate(UIp, px + 8, by, bw, 18, "Random spot", "rest", function() randomSite() setMsg("") end, { icon = "dice", sc = 0.85 })
		K.plate(UIp, px + 8 + bw + 5, by, bw, 18, "New map", "rest", function() Cmd:FireServer("newmap") setMsg("") end, { icon = "map", sc = 0.85 })
		K.plate(UIp, px + 8 + (bw + 5) * 2, by, bw, 18, "Back", "rest", function() lp:SetAttribute("PickBack", true) end, { sc = 0.85 })
		if pw >= 560 then
			K.plate(UIp, px + 8 + (bw + 5) * 3, by, bw, 18, "Daily map", "rest", function() Cmd:FireServer("newmap", "daily") setMsg("") end, { icon = "map", sc = 0.85 })
			-- the code of this map: copy it for a friend, paste one to play the same island
			local cw = math.min(150, bw * 1.6)
			local cy = by - 22
			local code = mapCode()
			local _, _, a = K.plate(UIp, px + 8, cy, cw, 16, code ~= "" and "Copy map code" or "New map: then copy its code", "rest", function()
				local c = mapCode()
				if c ~= "" then codeBox(c, false, nil) setMsg("Map code copied") end
			end, { sc = 0.72, dis = code == "" })
			codeA = a
			K.plate(UIp, px + 8 + cw + 5, cy, cw, 16, "Paste map code", "rest", function()
				codeBox("", true, function(s)
					local n = fromCode(s)
					if not n then setMsg("No map code in the clipboard") return end
					Cmd:FireServer("newmap", n)
					setMsg("")
				end)
			end, { sc = 0.72 })
		end
		local sw = math.max(44, math.min(140, pw - 16 - (bw + 5) * (pw >= 560 and 4 or 3)))
		K.bevelBtn(UIp, px + pw - 8 - sw, by - 1, sw, 20, "Found kingdom", "go", function()
			if workspace:GetAttribute("MapBusy") then return end
			Cmd:FireServer("found", spot.X, spot.Z, rot)
		end, { sc = 0.9 })
		mapL = K.T(UIp, "", px + 8, py + 31, 0.8, hex("b59773"), { w = pw - 16 })
		hintL = K.T(UIp, "", px + 8, py + 40, 0.7, hex("b59773"), { w = pw - 16, fit = true })
	end
	buildUI()
	proot:GetAttributeChangedSignal("UW"):Connect(buildUI)
	-- a new island (New map / Daily map / a pasted code): the server rebuilds it, the spot goes back to its castle site
	local function onNewMap()
		refreshRp()
		cp = State:GetAttribute("CastlePos") or cp
		spot = Vector3.new(cp.X, cp.Y, cp.Z)
		PC.t = spot
		place()
		buildUI()
	end
	local mapConn = State:GetAttributeChangedSignal("CastlePos"):Connect(onNewMap)
	-- the picker's camera (game: centred on the chosen spot, seen from the south at about 50 degrees): WASD / arrows move, wheel zooms, Q E or right drag turn;
	-- World map: the same spot seen from high above
	local cam = workspace.CurrentCamera
	local held = {}
	local hover = nil
	local RS2 = game:GetService("RunService")
	RS2:BindToRenderStep("NaranxiaPickerCam", Enum.RenderPriority.Camera.Value + 30, function(dt)
		if not lp:GetAttribute("Picking") then return end
		local mv = Vector3.zero
		local f, r = Vector3.new(-math.sin(PC.yaw), 0, -math.cos(PC.yaw)), Vector3.new(math.cos(PC.yaw), 0, -math.sin(PC.yaw))
		if held.W or held.Up then mv += f end
		if held.S or held.Down then mv -= f end
		if held.D or held.Right then mv += r end
		if held.A or held.Left then mv -= r end
		if held.Q then PC.yaw += dt * 1.6 end
		if held.E then PC.yaw -= dt * 1.6 end
		if held.MouseButton2 then local d = UIS:GetMouseDelta() PC.yaw -= d.X * 0.006 end
		local dist = PC.world and 900 or PC.dist
		local pitch = PC.world and 1.45 or PC.pitch
		PC.t += mv * dt * dist * 0.9
		local cp2 = math.cos(pitch)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 42
		cam.CFrame = CFrame.lookAt(PC.t + Vector3.new(math.sin(PC.yaw) * cp2 * dist, math.sin(pitch) * dist, math.cos(PC.yaw) * cp2 * dist), PC.t)
		-- the line under the buttons: message, or what the site under the mouse is worth, or the map number
		if mapL then
			local ml = UIS:GetMouseLocation()
			local ray = cam:ViewportPointToRay(ml.X, ml.Y)
			local h = workspace:Raycast(ray.Origin, ray.Direction * 3000, rp)
			hover = h and { ok = h.Normal.Y > 0.95 and not (h.Instance.Color.B > h.Instance.Color.R * 1.3 and h.Instance.Color.B > h.Instance.Color.G) } or nil
			if workspace:GetAttribute("MapBusy") then
				mapL.Text = "Generating the island..." mapL.TextColor3 = hex("b59773")
			elseif msgT ~= "" then
				mapL.Text = msgT mapL.TextColor3 = hex("ff9a9a")
			elseif hover then
				mapL.Text = hover.ok and "Good site - click to place your castle here" or "Not suitable: needs dry, gentle land away from the edge"
				mapL.TextColor3 = hover.ok and hex("9ff0b0") or hex("b59773")
			else
				mapL.Text = "Map #" .. tostring(workspace:GetAttribute("MapNum") or State:GetAttribute("Seed") or "") mapL.TextColor3 = hex("b59773")
			end
			hintL.Text = PC.world and "Left drag: move   Right drag: rotate   Wheel: zoom" or "Click to place the castle  -  drag / WASD: move   Right drag: rotate   Wheel: zoom"
		end
	end)
	local keyConn = UIS.InputBegan:Connect(function(io, gpe)
		if gpe then return end
		if io.UserInputType == Enum.UserInputType.MouseButton2 then held.MouseButton2 = true UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition return end
		if io.KeyCode == Enum.KeyCode.R then rot = (rot + 1) % 4 place() setMsg("") end
		if io.KeyCode then held[io.KeyCode.Name] = true end
	end)
	local keyUp = UIS.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton2 then held.MouseButton2 = nil UIS.MouseBehavior = Enum.MouseBehavior.Default return end
		if io.KeyCode then held[io.KeyCode.Name] = nil end
	end)
	local wheel = UIS.InputChanged:Connect(function(io, gpe)
		if not gpe and io.UserInputType == Enum.UserInputType.MouseWheel then PC.dist = math.clamp(PC.dist * (io.Position.Z > 0 and 0.88 or 1.14), 110, 700) end
	end)
	local conn = UIS.InputBegan:Connect(function(io, gpe)
		if gpe or io.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local ml = UIS:GetMouseLocation()
		local r = workspace.CurrentCamera:ViewportPointToRay(ml.X, ml.Y)
		local h = workspace:Raycast(r.Origin, r.Direction * 3000, rp)
		if h then spot = h.Position place() setMsg("") end
	end)
	local function teardown()
		conn:Disconnect(); RS2:UnbindFromRenderStep("NaranxiaPickerCam"); keyConn:Disconnect(); keyUp:Disconnect(); wheel:Disconnect(); mapConn:Disconnect()
		ghost:Destroy(); picker:Destroy(); picker = nil
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		cam.CameraType = Enum.CameraType.Custom; cam.FieldOfView = 70
		lp:SetAttribute("Picking", false)
	end
	local done, back
	done = State:GetAttributeChangedSignal("Founded"):Connect(function()
		if not State:GetAttribute("Founded") then return end
		done:Disconnect(); back:Disconnect()
		teardown()
		lp:SetAttribute("KingCam", true)
	end)
	-- Back: return to the title (the same fresh title and cinematic as Quit to title of the game menu)
	lp:SetAttribute("PickBack", false)
	back = lp:GetAttributeChangedSignal("PickBack"):Connect(function()
		if not lp:GetAttribute("PickBack") then return end
		lp:SetAttribute("PickBack", false)
		done:Disconnect(); back:Disconnect()
		teardown()
		local ps = lp:FindFirstChild("PlayerScripts")
		local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
		local tpl, ts = SPS:FindFirstChild("NaranxiaTitle"), SPS:FindFirstChild("NaranxiaTitleScene")
		if not (ps and tpl) then return end
		-- the windows hidden while picking come back (they hide themselves on the title), the HUD stays off
		for g in pairs(HIDDENBYPICK) do if g.Parent and g.Name ~= "NaranxiaHUD" then g.Enabled = true end end
		lp:SetAttribute("Title", true)
		local old2 = ps:FindFirstChild("NaranxiaTitleScene")
		if old2 then old2:Destroy() end
		if ts then ts:Clone().Parent = ps end
		gui:Destroy()
		tpl:Clone().Parent = ps
		script:Destroy()
	end)
end
lp:GetAttributeChangedSignal("Title"):Connect(function() if not lp:GetAttribute("Title") then task.wait(0.3) openPicker() end end)
