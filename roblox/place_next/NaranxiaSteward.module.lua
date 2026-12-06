--!nocheck
-- NaranxiaSteward (hd-heroes3): everything of the kingdom that waited for a player's order now runs by itself. NaranxiaBastion owns the
-- session and calls tick (twice a second) and works (from its own steward, every two seconds); this module reads the simulation only
-- through the api NaranxiaServer hands to NaranxiaBastion (A).
--   army     the soldiers nobody leads: a line between the castle and the nearest of the dead while a wave is on (melee in front, archers
--            behind; at deep night the line stays in the kingdom's light), a loose escort of the heroes when no enemy is close, a patrol
--            of the gates between the waves. It writes the game's own fields (stance "def" and its post, order, target): the server's
--            updateSoldier walks and fights them. One pass over the kingdom's men a second.
--   king     the kingdom's own King stays before his door and uses his skills himself (heal, war cry, iron banner, charge, rampart,
--            call to arms, parry, his banner), and takes his talents as his levels come.
--   peasants shelter in the castle while the night lasts (the game's shelter.js), run to the door when the dead are near by day, change
--            trade when they stand idle, and one goes to mend a damaged building.
--   works    research, tower upgrades, wall catapults and traps before the gates, paid from the kingdom's store.
--   goals    State "Goal" (Vector3) and "GoalText": between two waves, the nearest chest not opened, then the nearest camp not cleared.
--   loot     the heroes' share of a chest, a camp or a caravan.
-- Written without Luau-only syntax, like NaranxiaHeroKit.
local S = {}
local A, B, KIT, P, HL, State

-- ===== numbers to tune =====
local SOLD = { knight = true, archer = true, spearman = true, bannerman = true, scout = true }
local ENGAGE = 320 -- studs from the castle: the dead nearer than this draw the line out
local LINE_MAX = 44 -- the line stands at most this far beyond the castle's wall: the fight is at the castle, where the heroes arrive
local CHARGE = 26 -- a melee soldier runs at the dead this close to him
local ESCORT_R, ESCORT_N, ESCORT_H = 90, 3, 16 -- a hero takes the soldiers within 90 studs, three at most; the first 16 heroes are looked at
local SHELTER_ON, SHELTER_OFF = 0.3, 0.5 -- night level at which the villagers go in (the game's 0.3) and come out (0.12 in the game: the rests are short here)
local FLEE = 36 -- by day a villager runs to the door when the dead are this close
local IDLE_T = 8 -- seconds a villager may stand without work before he changes trade
local NEXTJOB = { w = "s", s = "g", g = "w" }
local GOAL_R = 420 -- studs: chests and camps farther than this from the castle are not pointed at
local DARK = 0.55 -- the night level of the veil (the server's own)

local MEL, ARC, ESC = {}, {}, {}
local SHEL = {} -- villagers inside the castle (out of the simulation's list, their model put aside)
local IDLE = {} -- villager id -> { x, z, since }
local shelOn = false
local talentN, workN, trapN = 0, 0, 0

function S.sheltered() return #SHEL end

local function run() return B.session == "run" and A.phase() ~= "over" end

-- a soldier takes a post: the game's Defensive stance (he fights what comes into reach and walks back when pushed away)
local function post(u, x, z)
	u.hold, u.attackOrder, u.target = nil, nil, nil
	u.stn, u.gx, u.gz = "def", x, z
	if (u.x - x) ^ 2 + (u.z - z) ^ 2 > 36 then u.order = { x, z } end
end
-- free again: the server's default soldier (he runs at what comes within his sight)
local function free(u)
	u.stn, u.gx, u.gz, u.hold = nil, nil, nil, nil
end
local function charge(u)
	local e = A.znear(u.x, u.z, CHARGE)
	if not e then return false end
	free(u)
	u.order = nil
	if not (u.target and A.units()[u.target.id]) then u.target, u.attackOrder, u.scan = e, true, 0.5 end
	return true
end

-- the gates of the steward's plan that are laid (NaranxiaBastion's plan: { wave, kind, x, z, rot })
local GATES = {}
local function gates()
	local n = 0
	local Pl = B.plan
	if Pl and Pl.walls then
		for i = 1, math.min(#Pl.walls, 4) do
			local q = Pl.walls[i]
			if q[2] == "gate" and Pl.wi > i then n = n + 1; GATES[n] = q end
		end
	end
	for i = n + 1, #GATES do GATES[i] = nil end
	return n
end

local function army(nw)
	local c = A.castle()
	local men = A.men()
	if not c or not men or not run() then return end
	local U = A.units()
	local nm, na = 0, 0
	for i = 1, #men do
		local u = men[i]
		if U[u.id] and u.team == "player" and SOLD[u.t] and not u.owner and not u.cap and not u.gar and not u.goG and not u.rgj and not u.milT then
			if u.d.ranged then na = na + 1; ARC[na] = u else nm = nm + 1; MEL[nm] = u end
		end
	end
	for i = nm + 1, #MEL do MEL[i] = nil end
	for i = na + 1, #ARC do ARC[i] = nil end
	if nm + na == 0 then return end
	local wave = A.phase() == "wave"
	-- between the waves: archers climb the walls and towers, the others walk the inside of the gates (a ring round the castle before any gate stands)
	if not wave then
		A.garrison()
		A.garrison()
		local ng = gates()
		local k = 0
		for pass = 1, 2 do
			local L = (pass == 1) and MEL or ARC
			for i = 1, #L do
				local u = L[i]
				k = k + 1
				if not (u.target and U[u.target.id]) then
					free(u)
					local x, z
					if ng > 0 then
						local q = GATES[(k - 1) % ng + 1]
						local dx, dz = c.x - q[3], c.z - q[4]
						local l = math.max(1, math.sqrt(dx * dx + dz * dz))
						local sway = math.sin(nw * 0.12 + k * 1.7) * l * 0.55
						-- eight studs inside the gate, to and fro along the wall
						x, z = q[3] + dx / l * 8 - dz / l * sway, q[4] + dz / l * 8 + dx / l * sway
					else
						local a = k / (nm + na) * 6.2832 + nw * 0.04
						x, z = c.x + math.cos(a) * (c.half + 20), c.z + math.sin(a) * (c.half + 20)
					end
					if (u.x - x) ^ 2 + (u.z - z) ^ 2 > 25 and A.groundY(x, z) then u.order = { x, z } end
				end
			end
		end
		return
	end
	-- a wave is on: where are the dead?
	local z = B.near
	if z and not U[z.id] then z = nil end
	local zd
	if z then
		zd = math.sqrt((z.x - c.x) ^ 2 + (z.z - c.z) ^ 2)
		if zd > ENGAGE or zd < 1 then z = nil end
	end
	-- no enemy close: the soldiers near a hero go with him, three a hero (his torch lights their way at night)
	local ne = 0
	if not z then
		for i = 1, #HL do
			local h = HL[i]
			if h.inGame and h.u and U[h.u.id] then
				ne = ne + 1
				ESC[ne] = h
				h.escN = 0
				if ne >= ESCORT_H then break end
			end
		end
	end
	for i = ne + 1, #ESC do ESC[i] = nil end
	-- the line: before the door when nothing is in sight, else between the castle and the dead
	local dx, dz, out = 0, 1, c.half + 30
	if z then
		dx, dz = (z.x - c.x) / zd, (z.z - c.z) / zd
		out = math.max(c.half + 14, math.min(zd - 22, c.half + LINE_MAX))
	end
	local deep = A.night() >= DARK
	while out > c.half + 14 and (not A.groundY(c.x + dx * out, c.z + dz * out) or (deep and not A.litK(c.x + dx * out, c.z + dz * out))) do out = out - 8 end
	local lx, lz = c.x + dx * out, c.z + dz * out
	local px, pz = -dz, dx
	local row = math.max(1, math.min(8, nm))
	local j = 0
	for i = 1, nm do
		local u = MEL[i]
		local led = false
		if ne > 0 and not charge(u) then
			local best, bd = nil, ESCORT_R * ESCORT_R
			for e = 1, ne do
				local h = ESC[e]
				if h.escN < ESCORT_N then
					local q = (h.u.x - u.x) ^ 2 + (h.u.z - u.z) ^ 2
					if q < bd then best, bd = h, q end
				end
			end
			if best then
				led = true
				best.escN = best.escN + 1
				free(u)
				local a = best.escN * 2.1 + 2.6 + best.u.face
				local x, zz = best.u.x + math.sin(a) * 7, best.u.z + math.cos(a) * 7
				if bd > 100 and (u.x - x) ^ 2 + (u.z - zz) ^ 2 > 16 then u.order, u.target, u.attackOrder = { x, zz }, nil, nil end
			end
		elseif ne > 0 then led = true end
		if not led then
			if not charge(u) then
				local col, rw = j % row, math.floor(j / row)
				local off = (col - (row - 1) / 2) * 4.5
				post(u, lx + px * off - dx * rw * 4, lz + pz * off - dz * rw * 4)
			end
			j = j + 1
		end
	end
	-- the archers stand behind the line (those on a wall or a tower are not in this list)
	local rowA = math.max(1, math.min(8, na))
	for i = 1, na do
		local u = ARC[i]
		local col, rw = (i - 1) % rowA, math.floor((i - 1) / rowA)
		local off = (col - (rowA - 1) / 2) * 4
		post(u, lx + px * off - dx * (12 + rw * 4), lz + pz * off - dz * (12 + rw * 4))
	end
end

-- ===== the kingdom's own King =====
local function king()
	if B.kingH or not run() then return end
	local K = A.npcKing()
	local c = A.castle()
	if not K or not c then return end
	-- before his door, inside the walls: nobody leads him away
	K.stn, K.gx, K.gz = "def", c.x, c.z + c.half + 7
	if (State:GetAttribute("KPts") or 0) > 0 then
		A.kingTalent(talentN % 4)
		talentN = talentN + 1
	end
	if A.phase() ~= "wave" then return end
	local tn = workspace:GetServerTimeNow()
	local function ready(k) return (State:GetAttribute("KCD_" .. k) or 0) <= tn end
	local U = A.units()
	local n, hurt = 0, 0
	for _, u in ipairs(A.pbox(K.x, K.z, 40)) do
		if U[u.id] and u.team == "player" and u ~= K then
			n = n + 1
			if u.hp < u.max * 0.6 then hurt = hurt + 1 end
		end
	end
	local kf = K.hp / math.max(1, K.max)
	if (hurt >= 3 or kf < 0.5) and ready("heal") then A.kingSkill("heal") return end
	local e = A.znear(K.x, K.z, 44)
	if not e then
		-- the dead reach the walls: his cry carries the men around him
		if B.near and (B.nearD or 1e18) < (c.half + 70) ^ 2 and n >= 3 and ready("cry") then A.kingSkill("cry") end
		return
	end
	local ed = math.sqrt((e.x - K.x) ^ 2 + (e.z - K.z) ^ 2)
	if n >= 2 and ready("cry") then A.kingSkill("cry") return end
	if kf < 0.75 and ready("iron") then A.kingSkill("iron") return end
	if ed < 12 and ready("charge") then A.kingSkill("charge") return end
	if kf < 0.45 and ed < 30 and ready("rmp") then
		K.face = math.atan2(-(e.x - K.x), -(e.z - K.z))
		A.kingSkill("rmp")
		return
	end
	if (State:GetAttribute("CastleLife") or 100) <= 50 and ready("arms") then A.kingSkill("arms") return end
	if n >= 2 and (State:GetAttribute("KBC") or 0) <= tn then A.kingBanner() return end
	if ed < 9 and ready("parry") then A.kingSkill("parry") end
end

-- ===== the villagers =====
local function peasants(nw)
	local c = A.castle()
	if not c or not run() then
		-- the battle is over: the villagers inside go with the old world
		for i = #SHEL, 1, -1 do
			local u = SHEL[i]
			if u.m then u.m:Destroy() end
			SHEL[i] = nil
		end
		for k in pairs(IDLE) do IDLE[k] = nil end
		shelOn = false
		return
	end
	local U = A.units()
	local men = A.men()
	if not men then return end
	local nv = A.night()
	local doorX, doorZ = c.x, c.z + c.half + 5
	if shelOn then
		if nv < SHELTER_OFF and A.phase() ~= "wave" then shelOn = false end
	elseif nv >= SHELTER_ON and A.phase() == "wave" then
		shelOn = true
	end
	if not shelOn and #SHEL > 0 then
		-- dawn: they leave the castle a few at a time
		for _ = 1, 3 do
			local u = table.remove(SHEL)
			if not u then break end
			u.x, u.z = doorX + math.random(-8, 8), doorZ + math.random(0, 6)
			u.y = A.groundY(u.x, u.z) or c.y
			u.order = nil
			U[u.id] = u
			u.m.Parent = A.folder()
			A.place(u)
		end
		if #SHEL == 0 then A.msg("Dawn - the villagers leave the castle and go back to work") end
	end
	for i = 1, #men do
		local u = men[i]
		if u.t == "peasant" and u.team == "player" and U[u.id] then
			if shelOn then
				if (u.x - doorX) ^ 2 + (u.z - doorZ) ^ 2 < 144 then
					U[u.id] = nil
					u.m.Parent = nil
					u.order = nil
					SHEL[#SHEL + 1] = u
					IDLE[u.id] = nil
				else
					u.order = { doorX, doorZ }
				end
			elseif A.znear(u.x, u.z, FLEE) then
				u.order = { doorX, doorZ }
				IDLE[u.id] = nil
			else
				local q = IDLE[u.id]
				if not q then
					IDLE[u.id] = { u.x, u.z, nw }
				elseif u.wk or (u.carry or 0) > 0 or u.order or u.job == "f" or u.job == "r" or (u.x - q[1]) ^ 2 + (u.z - q[2]) ^ 2 > 9 then
					q[1], q[2], q[3] = u.x, u.z, nw
				elseif nw - q[3] > IDLE_T then
					-- nothing left of his trade within reach: he takes the next one
					u.job, u.node, u.pjob = NEXTJOB[u.job] or "w", nil, nil
					q[3] = nw
				end
			end
		end
	end
	if not shelOn then A.repair() end
end

-- ===== what the academy, the towers and the gates waited a player for (NaranxiaBastion's steward calls it when it has nothing to build) =====
function S.works(Pl, w)
	workN = workN + 1
	local k = workN % 4
	if k == 0 then return A.research() end
	local r = A.res()
	if r.g < 200 or r.w < 200 then return false end
	if k == 1 and w >= 3 then return A.towerUp() end
	if k == 2 and w >= 5 then return A.wallCat() end
	if k == 3 and w >= 2 and A.phase() == "rest" and gates() > 0 then
		-- a trap on the road before a gate: spikes, tar and nets in turn
		trapN = trapN + 1
		local q = GATES[trapN % #GATES + 1]
		local dx, dz = q[3] - Pl.cx, q[4] - Pl.cz
		local l = math.max(1, math.sqrt(dx * dx + dz * dz))
		local o, s = 10 + 4 * (trapN % 3), 4 * ((trapN % 5) - 2)
		return A.trap(({ "spikes", "tar", "net" })[trapN % 3 + 1], q[3] + dx / l * o - dz / l * s, q[4] + dz / l * o + dx / l * s)
	end
	return false
end

-- ===== something to do between two waves: the kids' arrow reads State "Goal" (Vector3) and "GoalText" =====
local goalV, goalT
local function setGoal(v, t)
	if goalV ~= v then goalV = v; State:SetAttribute("Goal", v) end
	if goalT ~= t then goalT = t; State:SetAttribute("GoalText", t) end
end
local function goals()
	local c = A.castle()
	if not c or not run() or A.phase() ~= "rest" or B.count < 1 then setGoal(nil, nil) return end
	local camps, ruins = A.feats()
	local best, bd, txt = nil, GOAL_R * GOAL_R, nil
	for i = 1, #ruins do
		local r = ruins[i]
		if not r.done then
			local q = (r.x - c.x) ^ 2 + (r.z - c.z) ^ 2
			if q < bd then best, bd, txt = r, q, "Treasure chest: run to it!" end
		end
	end
	if not best then
		for i = 1, #camps do
			local k = camps[i]
			if k.n > 0 then
				local q = (k.x - c.x) ^ 2 + (k.z - c.z) ^ 2
				if q < bd then best, bd, txt = k, q, "Camp of the dead: clear it for a reward!" end
			end
		end
	end
	if not best then setGoal(nil, nil) return end
	setGoal(Vector3.new(math.floor(best.x + 0.5), math.floor((A.groundY(best.x, best.z) or c.y) + 0.5), math.floor(best.z + 0.5)), txt)
end

-- the heroes' share: a chest opened, a camp cleared (the heroes within 70 studs), a caravan (every hero in the battle). d: tiles from the castle
function S.loot(kind, x, z, d)
	d = d or 0
	local R2 = (kind == "caravan") and 1e18 or 70 * 70
	local xp, coins, what = 0, 2, "A merchant caravan brings gifts"
	if kind == "chest" then xp, coins, what = 20 + math.floor(d * 0.2), 5 + math.floor(d / 10), "Treasure chest"
	elseif kind == "camp" then xp, coins, what = 40 + math.floor(d * 0.4), 10 + math.floor(d / 8), "Camp cleared" end
	for i = 1, #HL do
		local h = HL[i]
		local b = h.inGame and (h.u or h.dr)
		if b and h.g and (b.x - x) ^ 2 + (b.z - z) ^ 2 < R2 then
			KIT.reward(h, xp, coins, 0)
			local line = what .. ": +" .. coins .. " coins" .. ((xp > 0) and (", +" .. xp .. " xp") or "")
			if A.fx then A.fx(h.plr, "ok", line) else A.tell(h.plr, line) end -- hd-quality4: good news (green, coin sound)
		end
	end
end

-- twice a second (NaranxiaBastion's slow loop; n counts its calls)
function S.tick(n)
	local nw = os.clock()
	-- the soft rule of the veil for a hero: outside the kingdom's lights (his own torch aside) the dead hit him harder (NaranxiaHeroKit.take)
	local deep = run() and A.night() >= DARK
	local U = A.units()
	for i = 1, #HL do
		local h = HL[i]
		local u = h.u
		local dk = false
		if deep and h.inGame and u and U[u.id] then dk = not A.litK(u.x, u.z) end
		if h.dark ~= dk then
			h.dark = dk
			if h.plr.Parent then h.plr:SetAttribute("Dark", dk) end
		end
	end
	if n % 2 == 0 then army(nw) else king() end
	if n % 4 == 1 then peasants(nw) end
	if n % 4 == 3 then goals() end
end

function S.init(api, bastion, kit, profile, list)
	A, B, KIT, P, HL = api, bastion, kit, profile, list
	State = api.State
end

return S
