#!/usr/bin/env python3
# Builds roblox/patches/hd-heroes3/*.json from place_next (each "old" is checked to occur exactly once at its turn).
import json, os, sys
R = '/tmp/claude-0/rpwt/roblox/'
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
def src(name):
    for f in os.listdir(R + 'place_next'):
        if f.split('.')[0] == name: return open(R + 'place_next/' + f).read()
    raise SystemExit('no ' + name)
def between(s, a, b):
    i = s.index(a); j = s.index(b, i)
    return s[i:j]
bad = 0
def emit(fn, script, edits):
    global bad
    s = src(script)
    for i, (o, n) in enumerate(edits):
        c = s.count(o)
        if c != 1: bad = 1; print('FAIL', fn, 'edit', i, 'occurs', c, repr(o[:70]))
        s = s.replace(o, n, 1)
    json.dump({'script': script, 'edits': [{'old': o, 'new': n} for o, n in edits]}, open(HERE + fn, 'w'), indent=1)
    print('wrote', fn, len(edits), 'edits')
def new(fn, script, kind, parent, file):
    json.dump({'script': script, 'kind': kind, 'parent': parent, 'source': open(HERE + 'src/' + file).read()}, open(HERE + fn, 'w'), indent=1)
    print('wrote', fn, 'new', kind)

# ---------------------------------------------------------------- 001 NaranxiaServer
S = src('NaranxiaServer')
E = []
# -- night: the heroes' torch, the kingdom's own light (LITK), no dark damage on a hero
E.append(('''			if u.team == "player" and not u.gar and (u.lt or u.t == "bannerman" or u.t == "captain") then LITL[#LITL + 1] = { u.x, u.z, u.lt or ((u.t == "bannerman") and 22 or 18) } end''',
'''			-- HEROES3: every hero carries a torch (16 studs at least): a child is never blind and the men who escort him walk in his light.
			-- The 4th field marks a hero's own light (LITK leaves it out)
			if u.team == "player" and not u.gar and (u.lt or u.owner or u.t == "bannerman" or u.t == "captain") then
				LITL[#LITL + 1] = { u.x, u.z, (u.owner and math.max(u.lt or 0, 16)) or u.lt or ((u.t == "bannerman") and 22 or 18), u.owner and true or nil }
			end'''))
E.append(('''		if HLIT then for _, l in ipairs(HLIT) do LITL[#LITL + 1] = l end end''',
'''		if HLIT then for _, l in ipairs(HLIT) do LITL[#LITL + 1] = l end end
		-- HEROES3: a class dragon glows over the ground it flies
		for _, d in ipairs(dragons or {}) do if d.cls and d.downT <= 0 then LITL[#LITL + 1] = { d.x, d.z, 20, true } end end'''))
E.append(('''			if u.team == "player" and not u.gar and u.t ~= "bannerman" and u.t ~= "captain" and not u.lt and not litAt(u.x, u.z) then damageUnit(''',
'''			if u.team == "player" and not u.gar and not u.owner and u.t ~= "bannerman" and u.t ~= "captain" and not u.lt and not litAt(u.x, u.z) then damageUnit('''))
E.append(('''function veilBars(u, nx, nz, tx, tz)''',
'''-- HEROES3: lit by the kingdom (a building, a bannerman, a planted standard), a hero's own torch aside: the soft rule of the veil for the
-- heroes (NaranxiaSteward, NaranxiaHeroKit.take) and where the steward's battle line may stand at night
function LITK(x, z)
	litAt(x, z)
	local cl = LGRID[math.floor(x / 32) * 65536 + math.floor(z / 32)]
	if not cl then return false end
	for _, l in ipairs(cl) do if not l[4] then local dx, dz = x - l[1], z - l[2] if dx * dx + dz * dz < l[3] * l[3] then return true end end end
	return false
end
function veilBars(u, nx, nz, tx, tz)'''))
E.append(('''msg("Night falls - the horde is coming. Keep your soldiers in the light!")''',
'''msg(HEROMODE and "Night falls - the horde is coming. Stay near the lights!" or "Night falls - the horde is coming. Keep your soldiers in the light!")'''))
# -- the rider's progress: the level of a class dragon is its class level
E.append(('''	local p = drProg(plr)
	local l = drLvl(p.xp)
	local ids = {}''', '''	local p = drProg(plr)
	local l = p.lv or drLvl(p.xp) -- HEROES3: p.lv is the Dragon class level of his profile (set while he flies as that class)
	local ids = {}'''))
E.append(('''	if drLvl(p.xp) < n[6] then Fx:FireClient(plr, "msg", "Needs dragon level " .. n[6]) return end''',
'''	if (p.lv or drLvl(p.xp)) < n[6] then Fx:FireClient(plr, "msg", "Needs dragon level " .. n[6]) return end'''))
E.append(('''	local p = drProg(d.plr)
	local l = drLvl(p.xp)
	local g = drCount(p, "grow")''', '''	local p = drProg(d.plr)
	local l = d.lv or drLvl(p.xp)
	local g = drCount(p, "grow")'''))
E.append(('''	d.max = math.floor((220 + 25 * (l - 1)) * (1 + 0.1 * g))''', '''	-- HEROES3: hpW, fireW, mendW are what the class adds (NaranxiaHeroKit.dragon: the kids' life factor and the wheel's nodes)
	d.max = math.floor((220 + 25 * (l - 1)) * (1 + 0.1 * g) * (d.hpW or 1))'''))
