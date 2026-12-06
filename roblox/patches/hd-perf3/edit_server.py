#!/usr/bin/env python3
# hd-perf3: the edits of NaranxiaServer, made on src/ (a copy of place_next); build.py turns the difference into patches.
import re
p='/tmp/claude-0/rpwt/roblox/patches/hd-perf3/src/NaranxiaServer.server.lua'
s=open('/tmp/claude-0/rpwt/roblox/patches/hd-perf3/base/NaranxiaServer.server.lua').read()
def rep(a,b,cnt=1):
    global s
    assert s.count(a)==cnt,(a[:80],s.count(a))
    s=s.replace(a,b)
# --- helpers (globals: the main chunk has no room for locals)
rep('''local NXR = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local function spawnUnit(t, x, z, team, hpMul)''','''local NXR = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
-- NETSNAP (hd-perf3): the units' moves, life, blows and walking flag reach the clients in NaranxiaNet's packets (ServerScriptService
-- .NaranxiaNet, set below as NET); each helper falls back to the old attribute when the module is missing, off (workspace NetSnap =
-- false) or has failed. Globals: the main chunk has no room for locals.
function UHP(u) if not (NET and NET.hp(u)) then u.m:SetAttribute("HP", math.max(0, math.floor(u.hp))) end end
function UATK(u, s)
	u.ak = (u.ak or 0) + 1
	if s ~= nil then u.as = s end
	if NET and NET.touch(u) then return end
	if s ~= nil then u.m:SetAttribute("AtkS", s) end
	u.ak = math.max(u.ak, (u.m:GetAttribute("Atk") or 0) + 1)
	u.m:SetAttribute("Atk", u.ak)
end
function UWALK(u, mv)
	u.aW = mv
	if NET and NET.touch(u) then return end
	u.m:SetAttribute("W", mv)
end
-- a building's life is written twice a second at most (the dead strike a wall many times a second)
function SHP(s) if not (NET and NET.shp(s)) then s.m:SetAttribute("HP", math.max(0, math.floor(s.hp))) end end
-- a ring or a sound at a spot goes to the players near it only
function RING(p, k) if not (NET and NET.near(p.X, p.Z, 600, "ring", p, k)) then Fx:FireAllClients("ring", p, k) end end
-- ONEROOT: the parts of a dragon or an animal are welded to its root part: a move is one CFrame on the wire, not one a part, and a
-- client can move the whole body by its root (workspace ModelWeld = false: every part anchored, as before)
function WELDM(m)
	local root = m.PrimaryPart
	if not root or workspace:GetAttribute("ModelWeld") == false then return false end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root; w.Part1 = p; w.Parent = p
			p.Anchored = false; p.Massless = true
		end
	end
	return true
end
local function spawnUnit(t, x, z, team, hpMul)''')
rep('''	m:PivotTo(CFrame.new(x, u.y, z))
	m.Parent = FU
	units[id] = u''','''	m:PivotTo(CFrame.new(x, u.y, z))
	if NET then NET.new(u) end -- NETSNAP: its slot in the packets, written on the model before it replicates
	m.Parent = FU
	units[id] = u''')
rep('''	s.hp -= dmg
	s.m:SetAttribute("HP", math.max(0, math.floor(s.hp)))
	if s.hp <= 0 then''','''	s.hp -= dmg
	SHP(s)
	if s.hp <= 0 then''')
# --- unit life
n0=s.count('.m:SetAttribute("HP"')
s,k1=re.subn(r'\b(u|K)\.m:SetAttribute\("HP", math\.max\(0, math\.floor\(\1\.hp\)\)\)', r'UHP(\1)', s)
s,k2=re.subn(r'\b(u|K)\.m:SetAttribute\("HP", math\.floor\(\1\.hp\)\)', r'UHP(\1)', s)
# the helper's own body was rewritten by the first pattern: put it back
rep('function UHP(u) if not (NET and NET.hp(u)) then UHP(u) end end','function UHP(u) if not (NET and NET.hp(u)) then u.m:SetAttribute("HP", math.max(0, math.floor(u.hp))) end end')
print('unit HP sites', k1-1, k2)
assert (k1-1)+k2==10
# --- blows
s,k=re.subn(r'u\.m:SetAttribute\("AtkS", (true|false)\); u\.m:SetAttribute\("Atk", \(u\.m:GetAttribute\("Atk"\) or 0\) \+ 1\)', r'UATK(u, \1)', s); assert k==2,k
s,k=re.subn(r'u\.m:SetAttribute\("Atk", \(u\.m:GetAttribute\("Atk"\) or 0\) \+ 1\)', r'UATK(u)', s); print('Atk sites',k); assert k==6,k
# --- walking flag
rep('if mv ~= u.aW then u.aW = mv; u.m:SetAttribute("W", mv) end','if mv ~= u.aW then UWALK(u, mv) end',2)
# --- place / arrows / sounds / rings
rep('''local function place(u)
	local cf = CFrame.new(u.x, u.y, u.z) * CFrame.Angles(0, u.face, 0)''','''local function place(u)
	if NET and NET.moved(u) then return end -- NETSNAP: the move goes in a packet; the box follows now and then (NaranxiaNet)
	local cf = CFrame.new(u.x, u.y, u.z) * CFrame.Angles(0, u.face, 0)''')
