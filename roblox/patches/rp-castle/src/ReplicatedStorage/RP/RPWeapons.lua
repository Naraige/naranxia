-- RPWeapons: the voxel weapons of the castle (racks, the merchant, the gear players wear) and the Minecraft shield.
-- A subset of roblox/tools/RPWeapons.lua; shields hung on walls wear the reign's colours (M.HERALD, M.repaint).
local P = 0.16
local M = {}
local function hx(h) return Color3.fromHex(h) end
local COL = {
	steel = hx("c4cbd3"), steelL = hx("eef2f6"), steelD = hx("7c8590"), fuller = hx("8e97a2"),
	iron = hx("5a5f67"), ironD = hx("3b3f45"), gold = hx("e2b43c"), goldD = hx("9c7620"), goldL = hx("f6dc80"),
	leather = hx("5e3c24"), leatherD = hx("3c2616"), wood = hx("9a7044"), woodD = hx("664627"), ruby = hx("c8263a"),
	emerald = hx("2fa45a"), sapphire = hx("2f62c8"), string = hx("e8e0c8"), crystal = hx("8fd0ff"), crystalL = hx("dff4ff"),
	red = hx("b02430"), white = hx("eeeae0"),
}
M.COL = COL
local function mk(parent, cf)
	local B = {}
	function B.box(x, y, z, w, h, d, col, rz, rx)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery = true, false, false
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = Vector3.new(w, h, d) * P
		local c = cf * CFrame.new(x * P, y * P, z * P)
		if rz or rx then c = c * CFrame.Angles(rx or 0, 0, rz or 0) end
		p.CFrame = c
		p.Color = col
		p.Parent = parent
		return p
	end
	return B
end
local function grip(B, y0, len, r, col1, col2)
	for i = 0, len - 1 do B.box(0, y0 + i + 0.5, 0, r, 1, r, (i % 2 == 0) and (col1 or COL.leather) or (col2 or COL.leatherD)) end
	B.box(0, y0 + len - 0.3, 0, r + 0.5, 0.6, r + 0.5, COL.goldD)
end
local function pommel(B, y, style, gem)
	if style == "ball" then
		B.box(0, y + 1.5, 0, 3, 3, 2.4, COL.gold); B.box(0, y + 1.5, 0, 2.2, 2.2, 3, COL.gold); B.box(0, y + 1.5, 0, 3.4, 1.6, 1.6, COL.goldL)
	elseif style == "wheel" then
		B.box(0, y + 1.75, 0, 3.6, 3.5, 1.6, COL.gold); B.box(0, y + 1.75, 0, 2.6, 2.6, 2.2, COL.goldD)
	else
		B.box(0, y + 1, 0, 3.2, 2, 2.6, COL.gold); B.box(0, y + 2.2, 0, 2, 0.6, 1.8, COL.goldD)
	end
	if gem then B.box(0, y + 1.6, -1.4, 1, 1, 0.5, gem); B.box(0, y + 1.6, 1.4, 1, 1, 0.5, gem) end
end
local function guard(B, y, half, opts)
	opts = opts or {}
	B.box(0, y + 0.75, 0, half * 2, 1.5, 2, COL.gold)
	B.box(0, y + 0.75, 0, 3, 2.2, 3, COL.goldD)
	if opts.gem then B.box(0, y + 0.9, -1.6, 1, 1, 0.4, opts.gem); B.box(0, y + 0.9, 1.6, 1, 1, 0.4, opts.gem) end
	local up = opts.curve or 0
	for s = -1, 1, 2 do
		B.box(s * (half - 0.25), y + 0.75 + up * 0.6, 0, 1.6, 1.6 + up, 2.4, COL.goldL)
		if opts.drop then B.box(s * (half - 0.4), y - 0.8, 0, 1.4, 2.4, 1.4, COL.gold); B.box(s * (half - 0.4), y - 2.2, 0, 2.2, 1.2, 2.2, COL.goldL) end
	end
	if opts.langet then B.box(0, y + 2.2, 0, 1.6, 1.6, 2.6, COL.goldD) end
