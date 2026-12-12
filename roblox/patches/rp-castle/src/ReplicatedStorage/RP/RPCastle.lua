-- RPCastle: the whole castle of the doc, 40 rooms on six levels, each built exactly like the renders (roblox/tools/RPScenes.lua)
-- at a fixed place: no randomness anywhere (decor seeds are fixed, textures are hashed). The painted people of the renders are left out
-- (players fill the rooms); the armour on plinths stays, as plain voxel suits. Every room is closed (a front wall with its door).
-- Doors: each room's door leads to the Grand Hall; the hall's back door leads to the Throne Room, its gate opens the castle map.
-- The server only reads the table (safety floors, spawn); the clients build a room when someone enters it (pixel textures live there).
local C = {}
local P, B = 0.16, 16
C.P, C.B = P, B
local function hx(h) return Color3.fromHex(h) end
-- generated from roblox/tools/RPScenes.lua: every room's shell (blocks) and wall, placed level by level (fixed, no randomness)
C.LEVELS = {
	{ name = "Ground floor", rooms = {
		{ key = "hall", name = "Grand Hall", w = 14, d = 10, h = 6, wall = "stonebrick", base = CFrame.new(0, 60, 0) },
		{ key = "banquet", name = "Banquet Hall", w = 14, d = 10, h = 5, wall = "stonebrick", base = CFrame.new(65.84, 60, 0) },
		{ key = "tavern", name = "Tavern", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(131.68, 60, 0) },
		{ key = "market", name = "Covered Market", w = 14, d = 10, h = 5, wall = "stonebrick", base = CFrame.new(192.4, 60, 0) },
		{ key = "chapel", name = "Chapel", w = 12, d = 12, h = 6, wall = "stonebrick", base = CFrame.new(258.24, 60, 0) },
		{ key = "infirmary", name = "Infirmary", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(318.96, 60, 0) },
		{ key = "baths", name = "Baths", w = 12, d = 10, h = 5, wall = "stonebrick", base = CFrame.new(379.68, 60, 0) },
		{ key = "forge", name = "Forge", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(440.4, 60, 0) },
		{ key = "armoury", name = "Armoury", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(501.12, 60, 0) },
		{ key = "carpentry", name = "Carpentry", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(561.84, 60, 0) },
		{ key = "tailorshop", name = "Tailor's Workshop", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(622.56, 60, 0) },
		{ key = "training", name = "Training Hall", w = 14, d = 10, h = 6, wall = "stonebrick", base = CFrame.new(683.28, 60, 0) }
	} },
	{ name = "Noble floor", rooms = {
		{ key = "throne", name = "Throne Room", w = 14, d = 11, h = 6, wall = "stonebrick", base = CFrame.new(0, 140, 0) },
		{ key = "antechamber", name = "Antechamber", w = 12, d = 7, h = 5, wall = "stonebrick", base = CFrame.new(65.84, 140, 0) },
		{ key = "gallery", name = "Banner Gallery", w = 16, d = 6, h = 5, wall = "stonebrick", base = CFrame.new(126.56, 140, 0) },
		{ key = "council", name = "Council Room", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(197.52, 140, 0) },
		{ key = "ballroom", name = "Ballroom", w = 16, d = 11, h = 6, wall = "stonebrick", base = CFrame.new(258.24, 140, 0) },
		{ key = "trophies", name = "Trophy Room", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(329.2, 140, 0) },
		{ key = "royal", name = "Royal Apartments", w = 12, d = 10, h = 5, wall = "stonebrick", base = CFrame.new(389.92, 140, 0) },
		{ key = "wintergarden", name = "Winter Garden", w = 12, d = 10, h = 6, wall = "stonebrick", base = CFrame.new(450.64, 140, 0) }
	} },
	{ name = "Floor of learning", rooms = {
		{ key = "library", name = "Library", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(0, 100, 0) },
		{ key = "scriptorium", name = "Scriptorium", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(60.72, 100, 0) },
		{ key = "alchemy", name = "Alchemy Lab", w = 11, d = 9, h = 5, wall = "darkbrick", base = CFrame.new(121.44, 100, 0) },
		{ key = "jeweler", name = "Jeweller's Workshop", w = 10, d = 8, h = 4, wall = "stonebrick", base = CFrame.new(179.6, 100, 0) },
		{ key = "music", name = "Music Room", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(235.2, 100, 0) }
	} },
	{ name = "Towers", rooms = {
		{ key = "tower", name = "Bell Tower", w = 9, d = 9, h = 7, wall = "stonebrick", base = CFrame.new(0, 220, 0) },
		{ key = "magetower", name = "Mage Tower", w = 9, d = 9, h = 7, wall = "stonebrick", base = CFrame.new(53.04, 220, 0) },
		{ key = "archives", name = "Archive Tower", w = 9, d = 9, h = 7, wall = "stonebrick", base = CFrame.new(106.08, 220, 0) },
		{ key = "bannertower", name = "Banner Tower", w = 9, d = 9, h = 7, wall = "stonebrick", base = CFrame.new(159.12, 220, 0) }
	} },
	{ name = "Cellars", rooms = {
		{ key = "kitchen", name = "Kitchens", w = 12, d = 9, h = 5, wall = "bricks", base = CFrame.new(0, 20, 0) },
		{ key = "bakery", name = "Bakery", w = 10, d = 8, h = 4, wall = "stonebrick", base = CFrame.new(60.72, 20, 0) },
		{ key = "cellar", name = "Cellar", w = 12, d = 9, h = 4, wall = "stonebrick", base = CFrame.new(116.32, 20, 0) },
		{ key = "cistern", name = "Cistern", w = 12, d = 9, h = 4, wall = "stonebrick", base = CFrame.new(177.04, 20, 0) },
		{ key = "dungeon", name = "Dungeon", w = 12, d = 8, h = 4, wall = "darkbrick", base = CFrame.new(237.76, 20, 0) },
		{ key = "crypt", name = "Crypts", w = 12, d = 9, h = 4, wall = "darkbrick", base = CFrame.new(298.48, 20, 0) },
		{ key = "treasury", name = "Treasury", w = 10, d = 8, h = 4, wall = "stonebrick", base = CFrame.new(359.2, 20, 0) },
		{ key = "secret", name = "Secret Passages", w = 12, d = 6, h = 4, wall = "darkbrick", base = CFrame.new(414.8, 20, 0) }
	} },
	{ name = "Bedroom floors", rooms = {
		{ key = "corridor", name = "Bedroom Corridor", w = 16, d = 6, h = 5, wall = "stonebrick", base = CFrame.new(0, 180, 0) },
		{ key = "bedroom", name = "Bedroom", w = 10, d = 8, h = 5, wall = "stonebrick", base = CFrame.new(70.96, 180, 0) },
		{ key = "salon", name = "Faction Salon", w = 12, d = 9, h = 5, wall = "stonebrick", base = CFrame.new(126.56, 180, 0) }
	} },
}

