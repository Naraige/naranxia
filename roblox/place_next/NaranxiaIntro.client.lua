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

-- GAMEDRESS (the King: "upgrade max the logo window to match all the menu design we have in the game, more animation and effect"):
-- the card wears the game's menu dress (NaranxiaUI K.screen, redrawn here because this script runs before anything else is there):
-- the near-black ground with its faint checker, the red glow rising from the foot, the thin gold frame with its corner pieces, the
-- version line, the tip strip. Embers rise behind the mark. All of it sits in one group so that it fades as one.
local RunS = game:GetService("RunService")
local PIXF = Font.new("rbxasset://fonts/families/PressStart2P.json")
local INTERF = Font.new("rbxasset://fonts/families/Inter.json", Enum.FontWeight.SemiBold)
local GOLDC = Color3.fromRGB(240, 194, 74)
local GOLDD, TXT, DIM = Color3.fromRGB(184, 149, 76), Color3.fromRGB(236, 230, 216), Color3.fromRGB(148, 142, 128)
back.BackgroundColor3 = Color3.fromRGB(9, 10, 15)
local deco = new("CanvasGroup", { Name = "Deco", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
do
	local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280, 720)
	local W, H = math.max(1920, vp.X), math.max(1080, vp.Y) -- the window is not at its size yet this early: enough squares for a large one
	-- the checker: squares of 48 px at 2.2 %
	local S = 48
	for j = 0, math.ceil(H / S) do
		for i = j % 2, math.ceil(W / S), 2 do
			new("Frame", { Position = UDim2.fromOffset(i * S, j * S), Size = UDim2.fromOffset(S, S), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.978, BorderSizePixel = 0 }, deco)
		end
	end
	-- the red glow of the foot
	local red = new("Frame", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.fromRGB(120, 20, 24), BorderSizePixel = 0 }, deco)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.62) }, red)
	-- the gold frame and its four corner pieces
	local m = 20
	local function line(x, y, w, h, sx, sy, ox, oy)
		return new("Frame", { Position = UDim2.new(x, ox or 0, y, oy or 0), Size = UDim2.new(sx or 0, w, sy or 0, h), BackgroundColor3 = GOLDD, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, deco)
	end
	line(0, 0, -2 * m, 2, 1, 0, m, m) line(0, 1, -2 * m, 2, 1, 0, m, -m - 2)
	line(0, 0, 2, -2 * m, 0, 1, m, m) line(1, 0, 2, -2 * m, 0, 1, -m - 2, m)
	for _, c in ipairs({ { 0, 0, 1, 1 }, { 1, 0, -1, 1 }, { 0, 1, 1, -1 }, { 1, 1, -1, -1 } }) do
		local function sq(d, s, col, a)
			local ox = c[3] > 0 and (m - 6 + d) or (-m + 6 - d - s)
			local oy = c[4] > 0 and (m - 6 + d) or (-m + 6 - d - s)
			new("Frame", { Position = UDim2.new(c[1], ox, c[2], oy), Size = UDim2.fromOffset(s, s), BackgroundColor3 = col, BackgroundTransparency = 1 - a, BorderSizePixel = 0 }, deco)
		end
		sq(0, 22, GOLDC, 0.95) sq(4, 14, Color3.fromRGB(9, 10, 15), 1) sq(8, 6, GOLDC, 0.95)
	end
	new("TextLabel", { Position = UDim2.fromOffset(m + 22, m + 18), Size = UDim2.fromOffset(400, 16), BackgroundTransparency = 1, Text = "v109  ·  NARANXIA", FontFace = PIXF, TextSize = 14, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left }, deco)
	-- embers: small squares of fire that rise and drift, behind the mark
	local EM = {}
	local rng = Random.new(7)
	for i = 1, 34 do
		local s = rng:NextInteger(2, 4) * 2
		local e = { x = rng:NextNumber(), y = rng:NextNumber(), v = rng:NextNumber(0.03, 0.09), w = rng:NextNumber(0, 6.28), s = s,
			f = new("Frame", { Size = UDim2.fromOffset(s, s), BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 120, 50) or GOLDC, BorderSizePixel = 0 }, deco) }
		EM[i] = e
	end
	RunS.RenderStepped:Connect(function(dt)
		if not deco.Parent then return end
		local now = os.clock()
		for _, e in ipairs(EM) do
			e.y = e.y - e.v * dt
			if e.y < -0.02 then e.y = 1.02; e.x = rng:NextNumber() end
			e.f.Position = UDim2.new(e.x + math.sin(now * 0.7 + e.w) * 0.012, 0, e.y, 0)
			-- they light up as they leave the foot and die out towards the top
			e.f.BackgroundTransparency = 1 - math.clamp(e.y * 1.6, 0, 1) * math.clamp((1 - e.y) * 3, 0, 1) * 0.55
		end
	end)
