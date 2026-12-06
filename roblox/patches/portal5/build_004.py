#!/usr/bin/env python3
# Builds patch 004 (the hero walks on his own machine, the mouse turns the view, Roblox's own windows hidden) and applies it to place_next.
import json, os, sys
R = os.path.dirname(os.path.abspath(__file__)) + '/../..'
PN = R + '/place_next/'
FILES = {"NaranxiaBastion": "NaranxiaBastion.module.lua", "NaranxiaServer": "NaranxiaServer.server.lua", "NaranxiaHeroKit": "NaranxiaHeroKit.module.lua",
         "NaranxiaUnitNet": "NaranxiaUnitNet.module.lua", "NaranxiaKing": "NaranxiaKing.client.lua", "NaranxiaDragon": "NaranxiaDragon.client.lua",
         "NaranxiaKids": "NaranxiaKids.client.lua", "NaranxiaMouse": "NaranxiaMouse.client.lua"}
P = []

# ---------------------------------------------------------------- NaranxiaBastion
B = []
B.append({"old": "local function makeUnit(h, x, z)\n", "new": '''-- HMOVE: a hero walks on his player's own machine (NaranxiaKing) and tells the server where he stands (op "hmove"). Whenever the server
-- itself puts him somewhere (a new body, the portal, the lobby, a spot it refused) it says so: HeroAt (the spot), HeroAtF (his facing)
-- and HeroAtN (a count: the client starts again from HeroAt when it changes). HeroSpd is how fast he may walk now (studs a second).
local function heroSpd(h, u)
	local sp = u.d.spd * ((A.spdMul and A.spdMul(u)) or 1)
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
	h.spA = nil
	heroSpd(h, u)
end
local function makeUnit(h, x, z)
'''})
B.append({"old": '''	h.plr:SetAttribute("HeroId", u.id)
	h.plr:SetAttribute("Respawn", 0)
	return u
end
''', "new": '''	h.plr:SetAttribute("HeroId", u.id)
	h.plr:SetAttribute("Respawn", 0)
	heroAt(h, u)
	return u
end
'''})
B.append({"old": "\tu.drive, u.strikeReq, u.faceReq, u.target, u.pryT = nil, nil, nil, nil, nil\n\tA.place(u)\n",
          "new": "\tu.drive, u.strikeReq, u.faceReq, u.target, u.pryT = nil, nil, nil, nil, nil\n\tA.place(u)\n\theroAt(h, u)\n"})
B.append({"old": "\t\tu.y, u.face = LOBBY.Y, f\n\t\tA.place(u)\n", "new": "\t\tu.y, u.face = LOBBY.Y, f\n\t\tA.place(u)\n\t\theroAt(h, u)\n"})
B.append({"old": "\tu.drive, u.strikeReq, u.faceReq = nil, nil, nil\n\tA.units()[u.id] = u\n\tA.place(u)\n",
          "new": "\tu.drive, u.strikeReq, u.faceReq = nil, nil, nil\n\tA.units()[u.id] = u\n\tA.place(u)\n\theroAt(h, u)\n"})
B.append({"old": '''	elseif op == "hplay" then
		enter(h)
''', "new": '''	elseif op == "hmove" then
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
			x = math.clamp(x, LOBBY.X - LX, LOBBY.X + LX)
			z = math.clamp(z, LOBBY.Z - LZ, LOBBY.Z + LZ)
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
		end
		if not h.inGame and (u.x - LOBBY.X) ^ 2 + (u.z - LOBBY.Z) ^ 2 < PORTAL_R * PORTAL_R then
			if M.session == "idle" or M.session == "run" then enter(h)
			elseif now > (h.pcT or 0) then h.pcT = now + 3; tell(h, "The portal is closed: a new world is rising") end
		end
	elseif op == "hplay" then
		enter(h)
'''})
B.append({"old": '''		if a ~= "parry" then KIT.skill(h, a, b) end
''', "new": '''		if a ~= "parry" then KIT.skill(h, a, b) end
		if h.u then heroSpd(h, h.u) end -- a dash, a haste: his machine walks him at the new speed at once
'''})
B.append({"old": "\t\t\tif not h.inGame then setW(u, mv) end\n",
          "new": "\t\t\tif not h.inGame then setW(u, mv or (u.cmT ~= nil and now - u.cmT < 0.3)) end -- HMOVE: or walked by his own machine\n"})
