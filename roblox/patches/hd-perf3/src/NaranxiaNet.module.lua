--!nocheck
-- NaranxiaNet (hd-perf3): how the units reach 200 clients. The server no longer moves every unit's box ten times a second (one CFrame
-- and a few attributes a unit a tick, replicated to everyone); it packs what changed into small buffers and sends them through one
-- UnreliableRemoteEvent, at a rate that falls with the distance to each player:
--   a unit = slot (2 bytes), x and z inside its 32-stud cell (1/8 stud, 2 bytes), facing (1 byte), state bits (1 byte: walking, the
--   blow counter, blow on a building, teleport), plus its height (2 bytes) and its life (1 byte) only when they changed;
--   heroes and dragons: 10 a second close by, 5 in the near radius and the middle, 2 far; everyone else: 5, 2.5 and 1; nothing beyond
--   the far radius; a change of state alone (a blow, life) is sent once, a move twice (the last spot survives a lost packet);
--   players standing in the same 64-stud square get the very same packets (built once);
--   a budget (kbps a client) stretches the periods when a battle is too big.
-- The clients (ReplicatedStorage.NaranxiaUnitNet) ease the units between two packets and move the replicated boxes themselves, so every
-- script that reads a unit's model keeps working. The server's own box is only an anchor: moved when the unit went NetAnchor studs
-- away (streaming) and once when it stops (the exact spot, reliable). Arrows ride the same event; sounds and rings go only to the players
-- near them; the life of a building is written twice a second at most.
-- Switches (workspace attributes): NetSnap = false -> the old path (BulkMoveTo and attributes every tick); NetKbps (budget, 96);
-- NetNear / NetMid / NetFar (96 / 224 / 480 studs); NetAnchor (40 studs). The old path comes back by itself when this module errors,
-- when the UnreliableRemoteEvent and the fallback RemoteEvent cannot be made, or when no client's half has answered 30 s after the first packets to a hero.
-- Written in the common subset of Luau and Lua (no compound assignment, no continue): it is mock-run outside Studio.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")

local N = { on = false, alive = false, tickN = 0, k = 0, ver = 1, acks = 0, errs = 0, failed = nil, botN = 0 }
local A -- the server's api (init)
local URE, RRE -- the unreliable event (or nil) and the reliable one
local CELL = 32
local PER = { { 1, 2, 5 }, { 2, 4, 10 } } -- ticks between two sends: [class][band]; class 1 = heroes and dragons, 2 = everyone else
local NEARC2, MIDC2, FARC2, FARR = 9, 49, 225, 480
local ANCH2 = 1600
local MAXPKT = 880
local SBN = 131072
local SB = buffer.create(SBN) -- every block of this tick
local SBP = 0
local GB = buffer.create(1024) -- the packet being filled
local w8, w16, wi16, bcopy = buffer.writeu8, buffer.writeu16, buffer.writei16, buffer.copy
local floor, clock = math.floor, os.clock

local LIVE, NLIVE = {}, 0 -- movers that changed lately
local SLOT, NEXT = {}, 0 -- slot -> mover
local CELLS, ACT, NACT = {}, {}, 0
local PL = {} -- player -> { plr, part, px, pz, hero }
local GROUPS, GLIST, NG = {}, {}, 0
local ARQ, NARQ = {}, 0 -- arrows of this tick, 7 numbers each
local SHL, NSHL = {}, 0 -- buildings whose life changed
local HPL, NHPL = {}, 0 -- heroes whose exact life goes to their own player
local HRL, NHRL, HRI = {}, 0, 0 -- units whose real HP attribute is behind
local MOVEP, MOVEC = {}, {}
local lastFlush, lastSec, bytesSec, pktSec, msAcc, msN, firstSend = 0, 0, 0, 0, 0, 0, nil
local hbAcc, hbN, hbMax = 0, 0, 0
local BOTS, botT = {}, 0
local PI2 = math.pi * 2

