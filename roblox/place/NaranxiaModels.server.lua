-- Naranxia (Roblox port): blocky models in the Minecraft / Blockbench manner (SmoothPlastic, flat colours).
local Mo = {}
local SP = Enum.Material.SmoothPlastic
local RGB = Color3.fromRGB
local K = {
	stone = RGB(150, 150, 156), dark = RGB(96, 98, 106), plaster = RGB(226, 216, 194), wood = RGB(112, 80, 52), plank = RGB(150, 112, 72),
	roof = RGB(150, 56, 44), roof2 = RGB(110, 78, 56), gold = RGB(222, 182, 64), leaf = RGB(62, 124, 52), leaf2 = RGB(78, 146, 60),
	dirt = RGB(120, 90, 60), crop = RGB(206, 182, 84), cropG = RGB(110, 160, 70), red = RGB(150, 28, 36), blue = RGB(60, 90, 170),
	skin = RGB(230, 190, 150), zskin = RGB(120, 168, 92), iron = RGB(70, 72, 78), black = RGB(30, 30, 34), purple = RGB(150, 90, 220), white = RGB(236, 232, 222),
}
Mo.K = K
local function P(m, x, y, z, sx, sy, sz, col, o)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Material = SP
	p.Size = Vector3.new(sx, sy, sz)
	p.Color = col
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = CFrame.new(x, y, z)
	if o then
		if o.t then p.Transparency = o.t end
		if o.name then p.Name = o.name end
		if o.shadow == false then p.CastShadow = false end
	end
	p.Parent = m
	return p
end
Mo.P = P
local function roof(m, x, y, z, w, d, col, n)
	for i = 0, n - 1 do
		local f = 1 - i / n
		P(m, x, y + i * 2 + 1, z, math.max(2, w * f), 2, math.max(2, d * f), col)
	end
end
local function tree(m, x, z, s)
	s = s or 1
	P(m, x, 3 * s, z, 1.4 * s, 6 * s, 1.4 * s, K.wood)
	P(m, x, 7 * s, z, 6 * s, 4 * s, 6 * s, K.leaf)
	P(m, x, 10 * s, z, 3.6 * s, 2 * s, 3.6 * s, K.leaf2)
end
local function house(m, w, d, h, wallCol, roofCol, frontZ)
	P(m, 0, 1, 0, w + 2, 2, d + 2, K.stone)
	P(m, 0, 2 + h / 2, 0, w, h, d, wallCol)
	for _, cx in ipairs({ -w / 2 + 0.6, w / 2 - 0.6 }) do for _, cz in ipairs({ -d / 2 + 0.6, d / 2 - 0.6 }) do P(m, cx, 2 + h / 2, cz, 1.4, h, 1.4, K.wood) end end
	roof(m, 0, 2 + h, 0, w + 3, d + 3, roofCol, math.max(3, math.floor(math.min(w, d) / 6)))
	P(m, 0, 2 + 3.5, d / 2 + 0.1, 4, 7, 0.4, K.wood)
	for _, x in ipairs({ -w / 4, w / 4 }) do P(m, x, 2 + h * 0.6, d / 2 + 0.1, 3, 3, 0.3, RGB(170, 205, 235), { t = 0.3 }) end
end

