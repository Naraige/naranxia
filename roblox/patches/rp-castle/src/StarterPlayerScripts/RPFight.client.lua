-- RPFight (client): the throne hour on this screen and the emotes. During the ten minutes, inside the Throne Room and its
-- antechamber (the server sets the character's attribute Drawn for faction members), click to strike and hold the right button
-- to raise the shield (on a phone: the Strike and Shield buttons). The factions' gauges stand under the throne clock, your health
-- above the item bar; a blow that lands flashes the one hit and thuds. Emotes in the chat: /wave /point /cheer /laugh play
-- Roblox's own animations (seen by all); /bow and /kneel are posed on every client from the attribute Emote.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TCS = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local fight = RP:WaitForChild("Fight")

local GOLD, INK, PANEL, EDGE, RED = Color3.fromHex("f4d27a"), Color3.fromHex("eadfc4"), Color3.fromHex("14110d"), Color3.fromHex("c9a24a"), Color3.fromHex("c0392b")
local gui = Instance.new("ScreenGui")
gui.Name = "RPFight"; gui.ResetOnSpawn = false; gui.DisplayOrder = 6; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
-- hidden while the character screen is open (RPCreator)
local function shown() gui.Enabled = lp:GetAttribute("Creating") ~= true end
lp:GetAttributeChangedSignal("Creating"):Connect(shown)
shown()
local scale = Instance.new("UIScale")
scale.Parent = gui
local function rescale() local cam = workspace.CurrentCamera; scale.Scale = math.max(0.6, (cam and cam.ViewportSize.Y or 720) / 720) end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do (o :: any)[k] = v end
	o.Parent = parent
	return o
end
local function label(parent, text, x, y, w, h, size, col, align)
	return new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size,
		Font = Enum.Font.GothamBold, TextColor3 = col, TextStrokeTransparency = 0.4, TextXAlignment = align or Enum.TextXAlignment.Left }, parent)
end

-- ===== the factions' gauges, under the throne clock =====
local gauges = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(300, 0),
	BackgroundColor3 = PANEL, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false }, gui)
new("UIStroke", { Color = EDGE, Thickness = 1 }, gauges)
local function drawGauges()
	for _, c in ipairs(gauges:GetChildren()) do if not c:IsA("UIStroke") then c:Destroy() end end
	local ok, t = pcall(HttpService.JSONDecode, HttpService, RP:GetAttribute("Throne") or "")
	if not ok or type(t) ~= "table" or not t.open then gauges.Visible = false return end
	gauges.Visible = true
	local rows = t.g or {}
	local top = 60
	for _, r in ipairs(rows) do top = math.max(top, r.s) end
	label(gauges, "THE CIRCLE BEFORE THE THRONE", 10, 4, 280, 16, 12, GOLD)
	if #rows == 0 then label(gauges, "No faction holds it yet.", 10, 22, 280, 16, 13, INK) end
	for i = 1, math.min(4, #rows) do
		local r = rows[i]
		local y = 4 + i * 20
		label(gauges, "[" .. r.tag .. "]", 10, y, 52, 16, 13, INK)
		new("Frame", { Position = UDim2.fromOffset(62, y + 3), Size = UDim2.fromOffset(180, 10), BackgroundColor3 = Color3.fromHex("2a241c"), BorderSizePixel = 0 }, gauges)
		new("Frame", { Position = UDim2.fromOffset(62, y + 3), Size = UDim2.fromOffset(math.max(2, 180 * r.s / top), 10), BackgroundColor3 = Color3.fromHex(r.c1 or "e2b43c"), BorderSizePixel = 0 }, gauges)
		label(gauges, r.s .. " s", 248, y, 46, 16, 13, INK, Enum.TextXAlignment.Right)
	end
	gauges.Size = UDim2.fromOffset(300, 26 + math.max(1, math.min(4, #rows)) * 20)
end
RP:GetAttributeChangedSignal("Throne"):Connect(drawGauges)
drawGauges()

-- ===== health, above the item bar, while the weapon is drawn =====
local hp = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(220, 26),
	BackgroundColor3 = PANEL, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false }, gui)
new("UIStroke", { Color = EDGE, Thickness = 1 }, hp)
local hpBack = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(150, 10), BackgroundColor3 = Color3.fromHex("2a241c"), BorderSizePixel = 0 }, hp)
local hpBar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = RED, BorderSizePixel = 0 }, hpBack)
local hpText = label(hp, "100", 162, 5, 52, 16, 13, INK, Enum.TextXAlignment.Right)

-- ===== striking and the shield =====
local blocking, lastSwing = false, 0
local track, trackHum
local SLASH = "rbxassetid://129967390" -- Roblox's own R6 tool slash
local function animator()
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum and (hum:FindFirstChildOfClass("Animator") or new("Animator", {}, hum)), hum
end
local function drawn() local c = lp.Character return c and c:GetAttribute("Drawn") == true end
local function strike()
	if not drawn() or lp:GetAttribute("Working") or os.clock() - lastSwing < 0.3 then return end
	lastSwing = os.clock()
	fight:FireServer("strike")
	local an, hum = animator()
	if an then
		if trackHum ~= hum then
			local a = Instance.new("Animation"); a.AnimationId = SLASH
			track, trackHum = an:LoadAnimation(a), hum
			track.Priority = Enum.AnimationPriority.Action
		end
		track:Play(0.05)
	end
end
local function block(on)
	if on and not drawn() then return end
	if blocking == on then return end
	blocking = on
	fight:FireServer("block", on)
	local _, hum = animator()
	if hum then hum.WalkSpeed = on and 8 or 16 end -- half speed behind the shield
