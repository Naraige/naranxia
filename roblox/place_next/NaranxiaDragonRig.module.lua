--!nocheck
-- NaranxiaDragonRig: the dragon of the game, block for block and joint for joint (rendering/models/dragon.js buildDragon, animRig).
-- Its boxes, wing membranes and joints were exported from the game for each look (8) and stage (6) (roblox/data/dragon_N.json,
-- loaded by NaranxiaServer into Naranxia.DragonData); this module builds one on a client and poses it every frame from the flight
-- state, as the game does. Model units are the game's metres; spm is how many studs a metre is drawn (the game: DRK tiles x 4 studs).
-- Visual only: nothing here is read by the server.
local M = {}
local HS = game:GetService("HttpService")
local AS = game:GetService("AssetService")
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")

M.DRK = 1.75 / 1.5 -- tiles per metre of the model (the game: UNITK / 1.5)
M.LOOKS = { "Ash", "Ember", "Frost", "Jade", "Night", "Royal", "Obsidian", "Dawn" }
M.STAGES = { "Wyrmling", "Drake", "Wyvern", "Elder Wyvern", "Ancient", "Legend" }
M.EVS = { 0.85, 0.95, 1.04, 1.12, 1.2, 1.28 }
M.SIZE = 1.15 -- the look's size (every look keeps the default's)
-- the flame of each look (index 0 of the rider's choice keeps it) and the colours he may pick (game: DR_LOOKS flame, DR_FLAMES)
M.LOOKFLAME = { "#ff8a1f", "#ff8a1f", "#9fe8ff", "#5be37a", "#8a5cff", "#ff8a1f", "#ff5a2a", "#ffe46a" }
M.FLAMES = { false, "#ff8a1f", "#9fe8ff", "#5be37a", "#8a5cff", "#ff4a6a", "#ffe46a" }
M.SCALES = { 0, 0, 0, 0, 0, 0, 1, 3 } -- scales of fallen bosses a look asks for (Obsidian 1, Dawn 3)
function M.drEv(l) return (l >= 20 and 5) or (l >= 16 and 4) or (l >= 12 and 3) or (l >= 8 and 2) or (l >= 4 and 1) or 0 end
local function hexc(h)
	if type(h) == "number" then return Color3.fromRGB(bit32.rshift(h, 16) % 256, bit32.rshift(h, 8) % 256, h % 256) end
	local n = tonumber(string.sub(h, 2), 16) or 0
	return Color3.fromRGB(bit32.rshift(n, 16) % 256, bit32.rshift(n, 8) % 256, n % 256)
end
M.hexc = hexc
function M.flameColor(lk, fc)
	local f = M.FLAMES[(fc or 0) + 1]
	return hexc(f or M.LOOKFLAME[(lk or 0) + 1] or "#ff8a1f")
end

-- ===== data =====
local DATA, TEXD = {}, nil
local function folder() return NX:FindFirstChild("DragonData") end
function M.ready(lk)
	local f = folder()
	return f ~= nil and f:FindFirstChild("L" .. lk .. "_5") ~= nil and f:FindFirstChild("tex") ~= nil
end
-- one stage of one look (NaranxiaServer keeps one value a stage: L<look>_<stage>)
local function stage(lk, ev)
	local key = lk .. "_" .. ev
	if DATA[key] then return DATA[key] end
	local f = folder()
	local sv = f and f:FindFirstChild("L" .. key)
	local tv = f and f:FindFirstChild("tex")
	if not sv or not tv then return nil end
	local ok, v = pcall(function() return HS:JSONDecode(sv.Value) end)
	if not ok then return nil end
	if not TEXD then pcall(function() TEXD = HS:JSONDecode(tv.Value).tex end) end
	DATA[key] = v
	return v
end

-- the game's grey tile textures, drawn 8 times larger so the pixels stay sharp (a Texture is sampled smoothly)
local TEXC = {}
local function texture(id)
	if TEXC[id] ~= nil then return TEXC[id] or nil end
	TEXC[id] = false
	local t = TEXD and TEXD[id]
	if not t then return nil end
	local w, K = t.w, 8
	local ok, img = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(w * K, w * K) }) end)
	if not ok or not img then return nil end
	local buf = buffer.create(w * K * w * K * 4)
	for j = 0, w - 1 do
		for i = 0, w - 1 do
			local v = t.px[j * w + i + 1] or 255
			for b = 0, K - 1 do
				local o = ((j * K + b) * w * K + i * K) * 4
				for a = 0, K - 1 do
					buffer.writeu8(buf, o, v); buffer.writeu8(buf, o + 1, v); buffer.writeu8(buf, o + 2, v); buffer.writeu8(buf, o + 3, 255)
					o += 4
				end
			end
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(w * K, w * K), buf)
	TEXC[id] = { c = Content.fromObject(img), m = 1 / t.rep } -- m: metres one tile spans
	return TEXC[id]
