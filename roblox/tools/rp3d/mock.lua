-- Minimal Roblox API so the RP builder modules run outside Studio; parts are recorded and exported.
local V3mt = {}
local function V3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3mt) end
V3mt.__add = function(a, b) return V3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3mt.__sub = function(a, b) return V3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3mt.__unm = function(a) return V3(-a.X, -a.Y, -a.Z) end
V3mt.__mul = function(a, b)
	if type(a) == "number" then return V3(b.X * a, b.Y * a, b.Z * a) end
	if type(b) == "number" then return V3(a.X * b, a.Y * b, a.Z * b) end
	return V3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3mt.__div = function(a, b) return V3(a.X / b, a.Y / b, a.Z / b) end
Vector3 = { new = V3, zero = V3(0, 0, 0), xAxis = V3(1, 0, 0), yAxis = V3(0, 1, 0), zAxis = V3(0, 0, 1), one = V3(1, 1, 1) }
Vector2 = { new = function(x, y) return { X = x, Y = y } end, zero = { X = 0, Y = 0 } }

local CFmt = {}
local function CF(p, r) return setmetatable({ p = p, r = r }, CFmt) end
local ID = { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
local function mulR(a, b)
	local r = {}
	for i = 0, 2 do for j = 0, 2 do
		r[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[3 + j + 1] + a[i * 3 + 3] * b[6 + j + 1]
	end end
	return r
end
local function rotV(r, v) return V3(r[1] * v.X + r[2] * v.Y + r[3] * v.Z, r[4] * v.X + r[5] * v.Y + r[6] * v.Z, r[7] * v.X + r[8] * v.Y + r[9] * v.Z) end
CFmt.__mul = function(a, b)
	if getmetatable(b) == CFmt then return CF(a.p + rotV(a.r, b.p), mulR(a.r, b.r)) end
	return a.p + rotV(a.r, b)
end
CFmt.__add = function(a, v) return CF(a.p + v, a.r) end
CFmt.__sub = function(a, v) return CF(a.p - v, a.r) end
CFmt.__index = function(t, k)
	if k == "Position" then return rawget(t, "p") end
	if k == "LookVector" then local r = rawget(t, "r") return V3(-r[3], -r[6], -r[9]) end
end
CFrame = {}
CFrame.new = function(x, y, z)
	if type(x) == "table" then return CF(x, ID) end
	return CF(V3(x or 0, y or 0, z or 0), ID)
end
CFrame.identity = CF(V3(0, 0, 0), ID)
CFrame.Angles = function(rx, ry, rz)
	local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
	local Rx = { 1, 0, 0, 0, cx, -sx, 0, sx, cx }
	local Ry = { cy, 0, sy, 0, 1, 0, -sy, 0, cy }
	local Rz = { cz, -sz, 0, sz, cz, 0, 0, 0, 1 }
	return CF(V3(0, 0, 0), mulR(mulR(Rx, Ry), Rz))
end

local C3mt = {}
local C3m = {}
C3mt.__index = C3m
local function C3(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3mt) end
function C3m:Lerp(o, t) return C3(self.R + (o.R - self.R) * t, self.G + (o.G - self.G) * t, self.B + (o.B - self.B) * t) end
function C3m:ToHex()
	local function c(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
	return string.format("%02x%02x%02x", c(self.R), c(self.G), c(self.B))
end
Color3 = {
	new = function(r, g, b) return C3(r or 0, g or 0, b or 0) end,
	fromRGB = function(r, g, b) return C3(r / 255, g / 255, b / 255) end,
	fromHex = function(h)
		h = h:gsub("#", "")
		return C3(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255)
	end,
}

function typeof(v)
	local m = getmetatable(v)
	if m == C3mt then return "Color3" end
	if m == V3mt then return "Vector3" end
	if m == CFmt then return "CFrame" end
	return type(v)
end
math.atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
math.clamp = function(v, a, b) return math.max(a, math.min(b, v)) end

local function enumProxy() return setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, k2) return k2 end }) end }) end
Enum = enumProxy()