B.append({"old": "\t\t\tlocal u = h.u\n\t\t\tif h.resp and now >= h.resp then\n",
          "new": "\t\t\tlocal u = h.u\n\t\t\tif u then heroSpd(h, u) end -- HMOVE: roads, mud, a haste that ends\n\t\t\tif h.resp and now >= h.resp then\n"})
P.append({"script": "NaranxiaBastion", "edits": B})

# ---------------------------------------------------------------- NaranxiaServer
S = []
S.append({"old": 'if op == "play" or op == "hdrive" or op == "hplay"', "new": 'if op == "play" or op == "hdrive" or op == "hmove" or op == "hplay"'})
S.append({"old": "\t\t\tlocal mv = u.x ~= ox or u.z ~= oz\n",
          "new": "\t\t\tlocal mv = u.x ~= ox or u.z ~= oz or (u.cmT ~= nil and os.clock() - u.cmT < 0.3) -- HMOVE: or a hero walked by his player's machine\n"})
S.append({"old": "\t\t-- one free archer of the kingdom walks to a wall, gate, tower or keep that has room (what a right click on it ordered)\n\t\tgarrison = function()\n",
          "new": "\t\tspdMul = function(u) return spdMul(u) end, -- HMOVE: how fast a hero may walk where he stands\n\t\t-- one free archer of the kingdom walks to a wall, gate, tower or keep that has room (what a right click on it ordered)\n\t\tgarrison = function()\n"})
P.append({"script": "NaranxiaServer", "edits": S})

# ---------------------------------------------------------------- NaranxiaHeroKit
P.append({"script": "NaranxiaHeroKit", "edits": [{"old": '''	u.hfT, u.hfK = nw + 0.35, math.max(1.5, a.value * TILE / 0.35 / math.max(1, u.d.spd))
	local dr = u.drive
''', "new": '''	u.hfT, u.hfK = nw + 0.35, math.max(1.5, a.value * TILE / 0.35 / math.max(1, u.d.spd))
	-- HMOVE: a hero walked by his player's machine dashes there (the count tells it; standing still he goes the way he looks)
	if u.cown then h.plr:SetAttribute("HeroDash", (h.plr:GetAttribute("HeroDash") or 0) + 1) return end
	local dr = u.drive
'''}]})

# ---------------------------------------------------------------- NaranxiaUnitNet
N = []
N.append({"old": '''function M.isLive(m)
	local e = BYM[m]
	return e ~= nil and e.live == true
end
''', "new": '''function M.isLive(m)
	local e = BYM[m]
	return e ~= nil and (e.live == true or (M.own == true and e.id == myId))
end
'''})
N.append({"old": '''		e.pinv = pp.PivotOffset:Inverse()
	end
	local first = not e.live
''', "new": '''		e.pinv = pp.PivotOffset:Inverse()
	end
	-- HMOVE: his own hero walks on this machine (NaranxiaKing sets M.own): the packets only bring its blows
	if M.own and e.id == myId then
		if e.live then e.wk = false; e.t0 = 0; e.lt = 0 end
		local ak0 = (fl // 2) % 4
		if ak0 ~= e.ak then
			if e.ak ~= nil then
				local as0 = (fl // 8) % 2 == 1
				if as0 ~= e.as then e.as = as0; m:SetAttribute("AtkS", as0) end
				m:SetAttribute("Atk", (m:GetAttribute("Atk") or 0) + 1)
			end
			e.ak = ak0
		end
		return
	end
	local first = not e.live
'''})
P.append({"script": "NaranxiaUnitNet", "edits": N})

