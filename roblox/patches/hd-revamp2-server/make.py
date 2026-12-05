#!/usr/bin/env python3
# Builds the numbered patches of hd-revamp2-server from src/ and the edit lists below (each "old" must occur exactly once at its turn).
import json, os
D = os.path.dirname(os.path.abspath(__file__)) + '/'
def new(n, script, kind, parent, why):
    json.dump({'script': script, 'kind': kind, 'parent': parent, 'why': why, 'source': open(D + 'src/' + script + '.module.lua').read()}, open(D + n, 'w'), indent=1)
def edits(n, script, why, test, E):
    json.dump({'script': script, 'why': why, 'test': test, 'edits': [{'old': a, 'new': b} for a, b in E]}, open(D + n, 'w'), indent=1)

new('001-NaranxiaCatalog.json', 'NaranxiaCatalog', 'ModuleScript', 'ReplicatedStorage', 'Wardrobe items (7 slots) and the 30 tiers of the season pass: pure data and helpers, shared by server and clients.')
new('002-NaranxiaProfile.json', 'NaranxiaProfile', 'ModuleScript', 'ServerScriptService', 'One saved profile per player (DataStore NaranxiaProfile_v1), the ops class / node / respec / equip / buy / passclaim, the player attributes Profile (JSON) and Class.')
new('003-NaranxiaHeroKit.json', 'NaranxiaHeroKit', 'ModuleScript', 'ServerScriptService', 'Class numbers on the hero unit (statsFor), his strike, what he takes, the ability runner, zones, squads, xp / coins / pass xp, the Results attribute.')

B = []
B.append(('''local RunService = game:GetService("RunService")

local M = {''', '''local RunService = game:GetService("RunService")
-- hd-revamp2: the classes (NaranxiaClasses), the saved profile (NaranxiaProfile) and what makes a hero his class (NaranxiaHeroKit)
local SSS = game:GetService("ServerScriptService")
local CLS = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaClasses"))
local PROF = require(SSS:WaitForChild("NaranxiaProfile"))
local KIT = require(SSS:WaitForChild("NaranxiaHeroKit"))

local M = {
	kingH = nil, -- the hero who wears the crown in this battle (King class): the kingdom's own King stands down while he does'''))
