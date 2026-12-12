-- RPCastle: the whole castle of the doc, walked on foot. Six levels stacked 24 studs apart; on each one a gallery runs east,
-- lined with rooms on its north and south sides (each room opens on it through an arch, no door), and at its west end the
-- Great Stair climbs from the cellars to the towers (two straight flights per level, a landing between them).
-- Every room is built exactly like its render (roblox/tools/RPScenes.lua) at a fixed place: no randomness anywhere. The painted
-- people of the renders are left out (players fill the rooms); the armour on plinths stays, as plain voxel suits.
-- The server reads the tables (safety floors, stair ramps, spawn); the clients draw everything (pixel textures live there).
-- Units: px (1 px = 0.16 stud, a block is 16 px). Level frame: x east along the gallery, y up, z north.
local C = {}
local P, B = 0.16, 16
C.P, C.B = P, B
local STEP = 150 -- px from one level to the next (24 studs)
local CD = 80 -- gallery width
local CH = 64 -- gallery height
local GAP = 32 -- wall between two rooms (a torch hangs there)
local LAND, RUN = 40, 150 -- stair landing and flight length; the stair hall runs west from x = 0 to x = -(LAND + RUN + LAND)
C.STEP, C.CD, C.CH = STEP, CD, CH
local function hx(h) return Color3.fromHex(h) end