# ---------------------------------------------------------------- NaranxiaKing
K = []
K.append({"old": '''-- player's own unit (the one whose Id is his attribute HeroId), left click strikes, right drag turns the view, a quick right click
-- raises his guard. The walk goes to the server as "hdrive": when it changes, on a blow, or every 0.25 s while it lasts; 10 a second at most.
''', "new": '''-- player's own unit (the one whose Id is his attribute HeroId), left click strikes, the mouse turns the view (no pointer while he
-- plays: NaranxiaMouse; with the pointer out, a right drag), a quick right click raises his guard.
-- HMOVE (the King: "enormement de bug sur le deplacement"): the hero walks on this machine, every frame, and tells the server where
-- he stands ("hmove", ten times a second while he moves or strikes). The server checks his speed and the ground and answers a spot it
-- refuses; it also says where it puts him itself (a new body, the portal, the lobby): attributes HeroAt, HeroAtF, HeroAtN, and HeroSpd
-- for his speed. Before, the keys went to the server, which walked him ten times a second: he started late, stopped late and stepped
-- back and forth between two packets. The old walk ("hdrive") still serves a server that does not write HeroAtN.
'''})
K.append({"old": '''local SM -- the eased spot the camera looks at (the drawn bodies follow the server's ten moves a second with the same easing)
''', "new": '''local SM -- the eased spot the camera looks at (the drawn bodies follow the server's ten moves a second with the same easing)
local HV = { blk = 0, free = 0, fT = 0, mvT = 0, listT = 0, nb = 0 } -- HMOVE: where his hero stands on this machine
-- the server put him somewhere: he starts again from there. True when this machine walks him.
local function ownAt()
	local n = lp:GetAttribute("HeroAtN")
	if n == nil then return false end
	if HV.n ~= n then
		local at = lp:GetAttribute("HeroAt")
		if not at then return false end
		HV.n = n
		HV.x, HV.y, HV.z, HV.dy = at.X, at.Y, at.Z, at.Y
		HV.f = lp:GetAttribute("HeroAtF") or 0
		HV.ff = HV.f
		HV.sx, HV.sz, HV.sf = HV.x, HV.z, HV.f
		HV.blk, HV.free, HV.fT, HV.dashT = 0, 0, 0, nil
	end
	return HV.x ~= nil
end
-- one frame of his walk: v is the way the keys ask (a unit vector on the ground, or zero)
local function ownStep(m, v, dt)
	local now = os.clock()
	local inGame = lp:GetAttribute("InGame") == true
	local sp = lp:GetAttribute("HeroSpd") or 0
	-- a dash (the server counts them): standing still he goes the way he looks, for as long as the dash lasts
	local dn = lp:GetAttribute("HeroDash") or 0
	if HV.dn ~= dn then
		if HV.dn ~= nil then HV.dashT = now + 0.35 end
		HV.dn = dn
	end
	local vx, vz = v.X, v.Y
	if vx == 0 and vz == 0 and HV.dashT and now < HV.dashT then vx, vz = -math.sin(HV.f), -math.cos(HV.f) end
	local moved = false
	if (vx ~= 0 or vz ~= 0) and sp > 0 then
		local step = math.min(sp * math.min(dt, 0.1), 8)
		if not HV.gp then
			HV.gp = RaycastParams.new(); HV.gp.FilterType = Enum.RaycastFilterType.Include
			HV.bp = RaycastParams.new(); HV.bp.FilterType = Enum.RaycastFilterType.Include
		end
		if inGame and now > HV.listT then
			-- the land (the server's own ray for the ground) and what stands on it: every building but the gates, which let our men through
			HV.listT = now + 1
			local vw = workspace:FindFirstChild("VoxelWorld")
			HV.vw = vw
			HV.gp.FilterDescendantsInstances = vw and { vw } or {}
			local list = {}
			local S = G:FindFirstChild("Structures")
			if S then for _, s in ipairs(S:GetChildren()) do if string.sub(s.Name, 1, 4) ~= "gate" then list[#list + 1] = s end end end
			HV.bp.FilterDescendantsInstances = list
			HV.nb = #list
		end
		local c0
		if not inGame then
			local L0 = workspace:FindFirstChild("NaranxiaLobby")
			c0 = L0 and L0:GetAttribute("Centre")
		end
		local function try(dx, dz)
			local nx, nz, ny = HV.x + dx, HV.z + dz, HV.y
			if inGame then
				if not HV.vw then return false end
				local hit = workspace:Raycast(Vector3.new(nx, 900, nz), Vector3.new(0, -1400, 0), HV.gp)
				if not hit then return false end
				ny = hit.Position.Y
				if math.abs(ny - HV.y) > 8.5 then return false end -- a step of two blocks at most, as the server's walk
				if HV.nb > 0 and now >= HV.free then
					local l = math.sqrt(dx * dx + dz * dz)
					if workspace:Raycast(Vector3.new(HV.x, HV.y + 3.5, HV.z), Vector3.new(dx / l, 0, dz / l) * (l + 1.6), HV.bp) then return false end
				end
			elseif c0 then
				-- the lobby's floor (NaranxiaBastion LX, LZ)
				nx = math.clamp(nx, c0.X - 45, c0.X + 45)
				nz = math.clamp(nz, c0.Z - 33, c0.Z + 33)
				if nx == HV.x and nz == HV.z then return false end
			end
			HV.x, HV.y, HV.z = nx, ny, nz
			return true
		end
		-- straight on, else along what stands in the way (one axis, then the other)
		moved = try(vx * step, vz * step) or (math.abs(vx) > 0.05 and try(vx * step, 0)) or (math.abs(vz) > 0.05 and try(0, vz * step)) or false
		if now >= HV.fT then HV.f = math.atan2(-vx, -vz) end
		-- never stuck: held against something for 0.7 s (a building raised around him, a corner), he walks through for a moment
		if moved then HV.blk = 0; HV.mvT = now
		else
			HV.blk = HV.blk + dt
			if HV.blk > 0.7 then HV.blk = 0; HV.free = now + 1.2 end
		end
	else
		HV.blk = 0
	end
	-- a step of the land is climbed in a blink, not in one frame; he turns fast but not at once
	HV.dy = HV.dy + (HV.y - HV.dy) * (1 - math.exp(-dt * 16))
	if math.abs(HV.y - HV.dy) < 0.02 or math.abs(HV.y - HV.dy) > 30 then HV.dy = HV.y end
	local df = ((HV.f - HV.ff + math.pi) % (2 * math.pi)) - math.pi
	HV.ff = HV.ff + df * (1 - math.exp(-dt * 18))
	local pp = m.PrimaryPart
	if pp then pp.CFrame = CFrame.new(HV.x, HV.dy, HV.z) * CFrame.Angles(0, HV.ff, 0) * pp.PivotOffset:Inverse() end
	local walk = now - HV.mvT < 0.12
	if m:GetAttribute("W") ~= walk then m:SetAttribute("W", walk) end
end
'''})
# the mouse turns the view
K.append({"old": '''	-- right drag turns and tilts the view (mouse position read every frame: works whatever the mouse is over)
	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
''', "new": '''	-- MOUSELOOK: no pointer while he plays (NaranxiaMouse holds it in the middle and says so: attribute MouseLook): the mouse turns
	-- and tilts the view by itself. With the pointer out (Tab, a panel), a right drag does, as before.
	if lp:GetAttribute("MouseLook") then
		local d = UIS:GetMouseDelta()
		yaw -= d.X * 0.0042; pitch = math.clamp(pitch + d.Y * 0.003, math.rad(8), math.rad(70))
		KLAST = nil
	elseif UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
'''})
# keys first, then the hero's spot
old_cam = '''	-- the camera follows the server's unit with the easing of its drawn body; a jump (the portal, a respawn) is taken at once
	local tp = m:GetPivot().Position
	local jumped = not SM or (tp - SM).Magnitude > 24
	if jumped then SM = tp else SM = SM:Lerp(tp, 1 - math.exp(-dt * 10)) end
'''
new_cam = '''	-- HMOVE: his hero walks here, this frame (ownStep); the camera is on him. (Old walk: the camera follows the server's unit with
	-- the easing of its drawn body.) A jump (the portal, a respawn) is taken at once.
	local own = ownAt()
	if KNET then KNET.own = own end
	local tp
	if own then
		ownStep(m, v, dt)
		tp = Vector3.new(HV.x, HV.dy, HV.z)
	else
		tp = m:GetPivot().Position
	end
	local jumped = not SM or (tp - SM).Magnitude > 24
	if jumped or own then SM = tp else SM = SM:Lerp(tp, 1 - math.exp(-dt * 10)) end
'''
keys = '''	local v = Vector2.zero
	if not UIS:GetFocusedTextBox() then
		local fwd = Vector2.new(-math.sin(yaw), -math.cos(yaw))
		local right = Vector2.new(math.cos(yaw), -math.sin(yaw))
		-- the camera keys of the player's bindings (W A S D, turn Z X; Q and E select the army and the peasants in the game)
		KNP = KNP or require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
		KKD = KKD or function(a) for _, c in ipairs(KNP.combos(KNP.key(a))) do if c[1] and UIS:IsKeyDown(c[1]) then return true end end return false end
		local kd = KKD
		if kd("up") or UIS:IsKeyDown(Enum.KeyCode.Up) then v += fwd end
		if kd("down") or UIS:IsKeyDown(Enum.KeyCode.Down) then v -= fwd end
		if kd("right") or UIS:IsKeyDown(Enum.KeyCode.Right) then v += right end
		if kd("left") or UIS:IsKeyDown(Enum.KeyCode.Left) then v -= right end
		if kd("rotL") then yaw += 1.6 * dt end
		if kd("rotR") then yaw -= 1.6 * dt end
	end
	if v.Magnitude > 0 then v = v.Unit end
'''
K.append({"old": old_cam, "new": "\t-- the keys first: his walk of this frame is theirs\n" + keys + new_cam})
K.append({"old": "\tlocal p = SM + Vector3.new(0, 10.4, 0) -- his shoulders, 2.6 tiles over his feet\n" + keys,
          "new": "\tlocal p = SM + Vector3.new(0, 10.4, 0) -- his shoulders, 2.6 tiles over his feet\n"})
