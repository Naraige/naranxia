--!nocheck
-- NaranxiaUnitMesh: every unit drawn with the game's own model (rendering/unit-instances.js buildUnitGroup): the Minecraft body,
-- the gear, the weapon in the hand, the shield on the arm, capes and plumes. Built once per type as meshes (EditableMesh), copied
-- for each unit, posed every frame from the server unit (walk swing, strike), far units hidden.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local AS = game:GetService("AssetService")
local HS = game:GetService("HttpService")
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local folder = NX:WaitForChild("UnitTpl", 120)
if not folder then return end
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
-- hd-perf3: the units' packets (ReplicatedStorage.NaranxiaUnitNet) move the boxes this script reads; ensure() at the top of the frame,
-- so they are read after they moved. Missing or broken: the boxes are the server's, as before.
local UNET
do
	local mod = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUnitNet", 5)
	if mod then
		local ok, v = pcall(require, mod)
		if ok and type(v) == "table" then UNET = v end
	end
end
-- hd-perf3 LOD: SHADOW: the drawn bodies cast shadows until there are more than UnitShadowMax of them (workspace attribute, 300);
-- NEARR: the radius inside which a body is posed every frame, drawn in when more than UnitPoseBudget (150) are posed in a frame
local SHADOW, nRigs, shT, NEARR = true, 0, 0, 170

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
local function unb64(s)
	s = s:gsub("[^%w%+/]", "")
	local n = #s
	local out = buffer.create(math.floor(n * 3 / 4) + 3)
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = DEC[s:byte(i)] or 0, DEC[s:byte(i + 1)] or 0, DEC[s:byte(i + 2) or 61] or 0, DEC[s:byte(i + 3) or 61] or 0
		local v = a * 262144 + b * 4096 + c * 64 + d
		buffer.writeu8(out, o, bit32.rshift(v, 16)); o += 1
		if i + 2 <= n then buffer.writeu8(out, o, bit32.band(bit32.rshift(v, 8), 255)); o += 1 end
		if i + 3 <= n then buffer.writeu8(out, o, bit32.band(v, 255)); o += 1 end
	end
	return out, o
end

local TPL = {}
local function template(t)
	if TPL[t] then return TPL[t] end
	local f = folder:FindFirstChild(t)
	if not f then return nil end
	local T = { sc = f:GetAttribute("sc"), hip = f:GetAttribute("hip"), meshes = {} }
	local list = f:GetChildren()
	table.sort(list, function(x, y) return (x:GetAttribute("i") or 0) < (y:GetAttribute("i") or 0) end)
	for _, mp in ipairs(list) do
		local pos, rot, cc = mp:GetAttribute("pos"), mp:GetAttribute("rot"), mp:GetAttribute("c")
		table.insert(T.meshes, { name = mp.Name, parent = mp:GetAttribute("parent"), pos = { pos.X, pos.Y, pos.Z }, rot = rot and { rot.X, rot.Y, rot.Z } or nil, hidden = mp:GetAttribute("hidden"), c = { cc.X, cc.Y, cc.Z }, mp = mp, size = mp.Size })
	end
	TPL[t] = T
	return T
end

local VIS = workspace:FindFirstChild("NaranxiaUnitLooks") or Instance.new("Folder")
VIS.Name = "NaranxiaUnitLooks"; VIS.Parent = workspace
-- the game's animation, joint for joint (rendering/unit-animation.js animUnit), shared with the title army
local Pose = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaPose"))
local lp = Players.LocalPlayer
local State = NX:WaitForChild("State")
local Structs = workspace.Game:WaitForChild("Structures", 30)

-- puffs (effects.js puff): one hidden emitter moved to the spot and fired, for strokes of work and the poof of the dead
local PUFF = Instance.new("Part")
PUFF.Name = "NaranxiaPuff"; PUFF.Anchored = true; PUFF.CanCollide = false; PUFF.CanQuery = false; PUFF.CanTouch = false
PUFF.Transparency = 1; PUFF.Size = Vector3.new(0.2, 0.2, 0.2); PUFF.Parent = VIS
local PE = Instance.new("ParticleEmitter")
PE.Rate = 0; PE.LightInfluence = 1; PE.Shape = Enum.ParticleEmitterShape.Sphere; PE.SpreadAngle = Vector2.new(180, 180)
PE.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
PE.Parent = PUFF
local function puff(pos, col, n, life, size, up, grav)
	PUFF.CFrame = CFrame.new(pos)
	PE.Color = ColorSequence.new(col)
	PE.Lifetime = NumberRange.new(life * 0.7, life)
	PE.Size = NumberSequence.new(size)
	PE.Speed = NumberRange.new(up * 0.5, up)
	PE.Acceleration = Vector3.new(0, grav, 0)
	PE:Emit(n)
