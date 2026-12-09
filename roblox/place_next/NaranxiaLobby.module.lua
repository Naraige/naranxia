--!nocheck
-- NaranxiaLobby: the heroes' lobby (patches hd-lobby2), built of blocks like the game's buildings: a castle courtyard at golden hour.
-- NaranxiaBastion calls M.build(LOBBY) once at start and keeps what it returns (the model and the portal's second line of text).
-- What the rest of the game relies on is kept: the model's name "NaranxiaLobby", the pane named "Portal" at the centre, the four
-- stands at (-44 / 44, -14 / 16) each with a BillboardGui whose first label is "Armoury", "Skill wheel", "Wardrobe" or "Pass"
-- (NaranxiaLobbyUI finds them by that text), the floor's top at LOBBY.Y and a clear walk of 45 x 33 studs each side of the centre.
-- New for the client: each altar has an unseen box named "AltarHit" (attribute Altar = armoury / wheel / wardrobe / pass) that a click
-- finds, and models with the attribute Spin (radians a second around the Y or Z axis of their part "Pivot") that the client may turn.
-- Cost: about 850 anchored parts, made once. The walls, the floor and the portal come at once; the rest in chunks, one a frame.
-- Nothing collides but the floor, the walls and the towers; small things cast no shadow. Written without Luau-only syntax.
local M = { parts = 0 }
-- LOBBYFLOW (the King: "ameliore le lobby, fais le plus logique; beaucoup de joueurs seront dans le lobby"): the yard reads from
-- the gate to the King. Heroes arrive on the plaza by the south gate, pass the four stalls on the avenue, and leave through the
-- portal in the north, before the King on his throne. Nobody crosses the portal on the way to a stall any more.
M.PORTAL_Z = -19 -- the portal's centre (lobby space); NaranxiaBastion reads it, the clients read the model's attribute Portal
local rgb = Color3.fromRGB
local STONE, STONE2, DARK, JOINT = rgb(146, 136, 122), rgb(126, 116, 102), rgb(96, 90, 84), rgb(104, 96, 86) -- POLISH: DARK as the throne hall's
local WOOD, DWOOD, HAY = rgb(150, 110, 70), rgb(104, 72, 44), rgb(226, 192, 96)
local BLUE, DBLUE, GOLD, RED = rgb(56, 92, 190), rgb(38, 62, 140), rgb(232, 196, 90), rgb(170, 52, 48) -- POLISH: RED as the hall's velvet
local PURPLE, IRON, SILVER, WHITE = rgb(150, 70, 230), rgb(70, 74, 86), rgb(196, 202, 214), rgb(236, 230, 216)
local PORTC = rgb(70, 120, 230) -- the portal's royal blue (the King's board: 1B)
local GRASS, GRASS2, LEAF, LEAF2, PINE = rgb(118, 158, 74), rgb(98, 142, 66), rgb(84, 140, 66), rgb(108, 158, 70), rgb(56, 104, 62)
local SKIN, WATER, FLAME, WARM = rgb(240, 196, 150), rgb(86, 156, 226), rgb(255, 176, 70), rgb(255, 206, 130)
local SOLID = { solid = true }
local NEON = { neon = true }
-- GAMESTYLE (the King: "respecte le style du jeu et des characters dans le lobby"). Three things make the yard the game's own:
--  1. its walls, corner towers, gate and keep are the game's fortification models (NaranxiaVoxel: wall, tower1, gate2, keep);
--  2. its blocks carry the game's block kinds (attribute K, as the buildings' blocks do), so NaranxiaBlockTex draws the game's
--     pixel textures on them: stone bricks, flagstones, planks, thatch, wool, metal, grass, leaves;
--  3. its people are the game's units (M.NPCS: NaranxiaBastion spawns them as it spawns a hero's body), not figures of blocks.
-- The block kind of each colour of the yard (NaranxiaBlockTex layersFor): 64 stone bricks, 79 flagstone, 60 planks, 61 upright log,
-- 67 thatch, 69 wool, 74 metal, 21 grass, 30 leaves, 82 water.
local KOF = {
	[STONE] = 64, [STONE2] = 64, [DARK] = 64, [JOINT] = 64, [WOOD] = 60, [DWOOD] = 60, [HAY] = 67,
	[BLUE] = 69, [DBLUE] = 69, [RED] = 69, [WHITE] = 69, [GOLD] = 74, [IRON] = 74, [SILVER] = 74,
	[GRASS] = 21, [GRASS2] = 21, [LEAF] = 30, [LEAF2] = 30, [PINE] = 30, [WATER] = 82,
}
local FLAG = { k = 79, solid = true }
-- who stands where: unit type, x, z (the lobby's own space), facing, height of what he stands on
M.NPCS = {
	-- LOBBYFLOW: the King on a dais beside the portal (his throne stands behind it), a guard on each side of the way in
	-- THRONEYARD: the King sits on the throne of the title's hall, rebuilt on his dais (attribute Seat: NaranxiaUnitMesh seats him); his
	-- feet's frame is lowered so his hip rests on the cushion (2.1 studs over the yard's floor, the dais' top at 1.2)
	-- INDOOR (the King: "que le tout soit a l'interieur du chateau, pas d'exterieur"): the King sits in his throne room, in the keep
	-- behind the north door, two guards beside his dais; the two of the portal stay at the way in
	-- HALLSHARED: the throne room is the title's own hall (NaranxiaHallBuild, one tile = 4.68 studs, its doors' side at z -47): the King
	-- on its throne (the cushion 8.2 studs up), his two royal guards one step below and the bannerman beside him, as in the title
	-- KINGSTANDS (the King: "que le roi se tienne debout devant son trone avec son epee comme le mode repos"): he stands on the dais
	-- before his throne, leaning on his planted sword (the game's King at rest, NaranxiaPose)
	-- ROOMKEEPERS (the King: "no more npc at the main lobby but placed them in their respective room"): the great hall is empty of
	-- people; each keeper stands behind his counter in his own room, facing its door (see KEEP below), the King's court in the throne room
	{ "king", 0, -116.8, math.pi, 4.68 },
	{ "guard", -12.9, -107.8, math.pi + 0.15, 2.34 }, { "guard", 12.9, -107.8, math.pi - 0.15, 2.34 }, { "bannerman", -9.1, -117.7, math.pi + 0.3, 4.68 },
	{ "engineer", -111.5, -22.5, -math.pi / 2, 0 }, -- the Armoury's smith
	{ "scout", -97.5, 14, -math.pi / 2, 0 },        -- the Wardrobe's tailor
	{ "captain", 109, -22.5, math.pi / 2, 0 },      -- the Skill wheel's master, beside its altar (between the altar and the first ring)
	{ "bannerman", 102.4, 22.5, math.pi / 2, 0 },   -- the Pass's herald, between his counter and the board
}
-- ROOMKEEPERS: each room's counter (x, z of its middle; three blocks along z) and where its screen opens (the sign over it); the
-- Skill wheel has no counter: its stone altar in the middle of the wheel is the place
M.KEEP = {
	armoury = { -108, -22.5, true }, wardrobe = { -94, 14, true }, wheel = { 105, -22.5, false }, pass = { 99, 22.5, true }, -- (the Pass's counter 11 studs in: at 9 it hid the board)
}
-- ROOMS (the King: "fais une salle supplementaire pour chaque PNJ avec des previews, exemple armurerie: perso avec toutes les classes"):
-- behind the west and east walls, through a gate in each, a hall and two rooms (NaranxiaLobbyWalk says where one may walk):
-- the Armoury shows every class on a plinth, the Wardrobe the helmets and capes worn, the Skill wheel a class's wheel in stone, the Pass
-- its thirty tiers. The people of the rooms are the game's units, spawned by NaranxiaBastion as the yard's are (M.ROOMFOLK: unit type,
-- x, z, facing, height of the plinth, attributes their looks read: Tier, Cos_helmet, Cos_cape, Cos_colors).
local RSRV = game:GetService("ReplicatedStorage")
local okC, CLS = pcall(function() return require(RSRV:WaitForChild("NaranxiaClasses", 10)) end)
local okK, CAT = pcall(function() return require(RSRV:WaitForChild("NaranxiaCatalog", 10)) end)
if not okC then CLS = nil end
if not okK then CAT = nil end
M.ROOMFOLK = {}
M.ROOMS = { armoury = {}, wardrobe = {}, pass = {} } -- what each plinth shows, for the builder: { x, z, face, title, sub, egg }
local BODY = { knight = true, archer = true, spearman = true, bannerman = true, engineer = true, captain = true, king = true, guard = true, peasant = true, scout = true }
-- classes whose body the units have not: a body near it, dressed by the wardrobe's items
local SUBST = { mage = { "peasant", { Cos_helmet = "helmet.wizard", Cos_cape = "cape.long" } }, priest = { "peasant", { Cos_helmet = "helmet.hood", Cos_cape = "cape.royal", Cos_colors = "colors.ivory" } } }
local function unlockText(u)
	if not u or u.kind == "start" then return "Ready to play" end
	if u.kind == "account" then return "Account level " .. tostring(u.level) end
	if u.kind == "coins" then return tostring(u.price) .. " coins" end
	if u.kind == "pass" then return "Pass tier " .. tostring(u.tier) .. ((u.track == "premium") and " (premium)" or "") end
	return "Game pass"
end
M.unlockText = unlockText
if CLS then
	-- the Armoury (west, north room): six plinths along the north wall, four along the far wall
	local spots = {}
	for _, x in ipairs({ 90, 96, 102, 108, 114, 120 }) do spots[#spots + 1] = { -x, -36, math.pi } end
	for _, z in ipairs({ -9, -16, -23, -30 }) do spots[#spots + 1] = { -120, z, -math.pi / 2 } end
	for i, id in ipairs(CLS.ORDER) do
		local s = spots[i]
		local c = CLS.CLASSES[id]
		if s and c then
			local t, at = c.unit, { Tier = 0, ClassId = id } -- each class as it starts (its own colours, no plume over the head); ClassId: ROOMUSE
			if SUBST[id] then t = SUBST[id][1] for k, v in pairs(SUBST[id][2]) do at[k] = v end end
			-- RIDERSHOWN (the King: "en lobby et menu juste montrer le dragonnier et non le dragon"): the Dragon class stands as its rider
			if not BODY[t] and id == "dragon" then t = "captain" end
			local egg = not BODY[t]
			if not egg then M.ROOMFOLK[#M.ROOMFOLK + 1] = { t, s[1], s[2], s[3], 1.2, at } end
			table.insert(M.ROOMS.armoury, { s[1], s[2], s[3], c.name, unlockText(c.unlock), egg })
		end
	end
end
if CAT then
	-- the Wardrobe (west, south room): the helmets along the south wall, the capes in a row turned away (their backs to the hall)
	local hx, cz = 120, 8.5 -- POLISH: capes every 4.5 studs from 8.5 to 31: the last no longer stands in the helmets' row (z 36)
	for _, id in ipairs(CAT.ORDER) do
		local it = CAT.ITEMS[id]
		if it.slot == "helmet" and id ~= "helmet.none" and hx >= 90 then
			M.ROOMFOLK[#M.ROOMFOLK + 1] = { "knight", -hx, 36, 0, 1.2, { Tier = 0, Cos_helmet = id } }
			table.insert(M.ROOMS.wardrobe, { -hx, 36, 0, it.name, unlockText(it.unlock) })
			hx -= 5
		elseif it.slot == "cape" and id ~= "cape.none" and cz <= 31 then
			M.ROOMFOLK[#M.ROOMFOLK + 1] = { "knight", -104, cz, math.pi / 2, 1.2, { Tier = 0, Cos_cape = id } }
			table.insert(M.ROOMS.wardrobe, { -104, cz, math.pi / 2, it.name, unlockText(it.unlock) })
			cz += 4.5
		end
	end
	-- the Pass (east, south room): the classes it gives stand on their tier's plinth
	local P = CAT.PASS and CAT.PASS.tiers
	if P then
		local function spot(n)
			if n <= 10 then return 88 + n * 3.2, 37, 0 end -- along the south wall, facing north
			if n <= 20 then return 121, 37 - (n - 10) * 2.9, math.pi / 2 end -- along the far wall, facing west
			return 118 - (n - 21) * 3.2, 8.5, math.pi -- along the room's north side, facing south
		end
		for n = 1, #P do
			local x, z, f = spot(n)
			local T = P[n]
			table.insert(M.ROOMS.pass, { x, z, f, n, T.free, T.premium })
			for _, r in ipairs({ T.free, T.premium }) do
				if r and r.kind == "class" then
					local t, at = "peasant", { Tier = 1 }
					local c = CLS and CLS.CLASSES[r.id]
					if c and BODY[c.unit] then t = c.unit end
					if SUBST[r.id] then t = SUBST[r.id][1] for k, v in pairs(SUBST[r.id][2]) do at[k] = v end end
					M.ROOMFOLK[#M.ROOMFOLK + 1] = { t, x, z, f, 3.4, at }
				end
			end
		end
	end
end

-- SOLIDYARD (5000 players' wishes: "we walk through everything"): what a hero cannot walk through, in the lobby's own space: circles
-- { x, z, r } and boxes { x0, z0, x1, z1 }; NaranxiaLobbyWalk pushes his walk out of them (the server's check and his own machine's
-- walk alike; the clients read them from the lobby model's attribute Obstacles)
do
	local O = {}
	O[#O + 1] = { 30.4, -84.5, 3.1 }  -- the King's chest, right of the hall's steps (POLISH: off the court's bench, see DailyChest) (the dais itself is past the walk, z -102)
	O[#O + 1] = { 32.3, -98.5, 36.9, -89.1 } O[#O + 1] = { -36.9, -98.5, -32.3, -89.1 } -- the court's benches
	O[#O + 1] = { 32.3, -75.1, 36.9, -65.7 } O[#O + 1] = { -36.9, -75.1, -32.3, -65.7 } -- POLISH: where the hall's second benches are (tiles 4 to 6)
	O[#O + 1] = { -34.8, -6.7, -21.2, -5.3 } -- the heroes' board
	for _, s in ipairs(M.ROOMS.armoury) do O[#O + 1] = { s[1], s[2], 2.4 } end
	for _, s in ipairs(M.ROOMS.wardrobe) do O[#O + 1] = { s[1], s[2], 2.1 } end
	for _, s in ipairs(M.ROOMS.pass) do O[#O + 1] = { s[1], s[2], 1.8 } end
	O[#O + 1] = { 104.4, 17.9, 105.6, 27.1 } O[#O + 1] = { 105, 14.5, 0.9 } O[#O + 1] = { 105, 30.5, 0.9 } -- POLISH: the pass board, its candelabra
	-- ROOMKEEPERS: the counters and the keepers behind them
	for _, k in pairs(M.KEEP) do if k[3] then O[#O + 1] = { k[1] - 2.2, k[2] - 6.2, k[1] + 2.2, k[2] + 6.2 } end end
	for i = 5, #M.NPCS do local n = M.NPCS[i] O[#O + 1] = { n[2], n[3], 1.3 } end
	-- ROOMTHEMES: the Pass's chests, the Skill wheel's crystals, the Wardrobe's shelves
	O[#O + 1] = { 91, 14, 1.9 } O[#O + 1] = { 91, 31, 1.9 }
	for _, c in ipairs({ { 91.5, -7.5 }, { 120.5, -7.5 }, { 91.5, -37.5 }, { 120.5, -37.5 } }) do O[#O + 1] = { c[1], c[2], 2 } end
	O[#O + 1] = { -89.6, 8.1, -88, 12.7 } O[#O + 1] = { -89.6, 28.6, -88, 33.2 }
	M.OBST = O
	local okW, LW = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaLobbyWalk", 5)) end)
	if okW and type(LW) == "table" then LW.OBST = O end
end

function M.build(LOBBY, opt)
	opt = opt or {}
	local pause = opt.wait or task.wait
	local old = workspace:FindFirstChild("NaranxiaLobby")
	if old then old:Destroy() end
	local L = Instance.new("Model")
	L.Name = "NaranxiaLobby"
	-- hd-quality4: the box a camera may be in (half sizes over the walk of 45 x 33; up to 27 studs over the floor, under the tower roofs)
	L:SetAttribute("Centre", LOBBY)
	pcall(function() L:SetAttribute("Obstacles", game:GetService("HttpService"):JSONEncode(M.OBST or {})) end) -- SOLIDYARD
	L:SetAttribute("Yard", Vector3.new(46, 27, 34))
	L:SetAttribute("Portal", LOBBY + Vector3.new(0, 0, M.PORTAL_Z))
	-- SOFTSTREAM: the yard is no longer one atomic model (3 400 parts reaching a player in one frame: a one-second stutter at the
	-- start); its chunks and the game's block pieces of its fort are atomic each, so a player receives it in many small parts
	local cur = L
	local count = 0
	local seed = 20261205
	local function rnd()
		seed = (seed * 16807) % 2147483647
		return seed / 2147483647
	end
	local ORIGIN = CFrame.new(LOBBY.X, LOBBY.Y, LOBBY.Z)
	-- GAMESTYLE: the game's block models, when the server has them (they come from the web at its start)
	local VR
	do
		local okv, v = pcall(function() return require(game:GetService("ServerScriptService"):FindFirstChild("NaranxiaVoxel")) end)
		if okv and type(v) == "table" and type(v.has) == "function" then
			local t0 = os.clock()
			while not v.has("wall:1") and os.clock() - t0 < (opt.modelWait or 6) do pause() end
			if v.has("wall:1") and v.has("tower1:1") and v.has("gate2:1") then VR = v end
		end
	end
	L:SetAttribute("GameModels", VR ~= nil)
	-- INDOOR (see chunk "Interior"). POLISH: known from the start, so that a server without the game's models builds the same hall
	-- (its floor under the passages to the rooms; none of the old open-air walls, towers and gate across them)
	local INDOOR = true
	-- one block at a CFrame given in the lobby's own space. o: solid, neon, a (transparency), name, shadow, mat, ball
	local function raw(cf, sx, sy, sz, col, o)
		-- FLOORLAYER (the King: "texture qui clip un peu partout dans le lobby"): the thin layers laid on the floor (rows of flags,
		-- joints, carpets, gold edges, borders, the portal's rings) stood 0.02 stud apart, closer than the pixel textures' own depth
		-- offset: from afar a lower layer's texture showed through the one over it. Each layer's top over the floor is doubled
		-- (the order kept, every gap twice as wide), its bottom where it was
		if sy <= 0.2 and cf.UpVector.Y > 0.999 then
			local cy = cf.Position.Y
			local top, bot = cy + sy / 2, cy - sy / 2
			if top > 0.015 and top <= 0.26 and bot > -0.05 then
				sy = top * 2 - bot
				cf = cf.Rotation + Vector3.new(cf.Position.X, bot + sy / 2, cf.Position.Z)
			end
		end
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic
		p.Color = col
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = ORIGIN * cf
		if math.max(sx, sy, sz) < 3.1 then p.CastShadow = false end
		if o then
			if o.solid then p.CanCollide = true p.CanQuery = true end
			if o.neon then p.Material = Enum.Material.Neon p.CastShadow = false end
			if o.mat then p.Material = o.mat end
			if o.a then p.Transparency = o.a end
			if o.name then p.Name = o.name end
			if o.shadow == false then p.CastShadow = false end
			if o.ball then p.Shape = Enum.PartType.Ball end
		end
		-- GAMESTYLE: the game's block kind of this colour (not for lights, glass, or what is too small to show a pixel)
		if not (o and (o.neon or o.mat or o.ball or (o.a and o.a > 0.25))) and math.max(sx, sy, sz) >= 1 then
			local k = (o and o.k) or KOF[col]
			if k then p:SetAttribute("K", k) end
		end
		p.Parent = cur
		count = count + 1
		return p
	end
	-- a block by its centre; one that stands on y0 (the floor when left out); one turned around the vertical
	local function blk(x, y, z, sx, sy, sz, col, o) return raw(CFrame.new(x, y, z), sx, sy, sz, col, o) end
	local function g(x, z, sx, sy, sz, col, y0, o) return raw(CFrame.new(x, (y0 or 0) + sy / 2, z), sx, sy, sz, col, o) end
	local function gy(x, z, sx, sy, sz, col, y0, yaw, o) return raw(CFrame.new(x, (y0 or 0) + sy / 2, z) * CFrame.Angles(0, yaw, 0), sx, sy, sz, col, o) end
	-- GAMESTYLE: one of the game's block models (one block = 4 studs), its foot at x, z, turned by quarter turns. Nothing of it
	-- stops a ray or a body: the walk is the server's box, the camera's the yard's (attribute Yard).
	local function piece(key, x, z, rot, y0)
		local m = VR and VR.build(key)
		if not m then return nil end
		local n = 0
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CanQuery = false
				p.CanTouch = false
				p.CanCollide = false
				n = n + 1
			end
		end
		m:PivotTo(ORIGIN * CFrame.new(x, y0 or 0, z) * CFrame.Angles(0, (rot or 0) * math.pi / 2, 0))
		pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end)
		m.Parent = cur
		count = count + n
		return m
	end
	local function light(p, col, range, bri)
		local l = Instance.new("PointLight")
		l.Color = col
		l.Range = range
		l.Brightness = bri
		l.Shadows = false
		l.Parent = p
		return l
	end
	local function fire(p, size, heat)
		local f = Instance.new("Fire")
		f.Size = size
		f.Heat = heat or 6
		f.Color = rgb(255, 170, 60)
		f.SecondaryColor = rgb(255, 90, 30)
		f.Parent = p
		return f
	end
	-- motes of light that rise from a part (the portal, the crystal, the gold of the chest)
	local function motes(p, col, rate, size, speed, life)
		local e = Instance.new("ParticleEmitter")
		e.Rate = rate
		e.Lifetime = NumberRange.new(life * 0.6, life)
		e.Speed = NumberRange.new(speed * 0.5, speed)
		e.SpreadAngle = Vector2.new(40, 40)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(col)
		e.LightEmission = 0.9
		e.EmissionDirection = Enum.NormalId.Top
		e.Parent = p
		return e
	end
	local function sign(part, text, sub, w, hgt, up)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.new(w, 0, hgt, 0)
		gui.StudsOffset = Vector3.new(0, up, 0)
		gui.MaxDistance = 260
		gui.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, sub and 0.58 or 1, 0)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.TextColor3 = GOLD
		t.TextStrokeTransparency = 0.2
		t.Text = text
		t.Parent = gui
		local s
		if sub then
			s = Instance.new("TextLabel")
			s.Position = UDim2.new(0, 0, 0.6, 0)
			s.Size = UDim2.new(1, 0, 0.4, 0)
			s.BackgroundTransparency = 1
			s.Font = Enum.Font.Arcade
			s.TextScaled = true
			s.TextColor3 = Color3.new(1, 1, 1)
			s.TextStrokeTransparency = 0.2
			s.Text = sub
			s.Parent = gui
		end
		gui.Parent = part
		return t, s
	end
	-- ===== banners: a cloth of 20 x 40 "pixels" that wears a pattern only (never an emblem), in the kingdom's blue and gold =====
	local function rect(sg, x0, y0, x1, y1, col)
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = col
		f.Position = UDim2.new(x0 / 20, 0, y0 / 40, 0)
		f.Size = UDim2.new((x1 - x0) / 20, 0, (y1 - y0) / 40, 0)
		f.Parent = sg
	end
	local PATTERNS = {
		function(sg, c) rect(sg, 8, 0, 12, 40, c) end, -- pale
		function(sg, c) rect(sg, 0, 15, 20, 25, c) end, -- fess
		function(sg, c) rect(sg, 0, 0, 20, 3, c) rect(sg, 0, 37, 20, 40, c) rect(sg, 0, 0, 2, 40, c) rect(sg, 18, 0, 20, 40, c) end, -- border
		function(sg, c) for i = 0, 9 do rect(sg, i, 10 + i * 2, i + 1, 18 + i * 2, c) rect(sg, 19 - i, 10 + i * 2, 20 - i, 18 + i * 2, c) end end, -- chevron
		function(sg, c) rect(sg, 8, 0, 12, 40, c) rect(sg, 0, 14, 20, 20, c) end, -- cross
		function(sg, c, c2) rect(sg, 0, 0, 20, 12, c) rect(sg, 0, 12, 20, 14, c2) end, -- chief
		function(sg, c) rect(sg, 0, 6, 20, 11, c) rect(sg, 0, 17, 20, 22, c) rect(sg, 0, 28, 20, 33, c) end, -- bars
		function(sg, c) for j = 0, 3 do rect(sg, (j % 2) * 10, j * 10, (j % 2) * 10 + 10, j * 10 + 10, c) end end, -- checks
		function(sg, c) for i = 0, 9 do rect(sg, i * 2, i * 4 - 3, i * 2 + 2, i * 4 + 7, c) end end, -- bend
		function(sg, c, c2) rect(sg, 0, 0, 20, 40, c) rect(sg, 3, 3, 17, 37, c2) rect(sg, 6, 6, 14, 34, c) end, -- frames
	}
	local function cloth(part, face, pat, c1, c2)
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.LightInfluence = 1
		sg.ClipsDescendants = true
		PATTERNS[(pat - 1) % #PATTERNS + 1](sg, c1, c2)
		rect(sg, 0, 0, 20, 1.5, c1) -- a hem at the top, under the bar
		sg.Parent = part
	end
	-- a banner hung on a wall from a crossbar: yaw turns its front (0 = it faces north, pi = south, pi / 2 = west, -pi / 2 = east)
	local function banner(x, y, z, yaw, w, h, pat, both)
		local cf = CFrame.new(x, y, z) * CFrame.Angles(0, yaw, 0)
		raw(cf * CFrame.new(0, h / 2 + 0.3, 0), w + 1.2, 0.5, 0.5, DWOOD)
		local c = raw(cf, w, h, 0.2, BLUE, { shadow = false })
		cloth(c, Enum.NormalId.Front, pat, GOLD, WHITE)
		if both then cloth(c, Enum.NormalId.Back, pat, GOLD, WHITE) end
		return c
	end
	-- ===== people: the Minecraft player's shape (head 8 px, body 8 x 12 x 4, limbs 4 x 12 x 4) at a quarter stud a pixel, posed and still =====
	local function npc(x, z, yaw, o)
		-- GAMESTYLE: the yard's people are the game's units (M.NPCS); only a thing shaped like a man (o.prop: the mannequin) is built
		if not o.prop and not opt.figures then return end
		local cf = CFrame.new(x, o.y0 or 0, z) * CFrame.Angles(0, yaw, 0)
		local function bp(lx, ly, lz, sx, sy, sz, col, oo) return raw(cf * CFrame.new(lx, ly, lz), sx, sy, sz, col, oo) end
		bp(-0.5, 1.5, 0, 1, 3, 1, o.legs)
		bp(0.5, 1.5, 0, 1, 3, 1, o.legs)
		bp(0, 4.5, 0, 2, 3, 1, o.shirt)
		bp(-1.5, 4.5, 0, 1, 3, 1, o.arms or o.shirt)
		raw(cf * CFrame.new(1.5, 5.6, -0.9) * CFrame.Angles(math.rad(-70), 0, 0) * CFrame.new(0, -0.6, 0), 1, 3, 1, o.arms or o.shirt) -- the right arm held out
		bp(0, 7, 0, 2, 2, 2, o.prop and WOOD or SKIN)
		if o.tabard then bp(0, 4.5, -0.55, 0.9, 3, 0.12, o.tabard) end
		if o.helm then bp(0, 7.55, 0, 2.3, 1.2, 2.3, o.helm) bp(0, 6.9, 0.65, 2.3, 1.6, 1, o.helm) end
		if o.hat then bp(0, 8.15, 0, 3, 0.3, 3, o.hat) bp(0, 8.6, 0, 1.6, 0.7, 1.6, o.hat) end
		if o.hair then bp(0, 8.1, 0.1, 2.1, 0.4, 2.1, o.hair) end
		if o.spear then
			bp(1.5, 5, -2.1, 0.3, 10, 0.3, DWOOD)
			bp(1.5, 10.5, -2.1, 0.6, 1.2, 0.6, SILVER)
		end
		if o.hammer then
			bp(1.5, 5.6, -2.3, 0.3, 2.6, 0.3, DWOOD)
			bp(1.5, 7, -2.3, 1.6, 0.9, 0.9, IRON)
		end
		if o.shield then bp(-2.1, 4.4, -0.2, 0.3, 2.8, 2.2, BLUE) bp(-2.3, 4.4, -0.2, 0.2, 1, 1, GOLD) end
	end
	local function torch(x, y, z, dx, dz, lit)
		blk(x - dx * 0.5, y, z - dz * 0.5, 0.5 + math.abs(dx) * 0.6, 0.5, 0.5 + math.abs(dz) * 0.6, IRON)
		blk(x, y + 1, z, 0.6, 2.6, 0.6, DWOOD)
		local f = blk(x, y + 2.8, z, 1, 1, 1, FLAME, NEON)
		fire(f, 3, 5)
		if lit then light(f, rgb(255, 196, 120), 34, 1.2) else light(f, rgb(255, 160, 80), 20, 0.9) end -- HALLSHARED: every torch gives light
	end
	local function brazier(x, z, y0)
		g(x, z, 1, 2.4, 1, IRON, y0)
		g(x, z, 2.6, 0.8, 2.6, IRON, (y0 or 0) + 2.4)
		local f = g(x, z, 1.8, 0.8, 1.8, FLAME, (y0 or 0) + 3.1, NEON)
		fire(f, 5, 7)
		light(f, rgb(255, 190, 110), 40, 1.5)
	end
	local function barrel(x, z, y0)
		g(x, z, 2.4, 3, 2.4, WOOD, y0)
		g(x, z, 2.6, 0.4, 2.6, IRON, (y0 or 0) + 0.5)
		g(x, z, 2.6, 0.4, 2.6, IRON, (y0 or 0) + 2.1)
	end
	local function crate(x, z, s, y0, yaw)
		gy(x, z, s, s, s, WOOD, y0, yaw or 0)
		gy(x, z, s + 0.2, 0.5, s + 0.2, DWOOD, (y0 or 0) + s - 0.5, yaw or 0)
	end
	local function hay(x, z, yaw, y0)
		gy(x, z, 4, 2.4, 2.6, HAY, y0, yaw)
		gy(x, z, 0.5, 2.5, 2.7, rgb(170, 130, 60), y0, yaw)
	end
	local function tuft(x, z, y0)
		gy(x, z, 1.1, 0.7 + rnd() * 0.6, 0.3, rnd() < 0.5 and LEAF or LEAF2, y0, rnd() * 3.1)
	end
	local FLOWERS = { rgb(240, 90, 90), rgb(250, 214, 90), rgb(240, 240, 250), rgb(200, 120, 240), rgb(250, 150, 190) }
	local function flower(x, z, y0)
		tuft(x, z, y0)
		g(x, z, 0.6, 0.6, 0.6, FLOWERS[math.floor(rnd() * #FLOWERS) + 1], (y0 or 0) + 0.9)
	end
	local function pine(x, z, h, y0)
		g(x, z, 2.6, h * 0.34, 2.6, DWOOD, y0, { shadow = false, k = 31 }) -- GAMESTYLE: bark
		g(x, z, 12, h * 0.24, 12, PINE, (y0 or 0) + h * 0.3, { shadow = false })
		g(x, z, 8.5, h * 0.24, 8.5, rgb(66, 118, 68), (y0 or 0) + h * 0.54, { shadow = false })
		g(x, z, 5, h * 0.22, 5, PINE, (y0 or 0) + h * 0.78, { shadow = false })
	end
	local function oak(x, z, h, y0)
		g(x, z, 3, h * 0.5, 3, DWOOD, y0, { shadow = false, k = 31 }) -- GAMESTYLE: bark
		g(x, z, h * 0.55, h * 0.34, h * 0.55, LEAF, (y0 or 0) + h * 0.45, { shadow = false })
		g(x + h * 0.12, z - h * 0.1, h * 0.36, h * 0.24, h * 0.36, LEAF2, (y0 or 0) + h * 0.72, { shadow = false })
		g(x - h * 0.22, z + h * 0.12, h * 0.3, h * 0.2, h * 0.3, LEAF2, (y0 or 0) + h * 0.4, { shadow = false })
	end

	-- ============================================================ the core: floor, walls, portal, stands ============================================================
	local portalL
	local function floor()
		g(0, (VR or INDOOR) and 5.15 or 0, (VR or INDOOR) and 148 or 116, 4, (VR or INDOOR) and 113.7 or 92, STONE, -4, FLAG) -- (HALLSHARED: to z -51.7, where the hall's floor begins)
		-- paving: flags of eight studs, every second row of them a little darker, joints between them
		for i = -5, 5, 2 do g(i * 8, 0, 8, 0.04, 92, STONE2, 0, { k = 79 }) end
		g(-55, 0, 6, 0.04, 92, STONE2, 0, { k = 79 }) g(55, 0, 6, 0.04, 92, STONE2, 0, { k = 79 }) -- POLISH: the rows go on to the side walls (x 58)
		for i = -7, 6 do g(i * 8 + 4, 0, 0.4, 0.06, 92, JOINT) end
		for j = -5, 5 do g(0, j * 8, 116, 0.06, 0.4, JOINT) end
		-- the edge of the walk (a hero cannot step past it)
		g(0, -33.8, 92.4, 0.08, 0.8, DARK) g(0, 33.8, 92.4, 0.08, 0.8, DARK)
		g(-45.8, 0, 0.8, 0.08, 68.4, DARK) g(45.8, 0, 0.8, 0.08, 68.4, DARK)
		-- the portal's square, before the throne: rings of stone, slab on slab
		local PZ = M.PORTAL_Z
		g(0, PZ, 30, 0.1, 30, DARK) g(0, PZ, 26, 0.13, 26, STONE) g(0, PZ, 20, 0.16, 20, STONE2) g(0, PZ, 16, 0.19, 16, rgb(70, 86, 128))
		-- the blue carpet from the gate, over the arrival plaza and down the avenue, to the portal's square
		local c0, c1 = PZ + 15, 46
		g(0, (c0 + c1) / 2, 9, 0.1, c1 - c0, BLUE)
		g(-5, (c0 + c1) / 2, 1, 0.12, c1 - c0, GOLD)
		g(5, (c0 + c1) / 2, 1, 0.12, c1 - c0, GOLD)
		-- the arrival plaza by the gate: a wide square of lighter flags where heroes come in (NaranxiaBastion's slots)
		-- POLISH: the plaza stops at the walk's edge line (z 33.4) and its border lies under the carpet (0.09), no top shared with either
		g(0, 24.7, 70, 0.08, 17.4, rgb(170, 160, 146), 0, { k = 79 })
		g(0, 15.6, 70, 0.09, 0.8, DARK) g(-35.4, 24.7, 0.8, 0.09, 17.4, DARK) g(35.4, 24.7, 0.8, 0.09, 17.4, DARK)
	end
	local function walls()
		if VR or INDOOR then return end -- GAMESTYLE: the game's own walls stand there (chunks Fort..., below); INDOOR: the hall's (POLISH)
		blk(0, 9, -48, 124, 18, 4, STONE2, SOLID)
		blk(-34.5, 9, 48, 55, 18, 4, STONE2, SOLID) blk(34.5, 9, 48, 55, 18, 4, STONE2, SOLID)
		blk(0, 15.5, 48, 14, 5, 4, STONE2, SOLID)
		blk(-60, 9, 0, 4, 18, 92, STONE2, SOLID) blk(60, 9, 0, 4, 18, 92, STONE2, SOLID)
		-- their darker foot and their cap
		blk(0, 1.5, -45.5, 116, 3, 1, DARK)
		blk(-32.5, 1.5, 45.5, 50, 3, 1, DARK) blk(32.5, 1.5, 45.5, 50, 3, 1, DARK)
		blk(-57.5, 1.5, 0, 1, 3, 90, DARK) blk(57.5, 1.5, 0, 1, 3, 90, DARK)
		blk(0, 18.5, -48, 124, 1, 5, STONE) blk(0, 18.5, 48, 124, 1, 5, STONE)
		blk(-60, 18.5, 0, 5, 1, 92, STONE) blk(60, 18.5, 0, 5, 1, 92, STONE)
		for i = -6, 6 do blk(i * 8, 20.5, -48, 4, 3, 4.6, STONE) blk(i * 8, 20.5, 48, 4, 3, 4.6, STONE) end
		for j = -4, 4 do blk(-60, 20.5, j * 8, 4.6, 3, 4, STONE) blk(60, 20.5, j * 8, 4.6, 3, 4, STONE) end
		-- a few stones of another grey in each wall
		for i = 1, 5 do
			local c = (i % 2 == 0) and STONE or JOINT
			blk(-50 + i * 17 + rnd() * 5, 5 + rnd() * 9, -45.95, 3, 1.5, 0.2, c)
			blk(-52 + i * 17 + rnd() * 5, 6 + rnd() * 9, 45.95, 3, 1.5, 0.2, c)
			blk(-57.95, 5 + rnd() * 10, -44 + i * 15 + rnd() * 4, 0.2, 1.5, 3, c)
			blk(57.95, 5 + rnd() * 10, -46 + i * 15 + rnd() * 4, 0.2, 1.5, 3, c)
		end
	end
	local function portal()
		-- LOBBYFLOW: built where it stands now, before the throne (every block of it is laid M.PORTAL_Z further north)
		local keepO = ORIGIN
		ORIGIN = ORIGIN * CFrame.new(0, 0, M.PORTAL_Z)
		g(0, 0, 19, 0.3, 7, DARK, 0.15)
		for _, s in ipairs({ -1, 1 }) do
			g(s * 7.5, 0, 4.4, 2, 4.4, DARK, 0.3)
			g(s * 7.5, 0, 3.2, 13.5, 3.2, STONE, 2.3)
			g(s * 7.5, 0, 4.2, 1.4, 4.2, STONE2, 15.8)
			-- the arch steps in and up to the keystone
			g(s * 6, 0, 4, 2.2, 3.2, STONE, 17.2)
			g(s * 3.4, 0, 4, 2.2, 3.2, STONE2, 18.8)
			-- runes that glow in the posts
			blk(s * 7.5, 6, -1.7, 1, 1, 0.3, PORTC, NEON)
			blk(s * 7.5, 11, 1.7, 1, 1, 0.3, PORTC, NEON)
		end
		g(0, 0, 4.4, 3, 3.6, GOLD, 19.6)
		local pane = blk(0, 8.6, 0, 11.8, 16.4, 0.5, PORTC, { neon = true, a = 0.4, name = "Portal" })
		blk(0, 8.6, 0, 7.5, 11, 0.7, rgb(160, 200, 255), { neon = true, a = 0.45, name = "PortalCore" })
		light(pane, PORTC, 34, 1.8)
		motes(pane, rgb(170, 205, 255), 14, 0.9, 3, 2.2)
		-- the swirl: two arms of small lights that the client turns around the middle of the pane
		local sw = Instance.new("Model")
		sw.Name = "PortalSwirl"
		sw:SetAttribute("Spin", 1.1)
		sw:SetAttribute("Axis", "Z")
		local keep = cur
		cur = sw
		blk(0, 8.6, 0, 0.4, 0.4, 0.4, PORTC, { a = 1, name = "Pivot" })
		for arm = 0, 1 do
			for i = 1, 5 do
				local a = arm * math.pi + i * 0.62
				local r = 0.9 + i * 0.85
				local s = 1.3 - i * 0.14
				blk(math.cos(a) * r, 8.6 + math.sin(a) * r * 1.35, 0, s, s, 1, rgb(214, 230, 255), { neon = true, a = 0.1 + i * 0.1 })
			end
		end
		cur = keep
		sw.Parent = L
		-- the King: the portal is the only way in, so its words hang across the pane, at the height the lobby's view shows on arrival
		-- (9 to 14 studs up), and 10 studs towards whoever looks so that neither the posts nor the pane cut them
		local top = blk(0, 11.4, 0, 1, 1, 1, DARK, { a = 1, name = "PortalSign" })
		local _, t2 = sign(top, "PLAY", "Walk in!", 21, 5.6, 0)
		t2.Parent.StudsOffset = Vector3.new(0, 0, 10)
		-- the second line is the smaller one, close to the first, from near as from far (scaled text stops at 100 px)
		t2.Position = UDim2.new(0, 0, 0.62, 0)
		t2.Size = UDim2.new(1, 0, 0.3, 0)
		local cap = Instance.new("UITextSizeConstraint")
		cap.MaxTextSize = 52
		cap.Parent = t2
		portalL = t2
		ORIGIN = keepO
	end
	-- the four stands: where each is, its name on a sign (the client reads it), its colour, and the box a click finds
	-- ROOMKEEPERS: the four stands are in their rooms now (M.KEEP), no longer stalls along the great hall's walls
	local STANDS = {
		{ M.KEEP.armoury[1], M.KEEP.armoury[2], "Armoury", "armoury", rgb(190, 70, 60) }, { M.KEEP.wheel[1], M.KEEP.wheel[2], "Skill wheel", "wheel", rgb(90, 190, 110) },
		{ M.KEEP.wardrobe[1], M.KEEP.wardrobe[2], "Wardrobe", "wardrobe", rgb(210, 150, 60) }, { M.KEEP.pass[1], M.KEEP.pass[2], "Pass", "pass", rgb(120, 150, 240) },
	}
	local function stands()
		for _, s in ipairs(STANDS) do
			local x = s[1]
			local hit = blk(x, 5, s[2], 8, 10, 14, s[5], { a = 1, name = "AltarHit" })
			hit.CanQuery = true
			hit:SetAttribute("Altar", s[4])
			local a = blk(x, 11.5, s[2], 1, 1, 1, s[5], { a = 1, name = "Stand_" .. s[4] })
			a:SetAttribute("Stand", s[4])
			sign(a, s[3], "", 16, 5, 1)
		end
	end

	-- ============================================================ the rest, chunk by chunk ============================================================
	local CHUNKS = {}
	-- BLOCKSTALLS: with the game's models the four stalls are built of the game's whole blocks (chunk "Stalls"); the stalls of small
	-- free pieces are only for a server without the models
	-- ROOMKEEPERS: no stall of any kind in the great hall any more (the counters are in the rooms, chunk "Counters")
	local SKIP = { Armoury = true, SkillWheel = true, Wardrobe = true, Pass = true }
	-- INDOOR: nothing outside the castle is built any more (its meadow, hills, sun and clouds, the lawns, trees and ivy of the yard)
	SKIP.Meadow, SKIP.Horizon, SKIP.Green, SKIP.Throne = true, true, true, true
	-- HALLCLEAN (the King: "rework all build at lobby to be clean"): the great hall keeps its portal, carpet, columns, banners, torches,
	-- chandeliers, the heroes' board and the King's chest; the yard's clutter goes (dummies, target, well, fountain, market stall, hay
	-- cart, barrels and crates); its two benches stay, by the north wall (chunk "HallBenches")
	SKIP.NorthYard, SKIP.SouthYard = true, true -- HALLONLY: the throne room carries the title hall's own throne
	local function chunk(name, f) if not SKIP[name] then CHUNKS[#CHUNKS + 1] = { name, f } end end
	-- ROOMKEEPERS: each room's counter, in the room's own trade (the game's whole blocks): the smith's of planks with an anvil, a
	-- barrel of blades and a coat of mail; the tailor's with bolts of cloth and a gold-trimmed cushion; the herald's of the season's
	-- chests and gold. The Skill wheel's place is its altar (built with the room). The keeper (M.NPCS) stands behind it.
	chunk("HallBenches", function()
		for _, bx in ipairs({ -22, 22 }) do
			g(bx, -43.6, 7, 0.5, 2, WOOD, 1.5, { k = 60 }) g(bx - 2.8, -43.6, 0.6, 1.5, 1.8, DWOOD) g(bx + 2.8, -43.6, 0.6, 1.5, 1.8, DWOOD)
		end
	end)
	-- ROOMTHEMES (the King: "rework them to match the theme of each"): each room dressed in its own trade, on its free walls
	--   Armoury: the kingdom's banners on the far wall, shields of the Minecraft kind on its door wall;
	--   Wardrobe: shelves of cloth bolts on its door wall, red and blue drapes beside the long mirror;
	--   Skill wheel: crystals of the wheel's three colours in its corners, banners on the far wall;
	--   Pass: banners on the far wall, the season's chests by its door.
	chunk("RoomThemes", function()
		local function shieldOn(x, y, z, nx)
			blk(x + nx * 0.15, y, z, 0.3, 4.6, 3.2, rgb(46, 48, 56), { k = 74 })
			blk(x + nx * 0.35, y, z, 0.2, 4, 2.6, WOOD, { k = 60 })
			blk(x + nx * 0.5, y, z, 0.1, 4, 0.5, GOLD) blk(x + nx * 0.5, y + 0.3, z, 0.1, 0.5, 2.6, GOLD)
		end
		for _, sd in ipairs({ -1, 1 }) do
			local far, door = sd * 123.6, sd * 88 -- the far wall's face, the door wall's room face
			for _, zs in ipairs({ -1, 1 }) do
				local key = (sd < 0) and ((zs < 0) and "armoury" or "wardrobe") or ((zs < 0) and "wheel" or "pass")
				if key ~= "wardrobe" then
					for _, z in ipairs({ zs * 8, zs * 37 }) do banner(far, 16, z, sd * math.pi / 2, 4, 8, (key == "armoury") and 10 or ((key == "wheel") and 7 or 4)) end
				end
				if key == "armoury" then
					for _, z in ipairs({ -12, -33 }) do shieldOn(door, 9, z, sd) end
					-- two spears crossed over the door, inside
					for _, a in ipairs({ 0.6, -0.6 }) do
						local cf = CFrame.new(door + sd * 0.4, 17.6, -22.5) * CFrame.Angles(a, 0, 0)
						raw(cf, 0.25, 9, 0.25, DWOOD) raw(cf * CFrame.new(0, 4.9, 0), 0.2, 1.2, 0.6, SILVER) -- (their iron heads)
					end
				elseif key == "wardrobe" then
					local CL = { rgb(150, 40, 46), rgb(46, 70, 150), rgb(210, 160, 60), rgb(70, 120, 70), rgb(230, 225, 210), rgb(90, 50, 110) }
					for _, z0 in ipairs({ 8.5, 29 }) do
						blk(door + sd * 0.7, 4.5, z0 + 4, 1.4, 9, 0.4, DWOOD, { k = 60 }) blk(door + sd * 0.7, 4.5, z0 - 0.2, 1.4, 9, 0.4, DWOOD, { k = 60 })
						for r = 0, 2 do
							local y = 1.2 + r * 3
							blk(door + sd * 0.7, y - 0.25, z0 + 1.9, 1.4, 0.3, 4.6, DWOOD, { k = 60 })
							for i = 0, 2 do blk(door + sd * 0.7, y + 0.6, z0 + 0.45 + i * 1.45, 1.1, 1.4, 1.2, CL[(r * 3 + i) % #CL + 1], { k = 69 }) end
						end
					end
					for _, z in ipairs({ 9, 36 }) do
						blk(far, 19.6, z, 0.4, 0.4, 4.4, GOLD)
						blk(far + 0.1, 15.3, z, 0.2, 8.4, 3.6, (z < 20) and rgb(150, 40, 46) or rgb(46, 70, 150), { k = 69 })
					end
				elseif key == "wheel" then
					local RC = { rgb(238, 122, 82), rgb(111, 207, 120), rgb(111, 164, 244) }
					for _, c in ipairs({ { 91.5, -7.5 }, { 120.5, -7.5 }, { 91.5, -37.5 }, { 120.5, -37.5 } }) do
						g(c[1], c[2], 3, 0.6, 3, DARK, 0, { k = 85 })
						for i, o in ipairs({ { -0.6, -0.5, 2.6 }, { 0.6, 0.3, 3.6 }, { 0, 0.8, 1.8 } }) do
							local cr = blk(c[1] + o[1], 0.6 + o[3] / 2, c[2] + o[2], 0.9, o[3], 0.9, RC[i], { neon = true, a = 0.1 })
							if i == 2 then light(cr, RC[2]:Lerp(RC[3], 0.5), 14, 0.8) end
						end
					end
				else
					for _, z in ipairs({ 14, 31 }) do
						blk(91, 1.3, z, 2.6, 2.6, 2.6, WOOD, { k = 76 }) blk(91, 2.75, z, 2.7, 0.3, 2.7, GOLD)
					end
				end
			end
		end
	end)
	chunk("Counters", function()
		for key, k in pairs(M.KEEP) do
			if k[3] then
				local cx, z = k[1], k[2]
				for i = -1, 1 do blk(cx, 2, z + i * 4, 4, 4, 4, WOOD, { k = 60 }) end
				blk(cx, 4.15, z, 4.4, 0.3, 12.4, DWOOD, { k = 60 }) -- the counter's top, a lip all round
				local a, b = z - 4, z + 4
				if key == "armoury" then
					blk(cx, 5.3, a, 2.4, 2, 2.4, DWOOD) blk(cx, 6.6, a, 1.6, 0.8, 3, IRON) blk(cx, 7.2, a - 0.6, 1, 0.4, 1.6, IRON) -- the anvil
					blk(cx, 6.3, b, 3, 4, 3, WOOD, { k = 75 })                                          -- a barrel of blades
					for _, o in ipairs({ -0.6, 0.6 }) do blk(cx + o, 9.2, b + o, 0.25, 2.2, 0.25, SILVER) end
					blk(cx, 4.6, z, 3, 0.6, 3, SILVER)                                                  -- a coat of mail laid out
				elseif key == "wardrobe" then
					blk(cx, 5.3, a, 3, 2, 3, RED, { k = 69 }) blk(cx, 5.3, b, 3, 2, 3, BLUE, { k = 69 }) -- bolts of cloth
					blk(cx, 4.6, z, 3, 0.6, 3, GOLD, { k = 69 }) blk(cx, 5, z, 2.2, 0.4, 2.2, rgb(150, 40, 46), { k = 69 })
					blk(cx, 4.5, z + 1.6, 0.2, 0.2, 2.6, SILVER)                                       -- the shears
				else
					blk(cx, 5.4, a, 2.2, 2.2, 2.2, WOOD, { k = 76 }) blk(cx, 5.4, b, 2.2, 2.2, 2.2, WOOD, { k = 76 }) -- the season's chests
					blk(cx, 4.7, z, 2.6, 0.8, 2.6, GOLD) blk(cx, 5.4, z, 1.6, 0.6, 1.6, GOLD)        -- a heap of gold
				end
			end
		end
	end)

	-- ROOMS: the halls and rooms behind the west and east walls (see M.ROOMFOLK); sd = -1 west, 1 east
	local function tag(x, y, z, title, sub, col)
		local p = blk(x, y, z, 1, 1, 1, DARK, { a = 1, name = "Tag", shadow = false })
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(150, 38)
		gui.MaxDistance = 26 -- read from close by: a room full of names stays readable
		gui.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 0.56, 0)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.TextColor3 = col or GOLD
		t.TextStrokeTransparency = 0.25
		t.Text = title
		t.Parent = gui
		if sub and sub ~= "" then
			local s = Instance.new("TextLabel")
			s.Position = UDim2.new(0, 0, 0.56, 0)
			s.Size = UDim2.new(1, 0, 0.44, 0)
			s.BackgroundTransparency = 1
			s.Font = Enum.Font.GothamBold
			s.TextScaled = true
			s.TextColor3 = WHITE
			s.TextStrokeTransparency = 0.35
			s.Text = sub
			s.Parent = gui
		end
		gui.Parent = p
		return p
	end
	-- a plinth of the game's polished stone with a gold rim; its top at 1.2
	local function plinth(x, z, w)
		w = w or 4
		g(x, z, w + 0.6, 0.4, w + 0.6, DARK, 0)
		g(x, z, w, 0.8, w, STONE, 0.4, { k = 85 })
		g(x, z, w + 0.2, 0.15, w + 0.2, GOLD, 0.95) -- POLISH: a band just under the top (its top was the stone's own plane)
	end
	-- a board over a room's opening, its name on the hall side
	local function board(sd, z, text, col)
		local x = sd * 86
		-- ROOMDOORS: the board hangs on the room's own wall now, over its door
		local b = blk(x - sd * 0.3, 18.6, z, 0.6, 4, 16, col)
		local sg = Instance.new("SurfaceGui")
		sg.Face = (sd < 0) and Enum.NormalId.Right or Enum.NormalId.Left
		sg.LightInfluence = 1
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Arcade
		t.TextScaled = true
		t.TextColor3 = WHITE
		t.TextStrokeTransparency = 0.2
		t.Text = text
		t.Parent = sg
		sg.Parent = b
	end
	-- POLISH: one window for the hall and the rooms, as the throne hall's: a dark iron frame against the wall's face (fx, fz), night-blue
	-- glass in it, a cross of iron bars over the glass, a stone sill; nx, nz: the wall's outward normal; lit: the moon's cold light in
	local IRONDK = rgb(36, 38, 46)
	local function window(fx, fz, nx, nz, cy, w, h, sill, lit)
		local function pane(da, dy, sa, sy, col, dep, th, o)
			return blk(fx + da * math.abs(nz) - nx * dep, cy + dy, fz + da * math.abs(nx) - nz * dep, (nz ~= 0) and sa or th, sy, (nx ~= 0) and sa or th, col, o)
		end
		pane(0, 0, w + 1, h + 1, IRONDK, 0.2, 0.4)
		local gl = pane(0, 0, w, h, rgb(38, 60, 112), 0.5, 0.2, { neon = true, a = 0.35 }) -- LOBBYTONE: a deep night blue
		pane(0, 0, 0.3, h, IRONDK, 0.7, 0.2) pane(0, 0, w, 0.3, IRONDK, 0.7, 0.2)
		if sill then pane(0, -(h + 1) / 2, w + 1.6, 0.6, STONE, 0.5, 1) end
		if lit then
			local sl = Instance.new("SurfaceLight")
			sl.Face = (nz > 0 and Enum.NormalId.Front) or (nz < 0 and Enum.NormalId.Back) or (nx > 0 and Enum.NormalId.Left) or Enum.NormalId.Right
			sl.Color = rgb(150, 180, 255); sl.Brightness = 1.2; sl.Range = 16; sl.Angle = 70; sl.Parent = gl
		end
	end
	-- POLISH: a gold border round a rug (cx, cz: its middle, sx, sz: its size, t: the border's width, top: its height over the floor)
	local function border(cx, cz, sx, sz, t, top)
		g(cx, cz - sz / 2 + t / 2, sx, top, t, GOLD) g(cx, cz + sz / 2 - t / 2, sx, top, t, GOLD)
		g(cx - sx / 2 + t / 2, cz, t, top, sz - 2 * t, GOLD) g(cx + sx / 2 - t / 2, cz, t, top, sz - 2 * t, GOLD)
	end
	-- POLISH: a tall iron candelabrum on the floor, as the two beside the throne: a foot, a shaft, an arm (along z, or x when ax), three candles
	local function candelabrum(x, z, ax)
		g(x, z, 1.4, 0.3, 1.4, rgb(46, 48, 56), 0, { k = 74 })
		g(x, z, 0.3, 5.2, 0.3, IRON, 0.3)
		g(x, z, ax and 2.2 or 0.3, 0.25, ax and 0.3 or 2.2, IRON, 5.5)
		for _, o in ipairs({ -0.85, 0, 0.85 }) do
			local cx, cz, h = x + (ax and o or 0), z + (ax and 0 or o), (o == 0) and 0.9 or 0.7
			g(cx, cz, 0.3, h, 0.3, WHITE, 5.75, { shadow = false })
			local f = g(cx, cz, 0.22, 0.3, 0.22, FLAME, 5.75 + h, NEON)
			if o == 0 then light(f, rgb(255, 170, 90), 18, 0.9) end
		end
	end
	local function shell(sd)
		local X = function(v) return sd * v end
		-- the floor (flagstones), the walls of stone bricks (far wall, north and south walls, the wall between the two rooms), their caps
		g(X(101), 0, 56, 4, 90, STONE, -4, FLAG)
		blk(X(127), 9, 0, 6, 18, 90, STONE2, SOLID)
		blk(X(100.5), 9, -42.5, 53, 18, 5, STONE2, SOLID) blk(X(100.5), 9, 42.5, 53, 18, 5, STONE2, SOLID)
		blk(X(106), 9, 0, 40, 18, 8, STONE2, SOLID)
		blk(X(127), 18.5, 0, 7, 1, 91, STONE) blk(X(100.5), 18.5, -42.5, 54, 1, 6, STONE) blk(X(100.5), 18.5, 42.5, 54, 1, 6, STONE)
		blk(X(106), 18.5, 0, 41, 1, 9, STONE)
		-- INDOOR: the walls go up to a ceiling of planks on beams (no shadow: the day's light still comes in), lit windows high up
		blk(X(127), 23.75, 0, 6, 10.5, 90, STONE2) blk(X(100.5), 23.75, -42.5, 53, 10.5, 5, STONE2) blk(X(100.5), 23.75, 42.5, 53, 10.5, 5, STONE2)
		blk(X(106), 23.75, 0, 40, 10.5, 8, STONE2)
		-- ROOMDOORS (the King: "separate all rooms"): each room has its own wall on the hall's side (x 86 to 88), floor to ceiling, and
		-- one door 8 studs wide in its middle, framed in dark logs (NaranxiaLobbyWalk: the walk goes through the door only)
		for _, zc in ipairs({ -22.5, 22.5 }) do
			local zs = (zc < 0) and -1 or 1
			local z0, z1 = zs * 4, zs * 40
			local d0, d1 = zc - zs * 4, zc + zs * 4
			blk(X(87), 14.5, (z0 + d0) / 2, 2, 29, math.abs(d0 - z0), STONE2, SOLID)
			blk(X(87), 14.5, (d1 + z1) / 2, 2, 29, math.abs(z1 - d1), STONE2, SOLID)
			blk(X(87), 22, zc, 2, 14, 8, STONE2)
			for _, o in ipairs({ -4.4, 4.4 }) do blk(X(87), 7.5, zc + o, 2.6, 15, 0.8, DWOOD, { k = 61 }) end
			blk(X(87), 15.4, zc, 2.6, 0.8, 9.6, DWOOD, { k = 61 })
		end
		blk(X(101.5), 29.5, 0, 57, 1, 91, DWOOD, { k = 60, shadow = false })
		for i = 0, 5 do blk(X(78 + i * 8), 28.4, 0, 1.4, 1.2, 84, WOOD, { k = 61, shadow = false }) end -- (POLISH: a seventh lay inside the far wall)
		-- POLISH: the far wall's windows are the hall's (iron frame against the wall, bars, no gold neon strip), standing on the wall's cap
		for _, z in ipairs({ -22.5, 22.5 }) do window(X(124), z, sd, 0, 23, 5, 7, false, false) end
		-- the hall's floor: a runner of the kingdom's blue from the gate to both rooms (POLISH: gold edges, as the yard's carpet)
		g(X(80), 0, 7, 0.1, 78, BLUE) g(X(62), 0, 32, 0.1, 7, BLUE)
		g(X(83.8), 0, 0.6, 0.12, 78, GOLD) g(X(76.2), -21.55, 0.6, 0.12, 34.9, GOLD) g(X(76.2), 21.55, 0.6, 0.12, 34.9, GOLD)
		g(X(61.1), -3.8, 30.2, 0.12, 0.6, GOLD) g(X(61.1), 3.8, 30.2, 0.12, 0.6, GOLD)
		-- POLISH: a banner of the kingdom on the hall's wall, before each room's board
		for _, z in ipairs({ -22.5, 22.5 }) do banner(X(74.15), 10.9, z, -sd * math.pi / 2, 5, 10, (z < 0) and 10 or 4) end
		-- torches on the far wall and the room walls
		for _, z in ipairs({ -30, -14, 14, 30 }) do torch(X(123.6), 8, z, -sd, 0, false) end
		for _, x in ipairs({ 94, 112 }) do torch(X(x), 8, -39.6, 0, 1, false) torch(X(x), 8, 39.6, 0, -1, false) torch(X(x), 8, -4.4, 0, -1, false) torch(X(x), 8, 4.4, 0, 1, false) end
		-- the evening light reaches in
		local p = blk(X(104), 30, 0, 1, 1, 1, WARM, { a = 1, name = "EveningLight" })
		light(p, rgb(255, 188, 118), 60, 0.55)
		-- ROOMLAMP (the 8/10 pass: the rooms' middles were dark, the torches lit only the walls): an iron chandelier over each room,
		-- as the great hall's, its warm pool on the carpet
		for _, z in ipairs({ -22.5, 22.5 }) do
			local x = X(105)
			blk(x, 25.2, z, 0.3, 7.6, 0.3, IRON, { shadow = false })
			blk(x, 21.2, z, 5, 0.4, 5, IRON, { shadow = false }) blk(x, 21.2, z, 3.8, 0.6, 3.8, rgb(40, 34, 30), { shadow = false })
			for _, o in ipairs({ { -2.2, 0 }, { 2.2, 0 }, { 0, -2.2 }, { 0, 2.2 } }) do
				blk(x + o[1], 21.9, z + o[2], 0.4, 1, 0.4, WHITE, { shadow = false })
				blk(x + o[1], 22.6, z + o[2], 0.3, 0.4, 0.3, FLAME, NEON)
			end
			local lp = blk(x, 20.6, z, 1, 1, 1, WARM, { a = 1, name = "Chandelier" })
			light(lp, rgb(255, 196, 130), 34, 1.1)
		end
	end
	chunk("RoomsWest", function()
		shell(-1)
		board(-1, -22.5, "ARMOURY", rgb(150, 60, 52))
		board(-1, 22.5, "WARDROBE", rgb(170, 120, 50))
		-- the Armoury's floor of planks, a weapon rack on the divider
		g(-105, -22.5, 37, 0.06, 34, WOOD, 0, { k = 60 })
		-- POLISH: the rack stands against the divider (its rails floated 0.3 off it, under a torch) between the two torches, centred
		-- at x -103: two log posts, two rails, swords, spears and axes in the Blockbench item manner leaning in it
		for _, x in ipairs({ -108, -98 }) do blk(x, 3.6, -4.35, 0.7, 7.2, 0.7, DWOOD, { k = 61 }) end
		blk(-103, 2.2, -4.35, 10, 0.5, 0.7, DWOOD) blk(-103, 6.4, -4.35, 10, 0.5, 0.7, DWOOD)
		for i, x in ipairs({ -106.5, -105, -103.5, -102, -100.5, -99 }) do
			local kind = i % 3
			if kind == 1 then -- a sword, point up: grip, guard, blade
				blk(x, 0.6, -4.75, 0.3, 1.2, 0.3, DWOOD) blk(x, 1.35, -4.75, 1.3, 0.3, 0.3, GOLD) blk(x, 3.7, -4.75, 0.45, 4.4, 0.2, SILVER)
			elseif kind == 2 then -- a spear: shaft and head
				blk(x, 3.6, -4.75, 0.3, 7.2, 0.3, DWOOD) blk(x, 7.8, -4.75, 0.5, 1.2, 0.2, SILVER)
			else -- an axe: haft and head
				blk(x, 2.6, -4.75, 0.3, 5.2, 0.3, DWOOD) blk(x + ((x < -103) and 0.45 or -0.45), 4.6, -4.75, 1.2, 1.1, 0.2, IRON) -- (heads turned away from the posts)
			end
		end
		-- POLISH: a trophy on the north wall over the classes' row: a shield built like the Minecraft shield (planks in an iron rim, a gold
		-- boss) on two crossed swords, as on the throne hall's walls
		for _, a in ipairs({ 0.7, -0.7 }) do
			raw(CFrame.new(-103, 13.6, -39.88) * CFrame.Angles(0, 0, a), 0.35, 7, 0.2, SILVER)
			raw(CFrame.new(-103, 13.6, -39.88) * CFrame.Angles(0, 0, a) * CFrame.new(0, -2.8, 0), 1.4, 0.3, 0.25, GOLD)
		end
		blk(-103, 13.6, -39.6, 3.2, 4.6, 0.3, rgb(46, 48, 56), { k = 74 })
		blk(-103, 13.6, -39.35, 2.6, 4, 0.2, WOOD, { k = 60 })
		blk(-103, 13.6, -39.2, 0.5, 4, 0.1, GOLD) blk(-103, 13.9, -39.2, 2.6, 0.5, 0.1, GOLD)
		for _, s in ipairs(M.ROOMS.armoury) do
			plinth(s[1], s[2])
			tag(s[1], 10, s[2], s[4], s[5], GOLD)
			if s[6] then
				-- a body the units have not (the dragon): its egg, as the game's dragon egg, black and violet
				g(s[1], s[2], 2.2, 1, 2.2, rgb(26, 20, 34), 1.2) g(s[1], s[2], 2.6, 1.6, 2.6, rgb(36, 26, 48), 2.2) g(s[1], s[2], 2.2, 1, 2.2, rgb(26, 20, 34), 3.8)
				g(s[1], s[2], 1.2, 0.6, 1.2, PURPLE, 4.8, NEON)
			end
		end
		-- the Wardrobe: a carpet, a long mirror, rails of cloth
		g(-105, 22.5, 37, 0.06, 34, rgb(92, 26, 32), 0, { k = 69 }) -- (MIRRORFIT: a deep wine red, the bright red glared under the torches)
		border(-105, 22.5, 37, 34, 0.6, 0.1) -- POLISH: the carpet's gold border
		-- PASSFLOOR: the same woven lattice as the Pass, gold lozenges on the wine red, inside a thin second border
		border(-105, 22.5, 33, 30, 0.25, 0.09)
		for ix = -3, 3 do
			for iz = -3, 3 do
				raw(CFrame.new(-105 + ix * 4.4, 0.08, 22.5 + iz * 4) * CFrame.Angles(0, math.pi / 4, 0), 0.7, 0.04, 0.7, rgb(150, 116, 58), { shadow = false })
			end
		end
		-- POLISH: the long mirror's frame against the far wall (it floated 0.15 off it), the glass in the frame, not through it; a
		-- second mirror on the divider between its two torches, facing the capes
		-- MIRRORFIT (the 8/10 pass: the glass read as a sheet of parchment): a pale silvered glass that gives back a little of the room
		local function mirror(p) p.Material = Enum.Material.SmoothPlastic; p.Color = rgb(150, 170, 190); p.Reflectance = 0.25; return p end
		blk(-123.8, 7, 22.5, 0.4, 10, 12, GOLD, { k = 74 }) mirror(blk(-123.55, 7, 22.5, 0.1, 9, 11, rgb(190, 226, 240), { mat = Enum.Material.Glass }))
		blk(-103, 6, 4.2, 5, 9, 0.4, GOLD, { k = 74 }) mirror(blk(-103, 6, 4.45, 4, 8, 0.1, rgb(190, 226, 240), { mat = Enum.Material.Glass }))
		for _, s in ipairs(M.ROOMS.wardrobe) do
			plinth(s[1], s[2], 3.4)
			tag(s[1], 10, s[2], s[4], s[5], GOLD)
		end
	end)
	chunk("RoomsEast", function()
		shell(1)
		board(1, -22.5, "SKILL WHEEL", rgb(60, 130, 80))
		board(1, 22.5, "PASS", rgb(70, 100, 190))
		-- the Skill wheel: a disc of stone, the rings of a class's wheel (the Knight's first path) as standing stones with their names
		local cx, cz = 105, -22.5
		g(cx, cz, 34, 0.1, 33, DARK, 0, { k = 85 }) g(cx, cz, 30, 0.14, 30, rgb(58, 92, 78), 0, { k = 69 })
		-- WHEELFLOOR (the 8/10 pass: the green floor was a flat sheet): a gold border round the moss carpet, and the wheel's paths
		-- inlaid in it, a dashed bronze circle between each ring of stones, as the rings of the game's skill wheel
		border(cx, cz, 30, 30, 0.5, 0.18)
		for k = 1, 4 do
			local r = 1.4 + k * 3.2
			local n = math.floor(r * math.pi * 2 / 1.5)
			for i = 0, n - 1 do
				local a = i / n * math.pi * 2
				raw(CFrame.new(cx + math.cos(a) * r, 0.17, cz + math.sin(a) * r) * CFrame.Angles(0, -a, 0), 0.3, 0.04, 0.9, rgb(132, 100, 54), { shadow = false })
			end
		end
		local c = CLS and CLS.CLASSES and CLS.CLASSES.knight
		local spec = c and c.specs and c.specOrder and c.specs[c.specOrder[1]]
		local RC = { rgb(111, 207, 120), rgb(111, 164, 244), rgb(238, 122, 82), rgb(250, 210, 90) }
		-- POLISH: the crystal's altar, a step of polished stone under a block with a gold band (the crystal floats over it, as before)
		g(cx, cz, 6, 0.6, 6, STONE2, 0.14, { k = 85 })
		g(cx, cz, 3.6, 2.2, 3.6, STONE, 0.74, { k = 85 })
		g(cx, cz, 3.8, 0.2, 3.8, GOLD, 2.5)
		local cr = blk(cx, 4.4, cz, 2, 2, 2, rgb(140, 255, 214), { neon = true, a = 0.15 })
		light(cr, rgb(130, 255, 200), 26, 1.4)
		tag(cx, 9, cz, "SKILL WHEEL", c and (c.name .. ": " .. (spec and spec.name or "")) or "", GOLD)
		if spec then
			local rings = {}
			for _, id in ipairs(spec.nodes) do
				local n = c.nodes[id]
				rings[n.ring] = rings[n.ring] or {}
				table.insert(rings[n.ring], n)
			end
			for ring = 1, 4 do
				local list = rings[ring] or {}
				local r = 3 + ring * 3.2
				for i, n in ipairs(list) do
					local a = (i - 0.5) / #list * math.pi * 2 + ring * 0.4
					-- (ROOMDOORS: no stone in the way in: the door is at angle pi, west of the altar)
					local da = math.atan2(math.sin(a - math.pi), math.cos(a - math.pi))
					if math.abs(da) < 0.35 then a += (da >= 0 and 1 or -1) * (0.35 - math.abs(da)) end
					local x, z = cx + math.cos(a) * r, cz + math.sin(a) * r
					local h = 1.6 + ring * 0.7
					gy(x, z, 1.6, h, 1.6, (ring % 2 == 0) and STONE2 or DARK, 0.14, -a)
					blk(x, h + 0.6, z, 0.9, 0.9, 0.9, RC[ring], NEON)
					tag(x, h + 3.2, z, n.name, nil, RC[ring])
				end
			end
		end
		-- the Pass: thirty plinths round the room, each tier's number and its two rewards on its face (free in white, premium in gold)
		g(105, 22.5, 37, 0.06, 34, rgb(44, 58, 112), 0, { k = 69 })
		border(105, 22.5, 37, 34, 0.6, 0.1) -- POLISH: the carpet's gold border
		-- PASSFLOOR (the 8/10 pass: the carpet was a bare sheet): a second, thin border inside the first, and a lattice of small
		-- gold lozenges over the blue, as the kingdom's woven carpets
		border(105, 22.5, 33, 30, 0.25, 0.09)
		for ix = -3, 3 do
			for iz = -3, 3 do
				raw(CFrame.new(105 + ix * 4.4, 0.08, 22.5 + iz * 4) * CFrame.Angles(0, math.pi / 4, 0), 0.7, 0.04, 0.7, rgb(150, 116, 58), { shadow = false })
			end
		end
		local function rewardText(r)
			if not r then return "" end
			if r.kind == "coins" then return tostring(r.amount) .. " coins" end
			if r.kind == "class" then local cc = CLS and CLS.CLASSES[r.id] return "Class: " .. (cc and cc.name or tostring(r.id)) end
			local it = CAT and CAT.ITEMS[r.id]
			return it and it.name or tostring(r.id)
		end
		for _, s in ipairs(M.ROOMS.pass) do
			local x, z, f, n, fr, pr = s[1], s[2], s[3], s[4], s[5], s[6]
			local b = gy(x, z, 2.8, 3.2, 2.8, STONE, 0, f, { k = 85 })
			b:SetAttribute("PassTier", n) -- ROOMUSE: the tier is claimed at its plinth (NaranxiaWelcome)
			g(x, z, 2.9, 0.2, 2.9, GOLD, 3.2) -- (POLISH: 2.9, the far wall's step: neighbouring caps no longer overlap)
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.LightInfluence = 1
			sg.CanvasSize = Vector2.new(120, 140)
			local function line(y, h, txt, col, font)
				local t = Instance.new("TextLabel")
				t.Position = UDim2.new(0, 4, 0, y)
				t.Size = UDim2.new(1, -8, 0, h)
				t.BackgroundTransparency = 1
				t.Font = font
				t.TextScaled = true
				t.TextColor3 = col
				t.TextStrokeTransparency = 0.4
				t.Text = txt
				t.Parent = sg
			end
			line(4, 44, tostring(n), GOLD, Enum.Font.Arcade)
			line(54, 36, rewardText(fr), WHITE, Enum.Font.GothamBold)
			line(94, 36, rewardText(pr), GOLD, Enum.Font.GothamBold)
			sg.Parent = b
			-- what the tier gives, on top: a chest for an item, gold for coins (the classes stand there themselves)
			local top = (fr and fr.kind ~= "coins") and fr or ((pr and pr.kind ~= "coins") and pr or nil)
			if not top then
				g(x, z, 1, 0.5, 1, GOLD, 3.4)
			elseif top.kind == "item" then
				local it = CAT and CAT.ITEMS[top.id]
				local col = GOLD
				if it and it.look and it.look.color then pcall(function() col = Color3.fromHex(it.look.color) end) end
				g(x, z, 1.8, 1.2, 1.4, WOOD, 3.4, { k = 76 }) g(x, z, 0.9, 0.5, 0.9, col, 4.6) -- POLISH: the item's colour as a block, not neon
			end
		end
		-- POLISH: the pass board in the middle of the room, under its name: a board of planks on two log posts under a little roof, its two
		-- faces painted with the season's track in pixels (three rows of ten tiers, each a free square over a premium one; patterns only),
		-- an iron candelabrum on either side
		for _, dz in ipairs({ -4.3, 4.3 }) do g(105, 22.5 + dz, 0.6, 8.2, 0.6, DWOOD, 0, { k = 61 }) end
		local pb = blk(105, 5.3, 22.5, 0.4, 5.4, 8.6, WOOD, { k = 60 })
		g(105, 22.5, 1.8, 0.5, 9.8, DWOOD, 8.2, { k = 60 }) g(105, 22.5, 1.2, 0.4, 8.2, BLUE, 8.7)
		for _, face in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.LightInfluence = 1
			local function px(x0, y0, w0, h0, col)
				local fr = Instance.new("Frame")
				fr.BorderSizePixel = 0
				fr.BackgroundColor3 = col
				fr.Position = UDim2.fromScale(x0 / 43, y0 / 27)
				fr.Size = UDim2.fromScale(w0 / 43, h0 / 27)
				fr.Parent = sg
			end
			px(0, 0, 43, 27, rgb(36, 28, 22))
			px(1, 1, 41, 0.6, GOLD) px(1, 25.4, 41, 0.6, GOLD)
			for row = 0, 2 do
				local y = 2.5 + row * 7.8
				px(2, y + 2.6, 39, 0.6, rgb(70, 60, 50)) -- the track the tiers sit on
				for i = 0, 9 do
					px(2.5 + i * 4, y, 2.8, 2.4, WHITE) px(2.5 + i * 4, y + 3.6, 2.8, 2.4, GOLD)
				end
			end
			sg.Parent = pb
		end
		candelabrum(105, 14.5, false) candelabrum(105, 30.5, false)
		tag(105, 12, 22.5, "THE PASS", "30 tiers, free and premium", GOLD)
	end)
	-- GAMESTYLE: the game's fortifications round the yard, their inner faces where the plain walls' were (x = 58, z = 46): pieces of
	-- wall of one cell (16 studs), the camp tower at each corner, the gate on the south side, the keep behind the north wall.
	-- The same side of every piece looks out (a quarter turn from one side of the yard to the next).
	-- INDOOR: the yard is the castle's great hall: its inner walls (30 studs, faces where the fort's were: x = 58, z = 46), a ceiling of
	-- planks on beams (it casts no shadow: the day's light still fills the hall, the sky is never seen), stained windows high up,
	-- chandeliers; a passage to the rooms at each side, the great doors shut in the south, the throne room's door in the north
	chunk("Interior", function()
		local H = 30
		-- the inner walls, their pilasters every 16 studs, a dark foot and a moulding under the windows
		blk(-33, H / 2, -47, 50, H, 2, STONE2, SOLID) blk(33, H / 2, -47, 50, H, 2, STONE2, SOLID) blk(0, H / 2 + 9, -47, 16, H - 18, 2, STONE2)
		blk(0, H / 2, 47, 120, H, 2, STONE2, SOLID)
		for _, sd in ipairs({ -1, 1 }) do
			blk(sd * 59, H / 2, -27.5, 2, H, 39, STONE2, SOLID) blk(sd * 59, H / 2, 27.5, 2, H, 39, STONE2, SOLID)
			blk(sd * 59, 24, 0, 2, 12, 16, STONE2) -- the lintel over the passage
			-- the passage to the rooms: its walls, floor and ceiling (to the hall behind, x 74)
			blk(sd * 67, H / 2, -8.5, 14, H, 1, STONE2, SOLID) blk(sd * 67, H / 2, 8.5, 14, H, 1, STONE2, SOLID)
			blk(sd * 67, H + 0.5, 0, 16, 1, 18, DWOOD, { k = 60, shadow = false })
			-- (POLISH: its blue runner is the rooms' own, laid by shell(): a second one lay in the same place)
			-- POLISH: torch(x, y, z, dx, dz): d points into the room (its iron bracket goes the other way, to the wall); here and on the hall's
			-- walls d pointed at the wall, so every bracket hung in the air before its torch
			for _, z in ipairs({ -7.6, 7.6 }) do torch(sd * 67, 8, z, 0, (z < 0) and 1 or -1, false) end
			-- the hall's wall on the yard's side, open at the passage
			blk(sd * 73.5, 14.5, -26.5, 1, 29, 37, STONE2, SOLID) blk(sd * 73.5, 14.5, 26.5, 1, 29, 37, STONE2, SOLID) blk(sd * 73.5, 23.5, 0, 1, 11, 16, STONE2)
		end
		-- POLISH: one grid for the whole hall. Pilasters every 16 studs (none at x -8 / 8 on either end wall: the doors stand there), the
		-- ceiling's long beams resting on them (they met the walls in the middle of the windows), the cross beams on the side walls'
		-- pilasters and the passages' lintels, the chandeliers hung where two beams cross
		for _, x in ipairs({ -56, -40, -24, 24, 40, 56 }) do blk(x, H / 2, -45.6, 3, H, 1, DARK) blk(x, H / 2, 45.6, 3, H, 1, DARK) end
		for _, z in ipairs({ -40, -24, 24, 40 }) do blk(-57.6, H / 2, z, 1, H, 3, DARK) blk(57.6, H / 2, z, 1, H, 3, DARK) end
		-- the dark foot (POLISH: on the side walls it now reaches the passages' edges, z 8; in the north it stops at the door's posts)
		blk(-33.9, 1.2, -45.8, 48.2, 2.4, 0.6, DARK) blk(33.9, 1.2, -45.8, 48.2, 2.4, 0.6, DARK) blk(0, 1.2, 45.8, 116, 2.4, 0.6, DARK)
		for _, sd in ipairs({ -1, 1 }) do blk(sd * 57.8, 1.2, -27, 0.6, 2.4, 38, DARK) blk(sd * 57.8, 1.2, 27, 0.6, 2.4, 38, DARK) end
		-- POLISH: the moulding runs under the windows' sills (at 18.6 it crossed every window), on all four walls, stopping at the doors
		-- and the passages; the banners hang from it
		blk(-33.9, 17, -45.6, 48.2, 0.8, 0.8, STONE) blk(33.9, 17, -45.6, 48.2, 0.8, 0.8, STONE)
		blk(-33.55, 17, 45.6, 48.9, 0.8, 0.8, STONE) blk(33.55, 17, 45.6, 48.9, 0.8, 0.8, STONE)
		for _, sd in ipairs({ -1, 1 }) do blk(sd * 57.6, 17, -27, 0.8, 0.8, 38, STONE) blk(sd * 57.6, 17, 27, 0.8, 0.8, 38, STONE) end
		-- windows high up, between the pilasters (HALLSHARED: the title hall's; POLISH: their frames against the wall, 0.3 off it before)
		for _, x in ipairs({ -48, -32, -16, 16, 32, 48 }) do window(x, 46, 0, 1, 23, 7, 10, true, true) window(x, -46, 0, -1, 23, 7, 10, true, true) end
		for _, z in ipairs({ -32, 32 }) do window(-58, z, -1, 0, 23, 7, 10, true, true) window(58, z, 1, 0, 23, 7, 10, true, true) end
		-- the great doors of the castle, shut: heroes are already inside (POLISH: leaves, posts and lintel against the wall, 0.1 off it)
		blk(0, 9, 45.5, 15, 18, 1, DWOOD, { k = 60 }) blk(0, 9, 45, 0.4, 18, 0.4, IRON)
		for _, y in ipairs({ 3, 9, 15 }) do blk(0, y, 44.9, 15, 0.6, 0.3, IRON) end
		blk(-2, 9, 44.7, 0.6, 0.6, 0.6, GOLD) blk(2, 9, 44.7, 0.6, 0.6, 0.6, GOLD)
		blk(0, 19, 45.3, 17, 2, 1.4, STONE) blk(-8.3, 9.5, 45.25, 1.6, 19, 1.5, STONE) blk(8.3, 9.5, 45.25, 1.6, 19, 1.5, STONE)
		-- POLISH: the kingdom's banner over each door, between the windows
		banner(0, 24.6, 45.8, 0, 6, 9, 10)
		-- the ceiling: planks on beams; iron chandeliers with candles hang from it
		blk(0, H + 0.75, 0, 120, 1.5, 96, DWOOD, { k = 60, shadow = false })
		for _, x in ipairs({ -56, -40, -24, -8, 8, 24, 40, 56 }) do blk(x, H - 0.8, 0, 1.6, 1.6, 92, WOOD, { k = 61, shadow = false }) end
		for _, z in ipairs({ -40, -24, 0, 24, 40 }) do blk(0, H - 2.2, z, 116, 1.2, 1.2, WOOD, { k = 61, shadow = false }) end
		for _, c in ipairs({ { -24, -24 }, { 24, -24 }, { -24, 24 }, { 24, 24 }, { 0, 0 } }) do
			local x, z = c[1], c[2]
			blk(x, H - 3.5, z, 0.3, 7, 0.3, IRON, { shadow = false }) -- (POLISH: the chain reaches the ceiling; it stopped a stud short)
			blk(x, H - 7, z, 6, 0.4, 6, IRON, { shadow = false }) blk(x, H - 7, z, 4.6, 0.6, 4.6, rgb(40, 34, 30), { shadow = false })
			for _, o in ipairs({ { -2.7, 0 }, { 2.7, 0 }, { 0, -2.7 }, { 0, 2.7 } }) do
				blk(x + o[1], H - 6.3, z + o[2], 0.4, 1, 0.4, WHITE, { shadow = false })
				blk(x + o[1], H - 5.6, z + o[2], 0.3, 0.4, 0.3, FLAME, NEON)
			end
			local lp = blk(x, H - 7.5, z, 1, 1, 1, WARM, { a = 1, name = "Chandelier" })
			light(lp, rgb(255, 196, 130), 44, 0.9)
		end
	end)
	-- THRONEROOM (INDOOR): the King's hall in the keep, behind the north door: pillars of stone, a red carpet up to his dais, stained
	-- windows, banners behind the throne, two chandeliers, a ceiling higher than the great hall's
	chunk("ThroneRoom", function()
		-- HALLSHARED (the King: "fais en sorte que la salle du trone soit exactement pareille que la cinematique"): the title's hall itself,
		-- built by the same code (NaranxiaHallBuild) at the yard's scale (4.68 studs a tile), its open side on the north door
		local okH, HALL = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaHallBuild", 10)) end)
		if okH and HALL then
			local hf = Instance.new("Folder"); hf.Name = "Hall"; hf.Parent = cur
			pcall(HALL.build, hf, LOBBY + Vector3.new(0, 0, -93.8), 4.68)
			for _, p in ipairs(hf:GetDescendants()) do if p:IsA("BasePart") then count = count + 1 end end
		end
		-- the yard's north wall goes up to the hall's ceiling over its open side, the night outside never seen
		blk(0, 36.75, -47, 96, 13.5, 2, STONE2)
		-- the door: posts and a lintel of polished stone, the kingdom's colours over it
		-- POLISH: the posts frame the opening (their inner faces 0.2 inside it, not in the plane of the wall's ends), the lintel's underside
		-- under the wall's (they shared a plane), both 0.4 proud of the wall on each side; the kingdom's banner over the door
		blk(-8.8, 8.8, -47, 2, 17.6, 2.8, STONE, { k = 85 }) blk(8.8, 8.8, -47, 2, 17.6, 2.8, STONE, { k = 85 }) blk(0, 18.6, -47, 19.6, 2, 2.8, STONE, { k = 85 })
		blk(0, 18.6, -45.45, 6, 1.4, 0.3, GOLD) blk(0, 18.6, -48.55, 6, 1.4, 0.3, GOLD)
		banner(0, 24.6, -45.8, math.pi, 6, 9, 10)
		brazier(-11.5, -42) brazier(11.5, -42) -- (POLISH: a little closer to the door, their flames clear of the banners at x -16 / 16)
	end)
	if VR and not INDOOR then
		chunk("FortNorth", function() for _, x in ipairs({ -56, -40, -24, -8, 8, 24, 40, 56 }) do piece("wall:1", x, -54, 0) end end)
		chunk("FortWest", function() for _, z in ipairs({ -40, -24, 24, 40 }) do piece("wall:1", -66, z, 1) end piece("gate2:1", -66, 0, 1) end) -- ROOMS: a gate to the west rooms
		chunk("FortSouth", function()
			for _, x in ipairs({ -56, -40, -24, 24, 40, 56 }) do piece("wall:1", x, 54, 2) end
			piece("gate2:1", 0, 54, 2)
		end)
		chunk("FortEast", function() for _, z in ipairs({ -40, -24, 24, 40 }) do piece("wall:1", 66, z, 3) end piece("gate2:1", 66, 0, 3) end) -- ROOMS: a gate to the east rooms
		chunk("FortTowersNorth", function() piece("tower1:1", -66, -54, 0) piece("tower1:1", 66, -54, 3) end)
		chunk("FortTowersSouth", function() piece("tower1:1", -66, 54, 1) piece("tower1:1", 66, 54, 2) end)
		if VR.has("keep:1") then chunk("FortKeep", function() piece("keep:1", 0, -80, 2) end) end
	end
	if not VR and not INDOOR then chunk("Towers", function()
		for _, c in ipairs({ { -60, -48 }, { 60, -48 }, { -60, 48 }, { 60, 48 } }) do
			local x, z = c[1], c[2]
			local ix, iz = x < 0 and 1 or -1, z < 0 and 1 or -1
			g(x, z, 14, 28, 14, STONE, 0, SOLID)
			g(x, z, 16, 2, 16, STONE2, 28)
			g(x, z, 15, 3, 15, BLUE, 30)
			g(x, z, 10, 3, 10, DBLUE, 33)
			g(x, z, 5, 3, 5, BLUE, 36)
			g(x, z, 1.2, 2, 1.2, GOLD, 39)
			-- a lit window on each side that looks into the yard
			blk(x + ix * 7.05, 20, z, 0.3, 3.6, 2, WARM, NEON)
			blk(x, 20, z + iz * 7.05, 2, 3.6, 0.3, WARM, NEON)
			g(x, z, 0.4, 7, 0.4, DWOOD, 41)
			local f = raw(CFrame.new(x + 2.2, 46.4, z), 4, 2.6, 0.15, BLUE, { shadow = false })
			cloth(f, Enum.NormalId.Front, 2, GOLD, WHITE)
			cloth(f, Enum.NormalId.Back, 2, GOLD, WHITE)
		end
	end) end
	if not VR and not INDOOR then chunk("Gate", function()
		g(-8, 45.3, 2, 13, 1.4, DARK) g(8, 45.3, 2, 13, 1.4, DARK)
		blk(0, 13.7, 45.3, 18, 1.4, 1.4, DARK)
		g(-3.5, 46.6, 6.9, 13, 0.8, DWOOD) g(3.5, 46.6, 6.9, 13, 0.8, DWOOD)
		for _, s in ipairs({ -1, 1 }) do
			blk(s * 3.5, 3.5, 46.1, 6.6, 0.8, 0.3, IRON)
			blk(s * 3.5, 9.5, 46.1, 6.6, 0.8, 0.3, IRON)
			blk(s * 0.9, 6.5, 46.05, 0.6, 1.2, 0.4, GOLD)
		end
		for i = -2, 2 do blk(i * 2.6, 12.5, 46.3, 0.6, 1.4, 0.6, IRON) end
		-- the kingdom's colours over the gate: a square of blue and gold (a pattern, like its banners)
		blk(0, 16, 45.85, 4, 3.4, 0.3, BLUE)
		blk(0, 16, 45.7, 1.4, 3.4, 0.3, GOLD)
	end) end
	chunk("Banners", function()
		-- POLISH: every banner of the hall under a window, hung from the moulding (one each side of the hall's middle, the same pattern
		-- on both: before, the north pair hung over the door's posts and the south pair sank into the pilasters at x -24 / 24)
		-- north wall (they face south) and south wall (they face north)
		for _, x in ipairs({ -16, 16 }) do banner(x, 11.05, -45.8, math.pi, 5, 10, 4) banner(x, 11.05, 45.8, 0, 5, 10, 5) end
		for _, x in ipairs({ -32, 32 }) do banner(x, 11.05, -45.8, math.pi, 5, 10, 1) banner(x, 11.05, 45.8, 0, 5, 10, 3) end
		-- west wall (they face east) and east wall (they face west); the gates to the rooms stand at z 0
		for _, z in ipairs({ -32, 32 }) do banner(-57.8, 11.05, z, -math.pi / 2, 5, 10, 7) banner(57.8, 11.05, z, math.pi / 2, 5, 10, 7) end
	end)
	chunk("Torches", function()
		-- POLISH: each torch on a pilaster's face, its bracket against it (the brackets pointed away from the walls: d points into the hall),
		-- the same four on the north and south walls, two on each side wall (on the far pilasters, z -40 / 40: clear of the stalls' roofs)
		for _, x in ipairs({ -24, 24 }) do torch(x, 8, -44.1, 0, 1, true) torch(x, 8, 44.1, 0, -1, true) end
		for _, x in ipairs({ -40, 40 }) do torch(x, 8, -44.1, 0, 1, false) torch(x, 8, 44.1, 0, -1, false) end
		for _, z in ipairs({ -40, 40 }) do torch(-56.1, 8, z, 1, 0, false) torch(56.1, 8, z, -1, 0, false) end
		brazier(-19, 37.5) brazier(19, 37.5)
		-- the warm light of the evening sun over the yard
		for _, c in ipairs({ { -28, -18 }, { 26, 14 }, { -22, 26 } }) do
			local p = blk(c[1], 30, c[2], 1, 1, 1, WARM, { a = 1, name = "EveningLight" })
			light(p, rgb(255, 188, 118), 60, 0.55)
		end
	end)
	chunk("Throne", function()
		-- THRONEYARD (the King: "que la cinematique et le build soient meilleurs, et les implementer dans le lobby"): the King's dais
		-- beside the portal carries the throne of the title's hall (NaranxiaTitleScene HALLPLUS), block for block at the yard's scale (one
		-- tile of the hall = 4.68 studs: the yard's units are 1.17 times the hall's), turned the way he looks
		do
			local face = math.pi -- INDOOR: in the throne room, facing the door
			local F = CFrame.new(0, 1.2, -86) * CFrame.Angles(0, face, 0)
			local k = 4.68
			-- a box of the hall's own coordinates (x across, y up from the dais, z: the hall's, the throne's back at -7.25, the King at -6.1)
			local function tb(x0, y0, z0, x1, y1, z1, col, o)
				local cx, cy, cz = (x0 + x1) / 2 * k, ((y0 + y1) / 2 - 1) * k, -((z0 + z1) / 2 + 6.1) * k
				return raw(F * CFrame.new(cx, cy, cz), math.abs(x1 - x0) * k, math.abs(y1 - y0) * k, math.abs(z1 - z0) * k, col, o)
			end
			local DIRON, RUBY, SAPH = rgb(46, 48, 56), rgb(200, 40, 50), rgb(70, 140, 255)
			-- the dais, wider now, turned with him; a red carpet down its front
			gy(0, -86, 15, 0.6, 15, STONE2, 0, face, { k = 85 }) gy(0, -86, 12, 0.6, 12, STONE, 0.6, face, { k = 85 })
			tb(-1.1, 1, -5.3, 1.1, 1.02, -3.95, RED, { k = 69 })
			-- the throne: gold base, red seat, gold arms, tall gold back with its blue panel and red velvet, the crest, finials and stones
			tb(-1, 1, -7, 1, 1.5, -5.5, GOLD, { k = 74 })
			tb(-0.75, 1.5, -6.9, 0.75, 1.75, -5.6, RED, { k = 69 })
			tb(-1, 1.5, -7, -0.75, 2.25, -5.5, GOLD, { k = 74 }) tb(0.75, 1.5, -7, 1, 2.25, -5.5, GOLD, { k = 74 })
			tb(-1, 1.5, -7.25, 1, 4.25, -6.9, GOLD, { k = 74 })
			tb(-0.75, 1.75, -6.95, 0.75, 4, -6.85, BLUE, { k = 69 })
			tb(-0.6, 2.1, -6.86, 0.6, 3.8, -6.8, RED, { k = 69 })
			tb(-0.5, 4.25, -7.25, 0.5, 4.75, -6.9, GOLD, { k = 74 }) tb(-0.25, 4.75, -7.25, 0.25, 5, -6.9, GOLD, { k = 74 })
			tb(-0.07, 4.43, -6.9, 0.07, 4.57, -6.82, SAPH, NEON)
			for _, x in ipairs({ -1, 1 }) do
				tb(x - 0.18, 4.25, -7.25, x + 0.18, 4.6, -6.9, GOLD, { k = 74 })
				tb(x - 0.1, 4.6, -7.15, x + 0.1, 4.8, -7.0, GOLD, { k = 74 })
				tb(x - 0.16, 2.25, -5.66, x + 0.16, 2.45, -5.4, GOLD, { k = 74 })
				tb(x - 0.06, 2.45, -5.59, x + 0.06, 2.57, -5.47, RUBY, NEON)
			end
			for _, y in ipairs({ 2.4, 3.0, 3.6 }) do
				for _, x in ipairs({ -0.45, 0.45 }) do tb(x - 0.05, y - 0.05, -6.81, x + 0.05, y + 0.05, -6.75, GOLD) end
			end
			tb(-0.5, 1, -5.3, 0.5, 1.24, -4.8, GOLD, { k = 74 }) tb(-0.45, 1.24, -5.25, 0.45, 1.36, -4.85, RED, { k = 69 })
			-- the two iron candelabra beside the throne, three candles each and a warm light
			for _, sd in ipairs({ -1, 1 }) do
				local x, z = sd * 1.55, -6.55
				tb(x - 0.25, 1, z - 0.25, x + 0.25, 1.1, z + 0.25, DIRON, { k = 74 })
				tb(x - 0.06, 1.1, z - 0.06, x + 0.06, 3, z + 0.06, IRON, { k = 74 })
				tb(x - 0.35, 3, z - 0.06, x + 0.35, 3.08, z + 0.06, IRON, { k = 74 })
				for _, o in ipairs({ -0.3, 0, 0.3 }) do
					local h = (o == 0) and 3.45 or 3.3
					tb(x + o - 0.05, 3.08, z - 0.05, x + o + 0.05, h, z + 0.05, WHITE)
					local fl = tb(x + o - 0.035, h, z - 0.035, x + o + 0.035, h + 0.1, z + 0.035, FLAME, NEON)
					if o == 0 then light(fl, rgb(255, 170, 90), 16, 0.9) end
				end
			end
		end
		-- (INDOOR: the old seat against the north wall made way for the throne room's door)
		npc(-7.5, -37.5, math.pi, { y0 = 1, legs = IRON, shirt = BLUE, tabard = GOLD, helm = SILVER, spear = true, shield = true })
		npc(7.5, -37.5, math.pi, { y0 = 1, legs = IRON, shirt = BLUE, tabard = GOLD, helm = SILVER, spear = true, shield = true })
	end)
	-- DAILY (100 players' wishes: "no reason to come back"): the King's chest beside the portal, across from his dais; opened once a
	-- day (NaranxiaWelcome on each machine, op "daily" on the server); the part named DailyChest is where it is
	chunk("DailyChest", function()
		local X, Z = 30.4, -84.5 -- HALLSHARED: in the throne room, right of the hall's steps, its latch to the doors (POLISH: at z -88 its
		-- foot ran into the court's bench, x 32.3 to 36.9, z -98.5 to -89.1)
		g(X, Z, 7, 0.6, 7, STONE2, 0, { k = 85 }) g(X, Z, 5, 0.6, 5, STONE, 0.6, { k = 85 })
		g(X, Z, 3.6, 2, 2.6, WOOD, 1.2, { k = 60 })                         -- the chest's body of planks
		g(X, Z, 3.7, 0.9, 2.7, DWOOD, 3.2, { k = 60 })                      -- its lid
		g(X, Z, 3.8, 0.25, 2.8, DWOOD, 2.95)                                -- the seam under the lid
		blk(X, 3.2, Z + 1.4, 0.6, 0.9, 0.2, IRON)                           -- the latch
		for _, cx in ipairs({ -1.8, 1.8 }) do for _, cz in ipairs({ -1.3, 1.3 }) do blk(X + cx, 2.6, Z + cz, 0.3, 2.9, 0.3, GOLD) end end
		local p = blk(X, 2.6, Z, 4, 3, 3, GOLD, { a = 1, name = "DailyChest" })
		p:SetAttribute("DailyChest", true)
	end)
	-- GATEPLAQUES (100 players' wishes: "I did not know there were rooms"): over each side gate, on the yard's face, a plaque names
	-- the two rooms behind it (the gate's front is at 48 studs from the middle, its arch opens 16 studs up)
	chunk("GatePlaques", function()
		for _, sd in ipairs({ -1, 1 }) do
			local x = sd * 57.75 -- INDOOR: on the inner wall's lintel over the passage (POLISH: against it, 0.05 off before)
			blk(x, 21.6, 0, 0.5, 4.4, 17, DWOOD, { k = 61 })
			local b = blk(x - sd * 0.3, 21.6, 0, 0.2, 3.6, 16.2, rgb(36, 28, 22))
			blk(x - sd * 0.32, 19.6, 0, 0.25, 0.3, 17, GOLD) blk(x - sd * 0.32, 23.6, 0, 0.25, 0.3, 17, GOLD)
			local sg = Instance.new("SurfaceGui")
			sg.Face = (sd < 0) and Enum.NormalId.Right or Enum.NormalId.Left
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 30; sg.LightInfluence = 0.3
			local t = Instance.new("TextLabel")
			t.Size = UDim2.new(1, 0, 0.62, 0); t.BackgroundTransparency = 1; t.Font = Enum.Font.Arcade; t.TextScaled = true
			t.TextColor3 = Color3.fromRGB(255, 214, 110); t.Text = (sd < 0) and "ARMOURY  -  WARDROBE" or "SKILL WHEEL  -  PASS"
			t.Parent = sg
			local u = Instance.new("TextLabel")
			u.Position = UDim2.new(0, 0, 0.62, 0); u.Size = UDim2.new(1, 0, 0.32, 0); u.BackgroundTransparency = 1; u.Font = Enum.Font.GothamBold
			u.TextScaled = true; u.TextColor3 = WHITE; u.Text = "the rooms behind this gate"
			u.Parent = sg
			sg.Parent = b
		end
	end)
	-- HEROBOARD (100 players' wishes: "show who is the best, in the yard"): a notice board of planks on two posts under a little roof,
	-- in the yard's west half, its face to the arrivals; NaranxiaWelcome writes on it (the part HeroBoard, face Back = +Z)
	chunk("HeroBoard", function()
		local x, z = -28, -6
		for _, sx in ipairs({ -6.2, 6.2 }) do g(x + sx, z, 0.8, 9.3, 0.8, DWOOD, 0, { k = 61 }) end -- (POLISH: up to the roof, 0.3 short)
		blk(x, 5.6, z, 12.4, 7.4, 0.5, WOOD, { k = 60 })
		local b = blk(x, 5.6, z + 0.3, 11.6, 6.6, 0.1, rgb(36, 28, 22), { name = "HeroBoard" })
		b:SetAttribute("HeroBoard", true)
		blk(x, 9.6, z, 14, 0.6, 2.4, DWOOD, { k = 61 }) blk(x, 10.2, z, 12, 0.6, 1.6, BLUE)
		blk(x, 1.9, z + 0.35, 12.4, 0.4, 0.3, GOLD)
	end)
	chunk("Armoury", function()
		local z = -14
		-- the forge against the wall, its mouth aglow, its chimney
		g(-55, z - 3.5, 5, 5, 6, STONE2) g(-55, z - 3.5, 3, 9, 3, DARK, 5) g(-55, z - 3.5, 4, 1, 4, STONE, 14)
		local mouth = blk(-52.4, 2.2, z - 3.5, 0.4, 2.4, 3.4, rgb(255, 130, 40), NEON)
		fire(mouth, 4, 4)
		light(mouth, rgb(255, 140, 60), 30, 2)
		g(-52, z - 3.5, 1.2, 0.5, 4.4, DARK)
		-- the anvil on its block, a hammer on it
		g(-48.5, z + 0.5, 2.2, 1.6, 2.2, DWOOD) g(-48.5, z + 0.5, 1.4, 0.8, 1.6, IRON, 1.6) g(-48.5, z + 0.5, 3.6, 1, 1.8, IRON, 2.4)
		g(-49, z + 0.5, 0.3, 0.3, 2.4, DWOOD, 3.4) g(-49, z + 1.5, 1, 0.8, 0.8, SILVER, 3.4)
		-- the rack of weapons on the wall: sword, axe, spear, a shield over them
		g(-57, z + 2.5, 0.5, 6.5, 0.5, DWOOD) g(-57, z + 7, 0.5, 6.5, 0.5, DWOOD)
		blk(-57, 2.2, z + 4.75, 0.4, 0.4, 5, DWOOD) blk(-57, 5.4, z + 4.75, 0.4, 0.4, 5, DWOOD)
		blk(-56.6, 4.4, z + 3.4, 0.2, 4.6, 0.6, SILVER) blk(-56.6, 2.4, z + 3.4, 0.3, 0.4, 1.6, GOLD)
		blk(-56.6, 3.6, z + 4.8, 0.25, 5.6, 0.35, DWOOD) blk(-56.6, 5.6, z + 5.3, 0.3, 1.6, 1.2, SILVER)
		blk(-56.6, 4.2, z + 6.2, 0.25, 7.6, 0.3, WOOD) blk(-56.6, 8.4, z + 6.2, 0.3, 1.2, 0.6, SILVER)
		blk(-57.6, 9.6, z - 0.2, 0.3, 3, 2.6, BLUE) blk(-57.4, 9.6, z - 0.2, 0.3, 1, 1, GOLD)
		-- the quenching trough and a pile of iron
		g(-53.5, z + 5.6, 4, 1.4, 2, DWOOD) g(-53.5, z + 5.6, 3.4, 0.2, 1.4, WATER, 1.3)
		g(-50.5, z - 6.2, 2, 0.6, 1.2, IRON) g(-50.2, z - 6, 1.6, 0.6, 1, SILVER, 0.6)
		npc(-51, z + 0.5, -math.pi / 2, { legs = DWOOD, shirt = rgb(150, 60, 50), arms = SKIN, tabard = rgb(70, 60, 54), hair = DWOOD, hammer = true })
	end)
	chunk("SkillWheel", function()
		local x, z = 52, -14
		g(x, z, 9.4, 0.42, 9.4, DARK) g(x, z, 7, 0.48, 7, rgb(74, 110, 96))
		-- a circle of standing stones, a rune alight in each
		local RC = { rgb(238, 122, 82), rgb(111, 207, 120), rgb(111, 164, 244) }
		for i = 0, 7 do
			local a = i * math.pi / 4 + math.pi / 8
			local px, pz = x + math.cos(a) * 5, z + math.sin(a) * 5.6
			local h = 4.2 + (i % 3) * 0.9
			gy(px, pz, 1.8, h, 1.3, (i % 2 == 0) and STONE2 or DARK, 0, -a + math.pi / 2)
			raw(CFrame.new(px - math.cos(a) * 0.7, h * 0.62, pz - math.sin(a) * 0.78) * CFrame.Angles(0, -a + math.pi / 2, 0), 0.8, 0.8, 0.2, RC[i % 3 + 1], NEON)
		end
		g(x, z, 2.6, 1.6, 2.6, STONE) g(x, z, 2, 0.5, 2, DARK, 1.6)
		-- the crystal and its three runes float and turn (the client turns the model around its pivot)
		local fl = Instance.new("Model")
		fl.Name = "WheelCrystal"
		fl:SetAttribute("Spin", 0.7)
		fl:SetAttribute("Axis", "Y")
		fl:SetAttribute("Bob", 0.5)
		local keep = cur
		cur = fl
		blk(x, 5.2, z, 0.4, 0.4, 0.4, WHITE, { a = 1, name = "Pivot" })
		local cr = raw(CFrame.new(x, 5.2, z) * CFrame.Angles(math.rad(45), 0, math.rad(45)), 2, 2, 2, rgb(140, 255, 214), { neon = true, a = 0.15 })
		light(cr, rgb(130, 255, 200), 30, 1.6)
		motes(cr, rgb(170, 255, 220), 6, 0.6, 1.5, 2)
		for i = 0, 2 do
			local a = i * math.pi * 2 / 3
			blk(x + math.cos(a) * 3.2, 4.6 + i * 0.5, z + math.sin(a) * 3.2, 0.9, 0.9, 0.9, RC[i + 1], NEON)
		end
		cur = keep
		fl.Parent = L
	end)
	chunk("Wardrobe", function()
		local z = 16
		-- the mannequin in the kingdom's tunic and a red cape, on its stand
		g(-52, z, 2.4, 0.4, 2.4, DWOOD) g(-52, z, 0.5, 1.6, 0.5, DWOOD, 0.4)
		npc(-52, z, -math.pi / 2, { y0 = 1.2, legs = WOOD, shirt = BLUE, arms = WOOD, tabard = GOLD, prop = true })
		blk(-52.7, 5.2, z, 0.2, 4.6, 2.4, RED)
		-- the mirror on the wall
		blk(-57.6, 6, z - 4.5, 0.5, 9, 5, GOLD) blk(-57.3, 6, z - 4.5, 0.2, 8, 4, rgb(190, 226, 240), { mat = Enum.Material.Glass })
		-- cloth on a rail
		g(-56, z + 2.5, 0.5, 7, 0.5, DWOOD) g(-56, z + 6.8, 0.5, 7, 0.5, DWOOD) blk(-56, 6.8, z + 4.65, 0.4, 0.4, 4.8, DWOOD)
		local CL = { RED, rgb(96, 180, 100), rgb(170, 100, 230), GOLD }
		for i = 1, 4 do blk(-56, 4.6 - (i % 2) * 0.4, z + 2.4 + i * 0.9, 1.8, 4 - (i % 2) * 0.8, 0.5, CL[i]) end
		-- a table of rolled cloth, a helmet on a post
		g(-49, z + 5.6, 4.6, 0.4, 2.4, WOOD, 2.2) g(-50.8, z + 5.6, 0.5, 2.2, 2, DWOOD) g(-47.2, z + 5.6, 0.5, 2.2, 2, DWOOD)
		g(-50.2, z + 5.6, 1, 1, 2.2, rgb(96, 180, 100), 2.6) g(-49, z + 5.6, 1, 1, 2.2, rgb(240, 150, 190), 2.6) g(-47.8, z + 5.6, 1, 1, 2.2, rgb(250, 214, 90), 2.6)
		g(-49, z - 5.8, 0.5, 4.4, 0.5, DWOOD) g(-49, z - 5.8, 2, 1.6, 2, SILVER, 4.4) g(-49, z - 5.8, 0.5, 1, 0.5, RED, 6)
	end)
	chunk("Pass", function()
		local x, z = 53, 16
		-- the open chest full of gold
		g(x, z, 3.6, 2.6, 5.4, WOOD) g(x - 1.85, z, 0.2, 2.8, 0.8, GOLD) g(x - 1.9, z, 0.3, 0.9, 0.9, GOLD, 1.4)
		g(x, z - 2.2, 3.8, 2.8, 0.5, IRON) g(x, z + 2.2, 3.8, 2.8, 0.5, IRON)
		raw(CFrame.new(x + 2.2, 3.6, z) * CFrame.Angles(0, 0, math.rad(-62)), 3.6, 1, 5.4, DWOOD)
		local gold = g(x, z, 3, 0.7, 4.8, GOLD, 2.4, NEON)
		light(gold, rgb(255, 214, 110), 26, 1.6)
		motes(gold, rgb(255, 232, 150), 5, 0.5, 2, 1.6)
		blk(x - 0.4, 3.4, z - 1, 0.7, 0.7, 0.7, rgb(240, 70, 70), NEON) blk(x + 0.3, 3.4, z + 1.2, 0.7, 0.7, 0.7, rgb(90, 160, 255), NEON)
		-- coins on the ground, piles of them, sacks
		for i = 1, 6 do gy(x - 3.4 - rnd() * 3, z - 4.6 + i * 1.5 + rnd(), 0.9, 0.2, 0.9, GOLD, 0.36, rnd() * 3) end
		for i = 1, 3 do g(x - 2.2 + i * 0.2, z - 5.4 - i * 0.1, 1, 0.5 + i * 0.5, 1, GOLD, 0.36) end
		g(x + 2, z - 5.4, 2, 2.2, 2, rgb(196, 168, 120), 0.36) g(x + 2, z - 5.4, 1, 0.6, 1, DWOOD, 2.56)
		g(x + 2.4, z + 5.4, 1.8, 1.8, 1.8, rgb(196, 168, 120), 0.36) g(x + 2.4, z + 5.4, 0.9, 0.5, 0.9, DWOOD, 2.16)
		-- the season's banner on its own pole
		g(x + 3.6, z + 3.6, 0.6, 15, 0.6, DWOOD)
		banner(x + 3.4, 10.2, z, math.pi / 2, 4.6, 9, 6)
	end)
	chunk("NorthYard", function()
		-- the training corner: two straw dummies, a target, bales of hay, a barrel of arrows
		for _, c in ipairs({ { -38, -40 }, { -30, -41.5 } }) do
			g(c[1], c[2], 2.2, 0.5, 2.2, DWOOD) g(c[1], c[2], 0.7, 5.6, 0.7, DWOOD, 0.5)
			g(c[1], c[2], 2.4, 3, 1.5, HAY, 2.6) blk(c[1], 4.9, c[2], 5, 0.7, 0.7, DWOOD) g(c[1], c[2], 1.7, 1.7, 1.7, HAY, 5.8)
		end
		blk(-48.5, 4, -44, 4.4, 4.4, 0.5, WHITE) blk(-48.5, 4, -43.7, 3, 3, 0.2, RED) blk(-48.5, 4, -43.55, 1.2, 1.2, 0.2, GOLD)
		raw(CFrame.new(-50, 1.2, -44.3) * CFrame.Angles(0, 0, math.rad(8)), 0.4, 3, 0.4, DWOOD) raw(CFrame.new(-47, 1.2, -44.3) * CFrame.Angles(0, 0, math.rad(-8)), 0.4, 3, 0.4, DWOOD)
		hay(-54, -37, 0.3) hay(-53.5, -41.5, 1.4) hay(-54, -38.6, 0.2, 2.4)
		barrel(-43.5, -43.5)
		for i = 1, 3 do raw(CFrame.new(-43.9 + i * 0.4, 3.6, -43.5) * CFrame.Angles(0, 0, math.rad(-12 + i * 6)), 0.2, 2.2, 0.2, WOOD) end
		-- the well under its little blue roof
		g(42, -40, 6, 2.4, 6, STONE2) g(42, -40, 4.4, 0.2, 4.4, WATER, 2.3)
		g(39.4, -40, 0.6, 6, 0.6, DWOOD, 2.4) g(44.6, -40, 0.6, 6, 0.6, DWOOD, 2.4)
		g(42, -40, 7.4, 0.8, 5, BLUE, 8.4) g(42, -40, 5, 0.8, 3, DBLUE, 9.2)
		blk(42, 7, -40, 5, 0.4, 0.4, DWOOD) blk(42, 5.6, -40, 0.15, 2.6, 0.15, HAY) g(42, -40, 1.2, 1.2, 1.2, WOOD, 3.4)
		barrel(49, -42) barrel(52, -41.2) crate(50.6, -37.8, 2.6, 0, 0.4)
		-- benches along the north wall
		for _, bx in ipairs({ -22, 22 }) do
			g(bx, -43.6, 7, 0.5, 2, WOOD, 1.5) g(bx - 2.8, -43.6, 0.6, 1.5, 1.8, DWOOD) g(bx + 2.8, -43.6, 0.6, 1.5, 1.8, DWOOD)
		end
	end)
	chunk("SouthYard", function()
		-- the fountain
		-- POLISH: the water under the rim (it stood over it), the column from the basin's floor up to the bowl (it floated on the water and
		-- the bowl 0.3 over it), the jet clear water, not neon
		g(40, 40, 9, 1.4, 9, STONE2) g(40, 40, 7.4, 0.2, 7.4, WATER, 1.1) g(40, 40, 1.8, 3.9, 1.8, STONE, 1.1) g(40, 40, 4, 0.7, 4, STONE2, 5)
		local sp = g(40, 40, 1, 1.4, 1, rgb(150, 210, 255), 5.7, { a = 0.45, shadow = false })
		local e = motes(sp, rgb(170, 220, 255), 14, 0.5, 5, 1)
		e.Acceleration = Vector3.new(0, -14, 0)
		-- the market stall under its striped awning, its keeper
		for _, c in ipairs({ { -47, 37.5 }, { -37, 37.5 }, { -47, 43 }, { -37, 43 } }) do g(c[1], c[2], 0.6, 7, 0.6, DWOOD) end
		g(-42, 37.8, 10, 0.5, 2.4, WOOD, 2.6)
		for i = 0, 4 do g(-46.4 + i * 2.2, 40.2, 2.2, 0.4, 6.6, (i % 2 == 0) and BLUE or WHITE, 7 + ((i == 2) and 0.2 or 0)) end
		crate(-45, 37.8, 1.6, 3.1) g(-45, 37.8, 1.2, 0.5, 1.2, RED, 4.5)
		crate(-42, 37.8, 1.6, 3.1) g(-42, 37.8, 1.2, 0.5, 1.2, rgb(120, 190, 80), 4.5)
		crate(-39, 37.8, 1.6, 3.1) g(-39, 37.8, 1.2, 0.5, 1.2, rgb(250, 190, 70), 4.5)
		npc(-42, 41, 0, { legs = DWOOD, shirt = rgb(120, 160, 90), arms = SKIN, hat = HAY })
		-- barrels, crates, the hay cart, the board of the heroes
		barrel(-30, 43) barrel(-27.2, 43.6) crate(-29, 39.4, 3, 0, 0.3) crate(-29.2, 39.6, 2, 3, 0.9) -- (POLISH: crates off the barrels)
		g(27, 42, 7, 0.8, 4, WOOD, 1.6) g(27, 40.1, 7, 1.4, 0.3, DWOOD, 2.4) g(27, 43.9, 7, 1.4, 0.3, DWOOD, 2.4) g(27, 42, 6, 1.6, 3.2, HAY, 2.4)
		-- POLISH: the wheels on the floor under the cart's middle (0.1 over it, at one end), the shafts down to the floor (they ended in the air)
		g(26.5, 39.7, 2.6, 2.6, 0.5, DWOOD, 0) g(26.5, 44.3, 2.6, 2.6, 0.5, DWOOD, 0)
		raw(CFrame.new(31.85, 1.1, 40.6) * CFrame.Angles(0, 0, math.rad(-27.5)), 4, 0.3, 0.3, DWOOD) raw(CFrame.new(31.85, 1.1, 43.4) * CFrame.Angles(0, 0, math.rad(-27.5)), 4, 0.3, 0.3, DWOOD)
		hay(20, 43, 0.2)
		-- (POLISH: the little "heroes wanted" board went: the hall's heroes' board says it, and it stood before the banner at x -16)
		npc(-11, 43, 0, { legs = IRON, shirt = BLUE, tabard = GOLD, helm = SILVER, spear = true, shield = true })
		npc(11, 43, 0, { legs = IRON, shirt = BLUE, tabard = GOLD, helm = SILVER, spear = true, shield = true })
	end)
	chunk("Green", function()
		-- lawns in the corners and along the side walls, grass and flowers on them, bushes, two trees, ivy on the walls
		local LAWNS = { { -44, -40, 26, 11 }, { 44, -40, 26, 11 }, { -44, 40.5, 26, 10 }, { 44, 40.5, 26, 10 } } -- (the passages to the rooms run at z 0)
		for i, l in ipairs(LAWNS) do
			g(l[1], l[2], l[3], 0.14, l[4], (i % 2 == 0) and GRASS or GRASS2)
			for k = 1, 5 do
				local px, pz = l[1] + (rnd() - 0.5) * (l[3] - 2), l[2] + (rnd() - 0.5) * (l[4] - 2)
				if k <= 2 then flower(px, pz, 0.14) else tuft(px, pz, 0.14) end
			end
		end
		-- tufts between the flags of the yard, flowers along the carpet's far ends
		-- (VIEW5000: no tufts on the flagstones of the yard: they read as green blocks dropped on the stone)
		for i = 1, 6 do flower(-47 + rnd() * 4, -30 + i * 10 + rnd() * 3) flower(47 - rnd() * 4, -32 + i * 10 + rnd() * 3) end
		for _, c in ipairs({ { -30, -43.5 }, { 30, -43.5 }, { 33, 43.5 }, { -22, 43.8 } }) do
			g(c[1], c[2], 3 + rnd(), 2 + rnd() * 0.8, 3 + rnd(), rnd() < 0.5 and LEAF or LEAF2, 0.1)
		end
		oak(53, -30.5, 15) oak(-53.5, 28, 13)
		for i = 1, 4 do
			-- (none in the side gates' openings, z -10 to 10: ivy hung in the passage to the rooms)
			local y1, z1, h1, w1 = 4 + rnd() * 3, -40 + i * 19 + rnd() * 3, 7 + rnd() * 4, 2 + rnd()
			local y2, z2, h2, w2 = 4 + rnd() * 3, -42 + i * 19 + rnd() * 3, 7 + rnd() * 4, 2 + rnd()
			if math.abs(z1) > 10 then blk(-57.85, y1, z1, 0.2, h1, w1, LEAF) end
			if math.abs(z2) > 10 then blk(57.85, y2, z2, 0.2, h2, w2, LEAF2) end
		end
	end)
	chunk("Meadow", function()
		-- the land outside: a meadow, the road from the gate, trees close to the walls
		g(0, 0, 620, 2, 620, GRASS, -2.3, { shadow = false })
		g(0, 110, 12, 0.2, 124, rgb(176, 150, 110), -0.4, { shadow = false })
		local T = { { -78, -62 }, { -92, -30 }, { -76, -6 }, { -90, 22 }, { -78, 52 }, { -96, 70 }, { 78, -60 }, { 94, -34 }, { 76, -8 }, { 92, 20 }, { 78, 50 }, { 96, 72 },
			{ -52, -68 }, { -26, -74 }, { 0, -66 }, { 28, -76 }, { 54, -66 }, { -40, 70 }, { 40, 68 }, { -66, 86 }, { 66, 88 }, { -112, -70 }, { 112, -68 }, { 14, -92 } }
		for i, t in ipairs(T) do
			-- GAMESTYLE: the game's walls are thicker than the plain ones were and the keep stands behind the north wall
			local inFort = (math.abs(t[1]) < 134 and math.abs(t[2]) < 50) or (VR and ((math.abs(t[1]) < 86 and math.abs(t[2]) < 74) or (math.abs(t[1]) < 30 and t[2] < -60 and t[2] > -108)))
			if inFort then rnd()
			elseif i % 4 == 0 then oak(t[1], t[2], 30 + rnd() * 6, -0.3) else pine(t[1], t[2], 36 + rnd() * 12, -0.3) end
		end
	end)
	chunk("Horizon", function()
		-- hills all around, mountains behind them, clouds, and the low sun in the north-west
		for i = 0, 17 do
			local a = i * math.pi / 9 + 0.1
			local r = 172 + (i % 3) * 14
			local h = 20 + ((i * 7) % 5) * 5
			local x, z = math.cos(a) * r, math.sin(a) * r
			gy(x, z, 78, h, 40, (i % 2 == 0) and rgb(126, 160, 84) or rgb(108, 146, 80), -0.3, -a + math.pi / 2, { shadow = false })
			gy(x + math.cos(a) * 8, z + math.sin(a) * 8, 48, h * 0.5, 26, (i % 2 == 0) and rgb(140, 170, 90) or rgb(120, 156, 86), h - 0.3, -a + math.pi / 2, { shadow = false })
		end
		for i = 0, 8 do
			local a = i * math.pi * 2 / 9 + 0.5
			local h = 58 + ((i * 5) % 4) * 10
			local x, z = math.cos(a) * 236, math.sin(a) * 236
			gy(x, z, 96, h, 40, rgb(132, 122, 164), -0.3, -a + math.pi / 2, { shadow = false })
			gy(x, z, 50, h * 0.3, 30, rgb(160, 146, 186), h - 0.3, -a + math.pi / 2, { shadow = false })
		end
		for i = 0, 8 do
			local a = i * math.pi * 2 / 9 + 1.1
			local r = 120 + ((i * 3) % 4) * 26
			local x, y, z = math.cos(a) * r, 78 + ((i * 5) % 3) * 16, math.sin(a) * r
			blk(x, y, z, 46, 8, 26, rgb(255, 226, 200), { shadow = false, a = 0.06 })
			blk(x + 6, y + 6, z - 2, 26, 7, 16, rgb(255, 238, 220), { shadow = false, a = 0.06 })
		end
		blk(-150, 64, -168, 44, 44, 44, rgb(255, 214, 130), { neon = true, ball = true, name = "Sun" })
		blk(-150, 64, -168, 66, 66, 66, rgb(255, 190, 110), { neon = true, ball = true, a = 0.78, name = "SunGlow" })
	end)

	floor()
	walls()
	portal()
	stands()
	-- SOFTPOSE: the courtyard goes live piece by piece over a few frames (one parent of it all was a freeze)
	do
		local kids = L:GetChildren()
		for _, c in ipairs(kids) do c.Parent = nil end
		L.Parent = workspace
		local n = 0
		for _, c in ipairs(kids) do
			c.Parent = L
			n += 1 + #c:GetChildren()
			if n >= 60 then n = 0 pause() end
		end
	end
	M.model = L
	local function rest()
		for i = 1, #CHUNKS do
			local c = CHUNKS[i]
			local m = Instance.new("Model")
			m.Name = c[1]
			if string.sub(c[1], 1, 4) ~= "Fort" then pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end) end
			cur = m
			local ok, e = pcall(c[2])
			cur = L
			if not ok then warn("NaranxiaLobby " .. c[1] .. ": " .. tostring(e)) end
			m.Parent = L
			M.parts = count
			pause()
		end
		-- ZFIX: no two faces in one plane (NaranxiaHallBuild.zfix)
		pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaHallBuild", 10)).zfix(L) end)
		L:SetAttribute("Built", true)
	end
	M.parts = count
	if opt.sync then rest() else task.spawn(rest) end
	return L, portalL
end

return M
