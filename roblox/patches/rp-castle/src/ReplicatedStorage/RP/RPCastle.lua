-- RPCastle: the whole castle of the doc, walked on foot, sized for 200 players, all on one level (no floors, no stairs).
-- The Grand Hall, a 102-stud square where everyone arrives (16 spawn points), stands in the middle. From each of its four walls a
-- passage leads off into a quarter, and the quarters grow like a town: lanes widen into yards, courts and squares, passages branch
-- off at their sides, rooms open on both sides and at the ends. Every quarter has its own look.
-- Each room opens on its passage through an arch (no door); rooms are built like their renders (roblox/tools/RPScenes.lua),
-- grown 1.4 times in width and depth and one block taller (GROW), at fixed places: no randomness anywhere.
-- The server reads the tables (safety floors, spawns); the clients draw everything (pixel textures live there).
-- Units: px (1 px = 0.16 stud, a block is 16 px). The hall's frame: x east, y up, z north.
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

-- the quarters, each with its own look. The Grand Hall is quarter 1; every passage of the castle starts from it.
C.LEVELS = {
	{ key = "hall", name = "Grand Hall", floor = "checker", lobby = true, dir = "the middle" },
	{ key = "smiths", name = "Smiths' quarter", floor = "cobble", dir = "north" },
	{ key = "noble", name = "Noble quarter", floor = "checker", dir = "north-east" },
	{ key = "residence", name = "Residence", floor = "oak", dir = "far north-east" },
	{ key = "market", name = "Market quarter", floor = "spruce", dir = "east" },
	{ key = "kitchens", name = "Kitchens quarter", floor = "tile", dir = "south" },
	{ key = "guard", name = "Guard quarter", floor = "cobble", dir = "south-west" },
	{ key = "scholars", name = "Scholars' quarter", floor = "spruce", dir = "west" },
	{ key = "towers", name = "Towers", floor = "cobble", dir = "north-west" },
}
local Q = {}
for i, lv in ipairs(C.LEVELS) do lv.index = i; lv.y = 44; lv.rooms = {}; Q[lv.key] = lv end

-- the passages. A passage has rooms on its left and right sides (from its start), may end in a room (finish) or run on into a
-- wider or narrower one (finish = a passage), and may open at a side on a branch (a passage at a right angle). A number in a
-- side list is a stretch of plain wall. cd: width in px (wide ones are courts, 112 px high); q: the quarter, kept by branches.
C.WINGS = {
	{ side = "north", q = "smiths", name = "Smiths' Lane", cd = 112, minL = 560, left = { 24, "armoury" }, right = { 180, "carpentry" },
		finish = { name = "Smiths' Yard", cd = 272, left = { "training" }, right = { "jeweler",
			{ name = "Royal Way", q = "noble", cd = 128, left = { 200, "antechamber" }, right = { 260 },
				finish = { name = "Court of Honour", cd = 320, left = { "council",
					{ name = "Residence", q = "residence", cd = 112, left = { 272, "royal", "corridor" }, right = { 272, "wintergarden", "bedroom" }, finish = "salon" },
					"trophies" }, right = { "gallery" }, finish = "throne" } } }, finish = "forge" } },
	{ side = "east", q = "market", name = "Merchants' Row", cd = 128, left = { "tailorshop" }, right = { 60, "alchemy" },
		finish = { name = "Market Square", cd = 320, left = { "market", "tavern" }, right = { "banquet", "ballroom" }, finish = "magetower" } },
	{ side = "south", q = "kitchens", name = "Kitchen Passage", cd = 112, minL = 300, left = { "bakery" }, right = { 60, "cellar" },
		finish = { name = "Kitchen Court", cd = 256, left = { "cistern" }, right = {
			{ name = "Guard Passage", q = "guard", cd = 96, left = { 40, "treasury", "dungeon" }, right = {}, finish = "secret" } }, finish = "kitchen" } },
	{ side = "west", q = "scholars", name = "Scholars' Walk", cd = 112, minL = 260, left = { "scriptorium" }, right = { 40, "music" },
		finish = { name = "Cloister", cd = 288, left = { "library", "chapel" }, right = { "infirmary",
			{ name = "Tower Walk", q = "towers", cd = 96, left = { 272, "bannertower" }, right = { 272, "archives" }, finish = "tower" }, "baths" }, finish = "crypt" } },
}