end
UIS.InputBegan:Connect(function(io, gp)
	if gp then return end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then strike()
	elseif io.UserInputType == Enum.UserInputType.MouseButton2 then block(true) end
end)
UIS.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.MouseButton2 then block(false) end end)

-- on a touch screen: two buttons while the weapon is drawn
local touch = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -140), Size = UDim2.fromOffset(110, 120), BackgroundTransparency = 1, Visible = false }, gui)
local function tbtn(text, y)
	local b = new("TextButton", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(110, 54), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, Text = text,
		TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = GOLD, AutoButtonColor = true, BorderSizePixel = 0 }, touch)
	new("UIStroke", { Color = EDGE, Thickness = 2 }, b)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, b)
	return b
end
tbtn("Strike", 0).Activated:Connect(strike)
local sb = tbtn("Shield", 64)
sb.MouseButton1Down:Connect(function() block(true) end)
sb.MouseButton1Up:Connect(function() block(false) end)

task.spawn(function()
	while true do
		local char = lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local on = drawn() and hum ~= nil and hum.Health > 0
		hp.Visible = on
		touch.Visible = on and UIS.TouchEnabled
		if on and hum then
			hpBar.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
			hpText.Text = math.ceil(hum.Health) .. " / " .. hum.MaxHealth
		end
		if blocking and not on then block(false) end
		task.wait(0.1)
	end
end)

-- ===== a blow lands: the one hit flashes red and a thud sounds where he stands =====
local thud = new("Sound", { SoundId = "rbxassetid://9113445305", Volume = 0.3, PlaybackSpeed = 0.55 }, SoundService)
local function onHit(char)
	local hl = new("Highlight", { FillColor = RED, FillTransparency = 0.45, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded }, char)
	task.delay(0.15, function() hl:Destroy() end)
	local root = char:FindFirstChild("HumanoidRootPart")
	if root then
		local s = thud:Clone(); s.Parent = root; s:Play()
		task.delay(2, function() s:Destroy() end)
	end
end

-- ===== emotes =====
local ANIMS = { wave = "rbxassetid://128777973", point = "rbxassetid://128853357", cheer = "rbxassetid://129423030", laugh = "rbxassetid://129423131" }
local playing
local function play(name)
	local an = animator()
	if not an then return end
	if playing then playing:Stop(0.1) end
	local a = Instance.new("Animation"); a.AnimationId = ANIMS[name]
	playing = an:LoadAnimation(a)
	playing.Priority = Enum.AnimationPriority.Action
	playing:Play(0.1)
end
-- bow and kneel: a pose made of joint offsets, on every client for every character (there is no animation for them)
local POSES = {
	bow = { time = 2.2, RootJoint = CFrame.Angles(math.rad(32), 0, 0), Neck = CFrame.Angles(math.rad(-12), 0, 0),
		["Right Hip"] = CFrame.Angles(0, 0, math.rad(32)), ["Left Hip"] = CFrame.Angles(0, 0, math.rad(-32)) },
	kneel = { time = 12, RootJoint = CFrame.new(0, 0, -1), ["Right Hip"] = CFrame.Angles(0, 0, math.rad(90)), ["Left Hip"] = CFrame.Angles(0, 0, math.rad(-20)),
		["Right Shoulder"] = CFrame.Angles(0, 0, math.rad(20)) },
}
local posed = {}
local function joints(char)
	local out = {}
	for _, m in ipairs(char:GetDescendants()) do if m:IsA("Motor6D") then out[m.Name] = m end end
	return out
end
local function unpose(char)
	local p = posed[char]
	if not p then return end
	posed[char] = nil
	for m, c0 in pairs(p.base) do if m.Parent then TweenService:Create(m, TweenInfo.new(0.25), { C0 = c0 }):Play() end end
end
local function pose(char, name)
	local P = POSES[name]
	if not P then return end
	unpose(char)
	local js = joints(char)
	local p = { base = {}, t = os.clock() }
	posed[char] = p
	for jn, off in pairs(P) do
		local m = js[jn]
		if m and typeof(off) == "CFrame" then
			p.base[m] = m.C0
			TweenService:Create(m, TweenInfo.new(0.3), { C0 = m.C0 * off }):Play()
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	task.spawn(function()
		task.wait(0.4)
		while posed[char] == p and os.clock() - p.t < P.time do
			if hum and hum.MoveDirection.Magnitude > 0.1 then break end -- walking ends it
			task.wait(0.1)
		end
		if posed[char] == p then unpose(char) end
	end)
end

local function hookChar(char)
	char:GetAttributeChangedSignal("Hit"):Connect(function() onHit(char) end)
	char:GetAttributeChangedSignal("Emote"):Connect(function()
		local name = tostring(char:GetAttribute("Emote") or ""):match("^(%a+)@")
		if name then pose(char, name) end
	end)
end
local function hookPlayer(plr)
	if plr.Character then hookChar(plr.Character) end
	plr.CharacterAdded:Connect(hookChar)
	plr.CharacterRemoving:Connect(function(char) posed[char] = nil end)
end
for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
Players.PlayerAdded:Connect(hookPlayer)

-- the chat commands, on this client only
local cmds = TCS:WaitForChild("TextChatCommands", 10)
if cmds then
	for _, name in ipairs({ "wave", "point", "cheer", "laugh", "bow", "kneel" }) do
		local c = Instance.new("TextChatCommand")
		c.Name = "RPEmote_" .. name
		c.PrimaryAlias = "/" .. name
		c.Triggered:Connect(function(src)
			if src and src.UserId ~= lp.UserId then return end
			if ANIMS[name] then play(name) else fight:FireServer("emote", name) end
		end)
		c.Parent = cmds
	end
end
