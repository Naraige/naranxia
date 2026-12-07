--!nocheck
-- NaranxiaHallBuild: the King's great hall of the title (NaranxiaTitleScene) as one builder, so that the lobby's throne room
-- (NaranxiaLobby, on the server) is that same hall, block for block (the King: "que la salle du trone soit exactement pareille que la
-- cinematique"). build(root, O, T): every block under root, tile (0, 0, 0) at O, T studs a tile; the throne at x 0, its back to the
-- north wall at z -8, the hall open to the south (z 10). Returns what the title animates: the banners' cloth, the flames, the chandelier.
local M = {}
function M.build(root, O, T)
	local R = Random.new()
	local rgb = Color3.fromRGB
	local function W(x, y, z) return O + Vector3.new(x * T, y * T, z * T) end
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
	return { CLOTH = CLOTH, FLAMES = FLAMES, CHAND = CHAND }
end

-- ZFIX (the King: "beaucoup de textures qui clippent au lobby"): two boxes whose faces lie in one plane, facing the same way and
-- overlapping, flicker (z-fighting). After a build, every such pair of square-set blocks of different look is found and the smaller
-- one (a trim, a plank, a rug, a sign) is pushed out by 0.03 stud on that face: its face now lies before the other, never in it.
-- Blocks of one colour and material are left (their flicker cannot be seen). Runs once, yielding now and then.
local function zpass(root)
	local E, CS, PUSH = 0.006, 10, 0.03
	local boxes, nm = {}, 0
	local function ok(v)
		local a, b, c = math.abs(v.X), math.abs(v.Y), math.abs(v.Z)
		return (a > 0.999 or a < 0.001) and (b > 0.999 or b < 0.001) and (c > 0.999 or c < 0.001)
	end
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 and not p:IsA("MeshPart") and ok(p.CFrame.RightVector) and ok(p.CFrame.UpVector) then
			local s = p.CFrame:VectorToWorldSpace(p.Size)
			s = Vector3.new(math.abs(s.X), math.abs(s.Y), math.abs(s.Z))
			local mn, mx = p.Position - s / 2, p.Position + s / 2
			boxes[#boxes + 1] = { p = p, mn = { mn.X, mn.Y, mn.Z }, mx = { mx.X, mx.Y, mx.Z }, s = { s.X, s.Y, s.Z } }
		end
	end
	local G = {}
	for i, b in ipairs(boxes) do
		for gx = math.floor(b.mn[1] / CS), math.floor(b.mx[1] / CS) do
			for gy = math.floor(b.mn[2] / CS), math.floor(b.mx[2] / CS) do
				for gz = math.floor(b.mn[3] / CS), math.floor(b.mx[3] / CS) do
					local k = gx .. "," .. gy .. "," .. gz
					local c = G[k]
					if not c then c = {}; G[k] = c end
					c[#c + 1] = i
				end
			end
		end
	end
	local seen, moved, t0 = {}, {}, os.clock()
	local AX = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
	for _, cell in pairs(G) do
		for ii = 1, #cell do
			for jj = ii + 1, #cell do
				local i, j = cell[ii], cell[jj]
				local pk = i < j and i * 1000003 + j or j * 1000003 + i
				if not seen[pk] then
					seen[pk] = true
					local a, b = boxes[i], boxes[j]
					local hit = true
					for k = 1, 3 do if a.mn[k] > b.mx[k] + E or b.mn[k] > a.mx[k] + E then hit = false break end end
					if hit and not (a.p.Color == b.p.Color and a.p.Material == b.p.Material) then
						for ax = 1, 3 do
							for sd = -1, 1, 2 do
								local fa, fb = sd < 0 and a.mn[ax] or a.mx[ax], sd < 0 and b.mn[ax] or b.mx[ax]
								if math.abs(fa - fb) < E then
									local o1, o2 = ax % 3 + 1, (ax + 1) % 3 + 1
									local w1 = math.min(a.mx[o1], b.mx[o1]) - math.max(a.mn[o1], b.mn[o1])
									local w2 = math.min(a.mx[o2], b.mx[o2]) - math.max(a.mn[o2], b.mn[o2])
									if w1 > 0.05 and w2 > 0.05 then
										-- the smaller face goes before the larger one
										local sa, sb = a.s[o1] * a.s[o2], b.s[o1] * b.s[o2]
										local m = sa <= sb and a or b
										local key = m.p
										moved[key] = moved[key] or {}
										local mk = ax * sd
										if not moved[key][mk] then
											moved[key][mk] = true
											local p = m.p
											local lv = p.CFrame:VectorToObjectSpace(AX[ax])
											p.Size += Vector3.new(math.abs(lv.X), math.abs(lv.Y), math.abs(lv.Z)) * PUSH
											p.Position += AX[ax] * (sd * PUSH / 2)
											if sd < 0 then m.mn[ax] -= PUSH else m.mx[ax] += PUSH end
											nm += 1
										end
									end
								end
							end
						end
					end
				end
			end
		end
		if os.clock() - t0 > 0.012 then task.wait() t0 = os.clock() end
	end
	return nm
end
-- (a trim on a plank on a wall: each push can bring a face into another's plane, so passes run until none is left, four at most)
function M.zfix(root)
	for _ = 1, 4 do
		if zpass(root) == 0 then break end
	end
end
return M
