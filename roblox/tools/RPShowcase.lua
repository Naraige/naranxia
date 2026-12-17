-- RPShowcase (a ModuleScript kept in ServerStorage): a baseplate far south of the castle with everything of the RP laid out apart,
-- sorted by zone, to look at one thing at a time. In Studio's command bar, Edit mode:
--   require(game.ServerStorage.RPShowcase)("all")     -- or one step: "base", "lobby", a room key, "people", "gear"
-- After editing the modules, clone the RP folder with this module inside it and require that copy (Studio keeps required modules).
-- Zones, each with its name in large letters:
--   the Grand Hall and its three passages (the lobby, as the players arrive in it);
--   the Smiths' quarter (Forge, Armoury, Training Hall), the Royal quarter (Antechamber, Throne Room), the Commons (Bedroom, Tavern):
--   each room alone and roofless, its arch on the path;
--   Armour (the five of the merchant on characters), Outfits (the three of the creator), the Crown of the reign;
--   Weapons (the eleven), Shields and Banners (the six faction patterns).
-- The castle's pixel textures (the Minecraft look) are EditableImages made while Studio runs: a saved and reopened place has lost
-- them: ("keep") uploads each picture once as a Roblox image and points the parts at it, so the look survives a save.
-- ("bake" instead turns each picture into its average colour, with no upload.)
-- The server deletes workspace.Showcase when a game starts (RPServer), so it never reaches players.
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
local function label(parent, at, w, h, lift, text, sub, big)
	local s = part(parent, Vector3.new(big and 12 or 5, 0.4, big and 3 or 1.6), CFrame.new(at.X, O.Y + 0.2, at.Z), hx("5a3a22"), Enum.Material.Wood)
	s.Name = "Sign"
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(w, 0, h, 0); g.StudsOffset = Vector3.new(0, lift, 0); g.MaxDistance = big and 600 or 150; g.LightInfluence = 0
	g.Parent = s
	local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, sub and 0.6 or 1); t.BackgroundTransparency = 1
	t.Text = text; t.TextScaled = true; t.Font = Enum.Font.Antique; t.TextColor3 = hx("f4d27a"); t.TextStrokeTransparency = 0.2; t.Parent = g
	if sub then
		local u = Instance.new("TextLabel"); u.Position = UDim2.fromScale(0, 0.62); u.Size = UDim2.fromScale(1, 0.38); u.BackgroundTransparency = 1
		u.Text = sub; u.TextScaled = true; u.Font = Enum.Font.GothamBold; u.TextColor3 = hx("ffffff"); u.TextStrokeTransparency = 0.2; u.Parent = g
	end
	return s
end
-- a piece's name, small; a zone's name, large and seen from afar
local function sign(parent, cf, text, sub) return label(parent, cf.Position, 9, sub and 2.2 or 1.4, 1.6, text, sub, false) end
local function zone(parent, x, z, text, sub) return label(parent, (O * CFrame.new(x, 0, z)).Position, 40, sub and 7 or 5, 9, text, sub, true) end

-- ===== baking: the pixel textures as colours that stay in a saved place =====
local MATERIAL = {
	stonebrick = "Brick", darkbrick = "Brick", bricks = "Brick", cobble = "Cobblestone", deepslate = "Slate", quartz = "Marble",
	oak = "WoodPlanks", spruce = "WoodPlanks", darkoak = "WoodPlanks", log = "Wood", logtop = "Wood", crate = "WoodPlanks",
	barrel = "WoodPlanks", chest = "WoodPlanks", books = "WoodPlanks", hay = "Fabric", sack = "Fabric", rugred = "Fabric", rugblue = "Fabric",
	rugpurple = "Fabric", rugblack = "Fabric", red = "Fabric", yellow = "Fabric", blue = "Fabric", white = "Fabric", black = "Fabric",
	green = "Fabric", purple = "Fabric", iron = "Metal", darkiron = "Metal", gold = "Metal", glass = "Glass", fire = "Neon",
	leaves = "Grass", tile = "Slate", checker = "Marble", terracotta = "Concrete", porcelain = "Marble", furnace = "Cobblestone",
}
local avgCache = {}
local function average(content)
	local ok, e = pcall(function() return content.Object end)
	if not ok or not e or not e:IsA("EditableImage") then return nil end
	if avgCache[e] then return table.unpack(avgCache[e]) end
	local size = e.Size
	local buf = e:ReadPixelsBuffer(Vector2.zero, size)
	local r, g, b, n, total = 0, 0, 0, 0, 0
	local step = math.max(1, math.floor(size.X / 16))
	for y = 0, size.Y - 1, step do
		for x = 0, size.X - 1, step do
			local o = (y * size.X + x) * 4
			total += 1
			if buffer.readu8(buf, o + 3) > 0 then
				r += buffer.readu8(buf, o); g += buffer.readu8(buf, o + 1); b += buffer.readu8(buf, o + 2); n += 1
			end
		end
	end
	local res = { n > 0 and Color3.fromRGB(r / n, g / n, b / n) or false, total > 0 and n / total or 0 } -- false: an empty picture
	avgCache[e] = res
	return table.unpack(res)
