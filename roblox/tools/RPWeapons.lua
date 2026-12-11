-- RP weapons in 3D voxels (the Blockbench item manner with real volume): blades with a ridge and bevelled edges,
-- cross-guards, wrapped grips, pommels, wedge axe heads, flanged maces, leaf spears, curved bows. All SmoothPlastic.
-- Units are game pixels (P = 0.16 studs). The foot of the weapon (pommel or butt) sits at cf; the length runs up +Y,
-- the flat of blades faces -Z / +Z, the edges point along X. GRIP[kind] = pixels from the foot to the centre of the hand.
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
	-- centred box in pixel units; optional rotation about Z (radians) and X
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

-- PARTS --------------------------------------------------------------------------------------------------------------
local function grip(B, y0, len, r, col1, col2)
	for i = 0, len - 1 do B.box(0, y0 + i + 0.5, 0, r, 1, r, (i % 2 == 0) and (col1 or COL.leather) or (col2 or COL.leatherD)) end
	B.box(0, y0 + len - 0.3, 0, r + 0.5, 0.6, r + 0.5, COL.goldD)
end
local function pommel(B, y, style, gem)
	if style == "ball" then
		B.box(0, y + 1.5, 0, 3, 3, 2.4, COL.gold); B.box(0, y + 1.5, 0, 2.2, 2.2, 3, COL.gold); B.box(0, y + 1.5, 0, 3.4, 1.6, 1.6, COL.goldL)
	elseif style == "wheel" then
		B.box(0, y + 1.75, 0, 3.6, 3.5, 1.6, COL.gold); B.box(0, y + 1.75, 0, 2.6, 2.6, 2.2, COL.goldD)
	else -- disc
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
-- a straight double-edged blade: core with a fuller or a ridge, bevelled edges, stepped point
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
	-- columns from the socket outwards: taller and thinner towards the edge (the beard flares down)
	opts = opts or {}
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

-- WEAPONS ------------------------------------------------------------------------------------------------------------
local W = {}
local function sword(o)
	return function(B)
		pommel(B, 0, o.pommel or "disc", o.gem)
		grip(B, 2.6, o.grip, 1.7)
		local gy = 2.6 + o.grip
		guard(B, gy, o.guard, { gem = o.gem, drop = o.drop, curve = o.curve, langet = o.langet })
		blade(B, gy + 1.5, o.len, o.w, { fuller = o.fuller })
	end, 2.6 + o.grip / 2
end
local GRIP = {}
W.dagger, GRIP.dagger = sword({ grip = 3, guard = 2.5, len = 7, w = 2.4, pommel = "ball" })
W.shortsword, GRIP.shortsword = sword({ grip = 3, guard = 3, len = 11, w = 3 })
W.sword, GRIP.sword = sword({ grip = 4, guard = 4, len = 16, w = 3, gem = COL.ruby, fuller = true })
W.longsword, GRIP.longsword = sword({ grip = 7, guard = 5, len = 21, w = 3.2, fuller = true, pommel = "wheel", curve = 1 })
W.claymore, GRIP.claymore = sword({ grip = 8, guard = 7, len = 25, w = 4, fuller = true, gem = COL.sapphire, drop = true, pommel = "wheel", langet = true })
W.falchion, GRIP.falchion = sword({ grip = 4, guard = 4, len = 15, w = 4, gem = COL.emerald, curve = 1 })

W.sabre = function(B)
	pommel(B, 0, "ball"); grip(B, 2.6, 4, 1.6)
	B.box(0.4, 7, 0, 5, 1.2, 2, COL.gold); B.box(2.6, 4.2, 0, 1.2, 5.6, 1.6, COL.gold)
	local y0 = 7.6
	for i = 0, 16 do
		local t = i / 16
		local cx = -2.8 * t * t
		local w = (i >= 14) and (2.6 - (i - 13) * 0.6) or 2.6
		B.box(cx, y0 + i + 0.5, 0, w, 1, 0.9, COL.steel)
		B.box(cx - w / 2 + 0.3, y0 + i + 0.5, 0, 0.6, 1, 0.5, COL.steelL)
		B.box(cx + w / 2 - 0.3, y0 + i + 0.5, 0, 0.6, 1, 1.05, COL.steelD)
	end
end
GRIP.sabre = 4.6
W.rapier = function(B)
	pommel(B, 0, "ball", COL.emerald); grip(B, 2.6, 4, 1.5, COL.gold, COL.goldD)
	-- swept hilt: quillons, knuckle bow and two side rings
	B.box(0, 7.2, 0, 9, 1, 1.2, COL.gold)
	B.box(3.6, 4.2, 0, 1, 6, 1, COL.gold); B.box(1.8, 1.6, 0, 3.6, 1, 1, COL.gold)
	for s = -1, 1, 2 do B.box(0, 7.2, s * 2, 4, 1, 0.8, COL.goldL); B.box(s * 2, 7.2, s * 1, 0.8, 1, 2.6, COL.goldL) end
	B.box(0, 8.2, 0, 1.6, 1.2, 1.6, COL.goldD)
	B.box(0, 8.8 + 11, 0, 1.2, 22, 0.8, COL.steel); B.box(-0.5, 8.8 + 11, 0, 0.4, 22, 0.5, COL.steelL)
	upSpike(B, 30.8, 2, 1.0)
