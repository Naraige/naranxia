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
-- the game menu (title-menu.js drawGameMenu): kitScreen template over the game (veil .88), max width 420, rows of 22, sections, key-hint footer
local K = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUI"))
local root = K.root(gui)
local rows, sel = {}, 1
local holder
local ring -- the keyboard focus ring (drawing.js focusRing: dark keyline, amber ring)
local function hide() gui.Enabled = false end
local function show() sel = 1 gui.Enabled = true SHOWNT = os.clock() end
local function setSound(on)
	local SS = game:GetService("SoundService")
	SS:SetAttribute("Muted", not on)
	for _, g in ipairs(SS:GetChildren()) do if g:IsA("SoundGroup") then g.Volume = on and 1 or 0 end end
	for _, so in ipairs(workspace:GetDescendants()) do if so:IsA("Sound") then if not so:GetAttribute("BaseVol") then so:SetAttribute("BaseVol", so.Volume) end so.Volume = on and so:GetAttribute("BaseVol") or 0 end end
	for _, so in ipairs(SS:GetDescendants()) do if so:IsA("Sound") then if not so:GetAttribute("BaseVol") then so:SetAttribute("BaseVol", so.Volume) end so.Volume = on and so:GetAttribute("BaseVol") or 0 end end
end
local function quit()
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
end
local function build()
	if holder then holder:Destroy() end
	local UW, UH = K.UW(root), 360
	holder = K.box(root, 0, 0, UW, UH)
	table.clear(rows)
	local b = K.screen(holder, UW, UH, { title = "Game Menu", close = hide, fh = 20, maxW = 420, veil = Color3.fromRGB(9, 10, 15), veilA = 0.88, ver = "v109" })
	local y = b.y + 1
	local first = true
	local function section(t)
		if not first then y += 5 end
		first = false
		K.section(holder, b.x, y, b.w, t)
		y += 14
	end
	local function row(o)
		local btn, api = K.kitRow(holder, b.x, y, b.w, 22, o)
		table.insert(rows, { b = btn, fn = o.fn, api = api, y = y })
		local idx = #rows
		btn.MouseEnter:Connect(function() sel = idx end)
		y += 25
		return api
	end
	section("Game")
	row({ label = "Back to Game", fn = hide })
	local saveApi
	saveApi = row({ label = "Save / Load", fn = function()
		saveApi.label.Text = "Saving..."
		Cmd:FireServer("save")
		task.delay(1.5, function() if saveApi.label.Parent then saveApi.label.Text = "Save / Load" end end)
	end })
	row({ label = "Options", fn = function() hide() lp:SetAttribute("OpenSettings", true) end })
	row({ label = "Guide", fn = function() hide() lp:SetAttribute("OpenGuide", true) end })
	section("Sound")
	local muted = game:GetService("SoundService"):GetAttribute("Muted") == true
	local sApi
	sApi = row({ label = "Sound", opts = { { "On", not muted, function() setSound(true) sApi.choose(1) end }, { "Off", muted, function() setSound(false) sApi.choose(2) end } },
		fn = function() local on = game:GetService("SoundService"):GetAttribute("Muted") == true setSound(on) sApi.choose(on and 1 or 2) end })
	section("Session")
	row({ label = "Quit to title", danger = true, fn = quit })
	-- the key-hint footer (the game's Esc is Roblox's own menu key: the game menu opens and closes with M)
	K.footer(holder, UW, UH, { { "^v", "Move" }, { "Enter", "Select" }, { "Bksp", "Back to Game" } })
	ring = K.new("Frame", { BackgroundTransparency = 1, Size = K.U2(b.w + 1, 23), Position = K.U2(b.x - 0.5, b.y + 0.5), ZIndex = 5 }, holder)
	K.new("UICorner", { CornerRadius = UDim.new(0, 8) }, ring)
	K.new("UIStroke", { Color = K.hex("ffd86b"), Thickness = 3.6 }, ring)
end
build()
root:GetAttributeChangedSignal("UW"):Connect(build)
game:GetService("SoundService"):GetAttributeChangedSignal("Muted"):Connect(function() if gui.Enabled then build() end end)
game:GetService("RunService").RenderStepped:Connect(function()
	if not gui.Enabled or not ring then return end
	local r = rows[sel]
	if r then ring.Position = K.U2((r.b.Position.X.Offset / K.Z) - 0.5, r.y - 0.5) end
end)
UIS.InputBegan:Connect(function(io, gp)
	if gp then return end
	-- Backspace (the game's Esc; Roblox keeps Esc for its own menu) closes the menu; it opens from the top bar's menu button and from Backspace
	-- in game (NaranxiaClient). M is the world map, as in the game. Closing is deferred so the same press does not open it again.
	if (io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape) and gui.Enabled then
		if os.clock() - (SHOWNT or 0) > 0.15 then task.defer(hide) end
	elseif gui.Enabled then
		if io.KeyCode == Enum.KeyCode.Up then sel = (sel - 2) % #rows + 1
		elseif io.KeyCode == Enum.KeyCode.Down then sel = sel % #rows + 1
		elseif io.KeyCode == Enum.KeyCode.Return then local r = rows[sel] if r and r.fn then r.fn() end end
	end
end)
-- the game over's Title Screen button
lp:GetAttributeChangedSignal("QuitTitle"):Connect(function() if lp:GetAttribute("QuitTitle") then lp:SetAttribute("QuitTitle", false) quit() end end)
lp:GetAttributeChangedSignal("OpenGameMenu"):Connect(function()
	if lp:GetAttribute("OpenGameMenu") then lp:SetAttribute("OpenGameMenu", false) build() show() end
end)