end
local function blade(B, y0, len, w, opts)
	opts = opts or {}
	local tip = math.max(2, math.floor(w * 0.9 + 0.5))
	local body = len - tip
	local yb = y0 + body / 2
	B.box(0, yb, 0, w - 1, body, 1.0, COL.steel)
	B.box(-(w / 2 - 0.4), yb, 0, 0.8, body, 0.55, COL.steelL)
	B.box(w / 2 - 0.4, yb, 0, 0.8, body, 0.55, COL.steelD)
	if opts.fuller then B.box(0, y0 + body * 0.42, 0, 1, body * 0.7, 1.12, COL.fuller)
	else B.box(0, yb, 0, 0.8, body, 1.25, COL.steelL) end
	for i = 0, tip - 1 do
		local ww = math.max(0.8, w * (1 - (i + 1) / (tip + 1)))
		B.box(0, y0 + body + i + 0.5, 0, ww, 1, math.max(0.5, 1.1 - i * 0.1), (i == tip - 1) and COL.steelL or COL.steel)
	end
end
local function shaft(B, y0, len, r, ringsEvery, col, colD)
	B.box(0, y0 + len / 2, 0, r, len, r, col or COL.wood)
	if ringsEvery then for y = y0 + ringsEvery, y0 + len - 2, ringsEvery do B.box(0, y, 0, r + 0.5, 0.8, r + 0.5, colD or COL.ironD) end end
	B.box(0, y0 + 0.6, 0, r + 0.4, 1.2, r + 0.4, COL.ironD)
end
local function axeHead(B, y, side, reach, h0, h1, opts)
	for i = 1, reach do
		local t = i / reach
		local h = h0 + (h1 - h0) * t * t
		local d = 2.6 - 1.9 * t
		local col = (i == reach) and COL.steelL or ((i == reach - 1) and COL.steel or COL.steelD)
		B.box(side * (1.3 + i - 0.5), y - (h - h0) * 0.35, 0, 1, h, d, col)
	end
end
local function spike(B, x, y, dir, len, w)
	for i = 0, len - 1 do
		local ww = math.max(0.6, w * (1 - i / len))
		B.box(x + dir * (i + 0.5), y, 0, 1, ww, ww, (i == len - 1) and COL.steelL or COL.steelD)
	end
end
local function upSpike(B, y, len, w)
	for i = 0, len - 1 do
		local ww = math.max(0.6, w * (1 - i / len))
		B.box(0, y + i + 0.5, 0, ww, 1, ww, (i == len - 1) and COL.steelL or COL.steel)
	end
end
local function ball(B, cx, cy, cz, r, col, colL)
	local n = math.ceil(r)
	for yy = -n, n do for zz = -n, n do
			local x0
			for xx = -n, n + 1 do
				local inside = xx <= n and (xx * xx + yy * yy + zz * zz) <= r * r + 0.4
				if inside and not x0 then x0 = xx end
				if (not inside) and x0 then
					B.box(cx + (x0 + xx - 1) / 2, cy + yy, cz + zz, xx - x0, 1, 1, (yy > 0 and zz < 0) and colL or col)
					x0 = nil
				end
			end
	end end
end
local W = {}
local function sword(o)
	return function(B)
		pommel(B, 0, o.pommel or "disc", o.gem)
		grip(B, 2.6, o.grip, 1.7)
		local gy = 2.6 + o.grip
		guard(B, gy, o.guard, { gem = o.gem, drop = o.drop, curve = o.curve, langet = o.langet })
		blade(B, gy + 1.5, o.len, o.w, { fuller = o.fuller })
	end
end
W.dagger = sword({ grip = 3, guard = 2.5, len = 7, w = 2.4, pommel = "ball" })
W.sword = sword({ grip = 4, guard = 4, len = 16, w = 3, gem = COL.ruby, fuller = true })
W.hatchet = function(B)
	shaft(B, 0, 16, 1.6); grip(B, 1.2, 5, 1.9)
	B.box(0, 14, 0, 2.6, 4, 2.8, COL.ironD)
	axeHead(B, 14.5, -1, 4, 3, 5)
	B.box(1.9, 14.5, 0, 1.4, 2, 1.6, COL.ironD)
