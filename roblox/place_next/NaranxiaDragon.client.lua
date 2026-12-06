-- Flying the dragon, as the game flies it (rendering/dragon-rider.js fly, dragonBar): the mouse steers (left / right turns, up / down
-- climbs and dives), W (or Up) pushes and S (or Down) brakes, Space takes off and climbs, the left button breathes fire while the
-- breath is not overheated; E throws a fireball where the breath would land, R roars, Q dives, U opens the skills (B too).
-- The rider's machine flies it (no delay in the hands) and sends where it is ten times a second; every machine draws the breath.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunS = game:GetService("RunService")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local Cmd = NX:WaitForChild("Cmd")
local G = workspace:WaitForChild("Game")
local cam = workspace.CurrentCamera
local DR = require(game.ReplicatedStorage:WaitForChild("NaranxiaDragonRig"))
DR.MOUTH = DR.MOUTH or {}
DR.RIGS = DR.RIGS or {}
local TS4, DRK = 4, DR.DRK
-- HEROES3: a class dragon lives among the units' models (Game.Units); the kingdom's own dragon in Game.
-- DRS: every dragon streamed in. MY: the player's own, looked for five times a second at most while it is not there.
local DRS = {}
local function watchD(m) if m:IsA("Model") and m:GetAttribute("Kind") == "Dragon" then DRS[m] = true end end
for _, m in ipairs(G:GetChildren()) do watchD(m) end
G.ChildAdded:Connect(function(m) task.wait() watchD(m) end)
task.spawn(function()
	local U = G:WaitForChild("Units")
	for _, m in ipairs(U:GetChildren()) do watchD(m) end
	U.ChildAdded:Connect(function(m) task.wait() watchD(m) end)
end)
local MY, MYT = nil, 0
local function myDragon()
	if MY and MY:IsDescendantOf(G) then return MY end
	MY = nil
	local c = os.clock()
	if c - MYT < 0.2 then return nil end
	MYT = c
	for m in pairs(DRS) do if m:IsDescendantOf(G) and m:GetAttribute("Rider") == lp.Name then MY = m return m end end
	return nil
