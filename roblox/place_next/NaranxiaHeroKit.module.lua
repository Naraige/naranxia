--!nocheck
-- NaranxiaHeroKit ("Heroes of the bastion", lots 2 to 6): what makes a hero his class. NaranxiaBastion owns the hero records and the
-- session; this module gives a hero's unit the numbers of NaranxiaClasses.statsFor (equip), strikes for him (strike), cuts what he takes
-- (take, hit), runs his abilities (skill), keeps the grounds and posts he lays (zones), his squad, and pays xp, coins and pass xp.
-- It reads the simulation only through the api of NaranxiaBastion (A) and writes the profile only through NaranxiaProfile (P).
-- Cost: every loop here is over the heroes (a fixed amount of work each), over the zones (a few a hero) or over the bodies the tick's own
-- grid returns for a small square. Nothing looks at every unit. Attributes are written only when their value changes.
-- Units of NaranxiaClasses: life and damage as they are, reach and speed in game pixels (x 0.1 = studs), radii in tiles (x 4 = studs).
-- Written without Luau-only syntax so the logic can be run outside Roblox with stub services (patches/hd-revamp2-server/test).
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("NaranxiaClasses"))
local CAT = require(RS:WaitForChild("NaranxiaCatalog"))

local K = {}
local A, B, P -- the server's api, NaranxiaBastion, NaranxiaProfile

-- ===== numbers to tune =====
local PX, TILE = 0.1, 4
local HP_K = C.HERO_LIFE or 2.5 -- KIDS (was 1; hd-quality4: the number lives in NaranxiaClasses): a hero's life is two and a half times statsFor's (a class dragon's too)
local RANGED_FROM = 100 -- a weapon reaching this far (px) shoots
local SWEEP = 0.5 -- share of a melee blow the other bodies of the sweep take (the cleave stat adds to it, 1 at most)
local SPLASH_K = 0.6 -- share of a hit the bodies inside the splash radius take
local ASSIST = 32 -- studs: every hero this close to a kill a hero had a hand in gets its xp
local CREDIT = 8 -- seconds a hero's hand stays on a body
local MIN_CD = 0.5 -- the least time between two uses of an ability without cooldown
local SQUAD_MAX = 6 -- soldiers of a standing squad
local CALL_MAX = 9 -- soldiers called by an ability, alive at once
local ZONE_MAX = 6 -- grounds and posts one hero keeps at once
local COIN_WAVE, COIN_WAVE_N = 5, 1 -- coins at the end of a wave: 5 + its number
local PASS_WAVE, PASS_WAVE_N = 10, 2 -- pass xp at the end of a wave: 10 + 2 x its number
local COIN_END, PASS_END, COIN_KILLS = 2, 5, 20 -- when the castle falls: 2 coins and 5 pass xp a wave held, 1 coin per 20 kills
local XP = C.XP_GAIN
local DARK_K = 1.25 -- HEROES3: what a hero takes more from the dead while he stands outside the kingdom's lights at deep night (h.dark, NaranxiaSteward)
local LOBBY_SCALE = 0.5 -- the size of a class dragon in the lobby (its wings span 13 studs)
-- the rider's own skills (NaranxiaServer dragonSkill), first on the dragon's ability bar: their cooldowns are the game's
local DRAB = { ddive = { name = "Dive", cd = 14, k = "dive" }, dball = { name = "Fireball", cd = 6, k = "ball" }, droar = { name = "Roar", cd = 18, k = "roar" } }
local DRORD = { "ddive", "dball", "droar" }

local HL -- NaranxiaBastion's list of hero records
local ZONES = {} -- grounds and posts
local THORN = {} -- the dead who struck a hero with thorns: what they take at the next step
local DEAD = {} -- kills waiting for their xp: { x, z, value, hero } flat
local LIGHTS = {} -- standards planted: { x, z, radius } read by the server's night
local BUF, BUF2 = {}, {}
local zoneFolder

local function clamp(v, lo, hi) if v < lo then return lo elseif v > hi then return hi end return v end
local function now() return os.clock() end
local function sset(inst, k, v) if inst:GetAttribute(k) ~= v then inst:SetAttribute(k, v) end end
local function body(h) return h.u or h.dr end
-- hd-perf3: rings go to the players near them, arrows ride the units' packets, life and blows go through NaranxiaServer's helpers
local function ring(x, y, z, kind) if A.ring then A.ring(Vector3.new(x, y, z), kind) else A.fxAll("ring", Vector3.new(x, y, z), kind) end end
local function arw(a, b, k) if A.arrow then A.arrow(a, b, k) else A.fxAll("arrow", a, b, k) end end
local function uhp(u) if A.hp then A.hp(u) else sset(u.m, "HP", math.floor(u.hp)) end end
local function uatk(u) if A.atk then A.atk(u) else u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1) end end

-- the dead inside a circle, copied out of the grid's shared list; returns how many (in BUF)
local function zin(x, z, r)
	local n = 0
	local U = A.units()
	for _, e in ipairs(A.zbox(x, z, r)) do
		if U[e.id] and (e.x - x) ^ 2 + (e.z - z) ^ 2 < r * r then n = n + 1; BUF[n] = e end
	end
	for i = n + 1, #BUF do BUF[i] = nil end
	return n
end
-- the kingdom's men (soldiers and heroes in the battle) inside a circle, in BUF2
local function allies(x, z, r)
	local n = 0
	local U = A.units()
	for _, e in ipairs(A.pbox(x, z, r)) do
		if U[e.id] and e.team == "player" and (e.x - x) ^ 2 + (e.z - z) ^ 2 < r * r then n = n + 1; BUF2[n] = e end
	end
	for i = n + 1, #BUF2 do BUF2[i] = nil end
	return n
end

