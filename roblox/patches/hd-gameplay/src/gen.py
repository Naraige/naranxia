import json, os
P='/tmp/claude-0/rpwt/roblox/place/'
OUT='/tmp/claude-0/rpwt/roblox/patches/hd-gameplay/'
snap={}
def src(s):
    if s not in snap:
        for f in os.listdir(P):
            if f.split('.')[0]==s: snap[s]=open(P+f).read()
    return snap[s]
used={}
def patch(num, name, script, why, test, edits):
    s=src(script)
    for e in edits:
        c=s.count(e['old'])
        assert c==1, (num, script, c, e['old'][:80])
        # no overlap with earlier patches of the same script
        i=s.index(e['old']); 
        for (a,b,n) in used.get(script,[]):
            assert i+len(e['old'])<=a or i>=b, ('overlap', num, n)
        used.setdefault(script,[]).append((i,i+len(e['old']),num))
    json.dump({"script":script,"why":why,"test":test,"edits":edits}, open(OUT+f'{num}-{script}-{name}.json','w'), indent=1, ensure_ascii=False)
    print('ok', num, script, name)

mod=open(OUT+'src/NaranxiaRules.lua').read()
json.dump({"script":"NaranxiaRules","kind":"ModuleScript","parent":"ReplicatedStorage.Naranxia","why":"Lays roblox/data/rules.json (the game's numbers) over Config on the server and on the clients","test":"Play: the build menu shows a house at 50 wood / 22 s, a knight at 150 gold 30 stone 40 food","source":mod}, open(OUT+'001-NaranxiaRules-new.json','w'), indent=1)
print('ok 001')

S='NaranxiaServer'
patch('002','rules',S,"Server reads roblox/data/rules.json (exported from gameplay/rules.js) and lays it over Config before anything uses it; the JSON is handed to the clients",
 "Output has no 'rules not loaded' warning; ReplicatedStorage.Naranxia.RulesJson exists; first wave timer starts at 10:00",
 [{"old":"local U, B = CFG.UNITS, CFG.BUILD\n","new":
"""-- RULES: the game's numbers (roblox/data/rules.json, exported from gameplay/rules.js) laid over Config, then handed to the clients
do
	local base = "https://raw.githubusercontent.com/Naraige/naranxia/roblox-port/roblox/data/"
	local ok, body = pcall(function() return HS:GetAsync(base .. "rules.json") end)
	if ok then
		local okD, D = pcall(function() return HS:JSONDecode(body) end)
		if okD and require(NX:WaitForChild("NaranxiaRules")).apply(CFG, D) then
			local sv = NX:FindFirstChild("RulesJson") or Instance.new("StringValue")
			sv.Name = "RulesJson"; sv.Value = body; sv.Parent = NX
		else warn("Naranxia rules unreadable") end
	else warn("Naranxia rules not loaded: " .. tostring(body)) end
end
local U, B = CFG.UNITS, CFG.BUILD
"""}])

patch('003','rules','NaranxiaClient',"Clients lay the same rules over their Config copy so menus show the game's costs and times",
 "Build menu: wall 12 wood, tower 50 wood, barracks 100 wood; knight training 22 s (x0.65 at a barracks shown by the server timer)",
 [{"old":'local CFG = require(NX:WaitForChild("Config"))\n',"new":'local CFG = require(NX:WaitForChild("Config"))\n-- RULES: the game\'s numbers sent by the server (roblox/data/rules.json) over this client\'s Config\ntask.spawn(function() pcall(function() require(NX:WaitForChild("NaranxiaRules")).applyClient(CFG) end) end)\n'}])

