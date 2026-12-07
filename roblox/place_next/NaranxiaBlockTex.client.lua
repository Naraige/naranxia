-- NaranxiaBlockTex: the pixel textures of the game's blocks (rendering/blocks.js GLBLK: grass, planks, stone bricks, tiles, thatch...),
-- drawn over the blocks near the camera (terrain, buildings, the title scene); far blocks keep their plain colour.
-- The maps (roblox/data/hd-texture/blocktex64.json, made by roblox/tools/hd-texture/blocktex64.py from the shader) hold the shade t of every
-- pixel scaled by the map's top value mx; each Texture is opaque and tinted with part colour x mx, so a pixel is colour x t like the game.
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local HS = game:GetService("HttpService")
local sv = NX:WaitForChild("BlockTex", 120)
if not sv then return end
local DATA = HS:JSONDecode(sv.Value)
if DATA.v ~= 2 then warn("block textures: old format") return end
local State = NX:WaitForChild("State")
local AS = game:GetService("AssetService")
local lp = game:GetService("Players").LocalPlayer
local cam = workspace.CurrentCamera

-- one EditableImage per map, 4 image pixels per map pixel so the bilinear filter keeps the pixels sharp
local CONT = {}
local function makeImage(m)
	local n, Z = m.n, 4
	local S = n * Z
	local img
	for _ = 1, 20 do
		local ok, x = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(S, S) }) end)
		if ok and x then img = x break end
		task.wait(0.5)
	end
	if not img then return nil end
	local buf = buffer.create(S * S * 4)
	local hex, alpha = m.h, m.a == 1
	for y = 0, S - 1 do
		local row = (y // Z) * n
		for x = 0, S - 1 do
			local i = row + x // Z
			local b = tonumber(hex:sub(i * 2 + 1, i * 2 + 2), 16)
			local o = (y * S + x) * 4
			buffer.writeu8(buf, o, b) buffer.writeu8(buf, o + 1, b) buffer.writeu8(buf, o + 2, b)
			buffer.writeu8(buf, o + 3, (alpha and b == 0) and 0 or 255) -- overlay maps: byte 0 is a see-through pixel
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(S, S), buf)
	return Content.fromObject(img)
end
for name, m in pairs(DATA.maps) do
	local c = makeImage(m)
	if c then CONT[name] = { c = c, mx = m.mx, st = m.n / 4 } end -- 16 map pixels per 4-stud block
	task.wait()
end
for a, b in pairs(DATA.alias or {}) do CONT[a] = CONT[b] end
if not next(CONT) then return end