end
local function bake(folder)
	for _, p in ipairs(folder:GetDescendants()) do
		if p:IsA("BasePart") then
			local col, cover, nf = nil, 0, 0
			for _, t in ipairs(p:GetChildren()) do
				if t:IsA("Decal") or t:IsA("Texture") then
					local c, cv = average(t.TextureContent)
					if c ~= nil then -- a pixel picture: gone from a saved place anyway
						if c then
							if not col or t.Face == Enum.NormalId.Front or t.Face == Enum.NormalId.Top then col = c end
							cover += cv; nf += 1
						end
						t:Destroy()
					end
				end
			end
			if col then
				p.Color = col
				if MATERIAL[p.Name] then p.Material = Enum.Material[MATERIAL[p.Name]] end
				-- a part drawn only by its picture (a banner's cloth, the outer layer of a character) shows if the picture filled it
				if p.Transparency >= 1 and p.Name ~= "SitSpot" then p.Transparency = (cover / nf > 0.6) and 0 or 1 end
			end
		end
	end
end

local STEP = {}
-- the ground and the paths: the lobby to the south, the rooms by zone, then characters, weapons and banners to the north
function STEP.base()
	local old = workspace:FindFirstChild("Showcase")
	if old then old:Destroy() end
	root = Instance.new("Folder"); root.Name = "Showcase"; root.Parent = workspace
	for _, n in ipairs({ "Lobby", "Rooms", "Characters", "Gear", "Zones" }) do local f = Instance.new("Folder"); f.Name = n; f.Parent = root end
	part(root, Vector3.new(560, 2, 480), O * CFrame.new(230, -1.3, -120), hx("6a8a4a"), Enum.Material.Grass).Name = "Baseplate"
	for _, z in ipairs({ -4, 16, 58, 92 }) do part(root, Vector3.new(540, 0.2, 8), O * CFrame.new(230, 0.1, z), hx("9c9a95"), Enum.Material.Cobblestone) end
	local Z = root.Zones
	zone(Z, 230, -56, "The Grand Hall", "The lobby and its three passages")
	zone(Z, 40, 46, "Armour", "The merchant's five")
	zone(Z, 106, 46, "Outfits", "The three of the creator")
	zone(Z, 66, 80, "Weapons", "The merchant's eleven")
	zone(Z, 179, 80, "Shields", "The six faction patterns")
	zone(Z, 41, 110, "Banners", "The six faction patterns")
end

-- ===== the rooms, by zone =====
local ZONES = {
	{ name = "Smiths' quarter", sub = "Weapons and armour", keys = { "forge", "armoury", "training" } },
	{ name = "Royal quarter", sub = "The throne hour", keys = { "antechamber", "throne" } },
	{ name = "Commons", sub = "Rest and drink", keys = { "bedroom", "tavern" } },
}
local function placeOf(key)
	local x = 0
	for _, zn in ipairs(ZONES) do
		local x0 = x
		for _, k in ipairs(zn.keys) do
			if k == key then return x, zn, x0 end
			x += Castle.size(k) * P + 16
		end
		x += 24
	end
end
local function buildRoom(key)
	local rooms = root.Rooms
	local x, zn, x0 = placeOf(key)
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
	if mdl then
		for _, d in ipairs(mdl:GetDescendants()) do if d:IsA("BasePart") and d.Position.Y > top then d:Destroy() end end
	end
	sign(rooms, O * CFrame.new(x + Wd / 2, 3, -4), room.name, Castle.SUB[key]).Name = "Sign_" .. key
	-- the zone's name over its first room
	if zn.keys[1] == key then
		local w = 0
		for _, k in ipairs(zn.keys) do w += Castle.size(k) * P + 16 end
		local zs = root.Zones:FindFirstChild("Zone_" .. zn.name)
		if zs then zs:Destroy() end
		zone(root.Zones, x0 + (w - 16) / 2, 6, zn.name, zn.sub).Name = "Zone_" .. zn.name
	end
end

-- ===== the lobby: the Grand Hall and its passages, moved here whole =====
function STEP.lobby()
	local f = root.Lobby
	f:ClearAllChildren()
	local hold = Instance.new("Model")
	for _, m in ipairs(Castle.buildPassages(R)) do m.Parent = hold end
	local cf, size = hold:GetBoundingBox()
	hold.WorldPivot = cf
	-- south of the rooms, centred on x = 230, at the showcase's height
	local at = O * CFrame.new(230, 0, -64 - size.Z / 2)
	hold:PivotTo(CFrame.new(at.X, cf.Y + (O.Y - 44), at.Z) * (cf - cf.Position))
	for _, m in ipairs(hold:GetChildren()) do m.Parent = f end
	hold:Destroy()
	-- roofless too: off with the ceilings (flat and wide, high up) and what stands on them
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("BasePart") and d.Position.Y > O.Y + 8 and d.Size.Y <= 2.6 and d.Size.X * d.Size.Z > 40 then d:Destroy() end
	end
end

-- ===== armour, outfits, the crown =====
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
	local px = 12
	for _, it in ipairs(ITEMS.LIST) do
		if it.kind == "armour" then
			local cf = O * CFrame.new(px, 0.6, 36)
			stand(cf)
			local m, holder = body(cf, Looks.default())
			armour(m, holder, it)
			sign(people, O * CFrame.new(px, 2, 26), it.name, it.price .. " crowns")
			px += 14
		end
	end
	px += 10
	for _, key in ipairs(Looks.OUTFIT_ORDER) do
		local look = Looks.default()
		look.outfit, look.shirt = key, Looks.OUTFIT[key].shirt
		local cf = O * CFrame.new(px, 0.6, 36)
		stand(cf)
		body(cf, look)
		sign(people, O * CFrame.new(px, 2, 26), Looks.OUTFIT[key].name, "Outfit")
		px += 14
	end
	px += 10
	do -- the crown of the reigning faction's leader
		local cf = O * CFrame.new(px, 0.6, 36)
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
		sign(people, O * CFrame.new(px, 2, 26), "The Crown", "Leader of the reign")
		local zs = root.Zones:FindFirstChild("Zone_Crown") if zs then zs:Destroy() end
		zone(root.Zones, px, 46, "The Crown", "Leader of the reign").Name = "Zone_Crown"
	end
end

-- ===== weapons, shields, banners =====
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
	gx += 16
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

-- the flat version, for a place to be saved: every pixel picture becomes its average colour (the Minecraft look is lost)
function STEP.bake() bake(root) end

-- the kept version: every pixel picture is uploaded once as a Roblox image (on the account of whoever runs it in Studio) and
-- the decals and textures point at it, so a saved place keeps the Minecraft look. The image ids are kept by picture
-- (a hash of its pixels) as attributes of ServerStorage.RPTexIds: a rebuilt showcase only uploads what is new.
local function hash(e)
	local b = e:ReadPixelsBuffer(Vector2.zero, e.Size)
	local h = 2166136261
	for i = 0, buffer.len(b) - 1, 4 do
		h = bit32.bxor(h, buffer.readu32(b, i))
		h = (bit32.band(h, 0xffff) * 16777619 + (bit32.rshift(h, 16) * 16777619 % 65536) * 65536) % 4294967296 -- exact in doubles
	end
	return string.format("h%d_%d_%08x", e.Size.X, e.Size.Y, h)
end
function STEP.keep(budget)
	local SS = game:GetService("ServerStorage")
	local AS = game:GetService("AssetService")
	local ids = SS:FindFirstChild("RPTexIds") or Instance.new("Configuration")
	ids.Name = "RPTexIds"; ids.Parent = SS
	local seen, uploads, left = {}, 0, 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("Decal") or d:IsA("Texture") then
			local ok, e = pcall(function() return d.TextureContent.Object end)
			if ok and e and e:IsA("EditableImage") then
				local k = seen[e] or hash(e)
				seen[e] = k
				local id = ids:GetAttribute(k)
				if not id and uploads < (budget or math.huge) then
					local okU, res, aid = pcall(AS.CreateAssetAsync, AS, e, Enum.AssetType.Image, { Name = "Naranxia " .. k, Description = "Naranxia castle texture" })
					if okU and res == Enum.CreateAssetResult.Success then id = aid; ids:SetAttribute(k, aid) end
					uploads += 1
				end
				if id then d.TextureContent = Content.fromUri("rbxassetid://" .. id) else left += 1 end
			end
		end
	end
	return uploads .. " uploaded, " .. left .. " pictures still to keep"
end

local ALL = { "base", "lobby", "forge", "armoury", "training", "antechamber", "throne", "bedroom", "tavern", "people", "gear" }
local function run(step, ...)
	root = workspace:FindFirstChild("Showcase")
	if step ~= "base" and not root then STEP.base() end
	if STEP[step] then return STEP[step](...) else buildRoom(step) end
end
return function(step, ...)
	if step == "all" then
		for _, s in ipairs(ALL) do run(s); task.wait() end
		return "all done; run (\"keep\") to keep the textures in a saved place"
	end
	local r = run(step, ...)
	return step .. " done: " .. (r or (#workspace.Showcase:GetDescendants() .. " pieces in the showcase"))
end