K.append({"old": '''	if sendT <= 0 and (strike or (v - lastV).Magnitude > 0.04 or (v.Magnitude > 0 and keepT <= 0)) then
		sendT, keepT = 0.1, 0.25
''', "new": '''	if own then
		-- HMOVE: where he stands, when it changed or a blow is asked; a blow turns him to what he strikes for a moment
		if strike and AIMYAW then HV.f = AIMYAW % 6.2832; HV.fT = os.clock() + 0.35 end
		if sendT <= 0 and (strike or math.abs(HV.x - HV.sx) + math.abs(HV.z - HV.sz) > 0.02 or math.abs(HV.f - HV.sf) > 0.05) then
			sendT = 0.1
			Cmd:FireServer("hmove", HV.x, HV.z, HV.f, strike)
			HV.sx, HV.sz, HV.sf = HV.x, HV.z, HV.f
			strike = false
		end
	elseif sendT <= 0 and (strike or (v - lastV).Magnitude > 0.04 or (v.Magnitude > 0 and keepT <= 0)) then
		sendT, keepT = 0.1, 0.25
'''})
P.append({"script": "NaranxiaKing", "edits": K})

# ---------------------------------------------------------------- NaranxiaDragon: the mouse turns the dragon's view too
P.append({"script": "NaranxiaDragon", "edits": [{"old": '''	if lp:GetAttribute("Dragon") and io.UserInputType == Enum.UserInputType.MouseMovement and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then''',
  "new": '''	-- MOUSELOOK: no pointer while he flies (NaranxiaMouse): the mouse turns the view by itself; with the pointer out, a right drag
	if lp:GetAttribute("Dragon") and io.UserInputType == Enum.UserInputType.MouseMovement and (lp:GetAttribute("MouseLook") or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) then'''}]})