local function num(k, d)
	local v = workspace:GetAttribute(k)
	if type(v) == "number" and v == v then return v end
	return d
end

-- ===== slots: a 16-bit name for every mover, written once on its model (attribute "N") =====
local function alloc(u, kind)
	local m = u.m
	if not m then return nil end
	for _ = 1, 8192 do
		NEXT = NEXT % 65535 + 1
		local o = SLOT[NEXT]
		if not o or o.ns ~= NEXT or not o.m or o.m.Parent == nil then
			if o and o.ns == NEXT then o.ns = nil end
			SLOT[NEXT] = u
			u.ns = NEXT
			u.nk = kind or "u"
			u.ncl = (u.owner ~= nil or kind == "d") and 1 or 2
			u.nfly = (kind == "d") or (kind == "w" and (u.k == "crow" or u.k == "hunt")) or nil
			u.nvT, u.nstT = -999, -999
			m:SetAttribute("N", NEXT)
			return NEXT
		end
	end
	return nil
end
-- a new unit (NaranxiaServer spawnUnit, before its model is parented): the slot travels with the model, its box is where it was made
function N.new(u)
	if not N.alive or u.ns then return end
	if alloc(u, "u") then u.ax, u.ay, u.az = u.x, u.y, u.z end
end
-- pose: it moved or turned (sent twice, so a lost packet does not leave it short of its spot); else only its state changed (sent once)
local function live(u, pose)
	if pose then u.nvT = N.tickN + 1 else u.nstT = N.tickN + 1 end
	if not u.nl then
		u.nl = true
		NLIVE = NLIVE + 1
		LIVE[NLIVE] = u
	end
end
-- the unit moved or turned (NaranxiaServer place); kind: nil a unit, "d" a dragon, "w" an animal. false: the caller moves the model itself
function N.moved(u, kind)
	if not N.on then return false end
	if not u.ns and not alloc(u, kind) then return false end
	live(u, true)
	return true
end
-- its state changed (walking, a blow): the bits go with its next packet
function N.touch(u)
	if not N.on then return false end
	if not u.ns and not alloc(u, "u") then return false end
	live(u)
	return true
end
-- its life changed. false: the caller writes the HP attribute (old path, a unit without a slot, a death: the corpse needs the 0 at once)
function N.hp(u)
	if not N.on or not u.ns or u.hp <= 0 or not u.max or u.max <= 0 then return false end
	local q = floor(u.hp / u.max * 255)
	if q > 255 then q = 255 elseif q < 0 then q = 0 end
	if q ~= u.nq then
		u.nqd = q < (u.nq or 255)
		u.nq = q
		u.nqT = N.tickN + 1
		live(u)
	end
	if not u.nhl then
		u.nhl = true
		NHRL = NHRL + 1
		HRL[NHRL] = u
	end
	if u.owner and not u.bot and not u.nhp then
		u.nhp = true
		NHPL = NHPL + 1
		HPL[NHPL] = u
	end
	return true
end
-- a building's life: the attribute is written twice a second at most
function N.shp(s)
	if not N.alive then return false end
	if not s.nsl then
		s.nsl = true
		NSHL = NSHL + 1
		SHL[NSHL] = s
	end
	return true
end
local function flushStructs()
	for i = 1, NSHL do
		local s = SHL[i]
		SHL[i] = nil
		s.nsl = nil
		if s.m and s.m.Parent then s.m:SetAttribute("HP", math.max(0, floor(s.hp))) end
	end
	NSHL = 0
end
-- an arrow (start, end, kind). false: the caller fires the old event
function N.arrow(a, b, k)
	if not N.on then return false end
	if NARQ < 7 * 96 then
		ARQ[NARQ + 1], ARQ[NARQ + 2], ARQ[NARQ + 3] = a.X, a.Y, a.Z
		ARQ[NARQ + 4], ARQ[NARQ + 5], ARQ[NARQ + 6] = b.X, b.Y, b.Z
		ARQ[NARQ + 7] = (k == "cat") and 1 or 0
		NARQ = NARQ + 7
	end
	return true
