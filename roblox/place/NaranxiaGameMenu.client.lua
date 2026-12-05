-- NaranxiaGameMenu: the game's "Menu du jeu" (ui/title-menu.js game menu): back, save, options, guide, sound, quit to title
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local Cmd = NX:WaitForChild("Cmd")
local GOLD = Color3.fromRGB(200, 160, 70)
local ROW = Color3.fromRGB(38, 40, 50)
local ROWH = Color3.fromRGB(56, 60, 76)
local PIX = Enum.Font.Arcade
local SANS = Enum.Font.GothamMedium

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaGameMenu"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 70; gui.Enabled = false
gui.Parent = lp:WaitForChild("PlayerGui")

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 14, 20), BackgroundTransparency = 0.3, BorderSizePixel = 0 }, gui)
do -- the game's veil: dark, warming to red at the bottom
	local gr = Instance.new("UIGradient")
	gr.Rotation = 90
	gr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 120, 130)), ColorSequenceKeypoint.new(0.55, Color3.fromRGB(115, 105, 120)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 80, 70)) })
	gr.Parent = shade
	shade.BackgroundColor3 = Color3.fromRGB(64, 44, 52)
end
local box = new("Frame", { Position = UDim2.new(0, 18, 0, 66), Size = UDim2.new(1, -36, 1, -126), BackgroundTransparency = 1 }, shade)
new("UIStroke", { Color = GOLD, Thickness = 2, Transparency = 0.2 }, box)
for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
	new("Frame", { AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.new(c[1], c[1] == 0 and -4 or 4, c[2], c[2] == 0 and -4 or 4), Size = UDim2.new(0, 14, 0, 14), BackgroundColor3 = GOLD, BorderSizePixel = 0 }, box)
end
local col = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.new(0, 840, 1, -32), BackgroundTransparency = 1 }, box)
new("TextLabel", { Position = UDim2.new(0, 2, 0, 4), Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = "NARANXIA", Font = PIX, TextSize = 14, TextColor3 = Color3.fromRGB(160, 160, 170), TextXAlignment = Enum.TextXAlignment.Left }, col)
new("TextLabel", { Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Text = "Game menu", Font = PIX, TextSize = 46, TextColor3 = Color3.fromRGB(255, 196, 64), TextStrokeTransparency = 0.4, TextStrokeColor3 = Color3.fromRGB(120, 60, 20), TextXAlignment = Enum.TextXAlignment.Left }, col)
new("Frame", { Position = UDim2.new(0, 0, 0, 80), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = GOLD, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, col)
local close = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 22), Size = UDim2.new(0, 40, 0, 40), BackgroundColor3 = Color3.fromRGB(40, 44, 58), Text = "X", Font = Enum.Font.GothamBold, TextSize = 22, TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, box)
new("UIStroke", { Color = Color3.fromRGB(20, 20, 26), Thickness = 2 }, close)

local y = 94
local rows, sel = {}, 1
local function section(name)
	local l = new("TextLabel", { Position = UDim2.new(0, 2, 0, y), Size = UDim2.new(0, 120, 0, 18), BackgroundTransparency = 1, Text = name, Font = PIX, TextSize = 14, TextColor3 = Color3.fromRGB(200, 170, 100), TextXAlignment = Enum.TextXAlignment.Left }, col)
	l.Size = UDim2.new(0, l.TextBounds.X + 8, 0, 18)
	new("Frame", { Position = UDim2.new(0, l.TextBounds.X + 14, 0, y + 9), Size = UDim2.new(1, -(l.TextBounds.X + 14), 0, 1), BackgroundColor3 = GOLD, BackgroundTransparency = 0.5, BorderSizePixel = 0 }, col)
	y += 22
end
local function row(label, fn, red)
	local b = new("TextButton", { Position = UDim2.new(0, 0, 0, y), Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = ROW, AutoButtonColor = false, Text = "", BorderSizePixel = 0 }, col)
	new("Frame", { Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(20, 20, 26), BorderSizePixel = 0 }, b)
	local t = new("TextLabel", { Position = UDim2.new(0, 18, 0, 0), Size = UDim2.new(1, -36, 1, 0), BackgroundTransparency = 1, Text = label, Font = SANS, TextSize = 18, TextColor3 = red and Color3.fromRGB(255, 150, 140) or Color3.fromRGB(235, 235, 240), TextXAlignment = Enum.TextXAlignment.Left }, b)
	if fn then b.MouseButton1Click:Connect(fn) end
	local r = { b = b, fn = fn, t = t }
	table.insert(rows, r)
	local idx = #rows
	b.MouseEnter:Connect(function() sel = idx end)
	y += 50
	return r
end

