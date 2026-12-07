-- Quest panel and minimap of the game's HUD (reads the shared State and the world folders).
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local GOLD = Color3.fromRGB(196, 158, 76)
local function new(cls, props, parent) local o = Instance.new(cls) for k, v in pairs(props) do o[k] = v end o.Parent = parent return o end
local function rim(o, c, t) new("UIStroke", { Color = c or GOLD, Thickness = t or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function text(p, pos, size, s, ts, col, font, al)
	return new("TextLabel", { Position = pos, Size = size, BackgroundTransparency = 1, Text = s, TextSize = ts, TextColor3 = col or Color3.new(1, 1, 1), Font = font or Enum.Font.BuilderSansMedium,
		TextXAlignment = al or Enum.TextXAlignment.Left, TextWrapped = true }, p)
end
local hud = lp:WaitForChild("PlayerGui"):WaitForChild("NaranxiaHUD", 60)
if not hud then return end
-- the game's UI kit (skins for plates and panels)
NUI = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))

-- quest panel (top left, under the bar)
local qp = new("Frame", { Position = UDim2.new(0, 6, 0, 58), Size = UDim2.new(0, 360, 0, 146), BackgroundColor3 = Color3.fromRGB(12, 17, 26), BackgroundTransparency = 0.26, BorderSizePixel = 0 }, hud)
local qn = text(qp, UDim2.new(0, 14, 0, 6), UDim2.new(0, 200, 0, 22), "", 15, Color3.fromRGB(240, 196, 64), Enum.Font.BuilderSansBold)
local qt = text(qp, UDim2.new(0, 38, 0, 28), UDim2.new(1, -50, 0, 26), "", 20, Color3.new(1, 1, 1), Enum.Font.BuilderSansBold)
local box = new("Frame", { Position = UDim2.new(0, 14, 0, 33), Size = UDim2.new(0, 16, 0, 16), BackgroundTransparency = 1 }, qp)
rim(box, Color3.fromRGB(240, 196, 64), 2)
local boxDot = new("Frame", { Position = UDim2.new(0, 4, 0, 4), Size = UDim2.new(0, 8, 0, 8), BackgroundColor3 = Color3.fromRGB(240, 196, 64), BorderSizePixel = 0 }, box)
local boxTick = text(box, UDim2.new(0, 0, 0, -2), UDim2.new(1, 0, 1, 0), "✓", 15, Color3.new(1, 1, 1), Enum.Font.GothamBold, Enum.TextXAlignment.Center)
boxTick.Visible = false
local QLAST, QPREV, QDONEU = 0, nil, 0
local qd = text(qp, UDim2.new(0, 14, 0, 54), UDim2.new(1, -28, 0, 40), "", 15, Color3.fromRGB(215, 215, 220))
qd.TextWrapped = true; qd.TextYAlignment = Enum.TextYAlignment.Top
local barBg = new("Frame", { Position = UDim2.new(0, 14, 0, 100), Size = UDim2.new(1, -80, 0, 8), BackgroundColor3 = Color3.fromRGB(46, 50, 60), BorderSizePixel = 0 }, qp)
rim(barBg, Color3.fromRGB(80, 84, 96), 1)
local barF = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(240, 196, 64), BorderSizePixel = 0 }, barBg)
local qv = text(qp, UDim2.new(1, -62, 0, 92), UDim2.new(0, 50, 0, 22), "", 15, Color3.new(1, 1, 1), nil, Enum.TextXAlignment.Right)
local qr = text(qp, UDim2.new(0, 14, 0, 118), UDim2.new(1, -28, 0, 22), "", 15, Color3.fromRGB(180, 180, 190))
qr.RichText = true
local closeB = new("TextButton", { Position = UDim2.new(1, -34, 0, 6), Size = UDim2.new(0, 26, 0, 22), BackgroundColor3 = Color3.fromRGB(34, 40, 64), Text = "x", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Arcade, TextSize = 14, BorderSizePixel = 0 }, qp)
NUI.skinPlate(closeB)
local hidden = false
closeB.MouseButton1Click:Connect(function() hidden = true end)
-- QUESTLOG: the Journal (game ui/quest-panel.js): every quest by chapter, done / passed / now / to come
local QT = { "Gather wood", "Stone and gold", "A roof for your people", "Fill the granary", "Raise a barracks", "First knights", "Bows on the wall", "Close the road", "Eyes on the road", "Sharp welcome", "The first night", "Open for trade", "Master builders", "Knowledge", "Long live the King", "Royal might", "Hold the line", "Engines of war", "Friends in the wild", "The last bastion" }
local QC = { 1, 1, 2, 2, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7 }
local QCH = { "First steps", "A village", "An army", "Defences", "Trade and craft", "The crown", "Beyond the walls" }
local jB = new("TextButton", { Position = UDim2.new(1, -112, 0, 6), Size = UDim2.new(0, 72, 0, 22), BackgroundColor3 = Color3.fromRGB(34, 40, 64), Text = "Log", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.BuilderSansMedium, TextSize = 14, BorderSizePixel = 0 }, qp)
NUI.skinPlate(jB)
local jl = new("Frame", { Position = UDim2.new(0, 372, 0, 58), Size = UDim2.new(0, 330, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Color3.fromRGB(24, 26, 32), BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false }, hud)
NUI.skinPanel(jl)
new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }, jl)
new("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, jl)
local jRows = {}
do
	local ord, lastC = 0, 0
	ord += 1
	local hd = text(jl, UDim2.new(), UDim2.new(1, 0, 0, 24), "Quest log", 18, Color3.fromRGB(240, 196, 64), Enum.Font.BuilderSansBold) hd.LayoutOrder = ord
	for i, t in ipairs(QT) do
		if QC[i] ~= lastC then
			lastC = QC[i]
			ord += 1
			local c = text(jl, UDim2.new(), UDim2.new(1, 0, 0, 20), string.upper(QCH[lastC]), 12, Color3.fromRGB(200, 170, 100), Enum.Font.BuilderSansBold) c.LayoutOrder = ord
		end
		ord += 1
		local r = text(jl, UDim2.new(), UDim2.new(1, 0, 0, 18), "", 14, Color3.fromRGB(215, 215, 220)) r.LayoutOrder = ord r.RichText = true
		jRows[i] = r
	end
end
local function refreshLog()
	local log = State:GetAttribute("QuestLog") or ""
	for i, r in ipairs(jRows) do
		local s = tonumber(log:sub(i, i)) or 0
		if s == 1 then r.Text = '<font color="#7be07b">■</font>  ' .. QT[i] r.TextColor3 = Color3.fromRGB(160, 200, 160)
		elseif s == 2 then r.Text = '<font color="#808088">■</font>  ' .. QT[i] .. '  <font color="#808088">Skipped</font>' r.TextColor3 = Color3.fromRGB(130, 130, 140)
		elseif s == 3 then r.Text = '<font color="#f2cf5c">▶</font>  <b>' .. QT[i] .. "</b>" r.TextColor3 = Color3.new(1, 1, 1)
		else r.Text = '<font color="#50505a">■</font>  ' .. QT[i] r.TextColor3 = Color3.fromRGB(120, 120, 130) end
	end
end
State:GetAttributeChangedSignal("QuestLog"):Connect(refreshLog)
refreshLog()
-- Log opens the game's centred quest log (QUESTLOGWIN below); the old side list stays hidden
jB.MouseButton1Click:Connect(function() lp:SetAttribute("QuestLogOpen", not lp:GetAttribute("QuestLogOpen")) end)
RunS.Heartbeat:Connect(function() if not qp.Visible and jl.Visible then jl.Visible = false end end)
local function refreshQuest()
	local i = State:GetAttribute("Quest") or 0
	-- a finished quest stays on show for 3 s, ticked, like the game (Quest done!)
	if QLAST > 0 and i == QLAST + 1 and QPREV then QDONEU = os.clock() + 3 end
	QLAST = i
	if os.clock() < QDONEU and QPREV then
		qp.Visible = (not hidden) and not lp:GetAttribute("Title")
		qn.Text = QPREV.n qt.Text = QPREV.t qd.Text = QPREV.d
		box.BackgroundTransparency = 0 box.BackgroundColor3 = Color3.fromRGB(70, 170, 70) boxDot.Visible = false boxTick.Visible = true
		qt.TextColor3 = Color3.fromRGB(150, 230, 140)
		barBg.Visible = false qv.Visible = false
		qr.Text = '<font color="#8ee08a">Quest complete!</font>' .. string.rep(" ", 30) .. '<font color="#f2cf5c">' .. QPREV.r .. "</font>"
		return
	end
	box.BackgroundTransparency = 1 boxDot.Visible = true boxTick.Visible = false
	qt.TextColor3 = Color3.new(1, 1, 1)
	barBg.Visible = true qv.Visible = true
	qp.Visible = (not hidden) and i > 0 and State:GetAttribute("QuestsOn") ~= false and not lp:GetAttribute("Title") and not lp:GetAttribute("QuestLogOpen") and not lp:GetAttribute("WorldMap")
	if i <= 0 then return end
	QPREV = { n = "Quest " .. i .. "/" .. (State:GetAttribute("QuestN") or 20), t = State:GetAttribute("QuestT") or "", d = State:GetAttribute("QuestD") or "", r = State:GetAttribute("QuestR") or "" }
	qn.Text = "Quest " .. i .. "/" .. (State:GetAttribute("QuestN") or 10)
	qt.Text = State:GetAttribute("QuestT") or ""
	qd.Text = State:GetAttribute("QuestD") or ""
	local p, m = State:GetAttribute("QuestP") or 0, math.max(1, State:GetAttribute("QuestM") or 1)
	barF.Size = UDim2.new(math.clamp(p / m, 0, 1), 0, 1, 0)
	qv.Text = p .. "/" .. m
	qr.Text = 'Reward  <font color="#f2cf5c">' .. (State:GetAttribute("QuestR") or "") .. "</font>"
end

-- minimap (bottom right): the island, buildings, the army, the dead
-- MAPSMALL (the King: "la minimap in game prend trop de place"): the map drawn at MK of its size (its numbers below are scaled by it;
-- a UIScale would draw the round CanvasGroup at the wrong size), held to the corner
local MK = 0.62
local mm = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), Size = UDim2.new(0, 228 * MK, 0, 228 * MK), BackgroundColor3 = Color3.fromRGB(24, 26, 32), BackgroundTransparency = 0.05, BorderSizePixel = 0, ClipsDescendants = true }, hud)
rim(mm, GOLD, 2)
-- the game's minimap draws the land itself (ui/minimap.js: grass, sand, rock, water, the dark beyond): the island is read once from above
local disc = new("CanvasGroup", { Position = UDim2.new(0.5, -100 * MK, 0.5, -100 * MK), Size = UDim2.new(0, 200 * MK, 0, 200 * MK), BackgroundColor3 = Color3.fromRGB(14, 20, 34), BorderSizePixel = 0 }, mm)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, disc)
new("UIStroke", { Color = Color3.fromRGB(50, 110, 200), Thickness = 3 }, disc)
local MAPR, MAPN = 1200, 192
local land = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 200 * MK, 0, 200 * MK), ResampleMode = Enum.ResamplerMode.Pixelated }, disc)
task.spawn(function()
	local vw = workspace:WaitForChild("VoxelWorld", 120)
	if not vw then return end
	-- HERO: the land is read again for each new world, once the player stands on the map (the island streams round his hero)
	while true do
	while not (State:GetAttribute("Founded") and lp:GetAttribute("InGame")) or workspace:GetAttribute("MapBusy") do task.wait(0.5) end
	task.wait(2)
	vw = workspace:WaitForChild("VoxelWorld", 120)
	if not vw then return end
	local AS = game:GetService("AssetService")
	local ok, img = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(MAPN, MAPN) }) end)
	if not ok or not img then return end
	local cp = State:GetAttribute("CastlePos") or Vector3.zero
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = { vw }
	local buf = buffer.create(MAPN * MAPN * 4)
	local cell = 2 * MAPR / MAPN
	local n = 0
	for j = 0, MAPN - 1 do
		for i = 0, MAPN - 1 do
			local x, z = cp.X - MAPR + (i + 0.5) * cell, cp.Z - MAPR + (j + 0.5) * cell
			local h = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1800, 0), rp)
			local c = h and h.Instance.Color or Color3.fromRGB(14, 20, 34)
			if h then local sh = math.clamp(0.85 + (h.Position.Y - cp.Y) / 160, 0.7, 1.15) c = Color3.new(math.min(1, c.R * sh), math.min(1, c.G * sh), math.min(1, c.B * sh)) end
			local o = (j * MAPN + i) * 4
			buffer.writeu8(buf, o, math.floor(c.R * 255)); buffer.writeu8(buf, o + 1, math.floor(c.G * 255)); buffer.writeu8(buf, o + 2, math.floor(c.B * 255)); buffer.writeu8(buf, o + 3, 255)
			n += 1
			if n % 1200 == 0 then task.wait() end
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(MAPN, MAPN), buf)
	land.ImageContent = Content.fromObject(img)
	repeat task.wait(1) until lp:GetAttribute("InGame") and State:GetAttribute("CastlePos") ~= cp
	end