function Mo.building(t, S)
	local m = Instance.new("Model")
	m.Name = t
	local h = S / 2
	if t == "castle" then
		P(m, 0, 0.5, 0, S, 1, S, K.dark)
		for _, v in ipairs({ { 0, -h + 2, S, 4 }, { 0, h - 2, S, 4 }, { -h + 2, 0, 4, S }, { h - 2, 0, 4, S } }) do P(m, v[1], 9, v[2], v[3], 16, v[4], K.stone) end
		for i = -h + 4, h - 4, 6 do for _, z in ipairs({ -h + 2, h - 2 }) do P(m, i, 18, z, 3, 2, 4, K.stone) end; for _, x in ipairs({ -h + 2, h - 2 }) do P(m, x, 18, i, 4, 2, 3, K.stone) end end
		for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
			P(m, sx * (h - 6), 13, sz * (h - 6), 12, 26, 12, K.stone)
			roof(m, sx * (h - 6), 26, sz * (h - 6), 15, 15, K.roof, 5)
		end end
		P(m, 0, 15, 0, 30, 30, 30, K.stone)
		roof(m, 0, 30, 0, 34, 34, K.roof, 7)
		P(m, 0, 7, h - 1.8, 12, 12, 1, K.black)
		P(m, 0, 13.5, h - 1.6, 14, 1, 1.2, K.gold)
		for _, x in ipairs({ -9, 9 }) do P(m, x, 22, 15.2, 4, 10, 0.4, K.red); P(m, x, 26.5, 15.3, 4.4, 0.8, 0.4, K.gold) end
	elseif t == "house" then
		house(m, S - 12, S - 12, 12, K.plaster, K.roof)
	elseif t == "bakery" then
		house(m, S - 6, S - 6, 9, K.plaster, K.roof2)
		P(m, -h / 2, 16, -h / 2, 2.4, 12, 2.4, K.dark)
	elseif t == "farm" then
		P(m, 0, 0.4, 0, S - 2, 0.8, S - 2, K.dirt)
		for i = -h + 6, h - 6, 6 do P(m, i, 1.2, 4, 3, 1, S - 14, (math.floor(i / 6) % 2 == 0) and K.crop or K.cropG) end
		P(m, -h + 8, 1, -h + 6, 12, 2, 10, K.stone)
		P(m, -h + 8, 6, -h + 6, 10, 8, 8, K.plank)
		roof(m, -h + 8, 10, -h + 6, 12, 10, K.roof2, 3)
		for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do P(m, sx * (h - 1), 1.5, sz * (h - 1), 0.6, 3, 0.6, K.wood) end end
	elseif t == "storage" then
		P(m, 0, 1, 0, S - 8, 2, S - 14, K.stone)
		P(m, 0, 9, 0, S - 12, 14, S - 18, K.plank)
		roof(m, 0, 16, 0, S - 9, S - 15, K.roof2, 4)
		P(m, 0, 6, (S - 18) / 2 + 0.1, 10, 10, 0.4, K.wood)
		for i = 1, 4 do P(m, -h + 4 + i * 4, 1.5, h - 4, 3, 3, 3, K.plank) end
	elseif t == "barracks" then
		P(m, 0, 0.3, 0, S - 2, 0.6, S - 2, RGB(176, 164, 134))
		P(m, 0, 11, -S / 6, S - 16, 20, S / 2, K.stone)
		roof(m, 0, 21, -S / 6, S - 12, S / 2 + 4, K.roof, 6)
		P(m, 0, 7, -S / 6 + S / 4 + 0.1, 10, 12, 0.4, K.black)
		for _, x in ipairs({ -h / 2, h / 2 }) do P(m, x, 16, -S / 6 + S / 4 + 0.2, 5, 12, 0.4, K.red); P(m, x, 22.3, -S / 6 + S / 4 + 0.25, 5.4, 0.8, 0.4, K.gold) end
		for i = -2, 2 do P(m, i * 8, 3, h / 2, 0.6, 6, 0.6, K.wood); P(m, i * 8, 4.5, h / 2, 2, 2.4, 1.2, K.crop) end
	elseif t == "tower" then
		P(m, 0, 20, 0, S - 6, 40, S - 6, K.stone)
		P(m, 0, 40.5, 0, S - 2, 1, S - 2, K.dark)
		for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do P(m, sx * (h - 2.5), 42.5, sz * (h - 2.5), 3, 3, 3, K.stone) end end
		for _, v in ipairs({ { 0, h - 1.5 }, { 0, -h + 1.5 } }) do P(m, v[1], 42.5, v[2], 3, 3, 3, K.stone) end
		P(m, 0, 30, h - 2.9, 1.2, 4, 0.3, K.black); P(m, 0, 18, h - 2.9, 1.2, 4, 0.3, K.black)
		P(m, 0, 46, 0, 0.4, 8, 0.4, K.dark); P(m, 1.8, 48.5, 0, 3.2, 2, 0.15, K.red)
	elseif t == "wall" then
		P(m, 0, 7, 0, S, 14, S - 4, K.stone)
		for _, x in ipairs({ -h + 2, 0, h - 2 }) do P(m, x, 15.5, -h / 2 + 1.5, 3, 3, 3, K.stone); P(m, x, 15.5, h / 2 - 1.5, 3, 3, 3, K.stone) end
	elseif t == "gate" then
		for _, x in ipairs({ -h + 2, h - 2 }) do P(m, x, 9, 0, 4, 18, S - 4, K.stone) end
		P(m, 0, 15, 0, S, 6, S - 4, K.stone)
		P(m, 0, 6, 0, S - 8, 12, 1, K.wood)
		P(m, 0, 6, -0.6, S - 8, 0.6, 0.2, K.iron)
	elseif t == "academy" then
		P(m, 0, 1, 0, S - 4, 2, S - 4, K.white)
		P(m, 0, 12, -2, S - 16, 20, S - 20, K.plaster)
		for i = -2, 2 do P(m, i * (S - 20) / 4, 12, (S - 20) / 2 + 2, 2, 20, 2, K.white) end
		P(m, 0, 22.5, 2, S - 14, 1, S - 14, K.white)
		roof(m, 0, 23, -2, S - 18, S - 22, K.blue, 6)
	elseif t == "market" then
		P(m, 0, 0.3, 0, S - 2, 0.6, S - 2, RGB(184, 172, 150))
		local cols = { K.red, K.blue, RGB(70, 140, 70), RGB(210, 150, 50) }
		local n = 0
		for _, sx in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
			n += 1
			local x, z = sx * h / 2, sz * h / 2
			P(m, x, 2.5, z, 10, 1, 5, K.plank)
			for _, px in ipairs({ -4.6, 4.6 }) do P(m, x + px, 4, z, 0.5, 8, 0.5, K.wood) end
			P(m, x, 8.2, z, 11, 0.5, 7, cols[n])
			for i = -2, 2 do P(m, x + i * 1.6, 3.4, z, 1, 0.8, 1, cols[(n + i) % 4 + 1]) end
		end end
		P(m, 0, 2, 0, 5, 4, 5, K.stone); P(m, 0, 4.2, 0, 3, 0.4, 3, RGB(60, 120, 190))
	elseif t == "forester" then
		P(m, -h + 10, 1, -h + 10, 16, 2, 16, K.stone)
		P(m, -h + 10, 7, -h + 10, 13, 10, 13, K.wood)
		roof(m, -h + 10, 12, -h + 10, 16, 16, K.roof2, 4)
		for _, v in ipairs({ { 6, -10 }, { 14, 4 }, { -4, 10 }, { 10, 16 }, { -14, 16 }, { 18, -16 } }) do tree(m, v[1] * S / 64, v[2] * S / 64, 0.8) end
	elseif t == "mine" then
		P(m, 0, 6, 0, S - 6, 12, S - 6, K.dark)
		P(m, 0, 13, 0, S - 16, 4, S - 16, K.stone)
		P(m, 0, 5, h - 3 + 0.1, 8, 8, 0.4, K.black)
		P(m, 0, 9.4, h - 3 + 0.2, 9, 1, 0.6, K.wood)
		P(m, 6, 1.5, h + 2, 3, 2, 4, K.iron); P(m, 6, 2.8, h + 2, 2.4, 0.6, 3.2, K.gold)
	elseif t == "well" then
		for _, v in ipairs({ { 0, -2.2, 5, 0.8 }, { 0, 2.2, 5, 0.8 }, { -2.2, 0, 0.8, 3.6 }, { 2.2, 0, 0.8, 3.6 } }) do P(m, v[1], 1.5, v[2], v[3], 3, v[4], K.stone) end
		P(m, 0, 0.8, 0, 3.6, 0.2, 3.6, RGB(40, 80, 140))
		for _, x in ipairs({ -2.2, 2.2 }) do P(m, x, 5, 0, 0.5, 4, 0.5, K.wood) end
		P(m, 0, 7.4, 0, 6, 0.5, 5, K.roof)
	elseif t == "statue" then
		P(m, 0, 3, 0, 12, 6, 12, K.stone)
		P(m, 0, 6.5, 0, 9, 1, 9, K.gold)
		P(m, 0, 11, 0, 4, 8, 3, K.gold)
		P(m, 0, 16.5, 0, 3, 3, 3, K.gold)
		P(m, 0, 18.4, 0, 3.4, 0.8, 3.4, K.gold)
	end
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