E.append(('''	d.fireK = 1 + 0.3 * drCount(p, "fire")''', '''	d.fireK = (1 + 0.3 * drCount(p, "fire")) * (d.fireW or 1)
	d.xpK = 1 + 0.1 * drCount(p, "bond")'''))
E.append(('''	d.mendK = 1 + 0.3 * drCount(p, "lungs")''', '''	d.mendK = (1 + 0.3 * drCount(p, "lungs")) * (d.mendW or 1)'''))
E.append(('''		if d.plr and d.plr.Parent and not d.cls then -- a Dragon-class hero's progress is his profile's (NaranxiaProfile), not the old rider's''',
'''		if d.plr and d.plr.Parent then -- HEROES3: a class dragon earns the rider's renown and dragon gold too; its xp and level are its profile's'''))
E.append(('''			p.xp += (k * 2 + (10 + w * 5)) * (1 + 0.1 * drCount(p, "bond"))''',
'''			if not d.cls then p.xp += (k * 2 + (10 + w * 5)) * (1 + 0.1 * drCount(p, "bond")) end'''))
# -- the dragon itself
E.append(('''local function newDragon(plr)''', '''-- HEROES3: what a dragon's fire, ball or dive does to one of the dead. A class dragon's damage is its hero's (NaranxiaHeroKit.dhit: the
-- kill, its xp, the numbers on his screen); the kingdom's own dragon strikes as before
function DRHIT(z, d, dmg, quiet)
	z.lastDragon = d
	z.lastBy = "dragon"
	if d.hk and BASTION and BASTION.dhit then BASTION.dhit(d.hk, z, dmg, quiet) else damageUnit(z, dmg) end
end
-- what a dragon takes: a class dragon as a hero does (HDMG: armour, guard, wards, shields)
function DRHURT(d, dmg)
	if d.cls and HDMG then dmg = HDMG(d, dmg) end
	d.hp -= dmg
	d.hurtT = os.clock()
end
function DRNEAR(x, z)
	local best, bd = nil, math.huge
	for _, d in ipairs(dragons) do if d.downT <= 0 then local q = (d.x - x) ^ 2 + (d.z - z) ^ 2 if q < bd then best, bd = d, q end end end
	return best
end
-- RINGRACE (game dragon.js race, #197): after each wave five rings hang in the sky round the castle, placed from the wave's number alone.
-- A ridden dragon that takes them in order within 60 s of the first wins gold for the kingdom (and its hero's reward); one race a wave,
-- gone when the next horde walks. d.rc: { rings taken, seconds left }, d.rw: the wave already raced
RACE = { w = -1, rings = {} }
function DRRINGS()
	if RACE.f then RACE.f:Destroy() end
	RACE.w = wave
	table.clear(RACE.rings)
	local f = Instance.new("Folder"); f.Name = "Rings"
	for i = 0, 4 do
		local a, r = wave * 2.4 + i * 1.3, 4 * (15 + 6 * (i % 2))
		local x, z = castle.x + math.cos(a) * r, castle.z + math.sin(a) * r
		local p = Vector3.new(x, math.max(groundY(x, z) or castle.y, castle.y) + 46 + 8 * (i % 3), z)
		RACE.rings[i + 1] = p
		local m = Instance.new("Model"); m.Name = "Ring" .. (i + 1)
		-- eight gold bars, the ring's face turned along the way round the castle
		local cf = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
		for k = 0, 7 do
			local b = Instance.new("Part")
			b.Anchored = true; b.CanCollide = false; b.CanQuery = false; b.CanTouch = false; b.CastShadow = false
			b.Material = Enum.Material.Neon; b.Color = Color3.fromRGB(255, 210, 60); b.Transparency = 0.5
			b.Size = Vector3.new(1.2, 10, 1.2)
			b.CFrame = cf * CFrame.Angles(0, 0, k * math.pi / 4) * CFrame.new(12, 0, 0)
			b.Parent = m
		end
		m:SetAttribute("Kind", "Ring"); m:SetAttribute("N", i + 1)
		m.Parent = f
	end
	f.Parent = workspace:FindFirstChild("Game") or workspace
	RACE.f = f
end
function DRRACE(d, dt)
	if not (wave >= 1 and phase == "rest") then
		d.rc = nil
		ASET(d.m, "Ring", 0)
		return
	end
	if RACE.w ~= wave or not RACE.f then DRRINGS() end
	if not d.rc then
		if d.rw == wave then return end
		d.rw = wave
		d.rc = { 0, 60 }
		ASET(d.m, "Ring", 1)
		Fx:FireClient(d.plr, "msg", "Ring race: fly through the five gold rings in the sky")
		return
	end
	local rc = d.rc
	if rc[1] > 0 then rc[2] -= dt end
	if rc[2] <= 0 then
		d.rc = nil
		ASET(d.m, "Ring", 0)
		Fx:FireClient(d.plr, "msg", "The race is lost: too slow")
		return
	end
	local g = RACE.rings[rc[1] + 1]
	if g and (d.x - g.X) ^ 2 + (d.z - g.Z) ^ 2 < 16 * 16 and math.abs(d.y - g.Y) < 16 then
		rc[1] += 1
		Fx:FireAllClients("ring", g, "charge"); sfx("coin", g)
		if rc[1] >= 5 then
			d.rc = nil
			ASET(d.m, "Ring", 0)
			local gold = 60 + 10 * math.min(24, wave)
			res.g += gold
			sfx("fanfare")
			Fx:FireClient(d.plr, "banner", "RING RACE WON", "+" .. gold .. " gold for the kingdom")
			if BASTION and BASTION.drace then pcall(BASTION.drace, d, wave) end
		else ASET(d.m, "Ring", rc[1] + 1) end
	end
end
local function newDragon(plr, cls)'''))
E.append(('''	d.m.Parent = workspace:FindFirstChild("Game") or workspace
	dragons[#dragons + 1] = d
	return d''', '''	-- HEROES3: a class dragon is its player's hero: its model lives among the units' with an Id, so every hero HUD finds it (HeroId)
	if cls then
		d.cls, d.id = true, newId()
		d.m:SetAttribute("Id", d.id)
		d.m.Parent = FU
	else d.m.Parent = workspace:FindFirstChild("Game") or workspace end
	dragons[#dragons + 1] = d
	return d'''))
