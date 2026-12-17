-- RPShowcase (a ModuleScript kept in ServerStorage; in Studio's command bar, Edit mode: local B = require(game.ServerStorage.RPShowcase),
-- then B("base"), B("forge") ... one room at a time, then B("people") and B("gear"); after editing the modules, clone the RP folder
-- with this module inside it and require that copy): a baseplate far south of the castle with everything of the RP laid out
-- apart, to look at one thing at a time. Row 1: the seven rooms, each built alone (RPCastle.build at a moved base). Row 2: the five
-- armours of the merchant on characters (drawn the way RPGear dresses the players), the three outfits, the crown of the reign.
-- Row 3: the eleven weapons on stands, the knight's shield in the six faction patterns, the six banners. Each piece has a sign.
-- The server deletes workspace.Showcase when a game starts (RPServer), so it never reaches players.
-- the RP modules: a copy of the folder holding this module (fresh after edits, Studio keeps required modules), else the game's
local RP = script.Parent:FindFirstChild("RPCastle") and script.Parent or game:GetService("ReplicatedStorage"):WaitForChild("RP")
local Castle = require(RP.RPCastle)
local ITEMS = require(RP.RPItems)
local Char = require(RP.RPChar)
local Looks = require(RP.RPLooks)
local R = Castle.kit()
local W3 = R.W3
local P = Castle.P
local function hx(h) return Color3.fromHex(h) end

local root
local O = CFrame.new(0, 44, -1600) -- far south of the castle (the Grand Hall is at the origin)

local function part(parent, size, cf, col, mat)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.CFrame, p.Color = true, size, cf, col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- a name over a piece: a small oak plate on the ground and a label that always faces the viewer
local function sign(parent, cf, text, sub)
	local s = part(parent, Vector3.new(5, 0.4, 1.6), CFrame.new(cf.Position.X, O.Y + 0.2, cf.Position.Z), hx("5a3a22"), Enum.Material.Wood)
	s.Name = "Sign"
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(9, 0, sub and 2.2 or 1.4, 0); g.StudsOffset = Vector3.new(0, 1.6, 0); g.MaxDistance = 150; g.LightInfluence = 0
	g.Parent = s
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, sub and 0.6 or 1); t.BackgroundTransparency = 1
	t.Text = text; t.TextScaled = true; t.Font = Enum.Font.Antique; t.TextColor3 = hx("f4d27a"); t.TextStrokeTransparency = 0.2; t.Parent = g
	if sub then
		local u = Instance.new("TextLabel"); u.Position = UDim2.fromScale(0, 0.62); u.Size = UDim2.fromScale(1, 0.38); u.BackgroundTransparency = 1
		u.Text = sub; u.TextScaled = true; u.Font = Enum.Font.GothamBold; u.TextColor3 = hx("ffffff"); u.TextStrokeTransparency = 0.2; u.Parent = g
	end
	return s
end

local STEP = {}
-- the ground and its paths (rooms south of the first, characters, gear and banners north), the folders
function STEP.base()
	local old = workspace:FindFirstChild("Showcase")
	if old then old:Destroy() end
	root = Instance.new("Folder"); root.Name = "Showcase"; root.Parent = workspace
	for _, n in ipairs({ "Rooms", "Characters", "Gear" }) do local f = Instance.new("Folder"); f.Name = n; f.Parent = root end
	part(root, Vector3.new(560, 2, 260), O * CFrame.new(230, -1, 25), hx("6a8a4a"), Enum.Material.Grass).Name = "Baseplate"
	for _, z in ipairs({ -4, 16, 58, 92 }) do part(root, Vector3.new(540, 0.2, 8), O * CFrame.new(230, 0.1, z), hx("9c9a95"), Enum.Material.Cobblestone) end
end

-- ===== row 1: the seven rooms, each alone =====
local ORDER = { "forge", "armoury", "training", "throne", "antechamber", "tavern", "bedroom" }
local function buildRoom(key)
	local rooms = root.Rooms
	local x = 0
	for _, k in ipairs(ORDER) do if k == key then break end x += Castle.size(k) * P + 16 end
	for _, n in ipairs({ Castle.ROOMS[key].name, "Sign_" .. key }) do local o = rooms:FindFirstChild(n) if o then o:Destroy() end end
	local room = Castle.ROOMS[key]
	local Wd = Castle.size(key) * P
	local keep = room.base
	room.base = O * CFrame.new(x + Wd, 0, -12) * CFrame.Angles(0, math.pi, 0) -- the arch faces the path
	local ok, err = pcall(Castle.build, key, rooms)
	room.base = keep
	if not ok then warn("showcase " .. key .. ": " .. tostring(err)) end
	-- no roof, so each room can be seen from above: off with the ceiling and its beams
	local _, _, Hh = Castle.size(key)
	local top = O.Y + Hh * P - 1.2
	local mdl = rooms:FindFirstChild(room.name)
	if mdl then for _, d in ipairs(mdl:GetDescendants()) do if d:IsA("BasePart") and d.Position.Y > top then d:Destroy() end end end
	sign(rooms, O * CFrame.new(x + Wd / 2, 3, -4), room.name, Castle.SUB[key]).Name = "Sign_" .. key
