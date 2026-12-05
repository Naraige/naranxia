--!nocheck
-- NaranxiaBattleHUD: what the hero sees in the battle besides his life bar (NaranxiaHero): the ability bar (player attribute
-- "Abilities": JSON list of { key, name, cd, ready }, ready = the server time when it can be used again), keys 1 to 9 or a click
-- send "hskill", key; his level and the xp of his class next to the life bar (from "Profile"); a toast when he gains a level; and
-- the results when the castle falls (player attribute "Results": JSON { waves, kills, xp, levels = { from, to }, coins, passXp }).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local HS = game:GetService("HttpService")
local lp = Players.LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local K = require(RS:WaitForChild("NaranxiaUI"))
local C = require(RS:WaitForChild("NaranxiaClasses"))
local hex = K.hex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaBattleHUD"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = false; gui.DisplayOrder = 6; gui.Enabled = false
gui.Parent = lp:WaitForChild("PlayerGui")
local root = K.fitRoot(gui)

local function tbl(v) if type(v) == "table" then return v end return {} end
local function json(name)
	local raw = lp:GetAttribute(name)
	if type(raw) ~= "string" or raw == "" then return nil end
	local ok, v = pcall(function() return HS:JSONDecode(raw) end)
	if ok and type(v) == "table" then return v end
	return nil
end
local function classId(p)
	local id = lp:GetAttribute("Class") or p.class
	if type(id) == "string" and C.CLASSES[id] then return id end
	return nil
end

