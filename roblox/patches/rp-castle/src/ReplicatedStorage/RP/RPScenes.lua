-- RPScenes: the seven rooms of the castle, furnished by hand at the size they are built (grown 1.4 times, RPRooms.shell): every
-- prop has its place, nothing is laid at random. Each room shares the same finish (a plank wainscot with its rail, stone pilasters
-- with a torch on every other one, beams under the ceiling) and then has what it is for: the Forge and the Armoury a work place at
-- each of their four stations (RPJobs.STATIONS, where the server puts the prompts), the Training Hall its ring, the Throne Room
-- and the Antechamber the guard and the pomp of the reign, the Tavern its bar, the Bedroom its beds. Units: px (16 px a block).
-- In a room's frame x runs along the front wall (the arch is in its middle, x = W/2), z goes in, the back wall is at z = D.
local RS = game:GetService("ReplicatedStorage")
local JOBS = require(RS:WaitForChild("RP"):WaitForChild("RPJobs"))
local S = {}
local function hx(h) return Color3.fromHex(h) end
local PLATE = { pat = "plate", base = "a8b0ba", light = "dfe5ec", dark = "6f7781", extra = "3a3f46", gauntlet = true, sabaton = true }
local IRON = { pat = "plate", base = "8b929c", light = "b8c0c8", dark = "5d636c", extra = "3a3f46", gauntlet = true, sabaton = true }
local GOLD = { pat = "plate", base = "d4af37", light = "f0d878", dark = "9a7a20", extra = "a3202a", gauntlet = true, sabaton = true }
local BRIG = { pat = "brig", base = "8a2a2a", light = "a83a3a", dark = "5a1a1a", extra = "eac344" }
local SHIELDS = { { "2a4aa8", "e8e2cc", "chevron" }, { "a3202a", "eac344", "bend" }, { "2f7a3a", "eac344", "pale" }, { "6a2c8a", "e8e2cc", "cross" }, { "2a2830", "e2b43c", "fess" } }
local FACE_E = CFrame.Angles(0, -math.pi / 2, 0) -- a weapon or a suit turned to face +x

-- ===== shared pieces =====
-- a frame on a wall, local -z pointing into the room: the back wall at x = t, or the left / right wall at z = t
local function wall(F, side, t, W, D)
	if side == "back" then return F.sub(t, 0, D, 0) elseif side == "left" then return F.sub(0, 0, t, 3) end
	return F.sub(W, 0, t, 1)
end
-- a prop or a wall piece of RPRooms, placed by hand
local function prop(F, R, root, name, x, z, rot)
	local P2 = F.sub(x, 0, z, rot or 0)
	P2.root = root
	R.PROPS[name].f(P2, R)
end
local function onWall(F, R, root, name, side, t, y, W, D, seed)
	local P2 = wall(F, side, t, W, D)
	P2.root = root
	R.WALLS[name].f(P2.sub(0, y, 0), R, seed or 1)
end
-- the finish: a plank wainscot with a rail round the three walls, stone pilasters where asked (with a torch on every other one)
local function finish(F, R, W, D, H, o)
	local wood, stone = o.wood or "spruce", o.stone or "cobble"
	F.b(0, 0, D - 1.5, W, 20, 1.5, wood); F.b(0, 20, D - 2.5, W, 2.5, 2.5, "darkoak")
	F.b(0, 0, 3, 1.5, 20, D - 4.5, wood); F.b(0, 20, 3, 2.5, 2.5, D - 5.5, "darkoak")
	F.b(W - 1.5, 0, 3, 1.5, 20, D - 4.5, wood); F.b(W - 2.5, 20, 3, 2.5, 2.5, D - 5.5, "darkoak")
	local n = 0
	for _, side in ipairs({ "back", "left", "right" }) do
		for _, t in ipairs(o[side] or {}) do
			local Sf = wall(F, side, t, W, D)
			Sf.b(-5, 0, -5, 10, H - 12, 5, stone); Sf.b(-6.5, 0, -6.5, 13, 7, 6.5, stone); Sf.b(-6.5, H - 19, -6.5, 13, 7, 6.5, stone)
			n += 1
			if n % 2 == 1 then R.FUR.torch(Sf.sub(0, 0, -5), 0, 40, 0) end
		end
	end