end

local rigs = {}
local CORPSES = {}
local nHi = 0
-- Minecraft death (animCorpses): tip over sideways in 0.5 s, red, then a white poof at 1 s (green sparks for the dead)
local function corpse(r)
	local look = r.look
	local list, rel = {}, {}
	for _, p in ipairs(look:GetChildren()) do
		if p:IsA("BasePart") and p.Transparency < 1 then list[#list + 1] = p; rel[#rel + 1] = r.cf:ToObjectSpace(p.CFrame) end
	end
	local hi
	if nHi < 30 then
		hi = Instance.new("Highlight")
		hi.FillColor = Color3.fromRGB(255, 30, 30); hi.FillTransparency = 0.45; hi.OutlineTransparency = 1
		hi.DepthMode = Enum.HighlightDepthMode.Occluded; hi.Parent = look
		nHi += 1
	end
	table.insert(CORPSES, { look = look, list = list, rel = rel, cf = r.cf, t = 0, dir = (math.random() < 0.5) and 1 or -1, z = r.z, big = r.ty == "brute", hi = hi })
	while #CORPSES > 48 do
		local o = table.remove(CORPSES, 1)
		if o.hi then nHi -= 1 end
		o.look:Destroy()
	end
end

-- HEROLOOK (revamp "Heroes of the bastion", lots 3 and 5): what a hero wears over the game's model, read from the attributes the
-- server writes on his unit. MORPHLOOK (the King: "les capes et les chapeaux doivent etre comme notre systeme de tenue, pas des objets
-- pre-rajoutes; ils doivent correspondre a la morph actuelle avec des ameliorations visuelles dessus, en gardant le theme et la texture,
-- comme une morph evolutive"): every piece is drawn from its item's own cubes (NaranxiaCatalog look.cubes, in the model's pixels: the
-- head 8 px, the torso 12 px tall) and laid ON the class's body, never over it: a helm that would hide the head becomes its frame (crown,
-- back and cheeks, the face and the class's own helm left showing), horns, brims, crests and plumes sit on it; a cape hangs from the
-- shoulders. Colours are the hero's kingdom colours (Cos_colors, else the kingdom's azure) and the game's named metals, in flat
-- pixel colours like the class's own. Tier (veteran, champion) adds the rank's plume and gold shoulders the same way.
-- Moved with the body (the same BulkMoveTo), tipped over with it when he falls. Looks only: nothing here changes the fight.
local CATALOG
local function catalog()
	if CATALOG == nil then
		local cm = game:GetService("ReplicatedStorage"):FindFirstChild("NaranxiaCatalog")
		local ok, v = false, nil
		if cm then ok, v = pcall(require, cm) end
		CATALOG = (ok and type(v) == "table") and v or false
	end
	return CATALOG or nil
end
local NAMED = { iron = "#6b717c", gold = "#c9a227", leather = "#7a5a3a", wood = "#966e46", bone = "#e8e0c8", white = "#f0f4f8", black = "#1e1c22" }
local function hex(h, fb) local ok, c = pcall(Color3.fromHex, h) return ok and c or fb end
-- the hero's colours: primary, secondary, dark (the palette of his Cos_colors item, else the kingdom's azure)
local function palette(cols)
	local P, S = Color3.fromHex("3f6fd0"), Color3.fromHex("8ab4ff")
	local C = catalog()
	local it = C and C.ITEMS and C.ITEMS[cols]
	if it and it.look and it.look.primary then P, S = hex(it.look.primary, P), hex(it.look.secondary or "", S) end
	return { primary = P, secondary = S, dark = P:Lerp(Color3.new(0, 0, 0), 0.42) }
end
local function colOf(c, pal)
	if c == nil then return pal.primary end
	if pal[c] then return pal[c] end
	if NAMED[c] then return hex(NAMED[c], pal.primary) end
	if type(c) == "string" and string.sub(c, 1, 1) == "#" then return hex(c, pal.primary) end
	return pal.primary