-- ===== level and xp, left of and under the life bar (same pixels as NaranxiaHero's bar: 320 x 20, 46 px over the bottom) =====
local lvl = Instance.new("Frame")
lvl.Position, lvl.Size = UDim2.new(0.5, -250, 1, -50), UDim2.new(0, 84, 0, 28)
lvl.BackgroundColor3 = Color3.fromRGB(12, 17, 26); lvl.BackgroundTransparency = 0.2; lvl.BorderSizePixel = 0; lvl.Visible = false; lvl.Parent = gui
do local s = Instance.new("UIStroke"); s.Color = K.KC.goldD; s.Thickness = 2; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = lvl end
local lvlT = Instance.new("TextLabel")
lvlT.Size = UDim2.new(1, -8, 1, 0); lvlT.Position = UDim2.new(0, 4, 0, 0); lvlT.BackgroundTransparency = 1; lvlT.FontFace = K.PIX; lvlT.TextScaled = true
lvlT.TextColor3 = K.KC.gold; lvlT.Text = ""; lvlT.Parent = lvl
do local c = Instance.new("UITextSizeConstraint"); c.MaxTextSize = 18; c.MinTextSize = 9; c.Parent = lvlT end
local xpBg = Instance.new("Frame")
xpBg.Position, xpBg.Size = UDim2.new(0.5, -160, 1, -22), UDim2.new(0, 320, 0, 7)
xpBg.BackgroundColor3 = Color3.fromRGB(12, 17, 26); xpBg.BackgroundTransparency = 0.2; xpBg.BorderSizePixel = 0; xpBg.Visible = false; xpBg.Parent = gui
do local s = Instance.new("UIStroke"); s.Color = K.KC.goldD; s.Thickness = 1; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = xpBg end
local xpFill = Instance.new("Frame")
xpFill.Size = UDim2.new(0, 0, 1, 0); xpFill.BackgroundColor3 = hex("6fa4f4"); xpFill.BorderSizePixel = 0; xpFill.Parent = xpBg

-- ===== toast: a level gained =====
local toastBox
local function toast(big, small)
	if toastBox then toastBox:Destroy() end
	local UW = root:GetAttribute("UW") or 640
	local w = 250
	local bx = K.box(root, 0, 0, UW, 120)
	toastBox = bx
	K.kitCard(bx, UW / 2 - w / 2, 62, w, 46)
	K.goldTitle(bx, big, UW / 2, 67, 17, "center", w - 20)
	K.T(bx, small, UW / 2, 91, 1, K.KC.txt, { al = "center", w = w - 16, fit = true })
	task.delay(4, function() if toastBox == bx then toastBox = nil end bx:Destroy() end)
end
local lastC, lastL
local function readLevel()
	local p = json("Profile") or {}
	local id = classId(p)
	if not id then lvl.Visible = false xpBg.Visible = false return end
	local xp = tonumber(tbl(tbl(p.classes)[id]).xp) or 0
	local lv = C.levelFor(xp)
	local need = C.xpToNext(lv)
	lvlT.Text = "LV " .. lv
	xpFill.Size = UDim2.new(need > 0 and math.clamp((xp - C.xpFor(lv)) / need, 0, 1) or 1, 0, 1, 0)
	if lastC == id and lastL and lv > lastL and State:GetAttribute("Session") ~= "over" then
		local t0, t1 = C.tierFor(lastL), C.tierFor(lv)
		local _, tier = C.tierFor(lv)
		if t1 > t0 then toast(tier.name .. "!", C.CLASSES[id].name .. " level " .. lv .. ": a new look and a skill point")
		else toast("Level " .. lv, "One more point for the skill wheel") end
	end
	lastC, lastL = id, lv
end
lp:GetAttributeChangedSignal("Profile"):Connect(readLevel)
lp:GetAttributeChangedSignal("Class"):Connect(readLevel)
readLevel()

-- ===== the ability bar =====
local abBox
local SLOTS = {} -- { key, cd, ready, veil, secs, s }
local ABRAW = false
local function letters(name, key)
	local s = tostring(name or key or "?")
	local a, b2 = string.match(s, "^(%a)%a*%s+(%a)")
	if a then return string.upper(a .. b2) end
	return string.upper(string.sub(s, 1, 1)) .. string.lower(string.sub(s, 2, 3))
end
local function use(sl)
	if not sl then return end
	if (sl.ready or 0) - workspace:GetServerTimeNow() > 0.15 then return end
	Cmd:FireServer("hskill", sl.key, lp:GetAttribute("AimYaw")) -- KIDS: cast toward the nearest of the dead (NaranxiaKing's soft aim); nil = the way he looks
end
-- KIDS: the kit's icon of an ability when it has one that fits (else two letters)
local ABICON = { heal = "heart", sanctuary = "heart", revive = "plus", taunt = "skull", roar = "skull", whirl = "sword", rage = "sword", charge = "knight", smash = "hammer",
	guard = "plate", ward = "plate", barrier = "wall", barricade = "wall", rally = "rally", banner = "bannerman", squad = "army", haste = "ff", blink = "ff",
	volley = "archer", pierce_shot = "ballista", turret = "tower", repair = "repair", trap = "dig", snare = "dig", tar = "dig", bomb = "cannon", bombard = "trebuchet",
	fire = "torch", breath = "torch" }
-- hd-lobby2: the pixel icon set has an icon for every ability key (NaranxiaIconSet); the kit's icons and the letters stay as fallbacks
local ICS
do
	local m = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaIconSet", 10)
	if m then
		local ok, v = pcall(require, m)
		if ok and type(v) == "table" and type(v.draw) == "function" then ICS = v end
	end
end
local function fadeFace(f, t)
	if f.ClassName == "ImageLabel" then f.ImageTransparency = t
	elseif f.ClassName == "Frame" then if ICS then ICS.fade(f, t) end
	else f.TextTransparency = t end
end
local function buildAbilities()
	if abBox then abBox:Destroy() abBox = nil end
	SLOTS = {}
	local list = json("Abilities") or {}
	local n = math.min(9, #list)
	if n == 0 then return end
	local UW, UH = root:GetAttribute("UW") or 640, root:GetAttribute("UH") or 360
	-- KIDS: the first four are big round buttons with their key (1 to 4); a late build's other abilities are small ones beside them
	-- (keys 5 to 9 still work). A button is lit when its power is ready, dark with the seconds left while it waits.
	local nb = math.min(4, n)
	local s, s2, gap = 40, 24, 10
	local tot = nb * s + (nb - 1) * gap + (n - nb) * (s2 + 5)
	local x, y0 = math.floor(UW / 2 - tot / 2), UH - 46 - s
	abBox = K.box(root, 0, 0, UW, UH)
	abBox.Visible = lp:GetAttribute("InGame") == true and State:GetAttribute("Session") == "run"
	for i = 1, n do
		local a = tbl(list[i])
		local big = i <= nb
		local d = big and s or s2
		local cx, cy = x + d / 2, y0 + s - d / 2
		K.disc(abBox, cx, cy + 1.5, d / 2 + 1, BLACK, 0.4)
		local disc = K.disc(abBox, cx, cy, d / 2, hex("2a4370"), 0.96, K.KC.gold, 1)
		local rim = disc:FindFirstChildOfClass("UIStroke")
		if rim then rim.Thickness = big and 3 or 2 end
		local btn = K.new("TextButton", { Position = K.U2(x, cy - d / 2), Size = K.U2(d, d), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, abBox)
		local face
		if ICS and ICS.has(a.key) then face = ICS.draw(btn, a.key, { pos = K.U2(d * 0.15, d * 0.15), size = K.U2(d * 0.7, d * 0.7), z = 2 })
		elseif ABICON[a.key] then face = K.icon(btn, ABICON[a.key], d * 0.19, d * 0.19, d * 0.62)
		else face = K.px(btn, letters(a.name, a.key), d / 2, d / 2 + 1, big and 14 or 9, hex("ffe9a8"), { al = "center", max = d - 8 }) end
		local secs = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", FontFace = K.PIX, TextSize = big and 30 or 16, TextColor3 = WHITE,
			TextStrokeTransparency = 0.2, ZIndex = 3 }, btn)
		if big then
			-- its key in a small gold-rimmed disc at the lower left, its name under it
			K.disc(abBox, x + 5, y0 + s - 4, 8, hex("12141b"), 1, K.KC.gold, 1).ZIndex = 4
			local kl = K.px(abBox, tostring(i), x + 5, y0 + s - 3.5, 10, hex("ffe9a8"), { al = "center", max = 14, sh = false })
			kl.ZIndex = 5
			K.T(abBox, tostring(a.name or a.key or ""), cx, y0 + s + 5, 0.8, K.KC.txt, { al = "center", w = s + gap + 4, fit = true })
		end
		local sl = { key = a.key, cd = tonumber(a.cd) or 0, ready = tonumber(a.ready) or 0, disc = disc, rim = rim, face = face, secs = secs, lit = true }
		SLOTS[i] = sl
		btn.MouseButton1Click:Connect(function() use(sl) end)
		x = x + d + (big and gap or 5)
	end
end
local function readAbilities()
	local raw = lp:GetAttribute("Abilities")
	if raw == ABRAW then return end
	ABRAW = raw
	buildAbilities()
end
lp:GetAttributeChangedSignal("Abilities"):Connect(readAbilities)
root:GetAttributeChangedSignal("N"):Connect(function() ABRAW = false readAbilities() end)
readAbilities()

local NUMKEY = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9,
	[Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.KeypadFour] = 4, [Enum.KeyCode.KeypadFive] = 5,
	[Enum.KeyCode.KeypadSix] = 6, [Enum.KeyCode.KeypadSeven] = 7, [Enum.KeyCode.KeypadEight] = 8, [Enum.KeyCode.KeypadNine] = 9 }
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or UIS:GetFocusedTextBox() then return end
	local n = NUMKEY[io.KeyCode]
	if not n or not gui.Enabled then return end
	if lp:GetAttribute("InGame") ~= true or lp:GetAttribute("Title") == true or (lp:GetAttribute("HeroId") or 0) == 0 then return end
	local g = lp.PlayerGui:FindFirstChild("NaranxiaGameMenu")
	if g and g.Enabled then return end
	use(SLOTS[n])
end)