function Mo.ghost(S)
	local m = Instance.new("Model")
	P(m, 0, 4, 0, S, 8, S, RGB(80, 200, 80), { t = 0.6, name = "Ghost", shadow = false })
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

function Mo.setBuilt(m, frac)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local t0 = p:GetAttribute("T0")
			if t0 == nil then t0 = p.Transparency; p:SetAttribute("T0", t0) end
			p.Transparency = math.max(t0, 0.7 * (1 - frac))
		end
	end
end

local ZB = { zombie = RGB(70, 100, 130), husk = RGB(150, 156, 120), runner = RGB(196, 118, 86), brute = RGB(78, 98, 60) }
-- Exact Naranxia unit skins: 6 parts per unit (MC player model), sizes from the game's mkModel, faces painted by the client.
local SPS = 6
local SKA = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local SKI = {}
for i = 1, 64 do SKI[SKA:byte(i)] = i - 1 end
Mo.SKI = SKI
local PNAME = { torso = "Body", head = "Head", leg = "Legs", legL = "LegL", arm = "Arm", armL = "ArmL", shield = "Shield" }
local function palColor(pal, i)
	local o = (i - 1) * 6 + 1
	return Color3.fromRGB(tonumber(pal:sub(o, o + 1), 16), tonumber(pal:sub(o + 2, o + 3), 16), tonumber(pal:sub(o + 4, o + 5), 16))
