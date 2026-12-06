--!nocheck
-- NaranxiaTitleScene: behind the title menu, the King on his throne in the great hall, his two royal guards one step below him and
-- a bannerman beside them, under torches. THRONEROOM (the King: "retire la cinematique, elle prend trop de ressources; fais juste
-- une animation du roi sur le trone avec les gardes royaux et un bannerman a cote; respecte le style de build du jeu"):
--   the hall is built of the game's blocks: one block = one tile = 4 studs, cubes and half slabs as the game's block models lay them,
--   each carrying its block kind (attribute K) so NaranxiaBlockTex draws the game's pixel textures on it (stone bricks, flagstones,
--   planks, logs, wool, metal); banners are cloth with a pattern only, in the kingdom's blue and gold; the men are the game's units
--   (Naranxia.UnitTpl) at the game's own size, moved by the game's animation (NaranxiaPose), the King seated.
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

-- ===== blocks (tiles): a block from x0, y0, z0 to x1, y1, z1, with its game block kind =====
local K_BRICK, K_FLAG, K_PLANK, K_LOG, K_WOOL, K_METAL, K_POLISH = 64, 79, 60, 61, 69, 74, 85
local STONE, STONE2, DARK = rgb(146, 136, 122), rgb(126, 116, 102), rgb(96, 90, 84)
local FLAGC, POLC = rgb(150, 144, 134), rgb(176, 170, 160)
local WOOD, DWOOD, LOGC = rgb(150, 110, 70), rgb(104, 72, 44), rgb(112, 82, 52)
local BLUE, DBLUE, GOLD, RED, WHITE = rgb(56, 92, 190), rgb(38, 62, 140), rgb(232, 196, 90), rgb(170, 52, 48), rgb(236, 230, 216)
local FLAME = rgb(255, 176, 70)
local function part(size, cf, col, mat, tr)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic; p.Transparency = tr or 0
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = root
	return p
end
local function box(x0, y0, z0, x1, y1, z1, col, k, shadow)
	local a, b = W(x0, y0, z0), W(x1, y1, z1)
	local p = part(Vector3.new(math.abs(b.X - a.X), math.abs(b.Y - a.Y), math.abs(b.Z - a.Z)), CFrame.new((a + b) / 2), col)
	if k then p:SetAttribute("K", k) end
	if shadow then p.CastShadow = true end
	return p
end
local function light(p, col, range, bri)
	local l = Instance.new("PointLight")
	l.Color = col; l.Range = range; l.Brightness = bri; l.Shadows = false
	l.Parent = p
	return l
end

