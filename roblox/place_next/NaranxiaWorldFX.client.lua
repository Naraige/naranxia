-- Night, lights, seasons and weather of the game (visual only, reads State: Night, Season, Weather).
local RunS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local G = workspace:WaitForChild("Game")
local FS = G:WaitForChild("Structures")
local LIGHTR = { castle = 16, keep = 12, tower = 10, gate = 5, barracks = 5, academy = 5, market = 5, storage = 5, house = 4, lighthouse = 24, forester = 4, guild = 5,
	observatory = 6, granary = 4, bell = 5, sanctuary = 7, beacon = 12, orchard = 3, forge = 6, embassy = 4, warroom = 5, sappers = 4, lamppost = 6, fountain = 3 }

-- the day light is read once the title has given the lighting back (the title scene lights its own sunset)
local lpw = game:GetService("Players").LocalPlayer
while lpw:GetAttribute("Title") do task.wait(0.2) end
task.wait(0.5)
-- the game's light (rendering/lighting.js applyDay, scene.js, camera.js, weather.js): the sun keeps its place by night and turns into a
-- cold blue moon, the sky colour is also the colour of a linear fog whose reach follows the camera (near d x 0.55 + 6, far d x 1.9 + 38
-- tiles); the game has no atmosphere, sun rays or blur, so they are put aside (the title gave them back when it closed)
local day = { clock = Lighting.ClockTime, amb = Lighting.Ambient, out = Lighting.OutdoorAmbient, bri = Lighting.Brightness, top = Lighting.ColorShift_Top }
local function aside(c)
	if c:IsA("Atmosphere") then task.defer(function() c.Parent = nil end)
	elseif (c:IsA("SunRaysEffect") or c:IsA("DepthOfFieldEffect") or c:IsA("BloomEffect")) and c.Name ~= "GameGlow" then c.Enabled = false end
end
for _, c in ipairs(Lighting:GetChildren()) do aside(c) end
Lighting.ChildAdded:Connect(aside)
local SKYD, SKYN, SKYU = Color3.fromHex("b9d2ee"), Color3.fromHex("141c3c"), Color3.fromHex("f0a070")
local SUNU, MOON = Color3.fromHex("ff9a60"), Color3.fromHex("8fa8ff")
local WXR, WXF, WXS = Color3.fromHex("7d8996"), Color3.fromHex("b4bcc4"), Color3.fromHex("dde6f0")
-- season tints of sky and light (weather.js SEAST: spring, summer, autumn, winter)
local SEAST = { { 1, 1.03, 0.98 }, { 1.05, 1.02, 0.93 }, { 1.12, 0.96, 0.82 }, { 0.9, 0.98, 1.12 } }
-- the game's grade (post-processing.js): colour +8 %, a soft S-curve, warm light over cool shade; its glow, 0.3 by day and 1 by night
local grade = Instance.new("ColorCorrectionEffect")
-- (saturation and contrast matched by eye to the game's olive grass: Roblox lighting saturates the warm sun)
-- FXPOLISH: the tint used to sit inside that comment, so a first battle had no tint and a battle after the lobby had it; now always set
grade.Name = "GameGrade"; grade.Saturation = -0.22; grade.Contrast = 0.04; grade.TintColor = Color3.fromRGB(255, 251, 242)
grade.Parent = Lighting
local HALLED = false -- HALLLIGHT: the lobby's light was the hall's last frame
day.exp = Lighting.ExposureCompensation -- FXPOLISH: the lobby lifts the exposure a little; the battle gets this value back
-- FXPOLISH: the options that make the lobby's atmosphere cheaper (Graphics "Fast" = gfx 0, Reduce motion = rm)
local okP, PREFS = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaPrefs", 10)) end)
if not okP then PREFS = nil end
local function richFX()
	if PREFS and (PREFS.get("gfx") == 0 or PREFS.get("rm") == true) then return false end
	return lpw:GetAttribute("ReduceMotion") ~= true
end
-- FXPOLISH DUST: a few motes of dust drift in the moonlight under each lit window of the lobby (the windows carry a cold SurfaceLight,
-- NaranxiaLobby window() and NaranxiaHallBuild CINEMA2). One emitter per window, a box of air slanting down into the room; about
-- 10 motes alive per window, none with Graphics "Fast" or Reduce motion. Found once when the lobby streams in, then as it grows.
local DUST, DUSTM, DUSTON = {}, nil, nil
local function isMoon(sl) return sl:IsA("SurfaceLight") and sl.Color.B > 0.95 and sl.Color.R < 0.7 end
local function addDust(sl)
	local gl = sl.Parent
	if DUST[sl] or not (gl and gl:IsA("BasePart")) then return end
	local n = gl.CFrame:VectorToWorldSpace(Vector3.FromNormalId(sl.Face))
	n = Vector3.new(n.X, 0, n.Z)
	if n.Magnitude < 0.5 then return end
	n = n.Unit
	local s = gl.Size
	local w = math.max(math.min(s.X, s.Z) < 1 and math.max(s.X, s.Z) or math.min(s.X, s.Z), 2)
	local h = math.max(s.Y, 2)
	local depth = math.clamp(sl.Range * 0.7, 6, 12)
	local c = gl.Position + n * (depth / 2 + 0.5) - Vector3.new(0, h * 0.3, 0)
	local a = Instance.new("Part")
	a.Name = "MoonDust"; a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.CanTouch = false; a.CastShadow = false
	a.Transparency = 1; a.Size = Vector3.new(w * 0.9, h * 0.9, depth); a.CFrame = CFrame.lookAt(c, c + n)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box; e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Color = ColorSequence.new(Color3.fromRGB(196, 212, 255)); e.LightEmission = 0.55; e.LightInfluence = 0
	e.Size = NumberSequence.new(0.14)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(7, 10); e.Speed = NumberRange.new(0.05, 0.25); e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -0.03, 0); e.Drag = 0.4
	e.RotSpeed = NumberRange.new(0, 0); e.Rate = 0
	e.Parent = a
	a.Parent = gl
	DUST[sl] = e
	DUSTON = nil -- the next frame sets its rate
