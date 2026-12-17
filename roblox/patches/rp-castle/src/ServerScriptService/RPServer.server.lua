--!strict
-- RPServer: one castle server. The safety floors under the castle the clients draw (RPCastle), the 16 spawns of the Grand Hall,
-- the work stations and the merchant's counter; the player's profile saved with a session lock (crowns, job and its levels, items,
-- settings, name and look); the menus' requests (job, work, shop, gear, character); crowns for time spent in the castle; factions,
-- the throne hour and its fights come from RPFactions. Texts in English.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))
local JOBS = require(RP:WaitForChild("RPJobs"))
local Looks = require(RP:WaitForChild("RPLooks"))
local ITEMS = require(RP:WaitForChild("RPItems"))
local Factions = require(script.Parent:WaitForChild("RPFactions"))
local TextService = game:GetService("TextService")
local STUDIO = game:GetService("RunService"):IsStudio() -- tests in Studio may change job at will

Players.CharacterAutoLoads = true
do -- the showcase baseplate of Studio (roblox/tools/RPShowcase.lua) never reaches players
	local sc = workspace:FindFirstChild("Showcase")
	if sc then sc:Destroy() end
end

-- ===== the castle: invisible floors under every room (the clients draw them) and the spawn =====
local world = Instance.new("Folder")
world.Name = "CastleServer"
world.Parent = workspace
for _, room in pairs(Castle.ROOMS) do
	local W, D = room.w * Castle.B * Castle.P, room.d * Castle.B * Castle.P
	local floor = Instance.new("Part")
	floor.Name = room.name .. " floor"
	floor.Anchored, floor.CanCollide, floor.Transparency = true, true, 1
	floor.Size = Vector3.new(W + 4, 2, D + 4)
	floor.CFrame = room.base * CFrame.new(W / 2, -1, D / 2)
	floor.Parent = world
end
-- the passages and the Grand Hall: invisible floors (the clients draw the stone)
for i, w in ipairs(Castle.walk()) do
	local p = Instance.new("Part")
	p.Name = "Walk" .. i
	p.Anchored, p.CanCollide, p.Transparency, p.CastShadow = true, true, 1, false
	p.Size = w.size
	p.CFrame = w.cf
	p.Parent = world
end
-- the reign: the faction that holds the throne. Every banner and shield of the castle wears its colours and pattern
-- (the clients repaint them when this changes). Until a faction takes the throne (capture, lot 5) the Crown reigns.
local CROWN = { name = "The Crown", c1 = "2a3f8f", c2 = "e2b43c", pat = "chevron" }
local function setReign(t) RP:SetAttribute("Reign", HttpService:JSONEncode({ name = t.name, c1 = t.c1, c2 = t.c2, pat = t.pat })) end
if not RP:GetAttribute("Reign") then setReign(CROWN) end
local reignEvent = Instance.new("BindableEvent") -- the capture (lot 5) fires it with { name, c1, c2, pat }
reignEvent.Name = "SetReign"
reignEvent.Event:Connect(setReign)
reignEvent.Parent = game:GetService("ServerStorage")
-- sixteen spawn points spread over the Grand Hall, so 200 players arrive with room around them
for i, cf in ipairs(Castle.spawns()) do
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HallSpawn" .. i
	spawn.Anchored, spawn.CanCollide, spawn.CanQuery, spawn.Transparency = true, false, false, 1
	spawn.Size = Vector3.new(4, 0.2, 4)
	spawn.CFrame = cf * CFrame.new(0, 0.1, 0)
	spawn.Neutral, spawn.Duration = true, 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
	spawn.Parent = world
end

