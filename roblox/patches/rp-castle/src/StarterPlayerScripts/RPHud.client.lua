-- RPHud: the RP screen and its menus, no classes anywhere. Layout from the doc (Interface et commandes):
-- identity top left, throne clock top centre, menu buttons top right, job bottom left, item bar bottom centre, the crier above it.
-- Menus: Bag (I), Faction (F), Job (J), Map (M), Pass (P), Ranking (L), Settings, and the merchant's shop (E at his counter). Drawn with NaranxiaUI (the game's glass buttons).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TCS = game:GetService("TextChatService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local SG = game:GetService("StarterGui")
local lp = Players.LocalPlayer
local K = require(RS:WaitForChild("NaranxiaUI"))
local RP = RS:WaitForChild("RP")
local JOBS = require(RP:WaitForChild("RPJobs"))
local CASTLE = require(RP:WaitForChild("RPCastle"))
local ITEMS = require(RP:WaitForChild("RPItems"))
local call = RP:WaitForChild("Call")
local KC = K.KC
local hex = K.hex
local UH = 360

for _, t in ipairs({ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health }) do pcall(function() SG:SetCoreGuiEnabled(t, false) end) end

local function ask(action, arg)
	local ok, r = pcall(call.InvokeServer, call, action, arg)
	if ok and type(r) == "table" then return r end
	return { ok = false, msg = "The castle did not answer. Try again." }
end

local profile = { crowns = 0, levels = {}, settings = {} }
local function refreshProfile()
	local r = ask("profile")
	if r.ok then profile = r end
	return profile
end

-- ===== the screen =====
local gui = Instance.new("ScreenGui")
gui.Name = "RPHud"; gui.ResetOnSpawn = false; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.DisplayOrder = 5
gui.Parent = lp:WaitForChild("PlayerGui")
local root = K.root(gui)
-- nothing of the HUD while the character is being created (RPCreator)
local function vis() gui.Enabled = lp:GetAttribute("Creating") ~= true end
lp:GetAttributeChangedSignal("Creating"):Connect(vis)
vis()
local layer

local openMenu -- set below
local MENUS = { { id = "bag", label = "Bag", key = "I" }, { id = "faction", label = "Faction", key = "F" }, { id = "job", label = "Job", key = "J" },
	{ id = "map", label = "Map", key = "M" }, { id = "pass", label = "Pass", key = "P" }, { id = "ranking", label = "Ranking", key = "L" },
	{ id = "settings", label = "Settings" } }

local function jobName() local j = JOBS.byId[lp:GetAttribute("Job") or ""] return j and j.name end
local clockLabel, clockSub
local jobHint, jobXp -- the job panel's last line: XP, then where to work or how long until the next task
local function hint()
	if not (jobHint and jobHint.Parent) then return end
	local jb = JOBS.byId[lp:GetAttribute("Job") or ""]
	local left = math.ceil((lp:GetAttribute("RestUntil") or 0) - workspace:GetServerTimeNow())
	jobHint.Text = jobXp .. "  ·  " .. (left > 0 and ("next task in " .. left .. " s") or ((jb and jb.room or "a station") .. ": E"))
end
local crierText = nil
local function draw()
	if layer then layer:Destroy() end
	layer = K.box(root, 0, 0, 0, 0)
	local UW = K.UW(root)
	-- identity
	K.panFrame(layer, 8, 8, 172, 46)
	local rpn = lp:GetAttribute("RPName")
	K.px(layer, (rpn and rpn ~= "") and rpn or lp.DisplayName, 16, 18, 9, KC.gold, { max = 156 })
	local fac = lp:GetAttribute("Faction"); fac = (fac and fac ~= "") and fac or "No faction"
	local j = jobName()
	K.T(layer, fac .. "  ·  " .. (j and (j .. "  Lv " .. (lp:GetAttribute("JobLevel") or 1)) or "No job"), 16, 30, 0.78, KC.txt, { w = 156, trunc = true })
	K.T(layer, (lp:GetAttribute("Crowns") or 0) .. " crowns", 16, 41, 0.78, hex("f0cd73"), { w = 156 })
	-- throne clock
	K.panFrame(layer, UW / 2 - 82, 8, 164, 32)
	K.px(layer, "THRONE HOUR", UW / 2, 16, 7, KC.dim, { al = "center", max = 150, sh = false })
	clockLabel = K.T(layer, "", UW / 2, 28, 0.95, KC.txt, { al = "center", w = 156 })
	clockSub = K.T(layer, lp:GetAttribute("Room") or "", UW / 2, 47, 0.72, KC.txt, { al = "center", w = 200 })
	clockSub.TextStrokeTransparency = 0.3 -- readable over bright walls
	-- menu buttons
	for i, m in ipairs(MENUS) do
		K.bevelBtn(layer, UW - 94, 8 + (i - 1) * 21, 86, 18, m.label, "dark", function() openMenu(m.id) end, { sc = 0.85, key = m.key })
	end
	-- job
	K.panFrame(layer, 8, UH - 52, 172, 44)
	K.px(layer, "JOB", 16, UH - 43, 7, KC.dim, { sh = false })
	if j then
		K.T(layer, j .. "  ·  level " .. (lp:GetAttribute("JobLevel") or 1), 16, UH - 33, 0.82, KC.txt, { w = 156 })
		local xp, nx = lp:GetAttribute("JobXP") or 0, lp:GetAttribute("JobXPNext") or 0
		jobXp = nx > 0 and (xp .. " / " .. nx .. " XP") or "Top level"
		jobHint = K.T(layer, "", 16, UH - 22, 0.68, KC.dim, { w = 156, trunc = true })
		hint()
	else
		K.T(layer, "No job yet", 16, UH - 33, 0.82, KC.txt, { w = 156 })
		K.T(layer, "Press J to choose one", 16, UH - 22, 0.68, KC.gold, { w = 156 })
	end
	-- item bar: what you wear (weapon, shield, armour, from the attribute Gear); drawing a weapon comes with the throne update
	local ok, gear = pcall(HttpService.JSONDecode, HttpService, lp:GetAttribute("Gear") or "{}")
	if not ok or type(gear) ~= "table" then gear = {} end
	for i, slot in ipairs(ITEMS.SLOTS) do
		local x = UW / 2 - 52 + (i - 1) * 36
		local it = ITEMS.byId[gear[slot] or ""]
		K.panFrame(layer, x, UH - 40, 32, 32)
		K.keyChip(layer, x + 2, UH - 38, tostring(i))
		K.T(layer, it and it.name or "Empty", x + 16, UH - 22, 0.62, it and KC.txt or KC.dim, { al = "center", w = 30, fit = true })
	end
	if crierText then K.tipBanner(layer, UW, UH - 64, 8, crierText) end
end
local crierId = 0
local function crier(text, secs)
	crierId += 1
	local my = crierId
	crierText = text
	draw()
	task.delay(secs or 6, function() if crierId == my then crierText = nil; draw() end end)
end
root:GetAttributeChangedSignal("UW"):Connect(draw)
for _, a in ipairs({ "Crowns", "Job", "JobLevel", "JobXP", "Faction", "Room", "RPName", "Gear" }) do lp:GetAttributeChangedSignal(a):Connect(draw) end
draw()
-- a newcomer without a job hears what to do first (after the character creator, if it is open)
local function welcome()
	task.delay(3, function()
		if not jobName() and lp:GetAttribute("Creating") ~= true then crier("Welcome! Press J to choose a job, then E at a station in its room.", 12) end
	end)
end
lp:GetAttributeChangedSignal("Creating"):Connect(function() if lp:GetAttribute("Creating") ~= true then welcome() end end)
welcome()

-- the clock: the throne hour is the first 10 minutes of every hour (decision 2), on the server's clock
local wasOpen
task.spawn(function()
	while true do
		local t = workspace:GetServerTimeNow() % 3600
		local open = t < 600
		local left = open and (600 - t) or (3600 - t)
		local txt = string.format("%s %02d:%02d", open and "Open  ·" or "Opens in", math.floor(left / 60), math.floor(left % 60))
		if clockLabel and clockLabel.Parent then clockLabel.Text = txt; clockLabel.TextColor3 = open and hex("ffd86b") or KC.txt end
		if wasOpen ~= nil and open ~= wasOpen then
			crier(open and "The throne hour begins! The capture itself comes with the throne update." or "The throne hour is over. The next one starts at the full hour.", 8)
		end
		if not open and math.floor(left) == 300 then crier("The bell rings three times: the throne hour starts in 5 minutes.", 8) end
		wasOpen = open
		hint()
		task.wait(1)
	end
end)

-- ===== settings (kept in the profile) =====
local function applySetting(k, v)
	if k == "ui" then lp:SetAttribute("P_ui", v)
	elseif k == "bubble" then local b = TCS:FindFirstChildOfClass("BubbleChatConfiguration") if b then b.TextSize = v end
	elseif k == "particles" then
		lp:SetAttribute("P_particles", v)
		local c = workspace:FindFirstChild("Castle")
		if c then for _, d in ipairs(c:GetDescendants()) do if d:IsA("ParticleEmitter") or d:IsA("Beam") then d.Enabled = v end end end
	elseif k == "glare" then for _, e in ipairs(Lighting:GetChildren()) do if e:IsA("BloomEffect") or e:IsA("SunRaysEffect") then e.Enabled = v end end
	elseif k == "music" or k == "ambience" then lp:SetAttribute("P_" .. k, v) -- RPAmbience sets its sound groups from these
	end
end
local DEFAULTS = { ui = 1, bubble = 16, particles = true, glare = true, music = 1, ambience = 1 }
local function setting(k) local v = profile.settings and profile.settings[k] if v == nil then return DEFAULTS[k] end return v end

-- ===== menus =====
local mgui = Instance.new("ScreenGui")
mgui.Name = "RPMenu"; mgui.ResetOnSpawn = false; mgui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; mgui.DisplayOrder = 20
mgui.IgnoreGuiInset = true -- the menus cover the whole screen; their frame starts under Roblox's own buttons (see topInset)
mgui.Parent = lp.PlayerGui
local mroot = K.root(mgui)
local current, status = nil, ""
local pendingJob = nil

local function closeMenu() current = nil; pendingJob = nil; for _, c in ipairs(mroot:GetChildren()) do if not c:IsA("UIScale") then c:Destroy() end end end

-- a scrolling list inside the content box; rows are laid in its own design units
local function list(p, c, rows)
	local sf = Instance.new("ScrollingFrame")
	sf.Position = K.U2(c.x, c.y); sf.Size = K.U2(c.w + 6, c.h)
	sf.BackgroundTransparency = 1; sf.BorderSizePixel = 0; sf.ScrollBarThickness = 4; sf.ScrollBarImageColor3 = KC.goldD
	sf.CanvasSize = K.U2(0, rows); sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.Parent = p
	return sf
end

local BUILD = {}
-- the bag: what you own; click an item to wear it or take it off (one weapon, one shield, one armour)
function BUILD.bag(p, c)
	K.section(p, c.x, c.y, c.w, "Weapons, shields and armour")
	local inv, gear = profile.inv or {}, profile.gear or {}
	local owned = {}
	for _, it in ipairs(ITEMS.LIST) do if inv[it.id] then owned[#owned + 1] = it end end
	if #owned == 0 then
		K.para(p, "Nothing yet. The merchant in the Grand Hall sells weapons, shields and armour.", c.x, c.y + 18, c.w, 24, 0.8, KC.dim)
	end
	local sf = list(p, { x = c.x, y = c.y + 18, w = c.w, h = 104 }, #owned * 25)
	for i, it in ipairs(owned) do
		local on = gear[it.kind] == it.id
		K.kitRow(sf, 0, (i - 1) * 25, c.w - 4, 22, { label = it.name, value = on and "Worn  ·  click to take off" or "Click to wear", on = on, fn = function()
			local r = ask("equip", it.id)
			status = r.msg or ""
			if r.ok and r.crowns then profile = r end
			openMenu("bag", true)
		end })
	end
	K.section(p, c.x, c.y + 128, c.w, "Outfits")
	K.para(p, "Saved outfits come with the character update: the barber and the tailor dress you, you keep up to five looks.", c.x, c.y + 146, c.w, 24, 0.8, KC.dim)
	K.section(p, c.x, c.y + 176, c.w, "Decor")
	K.para(p, "Decor to place in your room arrives with the castle update.", c.x, c.y + 194, c.w, 14, 0.8, KC.dim)
end
function BUILD.faction(p, c)
	local fac = lp:GetAttribute("Faction")
	K.kitRow(p, c.x, c.y, c.w, 22, { label = "Your faction", value = (fac and fac ~= "") and fac or "None" })
	K.section(p, c.x, c.y + 32, c.w, "Found a faction")
	K.para(p, "Pick a name, a tag of 2 to 4 letters, two colours and a banner pattern. Your faction invents its own ranks and has no member limit. Founding costs 400 crowns, about an hour of play.", c.x, c.y + 50, c.w, 40, 0.8, KC.txt)
	K.bevelBtn(p, c.x, c.y + 82, 170, 22, "Found a faction  ·  400 crowns", "gold", function()
		local r = ask("foundFaction")
		status = r.msg or ""
		openMenu("faction", true)
	end, { sc = 0.85 })
	K.section(p, c.x, c.y + 116, c.w, "Join a faction")
	K.para(p, "No faction is open yet. Founding opens soon: the faction board will stand in the Grand Hall.", c.x, c.y + 134, c.w, 26, 0.8, KC.dim)
end
function BUILD.job(p, c)
	local cur = profile.job
	local canChange = (not cur) or profile.jobDay ~= profile.today
	K.T(p, cur and (canChange and "You can change your job today." or "You changed job today: next change tomorrow.") or "Choose your first job: it is free.", c.x, c.y + 4, 0.8, canChange and KC.gold or KC.dim, { w = c.w })
	local box = { x = c.x, y = c.y + 14, w = c.w, h = c.h - 14 }
	local sf = list(p, box, #JOBS.list * 25)
	for i, jb in ipairs(JOBS.list) do
		local lvl = profile.levels and profile.levels[jb.id]
		local value = jb.room .. (lvl and ("  ·  Lv " .. lvl) or "")
		if pendingJob == jb.id then value = "Click again to confirm" end
		K.kitRow(sf, 0, (i - 1) * 25, c.w - 4, 22, { label = jb.name, value = value, on = cur == jb.id, fn = function()
			if cur == jb.id then return end
			if pendingJob ~= jb.id then pendingJob = jb.id; status = jb.name .. ": " .. jb.game .. ". Makes " .. string.lower(jb.makes) .. "."; openMenu("job", true) return end
			pendingJob = nil
			local r = ask("chooseJob", jb.id)
			status = r.msg or ""
			if r.ok and r.crowns then
				profile = r
				local way = table.concat(CASTLE.route(jb.key), " > ")
				crier("Your workshop, the " .. jb.room .. ": Grand Hall" .. (way ~= "" and (" > " .. way) or "") .. ".", 10) -- the way to it
			end
			openMenu("job", true)
		end })
	end
end
-- the castle map: every quarter round the Grand Hall, its rooms, and the passages from the hall to each room
function BUILD.map(p, c)
	local here = lp:GetAttribute("RoomKey") or ""
	local hereName = lp:GetAttribute("Room") or ""
	local myQ = lp:GetAttribute("Level") or 1
	K.T(p, (hereName ~= "" and ("You are in the " .. hereName .. ".  ") or "") .. "Every passage starts at the Grand Hall.", c.x, c.y + 4, 0.8, KC.gold, { w = c.w })
	local n = 0
	for _, lv in ipairs(CASTLE.LEVELS) do if #lv.rooms > 0 then n += 1 + #lv.rooms end end
	local sf = list(p, { x = c.x, y = c.y + 14, w = c.w, h = c.h - 14 }, n * 23 + 10)
	local y = 0
	local myJobRoom, yHere
	for _, jb in ipairs(JOBS.list) do if jb.id == profile.job then myJobRoom = jb.room end end
	for li, lv in ipairs(CASTLE.LEVELS) do
		if #lv.rooms > 0 then
			if li == myQ then yHere = y end
			K.section(sf, 0, y, c.w - 4, lv.name .. "  ·  " .. lv.dir); y += 20
			for _, room in ipairs(lv.rooms) do
				local route = CASTLE.route(room.key)
				local value = (room.key == here) and "You are here" or table.concat(route, " > ")
				if room.name == myJobRoom then value = value .. "  ·  your job" end
				K.kitRow(sf, 0, y, c.w - 4, 20, { label = room.name, value = value, on = room.key == here })
				y += 23
			end
		end
	end
	if yHere then sf.CanvasPosition = Vector2.new(0, K.U2(0, yHere).Y.Offset) end
end
-- the merchant: everything he sells, its price; click once to see it, again to buy
local pendingBuy = nil
function BUILD.shop(p, c)
	K.T(p, (lp:GetAttribute("Crowns") or 0) .. " crowns in your purse.  One of each item; new gear is worn at once if its place is free.", c.x, c.y + 4, 0.8, KC.gold, { w = c.w })
	local sf = list(p, { x = c.x, y = c.y + 14, w = c.w, h = c.h - 14 }, #ITEMS.LIST * 25 + 40)
	local y, last = 0, nil
	local HEAD = { weapon = "Weapons", shield = "Shields", armour = "Armour" }
	for _, it in ipairs(ITEMS.LIST) do
		if it.kind ~= last then
			if last then y += 6 end
			K.section(sf, 0, y, c.w - 4, HEAD[it.kind]); y += 20
			last = it.kind
		end
		local own = profile.inv and profile.inv[it.id]
		local value = own and "Owned" or (it.price .. " crowns")
		if pendingBuy == it.id then value = "Click again to buy" end
		K.kitRow(sf, 0, y, c.w - 4, 22, { label = it.name, value = value, on = own, dis = (not own) and (lp:GetAttribute("Crowns") or 0) < it.price, fn = function()
			if own then status = it.name .. ": " .. it.text .. " You own it: wear it from your bag (I)."; openMenu("shop", true) return end
			if pendingBuy ~= it.id then pendingBuy = it.id; status = it.name .. ": " .. it.text; openMenu("shop", true) return end
			pendingBuy = nil
			local r = ask("buy", it.id)
			status = r.msg or ""
			if r.ok and r.crowns then profile = r end
			openMenu("shop", true)
		end })
		y += 25
	end
end
function BUILD.pass(p, c)
	K.section(p, c.x, c.y, c.w, "Season 1")
	K.kitRow(p, c.x, c.y + 18, c.w, 22, { label = "Pass tier", value = "0 / 50" })
	K.bar(p, c.x, c.y + 46, c.w, 6, 0, hex("e9b93c"))
	K.kitRow(p, c.x, c.y + 60, c.w, 22, { label = "Renown", value = "Level " .. (profile.renown or 0) })
	K.kitRow(p, c.x, c.y + 86, c.w, 22, { label = "Daily streak", value = (profile.streak or 0) .. " days  ·  first task of the day pays x3" })
	K.para(p, "Titles, cosmetics, decor and crowns come with the launch. Nothing here ever gives an edge in the throne capture.", c.x, c.y + 116, c.w, 28, 0.8, KC.dim)
end
function BUILD.ranking(p, c)
	K.section(p, c.x, c.y, c.w, "Hours of reign  ·  Season 1")
	for i = 1, 3 do K.kitRow(p, c.x, c.y + 18 + (i - 1) * 25, c.w, 22, { label = "#" .. i, value = "-", dis = true }) end
	K.para(p, "No faction has reigned yet. Each throne hour won adds one hour of reign; the first faction at the end of the season hangs its banner in the Trophy Room for good.", c.x, c.y + 98, c.w, 40, 0.8, KC.dim)
	-- the craftsmen in this castle now, highest job level first
	K.section(p, c.x, c.y + 146, c.w, "Craftsmen in this castle")
	local rows = {}
	for _, pl in ipairs(Players:GetPlayers()) do
		local jb = JOBS.byId[pl:GetAttribute("Job") or ""]
		if jb then rows[#rows + 1] = { n = pl:GetAttribute("RPName") or pl.DisplayName, j = jb.name, l = pl:GetAttribute("JobLevel") or 1 } end
	end
	table.sort(rows, function(a, b) if a.l ~= b.l then return a.l > b.l end return a.n < b.n end)
	local sf = list(p, { x = c.x, y = c.y + 164, w = c.w, h = math.max(50, c.h - 164) }, #rows * 25)
	for i, r in ipairs(rows) do K.kitRow(sf, 0, (i - 1) * 25, c.w - 4, 22, { label = "#" .. i .. "  " .. r.n, value = r.j .. "  ·  level " .. r.l }) end
	if #rows == 0 then K.para(p, "Nobody has chosen a job yet.", c.x, c.y + 164, c.w, 14, 0.8, KC.dim) end
end
function BUILD.settings(p, c)
	local function row(y, label, k, opts)
		local o = {}
		for _, q in ipairs(opts) do
			o[#o + 1] = { q[1], setting(k) == q[2], function()
				profile.settings = profile.settings or {}
				profile.settings[k] = q[2]
				applySetting(k, q[2])
				task.spawn(ask, "setting", { k = k, v = q[2] })
				openMenu("settings", true)
			end }
		end
		K.kitRow(p, c.x, y, c.w, 22, { label = label, opts = o })
	end
	row(c.y, "Interface size", "ui", { { "Small", 0.8 }, { "Normal", 1 }, { "Large", 1.25 } })
	row(c.y + 26, "Bubble text", "bubble", { { "Small", 14 }, { "Normal", 16 }, { "Large", 20 } })
	row(c.y + 52, "Particles", "particles", { { "On", true }, { "Off", false } })
	row(c.y + 78, "Glare", "glare", { { "On", true }, { "Off", false } })
	row(c.y + 104, "Music", "music", { { "Off", 0 }, { "Low", 0.5 }, { "Normal", 1 } })
	row(c.y + 130, "Ambience", "ambience", { { "Off", 0 }, { "Low", 0.5 }, { "Normal", 1 } })
	K.para(p, "Keys: I bag, F faction, J job, M map, P pass, L ranking, Shift to run, E to use.", c.x, c.y + 164, c.w, 20, 0.78, KC.dim)
	if profile.saving == false then K.T(p, "Settings are kept for this visit only (saving is off on this server).", c.x, c.y + 190, 0.72, hex("e0a060"), { w = c.w }) end
end
local TITLES = { shop = "Merchant", bag = "Bag", faction = "Faction", job = "Job", map = "Castle Map", pass = "Pass and Renown", ranking = "Ranking", settings = "Settings" }

-- the height of Roblox's top bar, in the menu's design units
local GuiService = game:GetService("GuiService")
local function topInset()
	local ins = GuiService:GetGuiInset()
	local sc = mroot:FindFirstChildOfClass("UIScale")
	local z = K.U2(1, 0).X.Offset
	return math.ceil(ins.Y / ((sc and sc.Scale) or 1) / z)
end
openMenu = function(id, keep)
	if current == id and not keep then closeMenu() return end
	if not keep then
		status = ""; pendingJob = nil
		-- the profile may have changed (a purchase, a task): fetch it and redraw the open menu
		task.spawn(function() refreshProfile(); if current == id then openMenu(id, true) end end)
	end
	current = id
	for _, ch in ipairs(mroot:GetChildren()) do if not ch:IsA("UIScale") then ch:Destroy() end end
	local UW = K.UW(mroot)
	-- the backdrop fills the whole screen, Roblox's buttons (menu, chat, voice) included; the frame and its content start below them
	local top = topInset()
	local strip = Instance.new("Frame")
	strip.BorderSizePixel = 0; strip.BackgroundColor3 = KC.bg; strip.Size = K.U2(UW, top + 1); strip.Parent = mroot
	local holder = Instance.new("Frame")
	holder.BackgroundTransparency = 1; holder.BorderSizePixel = 0; holder.Position = K.U2(0, top); holder.Size = K.U2(UW, UH - top); holder.Parent = mroot
	local c, f = K.screen(holder, UW, UH - top, { title = TITLES[id], close = closeMenu, maxW = 440, ver = "Alpha" })
	-- the status line always keeps its place, so a click never lands on a row that moved
	K.T(f, status, c.x, c.y + 4, 0.8, hex("ffd86b"), { w = c.w })
	c = { x = c.x, y = c.y + 16, w = c.w, h = c.h - 16 }
	BUILD[id](f, c)
	if not keep then K.slideIn(f) end
end

-- the merchant's counter (prompt E) opens his shop
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
	if who == lp and prompt.Parent and prompt.Parent:GetAttribute("Merchant") then pendingBuy = nil; openMenu("shop") end
end)
-- crowns for time in the castle: the crier says so
lp:GetAttributeChangedSignal("Income"):Connect(function()
	local v = tostring(lp:GetAttribute("Income") or ""):match("^(%d+)@")
	if v then crier("+" .. v .. " crowns for your time in the castle.", 5) end
end)
local KEYS = { [Enum.KeyCode.I] = "bag", [Enum.KeyCode.F] = "faction", [Enum.KeyCode.J] = "job", [Enum.KeyCode.M] = "map", [Enum.KeyCode.P] = "pass", [Enum.KeyCode.L] = "ranking" }
UIS.InputBegan:Connect(function(io, done)
	if done or UIS:GetFocusedTextBox() or lp:GetAttribute("Creating") then return end
	if KEYS[io.KeyCode] then openMenu(KEYS[io.KeyCode])
	elseif io.KeyCode == Enum.KeyCode.Backspace and current then closeMenu()
	elseif io.KeyCode == Enum.KeyCode.LeftShift and not lp:GetAttribute("Working") then
		local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = 24 end
	end
end)
UIS.InputEnded:Connect(function(io)
	if io.KeyCode == Enum.KeyCode.LeftShift and not lp:GetAttribute("Working") then
		local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = 16 end
	end
end)

-- first contact: load the profile, apply its settings, greet
task.spawn(function()
	for _ = 1, 20 do if lp:GetAttribute("Crowns") ~= nil then break end task.wait(0.5) end
	refreshProfile()
	for k in pairs(DEFAULTS) do applySetting(k, setting(k)) end
	-- a new player first creates a character (RPCreator): greet him once he walks in
	for _ = 1, 20 do if lp:GetAttribute("NeedsLook") ~= nil then break end task.wait(0.25) end
	task.wait(0.5)
	while lp:GetAttribute("Creating") == true or lp:GetAttribute("NeedsLook") == true do task.wait(0.5) end
	task.wait(1)
	local rpn = lp:GetAttribute("RPName")
	crier("Welcome to the castle of Naranxia, " .. ((rpn and rpn ~= "") and rpn or lp.DisplayName) .. "!", 7)
	if not lp:GetAttribute("Job") or lp:GetAttribute("Job") == "" then task.wait(8); crier("Press J to choose your job.", 7) end
end)


