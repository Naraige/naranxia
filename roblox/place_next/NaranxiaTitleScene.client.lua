--!nocheck
-- NaranxiaTitleScene: behind the title menu, the King on his throne in the great hall, his two royal guards one step below him and
-- a bannerman beside them, under torches. THRONEROOM (the King: "retire la cinematique, elle prend trop de ressources; fais juste
-- une animation du roi sur le trone avec les gardes royaux et un bannerman a cote; respecte le style de build du jeu"):
--   the hall is built of the game's blocks: one block = one tile = 4 studs, cubes and half slabs as the game's block models lay them,
--   each carrying its block kind (attribute K) so NaranxiaBlockTex draws the game's pixel textures on it (stone bricks, flagstones,
--   planks, logs, wool, metal); banners are cloth with a pattern only, in the kingdom's blue and gold; the men are the game's units
--   (Naranxia.UnitTpl) at the game's own size, moved by the game's animation (NaranxiaPose), the King standing before his throne.
-- About 200 parts and four rigs, built on this client only, far above the island, while the title is open; gone once the game starts.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local cam = workspace.CurrentCamera
-- LOADGATE: the launch card waits for TS_n = 4 before the menu shows (the hall: 2, the men: 2)
local function TSDONE() lp:SetAttribute("TS_n", (lp:GetAttribute("TS_n") or 0) + 1) end
lp:SetAttribute("TS_n", 0)
if lp:GetAttribute("Title") == false then return end

local T = 4 -- one tile of the game = one block = 4 studs
local O = Vector3.new(0, 2600, 0)
local function W(x, y, z) return O + Vector3.new(x * T, y * T, z * T) end
local root = Instance.new("Folder")
root.Name = "NaranxiaTitleScene"
root.Parent = workspace
local R = Random.new()
local Pose = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaPose"))
local rgb = Color3.fromRGB