-- the work stations: four in each job room, each with a prompt (E). The client plays the job's mini-game there (RPWork),
-- the server pays the task (ACT.finishWork)
local stations = Instance.new("Folder")
stations.Name = "Stations"
stations.Parent = world
local stationRoom: { [Instance]: string } = {}
do
	local done = {}
	for _, jb in ipairs(JOBS.list) do
		if not done[jb.key] and Castle.ROOMS[jb.key] then
			done[jb.key] = true
			local W, D = Castle.size(jb.key)
			for i, f in ipairs(JOBS.STATIONS) do
				local part = Instance.new("Part")
				part.Name = jb.key .. "Station" .. i
				part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency = true, false, false, false, 1
				part.Size = Vector3.new(2, 4, 2)
				part.CFrame = Castle.at(jb.key, W * f[1], 0, D * f[2]) * CFrame.new(0, 2.5, 0)
				part:SetAttribute("Station", jb.key)
				local pr = Instance.new("ProximityPrompt")
				pr.ActionText = "Work"
				pr.ObjectText = Castle.ROOMS[jb.key].name
				pr.KeyboardKeyCode = Enum.KeyCode.E
				pr.MaxActivationDistance = 9
				pr.RequiresLineOfSight = false
				pr.HoldDuration = 0
				pr.Parent = part
				part.Parent = stations
				stationRoom[part] = jb.key
			end
		end
	end
end

-- the merchant of the Grand Hall: a prompt at his counter (the clients draw the stall and the merchant, RPCastle)
do
	local part = Instance.new("Part")
	part.Name = "MerchantCounter"
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency = true, false, false, false, 1
	part.Size = Vector3.new(4, 4, 2)
	part.CFrame = Castle.MERCHANT * CFrame.new(0, 2.5, -30 * Castle.P)
	part:SetAttribute("Merchant", true)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Trade"
	pr.ObjectText = "Merchant"
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.HoldDuration = 0
	pr.Parent = part
	part.Parent = world
end

-- ===== profiles =====
local STORE_NAME = "NaranxiaRP_Profile_1"
local store: DataStore? = nil
do
	local ok, s = pcall(function() return DSS:GetDataStore(STORE_NAME) end)
	if ok then store = s end
end
local LOCK_TTL = 150 -- seconds: a lock older than this belongs to a server that died
local START_CROWNS = 150
local CAP = 1000000 -- most crowns a player may hold (doc: Plafond)

type Profile = { v: number, crowns: number, job: string?, jobDay: number, levels: { [string]: number }, xp: { [string]: number }, inv: { [string]: boolean }, gear: { [string]: string }, renown: number, faction: string?, workDay: number?, streak: number?, created: number, settings: { [string]: any }, look: any?, first: string?, last: string?, outfits: { [string]: boolean }? }
local function fresh(): Profile
	return { v = 1, crowns = START_CROWNS, job = nil, jobDay = -1, levels = {}, xp = {}, inv = {}, gear = {}, renown = 0, created = os.time(), settings = {} }
end
-- the settings a player may keep (menu Settings): name -> allowed values
local SETTINGS = { ui = { 0.8, 1, 1.25 }, bubble = { 14, 16, 20 }, particles = { true, false }, glare = { true, false }, music = { 0, 0.5, 1 }, ambience = { 0, 0.5, 1 } }
local profiles: { [Player]: Profile } = {}
local saving: { [Player]: boolean } = {}

local function today(): number return math.floor(os.time() / 86400) end -- UTC days: one change per calendar day

