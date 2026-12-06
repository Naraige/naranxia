-- NaranxiaGameMenu: the game menu (ui/title-menu.js game menu): back, settings, guide, sound, back to the lobby, quit to title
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
	-- hd-quality4: one mute state for the whole game: SoundService's attribute Muted (the title, the top bar) and the player's attribute
	-- Sound (NaranxiaSound reads it for every sound and for the music). The old loop over the Sound objects was undone by the next sound.
	game:GetService("SoundService"):SetAttribute("Muted", not on)
	lp:SetAttribute("Sound", on)
end
local function quit()
	hide()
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
	local b = K.screen(holder, UW, UH, { title = "Game menu", close = hide, fh = 20, maxW = 420, veil = Color3.fromRGB(9, 10, 15), veilA = 0.88, ver = "v109" })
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
	row({ label = "Back to the game", fn = hide })
	row({ label = "Settings", fn = function() hide() lp:SetAttribute("OpenSettings", true) end })
	row({ label = "Guide", fn = function() hide() lp:SetAttribute("OpenGuide", true) end })
	section("Sound")
	local muted = game:GetService("SoundService"):GetAttribute("Muted") == true
	local sApi
	sApi = row({ label = "Sound", opts = { { "On", not muted, function() setSound(true) sApi.choose(1) end }, { "Off", muted, function() setSound(false) sApi.choose(2) end } },
		fn = function() local on = game:GetService("SoundService"):GetAttribute("Muted") == true setSound(on) sApi.choose(on and 1 or 2) end })
	section("Session")
	-- hd-quality4: out of the battle without leaving the game: the hero goes back to the lobby (the title's own two steps, "hleave" then
	-- "play": the server takes his hero out of the battle, then gives him one in the lobby)
	if lp:GetAttribute("InGame") == true then
		row({ label = "Back to the lobby", fn = function() hide() Cmd:FireServer("hleave") Cmd:FireServer("play") end })
	end
	row({ label = "Quit to title", danger = true, fn = quit })
	-- the key-hint footer (the game's Esc is Roblox's own menu key: the game menu opens and closes with M)
	K.footer(holder, UW, UH, { { "^v", "Move" }, { "Enter", "Select" }, { "Bksp", "Back to the game" } })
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
