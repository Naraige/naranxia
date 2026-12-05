#!/usr/bin/env python3
# hd-kids checks under plain Lua (lupa) with the stand-in API of hd-revamp2-client/test/mock.lua:
# 1. the Auto build of the wheel: for every class, several levels and starting sets, the plan is replayed as the server does (canTake on the
#    growing set, in order), must be accepted whole, use every point it can, and end as a validBuild
# 2. NaranxiaKids and the patched NaranxiaHero run through lobby, battle (wave, rest, hits, castle struck), fall, results, title
import re, sys, os, lupa
H = os.path.dirname(os.path.abspath(__file__)) + '/'
A = H + '../applied/'
R2 = H + '../../hd-revamp2-client/test/'
sys.path.insert(0, R2)
def luau(src):
    def f(m):
        rest = m.group(3)
        if re.search(r'\b(end|if|local|return|then|else|elseif|for|while)\b|[^=<>~]=[^=]|\)\s+[A-Za-z_]', rest):
            return '%s = %s %s %s' % (m.group(1), m.group(1), m.group(2), rest)
        return '%s = %s %s (%s)' % (m.group(1), m.group(1), m.group(2), rest)
    return re.sub(r'([A-Za-z_][\w\.]*(?:\[[^\]\n]*\])?)\s*([+\-*/])=\s*([^\n]*)', f, src)
rd = lambda n: open(A + n).read()
lobby = rd('NaranxiaLobbyUI.client.lua')
i = lobby.index('			local have, plan, free = {}, {}, left'); j = lobby.index('			if #plan == 0 then say("Nothing to take") return end')
auto = 'return function(C, cid, c, taken, per, left)\n' + lobby[i:j] + '\nreturn plan\nend'
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
G = lua.globals()
G.SRC = lua.table(kit=luau(rd('NaranxiaUI.module.lua')), classes=rd('NaranxiaClasses.module.lua'), kids=rd('NaranxiaKids.client.lua'), hero=luau(rd('NaranxiaHero.client.lua')),
                  mock=open(R2 + 'mock.lua').read(), auto=auto)
