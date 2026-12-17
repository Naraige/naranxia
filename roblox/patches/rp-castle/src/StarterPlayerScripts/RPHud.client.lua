-- RPHud: the RP screen and its menus, no classes anywhere. Layout from the doc (Interface et commandes):
-- identity top left, throne clock top centre, menu buttons top right, job bottom left, item bar bottom centre, the crier above it.
-- Menus: Character (C: names, face, hair and clothes, at any time, in RPCreator), Bag (I), Faction (F), Job (J), Map (M), Pass (P),
-- Ranking (L), Settings, and the merchant's shop (E at his counter). Drawn with NaranxiaUI (the game's glass buttons).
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
local Looks = require(RP:WaitForChild("RPLooks"))
local RPChar = require(RP:WaitForChild("RPChar"))
local W3 = require(RP:WaitForChild("RPWeapons"))
local ROOMS = require(RP:WaitForChild("RPRooms"))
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
local MENUS = { { id = "character", label = "Character", key = "C" }, { id = "bag", label = "Bag", key = "I" }, { id = "faction", label = "Faction", key = "F" }, { id = "job", label = "Job", key = "J" },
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
			if open then crier("The throne hour begins! Factions, take the circle before the throne.", 8) end -- its end is told by the server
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
	K.para(p, "Change your clothes, face, hair and names at any time with the Character menu (C). Each job you take gives its outfit.", c.x, c.y + 146, c.w, 24, 0.8, KC.dim)
	K.section(p, c.x, c.y + 176, c.w, "Decor")
	K.para(p, "Decor to place in your room arrives with the castle update.", c.x, c.y + 194, c.w, 14, 0.8, KC.dim)
end
-- factions: found one (name, tag, two colours, a banner pattern), answer an invitation, or, inside one, see the members; the
-- leader invites the players here without a faction and removes members; anyone may leave (data from RPFactions)
local fdata = nil
local draft = { name = "", tag = "", c1 = "2a4aa8", c2 = "e2b43c", pat = "chevron" }
local pendingKick, pendingLeave = nil, false
local function board() task.wait(0.3); return ask("factions") end -- the server takes one request every quarter second
local function field(p, x, y, w, h, text, hint, max, onChange)
	local tb = Instance.new("TextBox")
	tb.Position = K.U2(x, y); tb.Size = K.U2(w, h)
	tb.BackgroundColor3 = hex("1b1712"); tb.BorderSizePixel = 0
	tb.Text = text; tb.PlaceholderText = hint; tb.ClearTextOnFocus = false
	tb.TextColor3 = KC.txt; tb.PlaceholderColor3 = KC.dim
	local ts, f = K.fontPx(0.85)
	tb.TextSize, tb.FontFace = ts, f
	tb.TextXAlignment = Enum.TextXAlignment.Left
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 6); pad.Parent = tb
	local st = Instance.new("UIStroke"); st.Color = KC.goldD; st.Thickness = 1; st.Parent = tb
	tb:GetPropertyChangedSignal("Text"):Connect(function()
		if #tb.Text > max then tb.Text = tb.Text:sub(1, max) end
		onChange(tb.Text)
	end)
	tb.Parent = p
	return tb
end
local function swatches(p, x, y, chosen, palette, pick)
	for i, hx6 in ipairs(palette) do
		local b = Instance.new("TextButton")
		b.Position = K.U2(x + (i - 1) * 22, y); b.Size = K.U2(18, 18)
		b.BackgroundColor3 = hex(hx6); b.BorderSizePixel = 0; b.Text = ""; b.AutoButtonColor = false
		local st = Instance.new("UIStroke"); st.Thickness = hx6 == chosen and 3 or 1; st.Color = hx6 == chosen and hex("ffd86b") or hex("000000"); st.Parent = b
		b.Activated:Connect(function() pick(hx6) end)
		b.Parent = p
	end