-- ===== the results, when the castle falls =====
local resBox, resCount
local fresh = false -- the results were written during this session (an old attribute of the session before is not shown)
lp:GetAttributeChangedSignal("Results"):Connect(function() fresh = true if resBox then resBox:Destroy() resBox = nil end end)
local function buildResults()
	local r = json("Results")
	if not r then return end
	local UW, UH = root:GetAttribute("UW") or 640, root:GetAttribute("UH") or 360
	local w, h = 320, 232
	local x, y = math.floor(UW / 2 - w / 2), math.floor(UH / 2 - h / 2) - 8
	resBox = K.box(root, 0, 0, UW, UH)
	K.R(resBox, 0, 0, UW, UH, hex("090a0f"), 0.55)
	K.menuPanel(resBox, x, y, w, h)
	K.goldTitle(resBox, "The castle has fallen", UW / 2, y + 12, 18, "center", w - 30)
	local lv = tbl(r.levels)
	local from, to = tonumber(lv.from), tonumber(lv.to)
	local lvText = "-"
	if from and to then lvText = to > from and (from .. "  >  " .. to) or tostring(to) end
	local rows = { { "Waves held", r.waves }, { "Kills", r.kills }, { "Class xp gained", r.xp and ("+" .. tostring(r.xp)) }, { "Level", lvText },
		{ "Coins", r.coins and ("+" .. tostring(r.coins)) }, { "Pass xp", r.passXp and ("+" .. tostring(r.passXp)) } }
	local yy = y + 44
	for i = 1, #rows do
		local up = i == 4 and from and to and to > from
		K.kitRow(resBox, x + 16, yy, w - 32, 22, { label = rows[i][1], value = rows[i][2] == nil and "-" or tostring(rows[i][2]), sc = 1, vsc = 1,
			vcol = up and hex("8fe08a") or K.KC.gold, on = up })
		yy = yy + 25
	end
	resCount = K.px(resBox, "", UW / 2, y + h - 18, 11, K.KC.txt, { al = "center", max = w - 30 })