end
-- the breath of every dragon: flames from the mouth (the game's model, NaranxiaDragonLook) to where the server burns, in its flame's colour
local fires = {}
local function fireFor(m)
	local f = fires[m]
	if f then return f end
	local a = Instance.new("Part")
	a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.Transparency = 1; a.Size = Vector3.new(1, 1, 1); a.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/fire_main.dds"
	e.LightEmission = 1; e.Size = NumberSequence.new(3, 7); e.Lifetime = NumberRange.new(0.4, 0.6); e.Speed = NumberRange.new(60, 80); e.Rate = 0
	e.SpreadAngle = Vector2.new(8, 8); e.Parent = a
	local burn = Instance.new("Part")
	burn.Anchored = true; burn.CanCollide = false; burn.CanQuery = false; burn.Transparency = 1; burn.Size = Vector3.new(1, 1, 1); burn.Parent = workspace
	local e2 = e:Clone(); e2.Speed = NumberRange.new(6, 10); e2.SpreadAngle = Vector2.new(180, 180); e2.Size = NumberSequence.new(4, 8); e2.Parent = burn
	local L = Instance.new("PointLight"); L.Range = 30; L.Brightness = 0; L.Parent = burn
	f = { a = a, e = e, b = burn, e2 = e2, L = L, col = nil }
	fires[m] = f
	return f
end
local function fireCol(f, c)
	if f.col == c then return end
	f.col = c
	local h, s, v = c:ToHSV()
	local hot = Color3.fromHSV(h, s * 0.45, math.min(1, v * 1.1))
	f.e.Color = ColorSequence.new(hot, c); f.e2.Color = ColorSequence.new(hot, c); f.L.Color = c
end
-- the rider's state (dragon-rider.js V and V.P); positions in studs, speeds in studs a second, yaw as the game's (x = sin, z = cos)
local V = { P = nil, fire = false, heat = 0, over = false, sta = 100, sendT = 0, dist = 21 * TS4, vmx = 0, vmy = 0, eK = false, rK = false, qK = false, panel = false }
local camYaw, camPitch, camDist = 0, 0.3, 21 * TS4
DR.LOCAL = nil
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function damp(a, b, k, dt) return a + (b - a) * (1 - math.exp(-k * dt)) end
local function angd(a, b)
	local d = (b - a) % (2 * math.pi)
	if d > math.pi then d -= 2 * math.pi end
	return d
end
local rpG = RaycastParams.new(); rpG.FilterType = Enum.RaycastFilterType.Exclude
local function gh(x, z)
	local ex = {}
	for _, it in ipairs({ G:FindFirstChild("Units"), workspace:FindFirstChild("NaranxiaDragonLooks"), workspace:FindFirstChild("NaranxiaUnitLooks") }) do ex[#ex + 1] = it end
	rpG.FilterDescendantsInstances = ex
	local h = workspace:Raycast(Vector3.new(x, 3000, z), Vector3.new(0, -6000, 0), rpG)
	return h and h.Position.Y or 0
end
-- the counts of the rider's skills (game: prUp) from what the server tells
local function U(k) return lp:GetAttribute(k) or 0 end
-- the mouse: with the pointer out it is where the pointer is; locked (no pointer while he flies, NaranxiaMouse) its moves push a
-- cursor of its own that stays where it was left, as the game's pointer does (a small sight shows it)
UIS.InputChanged:Connect(function(io)
	if not lp:GetAttribute("Dragon") or io.UserInputType ~= Enum.UserInputType.MouseMovement then return end
	if UIS.MouseBehavior ~= Enum.MouseBehavior.Default then
		local vs = cam.ViewportSize
		V.vmx = clamp(V.vmx + io.Delta.X / (vs.X * 0.5), -1, 1)
		V.vmy = clamp(V.vmy + io.Delta.Y / (vs.Y * 0.5), -1, 1)
	end
end)
local function mouseXY()
	if UIS.MouseBehavior == Enum.MouseBehavior.Default then
		local ml, vs = UIS:GetMouseLocation(), cam.ViewportSize
		return clamp(ml.X / vs.X * 2 - 1, -1, 1), clamp(ml.Y / vs.Y * 2 - 1, -1, 1)
	end
	return V.vmx, V.vmy
end
local function kd(...) if UIS:GetFocusedTextBox() then return false end for _, k in ipairs({ ... }) do if UIS:IsKeyDown(k) then return true end end return false end
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or not lp:GetAttribute("Dragon") then return end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then V.fire = true end
end)
UIS.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.MouseButton1 then V.fire = false end end)
UIS.InputChanged:Connect(function(io, gpe)
	if gpe or not lp:GetAttribute("Dragon") or io.UserInputType ~= Enum.UserInputType.MouseWheel then return end
	V.dist = clamp(V.dist * (io.Position.Z < 0 and 1.12 or 1 / 1.12), 11 * TS4, 40 * TS4)
end)

-- the rider's gauges, under the top bar (dragonBar): stamina and breath heat, level and the keys E and R, the dive
local hud = lp:WaitForChild("PlayerGui"):WaitForChild("NaranxiaHUD", 60)
local gauges = Instance.new("Frame")
gauges.Name = "DragonBar"; gauges.BackgroundTransparency = 1; gauges.AnchorPoint = Vector2.new(0.5, 0); gauges.Position = UDim2.new(0.5, 0, 0, 44)
gauges.Size = UDim2.fromOffset(2 * 120 + 6, 70); gauges.Visible = false; gauges.Parent = hud
local function barAt(x, y, w)
	local bg = Instance.new("Frame"); bg.Position = UDim2.fromOffset(x - 1, y - 1); bg.Size = UDim2.fromOffset(w + 2, 13); bg.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	bg.BackgroundTransparency = 0.18; bg.BorderSizePixel = 0; bg.Parent = gauges
	local tr = Instance.new("Frame"); tr.Position = UDim2.fromOffset(1, 1); tr.Size = UDim2.fromOffset(w, 11); tr.BackgroundColor3 = Color3.fromRGB(35, 38, 46); tr.BorderSizePixel = 0; tr.Parent = bg
	local fl = Instance.new("Frame"); fl.Size = UDim2.new(0, 0, 1, 0); fl.BorderSizePixel = 0; fl.Parent = tr
	local hi = Instance.new("Frame"); hi.Size = UDim2.new(1, 0, 0, 2); hi.BorderSizePixel = 0; hi.Parent = fl
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Position = UDim2.fromOffset(4, 0); t.Size = UDim2.new(1, -4, 1, 0); t.Font = Enum.Font.GothamBold
	t.TextSize = 9; t.TextColor3 = Color3.fromRGB(255, 246, 220); t.TextXAlignment = Enum.TextXAlignment.Left; t.ZIndex = 2; t.Parent = tr
	return { fl = fl, hi = hi, t = t, w = w }
