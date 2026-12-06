--!nocheck
-- NaranxiaHeroLook: what a hero wears over his class's model, shared by the units of the game (NaranxiaUnitMesh) and the hero of the
-- title's hall (NaranxiaTitleScene). Looks only.
local AS = game:GetService("AssetService")
local M = {}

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
-- r: the man drawn (T = his template, S = his scale, pm = his pieces by name, cf = where he stands, look = the model his pieces are in);
-- at: what he wears (Tier, Cos_helmet, Cos_cape, Cos_colors). Returns the pieces made, { p, on = the body part followed, off }, or nil.
function M.dress(r, at)
	local tier = tonumber(at.Tier) or 0
	local helm, cape, cols = at.Cos_helmet or "", at.Cos_cape or "", at.Cos_colors or ""
	-- the default items (nothing worn: "helmet.none", "cape.none", the kingdom's own colours) draw nothing
	if helm:sub(-5) == ".none" then helm = "" end
	if cape:sub(-5) == ".none" then cape = "" end
	if cols:sub(-5) == ".none" then cols = "" end
	if tier < 2 and helm == "" and cape == "" then return nil end
	local head, torso = r.pm and r.pm.head, r.pm and r.pm.torso
	if not head or not torso then return nil end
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
			local cx, cy, cz
			if typeof(c) == "Vector3" then cx, cy, cz = c.X, c.Y, c.Z else cx, cy, cz = c[1], c[2], c[3] end
			CEN[me.name] = CFrame.new(-cx * r.S, -cy * r.S + (me.name == "head" and 4 or 18) * hpx, cz * r.S)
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
	return (#acc > 0) and acc or nil
end

return M