end)
local dots = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, mm)
local view = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, 40, 0, 30) }, mm)
rim(view, Color3.fromRGB(80, 120, 255), 2)
view.Visible = false -- hd-quality4: no top view to frame: the hero is the white square
-- MAPBTNS: the game's minimap controls: zoom in, zoom out, turn left, turn right, then Base / Map
local zoomRow = new("Frame", { Position = UDim2.new(1, -236, 1, -318), Size = UDim2.new(0, 228, 0, 78), BackgroundTransparency = 1 }, hud)
local RANGE, ROT, MODE = 300, 0, "Base"
local function mbtn(x, y, w, hgt, txt, fn)
	local b = new("TextButton", { Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, hgt), BackgroundColor3 = Color3.fromRGB(34, 40, 64), Text = txt, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 18, BorderSizePixel = 0 }, zoomRow)
	NUI.skinPlate(b)
	b.MouseButton1Click:Connect(fn)
	return b
end
-- the game draws icons on these four plates (IC zoomIn, zoomOut, rotL, rotR)
for i, d in ipairs({ { "zoomIn", function() RANGE = math.clamp(RANGE * 0.7, 80, 1600) end }, { "zoomOut", function() RANGE = math.clamp(RANGE * 1.4, 80, 1600) end },
	{ "rotL", function() ROT += math.rad(45) end }, { "rotR", function() ROT -= math.rad(45) end } }) do
	local b = mbtn((i - 1) * 58, 0, 54, 32, "", d[2])
	-- hd-quality4: the pixel icon set (NaranxiaIconSet); the old pictures stay as the fallback
	local okI, IS = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaIconSet", 5)) end)
	local nid = ({ zoomIn = "zoom_in", zoomOut = "zoom_out", rotL = "turn_left", rotR = "turn_right" })[d[1]]
	if okI and type(IS) == "table" and type(IS.draw) == "function" and IS.has(nid) then IS.draw(b, nid, { pos = UDim2.new(0.5, -13, 0.5, -13), size = UDim2.new(0, 26, 0, 26), z = 2 })
	else require(game.ReplicatedStorage:WaitForChild("NaranxiaIcons")).label(b, d[1], UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24)) end
end
local baseB, mapB
local function setMode(m)
	MODE = m
	RANGE = (m == "Base") and 300 or 1100
	baseB:SetAttribute("PlateKind", (m == "Base") and "ok" or "rest")
	mapB:SetAttribute("PlateKind", (m == "Map") and "ok" or "rest")
end
-- the game's two buttons under the minimap: Base takes the view home [H], Map opens the world map [M]
baseB = mbtn(0, 40, 112, 36, "  Base", function() lp:SetAttribute("CamHome", os.clock()) end)
mapB = mbtn(116, 40, 112, 36, "  Map [M]", function() lp:SetAttribute("WorldMap", true) end)
baseB.Font = Enum.Font.GothamMedium; mapB.Font = Enum.Font.GothamMedium
baseB.TextXAlignment = Enum.TextXAlignment.Center; mapB.TextXAlignment = Enum.TextXAlignment.Center
do
	local i1 = new("Frame", { Position = UDim2.new(0, 14, 0.5, -7), Size = UDim2.new(0, 14, 0, 14), BackgroundColor3 = Color3.fromRGB(110, 110, 120), BorderSizePixel = 0 }, baseB)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, i1)
	new("Frame", { Position = UDim2.new(0, 14, 0.5, -6), Size = UDim2.new(0, 16, 0, 12), BackgroundColor3 = Color3.fromRGB(214, 170, 100), BorderSizePixel = 0 }, mapB)
end
setMode("Base")
-- HERO (revamp): no Base button (no view to bring home): Map takes the row
baseB.Visible = false
mapB.Position = UDim2.new(0, 0, 0, 40); mapB.Size = UDim2.new(0, 228, 0, 36)
-- MAPSMALL: its buttons too, above it
do
	zoomRow.AnchorPoint = Vector2.new(1, 1); zoomRow.Position = UDim2.new(1, -8, 1, -8 - math.floor(228 * MK) - 4)
	new("UIScale", { Scale = MK }, zoomRow)
