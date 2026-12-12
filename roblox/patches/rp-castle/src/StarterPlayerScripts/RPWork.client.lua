-- RPWork (client): the job mini-games. Press E at a work station of your job's room: a panel opens in the middle of the screen
-- with the job's gesture (doc: Les mini-jeux en images), harder at each tier. The result (a score from 0 to 1) goes to the server,
-- which pays crowns and job XP (RPServer ACT.finishWork). Two gestures: timing (the Blacksmith) and order (the Armourer).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local SoundService = game:GetService("SoundService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local JOBS = require(RP:WaitForChild("RPJobs"))
local call = RP:WaitForChild("Call")

local GOLD, INK, DIM, BG, PANEL, EDGE = Color3.fromHex("f4d27a"), Color3.fromHex("eadfc4"), Color3.fromHex("9a8f7a"), Color3.fromHex("14110d"), Color3.fromHex("231d16"), Color3.fromHex("c9a24a")
local GOOD, BAD = Color3.fromHex("7bd36a"), Color3.fromHex("e0604a")

local gui = Instance.new("ScreenGui")
gui.Name = "RPWork"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 25; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
local function rescale() local cam = workspace.CurrentCamera; scale.Scale = math.max(0.6, (cam and cam.ViewportSize.Y or 720) / 720) end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do (o :: any)[k] = v end
	o.Parent = parent
	return o
end
local function frame(parent, x, y, w, h, col, tr) return new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or PANEL, BackgroundTransparency = tr or 0, BorderSizePixel = 0 }, parent) end
local function label(parent, text, x, y, w, h, size, col, font, align)
	return new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size or 16,
		TextColor3 = col or INK, Font = font or Enum.Font.Gotham, TextXAlignment = align or Enum.TextXAlignment.Center, TextWrapped = true }, parent)
end
local function button(parent, text, x, y, w, h, fn, col)
	local b = new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or Color3.fromHex("3a2f22"), BorderSizePixel = 0,
		Text = text, TextSize = 16, TextColor3 = INK, Font = Enum.Font.GothamBold, AutoButtonColor = true }, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
	new("UIStroke", { Color = EDGE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	b.Activated:Connect(fn)
	return b
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 4) }, o) end

-- a short notice under the middle of the screen
local note = label(gui, "", 0, 0, 0, 0, 18, GOLD, Enum.Font.GothamBold)
note.AnchorPoint = Vector2.new(0.5, 0.5); note.Position = UDim2.new(0.5, 0, 0.72, 0); note.Size = UDim2.fromOffset(620, 40)
note.TextStrokeTransparency = 0.3; note.Visible = false
local noteId = 0
local function notice(text, col)
	noteId += 1
	local my = noteId
	note.Text = text; note.TextColor3 = col or GOLD; note.Visible = true
	task.delay(3.5, function() if noteId == my then note.Visible = false end end)
end

local ding = new("Sound", { SoundId = "rbxassetid://9113447467", Volume = 0.12, PlaybackSpeed = 1.5 }, SoundService)
local miss = new("Sound", { SoundId = "rbxassetid://9113445305", Volume = 0.06, PlaybackSpeed = 1.8 }, SoundService)
local function blip(ok) local s = ok and ding or miss; s.TimePosition = 0; s:Play() end