-- every room: name, size in blocks (from its render) and wall
local DATA = {
	hall = { "Grand Hall", 14, 10, 6, "stonebrick" }, banquet = { "Banquet Hall", 14, 10, 5, "stonebrick" },
	tavern = { "Tavern", 12, 9, 5, "stonebrick" }, market = { "Covered Market", 14, 10, 5, "stonebrick" },
	chapel = { "Chapel", 12, 12, 6, "stonebrick" }, infirmary = { "Infirmary", 12, 9, 5, "stonebrick" },
	baths = { "Baths", 12, 10, 5, "stonebrick" }, forge = { "Forge", 12, 9, 5, "stonebrick" },
	armoury = { "Armoury", 12, 9, 5, "stonebrick" }, carpentry = { "Carpentry", 12, 9, 5, "stonebrick" },
	tailorshop = { "Tailor's Workshop", 12, 9, 5, "stonebrick" }, training = { "Training Hall", 14, 10, 6, "stonebrick" },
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
-- the six levels, bottom to top; rooms listed west to east (the plan of the doc)
C.LEVELS = {
	{ key = "cellars", name = "Cellars", y = 20, floor = "cobble",
		north = { "kitchen", "bakery", "cellar", "cistern" }, south = { "treasury", "dungeon", "crypt", "secret" } },
	{ key = "ground", name = "Ground floor", y = 44, floor = "tile",
		north = { "hall", "banquet", "tavern", "market", "chapel", "infirmary" }, south = { "training", "armoury", "forge", "carpentry", "tailorshop", "baths" } },
	{ key = "learning", name = "Floor of learning", y = 68, floor = "spruce",
		north = { "library", "scriptorium", "music" }, south = { "alchemy", "jeweler" } },
	{ key = "noble", name = "Noble floor", y = 92, floor = "checker",
		north = { "throne", "antechamber", "council", "royal" }, south = { "gallery", "ballroom", "trophies", "wintergarden" } },
	{ key = "bedrooms", name = "Bedroom floor", y = 116, floor = "oak",
		north = { "corridor", "bedroom" }, south = { "salon" } },
	{ key = "towers", name = "Towers", y = 140, floor = "cobble",
		north = { "tower", "magetower" }, south = { "archives", "bannertower" } },
}

-- place every room along its gallery: north rooms face south, south rooms are turned round to face north
C.ROOMS, C.ORDER = {}, {}
for li, lv in ipairs(C.LEVELS) do
	lv.index = li
	lv.base = CFrame.new(0, lv.y, 0)
	lv.rooms = {}
	local ends = {}
	for _, side in ipairs({ "north", "south" }) do
		local x = B
		local row = {}
		for _, key in ipairs(lv[side]) do
			local d = DATA[key]
			local r = { key = key, name = d[1], w = d[2], d = d[3], h = d[4], wall = d[5], level = lv, side = side }
			local W = r.w * B
			if side == "north" then
				r.base = lv.base * CFrame.new(x * P, 0, 0)
			else
				r.base = lv.base * CFrame.new((x + W) * P, 0, (-CD - 2 * B) * P) * CFrame.Angles(0, math.pi, 0)
			end
			r.x0, r.x1 = x - B, x + W + B -- its walls along the gallery
			row[#row + 1] = r
			lv.rooms[#lv.rooms + 1] = r
			C.ROOMS[key] = r
			C.ORDER[#C.ORDER + 1] = key
			x = x + W + 2 * B + GAP
		end
		lv[side .. "Rooms"] = row
		ends[side] = x - GAP
	end
	lv.xe = math.max(ends.north, ends.south) -- east end of the gallery
end
local TOP = #C.LEVELS

local function at(key, x, y, z) return C.ROOMS[key].base * CFrame.new(x * P, y * P, z * P) end
C.at = at
function C.size(key) local r = C.ROOMS[key] return r.w * B, r.d * B, r.h * B end
-- where you stand when you come in: just inside the arch, looking in
function C.arrive(key)
	local W = C.size(key)
	return at(key, W / 2, 6, 26) * CFrame.Angles(0, math.pi, 0)
end
function C.spawnCF() return C.arrive("hall") end
function C.doors() return {} end -- no doors any more: every room opens on its gallery

-- where a point is: a room key, or nil plus the level and the place ("gallery" or "stair")
function C.where(pos: Vector3)
	for key, room in pairs(C.ROOMS) do
		local W, D, H = C.size(key)
		local l = room.base:PointToObjectSpace(pos) / P
		if l.X > -4 and l.X < W + 4 and l.Z > -2 and l.Z < D + 4 and l.Y > -20 and l.Y < H then return key, room.level.index, "room" end
	end
	for li, lv in ipairs(C.LEVELS) do
		local l = lv.base:PointToObjectSpace(pos) / P
		if l.Y > -20 and l.Y < STEP - 20 and l.Z > -2 * B - CD and l.Z < 0 and l.X > -(LAND + RUN + LAND) - B and l.X < lv.xe + B then
			return nil, li, (l.X < -LAND) and "stair" or "gallery"
		end
	end
	return nil, nil, nil
end

-- the invisible floors and ramps players walk on in the galleries and the stair (the server makes them, they replicate)
local function box(lv, x, y, z, w, h, d)
	return { cf = lv.base * CFrame.new((x + w / 2) * P, (y + h / 2) * P, (z + d / 2) * P), size = Vector3.new(w, h, d) * P }
end
local function ramp(lv, xa, ya, xb, yb, z0, z1)
	local zc = (z0 + z1) / 2
	local a, b = Vector3.new(xa, ya, zc) * P, Vector3.new(xb, yb, zc) * P
	local t = 4 * P
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -t / 2, 0)
	return { cf = lv.base * cf, size = Vector3.new((z1 - z0) * P, t, (b - a).Magnitude) }
end
-- stair lanes: flights up run west in the south lane, then back east in the north lane; a wall between them
local LS0, LS1, LN0, LN1 = -CD - B, -B - CD / 2 - 2, -B - CD / 2 + 2, -B
function C.walk()
	local list = {}
	for li, lv in ipairs(C.LEVELS) do
		list[#list + 1] = box(lv, -LAND - 5, -32, -CD - B, lv.xe + LAND + 5 + B, 32, CD)
		if li < TOP then
			list[#list + 1] = ramp(lv, -LAND + 5, 0, -LAND - RUN + 5, STEP / 2, LS0, LS1)
			list[#list + 1] = box(lv, -2 * LAND - RUN - 5, STEP / 2 - 32, -CD - B, LAND + 10, 32, CD)
			list[#list + 1] = ramp(lv, -LAND - RUN - 5, STEP / 2, -LAND - 5, STEP, LN0, LN1)
		end
		if li == 1 then list[#list + 1] = box(lv, -2 * LAND - RUN, -32, -CD - B, LAND + RUN, 32, CD) end
		if li == TOP then
			list[#list + 1] = box(lv, -2 * LAND - RUN, -32, -CD - B, LAND, 32, CD)
			list[#list + 1] = box(lv, -LAND - RUN, -32, LS0, RUN, 32, LS1 - LS0)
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
		if d:IsA("PointLight") then d.Brightness = math.min(d.Brightness, 0.45); d.Range = math.min(d.Range, 12); d.Color = d.Color:Lerp(Color3.new(1, 1, 1), 0.55)
		elseif d:IsA("SurfaceLight") then d.Brightness = 0.3 end
	end
end

-- a carved name board (rooms over their arch, levels at the stair landings)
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

-- the front wall of a room: an open arch in its middle with a dark oak frame and the room's name over it
local function front(R, F, W, H, wall, name)
	local o0, o1 = W / 2 - 16, W / 2 + 16
	F.b(-B, 0, -B, o0 + B, H, B, wall)
	F.b(o1, 0, -B, W + B - o1, H, B, wall)
	F.b(o0, 48, -B, 32, H - 48, B, wall)
	F.b(o0 - 3, 0, -B - 1, 4, 50, B + 2, "darkoak"); F.b(o1 - 1, 0, -B - 1, 4, 50, B + 2, "darkoak")
	F.b(o0 - 3, 47, -B - 1, 38, 4, B + 2, "darkoak")
	local trim = wall == "stonebrick" and "cobble" or wall
	F.b(0, 0, 0, o0 - 3, 4, 2, trim); F.b(o1 + 3, 0, 0, W - o1 - 3, 4, 2, trim)
	sign(F, W / 2 - 24, 53, -B - 2.2, 48, 9, name)
end

-- the galleries and the Great Stair, drawn on the clients (the walk parts above carry the players)
function C.buildPassages(R, parent)
	local FUR = R.FUR
	local models = {}
	for li, lv in ipairs(C.LEVELS) do
		local mdl = Instance.new("Model")
		mdl.Name = lv.name .. " gallery"
		local F = R.frame(mdl, lv.base, 0, 0, 0)
		local xe = lv.xe
		local wall = "stonebrick"
		-- floor, runner, ceiling and beams
		F.b(-LAND, -B, -CD - B, xe + LAND, B, CD, lv.floor)
		F.b(0, 0, -B - CD / 2 - 8, xe, 1, 16, "red")
		F.b(0, 0, -B - CD / 2 - 10, xe, 1, 2, "yellow"); F.b(0, 0, -B - CD / 2 + 8, xe, 1, 2, "yellow")
		F.b(-LAND, CH, -CD - B, xe + LAND, B / 2, CD, "darkoak")
		for x = 0, xe - 8, 64 do F.b(x, CH - 6, -CD - B, 8, 6, CD, "log") end
		-- walls between the rooms, each with a torch, and the east end
		for _, side in ipairs({ "north", "south" }) do
			local row = lv[side .. "Rooms"]
			local z, rot, tz = -B, 0, -B - 3
			if side == "south" then z, rot, tz = -CD - 2 * B, 2, -CD - B + 3 end
			local cuts = {}
			for i = 1, #row - 1 do cuts[#cuts + 1] = { row[i].x1, row[i + 1].x0 } end
			cuts[#cuts + 1] = { row[#row].x1, xe }
			for i, c in ipairs(cuts) do
				if c[2] > c[1] then
					F.b(c[1], 0, z, c[2] - c[1], CH + 8, B, wall)
					if i < #cuts or c[2] - c[1] >= 24 then
						local xc = (c[1] + c[2]) / 2
						FUR.torch(F.sub(rot == 2 and xc + 1 or xc - 1, 0, tz, rot), 0, 30, 0)
					end
				end
			end
		end
		F.b(xe, -B, -CD - 2 * B, B, CH + 3 * B / 2, CD + 2 * B, wall)
		for x = 96, xe - 48, 192 do FUR.chandelier(F, x, CH - 26, -B - CD / 2, 12) end
		-- the stair hall: north, south and west walls, the wall between the lanes
		local y0 = (li == 1) and -B or 0
		local y1 = (li == TOP) and CH + B / 2 or STEP
		local sx = -(2 * LAND + RUN)
		F.b(sx - B, y0, -B, -sx + B, y1 - y0, B, wall)
		F.b(sx - B, y0, -CD - 2 * B, -sx + B, y1 - y0, B, wall)
		F.b(sx - B, y0, -CD - B, B, y1 - y0, CD, wall)
		F.b(-LAND - RUN, y0, LS1, RUN, y1 - y0, LN0 - LS1, "cobble")
		if li == 1 then F.b(sx, -B, -CD - B, -sx - LAND, B, CD, "cobble") end
		if li == TOP then
			F.b(sx - B, CH, -CD - 2 * B, -sx + B - LAND, B / 2, CD + 2 * B, "darkoak")
			F.b(sx, -B, -CD - B, LAND, B, CD, "cobble")
			F.b(-LAND - RUN, -B, LS0, RUN, B, LS1 - LS0, "cobble")
		end
		if li < TOP then
			for i = 0, 14 do
				F.b(-LAND - 10 * (i + 1), (i + 1) * 5 - 20, LS0, 10, 20, LS1 - LS0, "cobble").Name = "Step"
				F.b(-LAND - RUN + 10 * i, STEP / 2 + (i + 1) * 5 - 20, LN0, 10, 20, LN1 - LN0, "cobble").Name = "Step"
			end
			F.b(sx, STEP / 2 - B, -CD - B, LAND, B, CD, "cobble")
			FUR.torch(F.sub(sx + 3, STEP / 2, -B - CD / 2 + 1, 3), 0, 30, 0)
		end
		FUR.torch(F.sub(-LAND / 2 - 1, 0, -B - 3, 0), 0, 30, 0)
		-- the level's name on the south wall of the landing, facing the rooms' side
		sign(F.sub(0, 0, 0, 2), -4, 44, CD + B - 2.2, LAND + 8, 10, lv.name).Name = "LevelSign"
		-- collisions: walls and floors stop players, small things and the steps (the ramps carry them) do not
		for _, p in ipairs(mdl:GetDescendants()) do
			if p:IsA("BasePart") then
				local sz = p.Size
				local small = math.max(sz.X, sz.Y, sz.Z) < 0.7
				p.CanCollide = not (p.Name == "Step" or p.Name == "Flame" or p.Name == "fire" or small)
				p.CanQuery = p.CanCollide
				p.CastShadow = not small
			end
		end
		models[li] = mdl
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
	S[key](mdl, room.base, PEOPLE, R)
	local F = R.frame(mdl, room.base, 0, 0, 0)
	local W, D, H = C.size(key)
	front(R, F, W, H, room.wall, room.name)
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
