-- NaranxiaGuide: the game's video guide (ui/video-guide.js): 14 chapters, timed captions, play / prev / next, a live scene per chapter
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local lp = Players.LocalPlayer
local GOLD = Color3.fromRGB(200, 160, 70)
local PIX = Enum.Font.Arcade
local SANS = Enum.Font.GothamMedium

-- [title, duration, captions {t, text}, scene types]
local CH = {
	{ "Gather", 17.5, { { 0, "Drag a box around your peasants to select them" }, { 2.6, "Right-click a tree, a rock or gold: your peasants gather it" }, { 9.5, "They carry everything back to the castle: your stock grows" } }, { "peasant", "peasant", "castle" } },
	{ "Build", 18, { { 0, "Open the build menu and choose a building" }, { 2.4, "Click the ground to place it" }, { 6.5, "Your peasants build it: every building has a cost" } }, { "castle", "house", "peasant" } },
	{ "Population and food", 18, { { 0, "Population limit reached: build houses in the Town menu" }, { 4.5, "Farms give food: put a peasant on each farm" }, { 9.4, "Every new unit costs food" } }, { "house", "farm", "peasant" } },
	{ "Train an army", 20.5, { { 0, "Build barracks, then train soldiers in the Train bar" }, { 5, "Knights fight up close, archers shoot from behind" }, { 14, "Select your soldiers and right-click to send them" } }, { "barracks", "knight", "archer" } },
	{ "Walls and towers", 20, { { 0, "Zombies follow the red lines: block them with walls" }, { 5.5, "Add a gate so your own units can pass" }, { 8.4, "Towers shoot every zombie in range" } }, { "wall", "tower", "gate" } },
	{ "The night and the horde", 21.5, { { 0, "The top bar counts down to the next wave" }, { 4, "At night the horde comes: keep your soldiers near the walls" }, { 15.5, "Hold until dawn: every wave is stronger than the last" } }, { "zombie", "knight", "wall" } },
	{ "Research", 18, { { 0, "Build an Academy to research" }, { 3, "Each research takes time and makes your kingdom stronger" }, { 9, "Masonry lets you build in stone" } }, { "academy", "peasant" } },
	{ "The King", 18, { { 0, "Summon King Naraige at the castle: he arrives with 2 royal guards" }, { 6, "He fights the horde and gains levels" }, { 11, "His skills can turn a fight: use them at the right time" } }, { "king", "guard", "guard" } },
	{ "Co-op", 20, { { 0, "Co-op: host a game and share the room code with a friend" }, { 4.5, "Two kingdoms, one horde: defend together" }, { 13.4, "Send a convoy to share resources with your partner" } }, { "castle", "castle" } },
	{ "Traps", 18, { { 0, "Spike traps are in the Defense menu: cheap, one tile each" }, { 5.5, "Zombies walking on a trap are hurt until it breaks" }, { 11, "Research Boiling oil: your walls scald the zombies that touch them" } }, { "trap", "zombie", "wall" } },
	{ "Seasons", 17.5, { { 0, "A season lasts 4 waves: spring, summer, autumn, winter" }, { 6, "Each wave has its weather: clear, rain, fog or snow" }, { 12, "Seasons change the light and the sounds, not the rules" } }, { "castle", "farm" } },
	{ "Market and barter", 19, { { 0, "Market: sell wood, stone or food for gold, or buy them" }, { 6, "Selling the same resource again and again pays less for a while" }, { 9.4, "Barter swaps 50 of one resource for another at a better rate" }, { 13, "A merchant caravan passes at times: take its goods or escort it to the market" } }, { "market", "peasant" } },
	{ "Rebel camps and envoys", 18.5, { { 0, "Build an embassy, then train an envoy at the castle" }, { 5.5, "Send to a rebel camp: tribute of gold and food, once per camp" }, { 13, "When rebel envoys come, take their tribute or refuse it for renown: later tributes pay more" } }, { "embassy", "envoy" } },
	{ "King talents", 19, { { 0, "The King gains XP when zombies die near him, after each wave and from bosses" }, { 5, "Each new level gives one talent point" }, { 9, "Two branches of four talents, learned in order: the war cry or the charge" } }, { "king" } },
}

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaGuide"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 72; gui.Enabled = false
gui.Parent = lp:WaitForChild("PlayerGui")
local function new(cls, props, parent) local o = Instance.new(cls) for k, v in pairs(props) do o[k] = v end o.Parent = parent return o end

