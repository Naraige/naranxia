--!nocheck
-- NaranxiaKids: what makes the heroes' game readable in ten seconds by a child who reads little (patches hd-kids).
-- In the battle: the castle's life as one big bar at the top centre with the wave, the countdown (or the dead still standing) and the
-- hero's kills; an arrow under it that points to the horde when none of the dead is on screen ("Zombies this way!") and to the castle
-- when it is struck while he is away ("Save the castle!"); the last five seconds before a wave as big numbers; a number over every body
-- he hits and a pop when it falls (the server's Fx "hits", NaranxiaHeroKit); a red flash when he is hurt; four hints of five words at
-- most, each shown once (remembered in NaranxiaPrefs "kh"). In the lobby: the class as one big card with two arrows that switch it
-- at once ("class", the Armoury's own op); a locked class shows a padlock and how it opens in three words.
-- It reads State (Session, Phase, Wave, Timer, Zombies, CastlePos, CastleLife, Horde) and the player's attributes; it sends "class" only.
-- Written without Luau-only syntax so it runs under plain Lua with the stand-in API of patches/hd-kids/test.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local HS = game:GetService("HttpService")
local STUDIO = RunS:IsStudio()
local lp = Players.LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local G = workspace:WaitForChild("Game")
local Units = G:WaitForChild("Units")
local K = require(RS:WaitForChild("NaranxiaUI"))
local C = require(RS:WaitForChild("NaranxiaClasses"))
-- the pixel icon set (NaranxiaIconSet): the only one (hd-quality4: the old NaranxiaIcons is not used any more)
local ICS
do
	local m = RS:WaitForChild("NaranxiaIconSet", 10)
	if m then
		local ok, v = pcall(require, m)
		if ok and type(v) == "table" and type(v.label) == "function" then ICS = v end
	end
end
local function ico(parent, id, pos, size, old)
	if ICS and ICS.has(id) then return ICS.label(parent, id, pos, size) end
	return K.new("Frame", { Position = pos, Size = size, BackgroundTransparency = 1 }, parent)
end
local function icoSet(l, id, old)
	if ICS and ICS.has(id) then ICS.set(l, id) end
end
local GOLD, WHITE, BLACK = K.KC.gold, Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local RED, GREEN, ORANGE = Color3.fromRGB(232, 80, 66), Color3.fromRGB(96, 208, 96), Color3.fromRGB(240, 170, 60)
local DARK = Color3.fromRGB(12, 17, 26)
local new = K.new

local gui = new("ScreenGui", { Name = "NaranxiaKids", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, Enabled = false }, lp:WaitForChild("PlayerGui"))
local function text(parent, pos, size, ts, col, al)
	return new("TextLabel", { Position = pos, Size = size, BackgroundTransparency = 1, Text = "", FontFace = K.PIX, TextSize = ts, TextColor3 = col,
		TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.25, TextXAlignment = Enum.TextXAlignment[al or "Center"] }, parent)
end
local function set(o, k, v) if o[k] ~= v then o[k] = v end end
local function tbl(v) if type(v) == "table" then return v end return {} end

-- ===== the hurt flash (under everything else) and the layer of the numbers =====
local flash = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RED, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, gui)
local layer = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)