E.append(('''			d.x, d.z, d.y = pos.X, pos.Z, math.clamp(pos.Y, lowOk and (g + 6) or math.max(g + 20, top), g + 180)''',
'''			-- HEROES3 (landing, as in the game): the dragon may fly low and stand on the ground (the claws reach it under 24 studs, it mends
			-- three times faster landed by its castle); its floor is the ground, or the roof of the building under it
			d.x, d.z, d.y = pos.X, pos.Z, math.clamp(pos.Y, math.max(g + 5, top), g + 180)'''))
old = between(S, 'function dragonSkill(plr, k)', 'local dClock = os.clock()')
E.append((old, '''function dragonSkill(plr, k)
	-- HEROES3: true when the skill was used (NaranxiaHeroKit keeps its cooldown for the hero HUD); the damage goes through DRHIT, over
	-- the tick's grid of the dead instead of every unit
	for _, d in ipairs(dragons) do
		if d.plr == plr and d.downT <= 0 then
			local c = os.clock()
			if k == "ball" and d.ball <= c and d.aim and d.ballN > 0 then
				d.ball = c + DRAGON.ballCool
				local a = d.aim
				Fx:FireAllClients("ring", a, "charge")
				Fx:FireAllClients("arrow", Vector3.new(d.x, d.y, d.z), a, "bomb")
				sfx("dragonball", Vector3.new(d.x, d.y, d.z)); task.delay(0.7, sfx, "boom", a)
				local br, bd = 16 * (1 + 0.25 * (d.ballN - 1)), 120 * (1 + 0.35 * (d.ballN - 1)) * (d.fireW or 1)
				task.delay(0.7, function()
					if not table.find(dragons, d) then return end
					for _, z in ipairs(table.clone(GRIDBOX(ZG, a.X, a.Z, br))) do
						if units[z.id] and (z.x - a.X) ^ 2 + (z.z - a.Z) ^ 2 < br * br then DRHIT(z, d, bd) end
					end
				end)
				return true
			elseif k == "roar" and d.roar <= c and d.roarN > 0 then
				d.roar = c + DRAGON.roarCool
				Fx:FireAllClients("ring", Vector3.new(d.x, d.y, d.z), "cry"); sfx("dragonroar", Vector3.new(d.x, d.y, d.z))
				for _, z in pairs(units) do if z.team == "zombie" and (z.x - d.x) ^ 2 + (z.z - d.z) ^ 2 < DRAGON.roarRad ^ 2 then z.rslT = c + 5 + d.roarN end end
				return true
			elseif k == "dive" and d.dive <= c then
				d.dive = c + DRAGON.diveCool
				local g = groundY(d.x, d.z) or castle.y
				d.y = g + 6
				d.lowT = c + 2
				Fx:FireAllClients("ring", Vector3.new(d.x, g, d.z), "stomp"); sfx("boom", Vector3.new(d.x, g, d.z))
				-- the game's dive: 260, 3 % more a wave, sixty bodies at most
				local n, dd = 0, DRAGON.diveDmg * (1 + 0.03 * wave) * (d.fireW or 1)
				for _, z in ipairs(table.clone(GRIDBOX(ZG, d.x, d.z, DRAGON.diveR))) do
					if n < 60 and units[z.id] and (z.x - d.x) ^ 2 + (z.z - d.z) ^ 2 < DRAGON.diveR ^ 2 then n += 1; DRHIT(z, d, dd) end
				end
				return true
			end
		end
	end
	return false
end
'''))
E.append(('''	if not castle or not structs[castle.id] then return end
	-- the solo dragon hatches at wave 10 when nobody rides one''', '''	if not castle or not structs[castle.id] then return end
	if RACE.f and (phase ~= "rest" or RACE.w ~= wave) then RACE.f:Destroy(); RACE.f = nil; RACE.w = -1 end -- the rings go when the horde walks
	-- the solo dragon hatches at wave 10 when nobody rides one'''))
E.append(('''			if d.downT <= 0 then d.hp = d.max; d.x, d.z, d.y = castle.x, castle.z + castle.half + 20, castle.y + 80; d.m.Parent = workspace:FindFirstChild("Game") or workspace end''',
'''			if d.downT <= 0 then
				d.hp = d.max; d.x, d.z, d.y = castle.x, castle.z + castle.half + 20, castle.y + 80
				d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0))
				d.m.Parent = d.cls and FU or (workspace:FindFirstChild("Game") or workspace)
				if d.cls and BASTION and BASTION.drose then pcall(BASTION.drose, d) end -- HEROES3: his hero stands again (HeroId, Respawn)
			end'''))
