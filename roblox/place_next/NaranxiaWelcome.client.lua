--!nocheck
-- NaranxiaWelcome: the lobby's first minute and its daily reason to come back (a hundred players' wishes: "what do I do here?",
-- "zero coins", "no reason to come back"), on this machine; the server checks and pays (NaranxiaProfile ops "intro" and "daily").
--  WELCOME: a card on the left lists three first steps (open an altar, try something on in the Wardrobe, walk into the portal) and
--   ticks them as they are done; the three: 100 coins. The steps are told by NaranxiaLobbyUI (an altar opened), NaranxiaUnitMesh (an
--   item tried on) and here (the portal: his hero goes in game). Gone for good once done; an old profile counts as done.
--  DAILY: the King's chest beside the portal (NaranxiaLobby "DailyChest") sparkles while it may be opened; by it a button (E or a
--   tap) opens it; the days in a row raise what it gives.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local HS = game:GetService("HttpService")
local lp = Players.LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local Cmd = NX:WaitForChild("Cmd")
local TOUCH = UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true

local PRAW, PROF = nil, {}
local function profile()
	local raw = lp:GetAttribute("Profile")
	if raw ~= PRAW then
		PRAW = raw
		local ok, v = pcall(function() return HS:JSONDecode(raw) end)
		PROF = (ok and type(v) == "table") and v or {}
	end
	return PROF
end
local function inLobby() return lp:GetAttribute("Title") ~= true and lp:GetAttribute("InGame") ~= true end

-- ===== the welcome card =====
local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaWelcome"; gui.ResetOnSpawn = false; gui.DisplayOrder = 4; gui.IgnoreGuiInset = false
local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0, 0); card.Position = UDim2.new(0, 12, 0, 12); -- VIEW5000: top left, off the throne
 card.Size = UDim2.fromOffset(250, 128)
card.BackgroundColor3 = Color3.fromRGB(16, 22, 36); card.BackgroundTransparency = 0.12; card.Visible = false; card.Parent = gui
local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(0, 8); c1.Parent = card
local s1 = Instance.new("UIStroke"); s1.Color = Color3.fromRGB(232, 196, 90); s1.Thickness = 2; s1.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s1.Parent = card
local sc = Instance.new("UIScale"); sc.Parent = card
local function label(y, h, text, size, col, font)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Position = UDim2.fromOffset(12, y); t.Size = UDim2.new(1, -24, 0, h)
	t.Font = font or Enum.Font.GothamBold; t.TextSize = size; t.TextColor3 = col; t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextWrapped = true; t.Text = text; t.Parent = card
	return t
end
label(8, 20, "Welcome, hero!", 17, Color3.fromRGB(255, 220, 120), Enum.Font.Arcade)
local STEPS = {
	{ bit = 1, text = TOUCH and "Tap an altar's sign" or "Open an altar (walk up, E)" },
	{ bit = 2, text = "Try on a cape in the Wardrobe" },
	{ bit = 4, text = "Walk into the portal" },
}
for i, st in ipairs(STEPS) do st.l = label(32 + (i - 1) * 22, 20, "", 14, Color3.new(1, 1, 1)) end
label(100, 20, "Reward: 100 coins", 13, Color3.fromRGB(255, 210, 90))
gui.Parent = lp:WaitForChild("PlayerGui")

local function band(a, b) return bit32.band(tonumber(a) or 0, b) ~= 0 end
local function drawCard()
	local p = profile()
	local done = tonumber(p.intro) or 15
	card.Visible = inLobby() and p.intro ~= nil and done < 15
	if not card.Visible then return end
	local vs = workspace.CurrentCamera.ViewportSize
	sc.Scale = math.clamp(vs.Y / 760, 0.7, 1)
	for _, st in ipairs(STEPS) do
		local ok = band(done, st.bit)
		st.l.Text = (ok and "[x]  " or "[ ]  ") .. st.text
		st.l.TextColor3 = ok and Color3.fromRGB(140, 220, 140) or Color3.new(1, 1, 1)
	end
end
-- the portal step: his hero went into the battle
lp:GetAttributeChangedSignal("InGame"):Connect(function()
	if lp:GetAttribute("InGame") == true then
		local p = profile()
		if p.intro ~= nil and (tonumber(p.intro) or 15) < 15 and not band(p.intro, 4) then Cmd:FireServer("intro", "portal") end
	end
	drawCard()
end)
lp:GetAttributeChangedSignal("Profile"):Connect(drawCard)
lp:GetAttributeChangedSignal("Title"):Connect(drawCard)
drawCard()