-- ===== top centre: wave, the castle's life, the countdown or the dead left, the hero's kills =====
local top = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 620, 0, 48), BackgroundTransparency = 1, Visible = false }, gui)
local topS = new("UIScale", {}, top)
local waveL = text(top, UDim2.new(0, 0, 0, 0), UDim2.new(0, 150, 1, 0), 20, Color3.fromRGB(206, 182, 255), "Right")
ico(top, "castle", UDim2.new(0, 160, 0, 6), UDim2.new(0, 36, 0, 36))
local barBg = new("Frame", { Position = UDim2.new(0, 202, 0, 11), Size = UDim2.new(0, 230, 0, 26), BackgroundColor3 = Color3.fromRGB(6, 8, 13), BackgroundTransparency = 0.1, BorderSizePixel = 0 }, top)
local barRim = new("UIStroke", { Color = GOLD, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, barBg)
local barFill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = GREEN, BorderSizePixel = 0 }, barBg)
new("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 0.82, BorderSizePixel = 0 }, barBg)
local timeI = ico(top, "clock", UDim2.new(0, 444, 0, 10), UDim2.new(0, 28, 0, 28))
local timeL = text(top, UDim2.new(0, 476, 0, 0), UDim2.new(0, 56, 1, 0), 20, WHITE, "Left")
ico(top, "sword", UDim2.new(0, 534, 0, 10), UDim2.new(0, 28, 0, 28))
local killL = text(top, UDim2.new(0, 566, 0, 0), UDim2.new(0, 54, 1, 0), 20, Color3.fromRGB(251, 240, 220), "Left")
local timeIcon = "clock"
-- the last seconds before a wave, big in the upper middle
local bigL = text(gui, UDim2.new(0.5, -200, 0.28, -60), UDim2.new(0, 400, 0, 120), 96, GOLD)

-- ===== the arrow: a pixel arrow that turns, its three words under it =====
local comp = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 58), Size = UDim2.new(0, 420, 0, 70), BackgroundTransparency = 1, Visible = false }, gui)
local arr = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.new(0, 40, 0, 40), BackgroundTransparency = 1 }, comp)
local arrBits = {}
for i, r in ipairs({ { 17, 0, 6 }, { 13, 5, 14 }, { 9, 10, 22 }, { 5, 15, 30 }, { 15, 20, 10, 18 } }) do
	arrBits[i] = new("Frame", { Position = UDim2.new(0, r[1], 0, r[2]), Size = UDim2.new(0, r[3], 0, r[4] or 5), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, arr)
	new("UIStroke", { Color = BLACK, Thickness = 1, Transparency = 0.4 }, arrBits[i])
end
local compL = text(comp, UDim2.new(0, 0, 0, 46), UDim2.new(1, 0, 0, 22), 16, GOLD)
local compCol = GOLD

-- ===== a hint: five words at most in a bubble over the abilities =====
local hint = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -200), Size = UDim2.new(0, 460, 0, 52), BackgroundColor3 = DARK, BackgroundTransparency = 0.12,
	BorderSizePixel = 0, Visible = false }, gui)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, hint)
