-- RPCreator: the character screen (doc: L'écran de création). At the first arrival it creates the character; afterwards the
-- character menu (C, or the Character button) opens it again to change the names, the face, the hair and the clothes at any time
-- (the King's choice), the job outfits included once the job has been taken. A candle-lit bedroom of the castle, the character
-- turning in the middle, the steps on the left, the choices of the step on the right. Nothing else shows meanwhile.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer
local K = require(RS:WaitForChild("NaranxiaUI"))
local RP = RS:WaitForChild("RP")
local Looks = require(RP:WaitForChild("RPLooks"))
local RPChar = require(RP:WaitForChild("RPChar"))
local R = require(RP:WaitForChild("RPRooms"))
local call = RP:WaitForChild("Call")
local KC, hex = K.KC, K.hex

local HttpService = game:GetService("HttpService")
local ITEMS = require(RP:WaitForChild("RPItems"))

local function session(editing, data)
lp:SetAttribute("Creating", true)
local look = editing and Looks.clean(data.look, true) or Looks.default()
local first, last = editing and (data.first or "") or "", editing and (data.last or "") or ""
local owned = (data and data.outfits) or {}
local step = 1
local errorText = ""
-- the preview wears the armour and faction colours the character wears in the castle
local wearing = {}
do
	local ok, gear = pcall(HttpService.JSONDecode, HttpService, lp:GetAttribute("Gear") or "{}")
	local it = ok and type(gear) == "table" and ITEMS.byId[gear.armour or ""]
	if it and it.kind == "armour" then wearing.armour = it end
	local okF, fc = pcall(HttpService.JSONDecode, HttpService, lp:GetAttribute("FactionColours") or "")
	if okF and type(fc) == "table" and fc.c1 then wearing.fc = fc end
end
local showArmour = false

-- ===== the room: a bedroom of the castle, lit by candles, far from the rest =====
local STAGE = CFrame.new(0, 300, 0)
local P = R.P
local room = Instance.new("Model")
room.Name = "CreatorRoom"
local F, W, D, H = R.shell(room, STAGE, 9, 6, 5, "oak", "stonebrick")
R.FUR.rug(F, W / 2 - 28, 12, 56, 44, "red", "yellow")
R.FUR.bed(F.sub(10, 0, D - 38), "blue")
R.FUR.chest(F, 32, D - 16)
R.FUR.window(F, W - 44, 30, D - 1, 20, 34)
R.banner(F, W / 2 - 10, 26, D - 4, hex("2a4aa8"), hex("e8e2cc"), "chevron", 1.1)
R.FUR.chandelier(F, W / 2, H - 26, D / 2, 14)
R.FUR.candle(F, 36, 12, D - 12)
local stand = F.sub(W - 26, 0, 30)
stand.b(-1, 0, -1, 2, 22, 2, "darkiron"); R.FUR.candle(stand, -0.7, 22, -0.7)
for _, d in ipairs(room:GetDescendants()) do
	if d:IsA("PointLight") then d.Brightness = 0.45; d.Range = math.min(d.Range, 12); d.Color = d.Color:Lerp(Color3.new(1, 1, 1), 0.55)
	elseif d:IsA("SurfaceLight") then d.Brightness = 0.3 end
end
local dayPart = F.b(W / 2, 40, 8, 1, 1, 1, nil, Color3.new(1, 1, 1)); dayPart.Transparency = 1
local day = Instance.new("PointLight"); day.Brightness = 0.5; day.Range = 22; day.Color = Color3.fromRGB(255, 244, 228); day.Parent = dayPart
room.Parent = workspace

-- the character on the rug, turning slowly
local spot = F.at(W / 2, 0, 34)
local preview
local turn, spin = 0, 0.45
local function rebuild()
	if preview then preview:Destroy() end
	preview = RPChar.build(room, CFrame.new(), Looks.toChar(look, showArmour and wearing or { fc = wearing.fc }))
	preview.PrimaryPart = preview:FindFirstChild("Torso")
end
rebuild()
local cam = workspace.CurrentCamera
local conn = RunService.RenderStepped:Connect(function(dt)
	turn += dt * spin
	if preview and preview.PrimaryPart then preview:PivotTo(spot * CFrame.Angles(0, turn, 0) * CFrame.new(0, 18 * P, 0)) end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt((spot * CFrame.new(-0.9, 3.1, -8.4)).Position, (spot * CFrame.new(-0.9, 2.3, 0)).Position)
end)

-- the player does not walk off while creating
local function freeze(on)
	local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if h then h.WalkSpeed = on and 0 or 16; h.JumpPower = on and 0 or 50 end
end
freeze(true)
lp.CharacterAdded:Connect(function() task.wait(0.5) if lp:GetAttribute("Creating") then freeze(true) end end)

-- ===== the screen =====
local gui = Instance.new("ScreenGui")
gui.Name = "RPCreator"; gui.ResetOnSpawn = false; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.DisplayOrder = 30
gui.Parent = lp:WaitForChild("PlayerGui")
local root = K.root(gui)
local layer
local STEPS = { "Name", "Skin", "Face", "Hair", "Outfit", "Origin", "Preview" }
local FIRSTS = { "Aldric", "Bertrand", "Cedric", "Edmund", "Gareth", "Hugo", "Isolde", "Matilda", "Rowena", "Elinor", "Alys", "Godric", "Osric", "Brienne", "Tristan", "Yvaine" }
local LASTS = { "Ashford", "Blackwood", "Thorne", "Redmane", "Stonebridge", "Whitlock", "Fairwind", "Hollowell", "Marsh", "Oakheart", "Greystone", "Larkspur" }

local draw
local function set(k, v) look[k] = v; rebuild(); draw() end

-- a grid of colour swatches; the chosen one has a gold rim
local function swatches(p, x, y, list, key, cols)
	cols = cols or 7
	for i, h in ipairs(list) do
		local cx, cy = x + ((i - 1) % cols) * 24, y + math.floor((i - 1) / cols) * 24
		local on = look[key] == h
		local b = Instance.new("TextButton")
		b.Text = ""; b.AutoButtonColor = false; b.BorderSizePixel = 0
		b.Position = K.U2(cx, cy); b.Size = K.U2(20, 20)
		b.BackgroundColor3 = hex(h)
		b.Parent = p
		local s = Instance.new("UIStroke"); s.Color = on and KC.gold or Color3.fromRGB(20, 20, 24); s.Thickness = on and 3 or 1; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = b
		b.MouseButton1Click:Connect(function() set(key, h) end)
	end
	return y + math.ceil(#list / cols) * 24
end
-- a grid of choice buttons; isOn(id) tells which ones are chosen
local function chips(p, x, y, w, list, isOn, pick, perRow)
	perRow = perRow or 3
	local cw = math.floor((w - (perRow - 1) * 4) / perRow)
	for i, it in ipairs(list) do
		local cx, cy = x + ((i - 1) % perRow) * (cw + 4), y + math.floor((i - 1) / perRow) * 22
		K.bevelBtn(p, cx, cy, cw, 18, it[2], isOn(it[1]) and "go" or "dark", function() pick(it[1]) end, { sc = 0.8 })
	end
	return y + math.ceil(#list / perRow) * 22
end
local function textBox(p, x, y, w, value, placeholder, onChange)
	K.panFrame(p, x, y, w, 20)
	local t = Instance.new("TextBox")
	t.BackgroundTransparency = 1; t.ClearTextOnFocus = false
	t.Position = K.U2(x + 6, y + 2); t.Size = K.U2(w - 12, 16)
	t.FontFace = K.BODY; t.TextSize = 20; t.TextColor3 = KC.txt; t.PlaceholderColor3 = KC.dim
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Text = value; t.PlaceholderText = placeholder
	t.Parent = p
	t:GetPropertyChangedSignal("Text"):Connect(function()
		local s = t.Text:gsub("[\r\n\t]", " ") -- any letters, accents and signs; only the length is held (20 characters)
		if utf8.len(s) and utf8.len(s) > 20 then s = s:sub(1, utf8.offset(s, 21) - 1) end
		if s ~= t.Text then t.Text = s end
		onChange(s)
	end)
	return t
end

local function close()
	conn:Disconnect()
	gui:Destroy()
	room:Destroy()
	-- the camera comes back behind the character, at a normal distance (Custom keeps the distance it starts with)
	local h = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	local head = lp.Character and lp.Character:FindFirstChild("Head")
	if head then cam.CFrame = CFrame.lookAt((head.CFrame * CFrame.new(0, 2.5, 11)).Position, head.Position) end
	cam.CameraType = Enum.CameraType.Custom
	if h then cam.CameraSubject = h end
	freeze(false)
	lp:SetAttribute("Creating", false)
end
local function finish()
	local fn = first:gsub("^%s+", ""):gsub("%s+$", "")
	local ln = last:gsub("^%s+", ""):gsub("%s+$", "")
	errorText = "Checking your name..."
	draw()
	local ok, r = pcall(call.InvokeServer, call, editing and "editCharacter" or "createCharacter", { first = fn, last = ln, look = look })
	if not ok or type(r) ~= "table" then r = { ok = false, msg = "The castle did not answer. Try again." } end
	if not r.ok then
		errorText = r.msg or "Something went wrong."
		if r.field == "name" then step = 1 end
		draw()
		return
	end
	close() -- done: back to the castle
end

local BUILD = {}
function BUILD.Name(p, x, y, w)
	K.para(p, "Your name in the castle: a first name and a family name, any you like (up to 20 characters each).", x, y, w, 30, 0.78, KC.dim)
	K.T(p, "First name", x, y + 38, 0.8, KC.sec, { w = w })
	textBox(p, x, y + 48, w, first, "e.g. Aldric", function(s) first = s end)
	K.T(p, "Family name", x, y + 76, 0.8, KC.sec, { w = w })
	textBox(p, x, y + 86, w, last, "e.g. Blackwood", function(s) last = s end)
	K.bevelBtn(p, x, y + 116, w, 18, "Suggest a name", "dark", function()
		first = FIRSTS[math.random(#FIRSTS)]; last = LASTS[math.random(#LASTS)]; draw()
	end, { sc = 0.8 })
end
function BUILD.Skin(p, x, y, w)
	K.T(p, "Skin tone", x, y, 0.8, KC.sec, { w = w })
	swatches(p, x, y + 12, Looks.SKIN, "skin", 6)
end
function BUILD.Face(p, x, y, w)
	K.T(p, "Eyes", x, y, 0.8, KC.sec, { w = w })
	local yy = swatches(p, x, y + 12, Looks.EYES, "eyes", 6)
	K.T(p, "Beard", x, yy + 4, 0.8, KC.sec, { w = w })
	yy = chips(p, x, yy + 16, w, Looks.BEARD, function(id) return look.beard == id end, function(id) set("beard", id) end, 3)
	K.T(p, "Marks", x, yy + 4, 0.8, KC.sec, { w = w })
	yy = chips(p, x, yy + 16, w, { { "freckles", "Freckles" }, { "scar", "Scar" } }, function(id) return look[id] == true end, function(id) set(id, not look[id]) end, 2)
	K.T(p, "War paint", x, yy + 4, 0.8, KC.sec, { w = w })
	chips(p, x, yy + 16, w, { { "none", "None" }, { Looks.PAINT[1], "Blue" }, { Looks.PAINT[2], "Red" }, { Looks.PAINT[3], "Green" } },
		function(id) return (look.paint or "none") == id end, function(id) set("paint", id ~= "none" and id or nil) end, 4)
end
function BUILD.Hair(p, x, y, w)
	K.T(p, "Cut", x, y, 0.8, KC.sec, { w = w })
	local yy = chips(p, x, y + 12, w, Looks.HAIRSTYLE, function(id) return look.hairStyle == id end, function(id) set("hairStyle", id) end, 3)
	K.T(p, "Colour (beard too)", x, yy + 4, 0.8, KC.sec, { w = w })
	swatches(p, x, yy + 16, Looks.HAIR, "hair", 7)
end
function BUILD.Outfit(p, x, y, w)
	K.T(p, "Clothes", x, y, 0.8, KC.sec, { w = w })
	local list = {}
	for _, id in ipairs(Looks.OUTFIT_ORDER) do list[#list + 1] = { id, Looks.OUTFIT[id].name } end
	for _, id in ipairs(Looks.JOB_OUTFITS) do if owned[id] then list[#list + 1] = { id, Looks.OUTFIT[id].name } end end
	local yy = chips(p, x, y + 12, w, list, function(id) return look.outfit == id end, function(id) look.shirt = Looks.OUTFIT[id].shirt; set("outfit", id) end, 3)
	K.T(p, "Colour of the shirt", x, yy + 4, 0.8, KC.sec, { w = w })
	yy = swatches(p, x, yy + 16, Looks.SHIRT, "shirt", 4)
	local missing = {}
	for _, id in ipairs(Looks.JOB_OUTFITS) do if not owned[id] then missing[#missing + 1] = Looks.OUTFIT[id].name end end
	K.para(p, (#missing > 0 and ("Taking a job gives its outfit (" .. table.concat(missing, ", ") .. "). ") or "") .. "A faction dresses its squires in its colours.", x, yy + 4, w, 26, 0.74, KC.dim)
	if wearing.armour then
		K.bevelBtn(p, x, yy + 34, w, 18, showArmour and ("Hide your " .. wearing.armour.name) or ("Show your " .. wearing.armour.name), "dark", function() showArmour = not showArmour; rebuild(); draw() end, { sc = 0.8 })
	end
end
function BUILD.Origin(p, x, y, w)
	K.para(p, "Where you come from gives you a title. It never gives an edge.", x, y, w, 20, 0.78, KC.dim)
	local list = {}
	for _, o in ipairs(Looks.ORIGIN) do
		local label = o[2]:gsub("^the ", "")
		list[#list + 1] = { o[1], label:sub(1, 1):upper() .. label:sub(2) }
	end
	local yy = chips(p, x, y + 24, w, list, function(id) return look.origin == id end, function(id) set("origin", id) end, 2)
	K.T(p, (first ~= "" and first or "You") .. " " .. Looks.originTitle(look.origin), x, yy + 6, 0.85, KC.gold, { w = w })
end
function BUILD.Preview(p, x, y, w)
	local nm = (first ~= "" and (first .. " " .. last) or "No name yet")
	K.px(p, nm, x, y + 6, 9, KC.gold, { max = w })
	K.T(p, Looks.originTitle(look.origin), x, y + 20, 0.8, KC.txt, { w = w })
	K.para(p, "Turn your character with the arrows. You can change all of this at any time: press C in the castle.", x, y + 34, w, 30, 0.78, KC.dim)
	K.bevelBtn(p, x, y + 72, w, 24, editing and "Save my character" or "Enter the castle", "gold", finish, { sc = 0.95 })
	if editing then K.bevelBtn(p, x, y + 102, w, 20, "Cancel", "dark", close, { sc = 0.85 }) end
end

draw = function()
	if layer then layer:Destroy() end
	layer = K.box(root, 0, 0, 0, 0)
	local UW = K.UW(root)
	K.goldTitle(layer, "Your character", 14, 14, 18, "left", 200)
	if editing then K.bevelBtn(layer, 14, 44 + #STEPS * 24 + 6, 118, 18, "Cancel", "dark", close, { sc = 0.8 }) end
	for i, s in ipairs(STEPS) do
		K.plate(layer, 14, 44 + (i - 1) * 24, 118, 18, i .. ".  " .. s, (i == step) and "ok" or "rest", function() step = i; errorText = ""; draw() end)
	end
	local px, pw = UW - 214, 200
	K.panFrame(layer, px, 14, pw, 300)
	K.px(layer, string.upper(STEPS[step]), px + 10, 26, 9, KC.gold, { max = pw - 20 })
	BUILD[STEPS[step]](layer, px + 10, 40, pw - 20)
	if errorText ~= "" then K.para(layer, errorText, px + 10, 266, pw - 20, 22, 0.76, hex("ffb4a4")) end
	if step > 1 then K.bevelBtn(layer, px, 322, 96, 22, "Back", "dark", function() step -= 1; errorText = ""; draw() end, { sc = 0.85 }) end
	if step < #STEPS then K.bevelBtn(layer, px + pw - 96, 322, 96, 22, "Next", "go", function() step += 1; errorText = ""; draw() end, { sc = 0.85 }) end
	local cx = (132 + px) / 2
	K.bevelBtn(layer, cx - 52, 322, 48, 22, "<", "dark", function() turn -= 0.6 end, { sc = 0.9 })
	K.bevelBtn(layer, cx + 4, 322, 48, 22, ">", "dark", function() turn += 0.6 end, { sc = 0.9 })
end
root:GetAttributeChangedSignal("UW"):Connect(function() draw() end)
draw()
end

-- the first arrival: create the character
for _ = 1, 60 do if lp:GetAttribute("NeedsLook") ~= nil then break end task.wait(0.25) end
if lp:GetAttribute("NeedsLook") == true then session(false, nil) end
-- the character menu (RPHud sets EditCharacter): open again with the saved names, look and outfits
lp:GetAttributeChangedSignal("EditCharacter"):Connect(function()
	if lp:GetAttribute("EditCharacter") ~= true then return end
	lp:SetAttribute("EditCharacter", nil)
	if lp:GetAttribute("Creating") == true then return end
	local ok, r
	for _ = 1, 5 do -- the server takes one request every quarter second
		ok, r = pcall(call.InvokeServer, call, "profile")
		if ok and type(r) == "table" and r.ok then break end
		task.wait(0.3)
	end
	if not ok or type(r) ~= "table" or not r.ok then return end
	if not r.look then session(false, nil) return end
	session(true, r)
end)