patch('004','start',S,"Game reset.js: a kingdom starts with 3 peasants (gold, wood, stone), 2 knights, 3 archers, its King and his 2 guards; start stock from rules.json (200 gold, 150 food)",
 "Found a castle: 2 knights and 3 archers stand by the gate, one peasant on each of gold, wood, stone; top bar 200 gold 0 wood 0 stone 150 food",
 [{"old":'\tfor i = 1, 4 do local p = spawnUnit("peasant", CX - 9 + i * 3.6, fz + 8, "player"); p.job = (i <= 3) and "w" or "s" end\n',
   "new":"""	-- game reset.js: three peasants (gold, wood, stone), two knights and three archers (#108)
	local SU = (CFG.RULES and CFG.RULES.START_UNITS) or { "peasant:g", "peasant:w", "peasant:s", "knight", "knight", "archer", "archer", "archer" }
	local np, ns = 0, 0
	for _, e in ipairs(SU) do
		local t, job = e:match("^(%w+):?(%w*)$")
		if t == "peasant" then
			np += 1
			local p = spawnUnit("peasant", CX - 7.2 + np * 3.6, fz + 8, "player"); p.job = job
		elseif U[t] then
			ns += 1
			spawnUnit(t, CX - 12 + ns * 4, fz + 14, "player")
		end
	end
"""}])

