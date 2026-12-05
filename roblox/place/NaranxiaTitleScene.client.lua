--!nocheck
-- NaranxiaTitleScene: the game's title cinematic (rendering/title-scene.js, models/title-army.js): at sunset the King's army stands in
-- its lines, banners up, before an endless horde; clouds drift, embers rise, archers loose volleys, the camera moves through five shots.
-- Built on this client only, far above the island, while the title is open; gone once the game starts.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TS = game:GetService("TweenService")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local cam = workspace.CurrentCamera
if lp:GetAttribute("Title") == false then return end

local T = 4 -- one tile of the game = 4 studs
local O = Vector3.new(0, 2600, 0)
local function W(x, y, z) return O + Vector3.new(x * T, y * T, z * T) end
local root = Instance.new("Folder")
root.Name = "NaranxiaTitleScene"
root.Parent = workspace
local R = Random.new()
local function part(size, cf, col, mat, tr)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic; p.Transparency = tr or 0
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end

-- ===== the land: a meadow, terraced hills behind, blocky trees =====
part(Vector3.new(2400, 8, 2400), CFrame.new(O + Vector3.new(0, -4, -400)), Color3.fromRGB(56, 86, 46)):SetAttribute("K", 21)
for i = 1, 70 do
	local x, z = R:NextNumber(-55, 55), R:NextNumber(-54, -46)
	local w, d, h = R:NextNumber(8, 22), R:NextNumber(4, 10), math.floor(R:NextNumber(1, 4)) * 0.35
	part(Vector3.new(w * T, h * T, d * T), CFrame.new(W(x, h / 2 - 0.2, z)), Color3.fromRGB(78, 104, 52):Lerp(Color3.fromRGB(122, 58, 48), 0.35 + h * 0.1)):SetAttribute("K", 21)
end
local function tree(x, z, s)
	local h = R:NextNumber(3, 5) * s
	part(Vector3.new(0.7 * T * s, h * T, 0.7 * T * s), CFrame.new(W(x, h / 2, z)), Color3.fromRGB(92, 64, 40)):SetAttribute("K", 61)
	local pine = R:NextNumber() < 0.5
	local lc = pine and Color3.fromRGB(40, 78, 46) or Color3.fromRGB(58, 98, 46)
	if pine then
		for k = 0, 2 do part(Vector3.new((3 - k) * T * s, 1.1 * T * s, (3 - k) * T * s), CFrame.new(W(x, h + k * 1.1 * s - 0.6, z)), lc):SetAttribute("K", 30) end
	else
		part(Vector3.new(3.2 * T * s, 2.6 * T * s, 3.2 * T * s), CFrame.new(W(x, h + 0.6 * s, z)), lc):SetAttribute("K", 30)
	end
end
for i = 1, 90 do
	local x, z = R:NextNumber(-52, 52), R:NextNumber(-50, 20)
	if z < -14 and math.abs(x) > 22 + 0.72 * -z then tree(x, z, R:NextNumber(0.9, 1.3)) end -- trees only beyond the field, as in the game
end

-- ===== the sky of the game's title (gradTex: a screen gradient, here mapped to the height on the walls as the camera sees them) =====
local function hex(h) return Color3.fromRGB(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16)) end
local function sgui(p, face, ppS)
	local g = Instance.new("SurfaceGui")
	g.Face = face; g.LightInfluence = 0; g.Brightness = 1; g.AlwaysOnTop = false
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; g.PixelsPerStud = ppS or 1; g.MaxDistance = 0
	g.Parent = p
	return g
end
do
	local D, Y0, HH, Wd = 225, -30, 260, 1000
	local SEQ = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("150c18")), ColorSequenceKeypoint.new(0.52, hex("150c18")),
		ColorSequenceKeypoint.new(0.72, hex("3a1522")), ColorSequenceKeypoint.new(0.9, hex("8a2e26")), ColorSequenceKeypoint.new(1, hex("bc522a")),
	})
	local function wall(size, cf)
		local p = part(size, cf, hex("150c18"), Enum.Material.SmoothPlastic, 1)
		local g = sgui(p, Enum.NormalId.Front, 0.5)
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BorderSizePixel = 0; f.BackgroundColor3 = Color3.new(1, 1, 1); f.Parent = g
		local gr = Instance.new("UIGradient"); gr.Color = SEQ; gr.Rotation = 90; gr.Parent = f
	end
	-- a ring of 28 panels: the same distance all round, so the gradient never breaks at a corner
	local yc = O.Y + Y0 + HH / 2
	local NP = 28
	local pw = 2 * D * math.tan(math.pi / NP) + 2
	for k = 0, NP - 1 do
		local a = k * 2 * math.pi / NP
		local c = Vector3.new(O.X + math.sin(a) * D, yc, O.Z + math.cos(a) * D)
		wall(Vector3.new(pw, HH, 1), CFrame.lookAt(c, Vector3.new(O.X, yc, O.Z)))
	end
	local top = part(Vector3.new(Wd, 1, Wd), CFrame.new(O.X, O.Y + Y0 + HH, O.Z), hex("150c18"), Enum.Material.SmoothPlastic, 1)
	local g = sgui(top, Enum.NormalId.Bottom, 0.1)
	local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BorderSizePixel = 0; f.BackgroundColor3 = hex("150c18"); f.Parent = g