B.append(('''local function classOf(plr)
	local c = plr:GetAttribute("Class")
	if type(c) ~= "string" or not HCLASS[c] or not A.U[c] then c = "knight" end
	return c
end
local function makeUnit(h, x, z)
	local u = A.spawnUnit(classOf(h.plr), x, z, "player", HERO_HP)
''', '''-- the body of a class: the unit of the game it is drawn as (mage and priest wear the envoy's robe; a dragon stands as a knight in the lobby)
local function bodyOf(cls)
	local c = CLS.CLASSES[cls]
	local t = c and c.unit or "knight"
	if not A.U[t] then t = "knight" end
	return t
end
local function makeUnit(h, x, z)
	-- h.cls: the class this unit is made for (the battle's, set by enter; else his profile's). Its numbers and looks are KIT.equip's.
	local cls = h.cls or PROF.classOf(h.plr)
	h.cls = cls
	local u = A.spawnUnit(bodyOf(cls), x, z, "player", 1)
'''))
B.append(('''	h.u = u
	h.plr:SetAttribute("HeroId", u.id)
''', '''	h.u = u
	KIT.equip(h, u)
	h.plr:SetAttribute("HeroId", u.id)
'''))
B.append(('''-- the hero stands in the lobby: out of the simulation's list (nothing there sees him), walked by lobbyStep below
local function toLobby(h)
	if not h.plr.Parent then return end
	local sx, sz = slotPos()
	local x, z = LOBBY.X + sx, LOBBY.Z + sz
	local u = h.u
	if u and not u.m.Parent then u = nil end
	if not u then u = makeUnit(h, x, z) end
	A.units()[u.id] = nil
''', '''-- what a hero holds in a battle goes when he leaves it: his squad and grounds, the crown, his dragon
local function leaveBattle(h)
	KIT.leave(h)
	if M.kingH == h then
		M.kingH = nil
		-- the crown goes back to the kingdom's own King (while a battle runs he comes out of the castle, as an heir does)
		local c = A.castle()
		if c and M.session == "run" and A.phase() ~= "over" and not A.npcKing() then A.spawnUnit("king", c.x, c.z + c.half + 6, "player") end
	end
	if h.dr then h.dr = nil; A.dragonDrop(h.plr) end
end
-- the hero stands in the lobby: out of the simulation's list (nothing there sees him), walked by lobbyStep below
local function toLobby(h)
	if not h.plr.Parent then return end
	leaveBattle(h)
	local sx, sz = slotPos()
	local x, z = LOBBY.X + sx, LOBBY.Z + sz
	local u = h.u
	if u and not u.m.Parent then u = nil end
	-- in the lobby he wears the class of his profile (a second King fought as a knight; a dragon has no body there but a knight's)
	local cls = PROF.classOf(h.plr)
	if u and h.cls ~= cls then A.units()[u.id] = nil; u.m:Destroy(); u = nil end
	h.cls = cls
	if not u then u = makeUnit(h, x, z) else KIT.equip(h, u) end
	A.units()[u.id] = nil
'''))
B.append(('''-- a spot before the castle's door (the door side is +Z)
local function castleSpot()''', '''-- his profile changed (NaranxiaProfile's ops, or its load): "class" a new body in the lobby, "build" new numbers, "cos" new looks
local function refresh(h, what)
	local u = h.u
	if what == "class" then
		if not u or h.inGame or h.resp then return end
		local x, z, f = u.x, u.z, u.face
		A.units()[u.id] = nil
		u.m:Destroy()
		h.cls = nil
		u = makeUnit(h, x, z)
		A.units()[u.id] = nil
		u.y, u.face = LOBBY.Y, f
		A.place(u)
		setW(u, false)
		focus(h, u)
	elseif what == "build" then
		if h.dr then KIT.dragon(h, h.dr) else KIT.equip(h, u, true) end
	elseif what == "cos" then
		if u then KIT.cos(h, u) end
	end
end
-- a spot before the castle's door (the door side is +Z)
local function castleSpot()'''))
B.append(('''	local x, z, y = castleSpot()
	if not x then return end
	u.x, u.z, u.y, u.face = x, z, y, 0 -- facing the castle, as the camera first looks
''', '''	local x, z, y = castleSpot()
	if not x then return end
	-- the class of this battle is his profile's; one King at a time (the first in), the others fight as knights
	local cls = PROF.classOf(h.plr)
	if cls == "king" and M.kingH and M.kingH ~= h then
		cls = "knight"
		A.tell(h.plr, M.kingH.plr.DisplayName .. " already wears the crown: you fight as a knight")
	end
	if cls == "dragon" then
		-- the Dragon class flies the rider's dragon of the old game (NaranxiaServer's dragon code): no unit on the ground
		local d = A.dragonNew(h.plr)
		if d then
			h.cls = "dragon"
			A.units()[u.id] = nil
			u.m:Destroy()
			h.u = nil
			h.plr:SetAttribute("HeroId", 0)
			h.dr = d
			KIT.dragon(h, d)
			h.inGame = true
			M.count += 1
			h.plr:SetAttribute("InGame", true)
			h.fx, h.fz = d.x, d.z
			A.focus(h.plr, d.x, d.y, d.z)
			KIT.join(h)
			if M.session == "idle" then startBattle() end
			if M.count <= 12 then A.msg(h.plr.DisplayName .. " joins the battle on dragon wings") end
			return
		end
		cls = "knight"
	end
	if h.cls ~= cls then
		A.units()[u.id] = nil
		u.m:Destroy()
		h.cls = cls
		u = makeUnit(h, x, z)
	end
	if cls == "king" then
		M.kingH = h
		local K = A.npcKing()
		if K then A.units()[K.id] = nil; K.m:Destroy() end
	end
	u.x, u.z, u.y, u.face = x, z, y, 0 -- facing the castle, as the camera first looks
'''))
B.append(('''	h.plr:SetAttribute("InGame", true)
	focus(h, u)
	if M.session == "idle" then startBattle() end
''', '''	h.plr:SetAttribute("InGame", true)
	focus(h, u)
	KIT.join(h)
	if M.session == "idle" then startBattle() end
'''))
B.append(('''	local i = table.find(HL, h)
	if i then HL[i] = HL[#HL]; HL[#HL] = nil end
	if h.inGame then M.count -= 1 end
''', '''	local i = table.find(HL, h)
	if i then HL[i] = HL[#HL]; HL[#HL] = nil end
	leaveBattle(h)
	if h.inGame then M.count -= 1 end
	h.inGame, h.g = false, nil
'''))
B.append(('''function M.cmd(plr, op, a, b, c, d)
	local h = H[plr]
''', '''function M.cmd(plr, op, a, b, c, d)
	local h = H[plr]
	-- the profile's ops (NaranxiaProfile checks everything and answers a refusal with Fx "msg"); what changed is put on his hero
	if op == "class" or op == "node" or op == "respec" or op == "equip" or op == "buy" or op == "passclaim" then
		local what = PROF.op(plr, op, a, b)
		if what and h then refresh(h, what) end
		return
	end
'''))
B.append(('''			if now >= (h.pcd or 0) then h.pcd = now + 1.2; u.pryT = now + 0.5 end
		end
''', '''			if now >= (h.pcd or 0) then h.pcd = now + 1.2; u.pryT = now + 0.5 end
		end
		-- every other key is an ability of his class (NaranxiaClasses.ABILITIES); b = the way he looks, if the client sends it
		if a ~= "parry" then KIT.skill(h, a, b) end
'''))
B.append(('''function M.strike(u)
	if (u.cd or 0) > 0 then return end
''', '''function M.strike(u)
	if u.hk and u.hk.st then return KIT.strike(u) end -- his class's blow; below, lot 1's blow (kept for a hero without numbers)
	if (u.cd or 0) > 0 then return end
'''))
B.append(('''	h.u = nil
	local d = math.min(30, 5 + A.wave())
''', '''	h.u = nil
	KIT.fell(h, u)
	local d = math.min(30, 5 + A.wave()) * KIT.respawnK(h)
'''))
B.append(('''-- the end of a wave: the realm's tribute keeps the steward building between two short rests
function M.waveEnd(w)''', '''-- a fallen hero stands up where he fell with a share of his life (a priest's Revive, NaranxiaHeroKit)
function M.revive(h, frac)
	if not h.resp or not h.inGame or h.u or M.session ~= "run" or A.phase() == "over" then return false end
	local x, z = h.fx0, h.fz0
	if not x or not A.groundY(x, z) then return false end
	h.resp = nil
	local u = makeUnit(h, x, z)
	u.hp = math.max(1, u.max * frac)
	u.m:SetAttribute("HP", math.floor(u.hp))
	focus(h, u)
	KIT.rise(h)
	return true
end

-- the end of a wave: the realm's tribute keeps the steward building between two short rests
function M.waveEnd(w)'''))
B.append(('''	if w >= 2 then r.s += 30 + 15 * w end
end
''', '''	if w >= 2 then r.s += 30 + 15 * w end
	-- the heroes' share: xp, coins and pass xp
	local ok, e = pcall(KIT.waveEnd, w)
	if not ok then warn("NaranxiaBastion wave rewards: " .. tostring(e)) end
end
'''))
B.append(('''	local run = M.session == "run" and A.phase() ~= "over"
	for i = #HL, 1, -1 do
		local h = HL[i]
		if not h.plr.Parent then remove(h.plr)''', '''	local run = M.session == "run" and A.phase() ~= "over"
	-- the heroes' own step: xp of the kills, regeneration, breath, zones, squads (a fixed amount of work a hero)
	do
		local ok, e = pcall(KIT.tick)
		if not ok then warn("NaranxiaBastion kit: " .. tostring(e)) end
	end
	for i = #HL, 1, -1 do
		local h = HL[i]
		if not h.plr.Parent then remove(h.plr)'''))
