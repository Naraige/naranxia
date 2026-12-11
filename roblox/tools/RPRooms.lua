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

TEX.crate = function(x, y, r)
	if x <= 1 or x >= 14 or y <= 1 or y >= 14 then return nz(hx("5c3d22"), r) end
	if math.abs(x - y) <= 1 then return nz(hx("6e4a2a"), r) end
	return planks(hx("a8824f"))(x, y, r)
end
TEX.sack = function(x, y, r) return nz(((x + y) % 3 == 0) and hx("b8a07a") or hx("cdb68c"), r, 0.1) end
TEX.terracotta = function(x, y, r) if y == 3 or y == 12 then return hx("8a4a2a") end return nz(hx("b8673e"), r, 0.1) end
TEX.porcelain = function(x, y, r)
	if y == 4 or y == 11 or ((x + y) % 6 == 0 and y > 4 and y < 11) then return hx("2f5ab0") end
	return nz(hx("eef0f2"), r, 0.04)
end
TEX.logtop = function(x, y, r)
	local d = math.max(math.abs(x - 7.5), math.abs(y - 7.5))
	if d > 6.5 then return nz(hx("5c3d22"), r) end
	return (math.floor(d) % 2 == 0) and hx("b08a58") or hx("9a764a")
end
TEX.globe = function(x, y, r)
	local land = math.sin(x * 0.9) + math.cos(y * 0.7 + x * 0.3) > 0.6
	return land and nz(hx("4a8a3a"), r) or nz(hx("2f62a8"), r, 0.08)
end
TEX.leaves = function(x, y, r) return nz(hx("3e7a34"), r, 0.3) end
local function rugTex(base, accent)
	return function(x, y, r)
		local dx, dy = math.abs(x - 7.5), math.abs(y - 7.5)
		local d = dx + dy
		if d >= 6 and d < 7.2 then return nz(accent, r, 0.05) end
		if d < 2.2 then return nz(accent, r, 0.05) end
		if (x + y) % 2 == 0 and d > 7.2 then return dk(base, 0.88) end
		return nz(base, r, 0.06)
	end
end
TEX.rugred = rugTex(hx("a3232d"), hx("d8a92a"))
TEX.rugblue = rugTex(hx("2c4aa0"), hx("e8d8a0"))
TEX.rugpurple = rugTex(hx("6a2c8a"), hx("d8a92a"))
TEX.rugblack = rugTex(hx("26242a"), hx("a3232d"))
-- EFFECTS (in game): embers over fires, dust and a light beam from the stained glass; all visual, nothing collides
local function embers(p, rate)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Embers"
	e.Color = ColorSequence.new(Color3.fromHex("ffb040"), Color3.fromHex("ff4a10"))
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.09, 0)
	e.Transparency = NumberSequence.new(0, 1)
	e.Lifetime = NumberRange.new(0.8, 1.8)
	e.Speed = NumberRange.new(0.6, 1.6)
	e.SpreadAngle = Vector2.new(18, 18)
	e.Acceleration = Vector3.new(0, 0.6, 0)
	e.Rate = rate
	e.Parent = p
end
M.embers = embers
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
		p.Name = (type(mat) == "table") and mat[1] or mat
		if p.Name == "fire" then embers(p, math.clamp(size.X * size.Z * 6, 2, 14)) end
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
	F.root = root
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
	F.b(x + 0.6, y + 4, z + 0.6, 0.2, 0.6, 0.2, nil, hx("2a2622"))
	local f = F.b(x + 0.2, y + 4.4, z + 0.2, 1, 1.6, 1, nil, hx("ffc04a"))
	f.Name = "Flame"
	if light ~= false then
		local l = Instance.new("PointLight")
		l.Color = hx("ffc27a"); l.Range = 14; l.Brightness = 1.4; l.Shadows = false
		l.Parent = f
	end
end
function FUR.torch(F, x, y, z) -- on a wall facing -z
	F.b(x, y, z, 2, 8, 2, "darkoak")
	F.b(x - 0.5, y + 6, z - 0.5, 3, 2, 3, "darkiron"); F.b(x + 0.5, y + 3, z + 1.5, 1, 1, 2.5, "darkiron")
	local f = F.b(x - 0.5, y + 8, z - 0.5, 3, 3, 3, "fire")
	F.b(x, y + 11, z, 2, 2, 2, "fire")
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
	if trim then
		F.b(x + 2, 0.1, z + 2, w - 4, 1, d - 4, TEX["rug" .. mat] and ("rug" .. mat) or mat)
		-- tassels on the short ends
		for i = x + 2, x + w - 3, 3 do F.b(i, 0, z - 1, 1, 0.6, 1, trim); F.b(i, 0, z + d, 1, 0.6, 1, trim) end
	end
end
function FUR.door(F, x, z) -- a 2 x 3 block arch in the back wall plane, closed, wood with iron bands
	F.b(x - 2, 0, z, 36, 52, 2, "stonebrick")
	F.b(x, 0, z - 1, 32, 48, 2, "darkoak")
	F.b(x, 10, z - 1.6, 32, 2, 1, "darkiron"); F.b(x, 34, z - 1.6, 32, 2, 1, "darkiron")
	F.b(x + 22, 22, z - 2, 3, 3, 1, nil, hx("c9a227"))
	for i = 0, 3 do F.b(x - 4 + i * 2, 48 + i * 2, z - 2, 40 - i * 4, 2, 3, "stonebrick") end
	F.b(x + 14, 56, z - 2.6, 4, 4, 1, "stonebrick")
	for _, yy in ipairs({ 10, 34 }) do F.b(x + 1, yy - 0.5, z - 2.2, 6, 3, 1, "darkiron") end
	F.b(x - 4, 0, z - 2, 4, 50, 3, "stonebrick"); F.b(x + 32, 0, z - 2, 4, 50, 3, "stonebrick")