end

-- ===== the sun: the game's square sun with its big soft glow, at the same place on the screen (nearer, same angle) =====
local SUNP = W(5.1, 7.1, -46.8)
do
	local GS = 36 * T -- glow sprite (190 in the game) ; the square sun sprite is 46 there, 12.1 tiles here
	local p = part(Vector3.new(GS, GS, 1), CFrame.lookAt(SUNP, SUNP + Vector3.new(0, 0, 1)), Color3.new(), Enum.Material.SmoothPlastic, 1)
	local g = sgui(p, Enum.NormalId.Front, 0.5)
	-- glow: rings of the game's glow colour, fainter outward
	for i = 1, 14 do
		local k = i / 14
		local f = Instance.new("Frame")
		local sz = 1 - k * 0.92
		f.Size = UDim2.fromScale(sz, sz); f.AnchorPoint = Vector2.new(0.5, 0.5); f.Position = UDim2.fromScale(0.5, 0.5)
		f.BackgroundColor3 = Color3.fromRGB(255, 80 + k * 60, 40 + k * 30); f.BackgroundTransparency = 1 - 0.07 * k ^ 0.7; f.BorderSizePixel = 0
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0.5, 0); c.Parent = f
		f.Parent = g
	end
	local SQ = 8.7 / 36
	for _, q in ipairs({ { 14, "ffb070", 0.5 }, { 12, "ffb070", 0 }, { 10, "ffd8a0", 0 }, { 8, "fff0d0", 0 }, { 6, "ffffff", 0 } }) do
		local f = Instance.new("Frame")
		local sz = SQ * q[1] / 16
		f.Size = UDim2.fromScale(sz, sz); f.AnchorPoint = Vector2.new(0.5, 0.5); f.Position = UDim2.fromScale(0.5, 0.5)
		f.BackgroundColor3 = hex(q[2]); f.BackgroundTransparency = q[3]; f.BorderSizePixel = 0; f.Parent = g
	end
end
local CLOUDS = {}
for i = 1, 26 do
	local m = Instance.new("Model")
	local n = 4 + R:NextInteger(0, 4)
	local base = W(R:NextNumber(-55, 55), R:NextNumber(6, 11), R:NextNumber(-53, -48))
	for k = 0, n - 1 do
		local p = part(Vector3.new(R:NextNumber(1.8, 3.3) * T, R:NextNumber(0.6, 1.0) * T, R:NextNumber(1.2, 2.0) * T), CFrame.new(base + Vector3.new((k * 1.6 - n * 0.8 + R:NextNumber(0, 0.8)) * T, R:NextNumber(0, 0.5) * T, R:NextNumber(0, 1.3) * T)), Color3.fromRGB(60, 42, 58), Enum.Material.Neon, 0.04)
		p.Parent = m
	end
	m.Parent = root
	CLOUDS[i] = { m = m, v = R:NextNumber(1.5, 3.5) * T * 0.25 }
end

-- ===== embers rising and ash falling =====
local emb = part(Vector3.new(120 * T, 1, 110 * T), CFrame.new(W(0, 0.2, -45)), Color3.new(), nil, 1)
local pe = Instance.new("ParticleEmitter")
pe.Color = ColorSequence.new(Color3.fromRGB(255, 170, 90)); pe.LightEmission = 1; pe.Size = NumberSequence.new(0.5)
pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }); pe.Lifetime = NumberRange.new(6, 10)
pe.Rate = 40; pe.Speed = NumberRange.new(2, 5); pe.SpreadAngle = Vector2.new(20, 20); pe.EmissionDirection = Enum.NormalId.Top; pe.Shape = Enum.ParticleEmitterShape.Box
pe.Acceleration = Vector3.new(1, 0.5, 0); pe.Parent = emb
local ash = part(Vector3.new(160 * T, 1, 130 * T), CFrame.new(W(0, 45, -45)), Color3.new(), nil, 1)
local pa = Instance.new("ParticleEmitter")
pa.Color = ColorSequence.new(Color3.fromRGB(190, 176, 172)); pa.Size = NumberSequence.new(0.35); pa.Lifetime = NumberRange.new(12, 16)
pa.Transparency = NumberSequence.new(0.3); pa.Rate = 80; pa.Speed = NumberRange.new(4, 7); pa.EmissionDirection = Enum.NormalId.Bottom; pa.Shape = Enum.ParticleEmitterShape.Box
pa.Acceleration = Vector3.new(0.8, 0, 0); pa.Parent = ash

