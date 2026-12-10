-- RP character preview: Minecraft player model built the Blockbench way, pixel textures (8 texels a pixel), layered outfit.
local AS = game:GetService("AssetService")
local P = 0.16 -- studs per game pixel
local T = 4 -- texels per pixel (8 runs out of EditableImage memory past ~10 characters)
local WHITE = Color3.new(1, 1, 1)
local function hx(h) return Color3.fromHex(h) end
local function dk(c, k) return Color3.new(c.R * k, c.G * k, c.B * k) end
local function lt(c, k) return c:Lerp(WHITE, k) end
local function hash(a, b, s)
	local n = math.sin(a * 12.9898 + b * 78.233 + s * 37.719) * 43758.5453
	return n - math.floor(n)
end

local function image(w, h, fn, seed)
	local img = AS:CreateEditableImage({ Size = Vector2.new(w * T, h * T) })
	local W = w * T
	local buf = buffer.create(W * h * T * 4)
	for py = 0, h - 1 do
		for px = 0, w - 1 do
			local c = fn(px, py, w, h)
			local r, g, b, a = 0, 0, 0, 0
			if c then
				local k = 1 + (hash(px, py, seed) - 0.5) * 0.09
				r, g, b, a = math.clamp(c.R * k, 0, 1) * 255, math.clamp(c.G * k, 0, 1) * 255, math.clamp(c.B * k, 0, 1) * 255, 255
			end
			for ty = 0, T - 1 do
				local row = ((py * T + ty) * W + px * T) * 4
				for tx = 0, T - 1 do
					local o = row + tx * 4
					buffer.writeu8(buf, o, r); buffer.writeu8(buf, o + 1, g); buffer.writeu8(buf, o + 2, b); buffer.writeu8(buf, o + 3, a)
				end
			end
		end
	end
	img:WritePixelsBuffer(Vector2.zero, img.Size, buf)
	return img
end

local FACES = { "Front", "Back", "Left", "Right", "Top", "Bottom" }
local function dims(face, w, h, d)
	if face == "Front" or face == "Back" then return w, h end
	if face == "Left" or face == "Right" then return d, h end
	return w, d
end
local seedN = 0
-- a box of w x h x d pixels; paint(face, x, y, fw, fh) returns a colour or nil (transparent)
local function box(parent, name, w, h, d, cf, paint, outer)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow = true, false, false, not outer
	p.Material = Enum.Material.SmoothPlastic
	local g = outer and 0.45 or 0
	p.Size = Vector3.new((w + g) * P, (h + g) * P, (d + g) * P)
	p.CFrame = cf
	p.Transparency = outer and 1 or 0
	for _, f in ipairs(FACES) do
		local fw, fh = dims(f, w, h, d)
		seedN += 1
		local img = image(fw, fh, function(x, y) return paint(f, x, y, fw, fh) end, seedN)
		local dc = Instance.new("Decal")
		dc.Face = Enum.NormalId[f]
		dc.TextureContent = Content.fromObject(img)
		dc.Parent = p
	end
	p.Parent = parent
	return p
end
local function solid(parent, name, size, cf, col, mat)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery = true, false, false
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Size = size * P
	p.CFrame = cf
	p.Color = col
	p.Parent = parent
	return p
end

-- clan patterns: true = second colour
local PAT = {
	pale = function(x, y) return x == 3 or x == 4 end,
	chevron = function(x, y) local v = y - math.floor(math.abs(x - 3.5)) return v == 4 or v == 5 end,
	quarter = function(x, y) return (x < 4) == (y < 6) end,
	fess = function(x, y) return y >= 4 and y <= 6 end,
	saltire = function(x, y) return math.abs((x - 3.5) - (y - 5.5) * 0.66) < 0.9 or math.abs((x - 3.5) + (y - 5.5) * 0.66) < 0.9 end,
	none = function() return false end,
	stole = function(x, y) return (x == 2 or x == 5) and y <= 10 end,
}

