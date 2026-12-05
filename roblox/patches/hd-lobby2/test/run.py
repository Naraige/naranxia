#!/usr/bin/env python3
# hd-lobby2 checks under plain Lua (lupa) with the stand-in API of hd-revamp2-client/test/mock.lua, on the applied scripts:
# 1. NaranxiaIconSet: every icon is 256 letters of the palette, its runs cover it exactly, and there is one for every class, ability key,
#    stat key, wheel node, station and thing the scripts ask for (dynamic: every id passed to has / draw / label / set is recorded)
# 2. NaranxiaLobbyUI with the set: markers over the four altars, E opens only at an altar, keys 1-4 do nothing, a walk key / Backspace /
#    the veil close, a far click says "Walk here!", every screen drawn at four window sizes with five profiles and all handlers fired
# 3. NaranxiaKids, NaranxiaHero, NaranxiaBattleHUD with the set: lobby, battle, abilities lit and dark
import re, sys, os, lupa
H = os.path.dirname(os.path.abspath(__file__)) + '/'
A = H + '../applied/'
R2 = H + '../../hd-revamp2-client/test/'
def luau(src):
    def f(m):
        rest = m.group(3)
        if re.search(r'\b(end|if|local|return|then|else|elseif|for|while)\b|[^=<>~]=[^=]|\)\s+[A-Za-z_]', rest):
            return '%s = %s %s %s' % (m.group(1), m.group(1), m.group(2), rest)
        return '%s = %s %s (%s)' % (m.group(1), m.group(1), m.group(2), rest)
    return re.sub(r'([A-Za-z_][\w\.]*(?:\[[^\]\n]*\])?)\s*([+\-*/])=\s*([^\n]*)', f, src)
rd = lambda n: open(A + n).read()
lobby = rd('NaranxiaLobbyUI.client.lua').replace('local at -- the stand', '_G.TEST = { open = open, close = close, V = V, findStands = findStands, MARK = MARK, near = function() return NEAR end }\nlocal at -- the stand')
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
G = lua.globals()
G.SRC = lua.table(kit=luau(rd('NaranxiaUI.module.lua')), classes=rd('NaranxiaClasses.module.lua'), icons=rd('NaranxiaIconSet.module.lua'), lobby=luau(lobby),
                  kids=luau(rd('NaranxiaKids.client.lua')), hero=luau(rd('NaranxiaHero.client.lua')), battle=luau(rd('NaranxiaBattleHUD.client.lua')), mock=open(R2 + 'mock.lua').read())
