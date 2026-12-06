--!nocheck
-- NaranxiaHero: the hero's own HUD ("Heroes of the bastion", lots 1 and 2). In the lobby: a Play button and the state of the battle.
-- In the battle: his life and kills, the wait before he rises again. When the castle falls: the count before everyone returns to the lobby.
-- It reads the server's attributes (State: Session, Heroes, LobbyAt; the player: HeroId, InGame, Respawn, Kills) five times a second
-- and sends three things: "hplay" (the button), "hleave" (back to the title) and nothing else. The walk and the view are NaranxiaKing's.
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
local GOLD = Color3.fromRGB(232, 196, 90)

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaHero"; gui.ResetOnSpawn = false; gui.DisplayOrder = 4; gui.IgnoreGuiInset = false; gui.Enabled = false
gui.Parent = lp:WaitForChild("PlayerGui")
local function label(pos, size, ts, col)
	local l = Instance.new("TextLabel")
	l.Position, l.Size = pos, size
	l.BackgroundTransparency = 1; l.Text = ""; l.TextSize = ts; l.TextColor3 = col; l.Font = Enum.Font.Arcade
	l.TextStrokeTransparency = 0.3; l.Parent = gui
	return l
end
-- the line over the button (lobby) or over the life bar (results)
local info = label(UDim2.new(0.5, -360, 1, -160), UDim2.new(0, 720, 0, 26), 20, GOLD) -- KIDS: over the class card (NaranxiaKids)
-- the wait of a fallen hero, middle of the screen
local mid = label(UDim2.new(0.5, -360, 0.5, -100), UDim2.new(0, 720, 0, 64), 52, Color3.fromRGB(255, 150, 130))
local play = Instance.new("TextButton")
-- KIDS: one huge PLAY button (340 x 80), which breathes while it waits
play.AnchorPoint = Vector2.new(0.5, 0.5)
play.Position, play.Size = UDim2.new(0.5, 0, 1, -102), UDim2.new(0, 340, 0, 80)
local playS = Instance.new("UIScale"); playS.Parent = play
play.BackgroundColor3 = Color3.fromRGB(60, 150, 50); play.BorderSizePixel = 0; play.AutoButtonColor = true
play.Text = "PLAY"; play.TextColor3 = Color3.new(1, 1, 1); play.Font = Enum.Font.Arcade; play.TextSize = 46
play.Parent = gui
do
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 3); c.Parent = play
	local s = Instance.new("UIStroke"); s.Color = GOLD; s.Thickness = 2; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = play
	-- the game's green plate when the kit is there (same call as the HUD's old Play again button)
	pcall(function() require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUI", 10)).skinPlate(play, "ok") end)
end
play.MouseButton1Click:Connect(function() Cmd:FireServer("hplay") end)
-- The King: no Play button in the lobby, the portal is the way in. The button is never shown; a floating sign over the portal
-- ("PLAY" and an arrow that bobs), seen from anywhere in the yard and through its props, says where to go.
play.Visible = false
local portalSign
task.spawn(function()
	local L = workspace:WaitForChild("NaranxiaLobby", 120)
	if not L then return end
	local c = L:GetAttribute("Centre") or Vector3.new(2400, 300, 0)
	local a = Instance.new("Part")
	a.Name = "PortalSignAnchor"; a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.CanTouch = false; a.Transparency = 1; a.Size = Vector3.new(1, 1, 1)
	a.CFrame = CFrame.new(c + Vector3.new(0, 24, 0)); a.Parent = workspace
	local b = Instance.new("BillboardGui")
	b.Name = "PortalSign"; b.Adornee = a; b.AlwaysOnTop = true; b.Size = UDim2.fromOffset(260, 120); b.MaxDistance = 400; b.ResetOnSpawn = false; b.Enabled = false
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1; t.Size = UDim2.new(1, 0, 0, 64); t.Font = Enum.Font.Arcade; t.TextSize = 54; t.Text = "PLAY"
	t.TextColor3 = Color3.fromRGB(120, 235, 110); t.TextStrokeColor3 = Color3.fromRGB(10, 30, 12); t.TextStrokeTransparency = 0; t.Parent = b
	local ar = Instance.new("TextLabel")
	ar.Name = "Arrow"; ar.BackgroundTransparency = 1; ar.Size = UDim2.new(1, 0, 0, 44); ar.Position = UDim2.fromOffset(0, 66); ar.Font = Enum.Font.Arcade; ar.TextSize = 44; ar.Text = "V"
	ar.TextColor3 = GOLD; ar.TextStrokeColor3 = Color3.fromRGB(30, 22, 6); ar.TextStrokeTransparency = 0; ar.Parent = b
	b.Parent = lp:WaitForChild("PlayerGui")
	portalSign = b
end)
-- life bar, bottom centre
local lifeBg = Instance.new("Frame")
lifeBg.Position, lifeBg.Size = UDim2.new(0.5, -160, 1, -52), UDim2.new(0, 320, 0, 26)
lifeBg.BackgroundColor3 = Color3.fromRGB(12, 17, 26); lifeBg.BackgroundTransparency = 0.2; lifeBg.BorderSizePixel = 0; lifeBg.Parent = gui
do local s = Instance.new("UIStroke"); s.Color = GOLD; s.Thickness = 2; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = lifeBg end
local lifeFill = Instance.new("Frame")
lifeFill.Size = UDim2.new(1, 0, 1, 0); lifeFill.BackgroundColor3 = Color3.fromRGB(90, 200, 90); lifeFill.BorderSizePixel = 0; lifeFill.Parent = lifeBg
local lifeT = Instance.new("TextLabel")
lifeT.Size = UDim2.new(1, 0, 1, 0); lifeT.BackgroundTransparency = 1; lifeT.Font = Enum.Font.Arcade; lifeT.TextSize = 19
lifeT.TextColor3 = Color3.new(1, 1, 1); lifeT.TextStrokeTransparency = 0.3; lifeT.Text = ""; lifeT.Parent = lifeBg
-- KIDS: a heart in the bar instead of words
pcall(function()
	-- hd-lobby2: the heart of the pixel icon set when it is there
	local RS0 = game:GetService("ReplicatedStorage")
	local okS, S = pcall(function() return require(RS0:WaitForChild("NaranxiaIconSet", 5)) end)
	if okS and type(S) == "table" and S.has("heart") then
		S.draw(lifeBg, "heart", { pos = UDim2.new(0, 4, 0.5, -10), size = UDim2.new(0, 20, 0, 20), z = 2 })
	end
end)

-- the view is always the hero's: the old top view of the Build tab is gone (other scripts still read this attribute)
lp:SetAttribute("KingCam", true)
lp:GetAttributeChangedSignal("KingCam"):Connect(function() if lp:GetAttribute("KingCam") ~= true then lp:SetAttribute("KingCam", true) end end)
-- back on the title screen (Quit to title): the hero leaves the world; Play brings a new one to the lobby
lp:GetAttributeChangedSignal("Title"):Connect(function() if lp:GetAttribute("Title") then Cmd:FireServer("hleave") end end)

-- the hero's unit, remembered while it stands
local HM, HID = nil, 0
local function hero()
	local id = lp:GetAttribute("HeroId") or 0
	if id == 0 then HM = nil return nil end
	if HM and HID == id and HM.Parent == Units then return HM end
	HM = nil
	for _, m in ipairs(Units:GetChildren()) do if m:GetAttribute("Id") == id then HM, HID = m, id return m end end
end
local function set(o, k, v) if o[k] ~= v then o[k] = v end end
local CNAME = { knight = "Knight", archer = "Archer", spearman = "Spearman", bannerman = "Bannerman", captain = "Captain", engineer = "Engineer", scout = "Scout", king = "King" }
-- the class names of the revamp (NaranxiaClasses), read once it is there
task.spawn(function()
	local cm = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaClasses", 30)
	if not cm then return end
	local ok, C = pcall(require, cm)
	if ok and type(C) == "table" and type(C.CLASSES) == "table" then for id, c in pairs(C.CLASSES) do CNAME[id] = c.name end end
end)

local askN = 0
while true do
	task.wait(0.2)
	local title = lp:GetAttribute("Title") == true
	set(gui, "Enabled", not title)
	if not title then
		local ses = State:GetAttribute("Session") or "boot"
		local inGame = lp:GetAttribute("InGame") == true
		local now = workspace:GetServerTimeNow()
		local n = State:GetAttribute("Heroes") or 0
		local it, mt = "", ""
		if ses == "over" then
			-- the results panel (NaranxiaBattleHUD) carries the countdown when it is shown
			-- hd-quality4: a player who waits in the lobby is told what happens there
			if lp:GetAttribute("ResultsShown") then it = ""
			elseif inGame then it = "Back to the lobby in " .. math.max(0, math.ceil((State:GetAttribute("LobbyAt") or 0) - now)) .. " s"
			else it = "The castle has fallen! A new battle starts soon" end
		elseif not inGame then
			if ses == "idle" then it = "Walk into the portal to play!"
			elseif ses == "run" then
				local w = State:GetAttribute("Wave") or 0
				if State:GetAttribute("Phase") == "rest" then it = "Wave " .. (w + 1) .. " in " .. (State:GetAttribute("Timer") or 0) .. " s: walk into the portal!"
				else it = "Wave " .. w .. " is on: walk into the portal!" end
			else it = "A new world is rising..." end
		end
		local rs = lp:GetAttribute("Respawn") or 0
		if inGame and ses == "run" and rs > now then mt = "Back in " .. math.ceil(rs - now) end
		-- no hero yet though the title is closed (Play pressed while the server was still starting): ask again every two seconds
		if not inGame and (lp:GetAttribute("HeroId") or 0) == 0 then
			askN += 1
			if askN % 10 == 0 then Cmd:FireServer("play") end
		end
		set(info, "Text", it)
		set(mid, "Text", mt)
		-- the portal's sign: in the lobby while the portal is open, not under an altar's panel; its arrow bobs
		if portalSign then
			local on = not inGame and (ses == "idle" or ses == "run") and (lp:GetAttribute("HeroId") or 0) ~= 0 and not lp:GetAttribute("HeroMenu")
			set(portalSign, "Enabled", on)
			if on then portalSign.Arrow.Position = UDim2.fromOffset(0, 66 + ((math.floor(os.clock() * 2.4) % 2 == 0) and 0 or 8)) end
		end
		local m = inGame and hero() or nil
		set(lifeBg, "Visible", m ~= nil)
		if m then
			local hp, mx = m:GetAttribute("HP") or 0, math.max(1, m:GetAttribute("MaxHP") or 1)
			local f = math.clamp(hp / mx, 0, 1)
			lifeFill.Size = UDim2.new(f, 0, 1, 0)
			set(lifeFill, "BackgroundColor3", (f < 0.3) and Color3.fromRGB(220, 70, 60) or Color3.fromRGB(90, 200, 90))
			local t = lp:GetAttribute("Class") or m:GetAttribute("Type") or ""
			set(lifeT, "Text", tostring(math.ceil(hp))) -- KIDS: his life as one number (class and kills are on the card and at the top)
		end
	end
end
