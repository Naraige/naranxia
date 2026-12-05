-- every class at level 30 with every node of its wheel (not a legal build: it grants every ability): equip, strike, each ability,
-- damage taken, kills and xp, wave end, results. A fake simulation stands in for NaranxiaServer's api.
local C = require({ __mod = "NaranxiaClasses" })
local CAT = require({ __mod = "NaranxiaCatalog" })
local K = require({ __mod = "NaranxiaHeroKit" })
local units, nid = {}, 0
local UD = setmetatable({}, { __index = function(t, k) local d = { hp = 100, dmg = 10, cdt = 1, r = 1.2, rng = 2, spd = 10, name = k } rawset(t, k, d) return d end })
local kills, fxn, lights = 0, 0, nil
local A = {}
local function spawn(t, x, z, team)
	nid = nid + 1
	local u = { id = nid, t = t, d = UD[t], team = team, x = x, z = z, y = 0, hp = UD[t].hp, max = UD[t].hp, m = Instance.new("Model"), cd = 0, face = 0 }
	units[nid] = u
	return u
end
A.U = UD
A.units = function() return units end
A.spawnUnit = spawn
A.damageUnit = function(u, dmg)
	if not units[u.id] then return end
	dmg = K.take(u, dmg)
	assert(dmg == dmg and dmg >= 0, "damage is a number")
	u.hp = u.hp - dmg
	if u.hp <= 0 then units[u.id] = nil; if u.team == "zombie" then kills = kills + 1; K.zdead(u) end end
