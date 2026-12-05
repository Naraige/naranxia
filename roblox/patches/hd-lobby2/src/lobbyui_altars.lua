-- ============================================================ keys ============================================================
-- hd-lobby2: no key opens a screen from afar (the keys 1 to 4 and the button row are gone). E opens the altar the hero stands at;
-- Backspace, Escape or a step away (a walk key) closes.
local NEAR -- the altar the hero is at, or nil
local WALK = { [Enum.KeyCode.W] = true, [Enum.KeyCode.A] = true, [Enum.KeyCode.S] = true, [Enum.KeyCode.D] = true, [Enum.KeyCode.Up] = true, [Enum.KeyCode.Down] = true,
	[Enum.KeyCode.Left] = true, [Enum.KeyCode.Right] = true }
local NP -- the player's own keys (NaranxiaPrefs), when the module is there
task.spawn(function()
	local m = RS:WaitForChild("NaranxiaPrefs", 20)
	if not m then return end
	local ok, v = pcall(require, m)
	if ok and type(v) == "table" and type(v.combos) == "function" and type(v.key) == "function" then NP = v end
end)
local function walkKey(kc)
	if WALK[kc] then return true end
	if not NP then return false end
	local ok, hit = pcall(function()
		for _, a in ipairs({ "up", "down", "left", "right" }) do
			for _, c in ipairs(NP.combos(NP.key(a))) do if c[1] == kc then return true end end
		end
		return false
	end)
	return ok and hit == true
end
local function menuUp()
	local g = lp.PlayerGui:FindFirstChild("NaranxiaGameMenu")
	local s = lp.PlayerGui:FindFirstChild("NaranxiaSettings")
	return (g and g.Enabled) or (s and s.Enabled) or false
end
UIS.InputBegan:Connect(function(io, gpe)
	if UIS:GetFocusedTextBox() then return end
	if io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape then
		if OPEN then close() end
		return
	end
	if OPEN then
		if walkKey(io.KeyCode) then close() end
		return
	end
	if gpe then return end
	if io.KeyCode == Enum.KeyCode.E and NEAR and canLobby() and not menuUp() then open(NEAR) end
end)

-- ============================================================ the four altars ============================================================
-- The altars are built by the server (NaranxiaLobby): each has a part that carries a sign with its name, found here by that name,
-- and an unseen box "AltarHit" (attribute Altar) that a click finds. Until they are found the places of the plan are used (the
-- lobby's centre is 2400, 300, 0). Over each altar this script hangs a marker: its icon and its name, the same size on the screen
-- from anywhere in the yard. At the altar the marker grows a prompt: the E key and "Open" ("Tap to open" on a touch screen).
local STAND = { armoury = Vector3.new(2400 - 50, 313, -14), wheel = Vector3.new(2400 + 50, 313, -14), wardrobe = Vector3.new(2400 - 50, 313, 16), pass = Vector3.new(2400 + 50, 313, 16) }
local SIGN = { ["armoury"] = "armoury", ["skill wheel"] = "wheel", ["skills"] = "wheel", ["wardrobe"] = "wardrobe", ["pass"] = "pass" }
local REACH = 16 -- studs (on the ground) from an altar's sign within which its screen opens
local TOUCH = UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true
local HITS = {} -- the boxes a click finds
local MARK = {} -- key -> the marker's parts
local LOBBYM
local function tryOpen(key)
	if OPEN or not canLobby() or menuUp() then return end
	if NEAR == key then open(key) return end
	-- too far: the marker says so for a moment
	local mk = MARK[key]
	if mk then mk.tipT = os.clock() + 2.5 end
end
local function marker(key, part)
	local mk = MARK[key]
	if mk then mk.gui.Adornee = part return end
	local g = K.new("BillboardGui", { Name = "NaranxiaAltar_" .. key, Adornee = part, Size = UDim2.fromOffset(190, 150), StudsOffset = Vector3.new(0, 3, 0), AlwaysOnTop = true,
		MaxDistance = 400, LightInfluence = 0, Active = true, ResetOnSpawn = false, Enabled = false }, lp.PlayerGui)
	local hit = K.new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, g)
	local tile = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = hex("101624"),
		BackgroundTransparency = 0.1, BorderSizePixel = 0 }, g)
	K.new("UICorner", { CornerRadius = UDim.new(0, 8) }, tile)
	local rim = K.new("UIStroke", { Color = K.KC.gold, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
	local sc = K.new("UIScale", {}, tile)
	local ic = ICS and ICS.has(key) and ICS.draw(tile, key, { pos = UDim2.fromScale(0.1, 0.1), size = UDim2.fromScale(0.8, 0.8), z = 2 })
	if not ic then
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = string.sub(TITLE[key], 1, 1), FontFace = K.PIX, TextSize = 34, TextColor3 = K.KC.gold }, tile)
	end
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 76), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = TITLE[key], FontFace = K.PIX, TextSize = 16,
		TextColor3 = K.KC.gold, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0 }, g)
	local prompt = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(160, 40), BackgroundColor3 = hex("101624"),
		BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false }, g)
	K.new("UICorner", { CornerRadius = UDim.new(0, 6) }, prompt)
	K.new("UIStroke", { Color = K.KC.gold, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, prompt)
	local chip = K.new("TextLabel", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = hex("2a4370"), BorderSizePixel = 0, Text = "E", FontFace = K.PIX,
		TextSize = 18, TextColor3 = WHITE }, prompt)
	K.new("UICorner", { CornerRadius = UDim.new(0, 4) }, chip)
	K.new("UIStroke", { Color = K.KC.gold, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	local word = K.new("TextLabel", { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, Text = "Open", FontFace = K.PIX, TextSize = 18,
		TextColor3 = WHITE, TextScaled = true }, prompt)
	K.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 9 }, word)
	mk = { gui = g, sc = sc, rim = rim, prompt = prompt, chip = chip, word = word, tipT = 0, state = "" }
	MARK[key] = mk
	hit.MouseButton1Click:Connect(function() tryOpen(key) end)
