-- The King is walked by the player (game: keys move the King, left click strikes, right drag turns the view);
-- the Build tab shows the kingdom from above.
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
local sendT, lastV = 0, Vector2.zero
local strike = false
-- KINGCACHE: the King's unit and his look are remembered while they stand, instead of scanning every unit each frame
local KM, KL
local function king()
	if KM and KM.Parent == G.Units then return KM end
	KM = nil
	for _, m in ipairs(G.Units:GetChildren()) do if m:GetAttribute("Type") == "king" and m:GetAttribute("Team") == "player" then KM = m return m end end
end
local function kingLook(m)
	if KL and KL.Parent and (KL:GetPivot().Position - m:GetPivot().Position).Magnitude < 30 then return KL end
	KL = nil
	local V = workspace:FindFirstChild("NaranxiaUnitLooks")
	local best, bd = nil, 30
	if V then for _, l in ipairs(V:GetChildren()) do if l.Name == "king" then local d = (l:GetPivot().Position - m:GetPivot().Position).Magnitude if d < bd then best, bd = l, d end end end end
	KL = best
	return best
end
local function active() return lp:GetAttribute("KingCam") and not lp:GetAttribute("Title") and not lp:GetAttribute("Dragon") and not lp:GetAttribute("Picking") end
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or not active() then return end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then
		-- a click on a unit or a building selects it (handled by the HUD); elsewhere the King strikes
		rp.FilterDescendantsInstances = { G.Units, G.Structures }
		local ml = UIS:GetMouseLocation()
		local r = cam:ViewportPointToRay(ml.X, ml.Y)
		if not workspace:Raycast(r.Origin, r.Direction * 500, rp) then strike = true end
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
	if active() and os.clock() - t < 0.22 and math.abs(m.X - p.X) + math.abs(m.Y - p.Y) < 8 then Cmd:FireServer("skill", "parry") end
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
	if not told and NX:WaitForChild("State"):GetAttribute("Founded") then tell() end
	local m = king()
	if not m then return end
	local look = kingLook(m)
	local p = (look and look:GetPivot().Position or m:GetPivot().Position) + Vector3.new(0, 6, 0)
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
	sendT -= dt
	if strike or (sendT <= 0 and (v.Magnitude > 0 or lastV.Magnitude > 0)) then
		sendT = 0.1
		Cmd:FireServer("kdrive", v.X, v.Y, strike)
		strike = false
		lastV = v
	end
	-- KCAMCOLL: when a wall stands between the King and the camera, the camera climbs over it (the game looks into the courtyard
	-- from above, walls and all); only if no height clears it does it come in front of the wall
	local excl = {}
	local g = workspace:FindFirstChild("Game") if g and g:FindFirstChild("Units") then table.insert(excl, g.Units) end
	local lk = workspace:FindFirstChild("NaranxiaUnitLooks") if lk then table.insert(excl, lk) end
	local rpc = RaycastParams.new() rpc.FilterType = Enum.RaycastFilterType.Exclude rpc.FilterDescendantsInstances = excl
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
