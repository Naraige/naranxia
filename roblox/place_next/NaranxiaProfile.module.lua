--!nocheck
-- NaranxiaProfile ("Heroes of the bastion", lots 3 to 6): one saved profile per player, the ops that change it and what the clients see of it.
--   profile = { v = 1, class, coins, classes = { [classId] = { xp, nodes = { nodeId, ... } } }, cos = { [slot] = itemId },
--               own = { [itemId] = true, ["class." .. classId] = true }, pass = { season, xp, claimed = { free = { ["3"] = true }, premium = {} }, premium },
--               best = { wave, kills } }
-- DataStore "NaranxiaProfile_v1", key "u" .. UserId. Loaded when the player joins, saved at the end of a battle (saveAll), every 60 s when
-- something changed, when he leaves and when the server closes. Every DataStore call is in its own thread and in a pcall: nothing here
-- ever yields inside the simulation's tick. Without API access (Studio) the profile lives in memory and one warning says so.
-- The whole client view is the player attribute "Profile": the profile as JSON plus acc (account level) and gp = { king, dragon, premium };
-- the player attribute "Class" is the chosen class. Both are written only when they change (gains of a battle: at most every 2 s).
-- Written without Luau-only syntax so the logic can be run outside Roblox with stub services (patches/hd-revamp2-server/test).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local C = require(RS:WaitForChild("NaranxiaClasses"))
local CAT = require(RS:WaitForChild("NaranxiaCatalog"))

local M = {}
local STUDIO = RunService:IsStudio()
local STORE_NAME = "NaranxiaProfile_v1"
local SAVE_EVERY = 60 -- seconds between two saves of a profile that changed
local VIEW_EVERY = 2 -- seconds between two writes of the "Profile" attribute for gains (ops write at once)
local MAX_COINS = 9999999

local API -- { tell(plr, text), fx(plr, kind, ...), inLobby(plr) -> bool, changed(plr, what) }
local R = {} -- player -> record
local RL = {} -- the same records as a list (swap-removed)
local PEND = {} -- records whose view waits to be written
local store, storeTried, warned = nil, false, false

local function getStore()
	if storeTried then return store end
	storeTried = true
	local ok, s = pcall(function() return game:GetService("DataStoreService"):GetDataStore(STORE_NAME) end)
	if ok then store = s end
	return store
end
local function memoryMode(why)
	store = nil
	if not warned then
		warned = true
		warn("NaranxiaProfile: no DataStore (" .. tostring(why) .. "). Profiles live in memory for this session and are not saved. In Studio: Game Settings > Security > Enable Studio Access to API Services.")
	end
end