end
local pool, used = {}, 0
local function dot(x, y, sz, col)
	used += 1
	local d = pool[used]
	if not d then d = new("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5) }, dots) pool[used] = d end
	sz = math.max(2, math.floor(sz * 0.8 + 0.5)) -- MAPSMALL
	d.Visible = true; d.Position = UDim2.new(0, x, 0, y); d.Size = UDim2.new(0, sz, 0, sz); d.BackgroundColor3 = col
end
local G = workspace:WaitForChild("Game")
local FU, FS, FN, FP = G:WaitForChild("Units"), G:WaitForChild("Structures"), G:WaitForChild("Nodes"), G:FindFirstChild("Portals")
local acc = 0
RunS.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 0.25 then return end
	acc = 0
	refreshQuest()
	local title = lp:GetAttribute("Title")
	-- hd-quality4: the minimap is the battle's (there is no island to show in the lobby)
	local show = not title and lp:GetAttribute("InGame") == true
	mm.Visible = show; zoomRow.Visible = show
	if not show then return end
	local hid = lp:GetAttribute("HeroId") or 0
	local cp = State:GetAttribute("CastlePos") or Vector3.zero
	local k = 114 * MK / RANGE
	do
		-- MAPSMALL (bug: the land picture, larger than the round map when zoomed in, was drawn whole outside it, a dark square over the
		-- screen's corner): the picture keeps the round map's size and shows only the part of the land in view (ImageRect)
		local H = 100 * MK / k -- studs from the map's middle to its rim
		local want = H * MAPN / (2 * MAPR)
		local half = math.min(MAPN / 2, want)
		local px = 200 * MK * half / want
		land.Size = UDim2.new(0, px, 0, px)
		land.ImageRectOffset = Vector2.new(MAPN / 2 - half, MAPN / 2 - half)
		land.ImageRectSize = Vector2.new(2 * half, 2 * half)
		land.Rotation = math.deg(ROT)
	end
	used = 0
	local function put(folder, fn)
		for _, m in ipairs(folder:GetChildren()) do
			if m:IsA("Model") then
				local p = m:GetPivot().Position
				local dx, dz = p.X - cp.X, p.Z - cp.Z
				local cr, sr = math.cos(ROT), math.sin(ROT)
				local x, y = 114 * MK + (dx * cr - dz * sr) * k, 114 * MK + (dx * sr + dz * cr) * k
				if (x - 114 * MK) ^ 2 + (y - 114 * MK) ^ 2 < (97 * MK) ^ 2 then fn(m, x, y) end -- inside the round map only
			end
		end
	end
	put(FN, function(m, x, y) local r = m:GetAttribute("Res") dot(x, y, 3, r == "g" and Color3.fromRGB(240, 200, 60) or r == "s" and Color3.fromRGB(150, 150, 160) or Color3.fromRGB(30, 90, 40)) end)
	put(FS, function(m, x, y) dot(x, y, m:GetAttribute("Type") == "castle" and 10 or 6, Color3.fromRGB(232, 196, 90)) end)
	if FP then put(FP, function(m, x, y) dot(x, y, 8, Color3.fromRGB(160, 80, 230)) end) end
	local FF = G:FindFirstChild("Features")
	if FF then put(FF, function(m, x, y) local camp = m:GetAttribute("Kind") == "Camp" dot(x, y, 7, camp and Color3.fromRGB(110, 220, 80) or Color3.fromRGB(200, 170, 110)) end) end
	put(FU, function(m, x, y)
		if hid ~= 0 and m:GetAttribute("Id") == hid then dot(x, y, 8, Color3.new(1, 1, 1)) -- the hero himself
		else dot(x, y, 4, m:GetAttribute("Team") == "player" and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(220, 50, 50)) end
	end)
	for i = used + 1, #pool do pool[i].Visible = false end
	local cam = workspace.CurrentCamera
	local f = cam.CFrame.Position + cam.CFrame.LookVector * ((cam.CFrame.Position.Y - cp.Y) / math.max(0.2, -cam.CFrame.LookVector.Y))
	local w = math.clamp((cam.CFrame.Position - f).Magnitude * 1.2 * k, 10, 200)
	view.Size = UDim2.new(0, w, 0, w * 0.6)
	do
		local dx, dz = f.X - cp.X, f.Z - cp.Z
		local cr, sr = math.cos(ROT), math.sin(ROT)
		view.Position = UDim2.new(0, 114 * MK + (dx * cr - dz * sr) * k - w / 2, 0, 114 * MK + (dx * sr + dz * cr) * k - w * 0.3)
		view.Rotation = -math.deg(ROT)
	end
end)

-- SKILLBAR: the King's skills and the army orders, top centre like the game
local Cmd, Fx = NX:WaitForChild("Cmd"), NX:WaitForChild("Fx")
local SK = { { "cry", "Cry", 45 }, { "charge", "Charge", 35 }, { "heal", "Heal", 55 }, { "iron", "Iron", 60 }, { "arms", "Arms", 90 }, { "rmp", "Rampart", 75 } }
local ORD = { { "follow", "Follow" }, { "hold", "Hold" }, { "recall", "Recall" }, { "banner", "Banner" } }
local sb = new("Frame", { Position = UDim2.new(0.5, -260, 0, 56), Size = UDim2.new(0, 520, 0, 84), BackgroundTransparency = 1 }, hud)
local cds = {}
local function skButton(parent, x, y, w, label, fn)
	local b = new("TextButton", { Position = UDim2.new(0, x, 0, y), Size = UDim2.new(0, w, 0, 30), BackgroundColor3 = Color3.fromRGB(34, 44, 78), Text = label, TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.BuilderSansMedium, TextSize = 15, BorderSizePixel = 0, AutoButtonColor = true, ClipsDescendants = true }, parent)
	NUI.skinPlate(b)
	b.MouseButton1Click:Connect(fn)
	return b
end
for i, k in ipairs(SK) do
	local b = skButton(sb, (i - 1) * 87, 0, 82, k[2], function() Cmd:FireServer("skill", k[1]) end)
	local shade = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false }, b)
	local t = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", TextColor3 = Color3.fromRGB(240, 196, 64), Font = Enum.Font.Arcade, TextSize = 14 }, shade)
	cds[k[1]] = { shade = shade, t = t, cd = k[3], key = "KCD_" .. k[1] }
end
local ORDB = {}
for i, o in ipairs(ORD) do ORDB[o[1]] = skButton(sb, (i - 1) * 130 + 2, 46, 124, o[2], function() Cmd:FireServer("army", o[1]) end) end
RunS.Heartbeat:Connect(function()
	local led = State:GetAttribute("ArmyLed") or 0
	local now = workspace:GetServerTimeNow()
	ORDB.follow:SetAttribute("PlateKind", led > 0 and "ok" or "rest")
	-- Hold needs the army led: an off plate with a grey label until then (game: off plate, padlock)
	ORDB.hold.Text = "Hold"
	ORDB.hold:SetAttribute("PlateKind", led > 0 and "rest" or "off")
	ORDB.hold.TextColor3 = led > 0 and Color3.new(1, 1, 1) or Color3.fromRGB(141, 150, 168)
	local up, cd = (State:GetAttribute("KBT") or 0) > now, math.ceil((State:GetAttribute("KBC") or 0) - now)
	ORDB.banner.Text = up and "Banner up" or (cd > 0 and (cd .. "s") or "Banner")
	ORDB.banner:SetAttribute("PlateKind", up and "ok" or "rest")
	ORDB.banner.TextColor3 = (cd > 0 and not up) and Color3.fromRGB(141, 150, 168) or Color3.new(1, 1, 1)
end)
-- (the skill keys are the game's < > [ ] ` !, read with every other key in NaranxiaClient; 1 to 5 train units as in the game)
RunS.Heartbeat:Connect(function()
	sb.Visible = not lp:GetAttribute("Title")
	local now = workspace:GetServerTimeNow()
	for k, c in pairs(cds) do
		local left = (State:GetAttribute(c.key) or 0) - now
		c.shade.Visible = left > 0
		if left > 0 then
			c.shade.Size = UDim2.new(1, 0, math.clamp(left / c.cd, 0, 1), 0)
			c.shade.Position = UDim2.new(0, 0, 1 - math.clamp(left / c.cd, 0, 1), 0)
			c.t.Text = tostring(math.ceil(left))
		end
	end
end)
-- skill effect: a gold ring spreading from the King
local RING = { stomp = Color3.fromRGB(154, 60, 255), bell = Color3.fromRGB(255, 208, 112), hive = Color3.fromRGB(224, 112, 255), frost = Color3.fromRGB(150, 210, 255), cry = Color3.fromRGB(255, 120, 60), charge = Color3.fromRGB(255, 220, 90), heal = Color3.fromRGB(110, 240, 120), iron = Color3.fromRGB(170, 190, 220), arms = Color3.fromRGB(220, 180, 120), rmp = Color3.fromRGB(150, 150, 160) }
Fx.OnClientEvent:Connect(function(kind, pos, k)
	if kind ~= "ring" then return end
	local r = Instance.new("Part")
	r.Anchored = true; r.CanCollide = false; r.CanQuery = false; r.CastShadow = false
	r.Shape = Enum.PartType.Cylinder; r.Material = Enum.Material.Neon; r.Color = RING[k] or Color3.new(1, 1, 0)
	r.Size = Vector3.new(0.4, 4, 4); r.CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	r.Transparency = 0.2
	r.Parent = workspace
	game:GetService("TweenService"):Create(r, TweenInfo.new(0.7), { Size = Vector3.new(0.4, 80, 80), Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(r, 0.8)
end)

-- BOSSBAR: the giant's name and life under the top bar
local bb = new("Frame", { Position = UDim2.new(0.5, -230, 0, 54), Size = UDim2.new(0, 460, 0, 40), -- hd-quality4: NaranxiaUI.hudLayout bossY
	 BackgroundTransparency = 1, Visible = false }, hud)
local bn = text(bb, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 20), "", 17, Color3.fromRGB(233, 182, 255), Enum.Font.Arcade, Enum.TextXAlignment.Center)
local bbg = new("Frame", { Position = UDim2.new(0, 0, 0, 24), Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = Color3.fromRGB(30, 20, 36), BorderSizePixel = 0 }, bb)
rim(bbg, Color3.fromRGB(150, 90, 200), 2)
local bfill = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(160, 60, 220), BorderSizePixel = 0 }, bbg)
RunS.Heartbeat:Connect(function()
	local name = State:GetAttribute("BossName") or ""
	bb.Visible = name ~= "" and not lp:GetAttribute("Title") and lp:GetAttribute("InGame") == true
	if bb.Visible then
		bn.Text = name
		bfill.Size = UDim2.new(math.clamp((State:GetAttribute("BossHP") or 0) / math.max(1, State:GetAttribute("BossMax") or 1), 0, 1), 0, 1, 0)
	end
end)

