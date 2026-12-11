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
	elseif ap == "pray" then rRaise = CFrame.Angles(1.0, 0, 0.42); lRaise = CFrame.Angles(1.0, 0, -0.42)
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
		if hd == "kettle" then solid(mdl, "Brim", Vector3.new(11, 0.8, 11), at(0, 30.6, 0), HD, Enum.Material.SmoothPlastic) end
		if hd == "sallet" then solid(mdl, "Tail", Vector3.new(8.6, 1.4, 2.4), at(0, 24.6, 4.6) * CFrame.Angles(-0.35, 0, 0), HB, Enum.Material.SmoothPlastic) end
		if hd == "greathelm" or hd == "barbute" then solid(mdl, "Crest", Vector3.new(1, 1, 7), at(0, 32.6, 0), HD, Enum.Material.SmoothPlastic) end
		if hd == "bascinet" then
			solid(mdl, "Snout", Vector3.new(4.2, 3.6, 3), at(0, 26.4, -5.3), HB)
			solid(mdl, "SnoutVents", Vector3.new(2.6, 0.6, 0.3), at(0, 26.0, -6.85), hx("15141a"))
			solid(mdl, "Crest", Vector3.new(2.4, 1.6, 2.4), at(0, 32.6, 1.2), HB)
		end
		if hd == "armet" then
			solid(mdl, "Rondel", Vector3.new(0.6, 3, 3), at(-4.5, 25.6, 2.6), HL)
			solid(mdl, "Crest", Vector3.new(1, 1.2, 7), at(0, 32.6, 0), HL)
		end
		if hd == "crowned" then
			local gold = hx("d4af37")
			solid(mdl, "Crown", Vector3.new(8.8, 1.4, 8.8), at(0, 32.7, 0), gold)
			for _, q in ipairs({ { -3.6, -3.6 }, { 3.6, -3.6 }, { -3.6, 3.6 }, { 3.6, 3.6 }, { 0, -3.6 }, { 0, 3.6 }, { -3.6, 0 }, { 3.6, 0 } }) do
				solid(mdl, "Prong", Vector3.new(1, 1.4, 1), at(q[1], 34.1, q[2]), gold)
			end
		end
		if hd == "winged" then
			local wc = c.wingCol and hx(c.wingCol) or hx("eeeae0")
			for s2 = -1, 1, 2 do
				solid(mdl, "Wing", Vector3.new(0.8, 5, 3.2), at(s2 * 4.6, 31.5, 1) * CFrame.Angles(0, 0, s2 * -0.35), wc)
				solid(mdl, "WingTip", Vector3.new(0.8, 2.4, 2.2), at(s2 * 5.6, 34.4, 1.8) * CFrame.Angles(0, 0, s2 * -0.6), wc)
			end
		end
		if c.plume then
			-- a knight's plume: a gold socket, then a full feather that rises and arcs back over the helm, banded,
			-- with a light rib on top and soft side barbs, tapering into a tail that falls behind
			local pc = hx(c.plume)
			local base = (hd == "bascinet") and 33.4 or 33.1
			local z0 = (hd == "bascinet") and 1.2 or 0.4
			local gold = hx("d4af37")
			solid(mdl, "PlumeSocket", Vector3.new(1.8, 0.6, 1.8), at(0, base + 0.3, z0), dk(gold, 0.75))
			solid(mdl, "PlumeSocket", Vector3.new(1.2, 1.2, 1.2), at(0, base + 1.2, z0), gold)
			-- three feathers fanned from the socket (a panache): full from the front, a clean arc from the side
			for _, f in ipairs({ -1, 1, 0 }) do
				local fan = at(0, base + 1.7, z0) * CFrame.Angles(0, 0, f * 0.32)
				local N = (f == 0) and 9 or 7
				local L = 1.05
				local col = (f == 0) and pc or dk(pc, 0.84)
				local tones = { col, dk(col, 0.9), lt(col, 0.12) }
				local y, z = 0, 0
				for i = 0, N - 1 do
					local t = (i + 0.5) / N
					local th = 0.3 + ((f == 0) and 2.5 or 2.1) * t ^ 1.4
					local w = ((f == 0) and 2.2 or 1.7) - 1.0 * t
					local d = 2.2 - 1.1 * t
					local dy, dz = math.cos(th) * L, math.sin(th) * L
					local rot = fan * CFrame.new(0, (y + dy / 2) * P, (z + dz / 2) * P) * CFrame.Angles(th, 0, 0)
					solid(mdl, "Plume", Vector3.new(w, L + 0.2, d), rot, tones[i % 3 + 1])
					solid(mdl, "PlumeUnder", Vector3.new(w * 0.86, L + 0.2, d * 0.5), rot * CFrame.new(0, 0, (d * 0.42) * P), dk(col, 0.74))
					if f == 0 then solid(mdl, "PlumeRib", Vector3.new(w * 0.34, L + 0.2, 0.3), rot * CFrame.new(0, 0, -(d / 2 + 0.05) * P), lt(col, 0.35)) end
					y, z = y + dy, z + dz
				end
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