E.append(('''				if units[z.id] and (z.x - d.aim.X) ^ 2 + (z.z - d.aim.Z) ^ 2 < rr ^ 2 then z.lastDragon = d; damageUnit(z, DRAGON.dps * d.fireK * dt) end''',
'''				if units[z.id] and (z.x - d.aim.X) ^ 2 + (z.z - d.aim.Z) ^ 2 < rr ^ 2 then DRHIT(z, d, DRAGON.dps * d.fireK * dt, true) end'''))
E.append(('''			if n > 0 then d.hp -= DRAGON.claw * (1 + 0.03 * wave) * dt; d.hurtT = c end''',
'''			if n > 0 then DRHURT(d, DRAGON.claw * (1 + 0.03 * wave) * dt) end'''))
E.append(('''			d.downT = DRAGON.down
			d.m.Parent = nil
			msg("The dragon falls - it will fly again in " .. DRAGON.down .. " s")''',
'''			-- HEROES3: a class dragon falls and rises by the heroes' rules (NaranxiaHeroKit.dfell: the delay, the countdown on his screen)
			local hd = d.cls and BASTION and BASTION.dfell and BASTION.dfell(d)
			d.downT = hd or DRAGON.down
			d.m.Parent = nil
			d.breath, d.rc = false, nil
			if not hd then msg("The dragon falls - it will fly again in " .. DRAGON.down .. " s") end'''))
E.append(('''			ASET(d.m, "CdBall", d.ball); ASET(d.m, "CdRoar", d.roar); ASET(d.m, "CdDive", d.dive)''',
'''			ASET(d.m, "CdBall", d.ball); ASET(d.m, "CdRoar", d.roar); ASET(d.m, "CdDive", d.dive)
			if d.cls then ASET(d.m, "Landed", d.y - g < 8); DRRACE(d, dt) end'''))
# -- the hunters: each flies at the dragon nearest to it, and bites by the dragon's own rules
E.append(('''					tx, tz, ty = rider.x, rider.z, rider.y
					if (rider.x - w.x) ^ 2 + (rider.z - w.z) ^ 2 + (rider.y - w.y) ^ 2 < 10.4 ^ 2 then rider.hp -= 8 * dt; rider.hurtT = c end''',
'''					local rider = DRNEAR(w.x, w.z) or rider -- HEROES3: several dragons fly at once
					tx, tz, ty = rider.x, rider.z, rider.y
					if (rider.x - w.x) ^ 2 + (rider.z - w.z) ^ 2 + (rider.y - w.y) ^ 2 < 10.4 ^ 2 then DRHURT(rider, 8 * dt) end'''))
# -- chests and camps are the heroes' (nearer the castle, opened by a hero, paid to the heroes around)
E.append(('''		local x, y, z = freeSpot(270, 470)''', '''		local x, y, z = freeSpot(HEROMODE and 150 or 270, HEROMODE and 320 or 470) -- HEROES3: a hero walks there between two waves'''))
E.append(('''		local x, y, z = freeSpot(120, 440)''', '''		local x, y, z = freeSpot(HEROMODE and 90 or 120, HEROMODE and 280 or 440)'''))
E.append(('''				if u.team == "player" and (u.x - r.x) ^ 2 + (u.z - r.z) ^ 2 < 10 * 10 then
					r.done = true''', '''				if u.team == "player" and (u.owner or not HEROMODE) and (u.x - r.x) ^ 2 + (u.z - r.z) ^ 2 < 10 * 10 then
					r.done = true
					r.m:SetAttribute("Done", true)
					if BASTION and BASTION.loot then pcall(BASTION.loot, "chest", r.x, r.z, r.d) end -- HEROES3: coins and xp to the heroes there'''))
E.append(('''				msg("Dead camp cleared: +" .. g .. " gold")''', '''				msg("Dead camp cleared: +" .. g .. " gold")
				c.m:SetAttribute("Done", true)
				if BASTION and BASTION.loot then pcall(BASTION.loot, "camp", c.x, c.z, c.d) end'''))
# -- events decide themselves at once (nobody votes): the goods go to the steward, a gift to every hero
E.append(('''	if evCur then evQ[#evQ + 1] = e else e.exp = workspace:GetServerTimeNow() + EV_TTL; evCur = e; evShow() end''',
'''	if evCur then evQ[#evQ + 1] = e else e.exp = workspace:GetServerTimeNow() + EV_TTL; evCur = e; if not HEROMODE then evShow() end end'''))
E.append(('''	if evCur and workspace:GetServerTimeNow() > evCur.exp then resolveEvent(evCur.i, 0) end''',
'''	-- HEROES3: no vote in the heroes' game: the first choice at once
	if evCur and HEROMODE then
		if evCur.k == "car" and BASTION and BASTION.loot and castle then pcall(BASTION.loot, "caravan", castle.x, castle.z, 0) end
		resolveEvent(evCur.i, 0)
	end
	if evCur and workspace:GetServerTimeNow() > evCur.exp then resolveEvent(evCur.i, 0) end'''))