-- faces and the layers of every block kind (attribute K = the game's material id: 20 + kind terrain, 40 + kind buildings)
local N = Enum.NormalId
local TOP, SIDE4 = { N.Top }, { N.Front, N.Back, N.Left, N.Right }
local XF, ZF, ALL = { N.Left, N.Right }, { N.Front, N.Back }, { N.Top, N.Front, N.Back, N.Left, N.Right }
local DIRTC = Color3.new(0.53, 0.38, 0.26) -- the dirt under the grass lip (bm 8 -> 2 in materials.js)
local SNOWC, SNOWL = Color3.new(0.9, 0.93, 0.97), Color3.new(0.92, 0.95, 0.98)
local GOLD, RED = Color3.new(1, 0.83, 0.26), Color3.new(0.78, 0.13, 0.1)
local function mortar(c) local l = (c.R + c.G + c.B) * 0.34 return c:Lerp(Color3.new(l * 1.5, l * 1.46, l * 1.36), 0.8) end
local function hoop(c) local k = 0.5 + (c.R + c.G + c.B) * 0.5 return Color3.new(0.27 * k, 0.27 * k, 0.3 * k) end
local function L(faces, map, col) return { faces, map, col } end
local function tb(base) return L(TOP, base), L(SIDE4, CONT[base .. "_s"] and base .. "_s" or base) end
local function layersFor(k, win)
	if k >= 41 and k <= 56 then k -= 20 end -- terrain next to water
	if k == 21 or k == 28 then
		if win then return { L(ALL, "snow"), L(SIDE4, "lip", DIRTC) } end -- winter: every grass pixel is snow
		local a, b = tb("grass") return { a, b, L(SIDE4, "lip", DIRTC) }
	elseif k == 22 then local a, b = tb("dirt") return { a, b, win and L(TOP, "snow_d", SNOWC) or nil }
	elseif k == 27 then return { L(ALL, "path"), win and L(TOP, "snow_d", SNOWC) or nil }
	elseif k == 23 then local a, b = tb("stone") return { a, b, win and L(TOP, "snow_r", SNOWC) or nil }
	elseif k == 33 then local a, b = tb("rock") return { a, b, win and L(TOP, "snow_r", SNOWC) or nil }
	elseif k == 32 then local a, b = tb("stone") return { a, b, L(TOP, "ore", GOLD), L(SIDE4, "ore_s", GOLD), win and L(TOP, "snow_r", SNOWC) or nil }
	elseif k == 24 then return { L(ALL, "sand") }
	elseif k == 25 then return { L(ALL, "snow") }
	elseif k == 26 then return { L(ALL, "gravel") }
	elseif k == 29 then return { L(ALL, "cobble") }
	elseif k == 30 or k == 34 then local a, b = tb("leaves") return { a, b, win and L(TOP, "snow_lt", SNOWL) or nil, win and L(SIDE4, "snow_ls", SNOWL) or nil }
	elseif k == 31 then local a, b = tb("bark") return { a, b }
	elseif k == 35 then local a, b = tb("birch") return { a, b }
	elseif k == 36 then return { L(ALL, "plant") }
	elseif k == 60 then return { L(ALL, "planks") }
	elseif k == 61 then return { L(TOP, "logend"), L(SIDE4, "logv") } -- upright log: rings on top, grain up the sides
	elseif k == 62 then return { L(XF, "logend"), L(TOP, "logh"), L(ZF, "logh") }
	elseif k == 63 then return { L(ZF, "logend"), L(TOP, "logv"), L(XF, "logh") }
	elseif k == 64 then return { L(ALL, "stonebricks") }
	elseif k == 65 then return { L(ALL, "bricks"), L(SIDE4, "mortar", mortar), L(TOP, "mortar_t", mortar) }
	elseif k == 66 then return { L(ALL, "tiles") }
	elseif k == 67 then return { L(ALL, "thatch") }
	elseif k == 68 then return { L(ALL, "flat") }
	elseif k == 69 then return { L(ALL, "wool") }
	elseif k == 71 then local a, b = tb("leaves") return { a, b, (not win) and L(ALL, "fruitdot", RED) or nil }
	elseif k == 72 then return { L(ALL, "farmland") }
	elseif k == 73 then local a, b = tb("crop") return { a, b }
	elseif k == 74 then return { L(ALL, "metal") }
	elseif k == 75 then return { L(TOP, "barrel"), L(SIDE4, "barrel_s"), L(SIDE4, "hoop", hoop) }
	elseif k == 76 then return { L(ALL, "crate") }
	elseif k == 77 then return { L(ALL, "doorlow") }
	elseif k == 78 then return { L(ALL, "doortop") }
	elseif k == 79 then return { L(ALL, "flagstone") }
	elseif k == 82 then return { L(ALL, "water") }
	elseif k == 85 then return { L(ALL, "polished") }
	elseif k == 86 then return { L(ALL, "bars") }
	elseif k >= 60 and k < 88 and k ~= 70 and k ~= 87 then return { L(ALL, "default") }
	end
	return nil
end
-- the layer lists are built once per kind and season (nil holes from winter-only layers are packed out)
local CACHE = { [false] = {}, [true] = {} }
local function layers(k, win)
	local c = CACHE[win]
	local v = c[k]
	if v == nil then
		local raw = layersFor(k, win)
		v = false
		if raw then
			v = {}
			for i = 1, 6 do if raw[i] then v[#v + 1] = raw[i] end end
		end
		c[k] = v
	end
	return v
end

local on = {}
local function tint(c, mx) return Color3.new(c.R * mx, c.G * mx, c.B * mx) end
-- FXPOLISH BLOCKFIT: a texture starts at a corner of its face, so a face that is not a whole number of game blocks (4 studs) ended
-- mid-block and its neighbour began the pattern again: a cut through the bricks or the planks at every seam (the lobby's hall is
-- built at 4.68 studs a tile, many yard blocks at 5, 7 or 10 studs). Along each face axis the tile is now stretched or squeezed so
-- the face holds a whole number of blocks, at most 25 % off the true pixel size; a face shorter than 3 studs, or one that would need
-- more, keeps the true size (a small trim shows a crop). Face axes: Top / Bottom U = X, V = Z; Front / Back U = X, V = Y;
-- Left / Right U = Z, V = Y (part space, so turned parts fit too).
local BLK = 4
local function fit(st, len)
	local nb = len / BLK
	if nb < 0.75 then return st end
	local k = math.max(1, math.floor(nb + 0.5))
	local s = len / (k * BLK)
	if s < 0.8 or s > 1.25 then return st end
	return st * s
end
local function faceLen(f, sz)
	if f == N.Top or f == N.Bottom then return sz.X, sz.Z end
	if f == N.Front or f == N.Back then return sz.X, sz.Y end
	return sz.Z, sz.Y
end
-- TEXPOOL: a block leaving the near ring gives its textures to a pool of its layer set; the next block of that set takes them (tint set again)
local POOL = {}
-- dress a part: one Texture per face and layer, overlays above (ZIndex)
local function dress(p, ls)
	local c = p.Color
	local sz = p.Size
	local pool = POOL[ls]
	local list = pool and table.remove(pool)
	local n = 0
	if not list then list = { k = ls } end
	for zi, ly in ipairs(ls) do
		local m = CONT[ly[2]]
		if m then
			local col = ly[3]
			local cc = (col == nil and c) or (type(col) == "function" and col(c)) or col
			local tc = tint(cc, m.mx)
			for _, f in ipairs(ly[1]) do
				n += 1
				local t = list[n]
				if not t then
					t = Instance.new("Texture")
					t.Face = f
					t.ZIndex = zi
					local ok = pcall(function() t.ColorMapContent = m.c end)
					if not ok then pcall(function() t.TextureContent = m.c end) end
					list[n] = t
				end
				t.Color3 = tc
				-- BLOCKFIT: set on every dress (a pooled texture comes from a block of another size)
				local lu, lv = faceLen(f, sz)
				local su, sv2 = fit(m.st, lu), fit(m.st, lv)
				if t.StudsPerTileU ~= su then t.StudsPerTileU = su end
				if t.StudsPerTileV ~= sv2 then t.StudsPerTileV = sv2 end
				t.Parent = p
			end
		end
	end
	on[p] = { list, c }
end
local function strip(p)
	local r = on[p]
	on[p] = nil
	if not r then return end
	local l = r[1]
	if p.Parent and l.k then
		for _, t in ipairs(l) do t.Parent = nil end
		local pool = POOL[l.k]
		if not pool then pool = {} POOL[l.k] = pool end
		pool[#pool + 1] = l
	else
		for _, t in ipairs(l) do t:Destroy() end
	end
end
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.MaxParts = 2500
local R, MAXP, BUDGET = 120, 800, 120
-- SOFTDRESS: the blocks to dress wait in a queue and are dressed on the frames, 2 ms of work a frame at most (a pass used to dress
-- 120 blocks at once: about 600 textures, a 300 ms stutter every half second while the lobby or the island came in)
local Q, QH, QT, QLS, WANTED = {}, 1, 0, {}, {}
local function enqueue(p, ls)
	if QLS[p] then return end
	QLS[p] = ls
	QT += 1
	Q[QT] = p
end
game:GetService("RunService").Heartbeat:Connect(function()
	if QH > QT then return end
	local t0 = os.clock()
	while QH <= QT and os.clock() - t0 < 0.002 do
		local p = Q[QH]
		Q[QH] = nil
		QH += 1
		local ls = QLS[p]
		QLS[p] = nil
		if ls and p.Parent and WANTED[p] and not on[p] then dress(p, ls) end
	end
	if QH > QT then QH, QT = 1, 0 end
end)
local season = -1
-- STILLSKIP: the ring is recomputed only when the aim point moved a stud, a part came or went under a root, a building progressed,
-- the last pass ran out of budget, or every 2 s anyway (the season recolours parts a few thousand at a time)
local KC = setmetatable({}, { __mode = "k" })
local hooked = setmetatable({}, { __mode = "k" })
local dirty, lastCenter, lastN, still = true, nil, -1, 0
-- GAMESTYLE: the heroes' lobby wears the game's blocks too. Its parts answer no query (nothing there stops a ray), so they are listed
-- once (those that carry a kind K) and taken by distance; the list is made again when the lobby streams back in or grows.
local LBM, LBP
local function hook(root)
	if hooked[root] then return end
	hooked[root] = true
	root.DescendantAdded:Connect(function() dirty = true end)
	root.DescendantRemoving:Connect(function() dirty = true end)
	if root.Name == "Structures" then
		local function watchB(m) m:GetAttributeChangedSignal("Built"):Connect(function() dirty = true end) end
		for _, m in ipairs(root:GetChildren()) do watchB(m) end
		root.ChildAdded:Connect(watchB)
	end
end
-- THRONEROOM: the title's great hall (NaranxiaTitleScene) is built of the game's blocks: listed once when it is built, all dressed
local TSM, TSP, TLB, TLL
local function refreshTitle()
	local ts = workspace:FindFirstChild("NaranxiaTitleScene")
	if not ts or not ts:GetAttribute("Built") then return end
	if ts ~= TSM then
		TSM, TSP = ts, {}
		for _, p in ipairs(ts:GetDescendants()) do
			if p:IsA("BasePart") then
				local k = p:GetAttribute("K")
				if k then KC[p] = k; TSP[#TSP + 1] = p end
			end
		end
	end
	local want = {}
	for _, p in ipairs(TSP) do
		if p.Parent then
			want[p] = true
			if not on[p] then
				local ls = layers(KC[p], false)
				if ls then enqueue(p, ls) end
			end
		end
	end
	-- VIEW5000 ("the yard is grey for a moment after Play"): once the hall is dressed, the yard's blocks around where a hero first
	-- stands are dressed too while the menu is open (the biggest first), so the yard wears its pixels when he arrives
	if QH > QT then
		local lb = workspace:FindFirstChild("NaranxiaLobby")
		local lc = lb and lb:GetAttribute("Centre")
		if lc then
			if TLB ~= lb or not TLL or os.clock() > TLL.t then -- (the yard streams in: listed again every 5 s)
				TLB, TLL = lb, { t = os.clock() + 5 }
				local c = lc + Vector3.new(0, 4, -4)
				for _, p in ipairs(lb:GetDescendants()) do
					if p:IsA("BasePart") and p.Transparency < 0.3 then
						local k = p:GetAttribute("K")
						if k then KC[p] = k; TLL[#TLL + 1] = { p, (p.Position - c).Magnitude - p.Size.Magnitude * 1.6 } end
					end
				end
				table.sort(TLL, function(x, y) return x[2] < y[2] end)
			end
			for i = 1, math.min(#TLL, 900) do
				local p = TLL[i][1]
				if p.Parent then
					want[p] = true
					if not on[p] then
						local ls = layers(KC[p], false)
						if ls then enqueue(p, ls) end
					end
				end
			end
		end
	end
	WANTED = want
end
local function refresh()
	if lp:GetAttribute("Title") then refreshTitle() return end
	-- a new season changes the layers (snow) and the colours: everything is dressed again
	local si = State:GetAttribute("Season") or 0
	if lp:GetAttribute("Title") then si = 0 end
	if si ~= season then
		season = si
		for p in pairs(on) do strip(p) end
		dirty = true
	end
	local win = season == 3
	local roots = {}
	local vw = workspace:FindFirstChild("VoxelWorld") if vw then roots[#roots + 1] = vw end
	local g = workspace:FindFirstChild("Game") if g and g:FindFirstChild("Structures") then roots[#roots + 1] = g.Structures end
	if g and g:FindFirstChild("Portals") then roots[#roots + 1] = g.Portals end -- ONEWAY: the road of the dead and its gate
	local ts = nil
	for _, r in ipairs(roots) do hook(r) end
	local cf = cam.CFrame
	local lv = cf.LookVector
	local d = 60
	if lv.Y < -0.05 then d = math.clamp((cf.Position.Y - (ts and (cf.Position.Y - 6) or 48)) / -lv.Y, 10, 260) end
	local lb = workspace:FindFirstChild("NaranxiaLobby")
	if lb ~= LBM then LBM = lb; LBP = nil end
	local lc = lb and lb:GetAttribute("Centre")
	local inLobby = lc ~= nil and (cf.Position - lc).Magnitude < 240
	-- in the lobby the ground is its floor, not the island's
	if inLobby and lv.Y < -0.05 then d = math.clamp((cf.Position.Y - lc.Y) / -lv.Y, 10, 90) end
	local center = cf.Position + lv * d
	still += 1
	if not dirty and still < 4 and lastCenter and #roots == lastN and (center - lastCenter).Magnitude < 1 then return end
	dirty, lastCenter, lastN, still = false, center, #roots, 0
	params.FilterDescendantsInstances = roots
	local near = workspace:GetPartBoundsInRadius(center, R, params)
	local list = {}
	for _, p in ipairs(near) do
		local k = KC[p]
		if k == nil then k = p:GetAttribute("K") or false KC[p] = k end
		local ls = k and layers(k, win)
		if ls and p.Transparency < 0.3 then list[#list + 1] = { p, ls, (p.Position - center).Magnitude - p.Size.Magnitude / 2 } end
	end
	if inLobby then
		if not hooked[lb] then
			hooked[lb] = true
			lb.DescendantAdded:Connect(function() if LBM == lb then LBP = nil end dirty = true end)
		end
		if not LBP then
			LBP = {}
			for _, p in ipairs(lb:GetDescendants()) do
				if p:IsA("BasePart") then
					local k = p:GetAttribute("K")
					if k then KC[p] = k; LBP[#LBP + 1] = p end
				end
			end
		end
		local R2 = (R + 40) * (R + 40)
		for _, p in ipairs(LBP) do
			if p.Parent then
				local dp = p.Position - center
				local ls = layers(KC[p], false) -- no winter in the yard
				if ls and p.Transparency < 0.3 and dp.X * dp.X + dp.Y * dp.Y + dp.Z * dp.Z < R2 + p.Size.Magnitude ^ 2 then
					-- LOBBYTEX: a big block is seen from afar (the walls' and towers' faces), a small one only from close by: the size
					-- counts more than the distance, so the yard's great faces never stay bare grey while flowers far away wear pixels
					list[#list + 1] = { p, ls, dp.Magnitude - p.Size.Magnitude * 1.6 }
				end
			end
		end
	end
	table.sort(list, function(a, b) return a[3] < b[3] end)
	local want = {}
	WANTED = want
	for i = 1, math.min(#list, inLobby and 1200 or MAXP) do -- CROWD: a lobby full of heroes keeps a bounded number of textured blocks
		local p, ls = list[i][1], list[i][2]
		want[p] = true
		local r = on[p]
		-- the season recolours parts (NaranxiaWorldFX): a part whose colour moved is tinted again
		if r and r[2] ~= p.Color then strip(p) r = nil end
		if not r then enqueue(p, ls) end
	end
	for p in pairs(on) do if not want[p] or not p.Parent then strip(p) end end
end
while true do
	local ok, e = pcall(refresh)
	if not ok then warn("block textures: " .. tostring(e)) end
	task.wait(dirty and 0.2 or 0.5)
end
