#!/usr/bin/env python3
# Runs the kit (with this folder's additions) and the two new client scripts under plain Lua with a stand-in Roblox API (mock.lua):
# every screen is drawn at several window sizes, with empty, partial and full profiles, and every hover and click handler is fired.
import re, sys, os, lupa
H = os.path.dirname(os.path.abspath(__file__)) + '/'
P = '/tmp/claude-0/rpwt/roblox/place_next/'
APPLIED = sys.argv[1] if len(sys.argv) > 1 else None
def luau(src):
    # compound assignments of Luau -> Lua (layout numbers may differ slightly on "x -= a + b"; this run looks for errors, not pixels)
    def f(m):
        rest = m.group(3)
        if re.search(r'\b(end|if|local|return|then|else|elseif|for|while)\b|[^=<>~]=[^=]|\)\s+[A-Za-z_]', rest):
            return '%s = %s %s %s' % (m.group(1), m.group(1), m.group(2), rest)
        return '%s = %s %s (%s)' % (m.group(1), m.group(1), m.group(2), rest)
    src = re.sub(r'([A-Za-z_][\w\.]*(?:\[[^\]\n]*\])?)\s*([+\-*/])=\s*([^\n]*)', f, src)
    return src
kit = open((APPLIED or P) + 'NaranxiaUI.module.lua').read()
if not APPLIED: kit = kit.replace('\nreturn K', open(H + '../src/kit_add.lua').read() + '\nreturn K')
classes = open(P + 'NaranxiaClasses.module.lua').read()
def script(n):
    return open((APPLIED + n) if APPLIED else (H + '../src/' + n)).read()
