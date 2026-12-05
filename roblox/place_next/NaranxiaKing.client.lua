-- The hero's view and control (the King's third-person view of the game, input/king-view.js, given to every player): keys walk the
-- player's own unit (the one whose Id is his attribute HeroId), left click strikes, right drag turns the view, a quick right click
-- raises his guard. The walk goes to the server as "hdrive": when it changes, on a blow, or every 0.25 s while it lasts; 10 a second at most.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunS = game:GetService("RunService")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local Cmd = NX:WaitForChild("Cmd")
local G = workspace:WaitForChild("Game")
local cam = workspace.CurrentCamera
local yaw, pitch, dist = 0, 0.3, 30 -- the game's King view (input/king-view.js): 7.5 tiles back, 0.3 rad, looking at his shoulders 2.6 tiles up
local LIFT = 0 -- p (his look's centre + 6) is already 10.4 studs (2.6 tiles) over his feet
local sendT, keepT, lastV = 0, 0, Vector2.zero
local strike = false
-- HEROCACHE: the player's own unit is remembered while it stands; while it is not there (fallen, or not streamed in yet) the units
-- are searched five times a second at most
local KM, KID, KSCAN = nil, 0, 0
local SM -- the eased spot the camera looks at (the drawn bodies follow the server's ten moves a second with the same easing)
local function king()
	local id = lp:GetAttribute("HeroId") or 0
	if id == 0 then KM = nil return nil end
	if KM and KID == id and KM.Parent == G.Units then return KM end
	KM = nil
	local c = os.clock()
	if c - KSCAN < 0.2 then return nil end
	KSCAN = c
	for _, m in ipairs(G.Units:GetChildren()) do if m:GetAttribute("Id") == id then KM, KID = m, id return m end end
end
local function active() return not lp:GetAttribute("Title") and not lp:GetAttribute("Dragon") and (lp:GetAttribute("HeroId") or 0) ~= 0 and not lp:GetAttribute("HeroMenu") end
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or not active() then return end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then
		-- every left click no menu took is a blow (in the battle; nobody fights in the lobby)
		if lp:GetAttribute("InGame") then strike = true end
	end
end)
-- PARRY: a quick right click (under 0.22 s, the pointer moved under 8 px) raises the King's guard (game king-view.js kingViewMouse)
UIS.InputBegan:Connect(function(io, gpe)
	if io.UserInputType == Enum.UserInputType.MouseButton2 and not gpe and active() then KPRYT, KPRYP = os.clock(), UIS:GetMouseLocation() end
end)
UIS.InputEnded:Connect(function(io)
	if io.UserInputType ~= Enum.UserInputType.MouseButton2 or not KPRYT then return end
	local t, p = KPRYT, KPRYP
	KPRYT = nil
	local m = UIS:GetMouseLocation()
	if active() and os.clock() - t < 0.22 and math.abs(m.X - p.X) + math.abs(m.Y - p.Y) < 8 then Cmd:FireServer("hskill", "parry") end
end)
UIS.InputChanged:Connect(function(io, gpe)
	if not active() then return end
	if false then -- (the right drag is read every frame below)
		yaw -= io.Delta.X * 0.006; pitch = math.clamp(pitch + io.Delta.Y * 0.004, math.rad(8), math.rad(70))
	elseif io.UserInputType == Enum.UserInputType.MouseWheel and not gpe then
		dist = math.clamp(dist * (io.Position.Z > 0 and 0.88 or 1.14), 14, 120)
	end
end)
-- the first time the King's view opens, the game says how it works (king-view.js), 7 s under the King's bar
local told = false
local function tell()
	told = true
	do return end -- the HUD's own strip says it once (NaranxiaClient help, which follows the Help setting): no second copy
	local g = Instance.new("ScreenGui"); g.Name = "NaranxiaKingHint"; g.ResetOnSpawn = false; g.DisplayOrder = 5; g.Parent = lp:WaitForChild("PlayerGui")
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0, 0); l.Position = UDim2.new(0, 376, 0, 152); -- right of the quest panel, as in the game l.AutomaticSize = Enum.AutomaticSize.X; l.Size = UDim2.new(0, 0, 0, 30)
	l.BackgroundColor3 = Color3.fromRGB(18, 20, 28); l.BackgroundTransparency = 0.25; l.BorderSizePixel = 0
	l.Font = Enum.Font.BuilderSansMedium; l.TextSize = 18; l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = "  Keys walk the King, left click strikes, right-drag turns the view. Build menu: view from above  "
	l.Parent = g
	task.delay(7, function() g:Destroy() end)