end
root:GetAttributeChangedSignal("N"):Connect(function() if resBox then resBox:Destroy() resBox = nil end end)

-- ===== the loop: five times a second what is shown, every frame the waits =====
game:GetService("RunService").RenderStepped:Connect(function()
	if not gui.Enabled or not abBox or not abBox.Visible then return end
	local now = workspace:GetServerTimeNow()
	for i = 1, #SLOTS do
		local sl = SLOTS[i]
		local rem = sl.ready - now
		if rem > 0.05 then
			if sl.lit then
				sl.lit = false
				sl.disc.BackgroundColor3 = hex("0e1118")
				if sl.rim then sl.rim.Transparency = 0.65 end
				fadeFace(sl.face, 0.75)
			end
			local t = tostring(math.ceil(rem))
			if sl.secs.Text ~= t then sl.secs.Text = t end
		elseif not sl.lit then
			sl.lit = true
			sl.disc.BackgroundColor3 = hex("2a4370")
			if sl.rim then sl.rim.Transparency = 0 end
			fadeFace(sl.face, 0)
			sl.secs.Text = ""
		end
	end
end)
local wasOver = false
while true do
	task.wait(0.2)
	local title = lp:GetAttribute("Title") == true
	local ses = State:GetAttribute("Session") or "boot"
	local inGame = lp:GetAttribute("InGame") == true
	local over = ses == "over"
	if wasOver and not over then
		fresh = false
		if resBox then resBox:Destroy() resBox = nil end
	end
	wasOver = over
	local showRes = over and fresh and not title
	if gui.Enabled ~= (not title) then gui.Enabled = not title end
	if showRes and not resBox then buildResults() end
	if resBox and not showRes then resBox:Destroy() resBox = nil end
	if resBox and resCount then
		resCount.Text = "Back to the lobby in " .. math.max(0, math.ceil((State:GetAttribute("LobbyAt") or 0) - workspace:GetServerTimeNow())) .. " s"
	end
	if lp:GetAttribute("ResultsShown") ~= (resBox ~= nil) then lp:SetAttribute("ResultsShown", resBox ~= nil) end
	local fight = inGame and ses == "run"
	if abBox and abBox.Visible ~= fight then abBox.Visible = fight end
	local hasClass = lvlT.Text ~= "" and lastC ~= nil
	if lvl.Visible ~= (fight and hasClass) then lvl.Visible = fight and hasClass end
	if xpBg.Visible ~= (fight and hasClass) then xpBg.Visible = fight and hasClass end
end