end
GRIP.rapier = 4.6
W.hatchet = function(B)
	shaft(B, 0, 16, 1.6); grip(B, 1.2, 5, 1.9)
	B.box(0, 14, 0, 2.6, 4, 2.8, COL.ironD)
	axeHead(B, 14.5, -1, 4, 3, 5)
	B.box(1.9, 14.5, 0, 1.4, 2, 1.6, COL.ironD)
end
GRIP.hatchet = 3.5
W.battleaxe = function(B)
	shaft(B, 0, 26, 1.8); grip(B, 1.2, 7, 2.1)
	B.box(0, 23, 0, 3, 6, 3, COL.ironD)
	axeHead(B, 23.5, -1, 7, 5, 10)
	spike(B, 1.5, 23.5, 1, 4, 2.2)
	upSpike(B, 26, 3, 1.6)
end
GRIP.battleaxe = 4.5
W.doubleaxe = function(B)
	shaft(B, 0, 28, 1.8); grip(B, 1.2, 8, 2.1)
	B.box(0, 24.5, 0, 3, 7, 3, COL.ironD)
	axeHead(B, 25, -1, 7, 5, 11); axeHead(B, 25, 1, 7, 5, 11)
	upSpike(B, 28, 3, 1.8)
end
GRIP.doubleaxe = 5
W.mace = function(B)
	shaft(B, 0, 17, 1.7, 4, COL.iron, COL.ironD); grip(B, 1.2, 5, 2.0)
	ball(B, 0, 19.5, 0, 2.4, COL.iron, COL.steelD)
	for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
		B.box(q[1] * 2.9, 19.5, q[2] * 2.9, (q[1] ~= 0) and 1.6 or 1, 5, (q[2] ~= 0) and 1.6 or 1, COL.steel)
		B.box(q[1] * 3.6, 19.5, q[2] * 3.6, (q[1] ~= 0) and 0.6 or 0.8, 3.6, (q[2] ~= 0) and 0.6 or 0.8, COL.steelL)
	end
	upSpike(B, 22, 2, 1.4)
