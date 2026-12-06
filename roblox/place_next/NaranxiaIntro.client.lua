-- NaranxiaIntro: the game's launch cards (index.html, styles/boot.css): Hammerdawn Studio presents (the sun rises, the rays pop,
-- the hammer swings and strikes, the name comes up), then the curtain opens on the title.
-- A click, Enter, Space or Escape skips them.
-- LOADSCREEN (the King: "lag au lancement du jeu, fait un vrai loading screen merged avec le logo du studio"): this script lives in
-- ReplicatedFirst, so it is the first thing a player sees (Roblox's own loading screen is put away at once). The studio's mark stays
-- on the screen for the whole loading, with a bar and a line under it that say what is being made; the curtain opens only when the
-- place is there, the server is ready, the title's scene is built and the frames run smooth again: the stutter of the start is
-- behind the card, not in front of the player.
local Players = game:GetService("Players")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaIntro"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 100
gui.Parent = lp:WaitForChild("PlayerGui")
pcall(function() game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen() end)
local function new(c, p, parent) local o = Instance.new(c) for k, v in pairs(p) do o[k] = v end o.Parent = parent return o end
local function tw(o, t, props, style, dir, delay)
	local tween = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tween:Play()
	return tween
end
local DARK = Color3.fromRGB(11, 16, 32)
local back = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = DARK, BorderSizePixel = 0 }, gui)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(130, 130, 140)), Rotation = 90 }, back)

-- card 1: the studio
local c1 = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
-- the warm light behind the mark: soft rings, each a little more see-through outward
local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(700, 700), BackgroundTransparency = 1 }, c1)
local GLOWR = {}
for i = 1, 10 do
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(i / 10, i / 10), BackgroundColor3 = Color3.fromRGB(240, 160, 50), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, glow)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	GLOWR[i] = f
end
-- the mark: a 40 x 28 pixel picture
local PX = 7.5
local mark = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(40 * PX, 28 * PX), BackgroundTransparency = 1 }, c1)
local function layer(name) return new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, mark) end
local function rects(parent, list, col)
	for _, r in ipairs(list) do
		new("Frame", { Position = UDim2.fromOffset(r[1] * PX, r[2] * PX), Size = UDim2.fromOffset(r[3] * PX, r[4] * PX), BackgroundColor3 = r[5] or col, BorderSizePixel = 0 }, parent)
	end
end
local GOLD = Color3.fromRGB(240, 194, 74)
local sun = layer("Sun")
rects(sun, { { 10, 22, 20, 1 }, { 10, 21, 20, 1 }, { 10, 20, 20, 1 }, { 11, 19, 18, 1 }, { 11, 18, 18, 1 }, { 12, 17, 16, 1 }, { 12, 16, 16, 1 }, { 13, 15, 14, 1 }, { 15, 14, 10, 1 }, { 17, 13, 6, 1 } }, GOLD)
local RAYS = {
	{ { 31, 17, 2, 2 }, { 32, 17, 2, 2 }, { 33, 16, 2, 2 }, { 34, 16, 2, 2 } },
	{ { 27, 12, 2, 2 }, { 28, 11, 2, 2 }, { 28, 10, 2, 2 }, { 29, 9, 2, 2 } },
	{ { 11, 12, 2, 2 }, { 10, 11, 2, 2 }, { 10, 10, 2, 2 }, { 9, 9, 2, 2 } },
	{ { 7, 17, 2, 2 }, { 6, 17, 2, 2 }, { 5, 16, 2, 2 }, { 4, 16, 2, 2 } },
}
local rays = {}
for i, rl in ipairs(RAYS) do local l = layer("Ray" .. i) rects(l, rl, GOLD) rays[i] = l end
local base = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(20 * PX, 23 * PX), Size = UDim2.fromOffset(0, PX), BackgroundColor3 = Color3.fromRGB(255, 240, 160), BorderSizePixel = 0 }, mark)
-- the hammer swings about the foot of its handle (50 %, 82 %)
-- the hammer swings about the foot of its handle (50 %, 82 %): a frame twice its height, centred there, turns
local hpar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20 * PX, 23 * PX), Size = UDim2.fromOffset(14 * PX, 40 * PX), BackgroundTransparency = 1, Rotation = -70 }, mark)
rects(hpar, { { 6, 5, 2, 15, Color3.fromRGB(154, 106, 53) }, { 7, 5, 1, 15, Color3.fromRGB(110, 72, 32) }, { 0, 0, 14, 5, Color3.fromRGB(232, 237, 245) }, { 0, 4, 14, 1, Color3.fromRGB(154, 166, 189) }, { 12, 0, 2, 5, Color3.fromRGB(154, 166, 189) } })
local name = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 28 * PX / 2 + 18), Size = UDim2.fromOffset(700, 40), BackgroundTransparency = 1, Text = "H A M M E R D A W N   S T U D I O", Font = Enum.Font.Arcade, TextSize = 32, TextColor3 = Color3.fromRGB(240, 205, 115), TextStrokeColor3 = Color3.fromRGB(42, 22, 6), TextStrokeTransparency = 0, TextTransparency = 1 }, c1)
local pres = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 28 * PX / 2 + 66), Size = UDim2.fromOffset(500, 20), BackgroundTransparency = 1, Text = "P R E S E N T S", Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(170, 180, 204), TextTransparency = 1 }, c1)

-- hide everything that is not ready while the cards play
for _, r in ipairs(rays) do for _, f in ipairs(r:GetChildren()) do f.BackgroundTransparency = 1 end end
for _, f in ipairs(sun:GetChildren()) do f.BackgroundTransparency = 1 end
for _, f in ipairs(hpar:GetChildren()) do f.BackgroundTransparency = 1 end
sun.Position = UDim2.fromScale(0, 0.16)