patch('005','waves',S,"Game waves.js wave0/wave: hordes grow 15 % a wave up to x2.2 per lane (laneK), every dead has +5 % life a wave, respite after boss waves, chieftain (wave 4+), rams (5+), bombers (5+), acid spitters (10+), miners (15+), blood moon and wolf pack hordes, eclipse and meteor; lanes 1/2/3 plus one a quarter of the time",
 "Test mode wave 9: about 2.2x the husks of before, two or three lanes, banner as before; wave 5 brings bombers and 1 extra brute (chieftain) and a ram",
 [{"old":"""	local want = 1 + (wave >= 4 and 1 or 0) + (wave >= 8 and 1 or 0)
	while #lanes < want do if not addLane() then break end end
	spawned = 0
	local em = CFG.EARLY[wave] or 1
	local zcount = 0
	for _, u in pairs(units) do if u.team == "zombie" then zcount += 1 end end
	for _, L in ipairs(lanes) do
		local k = 1 / #lanes * (#lanes == 1 and 1 or 1.4)
		local list = {
			{ "husk", math.min(260, math.round((16 + wave * 10) * em * k)) },
			{ "zombie", math.round(wave * 2.2 * em * k) },
			{ "runner", wave >= 3 and math.round(wave * 0.8 * k) or 0 },
			{ "brute", (wave % 5 == 0) and math.ceil(wave / 5 * k) or (wave >= 12 and math.round((wave - 10) / 8 * k) or 0) },
		}
		for _, e in ipairs(list) do
			for _ = 1, e[2] do
				if zcount >= 280 then break end
				local x, z = L.x + math.random(-12, 12), L.z + math.random(-12, 12)
				if groundY(x, z) then
					SPAWNQ[#SPAWNQ + 1] = { e[1], x, z }
					zcount += 1
					spawned += 1
				end
			end
		end
	end
""","new":"""	WAVEK0, WAVET0 = kills, os.clock()
	-- lanes (game reset.js pickLanes): 1, 2 from wave 4, 3 from wave 8, one more a quarter of the time (3 at most), drawn among the portals
	local want = math.min(3, 1 + (wave >= 4 and 1 or 0) + (wave >= 8 and 1 or 0) + ((math.random() < 0.25) and 1 or 0))
	while #lanes < want do if not addLane() then break end end
	local act = table.clone(lanes)
	for i = #act, 2, -1 do local j = math.random(i); act[i], act[j] = act[j], act[i] end
	while #act > want do table.remove(act) end
	spawned = 0
	-- respite after a boss wave (waves 6, 11, 16...): 40 % fewer bodies; every dead has 5 % more life a wave
	local resp = wave > 5 and wave % 5 == 1
	local em = (CFG.EARLY[wave] or 1) * (resp and 0.6 or 1)
	local hpK = 1 + 0.05 * wave
	local zcount = 0
	for _, u in pairs(units) do if u.team == "zombie" then zcount += 1 end end
	-- laneK (game waves.js): the horde grows 15 % a wave up to x2.2, shared between the lanes of this wave
	local n = math.max(1, #act)
	local k = (math.min(2.2, 1 + 0.15 * (wave - 1)) / n) * (1 + 0.15 * (n - 1)) * ((CFG.RULES and CFG.RULES.ZM) or 1)
	local q0 = #SPAWNQ
	local function add(L, t, count, sp, mul)
		for _ = 1, count do
			if zcount >= 280 then break end
			local x, z = L.x + math.random(-sp, sp), L.z + math.random(-sp, sp)
			if groundY(x, z) then
				SPAWNQ[#SPAWNQ + 1] = { t, x, z, mul }
				zcount += 1
				spawned += 1
			end
		end
	end
	for li, L in ipairs(act) do
		-- a chieftain heads the first lane from wave 4, battering rams come down the last from wave 5 (brutes with more life)
		if wave >= 4 and li == 1 then add(L, "brute", 1, 1, 1.6 * hpK) end
		if wave >= 5 and li == n then add(L, "brute", math.min(4, 1 + (wave - 5) // 6), 8, 1.5 * hpK) end
		add(L, "husk", math.min(260, math.round((16 + wave * 10) * k * em)), 18, hpK)
		add(L, "zombie", math.round(wave * 2.2 * k * em), 12, hpK)
		add(L, "runner", wave >= 3 and math.round(wave * 0.8 * k) or 0, 12, hpK)
		add(L, "brute", (wave % 5 == 0) and math.ceil(wave / 5 * k) or (wave >= 12 and math.round((wave - 10) / 8 * k) or 0), 8, hpK)
		if U.bomber then add(L, "bomber", wave >= 5 and math.round((1.5 + (wave - 5) * 0.45) * k) or 0, 12, hpK) end
		if U.acid then add(L, "acid", wave >= 10 and math.round((2 + (wave - 10) * 0.5) * k) or 0, 12, hpK) end
		if U.miner then add(L, "miner", wave >= 15 and math.round((1 + (wave - 15) * 0.3) * k) or 0, 8, hpK) end
		-- blood moon (waves 8, 13, 18...): a bigger horde, a third of it runners
		if wave % 5 == 3 and wave >= 8 then
			local nE = math.round((12 + wave * 5) * k)
			add(L, "runner", math.ceil(nE / 3), 20, hpK)
			add(L, "husk", nE - math.ceil(nE / 3), 20, hpK)
		end
		-- wolf pack (waves 7, 16, 25...): fast raiders from the wild
		if wave >= 7 and wave % 9 == 7 then add(L, "runner", math.round((6 + wave * 2) * k), 20, 1 + 0.03 * wave) end
	end
	-- eclipse (waves 8, 19, 30...): the dead of the wave grow 15 % stronger, relics fall; meteor shower (waves 5, 12, 19...): stone
	if wave >= 8 and wave % 11 == 8 then
		for i = q0 + 1, #SPAWNQ do SPAWNQ[i][4] *= 1.15 end
		local rg = math.round((40 + wave * 8) * (hasEmbassy and 1.5 or 1))
		res.g += rg
		msg("ECLIPSE - the dead grow stronger, but relics fall: +" .. rg .. " gold")
	end
	if wave % 7 == 5 and wave % 6 ~= 4 then
		local st = math.round((60 + wave * 8) * (hasEmbassy and 1.5 or 1))
		res.s += st
		msg("A meteor shower: rare stone falls near the walls: +" .. st .. " stone")
	end
"""},
 {"old":'\t\tif phase == "wave" then pcall(spawnUnit, q[1], q[2], q[3], "zombie", 1) end\n',
  "new":'\t\tif phase == "wave" then pcall(spawnUnit, q[1], q[2], q[3], "zombie", q[4] or 1) end\n'}])

