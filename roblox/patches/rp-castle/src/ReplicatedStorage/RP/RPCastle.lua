-- RPCastle: the whole castle of the doc, walked on foot, sized for 200 players. Six levels stacked 24 studs apart.
-- Ground floor: the Grand Hall, a 102-stud square lobby where everyone arrives (16 spawn points), with the twelve job rooms
-- grouped around it in four wings (smiths north, crafts east, kitchens south, scholars west, the Great Stair at the end of
-- the scholars' wing). The other levels: one gallery each, rooms on both sides, starting from the Great Stair.
-- Each room opens on its gallery through an arch (no door); rooms are built like their renders (roblox/tools/RPScenes.lua),
-- grown 1.4 times in width and depth and one block taller (GROW), at fixed places: no randomness anywhere.
-- The server reads the tables (safety floors, ramps, spawns); the clients draw everything (pixel textures live there).
-- Units: px (1 px = 0.16 stud, a block is 16 px). Level frame: x east, y up, z north; the Great Stair is west of x = 0.
local C = {}
local P, B = 0.16, 16
C.P, C.B = P, B
local STEP = 150 -- px from one level to the next (24 studs)
local CD = 128 -- gallery width (20.5 studs)
local CH = 80 -- gallery height (12.8 studs)
local GAP = 32 -- wall between two rooms (a torch hangs there)
local LL, LH = 640, 128 -- the Grand Hall: 102 studs square, 20.5 studs high
local LAND, RUN = 40, 150 -- stair landing and flight length; the stair hall runs west from x = 0 to x = -(LAND + RUN + LAND)
local GROW = { w = 1.4, d = 1.4, h = 1 }
C.STEP, C.CD, C.CH, C.GROW = STEP, CD, CH, GROW
local function hx(h) return Color3.fromHex(h) end

-- every room: name and size in blocks of its render (before GROW), wall
local DATA = {
	banquet = { "Banquet Hall", 14, 10, 5, "stonebrick" }, tavern = { "Tavern", 12, 9, 5, "stonebrick" },
	market = { "Covered Market", 14, 10, 5, "stonebrick" }, chapel = { "Chapel", 12, 12, 6, "stonebrick" },
	infirmary = { "Infirmary", 12, 9, 5, "stonebrick" }, baths = { "Baths", 12, 10, 5, "stonebrick" },
	forge = { "Forge", 12, 9, 5, "stonebrick" }, armoury = { "Armoury", 12, 9, 5, "stonebrick" },
	carpentry = { "Carpentry", 12, 9, 5, "stonebrick" }, tailorshop = { "Tailor's Workshop", 12, 9, 5, "stonebrick" },
	training = { "Training Hall", 14, 10, 6, "stonebrick" },
	throne = { "Throne Room", 14, 11, 6, "stonebrick" }, antechamber = { "Antechamber", 12, 7, 5, "stonebrick" },
	gallery = { "Banner Gallery", 16, 6, 5, "stonebrick" }, council = { "Council Room", 12, 9, 5, "stonebrick" },
	ballroom = { "Ballroom", 16, 11, 6, "stonebrick" }, trophies = { "Trophy Room", 12, 9, 5, "stonebrick" },
	royal = { "Royal Apartments", 12, 10, 5, "stonebrick" }, wintergarden = { "Winter Garden", 12, 10, 6, "stonebrick" },
	library = { "Library", 12, 9, 5, "stonebrick" }, scriptorium = { "Scriptorium", 12, 9, 5, "stonebrick" },
	alchemy = { "Alchemy Lab", 11, 9, 5, "darkbrick" }, jeweler = { "Jeweller's Workshop", 10, 8, 4, "stonebrick" },
	music = { "Music Room", 12, 9, 5, "stonebrick" },
	tower = { "Bell Tower", 9, 9, 7, "stonebrick" }, magetower = { "Mage Tower", 9, 9, 7, "stonebrick" },
	archives = { "Archive Tower", 9, 9, 7, "stonebrick" }, bannertower = { "Banner Tower", 9, 9, 7, "stonebrick" },
	kitchen = { "Kitchens", 12, 9, 5, "bricks" }, bakery = { "Bakery", 10, 8, 4, "stonebrick" },
	cellar = { "Cellar", 12, 9, 4, "stonebrick" }, cistern = { "Cistern", 12, 9, 4, "stonebrick" },
	dungeon = { "Dungeon", 12, 8, 4, "darkbrick" }, crypt = { "Crypts", 12, 9, 4, "darkbrick" },
	treasury = { "Treasury", 10, 8, 4, "stonebrick" }, secret = { "Secret Passages", 12, 6, 4, "darkbrick" },
	corridor = { "Bedroom Corridor", 16, 6, 5, "stonebrick" }, bedroom = { "Bedroom", 10, 8, 5, "stonebrick" },
	salon = { "Faction Salon", 12, 9, 5, "stonebrick" },
}
local function grown(w, d, h) return math.floor(w * GROW.w + 0.5), math.floor(d * GROW.d + 0.5), h + GROW.h end

-- the six levels, bottom to top. A gallery: rooms on its left (north) and right (south) sides from its start, west to east.
-- The ground floor's first gallery is the scholars' wing; it ends in the Grand Hall, whose three other walls open on wings.
C.LEVELS = {
	{ key = "cellars", name = "Cellars", y = 20, floor = "cobble",
		left = { "cistern", "dungeon" }, right = { "treasury", "secret" } },
	{ key = "ground", name = "Ground floor", y = 44, floor = "tile", lobby = true, gname = "Scholars' wing",
		left = { "scriptorium", "music" }, right = { "crypt" },
		wings = {
			{ side = "north", name = "Smiths' wing", left = { "armoury" }, right = { "carpentry" }, finish = "forge" },
			{ side = "east", name = "Crafts wing", left = { "jeweler" }, right = { "alchemy" }, finish = "tailorshop" },
			{ side = "south", name = "Kitchens wing", left = { "bakery" }, right = { "cellar" }, finish = "kitchen" },
		} },
	{ key = "commons", name = "Commons floor", y = 68, floor = "spruce",
		left = { "tavern", "banquet", "market", "chapel" }, right = { "training", "infirmary", "baths", "library" } },
	{ key = "noble", name = "Noble floor", y = 92, floor = "checker",
		left = { "throne", "antechamber", "council", "royal" }, right = { "gallery", "ballroom", "trophies", "wintergarden" } },
	{ key = "bedrooms", name = "Bedroom floor", y = 116, floor = "oak",
		left = { "corridor", "bedroom" }, right = { "salon" } },
	{ key = "towers", name = "Towers", y = 140, floor = "cobble",
		left = { "tower", "magetower" }, right = { "archives", "bannertower" } },
}
local TOP = #C.LEVELS

C.ROOMS, C.ORDER, C.GALLERIES = {}, {}, {}
local function newRoom(key, lv, g, side)
	local d = DATA[key]
	local w, dd, h = grown(d[2], d[3], d[4])
	local r = { key = key, name = d[1], w = w, d = dd, h = h, wall = d[5], level = lv, side = side, area = g.name }
	C.ROOMS[key] = r
	C.ORDER[#C.ORDER + 1] = key
	lv.rooms[#lv.rooms + 1] = r
	return r
end
-- lay a gallery out: its frame cf (x along it, z to its left), its rooms, its length L
local function layGallery(lv, g)
	g.level = lv
	g.rows = {}
	local ends = { 0 }
	for _, side in ipairs({ "left", "right" }) do
		local x = B
		local row = {}
		for _, key in ipairs(g[side] or {}) do
			local r = newRoom(key, lv, g, side)
			local W = r.w * B
			if side == "left" then
				r.base = g.cf * CFrame.new(x * P, 0, (CD / 2 + B) * P)
			else
				r.base = g.cf * CFrame.new((x + W) * P, 0, (-CD / 2 - B) * P) * CFrame.Angles(0, math.pi, 0)
			end
			r.x0, r.x1 = x - B, x + W + B
			row[#row + 1] = r
			x = x + W + 2 * B + GAP
		end
		g.rows[side] = row
		ends[#ends + 1] = x - GAP
	end
	g.L = math.max(table.unpack(ends))
	if g.finish then
		local r = newRoom(g.finish, lv, g, "end")
		local W = r.w * B
		r.base = g.cf * CFrame.new((g.L + B) * P, 0, (W / 2) * P) * CFrame.Angles(0, math.pi / 2, 0)
	end
	C.GALLERIES[#C.GALLERIES + 1] = g
end
for li, lv in ipairs(C.LEVELS) do
	lv.index = li
	lv.base = CFrame.new(0, lv.y, 0)
	lv.rooms = {}
	local main = { name = lv.gname or (lv.name .. " gallery"), cf = lv.base, left = lv.left, right = lv.right, main = true, open = lv.lobby }
	layGallery(lv, main)
	lv.gallery = main
	if lv.lobby then
		-- the Grand Hall: inner square x 0..LL, z -LL/2..LL/2 in its own frame, west wall against the end of the scholars' wing
		lv.lobbyCF = lv.base * CFrame.new((main.L + B) * P, 0, 0)
		local where = {
			north = CFrame.new((LL / 2) * P, 0, (LL / 2 + B) * P) * CFrame.Angles(0, -math.pi / 2, 0),
			east = CFrame.new((LL + B) * P, 0, 0),
			south = CFrame.new((LL / 2) * P, 0, (-LL / 2 - B) * P) * CFrame.Angles(0, math.pi / 2, 0),
		}
		for _, wg in ipairs(lv.wings) do
			wg.cf = lv.lobbyCF * where[wg.side]
			layGallery(lv, wg)
		end
	end
end

local function at(key, x, y, z) return C.ROOMS[key].base * CFrame.new(x * P, y * P, z * P) end
C.at = at
function C.size(key) local r = C.ROOMS[key] return r.w * B, r.d * B, r.h * B end
-- where you stand when you come in: just inside the arch, looking in
function C.arrive(key)
	local W = C.size(key)
	return at(key, W / 2, 6, 26) * CFrame.Angles(0, math.pi, 0)
end
-- the Grand Hall's spawn points: a 4 x 4 grid clear of the fountain and the pillars
function C.spawns()
	local lv = C.LEVELS[2]
	local list = {}
	for _, x in ipairs({ 96, 224, 416, 544 }) do
		for _, z in ipairs({ -224, -96, 96, 224 }) do
			list[#list + 1] = lv.lobbyCF * CFrame.new(x * P, 0, z * P) * CFrame.Angles(0, -math.pi / 2, 0)
		end
	end
	return list
end
function C.spawnCF() return C.spawns()[6] end
function C.doors() return {} end -- no doors: every room opens on its gallery

-- where a point is: a room key (or nil), the level index, and the name of the place
function C.where(pos: Vector3)
	for key, room in pairs(C.ROOMS) do
		local W, D, H = C.size(key)
		local l = room.base:PointToObjectSpace(pos) / P
		if l.X > -4 and l.X < W + 4 and l.Z > -2 and l.Z < D + 4 and l.Y > -20 and l.Y < H then return key, room.level.index, room.name end
	end
	for li, lv in ipairs(C.LEVELS) do
		local l = lv.base:PointToObjectSpace(pos) / P
		if l.Y > -20 and l.Y < STEP - 20 then
			if l.X < 0 and l.X > -(2 * LAND + RUN) - B and math.abs(l.Z) < CD / 2 + B then return nil, li, "Great Stair" end
			if lv.lobbyCF then
				local q = lv.lobbyCF:PointToObjectSpace(pos) / P
				if q.X > -B and q.X < LL + B and math.abs(q.Z) < LL / 2 + B then return nil, li, "Grand Hall" end
			end
		end
	end
	for _, g in ipairs(C.GALLERIES) do
		local l = g.cf:PointToObjectSpace(pos) / P
		if l.Y > -20 and l.Y < STEP - 20 and l.X > -2 and l.X < g.L + 2 and math.abs(l.Z) < CD / 2 + 2 then return nil, g.level.index, g.name end
	end
	return nil, nil, nil
end

-- invisible floors and ramps players walk on in the galleries, the Grand Hall and the stair (the server makes them)
local function box(cf, x, y, z, w, h, d)
	return { cf = cf * CFrame.new((x + w / 2) * P, (y + h / 2) * P, (z + d / 2) * P), size = Vector3.new(w, h, d) * P }
end
local function ramp(cf, xa, ya, xb, yb, z0, z1)
	local zc = (z0 + z1) / 2
	local a, b = Vector3.new(xa, ya, zc) * P, Vector3.new(xb, yb, zc) * P
	local t = 4 * P
	return { cf = cf * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -t / 2, 0), size = Vector3.new((z1 - z0) * P, t, (b - a).Magnitude) }
end
-- stair lanes: flights up run west in the south lane, then back east in the north lane; a wall between them
local LS0, LS1, LN0, LN1 = -CD / 2, -2, 2, CD / 2
function C.walk()
	local list = {}
	for _, g in ipairs(C.GALLERIES) do list[#list + 1] = box(g.cf, -2, -32, -CD / 2, g.L + 4, 32, CD) end
	for li, lv in ipairs(C.LEVELS) do
		local cf = lv.base
		list[#list + 1] = box(cf, -LAND - 5, -32, -CD / 2, LAND + 5, 32, CD)
		if lv.lobbyCF then list[#list + 1] = box(lv.lobbyCF, -B, -32, -LL / 2 - B, LL + 2 * B, 32, LL + 2 * B) end
		if li < TOP then
			list[#list + 1] = ramp(cf, -LAND + 5, 0, -LAND - RUN + 5, STEP / 2, LS0, LS1)
			list[#list + 1] = box(cf, -2 * LAND - RUN - 5, STEP / 2 - 32, -CD / 2, LAND + 10, 32, CD)
			list[#list + 1] = ramp(cf, -LAND - RUN - 5, STEP / 2, -LAND - 5, STEP, LN0, LN1)
		end
		if li == 1 then list[#list + 1] = box(cf, -2 * LAND - RUN, -32, -CD / 2, LAND + RUN, 32, CD) end
		if li == TOP then
			list[#list + 1] = box(cf, -2 * LAND - RUN, -32, -CD / 2, LAND, 32, CD)
			list[#list + 1] = box(cf, -LAND - RUN, -32, LS0, RUN, 32, LS1 - LS0)
		end
	end
	return list
end

-- the painted people stay out; a suit of armour on a plinth is kept as a plain voxel suit
local function suit(root, cf, c)
	if not c.armor then return end
	local A = c.armor
	local function blk(w, h, d, x, y, col)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery = true, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.Size = Vector3.new(w, h, d) * P
		p.CFrame = cf * CFrame.new(x * P, y * P, 0)
		p.Color = hx(col)
		p.Parent = root
	end
	blk(8.6, 8.6, 8.6, 0, 28, A.light); blk(6, 1, 1, 0, 28, "15141a")
	blk(8.6, 12.4, 4.6, 0, 18, A.base); blk(8.8, 1.4, 4.8, 0, 14, A.dark)
	blk(4.4, 12.2, 4.4, 6.2, 18, A.base); blk(4.4, 12.2, 4.4, -6.2, 18, A.base)
	blk(4.4, 12.2, 4.4, 2.1, 6, A.dark); blk(4.4, 12.2, 4.4, -2.1, 6, A.dark)
end
-- the racks of the renders name a few weapons the lite set does not have: the nearest one stands in
local ALIAS = { sword = "longsword", axe = "battleaxe", staff = "spear", mace = "battleaxe", dagger = "longsword" }
local W3
local PEOPLE = {
	build = function(root, cf, c) if type(c) == "table" then suit(root, cf, c) end end,
	weapon = function(root, cf, kind)
		W3 = W3 or require(script.Parent:WaitForChild("RPWeapons"))
		return W3.weapon(root, cf, ALIAS[kind] or kind)
	end,
}

-- walls, floor and furniture stop the players; light, flames, banners, water and small things do not
local SOFT = { Flame = true, fire = true, WindowGlow = true, Water = true }
local function collide(root)
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") and not p:IsA("Seat") then
			local s = p.Size
			local small = math.max(s.X, s.Y, s.Z) < 0.7
			local thin = s.Y < 0.12
			local deco = p.Parent and (p.Parent:IsA("Model") and p.Parent ~= root)
			p.CanCollide = not (SOFT[p.Name] or p.Transparency >= 1 or small or thin or deco)
			p.CanQuery = p.CanCollide
			p.CastShadow = not small
		end
	end
end
-- the renders' lights are for a cutaway view; in a closed room the warm torches wash the pale stone to sand
local function soften(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("PointLight") then d.Shadows = false; d.Brightness = math.min(d.Brightness, 0.45); d.Range = math.min(d.Range, 12); d.Color = d.Color:Lerp(Color3.new(1, 1, 1), 0.55)
		elseif d:IsA("SurfaceLight") then d.Brightness = 0.3 end
	end
end
-- each level's look: walls, stone trims (arches, skirting, cornices, pilasters), floor border, runner and its edges
local THEME = {
	cellars = { wall = "darkbrick", trim = "cobble", border = "darkoak", runner = nil, edge = nil },
	ground = { wall = "stonebrick", trim = "quartz", border = "cobble", runner = "red", edge = "yellow" },
	commons = { wall = "stonebrick", trim = "cobble", border = "darkoak", runner = "green", edge = "yellow" },
	noble = { wall = "stonebrick", trim = "quartz", border = "quartz", runner = "purple", edge = "yellow" },
	bedrooms = { wall = "stonebrick", trim = "cobble", border = "darkoak", runner = "blue", edge = "yellow" },
	towers = { wall = "stonebrick", trim = "cobble", border = "stonebrick", runner = "red", edge = "yellow" },
}
C.THEME = THEME
-- banners and shields take the colours of the reigning faction (RPRooms / RPWeapons HERALD); these are only placeholders
local BAN = { hx("2a3f8f"), hx("e2b43c"), "chevron" }

-- a carved name board (rooms over their arch, wings over their opening, levels at the stair landings)
local function sign(F, x, y, z, w, h, text)
	local p = F.b(x, y, z, w, h, 2, "darkoak")
	p.Name = "Sign"
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.6
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Antique
	t.TextScaled = true
	t.TextColor3 = hx("f2d58a")
	t.TextStrokeTransparency = 0.5
	t.Text = text
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.14, 0), UDim.new(0.1, 0)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = p
	return p
end
-- a straight dark oak rod between two points of a frame (stair handrails)
local function rod(parent, cf, a, b, t)
	local p = Instance.new("Part")
	p.Name = "Rail"
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = hx("3b2817")
	local A, Bv = a * P, b * P
	p.Size = Vector3.new(t * P, t * P, (Bv - A).Magnitude)
	p.CFrame = cf * CFrame.lookAt((A + Bv) / 2, Bv)
	p.Parent = parent
	return p
end
-- a potted shrub (the renders' plant, a little bigger)
local function plant(F, x, z)
	F.b(x - 6, 0, z - 6, 12, 11, 12, "terracotta"); F.b(x - 7, 10, z - 7, 14, 2, 14, "terracotta")
	for _, q in ipairs({ { -7, 14, -6, 14, 8, 12 }, { -6, 21, -7, 12, 7, 14 }, { -4, 27, -4, 8, 6, 8 }, { -9, 17, -2, 4, 6, 5 }, { 5, 18, -2, 4, 6, 5 } }) do
		F.b(x + q[1], q[2], z + q[3], q[4], q[5], q[6], "leaves")
	end
end

-- the front wall of a room: an open stone arch (7.7 x 9 studs) with jambs, a stepped head, a keystone and the room's name
local AW, AH = 48, 60
local function front(R, F, W, H, wall, name, trim)
	local o0, o1 = W / 2 - AW / 2, W / 2 + AW / 2
	F.b(-B, 0, -B, o0 + B, H, B, wall)
	F.b(o1, 0, -B, W + B - o1, H, B, wall)
	F.b(o0, AH, -B, AW, H - AH, B, wall)
	F.b(o0 - 6, 0, -B - 2, 7, AH, B + 4, trim); F.b(o1 - 1, 0, -B - 2, 7, AH, B + 4, trim)
	F.b(o0 - 6, AH - 1, -B - 2, AW + 12, 5, B + 4, trim)
	F.b(o0 + 4, AH - 5, -B - 2.5, AW - 8, 4, B + 5, trim)
	F.b(W / 2 - 4, AH - 3, -B - 3, 8, 9, B + 6, "quartz")
	F.b(-B, 0, -B - 3, o0 - 6 + B, 6, 3, trim); F.b(o1 + 6, 0, -B - 3, W + B - o1 - 6, 6, 3, trim)
	F.b(0, 0, 0, o0 - 6, 4, 2, trim); F.b(o1 + 6, 0, 0, W - o1 - 6, 4, 2, trim)
	sign(F, W / 2 - 30, AH + 6, -B - 2.2, 60, 9, name)
end

-- one wall of a gallery between two rooms (or to the gallery's end), seen from the gallery: x along it, wall face at z = 0
local function wallPiece(R, S, a, b, th)
	local FUR = R.FUR
	local n = b - a
	S.b(a, 0, 0, n, CH + 8, B, th.wall)
	S.b(a, 0, -3, n, 6, 3, th.trim)
	if n <= 40 then
		-- between two arches: a pilaster with its torch
		local xc = a + n / 2
		S.b(xc - 12, 0, -6, 24, 8, 6, th.trim)
		S.b(xc - 10, 8, -4, 20, CH - 18, 4, th.trim)
		S.b(xc - 12, CH - 10, -6, 24, 4, 6, th.trim)
		FUR.torch(S.sub(xc - 1, 0, -7), 0, 36, 0)
	else
		-- a long wall: stained glass windows with a bench under them, banners between, torches
		local k = 0
		for x = a + 48, b - 40, 88 do
			k += 1
			if k % 2 == 1 then
				FUR.window(S, x - 16, 26, -1, 32, 40)
				FUR.bench(S.sub(x - 24, 0, -14), 48, "darkoak", true)
			else
				R.banner(S, x - 12, 20, -4, BAN[1], BAN[2], BAN[3], 1.2)
			end
			if x + 44 < b - 12 then FUR.torch(S.sub(x + 43, 0, -3), 0, 36, 0) end
		end
	end
end

-- a gallery: floor with its border, runner, beams on corbels, cornices, the walls between its rooms, its end
local function drawGallery(R, mdl, g)
	local FUR = R.FUR
	local th = THEME[g.level.key]
	local F = R.frame(mdl, g.cf, 0, 0, 0)
	local L = g.L
	F.b(0, -B, -CD / 2, L, B, CD, g.level.floor)
	F.b(0, 0, -CD / 2, L, 0.6, 8, th.border); F.b(0, 0, CD / 2 - 8, L, 0.6, 8, th.border)
	if th.runner then
		F.b(0, 0, -12, L, 1, 24, th.runner)
		F.b(0, 0, -14, L, 1, 2, th.edge); F.b(0, 0, 12, L, 1, 2, th.edge)
	end
	F.b(0, CH, -CD / 2, L, B / 2, CD, "darkoak")
	-- the two side walls in their own frames (left: as is; right: turned round, x runs back from L)
	local sides = { left = F.sub(0, 0, CD / 2, 0), right = F.sub(L, 0, -CD / 2, 2) }
	for side, S in pairs(sides) do
		local flip = side == "right"
		local function lx(x) return flip and (L - x) or x end
		S.b(0, CH - 4, -3, L, 4, 3, th.trim)
		local arches = {}
		for _, r in ipairs(g.rows[side]) do arches[#arches + 1] = (r.x0 + r.x1) / 2 end
		for x = 24, L - 8, 64 do
			local clear = true
			for _, ac in ipairs(arches) do if math.abs(x + 4 - ac) < 42 then clear = false end end
			if clear then S.b(flip and (L - x - 8) or x, CH - 14, -5, 8, 10, 5, th.trim) end
		end
		local cuts, from = {}, 0
		for _, r in ipairs(g.rows[side]) do cuts[#cuts + 1] = { from, r.x0 }; from = r.x1 end
		cuts[#cuts + 1] = { from, L }
		for _, c in ipairs(cuts) do
			if c[2] - c[1] > 0.5 then
				local a, b = lx(c[1]), lx(c[2])
				if a > b then a, b = b, a end
				wallPiece(R, S, a, b, th)
			end
		end
	end
	for x = 24, L - 8, 64 do F.b(x, CH - 6, -CD / 2, 8, 6, CD, "log") end
	if not g.finish and not g.open then
		F.b(L, -B, -CD / 2 - B, B, CH + 3 * B / 2, CD + 2 * B, th.wall)
		local E = F.sub(L, 0, CD / 2, 1)
		FUR.window(E, CD / 2 - 20, 20, -1, 40, 52)
		R.banner(E, 10, 18, -4, BAN[1], BAN[2], BAN[3], 1.2)
		R.banner(E, CD - 34, 18, -4, BAN[1], BAN[2], BAN[3], 1.2)
		plant(F, L - 14, CD / 2 - 14); plant(F, L - 14, -CD / 2 + 14)
	end
	for x = 96, L - 48, 192 do FUR.chandelier(F, x, CH - 26, 0, 14) end
end

-- the Great Stair on one level: walls, the wall between the lanes, the steps (stone nosings, handrails), the landings
local function drawStair(R, mdl, lv)
	local FUR = R.FUR
	local th = THEME[lv.key]
	local F = R.frame(mdl, lv.base, 0, 0, 0)
	local li, wall = lv.index, th.wall
	local y0 = (li == 1) and -B or 0
	local y1 = (li == TOP) and CH + B / 2 or STEP
	local sx = -(2 * LAND + RUN)
	F.b(-LAND, -B, -CD / 2, LAND, B, CD, lv.floor)
	F.b(-LAND, CH, -CD / 2, LAND, B / 2, CD, "darkoak")
	F.b(sx - B, y0, CD / 2, -sx + B, y1 - y0, B, wall)
	F.b(sx - B, y0, -CD / 2 - B, -sx + B, y1 - y0, B, wall)
	F.b(sx - B, y0, -CD / 2, B, y1 - y0, CD, wall)
	F.b(-LAND - RUN, y0, LS1, RUN, y1 - y0, LN0 - LS1, th.trim == "quartz" and "stonebrick" or "cobble")
	if li == 1 then F.b(sx, -B, -CD / 2, -sx - LAND, B, CD, "cobble") end
	if li == TOP then
		F.b(sx - B, CH, -CD / 2 - B, -sx + B - LAND, B / 2, CD + 2 * B, "darkoak")
		F.b(sx, -B, -CD / 2, LAND, B, CD, "cobble")
		F.b(-LAND - RUN, -B, LS0, RUN, B, LS1 - LS0, "cobble")
	else
		for i = 0, 14 do
			local t1, t2 = (i + 1) * 5, STEP / 2 + (i + 1) * 5
			local x1, x2 = -LAND - 10 * (i + 1), -LAND - RUN + 10 * i
			F.b(x1, t1 - 20, LS0, 10, 20, LS1 - LS0, "cobble").Name = "Step"
			F.b(x1 + 8, t1 - 1, LS0, 2.5, 1.2, LS1 - LS0, "quartz").Name = "Step"
			F.b(x2, t2 - 20, LN0, 10, 20, LN1 - LN0, "cobble").Name = "Step"
			F.b(x2 - 0.5, t2 - 1, LN0, 2.5, 1.2, LN1 - LN0, "quartz").Name = "Step"
		end
		F.b(sx, STEP / 2 - B, -CD / 2, LAND, B, CD, "cobble")
		-- smooth stone soffits under the flights (the steps' undersides are hidden)
		local function soffit(xa, ya, xb, yb, z0, z1)
			local p = rod(mdl, lv.base, Vector3.new(xa, ya, (z0 + z1) / 2), Vector3.new(xb, yb, (z0 + z1) / 2), 4)
			p.Name = "Soffit"
			p.Color = hx("6f6c68")
			p.Size = Vector3.new((z1 - z0) * P, 4 * P, p.Size.Z)
		end
		soffit(-LAND, -18, -LAND - RUN, STEP / 2 - 18, LS0, LS1)
		soffit(-LAND - RUN, STEP / 2 - 18, -LAND, STEP - 18, LN0, LN1)
		-- handrails on both walls of each flight
		local h = 24
		rod(mdl, lv.base, Vector3.new(-LAND, h, LS0 + 3), Vector3.new(-LAND - RUN, STEP / 2 + h, LS0 + 3), 2)
		rod(mdl, lv.base, Vector3.new(-LAND, h, LS1 - 3), Vector3.new(-LAND - RUN, STEP / 2 + h, LS1 - 3), 2)
		rod(mdl, lv.base, Vector3.new(-LAND - RUN, STEP / 2 + h, LN1 - 3), Vector3.new(-LAND, STEP + h, LN1 - 3), 2)
		rod(mdl, lv.base, Vector3.new(-LAND - RUN, STEP / 2 + h, LN0 + 3), Vector3.new(-LAND, STEP + h, LN0 + 3), 2)
		-- the mid landing: a stained glass window between two banners, two torches
		local Wl = F.sub(sx, STEP / 2, -CD / 2, 3)
		FUR.window(Wl, CD / 2 - 20, 22, -1, 40, 52)
		R.banner(Wl, 6, 18, -4, BAN[1], BAN[2], BAN[3], 1.1)
		R.banner(Wl, CD - 28, 18, -4, BAN[1], BAN[2], BAN[3], 1.1)
		FUR.torch(Wl.sub(CD / 2 - 31, 0, -3), 0, 36, 0); FUR.torch(Wl.sub(CD / 2 + 29, 0, -3), 0, 36, 0)
		FUR.torch(F.sub(-LAND - RUN / 2 + 1, 40, -CD / 2 + 3, 2), 0, 36, 0)
	end
	FUR.torch(F.sub(-LAND / 2 - 1, 0, CD / 2 - 3, 0), 0, 36, 0)
	sign(F.sub(0, 0, 0, 2), -4, 50, CD / 2 - 2.2, LAND + 8, 10, lv.name).Name = "LevelSign"
end

-- the Grand Hall: each wall in its own frame (x along it, wall face at z = 0, things facing -z like a render's back wall)
local function drawLobby(R, mdl, lv)
	local FUR = R.FUR
	local F = R.frame(mdl, lv.lobbyCF, 0, 0, 0)
	local wall, trim = "stonebrick", "quartz"
	local H2 = LL / 2
	F.b(0, -B, -H2, LL, B, LL, "checker")
	-- floor border: a cobble band with a gold line inside it
	F.b(0, 0, -H2, LL, 0.6, 16, "cobble"); F.b(0, 0, H2 - 16, LL, 0.6, 16, "cobble")
	F.b(0, 0, -H2 + 16, 16, 0.6, LL - 32, "cobble"); F.b(LL - 16, 0, -H2 + 16, 16, 0.6, LL - 32, "cobble")
	F.b(18, 0, -H2 + 18, LL - 36, 0.7, 2, "gold"); F.b(18, 0, H2 - 20, LL - 36, 0.7, 2, "gold")
	F.b(18, 0, -H2 + 20, 2, 0.7, LL - 40, "gold"); F.b(LL - 20, 0, -H2 + 20, 2, 0.7, LL - 40, "gold")
	F.b(-B, LH, -H2 - B, LL + 2 * B, 6, LL + 2 * B, "darkoak")
	for x = 32, LL - 32, 96 do F.b(x, LH - 8, -H2, 10, 8, LL, "log") end
	-- runners from each opening to the fountain
	F.b(-B, 0, -24, LL + 2 * B, 1, 48, "red"); F.b(LL / 2 - 24, 0.1, -H2 - B, 48, 1, LL + 2 * B, "red")
	for _, s in ipairs({ -26, 24 }) do F.b(-B, 0, s, LL + 2 * B, 1, 2, "yellow"); F.b(LL / 2 + s, 0.1, -H2 - B, 2, 1, LL + 2 * B, "yellow") end
	local names = {
		north = "Smiths' wing  ·  Forge, Armoury, Carpentry",
		east = "Crafts wing  ·  Tailor's Workshop, Jeweller, Alchemy",
		south = "Kitchens wing  ·  Kitchens, Bakery, Cellar",
		west = "Scholars' wing  ·  Scriptorium, Music Room, Crypts  ·  Great Stair",
	}
	local walls = { north = F.sub(0, 0, H2, 0), east = F.sub(LL, 0, H2, 1), south = F.sub(LL, 0, -H2, 2), west = F.sub(0, 0, -H2, 3) }
	for side, S in pairs(walls) do
		local o0, o1 = LL / 2 - CD / 2, LL / 2 + CD / 2
		S.b(-B, 0, 0, o0 + B, LH, B, wall)
		S.b(o1, 0, 0, LL - o1 + B, LH, B, wall)
		S.b(o0, CH, 0, CD, LH - CH, B, wall)
		S.b(o0, -B, 0, CD, B, B, "checker")
		-- the opening: stone jambs, a stepped head and a keystone
		S.b(o0 - 8, 0, -2, 9, CH, B + 4, trim); S.b(o1 - 1, 0, -2, 9, CH, B + 4, trim)
		S.b(o0 - 8, CH - 1, -2, CD + 16, 7, B + 4, trim)
		S.b(o0 + 6, CH - 7, -2.5, CD - 12, 6, B + 5, trim)
		S.b(LL / 2 - 6, CH - 5, -3.5, 12, 14, B + 7, "gold")
		sign(S, LL / 2 - 110, CH + 12, -2.2, 220, 16, names[side])
		-- skirting, cornice, two pilasters, windows with benches, banners, torches
		S.b(0, 0, -3, o0 - 8, 6, 3, trim); S.b(o1 + 8, 0, -3, LL - o1 - 8, 6, 3, trim)
		S.b(0, LH - 10, -5, LL, 8, 5, trim)
		for _, x in ipairs({ 150, LL - 150 }) do
			S.b(x - 13, 0, -8, 26, 8, 8, trim); S.b(x - 10, 8, -5, 20, LH - 26, 5, trim); S.b(x - 13, LH - 18, -8, 26, 6, 8, trim)
		end
		R.banner(S, o0 - 76, 36, -4, BAN[1], BAN[2], BAN[3], 2)
		R.banner(S, o1 + 36, 36, -4, BAN[1], BAN[2], BAN[3], 2)
		for _, x in ipairs({ 64, LL - 112 }) do
			FUR.window(S, x, 40, -1, 48, 64)
			FUR.bench(S.sub(x - 4, 0, -16), 56, "darkoak", true)
		end
		for _, x in ipairs({ o0 - 20, o1 + 18, 40, LL - 42 }) do FUR.torch(S.sub(x, 0, -3), 0, 40, 0) end
	end
	-- pillars, plants in the corners, chandeliers (a great one over the fountain), banners hanging over the runners
	for _, q in ipairs({ { 160, -160 }, { 160, 160 }, { 480, -160 }, { 480, 160 } }) do FUR.pillar(F, q[1] - 10, q[2] - 10, LH) end
	for _, q in ipairs({ { 28, -H2 + 28 }, { 28, H2 - 28 }, { LL - 28, -H2 + 28 }, { LL - 28, H2 - 28 } }) do plant(F, q[1], q[2]) end
	for _, x in ipairs({ 128, 320, 512 }) do for _, z in ipairs({ -192, 0, 192 }) do
		if x == 320 and z == 0 then FUR.chandelier(F, x, LH - 34, z, 26) else FUR.chandelier(F, x, LH - 30, z, 16) end
	end end
	local cx = LL / 2
	R.banner(F.sub(cx - 16, 0, 150, 0), 0, 50, 0, BAN[1], BAN[2], BAN[3], 1.6)
	R.banner(F.sub(cx - 16, 0, -150, 0), 0, 50, 0, BAN[1], BAN[2], BAN[3], 1.6)
	R.banner(F.sub(cx - 150, 0, 16, 1), 0, 50, 0, BAN[1], BAN[2], BAN[3], 1.6)
	R.banner(F.sub(cx + 150, 0, 16, 1), 0, 50, 0, BAN[1], BAN[2], BAN[3], 1.6)
	-- the fountain with the stone knight in the middle
	F.b(cx - 56, 0, -56, 112, 4, 112, "quartz")
	F.b(cx - 52, 4, -52, 104, 6, 104, "quartz")
	local w = F.b(cx - 48, 10, -48, 96, 0.6, 96, nil, hx("4a8ac0")); w.Name = "Water"
	F.b(cx - 8, 10, -8, 16, 34, 16, "quartz"); F.b(cx - 22, 44, -22, 44, 4, 44, "quartz"); F.b(cx - 18, 40, -18, 36, 4, 36, "quartz")
	local w2 = F.b(cx - 19, 48, -19, 38, 0.6, 38, nil, hx("7ab4e0")); w2.Name = "Water"
	F.b(cx - 6, 48, -6, 12, 4, 12, "quartz")
	PEOPLE.build(mdl, F.at(cx, 52.6, 0) * CFrame.Angles(0, -math.pi / 2, 0), { armor = { light = "e8e4dc", base = "cfcac0", dark = "a19c92" } })
	for _, q in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
		FUR.bench(F.sub(cx + q[1] * 96 - (q[2] ~= 0 and 26 or 5), 0, q[2] * 96 - (q[1] ~= 0 and -26 or 5), q[1] ~= 0 and 1 or 0), 52, "darkoak", false)
	end
end

-- collisions of the passages: walls and floors stop players; steps (the ramps carry them), rails, water and small things do not
local function passageCollide(mdl)
	for _, p in ipairs(mdl:GetDescendants()) do
		if p:IsA("BasePart") then
			local sz = p.Size
			local small = math.max(sz.X, sz.Y, sz.Z) < 0.7
			p.CanCollide = not (p.Name == "Step" or p.Name == "Rail" or p.Name == "Soffit" or p.Name == "Flame" or p.Name == "fire" or p.Name == "Water" or small or p.Transparency >= 1)
			p.CanQuery = p.CanCollide
			p.CastShadow = not small
		end
	end
end

-- the galleries, the Grand Hall and the Great Stair, drawn on the clients (the walk parts carry the players)
function C.buildPassages(R)
	local models = {}
	for _, lv in ipairs(C.LEVELS) do
		local mdl = Instance.new("Model")
		mdl.Name = lv.name .. " passages"
		drawStair(R, mdl, lv)
		for _, g in ipairs(C.GALLERIES) do if g.level == lv then drawGallery(R, mdl, g) end end
		if lv.lobbyCF then drawLobby(R, mdl, lv) end
		passageCollide(mdl)
		models[#models + 1] = mdl
	end
	return models
end

local R, S
function C.kit()
	local RP = script.Parent
	if not R then
		R = require(RP:WaitForChild("RPRooms"))
		R.W3 = require(RP:WaitForChild("RPWeapons"))
		S = require(RP:WaitForChild("RPScenes"))
	end
	return R, S
end
function C.build(key, parent)
	C.kit()
	local room = C.ROOMS[key]
	local mdl = Instance.new("Model")
	mdl.Name = room.name
	R.GROW = GROW -- the renders' rooms, grown for 200 players (RPRooms.shell reads it; the scenes do not yield)
	local ok, err = pcall(S[key], mdl, room.base, PEOPLE, R)
	R.GROW = nil
	if not ok then error(err) end
	local F = R.frame(mdl, room.base, 0, 0, 0)
	local W, D, H = C.size(key)
	front(R, F, W, H, room.wall, room.name, THEME[room.level.key].trim)
	if key == "throne" then -- the throne can be sat on (the capture itself comes with lot 5)
		local seat = Instance.new("Seat")
		seat.Name = "ThroneSeat"; seat.Anchored = true; seat.Transparency = 1; seat.CanCollide = false
		seat.Size = Vector3.new(16 * P, 1 * P, 12 * P)
		seat.CFrame = at(key, W / 2, 23, D - 15)
		seat.Parent = mdl
	end
	collide(mdl)
	soften(mdl)
	mdl.Parent = parent
	return mdl
end
C.soften = function(m) soften(m) end
return C
