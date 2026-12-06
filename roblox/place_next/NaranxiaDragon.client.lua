-- Flying the dragon (role Dragon): WASD to fly, Space up, Ctrl down, hold the left mouse to breathe fire where it points,
-- F fireball, G roar, V dive. Every machine draws the breath of every dragon.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunS = game:GetService("RunService")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local Cmd = NX:WaitForChild("Cmd")
local G = workspace:WaitForChild("Game")
local cam = workspace.CurrentCamera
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
-- the breath of every dragon: a stream of fire parts from the snout to the aim
local fires = {}
local function fireFor(m)
	local f = fires[m]
	if f then return f end
	local a = Instance.new("Part")
	a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.Transparency = 1; a.Size = Vector3.new(1, 1, 1); a.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/fire_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 60, 20))
	e.LightEmission = 1; e.Size = NumberSequence.new(3, 6); e.Lifetime = NumberRange.new(0.4, 0.6); e.Speed = NumberRange.new(60, 80); e.Rate = 0
	e.SpreadAngle = Vector2.new(8, 8); e.Parent = a
	local burn = Instance.new("Part")
	burn.Anchored = true; burn.CanCollide = false; burn.CanQuery = false; burn.Transparency = 1; burn.Size = Vector3.new(1, 1, 1); burn.Parent = workspace
	local e2 = e:Clone(); e2.Speed = NumberRange.new(6, 10); e2.SpreadAngle = Vector2.new(180, 180); e2.Size = NumberSequence.new(4, 7); e2.Parent = burn
	local L = Instance.new("PointLight"); L.Color = Color3.fromRGB(255, 150, 60); L.Range = 30; L.Brightness = 0; L.Parent = burn
	f = { a = a, e = e, b = burn, e2 = e2, L = L }
	fires[m] = f
	return f
