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

local PANEL, ROW, ROWH = Color3.fromRGB(27, 30, 38), Color3.fromRGB(44, 48, 60), Color3.fromRGB(60, 66, 82)
local GOLD, YEL, GREEN = Color3.fromRGB(196, 158, 76), Color3.fromRGB(240, 196, 64), Color3.fromRGB(78, 178, 60)
local PIX, BODY = Enum.Font.Arcade, Enum.Font.BuilderSansMedium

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
local function rim(o, col, th) new("UIStroke", { Color = col or GOLD, Thickness = th or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 3) }, o) end
local function text(parent, pos, size, str, ts, col, font, align)
	return new("TextLabel", { Position = pos, Size = size, BackgroundTransparency = 1, Text = str, TextSize = ts or 18, TextColor3 = col or Color3.new(1, 1, 1),
		Font = font or BODY, TextXAlignment = align or Enum.TextXAlignment.Left, TextWrapped = true }, parent)
end
local function panel(parent, pos, size)
	local f = new("Frame", { Position = pos, Size = size, BackgroundColor3 = PANEL, BackgroundTransparency = 0.08, BorderSizePixel = 0 }, parent)
	rim(f, GOLD, 2); corner(f, 2)
	return f
end
local function rowButton(parent, pos, size, str, font, ts)
	local b = new("TextButton", { Position = pos, Size = size, BackgroundColor3 = ROW, AutoButtonColor = false, BorderSizePixel = 0, Text = "", ClipsDescendants = true }, parent)
	corner(b, 2)
	new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = Color3.fromRGB(20, 22, 28), BorderSizePixel = 0 }, b)
	local l = text(b, UDim2.new(0, 18, 0, 0), UDim2.new(1, -36, 1, 0), str, ts or 17, Color3.new(1, 1, 1), font)
	b.MouseEnter:Connect(function() b.BackgroundColor3 = ROWH end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = ROW end)
	return b, l
end
local function keycap(parent, pos, str)
	local k = new("TextLabel", { Position = pos, Size = UDim2.new(0, 22, 0, 22), BackgroundColor3 = Color3.fromRGB(30, 33, 42), Text = str, TextColor3 = Color3.new(1, 1, 1), Font = PIX, TextSize = 13, BorderSizePixel = 0 }, parent)
	rim(k, Color3.fromRGB(150, 156, 170), 1); corner(k, 3)
	return k
end

-- shade over the orbiting castle, darker at the bottom like the game's dusk title
local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(46, 16, 18), BackgroundTransparency = 0.25, BorderSizePixel = 0 }, gui)
new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0.45) }) }, shade)
local root = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)

-- logo
local logo = text(root, UDim2.new(0, 34, 0, 44), UDim2.new(0, 620, 0, 110), "NARANXIA", 110, Color3.new(1, 1, 1), PIX)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 120)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(250, 168, 50)), ColorSequenceKeypoint.new(1, Color3.fromRGB(214, 96, 28)) }) }, logo)
new("UIStroke", { Color = Color3.fromRGB(60, 24, 10), Thickness = 4 }, logo)
local tip = text(root, UDim2.new(0, 44, 0, 146), UDim2.new(0, 520, 0, 32), "Also try Co-op! Invite your friends to the server.", 24, Color3.fromRGB(176, 226, 250), Enum.Font.BuilderSansBold)

-- hint banner on top
local hint = panel(root, UDim2.new(0.5, -265, 0, 12), UDim2.new(0, 530, 0, 32))
local HINTS = { "Build a house in the Town menu to raise your population limit", "Peasants gather wood, stone and gold on their own", "Walls and gates hold the dead while your archers shoot",
	"Research iron at the academy for stronger knights", "The King heals the men around him", "Call the wave early for a bigger reward" }