end
local function anvil(F, x, z)
	F.b(x - 6, 0, z - 6, 12, 8, 12, { "log", "logtop" })
	F.b(x - 4, 8, z - 3, 8, 4, 6, "darkiron"); F.b(x - 10, 12, z - 4, 20, 4, 8, "darkiron"); F.b(x + 10, 13, z - 2.5, 5, 2, 5, "darkiron")
	local hot = F.b(x - 4, 16, z - 1, 9, 1, 2, nil, hx("ff8a3a")); hot.Name = "Flame"; hot.Material = Enum.Material.Neon
	F.b(x - 8, 16, z + 1.5, 6, 1.5, 1.5, "darkoak"); F.b(x - 9, 16, z + 0.8, 2.5, 3, 3, "darkiron")
end
local function forgeHearth(F, x, D, H, flip)
	F.b(x, 0, D - 42, 84, 20, 40, "bricks")
	F.b(x + 6, 20, D - 36, 72, 2, 30, "black")
	local fire = F.b(x + 12, 21, D - 32, 60, 3, 22, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff8a30"); l.Range = 34; l.Brightness = 2.6; l.Parent = fire
	F.b(x, 20, D - 42, 8, 26, 6, "bricks"); F.b(x + 76, 20, D - 42, 8, 26, 6, "bricks")
	F.b(x - 2, 46, D - 44, 88, 8, 42, "bricks"); F.b(x + 6, 54, D - 36, 72, 6, 34, "bricks")
	F.b(x + 20, 60, D - 28, 44, H - 60, 26, "bricks")
	-- the bellows on its outer side
	local bx = flip and (x - 18) or (x + 86)
	F.b(bx, 0, D - 34, 14, 8, 22, "darkoak"); F.b(bx + 1, 8, D - 33, 12, 5, 20, nil, hx("6a4a2a")); F.b(bx + 1, 13, D - 33, 12, 2, 20, "darkoak")
	F.b(bx + 5, 15, D - 40, 4, 2, 10, "darkoak")
end
local function painting(F, R, side, t, y, W, D, seed)
	local Sf = wall(F, side, t, W, D)
	Sf.b(-14, y, -1.6, 28, 22, 1.6, "darkoak")
	R.decal(Sf.b(-12.5, y + 1.5, -2.2, 25, 19, 0.6, nil, Color3.new(1, 1, 1)), "Front", "paint" .. seed, 19, 15, R.paintingPx(seed))
end
local function brazier(F, x, z)
	F.b(x - 2, 0, z - 2, 4, 14, 4, "darkiron"); F.b(x - 7, 14, z - 7, 14, 3, 14, "darkiron"); F.b(x - 8, 17, z - 8, 16, 2, 16, "darkiron")
	local fire = F.b(x - 5, 19, z - 5, 10, 5, 10, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ffa040"); l.Range = 26; l.Brightness = 2; l.Parent = fire
end
local function plinth(root, C, F, x, z, armor, head, plume, yaw)
	F.b(x - 9, 0, z - 9, 18, 6, 18, "quartz"); F.b(x - 10, 0, z - 10, 20, 2, 20, "quartz")
	C.build(root, F.at(x, 6, z) * CFrame.Angles(0, yaw or 0, 0), { armor = armor, head = head, plume = plume })
end
local function mug(F, x, y, z) F.b(x, y, z, 3, 4, 3, "darkoak"); F.b(x + 0.5, y + 3.6, z + 0.5, 2, 0.6, 2, nil, hx("e8d8a8")) end
local function stations(W, D)
	local out = {}
	for i, f in ipairs(JOBS.STATIONS) do out[i] = { W * f[1], D * f[2] } end
	return out
end

-- ===== the Forge: two great hearths, an anvil at each station, the tools, the iron and the coal =====
S.forge = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "stonebrick")
	finish(F, R, W, D, H, { wood = "spruce", left = { 40, D - 40 }, right = { 40, D - 40 } })
	forgeHearth(F, 22, D, H, true)
	forgeHearth(F, W - 106, D, H, false)
	F.b(20, 0.2, D - 64, W - 40, 0.6, 18, "darkbrick") -- the scorched floor before the hearths
	-- between them: the quench trough and the tool wall
	local mx = W / 2
	F.b(mx - 26, 0, D - 24, 52, 11, 18, "spruce"); F.b(mx - 24, 10, D - 22, 48, 0.6, 14, nil, hx("3a5a7a"))
	F.b(mx - 34, 40, D - 3, 68, 3, 3, "darkoak"); F.b(mx - 34, 26, D - 3, 68, 2, 2, "darkoak")
	for i = 0, 5 do
		local x = mx - 28 + i * 11
		if i % 2 == 0 then F.b(x, 27, D - 4, 1.6, 12, 1.6, "darkoak"); F.b(x - 2, 37, D - 4.8, 5.6, 3.4, 3.4, "darkiron")
		else F.b(x, 26, D - 4, 1, 14, 1, "darkiron"); F.b(x + 2, 26, D - 4, 1, 14, 1, "darkiron"); F.b(x - 0.5, 38, D - 4.2, 4, 2, 1.4, "darkiron") end
	end
	-- an anvil at each work station
	for _, s in ipairs(stations(W, D)) do anvil(F, s[1], s[2]) end
	-- the left wall: the blades waiting for their hilts, on a rack
	F.b(0, 0, 70, 6, 3, 80, "darkoak"); F.b(0, 30, 70, 6, 3, 80, "darkoak")
	for i, k in ipairs({ "sword", "longsword", "battleaxe", "mace", "hatchet", "sword" }) do C.weapon(root, F.at(7, 3, 76 + (i - 1) * 13) * FACE_E, k) end
	-- the right wall: bars of iron, the coal, the ore, the grindstone
	for row = 0, 3 do F.b(W - 34, row * 3, 66 + (row % 2) * 2, 26, 3, 12, "iron") end
	F.b(W - 44, 0, 92, 36, 6, 30, "black"); F.b(W - 38, 6, 98, 24, 5, 18, "black"); F.b(W - 32, 11, 103, 12, 3, 8, "black")
	F.b(W - 26, 0, 130, 16, 16, 16, "crate"); F.b(W - 24, 16, 132, 12, 4, 12, nil, hx("6a5a4a"))
	F.b(W - 62, 0, 30, 3, 16, 3, "log"); F.b(W - 48, 0, 30, 3, 16, 3, "log"); F.b(W - 59, 14, 30.5, 11, 2, 2, "log")
	F.b(W - 56, 6, 25, 4, 18, 12, "cobble")
	prop(F, R, root, "firewood", 30, 34, 0)
	FU.barrel(F, 12, 50); F.b(13, 15, 51, 12, 0.6, 12, nil, hx("3a5a7a"))
	FU.chandelier(F, W / 3, H - 26, D / 2, 12); FU.chandelier(F, W * 2 / 3, H - 26, D / 2, 12)
end

-- ===== the Armoury: four suits on plinths, a workbench at each station, helmets on shelves, a wall of shields =====
S.armoury = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "stonebrick")
	finish(F, R, W, D, H, { wood = "darkoak", back = { 64, W - 64 }, left = { 30 }, right = { 30 } })
	plinth(root, C, F, 34, D - 24, IRON, "kettle")
	plinth(root, C, F, 96, D - 24, BRIG, "helm")
	plinth(root, C, F, W - 96, D - 24, PLATE, "greathelm", "c8263a")
	plinth(root, C, F, W - 34, D - 24, GOLD, "crowned")
	FU.window(F, W / 2 - 16, 30, D - 1, 32, 42)
	R.banner(F, W / 2 - 12, 74, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.2)
	FU.rug(F, W / 2 - 40, 40, 80, 120, "red", "yellow")
	-- a workbench at each station: a breastplate being riveted, a helm, the hammer
	for i, s in ipairs(stations(W, D)) do
		local x, z = s[1], s[2]
		FU.table(F.sub(x - 20, 0, z - 9), 40, 18, "darkoak", 16)
		F.b(x - 14, 16, z - 5, 12, 2, 9, "iron"); F.b(x - 12, 18, z - 4, 8, 1, 7, "iron")
		F.b(x + 2, 16, z - 3, 7, 7, 7, (i % 2 == 0) and "darkiron" or "iron"); F.b(x + 2, 19.5, z - 3.6, 7, 1, 0.6, "black")
		F.b(x + 11, 16, z - 2, 6, 1.6, 2, "darkiron"); F.b(x + 13, 16, z - 4, 1.4, 1.4, 6, "darkoak")
	end
	-- the left wall: two shelves of helmets over a row of chests
	for _, y in ipairs({ 30, 50 }) do
		F.b(0, y, 50, 8, 2, 110, "darkoak")
		for z = 56, 150, 15 do F.b(1.5, y + 2, z, 6, 6, 6, (z % 2 == 0) and "iron" or "darkiron"); F.b(7.6, y + 5, z, 0.5, 1, 6, "black") end
	end
	for z = 56, 150, 22 do FU.chest(F, 2, z) end
	-- the right wall: shields in two rows
	if R.W3 then
		for row, y in ipairs({ 28, 52 }) do
			for k = 0, 5 do
				local c = SHIELDS[(k + row) % #SHIELDS + 1]
				R.W3.shield(root, wall(F, "right", 54 + k * 20, W, D).at(0, y, -1.6), ({ "heater", "kite", "round" })[k % 3 + 1], hx(c[1]), hx(c[2]), c[3])
			end
		end
	end
	prop(F, R, root, "weaponrack", W / 2 - 70, 14, 2)
	prop(F, R, root, "lancerack", W / 2 + 70, 14, 2)
	FU.chandelier(F, W / 3, H - 26, D / 2, 12); FU.chandelier(F, W * 2 / 3, H - 26, D / 2, 12)
end

-- ===== the Training Hall: a roped ring of sand, straw men, butts for the bow, racks and benches =====
S.training = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 10, 6, "spruce", "stonebrick")
	finish(F, R, W, D, H, { wood = "darkoak", back = { 40, W / 2 - 104, W / 2 + 104, W - 40 }, left = { 60, D - 50 }, right = { 60, D - 50 } })
	local x0, x1, z0, z1 = 56, W - 56, 56, D - 56
	F.b(x0, 0.2, z0, x1 - x0, 0.8, z1 - z0, "terracotta")
	F.b(x0 + 6, 0.4, z0 + 6, x1 - x0 - 12, 0.8, z1 - z0 - 12, "hay")
	-- the posts and ropes, open in the middle of the side facing the arch
	local function post(x, z) F.b(x - 2, 0, z - 2, 4, 22, 4, { "log", "logtop" }); F.b(x - 2.5, 22, z - 2.5, 5, 2, 5, "darkoak") end
	for i = 0, 6 do local x = x0 + (x1 - x0) * i / 6; post(x, z1); if math.abs(x - W / 2) > 30 then post(x, z0) end end
	for i = 1, 3 do local z = z0 + (z1 - z0) * i / 4; post(x0, z); post(x1, z) end
	for _, y in ipairs({ 10, 18 }) do
		F.b(x0, y, z1 - 0.5, x1 - x0, 1, 1, "hay"); F.b(x0 - 0.5, y, z0, 1, 1, z1 - z0, "hay"); F.b(x1 - 0.5, y, z0, 1, 1, z1 - z0, "hay")
		F.b(x0, y, z0 - 0.5, W / 2 - 24 - x0, 1, 1, "hay"); F.b(W / 2 + 24, y, z0 - 0.5, x1 - W / 2 - 24, 1, 1, "hay")
	end
	-- straw men in the four corners of the ring
	for _, q in ipairs({ { x0 + 30, z0 + 30 }, { x1 - 30, z0 + 30 }, { x0 + 30, z1 - 30 }, { x1 - 30, z1 - 30 } }) do
		local x, z = q[1], q[2]
		F.b(x - 2, 0, z - 2, 4, 30, 4, "log"); F.b(x - 8, 14, z - 5, 16, 16, 10, "hay"); F.b(x - 5, 30, z - 4, 10, 9, 8, "hay")
		F.b(x - 14, 25, z - 1.5, 28, 3, 3, "log"); F.b(x - 8, 21, z - 5.4, 16, 1.4, 0.6, nil, hx("a3202a"))
	end
	-- butts for the bow on the back wall, banners between
	for i, bx in ipairs({ W / 2 - 70, W / 2, W / 2 + 70 }) do
		F.b(bx - 14, 0, D - 12, 28, 26, 10, "hay"); F.b(bx - 16, 0, D - 13, 32, 3, 12, "darkoak")
		F.b(bx - 10, 6, D - 13, 20, 18, 1, "white"); F.b(bx - 7, 9, D - 13.6, 14, 12, 1, "red"); F.b(bx - 4, 12, D - 14.2, 8, 6, 1, "white"); F.b(bx - 1.5, 13.5, D - 14.8, 3, 3, 1, "yellow")
		if i < 3 then R.banner(F, bx + 23, 40, D - 4, hx("a3202a"), hx("eac344"), "chevron", 1.1) end
	end
	-- racks on the side walls, benches by the arch
	prop(F, R, root, "weaponrack", 6, 110, 3)
	prop(F, R, root, "lancerack", 6, 150, 3)
	prop(F, R, root, "weaponrack", W - 6, 110, 1)
	prop(F, R, root, "weaponrack", W - 6, 150, 1)
	FU.bench(F.sub(12, 0, 16, 3), 34, "darkoak", true)
	FU.bench(F.sub(W - 12, 0, 50, 1), 34, "darkoak", true)
	prop(F, R, root, "barrel", 18, D - 18, 0); prop(F, R, root, "bucket", 30, D - 14, 0); prop(F, R, root, "barrel", W - 18, D - 18, 0)
	FU.chandelier(F, W / 3, H - 28, D / 2, 16); FU.chandelier(F, W * 2 / 3, H - 28, D / 2, 16)