end
-- an event of the Fx remote for the players within r studs of a spot only (sounds, rings). false: the caller fires it to everyone
function N.near(x, z, r, ...)
	if not N.alive or not A then return false end
	local r2 = r * r
	for plr, e in pairs(PL) do
		if not e.px or (e.px - x) ^ 2 + (e.pz - z) ^ 2 < r2 then A.Fx:FireClient(plr, ...) end
	end
	return true
end

-- ===== the old path again: every box and every attribute is put right, once =====
function N.off(why)
	if not N.on then return end
	N.on = false
	warn("NaranxiaNet: old replication path (" .. tostring(why) .. ")")
	for i = 1, 65535 do
		local u = SLOT[i]
		if u and u.ns == i and u.m and u.m.Parent then
			if u.nk == "u" then
				pcall(A.place0, u)
				if u.hp and u.hp > 0 then u.m:SetAttribute("HP", floor(u.hp)) end
				if u.aW ~= nil then u.m:SetAttribute("W", u.aW) end
				if u.as ~= nil then u.m:SetAttribute("AtkS", u.as) end
				if u.ak then u.m:SetAttribute("Atk", u.ak) end
			else
				pcall(function() u.m:PivotTo(CFrame.new(u.x, u.y, u.z) * CFrame.Angles(0, u.face or 0, 0)) end)
			end
			u.ax = nil
		end
	end
	pcall(A.flush0)
	for i = 1, NLIVE do LIVE[i].nl = nil; LIVE[i] = nil end
	NLIVE = 0
	NARQ = 0
end

-- ===== one block: the units of one class in one cell that changed within two periods =====
local function block(c, cls, P)
	local key = cls * 256 + P
	local v = c.b[key]
	if v ~= nil then return v end
	local list, n
	if cls == 1 then list, n = c.l1, c.n1 else list, n = c.l2, c.n2 end
	local T = N.tickN
	local win = 2 * P
	local o0 = SBP
	if o0 + 4 + n * 9 > SBN then c.b[key] = false return false end
	local o = o0 + 4
	local cnt = 0
	local x0, z0 = (c.cx - 128) * CELL, (c.cz - 128) * CELL
	local ref = T // P
	for i = 1, n do
		local u = list[i]
		if (T - u.nvT < win or T - u.nstT < P) and cnt < 250 then
			local dx, dz = floor((u.x - x0) * 8), floor((u.z - z0) * 8)
			if dx < 0 then dx = 0 elseif dx > 255 then dx = 255 end
			if dz < 0 then dz = 0 elseif dz > 255 then dz = 255 end
			local fl = 0
			if u.aW == true then fl = 1 end
			fl = fl + ((u.ak or 0) % 4) * 2
			if u.as == true then fl = fl + 8 end
			local rf = (ref + u.ns) % 8 == 0
			local hasY = u.nfly or rf or (T - (u.nyT or -999) < win)
			local hasH = u.nq ~= nil and ((T - (u.nqT or -999) < P) or (rf and u.nq < 255))
			if hasY then fl = fl + 16 end
			if hasH then
				fl = fl + 32
				if u.nqd then fl = fl + 128 end
			end
			if T - (u.nsT or -999) < win then fl = fl + 64 end
			w16(SB, o, u.ns)
			w8(SB, o + 2, dx)
			w8(SB, o + 3, dz)
			w8(SB, o + 4, floor(((u.face or 0) % PI2) / PI2 * 256 + 0.5) % 256)
			w8(SB, o + 5, fl)
			o = o + 6
			if hasY then
				local y = floor(u.y * 8 + 0.5)
				if y < -32768 then y = -32768 elseif y > 32767 then y = 32767 end
				wi16(SB, o, y)
				o = o + 2
			end
			if hasH then
				w8(SB, o, u.nq)
				o = o + 1
			end
			cnt = cnt + 1
		end
	end
	if cnt == 0 then c.b[key] = false return false end
	w8(SB, o0, c.cx)
	w8(SB, o0 + 1, c.cz)
	w8(SB, o0 + 2, cnt)
	w8(SB, o0 + 3, (P > 255) and 255 or P)
	SBP = o
	v = o0 * 4096 + (o - o0)
	c.b[key] = v
	return v