end
-- LOBBYTONE (the 8/10 pass): the lobby's 79 torch, candle and chandelier lights overlapped into a washed orange; each is tamed once
-- (its first brightness kept in the zb attribute): the wall torches to 60 %, the wide chandelier glows to 35 %, all a paler flame, and
-- the high EveningLight fills (they flooded the ceiling's planks) put out. The moon's cold window lights stay as built.
local TONED
local function tone1(d)
	if (d:IsA("PointLight") or d:IsA("SpotLight")) and d:GetAttribute("zb") == nil then
		d:SetAttribute("zb", d.Brightness)
		if d.Parent and d.Parent.Name == "EveningLight" then d.Enabled = false
		else d.Brightness = d.Brightness * (d.Range >= 40 and 0.35 or 0.6); d.Color = Color3.fromHex("ffb070") end
	end
end
local function lobbyTone(lb)
	if TONED == lb then return end
	TONED = lb
	for _, d in ipairs(lb:GetDescendants()) do tone1(d) end
	lb.DescendantAdded:Connect(function(d) task.defer(tone1, d) end)
end
local function dustScan(lb)
	if DUSTM == lb then return end
	DUSTM = lb
	for _, d in ipairs(lb:GetDescendants()) do if isMoon(d) then addDust(d) end end
	lb.DescendantAdded:Connect(function(d) if isMoon(d) then task.defer(addDust, d) end end)
end
local function dustRate(want)
	if DUSTON == want then return end
	DUSTON = want
	for sl, e in pairs(DUST) do
		if not e.Parent or not e.Parent:IsDescendantOf(workspace) then DUST[sl] = nil
		else e.Rate = want and 1.1 or 0 end
	end
end
local glow = Instance.new("BloomEffect")
glow.Name = "GameGlow"; glow.Size = 24; glow.Intensity = 0.18; glow.Threshold = 0.8
glow.Parent = Lighting
-- and its vignette (1 - 0.5 x |uv - 0.5|^2) under the HUD: two black gradients that multiply
do
	local vg = Instance.new("ScreenGui")
	vg.Name = "GameVignette"; vg.IgnoreGuiInset = true; vg.DisplayOrder = -5; vg.ResetOnSpawn = false
	local kp = {}
	for i = 0, 10 do local u = i / 10 table.insert(kp, NumberSequenceKeypoint.new(u, 1 - 0.5 * (u - 0.5) ^ 2)) end
	for _, rot in ipairs({ 0, 90 }) do
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(0, 0, 0); f.BorderSizePixel = 0; f.Parent = vg
		local g = Instance.new("UIGradient"); g.Transparency = NumberSequence.new(kp); g.Rotation = rot; g.Parent = f
	end
	vg.Parent = lpw:WaitForChild("PlayerGui")
end
local nv = 0
local WW = { 1, 0, 0, 0 } -- weather weights (clear, rain, fog, snow), eased at the game's 0.3 / s
local SW = { 1, 0, 0, 0 } -- season weights, eased at 0.5 / s
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local rpw = nil
local function scaled(c, k) return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k)) end