-- ===== the army and the horde, from the game's own models =====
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
local TPL = {}
local function place(t, cf, pose, scale)
	local T2 = TPL[t]
	if not T2 then return end
	local S = 4 * (T2.sc or 1.35) * 1.5 * (scale or 1) * R:NextNumber(0.96, 1.04)
	local m = Instance.new("Model")
	local J = { root = cf, body = cf * CFrame.new(0, T2.hip * S, 0) }
	for _, me in ipairs(T2.meshes) do
		if not me.hidden then
			local base = CFrame.new(me.pos.X * S, me.pos.Y * S, -me.pos.Z * S)
			local par = J[me.parent] or J.torso or J.body
			local cfm
			if me.name == "torso" then cfm = J.body * base
			elseif me.name == "legL" or me.name == "legR" then cfm = J.root * base
			elseif me.name == "arm" then cfm = par * base * CFrame.Angles(pose and pose.arm or 0, 0, pose and pose.armz or 0)
			elseif me.name == "armL" then cfm = par * base * CFrame.Angles(pose and pose.armL or 0, 0, pose and pose.armLz or 0)
			elseif me.name == "weapon" then cfm = par * base * CFrame.Angles(pose and pose.weap or -0.18, 0, 0)
			elseif me.name == "cape" then cfm = par * base * CFrame.Angles(-0.12, 0, 0)
			else
				cfm = par * base
				if me.rot then cfm = cfm * CFrame.Angles(-me.rot.X, -me.rot.Y, me.rot.Z) end
			end
			J[me.name] = cfm
			local p = me.mp:Clone()
			p.Size = me.mp.Size * S
			p.CFrame = cfm * CFrame.new(me.c.X * S, me.c.Y * S, -me.c.Z * S)
			p.CastShadow = false
			p.Parent = m
		end
	end
	m.Parent = root
	return m