-- ===== the panel =====
local W, H, AW, AH = 460, 330, 420, 196
local busy = false
local panel, area, info, hintL
local finishing = false
local session
local conns = {}
local function on(sig, fn) conns[#conns + 1] = sig:Connect(fn) end
local function cleanup()
	for _, c in ipairs(conns) do c:Disconnect() end
	table.clear(conns)
	if panel then scale.Parent = nil; panel:Destroy(); panel = nil end -- the scale is kept for the next panel
	busy = false
	lp:SetAttribute("Working", nil)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = 16; hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end
end
local function ask(action, arg)
	local ok, r = pcall(call.InvokeServer, call, action, arg)
	if ok and type(r) == "table" then return r end
	return { ok = false, msg = "The castle did not answer. Try again." }
end
local function finish(score)
	if finishing or not session then return end
	finishing = true
	score = math.clamp(score, 0, 1)
	local s = session
	if info then info.Text = "Checking..." end
	task.spawn(function()
		local r = ask("finishWork", { id = s.id, score = score })
		local good = r.ok and r.success
		if info then info.Text = r.msg or (good and "Done!" or "Try again."); info.TextColor3 = good and GOOD or BAD end
		blip(good)
		task.wait(1.6)
		finishing = false
		session = nil
		cleanup()
		if r.msg then notice(r.msg, good and GOLD or BAD) end
	end)
end
local function isPress(io)
	return io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch or io.KeyCode == Enum.KeyCode.Space
end

local GAMES = {}
-- timing: three strokes, each when the cursor is on the bright zone
function GAMES.timing(T, rng)
	hintL.Text = "Click (or Space) when the cursor is on the bright zone. Three strokes."
	local bar = frame(area, 20, 80, 380, 28, Color3.fromHex("3a2a1e")); corner(bar)
	local zw = ({ 76, 62, 50, 42, 34 })[T]
	local zone = frame(bar, 0, 0, zw, 28, Color3.fromHex("ff9a3a")); corner(zone)
	local cur = frame(bar, 0, -6, 6, 40, Color3.new(1, 1, 1))
	local dots = {}
	for i = 1, 3 do dots[i] = frame(area, 160 + (i - 1) * 36, 130, 24, 24, Color3.fromHex("3a2f22")); corner(dots[i], 12) end
	local speed, x, dir, hits, n = ({ 230, 270, 310, 350, 390 })[T], 0, 1, 0, 0
	local function place() zone.Position = UDim2.fromOffset(rng:NextInteger(40, 380 - zw), 0) end
	place()
	on(RunService.RenderStepped, function(dt)
		x += dir * speed * dt
		if x > 374 then x, dir = 374, -1 elseif x < 0 then x, dir = 0, 1 end
		cur.Position = UDim2.fromOffset(x, -6)
	end)
	on(UIS.InputBegan, function(io, gp)
		if finishing or not isPress(io) or (gp and io.KeyCode ~= Enum.KeyCode.Space) then return end
		n += 1
		local zx = zone.Position.X.Offset
		local hit = x + 3 >= zx and x + 3 <= zx + zw
		if hit then hits += 1 end
		dots[n].BackgroundColor3 = hit and GOOD or BAD
		blip(hit)
		if n >= 3 then finish(hits / 3) else place() end
	end)
end
-- order: put each piece in its place, top of the body to the feet
function GAMES.order(T, rng)
	hintL.Text = "Fit the plates in order, from the head down: click the piece for the next place."
	local PIECES = { { "Helm", "Head" }, { "Gorget", "Neck" }, { "Pauldrons", "Shoulders" }, { "Breastplate", "Chest" }, { "Vambraces", "Arms" }, { "Gauntlets", "Hands" }, { "Greaves", "Legs" }, { "Sabatons", "Feet" } }
	local n = math.min(#PIECES, 3 + T)
	local list = {}
	for i = 1, n do list[i] = PIECES[i] end
	local slots = {}
	local rowH = math.floor(AH / n)
	for i, pc in ipairs(list) do
		slots[i] = label(area, i .. ".  " .. pc[2] .. ":  ?", 10, (i - 1) * rowH, 190, rowH - 2, 15, DIM, Enum.Font.Gotham, Enum.TextXAlignment.Left)
	end
	local order = {}
	for i = 1, n do order[i] = i end
	for i = n, 2, -1 do local j = rng:NextInteger(1, i); order[i], order[j] = order[j], order[i] end
	local nextI, mistakes = 1, 0
	for k, idx in ipairs(order) do
		local col, row = (k - 1) % 2, math.floor((k - 1) / 2)
		local b
		b = button(area, list[idx][1], 220 + col * 100, row * 40, 94, 34, function()
			if finishing then return end
			if idx == nextI then
				slots[nextI].Text = nextI .. ".  " .. list[idx][2] .. ":  " .. list[idx][1]; slots[nextI].TextColor3 = GOOD
				b.Visible = false
				blip(true)
				nextI += 1
				if nextI > n then finish(1 - mistakes * 0.2) end
			else
				mistakes += 1
				blip(false)
				b.BackgroundColor3 = Color3.fromHex("5a2a22"); task.delay(0.3, function() if b.Parent then b.BackgroundColor3 = Color3.fromHex("3a2f22") end end)
			end
		end)
	end
end
local function open(r, jb)
	busy = true
	session = r
	panel = frame(gui, 0, 0, W, H, BG, 0.04)
	panel.AnchorPoint = Vector2.new(0.5, 0.5); panel.Position = UDim2.fromScale(0.5, 0.5)
	scale.Parent = panel
	corner(panel, 8)
	new("UIStroke", { Color = EDGE, Thickness = 2 }, panel)
	label(panel, jb.name .. "  ·  " .. JOBS.TIERS[r.tier].name .. "  ·  level " .. r.level, 16, 8, W - 70, 26, 20, GOLD, Enum.Font.Antique, Enum.TextXAlignment.Left)
	button(panel, "X", W - 40, 10, 28, 26, function() session = nil; cleanup() end)
	hintL = label(panel, "", 16, 36, W - 32, 34, 14, DIM, Enum.Font.Gotham, Enum.TextXAlignment.Left)
	area = frame(panel, 20, 76, AW, AH, PANEL); corner(area, 6)
	area.ClipsDescendants = true
	info = label(panel, "", 16, H - 52, W - 32, 40, 17, INK, Enum.Font.GothamBold)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = 0; hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end
	lp:SetAttribute("Working", true) -- the HUD's run key leaves the speed alone meanwhile
	local rng = Random.new(r.seed)
	GAMES[r.gesture](r.tier, rng, jb.id)
end

PPS.PromptTriggered:Connect(function(prompt, who)
	if who ~= lp or busy then return end
	local st = prompt.Parent
	if not (st and st:GetAttribute("Station")) then return end
	local jb = JOBS.byId[lp:GetAttribute("Job") or ""]
	if not jb then notice("Choose a job first: press J.") return end
	if st:GetAttribute("Station") ~= jb.key then
		notice("This station is not for your job. Yours is in the " .. jb.room .. ".")
		return
	end
	busy = true
	local r = ask("startWork", { station = st })
	if not r.ok then busy = false; notice(r.msg or "You cannot work here now.", BAD) return end
	open(r, jb)
end)
lp.CharacterAdded:Connect(function() session = nil; cleanup() end)