patch('006','waveend',S,"Game waves.js waveTick: a wave ends when no more than max(6, 2 %) of it is left or after 15 min; the treasury pays 3 % of the gold (60 at most), a flawless wave 20 + 5 x wave, a respite 40, the Treasurer 25 (no flat 20); an heir comes with his two guards",
 "Beat wave 1 with no man lost and 100 gold: +3 + 25 = 28 gold (was 20 + 3); wave 6 beaten: +40 more",
 [{"old":"\t\tif alive <= math.max(3, math.ceil(spawned * 0.02)) and not BOSSALIVE and #SPAWNQ == 0 then endWave() end\n",
   "new":"\t\tif (alive <= math.max(6, spawned * 0.02) or os.clock() - (WAVET0 or 0) > 900) and not BOSSALIVE and #SPAWNQ == 0 then endWave() end\n"},
  {"old":"""	local bonus = 20 + math.min(60, math.floor(res.g * 0.03)) + ((KT_HAS and KT_HAS(14)) and 25 or 0)
""","new":"""	-- the treasury (3 % of the gold, 60 at most), a flawless wave, a respite, the Treasurer King (game waves.js waveTick)
	local fl = (WAVELOSS == 0 and kills > (WAVEK0 or 0)) and (20 + 5 * wave) or 0
	local bonus = math.min(60, math.floor(math.max(0, res.g) * 0.03)) + fl + ((wave > 5 and wave % 5 == 1) and 40 or 0) + ((KT_HAS and KT_HAS(14)) and 25 or 0)
"""},
  {"old":"""		spawnUnit("king", castle.x, castle.z + castle.half + 6, "player")
""","new":"""		spawnUnit("king", castle.x, castle.z + castle.half + 6, "player")
		spawnUnit("guard", castle.x - 6, castle.z + castle.half + 7, "player")
		spawnUnit("guard", castle.x + 6, castle.z + castle.half + 7, "player")
"""}])

patch('007','callwave',S,"Game waves.js callWave: bonus round(10 + 4 x wave + seconds left x (0.15 + 0.02 x wave)), refused in the last 8 s",
 "Rest at 9:00 left before wave 1: call the wave, +91 gold (was +90 by chance; at wave 3 with 5:00 left +76 instead of +50)",
 [{"old":"""		if phase == "rest" then
			local bonus = math.floor(timer / 6)
""","new":"""		if phase == "rest" and timer >= 8 then
			local bonus = math.round(10 + wave * 4 + timer * (0.15 + 0.02 * wave))
"""}])

patch('008','pop',S,"Game economy.js popUsed/popCap: the King and a cannon take 2, guards none; a granary adds 4; the King is never kept out by the limit",
 "With 18/18 population the King can still be summoned; a granary raises the cap by 4",
 [{"old":"""	for _, u in pairs(units) do if u.team == "player" and u.t ~= "king" and u.t ~= "guard" then n += 1 end end
	return n
""","new":"""	-- game popOf: cannon and King 2, guard 0, everyone else 1
	for _, u in pairs(units) do if u.team == "player" then n += (u.t == "guard" and 0) or ((u.t == "king" or u.t == "cannon") and 2) or 1 end end
	return n
"""},
 {"old":"""	for _, s in pairs(structs) do if s.t == "house" and s.built >= 1 then n += CFG.POPHOUSE end end
""","new":"""	for _, s in pairs(structs) do if s.built >= 1 then if s.t == "house" then n += CFG.POPHOUSE elseif s.t == "granary" then n += 4 end end end
"""},
 {"old":"""		if pop() + #s.queue >= popMax() then Fx:FireClient(plr, "msg", "Not enough houses: build more houses"); return end
""","new":"""		if t ~= "king" and pop() + #s.queue >= popMax() then Fx:FireClient(plr, "msg", "Population limit: build houses"); return end
"""}])