B.append(('''					u = makeUnit(h, x, z)
					focus(h, u)
				else toLobby(h) end''', '''					u = makeUnit(h, x, z)
					focus(h, u)
					KIT.rise(h)
				else toLobby(h) end'''))
B.append(('''				if math.abs(u.x - h.fx) + math.abs(u.z - h.fz) > 24 then focus(h, u) end
			end
''', '''				if math.abs(u.x - h.fx) + math.abs(u.z - h.fz) > 24 then focus(h, u) end
			elseif h.dr and h.inGame then
				-- a dragon hero: the world streams round his dragon
				local d = h.dr
				if math.abs(d.x - h.fx) + math.abs(d.z - h.fz) > 24 then h.fx, h.fz = d.x, d.z; A.focus(h.plr, d.x, d.y, d.z) end
			end
'''))
B.append(('''	if M.session == "run" and A.phase() == "over" then
		setSession("over")
''', '''	if M.session == "run" and A.phase() == "over" then
		-- each player's own results (attribute "Results") and the profiles' save, before the clients see the session end
		local okR, eR = pcall(KIT.results)
		if not okR then warn("NaranxiaBastion results: " .. tostring(eR)) end
		setSession("over")
'''))
B.append(('''	buildLobby()
	Players.PlayerRemoving:Connect(remove)
''', '''	buildLobby()
	-- hd-revamp2: the profile and the kit; the three calls NaranxiaServer makes into the kit (damageUnit, hitDmg, kill)
	PROF.init({
		tell = A.tell,
		fx = A.fx,
		inLobby = function(plr) local h = H[plr] return h == nil or (not h.inGame and not h.resp) end,
		changed = function(plr, what) local h = H[plr] if h then refresh(h, what) end end,
	})
	KIT.init(A, M, PROF, HL)
	M.take, M.hit, M.zdead = KIT.take, KIT.hit, KIT.zdead
	Players.PlayerRemoving:Connect(remove)
'''))
edits('004-NaranxiaBastion-classes.json', 'NaranxiaBastion',
  'Heroes use their class: body, numbers and looks from NaranxiaClasses / NaranxiaHeroKit, the profile ops, abilities on "hskill", King class (one crown), Dragon class (the rider dragon), revive, rewards and results.',
  'Studio, API access on: Play, lobby, "class" op to archer, portal: the hero shoots; kill -> Profile attribute xp grows within 2 s; castle falls -> Results attribute.', B)

