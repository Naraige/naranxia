-- RPFactions (server module, required by RPServer): the factions players found (doc: Factions), the throne hour's capture
-- (doc: Le trône) and its fights (doc: Règles du combat). One castle, one server: every faction lives in one saved record.
-- Founding costs 400 crowns; the leader invites, removes, and hands over when he leaves; the last one out dissolves it.
-- From :00 to :10 of every hour a circle lights before the throne: each second the faction with the most members standing in it
-- fills its gauge. Blows only land in the Throne Room and its antechamber during those ten minutes, between members of
-- different factions. At :10 the highest gauge takes the throne: its colours go on every banner and shield (attribute Reign),
-- its leader wears the crown, every member present gets 20 crowns. Texts in English.
local Players = game:GetService("Players")
local DSS = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local RS = game:GetService("ReplicatedStorage")
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))
local ITEMS = require(RP:WaitForChild("RPItems"))

local STUDIO = game:GetService("RunService"):IsStudio()
local F = {}
F.COST = 400
F.REWARD = 20
F.PALETTE = { "2a4aa8", "a3202a", "2f7a3a", "6a2c8a", "2a2830", "e8e2cc", "e2b43c", "c8642a" }
F.PATTERNS = { "pale", "chevron", "fess", "bend", "cross", "bordure" } -- drawn the same on banners and shields
local api -- set by F.init: profile(plr), publish(plr, p)

-- ===== the record: every faction, the reign =====
local store: DataStore? = nil
pcall(function() store = DSS:GetDataStore("NaranxiaRP_Factions_1") end)
local W = { list = {}, reign = nil }
local dirty = false
local loaded, trusted = false, false -- trusted: the record was read, so it may be written (never overwrite what could not be read)
local function load()
	if store then
		for _ = 1, 3 do
			local ok, d = pcall(function() return (store :: DataStore):GetAsync("world") end)
			if ok then
				if type(d) == "table" then W = d; W.list = W.list or {} end
				trusted = true
				break
			end
			task.wait(2)
		end
	end
	loaded = true
end
local function save()
	if not (store and dirty and trusted) then return end
	dirty = false
	local ok = pcall(function() (store :: DataStore):SetAsync("world", W) end)
	if not ok then dirty = true end
end
local function changed() dirty = true; task.spawn(save) end

local function uidOf(plr: Player) return tostring(plr.UserId) end
local function nameOf(plr: Player) local n = plr:GetAttribute("RPName") return (n and n ~= "") and n or plr.DisplayName end
local function crier(text) RP:SetAttribute("Crier", text .. "|" .. os.clock()) end

-- the reign on every client: banners and shields (RPCastleClient), the crown, the faction board
local function setReign()
	local f = W.reign and W.list[W.reign]
	RP:SetAttribute("Reign", f and HttpService:JSONEncode({ id = W.reign, name = f.name, tag = f.tag, c1 = f.c1, c2 = f.c2, pat = f.pat }) or "")
	for _, plr in ipairs(Players:GetPlayers()) do
		local mine = plr:GetAttribute("FactionId")
		plr:SetAttribute("Crowned", (f and mine == W.reign and f.leader == uidOf(plr)) or nil)
	end
end
-- what a player shows of his faction: name and tag on his name tag, colours on his shield
local function show(plr: Player, id: string?)
	local f = id and W.list[id]
	plr:SetAttribute("FactionId", f and id or nil)
	plr:SetAttribute("Faction", f and f.name or "")
	plr:SetAttribute("FactionTag", f and f.tag or nil)
	plr:SetAttribute("FactionColours", f and HttpService:JSONEncode({ c1 = f.c1, c2 = f.c2, pat = f.pat }) or nil)
	plr:SetAttribute("FactionLeader", (f and f.leader == uidOf(plr)) or nil)
	plr:SetAttribute("Crowned", (f and W.reign == id and f.leader == uidOf(plr)) or nil)
