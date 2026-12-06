#!/usr/bin/env python3
# hd-quality4: the title, the game menu, the settings and the guide under the stand-in API of hd-revamp2-client/test/mock.lua (plain Lua, lupa):
# each script runs to its end, every screen of the title is opened, every row and button is clicked. Catches runtime errors in the
# rewritten screens (nil names, bad concatenations); it does not see pixels.
import re, sys, os, lupa
H = os.path.dirname(os.path.abspath(__file__)) + '/'
A = H + '../applied/'
R2 = H + '../../hd-revamp2-client/test/'
def luau(src):
    src = re.sub(r'\b([A-Za-z_]\w*)\s*([+\-])=\s*(\d+)\b(?=\s|$)', r'\1 = \1 \2 \3', src, flags=re.M)  # y += 14 end -> y = y + 14 end
    def f(m):
        rest = m.group(3)
        if re.search(r'\b(end|if|local|return|then|else|elseif|for|while)\b|[^=<>~]=[^=]|\)\s+[A-Za-z_]', rest):
            return '%s = %s %s %s' % (m.group(1), m.group(1), m.group(2), rest)
        return '%s = %s %s (%s)' % (m.group(1), m.group(1), m.group(2), rest)
    return re.sub(r'([A-Za-z_][\w\.]*(?:\[[^\]\n]*\])?)\s*([+\-*/])=\s*([^\n]*)', f, src)
rd = lambda n: open(A + n).read()
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
G = lua.globals()
G.SRC = lua.table(kit=luau(rd('NaranxiaUI.module.lua')), classes=rd('NaranxiaClasses.module.lua'), catalog=rd('NaranxiaCatalog.module.lua'), prefs=luau(rd('NaranxiaPrefs.module.lua')),
                  title=luau(rd('NaranxiaTitle.client.lua')), menu=luau(rd('NaranxiaGameMenu.client.lua')), settings=luau(rd('NaranxiaSettings.client.lua')), guide=luau(rd('NaranxiaGuide.client.lua')),
                  mock=open(R2 + 'mock.lua').read())