C.ROOMS, C.ORDER, C.GALLERIES = {}, {}, {}
local function newRoom(key, lv, g, side)
	local d = DATA[key]
	local w, dd, h = grown(d[2], d[3], d[4])
	local r = { key = key, name = d[1], w = w, d = dd, h = h, wall = d[5], level = lv, side = side, area = g.name, gallery = g }
	C.ROOMS[key] = r
	C.ORDER[#C.ORDER + 1] = key
	lv.rooms[#lv.rooms + 1] = r
	return r
end
-- lay a passage out from its frame cf (x along it, z to its left): its rooms, its branches, its length L, what follows it
local function layGallery(g, cf, q, parent)
	g.q = g.q or q
	local lv = Q[g.q]
	g.level, g.cf, g.parent = lv, cf, parent
	g.cd = g.cd or CD
	g.ch = (g.cd >= 240) and 112 or CH
	g.rows, g.branches = { left = {}, right = {} }, { left = {}, right = {} }
	local cd = g.cd
	local ends = { 0 }
	for _, side in ipairs({ "left", "right" }) do
		local sgn = side == "left" and 1 or -1
		local x = B
		for _, e in ipairs(g[side] or {}) do
			if type(e) == "number" then
				x += e
			elseif type(e) == "table" then
				local w = e.cd or CD
				table.insert(g.branches[side], { x0 = x - B, x1 = x + w + B, g = e })
				layGallery(e, cf * CFrame.new((x + w / 2) * P, 0, sgn * (cd / 2) * P) * CFrame.Angles(0, -sgn * math.pi / 2, 0), g.q, g)
				x = x + w + 2 * B + GAP
			else
				local r = newRoom(e, lv, g, side)
				local W = r.w * B
				if side == "left" then
					r.base = cf * CFrame.new(x * P, 0, (cd / 2 + B) * P)
				else
					r.base = cf * CFrame.new((x + W) * P, 0, (-cd / 2 - B) * P) * CFrame.Angles(0, math.pi, 0)
				end
				r.x0, r.x1 = x - B, x + W + B
				table.insert(g.rows[side], r)
				x = x + W + 2 * B + GAP
			end
		end
		ends[#ends + 1] = x - GAP
	end
	g.L = math.max(math.max(table.unpack(ends)), g.minL or 0)
	C.GALLERIES[#C.GALLERIES + 1] = g
	if type(g.finish) == "table" then
		g.next = g.finish
		layGallery(g.finish, cf * CFrame.new(g.L * P, 0, 0), g.q, g)
	elseif g.finish then
		local r = newRoom(g.finish, lv, g, "end")
		local W = r.w * B
		r.base = cf * CFrame.new((g.L + B) * P, 0, (W / 2) * P) * CFrame.Angles(0, math.pi / 2, 0)
	end
end
-- the Grand Hall: inner square x 0..LL, z -LL/2..LL/2 in its frame; a wing opens in the middle of each wall
C.HALL = CFrame.new(0, 44, 0)
-- the merchant's stall, in the north-east of the Grand Hall, its counter facing south (local -z)
C.MERCHANT = C.HALL * CFrame.new(560 * P, 0, 232 * P)
Q.hall.lobbyCF = C.HALL
Q.hall.wings = C.WINGS
do
	local where = {
		north = CFrame.new((LL / 2) * P, 0, (LL / 2 + B) * P) * CFrame.Angles(0, -math.pi / 2, 0),
		east = CFrame.new((LL + B) * P, 0, 0),
		south = CFrame.new((LL / 2) * P, 0, (-LL / 2 - B) * P) * CFrame.Angles(0, math.pi / 2, 0),
		west = CFrame.new(-B * P, 0, 0) * CFrame.Angles(0, math.pi, 0),
	}
	for _, wg in ipairs(C.WINGS) do layGallery(wg, C.HALL * where[wg.side], wg.q, nil) end
end
-- the passages from the Grand Hall to a room, for the map and the signs
function C.route(key)
	local names, g = {}, C.ROOMS[key].gallery
	while g do table.insert(names, 1, g.name); g = g.parent end
	return names
end

local function at(key, x, y, z) return C.ROOMS[key].base * CFrame.new(x * P, y * P, z * P) end
C.at = at
function C.size(key) local r = C.ROOMS[key] return r.w * B, r.d * B, r.h * B end
-- where you stand when you come in: just inside the arch, looking in
function C.arrive(key)
	local W = C.size(key)
	return at(key, W / 2, 6, 26) * CFrame.Angles(0, math.pi, 0)
end
-- the Grand Hall's spawn points: a 4 x 4 grid clear of the fountain, its benches and the pillars
function C.spawns()
	local list = {}
	for _, x in ipairs({ 56, 232, 416, 584 }) do
		for _, z in ipairs({ -232, -112, 112, 232 }) do
			if x == 584 and z == 232 then x, z = 470, 252 end -- the merchant's stall stands there
			list[#list + 1] = C.HALL * CFrame.new(x * P, 0, z * P) * CFrame.Angles(0, -math.pi / 2, 0)
		end
	end
	return list
end
function C.spawnCF() return C.spawns()[6] end
function C.doors() return {} end -- no doors: every room opens on its passage

-- where a point is: a room key (or nil), the quarter's index, and the name of the place
function C.where(pos: Vector3)
	for key, room in pairs(C.ROOMS) do
		local W, D, H = C.size(key)
		local l = room.base:PointToObjectSpace(pos) / P
		if l.X > -4 and l.X < W + 4 and l.Z > -2 and l.Z < D + 4 and l.Y > -20 and l.Y < H then return key, room.level.index, room.name end
	end
	local q = C.HALL:PointToObjectSpace(pos) / P
	if q.Y > -20 and q.Y < LH + 20 and q.X > -B and q.X < LL + B and math.abs(q.Z) < LL / 2 + B then return nil, 1, "Grand Hall" end
	for _, g in ipairs(C.GALLERIES) do
		local l = g.cf:PointToObjectSpace(pos) / P
		if l.Y > -20 and l.Y < g.ch + 20 and l.X > -B and l.X < g.L + 2 and math.abs(l.Z) < g.cd / 2 + 2 then return nil, g.level.index, g.name end
	end
	return nil, nil, nil
end

-- invisible floors players walk on in the passages and the Grand Hall (the server makes them)
local function box(cf, x, y, z, w, h, d)
	return { cf = cf * CFrame.new((x + w / 2) * P, (y + h / 2) * P, (z + d / 2) * P), size = Vector3.new(w, h, d) * P }
end
function C.walk()
	local list = {}
	for _, g in ipairs(C.GALLERIES) do list[#list + 1] = box(g.cf, -B, -32, -g.cd / 2, g.L + B + 4, 32, g.cd) end
	list[#list + 1] = box(C.HALL, -B, -32, -LL / 2 - B, LL + 2 * B, 32, LL + 2 * B)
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
-- each quarter's look: walls, stone trims (arches, skirting, cornices, pilasters), floor border, runner and its edges
local THEME = {
	hall = { wall = "stonebrick", trim = "quartz", border = "cobble", runner = "red", edge = "yellow" },
	smiths = { wall = "stonebrick", trim = "cobble", border = "cobble", runner = "red", edge = "yellow" },
	noble = { wall = "stonebrick", trim = "quartz", border = "quartz", runner = "purple", edge = "yellow" },
	residence = { wall = "stonebrick", trim = "cobble", border = "darkoak", runner = "blue", edge = "yellow" },
	market = { wall = "stonebrick", trim = "cobble", border = "darkoak", runner = "green", edge = "yellow" },
	kitchens = { wall = "bricks", trim = "cobble", border = "darkoak", runner = "red", edge = "yellow" },
	guard = { wall = "darkbrick", trim = "cobble", border = "darkoak", runner = nil, edge = nil },
	scholars = { wall = "stonebrick", trim = "quartz", border = "darkoak", runner = "blue", edge = "yellow" },
	towers = { wall = "stonebrick", trim = "cobble", border = "stonebrick", runner = "red", edge = "yellow" },
}
C.THEME = THEME
-- banners and shields take the colours of the reigning faction (RPRooms / RPWeapons HERALD); these are only placeholders
local BAN = { hx("2a3f8f"), hx("e2b43c"), "chevron" }

-- what each room is for, written small under its name on its boards
local SUB = {
	forge = "Blacksmith", armoury = "Armourer", carpentry = "Carpenter", tailorshop = "Tailor and Dyer", jeweler = "Jeweller",
	alchemy = "Alchemist", kitchen = "Cook", bakery = "Baker", cellar = "Brewer", scriptorium = "Scribe", music = "Minstrel",
	crypt = "Stonemason", tavern = "Drinks and songs", banquet = "Feasts of the reign", market = "Stalls and trade",
	chapel = "Vows and weddings", infirmary = "Rest and care", baths = "Baths and barber", training = "Duels and jousts",
	library = "Books and study", throne = "Seat of the reign", antechamber = "Waiting hall of the throne",
	gallery = "Banners of the realm", council = "Council of the reign", ballroom = "Dances and balls",
	trophies = "Champions of the seasons", royal = "For the reigning faction", wintergarden = "Fountain and gardens",
	treasury = "The royal gold", dungeon = "Cells for roleplay", cistern = "The castle's water", secret = "Hidden ways",
	corridor = "Rooms of the castle", bedroom = "A bedroom of the castle", salon = "Faction salons",
	tower = "The bell of the hour", magetower = "The mage's study", archives = "Records of the factions",
	bannertower = "Standards of the factions",
}
C.SUB = SUB

-- a board's text: a title in gold and, under it, a smaller line (or several, for directories)
local function boardText(part, face, title, sub, lines)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 48
	g.LightInfluence = 0.5
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0.1, 0), UDim.new(0.1, 0)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	pad.Parent = g
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.Antique
	t.TextScaled = true
	t.TextColor3 = hx("f4d27a")
	t.TextStrokeTransparency = 0.45
	t.TextStrokeColor3 = hx("1a0f06")
	t.Text = title
	t.Parent = g
	local hs = (sub and (lines and 0.24 or 0.6)) or 1
	t.Size = UDim2.fromScale(1, hs)
	if sub then
		local s = Instance.new("TextLabel")
		s.Name = "Sub"
		s.BackgroundTransparency = 1
		s.Position = UDim2.fromScale(0, hs + 0.02)
		s.Size = UDim2.fromScale(1, 0.98 - hs)
		s.Font = lines and Enum.Font.Gotham or Enum.Font.Antique
		s.TextScaled = true
		s.TextWrapped = true
		s.TextYAlignment = lines and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
		s.TextColor3 = hx("eadfc4")
		s.TextStrokeTransparency = 0.6
		s.TextStrokeColor3 = hx("1a0f06")
		s.Text = sub
		local lim = Instance.new("UITextSizeConstraint"); lim.MaxTextSize = 40; lim.Parent = s
		s.Parent = g
	end
	g.Parent = part
end
-- a framed plaque on a wall (the frame faces -z): dark oak board, log frame, gold corner studs, two iron hooks
local function plaque(F, x, y, z, w, h, title, sub, lines)
	local p = F.b(x, y, z, w, h, 2, "darkoak")
	p.Name = "Sign"
	boardText(p, Enum.NormalId.Front, title, sub, lines)
	F.b(x - 1.2, y + h, z - 0.6, w + 2.4, 1.2, 2.6, "log"); F.b(x - 1.2, y - 1.2, z - 0.6, w + 2.4, 1.2, 2.6, "log")
	F.b(x - 1.2, y, z - 0.6, 1.2, h, 2.6, "log"); F.b(x + w, y, z - 0.6, 1.2, h, 2.6, "log")
	for _, q in ipairs({ { x - 1.6, y - 1.6 }, { x + w - 0.4, y - 1.6 }, { x - 1.6, y + h - 0.4 }, { x + w - 0.4, y + h - 0.4 } }) do
		F.b(q[1], q[2], z - 1, 2, 2, 1, "gold")
	end
	F.b(x + w * 0.2, y + h + 1.2, z + 0.6, 1, 2.4, 1, "darkiron"); F.b(x + w * 0.8 - 1, y + h + 1.2, z + 0.6, 1, 2.4, 1, "darkiron")
	return p
end
-- a hanging blade sign at right angles to a wall (wall face at z = 0, the gallery at -z), readable from both ways
local function blade(F, x, y, title, sub)
	local L = 22
	F.b(x - 0.6, y + 11.6, -L, 1.2, 1.2, L, "darkiron")
	F.b(x - 1.2, y + 9, -0.8, 2.4, 4, 0.8, "darkiron")
	F.b(x - 0.3, y + 10, -L + 2, 0.6, 1.6, 0.6, "darkiron"); F.b(x - 0.3, y + 10, -5, 0.6, 1.6, 0.6, "darkiron")
	local p = F.b(x - 1, y, -L + 1, 2, 10, L - 5, "darkoak")
	p.Name = "Sign"
	boardText(p, Enum.NormalId.Left, title, sub)
	boardText(p, Enum.NormalId.Right, title, sub)
	F.b(x - 1.3, y - 0.8, -L + 0.6, 2.6, 0.8, L - 4.2, "log"); F.b(x - 1.3, y + 10, -L + 0.6, 2.6, 0.8, L - 4.2, "log")
	return p
end
-- a straight bar between two points of a frame (the stone undersides of the flights)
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

-- the front wall of a room: an open stone arch (7.7 x 9 studs) with jambs, a stepped head, a keystone and a plaque with the
-- room's name and what it is for; inside, the same wall gets its cornice, two torches by the arch and two banners
local AW, AH = 48, 60
local function front(R, F, W, H, wall, name, trim, sub)
	local FUR = R.FUR
	local o0, o1 = W / 2 - AW / 2, W / 2 + AW / 2
	F.b(-B, 0, -B, o0 + B, H, B, wall)
	F.b(o1, 0, -B, W + B - o1, H, B, wall)
	F.b(o0, AH, -B, AW, H - AH, B, wall)
	F.b(o0 - 6, 0, -B - 2, 7, AH, B + 4, trim); F.b(o1 - 1, 0, -B - 2, 7, AH, B + 4, trim)
	F.b(o0 - 6, AH - 1, -B - 2, AW + 12, 5, B + 4, trim)
	F.b(o0 + 4, AH - 5, -B - 2.5, AW - 8, 4, B + 5, trim)
	F.b(W / 2 - 4, AH - 3, -B - 3, 8, 7, B + 6, "quartz")
	F.b(-B, 0, -B - 3, o0 - 6 + B, 6, 3, trim); F.b(o1 + 6, 0, -B - 3, W + B - o1 - 6, 6, 3, trim)
	F.b(0, 0, 0, o0 - 6, 4, 2, trim); F.b(o1 + 6, 0, 0, W - o1 - 6, 4, 2, trim)
	plaque(F, W / 2 - 34, AH + 5.4, -B - 2.2, 68, 10, name, sub)
	-- inside
	F.b(3, H - 12, 0, W - 6, 3, 3, trim); F.b(3, H - 9, 0, W - 6, 2, 4, trim)
	FUR.torch(F.sub(o0 - 14, 0, 3, 2), 0, 36, 0); FUR.torch(F.sub(o1 + 16, 0, 3, 2), 0, 36, 0)
	R.banner(F.sub(o0 - 40, 0, 0, 2), 0, 22, -4, BAN[1], BAN[2], BAN[3], 1.2)
	R.banner(F.sub(o1 + 64, 0, 0, 2), 0, 22, -4, BAN[1], BAN[2], BAN[3], 1.2)
end
-- a soft warm fill light under the ceiling of a room, so the grown rooms are lit to their corners (no shadows)
local function fill(mdl, room)
	local W, D, H = room.w * B, room.d * B, room.h * B
	local p = Instance.new("Part")
	p.Name = "Fill"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	p.Size = Vector3.new(1, 1, 1)
	p.CFrame = room.base * CFrame.new(W / 2 * P, (H - 20) * P, D / 2 * P)
	local l = Instance.new("PointLight")
	l.Range = math.clamp(math.max(W, D) * P * 0.75, 24, 52)
	l.Brightness = 0.42
	l.Color = Color3.fromRGB(255, 220, 178)
	l.Shadows = false
	l.Parent = p
	p.Parent = mdl
end

-- one wall of a gallery between two rooms (or to the gallery's end), seen from the gallery: x along it, wall face at z = 0
local function wallPiece(R, S, a, b, th, ch)
	local FUR = R.FUR
	local n = b - a
	S.b(a, 0, 0, n, ch + 8, B, th.wall)
	S.b(a, 0, -3, n, 6, 3, th.trim)
	if n <= 40 then
		-- between two arches: a pilaster with its torch
		local xc = a + n / 2
		S.b(xc - 12, 0, -6, 24, 8, 6, th.trim)
		S.b(xc - 10, 8, -4, 20, ch - 18, 4, th.trim)
		S.b(xc - 12, ch - 10, -6, 24, 4, 6, th.trim)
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

-- the quarters a passage leads to (itself, its branches and what follows it), for the signs
local function quartersOf(g, seen, out)
	seen, out = seen or {}, out or {}
	if not seen[g.level.key] then seen[g.level.key] = true; out[#out + 1] = g.level.name end
	for _, side in ipairs({ "left", "right" }) do for _, br in ipairs(g.branches[side]) do quartersOf(br.g, seen, out) end end
	if g.next then quartersOf(g.next, seen, out) end
	return out
end
local function roomsOf(g)
	local t = {}
	for _, side in ipairs({ "left", "right" }) do for _, r in ipairs(g.rows[side]) do t[#t + 1] = r.name end end
	if type(g.finish) == "string" then t[#t + 1] = DATA[g.finish][1] end
	return table.concat(t, ", ")
end

-- a passage: floor with its border, runner, beams on corbels, cornices, the walls between its rooms and openings, a blade sign
-- at every arch and every opening so they read from down the passage, a wall where it widens or narrows, courts furnished
local function drawGallery(R, mdl, g)
	local FUR = R.FUR
	local th = THEME[g.level.key]
	local F = R.frame(mdl, g.cf, 0, 0, 0)
	local L, cd, ch = g.L, g.cd, g.ch
	F.b(0, -B, -cd / 2, L, B, cd, g.level.floor)
	F.b(0, 0, -cd / 2, L, 0.6, 8, th.border); F.b(0, 0, cd / 2 - 8, L, 0.6, 8, th.border)
	if th.runner then
		F.b(0, 0, -12, L, 1, 24, th.runner)
		F.b(0, 0, -14, L, 1, 2, th.edge); F.b(0, 0, 12, L, 1, 2, th.edge)
	end
	F.b(0, ch, -cd / 2, L, B / 2, cd, "darkoak")
	-- where it runs on from a wider or narrower passage: walls close the step, and the gap above the lower ceiling
	local p = g.parent
	if p and p.next == g and (p.cd ~= cd or p.ch ~= ch) then
		local a, b = math.min(p.cd, cd) / 2, math.max(p.cd, cd) / 2
		local hi, lo = math.max(p.ch, ch), math.min(p.ch, ch)
		local pth = THEME[p.level.key]
		if b > a then
			F.b(-B, 0, a, B, hi + 8, b - a + B, pth.wall); F.b(-B, 0, -b - B, B, hi + 8, b - a + B, pth.wall)
			F.b(-B - 3, 0, a, B + 6, 6, b - a, pth.trim); F.b(-B - 3, 0, -b, B + 6, 6, b - a, pth.trim)
		end
		if hi > lo then F.b(-B, lo, -a, B, hi + 8 - lo, 2 * a, pth.wall) end
		F.b(-B - 2, lo - 6, -a, B + 4, 6, 2 * a, pth.trim)
		F.b(-B - 3, 0, a - 6, B + 6, lo, 6, pth.trim); F.b(-B - 3, 0, -a, B + 6, lo, 6, pth.trim)
	end
	local sides = { left = F.sub(0, 0, cd / 2, 0), right = F.sub(L, 0, -cd / 2, 2) }
	for side, S in pairs(sides) do
		local flip = side == "right"
		local function lx(x) return flip and (L - x) or x end
		S.b(0, ch - 4, -3, L, 4, 3, th.trim)
		local arches = {}
		for _, r in ipairs(g.rows[side]) do arches[#arches + 1] = (r.x0 + r.x1) / 2 end
		for x = 24, L - 8, 64 do
			local clear = true
			for _, ac in ipairs(arches) do if math.abs(x + 4 - ac) < 42 or math.abs(x + 4 - (ac + 40)) < 10 or math.abs(x + 4 - (ac - 40)) < 10 then clear = false end end
			for _, br in ipairs(g.branches[side]) do if x + 12 > br.x0 and x - 4 < br.x1 + 34 and x + 40 > br.x0 - 34 then clear = false end end
			if clear then S.b(flip and (L - x - 8) or x, ch - 14, -5, 8, 10, 5, th.trim) end
		end
		for _, r in ipairs(g.rows[side]) do blade(S, lx((r.x0 + r.x1) / 2) + 40, 54, r.name, SUB[r.key]) end
		local busy = {}
		for _, r in ipairs(g.rows[side]) do busy[#busy + 1] = { r.x0, r.x1 } end
		for _, br in ipairs(g.branches[side]) do
			busy[#busy + 1] = { br.x0, br.x1 }
			-- the opening: stone jambs and head, a lintel up to this passage's ceiling, a blade sign naming where it leads
			local s0, s1 = lx(br.x0), lx(br.x1)
			if s0 > s1 then s0, s1 = s1, s0 end
			local c = br.g
			S.b(s0 + B - 6, 0, -3, 6, c.ch, 3, th.trim); S.b(s1 - B, 0, -3, 6, c.ch, 3, th.trim)
			S.b(s0 + B - 6, c.ch - 6, -3, s1 - s0 - 2 * B + 12, 6, 3, th.trim)
			if ch > c.ch then S.b(s0, c.ch, 0, s1 - s0, ch + 8 - c.ch, B, th.wall) end
			blade(S, s1 + 14, 54, c.name, table.concat(quartersOf(c), " · "))
		end
		table.sort(busy, function(u, v) return u[1] < v[1] end)
		local cuts, from = {}, 0
		for _, u in ipairs(busy) do cuts[#cuts + 1] = { from, u[1] }; from = u[2] end
		cuts[#cuts + 1] = { from, L }
		for _, c in ipairs(cuts) do
			if c[2] - c[1] > 0.5 then
				local a, b = lx(c[1]), lx(c[2])
				if a > b then a, b = b, a end
				wallPiece(R, S, a, b, th, ch)
			end
		end
		-- over a room lower than a court, the court's wall carries on up to its ceiling
		for _, r in ipairs(g.rows[side]) do
			local rh = r.h * B
			if ch + 8 > rh then
				local a, b = lx(r.x0), lx(r.x1)
				if a > b then a, b = b, a end
				S.b(a, rh, 0, b - a, ch + 8 - rh, B, th.wall)
			end
		end
	end
	-- the end room: wall beside it when it is narrower than the passage, and over it when it is lower
	if type(g.finish) == "string" then
		local r = C.ROOMS[g.finish]
		local half, rh = r.w * B / 2 + B, r.h * B
		local edge = math.max(half, cd / 2 + B)
		if cd / 2 + B > half then
			F.b(L, -B, half, B, ch + 8 + B, cd / 2 + B - half, th.wall)
			F.b(L, -B, -cd / 2 - B, B, ch + 8 + B, cd / 2 + B - half, th.wall)
		end
		if ch + 8 > rh then F.b(L, rh, -edge, B, ch + 8 - rh, 2 * edge, th.wall) end
	end
	for x = 24, L - 8, 64 do F.b(x, ch - 6, -cd / 2, 8, 6, cd, "log") end
	if not g.finish then
		F.b(L, -B, -cd / 2 - B, B, ch + 3 * B / 2, cd + 2 * B, th.wall)
		local E = F.sub(L, 0, cd / 2, 1)
		FUR.window(E, cd / 2 - 20, 20, -1, 40, 52)
		R.banner(E, 10, 18, -4, BAN[1], BAN[2], BAN[3], 1.2)
		R.banner(E, cd - 34, 18, -4, BAN[1], BAN[2], BAN[3], 1.2)
		plant(F, L - 14, cd / 2 - 14); plant(F, L - 14, -cd / 2 + 14)
	end
	-- light, and in a court: shrubs and benches down its middle, clear of the runner
	local zs = (cd >= 240) and { -cd / 4, cd / 4 } or { 0 }
	for x = 96, L - 48, 192 do for _, z in ipairs(zs) do FUR.chandelier(F, x, ch - 26, z, 14) end end
	if cd >= 240 then
		for x = 150, L - 130, 240 do
			plant(F, x, -44); plant(F, x, 44)
			FUR.bench(F.sub(x - 26, 0, -78, 0), 52, "darkoak", false)
			FUR.bench(F.sub(x - 26, 0, 68, 0), 52, "darkoak", false)
		end
	end
end

-- the Grand Hall: the spawn of everyone, 102 studs square, a fountain with a stone knight in its middle, a passage in the middle
-- of each wall (its opening as wide as the passage) with a plaque naming the quarters it leads to
local function drawLobby(R, mdl, lv)
	local FUR = R.FUR
	local F = R.frame(mdl, C.HALL, 0, 0, 0)
	local wall, trim = "stonebrick", "quartz"
	local H2, cx = LL / 2, LL / 2
	F.b(0, -B, -H2, LL, B, LL, "checker")
	F.b(0, 0, -H2, LL, 0.6, 16, "cobble"); F.b(0, 0, H2 - 16, LL, 0.6, 16, "cobble")
	F.b(0, 0, -H2 + 16, 16, 0.6, LL - 32, "cobble"); F.b(LL - 16, 0, -H2 + 16, 16, 0.6, LL - 32, "cobble")
	F.b(18, 0, -H2 + 18, LL - 36, 0.7, 2, "gold"); F.b(18, 0, H2 - 20, LL - 36, 0.7, 2, "gold")
	F.b(18, 0, -H2 + 20, 2, 0.7, LL - 40, "gold"); F.b(LL - 20, 0, -H2 + 20, 2, 0.7, LL - 40, "gold")
	F.b(-B, LH, -H2 - B, LL + 2 * B, 6, LL + 2 * B, "darkoak")
	for x = 32, LL - 32, 96 do F.b(x, LH - 8, -H2, 10, 8, LL, "log") end
	-- runners from the four openings to the fountain
	local fr = 62
	F.b(-B, 0, -24, cx - fr + B, 1, 48, "red"); F.b(cx + fr, 0, -24, LL + B - cx - fr, 1, 48, "red")
	F.b(cx - 24, 0.1, -H2 - B, 48, 1, H2 + B - fr, "red"); F.b(cx - 24, 0.1, fr, 48, 1, H2 + B - fr, "red")
	for _, s in ipairs({ -26, 24 }) do
		F.b(-B, 0, s, cx - fr + B, 1, 2, "yellow"); F.b(cx + fr, 0, s, LL + B - cx - fr, 1, 2, "yellow")
		F.b(cx + s, 0.1, -H2 - B, 2, 1, H2 + B - fr, "yellow"); F.b(cx + s, 0.1, fr, 2, 1, H2 + B - fr, "yellow")
	end
	local wingOf = {}
	for _, wg in ipairs(C.WINGS) do wingOf[wg.side] = wg end
	local walls = { north = F.sub(0, 0, H2, 0), east = F.sub(LL, 0, H2, 1), south = F.sub(LL, 0, -H2, 2), west = F.sub(0, 0, -H2, 3) }
	for side, S in pairs(walls) do
		local wg = wingOf[side]
		local cw = wg and wg.cd or CD
		local o0, o1 = LL / 2 - cw / 2, LL / 2 + cw / 2
		S.b(-B, 0, 0, o0 + B, LH, B, wall)
		S.b(o1, 0, 0, LL - o1 + B, LH, B, wall)
		S.b(o0, CH, 0, cw, LH - CH, B, wall)
		S.b(o0, -B, 0, cw, B, B, "checker")
		S.b(o0 - 8, 0, -2, 9, CH, B + 4, trim); S.b(o1 - 1, 0, -2, 9, CH, B + 4, trim)
		S.b(o0 - 8, CH - 1, -2, cw + 16, 7, B + 4, trim)
		S.b(o0 + 6, CH - 7, -2.5, cw - 12, 6, B + 5, trim)
		S.b(LL / 2 - 6, CH - 5, -3.5, 12, 12, B + 7, "gold")
		if wg then plaque(S, LL / 2 - 110, CH + 10, -2.2, 220, 24, wg.name, table.concat(quartersOf(wg), "  ·  ")) end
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
	for _, q in ipairs({ { 160, -160 }, { 160, 160 }, { 480, -160 }, { 480, 160 } }) do FUR.pillar(F, q[1] - 10, q[2] - 10, LH) end
	for _, q in ipairs({ { 28, -H2 + 28 }, { 28, H2 - 28 }, { LL - 28, -H2 + 28 }, { LL - 28, H2 - 28 } }) do plant(F, q[1], q[2]) end
	for _, x in ipairs({ 96, 320, 544 }) do for _, z in ipairs({ -200, 0, 200 }) do
		if not (x == 320 and z == 0) then FUR.chandelier(F, x, LH - 30, z, 16) end
	end end
	R.banner(F.sub(cx - 16, 0, 150, 0), 0, 50, 0, BAN[1], BAN[2], BAN[3], 1.6)
	R.banner(F.sub(cx - 16, 0, -150, 0), 0, 50, 0, BAN[1], BAN[2], BAN[3], 1.6)
	-- the fountain with the stone knight, benches on its four diagonals
	local fx = cx
	F.b(fx - 56, 0, -56, 112, 4, 112, "quartz")
	F.b(fx - 52, 4, -52, 104, 6, 104, "quartz")
	local w = F.b(fx - 48, 10, -48, 96, 0.6, 96, nil, hx("4a8ac0")); w.Name = "Water"
	F.b(fx - 8, 10, -8, 16, 34, 16, "quartz"); F.b(fx - 22, 44, -22, 44, 4, 44, "quartz"); F.b(fx - 18, 40, -18, 36, 4, 36, "quartz")
	local w2 = F.b(fx - 19, 48, -19, 38, 0.6, 38, nil, hx("7ab4e0")); w2.Name = "Water"
	F.b(fx - 6, 48, -6, 12, 4, 12, "quartz")
	PEOPLE.build(mdl, F.at(fx, 52.6, 0) * CFrame.Angles(0, math.pi / 2, 0), { armor = { light = "e8e4dc", base = "cfcac0", dark = "a19c92" } })
	local spout = Instance.new("Part")
	spout.Name = "FountainSound"
	spout.Anchored, spout.CanCollide, spout.CanQuery, spout.CanTouch, spout.Transparency = true, false, false, false, 1
	spout.Size = Vector3.new(1, 1, 1)
	spout.CFrame = F.at(fx, 20, 0)
	spout.Parent = mdl
	for _, q in ipairs({ { -100, -100 }, { -100, 96 }, { 100, -100 }, { 100, 96 } }) do FUR.bench(F.sub(fx + q[1] - 26, 0, q[2], 0), 52, "darkoak", false) end
	-- the merchant's stall: counter, posts, a striped awning in the reign's gold and red, a rack of the weapons he sells, a shield,
	-- a suit of armour on its stand, his sign, and the merchant himself behind the counter
	local M = R.frame(mdl, C.MERCHANT, 0, 0, 0)
	M.b(-44, 0, -24, 88, 15, 12, "spruce"); M.b(-46, 15, -26, 92, 2, 16, "darkoak")
	M.b(-46, 0, -26, 92, 3, 16, "darkoak")
	for _, q in ipairs({ { -48, -28 }, { 44, -28 }, { -48, 24 }, { 44, 24 } }) do M.b(q[1], 0, q[2], 4, 58, 4, "log") end
	for i = 0, 10 do M.b(-50 + i * 9.2, 58, -32, 9.2, 2, 62, (i % 2 == 0) and "red" or "yellow") end
	M.b(-50, 54, -33, 101, 4, 2, "darkoak")
	M.b(-48, 0, 26, 96, 50, 4, "darkoak"); M.b(-48, 22, 22, 96, 2, 4, "log")
	local kinds = { "longsword", "battleaxe", "spear", "halberd", "lance" }
	for i, k in ipairs(kinds) do PEOPLE.weapon(mdl, M.at(-40 + (i - 1) * 13, 3, 20) * CFrame.Angles(0, 0, math.rad(-6)), k) end
	if R.W3 then R.W3.shield(mdl, M.at(30, 24, 21.5) * CFrame.Angles(0, math.pi, 0), "heater", BAN[1], BAN[2], BAN[3]) end
	PEOPLE.build(mdl, M.at(36, 0.6, 6) * CFrame.Angles(0, math.pi, 0), { armor = { light = "eef2f6", base = "c4cbd3", dark = "7c8590" } })
	M.b(32, 0, 2, 8, 1, 8, "darkoak")
	plaque(M, -32, 38, -28.4, 64, 12, "Merchant", "Weapons, shields, armour")
	-- the merchant, drawn with the character builder (clients only)
	pcall(function()
		local RPChar = require(script.Parent:WaitForChild("RPChar", 2))
		local Looks = require(script.Parent:WaitForChild("RPLooks", 2))
		local look = Looks.default()
		look.beard, look.hairStyle, look.hair, look.outfit, look.shirt = "full", "short", Looks.HAIR[2], "squire", "8a2a2a"
		local npc = RPChar.build(mdl, CFrame.new(), Looks.toChar(Looks.clean(look) or look))
		npc.Name = "MerchantNPC"
		npc.PrimaryPart = npc:FindFirstChild("Torso")
		npc:PivotTo(M.at(-6, 0, 4) * CFrame.new(0, 18 * P, 0))
	end)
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

-- the Grand Hall and the passages of each quarter, drawn on the clients (the walk parts carry the players)
function C.buildPassages(R)
	local hm = Instance.new("Model")
	hm.Name = "Grand Hall"
	drawLobby(R, hm, Q.hall)
	passageCollide(hm)
	local models = { hm }
	for _, lv in ipairs(C.LEVELS) do
		if not lv.lobby then
			local mdl = Instance.new("Model")
			mdl.Name = lv.name .. " passages"
			for _, g in ipairs(C.GALLERIES) do if g.level == lv then drawGallery(R, mdl, g) end end
			passageCollide(mdl)
			models[#models + 1] = mdl
		end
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
	front(R, F, W, H, room.wall, room.name, THEME[room.level.key].trim, SUB[key])
	if key == "throne" then -- the throne can be sat on (the capture itself comes with lot 5)
		local seat = Instance.new("Seat")
		seat.Name = "ThroneSeat"; seat.Anchored = true; seat.Transparency = 1; seat.CanCollide = false
		seat.Size = Vector3.new(16 * P, 1 * P, 12 * P)
		seat.CFrame = at(key, W / 2, 23, D - 15)
		seat.Parent = mdl
	end
	collide(mdl)
	soften(mdl)
	fill(mdl, room)
	mdl.Parent = parent
	return mdl
end
C.soften = function(m) soften(m) end
return C