# -- the King's skills without a player (the steward's AI)
E.append(('''	if not K then Fx:FireClient(plr, "msg", "The King has fallen") return end''', '''	if not K then if plr then Fx:FireClient(plr, "msg", "The King has fallen") end return end'''))
E.append(('''		if n == 0 then Fx:FireClient(plr, "msg", "No idle peasant near the King") return end''', '''		if n == 0 then if plr then Fx:FireClient(plr, "msg", "No idle peasant near the King") end return end'''))
E.append(('''		Fx:FireClient(plr, "msg", "Call to arms! " .. n .. " peasants take up spears for a minute")''', '''		if plr then Fx:FireClient(plr, "msg", "Call to arms! " .. n .. " peasants take up spears for a minute") end'''))
# -- the hero ops of a class dragon
E.append(('''		if (op == "dg" or op == "dgs") and plr:GetAttribute("Dragon") then
			if op == "dg" then dragonInput(plr, a, b, c) else dragonSkill(plr, a) end
			return
		end''', '''		-- HEROES3: its skills go through the hero kit (cooldowns on the hero HUD), and the rider's skill tree is bought as before ("dbuy")
		if (op == "dg" or op == "dgs" or op == "dbuy") and plr:GetAttribute("Dragon") then
			if op == "dg" then dragonInput(plr, a, b, c)
			elseif op == "dbuy" then
				if type(a) == "string" then drBuy(plr, a); if BASTION.dref then BASTION.dref(plr) end end
			else BASTION.cmd(plr, "hskill", (a == "ball" and "dball") or (a == "roar" and "droar") or "ddive") end
			return
		end'''))
# -- the api
E.append(('''		setLights = function(t) HLIT = t end,''', '''		setLights = function(t) HLIT = t end,
		-- HEROES3: what the steward's AI (NaranxiaSteward) and the class dragon (NaranxiaHeroKit) need
		men = function() return PLIST end,
		folder = function() return FU end,
		lit = function(x, z) return litAt(x, z) end,
		litK = function(x, z) return LITK(x, z) end,
		night = function() return nightLv end,
		feats = function() return camps, ruins end,
		kingSkill = function(k) return pcall(useSkill, nil, k) end,
		kingBanner = function() return pcall(armyOrder, "banner") end,
		kingTalent = function(b) return pcall(kingTalent, b) end,
		-- the next research the kingdom can pay, in a fixed order (the players' old "research" op: one at a time, an academy, the
		-- prerequisite, the exclusive pairs: steel, fire arrows and tools are the steward's choices)
		research = function()
			local RE = CFG.RESEARCH
			if researching or not RE then return false end
			local has = false
			for _, s in pairs(structs) do if s.t == "academy" and s.built >= 1 then has = true break end end
			if not has then return false end
			for _, k in ipairs({ "iron", "fletch", "plate", "drill", "steel", "tools", "logi", "bastion", "fire", "era" }) do
				local r = RE[k]
				if r and not done[k] and (not r.pre or done[r.pre] or (k == "era" and done.mail)) and afford(r.cost) then
					local shut = false
					for _, p in ipairs((CFG.RULES and CFG.RULES.RXOR) or {}) do
						local o = (p[1] == k and p[2]) or (p[2] == k and p[1]) or nil
						if o and done[o] then shut = true end
					end
					if not shut then
						pay(r.cost)
						researching, researchT = k, 0
						msg("The scholars begin: " .. r.name)
						return true
					end
				end
			end
			return false
		end,
		-- the first tower without an upgrade takes one (reach, faster volleys, fire arrows in turn: the old "tup" op, 80 gold and 60 wood)
		towerUp = function()
			for _, st in pairs(structs) do
				if st.t == "tower" and st.built >= 1 and not st.up then
					if not afford({ g = 80, w = 60 }) then return false end
					pay({ g = 80, w = 60 })
					STWUP = (STWUP or 0) % 3 + 1
					st.up = STWUP
					st.m:SetAttribute("Up", st.up)
					return true
				end
			end
			return false
		end,
		-- a catapult on a wall piece, four at most (the old "tup" 4: 60 wood and 40 stone)
		wallCat = function()
			local n, pick = 0, nil
			for _, st in pairs(structs) do
				if st.t == "wall" and st.built >= 1 and not st.tmp then
					if st.cat then n += 1 elseif not pick then pick = st end
				end
			end
			if n >= 4 or not pick or not afford({ w = 60, s = 40 }) then return false end
			pay({ w = 60, s = 40 })
			pick.cat = true
			pick.m:SetAttribute("Cat", true)
			return true
		end,
		-- a trap (spikes, tar, net) laid by the steward, ten at most on the map
		trap = function(k, x, z)
			if not TRAPDEF[k] or #traps >= 10 or not afford(TRAPDEF[k].cost) then return false end
			local n = #traps
			pcall(placeTrap, nil, k, x, z)
			return #traps > n
		end,
		-- one free peasant goes to mend the first damaged building nobody mends (the old repair order; he pays as he mends)
		repair = function()
			local busy = {}
			for _, u in pairs(units) do if u.job == "r" and u.rb then busy[u.rb] = true end end
			for _, s in pairs(structs) do
				if s.built >= 1 and not s.tmp and s.hp < s.max * 0.85 and not busy[s.id] then
					local best, bd = nil, 1e18
					for _, u in pairs(units) do
						if u.t == "peasant" and u.team == "player" and (u.carry or 0) == 0 and not u.order and u.job ~= "f" and u.job ~= "r" then
							local d2 = (u.x - s.x) ^ 2 + (u.z - s.z) ^ 2
							if d2 < bd then best, bd = u, d2 end
						end
					end
					if best then best.pjob = best.job; best.job, best.rb, best.rk, best.node, best.work = "r", s.id, true, nil, 0 end
					return best ~= nil
				end
			end
			return false
		end,
		-- the rider's dragon as a body for the lobby, his skills, and his old progress applied with the class level (d.lv)
		dragonBody = function() return dragonModel(Color3.fromRGB(176, 40, 36)) end,
		dragonSkill = dragonSkill,
		dragonApply = function(d)
			local p = drProg(d.plr)
			p.lv = d.lv
			drSync(d.plr)
			drApply(d)
		end,'''))