out = lua.execute(r'''
local function run(name, src) local f, e = load(src, "=" .. name) if not f then error(e, 0) end return f() end
SCREEN, HEROPOS, NOW, SENT, JSONS = { 1280, 720 }, { 2400, 300, 20 }, 1000, {}, {}
run("mock", SRC.mock)
local log = {}
local RS = game:GetService("ReplicatedStorage")
local C = run("classes", SRC.classes)
local ICS = run("icons", SRC.icons)
-- ---------- 1. the set ----------
local n = 0
for id, s in pairs(ICS.ICONS) do
	n = n + 1
	assert(#s == 256, id .. ": " .. #s .. " letters")
	local filled, cols = 0, {}
	for i = 1, 256 do local ch = s:sub(i, i) if ch ~= "." then filled = filled + 1 assert(ICS.PAL[ch], id .. ": letter " .. ch) cols[ch] = true end end
	local nc = 0 for _ in pairs(cols) do nc = nc + 1 end
	assert(nc >= 2 and nc <= 9, id .. ": " .. nc .. " colours")
	assert(cols.k, id .. ": no outline")
	local cover = 0
	for _, r in ipairs(ICS.runs(id)) do cover = cover + r[3] assert(r[1] + r[3] <= 16 and r[2] <= 15) end
	assert(cover == filled, id .. ": runs cover " .. cover .. " of " .. filled)
end
for a, t in pairs(ICS.ALIAS) do assert(ICS.ICONS[t], "alias " .. a) n = n + 1 end
local need = { "armoury", "wheel", "wardrobe", "pass", "coin", "heart", "skull", "castle", "lock", "star", "arrow", "clock", "sword", "zombie", "plus" }
for _, id in ipairs(C.ORDER) do need[#need + 1] = id end
local na, ns, nn = 0, 0, 0
for k in pairs(C.ABILITIES) do need[#need + 1] = k na = na + 1 end
for k in pairs(C.STATS) do need[#need + 1] = k ns = ns + 1 end
for _, id in ipairs(C.ORDER) do for _, nid in ipairs(C.CLASSES[id].order) do need[#need + 1] = C.CLASSES[id].nodes[nid].effect.key nn = nn + 1 end end
for _, id in ipairs(need) do assert(ICS.has(id), "no icon for " .. tostring(id)) end
log[#log + 1] = string.format("icon set: %d icons; %d classes, %d abilities, %d stats, %d wheel nodes all have one", n, #C.ORDER, na, ns, nn)
-- every id the scripts ask for is recorded
local ASKED, MISSING = {}, {}
local has0, draw0 = ICS.has, ICS.draw
ICS.has = function(id) local ok = has0(id) if not ok then MISSING[tostring(id)] = true end return ok end
ICS.draw = function(p, id, o) ASKED[tostring(id)] = (ASKED[tostring(id)] or 0) + 1 local h = draw0(p, id, o) if not h then MISSING[tostring(id)] = true end return h end
ICS.label = function(p, id, pos, size) return ICS.draw(p, id, { pos = pos, size = size }) end
local set0 = ICS.set
ICS.set = function(h, id) ASKED[tostring(id)] = (ASKED[tostring(id)] or 0) + 1 return set0(h, id) end
-- ---------- 2. the lobby's screens ----------
MODULES.NaranxiaIcons = { label = function(p, n) local o = INST("ImageLabel") o.Parent = p return o end, set = function() end }
MODULES.NaranxiaClasses = C
MODULES.NaranxiaUI = run("kit", SRC.kit)
MODULES.NaranxiaIconSet = ICS
INST("ModuleScript", "NaranxiaIconSet").Parent = RS
local PREF = { kh = "" }
MODULES.NaranxiaPrefs = { get = function(k) return PREF[k] end, set = function(k, v) PREF[k] = v end, ready = function() return true end,
	key = function(a) return a end, combos = function(a) return { { a == "up" and Enum.KeyCode.Z or nil } } end }
INST("ModuleScript", "NaranxiaPrefs").Parent = RS
local lp = game:GetService("Players").LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
INST("RemoteEvent", "Cmd").Parent = NX
local Fx = INST("RemoteEvent", "Fx") Fx.Parent = NX
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
local hero = INST("Model", "hero") hero:SetAttribute("Id", 7) hero:SetAttribute("HP", 300) hero:SetAttribute("MaxHP", 325) hero.Parent = Units
-- the lobby as NaranxiaLobby builds it: a sign part and a hit box per altar
local L = INST("Model", "NaranxiaLobby") L.Parent = workspace
local HITBOX = {}
for i, d in ipairs({ { "Armoury", "armoury", -1, -14 }, { "Skill wheel", "wheel", 1, -14 }, { "Wardrobe", "wardrobe", -1, 16 }, { "Pass", "pass", 1, 16 } }) do
	local part = INST("Part", "Stand_" .. d[2]) part.Parent = L part._props.Position = Vector3.new(2400 + d[3] * 50, 313.5, d[4])
	local g = INST("BillboardGui") g.Parent = part
	local t1 = INST("TextLabel") t1.Text = d[1] t1.Position = UDim2.new(0, 0, 0, 0) t1.Parent = g
	local t2 = INST("TextLabel") t2.Text = "" t2.Position = UDim2.new(0, 0, 0.6, 0) t2.Parent = g
	local hb = INST("Part", "AltarHit") hb:SetAttribute("Altar", d[2]) hb.Parent = L
	HITBOX[d[2]] = hb
end
local CAT = { SLOTS = { "helmet", "cape", "weapon", "banner", "trail", "emote", "colors" }, ITEMS = {}, PASS = { season = 1, name = "Season of the first bastion", premiumPass = 0, tiers = {} } }
local kinds = { { kind = "start" }, { kind = "account", level = 10 }, { kind = "pass", tier = 4 }, { kind = "coins", price = 250 }, { kind = "coins", price = 99999 } }
for si, s in ipairs(CAT.SLOTS) do for j = 1, 5 + si do CAT.ITEMS[s .. j] = { slot = s, name = "Item " .. s .. " " .. j, text = "A look.", unlock = kinds[(j - 1) % 5 + 1], look = "ff8800" } end end
for i = 1, 30 do
	CAT.PASS.tiers[i] = { xp = i * 100, free = (i % 3 == 0) and { kind = "item", id = "helmet3" } or (i == 10) and { kind = "class", id = "mage" } or { kind = "coins", amount = 50 * i },
		premium = (i % 2 == 0) and { kind = "item", id = "cape2" } or { kind = "class", id = "priest" } }
end
function CAT.tierFor(xp) local t = 0 for i = 1, 30 do if xp >= i * 100 then t = i end end return t end
function CAT.owns(p, id) return (p.own or {})[id] == true or CAT.ITEMS[id].unlock.kind == "start" end
MODULES.NaranxiaCatalog = CAT
INST("ModuleScript", "NaranxiaCatalog").Parent = RS
local function full()
	local cls = {}
	for i, id in ipairs(C.ORDER) do
		local c = C.CLASSES[id]
		local nodes, taken, left = {}, {}, 30
		local moved = true
		while moved do moved = false for _, nid in ipairs(c.order) do if left > 0 and C.canTake(id, taken, nid, left) then taken[nid] = true nodes[#nodes + 1] = nid left = left - 1 moved = true end end end
		cls[id] = { xp = C.xpFor(30), nodes = nodes }
	end
	return { v = 1, class = "knight", coins = 1234, acc = 300, classes = cls, cos = { helmet = "helmet1" }, own = { cape2 = true },
		pass = { season = 1, xp = 1250, claimed = { free = { ["1"] = true }, premium = {} }, premium = true }, gp = { king = true, dragon = false, premium = true } }
end
JSONS.empty = {}
JSONS.partial = { class = "archer", coins = 300, classes = { archer = { xp = 400, nodes = { "archer.core", "archer.ranger.11" } }, knight = { xp = 80 } }, pass = { xp = 330 } }
JSONS.full = full()
JSONS.odd = { class = "nobody", coins = "many", classes = "none", cos = 3, own = false, pass = { xp = "x", claimed = 5 }, gp = 1 }
lp:SetAttribute("HeroId", 7) lp:SetAttribute("Title", false) lp:SetAttribute("InGame", false)
State:SetAttribute("Session", "idle")
task.spawn(function() run("lobby", SRC.lobby) end)
local T = TEST
assert(T, "the lobby script did not reach its loop")
assert(not lp.PlayerGui:FindFirstChild("NaranxiaLobbyBar"), "the button row is still there")
local function key(kc, gpe) local io = { KeyCode = kc, UserInputType = Enum.UserInputType.Keyboard, Position = Vector2.new(0, 0) } for _, f in ipairs(FIRED.InputBegan) do f(io, gpe or false) end FLUSH() end
local function step(k) for _ = 1, (k or 1) do TICK() FLUSH() end end
local function menu() return lp:GetAttribute("HeroMenu") end
local function settle() for _, f in ipairs(DELAY) do f() end DELAY = {} FLUSH() end
step(2)
local marks = 0
for _, g in ipairs(lp.PlayerGui:GetChildren()) do if g.ClassName == "BillboardGui" and g.Name:find("^NaranxiaAltar_") then marks = marks + 1 assert(g.Enabled == true, "a marker is hidden in the lobby") end end
assert(marks == 4, "markers: " .. marks)
for _, d in ipairs(L:GetDescendants()) do if d.ClassName == "BillboardGui" then assert(d.Enabled == false, "the server's sign still shows under the marker") end end
-- far from every altar: nothing opens
assert(T.near() == nil, "near an altar at the spawn point")
key(Enum.KeyCode.E) assert(menu() == nil, "E opened a screen away from the altars")
for _, kc in ipairs({ Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.KeypadOne }) do key(kc) assert(menu() == nil, "a number key opened a screen") end
-- a click on an altar from afar: its marker says to walk there
workspace._props.CurrentCamera = { ScreenPointToRay = function() return { Origin = Vector3.new(0, 0, 0), Direction = { X = 0, Y = 0, Z = 1 } } end }
local DIRMT = { __mul = function(a, b) return a end }
workspace._props.CurrentCamera.ScreenPointToRay = function() return { Origin = Vector3.new(0, 0, 0), Direction = setmetatable({}, DIRMT) } end
local HITKEY = "wheel"
local I = getmetatable(workspace)
local ray0 = I.Raycast
I.Raycast = function(self) return { Instance = HITBOX[HITKEY] } end
local function click() local io = { KeyCode = Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(300, 300) } for _, f in ipairs(FIRED.InputBegan) do f(io, false) end FLUSH() end
click()
assert(menu() == nil, "a far click opened the wheel")
step(1)
assert(T.MARK.wheel.prompt.Visible == true and T.MARK.wheel.word.Text == "Walk here!", "no hint on the far altar")
-- at each altar: the prompt, E, the screen; a walk key, Backspace, the veil, a step away close
local nopen = 0
for _, d in ipairs({ { "armoury", 2355, -12 }, { "wheel", 2445, -16 }, { "wardrobe", 2356, 18 }, { "pass", 2444, 14 } }) do
	HEROPOS = { d[2], 300, d[3] }
	step(1)
	assert(T.near() == d[1], "not at " .. d[1] .. ": " .. tostring(T.near()))
	local mk = T.MARK[d[1]]
	assert(mk.prompt.Visible == true and mk.word.Text == "Open" and mk.chip.Visible == true, "no prompt at " .. d[1])
	for k2, m2 in pairs(T.MARK) do if k2 ~= d[1] and k2 ~= "wheel" then assert(m2.prompt.Visible ~= true, "a prompt at another altar") end end
	key(Enum.KeyCode.E, true) assert(menu() == nil, "E taken by a text box opened a screen")
	key(Enum.KeyCode.E) assert(menu() == d[1], "E did not open " .. d[1]) nopen = nopen + 1
	step(1)
	assert(mk.gui.Enabled == false, "the markers stay over the panel")
	key(Enum.KeyCode.W) settle() assert(menu() == nil, "W did not close " .. d[1])
	key(Enum.KeyCode.E) assert(menu() == d[1]) key(Enum.KeyCode.Z) settle() assert(menu() == nil, "the player's own walk key did not close")
	key(Enum.KeyCode.E) assert(menu() == d[1]) key(Enum.KeyCode.Backspace) settle() assert(menu() == nil, "Backspace did not close")
	HITKEY = d[1] click() assert(menu() == d[1], "a click on the altar did not open " .. d[1])
	HEROPOS = { 2400, 300, 20 } step(1) settle() assert(menu() == nil, "a hero moved away keeps the screen")
end
I.Raycast = ray0
log[#log + 1] = "altars: 4 markers, " .. nopen .. " opened with E at their altar only, closed by W / own key / Backspace / distance, far click hints"
-- every screen at several sizes and profiles, all handlers fired (the veil's click closes: it is opened again)
local function fireAll(kind)
	local list = {}
	for i, f in ipairs(FIRED[kind]) do list[i] = f end
	for _, f in ipairs(list) do f() FLUSH() end
	return #list
end
local STANDPOS = { armoury = { 2355, -14 }, wheel = { 2445, -14 }, wardrobe = { 2355, 16 }, pass = { 2445, 16 } }
for _, size in ipairs({ { 1280, 720 }, { 1234, 838 }, { 1920, 1080 }, { 800, 900 } }) do
	SCREEN = size
	for _, g in ipairs(lp.PlayerGui:GetChildren()) do local s = g._sig["P:AbsoluteSize"] if s then s:Fire() end end
	for _, prof in ipairs({ "none", "empty", "partial", "full", "odd" }) do
		lp:SetAttribute("Profile", prof ~= "none" and prof or nil)
		lp:SetAttribute("Class", prof == "full" and "knight" or nil)
		FLUSH()
		for _, name in ipairs({ "armoury", "wheel", "wardrobe", "pass" }) do
			HEROPOS = { STANDPOS[name][1], 300, STANDPOS[name][2] }
			step(1)
			for k in pairs(FIRED) do if k ~= "InputBegan" and k ~= "RenderStepped" then FIRED[k] = {} end end
			COUNT.inst = 0
			T.open(name) FLUSH()
			assert(menu() == name, "HeroMenu not set")
			local n0 = COUNT.inst
			local e = fireAll("MouseEnter") fireAll("MouseLeave")
			local c = fireAll("MouseButton1Click")
			T.open(name) FLUSH()
			fireAll("MouseButton1Click") FLUSH()
			T.open(name) FLUSH()
			step(1)
			T.close() settle()
			if prof == "full" then log[#log + 1] = string.format("%dx%d %s %s: %d instances, %d hovers, %d clicks", size[1], size[2], prof, name, n0, e, c) end
		end
	end
end
for _, f in ipairs(FIRED.RenderStepped) do f(0.016) end
-- ---------- 3. the kids' HUD, the hero's HUD, the battle HUD ----------
HEROPOS = { 2400, 300, 20 }
workspace._props.CurrentCamera = { CFrame = { LookVector = { X = 0, Y = -0.3, Z = -1 }, RightVector = { X = 1, Y = 0, Z = 0 } },
	WorldToScreenPoint = function(self, p) return { X = 600, Y = 300, Z = 40 }, true end, ScreenPointToRay = function() return { Origin = Vector3.new(0, 0, 0), Direction = setmetatable({}, DIRMT) } end }
lp:SetAttribute("Profile", "partial") lp:SetAttribute("Class", "archer")
task.spawn(function() run("kids", SRC.kids) end)
task.spawn(function() run("hero", SRC.hero) end)
task.spawn(function() run("battle", SRC.battle) end)
local function frames(k) for _ = 1, (k or 1) do TICK() FLUSH() for _, f in ipairs(FIRED.RenderStepped) do f(0.016) end end end
frames(3)
assert(ASKED.archer and ASKED.castle and ASKED.clock and ASKED.heart, "the HUDs did not ask the set for their icons")
local hgui = lp.PlayerGui:FindFirstChild("NaranxiaHero")
lp:SetAttribute("HeroMenu", "wheel") frames(2)
local play
for _, g in ipairs(lp.PlayerGui:GetChildren()) do for _, d in ipairs(g:GetDescendants()) do if d.ClassName == "TextButton" and d._props.Text == "PLAY" then play = d end end end
assert(play and play.Visible == false, "PLAY stays under a panel")
lp:SetAttribute("HeroMenu", nil) frames(2)
assert(play.Visible == true, "PLAY does not come back")
for _, id in ipairs(C.ORDER) do lp:SetAttribute("Class", id) frames(1) end
lp:SetAttribute("InGame", true) State:SetAttribute("Session", "run") State:SetAttribute("Phase", "rest") State:SetAttribute("Wave", 0) State:SetAttribute("Timer", 20)
State:SetAttribute("CastlePos", Vector3.new(0, 20, 0)) State:SetAttribute("CastleLife", 100)
frames(2)
State:SetAttribute("Phase", "wave") State:SetAttribute("Wave", 1) State:SetAttribute("Zombies", 12) frames(2)
assert(ASKED.zombie, "the dead left are not shown with their icon")
local ab = {}
for k in pairs(C.ABILITIES) do ab[#ab + 1] = k end
table.sort(ab)
for i = 1, #ab, 4 do
	local list = {}
	for j = i, math.min(#ab, i + 3) do list[#list + 1] = { key = ab[j], name = C.ABILITIES[ab[j]].name, cd = 10, ready = (j % 2 == 0) and NOW + 5 or 0 } end
	JSONS["ab" .. i] = list
	lp:SetAttribute("Abilities", "ab" .. i) FLUSH() frames(1)
	NOW = NOW + 6 frames(1) NOW = NOW - 6
end
for _, k in ipairs(ab) do assert(ASKED[k], "the ability bar did not draw " .. k) end
local miss = {}
for k in pairs(MISSING) do miss[#miss + 1] = k end
table.sort(miss)
local asked = 0 for _ in pairs(ASKED) do asked = asked + 1 end
log[#log + 1] = "ids asked of the set by the scripts: " .. asked .. "; asked and missing: " .. (#miss == 0 and "none" or table.concat(miss, ", "))
assert(#miss == 0, "icons missing")
return table.concat(log, "\n")
''')
print(out)
print('WARNED' if G.WARNED else 'no warning')
sys.exit(1 if G.WARNED else 0)