C.ROOMS, C.ORDER = {}, {}
for _, lv in ipairs(C.LEVELS) do
	for _, r in ipairs(lv.rooms) do r.level = lv.name; C.ROOMS[r.key] = r; C.ORDER[#C.ORDER + 1] = r.key end
end
local function at(key, x, y, z) return C.ROOMS[key].base * CFrame.new(x * P, y * P, z * P) end
C.at = at
function C.size(key) local r = C.ROOMS[key] return r.w * B, r.d * B, r.h * B end
-- where you stand when you arrive: just inside the room's door, looking in
function C.arrive(key)
	local W = C.size(key)
	return at(key, W / 2, 6, 26) * CFrame.Angles(0, math.pi, 0)
end
function C.spawnCF() return C.arrive("hall") end
-- the doors of a room: { at = CFrame of the prompt, label, to = room key or "map" }
function C.doors(key)
	local W, D = C.size(key)
	local list = {}
	if key == "hall" then
		list[1] = { at = at(key, W / 2, 20, 6), label = "Castle Map", action = "Open", to = "map" }
		list[2] = { at = at(key, W / 2, 20, D - 6), label = "Throne Room", action = "Enter", to = "throne" }
	else
		list[1] = { at = at(key, W / 2, 20, 6), label = "Grand Hall", action = "Enter", to = "hall" }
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

-- a front wall with a door in its middle (the shell has none: the renders look in from there)
local function front(R, F, W, H, wall)
	F.b(-B, 0, -B, W + 2 * B, H, B, wall)
	R.FUR.door(F.sub(W, 0, 0, 2), W / 2 - 16, 0)
	F.b(0, 0, 0, W, 4, 2, wall == "stonebrick" and "cobble" or wall)
end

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

local R, S
function C.build(key, parent)
	local RP = script.Parent
	if not R then
		R = require(RP:WaitForChild("RPRooms"))
		R.W3 = require(RP:WaitForChild("RPWeapons"))
		S = require(RP:WaitForChild("RPScenes"))
	end
	local room = C.ROOMS[key]
	local mdl = Instance.new("Model")
	mdl.Name = room.name
	S[key](mdl, room.base, PEOPLE, R)
	local F = R.frame(mdl, room.base, 0, 0, 0)
	local W, D, H = C.size(key)
	front(R, F, W, H, room.wall)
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
return C
