-- RPShowcase (a ModuleScript kept in ServerStorage): far south of the castle, one baseplate per part of the RP, side by side,
-- to look at one thing at a time. In Studio's command bar, Edit mode:
--   require(game.ServerStorage.RPShowcase)("all")        -- every baseplate
--   require(game.ServerStorage.RPShowcase)("rooms")      -- one baseplate: "rooms", "characters", "gear", "menus"
--   or one step: "base", "lobby", a room key, "people", "custom", "gear", "menus"
-- After editing the modules, clone the RP folder with this module inside it and require that copy (Studio keeps required modules).
-- The baseplates (workspace.Showcase.<name>), west to east, each with its name in large letters:
--   Rooms: the Grand Hall and its three passages (the lobby), then the Smiths' quarter (Forge, Armoury, Training Hall), the Royal
--     quarter (Antechamber, Throne Room) and the Commons (Bedroom, Tavern), each room alone and roofless, its arch on the path;
--   Characters: the merchant's armour (without and with a faction's colours), the outfits (starting and job), the Crown of the
--     reign, and every choice of the character screen (skin, hair colour, haircut, eyes, beard, marks, war paint, shirt);
--   Gear: the weapons (plain and in a faction's colours), the shields and the banners of the six faction patterns;
--   Menus: every menu of the game on a board, as a player sees it (a snapshot taken in a playtest, see STEP.menus).
-- The castle's pixel textures (the Minecraft look) are EditableImages made while Studio runs: a saved and reopened place has lost
-- them: ("refresh") rebinds them from a local backup, ("keep") uploads each picture once as a Roblox image so the look survives a
-- save, ("bake") turns each picture into its average colour, with no upload.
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
local O = CFrame.new(0, 44, -1600) -- the Rooms baseplate, far south of the castle (the Grand Hall is at the origin)
-- the baseplates: their corner (local x to the east, z to the north), size and floor
local PLATES = {
	{ id = "rooms", name = "Rooms", sub = "The lobby and the seven rooms", at = O, size = Vector3.new(560, 2, 260), centre = Vector3.new(230, 0, -100) },
	{ id = "characters", name = "Characters", sub = "Armour, outfits and every choice of the character screen", at = CFrame.new(640, 44, -1600), size = Vector3.new(260, 2, 200), centre = Vector3.new(120, 0, 80) },
	{ id = "gear", name = "Gear", sub = "Weapons, shields and banners", at = CFrame.new(960, 44, -1600), size = Vector3.new(220, 2, 120), centre = Vector3.new(100, 0, 30) },
	{ id = "menus", name = "Menus", sub = "Every menu of the game, as a player sees it", at = CFrame.new(1240, 44, -1600), size = Vector3.new(200, 2, 140), centre = Vector3.new(90, 0, 50) },
}
local PLATE = {}
for _, p in ipairs(PLATES) do PLATE[p.id] = p end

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
-- a piece's name, small; a zone's name, large and seen from afar (x, z from the given baseplate's corner, the Rooms one by default)
local function sign(parent, cf, text, sub) return label(parent, cf.Position, 9, sub and 2.2 or 1.4, 1.6, text, sub, false) end
local function zone(parent, x, z, text, sub, at) return label(parent, ((at or O) * CFrame.new(x, 0, z)).Position, 40, sub and 7 or 5, 9, text, sub, true) end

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
-- one baseplate: its floor and its name (made once), and its folders
local function plate(id, folders)
	local pl = PLATE[id]
	root = workspace:FindFirstChild("Showcase")
	if not root then root = Instance.new("Folder"); root.Name = "Showcase"; root.Parent = workspace end
	local f = root:FindFirstChild(pl.name)
	if not f then
		f = Instance.new("Folder"); f.Name = pl.name; f.Parent = root
		local floor = part(f, pl.size, pl.at * CFrame.new(pl.centre.X, -1.3, pl.centre.Z), hx("6a8a4a"), Enum.Material.Grass)
		floor.Name = "Baseplate"
		local z = Instance.new("Folder"); z.Name = "Zones"; z.Parent = f
		zone(z, pl.centre.X, pl.centre.Z - pl.size.Z / 2 + 8, pl.name, pl.sub, pl.at).Name = "Zone_Title"
	end
	for _, n in ipairs(folders or {}) do
		if not f:FindFirstChild(n) then local sub = Instance.new("Folder"); sub.Name = n; sub.Parent = f end
	end
	return f, pl.at
end
local function path(f, at, x, z, len)
	part(f, Vector3.new(len, 0.2, 8), at * CFrame.new(x + len / 2, 0.1, z), hx("9c9a95"), Enum.Material.Cobblestone).Name = "Path"
end
-- every baseplate's floor, from nothing (the old showcase is removed)
function STEP.base()
	local old = workspace:FindFirstChild("Showcase")
	if old then old:Destroy() end
	for _, pl in ipairs(PLATES) do plate(pl.id) end
	local f = plate("rooms", { "Lobby", "Rooms" })
	path(f, O, -40, -4, 540)
end

-- ===== the Rooms baseplate: the rooms, by zone =====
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
	local f = plate("rooms", { "Lobby", "Rooms" })
	local rooms = f.Rooms
	local x, zn, x0 = placeOf(key)
	if not x then return end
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
		local zs = f.Zones:FindFirstChild("Zone_" .. zn.name)
		if zs then zs:Destroy() end
		zone(f.Zones, x0 + (w - 16) / 2, 6, zn.name, zn.sub).Name = "Zone_" .. zn.name
	end
end

-- ===== the Rooms baseplate: the lobby, the Grand Hall and its passages, moved here whole =====
function STEP.lobby()
	local pf = plate("rooms", { "Lobby", "Rooms" })
	local f = pf.Lobby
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
		if d:IsA("BasePart") and d.Position.Y > O.Y + 8 and d.Size.Y <= 2.6 and d.Size.X * d.Size.Z > 40 and (not d:IsDescendantOf(f["Grand Hall"]) or math.min(d.Size.X,d.Size.Z)>40) then d:Destroy() end
	end
	local zs = pf.Zones:FindFirstChild("Zone_Lobby") if zs then zs:Destroy() end
	zone(pf.Zones, 230, -56, "The Grand Hall", "The lobby and its three passages").Name = "Zone_Lobby"
end

-- ===== the Characters baseplate =====
-- the merchant's armour as the players wear it (RPChar: the doc's sets and helmets): a front row without a faction, a back row
-- in a faction's colours (its tabard over the armour, the plume, the cape over plate); then the starting and job outfits
local people
local DEMO = { c1 = "2a4aa8", c2 = "e2b43c", pat = "chevron" }
local function body(cf, look, opts)
	local holder = Instance.new("Model"); holder.Name = "Character"; holder.Parent = people
	local m = Char.build(holder, cf, Looks.toChar(look, opts))
	return m, holder
end
local function stand(cf) part(people, Vector3.new(4, 0.6, 4), cf * CFrame.new(0, 0.3, 0), hx("e8e4dc"), Enum.Material.Marble) end
function STEP.people()
	local f, at = plate("characters", { "Characters", "Custom" })
	people = f.Characters
	people:ClearAllChildren()
	for _, n in ipairs({ "Zone_Armour", "Zone_Outfits", "Zone_Crown" }) do local zs = f.Zones:FindFirstChild(n) if zs then zs:Destroy() end end
	path(f, at, 0, 26, 240)
	local px = 8
	local x0 = px
	for _, it in ipairs(ITEMS.LIST) do
		if it.kind == "armour" then
			for row, fc in ipairs({ false, DEMO }) do
				local cf = at * CFrame.new(px, 0.6, row == 1 and 34 or 44)
				stand(cf)
				body(cf, Looks.default(), { armour = it, fc = fc or nil })
			end
			sign(people, at * CFrame.new(px, 2, 26), it.name, it.price .. " crowns")
			px += 9
		end
	end
	zone(f.Zones, (x0 + px - 9) / 2, 54, "Armour", "Front row plain, back row in a faction's colours", at).Name = "Zone_Armour"
	px += 8
	x0 = px
	local outfits = {}
	for _, k in ipairs(Looks.OUTFIT_ORDER) do outfits[#outfits + 1] = k end
	for _, k in ipairs(Looks.JOB_OUTFITS) do outfits[#outfits + 1] = k end
	for _, key in ipairs(outfits) do
		local look = Looks.default()
		look.outfit, look.shirt = key, Looks.OUTFIT[key].shirt
		local cf = at * CFrame.new(px, 0.6, 34)
		stand(cf)
		body(cf, look)
		local back = cf * CFrame.new(0, 0, 10)
		stand(back)
		body(back, look, { fc = DEMO })
		sign(people, at * CFrame.new(px, 2, 26), Looks.OUTFIT[key].name, Looks.OUTFIT[key].job and "Job outfit" or "Starting outfit")
		px += 9
	end
	zone(f.Zones, (x0 + px - 9) / 2, 54, "Outfits", "Starting and job outfits", at).Name = "Zone_Outfits"
	px += 8
	do -- the crown of the reigning faction's leader
		local cf = at * CFrame.new(px, 0.6, 34)
		stand(cf)
		local m = body(cf, Looks.default())
		local head = m:FindFirstChild("Head")
		if head then Char.crown(m, head.CFrame) end
		sign(people, at * CFrame.new(px, 2, 26), "The Crown", "Leader of the reign")
		zone(f.Zones, px, 54, "The Crown", "Leader of the reign", at).Name = "Zone_Crown"
	end
end
-- every choice of the character screen, one row per choice, each figure differing from the default look by that choice alone
function STEP.custom()
	local f, at = plate("characters", { "Characters", "Custom" })
	people = f.Custom
	people:ClearAllChildren()
	local zs = f.Zones:FindFirstChild("Zone_Custom") if zs then zs:Destroy() end
	local ROWS = {
		{ "Skin", Looks.SKIN, function(l, v) l.skin = v end },
		{ "Hair colour", Looks.HAIR, function(l, v) l.hair = v end },
		{ "Haircut", Looks.HAIRSTYLE, function(l, v) l.hairStyle = v end },
		{ "Eyes", Looks.EYES, function(l, v) l.eyes = v end },
		{ "Beard", Looks.BEARD, function(l, v) l.beard = v end },
		{ "Marks", { "freckles", "scar", "freckles and scar" }, function(l, v) l.freckles = v ~= "scar"; l.scar = v ~= "freckles" end },
		{ "War paint", Looks.PAINT, function(l, v) l.paint = v end },
		{ "Paint pattern", Looks.MARKS, function(l, v) l.paint = Looks.PAINT[2]; l.mark = v end },
		{ "Shirt", Looks.SHIRT, function(l, v) l.shirt = v end },
	}
	local z = 76
	for _, row in ipairs(ROWS) do
		path(f, at, 0, z - 8, 240)
		sign(people, at * CFrame.new(5, 2, z - 8), row[1], #row[2] .. " choices")
		for i, v in ipairs(row[2]) do
			local look = Looks.default()
			row[3](look, v)
			look = Looks.clean(look, true) or look
			local cf = at * CFrame.new(10 + i * 10, 0.6, z)
			stand(cf)
			pcall(body, cf, look)
			sign(people, at * CFrame.new(10 + i * 10, 2, z - 4.5), tostring(v))
		end
		z += 14
	end
	zone(f.Zones, 120, 64, "The character screen", "Each figure: the default look and one choice", at).Name = "Zone_Custom"
end

-- ===== the Gear baseplate: weapons, shields, banners =====
function STEP.gear()
	local f, at = plate("gear", { "Gear" })
	local gear = f.Gear
	gear:ClearAllChildren()
	for _, n in ipairs({ "Zone_Weapons", "Zone_Shields", "Zone_Banners" }) do local zs = f.Zones:FindFirstChild(n) if zs then zs:Destroy() end end
	path(f, at, 0, 4, 210)
	path(f, at, 0, 38, 210)
	local gx = 8
	for _, it in ipairs(ITEMS.LIST) do
		if it.kind == "weapon" then
			local base = at * CFrame.new(gx, 0, 12)
			part(gear, Vector3.new(3, 1, 3), base * CFrame.new(0, 0.5, 0), hx("5a3a22"), Enum.Material.Wood)
			W3.weapon(gear, base * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.pi, 0), it.model, false)
			local demo = base * CFrame.new(0, 0, 9)
			part(gear, Vector3.new(3, 1, 3), demo * CFrame.new(0, .5, 0), hx(DEMO.c1), Enum.Material.SmoothPlastic)
			part(gear, Vector3.new(3.08, .12, 3.08), demo * CFrame.new(0, .83, 0), hx(DEMO.c2), Enum.Material.Metal)
			W3.weapon(gear, demo * CFrame.new(0, 1, 0) * CFrame.Angles(0, math.pi, 0), it.model, DEMO)
			sign(gear, base * CFrame.new(0, 1.6, -8), it.name, it.price .. " crowns")
			gx += 12
		end
	end
	zone(f.Zones, gx / 2, 28, "Weapons", "Front row plain, back row in a faction's colours", at).Name = "Zone_Weapons"
	local PATS = { { "2a4aa8", "e2b43c", "pale" }, { "a3202a", "eac344", "chevron" }, { "2f7a3a", "e8e2cc", "fess" }, { "6a2c8a", "e8e2cc", "bend" }, { "2a2830", "e2b43c", "cross" }, { "c8642a", "2a2830", "bordure" } }
	local sx = 8
	for _, q in ipairs(PATS) do
		local base = at * CFrame.new(sx, 0, 46)
		part(gear, Vector3.new(0.6, 8, 0.6), base * CFrame.new(0, 4, 0.6), hx("3a2a1a"), Enum.Material.Wood)
		local H = W3.HERALD; W3.HERALD = nil
		W3.shield(gear, base * CFrame.new(0, 4, 0), "heater", hx(q[1]), hx(q[2]), q[3])
		W3.HERALD = H
		sign(gear, base * CFrame.new(0, 1.6, -8), "Shield", q[3])
		sx += 10
	end
	zone(f.Zones, (8 + sx - 10) / 2, 62, "Shields", "The six faction patterns", at).Name = "Zone_Shields"
	-- the six banners, on poles beside the shields
	local bx = sx + 16
	local b0 = bx
	for _, q in ipairs(PATS) do
		local base = at * CFrame.new(bx, 0, 46)
		part(gear, Vector3.new(0.8, 16, 0.8), base * CFrame.new(0, 8, 0), hx("3a2a1a"), Enum.Material.Wood)
		local F = R.frame(gear, base * CFrame.new(-1.6, 6, -0.8) * CFrame.Angles(0, math.pi, 0), 0, 0, 0)
		local Hh = R.HERALD; R.HERALD = nil
		R.banner(F, 0, 0, 0, hx(q[1]), hx(q[2]), q[3], 1)
		R.HERALD = Hh
		sign(gear, base * CFrame.new(0, 1.6, -8), "Banner", q[3])
		bx += 14
	end
	zone(f.Zones, (b0 + bx - 14) / 2, 62, "Banners", "The six faction patterns", at).Name = "Zone_Banners"
end

-- ===== the Menus baseplate =====
-- The menus are drawn by RPHud on a player's screen, so they come from a playtest: roblox/tools/RPMenuSnap.lua opens each menu on
-- the client, records its widgets (frames, texts, pictures, strokes, layouts) and the server keeps them in the DataStore
-- "RPShowcase", key "menus". Here each recorded menu is rebuilt on a board (a SurfaceGui the size of the player's screen).
local MENU_ORDER = { "hud", "character", "bag", "faction", "job", "map", "pass", "ranking", "settings", "shop" }
local function rebuildGui(parent, node)
	local o = Instance.new(node.c)
	for k, v in pairs(node.p or {}) do
		local val = v
		if type(v) == "table" and v.t == nil then
			-- a JSON array lost its type tag: the property's own type says what it was
			local okc, cur = pcall(function() return o[k] end)
			local ty = okc and typeof(cur)
			if ty == "UDim2" then val = UDim2.new(v[1], v[2], v[3], v[4])
			elseif ty == "Color3" then val = Color3.new(v[1], v[2], v[3])
			elseif ty == "Vector2" then val = Vector2.new(v[1], v[2])
			elseif ty == "UDim" then val = UDim.new(v[1], v[2])
			elseif ty == "EnumItem" then val = Enum[(tostring(v[1]):gsub("^Enum%.", ""))][v[2]]
			elseif ty == "Font" then val = Font.new(v[1], Enum.FontWeight[v[2]], Enum.FontStyle[v[3]]) end
		elseif type(v) == "table" then
			if v.t == "U2" then val = UDim2.new(v[1], v[2], v[3], v[4])
			elseif v.t == "C3" then val = Color3.new(v[1], v[2], v[3])
			elseif v.t == "V2" then val = Vector2.new(v[1], v[2])
			elseif v.t == "UD" then val = UDim.new(v[1], v[2])
			elseif v.t == "E" then val = Enum[v[1]][v[2]]
			elseif v.t == "F" then val = Font.new(v[1], Enum.FontWeight[v[2]], Enum.FontStyle[v[3]])
			elseif v.t == "CS" then local k = {} for _, q in ipairs(v.k) do k[#k + 1] = ColorSequenceKeypoint.new(q[1], Color3.new(q[2], q[3], q[4])) end val = ColorSequence.new(k)
			elseif v.t == "NS" then local k = {} for _, q in ipairs(v.k) do k[#k + 1] = NumberSequenceKeypoint.new(q[1], q[2]) end val = NumberSequence.new(k) end
		end
		pcall(function() o[k] = val end)
	end
	for _, ch in ipairs(node.k or {}) do rebuildGui(o, ch) end
	o.Parent = parent
	return o
end
function STEP.menus()
	local f, at = plate("menus", { "Boards" })
	local boards = f.Boards
	boards:ClearAllChildren()
	local ok, snap = pcall(function()
		return game:GetService("DataStoreService"):GetDataStore("RPShowcase"):GetAsync("menus")
	end)
	if type(snap) == "string" then snap = game:GetService("HttpService"):JSONDecode(snap) end
	if not ok or type(snap) ~= "table" or not snap.menus then
		sign(boards, at * CFrame.new(90, 2, 40), "No snapshot yet", "Run RPMenuSnap in a playtest first")
		return "no menu snapshot in the DataStore yet"
	end
	local W, H = snap.w or 1234, snap.h or 849
	local bw = 40 -- studs across a board
	local bh = bw * H / W
	local n = 0
	for _, id in ipairs(MENU_ORDER) do
		local tree = snap.menus[id]
		if tree then
			local col, row = n % 4, math.floor(n / 4)
			local x, z = 12 + col * (bw + 6) + bw / 2, 24 + row * 40
			-- the boards stand facing south, where one walks in
			local cf = at * CFrame.new(x, 4 + bh / 2, z)
			local back = part(boards, Vector3.new(bw + 1, bh + 1, 0.6), cf * CFrame.new(0, 0, 0.4), hx("2a2018"), Enum.Material.WoodPlanks)
			back.Name = "Board_" .. id
			part(boards, Vector3.new(0.8, 4, 0.8), at * CFrame.new(x - bw / 3, 2, z + 0.4), hx("2a2018"), Enum.Material.WoodPlanks)
			part(boards, Vector3.new(0.8, 4, 0.8), at * CFrame.new(x + bw / 3, 2, z + 0.4), hx("2a2018"), Enum.Material.WoodPlanks)
			local screen = part(boards, Vector3.new(bw, bh, 0.2), cf, hx("15120e"))
			screen.Name = "Screen_" .. id
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(W, H)
			sg.LightInfluence = 0
			sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			sg.MaxDistance = 500
			sg.Parent = screen
			-- the screen's edge clips what a menu draws past it (a SurfaceGui itself does not clip)
			local clip = Instance.new("Frame")
			clip.Name = "Screen"; clip.Size = UDim2.fromScale(1, 1); clip.BackgroundTransparency = 1; clip.ClipsDescendants = true
			clip.Parent = sg
			-- a UIScale straight under a ScreenGui does not scale it in game, but would scale the whole board here
			for _, g in ipairs(tree) do if g.c ~= "UIScale" then pcall(rebuildGui, clip, g) end end
			sign(boards, at * CFrame.new(x, 2, z - 6), (id:gsub("^%l", string.upper)), "Menu")
			n += 1
		end
	end
	return n .. " menus on boards"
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
-- Edit-only local backup. Rebind the pixel art after a playtest without publishing assets.
local function refresh(folder)
	local codec=game:GetService("EncodingService")
	local algorithm=Enum.CompressionAlgorithm.Zstd
	local cache=folder:FindFirstChild("PreviewPixels") or Instance.new("Configuration")
	cache.Name="PreviewPixels"
	cache.Parent=folder
	local fresh,seen={},{}
	local count=0
	for _,p in folder:GetDescendants() do
		if not p:IsA("BasePart") then continue end
		local best,rank=nil,-1
		for _,d in p:GetChildren() do
			if not d:IsA("Decal") or d.Texture~="" and not d.TextureContent.Object then continue end
			local e=d.TextureContent.Object
			local k=e and (seen[e] or hash(e)) or d:GetAttribute("PixelKey")
			if not k then continue end
			if e then seen[e]=k end
			if not fresh[k] then
				local encoded=cache:GetAttribute(k)
				local w,h=k:match("^h(%d+)_(%d+)_")
				local size=Vector2.new(tonumber(w),tonumber(h))
				local data
				if e then
					data=e:ReadPixelsBuffer(Vector2.zero,size)
					if not encoded then
						cache:SetAttribute(k,buffer.tostring(codec:Base64Encode(codec:CompressBuffer(data,algorithm,3))))
					end
				elseif encoded then
					data=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(encoded)),algorithm)
				else continue end
				local copy=game:GetService("AssetService"):CreateEditableImage({Size=size})
				if copy then copy:WritePixelsBuffer(Vector2.zero,size,data) end
				if not copy and not e then continue end
				fresh[k]=Content.fromObject(copy or e)
			end
			local c,cv=average(fresh[k])
			if c then
				local score=cv+(d.Face==Enum.NormalId.Front and .1 or 0)
				if score>rank then best,rank=c,score end
			end
			d:SetAttribute("PixelKey",k)
			d.TextureContent=fresh[k]
			if p:GetAttribute("Bone") then
				local found=false
				for _,gui in p:GetChildren() do
					if gui:IsA("SurfaceGui") and gui.Name=="PixelFace" and gui.Face==d.Face then
						gui.Pixels.ImageContent=fresh[k]
						gui.MaxDistance=0
						found=true
						break
					end
				end
				if not found then Char.pixelFace(d) end
			end
			count+=1
		end
		if best then
			p.Color=best
			if MATERIAL[p.Name] then p.Material=Enum.Material[MATERIAL[p.Name]] end
		end
	end
	table.clear(avgCache)
	return count
end
function STEP.refresh() return refresh(root) end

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

-- each baseplate and its steps
local GROUP = {
	rooms = { "lobby", "forge", "armoury", "training", "antechamber", "throne", "bedroom", "tavern" },
	characters = { "people", "custom" },
	gear = { "gear" },
	menus = { "menus" },
}
local ORDER = { "rooms", "characters", "gear", "menus" }
local function run(step, ...)
	root = workspace:FindFirstChild("Showcase")
	if step ~= "base" and not root then STEP.base() end
	if STEP[step] then return STEP[step](...) else return buildRoom(step) end
end
return function(step, ...)
	if step == "all" then
		run("base")
		for _, g in ipairs(ORDER) do for _, s in ipairs(GROUP[g]) do run(s); task.wait() end end
		return "all done, refreshed " .. refresh(root) .. " textures"
	end
	if GROUP[step] then
		local f = workspace:FindFirstChild("Showcase") and workspace.Showcase:FindFirstChild(PLATE[step].name)
		if f then f:Destroy() end
		if step == "rooms" then plate("rooms", { "Lobby", "Rooms" }); path(workspace.Showcase.Rooms, O, -40, -4, 540) end
		local last
		for _, s in ipairs(GROUP[step]) do last = run(s); task.wait() end
		return step .. " done" .. (type(last) == "string" and (": " .. last) or "")
	end
	local r = run(step, ...)
	return step .. " done: " .. (r or (#workspace.Showcase:GetDescendants() .. " pieces in the showcase"))
end