end
local shared = {}
local function box(team) return function(x, z, h)
	for i = #shared, 1, -1 do shared[i] = nil end
	for _, u in pairs(units) do if (u.team == "zombie") == (team == "zombie") and math.abs(u.x - x) < h and math.abs(u.z - z) < h then shared[#shared + 1] = u end end
	table.sort(shared, function(a, b) return a.id < b.id end)
	return shared
end end
A.zbox, A.pbox = box("zombie"), box("player")
A.znear = function(x, z, r) local b, bd for _, u in pairs(units) do if u.team == "zombie" then local d = (u.x - x) ^ 2 + (u.z - z) ^ 2 if d < r * r and (not bd or d < bd) then b, bd = u, d end end end return b end
A.buffMul = function(u) return (u.cryT and u.cryT > os.clock() and u.cryP) or 1 end
A.fxAll = function() fxn = fxn + 1 end
A.fx = function() end
A.sfx = function() end
A.groundY = function() return 0 end
A.setLights = function(t) lights = t end
A.tempWall = function() return true end
A.wave = function() return 6 end
-- hd-heroes3: the rider's dragon of the server, stubbed
DS = {}
A.tell = function() end
A.dragonApply = function(d) d.max = math.floor(220 * (d.hpW or 1)); d.fireK = d.fireW or 1; d.ballN, d.roarN, d.xpK, d.mendK = 1, 1, 1.1, d.mendW or 1 end
A.dragonSkill = function(plr, k) DS[k] = (DS[k] or 0) + 1 return true end
A.dragonBody = function() local m = Instance.new("Model") m.PivotTo = function() end m.ScaleTo = function() end return m end
game:GetService("RunService").Heartbeat = { Connect = function(_, f) BEAT = f end }
CFrame.Angles = function() return {} end
do local mt = { __mul = function(a, b) return a end } local n0 = CFrame.new CFrame.new = function(...) return setmetatable(n0(...), mt) end end
-- a fake profile: level 30, every node
local xp, coins, pxp, saved = {}, 0, 0, 0
local P = {
	classOf = function() return "knight" end, level = function(plr, cls) return C.levelFor(C.xpFor(30) - 100 + (xp[cls] or 0)) end,
	nodes = function(plr, cls) return C.CLASSES[cls].nodes end, cos = function(plr, slot) return CAT.DEFAULT[slot] end,
	addXp = function(plr, cls, n) local l0 = C.levelFor(C.xpFor(30) - 100 + (xp[cls] or 0)); xp[cls] = (xp[cls] or 0) + n; return l0, C.levelFor(C.xpFor(30) - 100 + xp[cls]) end,
	addCoins = function(plr, n) coins = coins + n end, addPassXp = function(plr, n) pxp = pxp + n end, best = function() end, saveAll = function() saved = saved + 1 end,
}
local HL = {}
local revived = 0
K.init(A, { revive = function(o, f) revived = revived + 1; o.resp = nil; return true end }, P, HL)
local used, report = {}, {}
for ci, cls in ipairs(C.ORDER) do
	for k in pairs(units) do units[k] = nil end
	local plr = newPlayer(100 + ci, "P" .. cls)
	local h = { plr = plr, k = 0, inGame = true, cls = cls }
	HL[#HL + 1] = h
	local body = C.CLASSES[cls].unit
	local u
	if cls == "dragon" then
		local d = { x = 0, z = 0, y = 40, face = 0, m = Instance.new("Model"), downT = 0, aim = Vector3.new(0, 0, -10) }
		h.dr = d
		K.dragon(h, d)
		assert(d.max > 0 and d.fireK > 0 and d.hk == h)
		-- hd-heroes3: the class dragon is the rider's: life x2.5 (kids), the three rider skills first on the bar, its hits, fall and rise
		assert(d.hp == d.max and d.max >= 550 and d.lv >= 29 and d.fireW > 0, "dragon numbers " .. d.max .. " " .. d.lv .. " " .. d.fireW .. " " .. tostring(d.hp))
		d.id = 77
		assert(string.find(plr.attrs.Abilities, '"key":"ddive"', 1, true) and string.find(plr.attrs.Abilities, '"key":"dball"', 1, true), plr.attrs.Abilities)
		for _, k in ipairs({ "ddive", "dball", "droar" }) do CLOCK = CLOCK + 100; K.skill(h, k); assert(h.ab[k] and h.ab[k] > CLOCK, k); local t0 = h.ab[k]; K.skill(h, k); assert(h.ab[k] == t0, k .. " cooldown") end
		assert(DS.dive == 1 and DS.ball == 1 and DS.roar == 1)
		local z = spawn("zombie", 0, -5, "zombie"); z.hp, z.max = 50, 50
		K.dhit(h, z, 20, true); assert(z.hp == 30 and z.lastH == h and not h.hf)
		K.dhit(h, z, 40, true); assert(not units[z.id] and h.hf and h.hf[4] == 60 and h.hf[5] == 1)
		local z2 = spawn("zombie", 0, -5, "zombie"); K.dhit(h, z2, 10); assert(z2.hp == 90)
		units[z2.id] = nil
		h.dark = true; assert(math.abs(K.take(d, 100) - 100 * (1 - h.st.armor / 100) * 1.25) < 1e-6); h.dark = nil
		local t = K.dfell(d); assert(t == 6 * K.respawnK(h) and plr.attrs.HeroId == 0 and plr.attrs.Respawn > 0)
		K.drose(d); assert(plr.attrs.HeroId == 77 and plr.attrs.Respawn == 0)
		K.dref(plr)
		-- the lobby body
		local lu = { x = 1, z = 2, y = 300, face = 0, m = Instance.new("Model") }
		lu.m.GetDescendants = function() return {} end
		local hl = { plr = plr, st = h.st, u = lu }
		K.perch(hl, lu); assert(hl.lb and hl.lb.m.Parent == lu.m and lu.m.attrs.Type == nil)
		lu.x = 5; lu.aW = true; BEAT(0.2); assert(hl.lb.x == 5 and hl.lb.y > 302.3)
		hl.inGame = true; BEAT(0.2); BEAT(0.2)
	else
		u = spawn(body, 0, 0, "player")
		u.owner, u.hk, h.u = plr.UserId, h, u
		K.equip(h, u)
		local st = h.st
		assert(u.max == math.floor(st.hp * 2.5 + 0.5) and math.abs(u.d.spd - st.speed * 0.1) < 1e-9 and u.d.r == 1.2, cls .. " numbers")
		assert(u.m.attrs.Tier == 3 and u.m.attrs.Class == cls and u.m.attrs.Weapon and u.m.attrs.Cos_banner == "banner.plain", cls .. " looks")
		assert((u.d.ranged == true) == (st.range >= 100))
	end
	K.join(h)
	assert(type(plr.attrs.Abilities) == "string" and string.sub(plr.attrs.Abilities, 1, 1) == "[")
	-- a second hero, fallen near (for revive), an ally soldier, and a ring of the dead before him (he looks at -Z)
	local o = { plr = newPlayer(200 + ci, "O"), k = 0, inGame = true, resp = 1, fx0 = 3, fz0 = 3, cls = "knight" }
	HL[#HL + 1] = o
	local ally = spawn("knight", 4, 2, "player"); ally.hp = 40
	local function horde()
		for i = 1, 14 do local z = spawn(i == 1 and "brute" or "zombie", ((i % 5) - 2) * 3, -4 - (i % 7) * 3, "zombie"); z.hp, z.max = 4000, 4000 end
	end
	horde()
	local k0 = kills
	-- strike three times (the third blow of a chain)
	if u then
		for _ = 1, 3 do u.cd = 0; u.faceReq = 0; CLOCK = CLOCK + 1; K.strike(u) end
		local hurtN = 0
		for _, z in pairs(units) do if z.team == "zombie" and z.hp < 4000 then hurtN = hurtN + 1 end end
		assert(hurtN >= 1, cls .. " strike hits")
		-- a blow on him from the front and from behind; armour, block, thorns
		local z1 = A.znear(0, 0, 100)
		local m = K.hit(z1, u, 10)
		assert(m == 0 or m == 10)
		A.damageUnit(u, 5)
	end
	local n = 0
	for key, a in pairs(h.st.abilities) do
		assert(K.IMPLEMENTED[key], "no runner for " .. key)
		CLOCK = CLOCK + 200
		if u and not units[u.id] then units[u.id] = u; u.hp = u.max end
		local before = h.ab[key]
		K.skill(h, key, 0)
		runDelayed()
		assert(h.ab[key] and h.ab[key] ~= before, cls .. ": " .. key .. " was not used")
		-- at once again: on cooldown
		local t = h.ab[key]
		K.skill(h, key, 0)
		assert(h.ab[key] == t, key .. " ignores its cooldown")
		for _ = 1, 4 do CLOCK = CLOCK + 0.5; K.tick() end
		used[key] = true
		n = n + 1
	end
	assert(K.skill(h, "nonsense") == nil)
	-- kills pay xp: kill the horde by his hand
	for _, z in pairs(units) do if z.team == "zombie" then z.lastH, z.lastHT = h, os.clock(); A.damageUnit(z, 1e6) end end
	CLOCK = CLOCK + 0.5; K.tick()
	assert(h.g.kills >= 1 and h.g.xp >= h.g.kills, cls .. " xp for kills " .. h.g.xp)
	assert(h.k == h.g.kills)
	K.waveEnd(6)
	if h.dr then h.g = h.g or { xp = 0, coins = 0, passXp = 0, kills = 0, lv0 = 1, cls = "dragon" }; local c1 = coins; K.drace(h.dr, 6); K.reward(h, 5, 3, 0); assert(coins == c1 + 16 + 3) end
	local c0 = coins
	K.fell(h, u or h.dr); K.rise(h)
	report[#report + 1] = cls .. ":" .. n
	-- results
	plr.attrs.Results = "old"
	K.results()
	assert(plr.attrs.Results ~= "old" and string.find(plr.attrs.Results, '"levels":{"from":', 1, true) and string.find(plr.attrs.Results, '"waves":5', 1, true), plr.attrs.Results)
	assert(h.g == nil and coins > c0)
	K.leave(h)
	assert(plr.attrs.Abilities == "[]")
	for i = #HL, 1, -1 do HL[i] = nil end
end
local missing = {}
for key in pairs(C.ABILITIES) do if not used[key] then missing[#missing + 1] = key end end
assert(#missing == 0, "never granted / never run: " .. table.concat(missing, ","))
assert(revived >= 1 and saved == #C.ORDER and pxp > 0)
return table.concat(report, " ") .. " | fx " .. fxn