lobby = script('NaranxiaLobbyUI.client.lua').replace('local at -- the stand', '_G.TEST = { open = open, close = close, V = V, findStands = findStands }\nlocal at -- the stand')
battle = script('NaranxiaBattleHUD.client.lua')
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
G = lua.globals()
G.SRC = lua.table(kit=luau(kit), classes=classes, lobby=lobby, battle=battle, mock=open(H + 'mock.lua').read())
out = lua.execute(r'''
local function run(name, src) local f, e = load(src, "=" .. name) if not f then error(e, 0) end return f() end
SCREEN, HEROPOS, NOW, SENT, JSONS = { 1280, 720 }, { 2400, 300, 20 }, 1000, {}, {}
run("mock", SRC.mock)
local RS = game:GetService("ReplicatedStorage")
MODULES.NaranxiaIcons = { label = function(p) local o = INST("ImageLabel") o.Parent = p return o end }
MODULES.NaranxiaClasses = run("classes", SRC.classes)
MODULES.NaranxiaUI = run("kit", SRC.kit)
local C = MODULES.NaranxiaClasses
local lp = game:GetService("Players").LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
INST("RemoteEvent", "Cmd").Parent = NX
INST("RemoteEvent", "Fx").Parent = NX
workspace:WaitForChild("Game"):WaitForChild("Units")
local hero = INST("Model", "hero") hero:SetAttribute("Id", 7) hero.Parent = workspace.Game.Units
-- the lobby's stands as the server builds them
local L = INST("Model", "NaranxiaLobby") L.Parent = workspace
for i, n in ipairs({ "Armoury", "Skill wheel", "Wardrobe", "Pass" }) do
	local part = INST("Part", "Part") part.Parent = L part._props.Position = Vector3.new(2400 + (i % 2 == 1 and -44 or 44), 306, i < 3 and -14 or 16)
	local g = INST("BillboardGui") g.Parent = part
	local t1 = INST("TextLabel") t1.Text = n t1.Position = UDim2.new(0, 0, 0, 0) t1.Parent = g
	local t2 = INST("TextLabel") t2.Text = "Soon" t2.Position = UDim2.new(0, 0, 0.6, 0) t2.Parent = g
end
-- a catalogue as the contract describes it
local CAT = { SLOTS = { "helmet", "cape", "weapon", "banner", "trail", "emote", "colors" }, ITEMS = {}, PASS = { season = 1, name = "Season of the first bastion", premiumPass = 0, tiers = {} } }
local kinds = { { kind = "start" }, { kind = "account", level = 10 }, { kind = "pass", tier = 4 }, { kind = "coins", price = 250 }, { kind = "coins", price = 99999 } }
for si, s in ipairs(CAT.SLOTS) do
	for j = 1, 5 + si do CAT.ITEMS[s .. j] = { slot = s, name = "Item " .. s .. " " .. j, text = "A look for the " .. s .. " slot, nothing more.", unlock = kinds[(j - 1) % 5 + 1], look = (j % 3 == 0) and "ff8800" or (j % 3 == 1) and { color = { 10, 200, 30 } } or nil } end
end
for i = 1, 30 do
	CAT.PASS.tiers[i] = { xp = i * 100, free = (i % 3 == 0) and { kind = "item", id = "helmet3" } or (i == 10) and { kind = "class", id = "mage" } or (i % 7 == 0) and nil or { kind = "coins", amount = 50 * i },
		premium = (i % 2 == 0) and { kind = "item", id = "cape2" } or { kind = "class", id = "priest" } }
end
function CAT.tierFor(xp) local t = 0 for i = 1, 30 do if xp >= i * 100 then t = i end end return t end
function CAT.owns(p, id) return (p.own or {})[id] == true or CAT.ITEMS[id].unlock.kind == "start" end
-- profiles
local function full()
	local cls = {}
	for i, id in ipairs(C.ORDER) do
		local c = C.CLASSES[id]
		local nodes, taken, left = {}, {}, 30
		local moved = true
		while moved do moved = false for _, nid in ipairs(c.order) do if left > 0 and C.canTake(id, taken, nid, left) then taken[nid] = true nodes[#nodes + 1] = nid left = left - 1 moved = true end end end
		cls[id] = { xp = C.xpFor(30), nodes = nodes }
	end
	return { v = 1, class = "knight", coins = 1234, acc = 300, classes = cls, cos = { helmet = "helmet1", cape = "cape2" }, own = { cape2 = true, helmet4 = true },
		pass = { season = 1, xp = 1250, claimed = { free = { ["1"] = true, ["2"] = true }, premium = { ["2"] = true } }, premium = true }, best = { wave = 9, kills = 400 }, gp = { king = true, dragon = false, premium = true } }
end
JSONS.empty = {}
JSONS.partial = { class = "archer", coins = 300, classes = { archer = { xp = 400, nodes = { "archer.core", "archer.ranger.11" } }, knight = { xp = 80 } }, pass = { xp = 330 } }
JSONS.full = full()
JSONS.odd = { class = "nobody", coins = "many", classes = "none", cos = 3, own = false, pass = { xp = "x", claimed = 5 }, gp = 1 }
JSONS.ab = { { key = "guard", name = "Shield wall", cd = 20, ready = 1012 }, { key = "taunt", name = "Provoke", cd = 25, ready = 0 }, { key = "ward", name = "Last bastion", cd = 90, ready = 990 } }
JSONS.ab9 = {} for i = 1, 11 do JSONS.ab9[i] = { key = "k" .. i, name = "Ability number " .. i, cd = 10, ready = 1000 + i } end
JSONS.res = { waves = 7, kills = 312, xp = 540, levels = { from = 11, to = 13 }, coins = 85, passXp = 120 }
JSONS.res2 = { waves = 1 }
lp:SetAttribute("HeroId", 7) lp:SetAttribute("Title", false) lp:SetAttribute("InGame", false)
State:SetAttribute("Session", "idle")
MODULES.NaranxiaCatalog = nil
task.spawn(function() run("lobby", SRC.lobby) end)
local T = TEST
assert(T, "the lobby script did not reach its loop")
local log = {}
local function fireAll(kind)
	local list = {}
	for i, f in ipairs(FIRED[kind]) do list[i] = f end
	for _, f in ipairs(list) do f() FLUSH() end
	return #list
end
local function pass(tag)
	for _, name in ipairs({ "armoury", "wheel", "wardrobe", "pass" }) do
		for k in pairs(FIRED) do FIRED[k] = {} end
		COUNT.inst = 0
		T.open(name) FLUSH()
		assert(lp:GetAttribute("HeroMenu") == name, "HeroMenu not set")
		local n0 = COUNT.inst
		local e = fireAll("MouseEnter") fireAll("MouseLeave")
		local c = fireAll("MouseButton1Click")
		FLUSH()
		-- clicks may have closed the screen (the X): open again and click the newest handlers too (second-level states: Confirm, other class)
		T.open(name) FLUSH()
		fireAll("MouseButton1Click") FLUSH()
		T.open(name) FLUSH()
		TICK() FLUSH()
		T.close()
		for _, f in ipairs(DELAY) do f() end DELAY = {} FLUSH()
		log[#log + 1] = string.format("%s %s: %d instances, %d hovers, %d clicks", tag, name, n0, e, c)
	end
end
for _, size in ipairs({ { 1280, 720 }, { 1234, 838 }, { 1920, 1080 }, { 800, 900 } }) do
	SCREEN = size
	for _, g in ipairs(lp.PlayerGui:GetChildren()) do local s = g._sig["P:AbsoluteSize"] if s then s:Fire() end end
	for _, prof in ipairs({ "none", "empty", "partial", "full", "odd" }) do
		lp:SetAttribute("Profile", prof ~= "none" and prof or nil)
		lp:SetAttribute("Class", prof == "full" and "knight" or nil)
		FLUSH()
		pass(size[1] .. "x" .. size[2] .. " " .. prof .. (MODULES.NaranxiaCatalog and "" or " (no catalogue)"))
	end
	if not MODULES.NaranxiaCatalog then
		-- the catalogue arrives: the waiting loop of the script picks it up on its next turn
		local m = INST("ModuleScript", "NaranxiaCatalog") m.Parent = RS
		MODULES.NaranxiaCatalog = CAT
		TICK() FLUSH()
	end
end
T.findStands()
local signs = {}
for _, d in ipairs(L:GetDescendants()) do if d.ClassName == "TextLabel" then signs[#signs + 1] = d.Text end end
-- the battle HUD
lp:SetAttribute("Profile", "partial") lp:SetAttribute("Class", "archer")
task.spawn(function() run("battle", SRC.battle) end)
for k in pairs(FIRED) do FIRED[k] = {} end
lp:SetAttribute("InGame", true) State:SetAttribute("Session", "run")
lp:SetAttribute("Abilities", "ab") FLUSH()
for _, f in ipairs(FIRED.RenderStepped) do f(0.016) end
NOW = 1011.5 for _, f in ipairs(FIRED.RenderStepped) do f(0.016) end
local nclick = fireAll("MouseButton1Click")
lp:SetAttribute("Abilities", "ab9") FLUSH()
lp:SetAttribute("Profile", "full") lp:SetAttribute("Class", "knight") FLUSH()
JSONS.lv2 = { class = "knight", classes = { knight = { xp = C.xpFor(9) } } }
JSONS.lv3 = { class = "knight", classes = { knight = { xp = C.xpFor(10) } } }
JSONS.lv4 = { class = "knight", classes = { knight = { xp = C.xpFor(11) } } }
lp:SetAttribute("Profile", "lv2") lp:SetAttribute("Profile", "lv3") lp:SetAttribute("Profile", "lv4")
lp:SetAttribute("Results", "res") lp:SetAttribute("Results", "res2") lp:SetAttribute("Results", "res")
TICK() FLUSH()
State:SetAttribute("Session", "over") State:SetAttribute("LobbyAt", NOW + 8)
TICK() FLUSH()
assert(lp:GetAttribute("ResultsShown") == true, "the results are not shown")
SCREEN = { 1234, 838 }
for _, g in ipairs(lp.PlayerGui:GetChildren()) do local s = g._sig["P:AbsoluteSize"] if s then s:Fire() end end
TICK() FLUSH() TICK()
assert(lp:GetAttribute("ResultsShown") == true, "the results are not shown after a resize")
State:SetAttribute("Session", "idle") lp:SetAttribute("InGame", false)
TICK() FLUSH()
assert(lp:GetAttribute("ResultsShown") == false, "the results stay")
for _, f in ipairs(DELAY) do f() end DELAY = {} FLUSH()
local texts = {}
for i = math.max(1, #COUNT.text - 400), #COUNT.text do local t = COUNT.text[i] if (t:find("Level") or t:find("lobby") or t:find("fallen") or t:find("LV")) and not texts[t] then texts[t] = true texts[#texts + 1] = t end end
log[#log + 1] = "battle texts: " .. table.concat(texts, " / ")
return table.concat(log, "\n") .. "\nsent: " .. table.concat(SENT, " | "):sub(1, 1500) .. "\nsigns: " .. table.concat(signs, " / ") .. "\nability clicks " .. nclick
''')
print(out)
print('WARNED' if G.WARNED else 'no warning')
sys.exit(1 if G.WARNED else 0)
