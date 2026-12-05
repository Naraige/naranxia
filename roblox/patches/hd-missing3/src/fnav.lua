-- FORTNAV (game world/traversal.js solid() and world/pathfinding.js): our units cannot walk through walls, towers or the posts of a gate,
-- and pass through a gate's opening (the dead are kept out of it by blockedBy). The fortifications lie on a grid of 4-stud cells, built again
-- only when a building is added or a fortification is found gone; a unit whose straight way is cut follows an A* path of cells.
-- Globals only (FNAV): the server's main chunk is at its 200 local limit.
do
	local N = { n = 0, ver = 0, gen = -1, dirty = false, bud = 0, bt = 0 }
	FNAV = N
	local G = {} -- cell key -> the fortification standing on it
	local FORT = { wall = 1, tower = 1, tower1 = 1, gate = 2, gate2 = 2 }
	local C, R, OFF = 4, 1.2, 40000
	local function key(i, j) return (i + OFF) * 80000 + (j + OFF) end
	-- every cell a fortification covers; a gate leaves its opening free (one cell wide, two for the double gate, across its long side)
	local function rebuild()
		table.clear(G)
		local n = 0
		for _, s in pairs(structs) do
			local f = FORT[s.t]
			if f then
				local h = s.half
				local pw = (f == 2) and math.min((s.t == "gate2") and 16 or 8, h - 3) or -1
				local ax = (s.rot or 0) % 2 == 0
				for i = math.floor((s.x - h + 0.01) / C), math.floor((s.x + h - 0.01) / C) do
					for j = math.floor((s.z - h + 0.01) / C), math.floor((s.z + h - 0.01) / C) do
						local o = ax and ((i + 0.5) * C - s.x) or ((j + 0.5) * C - s.z)
						if not (pw > 0 and math.abs(o) + C / 2 <= pw + 0.01) then G[key(i, j)] = s; n += 1 end
					end
				end
			end
		end
		N.n, N.ver, N.dirty = n, N.ver + 1, false
	end
	-- the fortification on a point (a fallen one marks the grid for rebuilding)
	local function at(x, z)
		local s = G[key(math.floor(x / C), math.floor(z / C))]
		if s and structs[s.id] ~= s then N.dirty = true return nil end
		return s
	end
	-- a body 1.2 studs round the point touches a fortification
	local function hit(x, z) return at(x - R, z - R) or at(x + R, z - R) or at(x - R, z + R) or at(x + R, z + R) end
	N.hit = hit
	local function free(i, j) local s = G[key(i, j)] return not s or structs[s.id] ~= s end
	-- a straight walk from a to b touches no fortification (a sample every 1.5 studs)
	local function clear(ax, az, bx, bz)
		local dx, dz = bx - ax, bz - az
		local n = math.ceil(math.sqrt(dx * dx + dz * dz) / 1.5)
		for k = 1, n do local t = k / n if hit(ax + dx * t, az + dz * t) then return false end end
		return true
	end
	-- the open list: a binary heap of cell keys by estimated cost (tables reused by every search)
	local GS, PA, CL, HK, HF, CELLS = {}, {}, {}, {}, {}, {}
	local function push(k, f)
		local n = #HK + 1
		HK[n], HF[n] = k, f
		while n > 1 do
			local p = n // 2
			if HF[p] <= HF[n] then break end
			HK[p], HK[n], HF[p], HF[n] = HK[n], HK[p], HF[n], HF[p]
			n = p
		end
	end
	local function pop()
		local k, n = HK[1], #HK
		HK[1], HF[1] = HK[n], HF[n]
		HK[n], HF[n] = nil, nil
		n -= 1
		local i = 1
		while true do
			local l = i * 2
			if l > n then break end
			local m = (l + 1 <= n and HF[l + 1] < HF[l]) and l + 1 or l
			if HF[i] <= HF[m] then break end
			HK[i], HK[m], HF[i], HF[m] = HK[m], HK[i], HF[m], HF[i]
			i = m
		end
		return k
	end
	local function centre(k) return (k // 80000 - OFF + 0.5) * C, (k % 80000 - OFF + 0.5) * C end
	-- A* over the cells (4 neighbours, Manhattan estimate) in a window 24 cells round both ends, at most 4000 cells opened;
	-- a goal on a fortification becomes the nearest free cell (alt: the walk ends there, as the game sends a group to the closest reachable tile)
	local function search(sx, sz, tx, tz)
		local si, sj = math.floor(sx / C), math.floor(sz / C)
		local gi, gj = math.floor(tx / C), math.floor(tz / C)
		local alt = false
		if not free(gi, gj) then
			local bi, bj, bd
			for r = 1, 10 do
				for a = -r, r do
					for b = -r, r do
						if math.max(math.abs(a), math.abs(b)) == r and free(gi + a, gj + b) then
							local d = (gi + a - si) ^ 2 + (gj + b - sj) ^ 2
							if not bd or d < bd then bi, bj, bd = gi + a, gj + b, d end
						end
					end
				end
				if bi then break end
			end
			if not bi then return nil end
			gi, gj, alt = bi, bj, true
		end
		local i0, i1 = math.min(si, gi) - 24, math.max(si, gi) + 24
		local j0, j1 = math.min(sj, gj) - 24, math.max(sj, gj) + 24
		table.clear(GS); table.clear(PA); table.clear(CL); table.clear(HK); table.clear(HF)
		local s0, g0 = key(si, sj), key(gi, gj)
		GS[s0] = 0
		push(s0, math.abs(si - gi) + math.abs(sj - gj))
		local found, cnt = false, 0
		while HK[1] do
			local k = pop()
			if not CL[k] then
				CL[k] = true
				if k == g0 then found = true break end
				cnt += 1
				if cnt > 4000 then break end
				local i, j = k // 80000 - OFF, k % 80000 - OFF
				local g = GS[k] + 1
				for d = 1, 4 do
					local ni = i + ((d == 1) and 1 or (d == 2) and -1 or 0)
					local nj = j + ((d == 3) and 1 or (d == 4) and -1 or 0)
					if ni >= i0 and ni <= i1 and nj >= j0 and nj <= j1 then
						local nk = key(ni, nj)
						if not CL[nk] and (GS[nk] == nil or g < GS[nk]) and free(ni, nj) then
							GS[nk], PA[nk] = g, k
							push(nk, g + math.abs(ni - gi) + math.abs(nj - gj))
						end
					end
				end
			end
		end
		N.bud -= cnt
		if not found then return nil end
		-- the cells from the start to the goal, then only the corners a straight walk cannot cut (looking at most 12 cells ahead)
		table.clear(CELLS)
		local k = g0
		while k and k ~= s0 do CELLS[#CELLS + 1] = k; k = PA[k] end
		local wp = {}
		local ax, az = sx, sz
		local idx = #CELLS
		while idx >= 1 do
			local best, q = idx, idx - 1
			while q >= 1 and q >= idx - 12 do
				local cx, cz = centre(CELLS[q])
				if clear(ax, az, cx, cz) then best = q; q -= 1 else break end
			end
			local cx, cz = centre(CELLS[best])
			wp[#wp + 1] = cx; wp[#wp + 1] = cz
			ax, az = cx, cz
			idx = best - 1
		end
		return wp, alt
	end
	-- the point a unit walking to (tx, tz) steers to now (nil: straight to the target), and true when it stands as close as it can get.
	-- A path is planned again only when the target moves 6 studs or a fortification is added; a straight walk is checked every 0.6 s.
	-- Searches share 3000 opened cells a tick (a unit over budget tries again next tick).
	function N.step(u, tx, tz)
		if (SGEN or 0) ~= N.gen or N.dirty then N.gen = SGEN or 0 rebuild() end
		if N.n == 0 then u.nwp = nil return nil end
		local now = os.clock()
		if now - N.bt > 0.01 then N.bt, N.bud = now, 3000 end
		local need = not u.ntx or math.abs(tx - u.ntx) + math.abs(tz - u.ntz) > 6 or u.nver ~= N.ver
		if need or (not u.nwp and not u.nfail and now > (u.nT or 0)) then
			u.nT = now + 0.6
			if clear(u.x, u.z, tx, tz) then
				u.nwp, u.nfail, u.nalt = nil, nil, nil
				u.ntx, u.ntz, u.nver = tx, tz, N.ver
			elseif N.bud > 0 then
				local wp, alt = search(u.x, u.z, tx, tz)
				u.nwp, u.nwi, u.nalt, u.nfail = wp, 1, alt, (wp == nil) or nil
				u.ntx, u.ntz, u.nver = tx, tz, N.ver
			else u.nT = now end
		end
		local wp = u.nwp
		if not wp then return nil end
		local i = u.nwi or 1
		while wp[2 * i - 1] and (wp[2 * i - 1] - u.x) ^ 2 + (wp[2 * i] - u.z) ^ 2 < 6.25 do i += 1 end
		u.nwi = i
		if not wp[2 * i - 1] then
			u.nwp = nil
			if u.nalt then return nil, true end
			return nil
		end
		return wp[2 * i - 1], wp[2 * i]
	end
end