end
W.mace = function(B)
	shaft(B, 0, 17, 1.7, 4, COL.iron, COL.ironD); grip(B, 1.2, 5, 2.0)
	ball(B, 0, 19.5, 0, 2.4, COL.iron, COL.steelD)
	for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		B.box(q[1] * 2.9, 19.5, q[2] * 2.9, (q[1] ~= 0) and 1.6 or 1, 5, (q[2] ~= 0) and 1.6 or 1, COL.steel)
		B.box(q[1] * 3.6, 19.5, q[2] * 3.6, (q[1] ~= 0) and 0.6 or 0.8, 3.6, (q[2] ~= 0) and 0.6 or 0.8, COL.steelL)
	end
	upSpike(B, 22, 2, 1.4)
end
W.warhammer = function(B)
	shaft(B, 0, 26, 1.8, 6); grip(B, 1.2, 7, 2.1)
	B.box(0, 23.5, 0, 3, 6, 3, COL.ironD)
	B.box(2.5, 23.5, 0, 3, 3.4, 3.4, COL.iron)
	B.box(4.4, 23.5, 0, 0.8, 3.8, 3.8, COL.steel)
	for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do B.box(5, 23.5 + q[1] * 0.9, q[2] * 0.9, 0.6, 0.8, 0.8, COL.steelL) end
	spike(B, -1.5, 23.5, -1, 5, 2.4)
	upSpike(B, 26.5, 3, 1.6)
end
W.staff = function(B)
	shaft(B, 0, 30, 1.6, 6, COL.woodD, COL.gold)
	B.box(0, 30.5, 0, 2.6, 1, 2.6, COL.gold)
	for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do B.box(q[1] * 1.6, 32.5, q[2] * 1.6, 0.8, 4, 0.8, COL.gold, q[1] * -0.3, q[2] * 0.3) end
	local rows = { { 1, 31.5 }, { 2.4, 32.5 }, { 3.2, 33.5 }, { 3.2, 34.5 }, { 2.4, 35.5 }, { 1.4, 36.5 }, { 0.6, 37.3 } }
	for i, r in ipairs(rows) do B.box(0, r[2], 0, r[1], 1, r[1], (i >= 4) and COL.crystalL or COL.crystal) end
end
W.longsword = sword({ grip = 7, guard = 5, len = 21, w = 3.2, fuller = true, pommel = "wheel", curve = 1 })
W.battleaxe = function(B)
	shaft(B, 0, 26, 1.8); grip(B, 1.2, 7, 2.1)
	B.box(0, 23, 0, 3, 6, 3, COL.ironD)
	axeHead(B, 23.5, -1, 7, 5, 10)
	spike(B, 1.5, 23.5, 1, 4, 2.2)
	upSpike(B, 26, 3, 1.6)
end
W.spear = function(B)
	shaft(B, 0, 34, 1.5, 11); grip(B, 12, 6, 1.8)
	B.box(0, 35, 0, 2, 3, 2, COL.ironD)
	local widths = { 1.4, 2.6, 3.4, 3.8, 3.8, 3.4, 3, 2.4, 1.8, 1.2, 0.8 }
	for i, w in ipairs(widths) do
		B.box(0, 36.5 + i - 0.5, 0, w, 1, 0.6, COL.steel)
		B.box(0, 36.5 + i - 0.5, 0, 0.8, 1, 1.3, i > 8 and COL.steelL or COL.steelD)
	end
end
W.halberd = function(B)
	shaft(B, 0, 36, 1.6, 12); grip(B, 12, 6, 1.9)
	B.box(0, 33, 0, 2.6, 6, 2.6, COL.ironD)
	axeHead(B, 33.5, -1, 6, 5, 8)
	spike(B, 1.3, 33.5, 1, 4, 2)
	B.box(4.6, 31.8, 0, 1, 2.4, 0.8, COL.steelD)
	upSpike(B, 36, 7, 2.2)
end
W.lance = function(B)
	B.box(0, 1.5, 0, 2.4, 3, 2.4, COL.woodD)
	grip(B, 3, 5, 2.2)
	B.box(0, 9, 0, 9, 1, 5, COL.steel); B.box(0, 9, 0, 5, 1, 9, COL.steel); B.box(0, 9, 0, 7.4, 1.1, 7.4, COL.steelL)
	for i = 0, 13 do
		local s = 5.2 * (1 - i / 14) + 0.6
		B.box(0, 10 + i * 2 + 1, 0, s, 2, s, (i % 2 == 0) and COL.red or COL.white)
	end
	upSpike(B, 38, 2, 1)