end
function FUR.window(F, x, y, z, w, h) -- stained glass set in the back wall, opaque
	F.b(x - 2, y - 2, z, w + 4, h + 4, 2, "stonebrick")
	F.b(x, y, z - 0.6, w, h, 2, "glass")
	F.b(x - 4, y - 4, z - 3, w + 8, 2, 4, "stonebrick")
	F.b(x - 3, y - 2, z - 2, 2, h + 2, 2.4, "stonebrick"); F.b(x + w + 1, y - 2, z - 2, 2, h + 2, 2.4, "stonebrick")
	for i = 0, 2 do F.b(x - 3 + i * 2, y + h + i * 2, z - 2, w + 6 - i * 4, 2, 2.4, "stonebrick") end
	F.b(x + w / 2 - 0.5, y, z - 0.9, 1, h, 0.6, "darkiron"); F.b(x, y + h * 0.55, z - 0.9, w, 1, 0.6, "darkiron")
	local l = Instance.new("SurfaceLight")
	l.Face = Enum.NormalId.Front; l.Range = 18; l.Brightness = 0.8; l.Color = hx("ffe0b0"); l.Angle = 80
	local lp = F.b(x, y, z - 0.8, w, h, 0.4, nil, hx("e8c890"))
	lp.Transparency = 1
	lp.Name = "WindowGlow"
	l.Parent = lp
	-- light beam falling into the room and dust floating in it
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0, -0.2)
	a1.Position = Vector3.new(0, -h * P * 0.9, -h * P * 1.3)
	a0.Parent, a1.Parent = lp, lp
	local bm = Instance.new("Beam")
	bm.Attachment0, bm.Attachment1 = a0, a1
	bm.Width0, bm.Width1 = w * P, w * P * 1.2
	bm.Color = ColorSequence.new(Color3.fromHex("ffe0a8"))
	bm.Transparency = NumberSequence.new(0.82, 1)
	bm.LightEmission, bm.FaceCamera, bm.Segments = 1, true, 1
	bm.Parent = lp
	local d = Instance.new("ParticleEmitter")
	d.Name = "Dust"
	d.Color = ColorSequence.new(Color3.fromHex("fff0d0"))
	d.LightEmission, d.Size = 1, NumberSequence.new(0.04)
	d.Transparency = NumberSequence.new(0.3, 1)
	d.Lifetime, d.Speed = NumberRange.new(3, 5), NumberRange.new(0.05, 0.15)
	d.SpreadAngle, d.Rate = Vector2.new(180, 180), 3
	d.EmissionDirection = Enum.NormalId.Front
	d.Parent = lp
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
	local trim = (wall == "stonebrick") and "cobble" or ((wall == "bricks") and "stonebrick" or wall)
	F.b(0, H - 12, D - 3, W, 3, 3, trim); F.b(0, H - 9, D - 4, W, 2, 4, trim)
	F.b(0, H - 12, -B, 3, 3, D + B - 3, trim).Name = "SideTrim"; F.b(W - 3, H - 12, -B, 3, 3, D + B - 3, trim).Name = "SideTrim"
	for _, cx in ipairs({ 0, W - 8 }) do F.b(cx, 0, D - 8, 8, H - 12, 8, trim); F.b(cx - 1, 0, D - 9, 10, 4, 10, trim) end
	return F, W, D, H
end
M.img = img

