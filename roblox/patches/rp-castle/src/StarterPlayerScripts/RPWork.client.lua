-- RPWork (client): the job mini-games. Press E at a work station of your job's room: a panel opens in the middle of the screen
-- with the job's gesture (doc: Les mini-jeux en images), harder at each tier. The result (a score from 0 to 1) goes to the server,
-- which pays crowns and job XP (RPServer ACT.finishWork). Eight gestures: timing, order, trace, colour, puzzle, memory, gauge, rhythm.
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
-- the pointer, in the game area's own units: an input's Position is in the same space as AbsolutePosition (mouse or touch)
local function pointer(inputPos)
	local p = inputPos
	local s = scale.Scale
	return (p.X - area.AbsolutePosition.X) / s, (p.Y - area.AbsolutePosition.Y) / s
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
-- trace: hold the button down from the start mark and follow the line to its end
function GAMES.trace(T, rng, job)
	hintL.Text = (job == "carpenter" and "Saw along the line" or "Follow the pattern with the needle") .. ": press on the green mark, hold and follow to the end."
	local wavy = job == "tailor"
	local amp = (wavy and ({ 30, 40, 50, 60, 70 }) or ({ 8, 14, 20, 26, 32 }))[T]
	local tol = ({ 22, 19, 16, 13, 11 })[T]
	local k1, k2, ph = rng:NextNumber(1, 2) * (wavy and 2 or 1), rng:NextNumber(0.5, 1.5), rng:NextNumber(0, 6)
	local pts = {}
	for i = 0, 40 do
		local t = i / 40
		local x = 20 + t * 380
		local y = AH / 2 + amp * math.sin(t * math.pi * k1 + ph) * (wavy and 1 or 0.6) + amp * 0.4 * math.sin(t * math.pi * 2 * k2)
		pts[#pts + 1] = Vector2.new(x, y)
		local d = frame(area, x - 2, y - 2, 4, 4, Color3.fromHex("e8d9b0")); corner(d, 2)
	end
	local st = frame(area, pts[1].X - 9, pts[1].Y - 9, 18, 18, GOOD); corner(st, 9)
	local en = frame(area, pts[#pts].X - 9, pts[#pts].Y - 9, 18, 18, GOLD); corner(en, 9)
	local pen = frame(area, -20, -20, 10, 10, Color3.new(1, 1, 1)); corner(pen, 5)
	local down, prog, inside, samples = false, 1, 0, 0
	local function nearest(x, y)
		local best, bi = math.huge, prog
		for i = math.max(1, prog - 2), math.min(#pts, prog + 6) do
			local d = (pts[i] - Vector2.new(x, y)).Magnitude
			if d < best then best, bi = d, i end
		end
		return best, bi
	end
	local function move(pos)
		if not down or finishing then return end
		local x, y = pointer(pos)
		pen.Position = UDim2.fromOffset(x - 5, y - 5)
		local d, i = nearest(x, y)
		samples += 1
		if d <= tol then inside += 1; if i > prog then prog = i end end
		if prog >= #pts then down = false; finish((inside / math.max(1, samples)) ^ 0.7) end
	end
	on(UIS.InputBegan, function(io)
		if finishing then return end
		if io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch then
			local x, y = pointer(Vector2.new(io.Position.X, io.Position.Y))
			if (Vector2.new(x, y) - pts[prog]).Magnitude < 28 then down = true end
		end
	end)
	on(UIS.InputChanged, function(io)
		if io.UserInputType == Enum.UserInputType.MouseMovement or io.UserInputType == Enum.UserInputType.Touch then move(Vector2.new(io.Position.X, io.Position.Y)) end
	end)
	on(UIS.InputEnded, function(io)
		if down and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.Touch) then
			down = false
			if prog > 3 then finish((prog / #pts) * (inside / math.max(1, samples))) end
		end
	end)
end
-- colour: add dyes to the vat until it matches the asked colour, then Done
function GAMES.colour(T, rng)
	hintL.Text = "Add dyes until the vat matches the colour asked for, then press Done."
	local DYES = { { "Red", Color3.fromHex("c0392b") }, { "Yellow", Color3.fromHex("f1c40f") }, { "Blue", Color3.fromHex("2e5fb8") }, { "Black", Color3.fromHex("2a2420") }, { "White", Color3.fromHex("f4efe6") } }
	local nd = (T >= 3) and 5 or 3
	local function mix(c)
		local r, g, b, n = 0, 0, 0, 0
		for i = 1, nd do r += DYES[i][2].R * c[i]; g += DYES[i][2].G * c[i]; b += DYES[i][2].B * c[i]; n += c[i] end
		if n == 0 then return Color3.fromHex("d8cfc0") end
		return Color3.new(r / n, g / n, b / n)
	end
	local want = {}
	for i = 1, nd do want[i] = 0 end
	local drops = 2 + T
	local picks = rng:NextInteger(2, math.min(nd, 2 + math.floor(T / 2)))
	for _ = 1, drops do want[rng:NextInteger(1, picks)] += 1 end
	local have = {}
	for i = 1, nd do have[i] = 0 end
	label(area, "Asked", 20, 0, 120, 20, 15, DIM)
	local tgt = frame(area, 30, 22, 100, 100, mix(want)); corner(tgt, 6)
	label(area, "Your vat", 280, 0, 120, 20, 15, DIM)
	local vat = frame(area, 290, 22, 100, 100, mix(have)); corner(vat, 6)
	local count = label(area, "0 drops", 160, 60, 100, 20, 14, DIM)
	for i = 1, nd do
		local b = button(area, DYES[i][1], 10 + (i - 1) * 82, 136, 76, 26, function()
			if finishing then return end
			have[i] += 1; blip(true)
			vat.BackgroundColor3 = mix(have)
			local n = 0; for j = 1, nd do n += have[j] end
			count.Text = n .. " drops"
		end, DYES[i][2]:Lerp(Color3.fromHex("3a2f22"), 0.45))
		b.TextColor3 = Color3.new(1, 1, 1)
	end
	button(area, "Empty", 110, 170, 90, 26, function() if finishing then return end; for i = 1, nd do have[i] = 0 end; vat.BackgroundColor3 = mix(have); count.Text = "0 drops" end)
	button(area, "Done", 220, 170, 90, 26, function()
		if finishing then return end
		local a, b = mix(want), mix(have)
		local d = math.sqrt((a.R - b.R) ^ 2 + (a.G - b.G) ^ 2 + (a.B - b.B) ^ 2) * 255
		local tolC = ({ 70, 60, 50, 42, 34 })[T]
		finish(math.clamp(1 - d / (tolC * 2), 0, 1))
	end, Color3.fromHex("4a3a1a"))
end
-- puzzle: make the grid match the pattern (the jeweller sets gems, the stonemason cuts the stone away)
function GAMES.puzzle(T, rng, job)
	local cut = job == "stonemason"
	hintL.Text = cut and "Cut the block to the shape: click the cells to chisel away (light cells on the model)." or "Set the gems on the pattern: click the cells that hold a gem on the model."
	local n = ({ 3, 3, 4, 4, 5 })[T]
	local want, have = {}, {}
	local count = 0
	for i = 1, n * n do want[i] = rng:NextNumber() < 0.45; if want[i] then count += 1 end end
	if count == 0 then want[1] = true end
	local GEM, STONE, EMPTY = Color3.fromHex("d4405a"), Color3.fromHex("8a8780"), Color3.fromHex("2a241c")
	local function colOf(v) if cut then return v and EMPTY or STONE end return v and GEM or EMPTY end
	local cs = math.floor(110 / n)
	label(area, "Model", 10, 0, 130, 20, 15, DIM)
	for i = 1, n * n do
		local c = frame(area, 20 + ((i - 1) % n) * cs, 24 + math.floor((i - 1) / n) * cs, cs - 3, cs - 3, colOf(want[i])); corner(c, 3)
	end
	local bs = math.floor(180 / n)
	local mistakes = 0
	local function done()
		for i = 1, n * n do if (have[i] or false) ~= want[i] then return false end end
		return true
	end
	for i = 1, n * n do
		have[i] = false
		local b = new("TextButton", { Position = UDim2.fromOffset(200 + ((i - 1) % n) * bs, 8 + math.floor((i - 1) / n) * bs), Size = UDim2.fromOffset(bs - 4, bs - 4),
			BackgroundColor3 = colOf(false), Text = "", BorderSizePixel = 0, AutoButtonColor = false }, area)
		corner(b, 3)
		b.Activated:Connect(function()
			if finishing then return end
			have[i] = not have[i]
			b.BackgroundColor3 = colOf(have[i])
			if have[i] ~= want[i] then mistakes += 1; blip(false) else blip(true) end
			if done() then finish(1 - mistakes * 0.12) end
		end)
	end
end
-- memory: watch the sequence, then play it back
function GAMES.memory(T, rng, job)
	local SYM
	if job == "cook" then SYM = { "Onion", "Carrot", "Leek", "Salt", "Herbs", "Meat", "Butter", "Bread" }
	elseif job == "alchemist" then SYM = { "Red", "Blue", "Green", "Gold", "Violet", "White", "Amber", "Black" }
	else SYM = { "A", "R", "N", "K", "S", "T", "M", "L" } end
	local FLASK = { Red = "c0392b", Blue = "2e5fb8", Green = "3c9a4a", Gold = "d9a520", Violet = "7a4ab0", White = "e8e2d6", Amber = "c97a2a", Black = "2a2420" }
	hintL.Text = (job == "cook" and "Remember the recipe's order" or job == "alchemist" and "Remember the order of the flasks" or "Remember the row of letters") .. ", then play it back."
	local len, show = ({ 3, 4, 5, 6, 7 })[T], ({ 0.9, 0.8, 0.7, 0.6, 0.5 })[T]
	local opts = math.min(#SYM, 4 + T)
	local seq = {}
	for i = 1, len do seq[i] = rng:NextInteger(1, opts) end
	local big = label(area, "", 110, 10, 200, 60, 34, GOLD, job == "scribe" and Enum.Font.Antique or Enum.Font.GothamBold)
	local prog = label(area, "Watch...", 110, 70, 200, 20, 14, DIM)
	local btns, idx, phase = {}, 1, "show"
	for i = 1, opts do
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local c = (job == "alchemist") and Color3.fromHex(FLASK[SYM[i]]):Lerp(Color3.fromHex("3a2f22"), 0.35) or nil
		btns[i] = button(area, SYM[i], 10 + col * 102, 104 + row * 44, 96, 38, function()
			if phase ~= "play" or finishing then return end
			if seq[idx] == i then
				blip(true)
				big.Text = SYM[i]
				prog.Text = idx .. " / " .. len
				idx += 1
				if idx > len then finish(1) end
			else
				blip(false)
				finish((idx - 1) / len)
			end
		end, c)
		if job == "scribe" then btns[i].Font = Enum.Font.Antique; btns[i].TextSize = 22 end
	end
	task.spawn(function()
		task.wait(0.4)
		for i = 1, len do
			if not panel then return end
			big.Text = SYM[seq[i]]
			if job == "alchemist" then big.TextColor3 = Color3.fromHex(FLASK[SYM[seq[i]]]) end
			task.wait(show)
			big.Text = ""
			task.wait(0.15)
		end
		big.TextColor3 = GOLD
		phase = "play"
		prog.Text = "Your turn: 0 / " .. len
	end)
end
-- gauge: hold to fill the barrel, let go on the line; three barrels
function GAMES.gauge(T, rng)
	hintL.Text = "Hold the mouse (or Space) to fill the barrel and let go on the line. Do not spill. Three barrels."
	local tol = ({ 9, 8, 7, 6, 5 })[T] / 100
	local speed = ({ 0.45, 0.5, 0.55, 0.62, 0.7 })[T]
	local barrel = frame(area, 170, 10, 80, 170, Color3.fromHex("5a3a20")); corner(barrel, 8)
	local fill = frame(barrel, 6, 164, 68, 0, Color3.fromHex("d9a33a"))
	local line = frame(barrel, -10, 0, 100, 3, Color3.new(1, 1, 1))
	local res = label(area, "", 270, 70, 140, 40, 15, INK)
	local level, target, holding, n, total = 0, 0.7, false, 0, 0
	local function newBarrel()
		level = 0; target = rng:NextNumber(0.5, 0.85)
		line.Position = UDim2.fromOffset(-10, 6 + (1 - target) * 158)
	end
	newBarrel()
	local function release()
		if not holding then return end
		holding = false
		n += 1
		local d = math.abs(level - target)
		local s = level > 1 and 0 or math.clamp(1 - math.max(0, d - tol) / (tol * 2), 0, 1)
		total += s
		res.Text = ("Barrel " .. n .. ": " .. (level > 1 and "spilled" or (s >= 0.99 and "perfect" or s > 0.4 and "close" or "off")))
		blip(s > 0.4)
		if n >= 3 then finish(total / 3) else task.delay(0.5, function() if panel then newBarrel() end end) end
	end
	on(RunService.RenderStepped, function(dt)
		if holding then
			level += speed * dt
			if level > 1.02 then release() end
		end
		local v = math.min(level, 1)
		fill.Size = UDim2.fromOffset(68, v * 158); fill.Position = UDim2.fromOffset(6, 164 - v * 158)
	end)
	on(UIS.InputBegan, function(io, gp) if not finishing and isPress(io) and not (gp and io.KeyCode ~= Enum.KeyCode.Space) and n < 3 then holding = true end end)
	on(UIS.InputEnded, function(io) if isPress(io) then release() end end)
end
-- rhythm: notes fall in four lanes; press D F J K (or tap the lane) as they cross the line; a press on an empty lane costs half a note
function GAMES.rhythm(T, rng)
	hintL.Text = "Press D, F, J, K (or tap the lane) when a note crosses the gold line."
	local KEYS = { Enum.KeyCode.D, Enum.KeyCode.F, Enum.KeyCode.J, Enum.KeyCode.K }
	local NAMES = { "D", "F", "J", "K" }
	local count, gap, fall, win = ({ 8, 10, 12, 14, 16 })[T], ({ 0.62, 0.56, 0.5, 0.45, 0.4 })[T], 1.3, 0.16
	local lanesX = { 60, 150, 240, 330 }
	local lineY = 150
	frame(area, 40, lineY, 340, 3, GOLD)
	local notes = {}
	local t0 = os.clock() + 0.8
	for i = 1, count do notes[i] = { lane = rng:NextInteger(1, 4), t = (i - 1) * gap, hit = false, gone = false } end
	for i, x in ipairs(lanesX) do
		local b = button(area, NAMES[i], x - 40, lineY + 8, 80, 38, function() end) -- wide lanes for fingers
		b.Activated:Connect(function() end)
		notes.btn = notes.btn or {}
		notes.btn[i] = b
	end
	local hits, done, wrong = 0, 0, 0
	local function press(lane)
		local now = os.clock() - t0
		local best
		for _, nt in ipairs(notes) do
			if not nt.hit and not nt.gone and nt.lane == lane and math.abs(nt.t + fall - now) <= win then best = nt; break end
		end
		if best then best.hit = true; hits += 1; blip(true); if best.f then best.f.BackgroundColor3 = GOOD end else wrong += 1; blip(false) end
	end
	for i = 1, 4 do notes.btn[i].Activated:Connect(function() if not finishing then press(i) end end) end
	on(UIS.InputBegan, function(io, gp) if finishing then return end; for i, k in ipairs(KEYS) do if io.KeyCode == k then press(i) end end end)
	on(RunService.RenderStepped, function()
		local now = os.clock() - t0
		local alive = false
		for _, nt in ipairs(notes) do
			local y = (now - nt.t) / fall * lineY
			if not nt.gone then
				if now >= nt.t and not nt.f then nt.f = frame(area, lanesX[nt.lane] - 16, 0, 32, 12, Color3.fromHex("e8d9b0")); corner(nt.f, 4) end
				if nt.f then nt.f.Position = UDim2.fromOffset(lanesX[nt.lane] - 16, y - 6) end
				if now > nt.t + fall + win + 0.2 then nt.gone = true; done += 1; if nt.f then nt.f:Destroy() end end
				alive = true
			end
		end
		if not alive and not finishing then finish(math.max(0, hits - wrong * 0.5) / count) end -- pressing every key at once does not pay
	end)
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