-- ===== equip: the unit takes the numbers and the look of the hero's class, level and wheel =====
local function abilityList(h)
	local st = h.st
	local c = C.CLASSES[h.cls]
	local out = {}
	local t = workspace:GetServerTimeNow()
	local nw = now()
	local dr = h.dr
	if dr then
		for i = 1, #DRORD do
			local key = DRORD[i]
			if key == "ddive" or (key == "dball" and (dr.ballN or 0) > 0) or (key == "droar" and (dr.roarN or 0) > 0) then
				local left = (h.ab[key] or 0) - nw
				out[#out + 1] = { key = key, name = DRAB[key].name, cd = DRAB[key].cd, ready = left > 0 and math.floor((t + left) * 10 + 0.5) / 10 or 0 }
			end
		end
	end
	for i = 1, #c.order do
		local node = c.nodes[c.order[i]]
		local key = node.effect.key
		local a = st.abilities[key]
		if a and a.node == node.id then
			local left = (h.ab[key] or 0) - nw
			out[#out + 1] = { key = key, name = node.name, cd = math.floor(math.max(MIN_CD, a.cd) * 10 + 0.5) / 10, ready = left > 0 and math.floor((t + left) * 10 + 0.5) / 10 or 0 }
		end
	end
	return out
end
local function publishAbilities(h)
	if not h.plr.Parent or not h.st then return end
	local ok, json = pcall(function() return HttpService:JSONEncode(abilityList(h)) end)
	if ok and json ~= h.abJ then h.abJ = json; h.plr:SetAttribute("Abilities", json) end
end
function K.cos(h, u)
	if not u or not u.m then return end
	for i = 1, #CAT.SLOTS do
		local slot = CAT.SLOTS[i]
		sset(u.m, "Cos_" .. slot, P.cos(h.plr, slot))
	end
end
-- the weapon a hero carries, as an id: "<class>" for the class weapon, "<class>.<spec>" for a specialisation's
local function weaponId(cls, st) return st.spec and (cls .. "." .. st.spec) or cls end

function K.equip(h, u, keep)
	if not P or not C then return end -- (a hero made before the kit is started: equipped at his next refresh)
	local cls = h.cls or P.classOf(h.plr)
	h.cls = cls
	h.ab = h.ab or {}
	local lv = P.level(h.plr, cls)
	local st = C.statsFor(cls, lv, P.nodes(h.plr, cls))
	if not st then return end
	h.st, h.lv = st, lv
	publishAbilities(h)
	if not u then return end
	local d = u.hd
	if not d then
		d = setmetatable({}, { __index = A.U[u.t] })
		u.hd = d
		u.d = d
	end
	d.hp, d.dmg, d.cdt = st.hp * HP_K, st.damage, st.period
	d.rng, d.spd = st.range * PX, st.speed * PX
	d.ranged = st.range >= RANGED_FROM
	local f = (keep and u.max > 0) and clamp(u.hp / u.max, 0, 1) or 1
	u.max = math.floor(d.hp + 0.5)
	u.hp = math.max(1, u.max * f)
	u.lt = (st.light > 0) and st.light * TILE or nil
	if st.aura then
		u.auR, u.auP = st.aura.radius * TILE, 1 + st.aura.damage / 100
	else
		u.auR, u.auP = nil, nil
	end
	local m = u.m
	sset(m, "MaxHP", u.max)
	sset(m, "HP", math.floor(u.hp))
	sset(m, "Class", cls)
	sset(m, "Spec", st.spec or "")
	sset(m, "Lvl", lv)
	sset(m, "Tier", st.tier)
	sset(m, "Weapon", weaponId(cls, st))
	K.cos(h, u)
end
-- HEROES3: the Dragon class IS the rider's dragon of the game (NaranxiaServer: flight, held fire, fireball, roar, dive, claws, hunters,
-- growth, the skill tree bought with dragon gold). Its level is the class level of the profile; what the class adds weighs on top:
-- hpW (the kids' life factor and the wheel's life nodes), fireW (the wheel's damage and ability power), mendW (the same life factor and its regeneration).
function K.dragon(h, d)
	h.cls = "dragon"
	h.ab = h.ab or {}
	local lv = P.level(h.plr, "dragon")
	local st = C.statsFor("dragon", lv, P.nodes(h.plr, "dragon"))
	local st0 = C.statsFor("dragon", lv, {}) or st
	h.st, h.lv = st, lv
	d.hk = h
	d.lv = lv
	d.hpW = HP_K * ((st0.hp > 0) and st.hp / st0.hp or 1)
	d.fireW = ((st0.damage > 0) and st.damage / st0.damage or 1) * (1 + (st.ability_power or 0) / 100)
	d.mendW = HP_K * (1 + st.regen / 5)
	local fresh = not d.eq
	d.eq = true
	A.dragonApply(d) -- life (its share kept), fire, radius, ball, roar, lungs, size: the rider's own rules
	if fresh then d.hp = d.max end
	local m = d.m
	sset(m, "MaxHP", d.max); sset(m, "HP", math.floor(d.hp))
	sset(m, "Class", "dragon"); sset(m, "Spec", st.spec or ""); sset(m, "Lvl", lv); sset(m, "Tier", st.tier); sset(m, "Weapon", weaponId("dragon", st))
	sset(m, "Owner", h.plr.UserId)
	for i = 1, #CAT.SLOTS do sset(m, "Cos_" .. CAT.SLOTS[i], P.cos(h.plr, CAT.SLOTS[i])) end
	publishAbilities(h)
end
-- a class dragon falls: back by the heroes' rule (3 s and half a second a wave, 12 at most); returns the delay to the server
function K.dfell(d)
	local h = d.hk
	if not h then return nil end
	h.fx0, h.fz0 = d.x, d.z
	h.grdT, h.rageT, h.brT = nil, nil, nil
	local t = C.respawnTime(A.wave(), (h.st and h.st.respawn) or 0)
	if h.plr.Parent then
		h.plr:SetAttribute("HeroId", 0)
		h.plr:SetAttribute("Respawn", workspace:GetServerTimeNow() + t)
	end
	return t
end
function K.drose(d)
	local h = d.hk
	if not h or not h.plr.Parent or h.dr ~= d then return end
	h.plr:SetAttribute("Respawn", 0)
	h.plr:SetAttribute("HeroId", d.id or 0)
end
-- a skill of the rider's tree was bought: its numbers and the ability bar again
function K.dref(plr)
	for i = 1, #HL do
		local h = HL[i]
		if h.plr == plr and h.dr then h.abJ = nil; K.dragon(h, h.dr) end
	end
end
-- the body of the Dragon class in the lobby: the rider's dragon at half size over the hero's unit, which keeps only its box and his name
-- (no Type: the clients draw no soldier). It perches when he stands and hovers when he walks; a Heartbeat moves the bodies that moved.
local PERCH = {}
function K.perch(h, u)
	local ok, m = pcall(A.dragonBody)
	if not ok or not m then return end
	for _, p in ipairs(u.m:GetDescendants()) do if p:IsA("BasePart") then p.Transparency = 1 end end
	u.m:SetAttribute("Type", nil)
	m.Name = "LobbyDragon"
	u.m.Name = "dragon" -- hd-quality4: the hidden box of a Dragon player in the lobby says what it is (it kept the name "knight"; it has no Type so that no soldier is drawn)
	local tier = (h.st and h.st.tier) or 1
	pcall(function() m:ScaleTo(LOBBY_SCALE * (({ 0.9, 1, 1.12 })[tier] or 1)) end)
	m:PivotTo(CFrame.new(u.x, u.y + 2.3, u.z) * CFrame.Angles(0, u.face or 0, 0))
	m.Parent = u.m
	h.lb = { m = m, y = u.y + 2.3 }
	if not table.find(PERCH, h) then PERCH[#PERCH + 1] = h end
end
local function perchStep()
	for i = #PERCH, 1, -1 do
		local h = PERCH[i]
		local lb, u = h.lb, h.u
		if not lb or not u or not lb.m.Parent or h.inGame then
			if lb and not lb.m.Parent then h.lb = nil end
			PERCH[i] = PERCH[#PERCH]
			PERCH[#PERCH] = nil
		else
			local want = u.y + ((u.aW == true) and 4.8 or 2.3)
			lb.y = lb.y + (want - lb.y) * 0.3
			if lb.x ~= u.x or lb.z ~= u.z or lb.f ~= u.face or math.abs(lb.y - (lb.py or 0)) > 0.03 then
				lb.x, lb.z, lb.f, lb.py = u.x, u.z, u.face, lb.y
				lb.m:PivotTo(CFrame.new(u.x, lb.y, u.z) * CFrame.Angles(0, u.face or 0, 0))
			end
		end
	end
end
-- the heroes' share of a chest, a camp, a ring race (NaranxiaSteward.loot, NaranxiaServer DRRACE)
function K.reward(h, xp, coins, passXp) K.gainOf(h, xp, coins, passXp) end
function K.drace(d, w)
	local h = d.hk
	if not h or not h.g then return end
	K.gainOf(h, 30 + 5 * w, 10 + w, 5)
	A.fx(h.plr, "ok", "Ring race won: +" .. (10 + w) .. " coins, +" .. (30 + 5 * w) .. " xp")
end

-- ===== the squad: soldiers who follow a hero (the server's own followers: u.cap and its slots) =====
local function squadUnit(h, u, t, power, life)
	if not A.U[t] then t = "knight" end
	local a = math.random() * 6.2832
	local s = A.spawnUnit(t, u.x + math.cos(a) * 5, u.z + math.sin(a) * 5, "player")
	if power and power > 0 then
		local d = setmetatable({}, { __index = A.U[t] })
		d.hp, d.dmg = A.U[t].hp * (1 + power / 100), A.U[t].dmg * (1 + power / 100)
		s.d = d
		s.max = math.floor(d.hp + 0.5); s.hp = s.max
		sset(s.m, "MaxHP", s.max); sset(s.m, "HP", s.max)
	end
	s.sqH = h
	s.sqT = life and (now() + life) or nil
	u.sq = u.sq or {}
	u.sq[#u.sq + 1] = s
	s.cap, s.hc = u, 0
	h.sq[#h.sq + 1] = s
	return s
end
local function squadClean(h)
	local U = A.units()
	local sq = h.sq
	local nw = now()
	for i = #sq, 1, -1 do
		local s = sq[i]
		if s.sqT and s.sqT <= nw and U[s.id] then U[s.id] = nil; s.m:Destroy() end
		if not U[s.id] then sq[i] = sq[#sq]; sq[#sq] = nil end
	end
end
local function squadDrop(h)
	if not h.sq or not A then return end -- (a hero leaving before the kit is started has no squad)
	local U = A.units()
	for i = #h.sq, 1, -1 do
		local s = h.sq[i]
		if U[s.id] then U[s.id] = nil; s.m:Destroy() end
		h.sq[i] = nil
	end
end
-- the standing squad of a captain: filled when he enters, rises again, and after each wave
local function squadFill(h)
	local u, st = h.u, h.st
	if not u or not st or not st.squad or st.squad.unit == "guard" or not h.inGame then return end -- the King's guards are the server's own
	squadClean(h)
	local have = 0
	for i = 1, #h.sq do if not h.sq[i].sqT then have = have + 1 end end
	local want = math.min(SQUAD_MAX, st.squad.size)
	for _ = have + 1, want do squadUnit(h, u, st.squad.unit, st.squad.power, nil) end
end

-- ===== damage a hero deals =====
local function dmgMul(h, u, nw)
	local st = h.st
	local m = 1
	if u and u.id then
		m = A.buffMul(u)
		if st.low_hp_damage > 0 and u.max > 0 then m = m * (1 + st.low_hp_damage / 100 * (1 - clamp(u.hp / u.max, 0, 1))) end
	end
	if h.rageT and h.rageT > nw then m = m * h.rageK end
	return m
end
-- one body takes `dmg` from the hero: giant killer, critical hit, burn, slow, life steal; the kill is counted when the body falls (zdead)
local function hurt(h, z, dmg, weapon)
	local st = h.st
	local U = A.units()
	if not U[z.id] then return 0 end
	local nw = now()
	if st.vs_big > 0 and (z.boss or z.t == "brute") then dmg = dmg * (1 + st.vs_big / 100) end
	if weapon then
		if st.crit > 0 and math.random() * 100 < st.crit then dmg = dmg * 2 end
		if st.burn > 0 then z.burnT = 3; z.burnD = math.max(z.burnD or 0, st.burn) end
		if st.slow > 0 then z.hsT = nw + 1.5; z.hsK = 1 - st.slow / 100 end
	end
	local u = h.u
	z.lastBy = (u and u.t) or "dragon"
	z.lastH, z.lastHT = h, nw
	local before = z.hp
	A.damageUnit(z, dmg)
	-- KIDS: what he hit is shown on his own screen (Fx "hits": x, y, z, damage, 1 if the body fell, five numbers a body; eight bodies
	-- a message, twelve when the last ones fell). K.flush sends it once a blow, an ability or a step.
	local hf = h.hf
	if not hf then hf = {}; h.hf = hf end
	local hn = #hf
	if hn < 40 or (hn < 60 and not U[z.id]) then
		hf[hn + 1], hf[hn + 2], hf[hn + 3], hf[hn + 4], hf[hn + 5] = math.floor(z.x), math.floor(z.y or 0), math.floor(z.z), math.floor(dmg + 0.5), U[z.id] and 0 or 1
	end
	if weapon and st.lifesteal > 0 and u and U[u.id] and u.hp < u.max then
		u.hp = math.min(u.max, u.hp + math.min(dmg, before) * st.lifesteal / 100)
		uhp(u)
	end
	return dmg
end
-- what a class dragon's fire does to one of the dead (NaranxiaServer DRHIT). quiet: the held breath, many small burns a second:
-- no number on the screen until the body falls
function K.dhit(h, z, dmg, quiet)
	if not h.st then A.damageUnit(z, dmg) return end
	if not quiet then hurt(h, z, dmg, false) return end
	local st = h.st
	if st.vs_big > 0 and (z.boss or z.t == "brute") then dmg = dmg * (1 + st.vs_big / 100) end
	if st.burn > 0 then z.burnT = 3; z.burnD = math.max(z.burnD or 0, st.burn) end
	z.lastH, z.lastHT = h, now()
	z.bq = (z.bq or 0) + dmg
	A.damageUnit(z, dmg)
	if not A.units()[z.id] then
		local hf = h.hf
		if not hf then hf = {}; h.hf = hf end
		local n = #hf
		if n < 60 then hf[n + 1], hf[n + 2], hf[n + 3], hf[n + 4], hf[n + 5] = math.floor(z.x), math.floor(z.y or 0), math.floor(z.z), math.floor(z.bq + 0.5), 1 end
	end
end
-- the body a hero looks at: the nearest of the dead in a cone before him within `range` studs
local function aimAt(b, range)
	local fx, fz = -math.sin(b.face), -math.cos(b.face)
	local best, bd = nil, range * range
	local U = A.units()
	for _, z in ipairs(A.zbox(b.x + fx * range * 0.5, b.z + fz * range * 0.5, range * 0.5 + 8)) do
		if U[z.id] then
			local dx, dz = z.x - b.x, z.z - b.z
			local d2 = dx * dx + dz * dz
			if d2 < bd and dx * fx + dz * fz > 0.5 * math.sqrt(d2) then best, bd = z, d2 end
		end
	end
	return best, fx, fz
end
-- where an aimed ability lands: on the body he looks at, else `ahead` studs before him (a dragon: where its rider aims)
local function spot(h, b, range, ahead)
	if h.dr and h.dr.aim then return h.dr.aim.X, h.dr.aim.Z end
	local z, fx, fz = aimAt(b, range)
	if z then return z.x, z.z, z end
	return b.x + fx * ahead, b.z + fz * ahead
end
local function burst(h, x, z, r, dmg)
	local n = zin(x, z, r)
	for i = 1, n do hurt(h, BUF[i], dmg, false) end
	return n
end

-- a hero's blow (the server's tick calls it for a hero who asked to strike)
local HIT = {}
function K.strike(u)
	if (u.cd or 0) > 0 then return end
	local h = u.hk
	local st, d = h.st, u.d
	local nw = now()
	if u.faceReq then u.face = u.faceReq; u.faceReq = nil end
	local fast = (h.rageT and h.rageT > nw) and h.rageK or 1
	u.cd = d.cdt / fast
	u.ftT = nw
	uatk(u)
	local fx, fz = -math.sin(u.face), -math.cos(u.face)
	local dmg = st.damage * dmgMul(h, u, nw)
	local splash = st.splash * PX
	if d.ranged then
		local rng = d.rng + d.r
		local best = aimAt(u, rng)
		if not best then return end
		arw(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(best.x, best.y + 2, best.z), st.weapon.type)
		local bx, bz = best.x, best.z
		hurt(h, best, dmg, true)
		-- the missile goes on through `pierce` more bodies near the first, and bursts within the splash radius
		local more = st.pierce
		if more > 0 or splash > 0 then
			local n = zin(bx, bz, math.max(splash, more > 0 and 6 or 0))
			for i = 1, n do HIT[i] = BUF[i] end
			for i = 1, n do
				local z = HIT[i]
				HIT[i] = nil
				if z ~= best then
					local d2 = (z.x - bx) ^ 2 + (z.z - bz) ^ 2
					if more > 0 then more = more - 1; hurt(h, z, dmg * 0.7, true)
					elseif d2 < splash * splash then hurt(h, z, dmg * SPLASH_K, false) end
				end
			end
		end
		return
	end
	-- hand to hand: a sweep before him; the third blow in a row is wider and harder. The nearest body takes the whole blow (a thrust:
	-- `pierce` more of them), the others the sweep's share plus the cleave stat.
	u.cmb = (nw - (u.cmbT or -9) < d.cdt + 1.2) and (((u.cmb or 0) % 3) + 1) or 1
	u.cmbT = nw
	local ch = u.cmb == 3
	local reach = d.rng + d.r
	local px, pz = u.x + fx * (reach + 1.2), u.z + fz * (reach + 1.2)
	local Rr = (reach + 2.4) * (ch and 1.35 or 1) + splash
	if ch then dmg = dmg * 1.6 end
	local n = zin(px, pz, Rr)
	if n == 0 then return end
	for i = 1, n do
		local z = BUF[i]
		HIT[i] = z
		z.hq = (z.x - u.x) ^ 2 + (z.z - u.z) ^ 2
	end
	local full = 1 + ((st.weapon.type == "pierce") and st.pierce or 0)
	local share = math.min(1, SWEEP + st.cleave / 100)
	for k = 1, math.min(full, n) do
		local bi = k
		for i = k + 1, n do if HIT[i].hq < HIT[bi].hq then bi = i end end
		HIT[k], HIT[bi] = HIT[bi], HIT[k]
	end
	for i = 1, n do
		local z = HIT[i]
		HIT[i] = nil
		hurt(h, z, (i <= full) and dmg or dmg * share, true)
	end
end

-- ===== damage taken =====
-- every unit's damage passes here (NaranxiaServer damageUnit): marks on the dead, wards and shields on the kingdom's men, a hero's armour
function K.take(u, dmg)
	local nw = now()
	if u.mkT then
		if u.mkT > nw then dmg = dmg * u.mkK else u.mkT = nil end
	end
	if u.wdT then
		if u.wdT > nw then dmg = dmg * u.wdK else u.wdT = nil end
	end
	local h = u.hk
	if h and h.st then
		dmg = dmg * (1 - h.st.armor / 100)
		if h.grdT and h.grdT > nw then dmg = dmg * h.grdK end
		if h.dark then dmg = dmg * DARK_K end -- HEROES3: the veil's soft rule for a hero
	end
	if u.shd then
		if u.shT > nw and u.shd > 0 then
			local a = math.min(u.shd, dmg)
			u.shd = u.shd - a
			dmg = dmg - a
		else
			u.shd = nil
		end
	end
	return dmg
end
-- a blow of one of the dead on a hero (NaranxiaServer hitDmg): blocked from the front, returned by thorns at the next step
function K.hit(att, u, m)
	local h = u.hk
	local st = h and h.st
	if not st then return m end
	if st.block > 0 then
		local dx, dz = att.x - u.x, att.z - u.z
		if dx * -math.sin(u.face) + dz * -math.cos(u.face) > 0 and math.random() * 100 < st.block then return 0 end
	end
	if st.thorns > 0 and att.team == "zombie" and not att.d.ranged then
		if not att.thQ then THORN[#THORN + 1] = att; att.thQ = 0; att.thH = h end
		att.thQ = att.thQ + m * st.thorns / 100
	end
	return m
end
-- one of the dead fell (NaranxiaServer kill): its xp waits for the next step. Only bodies a hero had a hand in count.
function K.zdead(z)
	local h = z.lastH
	if not h or now() - (z.lastHT or 0) > CREDIT then return end
	local n = #DEAD
	DEAD[n + 1], DEAD[n + 2], DEAD[n + 3], DEAD[n + 4] = z.x, z.z, (z.boss and XP.boss) or (z.t == "brute" and XP.brute) or XP.kill, h
end

-- ===== gains =====
local function gain(h, xp, coins, passXp)
	local g = h.g
	if not g then return end
	if xp > 0 then
		if h.dr and h.dr.xpK then xp = math.floor(xp * h.dr.xpK + 0.5) end -- the rider's Bond skills: +10 % xp each
		local l0, l1 = P.addXp(h.plr, h.cls, xp)
		g.xp = g.xp + xp
		if l1 > l0 then
			-- a new level: more life and damage at once
			if h.u and A.units()[h.u.id] then K.equip(h, h.u, true) elseif h.dr then K.dragon(h, h.dr) end
		end
	end
	if coins > 0 then P.addCoins(h.plr, coins); g.coins = g.coins + coins end
	if passXp > 0 then P.addPassXp(h.plr, passXp); g.passXp = g.passXp + passXp end
end
K.gainOf = gain
-- life given back by a hero: 1 xp per 100
local function healed(h, amount)
	h.hq = (h.hq or 0) + amount
	if h.hq >= 100 then
		local n = math.floor(h.hq / 100)
		h.hq = h.hq - n * 100
		h.xq = (h.xq or 0) + n * XP.heal100
	end
end
local function mend(h, u, amount)
	if u.hp >= u.max then return end
	local a = math.min(u.max - u.hp, amount)
	u.hp = u.hp + a
	uhp(u)
	if h then healed(h, a) end
end
-- the kills of the last half second: xp to the killer and to every hero within ASSIST studs (heroes bucketed once, each kill reads 9 cells)
local CELLS = {}
local function payKills()
	local n = #DEAD
	if n == 0 then return end
	for k in pairs(CELLS) do CELLS[k] = nil end
	for i = 1, #HL do
		local h = HL[i]
		local b = h.inGame and body(h)
		if b then
			local key = math.floor(b.x / ASSIST) * 65536 + math.floor(b.z / ASSIST)
			local c = CELLS[key]
			if not c then c = {}; CELLS[key] = c end
			c[#c + 1] = h
		end
	end
	for i = 1, n, 4 do
		local x, z, v, killer = DEAD[i], DEAD[i + 1], DEAD[i + 2], DEAD[i + 3]
		if killer.g then killer.k = killer.k + 1; killer.g.kills = killer.g.kills + 1 end
		local got = false
		local cx, cz = math.floor(x / ASSIST), math.floor(z / ASSIST)
		for a = cx - 1, cx + 1 do
			for bq = cz - 1, cz + 1 do
				local c = CELLS[a * 65536 + bq]
				if c then
					for j = 1, #c do
						local h = c[j]
						local b = body(h)
						if b and (b.x - x) ^ 2 + (b.z - z) ^ 2 < ASSIST * ASSIST then
							h.xq = (h.xq or 0) + v
							if h == killer then got = true end
						end
					end
				end
			end
		end
		if not got and killer.inGame then killer.xq = (killer.xq or 0) + v end
	end
	for i = n, 1, -1 do DEAD[i] = nil end
end

-- ===== grounds and posts (zones): sanctuary, standard, tar, burning ground, spike pit, ballista post =====
local ZCOL = {
	sanctuary = Color3.fromRGB(255, 236, 150), banner = Color3.fromRGB(255, 200, 90), tar = Color3.fromRGB(40, 36, 44), fire = Color3.fromRGB(255, 120, 40),
	trap = Color3.fromRGB(150, 150, 160), turret = Color3.fromRGB(150, 110, 70),
}
local function relight()
	for i = #LIGHTS, 1, -1 do LIGHTS[i] = nil end
	for i = 1, #ZONES do
		local q = ZONES[i]
		if q.k == "banner" then LIGHTS[#LIGHTS + 1] = { q.x, q.z, q.r } end
	end
	A.setLights(LIGHTS)
end
local function zoneEnd(i)
	local q = ZONES[i]
	if q.part then q.part:Destroy() end
	ZONES[i] = ZONES[#ZONES]
	ZONES[#ZONES] = nil
	local zl = q.h.zl
	for j = #zl, 1, -1 do if zl[j] == q then table.remove(zl, j) end end
	if q.k == "banner" then relight() end
end
-- a marker the clients may dress: one flat part with Kind = "Zone", Type = key, R, Owner, Until (server time)
local function zoneAdd(h, k, x, z, r, life, v, limit)
	local y = A.groundY(x, z)
	if not y then return nil end
	h.zl = h.zl or {}
	-- his oldest of the same kind goes when the limit is reached
	local same = 0
	for j = 1, #h.zl do if h.zl[j].k == k then same = same + 1 end end
	if same >= limit or #h.zl >= ZONE_MAX then
		local old
		for j = 1, #h.zl do
			if h.zl[j].k == k or same < limit then old = h.zl[j] break end
		end
		for i = 1, #ZONES do
			if ZONES[i] == old then zoneEnd(i) break end
		end
	end
	local q = { h = h, k = k, x = x, z = z, y = y, r = r, t = now() + life, v = v, n = 0 }
	if not zoneFolder or not zoneFolder.Parent then
		zoneFolder = Instance.new("Folder")
		zoneFolder.Name = "HeroZones"
		zoneFolder.Parent = workspace:FindFirstChild("Game") or workspace
	end
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = ZCOL[k] or Color3.new(1, 1, 1)
	p.Transparency = 0.55
	local post = k == "turret" or k == "banner"
	p.Size = post and Vector3.new(2, 8, 2) or Vector3.new(r * 2, 0.3, r * 2)
	p.CFrame = CFrame.new(x, y + (post and 4 or 0.2), z)
	p.Name = k
	p:SetAttribute("Kind", "Zone"); p:SetAttribute("Type", k); p:SetAttribute("R", r)
	p:SetAttribute("Owner", h.plr.UserId); p:SetAttribute("Until", workspace:GetServerTimeNow() + life)
	p.Parent = zoneFolder
	q.part = p
	ZONES[#ZONES + 1] = q
	h.zl[#h.zl + 1] = q
	if k == "banner" then relight() end
	return q
end
local function zoneStep(nw, dt)
	for i = #ZONES, 1, -1 do
		local q = ZONES[i]
		local h = q.h
		if q.t <= nw or not h.plr.Parent or not h.inGame then
			zoneEnd(i)
		elseif q.k == "sanctuary" then
			for j = 1, allies(q.x, q.z, q.r) do mend(h, BUF2[j], BUF2[j].max * q.v / 100 * dt) end
		elseif q.k == "banner" then
			local kp = 1 + q.v / 100
			for j = 1, allies(q.x, q.z, q.r) do
				local u = BUF2[j]
				if not (u.cryT and u.cryT > nw + 1.2 and (u.cryP or 1) >= kp) then u.cryT, u.cryP, u.cryW = nw + 1.2, kp, 1 end
			end
		elseif q.k == "tar" then
			for j = 1, zin(q.x, q.z, q.r) do BUF[j].hsT = nw + 0.8; BUF[j].hsK = 1 - q.v / 100 end
		elseif q.k == "fire" then
			for j = 1, zin(q.x, q.z, q.r) do
				local z = BUF[j]
				z.burnT = 1.2; z.burnD = math.max(z.burnD or 0, q.v)
				z.lastH, z.lastHT = h, nw
			end
		elseif q.k == "trap" then
			local n = zin(q.x, q.z, 3)
			for j = 1, n do HIT[j] = BUF[j] end
			for j = 1, n do
				local z = HIT[j]
				HIT[j] = nil
				if q.n < 8 then q.n = q.n + 1; hurt(h, z, q.v, false) end
			end
			if q.n >= 8 then zoneEnd(i) end
		elseif q.k == "turret" then
			q.n = q.n + dt
			if q.n >= 1 then
				q.n = 0
				local z = A.znear(q.x, q.z, 48)
				if z then
					arw(Vector3.new(q.x, q.y + 7, q.z), Vector3.new(z.x, z.y + 2, z.z), "bolt")
					hurt(h, z, q.v, false)
				end
			end
		end
	end
end

-- ===== abilities =====
-- each returns false when it could not be used (no cooldown is spent then)
local AB = {}
-- you take v % less for dur s; with a radius, the men within it too
function AB.guard(h, b, a, nw)
	h.grdT, h.grdK = nw + a.dur, 1 - clamp(a.value, 0, 90) / 100
	if a.radius > 0 then
		for i = 1, allies(b.x, b.z, a.radius * TILE) do
			local u = BUF2[i]
			if u ~= h.u then u.wdT, u.wdK = nw + a.dur, 1 - clamp(a.value, 0, 90) / 100 end
		end
	end
	ring(b.x, b.y, b.z, "iron")
end
function AB.taunt(h, b, a, nw)
	local u = h.u
	if not u then return false end
	for i = 1, zin(b.x, b.z, a.radius * TILE) do
		local z = BUF[i]
		if not z.boss then z.target, z.tkind, z.scan = u, "u", a.dur end
	end
	ring(b.x, b.y, b.z, "cry")
end
-- a rush: he runs 2.2 times faster for a second and everything on the way before him is hit
function AB.charge(h, b, a, nw)
	local fx, fz = -math.sin(b.face), -math.cos(b.face)
	local w = math.max(1.5, a.radius) * TILE
	local dmg = h.st.damage * a.value / 100 * dmgMul(h, h.u, nw)
	if h.u then h.u.chargeT = nw + 1 end
	local n = zin(b.x + fx * 10, b.z + fz * 10, 10 + w)
	for i = 1, n do HIT[i] = BUF[i] end
	for i = 1, n do
		local z = HIT[i]
		HIT[i] = nil
		local dx, dz = z.x - b.x, z.z - b.z
		local along = dx * fx + dz * fz
		if along > -2 and along < 20 and math.abs(dx * fz - dz * fx) < w then hurt(h, z, dmg, false) end
	end
	ring(b.x, b.y, b.z, "charge")
end
function AB.whirl(h, b, a, nw)
	local dmg = h.st.damage * a.value / 100 * dmgMul(h, h.u, nw)
	local n = zin(b.x, b.z, a.radius * TILE)
	for i = 1, n do HIT[i] = BUF[i] end
	for i = 1, n do local z = HIT[i]; HIT[i] = nil; hurt(h, z, dmg, false) end
	if h.u then uatk(h.u) end
	ring(b.x, b.y, b.z, "charge")
end
-- one heavy blow on the body he looks at; it reels (held, and it does not strike) for dur s
function AB.smash(h, b, a, nw)
	local range = (h.u and (h.u.d.rng + h.u.d.r + 4)) or 60
	local z = aimAt(b, range)
	if not z then return false end
	if not z.boss then z.netT = nw + a.dur; z.cd = (z.cd or 0) + a.dur end
	if h.u and h.u.d.ranged then arw(Vector3.new(b.x, b.y + 3, b.z), Vector3.new(z.x, z.y + 2, z.z), h.st.weapon.type) end
	ring(z.x, z.y, z.z, "stomp")
	hurt(h, z, h.st.damage * a.value / 100 * dmgMul(h, h.u, nw), false)
end
function AB.rage(h, b, a, nw)
	h.rageT, h.rageK = nw + a.dur, 1 + a.value / 100
	ring(b.x, b.y, b.z, "cry")
end
function AB.heal(h, b, a, nw)
	for i = 1, allies(b.x, b.z, a.radius * TILE) do mend(h, BUF2[i], BUF2[i].max * a.value / 100) end
	ring(b.x, b.y, b.z, "heal")
end
function AB.sanctuary(h, b, a, nw)
	if not zoneAdd(h, "sanctuary", b.x, b.z, a.radius * TILE, a.dur, a.value, 1) then return false end
	ring(b.x, b.y, b.z, "heal")
end
function AB.barrier(h, b, a, nw)
	for i = 1, allies(b.x, b.z, a.radius * TILE) do
		local u = BUF2[i]
		local s = u.max * a.value / 100
		if not (u.shd and u.shT > nw and u.shd > s) then u.shd, u.shT = s, nw + a.dur end
	end
	healed(h, 20)
	ring(b.x, b.y, b.z, "iron")
end
-- the fallen heroes within the radius of where they fell stand up at once
function AB.revive(h, b, a, nw)
	local R2 = (a.radius * TILE) ^ 2
	local n = 0
	for i = 1, #HL do
		local o = HL[i]
		if o ~= h and o.resp and o.inGame and o.fx0 and (o.fx0 - b.x) ^ 2 + (o.fz0 - b.z) ^ 2 < R2 then
			if B.revive(o, clamp(a.value, 5, 100) / 100) then n = n + 1; healed(h, 100) end
		end
	end
	if n == 0 then return false end
	ring(b.x, b.y, b.z, "heal")
end
-- the men within the radius hit v % harder (the server's war cry fields, read by its hit and by dmgMul)
function AB.rally(h, b, a, nw)
	local kp = 1 + a.value / 100
	for i = 1, allies(b.x, b.z, a.radius * TILE) do
		local u = BUF2[i]
		if not (u.cryT and u.cryT > nw and (u.cryP or 1) > kp) then u.cryT, u.cryP, u.cryW = nw + a.dur, kp, 1 end
	end
	ring(b.x, b.y, b.z, "cry")
end
function AB.ward(h, b, a, nw)
	local kw = 1 - clamp(a.value, 0, 90) / 100
	for i = 1, allies(b.x, b.z, a.radius * TILE) do
		local u = BUF2[i]
		u.wdT, u.wdK = nw + a.dur, kw
	end
	ring(b.x, b.y, b.z, "iron")
end
function AB.haste(h, b, a, nw)
	for i = 1, allies(b.x, b.z, a.radius * TILE) do
		local u = BUF2[i]
		u.hfT, u.hfK = nw + a.dur, 1 + a.value / 100
	end
	ring(b.x, b.y, b.z, "charge")
end
function AB.banner(h, b, a, nw)
	if not zoneAdd(h, "banner", b.x, b.z, a.radius * TILE, a.dur, a.value, 1) then return false end
	ring(b.x, b.y, b.z, "cry")
end
function AB.mark(h, b, a, nw)
	local range = (h.u and math.max(24, h.u.d.rng + h.u.d.r)) or 60
	local z = aimAt(b, range)
	if not z then return false end
	z.mkT, z.mkK = nw + a.dur, 1 + a.value / 100
	z.lastH, z.lastHT = h, nw
	ring(z.x, z.y, z.z, "bell")
end
function AB.volley(h, b, a, nw)
	local range = (h.u and (h.u.d.rng + h.u.d.r)) or 60
	local x, z = spot(h, b, range, math.min(range, 24))
	local y = A.groundY(x, z) or b.y
	local r = a.radius * TILE
	for i = 1, 5 do
		local an = i * 1.2566
		arw(Vector3.new(b.x, b.y + 30, b.z), Vector3.new(x + math.cos(an) * r * 0.6, y + 1, z + math.sin(an) * r * 0.6), "arrow")
	end
	burst(h, x, z, r, h.st.damage * a.value / 100 * dmgMul(h, h.u, nw))
end
-- one shot through the whole line before him
function AB.pierce_shot(h, b, a, nw)
	local fx, fz = -math.sin(b.face), -math.cos(b.face)
	local L = ((h.u and (h.u.d.rng + h.u.d.r)) or 60) * 1.2
	local dmg = h.st.damage * a.value / 100 * dmgMul(h, h.u, nw)
	arw(Vector3.new(b.x, b.y + 3, b.z), Vector3.new(b.x + fx * L, b.y + 3, b.z + fz * L), "pierce")
	local n = zin(b.x + fx * L / 2, b.z + fz * L / 2, L / 2 + 4)
	for i = 1, n do HIT[i] = BUF[i] end
	for i = 1, n do
		local z = HIT[i]
		HIT[i] = nil
		local dx, dz = z.x - b.x, z.z - b.z
		local along = dx * fx + dz * fz
		if along > 0 and along < L and math.abs(dx * fz - dz * fx) < 3 then hurt(h, z, dmg, false) end
	end
end
function AB.snare(h, b, a, nw)
	local x, z = spot(h, b, 60, 16)
	for i = 1, zin(x, z, a.radius * TILE) do
		local e = BUF[i]
		if not e.boss then e.netT = nw + a.dur end
	end
	ring(x, A.groundY(x, z) or b.y, z, "frost")
end
function AB.trap(h, b, a, nw)
	if not zoneAdd(h, "trap", b.x, b.z, 3, 180, a.value, math.max(1, a.count)) then return false end
end
function AB.tar(h, b, a, nw)
	local x, z = spot(h, b, 40, 12)
	if not zoneAdd(h, "tar", x, z, a.radius * TILE, a.dur, clamp(a.value, 0, 90), 1) then return false end
end
function AB.turret(h, b, a, nw)
	local fx, fz = -math.sin(b.face), -math.cos(b.face)
	if not zoneAdd(h, "turret", b.x + fx * 4, b.z + fz * 4, 2, a.dur, a.value, math.max(1, a.count)) then return false end
end
-- held: the server's own mending of an engineer (skillTick) runs at v life a second while the key is repeated
function AB.repair(h, b, a, nw)
	local u = h.u
	if not u then return false end
	u.rpT, u.rpv = nw + 1.5, a.value
end
function AB.barricade(h, b, a, nw)
	local fx, fz = -math.sin(b.face), -math.cos(b.face)
	local rot = math.floor((b.face / (math.pi / 2)) + 0.5) % 2
	if not A.tempWall(b.x + fx * 10, b.z + fz * 10, rot, a.dur, a.value) then return false end
end
function AB.bomb(h, b, a, nw)
	local x, z = spot(h, b, 48, 20)
	local y = A.groundY(x, z) or b.y
	local r, dmg = a.radius * TILE, a.value
	arw(Vector3.new(b.x, b.y + 4, b.z), Vector3.new(x, y + 1, z), "bomb")
	task.delay(0.6, function()
		if not h.inGame then return end
		ring(x, y, z, "charge")
		A.sfx("boom", Vector3.new(x, y, z))
		burst(h, x, z, r, dmg)
	end)
end
function AB.bombard(h, b, a, nw)
	local x, z = spot(h, b, 60, 24)
	local r, dmg = a.radius * TILE, a.value
	for i = 1, clamp(a.count, 1, 8) do
		task.delay(0.4 * i, function()
			if not h.inGame then return end
			local an, rr = math.random() * 6.2832, math.random() * r * 0.7
			local sx, sz = x + math.cos(an) * rr, z + math.sin(an) * rr
			local sy = A.groundY(sx, sz) or b.y
			ring(sx, sy, sz, "charge")
			A.sfx("boom", Vector3.new(sx, sy, sz))
			burst(h, sx, sz, math.max(8, r * 0.6), dmg)
		end)
	end
end
function AB.fire(h, b, a, nw)
	local x, z = spot(h, b, (h.u and (h.u.d.rng + h.u.d.r)) or 60, 16)
	local y = A.groundY(x, z) or b.y
	local r = a.radius * TILE
	ring(x, y, z, "cry")
	burst(h, x, z, r, a.value)
	if a.dur > 0 then zoneAdd(h, "fire", x, z, r, a.dur, a.value * 0.2, 2) end
end
function AB.frost(h, b, a, nw)
	local n = zin(b.x, b.z, a.radius * TILE)
	for i = 1, n do HIT[i] = BUF[i] end
	for i = 1, n do
		local z = HIT[i]
		HIT[i] = nil
		z.hsT, z.hsK = nw + a.dur, 0.4
		hurt(h, z, a.value, false)
	end
	ring(b.x, b.y, b.z, "frost")
end
-- lightning on the body he looks at, then on `count` more, each the nearest to the last within 6 tiles
function AB.storm(h, b, a, nw)
	local z = aimAt(b, (h.u and (h.u.d.rng + h.u.d.r)) or 60)
	if not z then return false end
	local dmg = h.st.damage * a.value / 100 * dmgMul(h, h.u, nw)
	local seen = { [z.id] = true }
	local fromV = Vector3.new(b.x, b.y + 3, b.z)
	local jumps = clamp(a.count, 0, 10)
	local cur = z
	for j = 0, jumps do
		local toV = Vector3.new(cur.x, cur.y + 2, cur.z)
		arw(fromV, toV, "storm")
		fromV = toV
		local cx, cz = cur.x, cur.z
		hurt(h, cur, dmg, false)
		if j == jumps then break end
		local nxt, bd = nil, 24 * 24
		for i = 1, zin(cx, cz, 24) do
			local e = BUF[i]
			local d2 = (e.x - cx) ^ 2 + (e.z - cz) ^ 2
			if not seen[e.id] and d2 < bd then nxt, bd = e, d2 end
		end
		if not nxt then break end
		seen[nxt.id] = true
		cur = nxt
	end
end
-- fire before him for dur s (the step below burns twice a second)
function AB.breath(h, b, a, nw)
	h.brT, h.brV, h.brR = nw + a.dur, a.value, math.max(1, a.radius) * TILE
	ring(b.x, b.y, b.z, "cry")
end
function AB.roar(h, b, a, nw)
	for i = 1, zin(b.x, b.z, a.radius * TILE) do
		local z = BUF[i]
		z.hsT, z.hsK = nw + a.dur, 1 - clamp(a.value, 0, 90) / 100
	end
	A.sfx("dragonroar", Vector3.new(b.x, b.y, b.z))
	ring(b.x, b.y, b.z, "stomp")
end
-- a dash of v tiles: for a third of a second he moves fast enough to cover them (the server's walk still stops him at walls)
function AB.blink(h, b, a, nw)
	local u = h.u
	if not u then return false end
	u.hfT, u.hfK = nw + 0.35, math.max(1.5, a.value * TILE / 0.35 / math.max(1, u.d.spd))
	-- HMOVE: a hero walked by his player's machine dashes there (the count tells it; standing still he goes the way he looks)
	if u.cown then h.plr:SetAttribute("HeroDash", (h.plr:GetAttribute("HeroDash") or 0) + 1) return end
	local dr = u.drive
	if not (dr and nw - dr.t < 0.6 and (dr.x ~= 0 or dr.z ~= 0)) then
		-- standing still: the dash goes the way he looks
		u.drive = { x = -math.sin(u.face), z = -math.cos(u.face), t = nw - 0.25 }
	end
end
function AB.squad(h, b, a, nw)
	local u = h.u
	if not u then return false end
	squadClean(h)
	local room = CALL_MAX + ((h.st.squad and h.st.squad.unit ~= "guard") and math.min(SQUAD_MAX, h.st.squad.size) or 0) - #h.sq
	local n = math.min(room, clamp(math.floor(a.value + 0.5), 1, CALL_MAX))
	if n <= 0 then return false end
	for _ = 1, n do squadUnit(h, u, a.unit or "knight", h.st.squad and h.st.squad.power or 0, a.dur > 0 and a.dur or 30) end
	ring(b.x, b.y, b.z, "cry")
end
-- HEROES3: the rider's dive, fireball and roar (keys 1 to 3 of a class dragon, and V, F, G as before)
function AB.ddive(h, b, a, nw) if not h.dr or not A.dragonSkill(h.plr, "dive") then return false end end
function AB.dball(h, b, a, nw) if not h.dr or not A.dragonSkill(h.plr, "ball") then return false end end
function AB.droar(h, b, a, nw) if not h.dr or not A.dragonSkill(h.plr, "roar") then return false end end
K.IMPLEMENTED = AB

-- "hskill", key from the client; `face` (optional, radians) is the way he looks when he uses it
function K.skill(h, key, face)
	local st = h.st
	local b = body(h)
	if not st or not b or not h.inGame or type(key) ~= "string" then return end
	if h.u and not A.units()[h.u.id] then return end
	if h.dr and (h.dr.downT or 0) > 0 then return end
	local a = st.abilities[key] or (h.dr and DRAB[key])
	local f = AB[key]
	if not a or not f then return end
	local nw = now()
	if (h.ab[key] or 0) > nw then return end
	if h.u and type(face) == "number" and face == face and face > -1000 and face < 1000 then h.u.face = face end
	if f(h, b, a, nw) == false then return end
	K.flush(h)
	h.ab[key] = nw + math.max(MIN_CD, a.cd)
	if h.u then
		h.u.ftT = nw
		h.cast = (h.cast or 0) + 1
		h.u.m:SetAttribute("Cast", key .. "|" .. h.cast)
	end
	if a.cd > MIN_CD then publishAbilities(h) end
end

-- ===== the hero's life in a battle =====
-- he enters: his gains start from nothing
function K.join(h)
	h.g = { xp = 0, coins = 0, passXp = 0, kills = 0, lv0 = P.level(h.plr, h.cls), cls = h.cls }
	h.sq = h.sq or {}
	h.xq, h.hq = 0, 0
	squadFill(h)
end
-- his unit stands (again): the squad comes back with him
function K.rise(h)
	h.sq = h.sq or {}
	squadFill(h)
end
-- he fell: where, for a priest; his squad leaves with him
function K.fell(h, u)
	h.fx0, h.fz0 = u.x, u.z
	h.grdT, h.rageT, h.brT = nil, nil, nil
	squadDrop(h)
end
-- he leaves the battle (lobby, title, gone): nothing of his stays on the map
function K.leave(h)
	squadDrop(h)
	if h.zl then
		for i = #ZONES, 1, -1 do if ZONES[i].h == h then zoneEnd(i) end end
	end
	h.grdT, h.rageT, h.brT, h.fx0, h.fz0 = nil, nil, nil, nil, nil
	h.ab = {}
	h.abJ = nil
	if h.plr.Parent then sset(h.plr, "Abilities", "[]") end
end
-- KIDS: the bodies he hit since the last call, to his client (NaranxiaKids draws the numbers and the pops)
function K.flush(h)
	local hf = h and h.hf
	if not hf then return end
	h.hf = nil
	if #hf > 0 and h.plr.Parent then A.fx(h.plr, "hits", hf) end
end
function K.respawnK(h)
	return 1 - ((h.st and h.st.respawn) or 0) / 100
end

-- twice a second (NaranxiaBastion's slow loop): thorns, kills, each hero's own step, the zones
local lastT = 0
function K.tick()
	local nw = now()
	local dt = clamp(nw - lastT, 0.1, 1)
	lastT = nw
	local U = A.units()
	for i = #THORN, 1, -1 do
		local z = THORN[i]
		THORN[i] = nil
		local q, h = z.thQ, z.thH
		z.thQ, z.thH = nil, nil
		if U[z.id] and q and q > 0 then
			z.lastH, z.lastHT = h, nw
			A.damageUnit(z, q)
		end
	end
	payKills()
	for i = #HL, 1, -1 do
		local h = HL[i]
		if h.inGame and h.st then
			local u = h.u
			if u and U[u.id] then
				local st = h.st
				if st.regen > 0 and u.hp < u.max then
					u.hp = math.min(u.max, u.hp + st.regen * dt)
					uhp(u)
				end
				-- the aura of a bannerman mends the men around him (5 life a second in the game)
				if st.aura and st.aura.mend > 0 then
					for j = 1, allies(u.x, u.z, st.aura.radius * TILE) do mend(nil, BUF2[j], st.aura.mend * dt) end
				end
			end
			if h.brT then
				local b = body(h)
				if h.brT <= nw or not b or (u and not U[u.id]) then h.brT = nil
				else
					local fx, fz = -math.sin(b.face), -math.cos(b.face)
					local L = 24
					local tx, tz = b.x + fx * L / 2, b.z + fz * L / 2
					if h.dr and h.dr.aim then tx, tz = h.dr.aim.X, h.dr.aim.Z end
					burst(h, tx, tz, math.max(h.brR, L / 2), h.brV * dt)
				end
			end
			if h.sq and #h.sq > 0 then squadClean(h) end
			if (h.xq or 0) > 0 then
				local x = h.xq
				h.xq = 0
				gain(h, x, 0, 0)
			end
		end
	end
	zoneStep(nw, dt)
	for i = 1, #HL do if HL[i].hf then K.flush(HL[i]) end end -- KIDS: the hits of grounds, posts and breath
end

-- a wave was beaten: xp, coins and pass xp to every hero in the battle; squads are filled again
function K.waveEnd(w)
	for i = #HL, 1, -1 do
		local h = HL[i]
		if h.inGame and h.g then
			gain(h, XP.wave + XP.wavePerNumber * w, COIN_WAVE + COIN_WAVE_N * w, PASS_WAVE + PASS_WAVE_N * w)
			if h.u and A.units()[h.u.id] then squadFill(h) end
		end
	end
end
-- the castle fell: the last gains, the records, and each player's own results in his attribute "Results" (JSON)
local resultsN = 0
function K.results()
	payKills()
	resultsN = resultsN + 1 -- in the JSON, so two falls never write the same string
	local waves = math.max(0, A.wave() - 1)
	for i = #HL, 1, -1 do
		local h = HL[i]
		local g = h.g
		if g and h.plr.Parent then
			if (h.xq or 0) > 0 then local x = h.xq; h.xq = 0; gain(h, x, 0, 0) end
			gain(h, 0, COIN_END * waves + math.floor(g.kills / COIN_KILLS), PASS_END * waves)
			P.best(h.plr, waves, g.kills)
			local ok, json = pcall(function()
				return HttpService:JSONEncode({ waves = waves, kills = g.kills, xp = g.xp, levels = { from = g.lv0, to = P.level(h.plr, g.cls) }, coins = g.coins, passXp = g.passXp, class = g.cls, n = resultsN })
			end)
			-- cleared, then written: the attribute changes at every castle fall, even with the same numbers
			if ok then h.plr:SetAttribute("Results", nil); h.plr:SetAttribute("Results", json) end
			h.g = nil
		end
	end
	P.saveAll()
end

function K.init(api, bastion, profile, list)
	A, B, P, HL = api, bastion, profile, list
	-- HEROES3: the lobby's dragon bodies follow their heroes ten times a second
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		if #PERCH == 0 then return end
		acc = acc + dt
		if acc < 0.1 then return end
		acc = 0
		local ok, e = pcall(perchStep)
		if not ok then warn("NaranxiaHeroKit perch: " .. tostring(e)) end
	end)
end

return K