-- EVENTBOX: an event with a choice (first click decides for everyone, the first choice after 30 s)
local eb = new("Frame", { Position = UDim2.new(0.5, -260, 0, 196), Size = UDim2.new(0, 520, 0, 118), BackgroundColor3 = Color3.fromRGB(24, 26, 32), BackgroundTransparency = 0.06, BorderSizePixel = 0, Visible = false }, hud)
rim(eb, GOLD, 2)
local et = text(eb, UDim2.new(0, 16, 0, 8), UDim2.new(1, -90, 0, 26), "", 21, Color3.fromRGB(240, 196, 64), Enum.Font.BuilderSansBold)
local ed = text(eb, UDim2.new(0, 16, 0, 36), UDim2.new(1, -32, 0, 22), "", 16, Color3.fromRGB(220, 220, 226))
local etm = text(eb, UDim2.new(1, -80, 0, 8), UDim2.new(0, 64, 0, 26), "", 18, Color3.fromRGB(200, 200, 210), Enum.Font.Arcade, Enum.TextXAlignment.Right)
local ebs = {}
for i = 0, 1 do
	local b = new("TextButton", { Position = UDim2.new(0, 16 + i * 248, 0, 70), Size = UDim2.new(0, 240, 0, 36), BackgroundColor3 = (i == 0) and Color3.fromRGB(56, 140, 48) or Color3.fromRGB(44, 48, 60),
		Text = "", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.BuilderSansBold, TextSize = 15, BorderSizePixel = 0, TextWrapped = true }, eb)
	rim(b, Color3.fromRGB(20, 22, 28), 2)
	b.MouseButton1Click:Connect(function() Cmd:FireServer("ev", State:GetAttribute("EvId"), i) end)
	ebs[i] = b
end
RunS.Heartbeat:Connect(function()
	local id = State:GetAttribute("EvId") or 0
	eb.Visible = id > 0 and not lp:GetAttribute("Title") and State:GetAttribute("Phase") ~= "over"
	if not eb.Visible then return end
	et.Text = State:GetAttribute("EvT") or ""
	ed.Text = State:GetAttribute("EvD") or ""
	ebs[0].Text = State:GetAttribute("Ev0") or ""
	ebs[1].Text = State:GetAttribute("Ev1") or ""
	etm.Text = tostring(math.max(0, math.ceil((State:GetAttribute("EvExp") or 0) - workspace:GetServerTimeNow()))) .. " s"
end)

-- KINGPANEL: the King's level, XP and his talent tree (four branches, learned in order)
local KTAL = {
	{ "War cry", { "Long cry +4s", "Wide cry +5", "Fierce cry +15%", "Warlord: cd -11s" } },
	{ "Royal charge", { "Heavy charge", "Royal plate -20%", "Long charge +2s", "Boss breaker" } },
	{ "The builder", { "Mason", "Foreman", "Scholar King", "Hearth of the realm" } },
	{ "The steward", { "Merchant", "Strategist", "Treasurer", "Quartermaster" } },
}
-- the game's compact King's bar (king-skills.js kingBarCompact): a thin gold xp line under the six skills; the talents only while a point is free
local kb = new("TextButton", { Position = UDim2.new(0, 358, 0, 138), Size = UDim2.new(0, 516, 0, 26), BackgroundColor3 = Color3.fromRGB(40, 110, 50), Text = "", TextColor3 = Color3.fromRGB(255, 226, 140),
	Font = Enum.Font.BuilderSansBold, TextSize = 15, BorderSizePixel = 0 }, hud)
rim(kb, GOLD, 2)
local kxpBar = new("Frame", { Position = UDim2.new(0, 360, 0, 89), Size = UDim2.new(0, 512, 0, 4), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, hud)
do local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(233, 185, 60); st.Transparency = 0.45; st.Thickness = 1; st.Parent = kxpBar end
local kxpFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(233, 185, 60), BorderSizePixel = 0 }, kxpBar)
-- HERO (revamp): the players lead no King and have no quests: his skills and orders, his level button, his xp line and the quest panel
-- live in a hidden frame (their code is left for lot 7)
do
	local hid = new("Frame", { Name = "HeroHidden", Visible = false, Size = UDim2.new() }, hud)
	sb.Parent = hid; kb.Parent = hid; kxpBar.Parent = hid; qp.Parent = hid
end
local tree = new("Frame", { Position = UDim2.new(0.5, -330, 0.5, -170), Size = UDim2.new(0, 660, 0, 340), BackgroundColor3 = Color3.fromRGB(24, 26, 32), BorderSizePixel = 0, Visible = false, ZIndex = 20 }, hud)
rim(tree, GOLD, 2)
local tt = text(tree, UDim2.new(0, 20, 0, 12), UDim2.new(1, -80, 0, 34), "", 22, Color3.fromRGB(240, 196, 64), Enum.Font.Arcade)
local tx = new("TextButton", { Position = UDim2.new(1, -50, 0, 12), Size = UDim2.new(0, 34, 0, 34), BackgroundColor3 = Color3.fromRGB(44, 48, 60), Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Arcade, TextSize = 18, BorderSizePixel = 0 }, tree)
tx.MouseButton1Click:Connect(function() tree.Visible = false end)
local cells = {}
for b = 0, 3 do
	text(tree, UDim2.new(0, 20 + b * 158, 0, 60), UDim2.new(0, 150, 0, 24), KTAL[b + 1][1], 17, Color3.new(1, 1, 1), Enum.Font.BuilderSansBold, Enum.TextXAlignment.Center)
	for i = 0, 3 do
		local c = new("TextButton", { Position = UDim2.new(0, 20 + b * 158, 0, 92 + i * 58), Size = UDim2.new(0, 150, 0, 50), BackgroundColor3 = Color3.fromRGB(44, 48, 60), Text = KTAL[b + 1][2][i + 1],
			TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.BuilderSansMedium, TextSize = 15, TextWrapped = true, BorderSizePixel = 0 }, tree)
		rim(c, Color3.fromRGB(20, 22, 28), 2)
		c.MouseButton1Click:Connect(function() Cmd:FireServer("kt", b) end)
		cells[b * 4 + i] = c
	end