end

-- ===== small maths =====
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function lerp(a, b, t) return a + (b - a) * t end
local function damp(a, b, k, dt) return a + (b - a) * (1 - math.exp(-k * dt)) end
M.clamp, M.lerp, M.damp = clamp, lerp, damp
local function qcf(q) return CFrame.new(0, 0, 0, q[1], q[2], q[3], q[4]) end
local EXYZ = CFrame.fromEulerAnglesXYZ
local function mirror(cf)
	local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
	return CFrame.new(-x, y, z, a, -b, -c, -d, e, f, -g, h, i)
end
local WFA = { 0.02, 0.42, 0.84, 1.28 }

-- ===== build =====
-- opts: lk (look), ev (stage), flame (Color3), spm (studs a metre), parent, rider (UnitTpl captain folder or nil), shadow
function M.build(o)
	local V = stage(o.lk or 0, o.ev or 0)
	if not V then return nil end
	local N, H = V.n, V.rig
	local n = #N
	local par, T, R, E, S, box, fan, flg = table.create(n), table.create(n), table.create(n), table.create(n), table.create(n), {}, {}, table.create(n)
	local mir = table.create(n, 0) -- the mirrored wing's root above this node (0: none)
	local hid = table.create(n, false)
	for i = 1, n do
		local e = N[i]
		local p = e[1] + 1
		par[i] = p
		T[i] = Vector3.new(e[2][1], e[2][2], e[2][3])
		R[i] = qcf(e[3])
		local s = e[4]
		local sx, sy, sz = 1, 1, 1
		if type(s) == "table" then sx, sy, sz = s[1], s[2], s[3] end
		if sx < 0 then mir[i] = i; sx = -sx end
		S[i] = Vector3.new(sx, sy, sz)
		flg[i] = e[5]
		if p > 0 then
			if mir[i] == 0 then mir[i] = mir[p] end
			hid[i] = hid[p] or (bit32.band(e[5], 1) ~= 0)
		else hid[i] = bit32.band(e[5], 1) ~= 0 end
		if e[6] == "b" then box[i] = { size = Vector3.new(e[7][1], e[7][2], e[7][3]), c = e[8], tx = e[9] }
		elseif e[6] == "f" then fan[i] = { pos = e[7], ix = e[8], c = e[9] } end
	end
	local rig = { n = n, par = par, T = T, R = R, E = E, S = S, mir = mir, hid = hid, H = H, spm = o.spm or 5, cy = H.cy or 1.9,
		model = Instance.new("Model"), parts = {}, pidx = {}, wedges = {}, cf = table.create(n), sc = table.create(n), flame = o.flame }
	rig.model.Name = "DragonLook"
	local function eulerOf(i)
		if not E[i] then local x, y, z = R[i]:ToEulerAnglesXYZ() E[i] = { x, y, z } end
		return E[i]
	end
	rig.eulerOf = eulerOf
	local spm = rig.spm
	-- the scale each node is drawn at (studs a model unit), to size its box: the root's spm times every scale above it
	local cum = table.create(n)
	for i = 1, n do
		local p = par[i]
		local s = S[i]
		local u = (s.X + s.Y + s.Z) / 3
		cum[i] = (p > 0 and cum[p] or spm) * u
	end
	local eyes, heat = {}, {}
	for _, k in ipairs(H.eyes or {}) do eyes[k + 1] = true end
	for _, k in ipairs(H.heatMat or {}) do heat[k + 1] = true end
	rig.heatParts, rig.eyeParts = {}, {}
	for i, b in pairs(box) do
		if not hid[i] then
			local p = Instance.new("Part")
			p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false
			p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
			p.CastShadow = o.shadow ~= false
			local pc = (par[i] > 0 and cum[par[i]] or spm)
			local s = S[i]
			local size = Vector3.new(b.size.X * s.X, b.size.Y * s.Y, b.size.Z * s.Z) * pc
			p.Size = Vector3.new(math.max(0.05, size.X), math.max(0.05, size.Y), math.max(0.05, size.Z))
			local col = hexc(b.c)
			p.Color = col
			if eyes[i] or heat[i] then p.Material = Enum.Material.Neon
			elseif bit32.band(flg[i], 2) ~= 0 then p.Material = Enum.Material.SmoothPlastic
			else
				p.Material = Enum.Material.SmoothPlastic
				-- the game's grain on the larger faces (Texture tinted by the box's colour, the game's tile size)
				local tx = b.tx > 0 and texture(b.tx)
				if tx then
					local st = tx.m * pc
					local FACES = { { Enum.NormalId.Front, size.X, size.Y }, { Enum.NormalId.Back, size.X, size.Y }, { Enum.NormalId.Left, size.Z, size.Y },
						{ Enum.NormalId.Right, size.Z, size.Y }, { Enum.NormalId.Top, size.X, size.Z }, { Enum.NormalId.Bottom, size.X, size.Z } }
					for _, fc in ipairs(FACES) do
						if fc[2] > st * 0.12 and fc[3] > st * 0.12 then
							local t = Instance.new("Texture")
							t.Face = fc[1]; t.Color3 = col
							t.StudsPerTileU = st; t.StudsPerTileV = st
							if pcall(function() t.TextureContent = tx.c end) then t.Parent = p else t:Destroy() end
						end
					end
				end
			end
			if heat[i] then rig.heatParts[#rig.heatParts + 1] = p end
			if eyes[i] then rig.eyeParts[#rig.eyeParts + 1] = { p = p, size = p.Size, i = i } end
			p.Parent = rig.model
			rig.parts[#rig.parts + 1] = p
			rig.pidx[#rig.pidx + 1] = i
		end
	end
	-- the wing membranes: each triangle of the game's flat fans drawn as two wedges, fitted every frame
	local W = {}
	for i, f in pairs(fan) do
		if not hid[i] then
			local tris = {}
			local ix = f.ix
			local nv = #f.pos / 3
			if not ix then ix = {} for k = 0, nv - 1 do ix[#ix + 1] = k end end
			local col = hexc(f.c)
			for k = 1, #ix, 3 do
				local w1, w2 = Instance.new("WedgePart"), Instance.new("WedgePart")
				for _, w in ipairs({ w1, w2 }) do
					w.Anchored = true; w.CanCollide = false; w.CanQuery = false; w.CanTouch = false; w.Color = col
					w.Material = Enum.Material.SmoothPlastic; w.CastShadow = o.shadow ~= false
					w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth
					w.Parent = rig.model
				end
				local function V3(j) return Vector3.new(f.pos[j * 3 + 1], f.pos[j * 3 + 2], f.pos[j * 3 + 3]) end
				tris[#tris + 1] = { V3(ix[k]), V3(ix[k + 1]), V3(ix[k + 2]), w1, w2 }
			end
			W[#W + 1] = { i = i, tris = tris }
		end
	end
	rig.fans = W
	-- the rider: a Captain of the game, unarmed (its meshes are the units' own, NaranxiaServer UnitTpl.captain)
	rig.rparts = {}
	if o.rider and H.rider then
		local RD = H.rider
		local MAP = { tor = "torso", head = "head", arm = "arm", armL = "armL", lL = "legL", lR = "legR" }
		local ex = RD.ex or {}
		local list = {}
		for k, nm in pairs(MAP) do if RD[k] then list[#list + 1] = { RD[k] + 1, nm } end end
		if ex.cape then list[#list + 1] = { ex.cape + 1, "cape" } end
		if ex.plume then list[#list + 1] = { ex.plume + 1, "plume" } end
		for _, it in ipairs(list) do
			local mp = o.rider:FindFirstChild(it[2])
			if mp and mp:IsA("BasePart") and not hid[it[1]] then
				local p = mp:Clone()
				local c = mp:GetAttribute("c")
				local k = cum[it[1]]
				p.Size = mp.Size * k
				p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 0
				p.Parent = rig.model
				rig.rparts[#rig.rparts + 1] = { p = p, i = it[1], off = c and (c * k) or Vector3.zero }
			end
		end
	end
	rig.cum = cum
	-- the animation's state (animRig)
	rig.wph, rig.lph, rig.wF, rig.fk = H.wph or 0, H.lph or 0, H.wF or 0.5, H.fk or 0
	rig.WP = {}
	for k, v in pairs(H.WP or {}) do rig.WP[k] = { s = qcf(v.s), e = qcf(v.e), w = qcf(v.w), fan = v.fan } end
	local g0 = rig.WP.ground
	rig.wc = { s = g0.s, e = g0.e, w = g0.w, fan = g0.fan }
	rig.wyv = H.wyv == true
	rig.tl, rig.tv = {}, {}
	for k = 1, #(H.tail or {}) do rig.tl[k] = 0; rig.tv[k] = 0 end
	rig.tph, rig.hov, rig.gear, rig.eff, rig.bob, rig.vyS = 0, 0, 0, 0, 0, 0
	rig.neck = {}
	for _, N1 in ipairs(H.neck or {}) do rig.neck[#rig.neck + 1] = { g = N1.g + 1, r0 = N1.r0, rF = N1.rF, y = 0 } end
	rig.legs = {}
	for _, L1 in ipairs(H.legs or {}) do rig.legs[#rig.legs + 1] = { t = L1.t + 1, s = L1.s + 1, f = L1.f + 1, a1 = L1.a1, a2 = L1.a2, ph = L1.ph, front = L1.front } end
	rig.wings = {}
	for _, W1 in ipairs(H.wings or {}) do
		local w = { s = W1.s + 1, e = W1.e + 1, w = W1.w + 1, f = {}, mm = {}, wg = {}, ph = W1.ph or 0 }
		for _, k in ipairs(W1.f or {}) do w.f[#w.f + 1] = k + 1 end
		for _, k in ipairs(W1.mm or {}) do w.mm[#w.mm + 1] = k + 1 end
		for _, g in ipairs(W1.wg or {}) do w.wg[#w.wg + 1] = { m = g.m + 1, da = g.da, i = g.i + 1 } end
		rig.wings[#rig.wings + 1] = w
	end
	rig.tail = {}
	for _, k in ipairs(H.tail or {}) do rig.tail[#rig.tail + 1] = k + 1 end
	rig.core = (H.core or 1) + 1
	rig.head = (H.head or 0) + 1
	rig.jaw = (H.jaw or 0) + 1
	rig.mouth = (H.mouth or 0) + 1
	rig.eyes = {}
	for _, k in ipairs(H.eyes or {}) do rig.eyes[#rig.eyes + 1] = k + 1 end
	rig.flames = {}
	for _, k in ipairs(H.flames or {}) do rig.flames[#rig.flames + 1] = k + 1 end
	rig.heatC = { hexc(H.heatC and H.heatC[1] or "#1a0f0c"), hexc(H.heatC and H.heatC[2] or "#ff8a1f") }
	if H.rider then
		local RD = H.rider
		rig.rider = { body = RD.body and RD.body + 1, head = RD.head and RD.head + 1, arm = RD.arm and RD.arm + 1, cape = RD.ex and RD.ex.cape and RD.ex.cape + 1,
			cape2 = RD.ex and RD.ex.cape2 and RD.ex.cape2 + 1 }
	end
	rig.t0 = 0
	rig.model.Parent = o.parent or workspace
	return rig
end

-- ===== pose: the game's animRig, line for line =====
local function setX(rig, i, v) local e = rig.eulerOf(i) e[1] = v rig.R[i] = EXYZ(e[1], e[2], e[3]) end
local function setXYZ(rig, i, x, y, z) local e = rig.eulerOf(i) e[1], e[2], e[3] = x, y, z rig.R[i] = EXYZ(x, y, z) end
local function getX(rig, i) return rig.eulerOf(i)[1] end
local AZ, AX, AY = Vector3.zAxis, Vector3.xAxis, Vector3.yAxis
local function aa(ax, a) return CFrame.fromAxisAngle(ax, a) end
-- s: { t, dt, flying, speed (model units a second), boost, vy, firing, aimPitch, aimYaw, turn, thrust, alt, heat, show }
function M.anim(rig, s)
	local t, dt = s.t, s.dt
	local spd = math.max(0, s.speed or 0)
	local sp = clamp(spd, 0, 40)
	local fly = s.flying
	local walk = fly and 0 or clamp(sp / 5, 0, 1.3)
	local alt = s.alt or 99
	local vy = s.vy or 0
	local hover = fly and spd < 6
	local dive = fly and vy < -4 and not s.boost
	local soar = fly and not hover and not dive and not s.thrust and vy < 1.5 and spd > 9
	rig.hov = damp(rig.hov, hover and 1 or 0, 3, dt)
	local eff
	if s.show == 2 then eff = 0.16
	elseif s.show or not fly then eff = 0
	elseif dive then eff = 0.08
	elseif soar then eff = 0.1
	else eff = clamp(0.62 + (s.boost and 0.28 or 0) + clamp(vy, 0, 8) * 0.03 + (hover and 0.18 or 0), 0, 1) end
	rig.eff = damp(rig.eff, eff, eff > rig.eff and 7 or 2.2, dt)
	local WP, c = rig.WP, rig.wc
	local tgt = (s.show == 2 and WP.mantle) or (s.show and WP.ground) or (fly and (dive and WP.dive or WP.fly)) or WP.ground
	local kk = 1 - math.exp(-(fly and 5 or 3.5) * dt)
	c.s = c.s:Lerp(tgt.s, kk); c.e = c.e:Lerp(tgt.e, kk); c.w = c.w:Lerp(tgt.w, kk)
	c.fan = lerp(c.fan, tgt.fan, kk)
	rig.wF = damp(rig.wF, s.show and 0.28 or (not fly and 0.4) or ((dive or soar) and 0.55) or (1.25 + rig.eff * 1.1 + (hover and 0.35 or 0)), 4, dt)
	rig.wph += dt * rig.wF
	local u = rig.wph - math.floor(rig.wph)
	local down = u < 0.42
	local q = down and u / 0.42 or (u - 0.42) / 0.58
	local st = down and math.cos(math.pi * q) or -math.cos(math.pi * q)
	local up = down and 0 or math.sin(math.pi * q)
	local a = rig.eff * 0.74
	local function lag(d)
		local v = u - d
		local w = v - math.floor(v)
		return w < 0.42 and math.cos(math.pi * w / 0.42) or -math.cos(math.pi * (w - 0.42) / 0.58)
	end
	local qF = aa(AZ, st * a + a * 0.1 + (soar and 0.07 or 0))
	qF = aa(AY, -st * a * 0.3 * rig.hov) * qF
	for _, W in ipairs(rig.wings) do
		local qT = qF
		local q2 = CFrame.identity
		if not fly and walk > 0.02 and rig.wyv then
			local g = rig.lph + W.ph
			q2 = aa(AX, math.sin(g) * 0.09 * math.min(walk, 1))
			qT = q2 * qT
			q2 = aa(AZ, (0.02 + math.max(0, math.cos(g)) * 0.07) * math.min(walk, 1))
			qT = q2 * qT
		end
		rig.R[W.s] = qT * c.s; rig.E[W.s] = nil
		rig.R[W.e] = c.e * EXYZ(0, up * a * 0.62, lag(0.1) * a * 0.5); rig.E[W.e] = nil
		rig.R[W.w] = c.w * EXYZ(0, up * a * 0.45, lag(0.19) * a * 0.55); rig.E[W.w] = nil
		local fy = {}
		for i = 1, #W.f do
			local e = rig.eulerOf(W.f[i])
			e[2] = WFA[i] * c.fan * (1 - up * a * 0.22)
			e[3] = lag(0.26) * a * 0.1 * i
			fy[i] = e[2]
			rig.R[W.f[i]] = EXYZ(e[1], e[2], e[3])
		end
		local kf = lerp(0.3, 1, clamp((c.fan - 0.13) / 0.8, 0, 1))
		for _, m in ipairs(W.mm) do local sv = rig.S[m] rig.S[m] = Vector3.new(sv.X, sv.Y, kf) end
		for _, g in ipairs(W.wg) do
			local sv = rig.S[g.m]
			rig.S[g.m] = Vector3.new(sv.X, sv.Y, math.sin(math.max(0.02, fy[g.i + 1] - fy[g.i])) / math.sin(g.da))
		end
	end
	rig.fk = damp(rig.fk, fly and 1 or 0, 3, dt)
	if not fly then rig.lph += dt * (1.6 + sp * 0.75) * math.min(1, walk * 3) end
	local heave = fly and -lag(0.06) * a * 0.3 or 0
	rig.bob = damp(rig.bob, heave, 14, dt)
	local br = math.sin(t * 1.25)
	local core = rig.core
	local ct = rig.T[core]
	rig.T[core] = Vector3.new(ct.X, rig.cy + (fly and rig.bob or (math.abs(math.sin(rig.lph)) * 0.09 * walk + br * 0.02)), ct.Z)
	setXYZ(rig, core, (rig.wyv and lerp(-0.1, 0, rig.fk) or 0) - 0.34 * rig.hov + (fly and lag(0.12) * a * 0.035 or math.sin(rig.lph * 2) * 0.012 * walk),
		rig.eulerOf(core)[2], fly and 0 or math.sin(rig.lph) * 0.045 * walk)
	rig.S[core] = Vector3.new(1 + br * 0.008, 1 + br * 0.012, 1)
	local gearT = (fly and not (alt < 5 and vy < 1)) and 1 or 0
	rig.gear = damp(rig.gear, gearT, gearT == 1 and 2.2 or 5, dt)
	local gk = rig.gear * (1 - 0.45 * rig.hov)
	for _, L in ipairs(rig.legs) do
		local a1 = lerp(L.a1, L.front and -0.45 or 0.95, gk)
		local a2 = lerp(L.a2, L.front and 1.95 or 0.95, gk)
		local fx = (L.front and 0.5 or 0.9) * gk
		if fly then
			a1 += math.sin(t * 1.5 + L.ph) * 0.05 + rig.bob * 0.3
			fx += (1 - gk) * 0.35
		elseif walk > 0.02 then
			local g = rig.lph + L.ph
			local lift = math.max(0, math.cos(g))
			local w1 = math.min(walk, 1)
			a1 += math.sin(g) * 0.52 * w1
			a2 += (L.front and -1 or 1) * lift * 0.6 * w1
			fx = -lift * 0.4 * w1 + math.max(0, -math.cos(g)) * 0.12 * w1
		end
		setX(rig, L.t, damp(getX(rig, L.t), a1, 11, dt))
		setX(rig, L.s, damp(getX(rig, L.s), a2, 11, dt))
		setX(rig, L.f, damp(getX(rig, L.f), -(getX(rig, L.t) + getX(rig, L.s)) + fx, 13, dt))
	end
	local n = #rig.neck
	local tn = clamp(s.turn or 0, -3.6, 3.6)
	local ay = clamp((s.aimYaw or 0) * (s.firing and 1 or 0.6) + tn * 0.12, -1.3, 1.3)
	local ap = clamp(s.aimPitch or 0, -0.7, 0.7) * (s.firing and 1 or 0.45) - 0.34 * rig.hov
	for i0, N in ipairs(rig.neck) do
		local i = i0 - 1
		N.y = damp(N.y, ay / n, 6, dt)
		setXYZ(rig, N.g,
			lerp(N.r0, N.rF, rig.fk) - ap / n + math.sin(t * 1.25 - i * 0.6) * 0.02 + ((i < 2) and rig.bob * 0.16 or ((i > n - 3) and -rig.bob * 0.16 or 0))
				+ (fly and 0 or math.sin(rig.lph * 2 - i * 0.5) * 0.02 * walk),
			N.y + math.sin(t * 0.8 - i * 0.5) * 0.018 + (fly and 0 or math.sin(rig.lph - i * 0.4) * 0.02 * walk),
			(-tn * 0.012 * (i + 1)) / n)
	end
	setX(rig, rig.head, damp(getX(rig, rig.head), s.firing and (-0.1 + math.sin(t * 34) * 0.02) or math.sin(t * 1.1) * 0.035, 10, dt))
	setX(rig, rig.jaw, damp(getX(rig, rig.jaw), s.firing and 0.6 or (0.03 + math.max(0, math.sin(t * 0.7)) * 0.05 + rig.eff * 0.05), 14, dt))
	local bl = (t % 4.3 < 0.13) and 0.12 or 1
	for _, e in ipairs(rig.eyes) do local sv = rig.S[e] rig.S[e] = Vector3.new(sv.X, bl, sv.Z) end
	rig.tph += dt * (1.1 + math.min(sp, 30) * 0.035)
	rig.vyS = damp(rig.vyS, clamp(vy, -14, 14), 4, dt)
	local amp = lerp(1.25, 0.4, clamp(sp / 26, 0, 1))
	local nT = #rig.tail
	for i0 = 1, nT do
		local i = i0 - 1
		local g = rig.tail[i0]
		local src = i == 0 and tn or rig.tl[i0 - 1]
		local srv = i == 0 and rig.vyS or rig.tv[i0 - 1]
		rig.tl[i0] = damp(rig.tl[i0], src, 9 - i * 0.36, dt)
		rig.tv[i0] = damp(rig.tv[i0], srv, 8.5 - i * 0.33, dt)
		local ry = math.sin(rig.tph - (i * 5.5) / nT) * (0.035 + (0.011 * i * 11) / nT) * (11 / nT) * amp + (rig.tl[i0] - (i == 0 and 0 or rig.tl[i0 - 1])) * 0.14
			+ rig.tl[i0] * 0.022 + (fly and 0 or -math.sin(rig.lph - i * 0.35) * 0.03 * walk)
		local r0 = (i == 0 and -0.3) or (i == 1 and -0.2) or (i < nT * 0.45 and 1.4 / nT) or (i < nT * 0.75 and 0.3 / nT) or -0.4 / nT
		local r1 = (i == 0 and (0.05 + 0.2 * rig.hov)) or (i < 4 and 0.06 * rig.hov) or -0.012
		local rx = lerp(r0, r1, rig.fk) - rig.tv[i0] * 0.0045 + (rig.tv[i0] - (i == 0 and rig.vyS or rig.tv[i0 - 1])) * 0.012
			+ math.sin(rig.tph * 0.7 - i * 0.4) * 0.01 * amp + (i < 3 and -rig.bob * 0.12 or 0)
		setXYZ(rig, g, rx, ry, rig.tl[i0] * 0.01)
	end
	if #rig.heatParts > 0 then
		local col = rig.heatC[1]:Lerp(rig.heatC[2], clamp((s.heat or 0) / 100, 0, 1) * (0.75 + 0.25 * math.sin(t * 9)))
		for _, p in ipairs(rig.heatParts) do p.Color = col end
	end
	for i, f in ipairs(rig.flames) do local k = 0.85 + 0.3 * math.abs(math.sin(t * 14 + i * 1.7)) rig.S[f] = Vector3.new(k, k, k) end
	local rd = rig.rider
	if rd then
		local wind = clamp(sp * 0.035, 0, 1)
		if rd.cape then setX(rig, rd.cape, 0.15 + wind * 0.95 + math.sin(t * 8) * 0.04 * (0.3 + wind) + rig.bob * 0.3) end
		if rd.cape2 then setX(rig, rd.cape2, wind * 0.3 + math.sin(t * 8 - 1) * 0.05 * (0.3 + wind)) end
		if rd.arm then setX(rig, rd.arm, damp(getX(rig, rd.arm), s.firing and -1.6 or (-1.05 + math.sin(t * 2.2) * 0.04 - rig.bob * 0.4), 8, dt)) end
		if rd.body then
			local e = rig.eulerOf(rd.body)
			local bx = damp(e[1], fly and (0.2 + (s.boost and 0.22 or 0) + 0.3 * rig.hov - rig.bob * 0.25) or (0.04 + math.abs(math.sin(rig.lph)) * 0.03 * walk), 5, dt)
			local bz = damp(e[3], clamp(tn * 0.05, -0.2, 0.2), 4, dt)
			setXYZ(rig, rd.body, bx, e[2], bz)
			if rd.head then
				local h = rig.eulerOf(rd.head)
				setXYZ(rig, rd.head, -bx * 0.8, damp(h[2], clamp(s.aimYaw or 0, -0.9, 0.9), 6, dt), h[3])
			end
		end
	end
end

-- ===== place: every joint's frame from the root's, then every block moved in one call =====
local BULK_P, BULK_C = {}, {}
local function wedge(a, b, c, th)
	-- the classic fit of a triangle into two wedges
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c
	elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-6 then return nil end
	right = right.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local s1 = Vector3.new(th, height, math.abs(ab:Dot(back)))
	local s2 = Vector3.new(th, height, math.abs(ac:Dot(back)))
	local c1 = CFrame.fromMatrix((a + b) / 2, right, up, back)
	local c2 = CFrame.fromMatrix((a + c) / 2, -right, up, -back)
	return s1, c1, s2, c2
end
function M.place(rig, holder)
	local n, par, T, R, S, mir = rig.n, rig.par, rig.T, rig.R, rig.S, rig.mir
	local cf, sc = rig.cf, rig.sc
	rig.cfu = rig.cfu or table.create(n)
	local cfu = rig.cfu
	local spm = rig.spm
	-- the frame of each node (studs), and the scale its children's offsets are drawn at
	for i = 1, n do
		local p = par[i]
		local s = S[i]
		local u = (s.X + s.Y + s.Z) / 3
		if p == 0 then
			cf[i] = holder * CFrame.new(0, -rig.cy * spm, 0) * CFrame.new(T[i] * spm) * R[i]
			sc[i] = spm * u
		else
			cf[i] = cf[p] * CFrame.new(T[i] * sc[p]) * R[i]
			sc[i] = sc[p] * u
		end
	end
	-- the mirrored wing: its joints were posed as a left wing; drawn reflected through its root's plane
	for i = 1, n do
		cfu[i] = cf[i]
		local m = mir[i]
		if m > 0 and m ~= i then
			local base = cf[m]
			cf[i] = base * mirror(base:ToObjectSpace(cf[i]))
		end
	end
	local k = 0
	local parts, pidx = rig.parts, rig.pidx
	for j = 1, #parts do
		k += 1
		BULK_P[k] = parts[j]
		BULK_C[k] = cf[pidx[j]]
	end
	for _, r in ipairs(rig.rparts) do
		k += 1
		BULK_P[k] = r.p
		BULK_C[k] = cf[r.i] * CFrame.new(r.off)
	end
	for j = #BULK_P, k + 1, -1 do BULK_P[j] = nil; BULK_C[j] = nil end
	workspace:BulkMoveTo(BULK_P, BULK_C, Enum.BulkMoveMode.FireCFrameChanged)
	-- sizes that move: the blinking eyes, the breathing core's boxes are too small to matter; the membranes are refitted
	for _, F in ipairs(rig.fans) do
		local i = F.i
		local base = cfu[i]
		local k0 = sc[par[i]] or spm
		local s = S[i]
		local mb = mir[i] > 0 and cfu[mir[i]] or nil
		local th = 0.04 * spm
		for _, tr in ipairs(F.tris) do
			local function wp(v)
				local l = Vector3.new(v.X * s.X, v.Y * s.Y, v.Z * s.Z) * k0
				local w = base * l
				if mb then
					local o = mb:PointToObjectSpace(w)
					w = mb * Vector3.new(-o.X, o.Y, o.Z)
				end
				return w
			end
			local a, b, c = wp(tr[1]), wp(tr[2]), wp(tr[3])
			local s1, c1, s2, c2 = wedge(a, b, c, th)
			if s1 then
				tr[4].Size = s1; tr[4].CFrame = c1
				tr[5].Size = s2; tr[5].CFrame = c2
			end
		end
	end
	-- the eyes blink (their height)
	for _, e in ipairs(rig.eyeParts) do
		local h = S[e.i].Y
		local want = Vector3.new(e.size.X, math.max(0.05, e.size.Y * h), e.size.Z)
		if e.p.Size ~= want then e.p.Size = want; e.p.CFrame = cf[e.i] end
	end
	return cf
end
-- the mouth's frame (the breath starts there)
function M.mouth(rig) return rig.cf[rig.mouth] end
function M.destroy(rig) if rig and rig.model then rig.model:Destroy() end end
return M
