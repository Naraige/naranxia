-- RP gear preview: voxel weapons and shields drawn as pixel sprites with an automatic dark outline (the Minecraft item look),
-- one SmoothPlastic cube a pixel (runs of a colour merged), all at the character's pixel scale.
local P = 0.16
local M = {}
local function hx(h) return Color3.fromHex(h) end
local PAL = {
	o = "2a2622", S = "dfe5ec", s = "a2abb6", d = "626a74", g = "eac344", G = "a07c1e", w = "a77a4b", W = "6c4b2c",
	h = "74462a", H = "432816", r = "ece4cc", c = "6ab0ff", C = "d4f2ff", R = "c8263a", E = "34a854", i = "767d86", I = "454a52",
	f = "f2f0e8", b = "3a2a1c",
}
M.PAL = PAL
local function grid(W, H)
	local g = { W = W, H = H }
	for y = 0, H - 1 do g[y] = {} for x = 0, W - 1 do g[y][x] = "." end end
	function g.set(x, y, ch) if x >= 0 and x < W and y >= 0 and y < H then g[y][x] = ch end end
	function g.rect(x0, y0, x1, y1, ch) for y = y0, y1 do for x = x0, x1 do g.set(x, y, ch) end end end
	return g
end
local function outline(g)
	local W, H = g.W, g.H
	local out = grid(W + 2, H + 2)
	for y = 0, H - 1 do for x = 0, W - 1 do out.set(x + 1, y + 1, g[y][x]) end end
	local add = {}
	for y = 0, H + 1 do for x = 0, W + 1 do
		if out[y][x] == "." then
			for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local yy, xx = y + d[2], x + d[1]
				if out[yy] and out[yy][xx] and out[yy][xx] ~= "." and out[yy][xx] ~= "o" and out[yy][xx] ~= "r" then add[#add + 1] = { x, y } break end
			end
		end
	end end
	for _, a in ipairs(add) do out.set(a[1], a[2], "o") end
	return out
end
-- SWORDS
local function sword(W, bl, bw, gw, gl, o)
	o = o or {}
	local H = bl + gl + 4
	local g = grid(W, H)
	local cx = math.floor(W / 2)
	local x0 = cx - math.floor(bw / 2)
	g.set(cx, 0, "S")
	for y = 1, bl do
		for k = 0, bw - 1 do
			local ch = (k == 0) and "S" or ((k == bw - 1) and "d" or "s")
			if o.fuller and k == math.floor(bw / 2) and y > 2 and y < bl then ch = "d" end
			g.set(x0 + k, y, ch)
		end
		if bw == 2 and y == 1 then g.set(x0 + 1, y, ".") end
	end
	local gy = bl + 1
	for x = cx - math.floor(gw / 2), cx + math.floor(gw / 2) do g.set(x, gy, "g") end
	g.set(cx - math.floor(gw / 2), gy, "G") g.set(cx + math.floor(gw / 2), gy, "G")
	if o.drop then g.set(cx - math.floor(gw / 2), gy + 1, "G") g.set(cx + math.floor(gw / 2), gy + 1, "G") end
	if o.gem then g.set(cx, gy, "R") end
	for y = gy + 1, gy + gl do g.set(cx, y, (y % 2 == 0) and "h" or "H") end
	g.rect(cx - 1, H - 2, cx + 1, H - 2, "g") g.set(cx, H - 1, "G")
	if o.gem then g.set(cx, H - 2, "R") end
	return g
end
local function sabre()
	local g = grid(9, 21)
	for y = 0, 14 do
		local t = (14 - y) / 14
		local x = 2 + math.floor(t * t * 4 + 0.5)
		g.set(x, y, "S") if y > 0 then g.set(x + 1, y, "s") end if y > 3 then g.set(x + 2, y, "d") end
	end
	g.rect(2, 15, 6, 15, "g") g.set(2, 15, "G") g.set(6, 15, "G")
	for y = 16, 18 do g.set(4, y, (y % 2 == 0) and "h" or "H") g.set(6, y, "g") end
	g.rect(4, 19, 6, 19, "g") g.set(4, 20, "G")
	return g
end
local function rapier()
	local g = grid(9, 26)
	for y = 0, 18 do g.set(4, y, "S") if y > 1 then g.set(5, y, "d") end end
	g.rect(1, 19, 7, 19, "g") g.set(1, 19, "G") g.set(7, 19, "G")
	g.set(2, 20, "g") g.set(6, 20, "g") g.set(2, 21, "g") g.set(6, 21, "g") g.rect(2, 22, 6, 22, "g")
	for y = 20, 23 do g.set(4, y, (y % 2 == 0) and "h" or "H") end
	g.rect(3, 24, 5, 24, "g") g.set(4, 25, "G") g.set(4, 24, "E")
	return g
end
-- AXES AND BLUNT
local function handle(g, x, y0, y1, wrapFrom)
	for y = y0, y1 do
		local ch = (y % 3 == 0) and "W" or "w"
		if wrapFrom and y >= wrapFrom then ch = (y % 2 == 0) and "h" or "H" end
		g.set(x, y, ch)
	end
	g.set(x, y1, "I")
end
local function hatchet()
	local g = grid(7, 15)
	handle(g, 4, 1, 14, 11)
	g.set(4, 0, "I")
	g.rect(1, 1, 3, 5, "s") g.rect(0, 2, 0, 4, "S") g.set(1, 1, "S") g.set(1, 5, "S") g.rect(3, 1, 3, 5, "i")
	return g
end
local function battleaxe()
	local g = grid(11, 25)
	handle(g, 7, 1, 24, 20)
	g.set(7, 0, "S")
	for y = 1, 10 do
		local xl = math.floor(math.abs(y - 5.5) * 0.7)
		for x = xl, 6 do g.set(x, y, (x == xl) and "S" or ((x >= 5) and "i" or "s")) end
	end
	g.rect(8, 4, 9, 6, "s") g.set(9, 5, "S")
	return g
end
local function doubleaxe()
	local g = grid(13, 24)
	handle(g, 6, 1, 23, 19)
	g.set(6, 0, "S")
	for y = 1, 9 do
		local d = math.floor(math.abs(y - 5) * 0.8)
		for x = d, 5 do g.set(x, y, (x == d) and "S" or ((x == 5) and "i" or "s")) end
		for x = 7, 12 - d do g.set(x, y, (x == 12 - d) and "S" or ((x == 7) and "i" or "s")) end
	end
	return g
end
local function mace()
	local g = grid(7, 19)
	handle(g, 3, 7, 18, 15)
	g.rect(1, 1, 5, 5, "i") g.set(2, 2, "S") g.set(4, 4, "I") g.set(5, 5, "I")
	for _, p in ipairs({ { 3, 0 }, { 0, 3 }, { 6, 3 }, { 0, 2 }, { 0, 4 }, { 6, 2 }, { 6, 4 } }) do g.set(p[1], p[2], "s") end
	g.rect(2, 6, 4, 6, "I")
	return g
end
local function flail()
	local g = grid(11, 21)
	handle(g, 8, 9, 20, 17)
	g.set(8, 8, "I")
	for k, p in ipairs({ { 7, 7 }, { 6, 6 }, { 5, 5 }, { 4, 4 } }) do g.set(p[1], p[2], (k % 2 == 0) and "i" or "I") end
	g.rect(1, 1, 3, 3, "i") g.set(1, 1, "S") g.set(3, 3, "I")
	for _, p in ipairs({ { 2, 0 }, { 0, 2 }, { 4, 2 }, { 2, 4 }, { 0, 0 }, { 4, 0 }, { 0, 4 } }) do g.set(p[1], p[2], "S") end
	return g
end
local function warhammer()
	local g = grid(11, 25)
	handle(g, 5, 4, 24, 20)
	g.set(5, 0, "S") g.set(5, 1, "s")
	g.rect(6, 1, 9, 3, "i") g.rect(9, 1, 9, 3, "I") g.rect(6, 1, 9, 1, "s")
	g.rect(1, 2, 4, 2, "s") g.rect(3, 1, 4, 1, "s") g.rect(3, 3, 4, 3, "d") g.set(1, 2, "S")
	g.rect(5, 2, 5, 3, "I")
	return g
end
-- POLEARMS
local function spear()
	local g = grid(5, 35)
	handle(g, 2, 7, 34, nil)
	g.set(2, 0, "S") g.rect(1, 1, 3, 2, "s") g.set(1, 1, "S") g.set(1, 2, "S") g.rect(0, 3, 4, 3, "s") g.set(0, 3, "S") g.rect(1, 4, 3, 4, "s") g.set(2, 5, "d")
	g.rect(1, 6, 3, 6, "I") g.set(2, 1, "S")
	return g
end
local function trident()
	local g = grid(7, 33)
	handle(g, 3, 6, 32, nil)
	for _, x in ipairs({ 0, 3, 6 }) do g.set(x, 0, "S") g.rect(x, 1, x, 3, "s") end
	g.rect(0, 4, 6, 4, "s") g.rect(2, 5, 4, 5, "I") g.set(3, 4, "g")
	return g
end
local function halberd()
	local g = grid(11, 37)
	handle(g, 6, 4, 36, nil)
	g.set(6, 0, "S") g.rect(6, 1, 6, 3, "s") g.set(5, 2, "s") g.set(7, 2, "s")
	for y = 5, 11 do
		local xl = math.floor(math.abs(y - 8) * 0.8)
		for x = xl, 5 do g.set(x, y, (x == xl) and "S" or ((x == 5) and "i" or "s")) end
	end
	g.rect(7, 6, 9, 6, "s") g.set(9, 7, "s") g.set(10, 8, "S")
	g.rect(5, 12, 7, 12, "I")
	return g
end
-- RANGED AND MAGIC
local function bow(H)
	local g = grid(8, H)
	local mid = (H - 1) / 2
	for y = 0, H - 1 do
		local t = (y - mid) / mid
		local lx = math.floor(3.4 * t * t + 0.5)
		local grip = math.abs(y - mid) <= 2
		g.set(lx, y, grip and "h" or ((y == 0 or y == H - 1) and "W" or "w"))
		if not grip and lx + 1 <= 4 then g.set(lx + 1, y, (y % 4 == 0) and "W" or "w") end
		if y >= 1 and y <= H - 2 then g.set(7, y, "r") end
	end
	return g
end
local function crossbow()
	local g = grid(13, 16)
	g.set(6, 0, "S") g.set(6, 1, "s")
	g.rect(0, 2, 12, 2, "i") g.set(0, 2, "I") g.set(12, 2, "I")
	for k = 1, 5 do g.set(k, 2 + k, "r") g.set(12 - k, 2 + k, "r") end
	for y = 2, 15 do g.set(6, y, (y % 3 == 0) and "W" or "w") end
	g.set(7, 11, "I") g.rect(5, 14, 7, 15, "W")
	return g
end
local function staff()
	local g = grid(7, 30)
	for y = 6, 29 do g.set(3, y, (y % 6 == 0) and "g" or ((y % 2 == 0) and "W" or "w")) end
	g.set(3, 0, "C") g.rect(2, 1, 4, 4, "c") g.rect(3, 1, 3, 3, "C")
	g.rect(1, 2, 1, 5, "g") g.rect(5, 2, 5, 5, "g") g.rect(2, 5, 4, 5, "G") g.set(3, 29, "G")
	return g
end
local function sceptre()
	local g = grid(7, 19)
	for y = 6, 18 do g.set(3, y, (y % 2 == 0) and "g" or "G") end
	g.set(1, 0, "g") g.set(3, 0, "g") g.set(5, 0, "g") g.rect(1, 1, 5, 1, "g") g.set(3, 1, "R")
	g.rect(2, 2, 4, 3, "g") g.set(3, 2, "E") g.set(3, 4, "G") g.rect(2, 5, 4, 5, "G") g.set(3, 18, "R")
	return g
end
M.SPRITES = {
	dagger = function() return sword(5, 5, 2, 5, 2) end,
	shortsword = function() return sword(7, 8, 3, 5, 2) end,
	sword = function() return sword(7, 12, 3, 7, 3, { gem = true }) end,
	longsword = function() return sword(9, 17, 3, 9, 5, { fuller = true }) end,
	claymore = function() return sword(11, 21, 4, 11, 6, { fuller = true, gem = true, drop = true }) end,
	sabre = sabre, rapier = rapier,
	hatchet = hatchet, battleaxe = battleaxe, doubleaxe = doubleaxe, mace = mace, flail = flail, warhammer = warhammer,
	spear = spear, trident = trident, halberd = halberd,
	shortbow = function() return bow(22) end, longbow = function() return bow(32) end, crossbow = crossbow,
	staff = staff, sceptre = sceptre,
}
-- where the hand closes, in pixels from the foot of the sprite
M.GRIP = { dagger = 2.5, shortsword = 3, sword = 3.5, longsword = 5, claymore = 6, sabre = 3, rapier = 3.5, hatchet = 3, battleaxe = 4,
	doubleaxe = 4, mace = 3, flail = 3, warhammer = 4, spear = 12, trident = 12, halberd = 13, shortbow = 11, longbow = 16, crossbow = 5, staff = 11, sceptre = 6 }
local function solid(parent, size, cf, col)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size * P
	p.CFrame = cf
	p.Color = col
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- build any grid (top row first) as cubes; the foot of the sprite sits at cf; extra colours by letter in pal
function M.voxels(parent, cf, g, pal, depth)
	local o = outline(g)
	local H, W = o.H, o.W
	for y = 0, H - 1 do
		local x = 0
		while x < W do
			local ch = o[y][x]
			if ch ~= "." then
				local e = x
				while e + 1 < W and o[y][e + 1] == ch do e += 1 end
				local n = e - x + 1
				local hex = (pal and pal[ch]) or PAL[ch] or "ff00ff"
				local col = typeof(hex) == "Color3" and hex or hx(hex)
				local dz = (ch == "r") and 0.4 or ((ch == "o") and (depth or 1) * 0.9 or (depth or 1))
				solid(parent, Vector3.new(n, 1, dz), cf * CFrame.new(((x + n / 2) - W / 2) * P, (H - 1 - y + 0.5 - 1) * P, 0), col)
				x = e + 1
			else
				x += 1
			end
		end
	end
end
function M.weapon(parent, cf, kind)
	local mdl = Instance.new("Model")
	mdl.Name = kind
	local f = M.SPRITES[kind]
	if f then M.voxels(mdl, cf, f()) end
	mdl.Parent = parent
	return mdl
end
-- SHIELDS (voxel): shape heater | round | kite, faction colours and a 16 x 16 logo (rows of '.' 'a' 'b')
local PATS = {
	plain = function() return false end,
	pale = function(x, y, W) return math.abs(x - (W - 1) / 2) < 1.6 end,
	chevron = function(x, y, W) local v = y - math.floor(math.abs(x - (W - 1) / 2)) return v >= 6 and v <= 8 end,
	quarter = function(x, y, W, H) return (x < W / 2) == (y < H / 2) end,
	fess = function(x, y, W, H) return math.abs(y - H / 2) < 2 end,
	bend = function(x, y) return math.abs(x - y) < 2 end,
}
function M.shield(parent, cf, shape, c1, c2, patName, logo, logoA, logoB)
	local W, H = 14, 18
	local g = grid(W, H)
	local pat = PATS[patName or "plain"]
	local function inside(x, y)
		if shape == "round" then local dx, dy = x - (W - 1) / 2, y - (H - 1) / 2 + 0.5 return dx * dx / 49 + dy * dy / 64 <= 1 end
		if shape == "kite" then if y < 10 then return true end local half = (W - 1) / 2 * (1 - (y - 10) / 8.5) return math.abs(x - (W - 1) / 2) <= half end
		if y < 13 then return true end
		local half = (W - 1) / 2 * (1 - (y - 13) / 6) return math.abs(x - (W - 1) / 2) <= half
	end
	for y = 0, H - 1 do for x = 0, W - 1 do
		if inside(x, y) then g.set(x, y, pat(x, y, W, H) and "B" or "A") end
	end end
	-- iron rim: cells inside whose neighbour is outside
	local rim = {}
	for y = 0, H - 1 do for x = 0, W - 1 do
		if g[y][x] ~= "." then
			for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
				local yy, xx = y + d[2], x + d[1]
				if yy < 0 or yy >= H or xx < 0 or xx >= W or g[yy][xx] == "." then rim[#rim + 1] = { x, y } break end
			end
		end
	end end
	for k, r in ipairs(rim) do g.set(r[1], r[2], (k % 5 == 0) and "S" or "i") end
	if logo then
		local ox, oy = math.floor((W - 8) / 2), (shape == "round") and 4 or 3
		for j = 0, 15, 2 do for i = 0, 15, 2 do
			local ch = logo[j + 1]:sub(i + 1, i + 1)
			if ch ~= "." then g.set(ox + i / 2, oy + j / 2, ch == "a" and "L" or "K") end
		end end
	end
	if shape == "round" then g.set(math.floor(W / 2), math.floor(H / 2), "S") end
	local mdl = Instance.new("Model")
	mdl.Name = "Shield"
	M.voxels(mdl, cf, g, { A = c1, B = c2, L = logoA or hx("eac344"), K = logoB or hx("3a2a1c") }, 1)
	mdl.Parent = parent
	return mdl
end
return M