local hintL = text(hint, UDim2.new(0, 16, 0, 0), UDim2.new(1, -32, 1, 0), HINTS[1], 17, Color3.new(1, 1, 1), BODY, Enum.TextXAlignment.Center)
task.spawn(function() local i = 1 while gui.Parent do task.wait(7) i = i % #HINTS + 1 hintL.Text = HINTS[i] end end)

-- side menu
local menu = panel(root, UDim2.new(1, -392, 0, 60), UDim2.new(0, 368, 0, 290))
text(menu, UDim2.new(0, 16, 0, 6), UDim2.new(0, 100, 0, 26), "v109", 16, YEL, PIX)
local MONTH = os.date("*t").month
local SEASON = "Spring"
text(menu, UDim2.new(1, -116, 0, 6), UDim2.new(0, 100, 0, 26), SEASON, 17, Color3.fromRGB(140, 220, 120), BODY, Enum.TextXAlignment.Right)
local overlay -- the open sub panel
local function closeOverlay() if overlay then overlay:Destroy() overlay = nil end end
local function openPanel(title, lines)
	closeOverlay()
	overlay = panel(root, UDim2.new(0.5, -330, 0.5, -230), UDim2.new(0, 660, 0, 460))
	overlay.ZIndex = 5
	text(overlay, UDim2.new(0, 28, 0, 18), UDim2.new(1, -90, 0, 50), title, 40, YEL, PIX)
	local x = new("TextButton", { Position = UDim2.new(1, -54, 0, 16), Size = UDim2.new(0, 38, 0, 38), BackgroundColor3 = ROW, Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = PIX, TextSize = 20, BorderSizePixel = 0 }, overlay)
	rim(x, Color3.fromRGB(90, 96, 110), 1); corner(x, 3)
	x.MouseButton1Click:Connect(closeOverlay)
	local sc = new("ScrollingFrame", { Position = UDim2.new(0, 28, 0, 80), Size = UDim2.new(1, -56, 1, -100), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		ScrollBarImageColor3 = GOLD, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, overlay)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
	for i, l in ipairs(lines) do
		local t = text(sc, UDim2.new(), UDim2.new(1, -12, 0, 0), l, 19, Color3.fromRGB(226, 226, 232))
		t.AutomaticSize = Enum.AutomaticSize.Y; t.LayoutOrder = i; t.RichText = true
	end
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
local MENU = {
	{ "Update", function() openPanel("Update", { "<b>v109</b>  A brighter, richer look: glowing fire and light, warm light at night and stronger effects.",
		"- Fire, lamps, magic and blasts now glow.", "- Lamps and torches cast warm pools of light on the ground at night, and the moon lights the land in blue.",
		"- Blasts come in layers: a fireball, sparks thrown out and rising smoke.", "- Blows land with a flash and sparks; cannon balls trail smoke and thrown stones shed dust." }) end, true },
	{ "Your kingdom", function() openPanel("Your kingdom", { "<b>King " .. lp.DisplayName .. "</b>", "Your colours: blue and gold.", "Hold the castle, raise houses, farms and walls, and train an army against the dead." }) end },
	{ "Gallery", function() openPanel("Gallery", { "Every unit and building of Naranxia is built block by block from the game's own models.", "Peasant, archer, knight, captain, bannerman, guard, King, spearman, scout, engineer, cannon." }) end },
	{ "Bestiary", function() openPanel("Bestiary", bestiary()) end },
	{ "Statistics", function() -- ACHLIST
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
	end },
	{ "Credits", function() openPanel("Credits", { "<b>Naranxia</b> by King Naraige.", "Hammerdawn Studio.", "Roblox edition of the browser game." }) end },
}
for i, m in ipairs(MENU) do
	local b = rowButton(menu, UDim2.new(0, 10, 0, 38 + (i - 1) * 40), UDim2.new(1, -20, 0, 36), m[1])
	if m[3] then
		local n = new("TextLabel", { Position = UDim2.new(1, -62, 0.5, -11), Size = UDim2.new(0, 48, 0, 22), BackgroundColor3 = YEL, Text = "NEW", Font = PIX, TextSize = 12, TextColor3 = Color3.fromRGB(40, 30, 10), BorderSizePixel = 0 }, b)
		rim(n, Color3.fromRGB(120, 90, 20), 1)
	end
	b.MouseButton1Click:Connect(m[2])
end
local board = panel(root, UDim2.new(1, -392, 0, 386), UDim2.new(0, 368, 0, 86))
local lb = rowButton(board, UDim2.new(0, 10, 0, 8), UDim2.new(1, -20, 0, 34), "Leaderboard")
local rec = text(board, UDim2.new(0, 18, 0, 50), UDim2.new(1, -36, 0, 26), "No record yet", 16, Color3.fromRGB(190, 190, 200))
lb.MouseButton1Click:Connect(function()
	local L = {}
	for _, p in ipairs(Players:GetPlayers()) do table.insert(L, p.DisplayName .. "   wave " .. tostring(State:GetAttribute("Wave") or 0)) end
	openPanel("Leaderboard", L)
end)

-- mode and Play
local mode = panel(root, UDim2.new(0, 36, 1, -154), UDim2.new(0, 422, 0, 32))
local modes = { "Solo", "Co-op", "Dragon" }
local mi = (#Players:GetPlayers() > 1) and 2 or 1
local modeL = text(mode, UDim2.new(0, 44, 0, 0), UDim2.new(0, 200, 1, 0), modes[mi], 18, Color3.new(1, 1, 1), PIX)
new("Frame", { Position = UDim2.new(0, 22, 0.5, -9), Size = UDim2.new(0, 6, 0, 18), BackgroundColor3 = Color3.fromRGB(70, 130, 230), BorderSizePixel = 0 }, mode)
new("Frame", { Position = UDim2.new(1, -102, 0, 6), Size = UDim2.new(0, 1, 1, -12), BackgroundColor3 = Color3.fromRGB(120, 110, 90), BorderSizePixel = 0 }, mode)
local ch = new("TextButton", { Position = UDim2.new(1, -100, 0, 0), Size = UDim2.new(0, 100, 1, 0), BackgroundTransparency = 1, Text = "Change", Font = PIX, TextSize = 16, TextColor3 = Color3.fromRGB(220, 220, 220) }, mode)
ch.MouseButton1Click:Connect(function() mi = mi % #modes + 1 modeL.Text = modes[mi] end)
local play = new("TextButton", { Position = UDim2.new(0, 36, 1, -112), Size = UDim2.new(0, 422, 0, 80), BackgroundColor3 = GREEN, Text = "Play", Font = PIX, TextSize = 40, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, BorderSizePixel = 0 }, root)
new("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = Color3.fromRGB(130, 220, 100), BorderSizePixel = 0 }, play)
new("Frame", { Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 1, -6), BackgroundColor3 = Color3.fromRGB(40, 110, 30), BorderSizePixel = 0 }, play)
new("UIStroke", { Color = Color3.fromRGB(20, 50, 16), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, play)
rim(play, Color3.fromRGB(28, 70, 22), 3); corner(play, 3)
play.MouseEnter:Connect(function() play.Size = UDim2.new(0, 428, 0, 82) end)
play.MouseLeave:Connect(function() play.Size = UDim2.new(0, 422, 0, 80) end)

-- settings (Options), same rows and On / Off chips as the game
local PREF = { quests = true, help = true, shadows = true, sound = true, camspeed = 2, edge = false }
local settings
local function chips(row, opts, get, set)
	local n = #opts
	local w = 0
	for i = n, 1, -1 do
		local o = opts[i]
		local cw = math.max(56, #o[1] * 9 + 24)
		w += cw + 6
		local b = new("TextButton", { Position = UDim2.new(1, -w - 10, 0.5, -14), Size = UDim2.new(0, cw, 0, 28), BorderSizePixel = 0, Text = o[1], Font = BODY, TextSize = 16, AutoButtonColor = false }, row)
		local function paint() local on = get() == o[2] b.BackgroundColor3 = on and YEL or Color3.fromRGB(32, 35, 44) b.TextColor3 = on and Color3.fromRGB(40, 30, 10) or Color3.fromRGB(220, 220, 225) end
		paint()
		b.MouseButton1Click:Connect(function() set(o[2]) for _, s in ipairs(row:GetChildren()) do if s:IsA("TextButton") and s:GetAttribute("p") then s:GetAttribute("p") end end row:SetAttribute("v", tostring(o[2])) end)
		row:GetAttributeChangedSignal("v"):Connect(paint)
	end
end
local ONOFF = { { "On", true }, { "Off", false } }
local function applyPrefs()
	Lighting.GlobalShadows = PREF.shadows
	lp:SetAttribute("Help", PREF.help); lp:SetAttribute("Quests", PREF.quests); lp:SetAttribute("CamSpeed", PREF.camspeed); lp:SetAttribute("Sound", PREF.sound)
	game:GetService("SoundService").AmbientReverb = Enum.ReverbType.NoReverb
	for _, s in ipairs(workspace:GetDescendants()) do if s:IsA("Sound") then s.Volume = PREF.sound and 0.5 or 0 end end
end
local TABS = {
	{ "Game", { { "GENERAL" }, { "Language", "English" }, { "Quests", ONOFF, "quests" }, { "Help text", ONOFF, "help" } } },
	{ "Display & sound", { { "DISPLAY" }, { "Shadows", ONOFF, "shadows" }, { "SOUND" }, { "Sound", ONOFF, "sound" } } },
	{ "Controls", { { "CAMERA" }, { "Camera speed", { { "Slow", 1 }, { "Normal", 2 }, { "Fast", 3 } }, "camspeed" }, { "KEYS" }, { "Move the view", "WASD / arrows" }, { "Turn", "Q  E" }, { "Zoom", "Mouse wheel" }, { "Rotate a building", "R" }, { "Select", "Left drag" }, { "Order", "Right click" } } },
}
local function openSettings()
	if settings then settings:Destroy() end
	settings = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(18, 18, 24), BackgroundTransparency = 0.02, BorderSizePixel = 0, ZIndex = 10 }, gui)
	local box = new("Frame", { Position = UDim2.new(0, 18, 0, 16), Size = UDim2.new(1, -36, 1, -76), BackgroundTransparency = 1 }, settings)
	rim(box, GOLD, 2)
	text(settings, UDim2.new(0, 142, 0, 36), UDim2.new(0, 400, 0, 18), "v109 · NARANXIA", 13, Color3.fromRGB(170, 170, 180), PIX)
	local tl = text(settings, UDim2.new(0, 140, 0, 54), UDim2.new(0, 500, 0, 54), "Settings", 46, Color3.new(1, 1, 1), PIX)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 220, 110), Color3.fromRGB(236, 120, 40)) }, tl)
	local x = new("TextButton", { Position = UDim2.new(1, -78, 0, 40), Size = UDim2.new(0, 38, 0, 38), BackgroundColor3 = ROW, Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = PIX, TextSize = 20, BorderSizePixel = 0 }, settings)
	rim(x, Color3.fromRGB(90, 96, 110), 1)
	x.MouseButton1Click:Connect(function() settings:Destroy() settings = nil end)
	local body = new("ScrollingFrame", { Position = UDim2.new(0, 140, 0, 182), Size = UDim2.new(1, -280, 1, -260), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, settings)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
	local tabBtns = {}
	local function show(ti)
		for _, c in ipairs(body:GetChildren()) do if not c:IsA("UIListLayout") then c:Destroy() end end
		for i, b in ipairs(tabBtns) do b.BackgroundColor3 = (i == ti) and GREEN or ROW end
		for i, r in ipairs(TABS[ti][2]) do
			if #r == 1 then
				local h = text(body, UDim2.new(), UDim2.new(1, -12, 0, 26), r[1], 13, Color3.fromRGB(200, 170, 110), PIX)
				h.LayoutOrder = i
			else
				local row = new("Frame", { Size = UDim2.new(1, -12, 0, 40), BackgroundColor3 = ROW, BorderSizePixel = 0, LayoutOrder = i }, body)
				new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = Color3.fromRGB(20, 22, 28), BorderSizePixel = 0 }, row)
				text(row, UDim2.new(0, 18, 0, 0), UDim2.new(0.6, 0, 1, 0), r[1], 19)
				if type(r[2]) == "string" then
					text(row, UDim2.new(0.5, 0, 0, 0), UDim2.new(0.5, -18, 1, 0), r[2], 18, YEL, BODY, Enum.TextXAlignment.Right)
				else
					local key = r[3]
					if PREF[key] == nil then PREF[key] = false end
					chips(row, r[2], function() return PREF[key] end, function(v) PREF[key] = v applyPrefs() end)
				end
			end
		end
	end
	for i, t in ipairs(TABS) do
		local b = new("TextButton", { Position = UDim2.new(0, 140 + (i - 1) * 308, 0, 120), Size = UDim2.new(0, 300, 0, 42), BackgroundColor3 = ROW, Text = t[1], Font = PIX, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AutoButtonColor = false }, settings)
		rim(b, Color3.fromRGB(20, 22, 28), 2); corner(b, 3)
		tabBtns[i] = b
		b.MouseButton1Click:Connect(function() show(i) end)
	end
	new("Frame", { Position = UDim2.new(0, 140, 0, 172), Size = UDim2.new(1, -280, 0, 1), BackgroundColor3 = Color3.fromRGB(120, 100, 60), BorderSizePixel = 0 }, settings)
	local foot = new("Frame", { Position = UDim2.new(0, 0, 1, -44), Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.fromRGB(22, 22, 28), BorderSizePixel = 0 }, settings)
	new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, foot)
	keycap(foot, UDim2.new(0.5, -120, 0.5, -11), "Bksp").Size = UDim2.new(0, 46, 0, 22)
	text(foot, UDim2.new(0.5, -66, 0, 0), UDim2.new(0, 60, 1, 0), "Back", 17)
	show(1)