end

-- ===== the Throne Room: the dais and its throne, the gold ring of the capture, columns, braziers, guards, the reign's banners =====
S.throne = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 11, 6, "tile", "stonebrick")
	finish(F, R, W, D, H, { wood = "darkoak", stone = "quartz", left = { 70, 170 }, right = { 70, 170 } })
	local cx = W / 2
	F.b(cx - 64, 0, D - 56, 128, 8, 56, "quartz"); F.b(cx - 66, 0, D - 58, 132, 2, 58, "quartz")
	F.b(cx - 44, 8, D - 38, 88, 8, 38, "quartz")
	F.b(cx - 22, 0.6, 0, 44, 0.4, D - 58, "gold")
	FU.rug(F, cx - 20, 0, 40, D - 56, "red", "yellow")
	F.b(cx - 20, 8, D - 56, 40, 0.6, 18, "red")
	local T = F.sub(cx - 10, 16, D - 22)
	T.b(0, 0, 0, 20, 6, 16, "gold"); T.b(1, 6, 1, 18, 1, 14, "red")
	T.b(-3, 0, 0, 3, 14, 16, "gold"); T.b(20, 0, 0, 3, 14, 16, "gold")
	T.b(0, 6, 14, 20, 34, 3, "gold"); T.b(3, 9, 13, 14, 26, 1, "red")
	T.b(2, 40, 14, 4, 4, 3, "gold"); T.b(14, 40, 14, 4, 4, 3, "gold"); T.b(8, 42, 14, 4, 6, 3, "gold")
	-- the gold ring of the capture on the carpet (RPFactions lights its circle here)
	local rz, rr = D - 82, 22
	for a = 0, 31 do
		local t = a / 32 * math.pi * 2
		F.b(cx + math.cos(t) * rr - 2, 1, rz + math.sin(t) * rr - 2, 4, 0.8, 4, "gold") -- over the carpet
	end
	-- columns along the aisle, braziers by the dais, guards on plinths facing the aisle
	for _, z in ipairs({ 40, 100 }) do FU.pillar(F, cx - 74, z, H); FU.pillar(F, cx + 54, z, H) end
	brazier(F, cx - 76, D - 30); brazier(F, cx + 76, D - 30)
	plinth(root, C, F, cx - 58, D - 98, PLATE, "greathelm", "c8263a", -math.pi / 2)
	plinth(root, C, F, cx + 58, D - 98, PLATE, "greathelm", "c8263a", math.pi / 2)
	-- the reign's banners behind the throne, windows in the side walls
	R.banner(F, cx - 78, 20, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.7)
	R.banner(F, cx + 44, 20, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.7)
	R.banner(F, cx - 14, 66, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.4)
	for _, z in ipairs({ 30, 120, 210 }) do
		if z < D - 20 then FU.window(wall(F, "left", z, W, D), -14, 34, -1, 28, 46); FU.window(wall(F, "right", z, W, D), -14, 34, -1, 28, 46) end
	end
	FU.chandelier(F, cx, H - 26, D / 2 - 20, 18); FU.chandelier(F, cx, H - 26, 40, 14)