# ---------------------------------------------------------------- NaranxiaKids: one hint for the pointer
P.append({"script": "NaranxiaKids", "edits": [
  {"old": 'g = "Walk into the portal!",', "new": 'g = "Walk into the portal!", m = "Tab: show the mouse",'},
  {"old": 'if not SEEN.w then sayHint("w", true) else sayHint("a", true) end -- the portal has its own words and the line over the card',
   "new": 'if not SEEN.w then sayHint("w", true) elseif not SEEN.a then sayHint("a", true) else sayHint("m", true) end -- the portal has its own words and the line over the card'}]})

# ---------------------------------------------------------------- NaranxiaMouse (new)
MOUSE = '''-- NaranxiaMouse (the King: "on devrait pas voir la souris des le debut et on devrait cacher les fenetres/boutons du default roblox").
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
'''
P.append({"script": "NaranxiaMouse", "kind": "LocalScript", "parent": "StarterPlayer.StarterPlayerScripts", "source": MOUSE})

# ---------------------------------------------------------------- apply to place_next
for e in P:
    f = PN + FILES[e["script"]]
    if "source" in e:
        open(f, 'w').write(e["source"])
        continue
    t = open(f).read()
    for i, ed in enumerate(e["edits"]):
        c = t.count(ed["old"])
        if c != 1:
            sys.exit("%s edit %d: %d matches: %r" % (e["script"], i + 1, c, ed["old"][:70]))
        t = t.replace(ed["old"], ed["new"])
    open(f, 'w').write(t)
json.dump(P, open(os.path.dirname(os.path.abspath(__file__)) + '/004-hero-walks-here-mouse-look.json', 'w'), indent=1)
print("applied", len(P))