end
-- the faction as it will look: a member in his armour (chainmail if he has none) with the faction's tabard, the plume of his
-- helmet and the cape in its colours, its shield and its banner, turning in a little window (rebuilt when a choice changes)
local previewSpin
local function factionPreview(p, x, y, w, h, c1, c2, pat)
	local vp = Instance.new("ViewportFrame")
	vp.Position = K.U2(x, y); vp.Size = K.U2(w, h)
	vp.BackgroundColor3 = hex("1b1712"); vp.BackgroundTransparency = 0; vp.BorderSizePixel = 0
	vp.Ambient = Color3.fromRGB(170, 160, 150); vp.LightColor = Color3.fromRGB(255, 240, 220); vp.LightDirection = Vector3.new(-0.4, -1, 0.6)
	local st = Instance.new("UIStroke"); st.Color = KC.goldD; st.Thickness = 1; st.Parent = vp
	vp.Parent = p
	local world = Instance.new("WorldModel"); world.Parent = vp
	local fc = { c1 = c1, c2 = c2, pat = pat }
	local okL, look = pcall(HttpService.JSONDecode, HttpService, lp:GetAttribute("Look") or "")
	look = (okL and Looks.clean(look, true)) or Looks.default()
	local ok, gear = pcall(HttpService.JSONDecode, HttpService, lp:GetAttribute("Gear") or "{}")
	local arm = ok and type(gear) == "table" and ITEMS.byId[gear.armour or ""] or nil
	if not (arm and arm.kind == "armour") then arm = ITEMS.byId.chain end
	local figure = Instance.new("Model"); figure.Name = "Figure"; figure.Parent = world
	pcall(function() RPChar.build(figure, CFrame.new(), Looks.toChar(look, { armour = arm, fc = fc })) end)
	local H1, H2 = W3.HERALD, ROOMS.HERALD
	W3.HERALD, ROOMS.HERALD = nil, nil
	pcall(function()
		local sh = W3.shield(world, CFrame.new(-2.4, 0.9, 0) * CFrame.Angles(0, -0.25, 0), "heater", hex(c1), hex(c2), pat)
		sh:ScaleTo(0.85)
		local F = ROOMS.frame(world, CFrame.new(-4.2, 0.2, 0.6) * CFrame.Angles(0, -0.2, 0), 0, 0, 0)
		ROOMS.banner(F, 0, 0, 0, hex(c1), hex(c2), pat, 0.7)
	end)
	W3.HERALD, ROOMS.HERALD = H1, H2
	local cam = Instance.new("Camera")
	cam.FieldOfView = 34
	cam.CFrame = CFrame.lookAt(Vector3.new(-1.4, 3.4, -11), Vector3.new(-1.4, 2.6, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- the figure turns slowly so the tabard, the cape and the plume show
	if previewSpin then previewSpin:Disconnect() end
	local turn = 0
	previewSpin = game:GetService("RunService").RenderStepped:Connect(function(dt)
		if not figure.Parent or not vp.Parent then previewSpin:Disconnect(); previewSpin = nil return end
		turn += dt * 0.6
		figure:PivotTo(CFrame.new(0.9, 0, 0) * CFrame.Angles(0, math.pi + math.sin(turn) * 0.9, 0))
	end)
	return vp
end
local function factionList(sf, y, w)
	K.section(sf, 0, y, w, "Factions of the castle"); y += 20
	if #fdata.all == 0 then K.para(sf, "None yet: be the first to found one.", 0, y, w, 14, 0.8, KC.dim); return y + 18 end
	for _, f in ipairs(fdata.all) do
		K.kitRow(sf, 0, y, w, 22, { label = "[" .. f.tag .. "]  " .. f.name, value = (f.reign and "Holds the throne  ·  " or "") .. f.n .. " members  ·  " .. f.hours .. " h of reign", on = f.reign })
		y += 25
	end
	return y
end
function BUILD.faction(p, c)
	if not fdata or not fdata.ok then K.para(p, "Reading the faction board...", c.x, c.y + 4, c.w, 14, 0.8, KC.dim) return end
	local w = c.w - 4
	local sf = list(p, c, 900)
	local y = 0
	local function redo(r) status = r.msg or ""; fdata = board(); openMenu("faction", true) end
	local mine = fdata.mine
	if mine then
		K.kitRow(sf, 0, y, w, 22, { label = "[" .. mine.tag .. "]  " .. mine.name, value = mine.reign and "Holds the throne" or (mine.hours .. " h of reign"), on = true }); y += 30
		K.section(sf, 0, y, w, "Members"); y += 20
		for _, m in ipairs(mine.members) do
			local val = m.leader and "Leader" or (m.online and "In the castle" or "Away")
			if mine.leader and not m.leader then val = pendingKick == m.uid and "Click again to remove" or (val .. "  ·  click to remove") end
			K.kitRow(sf, 0, y, w, 22, { label = m.name, value = val, on = m.leader, fn = (mine.leader and not m.leader) and function()
				if pendingKick ~= m.uid then pendingKick = m.uid; openMenu("faction", true) return end
				pendingKick = nil
				redo(ask("kick", m.uid))
			end or nil })
			y += 25
		end
		if mine.leader then
			y += 6
			K.section(sf, 0, y, w, "Invite players in the castle"); y += 20
			if #fdata.present == 0 then K.para(sf, "Everyone here already has a faction.", 0, y, w, 14, 0.8, KC.dim); y += 18 end
			for _, o in ipairs(fdata.present) do
				K.kitRow(sf, 0, y, w, 22, { label = o.name, value = "Click to invite", fn = function() redo(ask("invite", o.uid)) end })
				y += 25
			end
		end
		y += 6
		K.bevelBtn(sf, 0, y, 170, 20, pendingLeave and "Click again to leave" or "Leave the faction", "dark", function()
			if not pendingLeave then pendingLeave = true; openMenu("faction", true) return end
			pendingLeave = false
			redo(ask("leaveFaction"))
		end, { sc = 0.8 })
		y += 30
	else
		if #fdata.invites > 0 then
			K.section(sf, 0, y, w, "Invitations"); y += 20
			for _, inv in ipairs(fdata.invites) do
				K.kitRow(sf, 0, y, w, 22, { label = "[" .. inv.tag .. "]  " .. inv.name, value = "Click to join", fn = function() redo(ask("accept", inv.id)) end })
				y += 25
			end
			y += 6
		end
		K.section(sf, 0, y, w, "Found a faction  ·  " .. fdata.cost .. " crowns"); y += 20
		K.para(sf, "A name, a tag of 2 to 4 letters, two colours and a banner pattern. Your faction invents its own ranks; no member limit.", 0, y, w, 24, 0.8, KC.txt); y += 28
		field(sf, 0, y, 200, 18, draft.name, "Name (3 to 24 letters)", 24, function(t) draft.name = t end)
		field(sf, 208, y, 70, 18, draft.tag, "TAG", 4, function(t) draft.tag = t:upper() end); y += 26
		K.T(sf, "Main colour", 0, y + 9, 0.8, KC.dim, { w = 90 })
		swatches(sf, 90, y, draft.c1, fdata.palette, function(h) draft.c1 = h; openMenu("faction", true) end); y += 24
		K.T(sf, "Second colour", 0, y + 9, 0.8, KC.dim, { w = 90 })
		swatches(sf, 90, y, draft.c2, fdata.palette, function(h) draft.c2 = h; openMenu("faction", true) end); y += 24
		K.T(sf, "Banner pattern", 0, y + 9, 0.8, KC.dim, { w = 90 })
		for i, pat in ipairs(fdata.patterns) do
			K.bevelBtn(sf, 90 + (i - 1) * 50, y, 46, 18, pat, draft.pat == pat and "gold" or "dark", function() draft.pat = pat; openMenu("faction", true) end, { sc = 0.7 })
		end
		y += 26
		K.T(sf, "Preview", 0, y + 4, 0.8, KC.dim, { w = 90 })
		factionPreview(sf, 90, y, math.min(w - 90, 300), 120, draft.c1, draft.c2, draft.pat)
		K.para(sf, (draft.tag ~= "" and ("[" .. draft.tag .. "] ") or "") .. (draft.name ~= "" and draft.name or "Your faction") .. ": your members wear its tabard over their armour, its colours on the plume and the cape, its shield and its banner.", 0, y + 18, 86, 100, 0.66, KC.dim)
		y += 128
		K.bevelBtn(sf, 0, y, 200, 22, "Found it  ·  " .. fdata.cost .. " crowns", "gold", function() redo(ask("found", draft)) end, { sc = 0.85 })
		y += 32
		K.para(sf, "Without a faction you play as usual, but you take no part in the throne hour.", 0, y, w, 14, 0.8, KC.dim); y += 20
	end
	y += 6
	y = factionList(sf, y, w)
	sf.CanvasSize = K.U2(0, y + 10)
end
function BUILD.job(p, c)
	local cur = profile.job
	K.T(p, cur and "Change your job at any time: your level in each job is kept." or "Choose your first job: it is free, and gives its outfit.", c.x, c.y + 4, 0.8, KC.gold, { w = c.w })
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
		if pendingBuy == it.id then value = "Click again to buy" elseif not own then value ..= "  ·  click to try on" end
		K.kitRow(sf, 0, y, c.w - 4, 22, { label = it.name, value = value, on = own, dis = (not own) and (lp:GetAttribute("Crowns") or 0) < it.price, fn = function()
			if own then status = it.name .. ": " .. it.text .. " You own it: wear it from your bag (I)."; openMenu("shop", true) return end
			if pendingBuy ~= it.id then
				-- the first click tries it on for 10 seconds (on this screen only); the menu closes so you can look
				pendingBuy = it.id
				lp:SetAttribute("TryOn", it.id)
				closeMenu()
				crier("Trying on the " .. it.name .. ". Press E at the counter and click it again to buy it.", 10)
				task.delay(10, function() if lp:GetAttribute("TryOn") == it.id then lp:SetAttribute("TryOn", nil) end end)
				return
			end
			pendingBuy = nil
			lp:SetAttribute("TryOn", nil)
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
	local all = (fdata and fdata.all) or {}
	for i = 1, 3 do
		local f = all[i]
		K.kitRow(p, c.x, c.y + 18 + (i - 1) * 25, c.w, 22, { label = "#" .. i .. (f and ("  [" .. f.tag .. "]  " .. f.name) or ""), value = f and (f.hours .. " h") or "-", dis = not f, on = f and f.reign })
	end
	K.para(p, "Each throne hour won adds one hour of reign; the first faction at the end of the season hangs its banner in the Trophy Room for good.", c.x, c.y + 98, c.w, 40, 0.8, KC.dim)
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
	K.para(p, "Keys: C character, I bag, F faction, J job, M map, P pass, L ranking, Shift to run, E to use. In the throne hour: click to strike, hold the right button to raise your shield. Emotes in the chat: /wave /point /cheer /laugh /bow /kneel.", c.x, c.y + 164, c.w, 30, 0.78, KC.dim)
	if profile.saving == false then K.T(p, "Settings are kept for this visit only (saving is off on this server).", c.x, c.y + 190, 0.72, hex("e0a060"), { w = c.w }) end
end
-- the character menu opens the character screen again (RPCreator), with the names, the look and the outfits
function BUILD.character(p, c)
	K.para(p, "Opening your character...", c.x, c.y + 4, c.w, 14, 0.8, KC.dim)
end
local TITLES = { character = "Character", shop = "Merchant", bag = "Bag", faction = "Faction", job = "Job", map = "Castle Map", pass = "Pass and Renown", ranking = "Ranking", settings = "Settings" }

-- the height of Roblox's top bar, in the menu's design units
local GuiService = game:GetService("GuiService")
local function topInset()
	local ins = GuiService:GetGuiInset()
	local sc = mroot:FindFirstChildOfClass("UIScale")
	local z = K.U2(1, 0).X.Offset
	return math.ceil(ins.Y / ((sc and sc.Scale) or 1) / z)
end
openMenu = function(id, keep)
	if id == "character" then closeMenu(); lp:SetAttribute("EditCharacter", true) return end
	if current == id and not keep then closeMenu() return end
	if not keep then
		status = ""; pendingJob = nil
		-- the profile may have changed (a purchase, a task): fetch it and redraw the open menu
		task.spawn(function()
			refreshProfile()
			if id == "faction" or id == "ranking" then fdata = board(); pendingKick, pendingLeave = nil, false end
			if current == id then openMenu(id, true) end
		end)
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
	if who == lp and prompt.Parent and prompt.Parent:GetAttribute("Merchant") then
		if lp:GetAttribute("TryOn") ~= pendingBuy then pendingBuy = nil end -- a try-on still running keeps its item ready to buy
		openMenu("shop")
	end
end)
-- crowns for time in the castle: the crier says so
RP:GetAttributeChangedSignal("Crier"):Connect(function()
	local t = tostring(RP:GetAttribute("Crier") or ""):match("^(.*)|[%d%.]+$")
	if t and t ~= "" then crier(t, 8) end
end)
lp:GetAttributeChangedSignal("Invited"):Connect(function()
	local n = tostring(lp:GetAttribute("Invited") or ""):match("^(.*)|[%d%.]+$")
	if n then crier("You are invited to join " .. n .. ". Press F to answer.", 10) end
end)
lp:GetAttributeChangedSignal("Income"):Connect(function()
	local v = tostring(lp:GetAttribute("Income") or ""):match("^(%d+)@")
	if v then crier("+" .. v .. " crowns for your time in the castle.", 5) end
end)
local KEYS = { [Enum.KeyCode.C] = "character", [Enum.KeyCode.I] = "bag", [Enum.KeyCode.F] = "faction", [Enum.KeyCode.J] = "job", [Enum.KeyCode.M] = "map", [Enum.KeyCode.P] = "pass", [Enum.KeyCode.L] = "ranking" }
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