-- DECORATION: fills the free floor along the walls and the free wall space with props that suit the room.
-- Everything already built (furniture, people) is read back as boxes; a prop is placed only where it fits.
local DEC = {}
local function propFrame(F, cx, cz, rot) return F.sub(cx, 0, cz, rot) end
-- props are centred on their local origin, front towards -z; each returns nothing, sizes come from PROPS[n].size
local PROPS = {}
PROPS.barrel = { size = { 14, 16, 14 }, f = function(F) F.b(-7, 0, -7, 14, 16, 14, { "barrel", "barreltop" }) end }
PROPS.barrels = { size = { 30, 16, 14 }, f = function(F) F.b(-15, 0, -7, 14, 16, 14, { "barrel", "barreltop" }); F.b(1, 0, -7, 14, 16, 14, { "barrel", "barreltop" }) end }
PROPS.crates = { size = { 28, 26, 14 }, f = function(F)
	F.b(-14, 0, -7, 14, 14, 14, "crate"); F.b(0, 0, -7, 14, 14, 14, "crate"); F.b(-8, 14, -6, 12, 12, 12, "crate")
end }
PROPS.sacks = { size = { 22, 10, 12 }, f = function(F)
	for i, x in ipairs({ -11, -1 }) do F.b(x, 0, -6, 10, 9, 11, "sack"); F.b(x + 3, 9, -3, 4, 2, 4, nil, Color3.fromHex("8a6a3a")) end
	F.b(-6, 9, -5, 10, 7, 9, "sack")
end }
PROPS.plant = { size = { 10, 26, 10 }, f = function(F)
	F.b(-4, 0, -4, 8, 8, 8, "terracotta"); F.b(-5, 7, -5, 10, 1.5, 10, "terracotta")
	F.b(-1, 8, -1, 2, 6, 2, nil, Color3.fromHex("4a3a1e"))
	for _, q in ipairs({ { -5, 12, -4, 10, 6, 8 }, { -4, 17, -5, 8, 5, 10 }, { -3, 21, -3, 6, 4, 6 }, { -6, 14, -2, 3, 4, 4 }, { 3, 15, -2, 3, 4, 4 } }) do
		F.b(q[1], q[2], q[3], q[4], q[5], q[6], "leaves")
	end
end }
PROPS.vase = { size = { 8, 16, 8 }, f = function(F)
	F.b(-3, 0, -3, 6, 2, 6, "porcelain"); F.b(-4, 2, -4, 8, 7, 8, "porcelain"); F.b(-3, 9, -3, 6, 2, 6, "porcelain"); F.b(-2, 11, -2, 4, 3, 4, "porcelain")
	for _, c in ipairs({ { -2, "e8c84a" }, { 0, "d8484a" }, { 2, "f0f0f0" } }) do F.b(c[1] - 1, 14, -1, 2, 3, 2, nil, Color3.fromHex(c[2])) end
end }
PROPS.candelabra = { size = { 8, 30, 8 }, f = function(F, R)
	F.b(-4, 0, -4, 8, 2, 8, "darkiron"); F.b(-1, 2, -1, 2, 22, 2, "darkiron"); F.b(-6, 23, -1, 12, 1.5, 2, "darkiron")
	for _, x in ipairs({ -6, -0.7, 4.6 }) do R.FUR.candle(F, x, 24.5, -0.7) end
end }
PROPS.statue = { size = { 14, 44, 14 }, f = function(F)
	F.b(-7, 0, -7, 14, 8, 14, "quartz"); F.b(-6, 8, -6, 12, 1, 12, "quartz")
	F.b(-4, 9, -2, 3.6, 12, 4, "quartz"); F.b(0.4, 9, -2, 3.6, 12, 4, "quartz")
	F.b(-4, 21, -2, 8, 12, 4, "quartz"); F.b(-8, 22, -2, 4, 11, 4, "quartz"); F.b(4, 25, -6, 4, 4, 8, "quartz")
	F.b(-4, 33, -4, 8, 8, 8, "quartz"); F.b(5, 22, -8, 1.4, 22, 1.4, "quartz")
end }
PROPS.armourstand = { size = { 12, 34, 10 }, f = function(F)
	F.b(-6, 0, -5, 12, 2, 10, "darkoak"); F.b(-1, 2, -1, 2, 14, 2, "darkoak")
	F.b(-4, 12, -2, 3.6, 6, 4, "iron"); F.b(0.4, 12, -2, 3.6, 6, 4, "iron")
	F.b(-4.5, 17, -2.5, 9, 11, 5, "iron"); F.b(-7.5, 22, -2.5, 3, 6, 5, "iron"); F.b(4.5, 22, -2.5, 3, 6, 5, "iron")
	F.b(-4, 28, -4, 8, 6, 8, "iron"); F.b(-3, 30, -4.4, 6, 1, 1, nil, Color3.fromHex("15141a"))
end }
PROPS.sidetable = { size = { 14, 20, 12 }, f = function(F, R)
	R.FUR.table(F.sub(-7, 0, -6), 14, 12, "spruce", 14)
	F.b(-5, 14, -3, 6, 2, 5, "books"); R.FUR.candle(F, 3, 14, -1)
end }
PROPS.shelf = { size = { 16, 32, 14 }, f = function(F) F.b(-8, 0, -7, 16, 16, 14, { "books", "oak" }); F.b(-8, 16, -7, 16, 16, 14, { "books", "oak" }) end }
PROPS.chest = { size = { 14, 12, 12 }, f = function(F) F.b(-7, 0, -6, 14, 12, 12, "chest") end }
PROPS.goldchest = { size = { 14, 14, 12 }, f = function(F) F.b(-7, 0, -6, 14, 12, 12, "chest"); F.b(-5, 12, -4, 10, 2, 8, "gold") end }
PROPS.hay = { size = { 16, 8, 16 }, f = function(F) F.b(-8, 0, -8, 16, 8, 16, "hay") end }
PROPS.firewood = { size = { 22, 10, 10 }, f = function(F)
	for row = 0, 2 do for i = 0, 3 - row do F.b(-10 + row * 2.5 + i * 5, row * 3.4, -5, 4, 3.4, 10, { "log", "logtop" }) end end
end }
PROPS.cauldron = { size = { 12, 10, 12 }, f = function(F)
	F.b(-6, 1, -6, 12, 8, 12, "darkiron"); F.b(-5, 8.5, -5, 10, 0.6, 10, nil, Color3.fromHex("5a8a3a"))
	F.b(-5, 0, -5, 2, 1, 2, "darkiron"); F.b(3, 0, 3, 2, 1, 2, "darkiron")
end }
PROPS.globe = { size = { 12, 22, 12 }, f = function(F)
	F.b(-5, 0, -5, 10, 2, 10, "darkoak"); F.b(-1, 2, -1, 2, 8, 2, "gold")
	F.b(-4, 10, -4, 8, 8, 8, "globe"); F.b(-5, 13, -1, 10, 2, 2, "gold")
end }
PROPS.bucket = { size = { 8, 8, 8 }, f = function(F) F.b(-3.5, 0, -3.5, 7, 7, 7, "barrel"); F.b(-3, 6.4, -3, 6, 0.4, 6, nil, Color3.fromHex("3a5a7a")) end }
PROPS.lancerack = { size = { 26, 44, 8 }, f = function(F, R)
	F.b(-13, 0, -2, 26, 3, 6, "darkoak"); F.b(-13, 30, 1, 26, 2, 3, "darkoak"); F.b(-13, 0, 1, 2, 32, 3, "darkoak"); F.b(11, 0, 1, 2, 32, 3, "darkoak")
	if R.W3 then for i = 0, 2 do R.W3.weapon(F.root, F.at(-7 + i * 7, 3, 0), "lance") end end
end }
PROPS.trophy = { size = { 12, 28, 12 }, f = function(F)
	F.b(-6, 0, -6, 12, 14, 12, "quartz"); F.b(-7, 14, -7, 14, 1.5, 14, "quartz")
	F.b(-4, 15.5, -4, 8, 8, 8, "iron"); F.b(-3, 19, -4.4, 6, 0.8, 1, nil, Color3.fromHex("15141a")); F.b(-0.5, 16, -4.4, 1, 6, 1, "iron")
	F.b(-0.8, 23.5, -1, 1.6, 4, 1.6, nil, Color3.fromHex("c8263a")); F.b(-0.8, 25.5, 0.6, 1.6, 1.6, 4, nil, Color3.fromHex("c8263a"))
end }
PROPS.knightstatue = { size = { 16, 46, 14 }, f = function(F, R)
	F.b(-8, 0, -7, 16, 8, 14, "quartz"); F.b(-7, 8, -6, 14, 1, 12, "quartz")
	F.b(-4, 9, -2, 3.6, 12, 4, "quartz"); F.b(0.4, 9, -2, 3.6, 12, 4, "quartz")
	F.b(-4, 21, -2, 8, 12, 4, "quartz"); F.b(-8, 22, -3, 4, 11, 4, "quartz"); F.b(4, 22, -3, 4, 11, 4, "quartz")
	F.b(-4, 33, -4, 8, 8, 8, "quartz"); F.b(-0.6, 41, -1, 1.2, 4, 3, "quartz")
	if R.W3 then R.W3.weapon(F.root, F.at(0, 30, -4) * CFrame.Angles(math.pi, 0, 0), "longsword") end
end }
PROPS.weaponrack = { size = { 30, 28, 8 }, f = function(F, R)
	F.b(-15, 0, -1, 2, 26, 4, "darkoak"); F.b(13, 0, -1, 2, 26, 4, "darkoak"); F.b(-15, 22, -1, 30, 2, 4, "darkoak"); F.b(-15, 2, -3, 30, 2, 6, "darkoak")
	if R.W3 then for i, k in ipairs({ "spear", "halberd", "battleaxe", "spear" }) do R.W3.weapon(F.root, F.at(-10 + (i - 1) * 6.5, 4, 0), k) end end
end }
PROPS.anvil = { size = { 14, 16, 10 }, f = function(F)
	F.b(-4, 0, -4, 8, 6, 8, "log"); F.b(-3, 6, -2, 6, 5, 4, "darkiron"); F.b(-7, 11, -3, 14, 4, 6, "darkiron")
end }
PROPS.bench = { size = { 30, 18, 10 }, f = function(F, R) R.FUR.bench(F.sub(-15, 0, -5), 30, "darkoak", true) end }
PROPS.chairs = { size = { 12, 20, 12 }, f = function(F, R) R.FUR.chair(F.sub(-6, 0, -6), "spruce", "red") end }
PROPS.jars = { size = { 20, 18, 8 }, f = function(F)
	F.b(-10, 0, -4, 20, 14, 8, "spruce")
	for i, x in ipairs({ -8, -3, 2, 6 }) do F.b(x, 14, -2.5, 3.6, 4, 3.6, (i % 2 == 0) and "terracotta" or "porcelain") end
end }