end
RunS.RenderStepped:Connect(function()
	for m in pairs(DRS) do
		if not m:IsDescendantOf(G) then
			if not m:IsDescendantOf(game) then DRS[m] = nil end
		else
			local f = fireFor(m)
			local on = m:GetAttribute("Breath") and m.Parent ~= nil
			local snout = m:FindFirstChild("Snout")
			local aim = m:GetAttribute("Aim")
			if on and snout and aim then
				f.a.CFrame = CFrame.lookAt(snout.Position, aim)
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
end)
-- the rider's controls
local hud = lp:WaitForChild("PlayerGui"):WaitForChild("NaranxiaHUD", 60)
local bar = Instance.new("Frame"); bar.Visible = false; bar.Position = UDim2.new(0, 8, 0, 72); bar.Size = UDim2.new(0, 460, 0, 28); bar.BackgroundColor3 = Color3.fromRGB(24, 26, 32); bar.BorderSizePixel = 0; bar.Parent = hud
local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(196, 158, 76); st.Thickness = 2; st.Parent = bar
local hpBg = Instance.new("Frame"); hpBg.Position = UDim2.new(0, 10, 0, 8); hpBg.Size = UDim2.new(1, -20, 0, 10); hpBg.BackgroundColor3 = Color3.fromRGB(50, 20, 20); hpBg.BorderSizePixel = 0; hpBg.Parent = bar
local hpF = Instance.new("Frame"); hpF.Size = UDim2.new(1, 0, 1, 0); hpF.BackgroundColor3 = Color3.fromRGB(220, 70, 50); hpF.BorderSizePixel = 0; hpF.Parent = hpBg
hpBg.Visible = false -- hd-quality4: one life bar, the hero HUD's (NaranxiaHero finds the class dragon by its Id)
local info = Instance.new("TextLabel"); info.BackgroundTransparency = 1; info.Position = UDim2.new(0, 8, 0, 0); info.Size = UDim2.new(1, -16, 1, 0); info.Font = Enum.Font.BuilderSansMedium
info.TextSize = 15; info.TextColor3 = Color3.new(1, 1, 1); info.Parent = bar
info.TextXAlignment = Enum.TextXAlignment.Left; info.TextTruncate = Enum.TextTruncate.AtEnd
-- hd-quality4: the kit's small panel (dark glass, gold hairline)
local DKIT
pcall(function() DKIT = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI", 10)) DKIT.skinPanel(bar) end)
local pos, yaw, pitch = nil, 0, math.rad(25)
local ringN, ringT = -1, 0 -- RINGRACE: the ring to take (the dragon's attribute "Ring", 0 = no race) and when the rings were last dressed
local breath, sendT = false, 0
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or not lp:GetAttribute("Dragon") then return end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then breath = true end
	if io.KeyCode == Enum.KeyCode.F then Cmd:FireServer("dgs", "ball") end
	if io.KeyCode == Enum.KeyCode.G then Cmd:FireServer("dgs", "roar") end
	if io.KeyCode == Enum.KeyCode.V then Cmd:FireServer("dgs", "dive") end
end)
UIS.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.MouseButton1 then breath = false end end)
UIS.InputChanged:Connect(function(io)
	-- MOUSELOOK: no pointer while he flies (NaranxiaMouse): the mouse turns the view by itself; with the pointer out, a right drag
	if lp:GetAttribute("Dragon") and io.UserInputType == Enum.UserInputType.MouseMovement and (lp:GetAttribute("MouseLook") or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then
		yaw -= io.Delta.X * 0.006; pitch = math.clamp(pitch + io.Delta.Y * 0.004, math.rad(5), math.rad(70))
	end
end)
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude
RunS.RenderStepped:Connect(function(dt)
	if not lp:GetAttribute("Dragon") then bar.Visible = false return end
	local m = myDragon()
	bar.Visible = m ~= nil
	if not m then pos = nil return end
	if not pos then pos = m:GetPivot().Position end
	local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local v = Vector3.zero
	if not UIS:GetFocusedTextBox() then
		if UIS:IsKeyDown(Enum.KeyCode.W) then v += fwd end
		if UIS:IsKeyDown(Enum.KeyCode.S) then v -= fwd end
		if UIS:IsKeyDown(Enum.KeyCode.D) then v += right end
		if UIS:IsKeyDown(Enum.KeyCode.A) then v -= right end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then yaw += 1.6 * dt end
		if UIS:IsKeyDown(Enum.KeyCode.E) then yaw -= 1.6 * dt end
		if UIS:IsKeyDown(Enum.KeyCode.Space) then v += Vector3.new(0, 0.8, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then v -= Vector3.new(0, 0.8, 0) end
	end
	pos += v * 44 * (1 + 0.08 * (lp:GetAttribute("DWing") or 0)) * dt
	local off = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)) * 46
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(pos + off, pos)
	rp.FilterDescendantsInstances = { m, G:FindFirstChild("Units") }
	local ml = UIS:GetMouseLocation()
	local r = cam:ViewportPointToRay(ml.X, ml.Y)
	local hit = workspace:Raycast(r.Origin, r.Direction * 600, rp)
	sendT -= dt
	if sendT <= 0 then
		sendT = 0.1
		Cmd:FireServer("dg", pos, hit and hit.Position or nil, breath)
		pos = Vector3.new(pos.X, math.max(pos.Y, m:GetPivot().Position.Y - 0.5), pos.Z)
	end
	local now = os.clock()
	-- RINGRACE: the ring to take shines, the others are faint (twice a second: the rings may stream in after the race began)
	local rn = m:GetAttribute("Ring") or 0
	if rn ~= ringN or now - ringT > 0.5 then
		ringN, ringT = rn, now
		local R = G:FindFirstChild("Rings")
		if R then
			for _, r in ipairs(R:GetChildren()) do
				local tr = (r:GetAttribute("N") == rn) and 0 or (rn == 0 and 0.85 or 0.6)
				for _, p in ipairs(r:GetChildren()) do
					if p:IsA("BasePart") and p.Transparency ~= tr then p.Transparency = tr end
				end
			end
		end
	end
	local hp, mx = m:GetAttribute("HP") or 0, m:GetAttribute("MaxHP") or 1
	hpF.Size = UDim2.new(math.clamp(hp / mx, 0, 1), 0, 1, 0)
	local function cd(k) local t = (m:GetAttribute(k) or 0) - workspace.DistributedGameTime return "" end
	info.Text = (lp:GetAttribute("DStage") or "Dragon") .. "   Dragon gold " .. (lp:GetAttribute("DGold") or 0) .. "   Skills [B]"
		.. ((rn > 0) and ("   Ring " .. rn .. "/5") or "") .. (m:GetAttribute("Landed") and "   Landed" or "")
end)