buffer = {
	create = function(n) return { n = n, d = {} } end,
	writeu8 = function(b, o, v) b.d[o] = math.floor(v) end,
}
local IMAGES = {}
local EImt = { __index = {} }
EImt.__index.WritePixelsBuffer = function(self, pos, size, buf) self.buf = buf end
local AssetService = {
	CreateEditableImage = function(self, opts)
		local e = setmetatable({ Size = opts.Size }, EImt)
		IMAGES[#IMAGES + 1] = e
		e.id = #IMAGES
		return e
	end,
}
NumberSequence = { new = function(a, b) return { a, b } end }
ColorSequence = { new = function(a, b) return { a, b } end }
NumberRange = { new = function(a, b) return { a, b } end }
Content = { fromObject = function(o) return o end }

local IM = {}
local IMeth = {}
IM.__index = function(t, k)
	if k == "Parent" then return rawget(t, "_par") end
	return IMeth[k]
end
IM.__newindex = function(t, k, v)
	if k == "Parent" then
		local old = rawget(t, "_par")
		if old then for i, c in ipairs(old._ch) do if c == t then table.remove(old._ch, i) break end end end
		rawset(t, "_par", v)
		if v then table.insert(v._ch, t) end
	else
		rawset(t, k, v)
	end
end
function IMeth:IsA(c)
	if c == "BasePart" then return self.ClassName == "Part" end
	return self.ClassName == c
end
function IMeth:GetChildren() return self._ch end
function IMeth:GetDescendants()
	local out = {}
	local function walk(n) for _, c in ipairs(n._ch) do out[#out + 1] = c walk(c) end end
	walk(self)
	return out
end
function IMeth:Destroy() self.Parent = nil end
function IMeth:ClearAllChildren() self._ch = {} end
Instance = {
	new = function(cls)
		local o = { ClassName = cls, _ch = {}, Name = cls, Transparency = 0 }
		return setmetatable(o, IM)
	end,
}
game = { GetService = function(_, n) return AssetService end }

-- EXPORT: every part with its world frame, size, colour, faces and lights; item = index of the root child it belongs to
function EXPORT(root)
	local parts = {}
	for item, top in ipairs(root._ch) do
		local list = top.ClassName == "Part" and { top } or {}
		for _, d in ipairs(top:GetDescendants()) do list[#list + 1] = d end
		for _, p in ipairs(list) do
			if p.ClassName == "Part" then
				local cf, s, c = p.CFrame, p.Size, p.Color or C3(1, 1, 1)
				local faces, lights = {}, {}
				for _, ch in ipairs(p._ch) do
					if ch.ClassName == "Texture" or ch.ClassName == "Decal" then
						faces[#faces + 1] = { kind = ch.ClassName, face = ch.Face, img = ch.TextureContent and ch.TextureContent.id or 0, spt = ch.StudsPerTileU or 0 }
					elseif ch.ClassName == "PointLight" or ch.ClassName == "SurfaceLight" then
						lights[#lights + 1] = { r = ch.Color.R, g = ch.Color.G, b = ch.Color.B, range = ch.Range or 10, br = ch.Brightness or 1, kind = ch.ClassName }
					end
				end
				parts[#parts + 1] = { name = p.Name, par = p.Parent and p.Parent.Name or "", item = item, p = { cf.p.X, cf.p.Y, cf.p.Z }, r = cf.r, s = { s.X, s.Y, s.Z }, c = { c.R, c.G, c.B }, t = p.Transparency or 0, faces = faces, lights = lights }
			end
		end
	end
	return parts
end
function IMAGEDATA(id)
	local e = IMAGES[id]
	if not e or not e.buf then return nil end
	local w, h = e.Size.X, e.Size.Y
	local chunks = {}
	local d = e.buf.d
	for row = 0, h - 1 do
		local t = {}
		for i = 0, w * 4 - 1 do t[#t + 1] = string.char(d[row * w * 4 + i] or 0) end
		chunks[#chunks + 1] = table.concat(t)
	end
	return w, h, table.concat(chunks)
end
function NIMAGES() return #IMAGES end