-- ===== banners: a cloth of 20 x 40 pixels wearing a pattern only (the game's banner-art), blue and gold =====
local function rect(sg, x0, y0, x1, y1, col)
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0; f.BackgroundColor3 = col
	f.Position = UDim2.new(x0 / 20, 0, y0 / 40, 0); f.Size = UDim2.new((x1 - x0) / 20, 0, (y1 - y0) / 40, 0)
	f.Parent = sg
end
local PATTERNS = {
	function(sg, c) for i = 0, 9 do rect(sg, i, 10 + i * 2, i + 1, 18 + i * 2, c) rect(sg, 19 - i, 10 + i * 2, 20 - i, 18 + i * 2, c) end end, -- chevron
	function(sg, c, c2) rect(sg, 0, 0, 20, 40, c) rect(sg, 3, 3, 17, 37, c2) rect(sg, 6, 6, 14, 34, c) end, -- frames
	function(sg, c) rect(sg, 8, 0, 12, 40, c) rect(sg, 0, 14, 20, 20, c) end, -- cross
}
local CLOTH = {} -- the banners on the wall sway a little: { part, base cframe, phase }
local CHAND -- the chandelier: its parts, their places from the hook, the hook
local function banner(x, y, z, w, h, pat)
	-- the crossbar of dark wood, the cloth hanging under it (x, y: the middle of the bar, z: the wall's face)
	box(x - w / 2 - 0.15, y, z, x + w / 2 + 0.15, y + 0.15, z + 0.15, DWOOD, K_PLANK)
	local c = part(Vector3.new(w * T, h * T, 0.2), CFrame.new(W(x, y - h / 2, z + 0.1)), BLUE)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Back; sg.LightInfluence = 1; sg.ClipsDescendants = true
	PATTERNS[pat](sg, GOLD, BLUE)
	rect(sg, 0, 0, 20, 1.5, GOLD)
	sg.Parent = c
	CLOTH[#CLOTH + 1] = { c, c.CFrame * CFrame.new(0, h * T / 2, 0), R:NextNumber(0, 6) }
end

-- ===== torches on the walls and the two braziers before the steps: a flame, its fire and a warm light that flickers =====
local FLAMES = {}
local function flame(x, y, z, size, range, bri)
	local f = part(Vector3.new(size, size, size) * T, CFrame.new(W(x, y, z)), FLAME, Enum.Material.Neon, 0.25)
	local fi = Instance.new("Fire")
	fi.Size = size * 9; fi.Heat = 7; fi.Color = rgb(255, 150, 60); fi.SecondaryColor = rgb(255, 210, 120)
	fi.Parent = f
	FLAMES[#FLAMES + 1] = { light(f, rgb(255, 160, 80), range, bri), bri, R:NextNumber(0, 9) }
	return f
end
local function torch(x, y, z, dz)
	-- a stick of dark wood out of the wall, tilted, the flame on its tip
	local p = part(Vector3.new(0.15, 0.6, 0.15) * T, CFrame.new(W(x, y, z + dz * 0.2)) * CFrame.Angles(dz * 0.35, 0, 0), DWOOD)
	p:SetAttribute("K", K_PLANK)
	flame(x, y + 0.36, z + dz * 0.32, 0.14, 20, 0.9)
end

-- ===== the hall (tiles; the throne at x 0, its back to the north wall at z -8; the camera at the south) =====
local function buildHall()
	-- floor of flagstones, a red carpet from the steps to the camera
	box(-9, -1, -8, 9, 0, 9, FLAGC, K_FLAG)
	box(-1.5, 0, -2, 1.5, 0.0625, 9, RED, K_WOOL)
	box(-1.6, 0, -2, -1.5, 0.07, 9, GOLD, K_METAL) box(1.5, 0, -2, 1.6, 0.07, 9, GOLD, K_METAL)
	-- the dais: two steps of polished stone, the lower one a half slab (the game's slabs), the carpet up them
	box(-5, 0, -8, 5, 0.5, -2, POLC, K_POLISH, true)
	box(-3.5, 0.5, -8, 3.5, 1, -3.5, POLC, K_POLISH, true)
	box(-1.5, 0.5, -3.5, 1.5, 0.5625, -2, RED, K_WOOL)
	box(-1, 1, -6.5, 1, 1.0625, -3.5, RED, K_WOOL)
	-- the throne: a gold base, a seat of red wool, gold arms, a tall back of blue wool framed in gold with a gold crest
	box(-1, 1, -7, 1, 1.5, -5.5, GOLD, K_METAL, true)
	box(-0.75, 1.5, -6.9, 0.75, 1.75, -5.6, RED, K_WOOL)
	box(-1, 1.5, -7, -0.75, 2.25, -5.5, GOLD, K_METAL, true) box(0.75, 1.5, -7, 1, 2.25, -5.5, GOLD, K_METAL, true)
	box(-1, 1.5, -7.25, 1, 4.25, -6.9, GOLD, K_METAL, true)
	box(-0.75, 1.75, -6.95, 0.75, 4, -6.85, BLUE, K_WOOL)
	box(-0.5, 4.25, -7.25, 0.5, 4.75, -6.9, GOLD, K_METAL) box(-0.25, 4.75, -7.25, 0.25, 5, -6.9, GOLD, K_METAL)
	-- the north wall of stone bricks, pillars of logs, a band of dark bricks at the foot
	box(-9, 0, -9, 9, 8, -8, STONE, K_BRICK)
	box(-9, 0, -8, 9, 0.5, -7.75, DARK, K_BRICK)
	for _, x in ipairs({ -8.5, -4.5, 4.5, 8.5 }) do box(x - 0.5, 0, -8, x + 0.5, 8, -7, LOGC, K_LOG, true) end
	-- the side walls, pillars on them, and a ceiling of planks on log beams
	box(-10, 0, -9, -9, 8, 10, STONE2, K_BRICK) box(9, 0, -9, 10, 8, 10, STONE2, K_BRICK)
	for _, z in ipairs({ -3, 2, 7 }) do
		box(-9, 0, z - 0.5, -8, 8, z + 0.5, LOGC, K_LOG, true) box(8, 0, z - 0.5, 9, 8, z + 0.5, LOGC, K_LOG, true)
		box(-9, 7, z - 0.5, 9, 8, z + 0.5, DWOOD, K_LOG)
	end
	box(-10, 8, -9, 10, 9, 10, WOOD, K_PLANK)
	-- a great cloth of the kingdom behind the throne, and four banners on the north wall
	box(-2.5, 2, -7.95, 2.5, 7.5, -7.85, DBLUE, K_WOOL)
	box(-2.5, 7.25, -7.85, 2.5, 7.5, -7.75, GOLD, K_METAL) box(-2.5, 2, -7.85, 2.5, 2.25, -7.75, GOLD, K_METAL)
	banner(-6.5, 7, -8, 1.5, 3.5, 1) banner(6.5, 7, -8, 1.5, 3.5, 1)
	-- side banners on the walls (their cloth faces the hall)
	for _, z in ipairs({ -0.5, 4.5 }) do
		for _, sd in ipairs({ -1, 1 }) do
			local x = sd * 8.9
			box(x - 0.1, 6.6, z - 0.9, x + 0.1, 6.75, z + 0.9, DWOOD, K_PLANK)
			local c = part(Vector3.new(0.2, 3 * T, 1.5 * T), CFrame.new(W(x - sd * 0.1, 5.1, z)), BLUE)
			local sg = Instance.new("SurfaceGui")
			sg.Face = (sd < 0) and Enum.NormalId.Right or Enum.NormalId.Left; sg.LightInfluence = 1; sg.ClipsDescendants = true
			PATTERNS[3](sg, GOLD, BLUE) rect(sg, 0, 0, 20, 1.5, GOLD)
			sg.Parent = c
		end
	end
	-- torches: on the north wall between the pillars, and on the side walls
	for _, x in ipairs({ -3.2, 3.2 }) do torch(x, 4.2, -7.75, 1) end
	-- (on the faces of the side pillars, clear of the banners between them)
	for _, z in ipairs({ -3, 2, 7 }) do
		for _, sd in ipairs({ -1, 1 }) do
			local p = part(Vector3.new(0.6, 0.15, 0.15) * T, CFrame.new(W(sd * 7.75, 4, z)) * CFrame.Angles(0, 0, -sd * 0.35), DWOOD)
			p:SetAttribute("K", K_PLANK)
			flame(sd * 7.5, 4.3, z, 0.14, 18, 0.7)
		end
	end
	-- a chandelier of iron over the carpet, four candles on its ring, hung on a chain from the middle beam; it swings a little
	do
		local cx, cz = 0, 2
		local parts, rel = {}, {}
		local pivot = CFrame.new(W(cx, 8, cz))
		local function add(p) parts[#parts + 1] = p rel[#rel + 1] = pivot:ToObjectSpace(p.CFrame) end
		add(part(Vector3.new(0.08, 1.6, 0.08) * T, CFrame.new(W(cx, 7.2, cz)), rgb(60, 60, 66)))
		for _, o in ipairs({ { 0, 0.9 }, { 0, -0.9 }, { 0.9, 0 }, { -0.9, 0 } }) do
			local w = o[1] ~= 0 and Vector3.new(1.9, 0.12, 0.12) or Vector3.new(0.12, 0.12, 1.9)
			add(part(w * T, CFrame.new(W(cx + o[1] * 0.5, 6.35, cz + o[2] * 0.5)), rgb(60, 60, 66)))
			add(part(Vector3.new(0.12, 0.3, 0.12) * T, CFrame.new(W(cx + o[1], 6.55, cz + o[2])), WHITE))
			local f = flame(cx + o[1], 6.78, cz + o[2], 0.08, 14, 0.55)
			add(f)
		end
		CHAND = { parts = parts, rel = rel, pivot = pivot }
	end
	-- dust in the braziers' light, drifting up slowly before the throne
	do
		local d = part(Vector3.new(9 * T, 4 * T, 5 * T), CFrame.new(W(0, 2.5, -3.5)), WHITE, nil, 1)
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(rgb(255, 214, 150)); pe.LightEmission = 0.8; pe.LightInfluence = 0
		pe.Size = NumberSequence.new(0.12); pe.Rate = 9; pe.Lifetime = NumberRange.new(5, 8)
		pe.Speed = NumberRange.new(0.3, 0.8); pe.SpreadAngle = Vector2.new(40, 40); pe.EmissionDirection = Enum.NormalId.Top
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 1) })
		pe.Shape = Enum.ParticleEmitterShape.Box; pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		pe.Parent = d
		pe:Emit(30)
	end
	-- two braziers on the lower step, either side of the carpet: a stone foot, a column, an iron bowl with its lip, glowing coals
	local IRON, DIRON, EMBER = rgb(70, 74, 86), rgb(46, 48, 56), rgb(255, 120, 40)
	for _, sd in ipairs({ -1, 1 }) do
		local x = sd * 4
		box(x - 0.45, 0.5, -3.45, x + 0.45, 0.7, -2.55, DARK, K_BRICK, true)
		box(x - 0.3, 0.7, -3.3, x + 0.3, 1.4, -2.7, STONE2, K_BRICK, true)
		box(x - 0.4, 1.4, -3.4, x + 0.4, 1.5, -2.6, DIRON, K_METAL)
		box(x - 0.55, 1.5, -3.55, x + 0.55, 1.72, -2.45, IRON, K_METAL, true)
		box(x - 0.6, 1.72, -3.6, x + 0.6, 1.8, -2.4, DIRON, K_METAL)
		for _, o in ipairs({ { -0.2, -0.15 }, { 0.15, 0.2 }, { 0.2, -0.2 }, { -0.15, 0.18 } }) do
			part(Vector3.new(0.18, 0.1, 0.18) * T, CFrame.new(W(x + o[1], 1.82, -3 + o[2])) * CFrame.Angles(0, o[1] * 3, 0), EMBER, Enum.Material.Neon)
		end
		flame(x, 1.95, -3, 0.25, 26, 1.3)
	end

	-- ===== HALLPLUS (the King: "ameliore au maximum tous les modeles"): the details of a king's hall, all of the game's blocks =====
	-- the throne: a red velvet back with gold studs, gold finials on its corners, the arms ending in gold knobs, a footstool
	box(-0.6, 2.1, -6.86, 0.6, 3.8, -6.8, RED, K_WOOL)
	for _, y in ipairs({ 2.4, 3.0, 3.6 }) do
		for _, x in ipairs({ -0.45, 0.45 }) do part(Vector3.new(0.1, 0.1, 0.06) * T, CFrame.new(W(x, y, -6.78)), GOLD, Enum.Material.Metal) end
	end
	for _, x in ipairs({ -1, 1 }) do
		box(x - 0.18, 4.25, -7.25, x + 0.18, 4.6, -6.9, GOLD, K_METAL)
		box(x - 0.1, 4.6, -7.15, x + 0.1, 4.8, -7.0, GOLD, K_METAL)
		box(x - 0.16, 2.25, -5.66, x + 0.16, 2.45, -5.4, GOLD, K_METAL)
		part(Vector3.new(0.12, 0.12, 0.12) * T, CFrame.new(W(x, 2.52, -5.53)), rgb(200, 40, 50), Enum.Material.Neon) -- a ruby on each knob
	end
	part(Vector3.new(0.14, 0.14, 0.08) * T, CFrame.new(W(0, 4.5, -6.88)), rgb(70, 140, 255), Enum.Material.Neon) -- a sapphire in the crest
	box(-0.5, 1.0625, -5.3, 0.5, 1.3, -4.8, GOLD, K_METAL, true)
	box(-0.45, 1.3, -5.25, 0.45, 1.42, -4.85, RED, K_WOOL)
	-- two tall iron candelabra beside the throne, their candles lighting the King's face
	for _, sd in ipairs({ -1, 1 }) do
		local x, z = sd * 1.55, -6.55
		box(x - 0.25, 1, z - 0.25, x + 0.25, 1.1, z + 0.25, DIRON, K_METAL)
		box(x - 0.06, 1.1, z - 0.06, x + 0.06, 3, z + 0.06, IRON, K_METAL)
		box(x - 0.35, 3, z - 0.06, x + 0.35, 3.08, z + 0.06, IRON, K_METAL)
		for _, o in ipairs({ -0.3, 0, 0.3 }) do
			local h = (o == 0) and 3.45 or 3.3
			box(x + o - 0.05, 3.08, z - 0.05, x + o + 0.05, h, z + 0.05, WHITE, K_WOOL)
			flame(x + o, h + 0.1, z, 0.06, (o == 0) and 12 or 8, (o == 0) and 0.8 or 0.4)
		end
	end
	-- the cloth behind the throne wears the kingdom's pattern (frames and a chevron, pattern only), with a gold fringe
	do
		local c = part(Vector3.new(5 * T, 5.5 * T, 0.05), CFrame.new(W(0, 4.75, -7.84)), DBLUE, nil, 1)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Back; sg.LightInfluence = 1; sg.ClipsDescendants = true
		local function r2(x0, y0, x1, y1, col)
			local fr = Instance.new("Frame")
			fr.BorderSizePixel = 0; fr.BackgroundColor3 = col
			fr.Position = UDim2.new(x0 / 20, 0, y0 / 22, 0); fr.Size = UDim2.new((x1 - x0) / 20, 0, (y1 - y0) / 22, 0)
			fr.Parent = sg
		end
		r2(1, 1, 19, 1.4, GOLD) r2(1, 20.6, 19, 21, GOLD) r2(1, 1, 1.4, 21, GOLD) r2(18.6, 1, 19, 21, GOLD)
		for i = 0, 7 do r2(2 + i, 12 + i * 0.9, 3 + i, 13.2 + i * 0.9, GOLD) r2(17 - i, 12 + i * 0.9, 18 - i, 13.2 + i * 0.9, GOLD) end
		for i = 0, 4 do r2(5 + i, 4 + i * 0.9, 6 + i, 5 + i * 0.9, BLUE) r2(14 - i, 4 + i * 0.9, 15 - i, 5 + i * 0.9, BLUE) end
		sg.Parent = c
		for i = 0, 19 do box(-2.5 + i * 0.25 + 0.04, 1.85, -7.84, -2.5 + i * 0.25 + 0.17, 2, -7.8, GOLD, K_METAL) end
	end
	-- the log pillars stand on stone feet and carry stone heads, a gold band round each
	local function pillarDress(x0, z0, x1, z1)
		box(x0 - 0.12, 0, z0 - 0.12, x1 + 0.12, 0.35, z1 + 0.12, POLC, K_POLISH, true)
		box(x0 - 0.06, 0.35, z0 - 0.06, x1 + 0.06, 0.45, z1 + 0.06, STONE2, K_BRICK)
		box(x0 - 0.12, 6.65, z0 - 0.12, x1 + 0.12, 7, z1 + 0.12, POLC, K_POLISH, true)
		box(x0 - 0.03, 3.2, z0 - 0.03, x1 + 0.03, 3.35, z1 + 0.03, GOLD, K_METAL)
	end
	for _, x in ipairs({ -8.5, -4.5, 4.5, 8.5 }) do pillarDress(x - 0.5, -8, x + 0.5, -7) end
	for _, z in ipairs({ -3, 2, 7 }) do pillarDress(-9, z - 0.5, -8, z + 0.5) pillarDress(8, z - 0.5, 9, z + 0.5) end
	-- a band of dark bricks at the foot of the side walls, and a stone cornice under the beams
	box(-9, 0, -8, -8.75, 0.5, 10, DARK, K_BRICK) box(8.75, 0, -8, 9, 0.5, 10, DARK, K_BRICK)
	box(-9, 6.75, -8, -8.85, 7, 10, POLC, K_POLISH) box(8.85, 6.75, -8, 9, 7, 10, POLC, K_POLISH) box(-9, 6.75, -7.85, 9, 7, -7.75, POLC, K_POLISH)
	-- on the side walls under the banners: a shield of planks with an iron rim on two crossed swords (the Minecraft shield's build)
	for _, z in ipairs({ -0.5, 4.5 }) do
		for _, sd in ipairs({ -1, 1 }) do
			local x = sd * 8.85
			for _, a2 in ipairs({ 0.7, -0.7 }) do
				local sw = part(Vector3.new(0.06 * T, 1.9 * T, 0.1 * T), CFrame.new(W(x - sd * 0.04, 2.4, z)) * CFrame.Angles(a2, 0, 0), rgb(196, 200, 210), Enum.Material.Metal)
				sw.CastShadow = true
				part(Vector3.new(0.08 * T, 0.08 * T, 0.5 * T), CFrame.new(W(x - sd * 0.05, 2.4, z)) * CFrame.Angles(a2, 0, 0) * CFrame.new(0, -0.62 * T, 0), GOLD, Enum.Material.Metal)
			end
			box(x - sd * 0.06 - 0.03, 1.85, z - 0.42, x - sd * 0.06 + 0.03, 3, z + 0.42, DIRON, K_METAL)
			box(x - sd * 0.1 - 0.03, 1.92, z - 0.36, x - sd * 0.1 + 0.03, 2.93, z + 0.36, WOOD, K_PLANK)
			box(x - sd * 0.13 - 0.02, 2.05, z - 0.08, x - sd * 0.13 + 0.02, 2.8, z + 0.08, GOLD, K_METAL)
			box(x - sd * 0.13 - 0.02, 2.38, z - 0.3, x - sd * 0.13 + 0.02, 2.47, z + 0.3, GOLD, K_METAL)
		end
	end
	-- CINEMA2: two tall windows of the north wall either side of the cloth, iron bars over night-blue glass, the moon's cold light
	-- through them (a counterweight to the torches' warm one)
	for _, sd in ipairs({ -1, 1 }) do
		local x = sd * 3.25
		box(x - 0.5, 5.1, -7.9, x + 0.5, 7.5, -7.78, rgb(36, 38, 46), K_METAL)
		local gl = box(x - 0.38, 5.22, -7.78, x + 0.38, 7.38, -7.74, rgb(70, 110, 190))
		gl.Material = Enum.Material.Neon; gl.Transparency = 0.35
		box(x - 0.03, 5.22, -7.74, x + 0.03, 7.38, -7.7, rgb(36, 38, 46), K_METAL)
		box(x - 0.38, 6.27, -7.74, x + 0.38, 6.33, -7.7, rgb(36, 38, 46), K_METAL)
		box(x - 0.6, 5.0, -7.9, x + 0.6, 5.12, -7.62, POLC, K_POLISH)
		local sl = Instance.new("SurfaceLight")
		sl.Face = Enum.NormalId.Back; sl.Color = rgb(150, 180, 255); sl.Brightness = 1.2; sl.Range = 14; sl.Angle = 70; sl.Parent = gl
	end
	-- two benches of dark wood along each side wall, for the court
	for _, sd in ipairs({ -1, 1 }) do
		local x = sd * 7.4
		box(x - 0.45, 0, -0.9, x + 0.45, 0.42, 0.9, DWOOD, K_PLANK, true)
		box(x - 0.5, 0.42, -1, x + 0.5, 0.55, 1, WOOD, K_PLANK, true)
		box(x - 0.45, 0, 4.1, x + 0.45, 0.42, 5.9, DWOOD, K_PLANK, true)
		box(x - 0.5, 0.42, 4, x + 0.5, 0.55, 6, WOOD, K_PLANK, true)
	end
end
task.spawn(function()
	local ok, e = pcall(buildHall)
	if not ok then warn("Naranxia title hall: " .. tostring(e)) end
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
local HEROT, HEROK, HEROA -- the templates' folder, what he was built from, his entry in MEN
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
	add("king", 0, 0, -6.1, 0, true)
	add("guard", -2.75, 0.5, -3.0, 0.15)
	add("guard", 2.75, 0.5, -3.0, -0.15)
	TSDONE()
	add("bannerman", -1.95, 1, -5.1, 0.3) -- beside the throne, on the upper step
	TSDONE()
	HEROT = tf
	task.defer(hero)
end)

hero = function()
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
	local f = HEROT:FindFirstChild(t)
	if not f then return end -- a body the game has no model of here (the dragon): no one kneels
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
	HEROA = { R = Rg, ty = t, at = Vector3.new(0.55, 0.0625 - hip * S / T * 0.45, -0.8), face = math.pi + 0.12, kneel = true, acc = acc, model = model }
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
	{ d = 14, f = function(k) return { 0.6 - k * 0.2, 2.2 + k * 0.2, 3.0 - k * 1.6 }, { 1.5, 2.9, -6.1 } end },
	-- YOURHERO: low behind the kneeling hero, up the carpet to the King (his back, his cape and his helm against the throne)
	{ d = 12, f = function(k) return { 2.1 - k * 0.5, 0.75 + k * 0.1, 1.9 - k * 0.6 }, { 0.9 - k * 0.1, 2.0 + k * 0.25, -6.1 } end },
	-- the King's portrait, from the top of the steps, inside the guards' line
	{ d = 12, f = function(k) return { 1.7 - k * 0.3, 3.15 - k * 0.1, -2.2 - k * 0.4 }, { 0.5, 2.9, -6.1 } end },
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
			st.lL, st.lR = -0.75, 1.1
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
		Pose.place(a.R, CFrame.new(W(a.at.X, a.at.Y, a.at.Z)) * CFrame.Angles(0, math.pi + a.face, 0), AP, AC) -- a rig looks down -z: turned to the hall
		if a.seat and a.R.rsw then a.R.rsw.p.Transparency = 1 end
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
