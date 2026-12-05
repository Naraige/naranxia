-- NaranxiaSettings: the game's Settings screen (ui/settings.js drawSettings): three tabs (Game, Display & sound, Controls), its sections and rows in its order,
-- each row changing the real option (NaranxiaPrefs, kept on the server), and the key list with rebinding (click a key, press the new one, Backspace cancels).
-- Rows the port cannot have are left out: Language (English only), Fullscreen (Roblox's own menu / F11), the King speaks aloud (no speech voice in Roblox).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local K = require(RS:WaitForChild("NaranxiaUI"))
local P = require(RS:WaitForChild("NaranxiaPrefs"))
local Cmd = RS:WaitForChild("Naranxia"):WaitForChild("Cmd")
local State = RS:WaitForChild("Naranxia"):WaitForChild("State")

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaSettings"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 80; gui.Enabled = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
local root = K.root(gui)
local holder
local setTab = 1
local rebind = nil
local scrollY = 0

-- ===== what the options change outside the scripts that read them =====
local function applyDisplay()
	-- Graphics: Ultra HD keeps shadows and the glow, Fast drops shadows (game: shadow map size and render scale)
	Lighting.GlobalShadows = P.get("gfx") == 1
	local g = Lighting:FindFirstChild("GameGlow")
	if g then g.Enabled = P.get("glow") and P.get("gfx") == 1 end
end
P.Changed:Connect(function(k) if k == "gfx" or k == "glow" then applyDisplay() end end)
lp:GetAttributeChangedSignal("Title"):Connect(function() task.wait(1) applyDisplay() end)
task.spawn(function() P.ready(5) applyDisplay() end)

local function inGame() return lp:GetAttribute("Title") == false end
local function close()
	gui.Enabled = false
	rebind = nil
	if holder then holder:Destroy() holder = nil end
end

-- a slider row (menu-kit.js kitRow slider): the value in gold on the right, a dark bar with the gold fill and a light knob; click or drag sets it
local function slider(p, x, y, w, h, label, val, set)
	local b, api = K.kitRow(p, x, y, w, h, { label = label, value = tostring(math.round(val * 100)) })
	local sw = math.max(50, math.min(170, w * 0.42))
	local sx = w - 8 - 26 - sw
	local bar = K.R(b, sx, h / 2 - 2, sw, 5, K.hex("0c0d12"))
	local fill = K.R(b, sx, h / 2 - 2, sw * val, 5, K.hex("e9b93c"))
	local knob = K.R(b, sx + sw * val - 3, h / 2 - 6, 6, 13, K.hex("ece6d8"))
	local hit = K.new("TextButton", { Position = K.U2(sx - 6, 0), Size = K.U2(sw + 12, h), BackgroundTransparency = 1, Text = "", ZIndex = 5 }, b)
	local function at(px)
		if not bar.Parent then return end
		local v = math.clamp((px - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
		fill.Size = K.U2(sw * v, 5) knob.Position = K.U2(sx + sw * v - 3, h / 2 - 6)
		if api.chips.value then api.chips.value.Text = tostring(math.round(v * 100)) end
		set(v)
	end
	hit.MouseButton1Down:Connect(function(px) DRAG = at at(px) end)
	return b
end

-- the slider being dragged (one pair of connections for every slider)
UIS.InputChanged:Connect(function(io) if DRAG and io.UserInputType == Enum.UserInputType.MouseMovement then DRAG(io.Position.X) end end)
UIS.InputEnded:Connect(function(io) if io.UserInputType == Enum.UserInputType.MouseButton1 then DRAG = nil end end)
local build
-- a row of chips: opts = { { label, value }, ... } on option k
local function chips(list, x, y, w, label, k, opts, after)
	local cur = P.get(k)
	local o, idx = {}, 1
	for i, q in ipairs(opts) do
		local on = (type(q[2]) == "number" and type(cur) == "number") and math.abs(q[2] - cur) < 0.01 or q[2] == cur
		if on then idx = i end
		o[i] = { q[1], on, function() P.set(k, q[2]) if after then after(q[2]) end build() end }
	end
	K.kitRow(list, x, y, w, 20, { label = label, opts = o, fn = function()
		-- a click on the row steps to the next choice, like the game
		local v = opts[idx % #opts + 1][2]
		P.set(k, v) if after then after(v) end build()
	end })
end
local ONOFF = { { "On", true }, { "Off", false } }

-- the fixed keys and mouse moves of the port (settings.js QOLKEYS: only those the port has)
local QOLKEYS = {
	{ "Add to or take from the selection", "Shift + click" }, { "Add the box to the selection", "Shift + drag" }, { "Back to the castle", "Home" },
	{ "Camera to the selection", "End" }, { "The attacks one after another", "Tab" }, { "Every soldier", "Ctrl + A" }, { "Every health bar", "Hold Alt" },
	{ "Turn the building being placed", "Shift + wheel" }, { "Turn the camera", "Ctrl + wheel" }, { "Tilt the camera", "Alt + wheel" },
	{ "Camera twice as fast", "Shift" }, { "Train five", "Shift + click" }, { "Quicksave", "Ctrl + S" },
	{ "Back (the game's Esc: Roblox keeps Esc for its menu)", "Backspace" }, { "Demolish the selected building", "Delete" }, { "Next / previous tab", "PgDn / PgUp" },
	{ "Stances of the selected soldiers", "1 2 3 4" }, { "Zoom", "Wheel, + and -" },
}

function build()
	if holder then holder:Destroy() end
	local UW, UH = K.UW(root), 360
	holder = K.box(root, 0, 0, UW, UH)
	local tabs = {}
	for i, t in ipairs({ "Game", "Display & sound", "Controls" }) do tabs[i] = { t, function() if setTab ~= i then setTab = i rebind = nil scrollY = 0 build() end end } end
	local b = K.screen(holder, UW, UH, { title = "Settings", close = close, fh = 20, maxW = setTab == 3 and 620 or 500, tabs = tabs, tab = setTab })
	local y0 = b.y + 1
	if setTab == 3 then
		-- the rebinding line and Reset keys
		local rw = math.min(110, b.w * 0.34)
		K.T(holder, "Click a key, then press the new one  (Backspace cancels)", b.x + 1, y0 + 5, 0.74, K.hex("d9b27a"), { w = b.w - rw - 8, fit = true })
		K.bevelBtn(holder, b.x + b.w - rw, y0, rw, 18, "Reset keys", "dark", function() P.resetKeys() rebind = nil build() end, { sc = 0.85 })
		y0 += 25
	end
	local list = K.new("ScrollingFrame", { Position = K.U2(b.x, y0), Size = K.U2(b.w + 6, b.y + b.h - y0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		ScrollBarImageColor3 = K.KC.goldD, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, holder)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function() scrollY = list.CanvasPosition.Y end)
	local y = 0
	local function sec(t) if y > 0 then y += 5 end K.section(list, 0, y, b.w, t) y += 14 end
	local function row(label, k, opts, after) chips(list, 0, y, b.w, label, k, opts, after) y += 23 end
	local W = b.w
	if setTab == 1 then
		sec("General")
		row("Quests", "quests", ONOFF, function(v) if inGame() then Cmd:FireServer("quests", v) end end)
		row("Pause when away", "ap", ONOFF)
		row("Autosave", "as", ONOFF)
		row("Autosave every", "asi", { { "1 min", 1 }, { "3 min", 3 }, { "5 min", 5 }, { "10 min", 10 } })
		row("Studio intro", "qi", { { "First launch only", true }, { "Every launch", false } })
		sec("Solo")
		row("Peaceful: no waves (next solo game)", "pz", ONOFF)
		row("Gentle difficulty after heavy losses (solo)", "adp", ONOFF)
		row("Daily challenge: one special rule a day (next solo game)", "dly", ONOFF)
		sec("Camera")
		row("Camera speed", "csp", { { "Slow", 0.6 }, { "Normal", 1 }, { "Fast", 1.6 } })
		row("Edge scrolling", "es", ONOFF)
		row("Invert wheel zoom", "iz", ONOFF)
		row("Show the boss when it comes", "bcam", ONOFF)
		sec("The King")
		row("King's panel", "kpan", { { "Full", 0 }, { "Compact", 1 }, { "Skills only", 2 } })
		sec("Interface")
		row("Health bars", "hba", { { "When hurt", false }, { "Always", true } })
		row("Reminders (idle peasants, population, wave)", "rmd", ONOFF)
		row("Tooltips over units, buildings and resources", "utp", ONOFF)
		row("Show where selected units go", "dst", ONOFF)
		row("Arrows towards zombies out of sight", "osm", ONOFF)
		row("Show a tower's reach under the pointer", "hrg", ONOFF)
		row("Messages stay", "msgk", { { "Short", 0.6 }, { "Normal", 1 }, { "Long", 1.8 } })
		row("Show FPS", "fps", ONOFF)
		row("Show the clock", "clk", ONOFF)
		sec("Accessibility")
		row("Reduce motion", "rm", ONOFF)
		sec("Help")
		K.kitRow(list, 0, y, W, 20, { label = "Report a bug [F8]", fn = function() close() lp:SetAttribute("OpenBug", true) end })
		y += 23
	elseif setTab == 2 then
		sec("Sound")
		slider(list, 0, y, W, 20, "Music", P.get("vM"), function(v) P.set("vM", v) end) y += 23
		slider(list, 0, y, W, 20, "Sound effects", P.get("vS"), function(v) P.set("vS", v) if _G.NxSnd then _G.NxSnd("tick") end end) y += 23
		row("Mute when the game is hidden", "mbg", ONOFF)
		row("Sounds when the pointer passes over buttons", "hvs", ONOFF)
		sec("Display")
		row("Graphics", "gfx", { { "Ultra HD", 1 }, { "Fast", 0 } })
		row("Interface size", "ui", { { "Small", 0.8 }, { "Normal", 1 }, { "Large", 1.25 }, { "Huge", 1.6 } })
		row("Glow of fire and light", "glow", ONOFF)
		row("Colour-blind mode", "cb", ONOFF)
	else
		-- the key list in up to three columns (settings.js: cols = floor(w / 170))
		sec("Keyboard")
		local cols = math.max(1, math.min(3, math.floor(W / 170)))
		local cw = (W - (cols - 1) * 5) / cols
		for i = 1, #P.KORD, cols do
			for c = 0, cols - 1 do
				local a = P.KORD[i + c]
				if a then
					local on = rebind == a
					local t = on and "..." or P.disp(a)
					local rb = K.kitRow(list, c * (cw + 5), y, cw, 18, { label = P.ACTL[a], sc = 0.8, on = on, fn = function() rebind = a build() end })
					local kw = math.max(14, #t * 5 + 8)
					K.keyChip(rb, cw - 8 - kw + 3, (18 - 13) / 2, t)
				end
			end
			y += 21
		end
		sec("Mouse and fixed keys")
		for _, q in ipairs(QOLKEYS) do K.kitRow(list, 0, y, W, 20, { label = q[1], value = q[2] }) y += 23 end
	end
	task.defer(function() if list.Parent then list.CanvasPosition = Vector2.new(0, scrollY) end end)
	K.footer(holder, UW, UH, { { "Bksp", "Back" }, { "Click", "Select" } })
end

local function open(tab)
	if tab then setTab = tab end
	scrollY = 0
	gui.Enabled = true
	build()
end
root:GetAttributeChangedSignal("UW"):Connect(function() if gui.Enabled then build() end end)
lp:SetAttribute("OpenSettings", false)
lp:GetAttributeChangedSignal("OpenSettings"):Connect(function() if lp:GetAttribute("OpenSettings") then lp:SetAttribute("OpenSettings", false) open() end end)
-- the keys: rebinding first, then Backspace (the game's Esc) closes
UIS.InputBegan:Connect(function(io, gpe)
	if io.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if gui.Enabled and rebind then
		if io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape then rebind = nil task.defer(build) return end
		local k = P.keyOf(io)
		if k then P.bind(rebind, k) rebind = nil build() end
		return
	end
	if gpe or P.typing() then return end
	-- deferred, so the game's Backspace handler still sees the screen open this frame and does not open the game menu
	if gui.Enabled and (io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape) then task.defer(close) end
end)
-- the quests option follows the game when quests are switched from the quest log
State:GetAttributeChangedSignal("QuestsOn"):Connect(function() local v = State:GetAttribute("QuestsOn") if type(v) == "boolean" and v ~= P.get("quests") then P.set("quests", v) end end)
-- a game that starts with quests off in the settings tells the server
lp:GetAttributeChangedSignal("Title"):Connect(function() if lp:GetAttribute("Title") == false and not P.get("quests") then Cmd:FireServer("quests", false) end end)
