--!nocheck
-- NaranxiaProps: the game's world props as meshes, built once on the server (AssetService EditableMesh -> DataModel content -> MeshPart,
-- as UNITMESH does for the units). Templates in ReplicatedStorage.Naranxia.PropSets (World only; the Var set below is published flat as Naranxia.PropTpl by the title bake):
--   World: what the game draws on its island by default (rendering/terrain-props-blocks.js buildPropsB, one block per tile): block trees
--          (oak, birch, pine, builds 0..5), rock and gold deposits of 2 x 2 tiles, meadow plants. Exported by roblox/tools/propsb.mjs.
--   Var:   rendering/terrain-props.js VAR / DEC (props.json, roblox/tools/props.mjs): the title scene and site picker props, for the clients.
-- Every template's pivot is the prop's foot: PivotTo(CFrame.new(x, groundY, z)) stands it on the ground.
local HS = game:GetService("HttpService")
local AS = game:GetService("AssetService")
local PR = {}
local BASE = "https://raw.githubusercontent.com/Naraige/naranxia/4884bbfd251e93fa7255271bc291ba9ecabb1f3e/roblox/data/"
local S = 4 -- studs per tile
local tpl = {} -- World template by name (tree1_3_0, rock2, flower4...)
local isReady, waiters = false, {}
local dec = {} -- meadow plants by tile, so a building or a deposit laid later clears what grows under it

-- base64 into a buffer (same decoder as UNITMESH)
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
local function unb64(str)
	str = str:gsub("[^%w%+/]", "")
	local n = #str
	local out = buffer.create(math.floor(n * 3 / 4) + 3)
	local o = 0
	for i = 1, n, 4 do
		local x1, x2, x3, x4 = DEC[str:byte(i)] or 0, DEC[str:byte(i + 1)] or 0, DEC[str:byte(i + 2) or 61] or 0, DEC[str:byte(i + 3) or 61] or 0
		local v = x1 * 262144 + x2 * 4096 + x3 * 64 + x4
		buffer.writeu8(out, o, bit32.rshift(v, 16)); o += 1
		if i + 2 <= n then buffer.writeu8(out, o, bit32.band(bit32.rshift(v, 8), 255)); o += 1 end
		if i + 3 <= n then buffer.writeu8(out, o, bit32.band(v, 255)); o += 1 end
	end
	return out, o
end

-- one prop mesh. The island keeps the game's axes (tile x -> X, tile row -> Z, as MapGenerator and NaranxiaVoxel lay them), so unlike
-- the units nothing is reflected and the game's winding is kept; a flat piece (thinner than 0.04 tile) gets its faces twice, back to back
local function buildMesh(g)
	local em = AS:CreateEditableMesh()
	local q = unb64(g.q)
	local vid = table.create(g.n)
	local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
	local k1000 = S / 1000
	for i = 0, g.n - 1 do
		local x, y, z = buffer.readi16(q, i * 6), buffer.readi16(q, i * 6 + 2), buffer.readi16(q, i * 6 + 4)
		mn[1], mn[2], mn[3] = math.min(mn[1], x), math.min(mn[2], y), math.min(mn[3], z)
		mx[1], mx[2], mx[3] = math.max(mx[1], x), math.max(mx[2], y), math.max(mx[3], z)
		vid[i + 1] = em:AddVertex(Vector3.new(x * k1000, y * k1000, z * k1000))
	end
	local flat = math.min(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]) < 40
	local cols = {}
	for i, hx in ipairs(g.pal) do cols[i - 1] = em:AddColor(Color3.fromHex(hx), 1) end
	local t, nt = unb64(g.t)
	local k = unb64(g.k)
	for f = 0, nt // 6 - 1 do
		local va, vb, vc = vid[buffer.readu16(t, f * 6) + 1], vid[buffer.readu16(t, f * 6 + 2) + 1], vid[buffer.readu16(t, f * 6 + 4) + 1]
		local ci = cols[buffer.readu8(k, f)]
		local fid = em:AddFace(va, vb, vc)
		if ci then em:SetFaceColors(fid, { ci, ci, ci }) end
		if flat then
			local fb = em:AddFace(va, vc, vb)
			if ci then em:SetFaceColors(fb, { ci, ci, ci }) end
			local nf, nb = em:AddNormal(), em:AddNormal()
			em:SetFaceNormals(fid, { nf, nf, nf })
			em:SetFaceNormals(fb, { nb, nb, nb })
		end
	end
	local res, content = AS:CreateDataModelContentAsync(Content.fromObject(em))
	local mp
	if res == Enum.CreateContentResult.Success then
		mp = AS:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
		em:Destroy()
	else
		mp = AS:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
	end
	mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false
	mp.Material = Enum.Material.SmoothPlastic
	-- the pivot at the foot: c is the mesh centre measured from the foot, in tiles
	mp.PivotOffset = CFrame.new(-g.c[1] * S, -g.c[2] * S, -g.c[3] * S)
	return mp