patch('009','research',S,"Game combat.js / workers.js / economy.js research and training: steel x1.2, fletching x1.25, Iron age +10 %, plate and chain mail cut damage taken (x0.78, x0.85, every man) instead of raising life, Bastion walls cut damage to buildings x0.72 instead of +50 % life, Better tools a 25 % shorter cut, training x0.65 away from the castle, Drill x0.75, Quartermaster x0.8",
 "Research plate: a knight keeps 130 life and takes 22 % less; knight at a barracks trains in 14.3 s (22 x 0.65)",
 [{"old":"""	return d.hp * ((done.bastion and d.fort) and 1.5 or 1)
""","new":"""	return d.hp
"""},
  {"old":"""	if team ~= "player" or t == "peasant" then return 1 end
	return (done.plate and 1.25 or 1) * (done.mail and 1.2 or 1)
""","new":"""	-- armour no longer adds life: it cuts the damage taken (damageUnit), as in the game
	return 1
"""},
  {"old":"""	if u.statue then dmg *= 0.85 end
""","new":"""	if u.statue then dmg *= 0.85 end
	if u.team == "player" then dmg *= (done.plate and 0.78 or 1) * (done.mail and 0.85 or 1) * ((u.cryT and u.cryT > os.clock() and u.cryW) or 1) end
"""},
  {"old":"""	if not structs[s.id] then return end
	s.hp -= dmg
""","new":"""	if not structs[s.id] then return end
	if done.bastion then dmg *= 0.72 end
	s.hp -= dmg
"""},
  {"old":"""		if u.d.ranged then d *= done.fletch and 1.3 or 1
		else d *= (done.iron and 1.25 or 1) * (done.steel and 1.25 or 1) end
""","new":"""		d *= (done.iron and 1.25 or 1) * (done.steel and 1.2 or 1) * (done.era and 1.1 or 1)
		if u.d.ranged then d *= done.fletch and 1.25 or 1 end
"""},
  {"old":"""		u.work += dt * (done.tools and 1.25 or 1)
""","new":"""		u.work += dt / (done.tools and 0.75 or 1)
"""},
  {"old":"""				s.qt += dt * ((KT_HAS and KT_HAS(15)) and 1.2 or 1) * (hasWarroom and 1.15 or 1)
				local t = s.queue[1]
				if s.qt >= U[t].train then
""","new":"""				s.qt += dt * (hasWarroom and 1.15 or 1)
				local t = s.queue[1]
				-- game economy.js train: x0.65 away from the castle, Drill training x0.75, the Quartermaster King x0.8
				local tt = U[t].train * ((s.t == "castle") and 1 or 0.65) * (done.drill and 0.75 or 1) * ((KT_HAS and KT_HAS(15)) and 0.8 or 1)
				if s.qt >= tt then
"""},
  {"old":"""				s.m:SetAttribute("Progress", s.qt / U[t].train)
""","new":"""				s.m:SetAttribute("Progress", s.qt / tt)
"""}])

patch('010','farm',S,"Game workplaces.js farm: FARMY food every FARMT s x Crop rotation 1.5 x season (spring 1, summer 2, autumn 1, winter 0) x 1.1 with a well within 8 tiles (not +25 % a well anywhere)",
 "Winter (waves 12 to 15): farms bring no food; summer: twice as much",
 [{"old":"""					if s.t == "farm" then mul = (done.harvest and 1.5 or 1) * (1 + 0.25 * math.min(wells, 2)) end
""","new":"""					if s.t == "farm" then
						local wn = false
						for _, w in pairs(structs) do if w.t == "well" and w.built >= 1 and math.max(math.abs(w.x - s.x), math.abs(w.z - s.z)) - s.half < 32 then wn = true break end end
						mul = (done.harvest and 1.5 or 1) * (({ 1, 2, 1, 0 })[(wave // 4) % 4 + 1]) * (wn and 1.1 or 1)
					end
"""}])

