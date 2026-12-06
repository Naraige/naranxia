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
local pres = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 28 * PX / 2 + 66), Size = UDim2.fromOffset(760, 20), BackgroundTransparency = 1, Text = "P R E S E N T S", Font = Enum.Font.GothamMedium, TextSize = 14, TextColor3 = Color3.fromRGB(170, 180, 204), TextTransparency = 1 }, c1)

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
-- LOADSCREEN: the bar, its line and its number, under the mark and the studio's name; "presents" becomes what is being loaded.
-- REALLOAD (the King: "make sure the loading screen doesn't stop till the menu is fully charged even if it takes longer; a real
-- loading who tells what is charged and the %"): five things are really waited for, one after the other, each with its own share
-- of the hundred; nothing opens the curtain but all five being done, however long that takes (only the last, smooth frames, gives
-- up after 10 s: a slow machine is not held back for ever).
--   1  the place itself (game:IsLoaded)                                         0 to 15 %
--   2  the server's world (State.Ready: the island, the lobby, the kingdom)     15 to 35 %
--   3  the title's scene, four steps (attribute TS_n: land, props, army, horde) 35 to 75 %
--   4  pictures and sounds still coming in (ContentProvider.RequestQueueSize)   75 to 95 %
--   5  the menu drawn and the frames running smooth                             95 to 100 %
do
	local RunS = game:GetService("RunService")
	local CP = game:GetService("ContentProvider")
	local barB = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 28 * PX / 2 + 100), Size = UDim2.fromOffset(320, 8), BackgroundColor3 = Color3.fromRGB(40, 34, 30), BorderSizePixel = 0 }, gui)
	local barF = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(240, 196, 64), BorderSizePixel = 0 }, barB)
	local pct = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 28 * PX / 2 + 116), Size = UDim2.fromOffset(320, 22), BackgroundTransparency = 1, Text = "0 %", Font = Enum.Font.Arcade, TextSize = 18, TextColor3 = GOLD, TextTransparency = 1 }, gui)
	tw(pct, 0.5, { TextTransparency = 0 }, nil, nil, 0.85 * q)
	local smooth = 0
	local con = RunS.RenderStepped:Connect(function(dt) if dt < 0.09 then smooth += 1 else smooth = 0 end end)
	local SCENE = { "the land", "the trees and rocks", "the King's army", "the horde" }
	local shown, word = 0, nil
	local qMax, qZero, doneT = 0, 0, nil
	local qLast, qT = -1, os.clock()
	while true do
		local n = math.clamp(lp:GetAttribute("TS_n") or 0, 0, 4)
		local nx = game.ReplicatedStorage:FindFirstChild("Naranxia")
		local st = nx and nx:FindFirstChild("State")
		local loaded = game:IsLoaded()
		local ready = st ~= nil and st:GetAttribute("Ready") == true
		local scene = n >= 4 or lp:GetAttribute("Title") == false
		local qs = CP.RequestQueueSize
		if qs > qMax then qMax = qs end
		-- requests that do not move for 5 s are not coming (a picture or a sound that does not exist): they are not waited for
		if qs ~= qLast then qLast = qs; qT = os.clock() end
		if qs == 0 then qZero += 1 else qZero = 0 end
		local menu = lp:GetAttribute("Title") ~= nil and lp.PlayerGui:FindFirstChild("NaranxiaTitle") ~= nil
		local p, w
		if not loaded then p, w = 0.05, "L O A D I N G   T H E   P L A C E"
		elseif not ready then p, w = (st and 0.25 or 0.15), "T H E   S E R V E R   B U I L D S   T H E   W O R L D"
		elseif not scene then p, w = 0.35 + 0.1 * n, "T I T L E   S C E N E :   " .. string.upper(SCENE[n + 1] or "")
		elseif qZero < 5 and os.clock() - qT < 5 then p, w = 0.75 + 0.2 * (qMax > 0 and (1 - math.min(1, qs / qMax)) or 1), "P I C T U R E S   A N D   S O U N D S :   " .. qs .. "   L E F T"
		elseif not menu then p, w = 0.95, "T H E   M E N U"
		else
			doneT = doneT or os.clock()
			p, w = 0.97, "A L M O S T   T H E R E"
			if os.clock() - T0 > 2.8 * q and (smooth >= 30 or os.clock() - doneT > 10) then break end
		end
		if w ~= word and os.clock() - T0 > 2.2 * q then word = w; pres.Text = w end
		-- the bar never goes back and never jumps: it walks to where the loading is
		shown = math.max(shown, shown + (p - shown) * 0.3)
		barF.Size = UDim2.new(shown, 0, 1, 0)
		pct.Text = math.floor(shown * 100 + 0.5) .. " %"
		task.wait(0.1)
	end
	con:Disconnect()
	barF.Size = UDim2.new(1, 0, 1, 0)
	pct.Text = "100 %"
	task.wait(0.35)
end
READY = true
skipped = true
finish()
