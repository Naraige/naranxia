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
	local g = (type(outer) == "number") and outer or (outer and 0.45 or 0)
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
-- helmet decoration styles (rows of the King's board)
M.DECO = { plume = "feather", crest = "none", crown = "closed", wings = "fan", visor = "snout" } -- the King: 1B 2C 3C 4A 5A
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
		end, c.armor and 0.9 or true)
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
	local rRaise = (c.sword or c.weapon) and CFrame.Angles(0.55, 0, 0.08) or CFrame.Angles(0, 0, 0.06)
	local lRaise = CFrame.Angles(c.shield and 0.25 or 0, 0, -0.06)
	-- poses: arms "work" (both forward, hands on a table or a tool), "reach" (right arm up to a shelf), "hammer" (right arm raised),
	-- "pray" (hands together in front), "rest" (arms on the armrests); legs "sit" (forward, the hip on a seat 2 px under it), "kneel"
	local ap = c.arms
	if ap == "work" then rRaise = CFrame.Angles(1.25, 0, 0.12); lRaise = CFrame.Angles(1.25, 0, -0.12)
	elseif ap == "reach" then rRaise = CFrame.Angles(2.6, 0, 0.1)
	elseif ap == "hammer" then rRaise = CFrame.Angles(2.2, 0, 0.15); lRaise = CFrame.Angles(1.1, 0, -0.1)
	elseif ap == "pray" then rRaise = CFrame.Angles(1.0, 0, -0.42); lRaise = CFrame.Angles(1.0, 0, 0.42) -- hands joined in front
	elseif ap == "rest" then rRaise = CFrame.Angles(0.75, 0, 0.1); lRaise = CFrame.Angles(0.75, 0, -0.1)
	elseif ap == "point" then rRaise = CFrame.Angles(1.5, 0, 0.05)
	elseif ap == "none" then rRaise = CFrame.Angles(0, 0, 0.04); lRaise = CFrame.Angles(0, 0, -0.04) end
	local legR, legL = at(2, 6, 0), at(-2, 6, 0)
	if c.legs == "sit" then
		legR = at(2, 12, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -6 * P, 0)
		legL = at(-2, 12, 0) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(0, -6 * P, 0)
	elseif c.legs == "kneel" then -- shins folded back on the floor: place the model 10 px lower
		legR = at(2, 12, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -6 * P, 0)
		legL = at(-2, 12, 0) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.new(0, -6 * P, 0)
	end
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
	box(mdl, "RightLeg", 4, 12, 4, legR, legPaint)
	box(mdl, "LeftLeg", 4, 12, 4, legL, legPaint)
	-- ARMOUR (outer layers of torso, arms and legs, painted per set)
	if c.armor then
		local A = c.armor
		local B, L, D = hx(A.base), hx(A.light), hx(A.dark)
		local X = A.extra and hx(A.extra) or D
		local pt = A.pat
		local function patPx(x, y, w)
			if pt == "quilt" then return (((x + y) % 3 == 0) or ((x - y) % 3 == 0)) and D or B end
			if pt == "chain" then return ((x + y) % 2 == 0) and L or D end
			if pt == "scale" then
				local band = math.floor(y / 2)
				local on = (x + band) % 2 == 0
				if y % 2 == 1 then return on and D or B end
				return on and L or B
			end
			if pt == "lamellar" then return (y % 2 == 1) and D or ((x % 2 == 0) and L or B) end
			if pt == "brig" then
				if x % 2 == 1 and y % 3 == 1 then return X end
				if x == 0 or x == w - 1 then return D end
				return B
			end
			if pt == "leather" or pt == "studs" then
				if pt == "studs" and x % 2 == 1 and y % 3 == 1 then return X end
				if y % 4 == 3 and x % 2 == 0 then return L end
				if x == 0 or x == w - 1 then return D end
				return B
			end
			if pt == "ring" then
				if x % 2 == 0 and y % 2 == 0 then return D end
				return ((x + y) % 2 == 0) and L or B
			end
			if pt == "splint" then
				if y % 4 == 3 then return (x % 2 == 0) and X or D end
				if x == 0 or x == w - 1 then return D end
				return (x % 2 == 0) and L or B
			end
			if pt == "fur" then
				if y <= 1 then return ((x + y) % 2 == 0) and X or dk(X, 0.85) end
				if y % 4 == 3 and x % 2 == 0 then return L end
				if x == 0 or x == w - 1 then return D end
				return B
			end
			if pt == "fluted" then
				if x == 0 or x == w - 1 then return D end
				return (x % 2 == 1) and L or B
			end
			-- plate (and plate with a cross or a trim)
			if x == 0 or x == w - 1 then return D end
			if x == 1 then return L end
			return B
		end
		local plateLike = pt == "plate" or pt == "fluted" or pt == "cross" or pt == "trim"
		box(mdl, "ArmorTorso", 8, 12, 4, at(0, 18, 0), function(f, x, y, fw)
			if f == "Top" or f == "Bottom" then return nil end
			if f == "Front" and y == 0 and (x == 3 or x == 4) then return nil end
			if pt == "cross" and (f == "Front" or f == "Back") and ((x == 3 or x == 4) and y >= 1 and y <= 9 or (y == 3 or y == 4) and x >= 1 and x <= 6) then return X end
			if pt == "trim" and (x == 0 or x == fw - 1 or y == 0 or y == 11) then return X end
			if plateLike then
				if y == 8 or y == 10 then return D end
				if (y == 9 or y == 11) and (x == 1 or x == fw - 2) then return X end
				if f == "Front" and y == 4 and (x == 3 or x == 4) then return L end
			end
			if A.belt and y == 8 then return (f == "Front" and (x == 3 or x == 4)) and hx("c9a227") or hx(A.belt) end
			return patPx(x, y, fw)
		end, true)
		local function armP(f, x, y, fw)
			if f == "Bottom" then return nil end
			if f == "Top" then return B end
			if y <= 3 then
				if plateLike or pt == "scale" or pt == "lamellar" or pt == "splint" then
					if pt == "trim" and (y == 3) then return X end
					return (y == 3) and D or ((y == 0) and L or B)
				end
				return patPx(x, y, fw)
			end
			if y <= 9 then return patPx(x, y, fw) end
			if A.gauntlet then return (y == 10) and D or B end
			return nil
		end
		box(mdl, "ArmorRArm", 4, 12, 4, rArmCF * rRaise * CFrame.new(0, -6 * P, 0), armP, true)
		box(mdl, "ArmorLArm", 4, 12, 4, lArmCF * lRaise * CFrame.new(0, -6 * P, 0), armP, true)
		local function legP(f, x, y, fw)
			if f == "Top" then return nil end
			if f == "Bottom" then return A.sabaton and D or nil end
			if y >= 8 then
				if A.sabaton then return (y == 8) and L or ((y == 11) and D or B) end
				return nil
			end
			if plateLike and y == 3 and f == "Front" then return (pt == "trim") and X or L end
			return patPx(x, y, fw)
		end
		box(mdl, "ArmorRLeg", 4, 12, 4, legR, legP, true)
		box(mdl, "ArmorLLeg", 4, 12, 4, legL, legP, true)
	end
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
			solid(mdl, "Prong", Vector3.new(1, 1.4, 1), at(q[1], 34.2, q[2]), gold, Enum.Material.SmoothPlastic)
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
		if c.feather ~= false then
			local fc = c.featherCol or hx("f0eee6")
			for i, q in ipairs({ { 3.6, 33, 2 }, { 4.6, 35, 2 }, { 5.6, 37, 2 } }) do
				solid(mdl, "Feather", Vector3.new(1, q[3], 1), at(q[1], q[2], 1.5), (i == 3) and lt(fc, 0.3) or ((i == 2) and fc or dk(fc, 0.85)))
			end
		end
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
	elseif hd == "coif" or hd == "cap" or hd == "kettle" or hd == "greathelm" or hd == "sallet" or hd == "barbute" or hd == "bascinet" or hd == "armet" or hd == "crowned" or hd == "winged" then
		local look = (hd == "crowned") and "greathelm" or ((hd == "winged") and "barbute" or hd)
		local HB, HL, HD = hx(c.helmBase or "8b929c"), hx(c.helmLight or "b8c0c8"), hx(c.helmDark or "5d636c")
		local chain = function(x, y) return ((x + y) % 2 == 0) and HL or HD end
		box(mdl, "Helmet", 8, 8, 8, at(0, 28, 0), function(f, x, y)
			if f == "Bottom" then return nil end
			if look == "coif" then
				if f == "Front" and x >= 1 and x <= 6 and y >= 2 then return nil end
				return chain(x, y)
			end
			if f == "Top" then return ((x + y) % 4 == 0) and HL or HB end
			if look == "armet" then
				if f == "Front" then
					if y == 3 and x >= 1 and x <= 6 then return hx("15141a") end
					if (x == 3 or x == 4) and y >= 4 then return HL end
				end
				return (y == 0) and HL or HB
			end
			if look == "bascinet" then
				if f == "Front" then
					if y <= 1 then return (y == 1) and HD or HB end
					if (c.deco and c.deco.visor or M.DECO.visor) == "open" then return nil end
					if y == 3 and x >= 1 and x <= 6 then return hx("15141a") end
					return HB
				end
				if f == "Back" then return HB end
				return (y <= 6) and HB or nil
			end
			if look == "cap" or look == "kettle" then
				if f == "Back" then return y <= 2 and HB or nil end
				return (y <= 1) and ((y == 1) and HD or HB) or nil
			end
			if look == "greathelm" then
				if f == "Front" then
					if y == 3 and x ~= 3 and x ~= 4 then return hx("15141a") end
					if y == 6 and (x == 5 or x == 6) then return hx("15141a") end
					if x == 3 or x == 4 then return HL end
					return HB
				end
				return (y == 7) and HD or HB
			end
			if look == "sallet" then
				if f == "Front" then
					if y <= 2 then return (y == 2) and HD or HB end
					if y == 3 then return (x == 0 or x == 7) and HB or hx("15141a") end
					return nil
				end
				if f == "Back" then return HB end
				return y <= 5 and HB or nil
			end
			-- barbute: T-shaped opening
			if f == "Front" then
				if (x == 3 or x == 4) and y >= 3 then return nil end
				if y == 3 and x >= 1 and x <= 6 then return nil end
				if y == 0 then return HL end
				return HB
			end
			return (y == 0) and HL or HB
		end, true)
		-- HELMET DECORATIONS: Blockbench cubes on the pixel grid (no rotated parts), the detail in pixel textures.
		-- pbox: a cube given by its low corner in head pixels (x right, y up, z back; the helmet shell spans x/z -4.2..4.2, top 32.2)
		local function pbox(name, x0, y0, z0, w, h, d, paint)
			return box(mdl, name, w, h, d, at(x0 + w / 2, y0 + h / 2, z0 + d / 2), paint)
		end
		local TOP = 32.2
		local gold, goldL, goldD = hx("d4af37"), hx("f0d878"), hx("9a7a20")
		local slit = hx("15141a")
		local crestH = 0
		if hd == "kettle" then
			-- wide brim: a ring of light rim pixels around a darker band
			pbox("Brim", -5.5, 30, -5.5, 11, 1, 11, function(f, x, y, fw)
				if f == "Top" then return (x == 0 or x == fw - 1 or y == 0 or y == 10) and HL or HB end
				if f == "Bottom" then return HD end
				return HD
			end)
		end
		if hd == "sallet" then
			-- the long tail of the sallet, flaring back in two steps
			pbox("Tail", -4.5, 25, 4, 9, 2, 1, function(f, x, y) return (y == 0) and HL or HB end)
			pbox("Tail", -4.5, 24, 5, 9, 1, 1, function(f, x, y) return (f == "Top") and HB or HD end)
		end
		-- the decoration styles (chosen by the King on a board); c.deco overrides per character
		local DS = setmetatable(c.deco or {}, { __index = M.DECO })
		local function streak(col, i0)
			-- horsehair / feather texture: vertical strands, light top row, dark bottom row
			return function(f, x, y, fw, fh)
				if f == "Top" then return lt(col, 0.3) end
				if f == "Bottom" then return dk(col, 0.6) end
				if y == 0 then return lt(col, 0.18) end
				if y == fh - 1 then return dk(col, 0.72) end
				return ((x + (i0 or 0)) % 2 == 0) and col or dk(col, 0.86)
			end
		end
		local function goldPaint(f, x, y) return (f == "Top") and goldL or ((f == "Bottom") and goldD or gold) end
		-- a flat feather in the y-z plane at x0 (one pixel thick): rows bottom to top, each { z from, z to, quill z }
		local function feather(x0, y0, z0, rows, col)
			for r, row in ipairs(rows) do
				local a, b, q = row[1], row[2], row[3]
				pbox("Feather", x0, y0 + r - 1, z0 + a, 1, 1, b - a + 1, function(f, x, y, fw)
					if f == "Top" then return lt(col, 0.25) end
					if f == "Bottom" then return dk(col, 0.7) end
					if f == "Front" or f == "Back" then return dk(col, 0.8) end
					local zz = (f == "Right") and (fw - 1 - x) or x
					if a + zz == q then return lt(col, 0.45) end
					if zz == 0 or zz == fw - 1 then return dk(col, 0.8) end
					return ((r + zz) % 3 == 0) and dk(col, 0.9) or col
				end)
			end
		end
		local BIGF = { { 0, 0, 0 }, { -1, 1, 0 }, { -1, 1, 0 }, { -1, 2, 0 }, { -1, 2, 0 }, { 0, 2, 1 }, { 0, 3, 1 }, { 1, 3, 2 }, { 2, 3, 2 }, { 3, 3, 3 } }
		local SMALLF = { { 0, 0, 0 }, { -1, 1, 0 }, { -1, 1, 0 }, { -1, 2, 0 }, { 0, 2, 1 }, { 0, 3, 1 }, { 1, 3, 2 }, { 3, 3, 3 } }
		if hd == "greathelm" or hd == "barbute" then
			if DS.crest == "comb" then
				crestH = 1
				pbox("Crest", -0.5, TOP, -4, 1, 1, 8, function(f, x)
					if f == "Top" then return HL end
					if (f == "Left" or f == "Right") and x % 2 == 1 then return HL end
					return HD
				end)
			elseif DS.crest == "fin" then
				crestH = 1
				pbox("Crest", -0.5, TOP, -4, 1, 1, 8, function(f) return (f == "Top") and HL or HB end)
				if not c.plume then
					pbox("Crest", -0.5, TOP + 1, -3, 1, 1, 6, function(f, x) return (f == "Top") and HL or ((x % 2 == 0) and HL or HB) end)
					pbox("Crest", -0.5, TOP + 2, -1, 1, 1, 3, function(f) return (f == "Top") and HL or HD end)
				end
			end
		end
		if hd == "armet" then
			-- tall stepped comb and a rondel at the back of the neck
			crestH = 2
			pbox("Crest", -0.5, TOP, -3, 1, 1, 7, function(f, x) return (f == "Top") and HL or HB end)
			pbox("Crest", -0.5, TOP + 1, -2, 1, 1, 5, function(f, x) return (f == "Top") and HL or ((x % 2 == 0) and HL or HD) end)
			for s2 = -1, 1, 2 do
				pbox("Rondel", s2 * 4.2 + ((s2 < 0) and -1 or 0), 25, 2, 1, 3, 1, function() return HL end)
				pbox("Rondel", s2 * 4.2 + ((s2 < 0) and -1 or 0), 26, 1, 1, 1, 3, function(f, x) return (x == 1) and HD or HL end)
			end
		end
		if hd == "bascinet" then
			crestH = 2
			pbox("Point", -2, TOP, -1, 4, 1, 4, function(f) return (f == "Top") and HL or HB end)
			pbox("Point", -1, TOP + 1, 0, 2, 1, 2, function(f) return (f == "Top") and HL or HB end)
			if DS.visor == "snout" then
				-- hounskull: a pointed visor in three steps, a row of breaths
				local snout = function(f, x, y, fw, fh)
					if f == "Top" then return HL end
					if f == "Bottom" then return HD end
					if f == "Front" and y == fh - 2 and x % 2 == 1 then return slit end
					if f == "Front" and y == 0 and fh >= 3 then return slit end
					return (f == "Front") and HB or HD
				end
				pbox("Snout", -3, 24, -5, 6, 5, 1, snout)
				pbox("Snout", -2, 24.5, -6, 4, 3, 1, snout)
				pbox("Snout", -1, 25, -7, 2, 1, 1, function(f) return (f == "Top") and HL or HB end)
			elseif DS.visor == "grille" then
				-- a flat visor plate: two eye slits, a grid of breaths, a lifting peg
				pbox("Visor", -4.5, 24, -5, 9, 6, 1, function(f, x, y, fw, fh)
					if f ~= "Front" then return (f == "Top") and HL or HD end
					if y == 0 then return HL end
					if y == 2 and x ~= 4 and x >= 1 and x <= 7 then return slit end
					if y >= 4 and x % 2 == 1 and x >= 1 and x <= 7 then return slit end
					return HB
				end)
				pbox("VisorPeg", 3.5, 26, -6, 1, 1, 1, function() return HL end)
			else
				-- open bascinet: the face shows, a mail aventail falls on the shoulders
				pbox("Aventail", -4.5, 22.5, -4.5, 9, 2, 9, function(f, x, y) return ((x + y) % 2 == 0) and HL or HD end)
			end
		end
		if hd == "crowned" then
			local band = function(gem)
				return function(f, x, y, fw)
					if f == "Top" or f == "Bottom" then return goldD end
					if y == 0 then return goldL end
					if y == 1 and x == math.floor(fw / 2) then return gem end
					return gold
				end
			end
			pbox("Crown", -5, TOP - 1, -5, 10, 2, 1, band(hx("b0202a")))
			pbox("Crown", -5, TOP - 1, 4, 10, 2, 1, band(hx("2a52be")))
			pbox("Crown", -5, TOP - 1, -4, 1, 2, 8, band(hx("2fa45a")))
			pbox("Crown", 4, TOP - 1, -4, 1, 2, 8, band(hx("2fa45a")))
			if DS.crown == "fleurons" then
				for _, q in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
					local cx, cz = q[1] * 4.5, q[2] * 4.5
					pbox("Fleuron", cx - 0.5, TOP + 1, cz - 0.5, 1, 2, 1, goldPaint)
					pbox("Fleuron", cx - 0.5 - ((q[1] == 0) and 1 or 0), TOP + 1, cz - 0.5 - ((q[2] == 0) and 1 or 0), (q[1] == 0) and 3 or 1, 1, (q[2] == 0) and 3 or 1, goldPaint)
				end
				for _, q in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) do
					pbox("Point", q[1] * 4.5 - 0.5, TOP + 1, q[2] * 4.5 - 0.5, 1, 1, 1, goldPaint)
				end
			elseif DS.crown == "points" then
				-- a ring of points, tall and short in turn
				for i = 0, 9 do
					local h = (i % 2 == 0) and 2 or 1
					pbox("Point", -5 + i, TOP + 1, -5, 1, h, 1, goldPaint)
					pbox("Point", -5 + i, TOP + 1, 4, 1, h, 1, goldPaint)
				end
				for i = 1, 8 do
					local h = (i % 2 == 0) and 2 or 1
					pbox("Point", -5, TOP + 1, -5 + i, 1, h, 1, goldPaint)
					pbox("Point", 4, TOP + 1, -5 + i, 1, h, 1, goldPaint)
				end
			else
				-- closed imperial crown: two arches over the helm, an orb and a cross
				for _, ax in ipairs({ "x", "z" }) do
					local function arch(a0, y0, len, h)
						if ax == "x" then pbox("Arch", a0, y0, -0.5, len, h, 1, goldPaint) else pbox("Arch", -0.5, y0, a0, 1, h, len, goldPaint) end
					end
					arch(-5, TOP + 1, 1, 2); arch(4, TOP + 1, 1, 2)
					arch(-4, TOP + 2, 1, 2); arch(3, TOP + 2, 1, 2)
					arch(-3, TOP + 3, 6, 1)
				end
				pbox("Orb", -1, TOP + 4, -1, 2, 2, 2, function(f, x, y) return (y == 1) and hx("b0202a") or gold end)
				pbox("Cross", -0.5, TOP + 6, -0.5, 1, 3, 1, goldPaint)
				pbox("Cross", -1.5, TOP + 7, -0.5, 3, 1, 1, goldPaint)
			end
		end
		if hd == "winged" then
			local wc = c.wingCol and hx(c.wingCol) or hx("eeeae0")
			local FAN = {
				fan = { { 29, 31 }, { 29, 33 }, { 30, 35 }, { 30, 36 }, { 31, 37 }, { 32, 37 }, { 33, 36 } },
				great = { { 28, 31 }, { 28, 33 }, { 29, 35 }, { 29, 37 }, { 30, 39 }, { 31, 40 }, { 32, 41 }, { 34, 40 }, { 36, 39 } },
				small = { { 29, 31 }, { 29, 32 }, { 30, 33 }, { 31, 33 } },
			}
			local fan = FAN[DS.wings] or FAN.fan
			for s2 = -1, 1, 2 do
				local x0 = (s2 < 0) and -5.2 or 4.2
				local xo = x0 + s2
				pbox("WingMount", x0, 28, -2, 1, 2, 2, function(f, x, y) return (y == 0) and goldL or gold end)
				for j2, cl in ipairs(fan) do
					local fh0 = cl[2] - cl[1] + 1
					pbox("Wing", x0, cl[1], -2 + j2, 1, fh0, 1, function(f, x, y, fw, fh)
						if f == "Top" then return lt(wc, 0.3) end
						if f == "Bottom" then return dk(wc, 0.6) end
						if y == 0 then return lt(wc, 0.2) end
						if y == fh - 1 then return dk(wc, 0.72) end
						return (j2 % 2 == 0) and dk(wc, 0.88) or wc
					end)
					-- the great wings carry a second row of short covert feathers, one pixel further out
					if DS.wings == "great" and j2 <= #fan - 2 and fh0 >= 4 then
						pbox("WingCovert", xo, cl[1], -2 + j2, 1, math.floor(fh0 / 2), 1, function(f, x, y, fw, fh)
							if f == "Top" then return lt(wc, 0.15) end
							return (y == fh - 1) and dk(wc, 0.66) or dk(wc, 0.82)
						end)
					end
				end
			end
		end
		if c.plume and DS.plume ~= "none" then
			local pc = hx(c.plume)
			local base = TOP + crestH
			pbox("PlumeHolder", -1, base, -1, 2, 1, 2, goldPaint)
			if DS.plume == "tuft" then
				-- an upright tuft of horsehair, leaning a pixel back at the top
				pbox("Plume", -1, base + 1, -1, 2, 1, 2, function() return dk(pc, 0.7) end)
				pbox("Plume", -2, base + 2, -2, 4, 3, 4, streak(pc))
				pbox("Plume", -1.5, base + 5, -1, 3, 1, 3, streak(pc, 1))
				pbox("Plume", -1, base + 6, 0, 2, 1, 2, streak(lt(pc, 0.1)))
			elseif DS.plume == "roman" then
				-- a crest of horsehair running front to back, like a brush
				pbox("PlumeHolder", -0.5, base, -4, 1, 1, 8, goldPaint)
				pbox("Plume", -1, base + 1, -4, 2, 3, 9, streak(pc))
				pbox("Plume", -1, base + 1, -5, 2, 2, 1, streak(dk(pc, 0.9)))
			elseif DS.plume == "feather" then
				-- one tall ostrich feather, flat, its tip bending back
				feather(-0.5, base + 1, -1, BIGF, pc)
			else
				-- a panache: three feathers, the middle one tallest, the side ones a shade apart
				feather(-1.5, base + 1, 0, SMALLF, dk(pc, 0.85))
				feather(0.5, base + 1, 0, SMALLF, lt(pc, 0.15))
				feather(-0.5, base + 1, -1, BIGF, pc)
			end
		end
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
	-- SHIELD: the single Minecraft shield, held by its bracket in the left fist, upright, its face turned a little outward;
	-- or slung on the back (c.shieldBack), face out. Without the weapons module, the old 10 x 16 board on the arm.
	if c.shield and M.W3 then
		local hand = lArmCF * lRaise * CFrame.new(0, -10.5 * P, 0)
		local shCF = CFrame.new(hand.Position) * (cf - cf.Position) * CFrame.Angles(0, 0.3, 0) * CFrame.new(0, -11 * P, -2.4 * P)
		M.W3.shield(mdl, shCF, "mc", c.shield.p, c.shield.s, c.shield.pat)
	elseif c.shield then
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
	if c.shieldBack and M.W3 then
		local sb = M.W3.shield(mdl, at(0, 7, 5.2) * CFrame.Angles(0, math.pi, 0), "mc", c.shieldBack.p, c.shieldBack.s, c.shieldBack.pat)
		sb.Name = "ShieldBack"
		solid(mdl, "ShieldStrap", Vector3.new(1.2, 15, 0.6), at(0, 20, 2.6) * CFrame.Angles(0, 0, 0.75), hx("4a3020"))
	end
	-- STOWED WEAPONS (c.stow = { { kind, slot }, ... }): every slot is an attachment of the model, nothing floats.
	--   hip: one-handed swords at the left hip, hilt forward, blade down and back in a leather scabbard with a gold chape
	--   belt: axes, maces, hammers through the belt at the right hip, head up; front: a dagger across the belly
	--   back: long and two-handed weapons across the back, hilt over the right shoulder, blade down to the left hip