-- lights of the buildings (the game's light reach, a warm pool around every building)
local lights = {}
local LNV, LDIRTY = -1, true -- LIGHTONCE: night level last written, and "a light or the title changed something"
local function lightFor(m)
	if lights[m] or not m:IsA("Model") then return end
	local t = m:GetAttribute("Type")
	local r = (t == "wall") and 0 or (LIGHTR[t] or 4)
	if r == 0 then return end
	local a = Instance.new("Part")
	a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.Transparency = 1; a.Size = Vector3.new(1, 1, 1)
	a.CFrame = m:GetPivot() + Vector3.new(0, 10, 0)
	local L = Instance.new("PointLight")
	L.Color = Color3.fromHex("ff9a48"); L.Range = math.min(60, 12 + r * 3); L.Brightness = 0; L.Shadows = false
	L.Parent = a
	a.Parent = m
	lights[m] = L
	LDIRTY = true
	m.AncestryChanged:Connect(function() if not m.Parent then lights[m] = nil end end)
end
for _, m in ipairs(FS:GetChildren()) do lightFor(m) end
FS.ChildAdded:Connect(function(m) task.wait(0.2) lightFor(m) end)

-- seasons (every 4 waves: Spring, Summer, Autumn, Winter): the game's block shader recolours by kind (rendering/blocks.js, BSEAS);
-- the same formulas on the part colours, by the attribute K: grass warms in summer, yellows in autumn, is snow in winter;
-- leaves turn yellow, orange or red by place in autumn and grey-brown in winter (NaranxiaBlockTex adds the snow pixels)
local orig = setmetatable({}, { __mode = "k" })
local curSeason = 0
local AUT = { Color3.new(0.93, 0.74, 0.2), Color3.new(0.9, 0.48, 0.15), Color3.new(0.72, 0.25, 0.14) }
local WINTER_GRASS = Color3.new(0.9, 0.93, 0.97)
local function plant(c) return c.G > c.R * 1.08 and c.G > c.B * 1.08 end
local function seasonCol(o, k, si, pos, plain)
	if si == 0 then return o end
	if k == 21 or k == 28 or k == 41 or k == 48 then
		if si == 1 then return Color3.new(o.R * 1.03, o.G * 1.015, o.B * 0.95) end
		if si == 2 then return o:Lerp(Color3.new(o.G * 1.2, o.G * 0.98, o.G * 0.5), 0.28) end
		return WINTER_GRASS
	end
	if k == 30 or k == 50 or (plain and k == nil and plant(o)) then
		if si == 2 then
			-- vn3(wp * .42 + 7) of the shader, wp in tiles (4 studs)
			local a = math.noise(pos.X * 0.105 + 7.3, pos.Y * 0.105 + 7.1, pos.Z * 0.105 + 7.7) + 0.5
			local ac = (a < 0.4 and AUT[1]) or (a < 0.58 and AUT[2]) or AUT[3]
			local m = 0.7 + 0.6 * o.G
			return o:Lerp(Color3.new(ac.R * m, ac.G * m, ac.B * m), 0.92)
		elseif si == 3 then
			local l = o.R * 0.3 + o.G * 0.5 + o.B * 0.2
			return o:Lerp(Color3.new(l * 1.05, l * 0.95, l * 0.8), 0.55)
		end
	end
	return o
end
-- plain: green parts without a kind count as leaves (the island's own props), never in buildings (a green kingdom's cloth)
local function recolour(root, si, plain)
	local n = 0
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") then
			local o = orig[p]
			if not o then o = p.Color orig[p] = o end
			local c = seasonCol(o, p:GetAttribute("K"), si, p.Position, plain)
			if c ~= p.Color then p.Color = c end
			n += 1
			if n % 3000 == 0 then task.wait() if curSeason ~= si then return false end end
		end
	end
	return true
end
local function applySeason(si)
	local W = workspace:FindFirstChild("VoxelWorld")
	if W and not recolour(W, si, true) then return end
	recolour(FS, si)
end
-- a building put up later wears the season too (orchards, gardens)
FS.ChildAdded:Connect(function(m) task.wait(0.3) if curSeason ~= 0 and m.Parent then recolour(m, curSeason) end end)

-- weather: rain, fog, snow around the camera
local wx = Instance.new("Part")
wx.Anchored = true; wx.CanCollide = false; wx.CanQuery = false; wx.Transparency = 1; wx.Size = Vector3.new(220, 1, 220)
wx.Parent = workspace
local rain = Instance.new("ParticleEmitter")
rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
rain.Color = ColorSequence.new(Color3.fromRGB(170, 190, 230)); rain.LightEmission = 0.2
rain.Size = NumberSequence.new(0.18); rain.Lifetime = NumberRange.new(1.2, 1.6); rain.Speed = NumberRange.new(80, 100)
rain.EmissionDirection = Enum.NormalId.Bottom; rain.Rate = 0; rain.Squash = NumberSequence.new(3)
rain.Parent = wx
local snow = rain:Clone()
snow.Color = ColorSequence.new(Color3.new(1, 1, 1)); snow.Size = NumberSequence.new(0.35); snow.Speed = NumberRange.new(10, 16); snow.Lifetime = NumberRange.new(6, 8)
snow.Squash = NumberSequence.new(0); snow.SpreadAngle = Vector2.new(20, 20)
snow.Parent = wx

local acc = 0
-- LSET (hd-perf3): the eased sky never quite reaches its target, so every Lighting property was written again every frame with a
-- value a hair off the last one (and the fog two or three times a frame). The frame now writes into LP; at its end a number goes
-- to Lighting when it moved by a thousandth, a colour by 1/255 on a channel. Workspace attribute LightEveryFrame = true: every frame.
local LC, LN = {}, {}
local LP = setmetatable({}, { __newindex = function(_, k, v) LN[k] = v end,
	__index = function(_, k) local v = LN[k] if v ~= nil then return v end return Lighting[k] end })
local function lcommit()
	local every = workspace:GetAttribute("LightEveryFrame") == true
	for k, v in pairs(LN) do
		local o = LC[k]
		local same = false
		if o ~= nil and not every then
			if type(v) == "number" then same = math.abs(o - v) <= 0.001 * math.max(1, math.abs(v))
			else same = math.abs(o.R - v.R) < 0.0039 and math.abs(o.G - v.G) < 0.0039 and math.abs(o.B - v.B) < 0.0039 end
		end
		if not same then LC[k] = v; Lighting[k] = v end
	end
end
-- WARMUP: when the camera last jumped far (the frame's move over 200 studs); this script starts as the title closes, a jump itself
local WARMT, WARMP = os.clock(), nil
RunS.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local p = cam.CFrame.Position
	if WARMP and (p - WARMP).Magnitude > 200 then WARMT = os.clock() end
	WARMP = p
end)
-- (QA: back from the battle the camera eases to the lobby over several frames, no single jump: the hall stayed black; the change of
-- place itself starts the warm-up too)
lpw:GetAttributeChangedSignal("InGame"):Connect(function() WARMT = os.clock() end)
RunS.RenderStepped:Connect(function(dt)
	-- the title cinematic owns the light while the title is open (and its own grade: the game's grade waits)
	if game.Players.LocalPlayer:GetAttribute("Title") then
		grade.Enabled = false LDIRTY = true table.clear(LC) table.clear(LN)
		-- FXPOLISH: the title sets no exposure: the lobby's lift is taken back, and the dust stops
		if Lighting.ExposureCompensation ~= day.exp then Lighting.ExposureCompensation = day.exp end
		dustRate(false)
		return
	end
	grade.Enabled = true
	-- HALLLIGHT (the King: "adapte tout le lobby au style de la cinematique, ambiance, lumiere"): in the lobby, the light of the title's
	-- hall: night outside, a dark warm air, the torches and chandeliers as the light; the title's grade (warm tint, a little contrast)
	-- and its soft glow. The battle keeps the game's sky.
	if not lpw:GetAttribute("InGame") and (lpw:GetAttribute("HeroId") or 0) ~= 0 then
		-- FXPOLISH: warm torches against cool moonlit windows. The grade's tint is milder (a strong orange tint greyed the windows' blue),
		-- contrast and saturation lower (with the dark air they crushed the corners to black), a hair of lift and exposure so the
		-- shade keeps its stone detail; the ambient is a cool violet grey (the moon's bounce) so the torch pools read warm against it,
		-- and the moon itself (ColorShift_Top) is blue where it reaches through an opening. Bloom only on the brightest neon (the
		-- flames, the window glass), small and soft so nothing blows out. A light haze of warm-grey air gives the long hall depth.
		grade.TintColor = Color3.fromRGB(255, 245, 234); grade.Saturation = -0.08; grade.Contrast = 0.08; grade.Brightness = 0.012
		LP.ClockTime = 0.5; LP.Brightness = 0.25; LP.ExposureCompensation = -0.35 -- LOBBYTONE
		LP.ColorShift_Top = Color3.fromRGB(70, 86, 128)
		LP.EnvironmentDiffuseScale = 0; LP.EnvironmentSpecularScale = 0
		-- WARMUP (the King: "lumiere qui ne spawn pas directement quand on clique sur play, decalage de 10 sec"): after a long jump of
		-- the camera (the title's hall to the lobby) the engine lights the torches again only bit by bit, the hall black for seconds;
		-- the ambient (applied at once) holds a warm torch-like glow for 12 s (the torches took 10 to 15 s), then gives way over 5 s
		local wk = math.clamp(1 - (os.clock() - WARMT - 12) / 5, 0, 1)
		local function wa(c) return wk > 0 and c:Lerp(Color3.fromRGB(165, 122, 90), wk) or c end
		LP.OutdoorAmbient = wa(Color3.fromRGB(46, 50, 68)); LP.Ambient = wa(Color3.fromRGB(54, 50, 62))
		LP.FogColor = Color3.fromRGB(36, 30, 34); LP.FogStart = 140; LP.FogEnd = 760
		glow.Intensity = 0.24; glow.Size = 18; glow.Threshold = 0.9
		rain.Rate = 0; snow.Rate = 0
		lcommit()
		HALLED = true
		local lb = workspace:FindFirstChild("NaranxiaLobby")
		if lb then lobbyTone(lb) dustScan(lb) end
		dustRate(richFX())
		return
	end
	if HALLED then
		-- back from the lobby: the game's grade and the day's light scales again
		HALLED = false
		grade.TintColor = Color3.fromRGB(255, 251, 242); grade.Saturation = -0.22; grade.Contrast = 0.04; grade.Brightness = 0
		LP.EnvironmentDiffuseScale = 1; LP.EnvironmentSpecularScale = 1; glow.Size = 24
		LP.ExposureCompensation = day.exp -- FXPOLISH
		dustRate(false)
	end
	local target = State:GetAttribute("Night") or 0
	nv += (target - nv) * math.min(1, dt * 1.4)
	local w = State:GetAttribute("Weather") or 0
	local si = State:GetAttribute("Season") or 0
	local a, b = math.min(1, math.min(dt, 0.1) * 0.3), math.min(1, math.min(dt, 0.1) * 0.5)
	for i = 1, 4 do
		WW[i] += (((i - 1 == w) and 1 or 0) - WW[i]) * a
		SW[i] += (((i - 1 == si) and 1 or 0) - SW[i]) * b
	end
	local wRain, wFog, wSnow = WW[2], WW[3], WW[4]
	local tr, tg, tb = 0, 0, 0
	for i = 1, 4 do tr += SEAST[i][1] * SW[i] tg += SEAST[i][2] * SW[i] tb += SEAST[i][3] * SW[i] end
	-- light: hemisphere (0.34 + 0.28 day) and sun (0.12 + 0.66 day) against their day values, the sun reddening at dusk then blue
	local sm, dusk = 1 - nv, math.sin(nv * math.pi) ^ 2
	local hk = (0.34 + 0.28 * sm) / 0.62 * (1 - 0.32 * wRain - 0.12 * wFog - 0.04 * wSnow)
	local sk = (0.12 + 0.66 * sm) / 0.78 * (1 - 0.5 * wRain - 0.3 * wFog)
	LP.ClockTime = day.clock
	-- HEROES3 VEIL (game light-state.js, veil.js): while the night is deep the unlit ground is under the dark veil. Seen from the ground:
	-- real darkness (the sky's light falls by 70 %, the moon by half), so the buildings' lights and the heroes' torches are pools of
	-- light, and a near wall of purple-black fog. NaranxiaHeroFX adds the mist, the torches and the wider pools. Only on the battlefield.
	local vk = (lpw:GetAttribute("InGame") == true) and math.clamp((nv - 0.5) / 0.3, 0, 1) or 0
	LP.Brightness = day.bri * sk * (1 - 0.5 * vk)
	LP.Ambient = scaled(day.amb, hk * (1 - 0.7 * vk))
	local out = scaled(day.out, hk * (1 - 0.7 * vk))
	LP.OutdoorAmbient = Color3.new(math.min(1, out.R * tr), math.min(1, out.G * tg), math.min(1, out.B * tb))
	local top = day.top:Lerp(SUNU, dusk * 0.7):Lerp(MOON, nv * 0.75)
	LP.ColorShift_Top = Color3.new(math.min(1, top.R * tr), math.min(1, top.G * tg), math.min(1, top.B * tb))
	glow.Intensity = (0.3 + 0.7 * nv) * 0.6
	glow.Threshold = 0.8 - 0.32 * nv
	-- LIGHTONCE: the building lights are written only when their level really moved (the sky blends weather and season every frame since hd-design)
	local lb = 2.2 * math.clamp((nv - 0.15) / 0.5, 0, 1)
	if LDIRTY or math.abs(lb - LNV) > 1e-4 then
		LNV, LDIRTY = lb, false
		for _, L in pairs(lights) do L.Brightness = lb end
	end
	-- sky = fog colour: night to day, a touch of sunset at dusk, the season's tint, then the grey of the weather
	local sky = SKYN:Lerp(SKYD, sm):Lerp(SKYU, dusk * 0.45)
	sky = Color3.new(math.min(1, sky.R * tr), math.min(1, sky.G * tg), math.min(1, sky.B * tb))
	local wsum = wRain + wFog + wSnow
	if wsum > 0.001 then
		local wc = Color3.new((WXR.R * wRain + WXF.R * wFog + WXS.R * wSnow) / wsum, (WXR.G * wRain + WXF.G * wFog + WXS.G * wSnow) / wsum, (WXR.B * wRain + WXF.B * wFog + WXS.B * wSnow) / wsum)
		sky = sky:Lerp(scaled(wc, 0.2 + 0.8 * sm), math.min(0.85, wRain * 0.55 + wFog * 0.7 + wSnow * 0.5))
	end
	LP.FogColor = sky
	-- fog reach from the camera's distance to what it looks at (the King's view: 7.5 tiles), shortened by rain, fog and snow
	local cam = workspace.CurrentCamera
	local d = 24
	if lpw:GetAttribute("KingCam") then
		d = 7.5
	else
		local vw = workspace:FindFirstChild("VoxelWorld")
		if vw then
			if rpw ~= vw then rpw = vw rp.FilterDescendantsInstances = { vw } end
			local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 1600, rp)
			if hit then d = hit.Distance / 4 end
		end
	end
	local ff = 1 - 0.5 * wFog - 0.22 * wRain - 0.3 * wSnow
	LP.FogStart = (d * 0.55 + 6) * 4 * ff
	LP.FogEnd = (d * 1.9 + 38) * 4 * ff
	if vk > 0 then
		-- the veil's wall: 150 studs round a hero on foot (a little more than the castle's light), farther for a dragon in the air
		local far = lpw:GetAttribute("Dragon") and 440 or 150
		LP.FogColor = sky:Lerp(Color3.fromRGB(16, 10, 30), 0.85 * vk)
		LP.FogStart = LP.FogStart + (math.min(LP.FogStart, far * 0.2) - LP.FogStart) * vk
		LP.FogEnd = LP.FogEnd + (math.min(LP.FogEnd, far) - LP.FogEnd) * vk
	end
	-- the site picker looks from far above: the game's picker fog (site-picker.js: 260..1100 tiles), not the ground view's
	if lpw:GetAttribute("Picking") then LP.FogStart = 260 * 4; LP.FogEnd = 1100 * 4 end
	-- the lobby is a closed courtyard far from the island: no ground haze there
	if not lpw:GetAttribute("InGame") and (lpw:GetAttribute("HeroId") or 0) ~= 0 then LP.FogStart = 600; LP.FogEnd = 6000 end
	lcommit()
	wx.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 60, 0))
	rain.Rate = (w == 1) and 900 or 0
	snow.Rate = (w == 3) and 500 or 0
	acc += dt
	if acc > 1 then
		acc = 0
		local si = State:GetAttribute("Season") or 0
		if si ~= curSeason then curSeason = si task.spawn(applySeason, si) end
	end
end)