new("UIStroke", { Color = GOLD, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, hint)
local hintL = text(hint, UDim2.new(0, 10, 0, 0), UDim2.new(1, -20, 1, 0), 22, WHITE)
hintL.TextScaled = true
new("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 10 }, hintL)
new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }, hintL)
local hintLobby = false -- the hint on screen was shown in the lobby (else in the battle)
local HINTS = { w = "Walk: W A S D", a = "Altars: walk up, press E", g = "Walk into the portal!", m = "Tab: show the mouse", c = "Protect the castle!", h = "Hold click to hit!", p = "Press 1: your ability!" }
-- TOUCHHINTS (a hundred players' wishes: "what is E on a phone?"): on a touch screen the hints speak of the stick and the buttons
if game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled then
	HINTS = { w = "Walk: the stick on the left", a = "Altars: walk up, tap the sign", g = "Walk into the portal!", c = "Protect the castle!", h = "Hold the attack button to hit!", p = "Tap your ability button!" }
end
local hintT, hintGap = 0, 0
local SEEN = {} -- this session (the saved ones are NaranxiaPrefs' "kh")
local NP
task.spawn(function()
	-- without the options module the hints are remembered for this visit only
	local mem = ""
	local plain = { get = function() return mem end, set = function(_, v) mem = v end }
	local m = RS:WaitForChild("NaranxiaPrefs", 20)
	if not m then NP = plain return end
	local ok, v = pcall(require, m)
	if not ok or type(v) ~= "table" or type(v.get) ~= "function" or type(v.set) ~= "function" then NP = plain return end
	if type(v.ready) == "function" then pcall(v.ready, 3) end
	NP = v
end)
local function sayHint(k, y)
	local now = os.clock()
	if SEEN[k] or now < hintGap or not HINTS[k] then return end -- (no keyboard: no mouse hint)
	if not NP then return end -- the saved hints are not known yet
	local saved = NP.get("kh")
	if type(saved) ~= "string" then saved = "" end
	SEEN[k] = true
	if string.find(saved, k, 1, true) then return end
	pcall(NP.set, "kh", saved .. k)
	hintL.Text = HINTS[k]
	-- hd-quality4: where NaranxiaUI.hudLayout says: under the top bar in the lobby (y given), over the toast in the battle
	local sz = gui.AbsoluteSize
	local L = K.hudLayout(math.max(1, sz.X), math.max(1, sz.Y))
	hintLobby = y and true or false
	if y then hint.AnchorPoint = Vector2.new(0.5, 0) hint.Position = UDim2.new(0.5, 0, 0, L.lobbyHintY)
	else hint.AnchorPoint = Vector2.new(0.5, 1) hint.Position = UDim2.new(0.5, 0, 0, L.hintBottom) end
	hint.Visible = true
	hintT, hintGap = now + 6, now + 9
end

-- ===== the lobby: the class as a big card over the Play button, an arrow each side =====
local card = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -34), Size = UDim2.new(0, 340, 0, 90), BackgroundColor3 = DARK, BackgroundTransparency = 0.15,
	BorderSizePixel = 0, Visible = false }, gui)