end

local PK = {}
local function fin(len, kind, idx)
	local out = buffer.create(len)
	bcopy(out, 0, GB, 0, len)
	w8(out, 0, kind)
	w8(out, 1, N.tickN % 256)
	w8(out, 2, idx)
	w8(out, 3, 0)
	return out
end
local function fire(plr, b)
	if URE then URE:FireClient(plr, b) else RRE:FireClient(plr, b) end
end
-- everything the players of one 64-stud square get this tick
local function sendGroup(g)
	local T = N.tickN
	local KM = 2 ^ N.k
	local np = 0
	local gp = 4
	local cxp, czp = g.gx * 2 + 129, g.gz * 2 + 129
	local bytes = 0
	for i = 1, NACT do
		local c = ACT[i]
		local dx, dz = c.cx + 0.5 - cxp, c.cz + 0.5 - czp
		local d2 = dx * dx + dz * dz
		if d2 < FARC2 then
			local band = (not g.hero and 3) or (d2 < NEARC2 and 1) or (d2 < MIDC2 and 2) or 3
			for cls = 1, 2 do
				local n = (cls == 1) and c.n1 or c.n2
				if n > 0 then
					local P = PER[cls][band] * KM
					-- heroes: ten a second only close by (half the near radius), five in the rest of it, whatever the budget
					if cls == 1 and band == 1 then
						if d2 >= NEARC2 * 0.25 then P = P * 2 end
						if P > 2 then P = 2 end
					end
					if (T + c.h) % P == 0 then
						local v = block(c, cls, P)
						if v then
							local off, len = v // 4096, v % 4096
							if len > MAXPKT - 4 then
								-- a crowd in one cell: too long for an unreliable packet, it goes alone on the reliable event
								local out = buffer.create(len + 4)
								bcopy(out, 4, SB, off, len)
								w8(out, 0, 1) w8(out, 1, T % 256) w8(out, 2, 255) w8(out, 3, 0)
								for j = 1, g.n do RRE:FireClient(g.list[j], out) end
								bytes = bytes + len + 4
							else
								if gp + len > MAXPKT then
									np = np + 1
									PK[np] = fin(gp, 1, np - 1)
									bytes = bytes + gp
									gp = 4
								end
								bcopy(GB, gp, SB, off, len)
								gp = gp + len
							end
						end
					end
				end
			end
		end
	end
	if gp > 4 then
		np = np + 1
		PK[np] = fin(gp, 1, np - 1)
		bytes = bytes + gp
	end
	local nu = np
	-- the arrows that start or land within the far radius of this square
	if NARQ > 0 then
		local px, pz = (g.gx + 0.5) * 64, (g.gz + 0.5) * 64
		local r2 = (FARR + 46) ^ 2
		local o, cnt = 4, 0
		for i = 1, NARQ, 7 do
			local ax, az, bx, bz = ARQ[i], ARQ[i + 2], ARQ[i + 3], ARQ[i + 5]
			if cnt < 40 and ((ax - px) ^ 2 + (az - pz) ^ 2 < r2 or (bx - px) ^ 2 + (bz - pz) ^ 2 < r2) then
				for j = 0, 5 do
					local q = floor(ARQ[i + j] * 4 + 0.5)
					if q < -32768 then q = -32768 elseif q > 32767 then q = 32767 end
					wi16(GB, o + j * 2, q)
				end
				w8(GB, o + 12, ARQ[i + 6])
				o = o + 13
				cnt = cnt + 1
			end
		end
		if cnt > 0 then
			np = np + 1
			PK[np] = fin(o, 2, cnt)
			bytes = bytes + o
		end
	end
	if np == 0 then return end
	for i = 1, nu do w8(PK[i], 3, nu) end
	for j = 1, g.n do
		local plr = g.list[j]
		for i = 1, np do fire(plr, PK[i]) end
	end
	for i = 1, np do PK[i] = nil end
	bytesSec = bytesSec + bytes * g.n
	pktSec = pktSec + np * g.n
	if not firstSend and g.hero then firstSend = clock() end