end
local function setBar(b, v, txt, c1, c2)
	b.fl.Size = UDim2.new(clamp(v, 0, 100) / 100, 0, 1, 0); b.fl.BackgroundColor3 = c1; b.hi.BackgroundColor3 = c2; b.t.Text = txt
end
local W = 120
local bSta, bHeat, bLvl = barAt(0, 0, W), barAt(W + 6, 0, W), barAt(0, 15, W)
local keysBox = Instance.new("Frame"); keysBox.Position = UDim2.fromOffset(W + 5, 14); keysBox.Size = UDim2.fromOffset(W + 2, 25); keysBox.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
keysBox.BackgroundTransparency = 0.18; keysBox.BorderSizePixel = 0; keysBox.Parent = gauges
local function keyLine(y)
	local t = Instance.new("TextLabel"); t.BackgroundTransparency = 1; t.Position = UDim2.fromOffset(4, y); t.Size = UDim2.new(1, -6, 0, 11); t.Font = Enum.Font.GothamBold
	t.TextSize = 9; t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = keysBox
	return t
end
local kE, kR = keyLine(2), keyLine(13)
local diveBox = Instance.new("Frame"); diveBox.Position = UDim2.fromOffset(-1, 42); diveBox.Size = UDim2.fromOffset(2 * W + 8, 12); diveBox.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
diveBox.BackgroundTransparency = 0.18; diveBox.BorderSizePixel = 0; diveBox.Parent = gauges
local kQ = Instance.new("TextLabel"); kQ.BackgroundTransparency = 1; kQ.Position = UDim2.fromOffset(5, 0); kQ.Size = UDim2.new(1, -6, 1, 0); kQ.Font = Enum.Font.GothamBold
kQ.TextSize = 9; kQ.TextXAlignment = Enum.TextXAlignment.Left; kQ.TextColor3 = Color3.fromRGB(232, 224, 200); kQ.Parent = diveBox
-- the sight: where the mouse steers from (the game's own pointer)
local sight = Instance.new("Frame"); sight.AnchorPoint = Vector2.new(0.5, 0.5); sight.Size = UDim2.fromOffset(10, 10); sight.BackgroundTransparency = 1; sight.Visible = false
local sk = Instance.new("UIStroke"); sk.Color = Color3.fromRGB(255, 236, 170); sk.Thickness = 2; sk.Parent = sight
local sc2 = Instance.new("UICorner"); sc2.CornerRadius = UDim.new(1, 0); sc2.Parent = sight
sight.Parent = hud
local DSTAGES = DR.STAGES
local function cdTxt(at, n, nm)
	if n <= 0 then return nm .. " locked (U)" end
	local left = (at or 0) - workspace:GetServerTimeNow()
	return left > 0 and (nm .. " " .. math.ceil(left) .. " s") or (nm .. " ready")
end

local ringN, ringT = -1, 0 -- RINGRACE: the ring to take (the dragon's attribute "Ring", 0 = no race) and when the rings were last dressed
-- the game's fly(dt, keys), in studs
local function fly(dt, m, rig)
	local P = V.P
	local spm = rig and rig.spm or 6
	local foot = (rig and rig.cy or 1.9) * spm
	local mx, my = mouseXY()
	mx = math.abs(mx) < 0.07 and 0 or (mx - math.sign(mx) * 0.07) / 0.93
	my = math.abs(my) < 0.07 and 0 or (my - math.sign(my) * 0.07) / 0.93
	local ag = 1 + 0.08 * U("DWing")
	local up = kd(Enum.KeyCode.W, Enum.KeyCode.Up)
	local dn = kd(Enum.KeyCode.S, Enum.KeyCode.Down)
	local sp = kd(Enum.KeyCode.Space)
	if V.panel then up, dn, sp, mx, my = false, false, false, 0, 0 end
	local g = gh(P.x, P.z)
	if P.fly then
		local boost = up and V.sta > 0
		V.sta = boost and math.max(0, V.sta - 26 * dt / ag) or math.min(100, V.sta + 16 * dt)
		P.turn = damp(P.turn, -mx * 1.5 * ag, 5, dt)
		P.yaw += P.turn * dt
		P.pit = damp(P.pit, clamp(-my * 0.75 + (sp and 0.35 or 0), -0.8, 0.65), 3.5, dt)
		P.spd = damp(P.spd, ((boost and 25 or (dn and 8 or 15)) - math.sin(P.pit) * 9) * ag * TS4, 1.4, dt)
		P.roll = damp(P.roll, clamp(-P.turn * 0.55, -0.7, 0.7), 4, dt)
		P.boost = boost
		local ch = math.cos(P.pit) * P.spd
		P.vy = math.sin(P.pit) * P.spd
		P.x += math.sin(P.yaw) * ch * dt
		P.z += math.cos(P.yaw) * ch * dt
		P.y = math.min(g + 70 * TS4, P.y + P.vy * dt)
		if P.y < g + foot + 0.4 * TS4 then
			P.y = g + foot + 0.4 * TS4
			if dn or P.pit < -0.25 then P.fly = false; P.spd = 0 else P.pit = math.max(P.pit, 0.05) end
		end
	else
		P.boost = false
		V.sta = math.min(100, V.sta + 16 * dt)
		P.turn = damp(P.turn, -mx * 1.2, 5, dt)
		P.yaw += P.turn * dt
		P.pit = damp(P.pit, 0, 5, dt)
		P.roll = damp(P.roll, 0, 5, dt)
		P.spd = damp(P.spd, up and 4.5 * TS4 or 0, 4, dt)
		P.x += math.sin(P.yaw) * P.spd * dt
		P.z += math.cos(P.yaw) * P.spd * dt
		P.y = damp(P.y, gh(P.x, P.z) + foot, 10, dt)
		P.vy = 0
		if sp then P.fly = true; P.spd = 9 * TS4; P.pit = 0.4; P.y += 0.6 * TS4 end
	end
	P.yaw = (P.yaw + math.pi) % (2 * math.pi) - math.pi
	local firing = V.fire and not V.over and not V.panel
	local lungs = U("DLungs")
	if firing then
		V.heat = math.min(100, V.heat + 34 * dt / (1 + 0.18 * lungs))
		if V.heat >= 100 then V.over = true end
	else
		V.heat = math.max(0, V.heat - (V.over and 18 or 30) * (1 + 0.2 * lungs) * dt)
		if V.over and V.heat <= 30 then V.over = false end
	end
	-- the breath lands on the ground ahead: farther when the dragon flies higher
	local r = clamp((P.y - g) / TS4 * 1.4 + 5, 5, 16) * TS4
	local ax, az = P.x + math.sin(P.yaw) * r, P.z + math.cos(P.yaw) * r
	local aim = Vector3.new(ax, gh(ax, az), az)
	-- E a fireball a little beyond, R the roar, Q the dive (the server checks the skill and the cooldown)
	local e, rr, qq = kd(Enum.KeyCode.E), kd(Enum.KeyCode.R), kd(Enum.KeyCode.Q)
	if e and not V.eK and U("DBall") > 0 then
		local bx, bz = P.x + math.sin(P.yaw) * r * 1.4, P.z + math.cos(P.yaw) * r * 1.4
		Cmd:FireServer("dgs", "ball", Vector3.new(bx, gh(bx, bz), bz))
	end
	if rr and not V.rK and U("DRoar") > 0 then Cmd:FireServer("dgs", "roar") end
	if qq and not V.qK then Cmd:FireServer("dgs", "dive") end
	V.eK, V.rK, V.qK = e, rr, qq
	V.sendT -= dt
	if V.sendT <= 0 or firing ~= V.sentF then
		V.sendT = 0.1
		V.sentF = firing
		Cmd:FireServer("dg", Vector3.new(P.x, P.y, P.z), aim, (firing and 1 or 0) + (P.fly and 2 or 0), Vector3.new(P.yaw, P.pit, P.roll))
	end
	-- the camera: behind and above, turning with the dragon
	local a = math.min(1, dt * 5)
	camYaw += angd(camYaw, P.yaw + math.pi) * a
	camPitch += (clamp(0.3 - P.pit * 0.45, 0.1, 0.9) - camPitch) * a
	camDist += (V.dist - camDist) * a
	local tgt = Vector3.new(P.x, P.y + TS4, P.z)
	local cp = math.cos(camPitch)
	local pos = tgt + Vector3.new(math.sin(camYaw) * cp, math.sin(camPitch), math.cos(camYaw) * cp) * camDist
	local gy = gh(pos.X, pos.Z) + 2.5 * TS4
	if pos.Y < gy then pos = Vector3.new(pos.X, gy, pos.Z) end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 42
	cam.CFrame = CFrame.lookAt(pos, tgt)
	return firing
end

RunS.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	-- the breath of every dragon
	for m in pairs(DRS) do
		if not m:IsDescendantOf(G) then
			if not m:IsDescendantOf(game) then DRS[m] = nil end
		else
			local f = fireFor(m)
			local on = m:GetAttribute("Breath") and m.Parent ~= nil
			local mouth = DR.MOUTH[m]
			local aim = m:GetAttribute("Aim")
			if m == MY and V.P and V.aimL then aim = V.aimL; on = V.firing end
			if on and mouth and aim then
				fireCol(f, DR.flameColor(m:GetAttribute("Look") or 0, m:GetAttribute("Flame") or 0))
				f.a.CFrame = CFrame.lookAt(mouth.Position, aim)
				f.e.Rate = 120; f.b.CFrame = CFrame.new(aim); f.e2.Rate = 60; f.L.Brightness = 3
			else f.e.Rate = 0; f.e2.Rate = 0; f.L.Brightness = 0 end
		end
	end
	for m, f in pairs(fires) do
		if not m.Parent then
			f.e.Rate = 0; f.e2.Rate = 0; f.L.Brightness = 0
			if not DRS[m] then f.a:Destroy(); f.b:Destroy(); fires[m] = nil end
		end
	end
	if not lp:GetAttribute("Dragon") then
		gauges.Visible = false; sight.Visible = false
		V.P = nil; DR.LOCAL = nil
		return
	end
	local m = myDragon()
	gauges.Visible = m ~= nil
	if not m then V.P = nil; DR.LOCAL = nil; sight.Visible = false return end
	local rr = DR.RIGS[m]
	local rig = rr and rr.rig or nil
	if not V.P or V.P.m ~= m then
		local pv = m:GetPivot()
		local _, f = pv:ToEulerAnglesYXZ()
		local pose = m:GetAttribute("Pose")
		V.P = { m = m, x = pv.Position.X, y = pv.Position.Y, z = pv.Position.Z, yaw = f + math.pi, pit = 0, roll = 0, spd = 0, fly = pose == nil or pose.Z > 0.5, turn = 0, vy = 0 }
		camYaw = V.P.yaw + math.pi
		V.heat, V.over, V.sta = 0, false, 100
	end
	-- the server placed it (back from a fall, the lobby, a dive): the flight starts again from there
	local pv = m:GetPivot().Position
	if (Vector3.new(pv.X, 0, pv.Z) - Vector3.new(V.P.x, 0, V.P.z)).Magnitude > 160 then V.P.x, V.P.y, V.P.z = pv.X, pv.Y, pv.Z end
	V.firing = fly(dt, m, rig)
	local P = V.P
	local r = clamp((P.y - gh(P.x, P.z)) / TS4 * 1.4 + 5, 5, 16) * TS4
	local ax, az = P.x + math.sin(P.yaw) * r, P.z + math.cos(P.yaw) * r
	V.aimL = Vector3.new(ax, gh(ax, az), az)
	DR.LOCAL = { m = m, x = P.x, y = P.y, z = P.z, yaw = P.yaw, pit = P.pit, roll = P.roll, spd = P.spd, fly = P.fly, vy = P.vy, turn = P.turn,
		firing = V.firing, heat = V.heat, boost = P.boost }
	-- the sight
	local mx, my = mouseXY()
	local vs = cam.ViewportSize
	sight.Visible = UIS.MouseBehavior ~= Enum.MouseBehavior.Default and not V.panel
	sight.Position = UDim2.fromOffset((mx + 1) / 2 * vs.X, (my + 1) / 2 * vs.Y - 36)
	-- the gauges
	setBar(bSta, V.sta, "Stamina", Color3.fromRGB(47, 134, 176), Color3.fromRGB(127, 200, 232))
	setBar(bHeat, V.heat, V.over and "Overheated" or "Breath heat", V.over and Color3.fromRGB(200, 64, 46) or Color3.fromRGB(224, 138, 30), Color3.fromRGB(255, 210, 122))
	local l = U("DLvl")
	l = l > 0 and l or 1
	local a0, b0 = 40 * (l - 1) * (l - 1), 40 * l * l
	setBar(bLvl, l >= 20 and 100 or (U("DXP") - a0) / math.max(1, b0 - a0) * 100, "Level " .. l .. " " .. DSTAGES[DR.drEv(l) + 1], Color3.fromRGB(122, 79, 176), Color3.fromRGB(199, 125, 255))
	kE.Text = "E " .. cdTxt(m:GetAttribute("CdBallAt"), U("DBall"), "Fireball"); kE.TextColor3 = U("DBall") > 0 and Color3.fromRGB(255, 210, 122) or Color3.fromRGB(138, 138, 146)
	kR.Text = "R " .. cdTxt(m:GetAttribute("CdRoarAt"), U("DRoar"), "Roar"); kR.TextColor3 = U("DRoar") > 0 and Color3.fromRGB(232, 224, 200) or Color3.fromRGB(138, 138, 146)
	local rn = m:GetAttribute("Ring") or 0
	kQ.Text = "Q " .. cdTxt(m:GetAttribute("CdDiveAt"), 1, "Dive") .. "    U Skills" .. ((rn > 0) and ("    Ring " .. rn .. "/5") or "")
	-- RINGRACE: the ring to take shines, the others are faint (twice a second: the rings may stream in after the race began)
	local now = os.clock()
	if rn ~= ringN or now - ringT > 0.5 then
		ringN, ringT = rn, now
		local R = G:FindFirstChild("Rings")
		if R then
			for _, rg in ipairs(R:GetChildren()) do
				local tr = (rg:GetAttribute("N") == rn) and 0 or (rn == 0 and 0.85 or 0.6)
				for _, p in ipairs(rg:GetChildren()) do
					if p:IsA("BasePart") and p.Transparency ~= tr then p.Transparency = tr end
				end
			end
		end
	end
end)

-- DRTREE_UI: the dragon's skills (key U, as the game; B too), bought with dragon gold earned at the end of each wave; the look and the
-- flame of the dragon (the game's dragon panel: Obsidian asks for a scale of a fallen boss, Dawn for three)
local TREE = {
	{ "f1", "Searing Breath", 30, 1, 0, 0 }, { "f2", "Searing Breath II", 80, 3, 0, 1 }, { "b1", "Fireball", 150, 5, 0, 2 }, { "f3", "Searing Breath III", 260, 8, 0, 3 }, { "b2", "Meteor", 420, 11, 0, 4 }, { "f4", "Inferno", 700, 15, 0, 5 },
	{ "l1", "Forge Lungs", 40, 2, 1, 1 }, { "l2", "Forge Lungs II", 160, 6, 1, 2 }, { "l3", "Forge Lungs III", 340, 10, 1, 3 }, { "b3", "Cataclysm", 600, 13, 1, 4 },
	{ "w1", "Mighty Wings", 30, 1, 2, 0 }, { "w2", "Mighty Wings II", 100, 4, 2, 1 }, { "g1", "Growth", 200, 6, 2, 2 }, { "w3", "Mighty Wings III", 300, 9, 2, 3 }, { "g2", "Growth II", 450, 12, 2, 4 }, { "g3", "Titan", 800, 16, 2, 5 },
	{ "r1", "Roar", 90, 3, 3, 1 }, { "r2", "Thunder Roar", 220, 7, 3, 2 }, { "r3", "Dread Roar", 480, 13, 3, 3 },
	{ "k1", "Wide Flame", 30, 1, 4, 0 }, { "k2", "Wide Flame II", 100, 4, 4, 1 }, { "k3", "Wide Flame III", 240, 8, 4, 2 }, { "k4", "Wide Flame IV", 400, 12, 4, 3 }, { "k5", "Wide Flame V", 750, 17, 4, 4 },
	{ "t1", "Tribute", 60, 2, 5, 1 }, { "x1", "Rider Bond", 140, 5, 5, 2 }, { "t2", "Royal Tribute", 300, 9, 5, 3 }, { "x2", "Old Bond", 500, 14, 5, 4 },
}
local DKIT
pcall(function() DKIT = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI", 10)) end)
local tp = Instance.new("Frame"); tp.Visible = false; tp.Position = UDim2.new(0.5, -390, 0.5, -262); tp.Size = UDim2.new(0, 780, 0, 524); tp.BackgroundColor3 = Color3.fromRGB(24, 26, 32); tp.BorderSizePixel = 0; tp.ZIndex = 30; tp.Parent = hud
local ts = Instance.new("UIStroke"); ts.Color = Color3.fromRGB(196, 158, 76); ts.Thickness = 2; ts.Parent = tp
local tt = Instance.new("TextLabel"); tt.BackgroundTransparency = 1; tt.Position = UDim2.new(0, 18, 0, 10); tt.Size = UDim2.new(1, -36, 0, 30); tt.Font = Enum.Font.Arcade; tt.TextSize = 20
tt.TextColor3 = Color3.fromRGB(240, 196, 64); tt.TextXAlignment = Enum.TextXAlignment.Left; tt.ZIndex = 31; tt.Parent = tp
tt.TextScaled = true -- the line fits the panel in the pixel font
if DKIT then pcall(DKIT.skinPanel, tp) end
local cells = {}
for _, n in ipairs(TREE) do
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(0, 18 + n[5] * 126, 0, 50 + n[6] * 66); b.Size = UDim2.new(0, 118, 0, 60); b.BorderSizePixel = 0; b.ZIndex = 31
	b.Font = Enum.Font.BuilderSansMedium; b.TextSize = 13; b.TextWrapped = true; b.TextColor3 = Color3.new(1, 1, 1)
	b.Text = n[2] .. "\n" .. n[3] .. " dragon gold - level " .. n[4]
	b.BackgroundColor3 = Color3.fromRGB(44, 48, 60)
	b.Parent = tp
	if DKIT then pcall(DKIT.skinPlate, b, "off") end -- the kit's plate: teal when owned, blue when it can be bought
	b.MouseButton1Click:Connect(function() Cmd:FireServer("dbuy", n[1]) end)
	cells[n[1]] = b
end
-- the looks and the flames (the game's dragon panel)
local lookB, flameB = {}, {}
local function pick(lk, fc) Cmd:FireServer("dlook", lk, fc) end
for i, nm in ipairs(DR.LOOKS) do
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(0, 18 + (i - 1) * 94, 0, 452); b.Size = UDim2.new(0, 88, 0, 26); b.BorderSizePixel = 0; b.ZIndex = 31
	b.Font = Enum.Font.BuilderSansMedium; b.TextSize = 13; b.TextColor3 = Color3.new(1, 1, 1); b.Text = nm; b.BackgroundColor3 = Color3.fromRGB(44, 48, 60)
	b.Parent = tp
	b.MouseButton1Click:Connect(function() pick(i - 1, U("DFlame")) end)
	lookB[i] = b
end
for i = 1, #DR.FLAMES do
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(0, 18 + (i - 1) * 34, 0, 486); b.Size = UDim2.new(0, 28, 0, 24); b.BorderSizePixel = 0; b.ZIndex = 31; b.AutoButtonColor = true
	b.Text = i == 1 and "-" or ""; b.Font = Enum.Font.GothamBold; b.TextSize = 14; b.TextColor3 = Color3.new(1, 1, 1)
	b.BackgroundColor3 = DR.FLAMES[i] and DR.hexc(DR.FLAMES[i]) or Color3.fromRGB(44, 48, 60)
	local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = Color3.fromRGB(24, 26, 32); st.Parent = b
	b.Parent = tp
	b.MouseButton1Click:Connect(function() pick(U("DLook"), i - 1) end)
	flameB[i] = { b = b, st = st }
end
local fl = Instance.new("TextLabel"); fl.BackgroundTransparency = 1; fl.Position = UDim2.new(0, 18 + #DR.FLAMES * 34 + 8, 0, 486); fl.Size = UDim2.new(0, 400, 0, 24); fl.ZIndex = 31
fl.Font = Enum.Font.BuilderSansMedium; fl.TextSize = 13; fl.TextColor3 = Color3.fromRGB(200, 196, 186); fl.TextXAlignment = Enum.TextXAlignment.Left; fl.Parent = tp
local function toggle()
	tp.Visible = not tp.Visible
	V.panel = tp.Visible
end
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or not lp:GetAttribute("Dragon") then return end
	if io.KeyCode == Enum.KeyCode.U or io.KeyCode == Enum.KeyCode.B then toggle() end
end)
RunS.Heartbeat:Connect(function()
	if not lp:GetAttribute("Dragon") then tp.Visible = false; V.panel = false return end
	if not tp.Visible then return end
	local own = "," .. (lp:GetAttribute("DTree") or "") .. ","
	local lv, gold = lp:GetAttribute("DLvl") or 1, lp:GetAttribute("DGold") or 0
	tt.Text = "Dragon skills  -  " .. (lp:GetAttribute("DStage") or "") .. "  -  dragon gold " .. gold .. " (earned each wave)  -  [U] closes"
	for _, n in ipairs(TREE) do
		local has = own:find("," .. n[1] .. ",", 1, true)
		local can = not has and lv >= n[4] and gold >= n[3]
		local kind = has and "ok" or (can and "rest" or "off")
		if DKIT then
			if cells[n[1]]:GetAttribute("PlateKind") ~= kind then cells[n[1]]:SetAttribute("PlateKind", kind) end
		else cells[n[1]].BackgroundColor3 = has and Color3.fromRGB(56, 140, 48) or (can and Color3.fromRGB(120, 92, 30) or Color3.fromRGB(44, 48, 60)) end
	end
	local lk, fc, scl = U("DLook"), U("DFlame"), U("DScales")
	for i, b in ipairs(lookB) do
		local need = DR.SCALES[i]
		b.BackgroundColor3 = (i - 1 == lk) and Color3.fromRGB(56, 140, 48) or (scl >= need and Color3.fromRGB(44, 48, 60) or Color3.fromRGB(30, 30, 36))
		b.Text = DR.LOOKS[i] .. ((need > 0 and scl < need) and (" (" .. need .. " sc.)") or "")
	end
	for i, f in ipairs(flameB) do f.st.Color = (i - 1 == fc) and Color3.fromRGB(255, 236, 170) or Color3.fromRGB(24, 26, 32) end
	fl.Text = "Look and flame  -  scales of fallen bosses: " .. scl
end)