end
local function online(id: string)
	local out = {}
	for _, plr in ipairs(Players:GetPlayers()) do if plr:GetAttribute("FactionId") == id then out[#out + 1] = plr end end
	return out
end
local function refresh(id: string) for _, plr in ipairs(online(id)) do show(plr, id) end end

-- a name or a motto as every player may see it: refused when the filter hides any of it
local function clean(plr: Player, s: any, min: number, max: number): string?
	if type(s) ~= "string" then return nil end
	s = s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	if #s < min or #s > max then return nil end
	local ok, out = pcall(function() return TextService:FilterStringAsync(s, plr.UserId):GetNonChatStringForBroadcastAsync() end)
	if not ok or out ~= s then return nil end
	return s
end

-- ===== the menu's requests =====
local invites: { [Player]: { [string]: boolean } } = {}
local ACT = {}
function ACT.factions(plr: Player, p: any)
	local id = plr:GetAttribute("FactionId")
	local f = id and W.list[id]
	local r: any = { ok = true, cost = F.COST, palette = F.PALETTE, patterns = F.PATTERNS, crowns = p.crowns, all = {}, invites = {}, present = {} }
	for fid, g in pairs(W.list) do
		local n = 0
		for _ in pairs(g.members) do n += 1 end
		r.all[#r.all + 1] = { id = fid, name = g.name, tag = g.tag, n = n, hours = g.hours or 0, reign = W.reign == fid }
	end
	table.sort(r.all, function(a, b) if a.hours ~= b.hours then return a.hours > b.hours end return a.name < b.name end)
	for fid in pairs(invites[plr] or {}) do local g = W.list[fid] if g then r.invites[#r.invites + 1] = { id = fid, name = g.name, tag = g.tag } end end
	if f then
		local list = {}
		local here = {}
		for _, o in ipairs(Players:GetPlayers()) do here[uidOf(o)] = true end
		for uid, nm in pairs(f.members) do list[#list + 1] = { uid = uid, name = nm, leader = uid == f.leader, online = here[uid] == true } end
		table.sort(list, function(a, b) if a.leader ~= b.leader then return a.leader end return a.name < b.name end)
		r.mine = { id = id, name = f.name, tag = f.tag, c1 = f.c1, c2 = f.c2, pat = f.pat, hours = f.hours or 0, leader = f.leader == uidOf(plr), members = list, reign = W.reign == id }
		if f.leader == uidOf(plr) then
			for _, o in ipairs(Players:GetPlayers()) do
				if not o:GetAttribute("FactionId") then r.present[#r.present + 1] = { uid = uidOf(o), name = nameOf(o) } end
			end
		end
	end
	return r
end
function ACT.found(plr: Player, p: any, arg: any)
	if plr:GetAttribute("FactionId") then return { ok = false, msg = "Leave your faction before founding another." } end
	if type(arg) ~= "table" then return { ok = false, msg = "Fill in the name and the tag." } end
	local cost = STUDIO and RP:GetAttribute("TestCost") or F.COST -- Studio tests may found for less
	if p.crowns < cost then return { ok = false, msg = "Founding a faction costs " .. F.COST .. " crowns." } end
	local name = clean(plr, arg.name, 3, 24)
	if not name then return { ok = false, msg = "That name is not allowed: 3 to 24 letters, nothing the filter hides." } end
	local tag = type(arg.tag) == "string" and arg.tag:upper() or ""
	if not tag:match("^%u%u%u?%u?$") or not clean(plr, tag, 2, 4) then return { ok = false, msg = "The tag is 2 to 4 letters, A to Z." } end
	for _, g in pairs(W.list) do
		if g.name:lower() == name:lower() then return { ok = false, msg = "A faction already has that name." } end
		if g.tag == tag then return { ok = false, msg = "A faction already has that tag." } end
	end
	if not table.find(F.PALETTE, arg.c1) or not table.find(F.PALETTE, arg.c2) or arg.c1 == arg.c2 then return { ok = false, msg = "Pick two different colours." } end
	if not table.find(F.PATTERNS, arg.pat) then return { ok = false, msg = "Pick a banner pattern." } end
	local id = HttpService:GenerateGUID(false):sub(1, 8)
	local uid = uidOf(plr)
	W.list[id] = { name = name, tag = tag, c1 = arg.c1, c2 = arg.c2, pat = arg.pat, leader = uid, members = { [uid] = nameOf(plr) }, hours = 0, created = os.time() }
	p.crowns -= cost
	p.faction = id
	invites[plr] = nil
	changed()
	show(plr, id)
	api.publish(plr, p)
	crier(nameOf(plr) .. " founds the faction " .. name .. " [" .. tag .. "].")
	return { ok = true, msg = "You founded " .. name .. " [" .. tag .. "]. Invite members from this menu." }
end
function ACT.invite(plr: Player, p: any, uid: any)
	local id = plr:GetAttribute("FactionId")
	local f = id and W.list[id]
	if not (f and f.leader == uidOf(plr)) then return { ok = false, msg = "Only the leader invites." } end
	local o = Players:GetPlayerByUserId(tonumber(uid) or 0)
	if not o then return { ok = false, msg = "That player has left the castle." } end
	if o:GetAttribute("FactionId") then return { ok = false, msg = nameOf(o) .. " already has a faction." } end
	invites[o] = invites[o] or {}
	invites[o][id] = true
	o:SetAttribute("Invited", f.name .. "|" .. os.clock()) -- the crier tells him
	return { ok = true, msg = nameOf(o) .. " is invited to " .. f.name .. "." }
end
function ACT.accept(plr: Player, p: any, id: any)
	if plr:GetAttribute("FactionId") then return { ok = false, msg = "Leave your faction first." } end
	local f = type(id) == "string" and W.list[id]
	if not (f and invites[plr] and invites[plr][id]) then return { ok = false, msg = "That invitation is gone." } end
	f.members[uidOf(plr)] = nameOf(plr)
	p.faction = id
	invites[plr] = nil
	changed()
	show(plr, id)
	api.publish(plr, p)
	crier(nameOf(plr) .. " joins " .. f.name .. ".")
	return { ok = true, msg = "Welcome to " .. f.name .. "." }
end
-- someone goes (left or removed): the leader hands over to the longest-named member left, the last one out dissolves it
local function depart(id: string, uid: string)
	local f = W.list[id]
	if not f then return end
	f.members[uid] = nil
	if next(f.members) == nil then
		W.list[id] = nil
		if W.reign == id then W.reign = nil end
		crier(f.name .. " is no more.")
	elseif f.leader == uid then
		local keys = {}
		for k in pairs(f.members) do keys[#keys + 1] = k end
		table.sort(keys)
		f.leader = keys[1]
	end
	changed()
	refresh(id)
	setReign()
end
function ACT.leaveFaction(plr: Player, p: any)
	local id = plr:GetAttribute("FactionId")
	if not id then return { ok = false, msg = "You have no faction." } end
	local name = W.list[id] and W.list[id].name or "the faction"
	p.faction = nil
	show(plr, nil)
	depart(id, uidOf(plr))
	api.publish(plr, p)
	return { ok = true, msg = "You left " .. name .. "." }
end
function ACT.kick(plr: Player, p: any, uid: any)
	local id = plr:GetAttribute("FactionId")
	local f = id and W.list[id]
	if not (f and f.leader == uidOf(plr)) then return { ok = false, msg = "Only the leader removes members." } end
	uid = tostring(uid)
	if uid == uidOf(plr) or not f.members[uid] then return { ok = false, msg = "Not a member." } end
	local nm = f.members[uid]
	local o = Players:GetPlayerByUserId(tonumber(uid) or 0)
	if o then
		local op = api.profile(o)
		if op then op.faction = nil end
		show(o, nil)
	end
	depart(id, uid)
	return { ok = true, msg = nm .. " is no longer in " .. f.name .. "." }
end

-- ===== the throne hour =====
local P = Castle.P
local function roomHas(key: string, pos: Vector3): boolean
	local w, d, h = Castle.size(key)
	local lp = Castle.ROOMS[key].base:PointToObjectSpace(pos)
	return lp.X >= 0 and lp.X <= w * P and lp.Z >= 0 and lp.Z <= d * P and lp.Y > -6 and lp.Y < h * P
end
local function inZone(pos: Vector3) return roomHas("throne", pos) or roomHas("antechamber", pos) end
local TW, TD = Castle.size("throne")
local CENTRE = Castle.at("throne", TW / 2, 0, TD - 82).Position -- the gold ring on the carpet (RPScenes.throne)
local RADIUS = 22 * P + 1.5
-- the throne hour is :00 to :10 of the server's clock; in Studio tests the attribute TestShift on RP moves that clock
local function openNow() return (workspace:GetServerTimeNow() + (STUDIO and RP:GetAttribute("TestShift") or 0)) % 3600 < 600 end

local function alive(plr: Player)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return char, hum, root end
	return nil
end
local function protected(char: Model) return (char:GetAttribute("ProtectUntil") or 0) > os.clock() end

local ring
local scores: { [string]: number } = {}
local wasOpen = openNow()
local fell: { [Player]: boolean } = {}
local function step()
	local open = openNow()
	ring.Transparency = open and 0.55 or 1
	if open then
		if not wasOpen then scores = {} end
		local count: { [string]: number } = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			local char, _, root = alive(plr)
			local id = plr:GetAttribute("FactionId")
			local drawn = char ~= nil and id ~= nil and inZone((root :: BasePart).Position)
			if plr.Character then plr.Character:SetAttribute("Drawn", drawn or nil) end
			if drawn then
				local d = (root :: BasePart).Position - CENTRE
				if Vector3.new(d.X, 0, d.Z).Magnitude <= RADIUS and math.abs(d.Y) < 6 then count[id] = (count[id] or 0) + 1 end
			end
		end
		local best, top, second = nil, 0, 0
		for id, n in pairs(count) do
			if n > top then best, second, top = id, top, n elseif n > second then second = n end
		end
		if best and top > second then scores[best] = (scores[best] or 0) + 1 end
		local g = {}
		for id, s in pairs(scores) do local f = W.list[id] if f then g[#g + 1] = { name = f.name, tag = f.tag, c1 = f.c1, s = s } end end
		table.sort(g, function(a, b) return a.s > b.s end)
		RP:SetAttribute("Throne", HttpService:JSONEncode({ open = true, g = g, max = 600 }))
	elseif wasOpen then
		-- the end: the highest gauge takes the throne, everyone is whole again and puts his weapon away
		local best, top = nil, 0
		for id, s in pairs(scores) do if W.list[id] and s > top then best, top = id, s end end
		if best then
			local f = W.list[best]
			W.reign = best
			f.hours = (f.hours or 0) + 1
			changed()
			for _, plr in ipairs(online(best)) do
				local p = api.profile(plr)
				if p then p.crowns += F.REWARD; api.publish(plr, p) end
			end
			crier(f.name .. " [" .. f.tag .. "] takes the throne! Every member here gets " .. F.REWARD .. " crowns.")
		else
			crier("Nobody held the circle: the throne stays as it was.")
		end
		setReign()
		scores = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			if char then
				char:SetAttribute("Drawn", nil); char:SetAttribute("Blocking", nil)
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum and hum.Health > 0 then hum.Health = hum.MaxHealth end
			end
		end
		RP:SetAttribute("Throne", HttpService:JSONEncode({ open = false }))
	end
	wasOpen = open
end

-- ===== the fights =====
local fight = Instance.new("RemoteEvent")
fight.Name = "Fight"
fight.Parent = RP
local lastBlow: { [Player]: number } = {}
local function blowOf(plr: Player)
	local p = api.profile(plr)
	local it = p and p.gear and ITEMS.byId[p.gear.weapon or ""]
	return ITEMS.BLOW[(it and it.hand) or 1]
end
local function strike(plr: Player)
	if not openNow() then return end
	local char, _, root = alive(plr)
	local id = plr:GetAttribute("FactionId")
	if not (char and id and inZone((root :: BasePart).Position)) or protected(char :: Model) then return end
	local b = blowOf(plr)
	local now = os.clock()
	if now - (lastBlow[plr] or 0) < b.every - 0.05 then return end
	lastBlow[plr] = now
	local me = (root :: BasePart).CFrame
	local target, tHum, best = nil, nil, math.huge
	for _, o in ipairs(Players:GetPlayers()) do
		local oid = o:GetAttribute("FactionId")
		if o ~= plr and oid and oid ~= id then
			local oc, oh, orr = alive(o)
			if oc and not protected(oc) and inZone((orr :: BasePart).Position) then
				local d = (orr :: BasePart).Position - me.Position
				local flat = Vector3.new(d.X, 0, d.Z)
				if flat.Magnitude <= b.reach and math.abs(d.Y) < 5 and flat.Magnitude > 0 and me.LookVector:Dot(flat.Unit) >= 0.45 and flat.Magnitude < best then
					target, tHum, best = o, oh, flat.Magnitude
				end
			end
		end
	end
	if not target then return end
	local tc = target.Character :: Model
	local dmg = b.dmg
	if tc:GetAttribute("Blocking") then
		local tr = tc:FindFirstChild("HumanoidRootPart") :: BasePart
		local back = me.Position - tr.Position
		if tr.CFrame.LookVector:Dot(Vector3.new(back.X, 0, back.Z).Unit) >= 0.3 then dmg *= 0.2 end -- the shield takes it from the front
	end
	tc:SetAttribute("Hit", now)
	tHum:TakeDamage(dmg)
	if tHum.Health <= 0 then fell[target] = true end
end
local function hasShield(plr: Player)
	local p = api.profile(plr)
	return p and p.gear and p.gear.shield ~= nil
end
local EMOTES = { bow = true, kneel = true }
fight.OnServerEvent:Connect(function(plr, what, arg)
	if what == "strike" then
		strike(plr)
	elseif what == "block" then
		local char = plr.Character
		if char then char:SetAttribute("Blocking", (arg == true and char:GetAttribute("Drawn") and hasShield(plr)) or nil) end
	elseif what == "emote" then
		local char = plr.Character
		if char and type(arg) == "string" and EMOTES[arg] then char:SetAttribute("Emote", arg .. "@" .. string.format("%.2f", os.clock())) end
	end
end)

-- ===== joining, leaving, falling =====
function F.joined(plr: Player, p: any)
	while not loaded do task.wait(0.2) end
	local id = p.faction
	local f = id and W.list[id]
	if not (f and f.members[uidOf(plr)]) then
		if trusted then p.faction = nil end -- dissolved or removed while away (kept if the record could not be read)
		id = nil
	end
	if id then (f :: any).members[uidOf(plr)] = nameOf(plr) end
	show(plr, id)
end
function F.left(plr: Player)
	invites[plr], lastBlow[plr], fell[plr] = nil, nil, nil
end
-- a character comes: whoever fell in the fight rises in the bedrooms and is safe for 5 seconds (decision 6)
function F.spawned(plr: Player, char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.BreakJointsOnDeath = false end
	if fell[plr] then
		fell[plr] = nil
		char:SetAttribute("ProtectUntil", os.clock() + 5)
		task.defer(function() if char.Parent then char:PivotTo(Castle.arrive("bedroom") + Vector3.new(0, 3, 0)) end end)
	end
end

function F.init(a)
	api = a
	for k, fn in pairs(ACT) do a.act[k] = fn end
	Players.RespawnTime = 3
	ring = Instance.new("Part")
	ring.Name = "ThroneCircle"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.3, RADIUS * 2, RADIUS * 2)
	ring.CFrame = CFrame.new(CENTRE + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromHex("ffd86b")
	ring.Transparency = 1
	ring.Parent = a.world
	task.spawn(function()
		load()
		setReign()
		for _, plr in ipairs(Players:GetPlayers()) do local p = api.profile(plr) if p then F.joined(plr, p) end end
		while true do
			pcall(step)
			task.wait(1)
		end
	end)
	task.spawn(function() while true do task.wait(30); save() end end)
	game:BindToClose(save)
end
return F