end
RunS.RenderStepped:Connect(function(dt)
	if not active() then return end
	-- right drag turns and tilts the view (mouse position read every frame: works whatever the mouse is over)
	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local m = UIS:GetMouseLocation()
		if KLAST then local d = m - KLAST yaw -= d.X * 0.006; pitch = math.clamp(pitch + d.Y * 0.004, math.rad(8), math.rad(70)) end
		KLAST = m
	else KLAST = nil end
	local m = king()
	if not m then return end
	-- the camera follows the server's unit with the easing of its drawn body; a jump (the portal, a respawn) is taken at once
	local tp = m:GetPivot().Position
	if not SM or (tp - SM).Magnitude > 24 then SM = tp else SM = SM:Lerp(tp, 1 - math.exp(-dt * 10)) end
	local p = SM + Vector3.new(0, 10.4, 0) -- his shoulders, 2.6 tiles over his feet
	local v = Vector2.zero
	if not UIS:GetFocusedTextBox() then
		local fwd = Vector2.new(-math.sin(yaw), -math.cos(yaw))
		local right = Vector2.new(math.cos(yaw), -math.sin(yaw))
		-- the camera keys of the player's bindings (W A S D, turn Z X; Q and E select the army and the peasants in the game)
		KNP = KNP or require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
		KKD = KKD or function(a) for _, c in ipairs(KNP.combos(KNP.key(a))) do if c[1] and UIS:IsKeyDown(c[1]) then return true end end return false end
		local kd = KKD
		if kd("up") or UIS:IsKeyDown(Enum.KeyCode.Up) then v += fwd end
		if kd("down") or UIS:IsKeyDown(Enum.KeyCode.Down) then v -= fwd end
		if kd("right") or UIS:IsKeyDown(Enum.KeyCode.Right) then v += right end
		if kd("left") or UIS:IsKeyDown(Enum.KeyCode.Left) then v -= right end
		if kd("rotL") then yaw += 1.6 * dt end
		if kd("rotR") then yaw -= 1.6 * dt end
	end
	if v.Magnitude > 0 then v = v.Unit end
	-- HDRIVE: sent when the walk changes or a blow is asked, 10 times a second at most; a steady walk is said again every 0.25 s
	-- (the server drops a walk it has not heard of for 0.6 s); standing still sends nothing. The yaw turns the hero when he strikes.
	sendT -= dt
	keepT -= dt
	if sendT <= 0 and (strike or (v - lastV).Magnitude > 0.04 or (v.Magnitude > 0 and keepT <= 0)) then
		sendT, keepT = 0.1, 0.25
		Cmd:FireServer("hdrive", v.X, v.Y, strike, yaw % 6.2832)
		strike = false
		lastV = v
	end
	-- KCAMCOLL: when a wall stands between the King and the camera, the camera climbs over it (the game looks into the courtyard
	-- from above, walls and all); only if no height clears it does it come in front of the wall
	-- the camera's ray skips the units and their drawn bodies; the filter is set once, not rebuilt every frame
	if not RPSET then
		local lk = workspace:FindFirstChild("NaranxiaUnitLooks")
		if lk then RPSET = true; rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { G.Units, lk } end
	end
	local rpc = rp
	local head = p + Vector3.new(0, LIFT, 0)
	local campos
	-- the game's camRoom: a building in the King's back brings the camera in; only when even close it is blocked does it climb
	local function offAt(pp, d) return Vector3.new(math.sin(yaw) * math.cos(pp), math.sin(pp), math.cos(yaw) * math.cos(pp)) * d end
	for _, d in ipairs({ dist, dist * 0.8, dist * 0.62, dist * 0.46, dist * 0.32 }) do
		local o = offAt(pitch, d)
		if not workspace:Raycast(head, o, rpc) then campos = head + o break end
	end
	if not campos then
		for _, pp in ipairs({ pitch + 0.3, pitch + 0.6, 1.0, 1.3 }) do
			local o = offAt(pp, dist * 0.6)
			if not workspace:Raycast(head, o, rpc) then campos = head + o break end
		end
	end
	if not campos then local o = offAt(pitch, dist) local hit = workspace:Raycast(head, o, rpc) campos = hit and (hit.Position - o.Unit * 1.5) or (head + o) end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(campos, head)
end)