local function hide() gui.Enabled = false end
local function show() sel = 1 gui.Enabled = true end
section("GAME")
row("Back to the game", hide)
local saveRow
saveRow = row("Save the kingdom", function()
	saveRow.t.Text = "Saving..."
	Cmd:FireServer("save")
	task.delay(1.5, function() saveRow.t.Text = "Save the kingdom" end)
end)
row("Options", function() hide() lp:SetAttribute("OpenSettings", true) end)
row("Guide", function() hide() lp:SetAttribute("OpenGuide", true) end)
y -= 8
section("SOUND")
local snd = row("Sound", nil)
local yes = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -72, 0.5, 0), Size = UDim2.new(0, 52, 0, 28), BorderSizePixel = 0, Text = "Yes", Font = SANS, TextSize = 16 }, snd.b)
local no = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.new(0, 54, 0, 28), BorderSizePixel = 0, Text = "No", Font = SANS, TextSize = 16 }, snd.b)
local function setSound(on)
	local SS = game:GetService("SoundService")
	SS:SetAttribute("Muted", not on)
	for _, g in ipairs(SS:GetChildren()) do if g:IsA("SoundGroup") then g.Volume = on and 1 or 0 end end
	for _, so in ipairs(workspace:GetDescendants()) do if so:IsA("Sound") then if not so:GetAttribute("BaseVol") then so:SetAttribute("BaseVol", so.Volume) end so.Volume = on and so:GetAttribute("BaseVol") or 0 end end
	for _, so in ipairs(SS:GetDescendants()) do if so:IsA("Sound") then if not so:GetAttribute("BaseVol") then so:SetAttribute("BaseVol", so.Volume) end so.Volume = on and so:GetAttribute("BaseVol") or 0 end end
end
local function sndUpd()
	local on = not game:GetService("SoundService"):GetAttribute("Muted")
	yes.BackgroundColor3 = on and Color3.fromRGB(240, 196, 50) or Color3.fromRGB(30, 32, 40)
	yes.TextColor3 = on and Color3.fromRGB(30, 24, 10) or Color3.fromRGB(220, 220, 225)
	no.BackgroundColor3 = on and Color3.fromRGB(30, 32, 40) or Color3.fromRGB(240, 196, 50)
	no.TextColor3 = on and Color3.fromRGB(220, 220, 225) or Color3.fromRGB(30, 24, 10)
end
yes.MouseButton1Click:Connect(function() setSound(true) sndUpd() end)
no.MouseButton1Click:Connect(function() setSound(false) sndUpd() end)
snd.fn = function() setSound(game:GetService("SoundService"):GetAttribute("Muted") == true) sndUpd() end
game:GetService("SoundService"):GetAttributeChangedSignal("Muted"):Connect(sndUpd)
sndUpd()
y -= 8
section("SESSION")
row("Quit to the title", function()
	hide()
	Cmd:FireServer("save")
	local ps = lp:FindFirstChild("PlayerScripts")
	local old = ps and ps:FindFirstChild("NaranxiaTitle")
	local tpl = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("NaranxiaTitle")
	if not (old and tpl) then return end
	local g = lp.PlayerGui:FindFirstChild("NaranxiaTitle")
	old:Destroy()
	if g then g:Destroy() end
	local h = lp.PlayerGui:FindFirstChild("NaranxiaHUD") if h then h.Enabled = false end
	tpl:Clone().Parent = ps
	local ts = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("NaranxiaTitleScene")
	local old2 = ps:FindFirstChild("NaranxiaTitleScene")
	if old2 then old2:Destroy() end
	if ts then task.delay(0.2, function() ts:Clone().Parent = ps end) end
end, true)

-- the bottom key strip (game: Move / Select / Back to the game)
local strip = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(16, 16, 22), BorderSizePixel = 0 }, shade)
new("Frame", { Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = GOLD, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, strip)
local lay = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 560, 0, 26), BackgroundTransparency = 1 }, strip)
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center }, lay)
local function key(k, txt)
	local kb = new("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 30, 0, 22), BackgroundColor3 = Color3.fromRGB(48, 52, 66), Text = " " .. k .. " ", Font = PIX, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, lay)
	new("UIStroke", { Color = GOLD, Thickness = 1.5 }, kb)
	new("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 10, 0, 22), BackgroundTransparency = 1, Text = txt .. "  ", Font = SANS, TextSize = 15, TextColor3 = Color3.fromRGB(230, 230, 235) }, lay)
end
key("Up Down", "Move")
key("Enter", "Select")
key("M", "Back to the game")

close.MouseButton1Click:Connect(hide)
game:GetService("RunService").RenderStepped:Connect(function()
	if not gui.Enabled then return end
	for i, r in ipairs(rows) do r.b.BackgroundColor3 = (i == sel) and ROWH or ROW end
end)
UIS.InputBegan:Connect(function(io, gp)
	if gp then return end
	if io.KeyCode == Enum.KeyCode.M then
		if lp:GetAttribute("Title") or lp:GetAttribute("Picking") then return end
		if gui.Enabled then hide() else show() end
	elseif gui.Enabled then
		if io.KeyCode == Enum.KeyCode.Up then sel = (sel - 2) % #rows + 1
		elseif io.KeyCode == Enum.KeyCode.Down then sel = sel % #rows + 1
		elseif io.KeyCode == Enum.KeyCode.Return then local r = rows[sel] if r and r.fn then r.fn() end end
	end
end)
lp:GetAttributeChangedSignal("OpenGameMenu"):Connect(function()
	if lp:GetAttribute("OpenGameMenu") then lp:SetAttribute("OpenGameMenu", false) show() end
end)