patch('011','night',S,"Game lighting.js: the dark hurts from night level 0.55, 1 % of the unit's base life every half second (0.3 at least), not 2 a second",
 "Night: a knight (130) outside the light loses 2.6 life a second, a peasant 0.6",
 [{"old":"""	if nightLv >= 0.5 then
""","new":"""	if nightLv >= 0.55 then
"""},
  {"old":"""			if u.team == "player" and u.t ~= "bannerman" and u.t ~= "captain" and not litAt(u.x, u.z) then damageUnit(u, 2 * dt) end
""","new":"""			if u.team == "player" and u.t ~= "bannerman" and u.t ~= "captain" and not litAt(u.x, u.z) then damageUnit(u, 2 * math.max(0.3, (u.d.hp or 30) * 0.01) * dt) end
"""}])

patch('012','combat',S,"Game ai/zombies.js: a zombie goes for a man within 150 px (15 studs, was 11); a slain one drops 8 + 1.5 x wave gold one time in 25 (was 5)",
 "Zombies peel off for soldiers a little sooner; a coin drop at wave 4 is +14 gold",
 [{"old":"""		local e = nearestEnemy(u, P, 11)
""","new":"""		local e = nearestEnemy(u, P, 15)
"""},
  {"old":"""		if math.random(25) == 1 then res.g += 5 end
""","new":"""		if math.random(25) == 1 then res.g += 8 + math.round(wave * 1.5) end
"""}])

patch('013','king',S,"Game king-skills.js: Royal charge hurts 60 + 2 x wave (x1.5 and 4 tiles with Heavy charge, x2 on a boss with Boss breaker), Long charge also cuts 7 s of cooldown; Warlord halves the damage taken under the war cry; Call to arms makes spearmen of 60 % life; a new level heals the King 25 %",
 "Charge at wave 10 deals 80 (120 with Heavy charge); militia show 51 life",
 [{"old":"""				if d < 12 then
					if d > 0.1 then z.x += dx / d * 6; z.z += dz / d * 6 end
					damageUnit(z, KT_HAS(4) and 100 or 60)
""","new":"""				if d < (KT_HAS(4) and 16 or 12) then
					if d > 0.1 then z.x += dx / d * 6; z.z += dz / d * 6 end
					damageUnit(z, (60 + wave * 2) * (KT_HAS(4) and 1.5 or 1) * ((KT_HAS(7) and z.boss) and 2 or 1))
"""},
  {"old":"""u.cryT = c + 8 + (KT_HAS(0) and 4 or 0); u.cryP = KT_HAS(2) and 1.5 or 1.35 end end
""","new":"""u.cryT = c + 8 + (KT_HAS(0) and 4 or 0); u.cryP = KT_HAS(2) and 1.5 or 1.35; u.cryW = KT_HAS(3) and 0.5 or 1 end end
"""},
  {"old":"""		local kd = U.knight
		for _, u in ipairs(near) do
			if u.t == "peasant" and n < 12 then
				n += 1
				u.t = "militia"; u.milT = c + 60; u.job = nil; u.node = nil; u.carry = 0
				u.d = setmetatable({ dmg = kd.dmg * 0.6, hp = kd.hp * 0.6 }, { __index = kd })
				u.d = setmetatable({ dmg = kd.dmg * 0.6 }, { __index = kd })
""","new":"""		-- game militiaOn: a spearman of 60 % life, the peasant's share of life kept
		local kd = U.spearman or U.knight
		for _, u in ipairs(near) do
			if u.t == "peasant" and n < 12 then
				n += 1
				u.t = "militia"; u.milT = c + 60; u.job = nil; u.node = nil; u.carry = 0
				u.d = setmetatable({}, { __index = kd })
				local f = u.hp / u.max
				u.max = math.round(kd.hp * 0.6); u.hp = math.max(1, u.max * f)
				u.m:SetAttribute("MaxHP", u.max); u.m:SetAttribute("HP", math.floor(u.hp))
"""},
  {"old":"""		if u.milT and u.milT <= c then u.milT = nil; u.t = "peasant"; u.d = U.peasant; u.job = "w"; u.target = nil; u.order = nil end
""","new":"""		if u.milT and u.milT <= c then
			u.milT = nil; u.t = "peasant"; u.d = U.peasant; u.job = "w"; u.target = nil; u.order = nil
			-- back to a peasant's life, keeping the share of life left
			local f = u.hp / u.max
			u.max = U.peasant.hp; u.hp = math.max(1, u.max * f)
			u.m:SetAttribute("MaxHP", u.max); u.m:SetAttribute("HP", math.floor(u.hp))
		end
"""},
  {"old":"""	State:SetAttribute("KCD_" .. k, now + sk.cd - ((k == "cry" and KT_HAS(3)) and 11 or 0))
""","new":"""	State:SetAttribute("KCD_" .. k, now + sk.cd - ((k == "cry" and KT_HAS(3)) and 11 or 0) - ((k == "charge" and KT_HAS(6)) and 7 or 0))
"""},
  {"old":"""	if kLevel() > l0 then msg("The King reaches level " .. kLevel() .. ": a talent to choose") kingSay("I grow stronger!") end
""","new":"""	if kLevel() > l0 then
		msg("The King reaches level " .. kLevel() .. ": a talent to choose") kingSay("I grow stronger!")
		-- a new level gives the King back a quarter of his life (game kingXp)
		for _, u in pairs(units) do if u.t == "king" and u.team == "player" then u.hp = math.min(u.max, u.hp + u.max * 0.25); u.m:SetAttribute("HP", math.floor(u.hp)) end end
	end
"""}])