end
local HORDE = {}
local ARCH = {}
-- poses of the game (title-army.js titlePose), rotations about x negated for Roblox
local GUARD = { arm = 0.45, armz = -0.08, armL = 0.66, armLz = 0.14, weap = 0.62 }
local SHOULDER = { arm = 1.0, armz = -0.28, weap = 1.38 }
local REST = { arm = 0.15, weap = -1.52 }
local PIKE = { arm = 0.62, armz = -0.05, weap = 0 }
local ARCHP = { arm = 0.45, armL = 1.28 }
task.spawn(function()
	local tf = NX:WaitForChild("UnitTpl", 90)
	if not tf or not root.Parent then return end
	for _, t in ipairs({ "knight", "archer", "bannerman", "king", "guard", "zombie", "husk", "runner", "brute" }) do
		local f = tf:WaitForChild(t, 30)
		if f then TPL[t] = template(f) end
	end
	local J = function(a) return (R:NextNumber() - 0.5) * a end
	local n = 0
	local function step() n += 1 if n % 16 == 0 then task.wait() end return root.Parent ~= nil end
	local function yaw(face) return CFrame.Angles(0, math.pi - face, 0) end -- game face PI = looking at the horde
	local function at(t, x, z, face, pose, sc) return place(t, CFrame.new(W(x, 0, z)) * yaw(face or math.pi), pose, sc) end
	-- three battalions of knights: front rank on guard, second shouldering or resting, a third behind; bannermen behind the side ones
	for _, b in ipairs({ { -19.5, 12 }, { 0, 15 }, { 19.5, 12 } }) do
		local cx, files = b[1], b[2]
		for r = 0, 2 do
			for f = 0, files - 1 - (r % 2) do
				local x = cx + (f - (files - 1) / 2) * 1.12 + ((r % 2 == 1) and 0.56 or 0) + J(0.16)
				local dx = (x - cx) / (files * 0.56)
				local z = -5.25 + r * 1.08 + dx * dx * 0.55 + J(0.14)
				at("knight", x, z, math.pi + J(0.1), r == 0 and GUARD or (r == 1 and (R:NextNumber() < 0.5 and SHOULDER or REST) or SHOULDER))
				if not step() then return end
			end
		end
		if cx ~= 0 then at("bannerman", cx + J(0.6), -1.95 + J(0.15), math.pi + J(0.06)) end
	end
	-- the King behind the centre with his royal guard and two bannermen
	at("king", 0, -1.7)
	at("guard", -0.66, -1.12)
	at("guard", 0.66, -1.12)
	for _, sd in ipairs({ -1, 1 }) do at("bannerman", sd * 2.0, -1.8, math.pi + J(0.04)) end
	-- archer companies behind, each with its bannerman
	for _, b in ipairs({ { -25.5, 9 }, { -9, 11 }, { 9, 11 }, { 25.5, 9 } }) do
		for r = 0, 2 do
			for f = 0, b[2] - 1 - (r % 2) do
				local x = b[1] + (f - (b[2] - 1) / 2) * 1.1 + ((r % 2 == 1) and 0.55 or 0) + J(0.18)
				local z = -0.45 + r * 1.05 + J(0.16)
				if not (math.abs(x - 2.8) < 2.4 and z > 1.4) then
					local m = at("archer", x, z, math.pi + J(0.14), ARCHP)
					if m then table.insert(ARCH, m) end
					if not step() then return end
				end
			end
		end
		at("bannerman", b[1] + J(0.6), 2.75 + J(0.15), math.pi + J(0.06))
	end
	-- knights on both flanks
	for _, s in ipairs({ -1, 1 }) do
		for r = 0, 2 do
			for f = 0, 6 do
				at("knight", s * (30.2 + f * 1.12 + ((r % 2 == 1) and 0.56 or 0)) + J(0.16), -5.0 + r * 1.08 + J(0.14), math.pi + J(0.16), SHOULDER)
				if not step() then return end
			end
		end
	end
	-- the horde: husks, walkers, runners and brutes as far as the eye goes, facing the army
	local kinds = { { "husk", 0.4 }, { "zombie", 0.42 }, { "runner", 0.12 }, { "brute", 0.06 } }
	for i = 1, 220 do
		local roll, k = R:NextNumber(), "zombie"
		local acc = 0
		for _, kk in ipairs(kinds) do acc += kk[2] if roll <= acc then k = kk[1] break end end
		local depth = R:NextNumber() ^ 0.62
		local z = -12 - depth * 62
		local wd = 26 + -z * 0.7
		local x = (R:NextNumber() * 2 - 1) * wd
		local m = place(k, CFrame.new(W(x, 0, z)) * CFrame.Angles(0, math.pi + J(0.5), 0), { arm = 1.4, armL = 1.4 }, 1.25)
		if m then table.insert(HORDE, { m = m, ph = R:NextNumber(0, 6.28), base = m:GetPivot() }) end
		if not step() then return end
	end
	-- pike blocks in reserve and the captain riding the front: their models come once the island is made
	local sp = tf:WaitForChild("spearman", 90)
	if sp and root.Parent then
		TPL.spearman = template(sp)
		for _, xr in ipairs({ { -31.5, -7.6 }, { 9.6, 31.5 } }) do
			for r = 0, 3 do
				local x = xr[1] + ((r % 2 == 1) and 0.56 or 0)
				while x <= xr[2] do
					at("spearman", x + J(0.2), 4.0 + r * 1.1 + J(0.18), math.pi + J(0.16), PIKE)
					if not step() then return end
					x += 1.12
				end
			end
		end
	end
	local cp = tf:WaitForChild("captain", 60)
	if cp and root.Parent then TPL.captain = template(cp) at("captain", -12, -7.6, math.pi / 2) end
end)

-- ===== the light of a red sunset while the title is open =====
local saved = { GeographicLatitude = Lighting.GeographicLatitude, ColorShift_Top = Lighting.ColorShift_Top, EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale, EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale, ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness, OutdoorAmbient = Lighting.OutdoorAmbient, Ambient = Lighting.Ambient, FogColor = Lighting.FogColor, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart }
local atm = Lighting:FindFirstChildOfClass("Atmosphere")
local atmSaved = atm and { Density = atm.Density, Offset = atm.Offset, Color = atm.Color, Decay = atm.Decay, Glare = atm.Glare, Haze = atm.Haze }
local atmMine = false
-- the game's linear fog needs no atmosphere, and no blur or rays: they are held aside while the title is open
local HELD = {}
local function holdFx()
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") then table.insert(HELD, { c, "Parent", Lighting }) c.Parent = nil
		elseif (c:IsA("DepthOfFieldEffect") or c:IsA("SunRaysEffect") or c:IsA("BloomEffect")) and c.Enabled then table.insert(HELD, { c, "Enabled", true }) c.Enabled = false end
	end