end
-- the pixel grain: an 8 x 8 pattern of greys laid over each face, one game pixel a cell, tinted by the piece's colour
local GRAIN
local function grain()
	if GRAIN ~= nil then return GRAIN or nil end
	GRAIN = false
	local ok, img = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(8, 8) }) end)
	if ok and img then
		local b = buffer.create(8 * 8 * 4)
		local seed = 20261206
		for k = 0, 63 do
			seed = (seed * 1103515245 + 12345) % 2147483648
			local v = 200 + (seed // 65536) % 56
			buffer.writeu8(b, k * 4, v) buffer.writeu8(b, k * 4 + 1, v) buffer.writeu8(b, k * 4 + 2, v) buffer.writeu8(b, k * 4 + 3, 255)
		end
		pcall(function() img:WritePixelsBuffer(Vector2.zero, Vector2.new(8, 8), b) GRAIN = Content.fromObject(img) end)
	end
	return GRAIN or nil
end
local PIXGRAIN = false -- (the old grey grain: off)
-- OUTFITTEX (the King: "il faut que cela matche les textures de la tenue originelle"): a worn piece is made of its class's own cloth and
-- metal: each colour of the item is replaced by the nearest colour of the class's outfit (the server writes on every mesh of the model
-- the colours its faces wear, "rrggbb:n,..."), and its faces get the pixel pattern of that outfit: the outfit's shades of that colour
-- scattered one game pixel a cell, as many as its faces wear each (a picture 8 game pixels a side, each pixel 8 x 8 texels, so Roblox's
-- smoothing only softens the edges of a pixel, not the pixel)
local OUTPAL = {} -- a template's colours: { { c = Color3, n = faces } }
local function outfit(T)
	if OUTPAL[T] then return OUTPAL[T] end
	local byHex, list = {}, {}
	for _, me in ipairs(T.meshes) do
		local a = me.mp:GetAttribute("pal")
		if type(a) == "string" and not me.hidden then
			for hx, n in string.gmatch(a, "(%x+):(%d+)") do
				local e = byHex[hx]
				if not e then
					local ok, c = pcall(Color3.fromHex, hx)
					if ok then e = { c = c, n = 0 } byHex[hx] = e list[#list + 1] = e end
				end
				if e then e.n += tonumber(n) end
			end
		end
	end
	OUTPAL[T] = list
	return list
end
local function cdist(a, b)
	local dr, dg, db = a.R - b.R, a.G - b.G, a.B - b.B
	local d = math.sqrt(dr * dr * 0.3 + dg * dg * 0.59 + db * db * 0.11) + math.abs((a.R + a.G + a.B) - (b.R + b.G + b.B)) * 0.05
	-- a colour keeps its kind: a red crest is not the red of a face, a blue plume not a grey plate (hue and strength must agree)
	local ha, sa = a:ToHSV()
	local hb, sb = b:ToHSV()
	local dh = math.abs(ha - hb)
	dh = math.min(dh, 1 - dh)
	return d + dh * math.min(sa, sb) * 1.6 + math.abs(sa - sb) * 0.6
end
local TEXC = {} -- one picture per family of shades
-- the outfit's colour for a wanted one, and its family of shades (the outfit's colours near it, the most worn first)
local function fabric(want, list, near)
	local best, bd = nil, math.huge
	for _, e in ipairs(list) do
		local d = cdist(want, e.c)
		if d < bd then bd, best = d, e end
	end
	if not best or bd > (near or 0.33) then return want, nil end -- nothing of the kind in his outfit: the item's own
	local fam = {}
	for _, e in ipairs(list) do
		if cdist(best.c, e.c) < 0.11 then fam[#fam + 1] = e end
	end
	table.sort(fam, function(a, b) return a.n > b.n end)
	while #fam > 4 do table.remove(fam) end
	return best.c, fam
end
local function famTex(fam, base)
	local key = base:ToHex()
	for _, e in ipairs(fam or {}) do key ..= e.c:ToHex() end
	if TEXC[key] ~= nil then return TEXC[key] or nil end
	TEXC[key] = false
	local shades, tot = {}, 0
	if fam and #fam >= 2 then
		for _, e in ipairs(fam) do shades[#shades + 1] = { c = e.c, n = e.n } tot += e.n end
	else
		-- one colour only: the game's own pixel shading of it (the base most, a lighter and a darker pixel here and there)
		shades = { { c = base, n = 6 }, { c = base:Lerp(Color3.new(1, 1, 1), 0.1), n = 2 }, { c = base:Lerp(Color3.new(0, 0, 0), 0.14), n = 2 } }
		tot = 10
	end
	local ok, img = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(64, 64) }) end)
	if not (ok and img) then return nil end
	local b = buffer.create(64 * 64 * 4)
	local seed = #key * 7919
	for i = 1, #key do seed = (seed * 31 + string.byte(key, i)) % 2147483647 end
	for py = 0, 7 do
		for px = 0, 7 do
			seed = (seed * 1103515245 + 12345) % 2147483648
			local pick = (seed // 65536) % tot
			local c = shades[1].c
			for _, sh in ipairs(shades) do
				if pick < sh.n then c = sh.c break end
				pick -= sh.n
			end
			local r, g, bl = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
			for ty = 0, 7 do
				for tx = 0, 7 do
					local o = (((py * 8 + ty) * 64) + px * 8 + tx) * 4
					buffer.writeu8(b, o, r) buffer.writeu8(b, o + 1, g) buffer.writeu8(b, o + 2, bl) buffer.writeu8(b, o + 3, 255)
				end
			end
		end
	end
	local done = pcall(function() img:WritePixelsBuffer(Vector2.zero, Vector2.new(64, 64), b) TEXC[key] = Content.fromObject(img) end)
	if not done then return nil end
	return TEXC[key] or nil
end
local FACES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom }
local function dress(r)
	if r.acc then for _, a in ipairs(r.acc) do a.p:Destroy() end end
	r.acc = nil
	local m = r.m
	local tier = tonumber(m:GetAttribute("Tier")) or 0
	local helm, cape, cols = m:GetAttribute("Cos_helmet") or "", m:GetAttribute("Cos_cape") or "", m:GetAttribute("Cos_colors") or ""
	-- the default items (nothing worn: "helmet.none", "cape.none", the kingdom's own colours) draw nothing
	if helm:sub(-5) == ".none" then helm = "" end
	if cape:sub(-5) == ".none" then cape = "" end
	if cols:sub(-5) == ".none" then cols = "" end
	if tier < 2 and helm == "" and cape == "" then return end
	local head, torso = r.pm and r.pm.head, r.pm and r.pm.torso
	if not head or not torso then return end
	local pal = palette(cols)
	local tex = PIXGRAIN and grain() or nil
	local OUT = outfit(r.T)
	-- how near an outfit colour must be: the kingdom's colours and the metals take the outfit's own; a colour the item names itself (bone
	-- horns, a red crest, a skull's black eyes) stays itself unless the outfit wears almost the same
	local near = 0.33
	local ROLE = { primary = true, secondary = true, dark = true, iron = true, gold = true, leather = true, wood = true }
	-- one model pixel in studs (the game's 1 px = 5.5/12 voxel, 1 voxel = 0.05 tile, S studs a tile), and where the head's and the
	-- torso's own centres are from the centres of their meshes (a mesh holds the class's helm or armour too, so its box is not the body
	-- part's: the head's joint is the neck, its bottom; the torso's is at the feet, its bottom 12 px up at the hip; the mesh centre is c from it)
	local hpx = r.S * 0.05 * 5.5 / 12
	local tpx = hpx
	local CEN = {}
	for _, me in ipairs(r.T.meshes) do
		if me.name == "head" or me.name == "torso" then
			local c = me.c
			CEN[me.name] = CFrame.new(-c[1] * r.S, -c[2] * r.S + (me.name == "head" and 4 or 18) * hpx, c[3] * r.S)
		end
	end
	local acc = {}
	-- one piece: on = the body part it follows, size and centre in studs from that body part's own centre (+Z is his back)
	local function add(on, size, off, col, neon, px)
		off = (CEN[on == head and "head" or "torso"] or CFrame.identity) * off
		local p = Instance.new("Part")
		p.Name = "HeroLook"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		local ftex
		if not neon then
			local c, fam = fabric(col, OUT, near)
			col = c
			ftex = famTex(fam, c)
		end
		p.Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic; p.Color = col; p.Size = size
		p.CFrame = r.cf * off
		if ftex then
			for _, f in ipairs(FACES) do
				local t = Instance.new("Texture")
				t.Face = f
				pcall(function() t.ColorMapContent = ftex end)
				t.StudsPerTileU, t.StudsPerTileV = px * 8, px * 8
				t.Parent = p
			end
		elseif tex and not neon then
			for _, f in ipairs(FACES) do
				local t = Instance.new("Texture")
				t.Face = f
				pcall(function() t.ColorMapContent = tex end)
				t.StudsPerTileU, t.StudsPerTileV = px * 8, px * 8
				t.Color3 = col
				t.Parent = p
			end
		end
		p.Parent = r.look
		acc[#acc + 1] = { p = p, on = on, off = off }
	end
	-- the class's own helm and armour (the meshes' boxes, from the body part's centre): a worn piece sits on them, not inside them
	local hs, ts = head.Size, torso.Size
	local hm = CEN.head and CEN.head.Position or Vector3.zero
	local tm = CEN.torso and CEN.torso.Position or Vector3.zero
	local hTop = -hm.Y + hs.Y / 2 -- the top of the class's head and helm, from the head's centre
	local tBack = -tm.Z + ts.Z / 2 -- the back of his armour, from the torso's centre (+Z is his back)
	local shell = false
	local function lift() return math.max(0, hTop - 4 * hpx) + (shell and 1.2 * hpx or 0) end
	-- a cube of the item, in model pixels (x right, y up, z forward; on the back, z out from the back)
	local function cube(cd)
		local sz, at = cd.size or { 1, 1, 1 }, cd.at or { 0, 0, 0 }
		local col, neon = colOf(cd.col, pal), cd.mat == "neon"
		near = (cd.col == nil or ROLE[cd.col]) and 0.33 or 0.12
		if cd.part == "head" then
			local px = hpx
			if sz[1] >= 8.5 and sz[2] >= 7.5 and sz[3] >= 8.5 then
				-- a whole helm: only its frame laid over the class's head and helm, which stay seen (a crown plate, the back, cheek guards)
				local sx, sz3 = math.max(sz[1] * px, hs.X + px * 0.6), math.max(sz[3] * px, hs.Z + px * 0.6)
				local cx, cz = -hm.X, -hm.Z
				local top = hTop
				local low = math.min(-4 * px, -hm.Y - hs.Y / 2) + px * 1.5 -- down to the jaw
				add(head, Vector3.new(sx, px * 1.6, sz3), CFrame.new(cx, top + px * 0.5, cz), col, neon, px)
				add(head, Vector3.new(sx - px * 0.4, top - low, px), CFrame.new(cx, (top + low) / 2, cz + sz3 / 2 - px / 2), col, neon, px)
				for _, sd in ipairs({ -1, 1 }) do
					add(head, Vector3.new(px, (top - low) * 0.8, sz3 * 0.6), CFrame.new(cx + sd * (sx / 2 - px / 2), top - (top - low) * 0.4, cz + sz3 * 0.2), col, neon, px)
				end
				-- a darker rim round the crown plate, the line where the class's helm meets the new one
				add(head, Vector3.new(sx + px * 0.2, px * 0.5, sz3 + px * 0.2), CFrame.new(cx, top - px * 0.3, cz), col:Lerp(Color3.new(0, 0, 0), 0.35), false, px)
				shell = true
			else
				local y = at[2] * px
				if at[2] >= 2.5 then y += lift() end -- what stands on the helm (horns, brims, crests) rises with the class's helm
				local x = at[1] * px
				if math.abs(at[1]) >= 4 then x += (at[1] > 0 and 1 or -1) * math.max(0, hs.X / 2 - 4 * px) end
				local w, d = sz[1] * px, sz[3] * px
				if sz[1] >= 8.5 then w = math.max(w, hs.X + px * 1.2) end -- a brim reaches past the class's helm
				if sz[3] >= 8.5 then d = math.max(d, hs.Z + px * 1.2) end
				add(head, Vector3.new(w, sz[2] * px, d), CFrame.new(x, y, -at[3] * px), col, neon, px)
			end
		elseif cd.part == "back" then
			local z = math.max(at[3] * tpx, tBack + tpx * 0.55)
			local w = math.max(sz[1] * tpx, math.min(ts.X - tpx, 12 * tpx))
			add(torso, Vector3.new(w, sz[2] * tpx, sz[3] * tpx), CFrame.new(at[1] * tpx, at[2] * tpx, z) * CFrame.Angles(math.rad(-6), 0, 0), col, neon, tpx)
		elseif cd.part == "body" then
			local w, d = math.max(sz[1] * tpx, ts.X + tpx * 0.4), math.max(sz[3] * tpx, ts.Z + tpx * 0.4)
			add(torso, Vector3.new(w, sz[2] * tpx, d), CFrame.new(at[1] * tpx - tm.X, at[2] * tpx, -at[3] * tpx - tm.Z), col, neon, tpx)
		end
	end
	local C = catalog()
	for _, id in ipairs({ helm, cape }) do
		local it = id ~= "" and C and C.ITEMS and C.ITEMS[id]
		if it and it.look and type(it.look.cubes) == "table" then
			for _, cd in ipairs(it.look.cubes) do pcall(cube, cd) end
		end
	end
	near = 0.33
	-- the rank: a plume over the helm (the hero's colour, then gold for a champion) and, for a champion, gold shoulders on his own armour
	if tier >= 2 then
		local ph = (tier >= 3) and 6 or 4
		local top = math.max(hTop, 4 * hpx) + ((helm ~= "") and 1.8 or 0.4) * hpx
		add(head, Vector3.new(1 * hpx, ph * hpx, 5 * hpx), CFrame.new(0, top + ph / 2 * hpx, 0.5 * hpx), (tier >= 3) and colOf("gold", pal) or pal.primary, false, hpx)
	end
	if tier >= 3 then
		for _, sx in ipairs({ -1, 1 }) do
			add(torso, Vector3.new(4.4 * tpx, 1.6 * tpx, 5 * tpx), CFrame.new(sx * 5.4 * tpx, 5.4 * tpx, 0), colOf("gold", pal), false, tpx)
		end
	end
	if #acc > 0 then r.acc = acc end
end

local function rig(m)
	if rigs[m] or not m:IsA("Model") or not m.Parent then return end
	local t = m:GetAttribute("Type")
	if not t then return end
	local T = template(t)
	if not m.Parent then return end
	if not T then if T == nil then task.delay(3, rig, m) end return end
	-- one tile = 4 studs; the game draws every unit at sc x UNITK (1.75), a touch of size per man (u.sv)
	local S = 4 * (T.sc or 1.35) * 1.75 * (0.95 + math.random() * 0.1)
	local look = Instance.new("Model")
	look.Name = t
	local r = { m = m, look = look, T = T, S = S, cf = m:GetPivot(), last = m:GetPivot().Position, ty = t, atkT = 0, hurtT = 0, hp = m:GetAttribute("HP") or 0 }
	local pm = {}
	for _, me in ipairs(T.meshes) do
		local p = me.mp:Clone()
		p.Size = me.size * S
		p.Name = me.name
		p.Transparency = me.hidden and 1 or 0
		if not SHADOW then p.CastShadow = false end
		p.Parent = look
		pm[me.name] = p
	end
	r.R = Pose.rig(T.meshes, S, pm, T.hip, tonumber(m:GetAttribute("Id")) or math.random(1, 999999), t == "king")
	r.pm = pm
	dress(r) -- HEROLOOK
	-- the server's own boxes are hidden here
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 elseif p:IsA("Decal") then p.Transparency = 1 end
	end
	-- what the server tells: a blow (Atk counter), a hit (HP down), walking, the peasant's job, work and load
	local function read()
		r.z = m:GetAttribute("Team") == "zombie"
		r.mine = m:GetAttribute("Team") == "player"
		r.boss = m:GetAttribute("Boss") == true
		r.wA = m:GetAttribute("W")
		r.job = m:GetAttribute("Job")
		r.work = m:GetAttribute("Work") == true
		r.carry = (m:GetAttribute("Carry") or "") ~= ""
	end
	read()
	m.AttributeChanged:Connect(function(a)
		if a == "Atk" then r.atkT = Pose.ATKT
		elseif a == "HP" then
			local hp = m:GetAttribute("HP") or 0
			if hp < r.hp then r.hurtT = Pose.HURT end
			r.hp = hp
		elseif a == "Tier" or string.sub(a, 1, 4) == "Cos_" then dress(r) -- HEROLOOK
		else read() end
	end)
	look.Parent = VIS
	rigs[m] = r
	nRigs += 1
	m.AncestryChanged:Connect(function()
		if m:IsDescendantOf(workspace) or rigs[m] ~= r then return end
		rigs[m] = nil
		nRigs -= 1
		if r.hp <= 0 and not r.hidden then corpse(r) else look:Destroy() end
	end)
end

-- after a beaten wave the men cheer for 3 s (waves.js cheer())
local cheerT, lastPhase = 0, State:GetAttribute("Phase")
State:GetAttributeChangedSignal("Phase"):Connect(function()
	local ph = State:GetAttribute("Phase")
	if lastPhase == "wave" and ph == "rest" then cheerT = 3 end
	lastPhase = ph
end)
-- barracks of the player for the drills, refreshed every 2 s
local BAR, barT = {}, 0
local function barracks()
	table.clear(BAR)
	if not Structs then return end
	for _, s in ipairs(Structs:GetChildren()) do
		if s:GetAttribute("Type") == "barracks" and (s:GetAttribute("Built") or 0) >= 1 and (s:GetAttribute("HP") or 0) > 0 then BAR[#BAR + 1] = s:GetPivot().Position end
	end
end
local KINGS = {}
local IN = { dt = 0, clock = 0, ty = "", z = false, wl = false, atk = 0, hurt = 0, job = nil, work = false, carry = false, ttl = false, mine = false, cheer = false, kingBy = false, drill = false, calm = false, boss = false }

local frameN = 0
local parts, cfs = {}, {}
RunS.RenderStepped:Connect(function(dt0)
	frameN += 1
	if UNET then UNET.ensure() end
	local clock = os.clock()
	local posed, posedNear = 0, 0
	-- the shadows of a great crowd go (and come back when it thins), looked at every two seconds
	shT -= dt0
	if shT <= 0 then
		shT = 2
		local mx = tonumber(workspace:GetAttribute("UnitShadowMax")) or 300
		local want = SHADOW
		if nRigs > mx then want = false elseif nRigs < mx * 0.75 then want = true end
		if want ~= SHADOW then
			SHADOW = want
			for _, r in pairs(rigs) do for _, p in pairs(r.pm) do p.CastShadow = want end end
		end
	end
	local camPos = workspace.CurrentCamera.CFrame.Position
	table.clear(parts) table.clear(cfs)
	cheerT = math.max(0, cheerT - dt0)
	barT -= dt0
	if barT <= 0 then barT = 2; barracks() end
	local calm = lp:GetAttribute("ReduceMotion") == true
	local peace = (State:GetAttribute("Zombies") or 0) == 0
	-- the Kings walking this frame, for the salute
	table.clear(KINGS)
	for _, r in pairs(rigs) do if r.ty == "king" and r.mine and r.wl then KINGS[#KINGS + 1] = r.cf.Position end end
	local camLook = workspace.CurrentCamera.CFrame.LookVector
	-- OFFSCREEN: the cosine of the screen's half diagonal + 10 degrees
	local vs = workspace.CurrentCamera.ViewportSize
	local offC = math.cos(math.min(3, math.atan(math.tan(math.rad(workspace.CurrentCamera.FieldOfView) / 2) * math.sqrt(1 + (vs.X / math.max(1, vs.Y)) ^ 2)) + 0.17))
	for m, r in pairs(rigs) do
		local dt = dt0
		local piv = m:GetPivot()
		local rel = piv.Position - camPos
		local d = rel.Magnitude
		local far = d > 420
		if far ~= r.hidden then r.hidden = far; r.look.Parent = far and nil or VIS end
		r.atkT -= dt0; r.hurtT -= dt0
		if far then continue end
		-- units beyond 170 studs are posed every fourth frame
		if not r.slot then r.slot = math.random(0, 7) end
		-- BEHIND: men well behind the camera (over 107 degrees off the view, beyond 40 studs) are posed like the middle distance
		-- OFFSCREEN / FAR: out of the view like the middle distance; beyond 300 studs every eighth frame
		local mid = d > NEARR or (d > 40 and rel:Dot(camLook) < offC * d)
		local every = (d > 300) and 8 or 4
		if mid and (frameN + r.slot) % every ~= 0 then continue end
		if mid then dt *= every end
		posed += 1
		if not mid then posedNear += 1 end
		local jump = (piv.Position - r.cf.Position).Magnitude
		-- (a box eased from the packets is already smooth: the body follows it closer)
		if jump > 24 then r.cf = piv else r.cf = r.cf:Lerp(piv, 1 - math.exp(-dt * ((UNET and UNET.isLive(m)) and 22 or 10))) end
		local bp = r.cf.Position
		local v = (Vector3.new(bp.X, 0, bp.Z) - Vector3.new(r.last.X, 0, r.last.Z)).Magnitude / math.max(dt, 1e-3)
		r.last = bp
		-- walking: the server's W flag (u.walk), or the ground speed when the server does not send it
		if r.wA ~= nil then r.wl = r.wA else r.wl = v > 0.6 end
		IN.dt, IN.clock, IN.ty, IN.z, IN.wl, IN.atk, IN.hurt = dt, clock, r.ty, r.z, r.wl, r.atkT, r.hurtT
		IN.job, IN.work, IN.carry, IN.mine, IN.boss, IN.calm = r.job, r.work, r.carry, r.mine, r.boss, calm
		IN.cheer = cheerT > 0
		local kb, dr = false, false
		if r.mine and not r.wl and r.atkT <= 0 then
			for _, kp in ipairs(KINGS) do if math.abs(kp.X - bp.X) < 12 and math.abs(kp.Z - bp.Z) < 12 then kb = true break end end
			if peace and not kb then
				for _, b in ipairs(BAR) do if math.abs(b.X - bp.X) < 56 and math.abs(b.Z - bp.Z) < 56 then dr = true break end end
			end
		end
		IN.kingBy, IN.drill = kb, dr
		Pose.solve(r.R, IN)
		-- the stroke of work throws a puff before the man (18 px of the game = 1.8 studs)
		if r.R.st.fx and d < 170 then
			puff(bp + r.cf.LookVector * 1.8 + Vector3.new(0, 1, 0), Pose.CHOPC[r.job] or Color3.fromRGB(204, 204, 204), 3, 0.6, 0.5, 4, -6)
		end
		local n0 = #parts
		Pose.place(r.R, r.cf, parts, cfs)
		if r.acc then
			-- HEROLOOK: what the hero wears follows his head and his torso (their place of this frame), upright like the unit
			local n1, rot = #parts, r.cf.Rotation
			for _, a in ipairs(r.acc) do
				local at = a.on.Position
				for i = n0 + 1, n1 do if parts[i] == a.on then at = cfs[i].Position break end end
				parts[#parts + 1] = a.p; cfs[#cfs + 1] = CFrame.new(at) * rot * a.off
			end
		end
	end
	-- the dead tip over, then vanish in a poof
	for i = #CORPSES, 1, -1 do
		local c = CORPSES[i]
		c.t += dt0
		local p = math.min(1, c.t / 0.5)
		local e = p * p * (3 - 2 * p)
		local base = c.cf * CFrame.Angles(0, 0, c.dir * 1.5708 * e)
		for j, pt in ipairs(c.list) do parts[#parts + 1] = pt; cfs[#cfs + 1] = base * c.rel[j] end
		if c.t > 1.0 then
			local pos = c.cf.Position + Vector3.new(0, 1.4, 0)
			puff(pos, Color3.fromRGB(239, 239, 239), c.big and 16 or 9, 0.85, c.big and 0.8 or 0.52, 6, 2.8)
			puff(pos, Color3.fromRGB(189, 189, 189), c.big and 8 or 4, 0.7, 0.4, 4, 2)
			if c.z then
				puff(pos, Color3.fromRGB(184, 240, 64), 2, 1.4, 0.32, 9.6, -13.6)
				puff(pos, Color3.fromRGB(240, 255, 96), 1, 1.4, 0.28, 10.4, -13.6)
			end
			if c.hi then nHi -= 1 end
			c.look:Destroy()
			table.remove(CORPSES, i)
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	-- the radius of the bodies posed every frame follows the load
	local budget = tonumber(workspace:GetAttribute("UnitPoseBudget")) or 150
	if posedNear > budget then NEARR = math.max(48, NEARR * 0.96) elseif posedNear < budget * 0.7 and NEARR < 170 then NEARR = math.min(170, NEARR * 1.03) end
	if UNET then UNET.posedF, UNET.partsF, UNET.rigs = posed, #parts, nRigs end
end)

local function watch(m)
	if m:IsA("Model") and m:GetAttribute("Type") and m.Parent == Units then task.spawn(rig, m) end
end
for _, m in ipairs(Units:GetChildren()) do watch(m) end
Units.ChildAdded:Connect(function(m) task.wait(0.05) watch(m) end)
