-- Naranxia (Roblox port): draws the game's own block models (exported from rendering/models/voxel-buildings.js and builds/walls.js
-- by roblox/tools/exp.mjs). One block = one tile = 4 studs. Each model is a list of merged boxes of block definitions.
local R = {}
local data = {}
local protos = {}
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local IDX = {}
for i = 1, 64 do IDX[string.byte(B64, i)] = i - 1 end
local SP = Enum.Material.SmoothPlastic
local S = 4
local FIRE = Color3.fromRGB(255, 160, 60)
function R.load(models) data = models or {} end
function R.has(key) return data[key] ~= nil end
local CURK = 0
local function part(m, cx, cy, cz, sx, sy, sz, col, tr, light)
	local p = Instance.new("Part")
	if CURK > 0 then p:SetAttribute("K", CURK) end
	p.Anchored = true
	p.CanCollide = false
	p.Material = SP
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(math.max(sx, 0.05), math.max(sy, 0.05), math.max(sz, 0.05))
	p.Color = col
	p.CFrame = CFrame.new(cx, cy, cz)
	if tr then p.Transparency = tr; p.CastShadow = false end
	if light then local l = Instance.new("PointLight"); l.Color = FIRE; l.Range = light; l.Brightness = 1.4; l.Shadows = false; l.Parent = p end
	p.Parent = m
	return p
end
function R.build(key)
	local p = protos[key]
	if p then return p:Clone() end
	local d = data[key]
	if not d then return nil end
	local m = Instance.new("Model")
	m.Name = key
	local w, l, defs, b = d.w, d.l, d.d, d.b
	local cols = {}
	for i = 1, #b, 8 do
		local x, y, z = IDX[string.byte(b, i)], IDX[string.byte(b, i + 1)], IDX[string.byte(b, i + 2)]
		local dx, dy, dz = IDX[string.byte(b, i + 3)] + 1, IDX[string.byte(b, i + 4)] + 1, IDX[string.byte(b, i + 5)] + 1
		local df = defs[IDX[string.byte(b, i + 6)] * 64 + IDX[string.byte(b, i + 7)]]
		if df then
			local kind, hex, fac, half, transp = df[1], df[2], df[3], df[4], df[5]
			CURK = df[6] or 0
			local col = cols[hex]
			if not col then
				local ok, c = pcall(Color3.fromHex, hex)
				col = ok and c or Color3.fromRGB(128, 128, 128)
				cols[hex] = col
			end
			local x0, y0, z0 = (x - w / 2) * S, y * S, (z - l / 2) * S
			local cx, cy, cz = x0 + dx * S / 2, y0 + dy * S / 2, z0 + dz * S / 2
			local SX, SY, SZ = dx * S, dy * S, dz * S
			if kind == "cube" then
				part(m, cx, cy, cz, SX, SY, SZ, col, transp == 1 and 0.45 or nil)
			elseif kind == "slab" then
				if fac == "double" then part(m, cx, cy, cz, SX, SY, SZ, col)
				elseif fac == "top" then part(m, cx, y0 + S * 0.75, cz, SX, S / 2, SZ, col)
				else part(m, cx, y0 + S * 0.25, cz, SX, S / 2, SZ, col) end
			elseif kind == "stair" then
				local top = half == "top"
				part(m, cx, top and (y0 + S * 0.75) or (y0 + S * 0.25), cz, SX, S / 2, SZ, col)
				local ox, oz, hx, hz = 0, 0, SX, SZ
				if fac == "north" then oz, hz = -S / 4, S / 2
				elseif fac == "south" then oz, hz = S / 4, S / 2
				elseif fac == "east" then ox, hx = S / 4, S / 2
				elseif fac == "west" then ox, hx = -S / 4, S / 2 end
				part(m, cx + ox, top and (y0 + S * 0.25) or (y0 + S * 0.75), cz + oz, hx, S / 2, hz, col)
			elseif kind == "pane" then
				part(m, cx, cy, cz, SX, SY, 0.5, col, 0.45)
				part(m, cx, cy, cz, 0.5, SY, SZ, col, 0.45)
			elseif kind == "fence" or kind == "post" or kind == "stake" then
				part(m, cx, cy, cz, 1, SY, 1, col)
				if kind == "fence" then part(m, cx, y0 + S * 0.55, cz, SX, 0.5, 0.5, col); part(m, cx, y0 + S * 0.55, cz, 0.5, 0.5, SZ, col) end
			elseif kind == "wall" then
				part(m, cx, cy, cz, 2.4, SY, 2.4, col)
			elseif kind == "door" then
				part(m, cx, cy, cz, SX, SY, 0.6, col)
			elseif kind == "trapdoor" then
				part(m, cx, y0 + 0.3, cz, SX, 0.6, SZ, col)
			elseif kind == "torch" or kind == "lamp" or kind == "brazier" then
				part(m, cx, y0 + 1, cz, 0.6, 2, 0.6, Color3.fromRGB(90, 60, 40))
				part(m, cx, y0 + 2.4, cz, 0.9, 0.9, 0.9, FIRE, nil, (kind ~= "torch") and 22 or nil)
			elseif kind == "rows" or kind == "blades" or kind == "tuft" then
				part(m, cx, y0 + 0.8, cz, SX, 1.6, SZ, col)
			elseif kind == "sign" or kind == "board" or kind == "shield" or kind == "headstone" or kind == "disc" or kind == "wheel" then
				part(m, cx, y0 + S * 0.5, cz, S * 0.8, S * 0.75, 0.5, col)
			elseif kind == "small" or kind == "pot" or kind == "basket" or kind == "stool" then
				part(m, cx, y0 + S * 0.25, cz, S * 0.5, S * 0.5, S * 0.5, col)
			else
				part(m, cx, y0 + S * 0.35, cz, S * 0.75, S * 0.7, S * 0.75, col)
			end
		end
	end
	m.WorldPivot = CFrame.new()
	protos[key] = m
	return m:Clone()
end
return R
