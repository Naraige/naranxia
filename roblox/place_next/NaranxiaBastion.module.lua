--!nocheck
-- NaranxiaBastion ("Heroes of the bastion", lots 1 and 2): the session loop of the whole server, the lobby, the players' heroes and the
-- steward who runs the kingdom in their place. NaranxiaServer keeps the simulation and hands this module what it needs (init(api)):
-- nothing here reads the server's locals. The server calls back: cmd (the players' hero ops), strike (a hero's blow, inside its tick),
-- died (a hero fell), waveEnd, and reads zk / zh / zcap when it rolls a wave.
-- Cost: every player is one record and one unit; all loops below do a fixed amount of work per player and never look at every unit.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
-- hd-revamp2: the classes (NaranxiaClasses), the saved profile (NaranxiaProfile) and what makes a hero his class (NaranxiaHeroKit)
local SSS = game:GetService("ServerScriptService")
-- ROOMS: where a hero may walk in the lobby (the yard, the gates, the halls and rooms behind the walls)
local LWALK = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaLobbyWalk"))
local CLS = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaClasses"))
local PROF = require(SSS:WaitForChild("NaranxiaProfile"))
local KIT = require(SSS:WaitForChild("NaranxiaHeroKit"))
local STW = require(SSS:WaitForChild("NaranxiaSteward")) -- hd-heroes3: the army, the King, the villagers and the works of the kingdom run themselves

local M = {
	kingH = nil, -- the hero who wears the crown in this battle (King class): the kingdom's own King stands down while he does
	zk = 1, -- how many more of the dead a wave brings (read by startWave)
	zh = 1, -- how much more life each of them has
	zcap = 400, -- the most dead alive at once, whatever the number of players (the game's own cap is 720)
	count = 0, -- heroes in the battle
	session = "boot", -- boot, idle (kingdom ready, nobody in), run, over (results), regen (a new world is made)
}
local A, State -- the server's api and the shared State instance

-- ===== numbers to tune =====
local START_DELAY = 20 -- seconds between the first hero entering and the first wave
local REST = 45 -- seconds between two waves (the RTS gave ten minutes to build; the steward needs no such time)
local RESULTS = 10 -- seconds of results before everyone goes back to the lobby
local HERO_HP = 3 -- a hero has three times the life of the same soldier
local HERO_REGEN = 0.08 -- KIDS (was 0.03): of his life a second, three seconds (was six) after his last blow given or taken
local HERO_REST = 3 -- KIDS: seconds without a blow given or taken before his life comes back (was 6)
local EARLY = { 0.5, 0.75, 0.95, 1, 1 } -- KIDS: the size of the first waves (the game's rules gave 1.15, 1.05, 0.95, 1, 1): the first two are small
local LOBBY = Vector3.new(2400, 300, 0) -- the courtyard's floor centre, far from the island (which lies within 1100 studs of the origin)
local LX, LZ = 45, 33 -- half sizes of the floor a hero can walk
local PORTAL_R = 4.5 -- a hero this close to the portal's centre goes through
local PORTAL_Z = -19 -- LOBBYFLOW: the portal stands before the throne, north of the yard's centre (NaranxiaLobby.PORTAL_Z)
local HCLASS = { knight = true, archer = true, spearman = true, bannerman = true, captain = true, engineer = true, scout = true, king = true }

local H = {} -- player -> hero record
local HL = {} -- the same records as a list (swap-removed)
local portalL -- the portal's text
local overT = 0

local function fin(v, lim) return type(v) == "number" and v > -(lim or 4000) and v < (lim or 4000) end
local function snap(v) return math.floor(v / 4 + 0.5) * 4 end
local function setSession(s)
	M.session = s
	State:SetAttribute("Session", s)
end
local function tell(h, t)
	local now = os.clock()
	if now - (h.tellT or 0) < 3 then return end
	h.tellT = now
	A.tell(h.plr, t)
end

-- ===== the lobby: an enclosed courtyard with a throne, a portal and four stands, built of blocks like the game's buildings =====
local function buildLobby()
	local old = workspace:FindFirstChild("NaranxiaLobby")
	if old then old:Destroy() end
	local L = Instance.new("Model")
	L.Name = "NaranxiaLobby"
	L.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local STONE, STONE2, DARK = Color3.fromRGB(140, 132, 120), Color3.fromRGB(122, 112, 98), Color3.fromRGB(84, 78, 72)
	local WOOD, BLUE, GOLD, PURPLE = Color3.fromRGB(150, 110, 70), Color3.fromRGB(56, 92, 190), Color3.fromRGB(232, 196, 90), Color3.fromRGB(150, 70, 230)
	local function blk(x, y, z, sx, sy, sz, col, mat)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanTouch = false; p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Color = col
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = CFrame.new(LOBBY.X + x, LOBBY.Y + y, LOBBY.Z + z)
		p.Parent = L
		return p
	end
	local function sign(part, text, sub, w, hgt, up)
		local g = Instance.new("BillboardGui")
		g.Size = UDim2.new(w, 0, hgt, 0); g.StudsOffset = Vector3.new(0, up, 0); g.MaxDistance = 260; g.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, sub and 0.58 or 1, 0); t.BackgroundTransparency = 1; t.Font = Enum.Font.Arcade; t.TextScaled = true
		t.TextColor3 = GOLD; t.TextStrokeTransparency = 0.2; t.Text = text; t.Parent = g
		local s
		if sub then
			s = Instance.new("TextLabel")
			s.Position = UDim2.new(0, 0, 0.6, 0); s.Size = UDim2.new(1, 0, 0.4, 0); s.BackgroundTransparency = 1; s.Font = Enum.Font.Arcade; s.TextScaled = true
			s.TextColor3 = Color3.new(1, 1, 1); s.TextStrokeTransparency = 0.2; s.Text = sub; s.Parent = g
		end
		g.Parent = part
		return t, s
	end
	-- floor: stripes of two stones, eight studs wide, and a blue carpet from the gate side to the throne
	for i = -6, 6 do blk(i * 8, -2, 0, 8, 4, 80, (i % 2 == 0) and STONE or STONE2) end
	blk(0, 0.1, -4, 10, 0.2, 60, BLUE)
	blk(-5.5, 0.1, -4, 1, 0.24, 60, GOLD)
	blk(5.5, 0.1, -4, 1, 0.24, 60, GOLD)
	-- walls, their darker foot and their merlons
	blk(0, 12, -42, 112, 24, 4, STONE2) blk(0, 12, 42, 112, 24, 4, STONE2)
	blk(-54, 12, 0, 4, 24, 80, STONE2) blk(54, 12, 0, 4, 24, 80, STONE2)
	blk(0, 2, -39.5, 104, 4, 1, DARK) blk(0, 2, 39.5, 104, 4, 1, DARK)
	blk(-51.5, 2, 0, 1, 4, 78, DARK) blk(51.5, 2, 0, 1, 4, 78, DARK)
	for i = -6, 6 do blk(i * 8, 26, -42, 4, 4, 4, STONE) blk(i * 8, 26, 42, 4, 4, 4, STONE) end
	for j = -4, 4 do blk(-54, 26, j * 8, 4, 4, 4, STONE) blk(54, 26, j * 8, 4, 4, 4, STONE) end
	-- four corner towers under blue roofs (every roof of a kingdom wears its colour)
	for _, c in ipairs({ { -54, -42 }, { 54, -42 }, { -54, 42 }, { 54, 42 } }) do
		blk(c[1], 16, c[2], 12, 32, 12, STONE)
		blk(c[1], 33, c[2], 16, 2, 16, BLUE)
		blk(c[1], 36, c[2], 10, 4, 10, BLUE)
		blk(c[1], 40, c[2], 4, 4, 4, BLUE)
	end
	-- the throne on its steps, two banners of cloth behind it (patterns only)
	blk(0, 1, -32, 40, 2, 14, STONE) blk(0, 3, -34, 28, 2, 10, STONE2)
	blk(0, 6, -35, 6, 4, 5, GOLD) blk(0, 12, -37, 6, 12, 1.5, BLUE) blk(-3.5, 8, -35, 1, 4, 5, GOLD) blk(3.5, 8, -35, 1, 4, 5, GOLD)
	for _, bx in ipairs({ -14, 14 }) do
		blk(bx, 23, -39.6, 6, 0.6, 0.6, WOOD)
		blk(bx, 16, -39.7, 5, 13, 0.3, BLUE)
		blk(bx, 16, -39.5, 1.2, 13, 0.3, GOLD)
		blk(bx, 20, -39.5, 5, 1.2, 0.3, GOLD)
	end
	-- the portal in the middle: dark posts, a lintel, a pane of light (heroes walk into it)
	blk(-6, 9, PORTAL_Z, 3, 18, 3, DARK) blk(6, 9, PORTAL_Z, 3, 18, 3, DARK) blk(0, 19.5, PORTAL_Z, 15, 3, 3, DARK) blk(0, 0.4, PORTAL_Z, 15, 0.8, 5, DARK)
	local pane = blk(0, 9.4, PORTAL_Z, 9, 17.2, 0.6, PURPLE, Enum.Material.Neon)
	pane.Transparency = 0.35; pane.CanCollide = false; pane.CanQuery = false; pane.Name = "Portal"
	local pl = Instance.new("PointLight"); pl.Color = PURPLE; pl.Range = 28; pl.Brightness = 1.4; pl.Parent = pane
	local top = blk(0, 22, PORTAL_Z, 1, 1, 1, DARK)
	top.Transparency = 1; top.CanCollide = false; top.CanQuery = false
	local t1, t2 = sign(top, "PLAY", "Walk in!", 30, 7, 5)
	portalL = t2
	-- the four stands of the next lots (armoury, skill wheel, wardrobe, pass): a counter, a coloured block, a name
	for _, s in ipairs({ { -44, -14, "Armoury", Color3.fromRGB(190, 70, 60) }, { 44, -14, "Skill wheel", Color3.fromRGB(90, 190, 110) },
		{ -44, 16, "Wardrobe", Color3.fromRGB(210, 150, 60) }, { 44, 16, "Pass", Color3.fromRGB(120, 150, 240) } }) do
		blk(s[1], 2, s[2], 6, 4, 12, WOOD)
		blk(s[1], 4.3, s[2], 7, 0.6, 13, DARK)
		local b = blk(s[1], 6.6, s[2], 3, 4, 3, s[4])
		sign(b, s[3], "", 16, 5, 6)
	end
	-- torches along the walls: the courtyard is lit at night
	for _, p in ipairs({ { -50, -28 }, { -50, 0 }, { -50, 28 }, { 50, -28 }, { 50, 0 }, { 50, 28 }, { -26, -38 }, { 26, -38 }, { -26, 38 }, { 26, 38 } }) do
		blk(p[1], 7, p[2], 1, 6, 1, WOOD)
		local f = blk(p[1], 10.7, p[2], 1.4, 1.4, 1.4, Color3.fromRGB(255, 190, 90), Enum.Material.Neon)
		local l = Instance.new("PointLight"); l.Color = Color3.fromRGB(255, 200, 130); l.Range = 44; l.Brightness = 1.3; l.Parent = f
	end
	L.Parent = workspace
end

-- hd-lobby2: the courtyard is built by the module NaranxiaLobby (ServerScriptService): same place, same walk, same portal and stands.
-- The plain yard above stays as the fallback when the module is missing or fails.
local function buildLobby2()
	local ok, e = pcall(function()
		local mod = require(SSS:WaitForChild("NaranxiaLobby", 5))
		local _, label = mod.build(LOBBY)
		if not label then error("no portal label") end
		portalL = label
	end)
	if not ok then
		warn("NaranxiaBastion lobby2: " .. tostring(e))
		buildLobby()
	end
end

-- GAMESTYLE (the King: "respecte le style du jeu et des characters dans le lobby"): the lobby's people are the game's own units
-- (NaranxiaLobby.NPCS: the King on his throne, his guards, the smith, the gate's spearmen...), spawned as a hero's body is and kept
-- out of the simulation: nothing sees them, nothing moves them. Looked at now and then: one that is gone is put back.
local LFOLK = {}
local function lobbyFolk()
	local tpl = game:GetService("ReplicatedStorage"):FindFirstChild("Naranxia")
	tpl = tpl and tpl:FindFirstChild("UnitTpl")
	if not tpl then return end -- the units' own looks are not there yet
	local okm, mod = pcall(function() return require(SSS:FindFirstChild("NaranxiaLobby")) end)
	local list = okm and type(mod) == "table" and mod.NPCS
	local Lm = workspace:FindFirstChild("NaranxiaLobby")
	if type(list) ~= "table" or not Lm then return end
	-- ROOMS: the yard's people, then the rooms' (every class, the helmets and capes worn, the classes the pass gives)
	if type(mod.ROOMFOLK) == "table" and #mod.ROOMFOLK > 0 then
		local all = table.clone(list)
		for _, n in ipairs(mod.ROOMFOLK) do all[#all + 1] = n end
		list = all
	end
	for i, n in ipairs(list) do
		local u = LFOLK[i]
		if not (u and u.m and u.m.Parent) and A.U[n[1]] and tpl:FindFirstChild(n[1]) then
			local ok, e = pcall(function()
				local x, z = LOBBY.X + n[2], LOBBY.Z + n[3]
				local nu = A.spawnUnit(n[1], x, z, "player", 1)
				A.units()[nu.id] = nil
				nu.x, nu.z, nu.y, nu.face = x, z, LOBBY.Y + (n[5] or 0), n[4] or 0
				nu.m:SetAttribute("Lobby", true)
				if type(n[6]) == "table" then for k, v in pairs(n[6]) do nu.m:SetAttribute(k, v) end end
				nu.m:PivotTo(CFrame.new(nu.x, nu.y, nu.z) * CFrame.Angles(0, nu.face, 0))
				LFOLK[i] = nu
			end)
			if not ok then warn("NaranxiaBastion lobby folk: " .. tostring(e)) return end
		end
	end
end
-- where the n-th hero stands when he comes to the lobby: LOBBYFLOW, the arrival plaza by the south gate, 16 abreast and six rows
-- deep (96 places, then round again), the first ones in the middle; they face north, the avenue and the portal
local slotN = 0
local function slotPos()
	slotN = (slotN + 1) % 96
	local i = slotN % 16
	return ((i % 2 == 0) and 1 or -1) * (i // 2 + 0.5) * 4, 8 + (slotN // 16) * 3 -- VIEW5000: 26 studs before the south wall, the view sits back
end

-- ===== heroes =====
-- the body of a class: the unit of the game it is drawn as (mage and priest wear the envoy's robe; a dragon stands as a knight in the lobby)
local function bodyOf(cls)
	local c = CLS.CLASSES[cls]
	local t = c and c.unit or "knight"
	if cls == "dragon" and A.U.captain then t = "captain" end -- RIDERSHOWN: in the lobby the Dragon class is its rider, the game's Captain
	if not A.U[t] then t = "knight" end
	return t
end
-- HMOVE: a hero walks on his player's own machine (NaranxiaKing) and tells the server where he stands (op "hmove"). Whenever the server
-- itself puts him somewhere (a new body, the portal, the lobby, a spot it refused) it says so: HeroAt (the spot), HeroAtF (his facing)
-- and HeroAtN (a count: the client starts again from HeroAt when it changes). HeroSpd is how fast he may walk now (studs a second).
local function heroSpd(h, u)
	-- QUICKMARCH (the King: "ajoute une marche rapide"): Shift held, he hurries: 1.6 times his pace in the lobby, 1.3 in the battle,
	-- where a blow stops it for 1.5 s
	local run = h.run and (not h.inGame or os.clock() > (h.runB or 0))
	local sp = u.d.spd * ((A.spdMul and A.spdMul(u)) or 1) * (run and (h.inGame and 1.3 or 1.6) or 1)
	if u.m and u.m:GetAttribute("Run") ~= (run or nil) then u.m:SetAttribute("Run", run or nil) end
	local r = math.floor(sp * 10 + 0.5) / 10
	if h.spA ~= r then h.spA = r; h.plr:SetAttribute("HeroSpd", r) end
	return sp
end
local function heroAt(h, u)
	local p = h.plr
	p:SetAttribute("HeroAt", Vector3.new(u.x, u.y, u.z))
	p:SetAttribute("HeroAtF", u.face or 0)
	p:SetAttribute("HeroAtN", (p:GetAttribute("HeroAtN") or 0) + 1)
	h.mT, h.al = os.clock(), 6
	u.cown = true -- his machine walks him from the first step (a dash before any step is his machine's too)
	h.spA = nil
	heroSpd(h, u)
end
local function makeUnit(h, x, z)
	-- h.cls: the class this unit is made for (the battle's, set by enter; else his profile's). Its numbers and looks are KIT.equip's.
	local cls = h.cls or PROF.classOf(h.plr)
	h.cls = cls
	local u = A.spawnUnit(bodyOf(cls), x, z, "player", 1)
	u.owner = h.plr.UserId
	u.hk = h
	u.m:SetAttribute("Owner", u.owner)
	u.m:SetAttribute("Hero", h.plr.DisplayName)
	-- his player's name over his head, read from near (the box of a unit is hidden by the clients, its children are not)
	local pp = u.m.PrimaryPart
	if pp then
		local g = Instance.new("BillboardGui")
		g.Name = "HeroName"; g.Size = UDim2.new(0, 170, 0, 20); g.MaxDistance = 110; g.LightInfluence = 0
		g.StudsOffsetWorldSpace = Vector3.new(0, 13.5 + pp.PivotOffset.Position.Y, 0) -- 13.5 studs over his feet (the pivot)
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, 0, 1, 0); t.BackgroundTransparency = 1; t.Font = Enum.Font.Arcade; t.TextSize = 15
		t.TextColor3 = Color3.fromRGB(255, 236, 170); t.TextStrokeTransparency = 0.25; t.Text = h.plr.DisplayName; t.Parent = g
		g.Parent = pp
	end
	h.u = u
	KIT.equip(h, u)
	-- (RIDERSHOWN: no dragon perched in the lobby any more; the rider stands there, his dragon waits for the battle)
	h.plr:SetAttribute("HeroId", u.id)
	h.plr:SetAttribute("Respawn", 0)
	heroAt(h, u)
	return u
end
-- hd-perf3: a unit's life, blow and walking flag go through NaranxiaServer's helpers (NaranxiaNet packs them for the clients);
-- without them the attributes are written as before
local function uhp(u) if A.hp then A.hp(u) else u.m:SetAttribute("HP", math.floor(u.hp)) end end
local function setW(u, on)
	if u.aW ~= on then
		if A.walk then A.walk(u, on) else u.aW = on; u.m:SetAttribute("W", on) end
	end
end
local function focus(h, u)
	h.fx, h.fz = u.x, u.z
	A.focus(h.plr, u.x, u.y, u.z)
end
-- what a hero holds in a battle goes when he leaves it: his squad and grounds, the crown, his dragon
local function leaveBattle(h)
	KIT.leave(h)
	if M.kingH == h then
		M.kingH = nil
		-- the crown goes back to the kingdom's own King (while a battle runs he comes out of the castle, as an heir does)
		local c = A.castle()
		-- NOMEN: the kingdom has no King of its own any more (the King: no base units at the castle); nothing comes back
		if false and c and M.session == "run" and A.phase() ~= "over" and not A.npcKing() then A.spawnUnit("king", c.x, c.z + c.half + 6, "player") end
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
	u.x, u.z, u.y, u.face = x, z, LOBBY.Y, 0
	u.hp = u.max
	uhp(u)
	u.drive, u.strikeReq, u.faceReq, u.target, u.pryT = nil, nil, nil, nil, nil
	A.place(u)
	heroAt(h, u)
	setW(u, false)
	if h.inGame then h.inGame = false; M.count -= 1 end
	h.resp = nil
	h.plr:SetAttribute("InGame", false)
	focus(h, u)
end
-- his profile changed (NaranxiaProfile's ops, or its load): "class" a new body in the lobby, "build" new numbers, "cos" new looks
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
		heroAt(h, u)
		setW(u, false)
		focus(h, u)
	elseif what == "build" then
		-- QAFIX: a fallen hero waiting to rise has no unit (h.u nil): KIT.equip indexed it; he is equipped when he rises (makeUnit)
		if h.dr then KIT.dragon(h, h.dr) elseif u then KIT.equip(h, u, true) end
	elseif what == "cos" then
		if u then KIT.cos(h, u) end
	end
end
-- a spot before the castle's door (the door side is +Z)
local function castleSpot()
	local c = A.castle()
	if not c then return nil end
	for _ = 1, 8 do
		local x, z = c.x + math.random(-26, 26), c.z + c.half + 20 + math.random(0, 16) -- clear of the King and his guard at the door
		local y = A.groundY(x, z)
		if y then return x, z, y end
	end
	local x, z = c.x, c.z + c.half + 6
	return x, z, A.groundY(x, z) or c.y
end
local function startBattle()
	A.setStarted(true)
	A.setTimer(START_DELAY)
	-- a first store for the steward (the game starts a kingdom with gold and food only)
	local r = A.res()
	r.w += 120
	r.s += 40
	A.CFG.EARLY = EARLY -- KIDS: small first waves (set again here: a reload of the rules would bring the game's own back)
	State:SetAttribute("CastleLife", 100)
	State:SetAttribute("Horde", nil)
	setSession("run")
	A.banner("THE HORDE IS COMING", "The first wave in " .. START_DELAY .. " seconds")
end
-- through the portal (or the Play button): onto the map before the castle; the first hero in starts the battle's clock
local function enter(h)
	local u = h.u
	if not u or h.inGame then return end
	if M.session ~= "idle" and M.session ~= "run" then tell(h, "The portal is closed: a new world is rising") return end
	local x, z, y = castleSpot()
	if not x then return end
	-- the class of this battle is his profile's; one King at a time (the first in), the others fight as knights
	local cls = PROF.classOf(h.plr)
	if cls == "king" and M.kingH and M.kingH ~= h then
		cls = "knight"
		A.tell(h.plr, M.kingH.plr.DisplayName .. " already wears the crown: you fight as a Knight")
	end
	if cls == "dragon" then
		-- the Dragon class flies the rider's dragon of the old game (NaranxiaServer's dragon code): no unit on the ground
		local d = A.dragonNew(h.plr)
		if d then
			h.cls = "dragon"
			A.units()[u.id] = nil
			u.m:Destroy()
			h.u = nil
			h.dr = d
			KIT.dragon(h, d)
			-- hd-heroes3: the dragon is his hero (its model carries the Id): life bar, kills and abilities of the hero HUD work for it
			h.plr:SetAttribute("HeroId", d.id or 0)
			h.plr:SetAttribute("Respawn", 0)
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
	u.hp = u.max
	uhp(u)
	u.drive, u.strikeReq, u.faceReq = nil, nil, nil
	A.units()[u.id] = u
	A.place(u)
	heroAt(h, u)
	setW(u, false)
	h.inGame = true
	M.count += 1
	h.plr:SetAttribute("InGame", true)
	focus(h, u)
	KIT.join(h)
	if M.session == "idle" then startBattle() end
	if M.count <= 12 then A.msg(h.plr.DisplayName .. " joins the battle") end
end
local function remove(plr)
	local h = H[plr]
	if not h then return end
	H[plr] = nil
	local i = table.find(HL, h)
	if i then HL[i] = HL[#HL]; HL[#HL] = nil end
	leaveBattle(h)
	if h.inGame then M.count -= 1 end
	h.inGame, h.g = false, nil
	local u = h.u
	if u then
		A.units()[u.id] = nil
		if u.m then u.m:Destroy() end
	end
	h.u = nil
	if plr.Parent then plr:SetAttribute("HeroId", 0); plr:SetAttribute("InGame", false); plr:SetAttribute("Respawn", 0) end
end

-- the players' ops (NaranxiaServer's CMDH hands them over; it already counted them: 60 a second at most for one player)
function M.cmd(plr, op, a, b, c, d)
	local h = H[plr]
	-- the profile's ops (NaranxiaProfile checks everything and answers a refusal with Fx "msg"); what changed is put on his hero
	if op == "class" or op == "node" or op == "respec" or op == "equip" or op == "buy" or op == "passclaim" or op == "hxp" or op == "daily" or op == "intro" then
		local what = PROF.op(plr, op, a, b)
		if what and h then refresh(h, what) end
		return
	end
	if op == "play" then
		-- Play on the title: the player comes to the lobby as his hero
		if not h then
			h = { plr = plr, k = 0, kA = 0, dT = 0, fx = 0, fz = 0 }
			H[plr] = h
			HL[#HL + 1] = h
			plr:SetAttribute("Kills", 0)
		end
		if not h.u and not h.resp then toLobby(h) end
		return
	end
	if not h then return end
	if op == "hdrive" then
		-- the walk of his hero: a direction on the ground, a blow, the way he looks when he strikes. Read 20 times a second at most.
		local now = os.clock()
		if now - h.dT < 0.05 then return end
		h.dT = now
		local u = h.u
		if not u then return end
		local vx, vz = fin(a, 2) and a or 0, fin(b, 2) and b or 0
		local l = math.sqrt(vx * vx + vz * vz)
		if l > 1 then vx, vz = vx / l, vz / l end
		local dr = u.drive
		if not dr then dr = { x = 0, z = 0, t = 0 }; u.drive = dr end
		dr.x, dr.z, dr.t = vx, vz, now
		if c == true and h.inGame then
			u.strikeReq = true
			if fin(d, 1000) then u.faceReq = d end
		end
	elseif op == "hmove" then
		-- HMOVE: where his hero stands on his own machine, ten times a second while it moves: a = x, b = z, c = the way it faces,
		-- d = a blow is asked (towards c). Checked: no faster than he may walk (with room for the network) and, in the battle, on
		-- ground a man can stand on; a spot refused is answered by the true one (heroAt).
		local now = os.clock()
		local u = h.u
		if not u or not fin(a, 1e5) or not fin(b, 1e5) then return end
		if now - h.dT < 0.03 then return end
		h.dT = now
		u.cown = true
		local sp = heroSpd(h, u)
		if sp >= (h.spH or 0) then h.spH, h.spT = sp, now + 1.5 elseif now > (h.spT or 0) then h.spH = sp end
		local top = h.spH
		h.al = math.min(top * 1.5 + 6, (h.al or 6) + top * 1.3 * math.min(1, now - (h.mT or now)))
		h.mT = now
		local x, z = a, b
		if not h.inGame then
			local lx, lz = LWALK.clamp(x - LOBBY.X, z - LOBBY.Z)
			x, z = LOBBY.X + lx, LOBBY.Z + lz
		end
		local dx, dz = x - u.x, z - u.z
		local dd = math.sqrt(dx * dx + dz * dz)
		if dd > 0.01 then
			if dd > h.al then heroAt(h, u) return end
			local y = u.y
			if h.inGame then
				y = A.groundY(x, z)
				if not y or math.abs(y - u.y) > 12.5 then heroAt(h, u) return end
			end
			h.al = h.al - dd
			u.x, u.z, u.y = x, z, y
			u.cmT = now
		end
		if fin(c, 1000) then u.face = c end
		u.drive, u.order, u.target, u.attackOrder = nil, nil, nil, nil
		A.place(u)
		if d == true and h.inGame then
			u.strikeReq = true
			if fin(c, 1000) then u.faceReq = c end
			h.runB = now + 1.5
		end
		if not h.inGame and (u.x - LOBBY.X) ^ 2 + (u.z - LOBBY.Z - PORTAL_Z) ^ 2 < PORTAL_R * PORTAL_R then
			if M.session == "idle" or M.session == "run" then enter(h)
			elseif now > (h.pcT or 0) then h.pcT = now + 3; tell(h, "The portal is closed: a new world is rising") end
		end
	elseif op == "hplay" then
		enter(h)
	elseif op == "hskill" then
		-- lot 1 knows one skill, the guard of every class (the King's parry): blows on him do 15 % for half a second, 1.2 s apart
		local u = h.u
		if a == "parry" and u and h.inGame then
			local now = os.clock()
			if now >= (h.pcd or 0) then h.pcd = now + 1.2; u.pryT = now + 0.5 end
		end
		-- every other key is an ability of his class (NaranxiaClasses.ABILITIES); b = the way he looks, if the client sends it
		if a ~= "parry" then KIT.skill(h, a, b) end
		if h.u then heroSpd(h, h.u) end -- a dash, a haste: his machine walks him at the new speed at once
	elseif op == "hrun" then
		-- QUICKMARCH: Shift down or up on his machine
		if h then h.run = a == true; if h.u then heroSpd(h, h.u) end end
	elseif op == "hemote" then
		-- CHEER (100 players' wishes: "an emote in the lobby"): his hero cheers; every machine sees it (attribute Emote counts up), one in 2 s
		local u = h and h.u
		local now = os.clock()
		if u and u.m and now > (h.emT or 0) then
			h.emT = now + 2
			u.m:SetAttribute("Emote", (u.m:GetAttribute("Emote") or 0) + 1)
		end
	elseif op == "hleave" then
		-- back to the title screen: his hero leaves the world
		remove(plr)
	end
end

-- a hero's blow, called by the server's tick for a hero who asked to strike (the grid of the dead is this tick's):
-- a sweep before him for the classes that fight hand to hand (the third blow in a row is wider and harder), one arrow for the others
local HIT = {}
function M.strike(u)
	if u.hk and u.hk.st then KIT.strike(u) return KIT.flush(u.hk) end -- his class's blow (and what it hit, to his screen); below, lot 1's blow (kept for a hero without numbers)
	if (u.cd or 0) > 0 then return end
	local d, h = u.d, u.hk
	local now = os.clock()
	if u.faceReq then u.face = u.faceReq; u.faceReq = nil end
	u.cmb = (now - (u.cmbT or -9) < d.cdt + 1.2) and (((u.cmb or 0) % 3) + 1) or 1
	local ch = u.cmb == 3
	u.cmbT, u.cd, u.ftT = now, d.cdt, now
	if A.atk then A.atk(u) else u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1) end
	local fx, fz = -math.sin(u.face), -math.cos(u.face)
	local U = A.units()
	if d.ranged then
		local rng = d.rng + d.r
		local best, bd = nil, rng * rng
		for _, z in ipairs(A.zbox(u.x + fx * rng * 0.5, u.z + fz * rng * 0.5, rng * 0.5 + 8)) do
			local dx, dz = z.x - u.x, z.z - u.z
			local d2 = dx * dx + dz * dz
			if d2 < bd and dx * fx + dz * fz > 0.5 * math.sqrt(d2) then best, bd = z, d2 end
		end
		if best then
			A.arrow(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(best.x, best.y + 2, best.z))
			best.lastBy = u.t
			A.damageUnit(best, A.hitDmg(u, best, false) * 1.5)
			if h and not U[best.id] then h.k += 1 end
		end
		return
	end
	local reach = d.rng + d.r
	local px, pz = u.x + fx * (reach + 1.2), u.z + fz * (reach + 1.2)
	local R = (reach + 2.4) * (ch and 1.35 or 1)
	local mul = ch and 1.6 or 1
	local n = 0
	for i, z in ipairs(A.zbox(px, pz, R)) do HIT[i] = z; n = i end
	for i = 1, n do
		local z = HIT[i]
		HIT[i] = nil
		if U[z.id] and (z.x - px) ^ 2 + (z.z - pz) ^ 2 < R * R then
			z.lastBy = u.t
			A.damageUnit(z, A.hitDmg(u, z, false) * mul)
			if h and not U[z.id] then h.k += 1 end
		end
	end
end

-- a hero fell (the server's kill): he comes back at the castle after 3 s and half a second more a wave, 12 at most (KIDS: was 5 + 1 a wave, 30 at most)
function M.died(u)
	local h = u.hk
	if not h or h.u ~= u then return end
	h.u = nil
	KIT.fell(h, u)
	local d = CLS.respawnTime(A.wave(), (h.st and h.st.respawn) or 0)
	h.resp = os.clock() + d
	h.plr:SetAttribute("HeroId", 0)
	h.plr:SetAttribute("Respawn", workspace:GetServerTimeNow() + d)
end

-- a fallen hero stands up where he fell with a share of his life (a priest's Revive, NaranxiaHeroKit)
function M.revive(h, frac)
	if not h.resp or not h.inGame or h.u or M.session ~= "run" or A.phase() == "over" then return false end
	local x, z = h.fx0, h.fz0
	if not x or not A.groundY(x, z) then return false end
	h.resp = nil
	local u = makeUnit(h, x, z)
	u.hp = math.max(1, u.max * frac)
	uhp(u)
	focus(h, u)
	KIT.rise(h)
	return true
end

-- the end of a wave: the realm's tribute keeps the steward building between two short rests
function M.waveEnd(w)
	local r = A.res()
	r.g += 40 + 10 * w
	r.w += 70 + 20 * w
	r.f += 20 + 5 * w
	if w >= 2 then r.s += 30 + 15 * w end
	-- the heroes' share: xp, coins and pass xp
	local ok, e = pcall(KIT.waveEnd, w)
	if not ok then warn("NaranxiaBastion wave rewards: " .. tostring(e)) end
end

-- KIDS: what the clients' arrow and castle bar read when the world streamed round the hero does not show it: the spot of the dead nearest
-- the castle ("Horde", snapped to 8 studs, nil when none) and the castle's life in hundredths ("CastleLife"). NaranxiaServer's tick calls
-- it four times a second with its list of the dead; every other call does the work: one pass over that list.
local hordeN = 0
function M.horde(Z)
	hordeN += 1
	if hordeN % 2 == 1 then return end
	local c = A.castle()
	if not c then return end
	local life = math.clamp(math.ceil((c.hp or 0) / math.max(1, c.max or 1) * 100), 0, 100)
	if State:GetAttribute("CastleLife") ~= life then State:SetAttribute("CastleLife", life) end
	local best, bd = nil, math.huge
	for i = 1, #Z do
		local z = Z[i]
		local d = (z.x - c.x) ^ 2 + (z.z - c.z) ^ 2
		if d < bd then best, bd = z, d end
	end
	local v = nil
	M.near, M.nearD = best, bd -- hd-heroes3: the steward's army reads them
	if best then v = Vector3.new(math.floor(best.x / 8 + 0.5) * 8, 0, math.floor(best.z / 8 + 0.5) * 8) end
	if State:GetAttribute("Horde") ~= v then State:SetAttribute("Horde", v) end
end

-- ===== the lobby's walk: ten times a second, each hero standing there steps by his own input =====
local function lobbyStep(dt)
	local now = os.clock()
	for i = #HL, 1, -1 do
		local h = HL[i]
		local u = h.u
		if u and not h.inGame then
			local dr = u.drive
			local mv = false
			if dr and now - dr.t < 0.6 and (dr.x ~= 0 or dr.z ~= 0) then
				local sp = u.d.spd * dt
				local lx, lz = LWALK.clamp(u.x + dr.x * sp - LOBBY.X, u.z + dr.z * sp - LOBBY.Z)
				u.x, u.z = LOBBY.X + lx, LOBBY.Z + lz
				u.face = math.atan2(-dr.x, -dr.z)
				A.place(u)
				mv = true
				if (u.x - LOBBY.X) ^ 2 + (u.z - LOBBY.Z - PORTAL_Z) ^ 2 < PORTAL_R * PORTAL_R then
					if M.session == "idle" or M.session == "run" then enter(h)
					else tell(h, "The portal is closed: a new world is rising") end
				end
			end
			if not h.inGame then setW(u, mv or (u.cmT ~= nil and now - u.cmT < 0.3)) end -- HMOVE: or walked by his own machine
		end
	end
end

-- ===== the kingdom's site: the picker's rules (land under the whole castle, 12 studs of slope at most) and room for a village =====
local function siteScore(x, z)
	local y = A.groundY(x, z)
	if not y then return nil end
	local S = A.B.castle.size * 4
	local lo, hi = y, y
	for i = -2, 2 do for j = -2, 2 do
		local yy = A.groundY(x + i * S / 4.4, z + j * S / 4.4)
		if not yy then return nil end
		lo, hi = math.min(lo, yy), math.max(hi, yy)
	end end
	if hi - lo > 12 then return nil end
	local bad = 0
	for k = 0, 7 do
		local ca, sa = math.cos(k * math.pi / 4), math.sin(k * math.pi / 4)
		for _, r in ipairs({ S / 2 + 40, S / 2 + 96 }) do
			local yy = A.groundY(x + ca * r, z + sa * r)
			if not yy then bad += 3 elseif math.abs(yy - y) > 10 then bad += 1 end
		end
	end
	return (hi - lo) + bad * 4
end
local function foundKingdom()
	local sx, sz = A.site()
	local bx, bz, bs = snap(sx), snap(sz), siteScore(snap(sx), snap(sz))
	-- RAVINE: the castle stays in the basin at the gorge's end (the island's spot), the dead come down the gorge
	for _ = 1, (workspace:GetAttribute("Ravine") and 0 or 30) do
		local a, r = math.random() * 6.2832, math.random() * 500
		local x, z = snap(sx + math.cos(a) * r), snap(sz + math.sin(a) * r)
		local s = siteScore(x, z)
		-- the island's own spot stays unless another is clearly better
		if s and (not bs or s < bs - 2) then bx, bz, bs = x, z, s end
	end
	if not A.found(bx, bz) then
		warn("NaranxiaBastion: no good site, the kingdom stays on the island's spawn")
		A.restart()
	end
	M.plan = nil
	-- the clock the lobby shows while nobody is in: the first wave's delay (the simulation is stopped until a hero enters)
	A.setTimer(START_DELAY)
	A.sync()
end

-- ===== the steward: the kingdom runs itself (peasants, a fixed plan of buildings as the waves pass, soldiers within the population) =====
-- { from which wave, building, bearing in degrees (90 is the door side, kept clear) }
local PLAN = {
	{ 0, "house", 200 }, { 0, "farm", 330 }, { 1, "barracks", 20 }, { 1, "house", 240 }, { 2, "farm", 300 }, { 2, "storage", 160 }, { 2, "lamppost", 55 }, { 2, "lamppost", 125 },
	{ 3, "house", 270 }, { 3, "tower", 60 }, { 4, "farm", 180 }, { 4, "tower", 120 }, { 5, "house", 140 }, { 5, "sanctuary", 350 }, { 5, "lamppost", 215 }, { 5, "lamppost", 325 },
	{ 6, "academy", 220 }, { 6, "house", 40 }, { 7, "farm", 250 }, { 8, "house", 310 }, { 9, "tower", 0 }, { 10, "house", 190 },
	{ 11, "tower", 180 }, { 12, "house", 280 }, { 14, "house", 100 }, { 16, "house", 80 },
}
local function sizeOf(t) return (A.B[t] and A.B[t].size or 3) * 4 end
-- the plan of one kingdom: the buildings' queue, then a square of walls round the village with a gate in each side and towers at the corners
local function makePlan()
	local c = A.castle()
	if not c then return nil end
	local P = { i = 1, wi = 1, walls = {}, fail = 0, cx = c.x, cz = c.z, ch = c.half }
	local B = A.B
	-- (QA, RAVINE: no ring of walls in the gorge: its cliffs are the walls, and the ring left no room inside for a house)
	if not (B.wall and B.gate and State:GetAttribute("StewardWalls") ~= false) or workspace:GetAttribute("Ravine") then return P end
	local W = sizeOf("wall")
	local D = math.ceil((c.half + 56) / W) * W
	if 8 * D / W > 96 then return P end -- pieces too small for a ring worth its cost
	P.D, P.W = D, W
	local G = sizeOf("gate")
	local k = math.max(1, math.floor(G / W + 0.5))
	local gs = (k % 2 == 0) and W / 2 or 0 -- an even gate sits half a piece aside so the pieces beside it touch it
	local T = B.tower and sizeOf("tower") or W
	local tc = D + W / 2 - T / 2 -- a corner tower's outer faces are flush with the walls'
	local list = P.walls
	-- gates first (wave 1), then the pieces from each gate outwards (wave 2 on), the corner towers last (wave 4 on)
	for s = 0, 3 do
		local ax = s % 2 == 0 -- sides 0 and 2 run along X (z = +D, -D), sides 1 and 3 along Z
		local sg = (s < 2) and 1 or -1
		list[#list + 1] = { 1, "gate", ax and (c.x + gs) or (c.x + sg * D), ax and (c.z + sg * D) or (c.z + gs), ax and 0 or 1 }
	end
	local n = math.floor(D / W)
	for step = 0, n do
		for s = 0, 3 do
			local ax = s % 2 == 0
			local sg = (s < 2) and 1 or -1
			for _, o in ipairs((step == 0) and { 0 } or { step * W, -step * W }) do
				local ingate = math.abs(o - gs) < (G + W) / 2 - 0.1
				local intower = B.tower and math.abs(o) > D - T + 0.1
				if not ingate and not intower and math.abs(o) <= D then
					list[#list + 1] = { 2 + step // 3, "wall", ax and (c.x + o) or (c.x + sg * D), ax and (c.z + sg * D) or (c.z + o), ax and 0 or 1 }
				end
			end
		end
	end
	if B.tower then
		for i, q in ipairs({ { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }) do list[#list + 1] = { 3 + i, "tower", c.x + q[1] * tc, c.z + q[2] * tc, 0 } end
	end
	return P
end
-- a free spot for a building on a bearing from the castle: nearest ring first, inside the walls when there are any, never before the door
local DA = { 0, 14, -14, 28, -28, 42, -42, 60, -60 }
-- (QA, RAVINE: houses, farms and walls rose on the cliff tops round the basin, where nobody can reach them: in the gorge a building
-- stands on its floor only, the castle's own level)
local function floorOK(x, z)
	if not workspace:GetAttribute("Ravine") then return true end
	local c = A.castle()
	local y = A.groundY(x, z)
	return y ~= nil and c ~= nil and math.abs(y - c.y) < 6
end
local function findSpot(P, t, deg)
	local S = sizeOf(t)
	local lim = P.D and (P.D - (P.W or 0) / 2 - S / 2 - 2) or 1e9
	for pass = 1, 2 do
		for dr = 8, 104, 12 do
			for _, da in ipairs(DA) do
				local a = math.rad(deg + da)
				local r = P.ch + dr + S / 2
				local x, z = snap(P.cx + math.cos(a) * r), snap(P.cz + math.sin(a) * r)
				local dx, dz = x - P.cx, z - P.cz
				local inside = math.max(math.abs(dx), math.abs(dz)) <= lim
				local door = dz > 0 and math.abs(dx) < S / 2 + 14
				-- first inside the walls; if nothing fits there, beyond them (clear of the ring itself)
				local okRing = (pass == 1 and inside) or (pass == 2 and P.D and math.max(math.abs(dx), math.abs(dz)) >= P.D + (P.W or 0) / 2 + S / 2 + 4)
				if okRing and not door and floorOK(x, z) and A.canPlace(t, x, z) then return x, z end
			end
		end
		if not P.D then break end
	end
end
local function countOf(t)
	local n, q = 0, 0
	for _, u in pairs(A.units()) do if u.team == "player" and u.t == t and not u.owner then n += 1 end end
	for _, s in pairs(A.structs()) do for _, x in ipairs(s.queue) do if x == t then q += 1 end end end
	return n + q, q
end
local function trainAt(t)
	local d = A.U[t]
	if not d or not d.cost or not d.at or not A.afford(d.cost) then return false end
	for _, s in pairs(A.structs()) do
		if s.t == d.at and s.built >= 1 and #s.queue < 2 then
			A.pay(d.cost)
			table.insert(s.queue, t)
			s.m:SetAttribute("Queue", table.concat(s.queue, ","))
			return true
		end
	end
	return false
end
-- one decision every two seconds: a building of the plan, a piece of wall, a peasant, a soldier, or an archer sent to a wall
local function steward()
	if M.session ~= "run" or A.phase() == "over" then return end
	local P = M.plan
	if not P then P = makePlan(); M.plan = P end
	if not P then return end
	local w = A.wave()
	local structs = A.structs()
	local sites = 0
	for _, s in pairs(structs) do if s.built < 1 then sites += 1 end end
	-- the King stands by his castle (nobody leads him any more)
	local K = A.king()
	if K and not K.owner and not K.stn then K.stn = "def"; K.gx, K.gz = K.x, K.z end
	-- peasants first: the kingdom lives on them
	local pop, popMax = A.pop() + STW.sheltered(), A.popMax() -- (the villagers sheltered in the castle are out of the units' list)
	local np, qp = countOf("peasant")
	np += STW.sheltered()
	local wantP = math.min(16, 5 + w)
	if np < wantP and qp < 1 and pop + qp < popMax and trainAt("peasant") then return end
	-- the plan's next building
	if sites < 3 then
		local e = PLAN[P.i]
		if e and not A.B[e[2]] then P.i += 1 return end
		if e and e[1] <= w and A.afford(A.B[e[2]].cost) then
			local x, z = findSpot(P, e[2], e[3])
			if x and A.build(e[2], x, z, 0) then P.i += 1; P.fail = 0 return end
			P.fail += 1
			if P.fail >= 3 then P.i += 1; P.fail = 0 end -- no room on that side: the plan goes on
			return
		end
		-- the walls: a piece that cannot stand (water, a cliff, a tree) is left out, the ring keeps a gap there
		local q = P.walls[P.wi]
		if q and q[1] <= w and (not e or e[1] > w or P.wi < 5) then
			if not A.afford(A.B[q[2]].cost) then return end
			P.wi += 1
			if floorOK(q[3], q[4]) then A.build(q[2], q[3], q[4], q[5]) end
			return
		end
	end
	-- soldiers within the population: one more a wave, knights, archers and spearmen in turn
	local ns = 0
	for _, t in ipairs({ "knight", "archer", "spearman" }) do ns += countOf(t) end
	-- NOMEN: the steward trains no soldier any more: the heroes hold the castle (towers and traps still help them)
	if false and ns < math.min(40, 5 + 2 * w) and pop + 1 < popMax then
		local t = ({ "knight", "archer", "spearman" })[ns % 3 + 1]
		if trainAt(t) or trainAt("knight") or trainAt("archer") then return end
	end
	-- hd-heroes3: research, tower upgrades, wall catapults, traps before the gates (what a player once ordered)
	if STW.works(P, w) then return end
	-- an archer with nothing to do climbs a tower or a wall that has room (the garrison rules are the server's)
	A.garrison()
end

-- ===== the slow loop (twice a second): respawns, the life of resting heroes, the players' stream, the session, the portal's words =====
local slowN, portalText = 0, ""
local function slow()
	slowN += 1
	local now = os.clock()
	local run = M.session == "run" and A.phase() ~= "over"
	-- the heroes' own step: xp of the kills, regeneration, breath, zones, squads (a fixed amount of work a hero)
	do
		local ok, e = pcall(KIT.tick)
		if not ok then warn("NaranxiaBastion kit: " .. tostring(e)) end
	end
	-- hd-heroes3: the kingdom's own AI (army, King, villagers, goals)
	do
		local ok, e = pcall(STW.tick, slowN)
		if not ok then warn("NaranxiaBastion steward AI: " .. tostring(e)) end
	end
	for i = #HL, 1, -1 do
		local h = HL[i]
		if not h.plr.Parent then remove(h.plr)
		else
			local u = h.u
			if u then heroSpd(h, u) end -- HMOVE: roads, mud, a haste that ends
			if h.resp and now >= h.resp then
				h.resp = nil
				local x, z = nil, nil
				if h.inGame and run then x, z = castleSpot() end
				if x then
					u = makeUnit(h, x, z)
					focus(h, u)
					KIT.rise(h)
				else toLobby(h) end
			elseif u and h.inGame then
				-- his life comes back when he has not fought for six seconds (written once a second)
				if slowN % 2 == 0 and u.hp < u.max and now - (u.ftT or 0) > HERO_REST and A.units()[u.id] then
					u.hp = math.min(u.max, u.hp + u.max * HERO_REGEN)
					uhp(u)
				end
				-- the world streams round his hero (the server moves the player's focus, the client sends none)
				if math.abs(u.x - h.fx) + math.abs(u.z - h.fz) > 24 then focus(h, u) end
			elseif h.dr and h.inGame then
				-- a dragon hero: the world streams round his dragon
				local d = h.dr
				if math.abs(d.x - h.fx) + math.abs(d.z - h.fz) > 24 then h.fx, h.fz = d.x, d.z; A.focus(h.plr, d.x, d.y, d.z) end
			end
			if h.k ~= h.kA then h.kA = h.k; h.plr:SetAttribute("Kills", h.k) end
		end
	end
	-- the horde grows with the heroes in the battle: more bodies up to x3, then more life (the bodies are capped at zcap)
	local n = math.max(1, M.count + (M.bots or 0)) -- (M.bots: Studio's fake heroes, NaranxiaNet "dbgbots")
	-- NOMEN: the kingdom has no soldiers any more, so the horde starts at half of what it was for one hero (two: three quarters, three: as before)
	M.zk = math.min(3, 0.5 + 0.25 * (n - 1))
	M.zh = math.min(12, 1 + 0.08 * math.max(0, n - 3))
	if State:GetAttribute("Heroes") ~= M.count then State:SetAttribute("Heroes", M.count) end
	-- the session: the castle fell -> results -> everyone to the lobby and a new world
	if M.session == "run" and A.phase() == "over" then
		-- each player's own results (attribute "Results") and the profiles' save, before the clients see the session end
		local okR, eR = pcall(KIT.results)
		if not okR then warn("NaranxiaBastion results: " .. tostring(eR)) end
		setSession("over")
		overT = now + RESULTS
		State:SetAttribute("LobbyAt", workspace:GetServerTimeNow() + RESULTS)
	elseif M.session == "over" and now >= overT then
		setSession("regen")
		task.spawn(function()
			for i = #HL, 1, -1 do local h = HL[i] if h then h.k = 0; toLobby(h) end end
			A.setStarted(false)
			local ok, e = pcall(A.regen, Random.new():NextInteger(1, 2147483646)) -- (math.random refuses a range over 2^31)
			if not ok then warn("NaranxiaBastion regen: " .. tostring(e)) end
			if A.phase() == "over" then A.restart() end -- the island could not be made again: the same one serves
			local ok2, e2 = pcall(foundKingdom)
			if not ok2 then warn("NaranxiaBastion site: " .. tostring(e2)) end
			setSession("idle")
		end)
	end
	if slowN % 6 == 3 and M.session ~= "boot" then lobbyFolk() end
	if slowN % 2 == 0 and portalL then
		local t
		if M.session == "idle" then t = "Walk in!"
		elseif M.session == "run" then
			local tm = math.max(0, math.floor(A.timer()))
			t = ((A.phase() == "rest") and ("Wave " .. (A.wave() + 1) .. " in " .. tm .. " s") or ("Wave " .. A.wave())) .. "  -  " .. M.count .. " in the battle"
		elseif M.session == "over" then t = "The castle has fallen!"
		else t = "A new world is rising..." end
		if t ~= portalText then portalText = t; portalL.Text = t end
	end
end

function M.init(api)
	A = api
	State = api.State
	A.CFG.REST = REST
	A.CFG.EARLY = EARLY
	State:SetAttribute("Heroes", 0)
	State:SetAttribute("LobbyAt", 0)
	setSession("boot")
	buildLobby2()
	-- hd-revamp2: the profile and the kit; the three calls NaranxiaServer makes into the kit (damageUnit, hitDmg, kill)
	PROF.init({
		tell = A.tell,
		fx = A.fx,
		inLobby = function(plr) local h = H[plr] return h == nil or (not h.inGame and not h.resp) end,
		changed = function(plr, what) local h = H[plr] if h then refresh(h, what) end end,
	})
	KIT.init(A, M, PROF, HL)
	M.take, M.hit, M.zdead = KIT.take, KIT.hit, KIT.zdead
	-- hd-heroes3: the class dragon's hooks (NaranxiaServer DRHIT, dragonTick, DRRACE, "dbuy") and the heroes' share of a chest or a camp
	M.dhit, M.dfell, M.drose, M.drace, M.dref = KIT.dhit, KIT.dfell, KIT.drose, KIT.drace, KIT.dref
	STW.init(A, M, KIT, PROF, HL)
	M.loot = STW.loot
	Players.PlayerRemoving:Connect(remove)
	task.spawn(function()
		local ok, e = pcall(foundKingdom)
		if not ok then warn("NaranxiaBastion site: " .. tostring(e)) end
		setSession("idle")
	end)
	local a10, a2, a05 = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		a10 += dt; a05 += dt; a2 += dt
		if a10 >= 0.1 then
			local ok, e = pcall(lobbyStep, math.min(a10, 0.25))
			a10 = 0
			if not ok then warn("NaranxiaBastion lobby: " .. tostring(e)) end
		end
		if a05 >= 0.5 then
			a05 = 0
			local ok, e = pcall(slow)
			if not ok then warn("NaranxiaBastion: " .. tostring(e)) end
		end
		if a2 >= 2 then
			a2 = 0
			local ok, e = pcall(steward)
			if not ok then warn("NaranxiaBastion steward: " .. tostring(e)) end
		end
	end)
end

return M