--   up: polearms upright on the back
	--   bow: bow across the back with a quiver of fletched arrows over the right shoulder
	local SHEATH = { dagger = { 3, 7, 2.4 }, shortsword = { 3, 11, 3 }, sword = { 4, 16, 3 }, falchion = { 4, 15, 4 }, crusader = { 5, 18, 3.4 },
		longsword = { 7, 21, 3.2 }, bastard = { 6, 19, 3.2 }, claymore = { 8, 25, 4 } }
	local leather, gold = hx("4a3020"), hx("c9a227")
	local function scabbard(wcf, k)
		local sh = SHEATH[k]
		if not sh then return end
		local y0 = 2.6 + sh[1] + 1.5
		solid(mdl, "Scabbard", Vector3.new(sh[3] + 1.2, sh[2] + 0.6, 2.2), wcf * CFrame.new(0, (y0 + sh[2] / 2) * P, 0), leather)
		solid(mdl, "Chape", Vector3.new(sh[3] + 1.6, 1.4, 2.6), wcf * CFrame.new(0, (y0 + sh[2] + 0.2) * P, 0), gold)
		solid(mdl, "Locket", Vector3.new(sh[3] + 1.6, 1.2, 2.6), wcf * CFrame.new(0, (y0 + 0.8) * P, 0), gold)
	end
	if c.stow and M.W3 then
		for _, st in ipairs(c.stow) do
			local k = M.W3.ALIAS[st[1]] or st[1]
			local slot, wcf = st[2], nil
			if slot == "hip" then wcf = at(-4.9, 21, -1.6) * CFrame.Angles(-0.5, math.pi / 2, math.pi)
			elseif slot == "front" then wcf = at(2.2, 16.5, -2.9) * CFrame.Angles(0, 0, math.pi + 0.3)
			elseif slot == "belt" then wcf = at(4.9, 5, -0.6) * CFrame.Angles(0, math.pi / 2, -0.12)
			elseif slot == "back" then wcf = at(5, 33, 3.6) * CFrame.Angles(0, 0, math.pi - 0.45)
			elseif slot == "up" then wcf = at(2.6, 1, 3.4) * CFrame.Angles(0, 0, 0.12)
			elseif slot == "bow" then wcf = at(-6, 4, 3.4) * CFrame.Angles(0, 0, -0.5) end
			if wcf then
				local wm = M.weapon(mdl, wcf, k)
				if wm then wm.Name = "Sheathed" end
				if slot == "hip" or slot == "back" or slot == "front" then scabbard(wcf, k) end
				if slot == "bow" then
					local q = at(3.2, 19, 3.6) * CFrame.Angles(0, 0, -0.35)
					solid(mdl, "Quiver", Vector3.new(4, 13, 3.4), q, leather)
					solid(mdl, "QuiverRim", Vector3.new(4.4, 1, 3.8), q * CFrame.new(0, 6 * P, 0), gold)
					for i = 0, 3 do
						solid(mdl, "Arrow", Vector3.new(0.6, 4, 0.6), q * CFrame.new((-1.2 + i * 0.8) * P, 8.5 * P, (i % 2 - 0.5) * P), hx("9a7044"))
						solid(mdl, "Fletch", Vector3.new(1, 2, 0.4), q * CFrame.new((-1.2 + i * 0.8) * P, 10 * P, (i % 2 - 0.5) * P), (i % 2 == 0) and hx("eeeae0") or hx("c8263a"))
					end
				end
			end
		end
		solid(mdl, "SwordBelt", Vector3.new(8.9, 1.4, 4.9), at(0, 12.7, 0), leather)
	end
	-- a goblet in the right hand (drinking)
	if c.held == "goblet" then
		local hand = rArmCF * rRaise * CFrame.new(0, -10.5 * P, -0.5 * P)
		local g = Instance.new("Model"); g.Name = "goblet"; g.Parent = mdl
		local gc = CFrame.new(hand.Position) * (cf - cf.Position) * CFrame.new(0, 0, -1.6 * P)
		solid(g, "Cup", Vector3.new(2.4, 2.6, 2.4), gc * CFrame.new(0, 1.6 * P, 0), gold)
		solid(g, "Stem", Vector3.new(0.8, 1.6, 0.8), gc * CFrame.new(0, -0.4 * P, 0), gold)
		solid(g, "Foot", Vector3.new(2, 0.6, 2), gc * CFrame.new(0, -1.3 * P, 0), gold)
		solid(g, "Wine", Vector3.new(1.8, 0.3, 1.8), gc * CFrame.new(0, 2.9 * P, 0), hx("6a1020"))
	end
	-- SWORD (voxel blade) in the right hand
	if c.sword then
		local hand = rArmCF * rRaise * CFrame.new(0, -11 * P, 0)
		local up = CFrame.new(hand.Position) * (cf - cf.Position) * CFrame.new(0, 0, -1.2 * P)
		local steel, gold, grip = hx("c8ced6"), hx("c9a227"), hx("4a3524")
		local bl = c.dagger and 6 or 12
		solid(mdl, "Grip", Vector3.new(1, 3, 1), up * CFrame.new(0, 0.5 * P, 0), grip)
		solid(mdl, "Guard", Vector3.new(c.dagger and 3 or 5, 1, 1), up * CFrame.new(0, 2.5 * P, 0), gold, Enum.Material.SmoothPlastic)
		solid(mdl, "Blade", Vector3.new(1.2, bl, 0.6), up * CFrame.new(0, (3 + bl / 2) * P, 0), steel, Enum.Material.SmoothPlastic)
		solid(mdl, "Edge", Vector3.new(0.4, bl, 0.7), up * CFrame.new(0, (3 + bl / 2) * P, 0), lt(steel, 0.5), Enum.Material.SmoothPlastic)
		solid(mdl, "Tip", Vector3.new(0.8, 1, 0.6), up * CFrame.new(0, (3.5 + bl) * P, 0), steel, Enum.Material.SmoothPlastic)
		solid(mdl, "Pommel", Vector3.new(1.4, 1.2, 1.4), up * CFrame.new(0, -1.4 * P, 0), gold, Enum.Material.SmoothPlastic)
	end
	-- a voxel weapon in the right hand, held upright
	if c.weapon and M.weapon then
		local g = c.weaponGrip or 4
		if M.W3 then g = M.W3.GRIP[M.W3.ALIAS[c.weapon] or c.weapon] or g end
		if c.rig then
			-- animation rig: the weapon sits in the closed hand pointing forward along the arm's local -Z, edge up
			local armCF = (c.weaponHand == "left") and (lArmCF * lRaise) or (rArmCF * rRaise)
			local hand = armCF * CFrame.new(0, -10.5 * P, -0.5 * P)
			local tilt = CFrame.Angles(0, math.pi / 2, 0)
			local dir = c.weaponAlong and CFrame.Angles(math.pi, 0, 0) or CFrame.Angles(-math.pi / 2, 0, 0)
			M.weapon(mdl, hand * dir * tilt * CFrame.new(0, -g * P, 0), c.weapon)
		else
			local hand = rArmCF * rRaise * CFrame.new(0, -11 * P, 0)
			M.weapon(mdl, CFrame.new(hand.Position) * (cf - cf.Position) * CFrame.new(0, -g * P, -1.4 * P), c.weapon)
		end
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
-- WEAPONS IN VOXELS: each weapon is a pixel sprite (the Blockbench item manner), every pixel a cube one pixel deep;
-- runs of the same colour in a row are merged into one block. Sprites read top to bottom.
local VPAL = {
	S = "9aa3ae", s = "6c7580", d = "454c56", g = "e0b83a", G = "9a7a20", w = "9a7448", W = "7e5a36",
	h = "5a3a24", H = "3a2416", i = "535a63", I = "353a41", r = "e8e0c8", c = "7ab8ff", C = "d8f0ff", f = "f0eee6", R = "a3202a",
}
local function bowSprite()
	local rows = {}
	for y = 0, 27 do
		local t = (y - 13.5) / 13.5
		local lx = math.floor(3.2 * t * t + 0.5)
		local row = {}
		for x = 0, 7 do row[x + 1] = "." end
		local ch = (y >= 12 and y <= 15) and "h" or ((y == 0 or y == 27) and "W" or "w")
		row[lx + 1] = ch
		if lx + 2 <= 4 and (y < 12 or y > 15) then row[lx + 2] = (y % 3 == 0) and "W" or "w" end
		if y >= 1 and y <= 26 then row[7] = "r" end
		rows[#rows + 1] = table.concat(row)
	end
	return rows
end
local SPR = {
	dagger = { "..S..", ".dSs.", ".dSs.", ".dSs.", ".dSs.", ".dSs.", ".dSs.", "GgggG", "..h..", "..H..", "..h..", ".gGg." },
	sword = { "...S...", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..", "..dSs..",
		"GgggggG", ".GgggG.", "...h...", "...H...", "...h...", "..gGg..", "...G..." },
	longsword = { "....S....", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...",
		"...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...", "...dSs...",
		"gGgggggGg", "G.......G", "....h....", "....H....", "....h....", "....H....", "....h....", "...gGg...", "....G...." },
	axe = { "......I.", "SSsssiw.", "Sssssiwi", "Sssssiwi", "Sssssiw.", ".Sdssiw.", "..ddsiw.", "......w.", "......w.", "......W.", "......w.", "......w.",
		"......W.", "......w.", "......w.", "......h.", "......H.", "......h.", "......I." },
	mace = { "...S...", "..sIs..", ".sIiIs.", "SiiiiiS", ".sIiIs.", "..sIs..", "...I...", "...w...", "...w...", "...W...", "...w...", "...w...", "...W...",
		"...w...", "...h...", "...H...", "...h...", "...I..." },
	warhammer = { "....S....", "....s....", "..iiiiIII", "ssiiiiIII", "..iiiiIII", "....w....", "....w....", "....W....", "....w....", "....w....",
		"....W....", "....w....", "....w....", "....W....", "....w....", "....w....", "....h....", "....H....", "....h....", "....I...." },
	spear = { "..S..", ".sSs.", ".sSs.", "dsSsd", ".sSs.", "..s..", ".iii.", "..w..", "..w..", "..W..", "..w..", "..w..", "..W..", "..w..", "..w..",
		"..W..", "..w..", "..w..", "..W..", "..w..", "..w..", "..W..", "..w..", "..w..", "..W..", "..w..", "..w..", "..W..", "..w..", "..w..", "..I.." },
	halberd = { ".....S...", ".....S...", "....sSs..", ".....s...", ".ssssi.i.", "Sssssi.ii", "Sssssiii.", "Sssssi...", "Sssssi...", ".ssssi...",
		"..sssi...", ".....W...", ".....W...", ".....w...", ".....W...", ".....W...", ".....w...", ".....W...", ".....W...", ".....w...",
		".....W...", ".....W...", ".....w...", ".....W...", ".....W...", ".....w...", ".....W...", ".....W...", ".....w...", ".....W...", ".....I..." },
	crossbow = { "......S......", "......s......", "IiiiiiwiiiiiI", ".r....w....r.", "..r...w...r..", "...r..w..r...", "....r.w.r....", ".....rwr.....",
		"......w......", "......w......", "......W......", "......wI.....", "......w......", "......w......", "......W......" },
	staff = { "..C..", ".cCc.", "gcCcg", "g.c.g", ".ggg.", "..W..", "..W..", "..w..", "..W..", "..W..", "..w..", "..W..", "..W..", "..w..", "..W..",
		"..W..", "..w..", "..W..", "..W..", "..w..", "..W..", "..W..", "..w..", "..W..", "..W..", "..g.." },
}
function M.weapon(parent, cf, kind)
	if M.W3 then return M.W3.weapon(parent, cf, kind) end
	local mdl = Instance.new("Model")
	mdl.Name = kind
	local rows = kind == "bow" and bowSprite() or SPR[kind]
	if not rows then return mdl end
	local H, W = #rows, 0
	for _, r in ipairs(rows) do W = math.max(W, #r) end
	for ri, r in ipairs(rows) do
		local y = H - ri
		local x = 1
		while x <= #r do
			local ch = r:sub(x, x)
			if ch ~= "." then
				local e = x
				while e + 1 <= #r and r:sub(e + 1, e + 1) == ch do e += 1 end
				local n = e - x + 1
				local cx = (x - 1 + n / 2) - W / 2
				local col = hx(VPAL[ch] or "ff00ff")
				local mat = (ch == "c" or ch == "C") and Enum.Material.SmoothPlastic or Enum.Material.SmoothPlastic
				solid(mdl, "V", Vector3.new(n, 1, ch == "r" and 0.4 or 1), cf * CFrame.new(cx * P, (y + 0.5) * P, 0), col, mat)
				x = e + 1
			else
				x += 1
			end
		end
	end
	mdl.Parent = parent
	return mdl
end
return M