end

-- ===== one step: the units that changed go into their cells, the boxes that must move are moved, every square of players is served =====
local function flush()
	N.tickN = N.tickN + 1
	local T = N.tickN
	NEARC2, MIDC2, FARR = (num("NetNear", 96) / CELL) ^ 2, (num("NetMid", 224) / CELL) ^ 2, num("NetFar", 480)
	FARC2 = (FARR / CELL) ^ 2
	ANCH2 = num("NetAnchor", 40) ^ 2
	local KM = 2 ^ N.k
	local maxAge = 2 * 10 * KM + 2
	SBP = 0
	NACT = 0
	local nm = 0
	local i = NLIVE
	while i >= 1 do
		local u = LIVE[i]
		local m = u.m
		local age = T - u.nvT
		if not m or m.Parent == nil or u.ns == nil or SLOT[u.ns] ~= u or (age > maxAge and T - u.nstT > maxAge) then
			-- gone, or still for long enough: out of the list (its box was put on its spot when it stopped, below)
			u.nl = nil
			LIVE[i] = LIVE[NLIVE]
			LIVE[NLIVE] = nil
			NLIVE = NLIVE - 1
		else
			local x, y, z = u.x, u.y or 0, u.z
			if u.nyv ~= y then u.nyv = y; u.nyT = T end
			local anchor = false
			if age == 0 then
				-- a jump (the portal, a respawn, a garrison): the clients take it at once and the box goes there now
				if u.npx and ((x - u.npx) ^ 2 + (z - u.npz) ^ 2 > 576 or math.abs(y - (u.npy or y)) > 30) then u.nsT = T; anchor = true end
				u.npx, u.npy, u.npz = x, y, z
				if not u.ax or (x - u.ax) ^ 2 + (z - u.az) ^ 2 > ANCH2 or math.abs(y - u.ay) > 16 then anchor = true end
			elseif age == 15 then
				-- it stands since a second and a half: the box takes its exact spot (reliable: what a late or lossy client ends on)
				if u.ax ~= x or u.az ~= z or u.ay ~= y or u.af ~= u.face then anchor = true end
			end
			if anchor then
				local pp = m.PrimaryPart
				if pp then
					if not u.pinv then u.pinv = pp.PivotOffset:Inverse() end
					nm = nm + 1
					MOVEP[nm] = pp
					MOVEC[nm] = CFrame.new(x, y, z) * CFrame.Angles(0, u.face or 0, 0) * u.pinv
				else
					m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, u.face or 0, 0))
				end
				u.ax, u.ay, u.az, u.af = x, y, z, u.face
			end
			local cx, cz = floor(x / CELL) + 128, floor(z / CELL) + 128
			if cx >= 0 and cx <= 255 and cz >= 0 and cz <= 255 then
				local key = cx * 256 + cz
				local c = CELLS[key]
				if not c then
					c = { cx = cx, cz = cz, h = (cx * 7 + cz * 13) % 40, l1 = {}, l2 = {}, n1 = 0, n2 = 0, b = {}, stamp = 0 }
					CELLS[key] = c
				end
				if c.stamp ~= T then
					c.stamp = T
					c.n1, c.n2 = 0, 0
					for kk in pairs(c.b) do c.b[kk] = nil end
					NACT = NACT + 1
					ACT[NACT] = c
				end
				if u.ncl == 1 then c.n1 = c.n1 + 1; c.l1[c.n1] = u else c.n2 = c.n2 + 1; c.l2[c.n2] = u end
			end
		end
		i = i - 1
	end
	if nm > 0 then
		workspace:BulkMoveTo(MOVEP, MOVEC, Enum.BulkMoveMode.FireCFrameChanged)
		for j = 1, nm do MOVEP[j] = nil; MOVEC[j] = nil end
	end
	-- the players by 64-stud square (their stream's focus is their hero); one without a hero yet (the title) gets the far rate
	for j = 1, NG do local g = GLIST[j]; g.n = 0 end
	NG = 0
	for plr, e in pairs(PL) do
		local part = e.part
		if not part or part.Parent == nil then
			part = plr.ReplicationFocus
			e.part = part
		end
		if part then
			local p = part.Position
			e.px, e.pz = p.X, p.Z
			if (T + e.i) % 10 == 0 or e.hero == nil then e.hero = plr:GetAttribute("HeroId") ~= nil end
			local gx, gz = floor(p.X / 64), floor(p.Z / 64)
			local key = (gx + 512) * 2048 + (gz + 512) * 2 + (e.hero and 1 or 0)
			local g = GROUPS[key]
			if not g then
				g = { gx = gx, gz = gz, hero = e.hero, list = {}, n = 0, stamp = 0 }
				GROUPS[key] = g
			end
			if g.stamp ~= T then
				g.stamp = T
				NG = NG + 1
				GLIST[NG] = g
			end
			g.n = g.n + 1
			g.list[g.n] = plr
		end
	end
	for j = 1, NG do
		local g = GLIST[j]
		sendGroup(g)
		for q = g.n + 1, #g.list do g.list[q] = nil end
	end
	NARQ = 0
	-- a hero's exact life, to his own player (3 times a second at most)
	if T % 3 == 0 and NHPL > 0 then
		for j = 1, NHPL do
			local u = HPL[j]
			HPL[j] = nil
			u.nhp = nil
			if u.m and u.m.Parent and u.hp > 0 then
				local plr = Players:GetPlayerByUserId(u.owner)
				if plr then RRE:FireClient(plr, "hp", u.ns, floor(u.hp)) end
			end
		end
		NHPL = 0
	end
	-- the real HP attribute of the units whose life changed, five seconds behind at most (what a late joiner reads); 24 looks a tick
	for _ = 1, math.min(24, NHRL) do
		HRI = HRI % NHRL + 1
		local u = HRL[HRI]
		local dead = not u.m or u.m.Parent == nil or u.hp <= 0
		if dead or T - (u.nhT or -999) >= 50 then
			if not dead then
				u.m:SetAttribute("HP", floor(u.hp))
				u.nhT = T
			end
			u.nhl = nil
			HRL[HRI] = HRL[NHRL]
			HRL[NHRL] = nil
			NHRL = NHRL - 1
			if NHRL == 0 then break end
		end
	end
	if T % 5 == 0 and NSHL > 0 then flushStructs() end
end

-- ===== Studio only: fake heroes (op "dbgbots", n): they walk to the nearest of the dead and strike, as a player's hero does =====
local BT = { "knight", "archer", "spearman" }
function N.bots(n)
	n = math.max(0, math.min(400, floor(tonumber(n) or 0)))
	local U = A.units()
	while #BOTS > n do
		local b = table.remove(BOTS)
		if b.u and b.u.m then U[b.u.id] = nil; b.u.m:Destroy() end
	end
	while #BOTS < n do BOTS[#BOTS + 1] = { i = #BOTS + 1, a = math.random() * PI2, t = 0 } end
	N.botN = n
	local B = A.bastion and A.bastion()
	if B then B.bots = n end
	workspace:SetAttribute("PerfBots", n)
end
local function botStep(now)
	local c = A.castle()
	if not c or A.phase() == "over" or not A.started() then return end
	local U = A.units()
	for i = 1, #BOTS do
		local b = BOTS[i]
		local u = b.u
		if not u or not U[u.id] then
			if now >= b.t then
				b.t = now + 4
				local x, z = c.x + math.random(-30, 30), c.z + c.half + 18 + math.random(0, 22)
				local t = BT[(b.i % 3) + 1]
				if not A.U[t] then t = "knight" end
				local ok, nu = pcall(A.spawnUnit, t, x, z, "player", 1)
				if ok and nu then
					nu.owner = -b.i
					nu.bot = true
					nu.max = nu.max * 3
					nu.hp = nu.max
					nu.ncl = 1
					nu.m:SetAttribute("MaxHP", nu.max)
					nu.m:SetAttribute("HP", nu.max)
					nu.m:SetAttribute("Owner", nu.owner)
					nu.m:SetAttribute("Hero", "Bot " .. b.i)
					b.u = nu
				end
			end
		else
			local z = A.znear(u.x, u.z, 90)
			local tx, tz
			if z then tx, tz = z.x, z.z
			else
				-- nobody to fight: a walk round the castle
				b.a = b.a + 0.02
				local r = c.half + 30 + (b.i % 5) * 9
				tx, tz = c.x + math.cos(b.a) * r, c.z + math.sin(b.a) * r
			end
			local dx, dz = tx - u.x, tz - u.z
			local d = math.sqrt(dx * dx + dz * dz)
			local dr = u.drive
			if not dr then dr = { x = 0, z = 0, t = 0 }; u.drive = dr end
			if z and d < 7 then
				dr.x, dr.z, dr.t = 0, 0, now
				u.strikeReq = true
				u.faceReq = math.atan2(-dx, -dz)
			elseif d > 1 then
				dr.x, dr.z, dr.t = dx / d, dz / d, now
				if z and u.d and u.d.ranged and d < 60 then u.strikeReq = true; u.faceReq = math.atan2(-dx, -dz) end
			end
		end
	end
end

-- ===== once a second: the budget, the watchdog, the numbers the lead reads (Studio, or workspace PerfOn) =====
local function second(now)
	local np = 0
	for _ in pairs(PL) do np = np + 1 end
	local kbps = bytesSec * 8 / 1000 / math.max(1, np)
	N.kbps = kbps
	local budget = num("NetKbps", 96)
	N.kT = (N.kT or 0) + 1
	if N.kT >= 3 then
		if kbps > budget * 1.15 and N.k < 2 then N.k = N.k + 1; N.kT = 0
		elseif kbps < budget * 0.4 and N.k > 0 then N.k = N.k - 1; N.kT = 0 end
	end
	-- nobody answered: the clients' half is missing or broken, the old path serves
	if N.on and firstSend and N.acks == 0 and now - firstSend > 30 and np > 0 then
		N.failed = "no client answered"
		workspace:SetAttribute("NetSnapFail", N.failed)
		N.off(N.failed)
	end
	if RunService:IsStudio() or workspace:GetAttribute("PerfOn") then
		local S = game:GetService("Stats")
		local nu = 0
		for _ in pairs(A.units()) do nu = nu + 1 end
		local function set(k, v) if workspace:GetAttribute(k) ~= v then workspace:SetAttribute(k, v) end end
		set("PerfTick", workspace:GetAttribute("TickMs") or 0)
		set("PerfNetMs", floor(msAcc / math.max(1, msN) * 100) / 100)
		set("PerfHbMs", floor(hbAcc / math.max(1, hbN) * 10000) / 10)
		set("PerfHbMax", floor(hbMax * 10000) / 10)
		set("PerfUnits", nu)
		set("PerfLive", NLIVE)
		set("PerfSnapKbps", floor(kbps * 10) / 10)
		set("PerfPkts", floor(pktSec / math.max(1, np)))
		set("PerfK", N.k)
		set("PerfPlayers", np)
		set("PerfSnap", N.on)
		pcall(function() set("PerfSendKbps", floor(S.DataSendKbps * 10) / 10) end)
		pcall(function() set("PerfMemMb", floor(S:GetTotalMemoryUsageMb())) end)
		pcall(function() set("PerfInst", S.InstanceCount) end)
		pcall(function() set("PerfStream", workspace.StreamingEnabled and (tostring(workspace.StreamingMinRadius) .. "/" .. tostring(workspace.StreamingTargetRadius)) or "off") end)
	end
	bytesSec, pktSec, msAcc, msN, hbAcc, hbN, hbMax = 0, 0, 0, 0, 0, 0, 0
end

-- NaranxiaServer calls it at the end of each simulation tick (force) and on every Heartbeat (the lobby walks while the simulation is stopped)
function N.tick(force)
	if not N.alive then return end
	local now = clock()
	local want = workspace:GetAttribute("NetSnap") ~= false and not N.failed
	if want and not N.on then N.on = true elseif not want and N.on then N.off("switch") end
	if now - lastFlush >= (force and 0.05 or 0.15) then
		local dt = now - lastFlush
		lastFlush = now
		if N.on then
			local ok, e = pcall(flush)
			if not ok then
				N.failed = "error: " .. tostring(e)
				workspace:SetAttribute("NetSnapFail", N.failed)
				N.off(N.failed)
			end
		else
			N.tickN = N.tickN + 1
			if N.tickN % 5 == 0 and NSHL > 0 then pcall(flushStructs) end
		end
		msAcc = msAcc + (clock() - now) * 1000
		msN = msN + 1
		if #BOTS > 0 and now - botT >= 0.25 then
			botT = now
			local ok, e = pcall(botStep, now)
			if not ok then warn("NaranxiaNet bots: " .. tostring(e)) end
		end
		if dt > 5 then dt = 0 end
	end
	if now - lastSec >= 1 then
		lastSec = now
		local ok, e = pcall(second, now)
		if not ok then warn("NaranxiaNet: " .. tostring(e)) end
	end
end

function N.init(api)
	A = api
	local NX = RS:WaitForChild("Naranxia")
	RRE = NX:FindFirstChild("NetR")
	if not RRE then
		RRE = Instance.new("RemoteEvent")
		RRE.Name = "NetR"
		RRE.Parent = NX
	end
	local ok = pcall(function()
		URE = NX:FindFirstChild("Net") or Instance.new("UnreliableRemoteEvent")
		URE.Name = "Net"
		URE.Parent = NX
	end)
	if not ok then URE = nil; warn("NaranxiaNet: no UnreliableRemoteEvent here, the snapshots go on the reliable event") end
	RRE.OnServerEvent:Connect(function(plr, a, b)
		local e = PL[plr]
		if not e then return end
		if a == "ok" and not e.ack then
			e.ack = true
			N.acks = N.acks + 1
			-- a client's half answers after all: the snapshots serve again
			if N.failed == "no client answered" then N.failed = nil; workspace:SetAttribute("NetSnapFail", nil) end
		elseif a == "err" and not e.err then
			e.err = true
			N.errs = N.errs + 1
			warn("NaranxiaNet: client " .. plr.Name .. ": " .. string.sub(tostring(b), 1, 200))
			local np = 0
			for _ in pairs(PL) do np = np + 1 end
			if N.errs >= (RunService:IsStudio() and 1 or math.max(3, math.ceil(np * 0.2))) then
				N.failed = "client errors"
				workspace:SetAttribute("NetSnapFail", N.failed)
			end
		end
	end)
	local pi = 0
	local function add(plr)
		pi = pi + 1
		PL[plr] = { plr = plr, i = pi }
	end
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(plr) PL[plr] = nil end)
	for _, plr in ipairs(Players:GetPlayers()) do add(plr) end
	RunService.Heartbeat:Connect(function(dt)
		hbAcc = hbAcc + dt
		hbN = hbN + 1
		if dt > hbMax then hbMax = dt end
	end)
	N.alive = true
	N.on = workspace:GetAttribute("NetSnap") ~= false
	return N
end

return N