-- HALLSHARED: the hall is built by NaranxiaHallBuild (the lobby's throne room is the same hall, built by the same code)
local HALL = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaHallBuild"))
local CLOTH, FLAMES, CHAND = {}, {}, nil
local function buildHall()
	local r = HALL.build(root, O, T)
	CLOTH, FLAMES, CHAND = r.CLOTH, r.FLAMES, r.CHAND
end
task.spawn(function()
	local ok, e = pcall(buildHall)
	if not ok then warn("Naranxia title hall: " .. tostring(e)) end
	pcall(HALL.zfix, root) -- ZFIX: no two faces in one plane
	root:SetAttribute("Built", true)
	TSDONE() TSDONE()
end)

-- ===== the men: the game's units at the game's own size, animated by the game's animation =====
local function template(f)
	local T2 = { sc = f:GetAttribute("sc"), hip = f:GetAttribute("hip"), meshes = {} }
	local list = f:GetChildren()
	table.sort(list, function(a, b) return (a:GetAttribute("i") or 0) < (b:GetAttribute("i") or 0) end)
	for _, mp in ipairs(list) do
		local pos, rot, c = mp:GetAttribute("pos"), mp:GetAttribute("rot"), mp:GetAttribute("c")
		table.insert(T2.meshes, { name = mp.Name, parent = mp:GetAttribute("parent"), pos = pos, rot = rot, c = c, hidden = mp:GetAttribute("hidden"), mp = mp })
	end
	return T2
end
-- a man: one copy of each piece of his type, rigged for NaranxiaPose (the same rig as the units of the game)
local function rigOf(t, T2)
	local S = T * (T2.sc or 1.35) * 1.5 -- a man two blocks tall, as a Minecraft player stands by its blocks
	local m = Instance.new("Model")
	m.Name = t
	local pm = {}
	for _, me in ipairs(T2.meshes) do
		local p = me.mp:Clone()
		p.Size = me.mp.Size * S
		p.CastShadow = true
		p.Transparency = me.hidden and 1 or 0
		p.Parent = m
		pm[me.name] = p
	end
	m.Parent = root
	return Pose.rig(T2.meshes, S, pm, T2.hip, R:NextInteger(1, 999999), t == "king"), S, T2.hip or 0.275
end
local MEN = {} -- { R, ty, at (feet, tiles), face, seat, kneel, acc }
-- YOURHERO: the player's own hero kneels on the carpet before the throne, his back to the hall, in his class and what he wears
-- (Profile: class, cos, the class's xp for his rank), so the menu's "Your hero" is seen in the hall; built again when he changes them
local HS = game:GetService("HttpService")
local RSV = game:GetService("ReplicatedStorage")
local CLS, CAT, HL
pcall(function() CLS = require(RSV:WaitForChild("NaranxiaClasses", 10)) end)
pcall(function() CAT = require(RSV:WaitForChild("NaranxiaCatalog", 10)) end)
pcall(function() HL = require(RSV:WaitForChild("NaranxiaHeroLook", 10)) end)
-- the classes the game draws on another body (as in the Armoury): the mage and the priest on the peasant's, with their hat and cape
local SUBST = { mage = { "peasant", { Cos_helmet = "helmet.wizard", Cos_cape = "cape.long" } }, priest = { "peasant", { Cos_helmet = "helmet.hood", Cos_cape = "cape.royal", Cos_colors = "colors.ivory" } } }
local HEROT, HEROK, HEROA, HEROL -- the templates' folder, what he was built from, his entry in MEN, the light over him
local hero
local SEAT_Y = 1.75 -- the top of the throne's cushion (tiles)
task.spawn(function()
	local tf = NX:WaitForChild("UnitTpl", 90)
	if not tf or not root.Parent then TSDONE() TSDONE() return end
	local function add(t, x, y, z, face, seat)
		local f = tf:WaitForChild(t, 60)
		if not f or not root.Parent then return end
		local Rg, S, hip = rigOf(t, template(f))
		for _, ch in ipairs(root:GetChildren()) do if ch:IsA("Model") and ch.Name == t and not ch:GetAttribute("Man") then ch:SetAttribute("Man", t) end end
		-- seated: the hip on the cushion (the feet's frame lowered by the hip's height)
		if seat then y = SEAT_Y - hip * S / T + 0.02 end
		table.insert(MEN, { R = Rg, ty = t, at = Vector3.new(x, y, z), face = face, seat = seat })
	end
	-- KINGSTANDS (the King: "dans la cinematique" too): he stands on the dais before his throne, leaning on his planted sword (the
	-- game's King at rest, NaranxiaPose), as in the lobby's throne room
	add("king", 0, 1, -4.9, 0)
	add("guard", -2.75, 0.5, -3.0, 0.15)
	add("guard", 2.75, 0.5, -3.0, -0.15)
	TSDONE()
	add("bannerman", -1.95, 1, -5.1, 0.3) -- beside the throne, on the upper step
	TSDONE()
	HEROT = tf
	-- QAFIX: with the templates already there this thread never yields, so it gets here before "hero = function" below has run:
	-- task.defer(nil) threw and the player's own hero never knelt. The function is looked up when the deferred call runs.
	task.defer(function() if hero then hero() end end)
end)

hero = function()
	if HEROT and root.Parent and not CLS then task.delay(0.5, hero) return end
	if not HEROT or not root.Parent or not CLS then return end
	local p = {}
	local raw = lp:GetAttribute("Profile")
	if type(raw) == "string" then
		local ok, v = pcall(function() return HS:JSONDecode(raw) end)
		if ok and type(v) == "table" then p = v end
	end
	local id = lp:GetAttribute("Class") or p.class or "knight"
	local c = CLS.CLASSES[id] or CLS.CLASSES.knight
	if not c then return end
	local t = c.unit
	local at = {}
	local cos = type(p.cos) == "table" and p.cos or {}
	if SUBST[id] then t = SUBST[id][1] for k, v in pairs(SUBST[id][2]) do at[k] = v end end
	-- what he wears over it (an item of the class's own look stays when he wears nothing in that slot)
	for _, slot in ipairs({ "helmet", "cape", "colors" }) do
		local v = cos[slot]
		if v and v ~= "" and not (string.sub(v, -5) == ".none" and at["Cos_" .. slot]) then at["Cos_" .. slot] = v end
	end
	local xp = 0
	if type(p.classes) == "table" and type(p.classes[id]) == "table" then xp = tonumber(p.classes[id].xp) or 0 end
	at.Tier = CLS.tierFor(CLS.levelFor(xp))
	local key = t .. "|" .. HS:JSONEncode(at)
	if key == HEROK then return end
	-- HEROSEEN (the King: "ou est notre personnage dans la cinematique ?"): a class drawn on no body of its own (the Dragon) kneels as
	-- its rider, the game's Captain
	if id == "dragon" then t = "captain" end
	-- (the units' templates come in turn: the King's men first, the rest when the island is made; he kneels once his is there)
	local f = HEROT:FindFirstChild(t)
	if not f then task.delay(1, hero) return end
	HEROK = key
	if HEROA then
		for i, a in ipairs(MEN) do if a == HEROA then table.remove(MEN, i) break end end
		if HEROA.model then HEROA.model:Destroy() end
		HEROA = nil
	end
	local T2 = template(f)
	local Rg, S, hip = rigOf(t, T2)
	local model
	for _, ch in ipairs(root:GetChildren()) do if ch:IsA("Model") and ch.Name == t and not ch:GetAttribute("Man") then model = ch end end
	if model then model:SetAttribute("Man", "hero") end
	local acc
	if HL and model then
		local pm = {}
		for _, me in ipairs(T2.meshes) do pm[me.name] = model:FindFirstChild(me.name) end
		local ok, res = pcall(HL.dress, { T = T2, S = S, pm = pm, cf = CFrame.new(W(0, 0, 0)), look = model }, at)
		if ok then acc = res end
		if acc then for _, a in ipairs(acc) do a.p.CastShadow = true end end
	end
	-- on one knee on the carpet: his hip lowered by nearly half a leg, his left foot forward, his right knee down behind him
	-- HEROSEEN: off the carpet's middle, turned three quarters to the hall so his face, helm and cape are seen from the doors, and a
	-- warm light of his own over him (the torches leave the carpet's middle in the dark)
	HEROA = { R = Rg, ty = t, at = Vector3.new(1.05, 0.0625 - hip * S / T * 0.4, -0.6), face = math.pi + 0.55, kneel = true, acc = acc, model = model }
	if not HEROL or not HEROL.Parent then
		HEROL = Instance.new("Part")
		HEROL.Anchored = true; HEROL.CanCollide = false; HEROL.CanQuery = false; HEROL.CanTouch = false; HEROL.Transparency = 1
		HEROL.Size = Vector3.new(0.2, 0.2, 0.2); HEROL.CFrame = CFrame.new(W(1.6, 2.6, 0.6)); HEROL.Parent = root
		local hl = Instance.new("PointLight"); hl.Color = rgb(255, 214, 160); hl.Range = 13; hl.Brightness = 1.1; hl.Shadows = false; hl.Parent = HEROL
	end
	table.insert(MEN, HEROA)
end
lp:GetAttributeChangedSignal("Profile"):Connect(function() task.defer(hero) end)
lp:GetAttributeChangedSignal("Class"):Connect(function() task.defer(hero) end)

-- ===== the light of the hall: night outside, the torches inside; the game's grade, glow and vignette =====
local saved = { GeographicLatitude = Lighting.GeographicLatitude, ColorShift_Top = Lighting.ColorShift_Top, EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale, EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale, ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, OutdoorAmbient = Lighting.OutdoorAmbient, Ambient = Lighting.Ambient, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart }
local HELD = {}
local function holdFx()
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") then table.insert(HELD, { c, "Parent", Lighting }) c.Parent = nil
		elseif (c:IsA("DepthOfFieldEffect") or c:IsA("SunRaysEffect") or c:IsA("BloomEffect")) and c.Enabled and c.Name ~= "TitleGlow" then table.insert(HELD, { c, "Enabled", true }) c.Enabled = false end
	end
end
holdFx()
Lighting.ChildAdded:Connect(function() if lp:GetAttribute("Title") then task.defer(holdFx) end end)
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "TitleGrade"; cc.TintColor = rgb(255, 238, 222); cc.Saturation = 0.1; cc.Contrast = 0.14
cc.Parent = Lighting
local glow = Instance.new("BloomEffect")
glow.Name = "TitleGlow"; glow.Intensity = 0.2; glow.Size = 20; glow.Threshold = 0.92
glow.Parent = Lighting
local vigG = Instance.new("ScreenGui")
vigG.Name = "TitleVignette"; vigG.IgnoreGuiInset = true; vigG.DisplayOrder = -5; vigG.ResetOnSpawn = false
do
	local kp = {}
	for i = 0, 10 do local u = i / 10 table.insert(kp, NumberSequenceKeypoint.new(u, 1 - 0.6 * (u - 0.5) ^ 2)) end
	for _, rot in ipairs({ 0, 90 }) do
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(0, 0, 0); f.BorderSizePixel = 0; f.Parent = vigG
		local g = Instance.new("UIGradient"); g.Transparency = NumberSequence.new(kp); g.Rotation = rot; g.Parent = f
	end
end
vigG.Parent = lp:WaitForChild("PlayerGui")
local function hallLight()
	Lighting.ClockTime = 0.5
	Lighting.Brightness = 0.3
	Lighting.ColorShift_Top = rgb(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 0; Lighting.EnvironmentSpecularScale = 0
	Lighting.OutdoorAmbient = rgb(38, 34, 40)
	Lighting.Ambient = rgb(46, 38, 38)
	Lighting.FogColor = rgb(30, 22, 20); Lighting.FogStart = 200; Lighting.FogEnd = 900
end

-- ===== each frame: the camera breathes before the throne, the men move by the game's animation, the torches flicker =====
local TT = 0
-- SHOTS: three slow views, the King always left of the menu; a short fade to black between them
-- CLEARVIEW (500 players' reviews: "a royal guard hides the King", "the camera slides through things"): every view stands near the
-- carpet's line, so the line to the King's head passes between the guards (now 2.75 tiles out) and over the kneeling hero; the King sits
-- left of the middle (the menu is on the right); the glides from one view to the next run along the carpet, through nothing
local SHOTS = {
	-- the hall from the doors, breathing slowly
	{ d = 22, f = function(k, TT) return { 0.9 + math.sin(TT * 0.13) * 0.4, 2.4 + math.sin(TT * 0.17) * 0.12, 6.8 + math.sin(TT * 0.09) * 0.5 }, { 2.4 + math.sin(TT * 0.11) * 0.2, 2.6, -5.5 } end },
	-- a slow walk up the carpet towards the throne
	{ d = 14, f = function(k) return { 0.6 - k * 0.2, 2.2 + k * 0.2, 3.0 - k * 1.6 }, { 1.5, 3.0, -4.9 } end },
	-- YOURHERO: low behind the kneeling hero, up the carpet to the King (his back, his cape and his helm against the throne)
	{ d = 12, f = function(k) return { 2.1 - k * 0.5, 0.75 + k * 0.1, 1.9 - k * 0.6 }, { 0.9 - k * 0.1, 2.1 + k * 0.25, -4.9 } end },
	-- HEROSEEN: his own portrait, in profile from his left, low; NOBACKVIEW (the King: "pas de vue de derriere dans la cinematique,
	-- pour eviter de voir le noir du fond"): no view looks back to the doors, this one looks across to the lit wall and the throne
	{ d = 10, f = function(k) return { -1.8 + k * 0.3, 1.25 + k * 0.06, 1.15 - k * 0.35 }, { 1.05, 1.0 + k * 0.05, -0.75 } end },
	-- the King's portrait, from the top of the steps, inside the guards' line
	{ d = 12, f = function(k) return { 1.7 - k * 0.3, 3.15 - k * 0.1, -2.2 - k * 0.4 }, { 0.4, 3.0, -4.9 } end },
}
local fadeG = Instance.new("ScreenGui")
fadeG.Name = "TitleFade"; fadeG.IgnoreGuiInset = true; fadeG.DisplayOrder = -4; fadeG.ResetOnSpawn = false
local fade = Instance.new("Frame"); fade.Size = UDim2.fromScale(1, 1); fade.BackgroundColor3 = Color3.new(0, 0, 0); fade.BorderSizePixel = 0; fade.BackgroundTransparency = 1; fade.Parent = fadeG
fadeG.Parent = lp:WaitForChild("PlayerGui")
local si, st = 1, 0
-- the King raises his sword now and then, as if he sent his heroes out (2.4 s every 15 s)
local function gesture(TT)
	local c = (TT - 6) % 15
	if TT < 6 or c > 2.4 then return 0 end
	local k = c / 2.4
	return math.sin(k * math.pi) ^ 0.7
end
local TIN = { dt = 0, clock = 0, ty = "", z = false, wl = false, atk = 0, hurt = 0, ttl = true, mine = false, calm = false, boss = false }
local AP, AC = {}, {}
-- KNEELBENT (the King: "pas d'armes devant le roi, et a genoux devant lui plie les jambes pour que cela corresponde mieux"): the
-- kneeling hero lays no weapon before the King (his weapon, shield and tools hidden), and each leg is drawn in two halves, a thigh and a shin
-- bent at the knee: the left foot flat before him (thigh level, shin upright), the right knee on the carpet (thigh upright, shin flat
-- behind him); his hip is half a leg over the carpet
local function kneelLegs(a, rc, n0)
	local up, fwd, rt = Vector3.yAxis, rc.LookVector, rc.RightVector
	a.shin = a.shin or {}
	local add = {}
	for i = n0 + 1, #AP do
		local p = AP[i]
		local nm = p.Name
		if nm == "weapon" or nm == "shield" or string.sub(nm, 1, 5) == "tool_" then
			p.Transparency = 1
			AC[i] = CFrame.new(0, -500, 0)
		elseif nm == "legL" or nm == "legR" then
			local L0 = p:GetAttribute("L0")
			if not L0 then L0 = p.Size.Y; p:SetAttribute("L0", L0) end
			local X, w = p.Size.X, p.Size.Z
			local cf = AC[i]
			local top = cf.Position + cf.UpVector * (L0 / 2) -- the hip joint (the leg hangs straight from the pose, its centre half a leg below)
			-- the carpet under him and the height of his hip over it: each half of a leg is sized to reach it
			local floorY = W(0, 0.0625, 0).Y
			local hh = math.max(top.Y - floorY, w)
			local floor = Vector3.new(top.X, floorY, top.Z)
			local sh = a.shin[nm]
			if not sh or not sh.Parent then sh = p:Clone(); sh.Name = nm .. "Shin"; sh.Parent = p.Parent; a.shin[nm] = sh end
			local th, sc, ly, sy
			-- (the halves meet face to face and never overlap, so no two faces fight: the shin starts under the thigh's end, or behind it)
			if nm == "legL" then
				ly, sy = L0 / 2, math.max(hh - w, 0.2)
				th = CFrame.fromMatrix(top + fwd * (L0 / 4) - up * (w / 2), rt, -fwd)
				sc = CFrame.fromMatrix(floor + fwd * (L0 / 2 - w / 2) + up * (sy / 2 - 0.01), rt, up)
			else
				ly, sy = hh, L0 / 2
				th = CFrame.fromMatrix(top - up * (hh / 2), rt, up)
				sc = CFrame.fromMatrix(floor + up * (w / 2 + 0.01) - fwd * (w / 2 + L0 / 4 + 0.01), rt, fwd)
			end
			if p.Size.Y ~= ly then p.Size = Vector3.new(X, ly, w) end
			if sh.Size.Y ~= sy then sh.Size = Vector3.new(X, sy, w) end
			AC[i] = th
			add[#add + 1] = sh
			add[#add + 1] = sc
		end
	end
	for j = 1, #add, 2 do AP[#AP + 1] = add[j]; AC[#AC + 1] = add[j + 1] end
end
local function frame(dt)
	if not lp:GetAttribute("Title") then return end
	TT += dt
	-- the King left of the middle (the menu is on the right), a slow drift and a slow lean in and out
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 46
	st += dt
	local S = SHOTS[si]
	if st >= S.d then st -= S.d si = si % #SHOTS + 1 S = SHOTS[si] end
	local p, l = S.f(st / S.d, TT)
	-- SOFTCUT (100 players' wishes: "the black between the views gets in the way of the menu"): no black any more; over the last 2.2 s
	-- of a view the camera glides to where the next one begins, so the cut is a slow move through the hall
	local BL = 2.2
	if S.d - st < BL then
		local p2, l2 = SHOTS[si % #SHOTS + 1].f(0, TT)
		local u = 1 - (S.d - st) / BL
		u = u * u * (3 - 2 * u)
		p = { p[1] + (p2[1] - p[1]) * u, p[2] + (p2[2] - p[2]) * u, p[3] + (p2[3] - p[3]) * u }
		l = { l[1] + (l2[1] - l[1]) * u, l[2] + (l2[2] - l[2]) * u, l[3] + (l2[3] - l[3]) * u }
	end
	cam.CFrame = CFrame.lookAt(W(p[1], p[2], p[3]), W(l[1], l[2], l[3]))
	fade.BackgroundTransparency = 1
	hallLight()
	table.clear(AP) table.clear(AC)
	TIN.clock = TT
	TIN.dt = dt
	for _, a in ipairs(MEN) do
		TIN.ty = a.ty
		Pose.solve(a.R, TIN)
		local st = a.R.st
		if a.seat then
			-- seated as a Minecraft player sits: legs straight out before him, hands on the throne's arms, his head looking about slowly
			st.lL, st.lR = -1.5, -1.5
			local gk = gesture(TT)
			st.ax, st.az = -0.28 + math.sin(TT * 0.7) * 0.02 - gk * 1.55, -0.18 + gk * 0.12
			st.wx = (st.wx or 0) * (1 - gk) - gk * 0.3
			st.lx, st.lz = -0.28, 0.18
			st.by, st.bx = 0, -0.04
			st.hy = math.sin(TT * 0.23) * 0.35
			st.hx = 0.04 + math.sin(TT * 0.31) * 0.05
			st.lunge, st.rc, st.hop = 0, 0, 0
		elseif a.kneel then
			-- kneeling before his King: the left leg forward, the right knee down, the head bowed; when the King raises his sword,
			-- he lifts his head and brings his fist to his heart
			local gk = gesture(TT)
			st.lL, st.lR = 0, 0 -- KNEELBENT: his legs are bent below (two halves each), after the pose
			st.by, st.bx = 0, 0.12 - gk * 0.08
			st.hx = 0.32 - gk * 0.38
			st.hy = 0
			st.ax, st.az = -0.15 - gk * 1.1, -0.1 + gk * 0.5
			st.lx, st.lz = -0.05, 0.1
			st.lunge, st.rc, st.hop = 0, 0, 0
		else
			-- standing at attention: the game's idle, the guards' heads turning now and then
			st.hy = math.sin(TT * 0.19 + st.ph0) * 0.25
		end
		local n0 = #AP
		local rc = CFrame.new(W(a.at.X, a.at.Y, a.at.Z)) * CFrame.Angles(0, math.pi + a.face, 0)
		Pose.place(a.R, rc, AP, AC) -- a rig looks down -z: turned to the hall
		if a.seat and a.R.rsw then a.R.rsw.p.Transparency = 1 end
		if a.kneel then kneelLegs(a, rc, n0) end
	end
	-- the banners stir in the draught
	for _, c in ipairs(CLOTH) do
		AP[#AP + 1] = c[1]
		AC[#AC + 1] = c[2] * CFrame.Angles(math.sin(TT * 0.9 + c[3]) * 0.03, 0, 0) * CFrame.new(0, -c[1].Size.Y / 2, 0)
	end
	-- the chandelier swings on its chain
	if CHAND then
		local sw = CFrame.Angles(math.sin(TT * 0.8) * 0.025, 0, math.sin(TT * 0.61) * 0.03)
		for i, p in ipairs(CHAND.parts) do AP[#AP + 1] = p AC[#AC + 1] = CHAND.pivot * sw * CHAND.rel[i] end
	end
	if #AP > 0 then workspace:BulkMoveTo(AP, AC, Enum.BulkMoveMode.FireCFrameChanged) end
	-- what the hero wears follows his head and body
	if HEROA and HEROA.acc then
		table.clear(AP) table.clear(AC)
		for _, a in ipairs(HEROA.acc) do AP[#AP + 1] = a.p AC[#AC + 1] = a.on.CFrame * a.off end
		workspace:BulkMoveTo(AP, AC, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- the flames flicker
	for _, f in ipairs(FLAMES) do
		f[1].Brightness = f[2] * (0.85 + 0.15 * math.sin(TT * 9 + f[3]) * math.sin(TT * 3.7 + f[3] * 2))
	end
end
RunS:BindToRenderStep("NaranxiaTitleScene", Enum.RenderPriority.Camera.Value + 20, frame)

-- gone when the game starts
local function closeScene()
	if lp:GetAttribute("Title") then return end
	RunS:UnbindFromRenderStep("NaranxiaTitleScene")
	root:Destroy()
	fadeG:Destroy()
	cc:Destroy()
	glow:Destroy()
	vigG:Destroy()
	for k, v in pairs(saved) do pcall(function() Lighting[k] = v end) end
	for _, h in ipairs(HELD) do pcall(function() h[1][h[2]] = h[3] end) end
	cam.FieldOfView = 70
end
lp:GetAttributeChangedSignal("Title"):Connect(closeScene)