local cardS = new("UIScale", {}, card)
new("UICorner", { CornerRadius = UDim.new(0, 4) }, card)
local cardRim = new("UIStroke", { Color = GOLD, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
local cardI = ico(card, "knight", UDim2.new(0, 14, 0, 13), UDim2.new(0, 64, 0, 64))
local cardN = text(card, UDim2.new(0, 90, 0, 12), UDim2.new(0, 196, 0, 34), 24, GOLD, "Left")
cardN.TextScaled = true
new("UITextSizeConstraint", { MaxTextSize = 24, MinTextSize = 10 }, cardN)
local cardT = text(card, UDim2.new(0, 90, 0, 52), UDim2.new(0, 238, 0, 24), 15, WHITE, "Left")
cardT.TextScaled = true
new("UITextSizeConstraint", { MaxTextSize = 15, MinTextSize = 8 }, cardT)
local cardLock = K.lock(card, 152, 18, 12, Color3.fromRGB(190, 196, 210))
cardLock.Visible = false
local view, viewT = nil, 0 -- the class the card shows instead of his own (just asked for, or a locked one he looks at), and until when
local PRAW, PROF = false, {}
local function profile()
	local raw = lp:GetAttribute("Profile")
	if raw ~= PRAW then
		PRAW = raw
		local ok, v = pcall(function() return HS:JSONDecode(raw) end)
		PROF = (ok and type(v) == "table") and v or {}
	end
	return PROF
end
local function classNow(p)
	local id = lp:GetAttribute("Class") or p.class
	if type(id) == "string" and C.CLASSES[id] then return id end
	return C.ORDER[1]
end
local function levelOf(p, id) return C.levelFor(tonumber(tbl(tbl(p.classes)[id]).xp) or 0) end
local function accOf(p)
	if tonumber(p.acc) then return tonumber(p.acc) end
	local lv = {}
	for id in pairs(tbl(p.classes)) do if C.CLASSES[id] then lv[id] = levelOf(p, id) end end
	return C.accountLevel(lv)
end
local cardKey
local function drawCard()
	local p = profile()
	local cur = classNow(p)
	if view and (os.clock() > viewT or view == cur) then view = nil end
	local id = view or cur
	local c = C.CLASSES[id]
	local ok, why = C.unlocked(id, accOf(p), tbl(p.gp), STUDIO)
	local lv = levelOf(p, id)
	local key = id .. "|" .. lv .. "|" .. tostring(ok)
	if key == cardKey then return end
	cardKey = key
	cardN.Text = string.upper(c.name)
	icoSet(cardI, id)
	cardLock.Visible = not ok
	if ICS then ICS.fade(cardI, ok and 0 or 0.6) end
	cardN.TextColor3 = ok and GOLD or Color3.fromRGB(154, 163, 180)
	cardRim.Color = ok and GOLD or Color3.fromRGB(110, 116, 130)
	if ok then
		cardT.Text = "LV " .. lv
		cardT.TextColor3 = WHITE
	else
		-- how it opens, in three words
		cardT.Text = (why == "account") and ("Account level " .. tostring(c.unlock.level)) or "Game pass"
		cardT.TextColor3 = Color3.fromRGB(255, 154, 138)
	end
end
local function turn(d)
	local p = profile()
	local from = view or classNow(p)
	local i = 1
	for j = 1, #C.ORDER do if C.ORDER[j] == from then i = j end end
	local id = C.ORDER[(i - 1 + d) % #C.ORDER + 1]
	view = id
	if C.unlocked(id, accOf(p), tbl(p.gp), STUDIO) then
		viewT = os.clock() + 2 -- shown at once; the server's answer (attribute Class) keeps it
		Cmd:FireServer("class", id)
	else
		viewT = os.clock() + 4 -- a look at a locked class, then his own again
	end
	drawCard()
end
for i = 1, 2 do
	local b = new("TextButton", { Position = UDim2.new(0, i == 1 and -62 or 348, 0, 0), Size = UDim2.new(0, 54, 1, 0), BackgroundColor3 = Color3.fromRGB(34, 40, 64), BorderSizePixel = 0,
		Text = i == 1 and "<" or ">", Font = Enum.Font.Arcade, TextSize = 40, TextColor3 = WHITE }, card)
	pcall(K.skinPlate, b, "rest")
	b.MouseButton1Click:Connect(function() turn(i == 1 and -1 or 1) end)
end

-- ===== the hero, the dead around him =====
local HM, HID = nil, 0
local function hero()
	local id = lp:GetAttribute("HeroId") or 0
	if id == 0 then HM = nil return nil end
	if HM and HID == id and HM.Parent == Units then return HM end
	HM = nil
	for _, m in ipairs(Units:GetChildren()) do if m:GetAttribute("Id") == id then HM, HID = m, id return m end end
	return nil
end
local cam = workspace.CurrentCamera
local hx, hy, hz -- the hero's spot at the last look
local tx, tz -- where the arrow points (nil: no arrow)
local nearD = 1e9 -- how far the nearest of the dead stands
local castleT = -99 -- when the castle was last struck
local lastLife
local function castleLife()
	local v = State:GetAttribute("CastleLife")
	if type(v) == "number" then return math.clamp(v / 100, 0, 1) end
	local S = G:FindFirstChild("Structures")
	local c = S and S:FindFirstChild("castle")
	if c then
		local hp, mx = c:GetAttribute("HP"), c:GetAttribute("MaxHP")
		if hp and mx and mx > 0 then return math.clamp(hp / mx, 0, 1) end
	end
	return nil
end
-- twice a second: is one of the dead on screen? if none, where is the nearest (of those streamed in, else the server's "Horde")
local function look()
	tx, tz, nearD = nil, nil, 1e9
	local m = hero()
	if not m or not cam then return end
	local hp = m:GetPivot().Position
	hx, hy, hz = hp.X, hp.Y, hp.Z
	local seen = false
	local bx, bz, bd = nil, nil, 1e12
	for _, z in ipairs(Units:GetChildren()) do
		if z:GetAttribute("Team") == "zombie" then
			local p = z:GetPivot().Position
			local dx, dz = p.X - hx, p.Z - hz
			local d2 = dx * dx + dz * dz
			if d2 < bd then bx, bz, bd = p.X, p.Z, d2 end
			if d2 < 150 * 150 then
				local v, on = cam:WorldToScreenPoint(Vector3.new(p.X, p.Y + 4, p.Z))
				if on and v.Z > 0 then seen = true end
			end
		end
	end
	if bx then nearD = math.sqrt(bd) end
	local cp = State:GetAttribute("CastlePos")
	local now = os.clock()
	if cp and now - castleT < 6 and ((cp.X - hx) ^ 2 + (cp.Z - hz) ^ 2) > 70 * 70 then
		-- the castle is struck and he is away: the arrow is the castle's
		tx, tz = cp.X, cp.Z
		set(compL, "Text", "Save the castle!")
		compCol = RED
	elseif not seen and State:GetAttribute("Phase") == "wave" then
		if not bx then
			local hd = State:GetAttribute("Horde")
			if hd then bx, bz = hd.X, hd.Z end
		end
		if bx then
			tx, tz = bx, bz
			set(compL, "Text", "Zombies this way!")
			compCol = GOLD
		end
	end
	if compL.TextColor3 ~= compCol then
		compL.TextColor3 = compCol
		for i = 1, #arrBits do arrBits[i].BackgroundColor3 = compCol end
	end
end

-- ===== the numbers over the bodies he hits, the pop of a kill =====
local FL = {} -- { label, x0, y0, t0, life, vx, vy }
local function floater(l, x, y, life, vx, vy)
	if #FL >= 40 then FL[1][1]:Destroy() table.remove(FL, 1) end
	FL[#FL + 1] = { l, x, y, os.clock(), life, vx, vy }
end
local function onHits(list)
	if type(list) ~= "table" or not cam or not gui.Enabled then return end
	local n = math.min(12, math.floor(#list / 5))
	for i = 0, n - 1 do
		local x, y, z, dmg, dead = list[i * 5 + 1], list[i * 5 + 2], list[i * 5 + 3], list[i * 5 + 4], list[i * 5 + 5]
		if type(x) == "number" and type(y) == "number" and type(z) == "number" and type(dmg) == "number" then
			local v, on = cam:WorldToScreenPoint(Vector3.new(x, y + 7, z))
			if on and v.Z > 0 then
				local kill = dead == 1 or dead == true
				local l = text(layer, UDim2.new(0, v.X - 60, 0, v.Y - 16), UDim2.new(0, 120, 0, 32), kill and 26 or 18, kill and GOLD or WHITE)
				l.Text = tostring(math.max(1, math.floor(dmg + 0.5)))
				floater(l, v.X - 60, v.Y - 16, 0.7, (i % 3 - 1) * 22, -70)
				if kill then
					-- the pop: six squares fly out, a "+1" rises
					for q = 1, 6 do
						local a = q * 1.047
						local s = new("Frame", { Position = UDim2.new(0, v.X - 4, 0, v.Y - 4), Size = UDim2.new(0, 8, 0, 8), BackgroundColor3 = (q % 2 == 0) and GOLD or Color3.fromRGB(150, 220, 110),
							BorderSizePixel = 0 }, layer)
						floater(s, v.X - 4, v.Y - 4, 0.45, math.cos(a) * 150, math.sin(a) * 150)
					end
					local p1 = text(layer, UDim2.new(0, v.X - 40, 0, v.Y - 52), UDim2.new(0, 80, 0, 28), 22, Color3.fromRGB(150, 230, 110))
					p1.Text = "+1"
					floater(p1, v.X - 40, v.Y - 52, 0.9, 0, -60)
				end
			end
		end
	end
end
task.spawn(function()
	local fx = NX:WaitForChild("Fx", 60)
	if not fx then return end
	fx.OnClientEvent:Connect(function(kind, a)
		if kind == "hits" then onHits(a) end
	end)
end)

-- ===== every frame: the arrow's turn, the numbers, the flashes =====
local bumpT, flashT = -9, -9
RunS.RenderStepped:Connect(function()
	if not gui.Enabled then return end
	local now = os.clock()
	if comp.Visible and tx and hx and cam then
		local cf = cam.CFrame
		local f, r = cf.LookVector, cf.RightVector
		local dx, dz = tx - hx, tz - hz
		arr.Rotation = math.deg(math.atan2(dx * r.X + dz * r.Z, dx * f.X + dz * f.Z))
	end
	for i = #FL, 1, -1 do
		local q = FL[i]
		local a = (now - q[4]) / q[5]
		if a >= 1 then
			q[1]:Destroy()
			table.remove(FL, i)
		else
			local t = (now - q[4])
			q[1].Position = UDim2.new(0, q[2] + q[6] * t, 0, q[3] + q[7] * t)
			if q[1].ClassName == "TextLabel" then
				q[1].TextTransparency = a * a
				q[1].TextStrokeTransparency = 0.25 + 0.75 * a * a
			else
				q[1].BackgroundTransparency = a
			end
		end
	end
	local b = math.max(0, 1 - (now - bumpT) / 0.3)
	set(killL, "TextSize", math.floor(20 + 12 * b))
	local fa = (now - flashT) / 0.35
	if fa < 1 then
		flash.Visible = true
		flash.BackgroundTransparency = 0.72 + 0.28 * fa
	elseif flash.Visible then
		flash.Visible = false
	end
	-- the castle's bar blinks while it is struck
	set(barRim, "Color", (now - castleT < 1.2 and math.floor(now * 8) % 2 == 0) and RED or GOLD)
end)

-- ===== five times a second: what is shown =====
local lastK, lastHP, tick = 0, nil, 0
local function fitTop()
	local w = gui.AbsoluteSize.X
	if w < 1 then return end
	topS.Scale = math.clamp((w - 440) / 620, 0.55, 1) -- hd-quality4: 220 px each side for the name and the five plates
	cardS.Scale = math.clamp((w - 24) / 470, 0.6, 1)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTop)
fitTop()
while true do
	task.wait(0.2)
	tick = tick + 1
	local title = lp:GetAttribute("Title") == true
	local ses = State:GetAttribute("Session") or "boot"
	local inGame = lp:GetAttribute("InGame") == true
	local hid = (lp:GetAttribute("HeroId") or 0) ~= 0
	set(gui, "Enabled", not title)
	local fight = inGame and ses == "run" and not title
	set(top, "Visible", fight)
	local now = os.clock()
	if hint.Visible and (now > hintT or lp:GetAttribute("ResultsShown") or lp:GetAttribute("HeroMenu")) then hint.Visible = false end -- never over a panel
	if fight then
		local ph = State:GetAttribute("Phase")
		local w = State:GetAttribute("Wave") or 0
		local tm = State:GetAttribute("Timer") or 0
		set(waveL, "Text", "WAVE " .. math.max(1, (ph == "rest") and (w + 1) or w))
		local icon = (ph == "wave") and "skull" or "clock"
		if icon ~= timeIcon then timeIcon = icon icoSet(timeI, icon == "skull" and "zombie" or icon, icon) end
		set(timeL, "Text", (ph == "wave") and tostring(State:GetAttribute("Zombies") or 0) or tostring(tm))
		set(timeL, "TextColor3", (ph == "rest" and tm <= 10) and Color3.fromRGB(255, 150, 130) or WHITE)
		set(bigL, "Text", (ph == "rest" and tm >= 1 and tm <= 5) and tostring(tm) or "")
		local k = lp:GetAttribute("Kills") or 0
		if k > lastK then bumpT = now end
		lastK = k
		set(killL, "Text", tostring(k))
		local f = castleLife()
		if f then
			if lastLife and f < lastLife - 0.0005 then castleT = now end
			lastLife = f
			barFill.Size = UDim2.new(f, 0, 1, 0)
			set(barFill, "BackgroundColor3", (f > 0.5) and GREEN or ((f > 0.25) and ORANGE or RED))
		end
		-- his own life: a red flash when it drops
		local m = hero()
		local hp = m and m:GetAttribute("HP")
		if hp and lastHP and hp < lastHP - 0.5 and m == HM then flashT = now end
		lastHP = hp
		if tick % 2 == 0 then look() end
		set(comp, "Visible", tx ~= nil and m ~= nil)
		-- hd-quality4: the arrow steps down while the boss bar shows (NaranxiaUI.hudLayout)
		local ay = K.hudLayout(1, 1, (State:GetAttribute("BossName") or "") ~= "").arrowY
		if comp.Position.Y.Offset ~= ay then comp.Position = UDim2.new(0.5, 0, 0, ay) end
		-- the hints, one at a time
		if not SEEN.c then sayHint("c")
		elseif ph == "wave" and m and nearD < 45 then
			if not SEEN.h then sayHint("h")
			elseif lp:GetAttribute("Abilities") and lp:GetAttribute("Abilities") ~= "[]" and lp:GetAttribute("Abilities") ~= "" then sayHint("p") end
		end
	else
		set(comp, "Visible", false)
		set(bigL, "Text", "")
		lastLife, lastHP, tx = nil, nil, nil
		if FL[1] then for i = #FL, 1, -1 do FL[i][1]:Destroy() FL[i] = nil end end
	end
	-- the lobby's card: with the Play button (NaranxiaHero), hidden while a screen of the lobby is open
	local lobby = not title and not inGame and hid and (ses == "idle" or ses == "run") and not lp:GetAttribute("HeroMenu")
	-- NOCARD (the King: "pourquoi avoir ce menu alors qu'il y a un PNJ pour"): the class is chosen at the Armoury stall, not on a
	-- card at the foot of the screen
	set(card, "Visible", false)
	if lobby then
		if not SEEN.w then sayHint("w", true) elseif not SEEN.a then sayHint("a", true) else sayHint("m", true) end -- the portal has its own words and the line over the card
		-- the portal is the way in: while it is out of his view the arrow points to it
		local m = hero()
		local L0 = workspace:FindFirstChild("NaranxiaLobby")
		local c0 = L0 and (L0:GetAttribute("Portal") or L0:GetAttribute("Centre")) -- LOBBYFLOW: the portal, before the throne
		local away = false
		-- ONEGUIDE (100 players' wishes: "too many texts at once"): only in the yard; in the passages, halls and rooms the arrow is still
		local inYard = m and c0 and math.abs(m:GetPivot().Position.X - c0.X) < 46
		if inYard and cam and (ses == "idle" or ses == "run") then
			local v, on = cam:WorldToViewportPoint(c0 + Vector3.new(0, 8, 0))
			if not on or v.Z <= 0 then
				away = true
				local hp = m:GetPivot().Position
				hx, hy, hz, tx, tz = hp.X, hp.Y, hp.Z, c0.X, c0.Z
				set(compL, "Text", "Portal this way!")
				if compCol ~= GOLD then
					compCol = GOLD
					compL.TextColor3 = GOLD
					for i = 1, #arrBits do arrBits[i].BackgroundColor3 = GOLD end
				end
				-- under the lobby's hint and toast
				local ay = K.hudLayout(1, 1).lobbyToastY + 34
				if comp.Position.Y.Offset ~= ay then comp.Position = UDim2.new(0.5, 0, 0, ay) end
			end
		end
		if not away then tx = nil end
		set(comp, "Visible", away)
	end
	-- a hint belongs to the place it was shown in: gone when he leaves it (a lobby hint over the battle's arrow, a battle hint over PLAY)
	if hint.Visible and ((not fight and not lobby) or (hintLobby and not lobby) or (not hintLobby and not fight)) then hint.Visible = false end
end