-- the video guide's screen (video-guide.js): kitScreen template, chapter rows on the left, the stage in a thin ornate frame, caption, gold progress bar,
-- bevelled controls, time and chapter number; every position in the game's design units (640 x 360 at 1280 x 720)
local K = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUI"))
local hex = K.hex
local shade = K.root(gui)
local UW, UH = K.UW(shade), 360
local b0 = K.screen(shade, UW, UH, { title = "Video guide", close = function() lp:SetAttribute("GuideClose", true) end, fh = 20, maxW = 560, ver = "v109" })
local box = shade

-- chapter list
local list = new("ScrollingFrame", { Position = K.U2(b0.x, b0.y), Size = K.U2(164, b0.h + 8), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = K.U2(0, #CH * 18) }, box)
local items = {}
local cur, t, playing = 1, 0, true

-- player area
local SX, SY, SW, SH = b0.x + 204, b0.y, b0.w - 204, 201
local stage = new("Frame", { Position = K.U2(SX, SY), Size = K.U2(SW, SH), BackgroundColor3 = Color3.fromRGB(72, 120, 54), BorderSizePixel = 0 }, box)
local vp = new("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(110, 170, 80), BorderSizePixel = 0, Ambient = Color3.fromRGB(170, 170, 170), LightColor = Color3.fromRGB(255, 246, 220), LightDirection = Vector3.new(-0.5, -1, -0.3) }, stage)
local vcam = Instance.new("Camera"); vcam.FieldOfView = 40; vcam.Parent = vp; vp.CurrentCamera = vcam
local world = new("WorldModel", {}, vp)
K.kitFrame(box, SX, SY, SW, SH, false, 0.8)
local chapT = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BackgroundTransparency = 0.25, Text = "", FontFace = K.PIX, TextSize = 28, TextColor3 = hex("f0cd73"), BorderSizePixel = 0, Visible = false, ZIndex = 3 }, stage)
local cap = K.T(box, "", SX + SW / 2, SY + SH + 10, 1, hex("ece6d8"), { al = "center", w = SW })
local barBg = K.R(box, SX, SY + SH + 30, SW, 4, hex("0c0d12"))
local bar = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = hex("e9b93c"), BorderSizePixel = 0 }, barBg)
new("Frame", { Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.65, BorderSizePixel = 0 }, bar)
local CY = SY + SH + 38
local prevB = K.bevelBtn(box, SX, CY, 30, 20, "|<", "dark", nil, { sc = 1.1 })
local playB, playL = K.bevelBtn(box, SX + 34, CY, 30, 20, ">", "go", nil, { sc = 1.1 })
local nextB = K.bevelBtn(box, SX + 68, CY, 30, 20, ">|", "dark", nil, { sc = 1.1 })
local timeL = K.px(box, "", SX + 106, CY + 9, 8, hex("948e80"), { max = 120, sh = false })
local numL = K.px(box, "", SX + SW, CY + 9, 8, hex("948e80"), { al = "right", max = 80, sh = false })

-- the key-hint footer
K.footer(shade, UW, UH, { { "Bksp", "Back" }, { "Enter", "Select" } })

-- scene: a grass slab with clones of the kingdom's own models
local function findModel(kind)
	local g = workspace:FindFirstChild("Game")
	local best
	do local looks = workspace:FindFirstChild("NaranxiaUnitLooks") if looks then local m = looks:FindFirstChild(kind) if m and m:IsA("Model") then return m end end end
	if g then
		for _, d in ipairs(g:GetDescendants()) do
			if d:IsA("Model") and d:GetAttribute("Type") == kind then best = d break end
		end
	end
	if not best then
		local looks = workspace:FindFirstChild("NaranxiaUnitLooks")
		if looks then for _, d in ipairs(looks:GetChildren()) do if d:IsA("Model") and (d:GetAttribute("Type") == kind or d.Name:lower():find(kind)) then best = d break end end end
	end
	return best
