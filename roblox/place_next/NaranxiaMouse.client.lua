-- NaranxiaMouse (the King: "on devrait pas voir la souris des le debut et on devrait cacher les fenetres/boutons du default roblox").
-- 1. Roblox's own windows and buttons are put away: the chat, the players' list, the backpack, the emotes, the top bar's icons.
--    (Roblox's own menu button and the Escape menu cannot be removed by a game.)
-- 2. No pointer while he plays: with a hero on the ground (the lobby, the battle) and no panel open, the pointer is held in the middle
--    of the screen and hidden, and the mouse turns the view (NaranxiaKing and NaranxiaDragon read the player attribute MouseLook).
--    The pointer comes back by itself on the title, an altar's screen, the results, the settings, the guide, the menu, the map, a text
--    box and Roblox's menu; Tab brings it out and puts it away (the top bar's buttons, the class card's arrows), and so does a click
--    on the world.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunS = game:GetService("RunService")
local SG = game:GetService("StarterGui")
local GS = game:GetService("GuiService")
local lp = Players.LocalPlayer
local pg = lp:WaitForChild("PlayerGui")

task.spawn(function()
	local a, b = false, false
	for _ = 1, 120 do
		if not a then a = pcall(function() SG:SetCoreGuiEnabled(Enum.CoreGuiType.All, false) end) end
		if not b then b = pcall(function() SG:SetCore("TopbarEnabled", false) end) end
		if a and b then break end
		task.wait(0.25)
	end
	pcall(function() SG:SetCore("ResetButtonCallback", false) end)
end)

local PANELS = { "NaranxiaGameMenu", "NaranxiaSettings", "NaranxiaGuide", "NaranxiaQuestLog", "NaranxiaWorldMap" }
local free = false -- Tab: the pointer is asked for
local function playing()
	if lp:GetAttribute("Title") ~= false then return false end
	if (lp:GetAttribute("HeroId") or 0) == 0 then return false end
	if lp:GetAttribute("HeroMenu") or lp:GetAttribute("ResultsShown") or lp:GetAttribute("BugOpen") or lp:GetAttribute("WorldMap") then return false end
	if UIS:GetFocusedTextBox() or GS.MenuIsOpen then return false end
	for i = 1, #PANELS do
		local g = pg:FindFirstChild(PANELS[i])
		if g and g.Enabled then return false end
	end
	return true
end
UIS.InputBegan:Connect(function(io, gpe)
	if io.KeyCode == Enum.KeyCode.Tab then
		if not UIS:GetFocusedTextBox() and playing() then free = not free end
	elseif io.UserInputType == Enum.UserInputType.MouseButton1 and not gpe and free then
		free = false
	end
end)
RunS.RenderStepped:Connect(function()
	local can = UIS.MouseEnabled and playing()
	if not can then free = false end
	local look = can and not free
	if lp:GetAttribute("MouseLook") ~= look then lp:SetAttribute("MouseLook", look) end
	local mb = look and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
	if UIS.MouseBehavior ~= mb then UIS.MouseBehavior = mb end
	if UIS.MouseIconEnabled ~= (not look) then UIS.MouseIconEnabled = not look end
end)