local function newProfile()
	return {
		-- STARTER (100 players' wishes: "zero coins, nothing to buy"): a new hero starts with 150 coins, enough for a first piece
		v = 1, class = "knight", coins = 150, classes = {}, cos = {}, own = {},
		daily = { d = 0, s = 0 }, intro = 0,
		pass = { season = CAT.PASS.season, xp = 0, claimed = { free = {}, premium = {} }, premium = false },
		best = { wave = 0, kills = 0 },
	}
end
local function int(v, lo, hi)
	if type(v) ~= "number" or v ~= v then return lo end
	v = math.floor(v)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end
local function setOf(list)
	local s = {}
	if type(list) == "table" then
		for _, id in pairs(list) do if type(id) == "string" then s[id] = true end end
	end
	return s
end
local function listOf(classId, set)
	-- the wheel's own order, so a saved build is always written the same way
	local out = {}
	local c = C.CLASSES[classId]
	for i = 1, #c.order do if set[c.order[i]] then out[#out + 1] = c.order[i] end end
	return out
end

-- a stored value made safe: unknown ids dropped, numbers clamped, an illegal build cleared (its points come back)
local function sanitize(raw)
	local p = newProfile()
	if type(raw) ~= "table" then return p end
	if type(raw.class) == "string" and C.CLASSES[raw.class] then p.class = raw.class end
	p.coins = int(raw.coins, 0, MAX_COINS)
	if type(raw.daily) == "table" then p.daily = { d = int(raw.daily.d, 0, 1e7), s = int(raw.daily.s, 0, 7) } end
	-- a profile saved before the welcome quest: an old hero has seen the lobby already, it counts as done
	if raw.intro == nil then p.intro = 15 else p.intro = int(raw.intro, 0, 15) end
	local maxXp = C.xpFor(C.MAX_LEVEL)
	if type(raw.classes) == "table" then
		for id, e in pairs(raw.classes) do
			if C.CLASSES[id] and type(e) == "table" then
				local xp = int(e.xp, 0, maxXp)
				local set = setOf(e.nodes)
				if not C.validBuild(id, C.levelFor(xp), set) then set = {} end
				p.classes[id] = { xp = xp, nodes = listOf(id, set) }
			end
		end
	end
	if type(raw.own) == "table" then
		for id, v in pairs(raw.own) do
			if v == true and type(id) == "string" then
				local cls = string.match(id, "^class%.(.+)$")
				if CAT.ITEMS[id] or (cls and C.CLASSES[cls]) then p.own[id] = true end
			end
		end
	end
	if type(raw.cos) == "table" then
		for slot, id in pairs(raw.cos) do
			if type(id) == "string" and CAT.ITEMS[id] and CAT.ITEMS[id].slot == slot then p.cos[slot] = id end
		end
	end
	local rp = raw.pass
	if type(rp) == "table" and rp.season == CAT.PASS.season then
		p.pass.xp = int(rp.xp, 0, 1e9)
		if type(rp.claimed) == "table" then
			for _, track in ipairs({ "free", "premium" }) do
				if type(rp.claimed[track]) == "table" then
					for n, v in pairs(rp.claimed[track]) do
						local t = tonumber(n)
						if v == true and t and CAT.PASS.tiers[t] then p.pass.claimed[track][tostring(t)] = true end
					end
				end
			end
		end
	end
	if type(raw.best) == "table" then
		p.best.wave = int(raw.best.wave, 0, 100000)
		p.best.kills = int(raw.best.kills, 0, 1e9)
	end
	return p
end

-- ===== what is derived from a profile: levels, the account level, the sets of nodes =====
local function levelOf(rec, classId)
	local e = rec.p.classes[classId]
	return e and C.levelFor(e.xp) or 1
end
local function account(rec)
	local lv = {}
	for id, e in pairs(rec.p.classes) do lv[id] = C.levelFor(e.xp) end
	return C.accountLevel(lv)
end
local function nodeSet(rec, classId)
	local s = rec.sets[classId]
	if not s then
		local e = rec.p.classes[classId]
		s = setOf(e and e.nodes)
		rec.sets[classId] = s
	end
	return s
end
local function unlockedClass(rec, classId)
	if rec.p.own[CAT.classKey(classId)] then return true, "pass" end
	return C.unlocked(classId, rec.acc, rec.gp, STUDIO)
end
-- after a load or a change of what he owns: nothing equipped or chosen that he may not use
local function settle(rec)
	local p = rec.p
	rec.acc = account(rec)
	p.pass.premium = rec.gp.premium == true
	if not unlockedClass(rec, p.class) then p.class = "knight" end
	for slot, id in pairs(p.cos) do
		if not CAT.owns(p, id, rec.acc) then p.cos[slot] = nil end
	end
end

-- ===== the client view =====
local function publish(rec)
	local plr = rec.plr
	if not plr.Parent then return end
	rec.pend = false
	rec.pubT = os.clock()
	local p = rec.p
	local view = {
		v = p.v, class = p.class, coins = p.coins, classes = p.classes, cos = p.cos, own = p.own, pass = p.pass, best = p.best,
		daily = p.daily, intro = p.intro, day = math.floor(os.time() / 86400),
		acc = rec.acc, gp = { king = rec.gp.king == true, dragon = rec.gp.dragon == true, premium = rec.gp.premium == true },
	}
	local ok, json = pcall(function() return HttpService:JSONEncode(view) end)
	if ok and json ~= rec.json then
		rec.json = json
		plr:SetAttribute("Profile", json)
	end
	if rec.clsA ~= p.class then
		rec.clsA = p.class
		plr:SetAttribute("Class", p.class)
	end
end
-- a gain of the battle: the view follows within two seconds
local function touch(rec)
	rec.dirty = true
	if not rec.pend then
		rec.pend = true
		PEND[#PEND + 1] = rec
	end
end
-- an op of the player: the view follows at once
local function changed(rec)
	rec.dirty = true
	publish(rec)
end
local function tell(plr, text)
	if API and API.tell then API.tell(plr, text) end
end
-- hd-quality4: good news (a purchase, a reward, a class opened) goes as Fx "ok": the screens show it green, with the coin sound
local function good(plr, text)
	if API and API.fx then API.fx(plr, "ok", text) else tell(plr, text) end
end

-- ===== load and save (their own threads) =====
local function ownsPass(plr, id)
	if type(id) ~= "number" or id == 0 then return false end
	local ok, v = pcall(function() return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(plr.UserId, id) end)
	return ok and v == true
end
local function readPasses(rec)
	local plr = rec.plr
	local gp = rec.gp
	-- in Studio the gamepass classes are open for tests (NaranxiaClasses.unlocked); the premium track with workspace attribute TestPremium
	gp.king = STUDIO or ownsPass(plr, C.GAMEPASS.king)
	gp.dragon = STUDIO or ownsPass(plr, C.GAMEPASS.dragon)
	gp.premium = ownsPass(plr, CAT.PASS.premiumPass) or (STUDIO and workspace:GetAttribute("TestPremium") == true)
end
local function load(plr)
	if R[plr] then return end
	local rec = { plr = plr, p = newProfile(), gp = {}, sets = {}, acc = 0, dirty = false, loaded = false, nosave = false, saveT = os.clock(), pubT = 0 }
	R[plr] = rec
	RL[#RL + 1] = rec
	local raw, got = nil, false
	local s = getStore()
	if s then
		for try = 1, 3 do
			local ok, v = pcall(function() return s:GetAsync("u" .. plr.UserId) end)
			if ok then raw, got = v, true break end
			if STUDIO then memoryMode(v) break end
			if try < 3 then task.wait(1.5 * try) end
		end
	elseif not warned then
		memoryMode("service unavailable")
	end
	if store and not got then
		-- the live store did not answer: never write an empty profile over the real one
		rec.nosave = true
		warn("NaranxiaProfile: could not load " .. plr.Name .. ", his progress of this session will not be saved")
	end
	readPasses(rec)
	if not plr.Parent then return end
	rec.p = sanitize(raw)
	rec.sets = {}
	settle(rec)
	rec.loaded = true
	publish(rec)
	if rec.nosave then tell(plr, "Your progress could not be loaded: this session will not be saved") end
	if API and API.changed then API.changed(plr, "class") end
end
local function saveNow(rec)
	if rec.saving or rec.nosave or not rec.loaded then return end
	local s = store
	if not s then rec.dirty = false return end
	rec.saving = true
	rec.dirty = false
	rec.saveT = os.clock()
	local ok, e = pcall(function() s:SetAsync("u" .. rec.plr.UserId, rec.p) end)
	rec.saving = false
	if not ok then
		rec.dirty = true
		if STUDIO then memoryMode(e) else warn("NaranxiaProfile: save failed for " .. rec.plr.Name .. ": " .. tostring(e)) end
	end
	-- he left while this save was on its way: what changed since is written too
	if rec.again then
		rec.again = false
		if rec.dirty then saveNow(rec) end
	end
end
local function drop(plr)
	local rec = R[plr]
	if not rec then return end
	R[plr] = nil
	for i = 1, #RL do
		if RL[i] == rec then RL[i] = RL[#RL]; RL[#RL] = nil break end
	end
	if rec.saving then rec.again = true
	elseif rec.dirty then task.spawn(saveNow, rec) end
end
-- every profile that changed, a few at a time (the end of a battle: 200 players are not written in the same frame)
function M.saveAll()
	task.spawn(function()
		local n = 0
		for i = #RL, 1, -1 do
			local rec = RL[i]
			if rec and rec.dirty then
				task.spawn(saveNow, rec)
				n = n + 1
				if n % 10 == 0 then task.wait(0.2) end
			end
		end
	end)
end

-- ===== reads for the hero's code (no yield, no allocation but the cached sets) =====
function M.loaded(plr) local rec = R[plr] return rec ~= nil and rec.loaded end
function M.get(plr) local rec = R[plr] return rec and rec.p end
function M.classOf(plr) local rec = R[plr] return rec and rec.p.class or "knight" end
function M.level(plr, classId) local rec = R[plr] return rec and levelOf(rec, classId) or 1 end
function M.nodes(plr, classId) local rec = R[plr] return rec and nodeSet(rec, classId) or {} end
function M.cos(plr, slot)
	local rec = R[plr]
	return (rec and rec.p.cos[slot]) or CAT.DEFAULT[slot] or ""
end

-- ===== gains (called by the hero's code; no DataStore call here) =====
-- xp to one class: returns the level before and after. A new level is told to the player (Fx "msg" and Fx "LevelUp", classId, level).
function M.addXp(plr, classId, n)
	local rec = R[plr]
	if not rec or not rec.loaded or not C.CLASSES[classId] or not (n > 0) then return 1, 1 end
	local p = rec.p
	local e = p.classes[classId]
	if not e then e = { xp = 0, nodes = {} }; p.classes[classId] = e end
	local l0 = C.levelFor(e.xp)
	e.xp = math.min(C.xpFor(C.MAX_LEVEL), e.xp + math.floor(n))
	local l1 = C.levelFor(e.xp)
	if l1 > l0 then
		local a0 = rec.acc
		rec.acc = account(rec)
		if API and API.fx then API.fx(plr, "LevelUp", classId, l1) end
		for i = 1, #C.ACCOUNT_UNLOCKS do
			local u = C.ACCOUNT_UNLOCKS[i]
			if u.level > a0 and u.level <= rec.acc then good(plr, "New class unlocked: " .. C.CLASSES[u.class].name) end
		end
		changed(rec)
	else
		touch(rec)
	end
	return l0, l1
end
function M.addCoins(plr, n)
	local rec = R[plr]
	if not rec or not rec.loaded or not (n > 0) then return end
	rec.p.coins = math.min(MAX_COINS, rec.p.coins + math.floor(n))
	touch(rec)
end
-- pass xp: a new tier is told to the player; the rewards wait to be claimed
function M.addPassXp(plr, n)
	local rec = R[plr]
	if not rec or not rec.loaded or not (n > 0) then return end
	local ps = rec.p.pass
	local t0 = CAT.tierFor(ps.xp)
	ps.xp = ps.xp + math.floor(n)
	local t1 = CAT.tierFor(ps.xp)
	if t1 > t0 then good(plr, "Pass tier " .. t1 .. " reached: a reward waits at the Pass altar") end
	touch(rec)
end
function M.best(plr, wave, kills)
	local rec = R[plr]
	if not rec or not rec.loaded then return end
	local b = rec.p.best
	if wave > b.wave then b.wave = wave; touch(rec) end
	if kills > b.kills then b.kills = kills; touch(rec) end
end

-- ===== the players' ops (NaranxiaBastion hands them over). Returns what changed: "class", "build", "cos" or nil. =====
local WHY = {
	unknown = "That skill does not exist", taken = "You already have that skill", points = "No skill point left: gain a level",
	needs = "Learn the skill before it first", ring = "Learn more skills of this path first", mastery = "Only one weapon mastery can be held",
}
function M.op(plr, op, a, b)
	local rec = R[plr]
	if not rec or not rec.loaded then tell(plr, "Your profile is still loading") return nil end
	local p = rec.p
	if op == "hxp" then -- Studio only: xp, coins and pass xp to test levels, the wheel and the pass
		if not STUDIO then return nil end
		M.addXp(plr, p.class, tonumber(a) or 0); M.addCoins(plr, 500); M.addPassXp(plr, 500)
		return "build"
	end
	-- DAILY (100 players' wishes: "no reason to come back"): the chest in the yard, once a day; the days in a row raise it (7 at most)
	if op == "daily" then
		local day = math.floor(os.time() / 86400)
		if p.daily.d == day then tell(plr, "The chest opens again tomorrow") return nil end
		local s = (p.daily.d == day - 1) and math.min(7, p.daily.s + 1) or 1
		local n = 25 + 25 * s
		p.daily = { d = day, s = s }
		p.coins = math.min(MAX_COINS, p.coins + n)
		changed(rec)
		good(plr, "Daily chest: +" .. n .. " coins (day " .. s .. " in a row)")
		return nil
	end
	-- WELCOME (100 players' wishes: "what do I do here?"): three first steps in the lobby, told by the client (1 an altar opened,
	-- 2 an item tried on, 4 the portal walked into); all three: 100 coins, once (bit 8)
	if op == "intro" then
		local bit = ({ altar = 1, try = 2, portal = 4 })[a]
		if not bit or p.intro >= 15 or bit32.band(p.intro, bit) ~= 0 then return nil end
		p.intro = bit32.bor(p.intro, bit)
		if bit32.band(p.intro, 7) == 7 then
			p.intro = 15
			p.coins = math.min(MAX_COINS, p.coins + 100)
			good(plr, "Welcome to the bastion! +100 coins")
		end
		changed(rec)
		return nil
	end
	if op == "class" then
		if type(a) ~= "string" or not C.CLASSES[a] then return nil end
		if API and API.inLobby and not API.inLobby(plr) then tell(plr, "Choose your class in the lobby") return nil end
		local ok, why = unlockedClass(rec, a)
		if not ok then
			local c = C.CLASSES[a]
			if why == "account" then tell(plr, c.name .. " opens at account level " .. c.unlock.level .. " (you are " .. rec.acc .. ")")
			else tell(plr, c.name .. " is locked") end
			return nil
		end
		if p.class == a then return nil end
		p.class = a
		changed(rec)
		return "class"
	elseif op == "node" then
		if type(a) ~= "string" or type(b) ~= "string" or not C.CLASSES[a] then return nil end
		if not unlockedClass(rec, a) then tell(plr, C.CLASSES[a].name .. " is locked") return nil end
		local set = nodeSet(rec, a)
		local left = C.pointsFor(levelOf(rec, a)) - C.pointsSpent(a, set)
		local ok, why = C.canTake(a, set, b, left)
		if not ok then tell(plr, WHY[why] or "That skill cannot be taken") return nil end
		set[b] = true
		local e = p.classes[a]
		if not e then e = { xp = 0, nodes = {} }; p.classes[a] = e end
		e.nodes = listOf(a, set)
		changed(rec)
		return "build"
	elseif op == "respec" then
		if type(a) ~= "string" or not C.CLASSES[a] then return nil end
		if API and API.inLobby and not API.inLobby(plr) then tell(plr, "Reset your skills in the lobby") return nil end
		local e = p.classes[a]
		if not e or #e.nodes == 0 then return nil end
		e.nodes = {}
		rec.sets[a] = {}
		changed(rec)
		good(plr, C.CLASSES[a].name .. ": skill points returned")
		return "build"
	elseif op == "equip" then
		if type(a) ~= "string" or not CAT.SLOT_NAMES[a] then return nil end
		if b == nil or b == "" then
			if p.cos[a] == nil then return nil end
			p.cos[a] = nil
			changed(rec)
			return "cos"
		end
		local it = type(b) == "string" and CAT.ITEMS[b]
		if not it or it.slot ~= a then return nil end
		if not CAT.owns(p, b, rec.acc) then tell(plr, it.name .. " is not unlocked yet") return nil end
		if p.cos[a] == b then return nil end
		p.cos[a] = b
		changed(rec)
		return "cos"
	elseif op == "buy" then
		local it = type(a) == "string" and CAT.ITEMS[a]
		if not it then return nil end
		if it.unlock.kind ~= "coins" then tell(plr, it.name .. " cannot be bought with coins") return nil end
		if p.own[a] then tell(plr, "You already own " .. it.name) return nil end
		if p.coins < it.unlock.price then tell(plr, "Not enough coins: " .. it.name .. " costs " .. it.unlock.price) return nil end
		p.coins = p.coins - it.unlock.price
		p.own[a] = true
		changed(rec)
		good(plr, it.name .. " bought")
		return nil
	elseif op == "passclaim" then
		local tier = type(a) == "number" and math.floor(a) or 0
		local ok, why = CAT.canClaim(p, tier, b)
		if not ok then
			if why == "xp" then tell(plr, "Pass tier " .. tier .. " is not reached yet")
			elseif why == "claimed" then tell(plr, "Already claimed")
			elseif why == "premium" then tell(plr, "Buy Premium to claim the premium track") end
			return nil
		end
		local rw = CAT.PASS.tiers[tier][b]
		p.pass.claimed[b][tostring(tier)] = true
		if rw.kind == "coins" then
			p.coins = math.min(MAX_COINS, p.coins + rw.amount)
			good(plr, "Pass tier " .. tier .. ": +" .. rw.amount .. " coins")
		elseif rw.kind == "item" then
			p.own[rw.id] = true
			good(plr, "Pass tier " .. tier .. ": " .. CAT.ITEMS[rw.id].name .. " (" .. CAT.SLOT_NAMES[CAT.ITEMS[rw.id].slot] .. ")")
		elseif rw.kind == "class" then
			p.own[CAT.classKey(rw.id)] = true
			good(plr, "Pass tier " .. tier .. ": the " .. C.CLASSES[rw.id].name .. " joins your Armoury")
		end
		changed(rec)
		return nil
	end
	return nil
end

-- ===== start =====
function M.init(api)
	API = api
	Players.PlayerAdded:Connect(function(plr) task.spawn(load, plr) end)
	for _, plr in ipairs(Players:GetPlayers()) do task.spawn(load, plr) end
	Players.PlayerRemoving:Connect(drop)
	-- a gamepass bought during the session opens its class (or the premium track) at once
	pcall(function()
		game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
			local rec = R[plr]
			if not bought or not rec or not rec.loaded or id == 0 then return end
			if id == C.GAMEPASS.king then rec.gp.king = true
			elseif id == C.GAMEPASS.dragon then rec.gp.dragon = true
			elseif id == CAT.PASS.premiumPass then rec.gp.premium = true
			else return end
			settle(rec)
			publish(rec)
		end)
	end)
	-- once a second: the views that wait; every five seconds: the profiles due for a save (15 at most a round)
	task.spawn(function()
		local n = 0
		while true do
			task.wait(1)
			n = n + 1
			local now = os.clock()
			for i = #PEND, 1, -1 do
				local rec = PEND[i]
				if not R[rec.plr] then
					PEND[i] = PEND[#PEND]; PEND[#PEND] = nil
				elseif now - rec.pubT >= VIEW_EVERY then
					PEND[i] = PEND[#PEND]; PEND[#PEND] = nil
					pcall(publish, rec)
				end
			end
			if n % 5 == 0 then
				local k = 0
				for i = 1, #RL do
					local rec = RL[i]
					if rec and rec.dirty and not rec.saving and now - rec.saveT >= SAVE_EVERY then
						task.spawn(saveNow, rec)
						k = k + 1
						if k >= 15 then break end
					end
				end
			end
		end
	end)
	game:BindToClose(function()
		for i = #RL, 1, -1 do
			local rec = RL[i]
			if rec and rec.dirty then task.spawn(saveNow, rec) end
		end
		local t0 = os.clock()
		while os.clock() - t0 < 20 do
			local busy = false
			for i = 1, #RL do if RL[i].saving then busy = true break end end
			if not busy then break end
			task.wait(0.2)
		end
	end)
end

-- for the tests
M._sanitize = sanitize

return M