end
lp:SetAttribute("OpenSettings", false)
lp:GetAttributeChangedSignal("OpenSettings"):Connect(function() if lp:GetAttribute("OpenSettings") then lp:SetAttribute("OpenSettings", false) openSettings() end end)

-- bottom bar
local function pixButton(pos, w, str, key, fn)
	local b = new("TextButton", { Position = pos, Size = UDim2.new(0, w, 0, 40), BackgroundColor3 = Color3.fromRGB(38, 42, 52), Text = "", BorderSizePixel = 0, AutoButtonColor = false }, root)
	rim(b, Color3.fromRGB(16, 18, 24), 2); corner(b, 3)
	text(b, UDim2.new(0, 14, 0, 0), UDim2.new(1, -50, 1, 0), str, 14, Color3.new(1, 1, 1), PIX)
	if key then keycap(b, UDim2.new(1, -34, 0.5, -11), key) end
	b.MouseEnter:Connect(function() b.BackgroundColor3 = ROWH end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = Color3.fromRGB(38, 42, 52) end)
	b.MouseButton1Click:Connect(fn)
	return b
end
local soundB
pixButton(UDim2.new(1, -690, 1, -122), 184, "Load game", "L", function() openPanel("Load game", { "Your kingdom lives on this server: when you come back, the castle and everything you built are still standing.", "Saves of the browser game cannot be opened here." }) end)
pixButton(UDim2.new(1, -500, 1, -122), 162, "Tutorial", "T", function() openPanel("Tutorial", {
	"<b>1.</b> Your peasants gather wood, stone and gold. Right click a tree, a rock or a gold vein to send them.",
	"<b>2.</b> Build houses to raise your population, farms for food, a storage near the work.",
	"<b>3.</b> Build barracks and train knights, archers and spearmen.",
	"<b>4.</b> Every ten minutes a wave of the dead comes out of the portals. Hold the castle.",
	"<b>5.</b> Walls, gates and towers hold them back. Research at the academy for stronger men." }) end)