out = lua.execute(r'''
local function run(name, src) local f, e = load(src, "=" .. name) if not f then error(e, 0) end return f() end
SCREEN, HEROPOS, NOW, SENT, JSONS = { 1280, 720 }, { 2400, 300, 20 }, 1000, {}, {}
run("mock", SRC.mock)
-- what the mock lacks for these four scripts
local sig0 = { Connect = function() return { Disconnect = function() end } end }
game:GetService("RunService")._props.Heartbeat = sig0
local IM = getmetatable(game)
IM.Create = function() return { Play = function() end } end
IM.GetBoundingBox = function() return {}, Vector3.new(4, 8, 4) end
IM.PivotTo = function() end
IM.MouseButton1Down = sig0
IM.FocusLost = sig0
IM.WindowFocused = sig0
IM.WindowFocusReleased = sig0
IM.Fire = function() end
IM.CaptureFocus = function() end
CFrame.lookAt = function() return {} end
CFrame.Angles = function() return {} end
TweenInfo = { new = function() return {} end }
game:GetService("StarterPlayer")._props.StarterPlayerScripts = INST("Folder", "StarterPlayerScripts")
game:GetService("Players").LocalPlayer._props.DisplayName = "Tester"
IM.GetPlayers = function() return { game:GetService("Players").LocalPlayer } end
local log = {}
local RS = game:GetService("ReplicatedStorage")
local lp = game:GetService("Players").LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
INST("RemoteEvent", "Cmd").Parent = NX
INST("RemoteEvent", "Fx").Parent = NX
MODULES.Config = {}
INST("ModuleScript", "Config").Parent = NX
MODULES.NaranxiaClasses = run("classes", SRC.classes)
MODULES.NaranxiaCatalog = run("catalog", SRC.catalog)
MODULES.NaranxiaUI = run("kit", SRC.kit)
MODULES.NaranxiaUI.logo = function() end -- (the logo is drawn into an EditableImage: not part of this check)
local sig = { Connect = function() return { Disconnect = function() end } end }
MODULES.NaranxiaLang = { name = function() return "English" end, flag = function() return "gb" end, Changed = sig, fill = function(a) return a end, src = function(o) return o.Text end }
for _, n in ipairs({ "NaranxiaClasses", "NaranxiaCatalog", "NaranxiaUI", "NaranxiaLang", "NaranxiaPrefs" }) do INST("ModuleScript", n).Parent = RS end
BindableEvent = nil
MODULES.NaranxiaPrefs = run("prefs", SRC.prefs)
local P = MODULES.NaranxiaPrefs
P.Changed = P.Changed or sig
assert(#P.KORD == 8, "the key list")
for _, a in ipairs(P.KORD) do assert(type(P.ACTL[a]) == "string" and P.KDEF[a], "action " .. a) assert(#P.combos(P.key(a)) >= 0) end
JSONS.p1 = { class = "archer", coins = 300, acc = 7, best = { wave = 6, kills = 240 }, classes = { archer = { xp = 400, nodes = {} }, knight = { xp = 80 } }, pass = { xp = 330 } }
JSONS.p0 = {}
local function clickAll()
	local n = 0
	local list = {}
	for i, f in ipairs(FIRED.MouseButton1Click) do list[i] = f end
	FIRED.MouseButton1Click = {}
	for _, f in ipairs(list) do f() FLUSH() n = n + 1 end
	return n
end
local function texts(g)
	local t = {}
	for _, d in ipairs(g:GetDescendants()) do local s = d._props.Text if type(s) == "string" and s ~= "" then t[#t + 1] = s end end
	return t
end
local BAD = { "peasant", "co%-op", "your kingdom", "three%.js", "peerjs", "electron", "build a", "train ", "autosave", "quest", "options", "gamepass", "video guide", " stand " }
local function clean(g, what)
	local n = 0
	for _, s in ipairs(texts(g)) do
		n = n + 1
		local l = " " .. string.lower(s) .. " "
		for _, b in ipairs(BAD) do assert(not string.find(l, b), what .. ": old word in \"" .. s .. "\"") end
	end
	return n
end
-- ----- the title -----
State:SetAttribute("Session", "idle") State:SetAttribute("Wave", 0)
for _, prof in ipairs({ "none", "p0", "p1" }) do
	lp:SetAttribute("Profile", prof ~= "none" and prof or nil)
	lp:SetAttribute("Ach", prof == "p1" and "w1,k1,house" or nil)
	FIRED.MouseButton1Click = {}
	if prof == "none" then task.spawn(function() run("title", SRC.title) end) else
		local s = lp.PlayerGui:FindFirstChild("NaranxiaTitle"):FindFirstChild("UIRoot")._sig["A:UW"] if s then s:Fire() end
	end
	FLUSH()
	local tg = lp.PlayerGui:FindFirstChild("NaranxiaTitle")
	assert(tg, "no title gui")
	-- every button of the title: each opens its screen (or toggles); the words of each screen are read
	local list = {}
	for i, f in ipairs(FIRED.MouseButton1Click) do list[i] = f end
	local n, words = 0, 0
	for _, f in ipairs(list) do
		if lp:GetAttribute("Title") == true then
			f() FLUSH() n = n + 1
			words = words + clean(tg, "title (" .. prof .. ")")
		end
	end
	log[#log + 1] = "title, profile " .. prof .. ": " .. n .. " buttons clicked, " .. words .. " texts read, no old word"
	lp:SetAttribute("Title", true)
end
-- the title closes itself when the server has the hero (a ScreenGui is Enabled by default: the mock has no defaults)
lp.PlayerGui:FindFirstChild("NaranxiaTitle")._props.Enabled = true
lp:SetAttribute("Title", true)
lp:SetAttribute("HeroId", 0) lp:SetAttribute("InGame", false)
local t0 = os.clock
local CLK = os.clock()
os.clock = function() return CLK end
SENT = {}
TICK() FLUSH()
assert(lp:GetAttribute("Title") == true, "the title closed with no hero")
CLK = CLK + 5
lp:SetAttribute("HeroId", 7) lp:SetAttribute("InGame", true)
for _ = 1, 4 do TICK() FLUSH() end
log[#log + 1] = "title over a hero in the battle: Title = " .. tostring(lp:GetAttribute("Title")) .. ", sent: " .. table.concat(SENT, " | ")
assert(lp:GetAttribute("Title") == false, "the title stayed over a running battle")
os.clock = t0
-- ----- game menu, settings, guide -----
FIRED.MouseButton1Click = {}
run("menu", SRC.menu)
lp:SetAttribute("InGame", true)
lp:SetAttribute("OpenGameMenu", true) FLUSH()
local mg = lp.PlayerGui:FindFirstChild("NaranxiaGameMenu")
local seenLobby = false
for _, s in ipairs(texts(mg)) do if s == "Back to the lobby" then seenLobby = true end end
assert(seenLobby, "no Back to the lobby in a battle")
clean(mg, "game menu")
SENT = {}
local n = clickAll()
local sent = table.concat(SENT, " | ")
assert(string.find(sent, "hleave | play", 1, true), "Back to the lobby did not send hleave then play: " .. sent)
assert(game:GetService("SoundService"):GetAttribute("Muted") ~= nil and lp:GetAttribute("Sound") ~= nil, "the Sound row does not write the mute state")
lp:SetAttribute("InGame", false) lp:SetAttribute("OpenGameMenu", true) FLUSH()
for _, s in ipairs(texts(mg)) do assert(s ~= "Back to the lobby", "Back to the lobby shown in the lobby") end
log[#log + 1] = "game menu: " .. n .. " rows clicked; Back to the lobby sends hleave then play, only in the battle"
FIRED.MouseButton1Click = {}
run("settings", SRC.settings)
local sg = lp.PlayerGui:FindFirstChild("NaranxiaSettings")
local total = 0
for tab = 1, 3 do
	FIRED.MouseButton1Click = {} -- only the rows of this build (each click draws the screen again)
	lp:SetAttribute("OpenSettings", true) FLUSH()
	total = total + clean(sg, "settings")
	local list = {}
	for i, f in ipairs(FIRED.MouseButton1Click) do list[i] = f end
	FIRED.MouseButton1Click = {}
	for _, f in ipairs(list) do f() FLUSH() end
	total = total + clean(sg, "settings")
end
log[#log + 1] = "settings: every row and tab clicked, " .. total .. " texts read, no old word"
FIRED.MouseButton1Click = {}
run("guide", SRC.guide)
lp:SetAttribute("OpenGuide", true) FLUSH()
local gg = lp.PlayerGui:FindFirstChild("NaranxiaGuide")
local gn = clean(gg, "guide")
clickAll()
for _, f in ipairs(FIRED.RenderStepped) do for _ = 1, 40 do f(0.5) end end
gn = gn + clean(gg, "guide")
log[#log + 1] = "guide: chapters clicked and played, " .. gn .. " texts read, no old word"
return table.concat(log, "\n")
''')
print(out)
print('WARNED' if G.WARNED else 'no warning')
sys.exit(1 if G.WARNED else 0)
