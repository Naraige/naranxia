-- RPChar (lot 2 subset): the Minecraft player model built the Blockbench way, pixel textures (EditableImages, so clients only):
-- head with face and hair, body, arms, legs, tabard, cape, hood. Full builder (armour, helmets, weapons): roblox/tools/RPCharPreview.lua
local AS = game:GetService("AssetService")
local P = 0.16
local T = 4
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
local PAT = {
	pale = function(x, y) return x == 3 or x == 4 end,
	chevron = function(x, y) local v = y - math.floor(math.abs(x - 3.5)) return v == 4 or v == 5 end,
	quarter = function(x, y) return (x < 4) == (y < 6) end,
	fess = function(x, y) return y >= 4 and y <= 6 end,
	none = function() return false end,
}
local M = {}
-- parts that move with the head / with a limb; everything else moves with the body
M.HEAD = { Head = true, Braid = true, Tail = true, Bun = true, Curls = true, BeardLong = true, Hood = true }
M.LIMB = { RightArm = "Right Arm", LeftArm = "Left Arm", RightLeg = "Right Leg", LeftLeg = "Left Leg" }
function M.build(parent, cf, c)
	local mdl = Instance.new("Model")
	mdl.Name = c.name or "RPChar"
	local skin, hair = c.skin, c.hair
	local mouth = dk(skin, 0.55):Lerp(hx("8a3a32"), 0.4)
	local function at(x, y, z) return cf * CFrame.new(x * P, y * P, z * P) end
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
		if bald then return y == 4 and (x == 3 or x == 4) and dk(skin, 0.9) or skin end
		if long then return y <= 6 and hair or skin end
		if mid then return y <= 5 and hair or skin end
		if y <= 1 then return hair end
		if y <= 3 and ((f == "Left" and x <= 4) or (f == "Right" and x >= 3)) then return hair end
		if y == 4 and ((f == "Left" and x == 3) or (f == "Right" and x == 4)) then return dk(skin, 0.88) end
		return skin
	end)
	if hs == "braid" then
		box(mdl, "Braid", 2, 9, 2, at(0, 22.5, 4.6), function(f, x, y) if y == 8 then return c.trim or dk(hair, 0.6) end return (y % 2 == 0) and hair or dk(hair, 0.8) end)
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
	local sh, st = c.shirt, c.shirtStyle or "plain"
	local function shirtPx(x, y, front)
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
		if front and y == 0 and (x == 3 or x == 4) then return skin end
		if front and y == 1 and (x == 3 or x == 4) and st == "plain" then return dk(skin, 0.92) end
		if y == 8 and c.belt then
			if front and (x == 3 or x == 4) then return c.buckle or hx("c9a227") end
			return c.belt
		end
		if y == 11 and c.trim then return c.trim end
		if x == 0 or x == fw - 1 then return dk(shirtPx(x, y, front), 0.85) end
		return shirtPx(x, y, front)
	end)
	if c.tabard then
		local tp, ts, pat = c.tabard.p, c.tabard.s, PAT[c.tabard.pat or "pale"] or PAT.pale
		box(mdl, "Tabard", 8, 12, 4, at(0, 18, 0), function(f, x, y)
			if f ~= "Front" and f ~= "Back" then return nil end
			if y == 8 and c.belt then return (f == "Front" and (x == 3 or x == 4)) and (c.buckle or hx("c9a227")) or c.belt end
			if x < 1 or x > 6 then return nil end
			if y == 0 then return dk(tp, 0.7) end
			if x == 1 or x == 6 then return dk(tp, 0.78) end
			if y == 11 then return ts end
			if pat(x, y) then return ts end
			return tp
		end, true)
	end
	local hands = c.hands or skin
	local function armPaint(f, x, y)
		if f == "Top" then return c.sleeves or sh end
		if f == "Bottom" then return hands end
		if y <= 7 then
			if y == 7 and c.trim then return c.trim end
			return c.sleeves or sh
		end
		if c.hands and y == 8 then return dk(c.hands, 0.8) end
		return hands
	end
	box(mdl, "RightArm", 4, 12, 4, at(6, 18, 0), armPaint)
	box(mdl, "LeftArm", 4, 12, 4, at(-6, 18, 0), armPaint)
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
	if c.cape then
		local cc, ctr = c.cape.col, c.cape.trim
		local SH = { 0.82, 1, 1.14 }
		box(mdl, "Cape", 10, 20, 1, at(0, 24, 2.6) * CFrame.Angles(-0.1, 0, 0) * CFrame.new(0, -10 * P, 0.5 * P), function(f, x, y)
			if f == "Top" or f == "Bottom" or f == "Left" or f == "Right" then return dk(cc, 0.6) end
			if y == 0 then return dk(cc, 0.6) end
			if y == 19 and ctr then return ctr end
			if x == 0 or x == 9 then return dk(cc, 0.72) end
			return dk(cc, SH[x % 3 + 1])
		end)
	end
	if c.head == "hood" then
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
	mdl.Parent = parent
	return mdl
end
return M