end
GRIP.mace = 3.5
W.flail = function(B)
	shaft(B, 0, 14, 1.8); grip(B, 1.2, 6, 2.1)
	B.box(0, 14.6, 0, 1.6, 1.2, 1.6, COL.ironD)
	local x, y = 0, 15.6
	for i = 1, 5 do
		local a = (i % 2 == 0)
		B.box(x - 0.6 * i, y + i * 1.3, 0, a and 0.6 or 1.4, 1.6, a and 1.4 or 0.6, COL.iron, 0.45)
	end
	local cx, cy = -4.2, 24.2
	ball(B, cx, cy, 0, 2.2, COL.iron, COL.steelD)
	for _, q in ipairs({ { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }) do
		B.box(cx + q[1] * 3, cy + q[2] * 3, q[3] * 3, (q[1] ~= 0) and 1.6 or 0.8, (q[2] ~= 0) and 1.6 or 0.8, (q[3] ~= 0) and 1.6 or 0.8, COL.steelL)
	end
end
GRIP.flail = 4
W.warhammer = function(B)
	shaft(B, 0, 26, 1.8, 6); grip(B, 1.2, 7, 2.1)
	B.box(0, 23.5, 0, 3, 6, 3, COL.ironD)
	B.box(2.5, 23.5, 0, 3, 3.4, 3.4, COL.iron)
	B.box(4.4, 23.5, 0, 0.8, 3.8, 3.8, COL.steel)
	for _, q in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do B.box(5, 23.5 + q[1] * 0.9, q[2] * 0.9, 0.6, 0.8, 0.8, COL.steelL) end
	spike(B, -1.5, 23.5, -1, 5, 2.4)
	upSpike(B, 26.5, 3, 1.6)
end
GRIP.warhammer = 4.5
W.spear = function(B)
	shaft(B, 0, 34, 1.5, 11); grip(B, 12, 6, 1.8)
	B.box(0, 35, 0, 2, 3, 2, COL.ironD)
	local widths = { 1.4, 2.6, 3.4, 3.8, 3.8, 3.4, 3, 2.4, 1.8, 1.2, 0.8 }
	for i, w in ipairs(widths) do
		B.box(0, 36.5 + i - 0.5, 0, w, 1, 0.6, COL.steel)
		B.box(0, 36.5 + i - 0.5, 0, 0.8, 1, 1.3, i > 8 and COL.steelL or COL.steelD)
	end
end
GRIP.spear = 15
W.trident = function(B)
	shaft(B, 0, 32, 1.5, 10, COL.woodD); grip(B, 12, 6, 1.8)
	B.box(0, 33, 0, 2.2, 2, 2.2, COL.goldD)
	B.box(0, 34.5, 0, 8, 1.4, 1.6, COL.steelD)
	for _, x in ipairs({ -3.4, 0, 3.4 }) do
		local L = (x == 0) and 9 or 7
		B.box(x, 35.2 + L / 2, 0, 1, L, 1.1, COL.steel)
		upSpike(B, 35.2 + L, 2, 1.4)
		B.box(x + (x <= 0 and -0.8 or 0.8), 35.2 + L - 1.5, 0, 0.8, 1.2, 0.8, COL.steelL)
	end
end
GRIP.trident = 15
W.halberd = function(B)
	shaft(B, 0, 36, 1.6, 12); grip(B, 12, 6, 1.9)
	B.box(0, 33, 0, 2.6, 6, 2.6, COL.ironD)
	axeHead(B, 33.5, -1, 6, 5, 8)
	spike(B, 1.3, 33.5, 1, 4, 2)
	B.box(4.6, 31.8, 0, 1, 2.4, 0.8, COL.steelD)
	upSpike(B, 36, 7, 2.2)
end
GRIP.halberd = 16
W.lance = function(B)
	B.box(0, 1.5, 0, 2.4, 3, 2.4, COL.woodD)
	grip(B, 3, 5, 2.2)
	B.box(0, 9, 0, 9, 1, 5, COL.steel); B.box(0, 9, 0, 5, 1, 9, COL.steel); B.box(0, 9, 0, 7.4, 1.1, 7.4, COL.steelL)
	local steps = 14
	for i = 0, steps - 1 do
		local s = 5.2 * (1 - i / steps) + 0.6
		B.box(0, 10 + i * 2 + 1, 0, s, 2, s, (i % 2 == 0) and COL.red or COL.white)
	end
	upSpike(B, 38, 2, 1)
end
GRIP.lance = 5.5
local function bow(B, H, bend)
	local n = math.floor(H / 2)
	local pts = {}
	for i = 0, n do
		local t = (i / n) * 2 - 1
		pts[#pts + 1] = { -bend * (1 - t * t) + bend, t * H / 2 + H / 2 }
	end
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local len = math.sqrt(dx * dx + dy * dy)
		local mid = math.abs((a[2] + b[2]) / 2 - H / 2) < 2.2
		local th = mid and 2 or (1.7 - math.abs((a[2] + b[2]) / 2 - H / 2) / H)
		B.box((a[1] + b[1]) / 2, (a[2] + b[2]) / 2, 0, th, len + 0.3, 1.5, mid and COL.leather or ((i % 3 == 0) and COL.woodD or COL.wood), -math.atan2(dx, dy))
	end
	B.box(pts[1][1], 0.4, 0, 1.4, 1, 1.6, COL.goldD); B.box(pts[#pts][1], H - 0.4, 0, 1.4, 1, 1.6, COL.goldD)
	B.box(pts[1][1] + 0.4, H / 2, 0, 0.3, H - 1, 0.3, COL.string)
end
W.shortbow = function(B) bow(B, 22, -3.2) end
W.longbow = function(B) bow(B, 32, -4) end
GRIP.shortbow, GRIP.longbow = 11, 16
W.crossbow = function(B)
	B.box(0, 7, 0, 2.2, 14, 2.6, COL.wood); B.box(0, 1, 0, 2.8, 2, 3.2, COL.woodD)
	B.box(0, 13.5, -1.4, 1, 1, 0.6, COL.goldD)
	B.box(0.3, 5, 1.6, 0.8, 3, 0.8, COL.ironD)
	for s = -1, 1, 2 do
		for i = 0, 6 do B.box(s * (1.5 + i), 13.6 - i * 0.18, 0, 1, 1.4, 1.4, (i == 6) and COL.ironD or COL.iron) end
		local tx, ty = s * 7.5, 12.4
		local dx, dy = -tx, 9.5 - ty
		local len = math.sqrt(dx * dx + dy * dy)
		B.box(tx / 2, (ty + 9.5) / 2, 0, 0.3, len, 0.3, COL.string, -math.atan2(dx, dy))
	end
	B.box(0, 15, 0, 3, 1, 1, COL.ironD); B.box(-1.3, 15.8, 0, 0.8, 1.6, 0.8, COL.ironD); B.box(1.3, 15.8, 0, 0.8, 1.6, 0.8, COL.ironD); B.box(0, 16.6, 0, 3.4, 0.8, 0.8, COL.ironD)
end
GRIP.crossbow = 6
W.staff = function(B)
	shaft(B, 0, 30, 1.6, 6, COL.woodD, COL.gold)
	B.box(0, 30.5, 0, 2.6, 1, 2.6, COL.gold)
	for _, q in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do B.box(q[1] * 1.6, 32.5, q[2] * 1.6, 0.8, 4, 0.8, COL.gold, q[1] * -0.3, q[2] * 0.3) end
	local rows = { { 1, 31.5 }, { 2.4, 32.5 }, { 3.2, 33.5 }, { 3.2, 34.5 }, { 2.4, 35.5 }, { 1.4, 36.5 }, { 0.6, 37.3 } }
	for i, r in ipairs(rows) do B.box(0, r[2], 0, r[1], 1, r[1], (i >= 4) and COL.crystalL or COL.crystal) end
end
GRIP.staff = 14
W.sceptre = function(B)
	B.box(0, 0.8, 0, 2.2, 1.6, 2.2, COL.gold); B.box(0, 1.8, 0, 1.2, 0.8, 1.2, COL.ruby)
	for i = 0, 7 do B.box(0, 2.2 + i * 1.5 + 0.75, 0, 1.4, 1.5, 1.4, (i % 2 == 0) and COL.gold or COL.goldD) end
	B.box(0, 14.6, 0, 3.2, 1.2, 3.2, COL.goldD)
	ball(B, 0, 17, 0, 1.8, COL.gold, COL.goldL)
	for _, q in ipairs({ { 1.9, 0, COL.ruby }, { -1.9, 0, COL.sapphire }, { 0, 1.9, COL.emerald }, { 0, -1.9, COL.ruby } }) do B.box(q[1], 17, q[2], 0.8, 0.8, 0.8, q[3]) end
	B.box(0, 20, 0, 0.9, 3, 0.9, COL.gold); B.box(0, 20.5, 0, 2.6, 0.9, 0.9, COL.gold)
end
GRIP.sceptre = 7
M.W, M.GRIP = W, GRIP
M.ALIAS = { axe = "battleaxe", bow = "longbow" }
M.ORDER = { "dagger", "shortsword", "sword", "falchion", "longsword", "claymore", "sabre", "rapier", "hatchet", "battleaxe", "doubleaxe", "mace",
	"flail", "warhammer", "spear", "trident", "halberd", "lance", "shortbow", "longbow", "crossbow", "staff", "sceptre" }

function M.weapon(parent, cf, kind)
	kind = M.ALIAS[kind] or kind
	local mdl = Instance.new("Model")
	mdl.Name = kind
	local f = W[kind]
	if f then f(mk(mdl, cf)) end
	mdl.Parent = parent
	return mdl
end

-- THE shield (one model, the Minecraft shield built the Blockbench way): 12 x 22 x 1 planks, raised iron rim with rivets,
-- the faction's two colours in a pattern on the front (patterns only, no emblem), a bracket handle and strap at the back.
-- Faces -Z. The shape argument is kept for old callers and ignored.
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
function M.shield(parent, cf, shape, c1, c2, pat)
	local mdl = Instance.new("Model")
	mdl.Name = "Shield"
	local B = mk(mdl, cf)
	local f = SPAT[pat or "pale"] or SPAT.pale
	-- planks: the body, seen from the back and the sides
	for i = 0, 3 do B.box(-6 + i * 3 + 1.5, 11, 0.2, 3, 22, 1, (i % 2 == 0) and COL.wood or COL.woodD) end
	-- the front: 10 x 20 painted pixels, runs of a colour merged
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
	-- iron rim, raised, with lighter rivets
	B.box(0, 21.5, -0.1, 12, 1, 1.6, COL.iron); B.box(0, 0.5, -0.1, 12, 1, 1.6, COL.iron)
	B.box(-5.5, 11, -0.1, 1, 22, 1.6, COL.iron); B.box(5.5, 11, -0.1, 1, 22, 1.6, COL.iron)
	for _, q in ipairs({ { -5.5, 21.5 }, { 5.5, 21.5 }, { -5.5, 0.5 }, { 5.5, 0.5 }, { -5.5, 11 }, { 5.5, 11 }, { 0, 21.5 }, { 0, 0.5 } }) do
		B.box(q[1], q[2], -1, 0.8, 0.8, 0.5, COL.steelL)
	end
	-- back: bracket handle and leather strap
	B.box(0, 11, 1, 1.2, 8, 0.8, COL.iron); B.box(0, 15, 1.6, 1.4, 1.4, 1, COL.ironD); B.box(0, 7, 1.6, 1.4, 1.4, 1, COL.ironD)
	B.box(0, 11, 2.1, 1, 5, 0.8, COL.leather)
	mdl.Parent = parent
	return mdl
end
return M