end
holdFx()
Lighting.ChildAdded:Connect(function() if lp:GetAttribute("Title") then task.defer(holdFx) end end)
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "TitleGrade"; cc.TintColor = Color3.fromRGB(255, 240, 232); cc.Saturation = 0.05; cc.Contrast = 0.06
cc.Parent = Lighting
local function sunset()
	Lighting.GeographicLatitude = -30
	Lighting.ClockTime = 15.8
	Lighting.Brightness = 1.1
	Lighting.ColorShift_Top = Color3.fromRGB(255, 154, 90)
	Lighting.EnvironmentDiffuseScale = 0; Lighting.EnvironmentSpecularScale = 0
	Lighting.OutdoorAmbient = Color3.fromRGB(118, 126, 154)
	Lighting.Ambient = Color3.fromRGB(58, 58, 80)
	Lighting.FogColor = Color3.fromRGB(122, 58, 48); Lighting.FogStart = 160; Lighting.FogEnd = 1320
end

-- ===== the five shots of the game (tiles; the camera fades between them) =====
local function sm(k) return k * k * (3 - 2 * k) end
local SHOTS = {
	{ d = 16, f = function(t, TT) return { -5 + math.sin(TT * 0.11) * 4, 2.3 + math.sin(TT * 0.17) * 0.25, 13 + math.sin(TT * 0.09) * 1.2 }, { math.sin(TT * 0.1) * 2, 5.8, -40 } end },
	{ d = 10, f = function(t) local e = sm(t / 10) return { -6 + e * 10, 3.2 + e * 17, 10 - e * 3 }, { e * 4, 1.5 - e * 1.5, -58 } end },
	{ d = 10, f = function(t) local k = t / 10 return { -21 + k * 26, 1.35, -12.5 }, { -18 + k * 26, 3.4, -2 } end },
	{ d = 9, f = function(t) local k = t / 9 return { 3.4 - k * 1.2, 1.65, -11.4 + k * 0.6 }, { 0, 2.7, -7.6 } end },
	{ d = 10, f = function(t) local k = t / 10 return { 3.6 - k * 1.6, 1.25, 3.3 }, { -2, 9 + k * 5, -34 } end },
}
local fadeG = Instance.new("ScreenGui")
fadeG.Name = "TitleFade"; fadeG.IgnoreGuiInset = true; fadeG.DisplayOrder = 49; fadeG.ResetOnSpawn = false; fadeG.Parent = lp:WaitForChild("PlayerGui")
local fade = Instance.new("Frame"); fade.Size = UDim2.fromScale(1, 1); fade.BackgroundColor3 = Color3.new(0, 0, 0); fade.BorderSizePixel = 0; fade.BackgroundTransparency = 1; fade.Parent = fadeG
local TT, si, st = 0, 1, 0
local hf = 0
local function frame(dt)
	if not lp:GetAttribute("Title") then return end
	TT += dt; st += dt
	local S = SHOTS[si]
	local lock = NX:GetAttribute("TShot")
	if lock then si = lock S = SHOTS[si] st = math.min(st, S.d * 0.5) end
	if st >= S.d then st -= S.d si = si % #SHOTS + 1 S = SHOTS[si] end
	local fa = (st < 0.7) and (1 - st / 0.7) or ((st > S.d - 0.7) and ((st - (S.d - 0.7)) / 0.7) or 0)
	fade.BackgroundTransparency = 1 - fa
	local p, l = S.f(st, TT)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(W(p[1], p[2], p[3]), W(l[1], l[2], l[3]))
	sunset()
	for _, c in ipairs(CLOUDS) do c.m:PivotTo(c.m:GetPivot() + Vector3.new(c.v * dt, 0, 0)) end
	-- the horde sways, a few at a time
	hf += 1
	local n = #HORDE
	if n > 0 then
		for i = (hf % 4) + 1, n, 4 do
			local h = HORDE[i]
			h.m:PivotTo(h.base * CFrame.new(0, 0, math.sin(TT * 1.3 + h.ph) * 0.6) * CFrame.Angles(0, math.sin(TT * 0.7 + h.ph) * 0.2, math.sin(TT * 2 + h.ph) * 0.05))
		end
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
	for k, v in pairs(saved) do pcall(function() Lighting[k] = v end) end
	for _, h in ipairs(HELD) do pcall(function() h[1][h[2]] = h[3] end) end
	cam.FieldOfView = 70
end
lp:GetAttributeChangedSignal("Title"):Connect(closeScene)
