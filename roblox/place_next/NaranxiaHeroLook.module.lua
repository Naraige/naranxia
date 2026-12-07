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
-- pixel colours like the class's own.
-- Moved with the body (the same BulkMoveTo), tipped over with it when he falls. Looks only: nothing here changes the fight.
--
-- CAPEFIT (the King: "assure toi que toutes les classes soient faites comme les models en texture originale du jeu; pareil pour les
-- decorations d'armure, elles doivent etre discretes et respecter la texture et le model; les capes sont differentes du jeu originel,
-- respecte le style de texture et model; rends le tout le plus soigne et professionnel possible"):
--  * capes are the game's Minecraft cape (rendering/models/unit-accessories.js pxCapes, units.js captain / guard / king): one pixel
--    thick, hung from the shoulders (23.6 px, the game's 10.8 voxels) tipped back 0.1 rad like the game's cape at rest, painted pixel
--    by pixel: folds every third column in the kingdom colour's shades (teamPal: x0.62, x0.82, the colour, +28 % light), a darker
--    collar row, a darker hem row, darker edge columns, a gold or second-colour hem row where the item has one, ermine with black
--    spots on the royal mantle (the King's own cape), a speckled pelt on the fur. A ragged cape is cut along its pixels (one opaque
--    panel per run of columns of the same length), never a loose block. The class's own cape mesh (captain, guard, king, bannerman)
--    is hidden while a cape is worn: one cloth, never two in the same place.
--  * every piece is textured one game pixel a texel cell (8 x 8 texels, so Roblox's smoothing never blurs a pixel), with the class's
--    outfit shades (OUTFITTEX) as the speckle of metals, on SmoothPlastic like the class's own meshes: nothing glossy or smooth.
--  * CLASSFIT: where each class's head, helm, brim, crest and back really are (measured from the game's own meshes, roblox/data/
--    units5.json): a helm is the Minecraft armour layer 0.6 px outside the class's helm (cap, cheek guards, nape), stops under a brim,
--    covers a hat's crown, keeps clear of the captain's wings and the King's crown; a cape hangs behind the class's quiver, pack or
--    pauldrons, never through them.
--  * RANKTRIM: the rank (veteran, champion) is shown by small pixel accents laid on the torso's front between the arms (a buckle, collar
--    studs or a thin gold collar row, 0.03 stud off the surface), a small plume only on a class without a crest, and a gold rim row on
--    a worn helm: no more blocks on the shoulders (they cut through the arms).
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
-- OUTFITTEX (the King: "il faut que cela matche les textures de la tenue originelle"): a worn piece is made of its class's own cloth and
-- metal: each colour of the item is replaced by the nearest colour of the class's outfit (the server writes on every mesh of the model
-- the colours its faces wear, "rrggbb:n,..."), and the outfit's shades of that colour are its pixel speckle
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
	local out = {}
	for i, e in ipairs(fam) do out[i] = e.c end
	return best.c, out
end

-- PIXFIT: shades of a colour (the game's teamPal / shadeHex) and pictures drawn one game pixel a cell of 8 x 8 texels
local WHITE = Color3.new(1, 1, 1)
local function dk(c, k) return Color3.new(c.R * k, c.G * k, c.B * k) end
local function lt(c, k) return c:Lerp(WHITE, k) end
-- a fixed pixel noise (the same pixels on every machine and every frame)
local function hsh(u, v, s)
	local h = (u * 7919 + v * 104729 + s * 31 + 12345) % 2147483647
	h = (h * 48271) % 2147483647
	h = (h * 48271) % 2147483647
	return h % 100
end
local PIC = {} -- key -> Content (false: could not be made)
local function picture(key, W, H, fn)
	local v = PIC[key]
	if v ~= nil then return v or nil end
	PIC[key] = false
	if W < 1 or H < 1 or W > 120 or H > 120 then return nil end
	local ok, img = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(W * 8, H * 8) }) end)
	if not (ok and img) then return nil end
	local stride = W * 8
	local b = buffer.create(stride * H * 8 * 4)
	for py = 0, H - 1 do
		for pxi = 0, W - 1 do
			local c = fn(pxi, py)
			local cr = math.clamp(math.floor(c.R * 255 + 0.5), 0, 255)
			local cg = math.clamp(math.floor(c.G * 255 + 0.5), 0, 255)
			local cb = math.clamp(math.floor(c.B * 255 + 0.5), 0, 255)
			for ty = 0, 7 do
				local o = ((py * 8 + ty) * stride + pxi * 8) * 4
				for _ = 0, 7 do
					buffer.writeu8(b, o, cr) buffer.writeu8(b, o + 1, cg) buffer.writeu8(b, o + 2, cb) buffer.writeu8(b, o + 3, 255)
					o += 4
				end
			end
		end
	end
	local done = pcall(function() img:WritePixelsBuffer(Vector2.zero, Vector2.new(stride, H * 8), b) PIC[key] = Content.fromObject(img) end)
	if not done then return nil end
	return PIC[key] or nil