rep('local function arrow(a, b) Fx:FireAllClients("arrow", a, b) end','local function arrow(a, b, k) if NET and NET.arrow(a, b, k) then return end Fx:FireAllClients("arrow", a, b, k) end')
c=s.count('Fx:FireAllClients("arrow", ')
s=s.replace('Fx:FireAllClients("arrow", ','arrow(')
s=s.replace('local function arrow(a, b, k) if NET and NET.arrow(a, b, k) then return end arrow(a, b, k) end','local function arrow(a, b, k) if NET and NET.arrow(a, b, k) then return end Fx:FireAllClients("arrow", a, b, k) end')
print('arrow sites', c-1); assert c-1==3
c=s.count('Fx:FireAllClients("ring", ')
s=s.replace('Fx:FireAllClients("ring", ','RING(')
s=s.replace('function RING(p, k) if not (NET and NET.near(p.X, p.Z, 600, "ring", p, k)) then RING(p, k) end end','function RING(p, k) if not (NET and NET.near(p.X, p.Z, 600, "ring", p, k)) then Fx:FireAllClients("ring", p, k) end end')
print('ring sites', c-1); assert c-1==9
rep('SFXT[n] = c Fx:FireAllClients("sfx", n, p) end','SFXT[n] = c if typeof(p) == "Vector3" and NET and NET.near(p.X, p.Z, 600, "sfx", n, p) then return end Fx:FireAllClients("sfx", n, p) end')
# --- dragons and animals: one root, moved through the packets
rep('''	d.m = dragonModel(plr and Color3.fromRGB(176, 40, 36) or Color3.fromRGB(60, 120, 70))
''','''	d.m = dragonModel(plr and Color3.fromRGB(176, 40, 36) or Color3.fromRGB(60, 120, 70))
	d.weld = WELDM(d.m)
''')
rep('''		else
			d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0))
			ASET(d.m, "HP", math.floor(d.hp)); ASET(d.m, "MaxHP", d.max)
			ASET(d.m, "Breath", d.breath and d.aim ~= nil)
			if d.aim then ASET(d.m, "Aim", d.aim) end''','''		else
			-- NETSNAP: written only when it moved; a welded dragon goes in the packets (the aim only while it breathes: nobody reads it else)
			if d.px ~= d.x or d.pz ~= d.z or d.py ~= d.y or d.pf ~= d.face then
				d.px, d.py, d.pz, d.pf = d.x, d.y, d.z, d.face
				if not (d.weld and NET and NET.moved(d, "d")) then d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0)) end
			end
			ASET(d.m, "HP", math.floor(d.hp)); ASET(d.m, "MaxHP", d.max)
			ASET(d.m, "Breath", d.breath and d.aim ~= nil)
			if d.aim and d.breath then ASET(d.m, "Aim", d.aim) end''')
rep('''				d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0))
				d.m.Parent = d.cls and FU or (workspace:FindFirstChild("Game") or workspace)''','''				d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0))
				d.px, d.ax = nil, nil -- NETSNAP: placed by hand: the next packet and box start from here
				d.m.Parent = d.cls and FU or (workspace:FindFirstChild("Game") or workspace)''')
