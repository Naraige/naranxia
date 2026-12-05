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
	else
		u = spawn(body, 0, 0, "player")
		u.owner, u.hk, h.u = plr.UserId, h, u
		K.equip(h, u)
		local st = h.st
		assert(u.max == math.floor(st.hp + 0.5) and math.abs(u.d.spd - st.speed * 0.1) < 1e-9 and u.d.r == 1.2, cls .. " numbers")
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