S = []
S.append(('''	if u.team == "player" then dmg *= (done.plate and 0.78 or 1) * (done.mail and 0.85 or 1) * ((u.cryT and u.cryT > os.clock() and u.cryW) or 1) end
''', '''	if u.team == "player" then dmg *= (done.plate and 0.78 or 1) * (done.mail and 0.85 or 1) * ((u.cryT and u.cryT > os.clock() and u.cryW) or 1) end
	if HDMG then dmg = HDMG(u, dmg) end -- HERO (NaranxiaHeroKit.take): marks, wards, shields, a hero's armour and guard
'''))
S.append(('''		if e.pryT and e.pryT > os.clock() then m *= 0.15 end -- a parried blow (game combat.js pryT)
''', '''		if e.pryT and e.pryT > os.clock() then m *= 0.15 end -- a parried blow (game combat.js pryT)
		if e.hk and HHIT then m = HHIT(u, e, m) end -- HERO (NaranxiaHeroKit.hit): block and thorns
'''))
S.append(('''		kills += 1
		if kingXpKill''', '''		kills += 1
		if HDEAD then HDEAD(u) end -- HERO (NaranxiaHeroKit.zdead): the xp of the heroes who had a hand in it
		if kingXpKill'''))
S.append(('''	if u.netT and u.netT > c then m = 0 end
''', '''	if u.hsT and u.hsT > c then m *= u.hsK end -- HERO: slowed by a hero (stat, tar, frost, roar)
	if u.hfT and u.hfT > c then m *= u.hfK end -- HERO: haste, dash
	if u.netT and u.netT > c then m = 0 end
'''))
S.append(('''		local R, bf = AUR[a.t][1], AUR[a.t][2]
''', '''		local R, bf = a.auR or AUR[a.t][1], a.auP or AUR[a.t][2] -- HERO: a hero's aura has his own radius and power (aura_radius, aura_power)
'''))
S.append(('''st.hp + 12 * 0.25''', '''st.hp + ((u.rpT and u.rpT > c and u.rpv) or 12) * 0.25'''))
S.append(('''			if u.team == "player" and not u.gar and (u.t == "bannerman" or u.t == "captain") then LITL[#LITL + 1] = { u.x, u.z, (u.t == "bannerman") and 22 or 18 } end
		end
''', '''			if u.team == "player" and not u.gar and (u.lt or u.t == "bannerman" or u.t == "captain") then LITL[#LITL + 1] = { u.x, u.z, u.lt or ((u.t == "bannerman") and 22 or 18) } end
		end
		-- HEROLIGHT: a hero with the light stat carries it (u.lt, studs); the standards heroes plant light their ground (HLIT)
		if HLIT then for _, l in ipairs(HLIT) do LITL[#LITL + 1] = l end end
'''))
S.append(('''u.t ~= "bannerman" and u.t ~= "captain" and not litAt(u.x, u.z)''', '''u.t ~= "bannerman" and u.t ~= "captain" and not u.lt and not litAt(u.x, u.z)'''))
S.append(('''	local hasKing = false
''', '''	local hasKing = (BASTION and BASTION.kingH ~= nil) or false -- HERO: a King-class hero wears the crown (even while he waits to rise): no heir
'''))
S.append(('''	for _, d in ipairs(dragons or {}) do
		if d.plr and d.plr.Parent then
			local p = drProg(d.plr)
			local k = d.k or 0''', '''	for _, d in ipairs(dragons or {}) do
		if d.plr and d.plr.Parent and not d.cls then -- a Dragon-class hero's progress is his profile's (NaranxiaProfile), not the old rider's
			local p = drProg(d.plr)
			local k = d.k or 0'''))