end

-- fetch one exported set and build every template into a folder, a frame apart so the server never stalls
local function buildSet(file, folder, into)
	local ok, body = pcall(function() return HS:GetAsync(BASE .. file) end)
	if not ok then warn("Naranxia props not fetched (" .. file .. "): " .. tostring(body)) return end
	local ok2, data = pcall(function() return HS:JSONDecode(body) end)
	if not ok2 then warn("Naranxia props unreadable: " .. file) return end
	local names = {}
	for name in pairs(data) do names[#names + 1] = name end
	table.sort(names)
	for _, name in ipairs(names) do
		local okM, mp = pcall(buildMesh, data[name])
		if okM then
			mp.Name = name
			mp.Parent = folder
			if into then into[name] = mp end
		else
			warn("Naranxia prop " .. name .. ": " .. tostring(mp))
		end
		task.wait()
	end
end

task.spawn(function()
	local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
	-- after the island is made (as UNITMESH waits): the map generator has the frames first
	while workspace:GetAttribute("MapBusy") or not workspace:FindFirstChild("VoxelWorld") do task.wait(0.25) end
	local root = Instance.new("Folder")
	-- PropSets, not PropTpl: the title bake (NaranxiaServer) already publishes props.json as the flat Naranxia.PropTpl the title scene reads,
	-- so the Var set (the same props.json) is not built a second time here
	root.Name = "PropSets"
	local world = Instance.new("Folder")
	world.Name = "World"
	world.Parent = root
	root.Parent = NX
	-- BAKED: the templates kept in the place (ServerStorage.NaranxiaBaked.PropWorld, see NaranxiaServer) are copied, not made
	local SRC = BASE .. "hd-model/propsb.json"
	workspace:SetAttribute("PR_src", SRC)
	local BK = game:GetService("ServerStorage"):FindFirstChild("NaranxiaBaked")
	local BW = BK and BK:GetAttribute("Props") == SRC and BK:FindFirstChild("PropWorld")
	local okB = BW ~= nil and #BW:GetChildren() > 0
	if okB then
		for _, mp in ipairs(BW:GetChildren()) do
			if not (mp:IsA("MeshPart") and mp.MeshContent.SourceType ~= Enum.ContentSourceType.None) then okB = false break end
		end
	end
	if okB then
		for i, mp in ipairs(BW:GetChildren()) do
			local c = mp:Clone()
			c.Parent = world
			tpl[c.Name] = c
			if i % 10 == 0 then task.wait() end
		end
	else
		buildSet("hd-model/propsb.json", world, tpl)
	end
	isReady = next(tpl) ~= nil
	world:SetAttribute("Done", true)
	if isReady then for _, f in ipairs(waiters) do task.spawn(f) end end
	waiters = {}
end)

function PR.ready() return isReady end
-- f runs once the World templates exist (at once if they already do)
function PR.onReady(f) if isReady then task.spawn(f) else waiters[#waiters + 1] = f end end
function PR.wait(timeout)
	local t0 = os.clock()
	while not isReady and os.clock() - t0 < (timeout or 60) do task.wait(0.25) end
	return isReady
end

-- a grove's species as often as the game's island has it (fb noise thresholds measured on the game: oak 0.66, birch 0.17, pine 0.17)
function PR.groveSp()
	local r = math.random()
	return r < 0.66 and 0 or (r < 0.83 and 1 or 2)
end

-- a resource node's model: one MeshPart (queryable, so a right click finds it) in a Model whose pivot is the prop's foot; nil until ready.
-- w: a tree of the grove's species (one in ten of another, as the game does), any build; s / g: a rock / gold deposit of 2 x 2 tiles
function PR.node(kind, sp)
	if not isReady then return nil end
	local name
	if kind == "w" then
		sp = sp or PR.groveSp()
		if math.random() < 0.1 then sp = (sp + math.random(1, 2)) % 3 end
		name = "tree" .. sp .. "_" .. math.random(0, 5) .. "_" .. math.random(0, 1)
	elseif kind == "s" then
		name = "rock" .. math.random(0, 5)
	else
		name = "gold" .. math.random(0, 2)
	end
	local t = tpl[name]
	if not t then return nil end
	local m = Instance.new("Model")
	m.Name = kind
	local p = t:Clone()
	p.Name = "Body"
	p.CanQuery = true
	p.Parent = m
	m.PrimaryPart = p
	return m
end

local function tkey(tx, tz) return (tx + 32768) * 65536 + (tz + 32768) end
-- remove the plants of the tiles within half studs of (x, z)
function PR.clearDecor(x, z, half)
	for tx = math.floor((x - half) / S), math.floor((x + half - 0.01) / S) do
		for tz = math.floor((z - half) / S), math.floor((z + half - 0.01) / S) do
			local k = tkey(tx, tz)
			local p = dec[k]
			if p then p:Destroy(); dec[k] = nil end
		end
	end
end

-- the game's meadow plants (terrain-props-blocks.js: a free grass tile whose hash q is under 0.06): flowers, tufts, bushes,
-- mushrooms, stumps (where an old wood stood: about half the patches), loose stones, ferns; one tile each, on its centre
local PLANTS = { { 0.016, "flower", 5 }, { 0.032, "tuft", 2 }, { 0.043, "bush", 6 }, { 0.047, "mush", 1 }, { 0.051, "stump", 1 }, { 0.056, "stones", 3 }, { 0.06, "fern", 1 } }
function PR.scatter(vwf, tries)
	if not PR.wait(120) then return end
	local fl = Instance.new("Folder")
	fl.Name = "Flowers"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { vwf }
	for k = 1, tries do
		local a, r = math.random() * 6.283, math.sqrt(math.random()) * 600
		local tx, tz = math.floor(math.cos(a) * r / S), math.floor(math.sin(a) * r / S)
		local key = tkey(tx, tz)
		local x, z = tx * S + S / 2, tz * S + S / 2
		local h = not dec[key] and workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -1200, 0), rp)
		-- on grass only (a green top), as the game keeps its plants to the meadow
		if h and h.Normal.Y > 0.9 and h.Instance.Color.G > h.Instance.Color.R * 1.05 then
			local q = math.random() * 0.06
			for _, P in ipairs(PLANTS) do
				if q < P[1] then
					local t = tpl[P[2] .. (math.random(P[3]) - 1)]
					if t and (P[2] ~= "stump" or math.random() < 0.55) then
						local p = t:Clone()
						p.CastShadow = false
						p:PivotTo(CFrame.new(x, h.Position.Y, z))
						p.Parent = fl
						dec[key] = p
					end
					break
				end
			end
		end
		if k % 200 == 0 then task.wait() end
	end
	-- SOFTPOSE: the plants go live a few per frame (one parent of them all was a freeze)
	local kids = fl:GetChildren()
	for _, c in ipairs(kids) do c.Parent = nil end
	fl.Parent = vwf
	for i, c in ipairs(kids) do
		c.Parent = fl
		if i % 40 == 0 then task.wait() end
	end
end

return PR