end
-- the markers follow what the hero does: hidden outside the lobby and under a panel, a prompt at the altar he stands at
local function showMarks(can)
	local now = os.clock()
	local beat = math.floor(now * 2.5) % 2 == 0
	for key, mk in pairs(MARK) do
		local on = can and not OPEN
		if mk.gui.Enabled ~= on then mk.gui.Enabled = on end
		if on then
			local near = NEAR == key
			local st = near and "near" or ((now < mk.tipT) and "tip" or "")
			if st ~= mk.state then
				mk.state = st
				local chip = near and not TOUCH
				mk.prompt.Visible = st ~= ""
				mk.chip.Visible = chip
				mk.word.Text = near and (TOUCH and "Tap to open" or "Open") or "Walk here!"
				mk.word.Position = UDim2.fromOffset(chip and 42 or 6, 0)
				mk.word.Size = UDim2.new(1, chip and -48 or -12, 1, 0)
				mk.rim.Color = near and WHITE or K.KC.gold
			end
			local s = near and (beat and 1.16 or 1.06) or 1
			if mk.sc.Scale ~= s then mk.sc.Scale = s end
		end
	end
end
-- what the server's lobby turns by itself on this client: the portal's swirl, the crystal of the skill wheel (models with the attribute Spin)
local SPIN, SPUN, SPINALL = {}, {}, false
local function scanSpin(L)
	for _, m in ipairs(L:GetDescendants()) do
		if m:IsA("Model") and not SPUN[m] and type(m:GetAttribute("Spin")) == "number" then
			local pivot = m:FindFirstChild("Pivot")
			if pivot and pivot:IsA("BasePart") then
				SPUN[m] = true
				local s = { pivot = pivot, cf = pivot.CFrame, spin = m:GetAttribute("Spin"), axis = m:GetAttribute("Axis"), bob = tonumber(m:GetAttribute("Bob")) or 0, parts = {} }
				for _, q in ipairs(m:GetDescendants()) do
					if q:IsA("BasePart") and q ~= pivot then s.parts[#s.parts + 1] = { q, pivot.CFrame:ToObjectSpace(q.CFrame) } end
				end
				SPIN[#SPIN + 1] = s
			end
		end
	end
	if L:GetAttribute("Built") == true then SPINALL = true end
end
game:GetService("RunService").RenderStepped:Connect(function()
	if #SPIN == 0 or lp:GetAttribute("InGame") == true or lp:GetAttribute("Title") == true then return end
	local t = os.clock()
	for i = 1, #SPIN do
		local s = SPIN[i]
		if s.pivot.Parent then
			local a = t * s.spin
			local base = s.cf * ((s.axis == "Z") and CFrame.Angles(0, 0, a) or CFrame.Angles(0, a, 0))
			if s.bob ~= 0 then base = base + Vector3.new(0, math.sin(t * 1.3) * s.bob, 0) end
			for j = 1, #s.parts do s.parts[j][1].CFrame = base * s.parts[j][2] end
		end
	end
end)
local function findStands()
	local L = workspace:FindFirstChild("NaranxiaLobby")
	if not L then return end
	if L == LOBBYM then
		if not SPINALL then pcall(scanSpin, L) end
		return
	end
	local n = 0
	HITS, SPIN, SPUN, SPINALL = {}, {}, {}, false
	for _, g in ipairs(L:GetDescendants()) do
		if g:IsA("BillboardGui") and g.Parent and g.Parent:IsA("BasePart") then
			local labs = {}
			for _, t in ipairs(g:GetChildren()) do if t:IsA("TextLabel") then labs[#labs + 1] = t end end
			table.sort(labs, function(a, c2) return a.Position.Y.Scale < c2.Position.Y.Scale end)
			local key = labs[1] and SIGN[string.lower(labs[1].Text)]
			if key then
				n = n + 1
				STAND[key] = g.Parent.Position
				if labs[2] and labs[2].Text == "Soon" then labs[2].Text = "" end
				-- the marker takes the sign's place
				local ok, err = pcall(marker, key, g.Parent)
				if ok then g.Enabled = false else warn("NaranxiaLobbyUI marker: " .. tostring(err)) end
			end
		elseif g:IsA("BasePart") and g.Name == "AltarHit" then
			HITS[#HITS + 1] = g
		end
	end
	if n >= 4 then LOBBYM = L end
	pcall(scanSpin, L)
end
-- a click or a tap on an altar (its unseen box) opens it like E does
local clickRay = RaycastParams.new()
clickRay.FilterType = Enum.RaycastFilterType.Include
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or OPEN then return end
	if io.UserInputType ~= Enum.UserInputType.MouseButton1 and io.UserInputType ~= Enum.UserInputType.Touch then return end
	if #HITS == 0 or not canLobby() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	-- the pointer's place is given without the top inset, which is what ScreenPointToRay wants
	local ray = cam:ScreenPointToRay(io.Position.X, io.Position.Y)
	clickRay.FilterDescendantsInstances = HITS
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, clickRay)
	local key = hit and hit.Instance and hit.Instance:GetAttribute("Altar")
	if type(key) == "string" and TITLE[key] then tryOpen(key) end
end)
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
local HM, HID = nil, 0
local function hero()
	local id = lp:GetAttribute("HeroId") or 0
	if id == 0 then HM = nil return nil end
	if HM and HID == id and HM.Parent == Units then return HM end
	HM = nil
	for _, m in ipairs(Units:GetChildren()) do if m:GetAttribute("Id") == id then HM, HID = m, id return m end end
	return nil
end
local at -- the stand the hero is at (NEAR is what the keys and the markers read)
local tick = 0
while true do
	task.wait(0.2)
	tick = tick + 1
	local can = canLobby()
	if OPEN and not can then close() end
	at = nil
	if can then
		if tick % 10 == 1 then findStands() end
		local m = hero()
		if m then
			local pos = m:GetPivot().Position
			local best = REACH * REACH
			for key, sp in pairs(STAND) do
				local d = (pos.X - sp.X) ^ 2 + (pos.Z - sp.Z) ^ 2
				if d < best and math.abs(pos.Y - sp.Y) < 40 then at, best = key, d end
			end
			-- a screen stays open only at its altar (the walk is held while it is open: this is for a hero moved by the server)
			if OPEN and STAND[OPEN] and (pos.X - STAND[OPEN].X) ^ 2 + (pos.Z - STAND[OPEN].Z) ^ 2 > (REACH + 10) ^ 2 then close() end
		end
	end
	NEAR = at
	showMarks(can)
end