E.append(('''			local d = newDragon(plr)
			d.cls = true
			plr:SetAttribute("Dragon", true)''', '''			local d = newDragon(plr, true)
			plr:SetAttribute("Dragon", true)'''))
emit('001-NaranxiaServer-heroes3.json', 'NaranxiaServer', E)

# ---------------------------------------------------------------- 002 NaranxiaHeroKit
E = []
E.append(('''local XP = C.XP_GAIN
''', '''local XP = C.XP_GAIN
local DARK_K = 1.25 -- HEROES3: what a hero takes more from the dead while he stands outside the kingdom's lights at deep night (h.dark, NaranxiaSteward)
local LOBBY_SCALE = 0.5 -- the size of a class dragon in the lobby (its wings span 13 studs)
-- the rider's own skills (NaranxiaServer dragonSkill), first on the dragon's ability bar: their cooldowns are the game's
local DRAB = { ddive = { name = "Dive", cd = 14, k = "dive" }, dball = { name = "Fireball", cd = 6, k = "ball" }, droar = { name = "Roar", cd = 18, k = "roar" } }
local DRORD = { "ddive", "dball", "droar" }
'''))
E.append(('''	local t = workspace:GetServerTimeNow()
	local nw = now()
	for i = 1, #c.order do''', '''	local t = workspace:GetServerTimeNow()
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
	for i = 1, #c.order do'''))
S = src('NaranxiaHeroKit')
old = between(S, '-- a class dragon (the old rider\'s dragon, NaranxiaServer): life and fire from the class', '-- ===== the squad: soldiers who follow a hero')
E.append((old, '''-- HEROES3: the Dragon class IS the rider's dragon of the game (NaranxiaServer: flight, held fire, fireball, roar, dive, claws, hunters,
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
	local t = math.min(12, 3 + 0.5 * A.wave()) * K.respawnK(h)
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
	A.tell(h.plr, "Ring race won: +" .. (10 + w) .. " coins, +" .. (30 + 5 * w) .. " xp")
end

'''))
E.append(('''-- the body a hero looks at: the nearest of the dead in a cone before him within `range` studs''', '''-- what a class dragon's fire does to one of the dead (NaranxiaServer DRHIT). quiet: the held breath, many small burns a second:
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
-- the body a hero looks at: the nearest of the dead in a cone before him within `range` studs'''))
E.append(('''		dmg = dmg * (1 - h.st.armor / 100)
		if h.grdT and h.grdT > nw then dmg = dmg * h.grdK end''', '''		dmg = dmg * (1 - h.st.armor / 100)
		if h.grdT and h.grdT > nw then dmg = dmg * h.grdK end
		if h.dark then dmg = dmg * DARK_K end -- HEROES3: the veil's soft rule for a hero'''))
E.append(('''	if xp > 0 then
		local l0, l1 = P.addXp(h.plr, h.cls, xp)''', '''	if xp > 0 then
		if h.dr and h.dr.xpK then xp = math.floor(xp * h.dr.xpK + 0.5) end -- the rider's Bond skills: +10 % xp each
		local l0, l1 = P.addXp(h.plr, h.cls, xp)'''))
E.append(('''-- life given back by a hero: 1 xp per 100''', '''K.gainOf = gain
-- life given back by a hero: 1 xp per 100'''))
E.append(('''K.IMPLEMENTED = AB
''', '''-- HEROES3: the rider's dive, fireball and roar (keys 1 to 3 of a class dragon, and V, F, G as before)
function AB.ddive(h, b, a, nw) if not h.dr or not A.dragonSkill(h.plr, "dive") then return false end end
function AB.dball(h, b, a, nw) if not h.dr or not A.dragonSkill(h.plr, "ball") then return false end end
function AB.droar(h, b, a, nw) if not h.dr or not A.dragonSkill(h.plr, "roar") then return false end end
K.IMPLEMENTED = AB
'''))
E.append(('''	local a = st.abilities[key]
	local f = AB[key]
	if not a or not f then return end''', '''	local a = st.abilities[key] or (h.dr and DRAB[key])
	local f = AB[key]
	if not a or not f then return end'''))
E.append(('''	A, B, P, HL = api, bastion, profile, list
''', '''	A, B, P, HL = api, bastion, profile, list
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
'''))
emit('002-NaranxiaHeroKit-dragon.json', 'NaranxiaHeroKit', E)

# ---------------------------------------------------------------- 003 NaranxiaSteward (new)
new('003-NaranxiaSteward.json', 'NaranxiaSteward', 'ModuleScript', 'ServerScriptService', 'NaranxiaSteward.module.lua')

# ---------------------------------------------------------------- 004 NaranxiaBastion
E = []
E.append(('''local KIT = require(SSS:WaitForChild("NaranxiaHeroKit"))
''', '''local KIT = require(SSS:WaitForChild("NaranxiaHeroKit"))
local STW = require(SSS:WaitForChild("NaranxiaSteward")) -- hd-heroes3: the army, the King, the villagers and the works of the kingdom run themselves
'''))
E.append(('''	KIT.equip(h, u)
	h.plr:SetAttribute("HeroId", u.id)''', '''	KIT.equip(h, u)
	if cls == "dragon" then KIT.perch(h, u) end -- hd-heroes3: in the lobby the Dragon class is a dragon (half size, perched or hovering)
	h.plr:SetAttribute("HeroId", u.id)'''))
