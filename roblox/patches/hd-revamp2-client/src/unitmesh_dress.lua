-- HEROLOOK (revamp "Heroes of the bastion", lots 3 and 5): what a hero wears over the game's model, read from the attributes the
-- server writes on his unit. Tier (1 recruit, 2 veteran, 3 champion): a plume on the head, iron grey then gold, and gold shoulder
-- pieces for the champion. Cos_helmet: a cap in the item's colour. Cos_cape: a cloth down the back. Cos_colors: a tabard on the chest.
-- Plain blocks that follow the head and the torso of the drawn body (moved with the same BulkMoveTo as the body, tipped over with it
-- when he falls). Looks only: nothing here changes the fight.
local CATALOG
local function heroCol(id, fallback)
	if type(id) ~= "string" or id == "" then return fallback end
	if CATALOG == nil then
		local cm = game:GetService("ReplicatedStorage"):FindFirstChild("NaranxiaCatalog")
		if not cm then return fallback end
		local ok, v = pcall(require, cm)
		CATALOG = (ok and type(v) == "table") and v or false
	end
	local it = CATALOG and type(CATALOG.ITEMS) == "table" and CATALOG.ITEMS[id]
	local v = type(it) == "table" and it.look or nil
	if type(v) == "table" and not v[1] then v = v.color or v.col or v.c or v.main or v.primary end
	if typeof(v) == "Color3" then return v end
	if type(v) == "string" then
		local ok, c = pcall(Color3.fromHex, v)
		if ok then return c end
	end
	if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then return Color3.fromRGB(v[1], v[2], v[3]) end
	return fallback
end
local function dress(r)
	if r.acc then for _, a in ipairs(r.acc) do a.p:Destroy() end end
	r.acc = nil
	local m = r.m
	local tier = tonumber(m:GetAttribute("Tier")) or 0
	local helm, cape, cols = m:GetAttribute("Cos_helmet") or "", m:GetAttribute("Cos_cape") or "", m:GetAttribute("Cos_colors") or ""
	if tier < 2 and helm == "" and cape == "" and cols == "" then return end
	local head, torso = r.pm and r.pm.head, r.pm and r.pm.torso
	if not head or not torso then return end
	local acc = {}
	local function add(on, size, off, col, mat)
		local p = Instance.new("Part")
		p.Name = "HeroLook"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = mat or Enum.Material.SmoothPlastic; p.Color = col; p.Size = size
		p.CFrame = r.cf * off
		p.Parent = r.look
		acc[#acc + 1] = { p = p, on = on, off = off }
	end
	-- the unit looks along -Z: +Z is his back, +Y up; the offsets are from the centre of the head or of the torso
	local hw, hh = math.max(head.Size.X, head.Size.Z), head.Size.Y
	local tw, th, td = math.max(torso.Size.X, torso.Size.Z), torso.Size.Y, math.min(torso.Size.X, torso.Size.Z)
	local GOLD, IRON = Color3.fromRGB(240, 205, 115), Color3.fromRGB(196, 200, 212)
	local top = hh * 0.5
	if helm ~= "" then
		add(head, Vector3.new(hw * 1.14, hh * 0.44, hw * 1.14), CFrame.new(0, hh * 0.34, 0), heroCol(helm, Color3.fromRGB(150, 156, 170)), Enum.Material.Metal)
		top = hh * 0.56
	end
	if tier >= 2 then
		local ph = hh * (tier >= 3 and 0.75 or 0.5)
		add(head, Vector3.new(hw * 0.2, ph, hw * 0.55), CFrame.new(0, top + ph / 2, hw * 0.1), tier >= 3 and GOLD or IRON)
	end
	if tier >= 3 then
		for _, sx in ipairs({ -1, 1 }) do
			add(torso, Vector3.new(tw * 0.34, th * 0.14, td * 1.2), CFrame.new(sx * tw * 0.52, th * 0.44, 0), GOLD, Enum.Material.Metal)
		end
	end
	if cape ~= "" then
		local ct = math.max(0.12, td * 0.16)
		add(torso, Vector3.new(tw * 0.96, th * 1.3, ct), CFrame.new(0, -th * 0.16, td / 2 + ct / 2 + 0.04) * CFrame.Angles(math.rad(-7), 0, 0), heroCol(cape, heroCol(cols, Color3.fromRGB(56, 92, 190))), Enum.Material.Fabric)
	end
	if cols ~= "" then
		local ct = math.max(0.08, td * 0.1)
		add(torso, Vector3.new(tw * 0.52, th * 0.86, ct), CFrame.new(0, -th * 0.05, -(td / 2 + ct / 2 + 0.02)), heroCol(cols, Color3.fromRGB(56, 92, 190)), Enum.Material.Fabric)
	end
	if #acc > 0 then r.acc = acc end
end