end
local sceneR = 30
local function buildScene(ch)
	world:ClearAllChildren()
	local slab = Instance.new("Part"); slab.Anchored = true; slab.Size = Vector3.new(160, 2, 160); slab.CFrame = CFrame.new(0, -1, 0)
	slab.Color = Color3.fromRGB(104, 168, 72); slab.Material = Enum.Material.SmoothPlastic; slab.Parent = world
	local x, maxS = -((#ch[4] - 1) * 14), 10
	for i, kind in ipairs(ch[4]) do
		local m = findModel(kind)
		if m then
			local ok, c = pcall(function() local a = m.Archivable m.Archivable = true local cc = m:Clone() m.Archivable = a return cc end)
			if ok and c then
				for _, d in ipairs(c:GetDescendants()) do if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("Sound") then d:Destroy() end end
				local cf, sz = c:GetBoundingBox()
				maxS = math.max(maxS, sz.X, sz.Z, sz.Y)
				c:PivotTo(CFrame.new(x, sz.Y / 2 - (cf.Position.Y - c:GetPivot().Position.Y), (i % 2) * 8) * CFrame.Angles(0, math.rad(180 + i * 25), 0))
				c.Parent = world
				x += math.max(28, sz.X + 8)
			end
		end
	end
	sceneR = math.max(50, maxS * 2.2)
end

local function setCh(i)
	cur = (i - 1) % #CH + 1
	t = 0
	for k, it in ipairs(items) do it.mark.Visible = k == cur it.lit.Visible = k == cur end
	numL.Text = cur .. " / " .. #CH
	buildScene(CH[cur])
end
-- chapter rows (kitRow, 160 x 15, every 18): the current one lit with the amber bar
for i, ch in ipairs(CH) do
	local b = K.kitRow(list, 0, (i - 1) * 18, 160, 15, { label = i .. ". " .. ch[1], sc = 0.9, fn = function() setCh(i) playing = true end })
	local lit = K.R(b, 0, 0, 160, 15, Color3.new(1, 1, 1), 0.07)
	local mark = K.R(b, 0, 0, 2, 15, hex("ffd86b"))
	lit.Visible, mark.Visible = false, false
	items[i] = { b = b, mark = mark, lit = lit }
end

local function hide() gui.Enabled = false playing = false end
local function show() gui.Enabled = true setCh(cur) playing = true end
lp:GetAttributeChangedSignal("GuideClose"):Connect(function() if lp:GetAttribute("GuideClose") then lp:SetAttribute("GuideClose", false) hide() end end)
prevB.MouseButton1Click:Connect(function() setCh(cur - 1) end)
nextB.MouseButton1Click:Connect(function() setCh(cur + 1) end)
playB.MouseButton1Click:Connect(function() playing = not playing end)

RS.RenderStepped:Connect(function(dt)
	if not gui.Enabled then return end
	local ch = CH[cur]
	if playing then
		t += dt
		if t >= ch[2] then if cur < #CH then setCh(cur + 1) else t = ch[2] playing = false end end
	end
	ch = CH[cur]
	playL.Text = playing and "II" or ">"
	-- title card first 1.5 s
	chapT.Visible = t < 1.5
	chapT.Text = cur .. ". " .. ch[1]
	local st = math.max(0, t - 1.5)
	local txt = ""
	for _, c in ipairs(ch[3]) do if st >= c[1] then txt = c[2] end end
	cap.Text = (t < 1.5) and "" or txt
	bar.Size = UDim2.new(math.clamp(t / ch[2], 0, 1), 0, 1, 0)
	timeL.Text = string.format("%d:%02d / %d:%02d", t // 60, math.floor(t % 60), ch[2] // 60, math.floor(ch[2] % 60))
	local a = t * 0.25
	vcam.CFrame = CFrame.lookAt(Vector3.new(math.cos(a) * sceneR, sceneR * 0.6, math.sin(a) * sceneR), Vector3.new(0, 4, 0))
end)
UIS.InputBegan:Connect(function(io, gp)
	if gp or not gui.Enabled then return end
	if io.KeyCode == Enum.KeyCode.Backspace then task.defer(hide) -- deferred: the same press must not open the game menu behind
	elseif io.KeyCode == Enum.KeyCode.Up then setCh(cur - 1)
	elseif io.KeyCode == Enum.KeyCode.Down then setCh(cur + 1)
	elseif io.KeyCode == Enum.KeyCode.Space or io.KeyCode == Enum.KeyCode.Return then playing = not playing end
end)
lp:GetAttributeChangedSignal("OpenGuide"):Connect(function()
	if lp:GetAttribute("OpenGuide") then lp:SetAttribute("OpenGuide", false) show() end
end)
