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
-- LOADGATE: each of the 4 builds (land, props, army, horde) counts itself done; the launch card waits for all 4 before the menu shows
local function TSDONE() lp:SetAttribute("TS_n", (lp:GetAttribute("TS_n") or 0) + 1) end
lp:SetAttribute("TS_n", 0)
if lp:GetAttribute("Title") == false then return end

local T = 4 -- one tile of the game = 4 studs
local O = Vector3.new(0, 2600, 0)
local function W(x, y, z) return O + Vector3.new(x * T, y * T, z * T) end
local root = Instance.new("Folder")
root.Name = "NaranxiaTitleScene"
root.Parent = workspace
local R = Random.new()
-- the game's animation (rendering/unit-animation.js animUnit + title-army.js titlePose), shared with the unit meshes
local Pose = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaPose"))
local function part(size, cf, col, mat, tr)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic; p.Transparency = tr or 0
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end

-- ===== the far projection (the same in the server's TITLEBAKE): a client draws ~85 tiles and the sky ring stands at 56, so what the game
-- puts past 40 tiles is brought nearer along the lines of sight of shot 1 (depth 40..inf -> 40..54 tiles, sizes and heights with it) =====
local FAR0, FARW, FARK, RING = 40, 14, 60, 54
local EX, EY, EZ = -5, 2.3, 13
local function proj(x, y, z)
	local d = -z
	if d <= FAR0 then return x, y, z, 1 end
	local d2 = FAR0 + FARW * (1 - math.exp(-(d - FAR0) / FARK))
	local s = (d2 + EZ) / (d + EZ)
	return EX + (x - EX) * s, EY + (y - EY) * s, -d2, s
end
-- the inverse on the ground: a point of the near land -> the game's point and its scale
local function unproj(x2, z2)
	local d2 = -z2
	if d2 <= FAR0 then return x2, z2, 1 end
	d2 = math.min(d2, FAR0 + FARW - 0.05)
	local d = FAR0 - FARK * math.log(1 - (d2 - FAR0) / FARW)
	local s = (d2 + EZ) / (d + EZ)
	return EX + (x2 - EX) / s, -d, s
end
-- brought nearer and kept inside the ring: slid toward the eye along the same line
local function fit(x, y, z)
	local x2, y2, z2, s = proj(x, y, z)
	if x2 * x2 + z2 * z2 > RING * RING then
		local vx, vz = x2 - EX, z2 - EZ
		local a, b, c = vx * vx + vz * vz, EX * vx + EZ * vz, EX * EX + EZ * EZ - RING * RING
		local t = (-b + math.sqrt(math.max(0, b * b - a * c))) / a
		x2, y2, z2, s = EX + vx * t, EY + (y2 - EY) * t, EZ + vz * t, s * t
	end
	return x2, y2, z2, s
end
-- the fog the true distance would have added (the title fog runs 40..330 tiles)
local TFOG = Color3.fromHex("7a3a30")
local function fogK(dist) return math.clamp((dist - 40) / 290, 0, 1) end

-- ===== the land of the game's title (title-scene.js): 2-tile voxel columns, a dirt field before the army, terraced hills on the sides
-- and far behind, stone and snow on the high ones, water in the hollows; same formula, same colours =====
local function sstep(a, b, x) local t = math.clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function noise(x, z)
	return math.sin(x * 0.045 + 1.3) * math.cos(z * 0.05) + 0.55 * math.sin(x * 0.11 + z * 0.07) + 0.35 * math.sin(z * 0.13 - x * 0.09 + 2) + 0.25 * math.sin(x * 0.27 + z * 0.23)
end
-- one cell of the game's grid (x -200..200, z -330..50): height, kind (0 grass, 1 dirt, 2 stone, 3 water), colour; nil outside
local function cellAt(x, z)
	local i, j = math.floor((x + 200) / 2), math.floor((z + 330) / 2)
	if i < 0 or j < 0 or i >= 200 or j >= 190 then return nil end
	x, z = -200 + i * 2 + 1, -330 + j * 2 + 1
	local az = -z
	local side, back = sstep(0, 22, math.abs(x) - (26 + 0.72 * math.max(0, az))), sstep(0, 45, az - 150)
	local m = math.max(side, back * 1.2)
	local h, kind = 0, 0
	if m > 0 then
		local lv = math.floor(((noise(x, z) * 0.5 + 0.5) * 3.2 - 0.5) * m * 1.6 + m * 1.2)
		h = math.max(-0.5, lv * 1.4)
		if lv < 0 then kind, h = 3, -0.6 elseif lv >= 3 then kind = 2 end
		if back > 0.8 and lv >= 2 then kind = 2 end
	elseif az < 34 and az > 2 and math.abs(x) < 46 then
		kind = 1
	end
	local jj = 0.93 + 0.14 * (((i * 7 + j * 13) % 9) / 9)
	local dry = math.clamp((math.sin(x * 0.05 + 2) * math.cos(z * 0.06) * 0.5) * 3, 0, 1)
	local r, g, b
	if kind == 3 then r, g, b = 0.24 * jj, 0.52 * jj, 0.84 * jj
	elseif kind == 2 then
		if h >= 5.6 then r, g, b = 0.9, 0.92, 0.97 elseif h >= 4.2 then r, g, b = 0.66 * jj, 0.68 * jj, 0.74 * jj else r, g, b = 0.5 * jj, 0.54 * jj, 0.5 * jj end
	elseif kind == 1 then r, g, b = 0.58 * jj, 0.42 * jj, 0.27 * jj
	else
		r, g, b = 0.3 + 0.16 * dry, 0.62 - 0.006 * dry, 0.26 + 0.02 * dry
		if h >= 2.8 then local t = math.min(1, (h - 2.8) / 3) r, g, b = r + (0.5 - r) * t, g + (0.54 - g) * t, b + (0.42 - b) * t end
		r, g, b = r * jj, g * jj, b * jj
	end
	return h, kind, Color3.new(math.min(1, r), math.min(1, g), math.min(1, b))
end
-- block texture of each kind (NaranxiaBlockTex): grass, dirt, stone or snow, none on water
local KTEX = { [0] = 21, [1] = 22, [2] = 23 }
task.spawn(function()
	local n = 0
	-- columns on the near land: the game's own cells to 40 tiles, then thinner rows that each stand for a deep strip of the far land
	local function column(x2, z2, w, dpt)
		if x2 * x2 + z2 * z2 > RING * RING then return end
		local x, z, s = unproj(x2, z2)
		local h, kind, col = cellAt(x, z)
		if not h then return end
		local top = EY + (h - EY) * s
		if s < 1 then
			local dist = math.sqrt((x - EX) ^ 2 + (z - EZ) ^ 2)
			col = col:Lerp(TFOG, fogK(dist) - fogK(dist * s))
		end
		local hh = top + 1.5
		local p = part(Vector3.new(w * T, hh * T, dpt * T), CFrame.new(W(x2, top - hh / 2, z2)), col)
		if KTEX[kind] then p:SetAttribute("K", (kind == 2 and h >= 5.6) and 25 or KTEX[kind]) end
		n += 1
		if n % 300 == 0 then task.wait() end
	end
	for z2 = -39, 53, 2 do
		for x2 = -53, 53, 2 do column(x2, z2, 2, 2) if not root.Parent then return end end
	end
	for z2 = -40.25, -53.75, -0.5 do
		for x2 = -53.5, 53.5, 1 do column(x2, z2, 1, 0.5) end
		if not root.Parent then return end
	end
	TSDONE()
end)

-- ===== the game's terrain props on that land (oaks, pines, birches, rocks, gold veins, bushes, flowers: the server's PropTpl) =====
task.spawn(function()
	local pf = NX:WaitForChild("PropTpl", 120)
	if not pf or not root.Parent then return end
	local function set(prefix, a, b)
		local L = {}
		for i = a, b do local p = pf:FindFirstChild(prefix .. i) if p then table.insert(L, p) end end
		return L
	end
	local OAK, PINE, BIRCH, ALLT = set("tree", 0, 5), set("tree", 6, 9), set("tree", 10, 12), set("tree", 0, 12)
	local ROCK, GOLD, BUSH, FLOWER = set("rock", 0, 5), set("gold", 0, 2), set("bush", 0, 2), set("flower", 0, 4)
	local TZ = 1.5
	local FAR_KEEP = 0.35 -- the far strip keeps a third of the game's props (they shrink there, and the client has a part budget)
	local n = 0
	local function pick(L) return L[R:NextInteger(1, math.max(1, #L))] end
	local function put(tp, x, y, z, sc)
		if not tp then return end
		local x2, y2, z2, s = proj(x, y, z)
		if x2 * x2 + z2 * z2 > RING * RING then return end
		if s < 1 and R:NextNumber() > FAR_KEEP then return end
		local k, yk = sc * s * 4, R:NextNumber(0.9, 1.15)
		local c = tp:GetAttribute("c") or Vector3.zero
		local p = tp:Clone()
		p.Size = Vector3.new(tp.Size.X * k, tp.Size.Y * k * yk, tp.Size.Z * k)
		p.CFrame = CFrame.new(W(x2, y2, z2)) * CFrame.Angles(0, R:NextInteger(0, 3) * math.pi / 2, 0) * CFrame.new(c.X * k, c.Y * k * yk, c.Z * k)
		p.Parent = root
		n += 1
		if n % 100 == 0 then task.wait() end
	end
	-- the game's loop (14000 tries): flowers and bushes in the field, woods of oak / pine / birch on the hills, rocks and gold up high
	-- (its grass tufts, mushrooms, logs and forest trees are not exported yet: forest trees take any tree)
	for _ = 1, 14000 do
		if not root.Parent then return end
		local x, z = -190 + R:NextNumber() * 380, -320 + R:NextNumber() * 365
		local az = -z
		local h, kind = cellAt(x, z)
		if h and kind ~= 3 then
			local inPlay = math.abs(x) < 26 + 0.72 * math.max(0, az) - 4 and az < 150
			local r = R:NextNumber()
			if inPlay then
				if kind == 0 and R:NextNumber() <= 0.35 then
					if r < 0.5 then put(pick(FLOWER), x, h, z, TZ) elseif r >= 0.8 and r < 0.93 then put(pick(BUSH), x, h, z, TZ) end
				end
			elseif z > 5 or (z > -14 and math.abs(x) < 34) then
				if kind == 0 and r < 0.2 then put(pick(FLOWER), x, h, z, TZ) end
			elseif kind == 2 then
				if r < 0.16 then put(pick(ROCK), x, h, z, TZ * 1.5)
				elseif r < 0.19 then put(pick(GOLD), x, h, z, TZ * 1.5)
				elseif r < 0.3 and h < 5 then put(pick(PINE), x, h, z, TZ * 1.3) end
			elseif r < 0.55 then
				local q = R:NextNumber()
				local L = (q < 0.4) and OAK or (q < 0.74) and PINE or (q < 0.88) and BIRCH or ALLT
				put(pick(L), x, h, z, TZ * (0.9 + R:NextNumber() * 0.4))
			elseif r < 0.66 then put(pick(ROCK), x, h, z, TZ)
			elseif r < 0.82 then put(pick(BUSH), x, h, z, TZ)
			else put(pick(FLOWER), x, h, z, TZ) end
		end
	end
	TSDONE()
end)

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
	CLOUDS[i] = { m = m, v = R:NextNumber(1.5, 3.5) * T * 0.25, bx = base.X - O.X }
end

-- ===== embers rising and ash falling (title-scene.js: 260 pale embers c8b8b0, additive, 0.6, rising 1.5..2.7 tiles/s and drifting east;
-- 700 ash flakes b8aaa8, 0.75, falling 2.2..4 tiles/s with a 2.5 tiles/s wind). Born anywhere in their box so the air is full from the
-- first frame; the game's wrap at the top or the ground becomes a short fade. The tilt of each box gives the drift. =====
local emb = part(Vector3.new(120 * T, 32 * T, 110 * T), CFrame.new(W(0, 16, -45)) * CFrame.Angles(0, 0, -0.36), Color3.new(), nil, 1)
local pe = Instance.new("ParticleEmitter")
pe.Color = ColorSequence.new(Color3.fromHex("c8b8b0")); pe.LightEmission = 1; pe.LightInfluence = 0; pe.Size = NumberSequence.new(0.46)
pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.4), NumberSequenceKeypoint.new(0.88, 0.4), NumberSequenceKeypoint.new(1, 1) })
pe.Lifetime = NumberRange.new(6, 10); pe.Rate = 32; pe.Speed = NumberRange.new(6.5, 12); pe.SpreadAngle = Vector2.new(6, 6)
pe.EmissionDirection = Enum.NormalId.Top; pe.Shape = Enum.ParticleEmitterShape.Box; pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
pe.Parent = emb
pe:Emit(260)
local ash = part(Vector3.new(160 * T, 45 * T, 130 * T), CFrame.new(W(0, 22.5, -45)) * CFrame.Angles(0, 0, 0.67), Color3.new(), nil, 1)
local pa = Instance.new("ParticleEmitter")
pa.Color = ColorSequence.new(Color3.fromHex("b8aaa8")); pa.LightEmission = 0; pa.LightInfluence = 0; pa.Size = NumberSequence.new(0.34)
pa.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.25), NumberSequenceKeypoint.new(0.9, 0.25), NumberSequenceKeypoint.new(1, 1) })
pa.Lifetime = NumberRange.new(6, 10); pa.Rate = 88; pa.Speed = NumberRange.new(12, 20); pa.SpreadAngle = Vector2.new(10, 10)
pa.EmissionDirection = Enum.NormalId.Bottom; pa.Shape = Enum.ParticleEmitterShape.Box; pa.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
pa.Parent = ash
pa:Emit(700)