end
local function domColor(S, f)
	if not f then return Color3.fromRGB(128, 128, 128) end
	local cnt, best, bi = {}, 0, 1
	local str = f[3]
	for i = 1, #str do
		local v = SKI[str:byte(i)]
		if v > 0 then cnt[v] = (cnt[v] or 0) + 1; if cnt[v] > best then best = cnt[v]; bi = v end end
	end
	return palColor(S.pal, bi)
end
function Mo.skinned(t, d)
	local S = Mo.SK and Mo.SK[t]
	if not S then return nil end
	local m = Instance.new("Model")
	m.Name = t
	local k = S.sc * SPS
	local list, lowest = {}, math.huge
	for name, p in pairs(S.parts) do
		local src = p.same and S.parts[p.same] or p
		local mn, mx = src.min, src.max
		local size = Vector3.new(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]) * k
		local c = Vector3.new(p.pivot[1] + (mn[1] + mx[1]) / 2, p.pivot[2] + (mn[2] + mx[2]) / 2, p.pivot[3] + (mn[3] + mx[3]) / 2) * k
		lowest = math.min(lowest, c.Y - size.Y / 2)
		table.insert(list, { name = name, key = p.same or name, size = size, c = c, col = domColor(S, src.faces and (src.faces.Front or src.faces.Back)), front = src.faces and src.faces.Front })
	end
	for _, e in ipairs(list) do
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = true; p.CastShadow = true
		p.Material = SP
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Size = Vector3.new(math.max(0.05, e.size.X), math.max(0.05, e.size.Y), math.max(0.05, e.size.Z))
		p.Color = e.col
		-- the game's models look down +Z, Roblox units look down -Z: turn the model half a turn
		p.CFrame = CFrame.new(-e.c.X, e.c.Y - lowest, -e.c.Z) * CFrame.Angles(0, math.pi, 0)
		p.Name = PNAME[e.name] or e.name
		p:SetAttribute("Skin", e.key)
		p.Parent = m
		local f = Mo.BANDS and e.front
		if f then
			local w, h, str = f[1], f[2], f[3]
			local rows = {}
			for y = 0, h - 1 do
				local cnt, best, bi = {}, 0, 0
				for x = 0, w - 1 do
					local v = SKI[str:byte(y * w + x + 1)]
					if v > 0 then cnt[v] = (cnt[v] or 0) + 1; if cnt[v] > best then best = cnt[v]; bi = v end end
				end
				rows[y + 1] = bi
			end
			-- merge rows of close colours
			local y = 1
			while y <= h do
				local c0 = rows[y]
				local y2 = y
				while y2 < h and (rows[y2 + 1] == c0 or (c0 > 0 and rows[y2 + 1] > 0 and (function(a, b)
					local ca, cb = palColor(S.pal, a), palColor(S.pal, b)
					return math.abs(ca.R - cb.R) + math.abs(ca.G - cb.G) + math.abs(ca.B - cb.B) < 0.28
				end)(c0, rows[y2 + 1]))) do y2 += 1 end
				if c0 > 0 then
					local col = palColor(S.pal, c0)
					local dh = p.Size.Y / h
					local band = Instance.new("Part")
					band.Anchored = true; band.CanCollide = false; band.CanQuery = false; band.CastShadow = false
					band.Material = SP
					band.TopSurface = Enum.SurfaceType.Smooth; band.BottomSurface = Enum.SurfaceType.Smooth
					band.Size = Vector3.new(p.Size.X + 0.03, dh * (y2 - y + 1), p.Size.Z + 0.03)
					band.Color = col
					band.CFrame = p.CFrame * CFrame.new(0, p.Size.Y / 2 - dh * (y - 1) - band.Size.Y / 2, 0)
					band.Name = p.Name .. "Band"
					band:SetAttribute("Band", true)
					band.Parent = m
				end
				y = y2 + 1
			end
		end
	end
	m.WorldPivot = CFrame.new()
	return m
end