local skipped = false
local function finish()
	if gui.Parent == nil then return end
	for _, d in ipairs(gui:GetDescendants()) do
		if d:IsA("Frame") then tw(d, 0.9, { BackgroundTransparency = 1 }) end
		if d:IsA("TextLabel") then tw(d, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
	end
	tw(back, 0.9, { BackgroundTransparency = 1 }).Completed:Connect(function() gui:Destroy() end)
end
local clicks = 0
local READY = false -- the menu is shown only once everything behind it is built
UIS.InputBegan:Connect(function(io)
	if skipped or not READY then return end
	local k = io.KeyCode
	if k == Enum.KeyCode.Escape or k == Enum.KeyCode.Return or k == Enum.KeyCode.Space then skipped = true finish()
	elseif io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
		clicks += 1
		if clicks >= 1 then skipped = true finish() end
	end
end)

-- Studio intro (option): First launch only plays the mark's little film the first time; after that the mark is simply there
local NPI = require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
NPI.ready(3)
local QUICK = NPI.get("qi") and NPI.get("seenIntro")
NPI.set("seenIntro", true)
local q = QUICK and 0.02 or 1
local T0 = os.clock()
task.wait(0.4 * q)
-- the sun rises, the base grows, the rays pop, the hammer swings and strikes
for _, f in ipairs(GLOWR) do tw(f, 1.2 * q, { BackgroundTransparency = 0.9 }, nil, nil, 0.9 * q) end
tw(base, 0.6 * q, { Size = UDim2.fromOffset(34 * PX, PX) }, nil, nil, 0.05 * q)
tw(sun, 0.8 * q, { Position = UDim2.fromScale(0, 0) }, nil, nil, 0.15 * q)
for _, f in ipairs(sun:GetChildren()) do tw(f, 0.8 * q, { BackgroundTransparency = 0 }, nil, nil, 0.15 * q) end
for i, r in ipairs(rays) do
	local d = ({ 0.7, 0.8, 0.8, 0.9 })[i]
	for _, f in ipairs(r:GetChildren()) do tw(f, 0.35 * q, { BackgroundTransparency = 0 }, nil, nil, d * q) end
end
for _, f in ipairs(hpar:GetChildren()) do tw(f, 0.05 * q, { BackgroundTransparency = 0 }, nil, nil, 0.35 * q) end
tw(hpar, 0.55 * q, { Rotation = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0.35 * q)
if not QUICK then
	task.delay(0.9, function()
		if skipped then return end
		tw(mark, 0.1, { Position = UDim2.new(0.5, 0, 0.42, 4) }).Completed:Connect(function() tw(mark, 0.25, { Position = UDim2.fromScale(0.5, 0.42) }) end)
	end)
end
tw(name, 1 * q, { TextTransparency = 0 }, nil, nil, 0.55 * q)
tw(pres, 1 * q, { TextTransparency = 0 }, nil, nil, 0.85 * q)
-- LOADSCREEN: the bar and its line, under the mark and the studio's name; "presents" becomes what is being made
do
	local RunS = game:GetService("RunService")
	local barB = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 28 * PX / 2 + 100), Size = UDim2.fromOffset(320, 8), BackgroundColor3 = Color3.fromRGB(40, 34, 30), BorderSizePixel = 0 }, gui)
	local barF = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(240, 196, 64), BorderSizePixel = 0 }, barB)
	-- frames that run smooth, counted one after the other
	local smooth = 0
	local con = RunS.RenderStepped:Connect(function(dt) if dt < 0.09 then smooth += 1 else smooth = 0 end end)
	local shown, word = 0, nil
	local function say(w)
		if w ~= word and os.clock() - T0 > 2.2 * q then word = w; pres.Text = w end
	end
	local sceneT
	while os.clock() - T0 < 90 do
		local n = lp:GetAttribute("TS_n") or 0
		local nx = game.ReplicatedStorage:FindFirstChild("Naranxia")
		local st = nx and nx:FindFirstChild("State")
		local loaded = game:IsLoaded()
		local ready = st ~= nil and st:GetAttribute("Ready") == true
		local scene = n >= 4 or lp:GetAttribute("Title") == false
		if scene and not sceneT then sceneT = os.clock() end
		local p = (loaded and 0.15 or 0) + (st and 0.1 or 0) + (ready and 0.15 or 0) + 0.5 * math.clamp(n / 4, 0, 1)
		if scene then p = math.max(p, 0.9) end
		if not loaded then say("L O A D I N G   T H E   W O R L D")
		elseif not ready then say("R A I S I N G   T H E   K I N G D O M")
		elseif not scene then say("G A T H E R I N G   T H E   H O R D E")
		else say("A L M O S T   T H E R E") end
		-- the bar never goes back and never jumps: it walks to where the loading is
		shown = math.max(shown, shown + (p - shown) * 0.25)
		barF.Size = UDim2.new(shown, 0, 1, 0)
		-- open when everything is there (a server that never says it is ready is waited for 15 s more, not for ever), the mark has
		-- been seen, and thirty frames ran smooth one after the other (or 6 s passed: a slow machine is not held back)
		if scene and loaded and (ready or os.clock() - sceneT > 15) and os.clock() - T0 > 2.8 * q and (smooth >= 30 or os.clock() - sceneT > 6) then break end
		task.wait(0.1)
	end
	con:Disconnect()
	barF.Size = UDim2.new(1, 0, 1, 0)
	task.wait(0.35)
end
READY = true
skipped = true
finish()