-- ===== the daily chest =====
local chest, spark
local act = Instance.new("TextButton")
act.AnchorPoint = Vector2.new(0.5, 1); act.Position = UDim2.new(0.5, 0, 1, -178); act.Size = UDim2.fromOffset(300, 40)
act.Font = Enum.Font.GothamBold; act.TextScaled = true; act.TextColor3 = Color3.new(1, 1, 1); act.Visible = false; act.AutoButtonColor = true
local c2 = Instance.new("UICorner"); c2.CornerRadius = UDim.new(0, 8); c2.Parent = act
local s2 = Instance.new("UIStroke"); s2.Thickness = 2; s2.Color = Color3.fromRGB(24, 22, 30); s2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s2.Parent = act
local p2 = Instance.new("UIPadding"); p2.PaddingLeft = UDim.new(0, 10); p2.PaddingRight = UDim.new(0, 10); p2.PaddingTop = UDim.new(0, 7); p2.PaddingBottom = UDim.new(0, 7); p2.Parent = act
act.Parent = gui
local canOpen, near, sentT, findT = false, false, 0, 0
local function openChest()
	if not (near and canOpen) or os.clock() < sentT then return end
	sentT = os.clock() + 1.5
	Cmd:FireServer("daily")
end
act.Activated:Connect(openChest)
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or io.KeyCode ~= Enum.KeyCode.E then return end
	openChest()
end)
local function heroPos()
	local id = lp:GetAttribute("HeroId")
	if not id or id == 0 then return nil end
	local g = workspace:FindFirstChild("Game")
	local u = g and g:FindFirstChild("Units")
	if not u then return nil end
	for _, m in ipairs(u:GetChildren()) do
		if m:GetAttribute("Id") == id then return m:GetPivot().Position end
	end
	return nil
end
task.spawn(function()
	while true do
		task.wait(0.25)
		if (not chest or not chest.Parent) and os.clock() > findT then
			-- (the lobby's chunk is a model of that name too: the part is the one carrying the attribute)
			findT = os.clock() + 2
			chest, spark = nil, nil
			local lb = workspace:FindFirstChild("NaranxiaLobby")
			local m = lb and lb:FindFirstChild("DailyChest")
			for _, d in ipairs(m and m:GetDescendants() or {}) do
				if d:IsA("BasePart") and d:GetAttribute("DailyChest") then chest = d break end
			end
		end
		local p = profile()
		canOpen = type(p.daily) == "table" and p.day ~= nil and tonumber(p.daily.d) ~= tonumber(p.day)
		if chest and not spark then
			spark = Instance.new("ParticleEmitter")
			spark.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120)); spark.LightEmission = 1; spark.Size = NumberSequence.new(0.35, 0)
			spark.Rate = 6; spark.Lifetime = NumberRange.new(1, 1.8); spark.Speed = NumberRange.new(1, 2.5); spark.SpreadAngle = Vector2.new(30, 30)
			spark.EmissionDirection = Enum.NormalId.Top; spark.Parent = chest
		end
		if spark then spark.Enabled = canOpen and inLobby() end
		local hp = (inLobby() and chest) and heroPos() or nil
		near = hp ~= nil and Vector2.new(hp.X - chest.Position.X, hp.Z - chest.Position.Z).Magnitude < 7
		act.Visible = near
		if near then
			local key = TOUCH and "" or "[E] "
			if canOpen then
				local s = (tonumber(p.daily.d) == tonumber(p.day) - 1) and math.min(7, (tonumber(p.daily.s) or 0) + 1) or 1
				act.Text = key .. "Open the King's chest  (+" .. (25 + 25 * s) .. " coins)"
				act.BackgroundColor3 = Color3.fromRGB(196, 150, 40)
			else
				act.Text = "The chest opens again tomorrow"
				act.BackgroundColor3 = Color3.fromRGB(70, 70, 80)
			end
		end
	end
end)

