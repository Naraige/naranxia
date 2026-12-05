--!nocheck
-- NaranxiaRules: lays the game's own numbers (roblox/data/rules.json, exported from gameplay/rules.js by roblox/tools/rules.mjs) over Config,
-- so the server simulation and the clients' menus read the same costs, times, lives and unit stats as the browser game.
-- Distances: the game counts in pixels, 40 px a tile; the port counts 4 studs a tile, so 1 px = 0.1 stud.
local M = {}
local PX = 0.1
-- the enemy kinds of the game (team 1): they walk at spd x SLOWK (game rendering/effects.js, read by gameplay/movement.js)
local ZOMBIE = { zombie = true, runner = true, husk = true, brute = true, bomber = true, acid = true, miner = true }
local ZNAME = { bomber = "Bomber", acid = "Acid spitter", miner = "Miner" }

-- "#a08a3a" -> { 160, 138, 58 } (the shape Config uses for unit colours)
local function rgb(hex)
	hex = hex:gsub("#", "")
	return { tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16) }
end
local function copy(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end

function M.apply(CFG, D)
	if not D or not D.T then return false end
	local U, B, RE = CFG.UNITS, CFG.BUILD, CFG.RESEARCH
	-- units: life, damage, cooldown, body radius, reach, speed, aggro, cost, training time
	for t, s in pairs(D.T) do
		local u = U[t]
		if not u and ZNAME[t] then
			-- the dead kinds of later waves (bombers from wave 5, acid spitters from 10, miners from 15) that Config lacks
			u = { name = ZNAME[t], col = rgb(s.col), zombie = true }
			U[t] = u
		end
		if u then
			u.hp, u.dmg, u.cdt = s.hp, s.dmg or u.dmg, s.cdt or u.cdt
			u.r, u.rng = s.r * PX, (s.rng or 0) * PX
			if t == "husk" then u.spd = D.SWSP * PX
			elseif ZOMBIE[t] then u.spd = s.spd * D.SLOWK * PX
			else u.spd = s.spd * PX end
			-- a soldier with no order looks for the dead within 8.5 tiles, a cannon within its reach (gameplay/simulation.js targetZ)
			if not ZOMBIE[t] then u.aggro = (t == "cannon") and u.rng or 8.5 * 4 end
			if D.C[t] then u.cost = copy(D.C[t]) end
			if D.TRAIN[t] then u.train = D.TRAIN[t] end
		end
	end
	-- buildings: cost (the wooden tier for fortifications), build time, life
	for t, b in pairs(B) do
		local c = (D.CWOOD and D.CWOOD[t]) or D.C[t]
		if c then b.cost = copy(c) end
		if D.BT[t] then b.bt = D.BT[t] end
		if D.SH[t] then b.hp = D.SH[t] end
	end
	-- farm: FARMY food every FARMT s (ai/workplaces.js); orchard: 2 food every 6 s (gameplay/simulation.js)
	if B.farm and B.farm.prod then B.farm.prod, B.farm.every = { f = D.FARMY }, D.FARMT end
	if B.orchard and B.orchard.prod then B.orchard.prod, B.orchard.every = { f = 2 }, 6 end
	-- research: cost, time, name, prerequisite; Masonry is the stone upgrade research (C.upgrade, RT_TIME)
	if RE then
		for k, r in pairs(RE) do
			if D.RT2[k] then
				r.t, r.name = D.RT2[k], D.RN2[k] or r.name
				if D.C[k] then r.cost = copy(D.C[k]) end
				if D.RPRE[k] then r.pre = D.RPRE[k] end
			elseif k == "masonry" then
				r.t, r.cost = D.RT_TIME, copy(D.MASONRY)
			end
		end
	end
	-- the start, the wave clock, the population and the gathering
	CFG.START = copy(D.START)
	CFG.FIRST_WAVE, CFG.REST = D.FIRST_WAVE, D.REST
	CFG.POPBASE, CFG.POPHOUSE, CFG.POPMAX = D.POPBASE, D.POPHOUSE, D.POPMAX
	CFG.GET = CFG.GET or {}
	for k, v in pairs(D.GET) do CFG.GET[k] = v end
	CFG.WORK = D.WORK
	CFG.EARLY = D.EARLY
	CFG.RULES = D
	return true
end

-- clients: the server publishes the JSON in ReplicatedStorage.Naranxia.RulesJson; wait for it a little, then lay it over Config
function M.applyClient(CFG)
	if CFG.RULES then return true end
	local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
	local sv = NX:WaitForChild("RulesJson", 15)
	if not sv then warn("Naranxia rules not received: Config values stay") return false end
	local ok, D = pcall(function() return game:GetService("HttpService"):JSONDecode(sv.Value) end)
	return ok and M.apply(CFG, D)
end

return M