end
M.W = W
function M.weapon(parent, cf, kind)
	local mdl = Instance.new("Model")
	mdl.Name = kind
	local f = W[kind]
	if f then f(mk(mdl, cf)) end
	mdl.Parent = parent
	return mdl
end
local SPAT = {
	plain = function() return false end,
	pale = function(x, y) return x >= 4 and x <= 5 end,
	fess = function(x, y) return y >= 8 and y <= 11 end,
	chevron = function(x, y) local v = y - math.floor(math.abs(x - 4.5)) return v >= 7 and v <= 9 end,
	bend = function(x, y) return math.abs(x - y * 0.5) < 1.2 end,
	quarter = function(x, y) return (x < 5) == (y < 10) end,
	cross = function(x, y) return (x >= 4 and x <= 5) or (y >= 7 and y <= 8) end,
	saltire = function(x, y) local u = y * 0.5 return math.abs(x - u) < 1 or math.abs((9 - x) - u) < 1 end,
	chief = function(x, y) return y <= 4 end,
	bordure = function(x, y) return x == 0 or x == 9 or y == 0 or y == 19 end,
}
M.SHIELD_PATTERNS = SPAT
local CS = game:GetService("CollectionService")
-- every shield wears the colours and pattern of the faction that holds the throne (M.HERALD, set by RPCastleClient)
function M.shield(parent, cf, shape, c1, c2, pat)
	if M.HERALD then c1, c2, pat = M.HERALD.c1, M.HERALD.c2, M.HERALD.pat end
	local mdl = Instance.new("Model")
	mdl.Name = "Shield"
	local B = mk(mdl, cf)
	local f = SPAT[pat or "pale"] or SPAT.pale
	for i = 0, 3 do B.box(-6 + i * 3 + 1.5, 11, 0.2, 3, 22, 1, (i % 2 == 0) and COL.wood or COL.woodD) end
	for y = 0, 19 do
		local x0, cur = 0, nil
		for x = 0, 10 do
			local key = (x < 10) and (f(x, y) and 2 or 1) or nil
			if key ~= cur then
				if cur then
					local n = x - x0
					local d = (cur == 2) and 0.5 or 0.4
					local col = (cur == 2) and c2 or c1
					B.box(-5 + x0 + n / 2, 21 - y - 0.5, -0.5, n, 1, d, col)
				end
				x0, cur = x, key
			end
		end
	end
	B.box(0, 21.5, -0.1, 12, 1, 1.6, COL.iron); B.box(0, 0.5, -0.1, 12, 1, 1.6, COL.iron)
	B.box(-5.5, 11, -0.1, 1, 22, 1.6, COL.iron); B.box(5.5, 11, -0.1, 1, 22, 1.6, COL.iron)
	for _, q in ipairs({ { -5.5, 21.5 }, { 5.5, 21.5 }, { -5.5, 0.5 }, { 5.5, 0.5 }, { -5.5, 11 }, { 5.5, 11 }, { 0, 21.5 }, { 0, 0.5 } }) do
		B.box(q[1], q[2], -1, 0.8, 0.8, 0.5, COL.steelL)
	end
	B.box(0, 11, 1, 1.2, 8, 0.8, COL.iron); B.box(0, 15, 1.6, 1.4, 1.4, 1, COL.ironD); B.box(0, 7, 1.6, 1.4, 1.4, 1, COL.ironD)
	B.box(0, 11, 2.1, 1, 5, 0.8, COL.leather)
	mdl:SetAttribute("HCF", cf); mdl:SetAttribute("HShape", shape or "heater")
	CS:AddTag(mdl, "HeraldryShield")
	mdl.Parent = parent
	return mdl
end
-- the reign changed: every shield already built is made again in the new colours
function M.repaint(H)
	for _, mdl in ipairs(CS:GetTagged("HeraldryShield")) do
		local p, cf = mdl.Parent, mdl:GetAttribute("HCF")
		if p and cf then
			local shape = mdl:GetAttribute("HShape")
			mdl:Destroy()
			M.shield(p, cf, shape, H.c1, H.c2, H.pat)
		end
	end
end
return M