-- ===== the heroes' board in the yard (NaranxiaLobby "HeroBoard"): this server's battle and its heroes, the most zombies slain first =====
do
	local CLS
	pcall(function() CLS = require(RS:WaitForChild("NaranxiaClasses", 10)) end)
	local State = NX:WaitForChild("State")
	local board, rows, statusL, lastKey, findB = nil, {}, nil, nil, 0
	local function build(part)
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Back; sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud; sg.PixelsPerStud = 40; sg.LightInfluence = 0.4
		sg.MaxDistance = 140
		local function tl(y, h, size, col, font, align)
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1; t.Position = UDim2.new(0, 16, 0, y); t.Size = UDim2.new(1, -32, 0, h)
			t.Font = font or Enum.Font.GothamBold; t.TextSize = size; t.TextColor3 = col; t.TextXAlignment = align or Enum.TextXAlignment.Left
			t.TextTruncate = Enum.TextTruncate.AtEnd; t.Text = ""; t.Parent = sg
			return t
		end
		local title = tl(10, 34, 30, Color3.fromRGB(255, 214, 110), Enum.Font.Arcade, Enum.TextXAlignment.Center)
		title.Text = "HEROES OF THIS SERVER"
		statusL = tl(48, 26, 20, Color3.fromRGB(200, 210, 230), nil, Enum.TextXAlignment.Center)
		rows = {}
		for i = 1, 8 do rows[i] = tl(84 + (i - 1) * 21, 20, 18, Color3.new(1, 1, 1)) end
		sg.Parent = part
	end
	task.spawn(function()
		while true do
			task.wait(2)
			if (not board or not board.Parent) and os.clock() > findB then
				findB = os.clock() + 4
				board = nil
				local lb = workspace:FindFirstChild("NaranxiaLobby")
				local m = lb and lb:FindFirstChild("HeroBoard")
				for _, d in ipairs(m and m:GetDescendants() or {}) do
					if d:IsA("BasePart") and d:GetAttribute("HeroBoard") then board = d break end
				end
				if board then build(board) lastKey = nil end
			end
			if board and inLobby() then
				local run = State:GetAttribute("Session") == "run"
				local list = {}
				for _, q in ipairs(Players:GetPlayers()) do
					local c = CLS and CLS.CLASSES[q:GetAttribute("Class") or ""]
					local inG = q:GetAttribute("InGame") == true
					list[#list + 1] = { k = inG and (q:GetAttribute("Kills") or 0) or -1, n = q.DisplayName, c = c and c.name or "Hero", g = inG, me = q == lp }
				end
				table.sort(list, function(a, b) if a.k ~= b.k then return a.k > b.k end return a.n < b.n end)
				local status = run and ("A battle is on: wave " .. math.max(1, State:GetAttribute("Wave") or 1) .. " - walk into the portal to join") or "No battle right now: the portal is open"
				local key = status
				for i = 1, 8 do local e = list[i] key ..= e and (e.n .. e.k .. e.c) or "" end
				if key ~= lastKey then
					lastKey = key
					statusL.Text = status
					for i = 1, 8 do
						local e = list[i]
						if e then
							rows[i].Text = i .. ".  " .. e.n .. "   " .. e.c .. "   " .. (e.g and (e.k .. " zombies slain") or "in the lobby")
							rows[i].TextColor3 = e.me and Color3.fromRGB(255, 226, 140) or Color3.new(1, 1, 1)
						else
							rows[i].Text = ""
						end
					end
				end
			end
		end
	end)
end

-- ===== TITLESTRIP (100 players' wishes: "the menu shows nothing of my progress"): over the menu's Play button, his coins, his account
-- level and what waits in the lobby (the daily chest, the welcome quest) =====
do
	local sg = Instance.new("ScreenGui")
	sg.Name = "NaranxiaTitleStrip"; sg.ResetOnSpawn = false; sg.IgnoreGuiInset = true; sg.DisplayOrder = 51
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.fromRGB(16, 22, 36); f.BackgroundTransparency = 0.15; f.Visible = false; f.Parent = sg
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 8); cr.Parent = f
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(232, 196, 90); st.Thickness = 2; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = f
	local a = Instance.new("TextLabel")
	-- VIEW5000: the coin of the game's HUD before his coins
	local okI, ICN = pcall(function() return require(RS:WaitForChild("NaranxiaIcons", 10)) end)
	if okI and ICN then ICN.label(f, "coin", UDim2.fromOffset(8, 3), UDim2.fromOffset(20, 20)) end
	a.BackgroundTransparency = 1; a.Position = UDim2.new(0, 32, 0, 4); a.Size = UDim2.new(1, -44, 0.5, -2); a.Font = Enum.Font.GothamBold
	a.TextScaled = true; a.TextXAlignment = Enum.TextXAlignment.Left; a.TextColor3 = Color3.new(1, 1, 1); a.Parent = f
	local b = Instance.new("TextLabel")
	b.BackgroundTransparency = 1; b.Position = UDim2.new(0, 12, 0.5, 0); b.Size = UDim2.new(1, -24, 0.5, -4); b.Font = Enum.Font.GothamBold
	b.TextScaled = true; b.TextXAlignment = Enum.TextXAlignment.Left; b.TextColor3 = Color3.fromRGB(255, 210, 90); b.Parent = f
	sg.Parent = lp:WaitForChild("PlayerGui")
	local play
	task.spawn(function()
		while true do
			task.wait(0.3)
			local title = lp:GetAttribute("Title") == true
			if title and (not play or not play.Parent) then
				local tg = lp.PlayerGui:FindFirstChild("NaranxiaTitle")
				play = nil
				for _, d in ipairs(tg and tg:GetDescendants() or {}) do
					if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text == "Play" then play = d break end
				end
			end
			local p = profile()
			local show = title and play ~= nil and play.Visible and play.AbsoluteSize.X > 40 and p.coins ~= nil
			f.Visible = show
			if show then
				-- the button itself may be the label inside it: the strip sits over the largest of the two
				local box = (play.Parent and play.Parent:IsA("GuiObject") and play.Parent.AbsoluteSize.X >= play.AbsoluteSize.X) and play.Parent or play
				local w = math.max(260, box.AbsoluteSize.X)
				f.Size = UDim2.fromOffset(w, 48)
				-- (AbsolutePosition is counted under the top bar even in a gui that ignores it: the inset is added back)
				local ins = game:GetService("GuiService"):GetGuiInset()
				f.Position = UDim2.fromOffset(box.AbsolutePosition.X + ins.X, box.AbsolutePosition.Y + ins.Y - 58)
				a.Text = tostring(p.coins) .. " coins     Account level " .. tostring(math.max(1, tonumber(p.acc) or 1))
				local due = {}
				if type(p.daily) == "table" and p.day ~= nil and tonumber(p.daily.d) ~= tonumber(p.day) then due[#due + 1] = "Daily chest ready" end
				local pi = tonumber(p.intro)
				if pi and pi < 15 then
					local n = (bit32.band(pi, 1) ~= 0 and 1 or 0) + (bit32.band(pi, 2) ~= 0 and 1 or 0) + (bit32.band(pi, 4) ~= 0 and 1 or 0)
					due[#due + 1] = "Welcome quest " .. n .. " / 3"
				end
				b.Text = (#due > 0) and table.concat(due, "   |   ") or "Walk into the portal to defend the castle"
			end
		end
	end)
end

-- ===== CHEER (100 players' wishes: "an emote in the lobby"): C, or the round button on a touch screen, makes his hero cheer; every
-- machine sees it (NaranxiaBastion op "hemote", attribute Emote, NaranxiaUnitMesh) =====
do
	local cheerB = Instance.new("TextButton")
	cheerB.AnchorPoint = Vector2.new(1, 1); cheerB.Position = UDim2.new(1, -18, 1, -190); cheerB.Size = UDim2.fromOffset(64, 64)
	cheerB.BackgroundColor3 = Color3.fromRGB(16, 22, 36); cheerB.BackgroundTransparency = 0.1; cheerB.Font = Enum.Font.GothamBold
	cheerB.TextSize = 14; cheerB.TextColor3 = Color3.fromRGB(255, 220, 120); cheerB.Text = "Cheer!"; cheerB.Visible = false; cheerB.Parent = gui
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(1, 0); cc.Parent = cheerB
	local cs = Instance.new("UIStroke"); cs.Color = Color3.fromRGB(232, 196, 90); cs.Thickness = 2; cs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; cs.Parent = cheerB
	local lastC = 0
	local function cheer()
		if not inLobby() or os.clock() < lastC then return end
		lastC = os.clock() + 2
		Cmd:FireServer("hemote")
	end
	cheerB.Activated:Connect(cheer)
	UIS.InputBegan:Connect(function(io, gpe)
		if gpe or io.KeyCode ~= Enum.KeyCode.C or UIS:GetFocusedTextBox() then return end
		cheer()
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			cheerB.Visible = TOUCH and inLobby() and (lp:GetAttribute("HeroId") or 0) ~= 0
		end
	end)
end

-- ===== LIGHTTAGS (100 players' wishes: "the names in the rooms pile up"): in the rooms, only the tag of the plinth he stands by shows
-- how its thing is had; the others keep their name only, and are read from closer =====
do
	local TAGS, findT2 = nil, 0
	local near0 = false -- (false: nothing applied yet)
	task.spawn(function()
		while true do
			task.wait(0.3)
			if not TAGS and os.clock() > findT2 then
				findT2 = os.clock() + 3
				local lb = workspace:FindFirstChild("NaranxiaLobby")
				local list = {}
				for _, cn in ipairs({ "RoomsWest", "RoomsEast" }) do
					local m = lb and lb:FindFirstChild(cn)
					for _, d in ipairs(m and m:GetDescendants() or {}) do
						if d:IsA("BillboardGui") and d.Parent and d.Parent.Name == "Tag" then
							local ls = {}
							for _, t in ipairs(d:GetChildren()) do if t:IsA("TextLabel") then ls[#ls + 1] = t end end
							table.sort(ls, function(a, b) return a.Position.Y.Scale < b.Position.Y.Scale end)
							list[#list + 1] = { g = d, p = d.Parent, t = ls[1], s = ls[2] }
						end
					end
				end
				if #list > 0 then TAGS = list end
			end
			if TAGS then
				local hp = inLobby() and heroPos() or nil
				local best, bd = nil, 9
				if hp then
					for _, e in ipairs(TAGS) do
						if e.p.Parent then
							local d = Vector2.new(e.p.Position.X - hp.X, e.p.Position.Z - hp.Z).Magnitude
							if d < bd then bd, best = d, e end
						end
					end
				end
				if best ~= near0 then
					near0 = best
					for _, e in ipairs(TAGS) do
						local on = e == best
						if e.s then e.s.Visible = on end
						if e.t then e.t.Size = on and UDim2.new(1, 0, 0.56, 0) or UDim2.new(1, 0, 0.5, 0) end
						e.g.MaxDistance = on and 30 or 16
					end
				end
			end
		end
	end)
end

-- ===== ROOMUSE (5000 players' wishes: "the rooms are shop windows, only the Wardrobe does something"): by a class of the Armoury,
-- choose it; by a plinth of the Pass, claim its tier; in the Skill wheel's room, open the wheel. One button (E or a tap), the server's
-- own ops ("class", "passclaim"; the wheel is NaranxiaLobbyUI's screen) =====
do
	local CLS2, CAT2
	pcall(function() CLS2 = require(RS:WaitForChild("NaranxiaClasses", 10)) end)
	pcall(function() CAT2 = require(RS:WaitForChild("NaranxiaCatalog", 10)) end)
	local STUDIO = game:GetService("RunService"):IsStudio()
	local LOBBY = Vector3.new(2400, 300, 0)
	local rb = Instance.new("TextButton")
	rb.AnchorPoint = Vector2.new(0.5, 1); rb.Position = UDim2.new(0.5, 0, 1, -178); rb.Size = UDim2.fromOffset(320, 40)
	rb.Font = Enum.Font.GothamBold; rb.TextScaled = true; rb.TextColor3 = Color3.new(1, 1, 1); rb.Visible = false; rb.AutoButtonColor = true
	local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0, 8); rc.Parent = rb
	local rs = Instance.new("UIStroke"); rs.Thickness = 2; rs.Color = Color3.fromRGB(24, 22, 30); rs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; rs.Parent = rb
	local rp = Instance.new("UIPadding"); rp.PaddingLeft = UDim.new(0, 10); rp.PaddingRight = UDim.new(0, 10); rp.PaddingTop = UDim.new(0, 7); rp.PaddingBottom = UDim.new(0, 7); rp.Parent = rb
	rb.Parent = gui
	local action, sentR = nil, 0
	local function doIt()
		if not action or not rb.Visible or os.clock() < sentR then return end
		sentR = os.clock() + 1
		action()
	end
	rb.Activated:Connect(doIt)
	UIS.InputBegan:Connect(function(io, gpe)
		if gpe or io.KeyCode ~= Enum.KeyCode.E or UIS:GetFocusedTextBox() then return end
		doIt()
	end)
	local PLIN, findP = nil, 0
	local GREEN, GOLDB, GREY = Color3.fromRGB(60, 130, 74), Color3.fromRGB(196, 150, 40), Color3.fromRGB(70, 70, 80)
	local function show(text, col, fn)
		local key = (TOUCH or not fn) and "" or "[E] "
		rb.Text = key .. text
		rb.BackgroundColor3 = col
		action = fn
		rb.Visible = true
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			local hp = inLobby() and heroPos() or nil
			local shown = false
			if hp then
				local lx, lz = hp.X - LOBBY.X, hp.Z - LOBBY.Z
				local p = profile()
				-- the Armoury: the class mannequin he stands by
				if lx < -86 and lz < -4 and CLS2 then
					local best, bd = nil, 5.2
					local g = workspace:FindFirstChild("Game")
					for _, m in ipairs(g and g:FindFirstChild("Units") and g.Units:GetChildren() or {}) do
						local id = m:GetAttribute("ClassId")
						if id and m:GetAttribute("Lobby") then
							local q = m:GetPivot().Position
							local d = Vector2.new(q.X - hp.X, q.Z - hp.Z).Magnitude
							if d < bd then bd, best = d, m end
						end
					end
					if best then
						local id = best:GetAttribute("ClassId")
						local c = CLS2.CLASSES[id]
						local cur = lp:GetAttribute("Class") or p.class
						local own = type(p.own) == "table" and CAT2 and p.own[CAT2.classKey(id)]
						local ok = own or CLS2.unlocked(id, tonumber(p.acc) or 0, p.gp, STUDIO)
						if c and cur == id then show("Your class: " .. c.name, GREY, nil)
						elseif c and ok then show("Choose the " .. c.name, GREEN, function() Cmd:FireServer("class", id) end)
						elseif c then
							local u = c.unlock or {}
							show(c.name .. ": " .. ((u.kind == "account") and ("opens at account level " .. tostring(u.level)) or "game pass"), GREY, nil)
						end
						shown = best ~= nil
					end
				end
				-- the Pass: the plinth of a tier
				if not shown and lx > 86 and lz > 4 and CAT2 then
					if not PLIN and os.clock() > findP then
						findP = os.clock() + 3
						local lb = workspace:FindFirstChild("NaranxiaLobby")
						local m = lb and lb:FindFirstChild("RoomsEast")
						local list = {}
						for _, d in ipairs(m and m:GetDescendants() or {}) do if d:IsA("BasePart") and d:GetAttribute("PassTier") then list[#list + 1] = d end end
						if #list > 0 then PLIN = list end
					end
					local best, bd = nil, 4.2
					for _, b in ipairs(PLIN or {}) do
						local d = Vector2.new(b.Position.X - hp.X, b.Position.Z - hp.Z).Magnitude
						if d < bd then bd, best = d, b end
					end
					if best then
						local n = best:GetAttribute("PassTier")
						local okF, whyF = CAT2.canClaim(p, n, "free")
						local okP, whyP = CAT2.canClaim(p, n, "premium")
						if okF then show("Claim tier " .. n .. " (free)", GOLDB, function() Cmd:FireServer("passclaim", n, "free") end)
						elseif okP then show("Claim tier " .. n .. " (premium)", GOLDB, function() Cmd:FireServer("passclaim", n, "premium") end)
						elseif whyF == "xp" then show("Tier " .. n .. ": play battles to reach it", GREY, nil)
						elseif whyP == "premium" then show("Tier " .. n .. ": the premium half needs the Pass", GREY, nil)
						else show("Tier " .. n .. ": claimed", GREY, nil) end
						shown = true
					end
				end
				-- the Skill wheel's room: open the wheel
				if not shown and lx > 86 and lx < 125 and lz < -4 then
					show("Open the Skill wheel", GREEN, function() lp:SetAttribute("OpenAltar", "wheel") end)
					shown = true
				end
			end
			if not shown then rb.Visible = false action = nil end
		end
	end)
end

-- ===== KINGTALK (5000 players' wishes: "the King says nothing"): near his throne, the King speaks, a line every six seconds, what
-- matters to the hero first (his welcome steps, the chest, the battle on), then the bastion's words =====
do
	local State2 = NX:WaitForChild("State")
	local bubble, bl, king, lineT, li = nil, nil, nil, 0, 0
	local LORE = { "Ten thousand dead march on us. Hold the last light, hero.", "The rooms behind the gates show every class, helm and cape.",
		"A Veteran at level 10, a Champion at 20: your class grows with you.", "Fall, rise, fight again. The bastion never kneels.",
		"Step into the portal when you are ready: the castle needs you." }
	local function lines()
		local p = profile()
		local L = {}
		if tonumber(p.intro) and tonumber(p.intro) < 15 then L[#L + 1] = "Welcome to my bastion! Open an altar, try on a cape, then walk into the portal." end
		if type(p.daily) == "table" and p.day ~= nil and tonumber(p.daily.d) ~= tonumber(p.day) then L[#L + 1] = "My chest beside the portal holds coins for you today." end
		if State2:GetAttribute("Session") == "run" then L[#L + 1] = "Wave " .. math.max(1, State2:GetAttribute("Wave") or 1) .. " rages beyond the portal. Go, hero!" end
		for _, s in ipairs(LORE) do L[#L + 1] = s end
		return L
	end
	task.spawn(function()
		while true do
			task.wait(0.4)
			if not king or not king.Parent then
				king = nil
				local g = workspace:FindFirstChild("Game")
				for _, m in ipairs(g and g:FindFirstChild("Units") and g.Units:GetChildren() or {}) do
					if m:GetAttribute("Lobby") and m:GetAttribute("Seat") then king = m break end
				end
				if bubble then bubble:Destroy() bubble = nil end
			end
			local hp = inLobby() and heroPos() or nil
			local near = king and hp and (king:GetPivot().Position - hp).Magnitude < 18
			if near and not bubble then
				local ad = king.PrimaryPart or king:FindFirstChildWhichIsA("BasePart")
				if ad then
					bubble = Instance.new("BillboardGui")
					bubble.Name = "KingTalk"; bubble.Size = UDim2.fromOffset(260, 56); bubble.StudsOffsetWorldSpace = Vector3.new(0, 9.5, 0)
					bubble.LightInfluence = 0; bubble.MaxDistance = 40; bubble.Adornee = ad
					local f = Instance.new("Frame"); f.Size = UDim2.fromScale(1, 1); f.BackgroundColor3 = Color3.fromRGB(250, 246, 236); f.Parent = bubble
					local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 10); c.Parent = f
					local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(184, 149, 76); st.Thickness = 2; st.Parent = f
					bl = Instance.new("TextLabel"); bl.BackgroundTransparency = 1; bl.Position = UDim2.fromOffset(10, 6); bl.Size = UDim2.new(1, -20, 1, -12)
					bl.Font = Enum.Font.GothamBold; bl.TextScaled = true; bl.TextWrapped = true; bl.TextColor3 = Color3.fromRGB(40, 30, 20); bl.Parent = f
					local tc = Instance.new("UITextSizeConstraint"); tc.MaxTextSize = 16; tc.Parent = bl
					bubble.Parent = king -- (shown on this machine only: made here)
					lineT, li = 0, 0
				end
			elseif not near and bubble then
				bubble:Destroy() bubble = nil
			end
			if bubble and os.clock() > lineT then
				local L = lines()
				li = li % #L + 1
				bl.Text = L[li]
				lineT = os.clock() + 6
			end
		end
	end)
end

-- ===== DUMMIES (5000 players' wishes: "the training corner is only decor"): by the straw dummies of the yard's north-west corner a
-- button (E or a tap) strikes them with his class's weapon: his own blow (on this machine), the dummy shakes, and the damage of his
-- class at his level and skills rises over it (a critical hit, as often as his skills give, counts double) =====
do
	local CLS3
	pcall(function() CLS3 = require(RS:WaitForChild("NaranxiaClasses", 10)) end)
	local LOBBY = Vector3.new(2400, 300, 0)
	local DUM = { Vector3.new(-38, 0, -40), Vector3.new(-30, 0, -41.5) }
	local db = Instance.new("TextButton")
	db.AnchorPoint = Vector2.new(0.5, 1); db.Position = UDim2.new(0.5, 0, 1, -178); db.Size = UDim2.fromOffset(300, 40)
	db.Font = Enum.Font.GothamBold; db.TextScaled = true; db.TextColor3 = Color3.new(1, 1, 1); db.Visible = false; db.AutoButtonColor = true
	db.BackgroundColor3 = Color3.fromRGB(150, 70, 50); db.Text = ""
	local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0, 8); dc.Parent = db
	local ds = Instance.new("UIStroke"); ds.Thickness = 2; ds.Color = Color3.fromRGB(24, 22, 30); ds.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; ds.Parent = db
	local dp = Instance.new("UIPadding"); dp.PaddingLeft = UDim.new(0, 10); dp.PaddingRight = UDim.new(0, 10); dp.PaddingTop = UDim.new(0, 7); dp.PaddingBottom = UDim.new(0, 7); dp.Parent = db
	db.Parent = gui
	local target, nextHit = nil, 0
	local PARTS = {}
	local function dummyParts(i)
		if PARTS[i] and PARTS[i][1] and PARTS[i][1].Parent then return PARTS[i] end
		local lb = workspace:FindFirstChild("NaranxiaLobby")
		local m = lb and lb:FindFirstChild("NorthYard")
		local c = LOBBY + DUM[i]
		local list = {}
		for _, d in ipairs(m and m:GetDescendants() or {}) do
			if d:IsA("BasePart") and Vector2.new(d.Position.X - c.X, d.Position.Z - c.Z).Magnitude < 1.6 then list[#list + 1] = { d, d.CFrame } end
		end
		PARTS[i] = list
		return list
	end
	local function myHero()
		local id = lp:GetAttribute("HeroId")
		local g = workspace:FindFirstChild("Game")
		for _, m in ipairs(g and g:FindFirstChild("Units") and g.Units:GetChildren() or {}) do if m:GetAttribute("Id") == id then return m end end
		return nil
	end
	local function strike()
		if not target or os.clock() < nextHit or not CLS3 then return end
		nextHit = os.clock() + 0.45
		local p = profile()
		local cls = lp:GetAttribute("Class") or p.class or "knight"
		local e = type(p.classes) == "table" and type(p.classes[cls]) == "table" and p.classes[cls] or {}
		local taken = {}
		for k, v in pairs(type(e.nodes) == "table" and e.nodes or {}) do if type(v) == "string" then taken[v] = true elseif v == true then taken[k] = true end end
		local st = CLS3.statsFor(cls, CLS3.levelFor(tonumber(e.xp) or 0), taken) or {}
		local dmg = (tonumber(st.damage) or 5) * (0.9 + math.random() * 0.2)
		local crit = math.random() * 100 < (tonumber(st.crit) or 0)
		if crit then dmg *= 2 end
		dmg = math.floor(dmg + 0.5)
		-- his blow, on this machine (NaranxiaUnitMesh plays it when Atk counts up)
		local hm = myHero()
		if hm then hm:SetAttribute("Atk", (hm:GetAttribute("Atk") or 0) + 1) end
		-- the dummy shakes
		local list = dummyParts(target)
		local c = LOBBY + DUM[target]
		task.spawn(function()
			for k = 1, 6 do
				local a = math.sin(k * 2.2) * 0.12 * (1 - k / 7)
				for _, e2 in ipairs(list) do
					local base = e2[2]
					e2[1].CFrame = CFrame.new(c.X, c.Y, c.Z) * CFrame.Angles(a, 0, a * 0.6) * (CFrame.new(c.X, c.Y, c.Z):Inverse() * base)
				end
				task.wait(0.04)
			end
			for _, e2 in ipairs(list) do e2[1].CFrame = e2[2] end
		end)
		-- the number rises
		local holder = Instance.new("Part")
		holder.Anchored = true; holder.CanCollide = false; holder.CanQuery = false; holder.CanTouch = false; holder.Transparency = 1
		holder.Size = Vector3.new(0.2, 0.2, 0.2); holder.CFrame = CFrame.new(c + Vector3.new(math.random() * 2 - 1, 8, math.random() * 2 - 1)); holder.Parent = workspace
		local bg = Instance.new("BillboardGui"); bg.Size = UDim2.fromOffset(160, 44); bg.AlwaysOnTop = true; bg.LightInfluence = 0; bg.Adornee = holder; bg.Parent = holder
		local t = Instance.new("TextLabel"); t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.Arcade; t.TextScaled = true
		t.TextColor3 = crit and Color3.fromRGB(255, 210, 80) or Color3.new(1, 1, 1); t.TextStrokeTransparency = 0.2
		t.Text = crit and (dmg .. "  CRIT!") or tostring(dmg); t.Parent = bg
		task.spawn(function()
			for k = 1, 20 do
				holder.CFrame = holder.CFrame + Vector3.new(0, 0.12, 0)
				t.TextTransparency = math.max(0, (k - 10) / 10); t.TextStrokeTransparency = 0.2 + 0.8 * math.max(0, (k - 10) / 10)
				task.wait(0.04)
			end
			holder:Destroy()
		end)
	end
	db.Activated:Connect(strike)
	UIS.InputBegan:Connect(function(io, gpe)
		if gpe or io.KeyCode ~= Enum.KeyCode.E or UIS:GetFocusedTextBox() then return end
		strike()
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local hp = inLobby() and heroPos() or nil
			target = nil
			if hp then
				for i, d in ipairs(DUM) do
					local c = LOBBY + d
					if Vector2.new(c.X - hp.X, c.Z - hp.Z).Magnitude < 10 then target = i break end
				end
			end
			db.Visible = target ~= nil
			if target then db.Text = (TOUCH and "" or "[E] ") .. "Strike the training dummy" end
		end
	end)
end

-- ===== GOLDDIP (5000 players' wishes: "Play cuts straight into the yard"): pressing Play dips the screen into the throne room's dark gold
-- and opens it again on the yard (0.15 s in, 0.7 s out) =====
do
	local fg = Instance.new("ScreenGui")
	fg.Name = "NaranxiaDip"; fg.ResetOnSpawn = false; fg.IgnoreGuiInset = true; fg.DisplayOrder = 60
	local fr = Instance.new("Frame"); fr.Size = UDim2.fromScale(1, 1); fr.BorderSizePixel = 0; fr.BackgroundColor3 = Color3.new(1, 1, 1); fr.BackgroundTransparency = 1; fr.Parent = fg
	local gl = Instance.new("UIGradient"); gl.Rotation = 90
	gl.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 12, 6)), ColorSequenceKeypoint.new(0.75, Color3.fromRGB(40, 22, 8)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 60, 16)) })
	gl.Parent = fr
	fg.Parent = lp:WaitForChild("PlayerGui")
	local was = lp:GetAttribute("Title") == true
	local n = 0
	lp:GetAttributeChangedSignal("Title"):Connect(function()
		local now = lp:GetAttribute("Title") == true
		if was and not now then
			n += 1
			local my = n
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.15 and my == n do fr.BackgroundTransparency = 1 - (os.clock() - t0) / 0.15 task.wait() end
				fr.BackgroundTransparency = 0
				task.wait(0.12)
				t0 = os.clock()
				while os.clock() - t0 < 0.7 and my == n do local k = (os.clock() - t0) / 0.7 fr.BackgroundTransparency = k * k task.wait() end
				if my == n then fr.BackgroundTransparency = 1 end
			end)
		end
		was = now
	end)
end