E.append(('''			h.plr:SetAttribute("HeroId", 0)
			h.dr = d
			KIT.dragon(h, d)''', '''			h.dr = d
			KIT.dragon(h, d)
			-- hd-heroes3: the dragon is his hero (its model carries the Id): life bar, kills and abilities of the hero HUD work for it
			h.plr:SetAttribute("HeroId", d.id or 0)
			h.plr:SetAttribute("Respawn", 0)'''))
E.append(('''	local v = nil
	if best then v = Vector3.new(''', '''	local v = nil
	M.near, M.nearD = best, bd -- hd-heroes3: the steward's army reads them
	if best then v = Vector3.new('''))
E.append(('''{ 2, "farm", 300 }, { 2, "storage", 160 },''', '''{ 2, "farm", 300 }, { 2, "storage", 160 }, { 2, "lamppost", 55 }, { 2, "lamppost", 125 },'''))
E.append(('''{ 5, "market", 350 },''', '''{ 5, "sanctuary", 350 }, { 5, "lamppost", 215 }, { 5, "lamppost", 325 },'''))
E.append(('''	local pop, popMax = A.pop(), A.popMax()
	local np, qp = countOf("peasant")''', '''	local pop, popMax = A.pop() + STW.sheltered(), A.popMax() -- (the villagers sheltered in the castle are out of the units' list)
	local np, qp = countOf("peasant")
	np += STW.sheltered()'''))
E.append(('''	-- an archer with nothing to do climbs a tower or a wall that has room (the garrison rules are the server's)
	A.garrison()''', '''	-- hd-heroes3: research, tower upgrades, wall catapults, traps before the gates (what a player once ordered)
	if STW.works(P, w) then return end
	-- an archer with nothing to do climbs a tower or a wall that has room (the garrison rules are the server's)
	A.garrison()'''))
E.append(('''		local ok, e = pcall(KIT.tick)
		if not ok then warn("NaranxiaBastion kit: " .. tostring(e)) end
	end''', '''		local ok, e = pcall(KIT.tick)
		if not ok then warn("NaranxiaBastion kit: " .. tostring(e)) end
	end
	-- hd-heroes3: the kingdom's own AI (army, King, villagers, goals)
	do
		local ok, e = pcall(STW.tick, slowN)
		if not ok then warn("NaranxiaBastion steward AI: " .. tostring(e)) end
	end'''))
E.append(('''	M.take, M.hit, M.zdead = KIT.take, KIT.hit, KIT.zdead
''', '''	M.take, M.hit, M.zdead = KIT.take, KIT.hit, KIT.zdead
	-- hd-heroes3: the class dragon's hooks (NaranxiaServer DRHIT, dragonTick, DRRACE, "dbuy") and the heroes' share of a chest or a camp
	M.dhit, M.dfell, M.drose, M.drace, M.dref = KIT.dhit, KIT.dfell, KIT.drose, KIT.drace, KIT.dref
	STW.init(A, M, KIT, PROF, HL)
	M.loot = STW.loot
'''))
emit('004-NaranxiaBastion-steward.json', 'NaranxiaBastion', E)

# ---------------------------------------------------------------- 005 NaranxiaDragon (client)
E = []
E.append(('''local function myDragon() for _, m in ipairs(G:GetChildren()) do if m:GetAttribute("Kind") == "Dragon" and m:GetAttribute("Rider") == lp.Name then return m end end end''',
'''-- HEROES3: a class dragon lives among the units' models (Game.Units); the kingdom's own dragon in Game.
-- DRS: every dragon streamed in. MY: the player's own, looked for five times a second at most while it is not there.
local DRS = {}
local function watchD(m) if m:IsA("Model") and m:GetAttribute("Kind") == "Dragon" then DRS[m] = true end end
for _, m in ipairs(G:GetChildren()) do watchD(m) end
G.ChildAdded:Connect(function(m) task.wait() watchD(m) end)
task.spawn(function()
	local U = G:WaitForChild("Units")
	for _, m in ipairs(U:GetChildren()) do watchD(m) end
	U.ChildAdded:Connect(function(m) task.wait() watchD(m) end)
end)
local MY, MYT = nil, 0
local function myDragon()
	if MY and MY:IsDescendantOf(G) then return MY end
	MY = nil
	local c = os.clock()
	if c - MYT < 0.2 then return nil end
	MYT = c
	for m in pairs(DRS) do if m:IsDescendantOf(G) and m:GetAttribute("Rider") == lp.Name then MY = m return m end end
	return nil
end'''))
E.append(('''	for _, m in ipairs(G:GetChildren()) do
		if m:GetAttribute("Kind") == "Dragon" then
			local f = fireFor(m)''', '''	for m in pairs(DRS) do
		if not m:IsDescendantOf(G) then
			if not m:IsDescendantOf(game) then DRS[m] = nil end
		else
			local f = fireFor(m)'''))