end
local NF, NB, NL, NR, NT, NBO = Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top, Enum.NormalId.Bottom
local FACES = { NF, NB, NL, NR, NT, NBO }
local ERS = Color3.fromHex("141418") -- the ermine's black spots (units.js king cape, ERS)
-- one face's picture of a piece. sk = { kind, c, fam, seed, stripes = { { y0, y1, Color3 } } (rows in the model's y), marks = { { x0, x1,
-- Color3 } } (pixels of the front face's lowest row) }. Every kind follows the game's pixel manner: a flat colour, a lighter top row and a
-- darker foot row on metal, folds on cloth, a few shaded pixels from the outfit's own shades.
local function paint(sk, face, W, H, yTop, ypp, half)
	local side = face ~= NT and face ~= NBO
	local c, fam, kind, seed = sk.c, sk.fam, sk.kind, sk.seed or 7
	local key = kind .. (side and "s" or "t") .. W .. "x" .. H .. c:ToHex() .. seed
	if fam then for _, f in ipairs(fam) do key ..= f:ToHex() end end
	local rows, marks = {}, nil
	if side and sk.stripes then
		for v = 0, H - 1 do
			local y = yTop - (v + 0.5) * ypp
			for _, s in ipairs(sk.stripes) do
				if y >= s[1] and y <= s[2] then rows[v] = s[3] end
			end
			if rows[v] then key ..= "r" .. v .. rows[v]:ToHex() end
		end
	end
	if face == NF and sk.marks then
		marks = {}
		local xpp = (2 * half) / W
		for u = 0, W - 1 do
			local x = -half + (u + 0.5) * xpp
			for _, m in ipairs(sk.marks) do
				if x >= m[1] and x <= m[2] then marks[u] = m[3] end
			end
			if marks[u] then key ..= "m" .. u .. marks[u]:ToHex() end
		end
	end
	local function spk(u, v, base)
		local h = hsh(u, v, seed)
		if h < 12 then
			if fam and #fam >= 2 then return fam[2 + (h % (#fam - 1))] end
			return dk(base, 0.86)
		end
		if h > 91 then return lt(base, 0.1) end
		return base
	end
	return picture(key, W, H, function(u, v)
		if marks and marks[u] and v == H - 1 then return marks[u] end
		local s = rows[v]
		if s then
			if u % 4 == 1 then return lt(s, 0.16) end
			if u % 4 == 3 then return dk(s, 0.82) end
			return s
		end
		local tall = side and H >= 2
		if kind == "metal" then
			if tall and v == 0 then return lt(c, 0.14) end
			if tall and v == H - 1 then return dk(c, 0.7) end
			return spk(u, v, c)
		elseif kind == "cloth" then
			if tall and v == H - 1 then return dk(c, 0.62) end
			local f = u % 3
			if f == 1 then return dk(c, 0.84) end
			if f == 2 and side then return lt(c, 0.1) end
			return c
		elseif kind == "feather" then
			if tall and v == 0 then return lt(c, 0.22) end
			if tall and v == H - 1 then return dk(c, 0.7) end
			return ((u + v) % 2 == 0) and dk(c, 0.9) or c
		elseif kind == "fur" then
			if tall and v == H - 1 then return dk(c, 0.72) end
			local h = hsh(u, v, seed)
			if h < 30 then return dk(c, 0.82) end
			if h > 80 then return lt(c, 0.12) end
			return c
		elseif kind == "ermine" then
			if side and v == H - 1 and u % 3 == 1 then return ERS end
			return c
		elseif kind == "trim" then
			if W >= 3 and (u == 0 or u == W - 1) then return dk(c, 0.72) end
			if u % 3 == 1 then return lt(c, 0.22) end
			return c
		end
		-- bone and every other named colour: the base, a darker foot row, a few shaded pixels
		if tall and v == H - 1 then return dk(c, 0.78) end
		return spk(u, v, c)
	end)
end
local function tex(p, face, img, w, h)
	if not img then return end
	local t = Instance.new("Texture")
	t.Face = face
	pcall(function() t.ColorMapContent = img end)
	t.StudsPerTileU, t.StudsPerTileV = w, h
	t.Parent = p
end

-- CLASSFIT: each class's head and torso in the model's pixels, measured from the game's meshes (roblox/data/units5.json; y from the
-- neck for the head, from the feet for the torso; distances front / back from the body's axis):
--   hw, hb, hf  the class's head with its helm: half width, back, front (the skull, without brims, crests or wings)
--   top         the top of the class's helm or hat; cap = "full" (a worn helm's crown plate over it from capLo), "crown" (a hat: the crown
--               plate covers the hat's crown, crownHw, from capLo), false (wings or a crown: no plate); wallTop = top of the cheeks / nape
--   brim        { from, to, half width } of the class's brim; crest = the class wears a crest, plume, wings or crown up to decoTop
--   noBack      the hood's tail hangs down the back (no nape); noSide: wings or a crown at the sides (no horns)
--   back        where a cape's inner face hangs: behind the back, the quiver or pack, and the pauldrons (the arms' back face)
--   armIn       the inner face of the arms (trims on the torso's front stay between them); belt / collar = { half width, front } of the
--               torso at the belt (12-13 px) and at the collar (23-24 px)
local FIT = {
	peasant = { hw = 4.0, hb = 4.0, hf = 4.0, top = 10.4, cap = "crown", capLo = 9.0, crownHw = 4.2, wallTop = 6.9, brim = { 7, 9, 6.5 }, back = 5.9, armIn = 3.75, belt = { 4.0, 2.3 }, collar = { 4.0, 2.3 } },
	archer = { hw = 4.5, hb = 4.5, hf = 4.5, top = 8.5, cap = "full", capLo = 8.05, wallTop = 8.35, noBack = true, back = 5.4, armIn = 3.75, belt = { 4.2, 2.2 }, collar = { 5.4, 3.0 } },
	knight = { hw = 4.5, hb = 4.5, hf = 4.5, top = 9.0, cap = "full", capLo = 8.3, wallTop = 8.6, crest = true, decoTop = 10.35, back = 3.6, armIn = 2.7, belt = { 4.7, 2.8 }, collar = { 4.2, 2.3 } },
	captain = { hw = 4.5, hb = 4.5, hf = 4.5, top = 9.0, cap = false, wallTop = 2.9, crest = true, decoTop = 10.3, noSide = true, back = 3.6, armIn = 2.7, belt = { 4.2, 2.3 }, collar = { 4.2, 2.3 } },
	bannerman = { hw = 4.0, hb = 4.0, hf = 4.0, top = 8.5, cap = "crown", capLo = 7.0, crownHw = 4.5, wallTop = 4.9, brim = { 5, 7, 6.0 }, back = 2.65, armIn = 3.75, belt = { 5.6, 2.3 }, collar = { 5.4, 3.0 } },
	guard = { hw = 4.5, hb = 5.4, hf = 4.5, top = 9.0, cap = "full", capLo = 8.3, wallTop = 8.6, crest = true, decoTop = 11.95, back = 3.6, armIn = 2.7, belt = { 4.7, 2.8 }, collar = { 4.2, 2.3 } },
	king = { hw = 4.5, hb = 4.5, hf = 4.5, top = 12.7, cap = false, wallTop = 7.9, crest = true, decoTop = 12.75, noSide = true, back = 3.4, armIn = 2.9, belt = { 4.7, 2.8 }, collar = { 4.3, 2.6 } },
	spearman = { hw = 4.0, hb = 4.0, hf = 4.0, top = 9.3, cap = "crown", capLo = 7.0, crownHw = 4.5, wallTop = 4.9, brim = { 5, 7, 6.5 }, back = 3.8, armIn = 4.0, belt = { 4.2, 2.3 }, collar = { 4.8, 2.8 } },
	scout = { hw = 4.5, hb = 4.5, hf = 5.4, top = 8.5, cap = "full", capLo = 7.8, wallTop = 8.1, back = 7.3, armIn = 3.75, belt = { 5.2, 2.2 }, collar = { 4.3, 2.2 } },
	engineer = { hw = 4.5, hb = 4.5, hf = 5.6, top = 10.2, cap = "crown", capLo = 9.0, crownHw = 4.0, wallTop = 9.15, back = 5.1, armIn = 3.75, belt = { 5.1, 3.3 }, collar = { 4.3, 2.3 } },
}
local CAPE_TOP, CAPE_TILT = 23.6, -0.1 -- the game's cape hinge (10.8 voxels) and its swing at rest (unit-animation st.cape 0.1 rad)

-- r: the man drawn (T = his template, S = his scale, pm = his pieces by name, cf = where he stands, look = the model his pieces are in);
-- at: what he wears (Tier, Cos_helmet, Cos_cape, Cos_colors). Returns the pieces made, { p, on = the body part followed, off }, or nil.
function M.dress(r, at)
	local tier = tonumber(at.Tier) or 0
	local helm, cape, cols = at.Cos_helmet or "", at.Cos_cape or "", at.Cos_colors or ""
	-- the default items (nothing worn: "helmet.none", "cape.none", the kingdom's own colours) draw nothing
	if helm:sub(-5) == ".none" then helm = "" end
	if cape:sub(-5) == ".none" then cape = "" end
	if cols:sub(-5) == ".none" then cols = "" end
	local pm = r.pm or {}
	-- CAPEFIT: a piece of the class's own model shown or hidden (one hidden by its template stays hidden)
	local function show(name, on)
		local p = pm[name]
		if not p then return end
		for _, me in ipairs(r.T.meshes) do
			if me.name == name then
				if me.hidden then return end
				break
			end
		end
		p.Transparency = on and 0 or 1
	end
	local C = catalog()
	local function itemOf(id)
		local it = id ~= "" and C and C.ITEMS and C.ITEMS[id]
		if it and it.look and type(it.look.cubes) == "table" then return it.look.cubes, it.look end
		return {}, {}
	end
	local hC = itemOf(helm)
	local cC, cLook = itemOf(cape)
	-- the helm's cubes by what they are: the helm itself (a shell round the head), a brim, a band, and what stands on it
	local shell, brimC, bands, decos = nil, nil, {}, {}
	for _, cd in ipairs(hC) do
		if cd.part == "head" then
			local s = cd.size or { 1, 1, 1 }
			if s[1] >= 8.5 and s[3] >= 8.5 and s[2] >= 4 then
				shell = shell or cd
			elseif s[1] >= 9.5 and s[3] >= 9.5 and s[2] <= 1.5 then
				brimC = brimC or cd
			elseif s[1] >= 6.5 and s[3] >= 6.5 and s[2] <= 1.5 then
				bands[#bands + 1] = cd
			else
				decos[#decos + 1] = cd
			end
		end
	end
	local function upper(cd) return (cd.at or { 0, 0, 0 })[2] >= 2.5 end
	local function thin(cd)
		local s = cd.size or { 1, 1, 1 }
		return math.min(s[1], s[3]) <= 2.5 and s[2] >= 2
	end
	local ownPlume = false
	for _, cd in ipairs(decos) do
		if upper(cd) and thin(cd) and math.abs((cd.at or { 0, 0, 0 })[1]) < 2 then ownPlume = true end
	end
	local backC = {}
	for _, cd in ipairs(cC) do
		if cd.part == "back" then backC[#backC + 1] = cd end
	end
	-- CAPEFIT: one cloth on the back: the class's cape (and the King's second panel) give way to the cape worn; its plume to a worn plume
	show("cape", #backC == 0)
	show("cape2", #backC == 0)
	show("plume", not ownPlume)
	if tier < 2 and #hC == 0 and #cC == 0 then return nil end
	local head, torso = pm.head, pm.torso
	if not head or not torso then return nil end
	local pal = palette(cols)
	local OUT = outfit(r.T)
	-- one model pixel in studs (the game's 1 px = 5.5/12 voxel, 1 voxel = 0.05 tile, S studs a tile), and where the head's and the
	-- torso's own centres are from the centres of their meshes (a mesh holds the class's helm or armour too, so its box is not the body
	-- part's: the head's joint is the neck, its bottom; the torso's is at the feet, its bottom 12 px up at the hip; the mesh centre is c from it)
	local px = r.S * 0.05 * 5.5 / 12
	local CEN = {}
	for _, me in ipairs(r.T.meshes) do
		if me.name == "head" or me.name == "torso" then
			local c = me.c
			local cx, cy, cz
			if typeof(c) == "Vector3" then cx, cy, cz = c.X, c.Y, c.Z else cx, cy, cz = c[1], c[2], c[3] end
			CEN[me.name] = CFrame.new(-cx * r.S, -cy * r.S + (me.name == "head" and 4 or 18) * px, cz * r.S)
		end
	end
	-- CLASSFIT: the class's measures (a type the table does not know: read from the boxes of its head and torso meshes)
	local ty = r.ty or (r.look and r.look.Name) or ""
	local F = FIT[ty]
	if not F then
		local hm = CEN.head and CEN.head.Position or Vector3.zero
		local tm = CEN.torso and CEN.torso.Position or Vector3.zero
		local hw = math.min(5, head.Size.X / 2 / px)
		local top = (-hm.Y + head.Size.Y / 2) / px + 4
		local tBack = (-tm.Z + torso.Size.Z / 2) / px
		F = { hw = hw, hb = hw, hf = hw, top = top, cap = "full", capLo = top - 0.7, wallTop = top - 0.4, back = math.max(2.6, tBack + 0.3), armIn = 3.75, belt = { 4.2, 2.4 }, collar = { 4.2, 2.4 } }
	end
	-- the frames pieces are laid in: x right, y up from the neck (head) or the feet (torso), b towards his back (+Z), in model pixels
	local NECK = (CEN.head or CFrame.identity) * CFrame.new(0, -4 * px, 0)
	local FEET = (CEN.torso or CFrame.identity) * CFrame.new(0, -18 * px, 0)
	local function tone(col)
		local c = colOf(col, pal)
		-- the kingdom's colours are the hero's own choice (the game's thp / ths / thd): drawn as they are; metals and named colours
		-- take the class's outfit's own shade when it wears one of the kind
		if col == nil or col == "primary" or col == "secondary" or col == "dark" then return c, nil end
		return fabric(c, OUT, (col == "iron" or col == "gold" or col == "leather" or col == "wood") and 0.33 or 0.12)
	end
	local function skin(col, kind)
		local c, fam = tone(col)
		return { kind = kind, c = c, fam = fam, seed = #tostring(col or "p") * 13 + 5 }
	end
	local function kindOf(cd, feather)
		local col = cd.col
		if col == "iron" or col == "gold" then return "metal" end
		if col == "bone" or col == "white" then return "bone" end
		if feather then return "feather" end
		if col == nil or col == "primary" or col == "secondary" or col == "dark" then return "cloth" end
		return "plain"
	end
	local acc = {}
	local function newPart(size, col)
		local p = Instance.new("Part")
		p.Name = "HeroLook"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.SmoothPlastic; p.Reflectance = 0; p.Color = col; p.Size = size
		return p
	end
	-- one box: sp = { on = head | torso, x0, x1, y0, y1, b0, b1 (model pixels), sk = its skin }
	local function make(sp)
		local sx, sy, sz = sp.x1 - sp.x0, sp.y1 - sp.y0, sp.b1 - sp.b0
		if sx <= 0.01 or sy <= 0.01 or sz <= 0.01 then return end
		local off = (sp.on == head and NECK or FEET) * CFrame.new((sp.x0 + sp.x1) / 2 * px, (sp.y0 + sp.y1) / 2 * px, (sp.b0 + sp.b1) / 2 * px)
		local p = newPart(Vector3.new(sx * px, sy * px, sz * px), sp.sk.c)
		p.CFrame = r.cf * off
		for _, f in ipairs(FACES) do
			local side = f ~= NT and f ~= NBO
			local wu = (f == NL or f == NR) and sz or sx
			local wv = side and sy or sz
			local W, H = math.max(1, math.floor(wu + 0.5)), math.max(1, math.floor(wv + 0.5))
			tex(p, f, paint(sp.sk, f, W, H, sp.y1, sy / H, sx / 2), wu * px, wv * px)
		end
		p.Parent = r.look
		acc[#acc + 1] = { p = p, on = sp.on, off = off }
	end
	local function copy(sk) return { kind = sk.kind, c = sk.c, fam = sk.fam, seed = sk.seed } end
	local function stripe(sp, y0, y1, col)
		sp.sk.stripes = sp.sk.stripes or {}
		table.insert(sp.sk.stripes, { y0, y1, col })
	end

	-- ===== the helm (CLASSFIT): the Minecraft armour layer round the class's own helm =====
	local HP = {}
	local W, Bk = F.hw + 0.6, F.hb + 0.6
	local refTop = (F.cap == false and F.decoTop) or F.top
	local capS -- the crown plate (bands, the rank's rim and marks are painted on it)
	local walls = {}
	if shell then
		local sk = skin(shell.col, kindOf(shell, false))
		if F.cap == "full" then
			-- over a crest the plate rises to hide it (a crest through a plate would be a cut)
			local y1 = F.top + 0.8
			if F.crest and F.decoTop then y1 = math.max(y1, F.decoTop + 0.1) end
			capS = { on = head, x0 = -W, x1 = W, y0 = F.capLo, y1 = y1, b0 = -(F.hf + 0.6), b1 = Bk, sk = sk, centre = true }
		elseif F.cap == "crown" then
			local ch = F.crownHw + 0.6
			capS = { on = head, x0 = -ch, x1 = ch, y0 = F.capLo + 0.05, y1 = F.top + 0.8, b0 = -ch, b1 = ch, sk = sk, centre = true }
		end
		if capS then HP[#HP + 1] = capS refTop = capS.y1 end
		-- cheek guards (sides, the face left open) and the nape guard, each on its own plane so no two faces ever meet
		for _, sd in ipairs({ -1, 1 }) do
			local xa, xb = sd * (W - 1.1), sd * (W - 0.1)
			walls[#walls + 1] = { on = head, x0 = math.min(xa, xb), x1 = math.max(xa, xb), y0 = 1.5, y1 = F.wallTop, b0 = -(math.min(F.hf, 4.5) - 0.8), b1 = Bk - 0.25, sk = copy(sk) }
		end
		if not F.noBack then
			walls[#walls + 1] = { on = head, x0 = -(W - 0.25), x1 = W - 0.25, y0 = 0.6, y1 = F.wallTop, b0 = Bk - 1.1, b1 = Bk - 0.1, sk = copy(sk) }
		end
		for _, w in ipairs(walls) do HP[#HP + 1] = w end
	end
	-- how far what stands on the helm rises: a brim sits on the class's brim, a shell's top on the plate, else on the class's helm
	local lift
	if brimC and F.brim then
		local s, a = brimC.size, brimC.at or { 0, 0, 0 }
		lift = (F.brim[2] + 0.05) - (a[2] - s[2] / 2 + 4)
	elseif shell then
		local s, a = shell.size, shell.at or { 0, 0, 0 }
		lift = refTop - (a[2] + s[2] / 2 + 4)
	else
		-- the item's lowest piece above the face sits just over the class's helm (or over its wings or crown)
		local low = math.huge
		for _, cd in ipairs(hC) do
			local s2, a = cd.size or { 1, 1, 1 }, cd.at or { 0, 0, 0 }
			if cd.part == "head" and a[2] >= 2.5 then low = math.min(low, a[2] - s2[2] / 2 + 4) end
		end
		lift = (low < math.huge) and math.max(0, refTop + 0.06 - low) or 0
	end
	local brimS
	if brimC then
		local s, a = brimC.size, brimC.at or { 0, 0, 0 }
		local half = math.max(s[1] / 2, (shell and W or F.hw) + 0.6)
		if F.brim then half = math.max(half, F.brim[3] + 0.5) end
		local y0 = a[2] - s[2] / 2 + 4 + lift
		brimS = { on = head, x0 = -half, x1 = half, y0 = y0, y1 = y0 + s[2], b0 = -half, b1 = half, sk = skin(brimC.col, kindOf(brimC, false)), centre = true }
		HP[#HP + 1] = brimS
	end
	for _, cd in ipairs(decos) do
		local s, a = cd.size or { 1, 1, 1 }, cd.at or { 0, 0, 0 }
		local up = a[2] >= 2.5
		local feather = up and thin(cd)
		local y0 = a[2] - s[2] / 2 + 4 + (up and lift or 0)
		local y1 = y0 + s[2]
		local x0, x1 = a[1] - s[1] / 2, a[1] + s[1] / 2
		local b0, b1 = a[3] - s[3] / 2, a[3] + s[3] / 2 -- (the catalog's z grows towards the back, as its capes' "back" cubes at +2.5)
		local sp = { on = head, sk = skin(cd.col, kindOf(cd, feather)) }
		local keep = true
		if math.abs(a[1]) >= 4 then
			-- at the sides (horns): outside the helm's sides, over the brim; none beside wings or a crown
			if F.noSide then keep = false end
			local out = (shell and math.max(W, capS and capS.x1 or 0) or F.hw + 0.05) + 0.05
			if a[1] > 0 then x0, x1 = out, out + s[1] else x0, x1 = -(out + s[1]), -out end
			if F.brim and y0 < F.brim[2] + 0.05 and y1 > F.brim[1] then
				local d = F.brim[2] + 0.05 - y0
				y0 += d
				y1 += d
			end
		elseif up then
			-- on top: over the class's crest or plume
			sp.centre = true
			if F.crest and F.decoTop and feather and y0 < F.decoTop + 0.05 then
				local d = F.decoTop + 0.05 - y0
				y0 += d
				y1 += d
			end
		else
			-- before the face: a dark mark is painted on the helm's plate (a skull's eyes), anything else stands in front of the face
			-- and under the brim
			local dark = cd.col == "black" or cd.col == "dark"
			if capS and dark and s[1] <= 3 and s[2] <= 2.5 then
				capS.sk.marks = capS.sk.marks or {}
				table.insert(capS.sk.marks, { x0, x1, (tone(cd.col)) })
				keep = false
			elseif a[3] <= -3.5 then
				local fr = F.hf + 0.1
				if b1 > -fr and s[3] <= 1.5 then b0, b1 = -(fr + s[3]), -fr end
				if b0 > -(fr + 0.4) then
					local d = b0 + fr + 0.4
					b0 -= d
					b1 -= d
				end
			elseif a[3] >= 3.5 and shell and not F.noBack and b1 < Bk + 0.5 then
				-- behind the head (a hood's tail): out past the nape guard
				local d = Bk + 0.5 - b1
				b0 += d
				b1 += d
			end
			if F.brim and y1 > F.brim[1] - 0.05 then y1 = F.brim[1] - 0.05 end
		end
		if keep and y1 - y0 > 0.2 then
			sp.x0, sp.x1, sp.y0, sp.y1, sp.b0, sp.b1 = x0, x1, y0, y1, b0, b1
			HP[#HP + 1] = sp
		end
	end
	-- a hat on a class's hat: what stands on it is closed round the class's hat crown (no straw showing between brim and cone)
	local coverS
	if not shell and F.crownHw and #HP > 0 then
		local low
		for _, sp in ipairs(HP) do
			if sp.centre and sp ~= brimS and sp.y0 < F.top + 0.05 and (not low or sp.y0 < low.y0) then low = sp end
		end
		if low then
			local ch = F.crownHw + 0.45
			local sk = bands[1] and skin(bands[1].col, kindOf(bands[1], false)) or copy(low.sk)
			coverS = { on = head, x0 = -ch, x1 = ch, y0 = brimS and brimS.y1 or (F.capLo + 0.05), y1 = F.top + 0.4, b0 = -ch, b1 = ch, sk = sk, centre = true }
			HP[#HP + 1] = coverS
		end
	end
	-- a hat on a crested helm: a sheath of the hat's own cloth round the crest, from the brim to its top (no crest cut by the hat)
	if not shell and F.crest and F.cap == "full" and F.decoTop then
		local low
		for _, sp in ipairs(HP) do
			if sp.centre and sp ~= brimS and sp ~= coverS and (not low or sp.y0 < low.y0) then low = sp end
		end
		if low and low.y0 < F.decoTop then
			HP[#HP + 1] = { on = head, x0 = -1.05, x1 = 1.05, y0 = brimS and brimS.y1 or (F.top + 0.05), y1 = F.decoTop + 0.1, b0 = -(F.hf + 0.3), b1 = F.hb + 0.9, sk = copy(low.sk), centre = true }
		end
	end
	-- bands: a row of pixels on the piece they go round, not a block of their own
	for _, cd in ipairs(bands) do
		local s, a = cd.size, cd.at or { 0, 0, 0 }
		local c = (tone(cd.col))
		if shell then
			if capS then stripe(capS, capS.y0, capS.y0 + 1, c)
			else for _, w in ipairs(walls) do stripe(w, w.y1 - 1, w.y1, c) end end
		else
			local yc = a[2] + 4 + lift
			local host = (coverS and yc >= coverS.y0 and yc <= coverS.y1) and coverS or nil
			if not host then
				for _, sp in ipairs(HP) do
					if sp.centre and sp ~= brimS and yc >= sp.y0 and yc <= sp.y1 and (sp.x1 - sp.x0) >= s[1] - 1 then host = sp break end
				end
			end
			if host then
				stripe(host, yc - s[2] / 2, yc + s[2] / 2, c)
			else
				local half = math.max(s[1] / 2, F.hw + 0.55)
				HP[#HP + 1] = { on = head, x0 = -half, x1 = half, y0 = yc - s[2] / 2, y1 = yc + s[2] / 2, b0 = -half, b1 = half, sk = skin(cd.col, "metal"), centre = true }
			end
		end
	end
	-- RANKTRIM: a champion's helm plate gets a gold rim row
	if tier >= 3 and capS then stripe(capS, capS.y0, capS.y0 + 1, (tone("gold"))) end
	-- RANKTRIM: the rank's plume, small, only where nothing stands on the head already (crest, plume, wings, crown, a worn plume)
	local topC = refTop
	for _, sp in ipairs(HP) do
		if sp.centre then topC = math.max(topC, sp.y1) end
	end
	local plumeShown = pm.plume and pm.plume.Transparency < 1
	if tier >= 2 and not F.crest and not ownPlume and not plumeShown then
		local ph = (tier >= 3) and 4 or 3
		local sk = skin("primary", "feather")
		if tier >= 3 then sk.stripes = { { topC + ph - 0.95, topC + ph + 1, (tone("gold")) } } end
		HP[#HP + 1] = { on = head, x0 = -0.5, x1 = 0.5, y0 = topC + 0.05, y1 = topC + 0.05 + ph, b0 = -1.5, b1 = 2.5, sk = sk }
	end
	for _, sp in ipairs(HP) do make(sp) end

	-- ===== the torso: RANKTRIM accents and a mantle's collar, on the front between the arms =====
	local e = 0.03 / px + 0.02 -- 0.03 stud off the class's surface, in model pixels
	local inner = F.armIn - 0.15
	local function plate(x0, x1, y0, y1, front, depth, col, kind)
		make({ on = torso, x0 = x0, x1 = x1, y0 = y0, y1 = y1, b0 = -(front + e + depth), b1 = -(front + e), sk = skin(col, kind) })
	end
	if tier >= 2 then
		local champ = tier >= 3
		plate(-1, 1, 12.3, 13.2, F.belt[2], 0.3, champ and "gold" or "#b8c0cc", "trim") -- the buckle
		local hw = math.min(F.collar[1], inner)
		if champ then
			plate(-hw, hw, 23.0, 23.7, F.collar[2], 0.3, "gold", "trim") -- a thin gold collar row
		else
			plate(-hw, -hw + 1, 22.7, 23.7, F.collar[2], 0.3, "#b8c0cc", "trim") -- two silver studs
			plate(hw - 1, hw, 22.7, 23.7, F.collar[2], 0.3, "#b8c0cc", "trim")
		end
	end
	for _, cd in ipairs(cC) do
		if cd.part == "body" then
			local hw = math.min(F.collar[1] + 0.3, inner)
			plate(-hw, hw, 22.2, 23.9, F.collar[2], 0.9, cd.col, cLook.ermine and "ermine" or (cLook.fur and "fur" or "cloth"))
		end
	end

	-- ===== CAPEFIT: the cape, the game's Minecraft cape painted pixel by pixel =====
	if #backC > 0 then
		local Wc, topY, botY = 0, -1e9, 1e9
		for _, cd in ipairs(backC) do
			local s, a = cd.size or { 10, 16, 1 }, cd.at or { 0, 0, 0 }
			Wc = math.max(Wc, math.floor(s[1] + 0.5))
			topY = math.max(topY, a[2] + s[2] / 2)
			botY = math.min(botY, a[2] - s[2] / 2)
		end
		Wc = math.clamp(Wc, 1, 16)
		local Hc = math.clamp(math.floor(topY - botY + 0.5), 1, 24)
		-- which cube each pixel of the cloth belongs to (the last one listed wins), and each column's last row
		local cov, bot = {}, {}
		for u = 0, Wc - 1 do
			cov[u], bot[u] = {}, -1
			local x = -Wc / 2 + u + 0.5
			for rr = 0, Hc - 1 do
				local y = topY - rr - 0.5
				for i, cd in ipairs(backC) do
					local s, a = cd.size or { 10, 16, 1 }, cd.at or { 0, 0, 0 }
					if math.abs(x - a[1]) < s[1] / 2 and math.abs(y - a[2]) < s[2] / 2 then cov[u][rr] = i end
				end
				if cov[u][rr] then bot[u] = rr end
			end
		end
		local main = backC[1]
		local mc = (tone(main.col))
		local TPc = { dk(mc, 0.42), dk(mc, 0.62), dk(mc, 0.82), mc, lt(mc, 0.28) } -- the game's teamPal
		local ERM = (tone("#f3efe6"))
		local function pix(u, rr)
			local i = cov[u][rr] or 1
			local cd = backC[i]
			if i ~= 1 and cd.col ~= main.col then
				-- a hem (or trim) of another colour: one row = the colour with lighter pixels (the game's gold hem), more = a darker last row
				local c2 = (tone(cd.col))
				local rows = math.floor((cd.size or { 1, 1, 1 })[2] + 0.5)
				if rows <= 1 then return (u % 2 == 1) and lt(c2, 0.18) or c2 end
				if rr == bot[u] then return dk(c2, 0.72) end
				return (u % 3 == 1) and dk(c2, 0.86) or c2
			end
			if cLook.ermine then
				-- the King's mantle: ermine collar and borders with their black spots (units.js king cape)
				if rr <= 1 then return (rr == 1 and u % 3 == 1) and ERS or ERM end
				if u == 0 or u == Wc - 1 then return (rr % 3 == 1) and ERS or ERM end
			end
			if cLook.fur then
				if rr == 0 or rr == bot[u] then return dk(mc, 0.66) end
				local h = hsh(u, rr, 31)
				if h < 28 then return dk(mc, 0.82) end
				if h > 78 then return lt(mc, 0.14) end
				return mc
			end
			if rr == 0 then return TPc[2] end -- the collar: a darker row where it folds over the shoulders
			if rr == 1 then return TPc[3] end
			if rr == bot[u] then return TPc[2] end -- the darker hem
			if u == 0 or u == Wc - 1 then return TPc[3] end -- the darker edges
			local f = u % 3 -- the folds (pxCapes fold(): the colour, a shade darker, a shade lighter)
			if f == 0 then return TPc[4] end
			if f == 1 then return TPc[3] end
			return TPc[5]
		end
		local COL, parts = {}, {}
		for u = 0, Wc - 1 do
			COL[u] = {}
			for rr = 0, math.max(0, bot[u]) do
				COL[u][rr] = pix(u, rr)
				parts[#parts + 1] = COL[u][rr]:ToHex()
			end
		end
		local KEY = "cape" .. Wc .. "|" .. table.concat(parts)
		-- hung from the shoulders, its inner face behind the class's back, quiver, pack and pauldrons, tipped back like the game's
		local hinge = FEET * CFrame.new(0, CAPE_TOP * px, F.back * px) * CFrame.Angles(CAPE_TILT, 0, 0)
		local u = 0
		while u < Wc do
			if bot[u] < 0 then
				u += 1
				continue
			end
			-- one opaque panel per run of columns of the same length (a ragged cape is cut along its pixels)
			local u0, u1 = u, u
			while u1 + 1 < Wc and bot[u1 + 1] == bot[u0] do u1 += 1 end
			local n, h = u1 - u0 + 1, bot[u0] + 1
			local off = hinge * CFrame.new((-Wc / 2 + u0 + n / 2) * px, -h / 2 * px, 0.5 * px)
			local p = newPart(Vector3.new(n * px, h * px, px), COL[u0][h - 1])
			p.CFrame = r.cf * off
			local k = KEY .. "|" .. u0 .. "_" .. u1
			-- the back (outside, seen from behind: its first column on his right, -X) and the front (lining, mirrored) carry the art;
			-- the edges their column, the top the collar
			tex(p, NB, picture(k .. "b", n, h, function(i, v) return COL[u0 + i][v] end), n * px, h * px)
			tex(p, NF, picture(k .. "f", n, h, function(i, v) return COL[u1 - i][v] end), n * px, h * px)
			tex(p, NL, picture(k .. "l", 1, h, function(_, v) return COL[u0][v] end), px, h * px)
			tex(p, NR, picture(k .. "r", 1, h, function(_, v) return COL[u1][v] end), px, h * px)
			local mid = (u0 + u1) // 2
			tex(p, NT, picture(k .. "t", 1, 1, function() return COL[mid][0] end), n * px, px)
			p.Parent = r.look
			acc[#acc + 1] = { p = p, on = torso, off = off }
			u = u1 + 1
		end
	end
	return (#acc > 0) and acc or nil
end

return M
