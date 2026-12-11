-- RP castle rooms built to the scale of the character (RPCharPreview): 1 block = 16 game pixels = 2.56 studs,
-- the character is 2 blocks tall. Furniture heights in pixels: seat 6 (the hip rests 2 px above it), dining table 15,
-- work table / counter / anvil 16, bed 9, door 2 x 3 blocks, shelves reachable up to 2 blocks.
-- Everything is SmoothPlastic with 16 x 16 Minecraft-like textures.
local AS = game:GetService("AssetService")
local P = 0.16
local B = 16
local T = 4
local M = {}
local function hx(h) return Color3.fromHex(h) end
local function dk(c, k) return Color3.new(c.R * k, c.G * k, c.B * k) end
local function hash(a, b, s)
	local n = math.sin(a * 12.9898 + b * 78.233 + s * 37.719) * 43758.5453
	return n - math.floor(n)
end

-- TEXTURES: fn(x, y, r) -> Color3, x and y in 0..w-1, r a stable random in 0..1
local cache = {}
local function img(key, w, h, fn)
	if cache[key] then return cache[key] end
	local e = AS:CreateEditableImage({ Size = Vector2.new(w * T, h * T) })
	local W = w * T
	local buf = buffer.create(W * h * T * 4)
	for py = 0, h - 1 do
		for px = 0, w - 1 do
			local c = fn(px, py, hash(px, py, #key))
			local a = 255
			if c == false then c = Color3.new(); a = 0 end
			for ty = 0, T - 1 do
				local row = ((py * T + ty) * W + px * T) * 4
				for tx = 0, T - 1 do
					local o = row + tx * 4
					buffer.writeu8(buf, o, math.clamp(c.R, 0, 1) * 255)
					buffer.writeu8(buf, o + 1, math.clamp(c.G, 0, 1) * 255)
					buffer.writeu8(buf, o + 2, math.clamp(c.B, 0, 1) * 255)
					buffer.writeu8(buf, o + 3, a)
				end
			end
		end
	end
	e:WritePixelsBuffer(Vector2.zero, e.Size, buf)
	local ct = Content.fromObject(e)
	cache[key] = ct
	return ct
end
local function nz(c, r, k) local m = 1 + (r - 0.5) * (k or 0.12) return Color3.new(c.R * m, c.G * m, c.B * m) end

local TEX = {}
TEX.stonebrick = function(x, y, r)
	local row = y < 8 and 0 or 1
	if y == 7 or y == 15 then return nz(hx("5f5d5a"), r) end
	if (row == 0 and x == 15) or (row == 1 and x == 7) then return nz(hx("5f5d5a"), r) end
	if y == 0 or y == 8 then return nz(hx("9c9a95"), r) end
	return nz(hx("85827d"), r, 0.16)
end
TEX.darkbrick = function(x, y, r)
	if y % 8 == 7 or (y < 8 and x == 15) or (y >= 8 and x == 7) then return nz(hx("33323a"), r) end
	return nz(hx("4c4b55"), r, 0.18)
end
TEX.cobble = function(x, y, r)
	local cx, cy = math.floor((x + (math.floor(y / 4) % 2) * 2) / 4), math.floor(y / 4)
	local v = hash(cx, cy, 3)
	if (x + (math.floor(y / 4) % 2) * 2) % 4 == 3 or y % 4 == 3 then return nz(hx("595755"), r) end
	return nz(hx("7a7773"):Lerp(hx("969390"), v), r)
end
local function planks(base)
	return function(x, y, r)
		local row = math.floor(y / 4)
		if y % 4 == 3 then return dk(base, 0.7) end
		if x == (row * 5 + 3) % 16 then return dk(base, 0.78) end
		if (x + y * 3) % 7 == 0 then return dk(base, 0.9) end
		return nz(base, r, 0.08)
	end
end
TEX.oak = planks(hx("a8824f"))
TEX.darkoak = planks(hx("4e3420"))
TEX.spruce = planks(hx("72502e"))
TEX.log = function(x, y, r)
	if x % 4 == 0 then return nz(hx("3e2a18"), r) end
	return nz(hx("5c3d22"), r, 0.2)
end
local function wool(base)
	return function(x, y, r)
		if (x + y) % 4 == 0 then return dk(base, 0.9) end
		return nz(base, r, 0.07)
	end
end
TEX.red = wool(hx("a3232d"))
TEX.blue = wool(hx("2c4aa0"))
TEX.green = wool(hx("2f6e34"))
TEX.white = wool(hx("e8e4da"))
TEX.purple = wool(hx("6a2c8a"))
TEX.black = wool(hx("26242a"))
TEX.yellow = wool(hx("d8a92a"))
TEX.gold = function(x, y, r)
	if x == 0 or y == 0 then return hx("fff2a0") end
	if x == 15 or y == 15 then return hx("a8801c") end
	if (x + y) % 6 == 0 then return hx("f7dc6a") end
	return nz(hx("e2b93b"), r, 0.08)
end
TEX.iron = function(x, y, r)
	if x == 0 or y == 0 then return hx("e6e8ea") end
	if x == 15 or y == 15 then return hx("8a8e94") end
	return nz(hx("c7cacd"), r, 0.06)
end
TEX.darkiron = function(x, y, r) return nz(hx("3f4247"), r, 0.15) end
TEX.quartz = function(x, y, r)
	if x == 0 or y == 0 or x == 15 or y == 15 then return hx("d6d0c4") end
	return nz(hx("ece7dc"), r, 0.04)
end
TEX.bricks = function(x, y, r)
	if y % 4 == 3 or (math.floor(y / 4) % 2 == 0 and x % 8 == 7) or (math.floor(y / 4) % 2 == 1 and x % 8 == 3) then return nz(hx("9a8c80"), r) end
	return nz(hx("964a36"), r, 0.16)
end
TEX.deepslate = function(x, y, r)
	if x % 8 == 7 or y % 8 == 7 then return nz(hx("26252b"), r) end
	return nz(hx("3f3e46"), r, 0.16)
end
TEX.tile = function(x, y, r) -- polished floor, big slabs
	if x == 15 or y == 15 then return nz(hx("6e6a64"), r) end
	return nz(hx("a6a29a"), r, 0.06)
end
TEX.checker = function(x, y, r)
	local w = (math.floor(x / 8) + math.floor(y / 8)) % 2 == 0
	return nz(w and hx("e4dfd2") or hx("3b3a40"), r, 0.06)
end
TEX.hay = function(x, y, r)
	if y == 4 or y == 11 then return hx("8a5a2a") end
	return nz((x % 3 == 0) and hx("c49a2a") or hx("e2bb4a"), r, 0.12)
end
TEX.parchment = function(x, y, r)
	if (x == 5 and y > 3 and y < 12) or (y == 8 and x > 2 and x < 13) then return hx("8a5a3a") end
	return nz(hx("e4d4a8"), r, 0.08)
end
TEX.books = function(x, y, r)
	if y <= 1 or y >= 14 or y == 7 or y == 8 then return planks(hx("a8824f"))(x, y, r) end
	local cols = { "8a2a2a", "2a4a8a", "2f6a34", "6a4a2a", "c49a2a", "4a2a6a" }
	if x == 0 or x == 15 then return hx("5a3e22") end
	local b = math.floor(x / 2) + (y > 8 and 3 or 0)
	local c = hx(cols[b % 6 + 1])
	if (y == 3 or y == 11) and x % 2 == 0 then return hx("e4d4a8") end
	return nz(c, r, 0.1)
end
TEX.glass = function(x, y, r) -- stained glass, lead came, opaque: the windows never show outside
	if x % 5 == 0 or y % 5 == 0 then return hx("2a2622") end
	local cols = { "c08a2a", "3a5ab0", "a8323a", "4a8a4a", "d8c070" }
	local c = hx(cols[(math.floor(x / 5) * 3 + math.floor(y / 5) * 2) % 5 + 1])
	return nz(c, r, 0.12)
end
TEX.furnace = function(x, y, r)
	if y >= 9 and y <= 13 and x >= 4 and x <= 11 then
		if y == 9 or x == 4 or x == 11 then return hx("2a2a2a") end
		return (r > 0.5) and hx("ffb030") or hx("ff7a1a")
	end
	return TEX.cobble(x, y, r)
end
TEX.fire = function(x, y, r) return (r > 0.6) and hx("ffd25a") or ((r > 0.3) and hx("ff9a2a") or hx("e8561a")) end
TEX.leaves = function(x, y, r) return nz(hx("3e7a34"), r, 0.3) end
TEX.chest = function(x, y, r)
	if y == 5 or y == 6 then return hx("4a4e54") end
	if y >= 6 and y <= 9 and x >= 7 and x <= 8 then return hx("c9a227") end
	if x == 0 or x == 15 or y == 0 or y == 15 then return hx("3e2a18") end
	return planks(hx("8a6232"))(x, y, r)
end
TEX.barrel = function(x, y, r)
	if y == 2 or y == 13 then return hx("4a4e54") end
	if x % 4 == 0 then return hx("4a3220") end
	return nz(hx("6e4a2a"), r, 0.1)
end
TEX.barreltop = function(x, y, r)
	if x == 0 or y == 0 or x == 15 or y == 15 then return hx("4a4e54") end
	return planks(hx("7a5430"))(x, y, r)
end

-- PARTS
local FACES = { "Front", "Back", "Left", "Right", "Top", "Bottom" }
local function part(parent, cf, size, mat, col)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame = size, cf
	p.Color = col or Color3.new(1, 1, 1)
	if mat then
		local side, top = mat, mat
		if type(mat) == "table" then side, top = mat[1], mat[2] end
		for _, f in ipairs(FACES) do
			local m = (f == "Top" or f == "Bottom") and top or side
			if TEX[m] then
				local t = Instance.new("Texture")
				t.Face = Enum.NormalId[f]
				t.TextureContent = img(m, 16, 16, TEX[m])
				t.StudsPerTileU, t.StudsPerTileV = B * P, B * P
				t.Parent = p
			end
		end
	end
	p.Parent = parent
	return p
end

-- a frame: local pixel coordinates, (x right, y up, z away from the camera), turned by rot quarter turns
local function frame(root, base, ox, oy, oz, rot)
	local cf = base * CFrame.new(ox * P, oy * P, oz * P) * CFrame.Angles(0, (rot or 0) * math.pi / 2, 0)
	local F = {}
	F.cf = cf
	function F.b(x, y, z, w, h, d, mat, col)
		return part(root, cf * CFrame.new((x + w / 2) * P, (y + h / 2) * P, (z + d / 2) * P), Vector3.new(w, h, d) * P, mat, col)
	end
	function F.at(x, y, z) return cf * CFrame.new(x * P, y * P, z * P) end
	function F.sub(x, y, z, r) return frame(root, cf, x, y, z, r) end
	return F
end
M.frame = frame

-- FURNITURE (local origin = the floor corner nearest the camera on the left)
local FUR = {}
function FUR.chair(F, wood, cloth) -- 12 x 12 seat at 6 px, back towards +z; the sitter faces -z
	for _, q in ipairs({ { 0, 0 }, { 10, 0 }, { 0, 10 }, { 10, 10 } }) do F.b(q[1], 0, q[2], 2, 4, 2, wood) end
	F.b(0, 4, 0, 12, 2, 12, wood)
	if cloth then F.b(1, 6, 1, 10, 1, 10, cloth) end
	F.b(0, 6, 10, 12, 14, 2, wood)
end
function FUR.highchair(F, wood, cloth)
	FUR.chair(F, wood, cloth)
	F.b(0, 20, 10, 12, 10, 2, wood)
	if cloth then F.b(2, 9, 9.5, 8, 18, 0.6, cloth) end
end
function FUR.stool(F, wood)
	F.b(1, 0, 1, 2, 4, 2, wood); F.b(9, 0, 9, 2, 4, 2, wood); F.b(1, 0, 9, 2, 4, 2, wood); F.b(9, 0, 1, 2, 4, 2, wood)
	F.b(0, 4, 0, 12, 2, 12, wood)
end
function FUR.table(F, w, d, wood, h) -- top surface at h (15 dining, 16 work)
	h = h or 15
	F.b(0, h - 2, 0, w, 2, d, wood)
	for _, q in ipairs({ { 1, 1 }, { w - 3, 1 }, { 1, d - 3 }, { w - 3, d - 3 } }) do F.b(q[1], 0, q[2], 2, h - 2, 2, wood) end
	if w > 40 then F.b(w / 2 - 1, 0, 1, 2, h - 2, 2, wood); F.b(w / 2 - 1, 0, d - 3, 2, h - 2, 2, wood) end
end
function FUR.bench(F, w, wood, back)
	F.b(0, 4, 0, w, 2, 10, wood)
	F.b(1, 0, 1, 2, 4, 8, wood); F.b(w - 3, 0, 1, 2, 4, 8, wood)
	if back then F.b(0, 6, 8, w, 12, 2, wood) end
end
function FUR.bed(F, sheet) -- 18 x 34, mattress top at 9, head at +z
	F.b(0, 0, 0, 18, 3, 34, "darkoak")
	F.b(1, 3, 1, 16, 6, 32, "white")
	F.b(1, 9, 1, 16, 1, 22, sheet)
	F.b(0.5, 3, 4, 17, 6, 20, sheet)
	F.b(3, 9, 25, 12, 3, 7, "white")
	F.b(0, 0, 32, 18, 24, 3, "darkoak")
	F.b(0, 0, -1, 18, 12, 2, "darkoak")
end
function FUR.candle(F, x, y, z, light)
	F.b(x, y, z, 1.4, 4, 1.4, nil, hx("efe6cc"))
	local f = F.b(x + 0.2, y + 4, z + 0.2, 1, 1.4, 1, nil, hx("ffc04a"))
	f.Material = Enum.Material.SmoothPlastic
	if light ~= false then
		local l = Instance.new("PointLight")
		l.Color = hx("ffc27a"); l.Range = 14; l.Brightness = 1.4; l.Shadows = false
		l.Parent = f
	end
end
function FUR.torch(F, x, y, z) -- on a wall facing -z
	F.b(x, y, z, 2, 8, 2, "darkoak")
	local f = F.b(x - 0.5, y + 8, z - 0.5, 3, 3, 3, "fire")
	local l = Instance.new("PointLight")
	l.Color = hx("ffb060"); l.Range = 22; l.Brightness = 1.8; l.Shadows = true
	l.Parent = f
end
function FUR.chandelier(F, x, y, z, r)
	r = r or 14
	F.b(x - 0.5, y, z - 0.5, 1, 20, 1, nil, hx("2a2a2e"))
	F.b(x - r, y, z - 1, r * 2, 2, 2, "darkiron"); F.b(x - 1, y, z - r, 2, 2, r * 2, "darkiron")
	for _, q in ipairs({ { -r, 0 }, { r - 1.4, 0 }, { 0, -r }, { 0, r - 1.4 } }) do FUR.candle(F, x + q[1], y + 2, z + q[2]) end
end
function FUR.shelf(F, w, h) -- bookshelf blocks against the back wall (w, h in blocks)
	for i = 0, w - 1 do for j = 0, h - 1 do F.b(i * B, j * B, 0, B, B, B, { "books", "oak" }) end end
end
function FUR.barrel(F, x, z)
	F.b(x, 0, z, 14, 16, 14, { "barrel", "barreltop" })
end
function FUR.chest(F, x, z, gold)
	F.b(x, 0, z, 14, 12, 12, "chest")
	if gold then F.b(x + 2, 12, z + 2, 10, 2, 8, "gold") end
end
function FUR.rug(F, x, z, w, d, mat, trim)
	F.b(x, 0, z, w, 1, d, trim or mat)
	if trim then F.b(x + 2, 0.1, z + 2, w - 4, 1, d - 4, mat) end
end
function FUR.door(F, x, z) -- a 2 x 3 block arch in the back wall plane, closed, wood with iron bands
	F.b(x - 2, 0, z, 36, 52, 2, "stonebrick")
	F.b(x, 0, z - 1, 32, 48, 2, "darkoak")
	F.b(x, 10, z - 1.6, 32, 2, 1, "darkiron"); F.b(x, 34, z - 1.6, 32, 2, 1, "darkiron")
	F.b(x + 22, 22, z - 2, 3, 3, 1, nil, hx("c9a227"))
end
function FUR.window(F, x, y, z, w, h) -- stained glass set in the back wall, opaque
	F.b(x - 2, y - 2, z, w + 4, h + 4, 2, "stonebrick")
	F.b(x, y, z - 0.6, w, h, 2, "glass")
	local l = Instance.new("SurfaceLight")
	l.Face = Enum.NormalId.Front; l.Range = 18; l.Brightness = 0.8; l.Color = hx("ffe0b0"); l.Angle = 80
	local lp = F.b(x, y, z - 0.8, w, h, 0.4, nil, hx("e8c890"))
	lp.Transparency = 1
	l.Parent = lp
end
function FUR.pillar(F, x, z, h)
	F.b(x, 0, z, B + 4, 4, B + 4, "stonebrick")
	F.b(x + 2, 4, z + 2, B, h - 8, B, "stonebrick")
	F.b(x, h - 4, z, B + 4, 4, B + 4, "stonebrick")
end

-- BANNERS: a 20 x 40 cloth of patterns only (no emblem), hung from a crossbar
local BPAT = {
	pale = function(x, y) return x >= 7 and x <= 12 end,
	chevron = function(x, y) local v = y - math.floor(math.abs(x - 9.5)) return v >= 14 and v <= 19 end,
	fess = function(x, y) return y >= 15 and y <= 24 end,
	bend = function(x, y) return math.abs(x - y * 0.5) < 3 end,
	cross = function(x, y) return (x >= 8 and x <= 11) or (y >= 12 and y <= 15) end,
	chequy = function(x, y) return (math.floor(x / 5) + math.floor(y / 5)) % 2 == 0 end,
	bordure = function(x, y) return x <= 1 or x >= 18 or y >= 38 end,
	stripes = function(x, y) return math.floor(x / 4) % 2 == 0 end,
}
function M.banner(F, x, y, z, c1, c2, pat, scale)
	local s = scale or 1
	local key = "ban_" .. c1:ToHex() .. c2:ToHex() .. pat
	local ct = img(key, 20, 40, function(px, py, r)
		local hit = BPAT[pat](px, py)
		if py == 39 and px % 2 == 1 then return false end
		return nz(hit and c2 or c1, r, 0.06)
	end)
	F.b(x - 2 * s, y + 40 * s, z, 24 * s, 2 * s, 2 * s, "darkoak")
	local cloth = F.b(x, y, z + 0.5 * s, 20 * s, 40 * s, 1 * s, nil, c1)
	cloth.Transparency = 1
	for _, f in ipairs({ "Front", "Back" }) do
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId[f]; d.TextureContent = ct
		d.Parent = cloth
	end
end

-- ROOM SHELL: floor, back and side walls, ceiling with beams; no front wall (the camera stands there)
function M.shell(root, base, wB, dB, hB, floor, wall, ceil)
	local F = frame(root, base, 0, 0, 0)
	local W, D, H = wB * B, dB * B, hB * B
	F.b(-B, -B, -B, W + 2 * B, B, D + 2 * B, floor)
	F.b(-B, 0, D, W + 2 * B, H, B, wall)
	F.b(-B, 0, -B, B, H, D + B, wall)
	F.b(W, 0, -B, B, H, D + B, wall)
	F.b(-B, H, -B, W + 2 * B, B / 2, D + 2 * B, ceil or "darkoak")
	for i = 0, wB - 1, 3 do F.b(i * B, H - 6, -B, 8, 6, D + B, "log") end
	-- skirting row
	F.b(0, 0, D - 2, W, 4, 2, wall == "stonebrick" and "cobble" or wall)
	return F, W, D, H
end
M.FUR, M.TEX, M.P, M.B, M.hx = FUR, TEX, P, B, hx
return M