out = lua.execute(r'''
local function run(name, src) local f, e = load(src, "=" .. name) if not f then error(e, 0) end return f() end
SCREEN, HEROPOS, NOW, SENT, JSONS = { 1280, 720 }, { 100, 20, 100 }, 1000, {}, {}
run("mock", SRC.mock)
local log = {}
local C = run("classes", SRC.classes)
-- ---------- 1. Auto ----------
local auto = run("auto", SRC.auto)
local nplans, npts = 0, 0
for _, cid in ipairs(C.ORDER) do
	local c = C.CLASSES[cid]
	for _, lv in ipairs({ 1, 2, 5, 9, 14, 22, 30 }) do
		for start = 0, 3 do
			-- start 0: nothing held; 1..3: the core and the first node of that sector already held (when the level allows two points)
			local taken = {}
			if start > 0 and lv >= 2 then taken[c.core] = true taken[c.specs[c.specOrder[start]].nodes[1]] = true end
			if start == 0 or lv >= 2 then
				local spent, per = C.pointsSpent(cid, taken)
				local left = C.pointsFor(lv) - spent
				local plan = auto(C, cid, c, taken, per, left)
				local set, free = {}, left
				for id in pairs(taken) do set[id] = true end
				for i = 1, #plan do
					local ok, why = C.canTake(cid, set, plan[i], free)
					assert(ok, cid .. " lv " .. lv .. " start " .. start .. ": step " .. i .. " " .. plan[i] .. " refused: " .. tostring(why))
					set[plan[i]] = true
					free = free - c.nodes[plan[i]].cost
				end
				local okb, whyb, bad = C.validBuild(cid, lv, set)
				assert(okb, cid .. " lv " .. lv .. ": not a valid build: " .. tostring(whyb) .. " " .. tostring(bad))
				-- every point is spent unless nothing more can be taken
				if free > 0 then for i = 1, #c.order do assert(set[c.order[i]] or not C.canTake(cid, set, c.order[i], free), cid .. " lv " .. lv .. ": a point is left though " .. c.order[i] .. " can be taken") end end
				if start > 0 and lv >= 9 then assert(C.mainSpec(cid, set) == c.specOrder[start], cid .. " lv " .. lv .. ": the sector started (" .. start .. ") is not the build's: " .. tostring(C.mainSpec(cid, set))) end
				if start == 0 and lv >= 5 then assert(C.mainSpec(cid, set) == c.specOrder[1], cid .. " lv " .. lv .. ": the first sector is not the build's") end
				nplans = nplans + 1 npts = npts + #plan
				if cid == "knight" and lv == 30 and start == 0 then log[#log + 1] = "knight lv 30 auto: " .. #plan .. " nodes, left " .. free .. ", abilities " .. (function() local n = 0 for _ in pairs(C.statsFor(cid, lv, set).abilities) do n = n + 1 end return n end)() end
			end
		end
	end
end
log[#log + 1] = "auto: " .. nplans .. " plans, " .. npts .. " nodes, all accepted in order"
-- ---------- 2. the kids HUD and the hero HUD ----------
local RS = game:GetService("ReplicatedStorage")
local ICON = {}
MODULES.NaranxiaIcons = { label = function(p, n) local o = INST("ImageLabel") o.Parent = p ICON[n] = true return o end, set = function(l, n) ICON[n] = true end }
MODULES.NaranxiaClasses = C
MODULES.NaranxiaUI = run("kit", SRC.kit)
local PREF = { kh = "" }
MODULES.NaranxiaPrefs = { get = function(k) return PREF[k] end, set = function(k, v) PREF[k] = v end, ready = function() return true end }
INST("ModuleScript", "NaranxiaPrefs").Parent = RS
local lp = game:GetService("Players").LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
INST("RemoteEvent", "Cmd").Parent = NX
local Fx = INST("RemoteEvent", "Fx") Fx.Parent = NX
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
local hero = INST("Model", "hero") hero:SetAttribute("Id", 7) hero:SetAttribute("HP", 300) hero:SetAttribute("MaxHP", 325) hero.Parent = Units
local zs = {}
for i = 1, 5 do local z = INST("Model", "husk") z:SetAttribute("Team", "zombie") z:SetAttribute("Id", 100 + i) zs[i] = z end
local ONSCREEN = true
workspace._props.CurrentCamera = { CFrame = { LookVector = { X = 0, Y = -0.3, Z = -1 }, RightVector = { X = 1, Y = 0, Z = 0 } },
	WorldToScreenPoint = function(self, p) assert(type(p) == "table" and p.X and p.Z, "point") return { X = 600, Y = 300, Z = ONSCREEN and 40 or -5 }, ONSCREEN end }
JSONS.p1 = { class = "archer", acc = 3, classes = { knight = { xp = C.xpFor(3) }, archer = { xp = 0 } } }
JSONS.p2 = { class = "odd", classes = "none", gp = 1 }
lp:SetAttribute("Title", true) lp:SetAttribute("HeroId", 0) lp:SetAttribute("InGame", false)
State:SetAttribute("Session", "idle")
task.spawn(function() run("kids", SRC.kids) end)
task.spawn(function() run("hero", SRC.hero) end)
local function step(n) for _ = 1, (n or 1) do TICK() FLUSH() for _, f in ipairs(FIRED.RenderStepped) do f(0.016) end end end
local gui = lp.PlayerGui:FindFirstChild("NaranxiaKids")
assert(gui, "no gui")
local function find(pred) for _, d in ipairs(gui:GetDescendants()) do if pred(d) then return d end end end
local function shown(o) while o and o ~= gui do if o.Visible == false then return false end o = o._props.Parent end return gui.Enabled == true end
local function label(t) return find(function(d) return d.ClassName == "TextLabel" and d._props.Text == t end) end
step(2)
assert(gui.Enabled == false, "shown on the title")
-- the lobby
lp:SetAttribute("Title", false) lp:SetAttribute("HeroId", 7) lp:SetAttribute("Profile", "p1")
step(3)
local nameL = label("ARCHER")
assert(nameL and shown(nameL), "the class card does not show ARCHER")
assert(label("LV 1"), "no level on the card")
assert(label("Walk: W A S D") and shown(label("Walk: W A S D")), "no walk hint")
assert(PREF.kh == "w", "the hint is not remembered: " .. tostring(PREF.kh))
-- the arrows: every class in turn, both ways
local arrows = {}
for _, f in ipairs(FIRED.MouseButton1Click) do arrows[#arrows + 1] = f end
assert(#arrows >= 3, "no arrows / play")
local seen, locked = {}, 0
for i = 1, #C.ORDER + 2 do
	for _, f in ipairs(arrows) do f() end -- left, right, play (in the order they were made): net one press of Play and a look left then right
	step(1)
end
for _ = 1, #C.ORDER do
	arrows[2]() step(1)
	seen[nameL._props.Text] = true
	if label("Game pass") and shown(label("Game pass")) or (function() local l = find(function(d) return d.ClassName == "TextLabel" and type(d._props.Text) == "string" and d._props.Text:find("^Reach level") end) return l and shown(l) end)() then locked = locked + 1 end
end
local nseen = 0 for _ in pairs(seen) do nseen = nseen + 1 end
assert(nseen == #C.ORDER, "the card showed " .. nseen .. " classes of " .. #C.ORDER)
log[#log + 1] = "lobby card: " .. nseen .. " classes shown, " .. locked .. " looks at a locked one"
lp:SetAttribute("Profile", "p2") step(2)
lp:SetAttribute("Profile", nil) step(2)
lp:SetAttribute("Profile", "p1") lp:SetAttribute("Class", "knight") step(2)
lp:SetAttribute("HeroMenu", "wheel") step(1)
assert(not shown(nameL), "the card stays over a lobby screen")
lp:SetAttribute("HeroMenu", nil)
-- the battle
lp:SetAttribute("InGame", true) State:SetAttribute("Session", "run") State:SetAttribute("Phase", "rest") State:SetAttribute("Wave", 0) State:SetAttribute("Timer", 20)
State:SetAttribute("CastlePos", Vector3.new(0, 20, 0)) State:SetAttribute("CastleLife", 100)
step(3)
assert(label("WAVE 1") and shown(label("WAVE 1")), "no wave at the top")
assert(label("20"), "no countdown")
assert(not shown(nameL), "the card stays in the battle")
for t = 6, 0, -1 do State:SetAttribute("Timer", t) step(1) if t >= 1 and t <= 5 then assert(label(tostring(t)), "no big " .. t) end end
State:SetAttribute("Phase", "wave") State:SetAttribute("Wave", 1) State:SetAttribute("Zombies", 13)
for i = 1, 5 do zs[i].Parent = Units end
step(4)
assert(label("13"), "the dead left are not shown")
local compL = label("Zombies this way!")
assert(not (compL and shown(compL)), "an arrow though the dead are on screen")
ONSCREEN = false
step(4)
compL = label("Zombies this way!")
assert(compL and shown(compL), "no arrow though none is on screen")
for i = 1, 5 do zs[i].Parent = nil end
step(4)
assert(not shown(compL), "an arrow with no target")
State:SetAttribute("Horde", Vector3.new(400, 0, -300)) step(4)
assert(shown(compL), "no arrow to the server's horde spot")
-- the castle struck while he is away (the hero stands 141 studs from it)
State:SetAttribute("CastleLife", 80) step(4)
assert(label("Save the castle!") and shown(label("Save the castle!")), "no castle alarm")
ONSCREEN = true
-- hits and kills
local before = #gui:GetDescendants()
Fx.OnClientEvent:Fire("hits", { 100, 20, 104, 16, 0, 102, 20, 104, 41, 1 })
Fx.OnClientEvent:Fire("hits", { 1, 2 }) Fx.OnClientEvent:Fire("hits", "x") Fx.OnClientEvent:Fire("hits", { "a", 1, 2, 3, 4 }) Fx.OnClientEvent:Fire("msg", "hello")
assert(label("16") and label("41") and label("+1"), "no damage numbers")
local big = {} for i = 1, 30 do for q = 1, 5 do big[#big + 1] = ({ 100, 20, 104, 9, 1 })[q] end end
Fx.OnClientEvent:Fire("hits", big)
lp:SetAttribute("Kills", 3) hero:SetAttribute("HP", 120)
step(2)
assert(label("3"), "kills not shown")
local realclock = os.clock
local T0 = realclock() os.clock = function() return T0 + 30 end
step(2)
os.clock = realclock
assert(not label("41"), "the numbers stay")
assert(#gui:GetDescendants() <= before + 2, "floaters leak: " .. before .. " -> " .. #gui:GetDescendants())
assert(PREF.kh:find("c", 1, true), "no castle hint: " .. PREF.kh)
log[#log + 1] = "hints saved: " .. PREF.kh
-- fallen, results, lobby again, title
lp:SetAttribute("HeroId", 0) lp:SetAttribute("Respawn", NOW + 4) step(3)
local heroGui = lp.PlayerGui:FindFirstChild("NaranxiaHero")
local back
for _, d in ipairs(heroGui:GetDescendants()) do if d.ClassName == "TextLabel" and d._props.Text == "Back in 4" then back = d end end
assert(back, "no 'Back in 4'")
State:SetAttribute("Session", "over") State:SetAttribute("LobbyAt", NOW + 8) step(3)
assert(not shown(label("WAVE 1")), "the top stays after the fall")
State:SetAttribute("Session", "regen") lp:SetAttribute("InGame", false) lp:SetAttribute("HeroId", 8) step(3)
assert(not shown(nameL), "the card shows while the world is made")
State:SetAttribute("Session", "idle") step(3)
assert(shown(nameL), "the card is not back in the lobby")
SCREEN = { 700, 500 }
gui._sig["P:AbsoluteSize"]:Fire() step(2)
lp:SetAttribute("Title", true) step(2)
assert(gui.Enabled == false, "shown on the title again")
local icons = {} for k in pairs(ICON) do icons[#icons + 1] = k end table.sort(icons)
log[#log + 1] = "icons asked: " .. table.concat(icons, " ")
log[#log + 1] = "sent: " .. table.concat(SENT, " | "):sub(1, 400)
local texts, seenT = {}, {}
for _, t in ipairs(COUNT.text) do if not seenT[t] and #t > 3 and not t:match("^%d+$") then seenT[t] = true texts[#texts + 1] = t end end
log[#log + 1] = "texts: " .. table.concat(texts, " / "):sub(1, 900)
return table.concat(log, "\n")
''')
print(out)
print('WARNED' if G.WARNED else 'no warning')
sys.exit(1 if G.WARNED else 0)