pixButton(UDim2.new(1, -332, 1, -122), 158, "Options", "O", openSettings)
soundB = pixButton(UDim2.new(1, -168, 1, -122), 132, "Sound: on", nil, function()
	PREF.sound = not PREF.sound applyPrefs()
	soundB:FindFirstChildOfClass("TextLabel").Text = PREF.sound and "Sound: on" or "Sound: off"
end)
local lang = pixButton(UDim2.new(1, -168, 1, -72), 132, "English", nil, function() end)
keycap(root, UDim2.new(1, -606, 1, -66), "^v").Size = UDim2.new(0, 28, 0, 24)
text(root, UDim2.new(1, -570, 1, -68), UDim2.new(0, 60, 0, 28), "Move", 17)
keycap(root, UDim2.new(1, -490, 1, -66), "Enter").Size = UDim2.new(0, 64, 0, 24)
text(root, UDim2.new(1, -418, 1, -68), UDim2.new(0, 70, 0, 28), "Select", 17)

-- leaving the title
local function start()
	if not gui.Enabled then return end
	Cmd:FireServer("play")
	if modes[mi] == "Dragon" then Cmd:FireServer("role", "dragon") end
	closeOverlay()
	TS:Create(shade, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") then TS:Create(d, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play() end
		if d:IsA("TextLabel") or d:IsA("TextButton") then TS:Create(d, TweenInfo.new(0.4), { TextTransparency = 1 }):Play() end
		if d:IsA("UIStroke") then TS:Create(d, TweenInfo.new(0.4), { Transparency = 1 }):Play() end
	end
	task.wait(0.6)
	root.Visible = false; shade.Visible = false
	lp:SetAttribute("Title", false)
	local h = lp.PlayerGui:FindFirstChild("NaranxiaHUD") if h then h.Enabled = true end
end
play.MouseButton1Click:Connect(start)
UIS.InputBegan:Connect(function(io, gpe)
	if gpe then return end
	if io.KeyCode == Enum.KeyCode.Escape or io.KeyCode == Enum.KeyCode.Backspace then
		if settings then settings:Destroy() settings = nil elseif overlay then closeOverlay() elseif not lp:GetAttribute("Title") then openSettings() end
	elseif lp:GetAttribute("Title") and io.KeyCode ~= Enum.KeyCode.O then
		if io.KeyCode == Enum.KeyCode.Return then start()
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
local function playLabel() if State:GetAttribute("Started") then play.Text = "Join the kingdom" play.TextSize = 30 else play.Text = "Play" play.TextSize = 40 end end
State:GetAttributeChangedSignal("Started"):Connect(playLabel)
playLabel()

-- SITEPICKER: choose where to found the kingdom (game: the site picker before the first game)
local picker
local function openPicker()
	if State:GetAttribute("Founded") or (State:GetAttribute("Wave") or 0) > 0 then return end
	lp:SetAttribute("KingCam", false)
	lp:SetAttribute("Picking", true)
	local hudG = lp.PlayerGui:FindFirstChild("NaranxiaHUD")
	picker = new("ScreenGui", { Name = "NaranxiaPicker", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60 }, lp.PlayerGui)
	local topb = panel(picker, UDim2.new(0, 40, 0, 12), UDim2.new(1, -80, 0, 40))
	text(topb, UDim2.new(0, 20, 0, 0), UDim2.new(0.6, 0, 1, 0), "Choose where to found your kingdom", 22, YEL, PIX)
	local bot = panel(picker, UDim2.new(0, 40, 1, -110), UDim2.new(1, -80, 0, 96))
	text(bot, UDim2.new(0, 16, 0, 74), UDim2.new(0.7, 0, 0, 18), "Click to place the castle  -  WASD: move   Q E: rotate   Wheel: zoom", 15, Color3.fromRGB(200, 200, 210))
	local ghost = Instance.new("Part")
	ghost.Anchored = true; ghost.CanCollide = false; ghost.CanQuery = false; ghost.Transparency = 0.5; ghost.Color = Color3.fromRGB(90, 220, 90)
	ghost.Size = Vector3.new(80, 2, 80); ghost.Material = Enum.Material.SmoothPlastic; ghost.Parent = workspace
	local cp = State:GetAttribute("CastlePos") or Vector3.zero
	local spot = Vector3.new(cp.X, cp.Y, cp.Z)
	local PC = { t = spot, yaw = 0, pitch = 0.9, dist = 260 }
	ghost.CFrame = CFrame.new(spot + Vector3.new(0, 1, 0))
	local function btn(x, w, label, col, fn)
		local b = new("TextButton", { Position = UDim2.new(0, x, 0, 12), Size = UDim2.new(0, w, 0, 40), BackgroundColor3 = col or ROW, Text = label, TextColor3 = Color3.new(1, 1, 1), Font = PIX, TextSize = 15, BorderSizePixel = 0 }, bot)
		rim(b, Color3.fromRGB(16, 18, 24), 2); corner(b, 3)
		b.MouseButton1Click:Connect(fn)
		return b
	end
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace:FindFirstChild("VoxelWorld") }
	btn(16, 180, "Random spot", nil, function()
		for _ = 1, 40 do
			local a, r = math.random() * 6.28, math.random() * 500
			local o = Vector3.new(cp.X + math.cos(a) * r, 600, cp.Z + math.sin(a) * r)
			local h = workspace:Raycast(o, Vector3.new(0, -1200, 0), rp)
			if h then spot = h.Position ghost.CFrame = CFrame.new(spot + Vector3.new(0, 1, 0)) PC.t = spot break end
		end
	end)
	btn(206, 160, "Keep here", nil, function() spot = Vector3.new(cp.X, cp.Y, cp.Z) ghost.CFrame = CFrame.new(spot + Vector3.new(0, 1, 0)) PC.t = spot end)
	-- the picker's camera (game: centred on the chosen spot, seen from the south at about 50 degrees): WASD / arrows move, wheel zooms, Q E turn
	local cam = workspace.CurrentCamera
	local held = {}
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
		PC.t += mv * dt * PC.dist * 0.9
		local cp2 = math.cos(PC.pitch)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 42
		cam.CFrame = CFrame.lookAt(PC.t + Vector3.new(math.sin(PC.yaw) * cp2 * PC.dist, math.sin(PC.pitch) * PC.dist, math.cos(PC.yaw) * cp2 * PC.dist), PC.t)
	end)
	local keyConn = UIS.InputBegan:Connect(function(io, gpe) if not gpe and io.KeyCode then held[io.KeyCode.Name] = true end end)
	local keyUp = UIS.InputEnded:Connect(function(io) if io.KeyCode then held[io.KeyCode.Name] = nil end end)
	local wheel = UIS.InputChanged:Connect(function(io, gpe)
		if not gpe and io.UserInputType == Enum.UserInputType.MouseWheel then PC.dist = math.clamp(PC.dist * (io.Position.Z > 0 and 0.88 or 1.14), 110, 700) end
	end)
	local mapTxt = text(bot, UDim2.new(0, 16, 0, 56), UDim2.new(0.5, 0, 0, 20), "Map #" .. tostring(State:GetAttribute("Seed") or ""), 16, Color3.fromRGB(220, 220, 228))
	local found = btn(0, 260, "Found kingdom", GREEN, function() Cmd:FireServer("found", spot.X, spot.Z) end)
	found.Position = UDim2.new(1, -276, 0, 12); found.TextSize = 20
	local conn = UIS.InputBegan:Connect(function(io, gpe)
		if gpe or io.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local ml = UIS:GetMouseLocation()
		local r = workspace.CurrentCamera:ViewportPointToRay(ml.X, ml.Y)
		local h = workspace:Raycast(r.Origin, r.Direction * 3000, rp)
		if h then spot = h.Position ghost.CFrame = CFrame.new(spot + Vector3.new(0, 1, 0)) end
	end)
	local done
	done = State:GetAttributeChangedSignal("Founded"):Connect(function()
		if not State:GetAttribute("Founded") then return end
		done:Disconnect(); conn:Disconnect(); RS2:UnbindFromRenderStep("NaranxiaPickerCam"); keyConn:Disconnect(); keyUp:Disconnect(); wheel:Disconnect(); ghost:Destroy(); picker:Destroy(); picker = nil
		cam.CameraType = Enum.CameraType.Custom; cam.FieldOfView = 70
		lp:SetAttribute("Picking", false)
		lp:SetAttribute("KingCam", true)
	end)
end
lp:GetAttributeChangedSignal("Title"):Connect(function() if not lp:GetAttribute("Title") then task.wait(0.3) openPicker() end end)
