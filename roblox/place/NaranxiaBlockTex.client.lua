-- NaranxiaBlockTex: the 16 x 16 pixel textures of the game's blocks (rendering/blocks.js: planks, stone bricks, tiles, thatch, grass...),
-- drawn over the blocks near the camera (terrain, buildings, the title scene); far blocks keep their plain colour.
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local HS = game:GetService("HttpService")
local sv = NX:WaitForChild("BlockTex", 120)
if not sv then return end
local TEX = HS:JSONDecode(sv.Value)
-- the game's block kinds (material ids of rendering/blocks.js) and the texture each one wears
local KT = { [21] = "grass", [22] = "dirt", [23] = "stone", [24] = "sand", [25] = "snow", [26] = "stone", [27] = "dirt", [29] = "cobble", [30] = "leaves", [33] = "stone", [34] = "leaves",
	[60] = "planks", [61] = "bark", [62] = "bark", [63] = "bark", [64] = "stonebricks", [65] = "bricks", [66] = "tiles", [67] = "thatch", [68] = "plaster", [69] = "wool",
	[72] = "farmland", [74] = "metal", [75] = "planks", [76] = "crate", [77] = "planks", [78] = "planks", [79] = "flagstone", [85] = "plaster" }
local AS = game:GetService("AssetService")
local cam = workspace.CurrentCamera
local CONT = {}
-- a grey shade map becomes an overlay: darker pixels as black ink, lighter ones as white, the part's own colour underneath
local function makeImage(hex)
	local S, Z = 64, 4
	local img
	for _ = 1, 20 do
		local ok, x = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(S, S) }) end)
		if ok and x then img = x break end
		task.wait(0.5)
	end
	if not img then return nil end
	local buf = buffer.create(S * S * 4)
	for y = 0, S - 1 do
		for x = 0, S - 1 do
			local i = (y // Z) * 16 + (x // Z)
			local t = tonumber(hex:sub(i * 2 + 1, i * 2 + 2), 16) / 204
			local o = (y * S + x) * 4
			local c, a
			if t < 1 then c, a = 0, math.min(1, 1 - t) else c, a = 255, math.min(1, (t - 1) * 0.6) end -- colour x shade, as the game's block shader
			buffer.writeu8(buf, o, c) buffer.writeu8(buf, o + 1, c) buffer.writeu8(buf, o + 2, c) buffer.writeu8(buf, o + 3, math.floor(a * 255))
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(S, S), buf)
	return Content.fromObject(img)
end
for k, hex in pairs(TEX) do CONT[k] = makeImage(hex) end
if not next(CONT) then return end

local FACES = { Enum.NormalId.Top, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
local on = {}
local function dress(p, name)
	local c = CONT[name]
	if not c then return end
	local list = {}
	for _, f in ipairs(FACES) do
		local t = Instance.new("Texture")
		t.Face = f
		t.StudsPerTileU, t.StudsPerTileV = 4, 4
		local ok = pcall(function() t.ColorMapContent = c end)
		if not ok then pcall(function() t.TextureContent = c end) end
		t.Parent = p
		list[#list + 1] = t
	end
	on[p] = list
end
local function strip(p)
	local l = on[p]
	if l then for _, t in ipairs(l) do t:Destroy() end end
	on[p] = nil
end
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.MaxParts = 2500
local R, MAXP = 120, 1100
local function refresh()
	local roots = {}
	local vw = workspace:FindFirstChild("VoxelWorld") if vw then roots[#roots + 1] = vw end
	local g = workspace:FindFirstChild("Game") if g and g:FindFirstChild("Structures") then roots[#roots + 1] = g.Structures end
	local ts = workspace:FindFirstChild("NaranxiaTitleScene") if ts then roots[#roots + 1] = ts end
	params.FilterDescendantsInstances = roots
	local cf = cam.CFrame
	local lv = cf.LookVector
	local d = 60
	if lv.Y < -0.05 then d = math.clamp((cf.Position.Y - (ts and (cf.Position.Y - 6) or 48)) / -lv.Y, 10, 260) end
	local center = cf.Position + lv * d
	local near = workspace:GetPartBoundsInRadius(center, R, params)
	local list = {}
	for _, p in ipairs(near) do
		local k = p:GetAttribute("K")
		local name = k and KT[k]
		if name and p.Transparency < 0.3 then list[#list + 1] = { p, name, (p.Position - center).Magnitude - p.Size.Magnitude / 2 } end
	end
	table.sort(list, function(a, b) return a[3] < b[3] end)
	local want = {}
	for i = 1, math.min(#list, MAXP) do
		local p, name = list[i][1], list[i][2]
		want[p] = true
		if not on[p] then dress(p, name) end
	end
	for p in pairs(on) do if not want[p] or not p.Parent then strip(p) end end
end
while true do
	local ok, e = pcall(refresh)
	if not ok then warn("block textures: " .. tostring(e)) end
	task.wait(0.5)
end
