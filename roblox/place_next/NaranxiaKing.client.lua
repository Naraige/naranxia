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
local LOBT -- when he last jumped: the view turns to the lobby's portal once the lobby is there (it streams in)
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
	-- hd-perf3: the units' shared list knows him by his Id (no scan)
	if KNET then
		local m = KNET.model(id)
		if m and m.Parent == G.Units then KM, KID = m, id return m end
	end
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
		-- KIDS: the button held keeps striking (HOLD, read every frame below)
		if lp:GetAttribute("InGame") then strike = true; HOLD = true; HOLDT = os.clock() + 0.3 end
	end
end)
-- PARRY: a quick right click (under 0.22 s, the pointer moved under 8 px) raises the King's guard (game king-view.js kingViewMouse)
UIS.InputBegan:Connect(function(io, gpe)
	if io.UserInputType == Enum.UserInputType.MouseButton2 and not gpe and active() then KPRYT, KPRYP = os.clock(), UIS:GetMouseLocation() end
end)
UIS.InputEnded:Connect(function(io)
	if io.UserInputType == Enum.UserInputType.MouseButton1 then HOLD = false end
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
	-- hd-perf3: the units' boxes are moved from the packets (NaranxiaUnitNet) before the camera reads the hero's
	if KNET == nil then
		local mod = game.ReplicatedStorage:FindFirstChild("NaranxiaUnitNet")
		local ok, v = pcall(require, mod)
		KNET = (mod and ok and type(v) == "table") and v or false
	end
	if KNET then KNET.ensure() end
	-- right drag turns and tilts the view (mouse position read every frame: works whatever the mouse is over)
	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		local m = UIS:GetMouseLocation()
		if KLAST then local d = m - KLAST yaw -= d.X * 0.006; pitch = math.clamp(pitch + d.Y * 0.004, math.rad(8), math.rad(70)) end
		KLAST = m
	else KLAST = nil end
	local m = king()
	if not m then
		if AIMON then AIMON = false; AIMZ = nil; AIMP.CFrame = CFrame.new(0, -500, 0) end -- KIDS: no mark while he is down
		return
	end
	-- the camera follows the server's unit with the easing of its drawn body; a jump (the portal, a respawn) is taken at once
	local tp = m:GetPivot().Position
	local jumped = not SM or (tp - SM).Magnitude > 24
	if jumped then SM = tp else SM = SM:Lerp(tp, 1 - math.exp(-dt * 10)) end
	-- he arrives in the lobby: the view turns to the portal in its middle, the way in (the King: no Play button, the portal)
	-- The lobby streams out while he fights far from it: back from a battle it is not there yet at the jump, so the turn waits for it.
	if jumped then LOBT = os.clock() end
	if LOBT then
		local L0 = workspace:FindFirstChild("NaranxiaLobby")
		local c0 = L0 and L0:GetAttribute("Centre")
		if c0 then
			LOBT = nil
			local dx, dz = c0.X - tp.X, c0.Z - tp.Z
			local d2 = dx * dx + dz * dz
			if d2 > 16 and d2 < 150 * 150 then yaw = math.atan2(-dx, -dz); pitch = math.rad(8) end -- as level as the view goes: the portal's words are in it
		elseif lp:GetAttribute("InGame") or os.clock() - LOBT > 6 then
			LOBT = nil
		end
	end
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
	-- KIDS HOLD: while the left button stays down the blow is asked again every 0.15 s. The server paces the blows at the class's own
	-- attack period (a request that comes while the blow is not ready is dropped), so the hero strikes as fast as his class can.
	if HOLD then
		if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or not lp:GetAttribute("InGame") then HOLD = false
		elseif os.clock() >= HOLDT then strike = true; HOLDT = os.clock() + 0.15 end
	end
	-- KIDS AIM: the blow, the shot and the abilities turn to the nearest of the dead within the class's reach, in a wide cone before
	-- the view (about 78 degrees each side; one that touches him counts whatever the side). Looked for 7 times a second, in the battle
	-- only. AIMYAW goes with "hdrive" when he strikes; the player attribute AimYaw is what NaranxiaBattleHUD sends with "hskill".
	-- A gold square on the ground marks the one he will hit.
	AIMT = (AIMT or 0) - dt
	if AIMT <= 0 then
		AIMT = 0.15
		AIMZ, AIMYAW = nil, yaw
		if lp:GetAttribute("InGame") then
			if AIMC ~= lp:GetAttribute("Class") then
				AIMC = lp:GetAttribute("Class")
				AIMR = 16
				local okc, CL = pcall(require, game.ReplicatedStorage:WaitForChild("NaranxiaClasses"))
				local c = okc and type(CL) == "table" and CL.CLASSES and CL.CLASSES[AIMC]
				AIMM = not (c and c.base and c.base.range and c.base.range >= 100) -- melee turns to the nearest one all round (a child hit from behind hits back)
				if c and c.base and c.base.range then AIMR = (c.base.range >= 100) and (c.base.range * 0.1 + 8) or (c.base.range * 0.1 + 13) end
			end
			local fx, fz = -math.sin(yaw), -math.cos(yaw)
			local bd = (AIMR or 16) ^ 2
			local F, FN = nil, 0
			if KNET then F, FN = KNET.foes() end
			if F then
				-- hd-perf3: the shared list of the dead (no GetChildren, no attribute read for every unit, seven times a second)
				for i = 1, FN do
					local e = F[i]
					local qx, qy, qz = KNET.pos(e)
					local dx, dz = qx - tp.X, qz - tp.Z
					local d2 = dx * dx + dz * dz
					if d2 < bd and math.abs(qy - tp.Y) < 24 and (AIMM or d2 < 49 or dx * fx + dz * fz > 0.2 * math.sqrt(d2)) then
						bd = d2
						AIMZ, AIMYAW = e.m, math.atan2(-dx, -dz)
					end
				end
			else
				for _, z in ipairs(G.Units:GetChildren()) do
					if z:GetAttribute("Team") == "zombie" then
						local q = z:GetPivot().Position
						local dx, dz = q.X - tp.X, q.Z - tp.Z
						local d2 = dx * dx + dz * dz
						if d2 < bd and math.abs(q.Y - tp.Y) < 24 and (AIMM or d2 < 49 or dx * fx + dz * fz > 0.2 * math.sqrt(d2)) then
							bd = d2
							AIMZ, AIMYAW = z, math.atan2(-dx, -dz)
						end
					end
				end
			end
		end
		local ay = math.floor((AIMYAW % 6.2832) * 100 + 0.5) / 100
		if lp:GetAttribute("AimYaw") ~= ay then lp:SetAttribute("AimYaw", ay) end
	end
	if AIMZ and AIMZ.Parent then
		if not AIMP then
			AIMP = Instance.new("Part")
			AIMP.Name = "NaranxiaAim"; AIMP.Anchored = true; AIMP.CanCollide = false; AIMP.CanQuery = false; AIMP.CanTouch = false; AIMP.CastShadow = false
			AIMP.Material = Enum.Material.Neon; AIMP.Color = Color3.fromRGB(255, 214, 80); AIMP.Transparency = 0.35; AIMP.Size = Vector3.new(5, 0.25, 5)
			AIMP.Parent = workspace
		end
		AIMP.CFrame = CFrame.new(AIMZ:GetPivot().Position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, os.clock() * 2, 0)
		AIMON = true
	elseif AIMON then
		AIMON = false
		AIMP.CFrame = CFrame.new(0, -500, 0)
	end
	if sendT <= 0 and (strike or (v - lastV).Magnitude > 0.04 or (v.Magnitude > 0 and keepT <= 0)) then
		sendT, keepT = 0.1, 0.25
		Cmd:FireServer("hdrive", v.X, v.Y, strike, ((strike and AIMYAW) or yaw) % 6.2832)
		strike = false
		lastV = v
	end
	-- KCAMCOLL: when a wall stands between the King and the camera, the camera climbs over it (the game looks into the courtyard
	-- from above, walls and all); only if no height clears it does it come in front of the wall
	-- the camera's ray skips the units and their drawn bodies; the filter is set once, not rebuilt every frame
	-- KIDS: the ray skips the gates too (a hero who walks under one keeps his view: no jump over the wall); the list is made again
	-- every two seconds, as gates are built and fall
	if not RPSET or os.clock() - RPSET > 2 then
		local lk = workspace:FindFirstChild("NaranxiaUnitLooks")
		if lk then
			RPSET = os.clock()
			local list = { G.Units, lk }
			local S = G:FindFirstChild("Structures")
			if S then for _, s in ipairs(S:GetChildren()) do if string.sub(s.Name, 1, 4) == "gate" then list[#list + 1] = s end end end
			rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = list
		end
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
	-- KIDS: a wall close behind him brings the view in before it rather than up to a top view, while that leaves him 5 studs of room
	if not campos then
		local o = offAt(pitch, dist)
		local hit = workspace:Raycast(head, o, rpc)
		if hit and (hit.Position - head).Magnitude > 6.5 then campos = hit.Position - o.Unit * 1.5 end
	end
	if not campos then
		for _, pp in ipairs({ pitch + 0.3, pitch + 0.6, 1.0, 1.3 }) do
			local o = offAt(pp, dist * 0.6)
			if not workspace:Raycast(head, o, rpc) then campos = head + o break end
		end
	end
	if not campos then local o = offAt(pitch, dist) local hit = workspace:Raycast(head, o, rpc) campos = hit and (hit.Position - o.Unit * 1.5) or (head + o) end
	-- hd-quality4: in the lobby only the floor, the walls and the towers stop the ray (roofs and decor do not): the view is pulled in along
	-- its own line until it is inside the yard's box (attributes Centre and Yard of the lobby model, NaranxiaLobby)
	if not lp:GetAttribute("InGame") then
		if not KLOB or KLOB.Parent ~= workspace then KLOB = workspace:FindFirstChild("NaranxiaLobby") end
		local c0, yd = KLOB and KLOB:GetAttribute("Centre"), KLOB and KLOB:GetAttribute("Yard")
		if c0 and yd then
			local o = campos - head
			local t = 1
			local bx, bz = c0.X + (o.X > 0 and yd.X or -yd.X), c0.Z + (o.Z > 0 and yd.Z or -yd.Z)
			if o.X ~= 0 and (bx - head.X) / o.X < t then t = (bx - head.X) / o.X end
			if o.Z ~= 0 and (bz - head.Z) / o.Z < t then t = (bz - head.Z) / o.Z end
			if o.Y > 0 and (c0.Y + yd.Y - head.Y) / o.Y < t then t = (c0.Y + yd.Y - head.Y) / o.Y end
			if t < 1 then campos = head + o * math.max(0.25, t) end
		end
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(campos, head)
end)