-- DRTREE_UI: the dragon's skill tree (key B), bought with dragon gold earned at the end of each wave
local TREE = {
	{ "f1", "Searing Breath", 30, 1, 0, 0 }, { "f2", "Searing Breath II", 80, 3, 0, 1 }, { "b1", "Fireball", 150, 5, 0, 2 }, { "f3", "Searing Breath III", 260, 8, 0, 3 }, { "b2", "Meteor", 420, 11, 0, 4 }, { "f4", "Inferno", 700, 15, 0, 5 },
	{ "l1", "Forge Lungs", 40, 2, 1, 1 }, { "l2", "Forge Lungs II", 160, 6, 1, 2 }, { "l3", "Forge Lungs III", 340, 10, 1, 3 }, { "b3", "Cataclysm", 600, 13, 1, 4 },
	{ "w1", "Mighty Wings", 30, 1, 2, 0 }, { "w2", "Mighty Wings II", 100, 4, 2, 1 }, { "g1", "Growth", 200, 6, 2, 2 }, { "w3", "Mighty Wings III", 300, 9, 2, 3 }, { "g2", "Growth II", 450, 12, 2, 4 }, { "g3", "Titan", 800, 16, 2, 5 },
	{ "r1", "Roar", 90, 3, 3, 1 }, { "r2", "Thunder Roar", 220, 7, 3, 2 }, { "r3", "Dread Roar", 480, 13, 3, 3 },
	{ "k1", "Wide Flame", 30, 1, 4, 0 }, { "k2", "Wide Flame II", 100, 4, 4, 1 }, { "k3", "Wide Flame III", 240, 8, 4, 2 }, { "k4", "Wide Flame IV", 400, 12, 4, 3 }, { "k5", "Wide Flame V", 750, 17, 4, 4 },
	{ "t1", "Tribute", 60, 2, 5, 1 }, { "x1", "Rider Bond", 140, 5, 5, 2 }, { "t2", "Royal Tribute", 300, 9, 5, 3 }, { "x2", "Old Bond", 500, 14, 5, 4 },
}
local tp = Instance.new("Frame"); tp.Visible = false; tp.Position = UDim2.new(0.5, -390, 0.5, -230); tp.Size = UDim2.new(0, 780, 0, 460); tp.BackgroundColor3 = Color3.fromRGB(24, 26, 32); tp.BorderSizePixel = 0; tp.ZIndex = 30; tp.Parent = hud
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
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or not lp:GetAttribute("Dragon") then return end
	if io.KeyCode == Enum.KeyCode.B then tp.Visible = not tp.Visible end
end)
RunS.Heartbeat:Connect(function()
	if not lp:GetAttribute("Dragon") then tp.Visible = false return end
	if not tp.Visible then return end
	local own = "," .. (lp:GetAttribute("DTree") or "") .. ","
	local lv, gold = lp:GetAttribute("DLvl") or 1, lp:GetAttribute("DGold") or 0
	tt.Text = "Dragon skills  -  " .. (lp:GetAttribute("DStage") or "") .. "  -  dragon gold " .. gold .. " (earned each wave)  -  [B] closes"
	for _, n in ipairs(TREE) do
		local has = own:find("," .. n[1] .. ",", 1, true)
		local can = not has and lv >= n[4] and gold >= n[3]
		local kind = has and "ok" or (can and "rest" or "off")
		if DKIT then
			if cells[n[1]]:GetAttribute("PlateKind") ~= kind then cells[n[1]]:SetAttribute("PlateKind", kind) end
		else cells[n[1]].BackgroundColor3 = has and Color3.fromRGB(56, 140, 48) or (can and Color3.fromRGB(120, 92, 30) or Color3.fromRGB(44, 48, 60)) end
	end
end)