end

-- ===== the Antechamber: the carpet to the throne's door, columns, benches for those who wait, two guards, paintings =====
S.antechamber = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 7, 5, "tile", "stonebrick")
	finish(F, R, W, D, H, { wood = "darkoak", stone = "quartz", left = { 40, D - 40 }, right = { 40, D - 40 } })
	local cx = W / 2
	F.b(cx - 20, 0.6, 0, 40, 0.4, D, "gold")
	FU.rug(F, cx - 18, 0, 36, D, "red", "yellow")
	FU.door(F, cx - 16, D - 2)
	plinth(root, C, F, cx - 40, D - 16, PLATE, "greathelm", "2a4aa8")
	plinth(root, C, F, cx + 40, D - 16, PLATE, "greathelm", "2a4aa8")
	for _, z in ipairs({ 44, 104 }) do FU.pillar(F, cx - 70, z, H); FU.pillar(F, cx + 50, z, H) end
	FU.bench(F.sub(14, 0, 30, 3), 40, "darkoak", true); FU.bench(F.sub(14, 0, 84, 3), 40, "darkoak", true)
	FU.bench(F.sub(W - 14, 0, 70, 1), 40, "darkoak", true); FU.bench(F.sub(W - 14, 0, 124, 1), 40, "darkoak", true)
	painting(F, R, "left", 80, 34, W, D, 3); painting(F, R, "right", 84, 34, W, D, 5)
	painting(F, R, "back", 40, 40, W, D, 7); painting(F, R, "back", W - 40, 40, W, D, 9)
	prop(F, R, root, "candelabra", 24, D - 14, 0); prop(F, R, root, "candelabra", W - 24, D - 14, 0)
	prop(F, R, root, "plant", 22, 14, 2); prop(F, R, root, "plant", W - 22, 14, 2)
	R.banner(F, cx - 74, 30, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.2); R.banner(F, cx + 50, 30, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.2)
	FU.chandelier(F, cx, H - 26, D / 2, 14)