end

-- ===== row 2: armours, outfits, the crown =====
local people
local function body(cf, look)
	local holder = Instance.new("Model"); holder.Name = "Character"; holder.Parent = people
	local m = Char.build(holder, cf, Looks.toChar(look))
	return m, holder
end
-- the merchant's armour the way RPGear puts it on a player: plates a little larger than the limbs
local function armour(m, holder, it)
	local c, d, l = hx(it.c), hx(it.d), hx(it.l)
	local trim = it.trim and hx(it.trim) or d
	local metal = it.id ~= "leather"
	local function add(p, size, off, col)
		if not p then return end
		local b = part(holder, size, p.CFrame * off, col)
		b.CanCollide = false
	end
	local head, torso = m:FindFirstChild("Head"), m:FindFirstChild("Torso")
	if head then
		local hs = head.Size
		if it.helm == "cap" then add(head, Vector3.new(hs.X + 0.1, hs.Y * 0.4, hs.Z + 0.1), CFrame.new(0, hs.Y * 0.32, 0), c)
		elseif it.helm == "coif" then
			add(head, Vector3.new(hs.X + 0.1, hs.Y * 0.3, hs.Z + 0.1), CFrame.new(0, hs.Y * 0.37, 0), c)
			add(head, Vector3.new(hs.X + 0.1, hs.Y + 0.05, hs.Z * 0.4), CFrame.new(0, 0, hs.Z * 0.32), c)
			add(head, Vector3.new(hs.X * 0.18, hs.Y + 0.05, hs.Z + 0.1), CFrame.new(hs.X * 0.43, 0, 0), c)
			add(head, Vector3.new(hs.X * 0.18, hs.Y + 0.05, hs.Z + 0.1), CFrame.new(-hs.X * 0.43, 0, 0), c)
		else
			add(head, hs + Vector3.new(0.12, 0.12, 0.12), CFrame.new(), c)
			add(head, Vector3.new(hs.X * 0.8, 0.12, 0.06), CFrame.new(0, hs.Y * 0.08, -hs.Z / 2 - 0.08), hx("15141a"))
			add(head, Vector3.new(0.12, hs.Y * 0.6, 0.06), CFrame.new(0, -hs.Y * 0.15, -hs.Z / 2 - 0.08), l)
			if it.helm == "crown" then
				for _, cx in ipairs({ -0.45, -0.15, 0.15, 0.45 }) do add(head, Vector3.new(0.16, 0.22, 0.16), CFrame.new(cx * hs.X, hs.Y / 2 + 0.14, -hs.Z * 0.42), trim) end
				add(head, Vector3.new(hs.X + 0.14, 0.12, hs.Z + 0.14), CFrame.new(0, hs.Y / 2 - 0.02, 0), trim)
			end
		end
	end
	if torso then
		local ts = torso.Size
		add(torso, ts + Vector3.new(0.12, 0.06, 0.14), CFrame.new(0, 0.02, 0), c)
		add(torso, Vector3.new(ts.X + 0.16, 0.18, ts.Z + 0.18), CFrame.new(0, -ts.Y * 0.32, 0), metal and trim or d)
		add(torso, Vector3.new(0.12, ts.Y * 0.5, 0.06), CFrame.new(0, ts.Y * 0.08, -ts.Z / 2 - 0.08), l)
	end
	for _, n in ipairs({ "RightArm", "LeftArm" }) do
		local a = m:FindFirstChild(n)
		if a then
			local s = a.Size
			add(a, Vector3.new(s.X + 0.14, s.Y * 0.32, s.Z + 0.14), CFrame.new(0, s.Y * 0.34, 0), c)
			add(a, Vector3.new(s.X + 0.1, s.Y * 0.28, s.Z + 0.1), CFrame.new(0, -s.Y * 0.22, 0), metal and d or c)
		end
	end
	for _, n in ipairs({ "RightLeg", "LeftLeg" }) do
		local g = m:FindFirstChild(n)
		if g then
			local s = g.Size
			add(g, Vector3.new(s.X + 0.1, s.Y * 0.55, s.Z + 0.12), CFrame.new(0, -s.Y * 0.22, 0), c)
			add(g, Vector3.new(s.X + 0.12, s.Y * 0.14, s.Z + 0.16), CFrame.new(0, -s.Y * 0.43, -0.02), d)
		end
	end