local M = {}
-- c: skin, hair, hairStyle (short|long|braid|bald), eyes, beard (none|stubble|short|full), beardCol, shirt, shirtStyle (plain|doublet|chain|robe),
--    trim, belt, sleeves, hands (nil = skin), pants, boots, tabard {p, s, pat}, cape {col, trim, ermine}, head (helm|crown|flowers|beret|hood),
--    shield {p, s, pat}, sword, name, clan, clanCol
function M.build(parent, cf, c)
	local mdl = Instance.new("Model")
	mdl.Name = c.name or "RPChar"
	local skin, hair = c.skin, c.hair
	local mouth = dk(skin, 0.55):Lerp(hx("8a3a32"), 0.4)
	local function at(x, y, z) return cf * CFrame.new(x * P, y * P, z * P) end
	-- HEAD
	local hs = c.hairStyle
	local scarCol = skin:Lerp(hx("c06060"), 0.45)
	box(mdl, "Head", 8, 8, 8, at(0, 28, 0), function(f, x, y)
		local bald = hs == "bald"
		if f == "Top" then
			if bald then return dk(skin, 0.95) end
			if hs == "tonsure" and x >= 2 and x <= 5 and y >= 2 and y <= 5 then return dk(skin, 0.95) end
			return hair
		end
		if f == "Bottom" then return dk(skin, 0.85) end
		local long = hs == "long" or hs == "braid" or hs == "volume"
		local mid = hs == "bob" or hs == "bun"
		if f == "Front" then
			if not bald then
				if y == 0 then return hair end
				if y == 1 and hs ~= "tonsure" and (x <= 1 or x >= 6 or (hs == "short" and x == 2) or hs == "bob") then return hair end
				if long and (x == 0 or x == 7) and y <= 6 then return hair end
				if mid and (x == 0 or x == 7) and y <= 5 then return hair end
			end
			if c.scar and x == 6 and y >= 2 and y <= 6 and y ~= 4 then return scarCol end
			if y == 3 and (x == 1 or x == 2 or x == 5 or x == 6) then return dk(bald and dk(skin, 0.7) or hair, 0.8) end
			if y == 4 then
				if x == 1 or x == 6 then return hx("f4f1ea") end
				if x == 2 or x == 5 then return c.eyes end
			end
			if c.paint and (y == 5 or y == 6) and (x == 1 or x == 6) then return c.paint end
			if c.paint and y == 4 and (x == 0 or x == 7) then return c.paint end
			if y == 5 and (x == 3 or x == 4) then return dk(skin, 0.86) end
			if c.freckles and ((y == 5 and (x == 1 or x == 6)) or (y == 4 and (x == 0 or x == 7)) or (y == 5 and (x == 2 or x == 5) and c.beard ~= "full")) then
				if (x + y) % 2 == 1 or y == 5 then return dk(skin, 0.78):Lerp(hx("8a4a2a"), 0.3) end
			end
			local bc = c.beardCol or hair
			if c.beard == "mustache" then
				if y == 5 and (x == 2 or x == 5) then return bc end
				if y == 6 and (x == 1 or x == 2 or x == 5 or x == 6) then return bc end
			elseif c.beard == "goatee" then
				if y == 5 and (x == 2 or x == 5) then return bc end
				if y == 7 and x >= 2 and x <= 5 then return bc end
				if y == 6 and (x == 2 or x == 5) then return bc end
			elseif c.beard == "full" or c.beard == "long" then
				if y == 6 and (x == 3 or x == 4) then return mouth end
				if y >= 6 then return bc end
				if y == 5 and (x == 2 or x == 5 or x == 0 or x == 7) then return bc end
			elseif c.beard == "short" then
				if y == 5 and (x == 2 or x == 5) then return bc end
				if y == 6 and (x == 2 or x == 5 or x == 1 or x == 6) then return bc end
				if y == 7 and x >= 2 and x <= 5 then return bc end
			elseif c.beard == "stubble" then
				if (y == 7 and x >= 1 and x <= 6) or (y == 6 and (x == 1 or x == 6)) then return dk(skin, 0.78) end
			end
			if y == 6 and (x == 3 or x == 4) then return mouth end
			if y == 5 and (x == 1 or x == 6) and c.blush then return skin:Lerp(hx("e07a6a"), 0.35) end
			return skin
		end
		if f == "Back" then
			if bald then return skin end
			if y <= (long and 7 or mid and 5 or 4) then return (hs == "braid" and (x == 3 or x == 4) and y >= 5) and dk(hair, 0.82) or hair end
			return skin
		end
		-- sides
		if bald then return y == 4 and (x == 3 or x == 4) and dk(skin, 0.9) or skin end
		if long then return y <= 6 and hair or skin end
		if mid then return y <= 5 and hair or skin end
		if y <= 1 then return hair end
		if y <= 3 and ((f == "Left" and x <= 4) or (f == "Right" and x >= 3)) then return hair end
		if y == 4 and ((f == "Left" and x == 3) or (f == "Right" and x == 4)) then return dk(skin, 0.88) end
		return skin
	end)
	if hs == "braid" then
		box(mdl, "Braid", 2, 9, 2, at(0, 22.5, 4.6), function(f, x, y) if y == 8 then return c.trim end return (y % 2 == 0) and hair or dk(hair, 0.8) end)
	elseif hs == "ponytail" then
		box(mdl, "Tail", 2, 8, 2, at(0, 25.5, 5) * CFrame.Angles(0.25, 0, 0), function(f, x, y) if y == 0 then return c.trim or dk(hair, 0.6) end return (y % 3 == 0) and dk(hair, 0.85) or hair end)
	elseif hs == "bun" then
		box(mdl, "Bun", 4, 3, 3, at(0, 31.5, 3.4), function(f, x, y) return ((x + y) % 2 == 0) and hair or dk(hair, 0.86) end)
	elseif hs == "volume" then
		box(mdl, "Curls", 8, 8, 8, at(0, 28, 0), function(f, x, y)
			local cc = ((x + y) % 2 == 0) and hair or dk(hair, 0.78)
			if f == "Bottom" then return nil end
			if f == "Top" then return cc end
			if f == "Front" then return (y == 0 or ((x == 0 or x == 7) and y <= 4)) and cc or nil end
			if f == "Back" then return y <= 6 and cc or nil end
			return y <= 5 and cc or nil
		end, true)
	end
	if c.beard == "long" then
		box(mdl, "BeardLong", 6, 4, 1, at(0, 22.6, -4.4), function(f, x, y)
			local bc = c.beardCol or hair
			if f ~= "Front" then return dk(bc, 0.85) end
			if y == 3 and (x == 0 or x == 5) then return nil end
			return ((x + y) % 2 == 0) and bc or dk(bc, 0.86)
		end)
	end
	-- TORSO
	local sh, st = c.shirt, c.shirtStyle or "plain"
	local function shirtPx(x, y, front)
		if st == "chain" then return ((x + y) % 2 == 0) and hx("9aa0a8") or hx("6f757e") end
		if st == "robe" then
			if front and (x == 3 or x == 4) then return c.trim end
			return sh
		end
		if front and st == "doublet" and x == 4 and (y == 2 or y == 4 or y == 6) then return c.trim end
		if front and st == "doublet" and x == 3 then return dk(sh, 0.82) end
		return sh
	end
	box(mdl, "Torso", 8, 12, 4, at(0, 18, 0), function(f, x, y, fw)
		if f == "Top" or f == "Bottom" then return sh end
		local front = f == "Front"
		if front and y == 0 and (x == 3 or x == 4) and st ~= "chain" then return skin end
		if front and y == 1 and (x == 3 or x == 4) and st == "plain" then return dk(skin, 0.92) end
		if y == 8 and c.belt then
			if front and (x == 3 or x == 4) then return c.buckle or hx("c9a227") end
			return c.belt
		end
		if y == 11 and c.trim and st ~= "chain" then return c.trim end
		if (x == 0 or x == fw - 1) and st ~= "chain" then return dk(shirtPx(x, y, front), 0.85) end
		return shirtPx(x, y, front)
	end)
	-- TABARD (outer layer of the torso, clan colours)
	if c.tabard then
		local tp, ts, pat = c.tabard.p, c.tabard.s, PAT[c.tabard.pat or "pale"]
		box(mdl, "Tabard", 8, 12, 4, at(0, 18, 0), function(f, x, y)
			if f ~= "Front" and f ~= "Back" then return nil end
			if y == 8 and c.belt then return (f == "Front" and (x == 3 or x == 4)) and (c.buckle or hx("c9a227")) or c.belt end
			if x < 1 or x > 6 then return nil end
			if y == 0 then return dk(tp, 0.7) end
			if x == 1 or x == 6 then return dk(tp, 0.78) end
			if y == 11 then return ts end
			if f == "Front" and pat(x, y) then return ts end
			if f == "Back" and pat(x, y) then return ts end
			return tp
		end, true)
	end
	-- ARMS
	local hands = c.hands or skin
	local function armPaint(f, x, y)
		if f == "Top" then return c.pauldron or c.sleeves or sh end
		if f == "Bottom" then return hands end
		if c.pauldron and y <= 3 then return (y == 3) and dk(c.pauldron, 0.7) or c.pauldron end
		if y <= 7 then
			if st == "chain" then return ((x + y) % 2 == 0) and hx("9aa0a8") or hx("6f757e") end
			if y == 7 and c.trim then return c.trim end
			return c.sleeves or sh
		end
		if c.hands and y == 8 then return dk(c.hands, 0.8) end
		return hands
	end
	local rArmCF = at(6, 24, 0)
	local lArmCF = at(-6, 24, 0)
	local rRaise = c.sword and CFrame.Angles(0.55, 0, 0.08) or CFrame.Angles(0, 0, 0.06)
	local lRaise = CFrame.Angles(c.shield and 0.25 or 0, 0, -0.06)
	box(mdl, "RightArm", 4, 12, 4, rArmCF * rRaise * CFrame.new(0, -6 * P, 0), armPaint)
	box(mdl, "LeftArm", 4, 12, 4, lArmCF * lRaise * CFrame.new(0, -6 * P, 0), armPaint)
	-- LEGS
	local function legPaint(f, x, y)
		if f == "Top" then return c.pants end
		if f == "Bottom" then return dk(c.boots, 0.5) end
		if y == 11 then return dk(c.boots, 0.55) end
		if y >= 7 then return (y == 7) and lt(c.boots, 0.15) or c.boots end
		if c.robeLegs and y <= 3 then return c.shirt end
		return c.pants
	end
	box(mdl, "RightLeg", 4, 12, 4, at(2, 6, 0), legPaint)
	box(mdl, "LeftLeg", 4, 12, 4, at(-2, 6, 0), legPaint)
	-- CAPE (Minecraft cape: one pixel thick, from the shoulders, tipped back)
	if c.cape then
		local cc, ctr = c.cape.col, c.cape.trim
		local SH = { 0.82, 1, 1.14 }
		box(mdl, "Cape", 10, 20, 1, at(0, 24, 2.6) * CFrame.Angles(-0.1, 0, 0) * CFrame.new(0, -10 * P, 0.5 * P), function(f, x, y)
			if f == "Top" or f == "Bottom" or f == "Left" or f == "Right" then return dk(cc, 0.6) end
			if c.cape.ermine and y <= 2 then return ((x * 3 + y * 5) % 7 == 0) and hx("1e1c22") or hx("f0eee6") end
			if c.cape.fur and y <= 1 then return ((x + y) % 2 == 0) and hx("6a4a30") or hx("8a6a48") end
			if y == 0 then return dk(cc, 0.6) end
			if y == 19 and ctr then return ctr end
			if x == 0 or x == 9 then return dk(cc, 0.72) end
			return dk(cc, SH[x % 3 + 1])
		end)
	end
	-- HEADWEAR (outer layer of the head)
	local hd = c.head
	if hd == "helm" then
		local ir, rim = hx("8b929c"), hx("5d636c")
		box(mdl, "Helm", 8, 8, 8, at(0, 28, 0), function(f, x, y)
			if f == "Bottom" then return nil end
			if f == "Top" then return ((x + y) % 3 == 0) and rim or ir end
			if f == "Front" then
				if y <= 1 then return y == 1 and (c.helmRim or rim) or ir end
				if (x == 3 or x == 4) and y <= 5 then return ir end
				if (x == 0 or x == 7) and y <= 6 then return ir end
				return nil
			end
			if y == 7 and f ~= "Back" then return nil end
			if y == 1 then return c.helmRim or rim end
			return ir
		end, true)
	elseif hd == "crown" then
		local gold = hx("d4af37")
		box(mdl, "Crown", 8, 2, 8, at(0, 32.6, 0), function(f, x, y)
			if f == "Top" or f == "Bottom" then return nil end
			if y == 1 and (x == 3 or x == 4) and f == "Front" then return hx("b0202a") end
			if y == 1 and (x == 3 or x == 4) then return hx("2a52be") end
			return (y == 0) and lt(gold, 0.15) or gold
		end, true)
		for _, q in ipairs({ { -3.6, -3.6 }, { 3.6, -3.6 }, { -3.6, 3.6 }, { 3.6, 3.6 }, { 0, -3.6 }, { 0, 3.6 }, { -3.6, 0 }, { 3.6, 0 } }) do
			solid(mdl, "Prong", Vector3.new(1, 1.4, 1), at(q[1], 34.2, q[2]), gold, Enum.Material.Metal)
		end
	elseif hd == "flowers" then
		local cols = { hx("f2f2f2"), hx("f2a7c3"), hx("f5d547"), hx("a7c7f2") }
		box(mdl, "Flowers", 8, 1, 8, at(0, 32.2, 0), function(f, x, y)
			if f == "Top" or f == "Bottom" then return nil end
			if x % 2 == 0 then return cols[(x / 2 + #f) % 4 + 1] end
			return hx("4f8a3a")
		end, true)
	elseif hd == "beret" then
		local bc = c.hatCol or hx("2b2440")
		solid(mdl, "Beret", Vector3.new(9.6, 1.4, 9.6), at(0.6, 32.6, 0.3) * CFrame.Angles(0, 0, -0.08), bc)
		solid(mdl, "BeretBand", Vector3.new(9.2, 0.6, 9.2), at(0.3, 31.9, 0.3), c.trim or dk(bc, 0.6))
		if c.feather ~= false then solid(mdl, "Feather", Vector3.new(0.6, 6, 1.2), at(4.4, 35, 1.5) * CFrame.Angles(0, 0, -0.45), c.featherCol or hx("f0eee6")) end
	elseif hd == "toque" then
		solid(mdl, "Toque", Vector3.new(8.6, 5, 8.6), at(0, 34.6, 0), hx("f4f2ec"))
		solid(mdl, "ToqueBand", Vector3.new(8.9, 1.2, 8.9), at(0, 32.6, 0), hx("dcd8cc"))
	elseif hd == "circlet" then
		local gold = hx("d4af37")
		box(mdl, "Circlet", 8, 1, 8, at(0, 31.6, 0), function(f, x, y)
			if f == "Top" or f == "Bottom" then return nil end
			if f == "Front" and (x == 3 or x == 4) then return c.gem or hx("2a52be") end
			return gold
		end, true)
	elseif hd == "hood" then
		local hc = c.hoodCol or c.shirt
		box(mdl, "Hood", 8, 8, 8, at(0, 28, 0), function(f, x, y)
			if f == "Bottom" then return nil end
			if f == "Front" then
				if y == 0 or x == 0 or x == 7 then return dk(hc, 0.85) end
				return nil
			end
			return hc
		end, true)
	end
	-- SHIELD (the Minecraft shield: planks, iron rim, rivets, clan pattern) on the left arm
	if c.shield then
		local sp, ss, pat = c.shield.p, c.shield.s, PAT[c.shield.pat or "pale"]
		local wood, iron = hx("8a6a44"), hx("6b717c")
		local shCF = lArmCF * lRaise * CFrame.new(-2.6 * P, -7 * P, -2.2 * P) * CFrame.Angles(0, -0.25, 0)
		box(mdl, "Shield", 10, 16, 1, shCF, function(f, x, y, fw, fh)
			if f ~= "Front" then return (f == "Back") and ((x % 3 == 0) and dk(wood, 0.8) or wood) or iron end
			if x == 0 or x == fw - 1 or y == 0 or y == fh - 1 then return ((x + y) % 4 == 0) and lt(iron, 0.4) or iron end
			local px, py = math.floor((x - 1) * 8 / (fw - 2)), math.floor((y - 1) * 12 / (fh - 2))
			return pat(px, py) and ss or sp
		end)
	end
	-- SWORD (voxel blade) in the right hand
	if c.sword then
		local hand = rArmCF * rRaise * CFrame.new(0, -11 * P, 0)
		local up = CFrame.new(hand.Position) * (cf - cf.Position) * CFrame.new(0, 0, -1.2 * P)
		local steel, gold, grip = hx("c8ced6"), hx("c9a227"), hx("4a3524")
		local bl = c.dagger and 6 or 12
		solid(mdl, "Grip", Vector3.new(1, 3, 1), up * CFrame.new(0, 0.5 * P, 0), grip)
		solid(mdl, "Guard", Vector3.new(c.dagger and 3 or 5, 1, 1), up * CFrame.new(0, 2.5 * P, 0), gold, Enum.Material.Metal)
		solid(mdl, "Blade", Vector3.new(1.2, bl, 0.6), up * CFrame.new(0, (3 + bl / 2) * P, 0), steel, Enum.Material.Metal)
		solid(mdl, "Edge", Vector3.new(0.4, bl, 0.7), up * CFrame.new(0, (3 + bl / 2) * P, 0), lt(steel, 0.5), Enum.Material.Metal)
		solid(mdl, "Tip", Vector3.new(0.8, 1, 0.6), up * CFrame.new(0, (3.5 + bl) * P, 0), steel, Enum.Material.Metal)
		solid(mdl, "Pommel", Vector3.new(1.4, 1.2, 1.4), up * CFrame.new(0, -1.4 * P, 0), gold, Enum.Material.Metal)
	end
	-- NAME over the head: RP name, clan tag, rank
	if c.name then
		local anchor = solid(mdl, "NameAnchor", Vector3.new(1, 1, 1), at(0, 38, 0), Color3.new())
		anchor.Transparency = 1
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(240, 56)
		bb.StudsOffset = Vector3.new(0, 0.9, 0)
		bb.AlwaysOnTop = true
		bb.LightInfluence = 0
		bb.MaxDistance = 80
		local function lab(txt, y, h, col, bold, size)
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.new(1, 0, 0, h)
			t.Position = UDim2.fromOffset(0, y)
			t.Text = txt
			t.TextColor3 = col
			t.TextSize = size
			t.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			t.TextStrokeTransparency = 0.35
			t.Parent = bb
		end
		lab((c.clan and ("[" .. c.clan .. "] ") or "") .. c.name, 0, 24, c.clanCol or WHITE, true, 17)
		if c.rank then lab(c.rank, 24, 20, hx("e8e0c8"), false, 14) end
		bb.Parent = anchor
	end
	mdl.Parent = parent
	return mdl
end

-- a shield alone (the Minecraft shield), standing, front towards -Z
function M.shield(parent, cf, sp, ss, patName)
	local pat = PAT[patName or "pale"]
	local wood, iron = hx("8a6a44"), hx("6b717c")
	return box(parent, "Shield_" .. (patName or "pale"), 10, 16, 1, cf, function(f, x, y, fw, fh)
		if f ~= "Front" then return (f == "Back") and ((x % 3 == 0) and dk(wood, 0.8) or wood) or iron end
		if x == 0 or x == fw - 1 or y == 0 or y == fh - 1 then return ((x + y) % 4 == 0) and lt(iron, 0.4) or iron end
		local px, py = math.floor((x - 1) * 8 / (fw - 2)), math.floor((y - 1) * 12 / (fh - 2))
		return pat(px, py) and ss or sp
	end)
end

-- a weapon alone, upright, its foot at cf
function M.weapon(parent, cf, kind)
	local mdl = Instance.new("Model")
	mdl.Name = kind
	local steel, gold, wood, dwood, grip, iron = hx("9ea6b0"), hx("c9a227"), hx("8a6a44"), hx("5a3e28"), hx("4a3524"), hx("5f666f")
	local MET = Enum.Material.Metal
	local function s(n, sx, sy, sz, x, y, z, col, mat, rot)
		return solid(mdl, n, Vector3.new(sx, sy, sz), cf * CFrame.new(x * P, y * P, z * P) * (rot or CFrame.identity), col, mat)
	end
	if kind == "sword" or kind == "longsword" or kind == "dagger" then
		local bl = kind == "longsword" and 19 or kind == "dagger" and 6 or 12
		local gl = kind == "longsword" and 5 or kind == "dagger" and 2.5 or 3
		local gw = kind == "longsword" and 7 or kind == "dagger" and 3 or 5
		s("Pommel", 1.4, 1.2, 1.4, 0, 0.6, 0, gold, MET)
		s("Grip", 1, gl, 1, 0, 1.2 + gl / 2, 0, grip)
		s("Guard", gw, 1, 1, 0, 1.7 + gl, 0, gold, MET)
		s("Blade", 1.2, bl, 0.6, 0, 2.2 + gl + bl / 2, 0, steel, MET)
		s("Edge", 0.4, bl, 0.7, 0, 2.2 + gl + bl / 2, 0, lt(steel, 0.5), MET)
		s("Tip", 0.8, 1, 0.6, 0, 2.7 + gl + bl, 0, steel, MET)
	elseif kind == "axe" then
		s("Handle", 1.2, 18, 1.2, 0, 9, 0, wood)
		s("Wrap", 1.4, 4, 1.4, 0, 2.2, 0, grip)
		s("Head", 4, 5, 1, -2.4, 15, 0, iron, MET)
		s("Bit", 1.2, 7, 1.1, -4.8, 15, 0, lt(steel, 0.35), MET)
		s("Lug", 2, 2, 1, 1.4, 15.5, 0, iron, MET)
		s("Cap", 1.5, 1, 1.5, 0, 18.4, 0, iron, MET)
	elseif kind == "mace" then
		s("Handle", 1.2, 14, 1.2, 0, 7, 0, wood)
		s("Wrap", 1.4, 4, 1.4, 0, 2.2, 0, grip)
		s("Head", 3.2, 3.6, 3.2, 0, 15.8, 0, iron, MET)
		s("FlangeA", 5.2, 3, 1, 0, 15.8, 0, steel, MET)
		s("FlangeB", 1, 3, 5.2, 0, 15.8, 0, steel, MET)
		s("Spike", 1, 1.6, 1, 0, 18.4, 0, steel, MET)
	elseif kind == "warhammer" then
		s("Handle", 1.2, 20, 1.2, 0, 10, 0, wood)
		s("Wrap", 1.4, 4, 1.4, 0, 2.2, 0, grip)
		s("Head", 6, 2.4, 2.4, 0.6, 19.4, 0, iron, MET)
		s("Face", 1.2, 3.2, 3.2, 3.8, 19.4, 0, steel, MET)
		s("Pick", 3, 1, 1, -3.6, 19.2, 0, steel, MET, CFrame.Angles(0, 0, -0.25))
		s("Top", 1, 2.2, 1, 0, 21.6, 0, steel, MET)
	elseif kind == "spear" then
		s("Shaft", 1, 30, 1, 0, 15, 0, wood)
		s("Butt", 1.3, 1, 1.3, 0, 0.5, 0, iron, MET)
		s("Collar", 1.5, 1.4, 1.5, 0, 29.8, 0, iron, MET)
		s("Blade", 1.8, 5, 0.6, 0, 32.8, 0, steel, MET)
		s("Ridge", 0.5, 5, 0.8, 0, 32.8, 0, lt(steel, 0.4), MET)
		s("Point", 0.8, 1.6, 0.6, 0, 36, 0, steel, MET)
	elseif kind == "halberd" then
		s("Shaft", 1, 32, 1, 0, 16, 0, dwood)
		s("Collar", 1.5, 1.4, 1.5, 0, 25, 0, iron, MET)
		s("Axe", 4, 6, 0.6, -2.6, 28, 0, steel, MET)
		s("AxeEdge", 1, 7, 0.7, -4.8, 28, 0, lt(steel, 0.45), MET)
		s("Hook", 2.6, 1.2, 0.6, 1.8, 28.6, 0, iron, MET, CFrame.Angles(0, 0, 0.3))
		s("Spike", 1.2, 6, 0.6, 0, 34.8, 0, steel, MET)
		s("Point", 0.6, 1.2, 0.6, 0, 38.2, 0, steel, MET)
	elseif kind == "bow" then
		for i = -6, 6 do
			local y = 13 + i * 2
			local x = -3 * (1 - (i / 6) ^ 2)
			s("Limb" .. i, 1.2, 2.4, 1.2, x, y, 0, (math.abs(i) <= 1) and grip or wood, nil, CFrame.Angles(0, 0, -math.atan((y - 13) / 24)))
		end
		s("String", 0.25, 24, 0.25, 0, 13, 0, hx("e8e0c8"))
		s("Arrow", 0.4, 18, 0.4, -1.4, 13, -0.6, wood)
		s("ArrowTip", 0.9, 1.4, 0.5, -1.4, 22.6, -0.6, steel, MET)
		s("Fletch", 1.4, 2.4, 0.2, -1.4, 4.8, -0.6, hx("f0eee6"))
	elseif kind == "crossbow" then
		s("Stock", 1.6, 14, 1.6, 0, 7, 0, wood)
		s("Prod", 12, 1, 1, 0, 13, -0.6, iron, MET)
		s("StringR", 0.25, 7.8, 0.25, 3, 10.5, -1.2, hx("e8e0c8"), nil, CFrame.Angles(0, 0, -0.876))
		s("StringL", 0.25, 7.8, 0.25, -3, 10.5, -1.2, hx("e8e0c8"), nil, CFrame.Angles(0, 0, 0.876))
		s("Bolt", 0.5, 9, 0.5, 0, 9.5, -1.2, dwood)
		s("BoltTip", 0.9, 1.2, 0.6, 0, 14.6, -1.2, steel, MET)
		s("Trigger", 0.6, 2, 0.6, 0, 3.5, 1.1, iron, MET)
	elseif kind == "staff" then
		s("Shaft", 1.4, 26, 1.4, 0, 13, 0, dwood)
		s("Ring", 2.6, 1.2, 2.6, 0, 26.4, 0, gold, MET)
		s("Claw", 0.6, 3, 0.6, 1.1, 28, 0, gold, MET, CFrame.Angles(0, 0, 0.2))
		s("Claw2", 0.6, 3, 0.6, -1.1, 28, 0, gold, MET, CFrame.Angles(0, 0, -0.2))
		s("Crystal", 2.2, 3.6, 2.2, 0, 29.2, 0, hx("7ab8ff"), Enum.Material.Neon, CFrame.Angles(0, math.rad(45), 0))
	end
	mdl.Parent = parent
	return mdl
end
return M