end

-- ===== the Tavern: the bar and its barrels, tables with benches, the hearth, a corner for the minstrel =====
S.tavern = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "oak", "stonebrick")
	finish(F, R, W, D, H, { wood = "spruce", right = { 40 } })
	-- the bar along the left wall, its shelves of bottles and the casks behind
	F.b(30, 0, 40, 10, 16, 120, "darkoak"); F.b(28, 16, 38, 14, 2, 124, "spruce")
	for z = 46, 150, 13 do mug(F, 33, 18, z) end
	for _, y in ipairs({ 30, 46 }) do
		F.b(0, y, 44, 8, 2, 112, "darkoak")
		for z = 48, 150, 7 do F.b(2, y + 2, z, 3, 7, 3, ({ "green", "porcelain", "terracotta" })[z % 3 + 1]) end
	end
	for i = 0, 3 do F.b(4, 0, 50 + i * 26, 14, 16, 14, { "barrel", "barreltop" }); F.b(9, 6, 49 + i * 26, 4, 3, 2, "darkiron") end
	for z = 48, 150, 25 do FU.stool(F.sub(46, 0, z), "darkoak") end
	-- tables with benches on both sides
	local function feast(x, z)
		FU.table(F.sub(x, 0, z), 26, 46, "spruce", 15)
		mug(F, x + 6, 15, z + 8); mug(F, x + 16, 15, z + 30); F.b(x + 8, 15, z + 20, 10, 2, 6, nil, hx("c89a5a"))
		FU.bench(F.sub(x - 2, 0, z, 3), 46, "darkoak", false)
		FU.bench(F.sub(x + 28, 0, z + 46, 1), 46, "darkoak", false)
	end
	feast(108, 50); feast(176, 50); feast(108, 120); feast(176, 120)
	-- the hearth in the back wall, the minstrel's corner by the arch
	F.b(W - 92, 0, D - 14, 64, 40, 14, "bricks"); F.b(W - 82, 0, D - 15, 44, 24, 2, "black")
	F.b(W - 76, 0, D - 20, 32, 3, 6, { "log", "logtop" })
	local fire = F.b(W - 72, 3, D - 19, 24, 10, 4, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 34; l.Brightness = 2.2; l.Parent = fire
	F.b(W - 96, 40, D - 18, 72, 6, 18, "bricks"); F.b(W - 76, 46, D - 12, 32, H - 46, 12, "bricks")
	prop(F, R, root, "firewood", W - 112, D - 10, 0)
	F.b(W - 44, 0, 50, 36, 4, 50, "darkoak")
	FU.stool(F.sub(W - 30, 4, 70), "darkoak"); F.b(W - 34, 12, 64, 3, 10, 6, nil, hx("a86a3a")); F.b(W - 33, 22, 66, 1, 8, 1.4, "darkoak")
	for _, x in ipairs({ 60, 100, 140 }) do onWall(F, R, root, "hams", "back", x, 34, W, D, x) end
	FU.chandelier(F, 140, H - 26, 74, 14); FU.chandelier(F, 140, H - 26, 144, 14)
end

-- ===== the Bedroom: where the fallen rise; six beds with a chest at their feet, candles, a wardrobe, a window =====
S.bedroom = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 5, "oak", "stonebrick")
	finish(F, R, W, D, H, { wood = "spruce", back = { W / 2 } })
	FU.rug(F, W / 2 - 30, 34, 60, D - 60, "red", "yellow")
	for i = 0, 2 do
		local z = 44 + i * 42
		-- head against the wall, foot to the middle; a night table by the head, a chest at the foot
		FU.bed(F.sub(39, 0, z, 3), ({ "blue", "red", "green" })[i + 1])
		FU.chest(F, 42, z + 3)
		F.b(4, 0, z - 12, 10, 12, 10, "spruce"); FU.candle(F, 8, 12, z - 8)
		FU.bed(F.sub(W - 39, 0, z + 18, 1), ({ "red", "green", "blue" })[i + 1])
		FU.chest(F, W - 56, z + 3)
		F.b(W - 14, 0, z - 12, 10, 12, 10, "spruce"); FU.candle(F, W - 10, 12, z - 8)
	end
	F.b(W / 2 + 22, 0, D - 22, 30, 42, 20, "darkoak"); F.b(W / 2 + 36.5, 2, D - 23, 1, 38, 1, nil, hx("2a1a10"))
	F.b(W / 2 + 32, 20, D - 23.4, 2, 2, 0.6, nil, hx("c9a227")); F.b(W / 2 + 40, 20, D - 23.4, 2, 2, 0.6, nil, hx("c9a227"))
	FU.window(F, W / 2 - 46, 30, D - 1, 26, 38)
	prop(F, R, root, "sidetable", W / 2 - 64, D - 12, 0)
	FU.chandelier(F, W / 2, H - 26, D / 2, 12)
end

return S