-- WALL DECOR (flat against a wall, front towards -z, origin at the wall face centre bottom)
local WALLS = {}
WALLS.painting = { size = { 22, 18 }, f = function(F, R, seed)
	F.b(-11, 0, -1.6, 22, 18, 1.6, "darkoak")
	R.decal(F.b(-9.5, 1.5, -2.2, 19, 15, 0.6, nil, Color3.new(1, 1, 1)), "Front", "paint" .. seed, 19, 15, R.paintingPx(seed))
end }
WALLS.shield = { size = { 14, 18 }, f = function(F, R, seed)
	if R.W3 then
		local cols = { { "2a4aa8", "e8e2cc", "chevron" }, { "a3202a", "2a2830", "bend" }, { "2f7a3a", "eac344", "pale" }, { "6a2c8a", "e8e2cc", "quarter" } }
		local c = cols[seed % #cols + 1]
		R.W3.shield(F.root, F.at(0, 0, -1.6), ({ "heater", "kite", "round" })[seed % 3 + 1], Color3.fromHex(c[1]), Color3.fromHex(c[2]), c[3])
	end
end }
WALLS.swords = { size = { 26, 26 }, f = function(F, R, seed)
	if R.W3 then
		R.W3.weapon(F.root, F.at(-8, 2, -2.2) * CFrame.Angles(0, 0, -0.75), "longsword")
		R.W3.weapon(F.root, F.at(8, 2, -2.2) * CFrame.Angles(0, 0, 0.75), "longsword")
		R.W3.shield(F.root, F.at(0, 4, -3.6), "heater", Color3.fromHex("a3202a"), Color3.fromHex("eac344"), "chevron")
	end
end }
WALLS.tapestry = { size = { 26, 36 }, f = function(F, R, seed)
	local cols = { { "6a2c8a", "eac344", "chequy" }, { "2a4a2a", "d8c070", "stripes" }, { "8a2a2a", "e8e2cc", "cross" }, { "2a3a6a", "c8a060", "bordure" } }
	local c = cols[seed % #cols + 1]
	R.banner(F, -10 * 1.25, 0, -2.2, Color3.fromHex(c[1]), Color3.fromHex(c[2]), c[3], 1.25 * 0.85)
end }
WALLS.sconce = { size = { 6, 14 }, f = function(F, R) R.FUR.torch(F, -1, 0, -3) F.b(-2, -1, -2, 4, 2, 2, "darkiron") end }
WALLS.shelfjars = { size = { 22, 10 }, f = function(F)
	F.b(-11, 0, -6, 22, 2, 6, "spruce"); F.b(-10, -4, -2, 2, 4, 2, "darkoak"); F.b(8, -4, -2, 2, 4, 2, "darkoak")
	for i, x in ipairs({ -9, -4, 1, 6 }) do F.b(x, 2, -4.5, 3.6, 4 + (i % 2) * 2, 3.6, (i % 2 == 0) and "terracotta" or "porcelain") end
end }
WALLS.chains = { size = { 10, 24 }, f = function(F)
	for i = 0, 8 do F.b((i % 2 == 0) and -0.7 or -0.3, 22 - i * 2.4, -1.5, (i % 2 == 0) and 1.4 or 0.6, 2.2, (i % 2 == 0) and 0.6 or 1.4, "darkiron") end
	F.b(-3, 0, -2.5, 6, 2, 2.5, "darkiron")
end }
WALLS.hams = { size = { 20, 14 }, f = function(F)
	F.b(-10, 12, -4, 20, 1.4, 1.4, "darkoak")
	for _, x in ipairs({ -8, -2, 4 }) do F.b(x, 4, -5, 4, 7, 3.6, nil, Color3.fromHex("8a4a2a")); F.b(x + 1.5, 11, -4, 1, 1.5, 1, nil, Color3.fromHex("c8b890")) end
end }

local THEMES = {
	hall = { floor = { "knightstatue", "armourstand", "plant", "trophy", "candelabra", "armourstand", "lancerack" }, wall = { "shield", "swords", "tapestry", "shield", "sconce" } },
	throne = { floor = { "knightstatue", "armourstand", "candelabra", "trophy", "armourstand", "candelabra" }, wall = { "shield", "swords", "tapestry", "shield" } },
	banquet = { floor = { "armourstand", "sidetable", "barrel", "candelabra", "trophy", "barrels", "plant" }, wall = { "shield", "swords", "tapestry", "hams", "sconce" } },
	chapel = { floor = { "candelabra", "knightstatue", "vase", "candelabra", "armourstand" }, wall = { "shield", "tapestry", "sconce", "swords" } },
	library = { floor = { "globe", "armourstand", "sidetable", "shelf", "trophy", "candelabra", "chest" }, wall = { "shield", "painting", "shelfjars", "swords" } },
	council = { floor = { "globe", "armourstand", "candelabra", "trophy", "knightstatue", "sidetable" }, wall = { "shield", "swords", "tapestry", "painting" } },
	gallery = { floor = { "knightstatue", "armourstand", "trophy", "candelabra", "lancerack" }, wall = { "shield", "swords", "painting" } },
	kitchen = { floor = { "sacks", "crates", "barrel", "cauldron", "firewood", "jars", "bucket", "barrels" }, wall = { "hams", "shelfjars", "shield", "sconce" } },
	dungeon = { floor = { "bucket", "weaponrack", "barrel", "hay", "crates", "chest" }, wall = { "chains", "sconce", "shield" } },
	tower = { floor = { "weaponrack", "lancerack", "crates", "barrel", "armourstand", "sacks" }, wall = { "shield", "swords", "sconce" } },
	salon = { floor = { "armourstand", "trophy", "lancerack", "candelabra", "knightstatue", "chest", "plant" }, wall = { "shield", "swords", "shield", "tapestry" } },
	bedroom = { floor = { "armourstand", "sidetable", "plant", "chest", "trophy", "shelf" }, wall = { "shield", "swords", "tapestry" } },
	treasury = { floor = { "goldchest", "trophy", "goldchest", "knightstatue", "goldchest", "armourstand" }, wall = { "shield", "swords", "shield" } },
	forge = { floor = { "weaponrack", "armourstand", "barrels", "firewood", "weaponrack", "anvil", "crates" }, wall = { "swords", "shield", "shelfjars", "sconce" } },
	tavern = { floor = { "barrels", "sacks", "crates", "barrel", "armourstand", "plant" }, wall = { "hams", "shield", "swords", "sconce", "shelfjars" } },
	market = { floor = { "crates", "sacks", "barrels", "jars", "barrel", "hay", "bucket" }, wall = { "shield", "tapestry", "sconce", "hams" } },
	armoury = { floor = { "armourstand", "weaponrack", "lancerack", "armourstand", "weaponrack", "chest" }, wall = { "shield", "swords", "shield", "swords" } },
	training = { floor = { "weaponrack", "lancerack", "armourstand", "barrel", "weaponrack", "chest" }, wall = { "shield", "swords", "shield", "sconce" } },
	infirmary = { floor = { "jars", "sidetable", "plant", "chest", "bucket", "candelabra" }, wall = { "shelfjars", "tapestry", "sconce", "shield" } },
	baths = { floor = { "plant", "vase", "candelabra", "plant", "statue", "bucket" }, wall = { "tapestry", "sconce", "shield" } },
	carpentry = { floor = { "firewood", "crates", "barrel", "chest", "weaponrack" }, wall = { "shelfjars", "shield", "sconce", "swords" } },
	tailorshop = { floor = { "chest", "sacks", "crates", "plant", "armourstand" }, wall = { "tapestry", "shelfjars", "shield", "sconce" } },
	scriptorium = { floor = { "globe", "candelabra", "chest", "sidetable", "armourstand" }, wall = { "painting", "shield", "shelfjars", "tapestry" } },
	alchemy = { floor = { "jars", "cauldron", "globe", "chest", "barrel", "candelabra" }, wall = { "shelfjars", "chains", "sconce", "painting" } },
	jeweler = { floor = { "goldchest", "candelabra", "armourstand", "chest" }, wall = { "shield", "painting", "sconce" } },
	music = { floor = { "candelabra", "plant", "armourstand", "vase", "sidetable" }, wall = { "tapestry", "painting", "shield", "sconce" } },
	ballroom = { floor = { "knightstatue", "candelabra", "plant", "armourstand", "vase", "statue" }, wall = { "tapestry", "shield", "painting", "swords" } },
	royal = { floor = { "goldchest", "candelabra", "plant", "armourstand", "globe", "vase" }, wall = { "tapestry", "painting", "shield", "swords" } },
	wintergarden = { floor = { "plant", "plant", "vase", "statue", "plant", "candelabra" }, wall = { "sconce", "tapestry", "painting" } },
	crypt = { floor = { "candelabra", "knightstatue", "vase", "candelabra" }, wall = { "chains", "sconce", "shield" } },
	cellar = { floor = { "barrels", "sacks", "crates", "barrel", "bucket", "hay" }, wall = { "hams", "shelfjars", "sconce" } },
	bakery = { floor = { "sacks", "firewood", "crates", "barrel", "jars" }, wall = { "shelfjars", "hams", "sconce" } },
	antechamber = { floor = { "knightstatue", "armourstand", "candelabra", "plant", "lancerack" }, wall = { "shield", "swords", "tapestry", "painting" } },
	trophies = { floor = { "trophy", "armourstand", "knightstatue", "lancerack", "trophy", "candelabra" }, wall = { "shield", "swords", "shield", "tapestry" } },
	magetower = { floor = { "globe", "candelabra", "chest", "jars", "statue" }, wall = { "shelfjars", "painting", "sconce", "tapestry" } },
	archives = { floor = { "chest", "globe", "candelabra", "crates" }, wall = { "shelfjars", "painting", "sconce" } },
	bannertower = { floor = { "lancerack", "chest", "armourstand", "crates" }, wall = { "shield", "sconce", "swords" } },
	cistern = { floor = { "bucket", "barrel", "crates" }, wall = { "chains", "sconce" } },
	secret = { floor = { "barrel", "candelabra" }, wall = { "chains", "sconce" } },
	corridor = { floor = { "plant", "armourstand", "candelabra", "vase", "knightstatue" }, wall = { "painting", "sconce", "tapestry" } },
}
DEC.PROPS, DEC.WALLS, DEC.THEMES = PROPS, WALLS, THEMES

-- the room's content as boxes in room pixels (base is a pure translation)
local function boxes(root, base)
	local out = {}
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 1 or (d:IsA("BasePart") and #d:GetChildren() > 0) then
			local cf, s = d.CFrame, d.Size
			local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
			for _, sx in ipairs({ -1, 1 }) do for _, sy in ipairs({ -1, 1 }) do for _, sz in ipairs({ -1, 1 }) do
				local w = cf * Vector3.new(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2) - base.Position
				local v = { w.X / P, w.Y / P, w.Z / P }
				for k = 1, 3 do mn[k] = math.min(mn[k], v[k]); mx[k] = math.max(mx[k], v[k]) end
			end end end
			out[#out + 1] = { mn, mx, d.Name, d.Parent and d.Parent.Name or "" }
		end
	end
	return out
end
local function hits(list, mn, mx)
	for _, b in ipairs(list) do
		if mn[1] < b[2][1] and mx[1] > b[1][1] and mn[2] < b[2][2] and mx[2] > b[1][2] and mn[3] < b[2][3] and mx[3] > b[1][3] then return true end
	end
	return false
end

-- ACCESS: flood fill on a 4 px grid from the room's open front; an obstacle is anything between the ankle and the head
-- (rugs and carpets do not count), widened by the half-width of a character, so a cell is free only if a person fits.
local CELL, HALF = 4, 5
local function reach(list, W, D)
	local nx, nz = math.floor(W / CELL), math.floor(D / CELL)
	local blocked = {}
	for _, b in ipairs(list) do
		local mn, mx = b[1], b[2]
		-- wall-mounted pieces at shoulder height and above (sconces, shields, shelves) do not stop anyone walking by
		local onWall = mn[2] >= 20 and (mx[1] <= 8 or mn[1] >= W - 8 or mn[3] >= D - 8)
		if ((mx[2] > 1.6 and mn[2] < 30) and not onWall) or b[3] == "Water" then
			for ix = math.max(0, math.floor((mn[1] - HALF) / CELL)), math.min(nx - 1, math.floor((mx[1] + HALF) / CELL)) do
				for iz = math.max(0, math.floor((mn[3] - HALF) / CELL)), math.min(nz - 1, math.floor((mx[3] + HALF) / CELL)) do
					blocked[iz * nx + ix] = true
				end
			end
		end
	end
	-- the walls themselves: a person's centre stays half a body away from the side and back walls
	for iz = 0, nz - 1 do for ix = 0, nx - 1 do
		local cx, cz = ix * CELL + CELL / 2, iz * CELL + CELL / 2
		if cx < HALF or cx > W - HALF or cz > D - HALF then blocked[iz * nx + ix] = true end
	end end
	local seen, queue, head, count = {}, {}, 1, 0
	for ix = 0, nx - 1 do local k = ix if not blocked[k] then seen[k] = true; queue[#queue + 1] = k end end
	while head <= #queue do
		local k = queue[head]; head = head + 1; count = count + 1
		local ix, iz = k % nx, math.floor(k / nx)
		for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			local jx, jz = ix + d[1], iz + d[2]
			if jx >= 0 and jx < nx and jz >= 0 and jz < nz then
				local j = jz * nx + jx
				if not blocked[j] and not seen[j] then seen[j] = true; queue[#queue + 1] = j end
			end
		end
	end
	local free = 0
	for k = 0, nx * nz - 1 do if not blocked[k] then free = free + 1 end end
	return count, free, seen, blocked
end
M.reach = reach
-- a new box keeps the room accessible if every cell reachable before is still reachable, except the ones it covers
local function keepsReach(inner, mn, mx, W, D)
	local before, _, seenB = reach(inner, W, D)
	inner[#inner + 1] = { mn, mx }
	local after, _, _, blockedA = reach(inner, W, D)
	inner[#inner] = nil
	local covered = 0
	for k in pairs(seenB) do if blockedA[k] then covered = covered + 1 end end
	return after >= before - covered
end

function M.dress(root, base, W, D, H, theme, seed)
	local th = THEMES[theme]
	if not th then return end
	local F = M.frame(root, base, 0, 0, 0)
	F.root = root
	local list = boxes(root, base)
	-- ignore the shell itself: floor, walls, ceiling, beams and skirting (they bound the room)
	local inner = {}
	for _, b in ipairs(list) do
		local mn, mx = b[1], b[2]
		local isShell = (mx[2] <= 0.01) or (mn[1] <= -15.9 and mx[1] <= 0.01) or (mn[1] >= W - 0.01) or (mn[3] >= D - 0.01) or (mn[3] >= D - 2.01 and mx[1] - mn[1] > W * 0.6) or (mn[2] >= H - 6.01)
		if not isShell then inner[#inner + 1] = b end
	end
	local n = seed or 1
	-- floor props: slots along the back wall and the back half of the side walls, every 18 px, facing into the room.
	-- The choice is mirrored about the room's axis (same prop at the same distance from the middle, same prop face to
	-- face on the side walls), so the dressing reads as arranged, not scattered; nothing stands loose in the middle.
	local slots = {}
	local half = math.floor((W - 100) / 36) -- the corners stay clear
	for k = -half, half do slots[#slots + 1] = { W / 2 + k * 18, D - 4, 0, math.abs(k) } end
	for z = D - 32, math.max(26, D * 0.4), -18 do
		local key = 40 + math.floor((D - z) / 18)
		slots[#slots + 1] = { 4, z, 3, key }; slots[#slots + 1] = { W - 4, z, 1, key }
	end
	for _, s in ipairs(slots) do
		local name = th.floor[(s[4] + n) % #th.floor + 1]
		local pr = PROPS[name]
		local w, h, d = pr.size[1], pr.size[2], pr.size[3]
		local fw, fd = w, d
		if s[3] % 2 == 1 then fw, fd = d, w end
		local cx, cz = s[1], s[2]
		if s[3] == 0 then cz = s[2] - fd / 2 elseif s[3] == 3 then cx = s[1] + fw / 2 - 4 else cx = s[1] - fw / 2 + 4 end
		cx = math.max(fw / 2 + 1, math.min(W - fw / 2 - 1, cx))
		local mn, mx = { cx - fw / 2 - 1.5, 0.5, cz - fd / 2 - 1.5 }, { cx + fw / 2 + 1.5, h, cz + fd / 2 + 1.5 }
		-- a prop goes only where people can come and see it: the strip in front of it, towards the room, must be clear
		-- (no decor wedged behind a counter, a stall or a loom)
		local fmn, fmx
		if s[3] == 0 then fmn, fmx = { mn[1], 1.6, mn[3] - 14 }, { mx[1], 30, mn[3] }
		elseif s[3] == 3 then fmn, fmx = { mx[1], 1.6, mn[3] }, { mx[1] + 14, 30, mx[3] }
		else fmn, fmx = { mn[1] - 14, 1.6, mn[3] }, { mn[1], 30, mx[3] } end
		if not hits(inner, mn, mx) and not hits(inner, fmn, fmx) and keepsReach(inner, mn, mx, W, D) then
			local P2 = propFrame(F, cx, cz, s[3])
			P2.root = root
			pr.f(P2, M)
			inner[#inner + 1] = { mn, mx }
		end
	end
	-- wall decor on the back wall between the furniture, at eye height and above
	local wi = 0
	for _, yy in ipairs({ 0, 26 }) do for x = 16 + yy / 2, W - 16, 26 do
		local name = th.wall[(math.floor(math.abs(x - W / 2) / 26 + 0.5) + yy / 26 + n) % #th.wall + 1]
		local wd = WALLS[name]
		local w, h = wd.size[1], wd.size[2]
		local y = ((name == "sconce") and 26 or ((name == "tapestry") and 18 or 24)) + yy
		local mn, mx = { x - w / 2 - 2, y - 2, D - 8 }, { x + w / 2 + 2, y + h + 2, D - 0.5 }
		if y + h < H - 8 and not hits(inner, mn, mx) then
			local P2 = propFrame(F, x, D, 0)
			P2.root = root
			wd.f(P2.sub(0, y, 0), M, wi + n)
			inner[#inner + 1] = { mn, mx }
			wi = wi + 1
		end
	end end
	-- and on the side walls
	for _, side in ipairs({ { 0, 3 }, { W, 1 } }) do
		for z = 30, D - 30, 30 do
			local name = th.wall[(wi + n) % #th.wall + 1]
			local wd = WALLS[name]
			local w, h = wd.size[1], wd.size[2]
			local y = (name == "sconce") and 26 or 24
			local x0 = side[1]
			local mn = { (x0 == 0) and 0.5 or (W - 8), y - 2, z - w / 2 - 2 }
			local mx = { (x0 == 0) and 8 or (W - 0.5), y + h + 2, z + w / 2 + 2 }
			if y + h < H - 8 and not hits(inner, mn, mx) then
				local P2 = propFrame(F, x0, z, side[2])
				P2.root = root
				wd.f(P2.sub(0, y, 0), M, wi + n)
				inner[#inner + 1] = { mn, mx }
				wi = wi + 1
			end
		end
	end
end

function M.accessReport(root, base, W, D, H)
	local list = boxes(root, base)
	local inner = {}
	for _, b in ipairs(list) do
		local mn, mx = b[1], b[2]
		local isShell = (mx[2] <= 0.01) or (mn[1] <= -15.9 and mx[1] <= 0.01) or (mn[1] >= W - 0.01) or (mn[3] >= D - 0.01) or (mn[3] >= D - 2.01 and mx[1] - mn[1] > W * 0.6) or (mn[2] >= H - 6.01)
		if not isShell then inner[#inner + 1] = b end
	end
	local count, free, seen, blocked = reach(inner, W, D)
	local lost = {}
	local nx = math.floor(W / CELL)
	for k = 0, nx * math.floor(D / CELL) - 1 do if not blocked[k] and not seen[k] then lost[#lost + 1] = (k % nx) * CELL .. "," .. math.floor(k / nx) * CELL end end
	-- for each lost cell, the nearest blocking boxes (name, parent, footprint) to find what closes the pocket
	local near = {}
	for _, c in ipairs(lost) do
		local cx, cz = c:match("(%d+),(%d+)")
		cx, cz = tonumber(cx), tonumber(cz)
		for _, b in ipairs(inner) do
			if b[2][2] > 1.6 and b[1][2] < 30 and b[1][1] - 12 < cx and b[2][1] + 12 > cx and b[1][3] - 12 < cz and b[2][3] + 12 > cz then
				near[(b[4] or "") .. "/" .. (b[3] or "") .. string.format("[%.0f..%.0f x %.0f..%.0f]", b[1][1], b[2][1], b[1][3], b[2][3])] = true
			end
		end
	end
	local nl = {}
	for k in pairs(near) do nl[#nl + 1] = k end
	table.sort(nl)
	return count, free, table.concat(lost, " "), table.concat(nl, " ; ")
end
-- decal helper and painting images
function M.decal(part, face, key, w, h, fn)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId[face]
	d.TextureContent = M.img(key, w, h, fn)
	d.Parent = part
	return d
end
function M.paintingPx(seed)
	local skies = { { "8ab8e8", "d8e8f0" }, { "e8a868", "f0d8a0" }, { "2a3a6a", "6a7ab0" }, { "b8c8d8", "e8eef2" } }
	local sk = skies[seed % #skies + 1]
	local s1, s2 = Color3.fromHex(sk[1]), Color3.fromHex(sk[2])
	local hill1, hill2 = Color3.fromHex("4a7a3a"), Color3.fromHex("2f5a2a")
	return function(x, y, r)
		local t = y / 14
		local h1 = 8 + math.floor(2 * math.sin(x * 0.5 + seed))
		local h2 = 10 + math.floor(1.5 * math.sin(x * 0.8 + seed * 2))
		if y >= h2 then return (r > 0.5) and hill2 or Color3.fromHex("2a4a24") end
		if y >= h1 then return (r > 0.6) and hill1 or Color3.fromHex("5a8a42") end
		if seed % 2 == 0 and (x - 14) ^ 2 + (y - 3) ^ 2 < 4 then return Color3.fromHex("f8e8a0") end
		if seed % 3 == 1 and x >= 4 and x <= 6 and y >= h1 - 4 and y < h1 then return Color3.fromHex("8a8478") end
		return s1:Lerp(s2, t)
	end
end

M.FUR, M.TEX, M.P, M.B, M.hx = FUR, TEX, P, B, hx
return M
