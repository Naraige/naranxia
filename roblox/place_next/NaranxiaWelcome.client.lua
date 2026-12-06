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
card.AnchorPoint = Vector2.new(0, 0.5); card.Position = UDim2.new(0, 12, 0.42, 0); card.Size = UDim2.fromOffset(250, 128)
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