E.append(('''	for m, f in pairs(fires) do if not m.Parent then f.e.Rate = 0; f.e2.Rate = 0; f.L.Brightness = 0 end end''',
'''	for m, f in pairs(fires) do
		if not m.Parent then
			f.e.Rate = 0; f.e2.Rate = 0; f.L.Brightness = 0
			if not DRS[m] then f.a:Destroy(); f.b:Destroy(); fires[m] = nil end
		end
	end'''))
E.append(('''local pos, yaw, pitch = nil, 0, math.rad(25)''', '''local pos, yaw, pitch = nil, 0, math.rad(25)
local ringN, ringT = -1, 0 -- RINGRACE: the ring to take (the dragon's attribute "Ring", 0 = no race) and when the rings were last dressed'''))
E.append(('''	local now = os.clock()
	local hp, mx = m:GetAttribute("HP") or 0, m:GetAttribute("MaxHP") or 1''', '''	local now = os.clock()
	-- RINGRACE: the ring to take shines, the others are faint (twice a second: the rings may stream in after the race began)
	local rn = m:GetAttribute("Ring") or 0
	if rn ~= ringN or now - ringT > 0.5 then
		ringN, ringT = rn, now
		local R = G:FindFirstChild("Rings")
		if R then
			for _, r in ipairs(R:GetChildren()) do
				local tr = (r:GetAttribute("N") == rn) and 0 or (rn == 0 and 0.85 or 0.6)
				for _, p in ipairs(r:GetChildren()) do
					if p:IsA("BasePart") and p.Transparency ~= tr then p.Transparency = tr end
				end
			end
		end
	end
	local hp, mx = m:GetAttribute("HP") or 0, m:GetAttribute("MaxHP") or 1'''))
E.append(('''	info.Text = (lp:GetAttribute("DStage") or "Dragon") .. "  Lv " .. (lp:GetAttribute("DLvl") or 1) .. "  " .. math.floor(hp) .. "/" .. mx .. "   " .. (lp:GetAttribute("DRank") or "") .. "   gold " .. (lp:GetAttribute("DGold") or 0) .. "   Skills [B]"''',
'''	info.Text = (lp:GetAttribute("DStage") or "Dragon") .. "  Lv " .. (lp:GetAttribute("DLvl") or 1) .. "  " .. math.floor(hp) .. "/" .. mx .. "   " .. (lp:GetAttribute("DRank") or "") .. "   gold " .. (lp:GetAttribute("DGold") or 0) .. "   Skills [B]"
		.. ((rn > 0) and ("   Ring " .. rn .. "/5") or "") .. (m:GetAttribute("Landed") and "   Landed" or "")'''))
E.append(('''	tt.Text = "Dragon - " .. (lp:GetAttribute("DStage") or "") .. " - level " .. lv .. " - xp " .. (lp:GetAttribute("DXP") or 0) .. "/" .. (lp:GetAttribute("DNext") or 0) .. " - gold " .. gold''',
'''	tt.Text = "Dragon - " .. (lp:GetAttribute("DStage") or "") .. " - level " .. lv .. " - dragon gold " .. gold .. " (earned each wave)"'''))
emit('005-NaranxiaDragon-class.json', 'NaranxiaDragon', E)

# ---------------------------------------------------------------- 006 NaranxiaWorldFX (the veil's darkness and fog wall)
E = []
E.append(('''	Lighting.Brightness = day.bri * sk
	Lighting.Ambient = scaled(day.amb, hk)
	local out = scaled(day.out, hk)''', '''	-- HEROES3 VEIL (game light-state.js, veil.js): while the night is deep the unlit ground is under the dark veil. Seen from the ground:
	-- real darkness (the sky's light falls by 70 %, the moon by half), so the buildings' lights and the heroes' torches are pools of
	-- light, and a near wall of purple-black fog. NaranxiaHeroFX adds the mist, the torches and the wider pools. Only on the battlefield.
	local vk = (lpw:GetAttribute("InGame") == true) and math.clamp((nv - 0.5) / 0.3, 0, 1) or 0
	Lighting.Brightness = day.bri * sk * (1 - 0.5 * vk)
	Lighting.Ambient = scaled(day.amb, hk * (1 - 0.7 * vk))
	local out = scaled(day.out, hk * (1 - 0.7 * vk))'''))
E.append(('''	Lighting.FogStart = (d * 0.55 + 6) * 4 * ff
	Lighting.FogEnd = (d * 1.9 + 38) * 4 * ff''', '''	Lighting.FogStart = (d * 0.55 + 6) * 4 * ff
	Lighting.FogEnd = (d * 1.9 + 38) * 4 * ff
	if vk > 0 then
		-- the veil's wall: 150 studs round a hero on foot (a little more than the castle's light), farther for a dragon in the air
		local far = lpw:GetAttribute("Dragon") and 440 or 150
		Lighting.FogColor = sky:Lerp(Color3.fromRGB(16, 10, 30), 0.85 * vk)
		Lighting.FogStart = Lighting.FogStart + (math.min(Lighting.FogStart, far * 0.2) - Lighting.FogStart) * vk
		Lighting.FogEnd = Lighting.FogEnd + (math.min(Lighting.FogEnd, far) - Lighting.FogEnd) * vk
	end'''))
emit('006-NaranxiaWorldFX-veil.json', 'NaranxiaWorldFX', E)

# ---------------------------------------------------------------- 007 NaranxiaHeroFX (new)
new('007-NaranxiaHeroFX.json', 'NaranxiaHeroFX', 'LocalScript', 'StarterPlayer.StarterPlayerScripts', 'NaranxiaHeroFX.client.lua')
sys.exit(bad)