-- ===== arrow volleys (title-scene.js: every 3.4..5.4 s seven archers in ten loose, a 2.4..3 s arc 30 tiles high into the horde;
-- 170 shafts at most, 0.05 x 1.1 tiles, unlit fff0c0), one pool moved in one call per frame =====
local ARR = { list = {}, next = 1 }
local PARK = CFrame.new(O - Vector3.new(0, 400, 0))
local ARP, ARC = table.create(170), table.create(170)
for i = 1, 170 do
	ARP[i] = part(Vector3.new(0.05 * T, 0.05 * T, 1.1 * T), PARK, Color3.fromHex("fff0c0"), Enum.Material.Neon)
	ARC[i] = PARK
end
-- ===== lightning (every 4..11 s a bolt of six white-blue segments far behind the horde, then 0.55 s of flickering cold light) =====
local BOLTP = { { 0, 0 }, { 2.5, 18 }, { -1.5, 34 }, { 3, 52 }, { -2, 72 }, { 1, 95 }, { -3, 120 } }
local BOLT = {}
for k = 1, #BOLTP - 1 do BOLT[k] = part(Vector3.new(1, 1, 1), PARK, Color3.fromHex("e8f0ff"), Enum.Material.Neon, 1) end
local FLN, FLASH, FL = 6, 0, 0
-- the near horde moved in one call (parts and their cframes), and every red eye (pulsing together, as the game's eye points)
local HP, HC, EYES = {}, {}, {}
local EYEC = Color3.fromHex("ff3a22")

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
-- anim: an animated man of the front ranks (returns a NaranxiaPose rig too), else a still model of the reserve or the horde
local function place(t, cf, pose, scale, anim)
	local T2 = TPL[t]
	if not T2 then return end
	local S = 4 * (T2.sc or 1.35) * 1.5 * (scale or 1) * R:NextNumber(0.96, 1.04)
	local m = Instance.new("Model")
	local pm = {}
	local J = { root = cf, body = cf * CFrame.new(0, T2.hip * S, 0) * CFrame.Angles(pose and pose.body or 0, 0, 0) }
	for _, me in ipairs(T2.meshes) do
		if not me.hidden then
			local base = CFrame.new(me.pos.X * S, me.pos.Y * S, -me.pos.Z * S)
			local par = J[me.parent] or J.torso or J.body
			local cfm
			if me.name == "torso" then cfm = J.body * base
			elseif me.name == "legL" or me.name == "legR" then cfm = J.root * base
			elseif me.name == "arm" then cfm = par * base * CFrame.Angles(pose and pose.arm or 0, 0, pose and pose.armz or 0)
			elseif me.name == "armL" then cfm = par * base * CFrame.Angles(pose and pose.armL or 0, 0, pose and pose.armLz or 0)
			elseif me.name == "weapon" and pose and pose.spear then
				-- the reserve pikes stand upright at the hand (title-army.js soldierGeo: spear at the hand point, rotation -PI/2)
				cfm = CFrame.new((par * base).Position) * cf.Rotation * CFrame.Angles(math.pi / 2, 0, 0)
			elseif me.name == "weapon" then cfm = par * base * CFrame.Angles(pose and pose.weap or -0.18, 0, 0)
			elseif me.name == "cape" then cfm = par * base * CFrame.Angles(-0.12, 0, 0)
			else
				cfm = par * base
				if me.rot then cfm = cfm * CFrame.Angles(-me.rot.X, -me.rot.Y, me.rot.Z) end
			end
			-- the horde's bowed heads and parted legs (title-scene.js zPose)
			if pose and pose[me.name] and (me.name == "head" or me.name == "legL" or me.name == "legR") then cfm = cfm * CFrame.Angles(pose[me.name], 0, 0) end
			J[me.name] = cfm
			local p = me.mp:Clone()
			p.Size = me.mp.Size * S
			p.CFrame = cfm * CFrame.new(me.c.X * S, me.c.Y * S, -me.c.Z * S)
			p.CastShadow = false
			p.Parent = m
			pm[me.name] = p
		end
	end
	m.Parent = root
	if anim then return m, J, S, Pose.rig(T2.meshes, S, pm, T2.hip, R:NextInteger(1, 999999), t == "king") end
	return m, J, S
end
-- the parts of a still model and their places in its frame, to sway it with BulkMoveTo
local function still(m, base)
	local list, rel = {}, {}
	for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then list[#list + 1] = p; rel[#rel + 1] = base:ToObjectSpace(p.CFrame) end end
	return list, rel
end
local HORDE = {}
local ARCH = {}
-- still poses of the reserve (title-army.js soldierGeo Q: sword shouldered, shield set, head 0.05; pikes upright; archers at rest)
local RK = { arm = 1.0, armz = -0.28, weap = 1.38, armL = 0.3, head = -0.05 }
local RP = { arm = 0.62, armz = -0.05, armL = 0.3, head = -0.05, spear = true }
local RA = { arm = 0.45, armL = 1.28, head = -0.05 }
local ARMY = {} -- animated men (the game's TARMY): { R, ty, x, z, face, pose, atkT, cap }
local RESV = {} -- still reserve, swaying a little (resSway): { list, rel, pos, yaw, ph }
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
	-- an animated man of the two front ranks, posed each frame by NaranxiaPose (titlePose on top)
	local function man(t, x, z, face, pose)
		face = face or math.pi
		local m, _, _, Rg = place(t, CFrame.new(W(x, 0, z)) * yaw(face), nil, nil, true)
		if not m then return nil end
		local a = { R = Rg, ty = t, x = x, z = z, face = face, pose = pose, atkT = 0 }
		table.insert(ARMY, a)
		return a
	end
	-- a still man of the reserve
	local function rsv(t, x, z, face, pose)
		local cf = CFrame.new(W(x, 0, z)) * yaw(face)
		local m = place(t, cf, pose)
		if m then
			local list, rel = still(m, cf)
			table.insert(RESV, { list = list, rel = rel, pos = W(x, 0, z), yaw = yaw(face), ph = R:NextNumber(0, 6.28) })
		end
		return m
	end
	-- three battalions of knights: front rank on guard, second shouldering or resting, a third behind; bannermen behind the side ones
	for _, b in ipairs({ { -19.5, 12 }, { 0, 15 }, { 19.5, 12 } }) do
		local cx, files = b[1], b[2]
		for r = 0, 2 do
			for f = 0, files - 1 - (r % 2) do
				local x = cx + (f - (files - 1) / 2) * 1.12 + ((r % 2 == 1) and 0.56 or 0) + J(0.16)
				local dx = (x - cx) / (files * 0.56)
				local z = -5.25 + r * 1.08 + dx * dx * 0.55 + J(0.14)
				if r < 2 then man("knight", x, z, math.pi + J(0.1), r == 0 and "guard" or (R:NextNumber() < 0.5 and "shoulder" or "rest"))
				else rsv("knight", x, z, math.pi + J(0.16), RK) end
				if not step() then return end
			end
		end
		if cx ~= 0 then man("bannerman", cx + J(0.6), -1.95 + J(0.15), math.pi + J(0.06)) end
	end
	-- the King behind the centre with his royal guard and two bannermen
	man("king", 0, -1.7)
	man("guard", -0.66, -1.12)
	man("guard", 0.66, -1.12)
	for _, sd in ipairs({ -1, 1 }) do man("bannerman", sd * 2.0, -1.8, math.pi + J(0.04)) end
	-- archer companies behind, each with its bannerman (two front ranks animated: they draw when they loose)
	for _, b in ipairs({ { -25.5, 9 }, { -9, 11 }, { 9, 11 }, { 25.5, 9 } }) do
		for r = 0, 2 do
			for f = 0, b[2] - 1 - (r % 2) do
				local x = b[1] + (f - (b[2] - 1) / 2) * 1.1 + ((r % 2 == 1) and 0.55 or 0) + J(0.18)
				local z = -0.45 + r * 1.05 + J(0.16)
				if not (math.abs(x - 2.8) < 2.4 and z > 1.4) then
					if r < 2 then
						local a = man("archer", x, z, math.pi + J(0.14))
						if a then table.insert(ARCH, { x = x, z = z, a = a }) end
					elseif rsv("archer", x, z, math.pi + J(0.16), RA) then table.insert(ARCH, { x = x, z = z }) end
					if not step() then return end
				end
			end
		end
		man("bannerman", b[1] + J(0.6), 2.75 + J(0.15), math.pi + J(0.06))
	end
	-- knights on both flanks (reserve)
	for _, s in ipairs({ -1, 1 }) do
		for r = 0, 2 do
			for f = 0, 6 do
				rsv("knight", s * (30.2 + f * 1.12 + ((r % 2 == 1) and 0.56 or 0)) + J(0.16), -5.0 + r * 1.08 + J(0.14), math.pi + J(0.16), RK)
				if not step() then return end
			end
		end
	end
	-- the horde (title-scene.js): husks, walkers, runners and brutes by the game's shares, depth^0.62 to 130 tiles, the field widening
	-- with distance, posed as the game poses them (zPose: head bowed, arms reaching, legs apart; brutes bent on their knuckles).
	-- The near ones (to 40 tiles) are drawn here one by one with their sway and red eyes; the far ones come baked from the server.
	local kinds = { { "husk", 0.4 }, { "zombie", 0.42 }, { "runner", 0.12 }, { "brute", 0.06 } }
	local ZP = { arm = 1.45, armL = 1.35, head = -0.3, legL = -0.35, legR = 0.35 }
	local BP = { body = -0.58, head = 0.42, arm = 0.95, armL = 0.15, legL = -0.35, legR = 0.35 }
	for _ = 1, 1500 do
		local roll, k, acc = R:NextNumber(), "zombie", 0
		for _, kk in ipairs(kinds) do acc += kk[2] if roll <= acc then k = kk[1] break end end
		local z = -12 - (R:NextNumber() ^ 0.62) * 130
		local x = (R:NextNumber() * 2 - 1) * (26 + -z * 0.7)
		if z >= -FAR0 and x * x + z * z < RING * RING then
			local P0 = CFrame.new(W(x, 0, z)) * CFrame.Angles(0, math.pi, 0)
			local m, J, S = place(k, P0, k == "brute" and BP or ZP, 1.25)
			if m and J.head then
				-- two red specks on the face (the game's eye points: 0.1 tile, unlit)
				for _, ex in ipairs({ -0.045, 0.045 }) do
					local e = part(Vector3.new(0.1 * T, 0.1 * T, 0.1 * T), J.head * CFrame.new(ex * S, 0.08 * S, -0.097 * S), EYEC, Enum.Material.Neon)
					e.Parent = m
					table.insert(EYES, e)
				end
			end
			if m then
				local H = { x = x, z = z, ph = R:NextNumber(0, 6.28), sp = R:NextNumber(0.7, 1.5), run = (k == "runner") and 1.6 or 1, i0 = #HP, n = 0, off = {} }
				for _, p in ipairs(m:GetChildren()) do
					if p:IsA("BasePart") then
						table.insert(HP, p)
						table.insert(HC, p.CFrame)
						table.insert(H.off, P0:ToObjectSpace(p.CFrame))
						H.n += 1
					end
				end
				table.insert(HORDE, H)
			end
			if not step() then return end
		end
	end
	-- the far horde: the server's blocks (TITLEBAKE), placed where it baked them
	task.spawn(function()
		local hf = NX:WaitForChild("TitleHorde", 120)
		if not hf or not root.Parent then return end
		for _, b in ipairs(hf:GetChildren()) do
			if b:IsA("BasePart") and b:GetAttribute("at") then
				local c = b:Clone()
				c.CFrame = CFrame.new(O + c:GetAttribute("at"))
				c.Parent = root
				if c.Name == "Eyes" then table.insert(EYES, c) end
			end
		end
		TSDONE()
	end)
	-- pike blocks in reserve and the captain riding the front: their models come once the island is made
	local sp = tf:WaitForChild("spearman", 90)
	if sp and root.Parent then
		TPL.spearman = template(sp)
		for _, xr in ipairs({ { -31.5, -7.6 }, { 9.6, 31.5 } }) do
			for r = 0, 3 do
				local x = xr[1] + ((r % 2 == 1) and 0.56 or 0)
				while x <= xr[2] do
					rsv("spearman", x + J(0.2), 4.0 + r * 1.1 + J(0.18), math.pi + J(0.16), RP)
					if not step() then return end
					x += 1.12
				end
			end
		end
	end
	local cp = tf:WaitForChild("captain", 60)
	if cp and root.Parent then
		TPL.captain = template(cp)
		local a = man("captain", -12, -7.6, math.pi / 2)
		if a then a.cap = true end
	end
	TSDONE()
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
		elseif (c:IsA("DepthOfFieldEffect") or c:IsA("SunRaysEffect") or c:IsA("BloomEffect")) and c.Enabled and c.Name ~= "TitleGlow" then table.insert(HELD, { c, "Enabled", true }) c.Enabled = false end
	end
end
holdFx()
Lighting.ChildAdded:Connect(function() if lp:GetAttribute("Title") then task.defer(holdFx) end end)
local cc = Instance.new("ColorCorrectionEffect")
-- the game's grade (post-processing.js): colour +8 %, a soft S-curve (0.32 of a smoothstep), warm light; its glow at 0.3
cc.Name = "TitleGrade"; cc.TintColor = Color3.fromRGB(255, 240, 232); cc.Saturation = 0.08; cc.Contrast = 0.16
cc.Parent = Lighting
local glow = Instance.new("BloomEffect")
glow.Name = "TitleGlow"; glow.Intensity = 0.18; glow.Size = 24; glow.Threshold = 0.8
glow.Parent = Lighting
-- and its vignette (1 - 0.5 x |uv - 0.5|^2) under the menus: two black gradients that multiply
local vigG = Instance.new("ScreenGui")
vigG.Name = "TitleVignette"; vigG.IgnoreGuiInset = true; vigG.DisplayOrder = -5; vigG.ResetOnSpawn = false
do
	local kp = {}
	for i = 0, 10 do local u = i / 10 table.insert(kp, NumberSequenceKeypoint.new(u, 1 - 0.5 * (u - 0.5) ^ 2)) end
	for _, rot in ipairs({ 0, 90 }) do
		local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.new(0, 0, 0); f.BorderSizePixel = 0; f.Parent = vigG
		local g = Instance.new("UIGradient"); g.Transparency = NumberSequence.new(kp); g.Rotation = rot; g.Parent = f
	end
end
vigG.Parent = lp:WaitForChild("PlayerGui")
local function sunset()
	Lighting.GeographicLatitude = -30
	Lighting.ClockTime = 15.8
	-- a lightning flash: the cold light of the game's flash lamp and its sky (hemisphere 0.8 -> 2.2, directional 3.2)
	Lighting.Brightness = 1.1 + 1.6 * FL
	Lighting.ColorShift_Top = Color3.fromRGB(255, 154, 90)
	Lighting.EnvironmentDiffuseScale = 0; Lighting.EnvironmentSpecularScale = 0
	Lighting.OutdoorAmbient = Color3.fromRGB(118, 126, 154):Lerp(Color3.fromRGB(207, 224, 255), 0.7 * FL)
	Lighting.Ambient = Color3.fromRGB(58, 58, 80):Lerp(Color3.fromRGB(150, 165, 200), 0.7 * FL)
	cc.Brightness = 0.18 * FL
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
-- what NaranxiaPose reads for the title army (ttl: title idle), and the army's parts moved in one call per frame
local TIN = { dt = 0, clock = 0, ty = "", z = false, wl = false, atk = 0, hurt = 0, ttl = true, mine = false, calm = false, boss = false }
local AP, AC = {}, {}
local function frame(dt)
	if not lp:GetAttribute("Title") then return end
	TT += dt; st += dt
	local S = SHOTS[si]
	local lock = NX:GetAttribute("TShot")
	if lock then si = lock S = SHOTS[si] st = math.min(st, S.d * 0.5) end
	if st >= S.d then st -= S.d si = si % #SHOTS + 1 S = SHOTS[si] if si == 5 then ARR.next = 0.3 end end
	local fa = (st < 0.7) and (1 - st / 0.7) or ((st > S.d - 0.7) and ((st - (S.d - 0.7)) / 0.7) or 0)
	fade.BackgroundTransparency = 1 - fa
	local p, l = S.f(st, TT)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(W(p[1], p[2], p[3]), W(l[1], l[2], l[3]))
	sunset()
	-- clouds drift and come round again (the game wraps them at the edge of its sky)
	for _, c in ipairs(CLOUDS) do
		local dx = c.v * dt
		c.bx += dx
		if c.bx > 55 * T then c.bx -= 110 * T dx -= 110 * T end
		c.m:PivotTo(c.m:GetPivot() + Vector3.new(dx, 0, 0))
	end
	-- the army (renderTitle): idle under the game's animation, the titlePose on top; the captain rides the front from -13 to 13 tiles
	table.clear(AP) table.clear(AC)
	hf += 1
	local camPos = cam.CFrame.Position
	TIN.clock = TT
	for i, a in ipairs(ARMY) do
		a.atkT -= dt
		if a.cap then
			local dir = a.face > 0 and 1 or -1
			a.x += dir * dt * 0.8
			if a.x > 13 and dir > 0 then a.face = -math.pi / 2 elseif a.x < -13 and dir < 0 then a.face = math.pi / 2 end
		else
			a.x += math.sin(TT * 0.4 + a.R.st.ph0) * dt * 0.03
		end
		local pos = W(a.x, 0, a.z)
		-- men beyond 170 studs are posed every fourth frame
		local far = (pos - camPos).Magnitude > 170
		if not far or (hf + i) % 4 == 0 then
			TIN.dt = far and dt * 4 or dt
			TIN.ty, TIN.wl, TIN.atk = a.ty, a.cap == true, a.atkT
			Pose.solve(a.R, TIN)
			if a.cap then Pose.capPose(a.R) else Pose.titlePose(a.R, a.pose, TT, a.atkT) end
			Pose.place(a.R, CFrame.new(pos) * CFrame.Angles(0, math.pi - a.face, 0), AP, AC)
		end
	end
	-- the reserve sways (resSway: yaw 0.02, roll 0.01), a quarter of it each frame
	for i = (hf % 4) + 1, #RESV, 4 do
		local o = RESV[i]
		local sw = math.sin(TT * 1.1 + o.ph)
		local b = CFrame.new(o.pos) * CFrame.Angles(0, sw * 0.02, 0) * o.yaw * CFrame.Angles(0, 0, sw * 0.01)
		for j, pt in ipairs(o.list) do AP[#AP + 1] = pt; AC[#AC + 1] = b * o.rel[j] end
	end
	if #AP > 0 then workspace:BulkMoveTo(AP, AC, Enum.BulkMoveMode.FireCFrameChanged) end
	-- the near horde sways as in the game (bob, wander, turn, roll), every man every frame, in one move
	for _, H in ipairs(HORDE) do
		local s = TT * H.sp + H.ph
		local pv = CFrame.new(W(H.x + math.sin(s * 0.5) * 0.5, math.abs(math.sin(s * 2.2)) * 0.16 * H.run, H.z + math.cos(s * 0.4) * 0.6 + math.sin(TT * 0.3) * 0.8))
			* CFrame.Angles(0, math.pi + math.sin(s * 0.7) * 0.35 + (H.x > 0 and 0.04 or -0.04), 0) * CFrame.Angles(0, 0, math.sin(s * 2.2) * 0.09)
		local off, i0 = H.off, H.i0
		for j = 1, H.n do HC[i0 + j] = pv * off[j] end
	end
	if #HP > 0 then workspace:BulkMoveTo(HP, HC, Enum.BulkMoveMode.FireCFrameChanged) end
	-- the eyes pulse together (opacity 0.7 + 0.3 sin 2.1 t)
	local et = 0.3 - 0.3 * math.sin(TT * 2.1)
	for _, e in ipairs(EYES) do e.Transparency = et end
	-- volleys: seven archers in ten loose together, each arrow on its arc (brought nearer past 40 tiles like the horde it falls on)
	ARR.next -= dt
	if ARR.next <= 0 then
		ARR.next = 3.4 + R:NextNumber() * 2
		for _, a in ipairs(ARCH) do
			if R:NextNumber() < 0.7 then
				if a.a then a.a.atkT = Pose.ATKT end -- an animated archer draws and looses
				table.insert(ARR.list, { sx = a.x, sz = a.z - 0.5, tx = a.x + (R:NextNumber() - 0.5) * 14, tz = -35 - R:NextNumber() * 45, t0 = TT + R:NextNumber() * 0.25, dur = 2.4 + R:NextNumber() * 0.6 })
			end
		end
	end
	local L, ai = ARR.list, 0
	for i = #L, 1, -1 do
		local a = L[i]
		local p = (TT - a.t0) / a.dur
		if p > 1 then
			L[i] = L[#L]
			L[#L] = nil
		elseif p >= 0 and ai < 170 then
			local q = p + 0.02
			local x1, y1, z1 = fit(a.sx + (a.tx - a.sx) * p, 2.2 + 61.6 * p * (1 - p), a.sz + (a.tz - a.sz) * p)
			local x2, y2, z2 = fit(a.sx + (a.tx - a.sx) * q, 2.2 + 61.6 * q * (1 - q), a.sz + (a.tz - a.sz) * q)
			ai += 1
			ARC[ai] = CFrame.lookAt(W(x1, y1, z1), W(x2, y2, z2))
		end
	end
	for j = ai + 1, 170 do ARC[j] = PARK end
	workspace:BulkMoveTo(ARP, ARC, Enum.BulkMoveMode.FireCFrameChanged)
	-- lightning: a bolt far behind the horde (brought nearer and sized with it), the light flickering for 0.55 s
	FLN -= dt
	if FLN <= 0 then
		FLN = 4 + R:NextNumber() * 7
		FLASH = 0.55
		local bx, bz = (R:NextNumber() - 0.5) * 260, -200 - R:NextNumber() * 70
		local _, _, _, s = fit(bx, -3, bz)
		for k = 1, #BOLT do
			local a, b = BOLTP[k], BOLTP[k + 1]
			local l = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			local cx, cy = bx + (a[1] + b[1]) / 2, -3 + (a[2] + b[2]) / 2
			BOLT[k].Size = Vector3.new(1.3 * s * T, l * s * T, 1.3 * s * T)
			BOLT[k].CFrame = CFrame.new(W(EX + (cx - EX) * s, EY + (cy - EY) * s, EZ + (bz - EZ) * s)) * CFrame.Angles(0, 0, -math.atan2(b[1] - a[1], b[2] - a[2]))
			BOLT[k].Transparency = 0
		end
	end
	if FLASH > 0 then
		FLASH -= dt
		FL = ((math.sin(FLASH * 60) > -0.2) and 1 or 0.3) * math.max(0, FLASH) / 0.55
		if FLASH <= 0.3 then for _, p in ipairs(BOLT) do p.Transparency = 1 end end
		if FLASH <= 0 then FL = 0 end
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
