--!nocheck
-- MapGenerator : portage fidele de la generation du monde de Naranxia (world/terrain.js, island.js, core/math.js)
-- Memes bruits (hs / fb), meme relief (baseHW), memes lissages (smMode, smThin, tfFlat), memes forets, rochers et or.
-- Sans pont ni portail. Meme graine = meme monde.
-- Ecarts voulus : IslandRadius plus petit que les 340 tuiles du jeu (monde plus court a generer), pas de routes,
-- pas de chateau pose (juste son emplacement plat), et les eboulis au pied des falaises (cliffFoot) ne sont pas portes.
local MapGenerator = {}

MapGenerator.Config = {
	IslandRadius = 260, -- tuiles ; 340 = taille du jeu
	Block = 4, -- studs par tuile
	Trees = false,
	-- RAVINE (the King: "une map dans un ravin en ligne droite avec le chateau au bout et les zombies qui viennent par vagues"):
	-- a straight gorge between high rock walls, the castle in a round basin at its closed end, the dead coming down it
	Ravine = true,
	RavineLen = 110, -- tiles from the castle to the gorge's far end
}

local Terrain = workspace.Terrain
local M = Enum.Material

local TW, TH = 2250, 1250
local LAND, BED, WLV, ROCKH, SNOW = 12, 7, 11.92, 23, 33
local CHALF = 10
local ISL_SEA = 0.93
local FT, WOOD_EDGE = 120, 0.08
local CX, CY = TW // 2, TH // 2
local LAKES = false -- true : lacs et rivieres comme dans le jeu
local CLIFFS = false -- true : falaises sur la cote comme dans le jeu

-- ===== core/math.js =====
local TWO32 = 4294967296
local function split(c)
	return c % 65536, math.floor(c / 65536)
end
local K1l, K1h = split(0x27d4eb2d)
local K2l, K2h = split(0x165667b1)
local K3l, K3h = split(0x2c1b3c6d)
local K4l, K4h = split(0x85ebca6b)
local K5l, K5h = split(0xc2b2ae35)
local bxor, rshift = bit32.bxor, bit32.rshift
local function mul(a, bl, bh)
	return (a * bl + ((a * bh) % 65536) * 65536) % TWO32
end
local function hs(x, y, s)
	local xi = x * 16
	xi = xi - xi % 1
	local yi = y * 16
	yi = yi - yi % 1
	local si = s * 1024
	si = si - si % 1
	local h = bxor(mul(xi % TWO32, K1l, K1h), mul(yi % TWO32, K2l, K2h), mul(si % TWO32, K3l, K3h))
	h = bxor(h, rshift(h, 15))
	h = mul(h, K4l, K4h)
	h = bxor(h, rshift(h, 13))
	h = mul(h, K5l, K5h)
	h = bxor(h, rshift(h, 16))
	return h / TWO32
end
local floor = math.floor
-- HSMEMO: each lattice corner's hash is computed once per seed offset and remembered (63M reads, under 1M distinct corners)
local HSC = {}
local function vn(x, y, s)
	local xi, yi = floor(x), floor(y)
	local xf, yf = x - xi, y - yi
	local u, v = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
	local t = HSC[s]
	if not t then t = {} HSC[s] = t end
	local k = xi * 65536 + yi
	local a = t[k] if a == nil then a = hs(xi, yi, s) t[k] = a end
	local b = t[k + 65536] if b == nil then b = hs(xi + 1, yi, s) t[k + 65536] = b end
	local c = t[k + 1] if c == nil then c = hs(xi, yi + 1, s) t[k + 1] = c end
	local d = t[k + 65537] if d == nil then d = hs(xi + 1, yi + 1, s) t[k + 65537] = d end
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
end
local function fb(x, y, s)
	return vn(x, y, s) * 0.6 + vn(x * 2.1, y * 2.1, s + 9) * 0.3 + vn(x * 4.3, y * 4.3, s + 19) * 0.1
end
local function rnd(v)
	return floor(v + 0.5)
end

-- ===== etat du monde =====
local SEED, P, ISLR, SC, HEART, FADE
local last = os.clock()
-- PACE10: a few ms of work per frame (the title and the clients stay smooth while the island is made)
local MGB = workspace:GetAttribute("MGBudget") or 0.010
local function pace()
	if os.clock() - last > MGB then
		task.wait()
		last = os.clock()
	end
end
-- MGTIME: wall time of each phase (first word of the status), written as MG_<phase> in ms when the map is done
local MGT, MGPH, MGT0 = {}, nil, 0
local function report(txt)
	local now, ph = os.clock(), txt:match("^%S+")
	if MGPH then MGT[MGPH] = (MGT[MGPH] or 0) + (now - MGT0) end
	MGPH, MGT0 = ph, now
	if ph == "fini" then
		for k, v in pairs(MGT) do workspace:SetAttribute("MG_" .. k, math.floor(v * 1000)) end
		table.clear(MGT)
		MGPH = nil
	end
	workspace:SetAttribute("MapGenStatus", txt)
end

-- ===== island.js (sans pont : le rivage est partout naturel) =====
local SHAPE_A, SHAPE_S = 0, 1
local LOBE = { 0, 0 }
local function ellN(x, y)
	local dx, dy = x - TW / 2, y - TH / 2
	local c, sn = math.cos(SHAPE_A), math.sin(SHAPE_A)
	local u, v = (dx * c + dy * sn) / SHAPE_S, (-dx * sn + dy * c) * SHAPE_S
	local n1 = math.sqrt(u * u + v * v) / ISLR
	local ex, ey = dx - LOBE[1], dy - LOBE[2]
	local n2 = math.sqrt(ex * ex + ey * ey) / (ISLR * 0.55)
	return math.min(n1, n2)