end

-- FITSCREEN (500 players' reviews: "the studio's name runs off my phone"): the mark, its name, the bar and its lines stand on one
-- stage scaled to the window (a phone 0.5 to 0.7, a computer 1 to 1.25), the stage stretched by the inverse so it still fills it
local stage = new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local stS = new("UIScale", {}, stage)
local function fit()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if vp.X < 10 then return end
	local s = math.clamp(math.min(vp.X / 900, vp.Y / 640), 0.5, 1.25)
	stS.Scale = s
	stage.Size = UDim2.fromScale(1 / s, 1 / s)
end
fit()
if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit) end
task.delay(0.5, fit)
-- card 1: the studio
local c1 = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, stage)
-- the warm light behind the mark: soft rings, each a little more see-through outward
local glow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(700, 700), BackgroundTransparency = 1 }, c1)
local GLOWR = {}
-- SOFTGLOW (500 players' reviews: "the glow looks like a target"): sixteen rings, fainter each, so no ring edge is seen
for i = 1, 16 do
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(i / 16, i / 16), BackgroundColor3 = Color3.fromRGB(240, 160, 50), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, glow)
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
-- SUNCORE (500 players' reviews: "the dawn reads as a gold pyramid"): a pale heart makes the half disc a rising sun
local SUNP = Color3.fromRGB(255, 236, 168)
rects(sun, { { 14, 20, 12, 3, SUNP }, { 15, 18, 10, 2, SUNP }, { 16, 16, 8, 2, SUNP }, { 18, 15, 4, 1, SUNP } }, GOLD)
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
	tw(deco, 0.8, { GroupTransparency = 1 })
	for _, d in ipairs(gui:GetDescendants()) do
		if not d:IsDescendantOf(deco) then
			if d:IsA("Frame") then tw(d, 0.9, { BackgroundTransparency = 1 }) end
			if d:IsA("TextLabel") then tw(d, 0.6, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
			if d:IsA("UIStroke") then tw(d, 0.6, { Transparency = 1 }) end
		end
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
for _, f in ipairs(GLOWR) do tw(f, 1.2 * q, { BackgroundTransparency = 0.94 }, nil, nil, 0.9 * q) end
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
-- the strike throws sparks (pixels of gold that fly out from the foot of the hammer and die)
if not QUICK then
	task.delay(0.92, function()
		if skipped then return end
		for i = 1, 14 do
			local a = math.pi * (0.15 + 0.7 * i / 14)
			local s = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(20 * PX, 23 * PX), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 240, 160) or GOLD, BorderSizePixel = 0 }, mark)
			local d = 60 + (i * 37 % 70)
			tw(s, 0.55, { Position = UDim2.fromOffset(20 * PX + math.cos(a) * d * ((i % 2 == 0) and 1 or -1), 23 * PX - math.sin(a) * d), BackgroundTransparency = 1 })
		end
	end)