end
local function stand(cf) part(people, Vector3.new(4, 0.6, 4), cf * CFrame.new(0, 0.3, 0), hx("e8e4dc"), Enum.Material.Marble) end
function STEP.people()
people = root.Characters
people:ClearAllChildren()
local px = 6
for _, it in ipairs(ITEMS.LIST) do
	if it.kind == "armour" then
		local cf = O * CFrame.new(px, 0.6, 30)
		stand(cf)
		local m, holder = body(cf * CFrame.new(0, 0, 0), Looks.default())
		armour(m, holder, it)
		sign(people, O * CFrame.new(px, 2, 24), it.name, it.price .. " crowns")
		px += 14
	end
end
px += 6
for _, key in ipairs(Looks.OUTFIT_ORDER) do
	local look = Looks.default()
	look.outfit, look.shirt = key, Looks.OUTFIT[key].shirt
	local cf = O * CFrame.new(px, 0.6, 30)
	stand(cf)
	body(cf, look)
	sign(people, O * CFrame.new(px, 2, 24), Looks.OUTFIT[key].name, "Outfit")
	px += 14
end
do -- the crown of the reigning faction's leader
	local cf = O * CFrame.new(px + 6, 0.6, 30)
	stand(cf)
	local m, holder = body(cf, Looks.default())
	local head = m:FindFirstChild("Head")
	if head then
		local hs = head.Size
		part(holder, Vector3.new(hs.X + 0.2, 0.18, hs.Z + 0.2), head.CFrame * CFrame.new(0, hs.Y / 2 + 0.16, 0), hx("f2c84b"), Enum.Material.Metal)
		for _, cx in ipairs({ -0.42, 0, 0.42 }) do for _, cz in ipairs({ -0.42, 0.42 }) do
			part(holder, Vector3.new(0.18, 0.26, 0.18), head.CFrame * CFrame.new(cx * hs.X, hs.Y / 2 + 0.36, cz * hs.Z), hx("f2c84b"), Enum.Material.Metal)
		end end
		part(holder, Vector3.new(0.14, 0.14, 0.06), head.CFrame * CFrame.new(0, hs.Y / 2 + 0.16, -hs.Z / 2 - 0.11), hx("b8202a"))
	end
	sign(people, O * CFrame.new(px + 6, 2, 24), "The Crown", "Leader of the reign")
end
end

-- ===== row 3: weapons, shields, banners =====
function STEP.gear()
local gear = root.Gear
gear:ClearAllChildren()
local gx = 6
for _, it in ipairs(ITEMS.LIST) do
	if it.kind == "weapon" then
		local base = O * CFrame.new(gx, 0, 70)
		part(gear, Vector3.new(3, 1, 3), base * CFrame.new(0, 0.5, 0), hx("5a3a22"), Enum.Material.Wood)
		W3.weapon(gear, base * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.pi, 0), it.model)
		sign(gear, base * CFrame.new(0, 1.6, -5), it.name, it.price .. " crowns")
		gx += 12
	end
end
gx += 8
local PATS = { { "2a4aa8", "e2b43c", "pale" }, { "a3202a", "eac344", "chevron" }, { "2f7a3a", "e8e2cc", "fess" }, { "6a2c8a", "e8e2cc", "bend" }, { "2a2830", "e2b43c", "cross" }, { "c8642a", "2a2830", "bordure" } }
for _, q in ipairs(PATS) do
	local base = O * CFrame.new(gx, 0, 70)
	part(gear, Vector3.new(0.6, 8, 0.6), base * CFrame.new(0, 4, 0.6), hx("3a2a1a"), Enum.Material.Wood)
	local H = W3.HERALD; W3.HERALD = nil
	W3.shield(gear, base * CFrame.new(0, 4, 0), "heater", hx(q[1]), hx(q[2]), q[3])
	W3.HERALD = H
	sign(gear, base * CFrame.new(0, 1.6, -5), "Shield", q[3])
	gx += 10
end
-- the six banners, on poles along the last path
local bx = 6
for _, q in ipairs(PATS) do
	local base = O * CFrame.new(bx, 0, 100)
	part(gear, Vector3.new(0.8, 16, 0.8), base * CFrame.new(0, 8, 0), hx("3a2a1a"), Enum.Material.Wood)
	local F = R.frame(gear, base * CFrame.new(-1.6, 6, -0.8) * CFrame.Angles(0, math.pi, 0), 0, 0, 0)
	local Hh = R.HERALD; R.HERALD = nil
	R.banner(F, 0, 0, 0, hx(q[1]), hx(q[2]), q[3], 1)
	R.HERALD = Hh
	sign(gear, base * CFrame.new(0, 1.6, -5), "Banner", q[3])
	bx += 14
end

end

return function(step)
	root = workspace:FindFirstChild("Showcase")
	if step ~= "base" and not root then STEP.base() end
	if STEP[step] then STEP[step]() else buildRoom(step) end
	return step .. " done: " .. #workspace.Showcase:GetDescendants() .. " pieces in the showcase"
end