end
local function islandN(x, y)
	return ellN(x, y)
		+ (fb(x * 0.0045, y * 0.0045, SEED + 1700) - 0.5) * 0.85
		+ (fb(x * 0.009, y * 0.009, SEED + 1720) - 0.5) * 0.28
		+ (fb(x * 0.018, y * 0.018, SEED + 1750) - 0.5) * 0.1
end
local function islandCore(x, y)
	local r = HEART + (fb(x * 0.012, y * 0.012, SEED + 1800) - 0.5) * 70 * SC
	local t = math.max(0, math.min(1, (math.sqrt((x - TW / 2) ^ 2 + (y - TH / 2) ^ 2) - r) / FADE))
	return 1 - t * t * (3 - 2 * t)
end
local function islandCliff(x, y, n, core)
	if n < ISL_SEA - 0.045 or n > ISL_SEA then
		return 0
	end
	local m = (fb(x * 0.0038 + 31, y * 0.0038, SEED + 1900) - 0.55) / 0.07
	if m <= 0 then
		return 0
	end
	local k = math.min(1, m) * math.min(1, (n - (ISL_SEA - 0.045)) / 0.028) * (1 - core)
	return rnd(k * (4 + 3 * fb(x * 0.02, y * 0.02, SEED + 1950)))
end

-- ===== terrain.js : baseHW =====
local function baseHW(x, y)
	local sd = SEED
	local fx, fy = x * 0.011, y * 0.011
	local wx = x + (fb(fx, fy, sd + 700) - 0.5) * 34
	local wy = y + (fb(fx, fy, sd + 710) - 0.5) * 34
	local mm = fb(wx * P.fq, wy * P.fq, sd + 400)
	local r = 1 - math.abs(fb(wx * 0.02, wy * 0.02, sd + 300) * 2 - 1)
	local dt = fb(x * 0.2, y * 0.2, sd + 500)
	local bn = fb(x * 0.02, y * 0.02, sd + 20)
	local up = math.max(0, mm - P.mt)
	local u = math.min(1.25, up / 0.22)
	local E = math.max(
		0,
		u * math.sqrt(math.sqrt(u)) * P.am * 17 + math.max(0, r - P.rg) * P.am * 55 + (dt - 0.5) * 2 * math.min(1, u * 3)
	)
	local h = LAND + (bn < 0.36 and -1 or (bn > 0.64 and 1 or 0)) + (E < 4 and rnd(E) or 4 + 2 * rnd((E - 4) / 2))
	local core = islandCore(x, y)
	if core > 0 then
		h = LAND + rnd((h - LAND) * (1 - core))
	end
	-- NOLAKENOISE: the lake and river noises are read only when lakes are on (with LAKES = false they changed nothing)
	local lk, rv1, rv2 = 1, 1, 1
	if LAKES then
		lk = fb(x * 0.0042, y * 0.0042, sd + 1300)
		rv1 = math.abs(fb(x * 0.0065, y * 0.0065, sd + 900) - 0.5)
		rv2 = math.abs(fb(x * 0.011, y * 0.011, sd + 950) - 0.5)
	end
	local rw = 0.012 + P.rv * 0.5
	local water = LAKES and (lk < 0.27 - (P.wl - 0.28) * 0.4)
	if LAKES and not water and h < LAND + 9 and (rv1 < rw or (rv2 < rw * 0.55 and lk < 0.42)) then
		water = true
	end
	local n
	if core > 0.15 then
		water = false
	else
		n = islandN(x, y)
		if not water and n > ISL_SEA then
			water = true
		end
	end
	if not water and core <= 0 then
		n = n or islandN(x, y)
		if CLIFFS then
			h += islandCliff(x, y, n, core)
		end
	end
	return h, water
end