end
-- LOADSCREEN: the bar, its line and its number, under the mark and the studio's name; "presents" becomes what is being loaded.
-- REALLOAD (the King: "make sure the loading screen doesn't stop till the menu is fully charged even if it takes longer; a real
-- loading who tells what is charged and the %"): five things are really waited for, one after the other, each with its own share
-- of the hundred; nothing opens the curtain but all five being done, however long that takes (only smooth frames give up, after
-- 10 s: a slow machine is not held back for ever; and requests that do not move for 5 s are not coming).
--   1  the place itself (game:IsLoaded)                                         0 to 15 %
--   2  the server's world (State.Ready: the island, the lobby, the kingdom)     15 to 35 %
--   3  the title's scene, four steps (attribute TS_n: hall, torches, King and guards, bannerman) 35 to 75 %
--   4  pictures and sounds still coming in (ContentProvider.RequestQueueSize)   75 to 95 %
--   5  the menu drawn and the frames running smooth                             95 to 100 %
-- SMOOTHBAR (the King: "make it start at 0 % and as smooth as possible"): the number starts at 0 and is moved every frame, never
-- back, never by a jump (40 points a second at most); while a step is waited for it keeps creeping towards the end of that step's
-- share, slower and slower, so the bar never stands still and never lies about a step that is not done.
do
	local CP = game:GetService("ContentProvider")
	local by = 28 * PX / 2 + 104
	-- the bar in the game's dress: a dark slot in a gold rim, a gold fill with a light that runs along it
	local rim = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, by - 3), Size = UDim2.fromOffset(426, 22), BackgroundColor3 = GOLDD, BorderSizePixel = 0 }, stage)
	local barB = new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundColor3 = Color3.fromRGB(12, 14, 22), BorderSizePixel = 0 }, rim)
	local barF = new("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(0, 0, 1, -4), BackgroundColor3 = Color3.fromRGB(240, 196, 64), BorderSizePixel = 0, ClipsDescendants = true }, barB)
	local hi = new("Frame", { Size = UDim2.new(1, 0, 0.4, 0), BackgroundColor3 = Color3.fromRGB(255, 236, 150), BorderSizePixel = 0 }, barF)
	local shine = new("Frame", { Position = UDim2.fromOffset(-80, 0), Size = UDim2.new(0, 60, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, BorderSizePixel = 0 }, barF)
	local pct = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, by + 30), Size = UDim2.fromOffset(420, 26), BackgroundTransparency = 1, Text = "0 %", FontFace = PIXF, TextSize = 22, TextColor3 = GOLD }, stage)
	new("UIStroke", { Color = Color3.fromRGB(40, 24, 4), Thickness = 2 }, pct)
	local stepL = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, by + 64), Size = UDim2.fromOffset(760, 18), BackgroundTransparency = 1, Text = "", FontFace = INTERF, TextSize = 16, TextColor3 = TXT }, stage)
	-- LOADTIPS (500 players' reviews: "nothing to read while it loads"): the game's tips, one every five seconds, under the bar; the
	-- loading still waits for everything (REALLOAD), the wait just teaches something
	local TIPS = { "Every class has its own level: each level gives one point for the Skill wheel",
		"Walk up to an altar in the lobby to open it: Armoury, Skill wheel, Wardrobe, Pass",
		"Try a cape or a helm on your own hero in the Wardrobe before you buy it",
		"The King's chest beside the portal opens once a day: come back tomorrow for more",
		"Step into the portal to join the battle, even when it has begun",
		"When the castle falls, everyone goes back to the lobby and keeps what they earned",
		"Each class has three paths, each with its own weapon", "Resetting the Skill wheel is free in the lobby" }
	local tipL = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, by + 100), Size = UDim2.fromOffset(760, 18), BackgroundTransparency = 1,
		Text = "", FontFace = INTERF, TextSize = 15, TextColor3 = DIM, TextTransparency = 1, TextWrapped = true }, stage)
	task.spawn(function()
		local i = (os.time() // 7) % #TIPS
		task.wait(3 * q)
		while tipL.Parent and not skipped do
			i = i % #TIPS + 1
			tipL.Text = "Tip:  " .. TIPS[i]
			tw(tipL, 0.5, { TextTransparency = 0 })
			task.wait(4.5)
			if not tipL.Parent or skipped then break end
			tw(tipL, 0.5, { TextTransparency = 1 })
			task.wait(0.55)
		end
	end)
	pres.FontFace = INTERF; pres.TextSize = 17; pres.TextColor3 = TXT
	-- ASSETCOUNT (the King: "don't say step by step but all the assets [0/1159633]"): every picture, sound and mesh the place holds
	-- is really asked for (ContentProvider:PreloadAsync, thirty at a time) and counted under the bar; what arrives later (the
	-- title's scene, the lobby) joins the count. Thirty that do not come within 6 s are passed: a missing file holds nothing back.
	local AST, seen, aDone = {}, {}, 0
	local ACLS = { Decal = true, Texture = true, ImageLabel = true, ImageButton = true, Sound = true, MeshPart = true, SpecialMesh = true, ParticleEmitter = true, Sky = true, Beam = true, Trail = true }
	-- NOSPIKE: the place is looked through a little each frame (4000 things, then the next frame), never all at once: the
	-- card itself must not make the picture stop
	local gathering = false
	local function gather()
		if gathering then return end
		gathering = true
		task.spawn(function()
			for _, root in ipairs({ workspace, game.ReplicatedStorage, lp.PlayerGui, game:GetService("Lighting"), game:GetService("SoundService") }) do
				local list = root:GetDescendants()
				for i = 1, #list do
					local d = list[i]
					if ACLS[d.ClassName] and not seen[d] then seen[d] = true; AST[#AST + 1] = d end
					if i % 4000 == 0 then task.wait() end
				end
				task.wait()
			end
			gathering = false
		end)
	end
	task.spawn(function()
		while gui.Parent do
			if aDone < #AST then
				local b2 = math.min(#AST, aDone + 30)
				local chunk = table.move(AST, aDone + 1, b2, 1, {})
				local fin = false
				task.spawn(function() pcall(function() CP:PreloadAsync(chunk) end) fin = true end)
				local t0 = os.clock()
				while not fin and os.clock() - t0 < 6 do task.wait() end
				aDone = b2
			else
				task.wait(0.1)
			end
		end
	end)
	local gatherT = 0
	-- FIXEDTOTAL (the King: "le total evolue tout seul, il faut qu'il soit deja calcule avant de lancer le jeu"): the total is one
	-- number, known before the count starts and never changed: the real total of this player's last launch (kept in his
	-- settings), or, the very first time, the count made once when the server's world is there. What is counted is the share of
	-- all the assets really loaded, written on that total; it only goes up and ends on the total.
	local NT = tonumber(NPI.get("assetN"))
	if NT and NT < 50 then NT = nil end
	local dDone = 0
	local aLast, growT = 0, os.clock() -- when the list of assets last grew: the count is not called done while it still grows
	local smooth = 0
	local shown, target, stepEnd, stepT = 0, 0, 0.15, os.clock()
	local con = RunS.RenderStepped:Connect(function(dt)
		if dt < 0.09 then smooth += 1 else smooth = 0 end
		-- towards what is done, and a slow creep into what is being done
		local creep = target + (stepEnd - target) * 0.85 * (1 - math.exp(-(os.clock() - stepT) / 9))
		local goal = math.max(target, creep)
		if goal > shown then shown = math.min(goal, shown + math.min(0.4 * dt, (goal - shown) * math.min(1, dt * 6) + 0.02 * dt)) end
		barF.Size = UDim2.new(shown, shown >= 1 and -4 or 0, 1, -4)
		pct.Text = math.floor(shown * 100) .. " %"
		local w = barF.AbsoluteSize.X
		shine.Position = UDim2.fromOffset(((os.clock() * 220) % (w + 200)) - 100, 0)
	end)
	local SCENE = { "the great hall", "the torches", "the King and his guards", "the bannerman" }
	local word, stepK = nil, 0
	local qMax, qZero, doneT = 0, 0, nil
	local qLast, qT = -1, os.clock()
	local function step(k, lo, hi2, w)
		if k ~= stepK then stepK = k; stepT = os.clock() end
		target, stepEnd = lo, hi2
		if w ~= word and os.clock() - T0 > 2.2 * q then word = w; pres.Text = w end
	end
	while true do
		local n = math.clamp(lp:GetAttribute("TS_n") or 0, 0, 4)
		local nx = game.ReplicatedStorage:FindFirstChild("Naranxia")
		local st = nx and nx:FindFirstChild("State")
		local loaded = game:IsLoaded()
		local ready = st ~= nil and st:GetAttribute("Ready") == true
		local scene = n >= 4 or lp:GetAttribute("Title") == false
		local qs = CP.RequestQueueSize
		if qs > qMax then qMax = qs end
		if qs == 0 then qZero += 1 else qZero = 0 end
		if qs ~= qLast then qLast = qs; qT = os.clock() end
		local menu = lp:GetAttribute("Title") ~= nil and lp.PlayerGui:FindFirstChild("NaranxiaTitle") ~= nil
		if loaded and os.clock() > gatherT then gatherT = os.clock() + 2; gather() end
		if #AST ~= aLast then aLast = #AST; growT = os.clock() end
		if not NT and ready and #AST > 0 then NT = #AST end
		if NT then
			dDone = math.max(dDone, math.min(NT, math.floor(NT * aDone / math.max(#AST, NT))))
			stepL.Text = "Pictures and sounds  " .. dDone .. " / " .. NT
		else
			stepL.Text = "" -- the very first launch: no number is shown before the total is known
		end
		-- LOADWORDS (500 players' reviews: "the % and the assets do not agree", "what is a title scene?"): each line says which of the
		-- five steps it is (the % is all five together, the count under it the pictures and sounds only), in the players' words
		if not loaded then step(1, 0, 0.15, "1 / 5   Loading Naranxia")
		elseif not ready then step(2, 0.15, 0.35, "2 / 5   The server builds the world")
		elseif not scene then step(3 + n / 10, 0.35 + 0.1 * n, 0.45 + 0.1 * n, "3 / 5   The throne room: " .. (SCENE[n + 1] or ""))
		elseif aDone < #AST or os.clock() - growT < 3 or (qZero < 5 and os.clock() - qT < 5) then
			local k = aDone / math.max(#AST, NT or 1, 1)
			step(4, 0.75 + 0.2 * k, 0.95, "4 / 5   Pictures, sounds and models")
		elseif not menu then step(5, 0.95, 0.98, "5 / 5   Opening the menu")
		else
			doneT = doneT or os.clock()
			step(5.5, 0.98, 0.995, "5 / 5   Almost there")
			if os.clock() - T0 > 2.8 * q and shown >= 0.975 and (smooth >= 30 or os.clock() - doneT > 10) then break end
		end
		task.wait(0.1)
	end
	-- the last points, walked like the others
	target, stepEnd = 1, 1
	pres.Text = "Ready"
	if NT then stepL.Text = "Pictures and sounds  " .. NT .. " / " .. NT end
	pcall(function() NPI.set("assetN", #AST) end)
	local t1 = os.clock()
	while shown < 0.999 and os.clock() - t1 < 2 do task.wait() end
	con:Disconnect()
	barF.Size = UDim2.new(1, -4, 1, -4)
	pct.Text = "100 %"
	task.wait(0.3)
end
READY = true
skipped = true
finish()