patch('014','events',S,"Game waves.js: the merchant caravan brings 40 + 10 x wave gold, 30 + 6 x wave wood, 20 + 5 x wave stone (was 8, 5, 4 a wave)",
 "Wave 2 caravan: 60 gold, 42 wood, 30 stone",
 [{"old":"""		if wave % 4 == 2 then evPush({ k = "car", a = { g = 40 + wave * 8, w = 30 + wave * 5, s = 20 + wave * 4 } }) end
""","new":"""		if wave % 4 == 2 then evPush({ k = "car", a = { g = 40 + wave * 10, w = 30 + wave * 6, s = 20 + wave * 5 } }) end
"""}])

patch('015','quests',S,"Game quests.js: 'Master builders' and 'Friends in the wild' cannot be done in this port (no builder role, no rebel camp: AIK_N = 0, the game skips the envoy quest too); they are passed without reward instead of blocking the chain at quest 13; 'Engines of war' counts siege engines and cannons",
 "After 'Open for trade' the quest panel goes to 'Knowledge'; with Masonry a cannon finishes 'Engines of war'",
 [{"old":"""function() return 0, 2 end, { w = 40 }, 5, function() return not B.guild end },""",
   "new":"""function() return 0, 2 end, { w = 40 }, 5, function() return true end },"""},
  {"old":"""function() return 0, 2 end, { g = 60 }, 7, function() return not U.envoy end },""",
   "new":"""function() return 0, 2 end, { g = 60 }, 7, function() return true end },"""},
  {"old":"""local function siegeN() local n = 0 for _, st in pairs(structs) do if st.built >= 1 and ((st.up or 0) > 0 or st.cat) then n += 1 end end return n end
""","new":"""-- game quests.js siege: ballistas, trebuchets and cannons (the port also counts a tower upgrade or a wall catapult, its engines)
local function siegeN() local n = 0 for _, st in pairs(structs) do if st.built >= 1 and ((st.up or 0) > 0 or st.cat or st.t == "ballista" or st.t == "trebuchet") then n += 1 end end for _, u in pairs(units) do if u.t == "cannon" and u.team == "player" then n += 1 end end return n end
"""}])
