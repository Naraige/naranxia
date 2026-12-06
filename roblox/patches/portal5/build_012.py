#!/usr/bin/env python3
# Patch 012 (the King): the hub's screens fill the window; the HUD's top bar sits at the very top of the window, clear of Roblox's own buttons.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); PN = HERE + '/../../place_next/'
F = {"NaranxiaLobbyUI": "NaranxiaLobbyUI.client.lua", "NaranxiaClient": "NaranxiaClient.client.lua", "NaranxiaKids": "NaranxiaKids.client.lua",
     "NaranxiaHero": "NaranxiaHero.client.lua", "NaranxiaBattleHUD": "NaranxiaBattleHUD.client.lua"}
P = [
{"script": "NaranxiaLobbyUI", "edits": [
 {"old": '''	local pw = math.floor(math.min(UW - 20, 560, math.max(400, UW * 0.8)))
	local ph = math.floor(math.min(UH - 20, UH * 0.84))
	local x0, y0 = math.floor((UW - pw) / 2), math.floor((UH - ph) / 2) - 2
''', "new": '''	-- FULLSCREEN (the King: "pour les differents menu du hub assure toi que le menu soit en plein ecran"): the panel fills the
	-- window, but for the strip of the keys at its foot
	local pw = UW - 8
	local ph = UH - 24
	local x0, y0 = 4, 4
'''},
 {"old": "BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, BorderSizePixel = 0, Text = \"\", AutoButtonColor = false }, holder)\n\tveil.MouseButton1Click:Connect(close)\n",
  "new": "BackgroundColor3 = BLACK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = \"\", AutoButtonColor = false }, holder)\n"},
]},
{"script": "NaranxiaClient", "edits": [
 {"old": 'gui.Name = "NaranxiaHUD"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = false;', "new": 'gui.Name = "NaranxiaHUD"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; -- TOPBAR: the HUD starts at the very top of the window'},
 {"old": '''local kingL = label(top, UDim2.new(0, 36, 0, 0), UDim2.new(0, 150, 1, 0), lp.DisplayName, 19, Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
''', "new": '''local kingL = label(top, UDim2.new(0, 36, 0, 0), UDim2.new(0, 150, 1, 0), lp.DisplayName, 19, Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
do
	-- TOPBAR (the King: "le menu in game du hud en haut soit bien tout en haut, adapte avec les menus roblox"): the bar is the top of
	-- the window; what stands in it keeps clear of Roblox's own buttons, wherever Roblox says they are (GuiService.TopbarInset)
	local GS = game:GetService("GuiService")
	local pad = Instance.new("UIPadding"); pad.Parent = top
	local function fitTop()
		local ok, r = pcall(function() return GS.TopbarInset end)
		local w = gui.AbsoluteSize.X
		if ok and r and w > 0 and r.Width > 200 then
			pad.PaddingLeft = UDim.new(0, math.max(0, r.Min.X))
			pad.PaddingRight = UDim.new(0, math.max(0, w - r.Max.X))
		end
	end
	pcall(function() GS:GetPropertyChangedSignal("TopbarInset"):Connect(fitTop) end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTop)
	fitTop()
end
'''},
]},
{"script": "NaranxiaKids", "edits": [{"old": 'Name = "NaranxiaKids", ResetOnSpawn = false, IgnoreGuiInset = false,', "new": 'Name = "NaranxiaKids", ResetOnSpawn = false, IgnoreGuiInset = true,'}]},
{"script": "NaranxiaHero", "edits": [{"old": 'gui.DisplayOrder = 4; gui.IgnoreGuiInset = false;', "new": 'gui.DisplayOrder = 4; gui.IgnoreGuiInset = true;'}]},
{"script": "NaranxiaBattleHUD", "edits": [{"old": 'gui.Name = "NaranxiaBattleHUD"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = false;', "new": 'gui.Name = "NaranxiaBattleHUD"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true;'}]},
]
for e in P:
    f = PN + F[e["script"]]; t = open(f).read()
    for i, ed in enumerate(e["edits"]):
        c = t.count(ed["old"])
        if c != 1: sys.exit("%s edit %d: %d matches" % (e["script"], i + 1, c))
        t = t.replace(ed["old"], ed["new"])
    open(f, 'w').write(t)
json.dump(P, open(HERE + '/012-fullscreen-hub-top-bar.json', 'w'), indent=1)
print("ok")