rep('''	w.m = wildModel(k)
''','''	w.m = wildModel(k)
	w.weld = WELDM(w.m)
''')
rep('''			w.m:PivotTo(CFrame.new(w.x, w.y, w.z) * CFrame.Angles(0, w.face, 0))
		end
	end
end''','''			-- NETSNAP: written only when it moved (it was sixty writes a second for each part of each animal)
			if w.px ~= w.x or w.pz ~= w.z or w.py ~= w.y or w.pf ~= w.face then
				w.px, w.py, w.pz, w.pf = w.x, w.y, w.z, w.face
				if not (w.weld and NET and NET.moved(w, "w")) then w.m:PivotTo(CFrame.new(w.x, w.y, w.z) * CFrame.Angles(0, w.face, 0)) end
			end
		end
	end
end''')
rep('''		dragonBody = function() return dragonModel(Color3.fromRGB(176, 40, 36)) end,''','''		dragonBody = function() local m = dragonModel(Color3.fromRGB(176, 40, 36)) WELDM(m) return m end,
		-- hd-perf3: the helpers of NaranxiaNet for the modules (life, blow, walking flag, rings near a spot)
		hp = UHP, atk = UATK, walk = UWALK, ring = RING,''')
# --- the auras: each source reads the cells of the men's grid around it, not every unit
rep('''		for _, u in pairs(units) do
			if u.team == "player" and (u.x - a.x) ^ 2 + (u.z - a.z) ^ 2 < R * R then u.aura = math.max(u.aura, bf); u.cb = (a.t == "captain") and 2 or math.max(u.cb, 1) end
		end''','''		-- AURAGRID (hd-perf3): the men's grid of this tick (PG, 16-stud cells), not every unit for every source (60 sources x 750 units)
		local gc = PG.cells
		for gi = math.floor((a.x - R) / 16), math.floor((a.x + R) / 16) do
			for gj = math.floor((a.z - R) / 16), math.floor((a.z + R) / 16) do
				local gb = gc[gi * 65536 + gj]
				if gb then
					for _, u in ipairs(gb) do
						if u.team == "player" and units[u.id] and (u.x - a.x) ^ 2 + (u.z - a.z) ^ 2 < R * R then u.aura = math.max(u.aura, bf); u.cb = (a.t == "captain") and 2 or math.max(u.cb, 1) end
					end
				end
			end
		end''')
# --- the tick's end and the frame's
rep('''	flushMoves()
	syncAcc += dt''','''	flushMoves()
	if NET then NET.tick(true) end -- NETSNAP: this tick's packets
	syncAcc += dt''')
rep('''game:GetService("RunService").Heartbeat:Connect(function() if flushMoves then flushMoves() end end)''','''game:GetService("RunService").Heartbeat:Connect(function() if flushMoves then flushMoves() end if NET then NET.tick(false) end end)''')
# --- Studio op
rep('''		if op ~= "prefs" and op ~= "ev" and not (RunService:IsStudio() and (op == "test" or string.sub(op, 1, 3) == "dbg")) then return end''','''		-- hd-perf3 (Studio only): "dbgbots", n: n fake heroes who walk and strike round the castle, to measure load with one player
		if op == "dbgbots" then if RunService:IsStudio() and NET then NET.bots(a) end return end
		if op ~= "prefs" and op ~= "ev" and not (RunService:IsStudio() and (op == "test" or string.sub(op, 1, 3) == "dbg")) then return end''')
# --- the module
rep('''startGame()
task.spawn(function() local ok, e = pcall(buildFlow) if not ok then warn("flow: " .. tostring(e)) end end)''','''-- NETSNAP (hd-perf3): the module that packs the units for the clients. Missing or broken: NET stays nil and everything above
-- takes the old path.
do
	local ok, e = pcall(function()
		local mod = require(SSS:WaitForChild("NaranxiaNet", 5))
		mod.init({
			Fx = Fx, State = State, U = U,
			units = function() return units end,
			castle = function() return (castle and structs[castle.id] == castle) and castle or nil end,
			phase = function() return phase end, started = function() return started end,
			place0 = place, flush0 = flushMoves, spawnUnit = spawnUnit,
			znear = function(x, z, r) return GRIDNEAR(ZG, x, z, r, nil, true) end,
			bastion = function() return BASTION end,
		})
		NET = mod
	end)
	if not ok then NET = nil; warn("NaranxiaNet: " .. tostring(e)) end
end
startGame()
task.spawn(function() local ok, e = pcall(buildFlow) if not ok then warn("flow: " .. tostring(e)) end end)''')
open(p,'w').write(s)
print('ok')