-- the name tag over every character: the RP name, then the faction and the job. It keeps the same size on screen at any
-- distance (its size is in pixels), everyone sees it, its owner too, and it fades out past 90 studs.
local function nameTag(plr: Player)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	local bb = head:FindFirstChild("NameTag") :: BillboardGui?
	if not bb then
		local g = Instance.new("BillboardGui")
		g.Name = "NameTag"
		g.Size = UDim2.fromOffset(240, 46)
		g.StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 0.5, 0)
		g.SizeOffset = Vector2.new(0, 0.5) -- its bottom edge sits just over the head
		g.LightInfluence = 0
		g.MaxDistance = 90
		g.ResetOnSpawn = false
		local name = Instance.new("TextLabel")
		name.Name = "Name"
		name.BackgroundTransparency = 1
		name.Size = UDim2.new(1, 0, 0, 26)
		name.Font = Enum.Font.GothamBold
		name.TextSize = 20
		name.TextStrokeTransparency = 0.35
		name.TextStrokeColor3 = Color3.fromRGB(15, 10, 6)
		name.Parent = g
		local sub = Instance.new("TextLabel")
		sub.Name = "Sub"
		sub.BackgroundTransparency = 1
		sub.Position = UDim2.fromOffset(0, 26)
		sub.Size = UDim2.new(1, 0, 0, 18)
		sub.Font = Enum.Font.Gotham
		sub.TextSize = 14
		sub.TextColor3 = Color3.fromRGB(226, 214, 188)
		sub.TextStrokeTransparency = 0.45
		sub.TextStrokeColor3 = Color3.fromRGB(15, 10, 6)
		sub.Parent = g
		g.Parent = head
		bb = g
	end
	local rpn = plr:GetAttribute("RPName")
	local fac = plr:GetAttribute("Faction")
	local job = JOBS.byId[plr:GetAttribute("Job") or ""]
	local nameL = (bb :: BillboardGui):FindFirstChild("Name") :: TextLabel
	local subL = (bb :: BillboardGui):FindFirstChild("Sub") :: TextLabel
	local tag = plr:GetAttribute("FactionTag")
	nameL.Text = ((rpn and rpn ~= "") and rpn or plr.DisplayName) .. (tag and ("  [" .. tag .. "]") or "")
	nameL.TextColor3 = (plr:GetAttribute("Rank") == "Owner") and Color3.fromRGB(255, 213, 74) or Color3.new(1, 1, 1)
	local bits = {}
	if fac and fac ~= "" then bits[#bits + 1] = fac end
	if job then bits[#bits + 1] = job.name end
	subL.Text = table.concat(bits, "  ·  ")
end
local tagHooked: { [Player]: boolean } = {}
-- the character: the RP name tag over the head (the clients dress the invisible rig with the look)
local function dressRig(plr: Player, p: Profile)
	local char = plr.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = (p.first and p.last) and (p.first .. " " .. p.last) or plr.DisplayName
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- the name tag replaces Roblox's name
	end
	nameTag(plr)
	if not tagHooked[plr] then
		tagHooked[plr] = true
		for _, a in ipairs({ "RPName", "Faction", "FactionTag", "Job", "Rank" }) do plr:GetAttributeChangedSignal(a):Connect(function() nameTag(plr) end) end
	end
end
local function publish(plr: Player, p: Profile)
	local look = p.look or Looks.default()
	plr:SetAttribute("Look", HttpService:JSONEncode(look))
	plr:SetAttribute("NeedsLook", p.look == nil)
	plr:SetAttribute("RPName", (p.first and p.last) and (p.first .. " " .. p.last) or "")
	plr:SetAttribute("Origin", p.look and Looks.originTitle(p.look.origin) or "")
	dressRig(plr, p)
	plr:SetAttribute("Crowns", p.crowns)
	plr:SetAttribute("Job", p.job or "")
	local lvl = p.job and (p.levels[p.job] or 1) or 0
	plr:SetAttribute("JobLevel", lvl)
	plr:SetAttribute("JobXP", p.job and (p.xp[p.job] or 0) or 0)
	plr:SetAttribute("JobXPNext", (p.job and lvl < JOBS.MAX) and JOBS.TIERS[JOBS.tier(lvl)].need or 0)
	plr:SetAttribute("JobDay", p.jobDay)
	plr:SetAttribute("Today", today())
	plr:SetAttribute("Renown", p.renown)
	plr:SetAttribute("Faction", plr:GetAttribute("Faction") or "")
	plr:SetAttribute("Gear", HttpService:JSONEncode(p.gear or {}))
end

local function load(plr: Player)
	local key = "u" .. plr.UserId
	local data: any = nil
	local saved = false
	if store then
		for attempt = 1, 6 do
			local ok, res = pcall(function()
				return (store :: DataStore):UpdateAsync(key, function(old)
					old = old or { profile = nil, lock = nil }
					local lk = old.lock
					if lk and lk.job ~= game.JobId and os.time() - (lk.t or 0) < LOCK_TTL then return nil end -- still held elsewhere
					old.lock = { job = game.JobId, t = os.time() }
					return old
				end)
			end)
			if ok and res and res.lock and res.lock.job == game.JobId then
				data, saved = res.profile, true
				break
			end
			task.wait(attempt < 6 and 3 or 0)
		end
	end
	if not plr.Parent then return end
	local p: Profile = fresh()
	if type(data) == "table" then
		for k, v in pairs(data) do (p :: any)[k] = v end
	end
	p.xp = p.xp or {}
	p.inv = p.inv or {}
	p.gear = p.gear or {}
	if p.job and not JOBS.byId[p.job] then p.job, p.jobDay = nil, -1 end -- a job the castle no longer has: choose again, for free
	p.outfits = p.outfits or {}
	if p.job then p.outfits[p.job] = true end -- the outfit of a job comes with it (players who had the job before the outfits)
	profiles[plr] = p
	plr:SetAttribute("Saving", saved) -- false in Studio without API access, or when the store is down: progress stays for the session
	publish(plr, p)
	task.spawn(Factions.joined, plr, p)
end

local function save(plr: Player, release: boolean)
	local p = profiles[plr]
	if not (store and p and plr:GetAttribute("Saving")) or saving[plr] then return end
	saving[plr] = true
	pcall(function()
		(store :: DataStore):UpdateAsync("u" .. plr.UserId, function(old)
			old = old or {}
			if old.lock and old.lock.job ~= game.JobId then return nil end -- another server took over: do not overwrite it
			old.profile = p
			old.lock = (not release) and { job = game.JobId, t = os.time() } or nil
			return old
		end)
	end)
	saving[plr] = nil
end

local function joined(plr: Player)
	plr.CharacterAdded:Connect(function(char)
		Factions.spawned(plr, char)
		task.wait()
		local p = profiles[plr]
		if p then dressRig(plr, p) end
	end)
	load(plr)
end
Players.PlayerAdded:Connect(joined)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(joined, plr) end
Players.PlayerRemoving:Connect(function(plr)
	save(plr, true)
	profiles[plr] = nil
end)
game:BindToClose(function()
	local left = 0
	for plr in pairs(profiles) do
		left += 1
		task.spawn(function() save(plr, true); left -= 1 end)
	end
	local t0 = os.clock()
	while left > 0 and os.clock() - t0 < 25 do task.wait(0.2) end
end)
task.spawn(function()
	while true do
		task.wait(90)
		for plr in pairs(profiles) do task.spawn(save, plr, false) end
	end
end)

-- ===== requests from the menus =====
local call = Instance.new("RemoteFunction")
call.Name = "Call"
call.Parent = RP
local last: { [Player]: number } = {}

local ACT = {}
function ACT.profile(plr: Player, p: Profile)
	return { ok = true, crowns = p.crowns, job = p.job, jobDay = p.jobDay, today = today(), levels = p.levels, renown = p.renown, streak = (p.workDay or -1) >= today() - 1 and (p.streak or 0) or 0, settings = p.settings or {}, saving = plr:GetAttribute("Saving"), inv = p.inv, gear = p.gear,
		outfits = p.outfits or {}, first = p.first, last = p.last, look = p.look }
end
function ACT.setting(plr: Player, p: Profile, arg: any)
	if type(arg) ~= "table" or type(arg.k) ~= "string" or not SETTINGS[arg.k] then return { ok = false } end
	if not table.find(SETTINGS[arg.k], arg.v) then return { ok = false } end
	p.settings = p.settings or {}
	p.settings[arg.k] = arg.v
	return { ok = true }
end
-- a job can be changed at any time (the King's choice); the levels of every job are kept. The first time a player takes a job he
-- receives its outfit (doc: Catalogue des tenues, "Métier") and puts it on; he can wear it again later from the character menu.
function ACT.chooseJob(plr: Player, p: Profile, job: any)
	if type(job) ~= "string" or not JOBS.byId[job] then return { ok = false, msg = "Unknown job." } end
	if p.job == job then return { ok = true, msg = "You are already " .. JOBS.an(JOBS.byId[job].name) .. "." } end
	p.jobDay = today()
	p.job = job
	p.levels[job] = p.levels[job] or 1
	p.outfits = p.outfits or {}
	local newOutfit = Looks.OUTFIT[job] ~= nil and not p.outfits[job]
	if Looks.OUTFIT[job] then p.outfits[job] = true end
	if newOutfit and p.look then p.look.outfit = job; p.look.shirt = Looks.OUTFIT[job].shirt end
	publish(plr, p)
	task.spawn(save, plr, false)
	local r = ACT.profile(plr, p)
	r.msg = "You are now " .. JOBS.an(JOBS.byId[job].name) .. ". Your level in each job is kept." .. (newOutfit and (" You receive the " .. Looks.OUTFIT[job].name .. "'s outfit.") or "")
	return r
end
-- the first arrival: any name is taken (accents, signs, the same name as another player), only trimmed to 1 to 20 characters;
-- Roblox's filter still masks what it must, and the masked name is the one kept
local function cleanName(s: any): string?
	if type(s) ~= "string" then return nil end
	s = s:gsub("[%c]", " "):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	local n = utf8.len(s)
	if not n or n < 1 then return nil end
	if n > 20 then s = s:sub(1, utf8.offset(s, 21) - 1) end
	return s
end
function ACT.createCharacter(plr: Player, p: Profile, arg: any)
	if p.look then return { ok = false, msg = "Your character already exists. The barber and the tailor change your looks." } end
	if type(arg) ~= "table" then return { ok = false, msg = "Something went wrong." } end
	local first, last = cleanName(arg.first), cleanName(arg.last)
	if not first or not last then return { ok = false, field = "name", msg = "Write a first name and a family name." } end
	local function filtered(t: string): string
		local ok, out = pcall(function() return TextService:FilterStringAsync(t, plr.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync() end)
		return ok and out or t
	end
	first, last = filtered(first), filtered(last)
	local full = first .. " " .. last
	p.first, p.last = first, last
	p.look = Looks.clean(arg.look, p.outfits)
	publish(plr, p)
	task.spawn(save, plr, false)
	return { ok = true, msg = "Welcome to the castle, " .. full .. "." }
end
-- the character menu: names and looks change whenever the player likes (the King's choice), free
function ACT.editCharacter(plr: Player, p: Profile, arg: any)
	if not p.look then return ACT.createCharacter(plr, p, arg) end
	if type(arg) ~= "table" then return { ok = false, msg = "Something went wrong." } end
	local first, last = cleanName(arg.first), cleanName(arg.last)
	if not first or not last then return { ok = false, field = "name", msg = "Write a first name and a family name." } end
	local function filtered(t: string): string
		local ok, out = pcall(function() return TextService:FilterStringAsync(t, plr.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync() end)
		return ok and out or t
	end
	p.first, p.last = filtered(first), filtered(last)
	p.look = Looks.clean(arg.look, p.outfits)
	publish(plr, p)
	task.spawn(save, plr, false)
	local r = ACT.profile(plr, p)
	r.msg = "Your character is saved: " .. p.first .. " " .. p.last .. "."
	return r
end
-- a task at a work station: the server starts it (right job, right room, standing at the station) and pays it when the
-- client sends the result (a score from 0 to 1), refusing a finish faster than the gesture allows or long forgotten
local work: { [Player]: any } = {}
local rested: { [Player]: number } = {} -- when the last paid task ended
function ACT.startWork(plr: Player, p: Profile, arg: any)
	if not p.job then return { ok = false, msg = "Choose a job first: press J." } end
	local jb = JOBS.byId[p.job]
	local st = type(arg) == "table" and arg.station
	if typeof(st) ~= "Instance" or not stationRoom[st] then return { ok = false, msg = "That is not a work station." } end
	local here = stationRoom[st]
	if here ~= jb.key then return { ok = false, msg = "This is the " .. Castle.ROOMS[here].name .. ". Your job is done in the " .. jb.room .. "." } end
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root or ((root :: BasePart).Position - (st :: BasePart).Position).Magnitude > 16 then return { ok = false, msg = "Stand at the station." } end
	local left = math.ceil(JOBS.REST - (os.clock() - (rested[plr] or -math.huge)))
	if left > 0 then return { ok = false, msg = "Your last piece is still being finished. Next task in " .. left .. " s." } end
	local lvl = p.levels[p.job] or 1
	local id = HttpService:GenerateGUID(false)
	work[plr] = { id = id, job = p.job, t0 = os.clock() }
	return { ok = true, id = id, gesture = jb.gesture, tier = JOBS.tier(lvl), level = lvl, seed = math.random(1, 1000000000) }
end
function ACT.finishWork(plr: Player, p: Profile, arg: any)
	local w = work[plr]
	work[plr] = nil
	if not w or type(arg) ~= "table" or arg.id ~= w.id or w.job ~= p.job then return { ok = false, msg = "That task was not started here." } end
	local jb = JOBS.byId[p.job]
	local dt = os.clock() - w.t0
	local score = tonumber(arg.score)
	if not score or score ~= score then return { ok = false, msg = "That task does not count." } end
	score = math.clamp(score, 0, 1)
	if dt < (JOBS.MIN_TIME[jb.gesture] or 2) or dt > 120 then
		warn(string.format("RP work refused: %s %s in %.2f s", plr.Name, jb.gesture, dt))
		return { ok = false, msg = "That task does not count." }
	end
	if score < 0.5 then return { ok = true, success = false, gold = 0, xp = 0, msg = "Not good enough this time. Try again." } end
	local lvl = p.levels[p.job] or 1
	local T = JOBS.TIERS[JOBS.tier(lvl)]
	local base = T.gold[1] + (T.gold[2] - T.gold[1]) * ((lvl - 1) % 10) / 9
	local gold = math.max(1, math.floor(base * (0.6 + 0.4 * score) + 0.5))
	-- the first paid task of each day pays three times and keeps the daily streak (one more day if yesterday counted)
	local d, first = today(), false
	if p.workDay ~= d then
		p.streak = (p.workDay == d - 1) and (p.streak or 0) + 1 or 1
		p.workDay = d
		gold *= 3
		first = true
	end
	local xp = math.floor(T.xp * (0.6 + 0.4 * score) + 0.5)
	p.crowns = math.min(CAP, p.crowns + gold)
	p.xp[p.job] = (p.xp[p.job] or 0) + xp
	local leveled = false
	while lvl < JOBS.MAX and p.xp[p.job] >= JOBS.TIERS[JOBS.tier(lvl)].need do
		p.xp[p.job] -= JOBS.TIERS[JOBS.tier(lvl)].need
		lvl += 1
		leveled = true
	end
	if lvl >= JOBS.MAX then p.xp[p.job] = 0 end
	p.levels[p.job] = lvl
	rested[plr] = os.clock()
	plr:SetAttribute("RestUntil", workspace:GetServerTimeNow() + JOBS.REST) -- the HUD counts down to the next task
	publish(plr, p)
	return { ok = true, success = true, gold = gold, xp = xp, level = lvl, leveled = leveled,
		msg = "+" .. gold .. " crowns" .. (first and (" (first task today, x3, streak " .. p.streak .. ")") or "") .. "  ·  +" .. xp .. " XP" .. (leveled and ("  ·  " .. jb.name .. " level " .. lvl .. "!") or "") .. "  ·  next task in " .. JOBS.REST .. " s" }
end
Players.PlayerRemoving:Connect(function(plr) work[plr] = nil; rested[plr] = nil end)

-- the merchant: buy an item (one of each), standing at his counter; a new item goes on at once if its slot is free
local function nearMerchant(plr: Player): boolean
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and ((root :: BasePart).Position - Castle.MERCHANT.Position).Magnitude < 24
end
function ACT.buy(plr: Player, p: Profile, id: any)
	local it = type(id) == "string" and ITEMS.byId[id]
	if not it then return { ok = false, msg = "The merchant does not sell that." } end
	if not nearMerchant(plr) then return { ok = false, msg = "Stand at the merchant's counter." } end
	if p.inv[id] then return { ok = false, msg = "You already have the " .. it.name .. "." } end
	if p.crowns < it.price then return { ok = false, msg = "Not enough crowns: the " .. it.name .. " costs " .. it.price .. "." } end
	p.crowns -= it.price
	p.inv[id] = true
	local worn = false
	if not p.gear[it.kind] then p.gear[it.kind] = id; worn = true end
	publish(plr, p)
	task.spawn(save, plr, false)
	local r = ACT.profile(plr, p)
	r.msg = "You bought the " .. it.name .. " for " .. it.price .. " crowns." .. (worn and " You wear it now." or " Wear it from your bag (I).")
	return r
end
-- wear or take off an item you own
function ACT.equip(plr: Player, p: Profile, id: any)
	local it = type(id) == "string" and ITEMS.byId[id]
	if not it or not p.inv[id] then return { ok = false, msg = "You do not have that." } end
	local off = p.gear[it.kind] == id
	p.gear[it.kind] = (not off) and id or nil
	publish(plr, p)
	local r = ACT.profile(plr, p)
	r.msg = off and ("You took off the " .. it.name .. ".") or ("You wear the " .. it.name .. ".")
	return r
end

-- crowns for time in the castle: every few minutes, to players who moved in the last 10 minutes
task.spawn(function()
	local lastPos: { [Player]: Vector3 } = {}
	local lastMove: { [Player]: number } = {}
	local acc = 0
	while true do
		task.wait(15)
		acc += 15
		local now = os.clock()
		for plr, p in pairs(profiles) do
			local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local pos = (root :: BasePart).Position
				if not lastPos[plr] or (pos - lastPos[plr]).Magnitude > 3 then lastPos[plr] = pos; lastMove[plr] = now end
			end
		end
		if acc >= ITEMS.INCOME.every then
			acc = 0
			for plr, p in pairs(profiles) do
				if lastMove[plr] and now - lastMove[plr] < 600 then
					p.crowns = math.min(CAP, p.crowns + ITEMS.INCOME.crowns)
					plr:SetAttribute("Crowns", p.crowns)
					plr:SetAttribute("Income", ITEMS.INCOME.crowns .. "@" .. math.floor(now))
				end
			end
		end
		for plr in pairs(lastPos) do if not plr.Parent then lastPos[plr] = nil; lastMove[plr] = nil end end
	end
end)
-- factions, the throne hour's capture and its fights (RPFactions adds its requests to ACT)
Factions.init({ profile = function(plr: Player) return profiles[plr] end, publish = publish, act = ACT, world = world })

call.OnServerInvoke = function(plr: Player, action: any, arg: any)
	local now = os.clock()
	if now - (last[plr] or 0) < (action == "setting" and 0.05 or 0.25) then return { ok = false, msg = "Slow down." } end
	last[plr] = now
	local p = profiles[plr]
	if not p then return { ok = false, msg = "Your profile is still loading." } end
	local f = type(action) == "string" and ACT[action]
	if not f then return { ok = false, msg = "Unknown request." } end
	return f(plr, p, arg)
end
Players.PlayerRemoving:Connect(function(plr) last[plr] = nil; Factions.left(plr) end)