end
kb.MouseButton1Click:Connect(function() tree.Visible = not tree.Visible end)
-- (K is the storage key in the game: the talent window opens from the King's bar)
RunS.Heartbeat:Connect(function()
	local title = lp:GetAttribute("Title")
	kb.Visible = not title and (State:GetAttribute("KPts") or 0) > 0; kxpBar.Visible = not title
	if title then tree.Visible = false return end
	local l, x, nx, pts, kt = State:GetAttribute("KLvl") or 1, State:GetAttribute("KXP") or 0, State:GetAttribute("KNext") or 0, State:GetAttribute("KPts") or 0, State:GetAttribute("KT") or 0
	kb.Text = "King Lv " .. l .. "  -  a talent to choose" .. ((pts > 1) and ("  (+" .. pts .. ")") or "")
	-- King's panel (option): Full also shows the level row, Skills only drops the orders and the xp line unless the King's view is on
	local kp = lp:GetAttribute("P_kpan") or 1
	if kp == 0 and pts <= 0 then kb.Visible = not title kb.Text = "King Lv " .. l .. ((nx > 0) and ("  XP " .. x .. "/" .. nx) or "  MAX") end
	kxpBar.Visible = not title and kp ~= 2
	for _, ob in pairs(ORDB) do ob.Visible = kp ~= 2 or lp:GetAttribute("KingCam") == true end
	kb.BackgroundColor3 = Color3.fromRGB(40, 110, 50)
	kxpFill.Size = UDim2.new((nx > 0) and math.clamp(x / nx, 0, 1) or 1, 0, 1, 0)
	if tree.Visible then
		tt.Text = "The King - level " .. l .. "   XP " .. x .. ((nx > 0) and ("/" .. nx) or "") .. "   points " .. pts
		for bit, c in pairs(cells) do
			local has = (kt // (2 ^ bit)) % 2 == 1
			local i = bit % 4
			local prevHas = i == 0 or (kt // (2 ^ (bit - 1))) % 2 == 1
			c.BackgroundColor3 = has and Color3.fromRGB(56, 140, 48) or ((prevHas and pts > 0) and Color3.fromRGB(120, 92, 30) or Color3.fromRGB(44, 48, 60))
		end
	end
end)

-- ACHTOAST: "Advancement Made!" toasts, top right, one after the other
local tq, showing = {}, false
local function showNext()
	if showing or #tq == 0 then return end
	showing = true
	local a = table.remove(tq, 1)
	local f = new("Frame", { Position = UDim2.new(1, 10, 0, 150), Size = UDim2.new(0, 300, 0, 64), BackgroundColor3 = Color3.fromRGB(33, 33, 33), BorderSizePixel = 0, ZIndex = 40 }, hud)
	rim(f, Color3.fromRGB(85, 85, 85), 3)
	local ic = new("Frame", { Position = UDim2.new(0, 10, 0, 12), Size = UDim2.new(0, 40, 0, 40), BackgroundColor3 = Color3.fromRGB(196, 158, 76), BorderSizePixel = 0, ZIndex = 41 }, f)
	rim(ic, Color3.fromRGB(120, 90, 30), 2)
	local t1 = text(f, UDim2.new(0, 62, 0, 8), UDim2.new(1, -70, 0, 22), "Achievement", 16, Color3.fromRGB(255, 255, 85), Enum.Font.Arcade)
	local t2 = text(f, UDim2.new(0, 62, 0, 32), UDim2.new(1, -70, 0, 22), a[1], 16, Color3.new(1, 1, 1), Enum.Font.Arcade)
	t1.ZIndex = 41; t2.ZIndex = 41
	local TS = game:GetService("TweenService")
	TS:Create(f, TweenInfo.new(lp:GetAttribute("P_rm") and 0 or 0.35), { Position = UDim2.new(1, -310, 0, 150) }):Play() -- reduce motion: no slide
	task.delay(4, function()
		TS:Create(f, TweenInfo.new(lp:GetAttribute("P_rm") and 0 or 0.35), { Position = UDim2.new(1, 10, 0, 150) }):Play()
		task.wait(0.4)
		f:Destroy()
		showing = false
		showNext()
	end)
end
Fx.OnClientEvent:Connect(function(kind, name, desc)
	if kind ~= "ach" then return end
	-- hd-quality4: only the achievements of the heroes' game (NaranxiaCatalog.ACHIEVEMENTS), and only for a hero in the battle
	-- (the server still gives the old ones when the steward builds a house)
	local okC, CAT = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaCatalog", 5)) end)
	local a = okC and type(CAT) == "table" and CAT.ACH_BY_NAME and CAT.ACH_BY_NAME[name]
	if not a or lp:GetAttribute("InGame") ~= true then return end
	table.insert(tq, { name, a[3] })
	NUI.snd("fanfare")
	showNext()
end)

-- GAMEOVER: the end of the game, as in the game: score, waves, earned, kills by who, best unit, men lost, kills wave by wave
local HSv = game:GetService("HttpService")
local go = new("Frame", { Position = UDim2.new(0.5, -320, 0.5, -230), Size = UDim2.new(0, 640, 0, 390), BackgroundColor3 = Color3.fromRGB(24, 18, 22), BackgroundTransparency = 0.04, BorderSizePixel = 0, Visible = false, ZIndex = 25 }, hud)
rim(go, Color3.fromRGB(170, 50, 60), 2)
local function gl(y, h2, ts, col, font) local l = text(go, UDim2.new(0, 20, 0, y), UDim2.new(1, -40, 0, h2), "", ts, col, font, Enum.TextXAlignment.Center) l.ZIndex = 26 l.RichText = true return l end
local gT = gl(8, 38, 34, Color3.fromRGB(233, 185, 60), Enum.Font.Arcade)
local gF = gl(46, 18, 16, Color3.fromRGB(224, 224, 224))
local gA = gl(64, 18, 14, Color3.fromRGB(201, 184, 154))
local gS = gl(84, 28, 24, Color3.new(1, 1, 1), Enum.Font.BuilderSansBold)
local gW = gl(114, 20, 16, Color3.fromRGB(224, 224, 224))
local gE = gl(136, 20, 15, Color3.fromRGB(240, 220, 168))
local gK = gl(158, 22, 14, Color3.fromRGB(200, 200, 210))
-- the game's ambience line under the title, one per wave number (ui/hud.js)
local GOAMB = { "The last light goes out. Only the walls remember.", "The rebels will tell it: the bastion held until the end.", "Dawn did not come. Not this time.",
	"The horde walks on. The old world was lost twice.", "The banner of King Naraige falls, but it can be raised again.", "Rise again, King. The bastion needs you." }
local gB = gl(182, 22, 16, Color3.fromRGB(240, 196, 64))
local gC = gl(206, 20, 14, Color3.fromRGB(170, 170, 180))
local chart = new("Frame", { Position = UDim2.new(0, 40, 0, 230), Size = UDim2.new(1, -80, 0, 110), BackgroundColor3 = Color3.fromRGB(16, 14, 18), BorderSizePixel = 0, ZIndex = 26 }, go)
local lastKey = ""
RunS.Heartbeat:Connect(function()
	-- hd-quality4: off. The heroes' game has its own results (NaranxiaBattleHUD); this panel showed under them.
	go.Visible = false
	if not go.Visible then return end
	local key = tostring(State:GetAttribute("GO_Score")) .. tostring(State:GetAttribute("GO_Wave"))
	if key == lastKey then return end
	lastKey = key
	gT.Text = "Your kingdom fell!"
	gF.Text = "Naranxia has fallen to the horde"
	gA.Text = GOAMB[((State:GetAttribute("Wave") or 0) % 6) + 1]
	gS.Text = 'Score: <font color="#ffff55">' .. tostring(State:GetAttribute("GO_Score") or 0) .. "</font>"
	gW.Text = "Waves survived: " .. tostring(State:GetAttribute("GO_Waves") or 0) .. "    Zombies slain: " .. tostring(State:GetAttribute("GO_Kills") or 0) .. "    Best: wave " .. tostring(State:GetAttribute("GO_Best") or 0)
	local ok, e = pcall(HSv.JSONDecode, HSv, State:GetAttribute("GO_Earned") or "[0,0,0,0]")
	if ok then gE.Text = string.format("Earned: %d gold    %d wood    %d stone    %d food", e[1] or 0, e[2] or 0, e[3] or 0, e[4] or 0) end
	local ok2, by = pcall(HSv.JSONDecode, HSv, State:GetAttribute("GO_By") or "{}")
	if ok2 then
		local l = {}
		for k, v in pairs(by) do l[#l + 1] = { k, v } end
		table.sort(l, function(a, b) return a[2] > b[2] end)
		local s = {}
		for i = 1, math.min(6, #l) do s[#s + 1] = l[i][1] .. " " .. l[i][2] end
		gK.Text = table.concat(s, "   ")
	end
	gB.Text = "Best unit: " .. tostring(State:GetAttribute("GO_BestUnit") or "-") .. "    Units lost: " .. tostring(State:GetAttribute("GO_Lost") or 0)
	gC.Text = "Zombies slain, wave by wave"
	for _, c in ipairs(chart:GetChildren()) do c:Destroy() end
	local ok3, wl = pcall(HSv.JSONDecode, HSv, State:GetAttribute("GO_Wave") or "[]")
	if ok3 and #wl > 0 then
		local mx = 1
		for _, v in ipairs(wl) do mx = math.max(mx, v) end
		local bw = math.max(2, math.floor(560 / #wl) - 2)
		for i, v in ipairs(wl) do
			local hgt = math.max(2, math.floor(v / mx * 100))
			new("Frame", { Position = UDim2.new(0, 4 + (i - 1) * (bw + 2), 1, -hgt - 4), Size = UDim2.new(0, bw, 0, hgt), BackgroundColor3 = Color3.fromRGB(200, 70, 70), BorderSizePixel = 0, ZIndex = 27 }, chart)
		end
	end
end)

-- TESTMODE (F10, solo only) and the bug report (F8): the report only reads the state
local tpn = new("Frame", { Position = UDim2.new(0, 380, 0, 58), Size = UDim2.new(0, 240, 0, 300), BackgroundColor3 = Color3.fromRGB(30, 22, 40), BorderSizePixel = 0, Visible = false, ZIndex = 35 }, hud)
rim(tpn, Color3.fromRGB(170, 110, 230), 2)
local tl = text(tpn, UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 22), "TEST MODE (F10)", 15, Color3.fromRGB(210, 170, 255), Enum.Font.Arcade, Enum.TextXAlignment.Center)
tl.ZIndex = 36
local TB = { { "res", "+1000 of everything" }, { "wave", "Call the wave" }, { "skip", "Skip a wave" }, { "build", "Finish all buildings" }, { "heal", "Heal the army" },
	{ "clear", "Kill all the dead" }, { "research", "All research" }, { "kxp", "King +100 XP" }, { "night", "Night on / off" } }
for i, b in ipairs(TB) do
	local bt = new("TextButton", { Position = UDim2.new(0, 10, 0, 32 + (i - 1) * 29), Size = UDim2.new(1, -20, 0, 26), BackgroundColor3 = Color3.fromRGB(60, 44, 80), Text = b[2],
		TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.BuilderSansMedium, TextSize = 14, BorderSizePixel = 0, ZIndex = 36 }, tpn)
	bt.MouseButton1Click:Connect(function() Cmd:FireServer("test", b[1]) end)
end
local rp = new("Frame", { Position = UDim2.new(0.5, -300, 0.5, -200), Size = UDim2.new(0, 600, 0, 400), BackgroundColor3 = Color3.fromRGB(20, 22, 28), BorderSizePixel = 0, Visible = false, ZIndex = 45 }, hud)
rim(rp, GOLD, 2)
local rpt = text(rp, UDim2.new(0, 16, 0, 8), UDim2.new(1, -32, 0, 26), "Bug report (F8) - select the text and copy it", 16, Color3.fromRGB(240, 196, 64), Enum.Font.BuilderSansBold)
rpt.ZIndex = 46
local box = new("TextBox", { Position = UDim2.new(0, 16, 0, 40), Size = UDim2.new(1, -32, 1, -56), BackgroundColor3 = Color3.fromRGB(12, 12, 16), TextColor3 = Color3.fromRGB(220, 220, 220),
	Font = Enum.Font.Code, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ClearTextOnFocus = false, TextEditable = false,
	MultiLine = true, TextWrapped = true, BorderSizePixel = 0, ZIndex = 46, Text = "" }, rp)
local logs = {}
game:GetService("LogService").MessageOut:Connect(function(m, t) if t == Enum.MessageType.MessageError or t == Enum.MessageType.MessageWarning then table.insert(logs, m) if #logs > 12 then table.remove(logs, 1) end end end)
local function report()
	local a = State:GetAttributes()
	local keys = {}
	for k in pairs(a) do keys[#keys + 1] = k end
	table.sort(keys)
	local L = { "Naranxia (Roblox) report - " .. os.date("!%Y-%m-%d %H:%M UTC"), "Player: " .. lp.Name .. "   players on the server: " .. #Players:GetPlayers() }
	local cnt = {}
	for _, m in ipairs(G.Units:GetChildren()) do local t = (m:GetAttribute("Team") or "?") .. ":" .. (m:GetAttribute("Type") or "?") cnt[t] = (cnt[t] or 0) + 1 end
	local u = {}
	for k, v in pairs(cnt) do u[#u + 1] = k .. "=" .. v end
	table.insert(L, "Units: " .. table.concat(u, " "))
	table.insert(L, "Buildings: " .. #G.Structures:GetChildren())
	local st = {}
	for _, k in ipairs(keys) do local v = a[k] if type(v) ~= "string" or #v < 60 then st[#st + 1] = k .. "=" .. tostring(v) end end
	table.insert(L, "State: " .. table.concat(st, " "))
	table.insert(L, "Recent errors:")
	for _, m in ipairs(logs) do table.insert(L, "  " .. m) end
	return table.concat(L, "\n")
end
game:GetService("UserInputService").InputBegan:Connect(function(io, gpe)
	if gpe then return end
	if io.KeyCode == Enum.KeyCode.F10 and not lp:GetAttribute("Title") then
		if not RunS:IsStudio() then return end -- hd-quality4: the server answers the test tools in Studio only
		if #Players:GetPlayers() > 1 then return end
		tpn.Visible = not tpn.Visible
	elseif io.KeyCode == Enum.KeyCode.F8 then
		rp.Visible = not rp.Visible
		if rp.Visible then box.Text = report() end
	elseif io.KeyCode == Enum.KeyCode.Backspace and rp.Visible then
		task.defer(function() rp.Visible = false lp:SetAttribute("BugOpen", false) end)
	end
	if rp.Visible then lp:SetAttribute("BugOpen", true) elseif io.KeyCode == Enum.KeyCode.F8 then lp:SetAttribute("BugOpen", false) end
end)
-- the settings' Report a bug [F8]
lp:GetAttributeChangedSignal("OpenBug"):Connect(function()
	if lp:GetAttribute("OpenBug") then lp:SetAttribute("OpenBug", false) rp.Visible = true box.Text = report() lp:SetAttribute("BugOpen", true) end
end)

-- HPBARS: a life bar over every hurt unit and building near the camera; puffs when the dead fall and buildings crumble
local bars = {}
local function barFor(m)
	local b = bars[m]
	if b then return b end
	local part = m:FindFirstChild("Body") or m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not part then return nil end
	local bg = Instance.new("BillboardGui")
	local big = m:GetAttribute("Kind") == "Building"
	bg.Size = UDim2.new(0, big and 70 or 34, 0, big and 7 or 5)
	bg.StudsOffsetWorldSpace = Vector3.new(0, big and (m:GetExtentsSize().Y * 0.5 + 3) or 5, 0)
	bg.AlwaysOnTop = true; bg.LightInfluence = 0; bg.Adornee = part; bg.MaxDistance = 260
	local back = Instance.new("Frame"); back.Size = UDim2.fromScale(1, 1); back.BackgroundColor3 = Color3.fromRGB(20, 20, 20); back.BorderSizePixel = 0; back.Parent = bg
	local fill = Instance.new("Frame"); fill.Size = UDim2.fromScale(1, 1); fill.BorderSizePixel = 0; fill.Parent = back
	bg.Parent = hud
	b = { bg = bg, fill = fill }
	bars[m] = b
	return b
end
-- HURTSET: the hurt models, kept by their HP and MaxHP signals
local HURT = {}
do
	local function chk(m)
		local hp, mx = m:GetAttribute("HP"), m:GetAttribute("MaxHP")
		if hp and mx and mx > 0 and hp < mx and hp > 0 then HURT[m] = true else HURT[m] = nil end
	end
	local function watchHP(m)
		m:GetAttributeChangedSignal("HP"):Connect(function() chk(m) end)
		m:GetAttributeChangedSignal("MaxHP"):Connect(function() chk(m) end)
		chk(m)
	end
	for _, folder in ipairs({ G.Units, G.Structures }) do
		for _, m in ipairs(folder:GetChildren()) do watchHP(m) end
		folder.ChildAdded:Connect(watchHP)
		folder.ChildRemoved:Connect(function(m) HURT[m] = nil end)
	end
end
local acc2 = 0
RunS.Heartbeat:Connect(function(dt)
	acc2 += dt
	if acc2 < 0.2 then return end
	acc2 = 0
	local cam = workspace.CurrentCamera
	local cpos = cam.CFrame.Position
	local seen = {}
	-- every bar with the option Health bars: Always, or while Alt is held (game: Hold Alt)
	local src = HURT
	local ALLB = lp:GetAttribute("P_hba") == true or game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftAlt)
	if ALLB then src = {} for _, f in ipairs({ G.Units, G.Structures }) do for _, m in ipairs(f:GetChildren()) do src[m] = true end end end
	for m in pairs(src) do
		do
			local hp, mx = m:GetAttribute("HP"), m:GetAttribute("MaxHP")
			if hp and mx and mx > 0 and (hp < mx or ALLB) and hp > 0 and m.Parent then
				local p = m:GetPivot().Position
				if (p - cpos).Magnitude < 260 then
					local b = barFor(m)
					if b then
						seen[m] = true
						local f = math.clamp(hp / mx, 0, 1)
						b.fill.Size = UDim2.new(f, 0, 1, 0)
						local team = m:GetAttribute("Team")
						-- colour-blind mode: green becomes blue and red orange (drawing.js CBP)
						local cbm = lp:GetAttribute("P_cb") == true
						b.fill.BackgroundColor3 = (team == "zombie") and (cbm and Color3.fromRGB(255, 179, 71) or Color3.fromRGB(200, 60, 60)) or ((f > 0.5) and (cbm and Color3.fromRGB(42, 104, 184) or Color3.fromRGB(90, 200, 80)) or (f > 0.25 and Color3.fromRGB(230, 190, 60) or (cbm and Color3.fromRGB(138, 74, 0) or Color3.fromRGB(220, 70, 60))))
						b.bg.Enabled = true
					end
				end
			end
		end
	end
	for m, b in pairs(bars) do
		if not m.Parent then b.bg:Destroy() bars[m] = nil elseif not seen[m] then b.bg.Enabled = false end
	end
end)
local function puff(pos, col, n, size)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.Transparency = 1; p.Size = Vector3.new(1, 1, 1); p.CFrame = CFrame.new(pos); p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"; e.Color = ColorSequence.new(col); e.Size = NumberSequence.new(size or 2, (size or 2) * 2)
	e.Transparency = NumberSequence.new(0.2, 1); e.Lifetime = NumberRange.new(0.6, 1.2); e.Speed = NumberRange.new(4, 9); e.SpreadAngle = Vector2.new(180, 180); e.Rate = 0
	e.Parent = p
	e:Emit(n or 10)
	game:GetService("Debris"):AddItem(p, 2)
end
local lastPos = {}
G.Units.ChildAdded:Connect(function(m) task.wait() if m:IsA("Model") then lastPos[m] = m:GetPivot().Position end end)
G.Units.ChildRemoved:Connect(function(m)
	local p = lastPos[m]
	lastPos[m] = nil
	if p and (p - workspace.CurrentCamera.CFrame.Position).Magnitude < 300 then
		puff(p + Vector3.new(0, 3, 0), m:GetAttribute("Team") == "zombie" and Color3.fromRGB(90, 120, 70) or Color3.fromRGB(140, 30, 30), 8, 1.6)
	end
end)
-- LASTPOS10: the server moves units ten times a second, so their last spot is read ten times a second, not every frame
local lpAcc = 0
RunS.Heartbeat:Connect(function(dt)
	lpAcc += dt
	if lpAcc < 0.1 then return end
	lpAcc = 0
	for m in pairs(lastPos) do if m.Parent then lastPos[m] = m:GetPivot().Position end end
end)
G.Structures.ChildRemoved:Connect(function(m)
	if m:IsA("Model") and (m:GetAttribute("HP") or 1) <= 0 then
		local ok, cf = pcall(function() return m:GetPivot() end)
		if ok then puff(cf.Position + Vector3.new(0, 6, 0), Color3.fromRGB(150, 146, 136), 30, 6) end
	end
end)

-- QUESTLOGWIN: the game's quest log (ui/quest-panel.js questLog, ref 21): night veil, a centred window, the chapters and quests in two columns
-- (one when it fits), each with its box, title and reward (progress and reward on the current one), the current quest's line under them,
-- then Turn quests off / on, Hide panel / Show panel and Close
do
	local K = NUI
	local lg = Instance.new("ScreenGui")
	lg.Name = "NaranxiaQuestLog"; lg.ResetOnSpawn = false; lg.IgnoreGuiInset = true; lg.DisplayOrder = 60; lg.Enabled = false
	lg.Parent = lp:WaitForChild("PlayerGui")
	local root = K.root(lg)
	local holder
	-- the box of a quest (quest-panel.js box): 0 to come, 1 now, 2 done, 3 skipped
	local function qbox(p, x, y, s, st)
		K.R(p, x, y, s, s, K.hex(st == 2 and "2f7a3a" or "0c1018"), st == 2 and 1 or 0.6)
		local c = K.hex(st == 1 and "f2c862" or st == 2 and "9af0a8" or "7d8696")
		K.R(p, x, y, s, 1, c) K.R(p, x, y + s - 1, s, 1, c) K.R(p, x, y, 1, s, c) K.R(p, x + s - 1, y, 1, s, c)
		if st == 1 then K.R(p, x + s / 2 - 1.5, y + s / 2 - 1.5, 3, 3, c) end
		if st == 2 then K.T(p, "✓", x + s / 2, y - 0.5, s / 9, K.hex("ffffff"), { al = "center", w = s }) end
	end
	local function build()
		if holder then holder:Destroy() holder = nil end
		if not lg.Enabled then return end
		local UW, UH = K.UW(root), 360
		holder = K.box(root, 0, 0, UW, UH)
		K.R(holder, 0, 0, UW, UH, K.hex("050810"), 0.78)
		-- the quests from the server: chapter=title=reward, | apart; their state from QuestLog
		local QS = {}
		for e in string.gmatch(State:GetAttribute("QuestRW") or "", "[^|]+") do
			local c, t, r = e:match("^(%d+)=(.-)=(.*)$")
			if c then QS[#QS + 1] = { c = tonumber(c), t = t, r = r } end
		end
		if #QS == 0 then for i, t in ipairs(QT) do QS[i] = { c = QC[i] or 1, t = t, r = "" } end end
		local log = State:GetAttribute("QuestLog") or ""
		local on = State:GetAttribute("QuestsOn") ~= false
		local cur = State:GetAttribute("Quest") or 0
		local rows, lc, nd = {}, -1, 0
		for i, q in ipairs(QS) do
			local s = tonumber(log:sub(i, i)) or 0
			if s == 1 or s == 2 then nd += 1 end
			if q.c ~= lc then lc = q.c rows[#rows + 1] = { h = QCH[q.c] or "" } end
			rows[#rows + 1] = { q = q, i = i, st = (s == 2 and 3) or (s == 1 and 2) or (i == cur and 1) or 0 }
		end
		local availH = UH - 12 - 30 - 44
		local cols = (availH / #rows < 11 and UW >= 440) and 2 or 1
		local per = math.ceil(#rows / cols)
		local w = math.min(UW - 12, cols == 2 and 600 or 330)
		local rh = math.max(8, math.min(13, math.floor(availH / per)))
		local sc = math.min(0.85, rh / 13)
		local h = 30 + per * rh + 44
		local x = math.round((UW - w) / 2)
		local y = math.max(6, math.round((UH - h) / 2))
		local cw = (w - 16 - (cols - 1) * 14) / cols
		K.menuPanel(holder, x, y, w, h)
		K.kitFrame(holder, x + 2, y + 2, w - 4, h - 4, false, 0.5)
		K.goldTitle(holder, "Quest log", x + w / 2, y + 7, 13, "center", w - 80)
		K.T(holder, nd .. "/" .. #QS, x + w - 12, y + 11, 0.8, K.hex("f2d48a"), { al = "right", w = 60 })
		for k, r in ipairs(rows) do
			local cx = x + 8 + math.floor((k - 1) / per) * (cw + 14)
			local ry = y + 28 + ((k - 1) % per) * rh
			if r.h then
				local l = K.T(holder, r.h, cx, ry + rh - 9 * sc - 1, sc, K.hex("f2d48a"))
				local tw = game:GetService("TextService"):GetTextSize(r.h, K.fontPx(sc), Enum.Font.Gotham, Vector2.new(1000, 100)).X / K.Z
				K.R(holder, cx + tw + 5, ry + rh - 4, math.max(0, cw - tw - 5), 1, K.KC.goldD, 0.8)
				l.TextTruncate = Enum.TextTruncate.AtEnd
			else
				local st = r.st
				if st == 1 then K.R(holder, cx - 2, ry, cw + 4, rh, K.hex("f2c862"), 0.12) end
				qbox(holder, cx + 2, ry + (rh - math.min(9, rh - 2)) / 2, math.min(9, rh - 2), st)
				local right = st == 3 and "Skipped" or (st == 1 and on) and ((State:GetAttribute("QuestP") or 0) .. "/" .. (State:GetAttribute("QuestM") or 1) .. "  " .. r.q.r) or r.q.r
				local rc = st == 1 and K.hex("f2d48a") or (st == 0 or st == 3) and K.hex("7d8696") or K.hex("c9d2e0")
				K.T(holder, right, cx + cw, ry + (rh - 9 * sc * 0.9) / 2, sc * 0.9, rc, { al = "right", w = cw * 0.45 })
				local tl = K.T(holder, r.q.t, cx + 16, ry + (rh - 9 * sc) / 2, sc, K.hex(st == 2 and "9af0a8" or st == 1 and "ffffff" or "8f98a8"), { w = cw * 0.55 - 16, fit = true })
				tl.TextTruncate = Enum.TextTruncate.AtEnd
			end
		end
		local fy = y + 28 + per * rh + 4
		local s = (not on) and "Quests are off" or (cur > 0 and (State:GetAttribute("QuestD") or "")) or "All quests complete"
		K.T(holder, s, x + w / 2, fy + 2, 0.8, K.hex((on and cur > 0) and "ffffff" or "c9d2e0"), { al = "center", w = w - 20, fit = true })
		local bw = math.min(104, (w - 16 - 12) / 3)
		local bx, by = x + (w - (bw * 3 + 12)) / 2, fy + 17
		K.bevelBtn(holder, bx, by, bw, 17, on and "Turn quests off" or "Turn quests on", on and "red" or "go", function() Cmd:FireServer("quests", not on) end, { sc = 0.75 })
		K.bevelBtn(holder, bx + bw + 6, by, bw, 17, hidden and "Show panel" or "Hide panel", "dark", function() hidden = not hidden build() end, { sc = 0.75 })
		K.bevelBtn(holder, bx + 2 * (bw + 6), by, bw, 17, "Close", "dark", function() lp:SetAttribute("QuestLogOpen", false) end, { sc = 0.75 })
	end
	local function sync()
		lg.Enabled = lp:GetAttribute("QuestLogOpen") == true and not lp:GetAttribute("Title") and State:GetAttribute("Phase") ~= "over"
		build()
	end
	lp:GetAttributeChangedSignal("QuestLogOpen"):Connect(sync)
	for _, a in ipairs({ "QuestLog", "QuestsOn", "QuestP", "Quest", "QuestRW" }) do State:GetAttributeChangedSignal(a):Connect(function() if lg.Enabled then build() end end) end
	root:GetAttributeChangedSignal("UW"):Connect(function() if lg.Enabled then build() end end)
	-- the folded panel: a small plate where the panel was, a click shows it again
	local qmini = new("TextButton", { Position = UDim2.new(0, 6, 0, 58), Size = UDim2.new(0, 120, 0, 26), BackgroundColor3 = Color3.fromRGB(34, 40, 64), Text = "Quests", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Arcade, TextSize = 14, BorderSizePixel = 0, Visible = false }, hud)
	NUI.skinPlate(qmini)
	qmini.MouseButton1Click:Connect(function() hidden = false end)
	RunS.Heartbeat:Connect(function()
		qmini.Visible = hidden and State:GetAttribute("QuestsOn") ~= false and (State:GetAttribute("Quest") or 0) > 0 and not lp:GetAttribute("Title") and not lg.Enabled
	end)
end

-- WORLDMAP: the game's world map (ui/minimap.js drawMapModal, key M, the Map button): veil, panel, title and legend, the island, a click jumps the view there
do
	local K = NUI
	local wg = Instance.new("ScreenGui")
	wg.Name = "NaranxiaWorldMap"; wg.ResetOnSpawn = false; wg.IgnoreGuiInset = true; wg.DisplayOrder = 61; wg.Enabled = false
	wg.Parent = lp:WaitForChild("PlayerGui")
	local root = K.root(wg)
	local holder
	local function build()
		if holder then holder:Destroy() holder = nil end
		if not wg.Enabled then return end
		local UW, UH = K.UW(root), 360
		holder = K.box(root, 0, 0, UW, UH)
		local veil = K.new("TextButton", { Size = K.U2(UW, UH), BackgroundColor3 = K.hex("050810"), BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, holder)
		veil.MouseButton1Click:Connect(function() lp:SetAttribute("WorldMap", false) end) -- hd-quality4: a click beside the map closes it
		local ah = UH - 68
		local mw = math.min(UW - 20, ah)
		local pw, ph = mw + 16, mw + 50
		local px, py = (UW - pw) / 2, (UH - ph) / 2
		local mx, my = px + 8, py + 30
		K.panFrame(holder, px, py, pw, ph)
		K.icon(holder, "map", px + 8, py + 7, 15)
		K.goldTitle(holder, "World map", px + 26, py + 8, 12, "left", pw * 0.4)
		-- legend, right to left from the close button
		local lx = px + pw - 8 - 18 - 6
		for _, e in ipairs({ { "Zombie portal", K.hex("a050e6") }, { "Castle", K.hex("e8c45a") }, { "You", K.hex("ffffff") } }) do
			local tw = game:GetService("TextService"):GetTextSize(e[1], K.fontPx(0.85), Enum.Font.Gotham, Vector2.new(1000, 100)).X / K.Z
			lx -= tw + 13 + 8
			K.R(holder, lx, py + 11, 9, 9, e[2])
			K.T(holder, e[1], lx + 13, py + 10.5, 0.85, K.hex("ead8ba"))
		end
		local cb = K.bevelBtn(holder, px + pw - 8 - 18, py + 6, 18, 18, "x", "red", function() lp:SetAttribute("WorldMap", false) end, { sc = 0.9 })
		cb.Name = "Close"
		K.R(holder, mx - 2, my - 2, mw + 4, mw + 4, K.hex("0b0f1a"))
		local img = K.new("ImageButton", { Position = K.U2(mx, my), Size = K.U2(mw, mw), BackgroundColor3 = Color3.fromRGB(14, 20, 34), BorderSizePixel = 0, AutoButtonColor = false,
			ResampleMode = Enum.ResamplerMode.Pixelated }, holder)
		pcall(function() img.ImageContent = land.ImageContent end)
		-- markers: the castle and the buildings, the portals of the horde, the rebel camps and ruins, the army and the dead
		local cp = State:GetAttribute("CastlePos") or Vector3.zero
		local function mark(p, s, col)
			local u, v = (p.X - cp.X + MAPR) / (2 * MAPR), (p.Z - cp.Z + MAPR) / (2 * MAPR)
			if u < 0 or u > 1 or v < 0 or v > 1 then return end
			K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(u, v), Size = K.U2(s, s), BackgroundColor3 = col, BorderSizePixel = 0 }, img)
		end
		for _, m in ipairs(FS:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, m:GetAttribute("Type") == "castle" and 6 or 3, Color3.fromRGB(232, 196, 90)) end end
		if FP then for _, m in ipairs(FP:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, 6, Color3.fromRGB(160, 80, 230)) end end end
		local FF = G:FindFirstChild("Features")
		if FF then for _, m in ipairs(FF:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, 4, m:GetAttribute("Kind") == "Camp" and Color3.fromRGB(110, 220, 80) or Color3.fromRGB(200, 170, 110)) end end end
		for _, m in ipairs(FU:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, 2, m:GetAttribute("Team") == "player" and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(220, 50, 50)) end end
		-- hd-quality4: the hero himself, a white square over everything
		do
			local hid = lp:GetAttribute("HeroId") or 0
			if hid ~= 0 then for _, m in ipairs(FU:GetChildren()) do if m:IsA("Model") and m:GetAttribute("Id") == hid then mark(m:GetPivot().Position, 5, Color3.new(1, 1, 1)) end end end
		end
		img.MouseButton1Click:Connect(function()
			if true then lp:SetAttribute("WorldMap", false) return end -- hd-quality4: a hero walks there himself: a click only closes the map
			-- the GUI ignores the top inset, like the pointer position
			local m = game:GetService("UserInputService"):GetMouseLocation()
			local u = math.clamp((m.X - img.AbsolutePosition.X) / img.AbsoluteSize.X, 0, 1)
			local v = math.clamp((m.Y - img.AbsolutePosition.Y) / img.AbsoluteSize.Y, 0, 1)
			lp:SetAttribute("CamTo", Vector3.new(cp.X - MAPR + u * 2 * MAPR, cp.Y, cp.Z - MAPR + v * 2 * MAPR))
			lp:SetAttribute("WorldMap", false)
		end)
		K.T(holder, "You are the white square.   M or Backspace: close", mx, my + mw + 6, 0.85, K.hex("b59773"))
	end
	local function sync()
		-- hd-quality4: the world map is the battle's
		if lp:GetAttribute("WorldMap") == true and lp:GetAttribute("InGame") ~= true then lp:SetAttribute("WorldMap", false) return end
		wg.Enabled = lp:GetAttribute("WorldMap") == true and not lp:GetAttribute("Title")
		build()
	end
	lp:GetAttributeChangedSignal("WorldMap"):Connect(sync)
	lp:GetAttributeChangedSignal("InGame"):Connect(function() if lp:GetAttribute("WorldMap") then sync() end end)
	root:GetAttributeChangedSignal("UW"):Connect(function() if wg.Enabled then build() end end)
end