S.append(('''		if op == "play" or op == "hdrive" or op == "hplay" or op == "hskill" or op == "hleave" then BASTION.cmd(plr, op, a, b, c, d) return end
''', '''		if op == "play" or op == "hdrive" or op == "hplay" or op == "hskill" or op == "hleave" or HOPS[op] then BASTION.cmd(plr, op, a, b, c, d) return end
		-- a Dragon-class hero flies the rider's dragon: its two ops pass ("dg" flight, aim and held fire; "dgs" the dive)
		if (op == "dg" or op == "dgs") and plr:GetAttribute("Dragon") then
			if op == "dg" then dragonInput(plr, a, b, c) else dragonSkill(plr, a) end
			return
		end
'''))
S.append(('''		tell = function(plr, t) Fx:FireClient(plr, "msg", t) end,
''', '''		tell = function(plr, t) Fx:FireClient(plr, "msg", t) end,
		-- hd-revamp2 (classes, abilities, profile): what NaranxiaHeroKit and NaranxiaProfile need of the simulation
		fx = function(plr, ...) Fx:FireClient(plr, ...) end,
		fxAll = function(...) Fx:FireAllClients(...) end,
		sfx = sfx, buffMul = buffMul,
		-- the kingdom's men inside a square (the tick's grid; the list is shared with zbox: copy it before the next call)
		pbox = function(x, z, h) return GRIDBOX(PG, x, z, h) end,
		znear = function(x, z, r) return GRIDNEAR(ZG, x, z, r, nil, true) end,
		npcKing = function() for _, u in pairs(units) do if u.t == "king" and u.team == "player" and not u.owner then return u end end end,
		setLights = function(t) HLIT = t end,
		-- a wall piece that stands for a while (the King's Rampart, one piece): refused on a building or off the land
		tempWall = function(x, z, rot, life, hp)
			x, z = math.floor(x / 4 + 0.5) * 4, math.floor(z / 4 + 0.5) * 4
			local y = groundY(x, z)
			if not y or not B.wall then return false end
			for _, s in pairs(structs) do if math.abs(s.x - x) < s.half + 2 and math.abs(s.z - z) < s.half + 2 then return false end end
			local ok, st = pcall(addStruct, "wall", x, z, y, true, rot)
			if not (ok and st) then return false end
			st.tmp = true
			if hp and hp > 0 then st.max = math.floor(hp); st.hp = st.max; st.m:SetAttribute("MaxHP", st.max); st.m:SetAttribute("HP", st.hp) end
			tempWalls[#tempWalls + 1] = { s = st, t = os.clock() + life }
			return true
		end,
		-- the Dragon class: the rider's dragon without the old role's own progress, one for each such hero
		dragonNew = function(plr)
			if not castle or structs[castle.id] ~= castle then return nil end
			for _, d in ipairs(dragons) do if d.plr == plr then return d end end
			local d = newDragon(plr)
			d.cls = true
			plr:SetAttribute("Dragon", true)
			return d
		end,
		dragonDrop = function(plr)
			for i = #dragons, 1, -1 do
				local d = dragons[i]
				if d.plr == plr then d.m:Destroy(); table.remove(dragons, i) end
			end
			if plr.Parent then plr:SetAttribute("Dragon", false) end
		end,
'''))
S.append(('''	BASTION.init(BAPI)
''', '''	-- the profile's ops NaranxiaBastion takes besides the hero's own (CMDH)
	HOPS = { class = true, node = true, respec = true, equip = true, buy = true, passclaim = true }
	BASTION.init(BAPI)
	-- the kit's three hooks: damageUnit, hitDmg, kill
	HDMG, HHIT, HDEAD = BASTION.take, BASTION.hit, BASTION.zdead
'''))
edits('005-NaranxiaServer-kit.json', 'NaranxiaServer',
  'Hooks for the classes: three calls into the kit (damage taken, a blow on a hero, a kill), hero slow / haste in spdMul, hero aura and light, the engineer\'s held repair, no heir while a King-class hero holds the crown, the Dragon class on the rider dragon, the new ops through CMDH, more of the api. No new top-level local.',
  'Studio console at start: no error from NaranxiaServer; `print(HDMG, HHIT, HDEAD, HOPS)` in the server command bar gives three functions and a table.', S)