local function csiteh(x, y)
	local hh = {}
	for j = -2, 2 do
		for i = -2, 2 do
			hh[#hh + 1] = (baseHW(x + i, y + j))
		end
	end
	table.sort(hh)
	return math.max(LAND, math.min(ROCKH - 2, hh[13]))
end

-- ===== lissages (smMode, smThin) sur toute la grille =====
local SMC = table.create(512, 0)

local function smMode(S, N5, N7, W, r)
	local O = table.clone(S)
	for y = r, W - r - 1 do
		for x = r, W - r - 1 do
			local q = y * W + x + 1
			if not N7[q] then
				for j = -W, W, W do
					for i = -1, 1 do
						local p = q + j + i
						if not N5[p] then
							local v = S[p]
							SMC[v] += 1
						end
					end
				end
				local c0 = S[q]
				local bv, bc = c0, SMC[c0]
				for j = -W, W, W do
					for i = -1, 1 do
						local p = q + j + i
						if not N5[p] then
							local v = S[p]
							local c = SMC[v]
							if c > bc or (c == bc and bv ~= c0 and v < bv) then
								bc = c
								bv = v
							end
						end
					end
				end
				for j = -W, W, W do
					for i = -1, 1 do
						local p = q + j + i
						if not N5[p] then
							SMC[S[p]] = 0
						end
					end
				end
				O[q] = bv
			end
		end
		pace()
	end
	return O
end

local function smThin(S, N5, N7, W, r)
	local O = table.clone(S)
	local I = table.create(W * W, 0)
	for y = r - 1, W - r do
		for x = r - 1, W - r do
			local q = y * W + x + 1
			if not N5[q] then
				local h = S[q]
				local ok = 1
				for j = -W, W, W do
					for i = -1, 1 do
						local p = q + j + i
						if not N5[p] and S[p] ~= h then
							ok = 0
							break
						end
					end
					if ok == 0 then
						break
					end
				end
				I[q] = ok
			end
		end
		pace()
	end
	for y = r, W - r - 1 do
		for x = r, W - r - 1 do
			local q = y * W + x + 1
			if not N7[q] then
				local h = S[q]
				local sup = 0
				for j = -W, W, W do
					for i = -1, 1 do
						local p = q + j + i
						if I[p] == 1 and S[p] == h and not N5[p] then
							sup = 1
							break
						end
					end
					if sup == 1 then
						break
					end
				end
				if sup == 0 then
					for j = -W, W, W do
						for i = -1, 1 do
							local p = q + j + i
							if not N5[p] and S[p] ~= h then
								SMC[S[p]] += 1
							end
						end
					end
					local bv, bc = -1, 0
					for j = -W, W, W do
						for i = -1, 1 do
							local p = q + j + i
							if not N5[p] and S[p] ~= h then
								local v = S[p]
								local c = SMC[v]
								if c > bc or (c == bc and v < bv) then
									bc = c
									bv = v
								end
							end
						end
					end
					for j = -W, W, W do
						for i = -1, 1 do
							local p = q + j + i
							if not N5[p] then
								SMC[S[p]] = 0
							end
						end
					end
					if bv >= 0 then
						O[q] = bv
					end
				end
			end
		end
		pace()
	end
	return O
end

-- ===== generation de la grille de hauteurs =====
local function buildWorld(cfg)
	local half = math.ceil(1.6 * ISLR) + 12
	local W = half * 2
	local X0, Y0 = CX - half, CY - half
	local RH, WATER, CAST = table.create(W * W, 0), table.create(W * W, true), table.create(W * W, false)
	local hc = csiteh(CX, CY)
	local far = ISL_SEA + 0.4
	for y = 0, W - 1 do
		local gy = Y0 + y
		for x = 0, W - 1 do
			local gx = X0 + x
			local q = y * W + x + 1
			local cheb = math.max(math.abs(gx - CX), math.abs(gy - CY))
			if cheb <= CHALF + 3 then
				RH[q], WATER[q], CAST[q] = hc, false, true
			else
				local rawN = ellN(gx, gy)
				if rawN > far then
					RH[q] = LAND
				else
					local h, w = baseHW(gx, gy)
					RH[q] = math.max(0, math.min(255, h))
					WATER[q] = w
				end
			end
		end
		if y % 4 == 0 then
			report("relief " .. floor(y / W * 100) .. "%")
		end
		pace()
	end

	report("nettoyage")
	do
		local count = 0
		local function tick()
			count += 1
			if count % 2048 == 0 then -- SOFTGEN: pace() keeps its 10 ms a frame (30000 steps ran past it)
				pace()
			end
		end
		local reach = table.create(W * W, false)
		local queue, qh = {}, 1
		for i = 0, W - 1 do
			for _, q in ipairs({ i + 1, (W - 1) * W + i + 1, i * W + 1, i * W + W }) do
				if WATER[q] and not reach[q] then
					reach[q] = true
					queue[#queue + 1] = q
				end
			end
		end
		while qh <= #queue do
			local a = queue[qh]
			qh += 1
			tick()
			local ax, ay = (a - 1) % W, (a - 1) // W
			local nb = {}
			if ax > 0 then nb[#nb + 1] = a - 1 end
			if ax < W - 1 then nb[#nb + 1] = a + 1 end
			if ay > 0 then nb[#nb + 1] = a - W end
			if ay < W - 1 then nb[#nb + 1] = a + W end
			for _, b in ipairs(nb) do
				if WATER[b] and not reach[b] then
					reach[b] = true
					queue[#queue + 1] = b
				end
			end
		end
		for q = 1, W * W do
			if q % 8192 == 0 then pace() end -- SOFTGEN
			if WATER[q] and not reach[q] then
				WATER[q] = false
				RH[q] = LAND
			end
		end
		-- les bras d'eau etroits et les poches reliees a la mer par un fil deviennent terre
		local NB = { 0, 0, 0, 0 }
		local function neigh(a)
			local ax, ay = (a - 1) % W, (a - 1) // W
			local n = 0
			if ax > 0 then n += 1; NB[n] = a - 1 end
			if ax < W - 1 then n += 1; NB[n] = a + 1 end
			if ay > 0 then n += 1; NB[n] = a - W end
			if ay < W - 1 then n += 1; NB[n] = a + W end
			return n
		end
		local dist = table.create(W * W, -1)
		local qd, hd2 = {}, 1
		for q = 1, W * W do
			if q % 8192 == 0 then pace() end -- SOFTGEN
			if not WATER[q] then
				dist[q] = 0
				qd[#qd + 1] = q
			end
		end
		while hd2 <= #qd do
			local a = qd[hd2]
			hd2 += 1
			tick()
			local n = neigh(a)
			for k = 1, n do
				local b = NB[k]
				if dist[b] < 0 then
					dist[b] = dist[a] + 1
					qd[#qd + 1] = b
				end
			end
		end
		local keep, step = table.create(W * W, false), table.create(W * W, 0)
		local core, ch = {}, 1
		for i = 0, W - 1 do
			for _, q in ipairs({ i + 1, (W - 1) * W + i + 1, i * W + 1, i * W + W }) do
				if WATER[q] and dist[q] >= 4 and not keep[q] then
					keep[q] = true
					core[#core + 1] = q
				end
			end
		end
		while ch <= #core do
			local a = core[ch]
			ch += 1
			tick()
			local n = neigh(a)
			for k = 1, n do
				local b = NB[k]
				if WATER[b] and dist[b] >= 4 and not keep[b] then
					keep[b] = true
					core[#core + 1] = b
				end
			end
		end
		local grow, gh = {}, 1
		for i = 1, #core do
			grow[i] = core[i]
		end
		while gh <= #grow do
			local a = grow[gh]
			gh += 1
			tick()
			if step[a] < 4 then
				local n = neigh(a)
				for k = 1, n do
					local b = NB[k]
					if WATER[b] and not keep[b] then
						keep[b] = true
						step[b] = step[a] + 1
						grow[#grow + 1] = b
					end
				end
			end
		end
		for q = 1, W * W do
			if q % 8192 == 0 then pace() end -- SOFTGEN
			if WATER[q] and not keep[q] then
				WATER[q] = false
				RH[q] = LAND
			end
		end
		local lab2 = table.create(W * W, 0)
		local best, bestSize, nl2 = 0, 0, 0
		for q0 = 1, W * W do
			if q0 % 8192 == 0 then pace() end -- SOFTGEN
			if not WATER[q0] and lab2[q0] == 0 then
				nl2 += 1
				lab2[q0] = nl2
				local list, hd = { q0 }, 1
				while hd <= #list do
					local a = list[hd]
					hd += 1
					tick()
					local ax, ay = (a - 1) % W, (a - 1) // W
					local nb = {}
					if ax > 0 then nb[#nb + 1] = a - 1 end
					if ax < W - 1 then nb[#nb + 1] = a + 1 end
					if ay > 0 then nb[#nb + 1] = a - W end
					if ay < W - 1 then nb[#nb + 1] = a + W end
					for _, b in ipairs(nb) do
						if not WATER[b] and lab2[b] == 0 then
							lab2[b] = nl2
							list[#list + 1] = b
						end
					end
				end
				if #list > bestSize then
					best, bestSize = nl2, #list
				end
			end
		end
		for q = 1, W * W do
			if q % 8192 == 0 then pace() end -- SOFTGEN
			if not WATER[q] and lab2[q] ~= best then
				WATER[q] = true
			end
		end
	end

	local N5, N7 = table.create(W * W, false), table.create(W * W, false)
	for q = 1, W * W do
		if q % 8192 == 0 then pace() end -- SOFTGEN
		N5[q] = WATER[q]
		N7[q] = WATER[q] or CAST[q]
	end
	report("lissage 1/4")
	local A = smMode(RH, N5, N7, W, 1)
	report("lissage 2/4")
	A = smThin(A, N5, N7, W, 2)
	report("lissage 3/4")
	A = smMode(A, N5, N7, W, 3)
	report("lissage 4/4")
	A = smMode(A, N5, N7, W, 4)

	-- etape finale de smChunk : rivages, terrasses a cote de l'eau
	local SMH, SFL = table.create(W * W, 0), table.create(W * W, 0)
	for y = 3, W - 4 do
		for x = 3, W - 4 do
			local q = y * W + x + 1
			if WATER[q] then
				local sh = not (WATER[q - 1] and WATER[q + 1] and WATER[q - W] and WATER[q + W])
				SMH[q] = sh and (LAND - 1) or BED
				SFL[q] = sh and 4 or 0
			else
				local fl = CAST[q] and 1 or 0
				local h = CAST[q] and RH[q] or A[q]
				local d = 3
				for j = -2, 2 do
					for p = -2, 2 do
						if WATER[q + j * W + p] then
							local c = math.max(math.abs(j), math.abs(p))
							if c < d then
								d = c
							end
						end
					end
				end
				if d == 1 then
					if h <= LAND + 2 then
						h = LAND
					end
					fl += 4
				elseif d == 2 then
					if h < LAND then
						h = LAND
					end
					fl += 8
				end
				SMH[q] = h
				SFL[q] = fl
			end
		end
		if y % 6 == 0 then
			pace()
		end
	end
	for q = 1, W * W do
		if q % 8192 == 0 then pace() end -- SOFTGEN
		if SMH[q] == 0 then
			SMH[q] = BED
		end
	end

	-- tfFlat : plateaux ou fosses de moins de FT tuiles prennent la hauteur de la grande terrasse autour
	report("aplanissement")
	local HT = table.clone(SMH)
	local lab = table.create(W * W, 0)
	local comps, size = {}, {}
	local nl = 0
	local function okAt(q)
		return not WATER[q] and SMH[q] < ROCKH
	end
	for y = 3, W - 4 do
		for x = 3, W - 4 do
			local q0 = y * W + x + 1
			if lab[q0] == 0 and okAt(q0) then
				nl += 1
				local id, h = nl, SMH[q0]
				lab[q0] = id
				local tiles = { q0 }
				local hd = 1
				while hd <= #tiles do
					local a = tiles[hd]
					hd += 1
					local ax = (a - 1) % W
					local ay = (a - 1) // W
					local nb = { a - 1, a + 1, a - W, a + W }
					for k = 1, 4 do
						local b = nb[k]
						if lab[b] == 0 and ax > 1 and ax < W - 2 and ay > 1 and ay < W - 2 and okAt(b) and SMH[b] == h then
							lab[b] = id
							tiles[#tiles + 1] = b
						end
					end
				end
				size[id] = #tiles
				if #tiles < FT then
					comps[id] = tiles
				end
			end
		end
		if y % 6 == 0 then
			pace()
		end
	end
	local function big(id)
		return size[id] >= FT
	end
	local tgt = {}
	local function target(id0)
		local r = tgt[id0]
		if r ~= nil then
			return r
		end
		local V, mn = {}, 999
		for _, a in ipairs(comps[id0]) do
			local nb = { a - 1, a + 1, a - W, a + W }
			for k = 1, 4 do
				local b = nb[k]
				if lab[b] ~= id0 and not WATER[b] then
					local hh = SMH[b]
					if hh < mn then
						mn = hh
					end
					if lab[b] ~= 0 and big(lab[b]) then
						V[hh] = (V[hh] or 0) + 1
					end
				end
			end
		end
		local bv, bc = -1, 0
		for hh, c in pairs(V) do
			if c > bc or (c == bc and hh < bv) then
				bc = c
				bv = hh
			end
		end
		r = bv >= 0 and bv or (mn < 999 and mn or -1)
		tgt[id0] = r
		return r
	end
	for q = 1, W * W do
		if q % 8192 == 0 then pace() end -- SOFTGEN
		if not WATER[q] and SFL[q] % 4 == 0 and SMH[q] < ROCKH then
			local id0 = lab[q]
			if id0 ~= 0 and not big(id0) then
				local t = target(id0)
				if t >= 0 then
					HT[q] = t
				end
			end
		end
	end
	for q = 1, W * W do
		if q % 8192 == 0 then pace() end -- SOFTGEN
		if not WATER[q] and HT[q] < LAND then
			HT[q] = LAND
		end
	end
	return { W = W, X0 = X0, Y0 = Y0, HT = HT, FL = SFL, WATER = WATER }
end

-- RAVINE: the gorge's heights, tile by tile (the same grid buildWorld returns: no water, no flags). The castle stands at the
-- grid's centre (CX, CY) in a basin 40 tiles round; the gorge runs from it towards +y (the server's +z, the side the dead come from,
-- NaranxiaServer addLane), 13 tiles each side of its middle, its walls wavering a little; outside, the rock climbs in steps to
-- cliffs 15 to 19 blocks over the floor; the gorge is closed behind the castle and past its far end
local function buildRavine(cfg)
	local L = cfg.RavineLen or 110
	local half = L + 24
	local W = half * 2
	local X0, Y0 = CX - half, CY - half
	local HT, FL, WATER = table.create(W * W, LAND), table.create(W * W, 0), table.create(W * W, false)
	local FLOOR = LAND + 1
	local BR = 40
	for y = 0, W - 1 do
		local dy = Y0 + y - CY
		-- the gorge's half width at this row (tiles): the basin, a narrowing throat, then the straight gorge
		-- (QA: the basin is 40 tiles round: the steward's houses are 12 tiles, its farms 16, its barracks 24: in 30 they found no room)
		local hw
		if dy < -BR - 2 or dy > L then hw = -1
		elseif dy <= BR * 0.8 then hw = math.sqrt(math.max(0, (BR + 2) ^ 2 - math.max(0, -dy) ^ 2 * 0.9)) * 0.95
		elseif dy <= BR * 0.8 + 18 then local k = (dy - BR * 0.8) / 18 hw = BR + (13 - BR) * (k * k * (3 - 2 * k))
		else hw = 13 end
		for x = 0, W - 1 do
			local dx = X0 + x - CX
			local q = y * W + x + 1
			local wig = (fb((X0 + x) * 0.06, (Y0 + y) * 0.06, SEED + 811) - 0.5) * 5
			local ex = math.abs(dx) - (hw + ((dy > BR * 0.8 + 10) and wig or wig * 0.4))
			-- past the far end and behind the castle, the walls close the gorge
			if dy > L then ex = math.max(ex, (dy - L) * 1.0 + 1) end
			if dy < -BR - 2 then ex = math.max(ex, (-BR - 2 - dy) + 1) end
			if hw < 0 then ex = math.max(ex, 1) end
			local h
			if ex <= 0 then
				-- the floor: flat, now and then one block higher along the walls' feet (a little relief, no step on the way)
				h = FLOOR
				if ex > -3 and fb((X0 + x) * 0.11, (Y0 + y) * 0.11, SEED + 812) > 0.62 then h = FLOOR + 1 end
			else
				-- the rock: a scree step, then the cliff, its top rolling between 15 and 19 blocks over the floor
				local top = FLOOR + 15 + math.floor(fb((X0 + x) * 0.04, (Y0 + y) * 0.04, SEED + 813) * 5)
				if ex < 2 then h = FLOOR + 2
				elseif ex < 4 then h = FLOOR + 5
				else h = top end
			end
			HT[q] = h
		end
		if y % 8 == 0 then pace() end
	end
	-- the castle's square is flat (CHALF + 3 round the centre)
	for y = -(CHALF + 3), CHALF + 3 do
		for x = -(CHALF + 3), CHALF + 3 do
			HT[(CY - Y0 + y) * W + (CX - X0 + x) + 1] = FLOOR
		end
	end
	return { W = W, X0 = X0, Y0 = Y0, HT = HT, FL = FL, WATER = WATER }
end

-- ===== ressources (genChunk) : forets, rochers, or =====
local function resourceAt(gx, gy, h, fl)
	local sd = SEED
	if fl ~= 0 then
		if fl == 8 and h <= LAND + 1 and hs(gx, gy, sd + 21) < 0.012 * P.gd then
			return 4
		end
		return 0
	end
	if math.max(math.abs(gx - CX), math.abs(gy - CY)) < CHALF + 16 then
		return 0
	end
	local open = islandCore(gx, gy)
	local al = h - LAND
	local f = fb(gx * 0.06, gy * 0.06, sd + 50)
	local d = (f - P.tr) / WOOD_EDGE - open * 1.6
	if d > 0 and al < 14 and hs(gx, gy, sd + 11) < math.min(0.92, d * 0.95 + 0.4) then
		return 2
	end
	if al < 12 and hs(gx, gy, sd + 12) < P.tc * 0.25 * (1 - 0.7 * open) then
		return 2
	end
	local so = fb(gx * 0.11, gy * 0.11, sd + 70)
	local sth = 0.76 - math.min(0.06, math.max(0, al) * 0.01) + open * 0.012
	if so > sth and hs(gx, gy, sd + 13) < math.min(0.9, (so - sth) * 14 + 0.45) then
		if so > sth + 0.06 - open * 0.035 and hs(gx, gy, sd + 20) < (0.2 + 0.45 * open) * P.gd then
			return 4
		end
		return 3
	end
	if al >= 1 and fb(gx * 0.05, gy * 0.05, sd + 60) > 0.745 and hs(gx, gy, sd + 14) < 0.6 * P.gd then
		return 4
	end
	if al >= 4 and hs(gx, gy, sd + 16) < 0.003 * P.gd then
		return 4
	end
	if al >= 3 and hs(gx, gy, sd + 19) < 0.001 + 0.0004 * al then
		return 3
	end
	return 0
end

-- ===== rendu en blocs =====
local SP = Enum.Material.SmoothPlastic
local COLORS = {
	{ Color3.fromRGB(145, 162, 63), SP }, -- 1 herbe (the game's yellow meadow green, measured on its picture)
	{ Color3.fromRGB(122, 90, 62), SP }, -- 2 terre
	{ Color3.fromRGB(232, 214, 160), SP }, -- 3 sable
	{ Color3.fromRGB(118, 120, 128), SP }, -- 4 roche
	{ Color3.fromRGB(246, 249, 252), SP }, -- 5 neige
	{ Color3.fromRGB(65, 87, 99), SP }, -- 6 deep bed: the game's grey bed (0.5, 0.5, 0.52) under its teal depth tint (0.09, 0.24, 0.3)
	{ Color3.fromRGB(101, 86, 69), SP }, -- 7 shallow bed: DIRT under the depth tint
	{ Color3.fromRGB(130, 162, 61), SP }, -- 8 lush grass: the game's grass varies by dryness (GRASS -> red up, same green), not by brightness
	{ Color3.fromRGB(160, 162, 66), SP }, -- 9 dry grass
}
local SIDE = { 2, 2, 3, 4, 4, 6, 7, 2, 2 }
-- the game's block kinds (rendering/blocks.js: 20 + kind) of the keys, for the textures drawn by the clients
TKIND = { 21, 22, 24, 23, 25, 23, 22, 21, 21 }
-- topCol: grass high up fades to a grey green from 8 levels above the land (full at 20), the same rectangles, one colour per level
local HILL = Color3.fromRGB(140, 146, 100)
local function colAt(key, L)
	local c = COLORS[key][1]
	if key == 1 or key == 8 or key == 9 then
		local t = (L - LAND - 8) / 12
		if t > 0 then return c:Lerp(HILL, math.min(1, t)) end
	end
	return c
end

local function block(cx, cy, cz, sx, sy, sz, color, mat)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(sx, sy, sz)
	p.Position = Vector3.new(cx, cy, cz)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	return p
end

function MapGenerator.generate(seed, config)
	if workspace:GetAttribute("MapBusy") then
		return nil
	end
	workspace:SetAttribute("MapBusy", true)
	local MGSTART = os.clock()
	HSC = {}
	seed = seed or math.random(1, 1000000)
	local cfg = {}
	for k, v in pairs(MapGenerator.Config) do
		cfg[k] = v
	end
	if config then
		for k, v in pairs(config) do
			cfg[k] = v
		end
	end
	local B = cfg.Block
	-- graine et parametres du monde, dans l'ordre de rollWorld
	local rng = Random.new(seed)
	SEED = rng:NextNumber() * 500
	-- the number the picker shows (game: Map # = SEED * 1000 | 0)
	workspace:SetAttribute("MapNum", math.floor(SEED * 1000))
	P = {
		fq = 0.009 + rng:NextNumber() * 0.007,
		wl = 0.26 + rng:NextNumber() * 0.05,
		mt = 0.58 + rng:NextNumber() * 0.06,
		rv = 0.008 + rng:NextNumber() * 0.006,
		rg = 0.93 + rng:NextNumber() * 0.03,
		am = 0.6 + rng:NextNumber() * 0.4,
		tr = 0.5 + rng:NextNumber() * 0.2,
		gd = 0.8 + rng:NextNumber() * 0.5,
		tc = 0.003 + rng:NextNumber() * 0.01,
	}
	P.mt = P.mt - 0.1
	P.am = math.max(P.am, 1.25)
	ISLR = cfg.IslandRadius
	SHAPE_A = hs(3, 5, SEED + 77) * math.pi
	SHAPE_S = 1.12 + 0.12 * hs(4, 6, SEED + 78)
	local a2 = SHAPE_A + math.pi / 2 + (hs(5, 7, SEED + 79) - 0.5) * 1.6
	LOBE[1], LOBE[2] = math.cos(a2) * 0.7 * ISLR, math.sin(a2) * 0.7 * ISLR
	SC = ISLR / 340
	HEART, FADE = 135 * SC * 0.35, 45 * SC
	workspace:SetAttribute("MapSeed", seed)
	Terrain:Clear()
	-- the game's water (materials.js matWater: tile colour (0.26, 0.34, 0.36), opacity 0.84, waves of 0.025 tile); seen lit about RGB 141, 176, 185
	Terrain.WaterColor = Color3.fromRGB(84, 140, 150)
	Terrain.WaterTransparency = 0.16
	Terrain.WaterReflectance = 0.3
	Terrain.WaterWaveSize = 0.05
	Terrain.WaterWaveSpeed = 6
	local old = workspace:FindFirstChild("VoxelWorld")
	if old then
		old:Destroy()
	end

	local Wd = cfg.Ravine and buildRavine(cfg) or buildWorld(cfg)
	workspace:SetAttribute("Ravine", cfg.Ravine == true) -- RAVINE: the server and the steward keep the castle at the gorge's end
	workspace:SetAttribute("RavineLen", cfg.Ravine and (cfg.RavineLen or 110) * B or nil)
	local W, X0, Y0, HT, FL, WATER = Wd.W, Wd.X0, Wd.Y0, Wd.HT, Wd.FL, Wd.WATER
	local SHIFT = (LAND - WLV) * 4 -- l'eau affleure juste sous la terre, comme dans le jeu (WLV = LAND - 0.08)

	-- eau : un bloc d'eau de terrain sur toute la carte (on peut nager), sa surface au niveau WLV
	report("eau")
	local waterTop = 12 * 4 -- haut du dernier voxel d'eau (multiple de 4) ; les blocs sont decales pour l'afficher a WLV
	local tile = 32
	for a = 0, cfg.Ravine and -1 or (W - 1), tile do -- (RAVINE: no water under the gorge)
		for b = 0, W - 1, tile do
			local w, d = math.min(tile, W - a), math.min(tile, W - b)
			local cx = (X0 + a + w / 2 - CX) * B
			local cz = (Y0 + b + d / 2 - CY) * B
			Terrain:FillBlock(CFrame.new(cx, waterTop - 12, cz), Vector3.new(w * B, 24, d * B), M.Water)
		end
		task.wait()
	end

	-- LATEPARENT: the world is built out of the workspace (MERGEUP resizes touch no live part) and parented once, at the end
	local folder = Instance.new("Folder")
	folder.Name = "VoxelWorld"

	-- cles de dessus par tuile
	local TK = table.create(W * W, 1)
	local minNb = table.create(W * W, 0)
	local maxL = 0
	for y = 1, W - 2 do
		for x = 1, W - 2 do
			local q = y * W + x + 1
			local h = HT[q]
			if h > maxL then
				maxL = h
			end
			local m = math.min(HT[q - 1], HT[q + 1], HT[q - W], HT[q + W])
			minNb[q] = m
			local key
			if WATER[q] then
				key = (h == LAND - 1) and 7 or 6
			elseif (FL[q] // 4) % 4 >= 1 and h <= LAND + 1 then
				key = 3 -- plage : la terre a cote de l'eau
			elseif h >= SNOW then
				key = 5
			elseif h >= ROCKH then
				key = 4
			else
				local v = fb((X0 + x) * 0.03, (Y0 + y) * 0.03, SEED + 5000)
				key = (v < 0.42) and 8 or ((v > 0.6) and 9 or 1)
			end
			TK[q] = key
		end
		if y % 8 == 0 then
			pace()
		end
	end

	-- niveaux : seules les faces visibles (dessus, et flancs au-dessus d'un voisin plus bas)
	local bucketQ, bucketK = {}, {}
	for L = BED - 1, maxL do
		bucketQ[L], bucketK[L] = {}, {}
	end
	for y = 1, W - 2 do
		for x = 1, W - 2 do
			local q = y * W + x + 1
			local h = HT[q]
			local low = math.min(h, minNb[q] + 1)
			for L = low, h do
				local bq = bucketQ[L]
				bq[#bq + 1] = q
				local tk = TK[q]
				local kk
				-- side blocks as terrain.js sideCol: snow above the snow line, stone high up or under rock, two blocks of dirt
				-- under the top (all dirt in a high column), grey stone deeper in low land
				if L == h then
					kk = tk
				elseif tk == 3 or tk == 6 or tk == 7 then
					kk = SIDE[tk]
				elseif L >= SNOW then
					kk = 5
				elseif L - 1 >= LAND + 9 or tk == 4 or tk == 5 then
					kk = 4
				elseif L >= h - 2 or h - LAND >= 9 then
					kk = 2
				else
					kk = 4
				end
				bucketK[L][#bq] = kk
			end
		end
		if y % 8 == 0 then
			pace()
		end
	end

	local parts = 0
	-- MERGEUP: a rectangle that has the same place, size and colour as one on the level under it makes that block taller instead
	-- of adding a new one (cliff faces and rock under the terraces become one block each): far fewer parts, same picture
	local prevR = {}
	for L = BED - 1, maxL do
		local ql, kl = bucketQ[L], bucketK[L]
		local curR = {}
		if #ql > 0 then
			local K = {}
			for i = 1, #ql do
				K[ql[i]] = kl[i]
			end
			local layer = Instance.new("Folder")
			layer.Name = "Niveau" .. L
			for i = 1, #ql do
				local q = ql[i]
				local key = K[q]
				if key then
					local x0 = (q - 1) % W
					local y0 = (q - 1) // W
					local w = 1
					while x0 + w < W and K[q + w] == key do
						w += 1
					end
					local d = 1
					while true do
						local base = q + d * W
						local ok = true
						for k = 0, w - 1 do
							if K[base + k] ~= key then
								ok = false
								break
							end
						end
						if not ok then
							break
						end
						d += 1
					end
					for dy = 0, d - 1 do
						for k = 0, w - 1 do
							K[q + dy * W + k] = nil
						end
					end
					local rk = q * 64 + key + w * 1e7 + d * 1e10
					local below = prevR[rk]
					if below then
						-- grow the block under one level up
						below.Size = below.Size + Vector3.new(0, B, 0)
						below.Position = below.Position + Vector3.new(0, B / 2, 0)
						curR[rk] = below
					else
						local p = block(
							(X0 + x0 + w / 2 - CX) * B,
							(L - 0.5) * B + SHIFT,
							(Y0 + y0 + d / 2 - CY) * B,
							w * B,
							B,
							d * B,
							colAt(key, L),
							COLORS[key][2]
						)
						p.Name = "Bloc"
						p:SetAttribute("K", TKIND[key] or 0)
						p.Parent = layer
						parts += 1
						curR[rk] = p
					end
				end
			end
			layer.Parent = folder
			report("blocs niveau " .. L .. " (" .. parts .. ")")
			pace()
		end
		prevR = curR
	end

	-- forets, rochers, or
	local nres = 0
	if cfg.Trees then
		local rf = Instance.new("Folder")
		rf.Name = "Ressources"
		for y = 4, W - 5 do
			for x = 4, W - 5 do
				local q = y * W + x + 1
				if not WATER[q] and HT[q] < ROCKH then
					local gx, gy = X0 + x, Y0 + y
					local kind = resourceAt(gx, gy, HT[q], FL[q])
					if kind ~= 0 then
						local cx = (gx + 0.5 - CX) * B
						local cz = (gy + 0.5 - CY) * B
						local top = HT[q] * B + SHIFT
						if kind == 2 then
							-- block kinds for the textures and the seasons: bark 31, leaves 30, rock 33 (rendering/blocks.js BK)
							local tk = block(cx, top + 4, cz, 1.4, 8, 1.4, Color3.fromRGB(104, 76, 46), M.Wood)
							tk:SetAttribute("K", 31)
							tk.Parent = rf
							local lf = block(cx, top + 9, cz, B, 5, B, Color3.fromRGB(52, 108, 46), M.LeafyGrass)
							lf:SetAttribute("K", 30)
							lf.Parent = rf
							parts += 2
						elseif kind == 3 then
							local rck = block(cx, top + 1.2, cz, 3.2, 2.4, 3.2, Color3.fromRGB(128, 130, 138), M.Slate)
							rck:SetAttribute("K", 33)
							rck.Parent = rf
							parts += 1
						else
							block(cx, top + 1.5, cz, 3, 3, 3, Color3.fromRGB(232, 190, 48), M.Metal).Parent = rf
							parts += 1
						end
						nres += 1
					end
				end
			end
			if y % 6 == 0 then
				pace()
			end
		end
		rf.Parent = folder
	end

	-- point d'apparition : l'emplacement plat du chateau, au centre
	local qc = (CY - Y0) * W + (CX - X0) + 1
	local sp = workspace:FindFirstChildOfClass("SpawnLocation")
	if not sp then
		sp = Instance.new("SpawnLocation")
		sp.Parent = workspace
	end
	sp.Anchored = true
	local pos = Vector3.new(0.5 * B, HT[qc] * B + SHIFT + sp.Size.Y / 2, 0.5 * B)
	sp.CFrame = CFrame.new(pos)
	-- SOFTPOSE: the finished world goes into the workspace a few hundred blocks per frame (one parent of the whole island froze
	-- the server, and a solo machine with it, for seconds)
	report("pose")
	do
		local kids = folder:GetChildren()
		for _, c in ipairs(kids) do c.Parent = nil end
		folder.Parent = workspace
		local n = 0
		for _, c in ipairs(kids) do
			local live = Instance.new("Folder")
			live.Name = c.Name
			live.Parent = folder
			for _, p in ipairs(c:GetChildren()) do
				p.Parent = live
				n += 1
				if n % 150 == 0 then pace() end
			end
			c:Destroy()
		end
	end
	HSC = {}
	workspace:SetAttribute("MG_total", math.floor((os.clock() - MGSTART) * 1000))
	workspace:SetAttribute("MapParts", parts)
	workspace:SetAttribute("MapBusy", false)
	report("fini")
	return { Seed = seed, Spawn = pos, Parts = parts, Resources = nres }
end

return MapGenerator