function Mo.unit(t, d)
	do local sk = Mo.skinned(t, d) if sk then return sk end end
	local m = Instance.new("Model")
	m.Name = t
	local s = ({ brute = 1.8, captain = 1.15, king = 1.3, guard = 1.15, husk = 0.85 })[t] or 1
	s = s * 2.25
	if t == "cannon" then
		P(m, 0, 1.2, 0, 2.6, 1.2, 3.6, K.wood, { name = "Body" })
		for _, x in ipairs({ -1.6, 1.6 }) do for _, z in ipairs({ -1.1, 1.1 }) do P(m, x, 1, z, 0.4, 2, 2, K.black) end end
		P(m, 0, 2.4, -0.8, 1.2, 1.2, 4.4, K.iron)
	else
		local zombie = d.zombie
		local body = zombie and ZB[t] or Color3.fromRGB(d.col[1], d.col[2], d.col[3])
		local skin = zombie and K.zskin or K.skin
		local legs = zombie and RGB(60, 70, 90) or RGB(60, 60, 84)
		P(m, 0, 0.6 * s, 0, 1.0 * s, 1.2 * s, 0.55 * s, legs, { name = "Legs" })
		P(m, 0, 1.8 * s, 0, 1.0 * s, 1.2 * s, 0.55 * s, body, { name = "Body" })
		P(m, 0, 2.8 * s, 0, 0.8 * s, 0.8 * s, 0.8 * s, skin, { name = "Head" })
		if zombie then
			for _, x in ipairs({ -0.7, 0.7 }) do P(m, x * s, 2.1 * s, -0.45 * s, 0.4 * s, 0.4 * s, 1.1 * s, skin) end
			P(m, -0.18 * s, 2.9 * s, -0.41 * s, 0.15 * s, 0.12 * s, 0.02, K.black); P(m, 0.18 * s, 2.9 * s, -0.41 * s, 0.15 * s, 0.12 * s, 0.02, K.black)
		else
			P(m, 0, 1.85 * s, 0, 1.9 * s, 1.1 * s, 0.45 * s, body, { name = "Arms" })
			for _, x in ipairs({ -0.75, 0.75 }) do P(m, x * s, 1.25 * s, 0, 0.4 * s, 0.3 * s, 0.4 * s, skin) end
			P(m, 0, 3.15 * s, 0, 0.84 * s, 0.2 * s, 0.84 * s, RGB(90, 60, 40))
			if t == "knight" or t == "guard" or t == "captain" or t == "king" then
				P(m, 0.85 * s, 1.9 * s, -0.6 * s, 0.12 * s, 1.5 * s, 0.12 * s, K.iron)
				P(m, -0.85 * s, 1.8 * s, -0.15 * s, 0.12 * s, 1.1 * s, 0.9 * s, (t == "captain") and K.gold or K.blue)
			elseif t == "archer" then
				P(m, 0.85 * s, 1.9 * s, -0.3 * s, 0.12 * s, 1.7 * s, 0.12 * s, K.wood)
			elseif t == "peasant" then
				P(m, 0.85 * s, 1.6 * s, -0.4 * s, 0.12 * s, 1.4 * s, 0.12 * s, K.wood)
				P(m, 0, 3.25 * s, 0, 1.2 * s, 0.15 * s, 1.2 * s, K.crop)
			end
			if t == "king" then
				P(m, 0, 3.35 * s, 0, 0.9 * s, 0.25 * s, 0.9 * s, K.gold)
				P(m, 0, 1.8 * s, 0.33 * s, 1.0 * s, 1.6 * s, 0.1 * s, K.red)
			end
		end
	end
	m.PrimaryPart = m:FindFirstChild("Body")
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

function Mo.node(kind)
	local m = Instance.new("Model")
	m.Name = kind
	if kind == "w" then
		tree(m, 0, 0, 1.3)
	elseif kind == "s" then
		P(m, 0, 2.5, 0, 7, 5, 6, K.stone); P(m, 1.8, 5.5, 0.6, 3.6, 2.4, 3.4, K.stone); P(m, -2.6, 1.8, -1.8, 3.4, 3.6, 3.4, K.dark)
	else
		P(m, 0, 2.2, 0, 6, 4.4, 5, K.dark); P(m, 1.6, 4.8, 0.4, 3, 2, 3, K.stone)
		P(m, -1.5, 3.6, -2.55, 1.6, 1.4, 0.2, K.gold); P(m, 1.8, 2, 2.55, 1.4, 1.6, 0.2, K.gold); P(m, 1.6, 6, 0.4, 1.2, 0.6, 1.2, K.gold)
	end
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

function Mo.portal()
	local m = Instance.new("Model")
	m.Name = "Portal"
	for i = 0, 7 do
		local a = i * math.pi / 4
		P(m, math.cos(a) * 6, 6 + math.sin(a) * 6, 0, 2.6, 2.6, 1.2, K.purple)
	end
	P(m, 0, 6, 0, 9, 9, 0.3, RGB(90, 40, 140), { t = 0.4 })
	m.WorldPivot = CFrame.new(0, 0, 0)
	return m
end

return Mo
