#!/usr/bin/env python3
# Writes the patches of hd-kids (NNN-Script.json) from the edits below and src/NaranxiaKids.client.lua.
import json, os
H = os.path.dirname(os.path.abspath(__file__)) + '/'
P = '/tmp/claude-0/rpwt/roblox/place_next/'
def src(n): return open(P + n).read()
def between(s, a, b):
    i = s.index(a); j = s.index(b, i)
    return s[i:j]
OUT = []
def patch(num, script, why, test, edits=None, **new):
    d = {'script': script, 'why': why, 'test': test}
    if edits is not None: d['edits'] = [{'old': o, 'new': n} for o, n in edits]
    d.update(new)
    json.dump(d, open(H + '%03d-%s.json' % (num, script), 'w'), indent=1)

# ---------------------------------------------------------------- 001 NaranxiaKing
E = []
E.append(('		if lp:GetAttribute("InGame") then strike = true end',
'''		-- KIDS: the button held keeps striking (HOLD, read every frame below)
		if lp:GetAttribute("InGame") then strike = true; HOLD = true; HOLDT = os.clock() + 0.3 end'''))
E.append(('	if io.UserInputType ~= Enum.UserInputType.MouseButton2 or not KPRYT then return end',
'''	if io.UserInputType == Enum.UserInputType.MouseButton1 then HOLD = false end
	if io.UserInputType ~= Enum.UserInputType.MouseButton2 or not KPRYT then return end'''))
E.append(('''	sendT -= dt
	keepT -= dt
''', '''	sendT -= dt
	keepT -= dt
	-- KIDS HOLD: while the left button stays down the blow is asked again every 0.15 s. The server paces the blows at the class's own
	-- attack period (a request that comes while the blow is not ready is dropped), so the hero strikes as fast as his class can.
	if HOLD then
		if not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or not lp:GetAttribute("InGame") then HOLD = false
		elseif os.clock() >= HOLDT then strike = true; HOLDT = os.clock() + 0.15 end
	end
	-- KIDS AIM: the blow, the shot and the abilities turn to the nearest of the dead within the class's reach, in a wide cone before
	-- the view (about 78 degrees each side; one that touches him counts whatever the side). Looked for 7 times a second, in the battle
	-- only. AIMYAW goes with "hdrive" when he strikes; the player attribute AimYaw is what NaranxiaBattleHUD sends with "hskill".
	-- A gold square on the ground marks the one he will hit.
	AIMT = (AIMT or 0) - dt
	if AIMT <= 0 then
		AIMT = 0.15
		AIMZ, AIMYAW = nil, yaw
		if lp:GetAttribute("InGame") then
			if AIMC ~= lp:GetAttribute("Class") then
				AIMC = lp:GetAttribute("Class")
				AIMR = 16
				local okc, CL = pcall(require, game.ReplicatedStorage:WaitForChild("NaranxiaClasses"))
				local c = okc and type(CL) == "table" and CL.CLASSES and CL.CLASSES[AIMC]
				if c and c.base and c.base.range then AIMR = (c.base.range >= 100) and (c.base.range * 0.1 + 8) or (c.base.range * 0.1 + 13) end
			end
			local fx, fz = -math.sin(yaw), -math.cos(yaw)
			local bd = (AIMR or 16) ^ 2
			for _, z in ipairs(G.Units:GetChildren()) do
				if z:GetAttribute("Team") == "zombie" then
					local q = z:GetPivot().Position
					local dx, dz = q.X - tp.X, q.Z - tp.Z
					local d2 = dx * dx + dz * dz
					if d2 < bd and math.abs(q.Y - tp.Y) < 24 and (d2 < 49 or dx * fx + dz * fz > 0.2 * math.sqrt(d2)) then
						bd = d2
						AIMZ, AIMYAW = z, math.atan2(-dx, -dz)
					end
				end
			end
		end
		local ay = math.floor((AIMYAW % 6.2832) * 100 + 0.5) / 100
		if lp:GetAttribute("AimYaw") ~= ay then lp:SetAttribute("AimYaw", ay) end
	end
	if AIMZ and AIMZ.Parent then
		if not AIMP then
			AIMP = Instance.new("Part")
			AIMP.Name = "NaranxiaAim"; AIMP.Anchored = true; AIMP.CanCollide = false; AIMP.CanQuery = false; AIMP.CanTouch = false; AIMP.CastShadow = false
			AIMP.Material = Enum.Material.Neon; AIMP.Color = Color3.fromRGB(255, 214, 80); AIMP.Transparency = 0.35; AIMP.Size = Vector3.new(5, 0.25, 5)
			AIMP.Parent = workspace
		end
		AIMP.CFrame = CFrame.new(AIMZ:GetPivot().Position + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, os.clock() * 2, 0)
		AIMON = true
	elseif AIMON then
		AIMON = false
		AIMP.CFrame = CFrame.new(0, -500, 0)
	end
'''))
E.append(('	local m = king()\n	if not m then return end\n',
          '	local m = king()\n	if not m then\n		if AIMON then AIMON = false; AIMZ = nil; AIMP.CFrame = CFrame.new(0, -500, 0) end -- KIDS: no mark while he is down\n		return\n	end\n'))
E.append(('		Cmd:FireServer("hdrive", v.X, v.Y, strike, yaw % 6.2832)',
          '		Cmd:FireServer("hdrive", v.X, v.Y, strike, ((strike and AIMYAW) or yaw) % 6.2832)'))
E.append(('''	if not RPSET then
		local lk = workspace:FindFirstChild("NaranxiaUnitLooks")
		if lk then RPSET = true; rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { G.Units, lk } end
	end
''', '''	-- KIDS: the ray skips the gates too (a hero who walks under one keeps his view: no jump over the wall); the list is made again
	-- every two seconds, as gates are built and fall
	if not RPSET or os.clock() - RPSET > 2 then
		local lk = workspace:FindFirstChild("NaranxiaUnitLooks")
		if lk then
			RPSET = os.clock()
			local list = { G.Units, lk }
			local S = G:FindFirstChild("Structures")
			if S then for _, s in ipairs(S:GetChildren()) do if string.sub(s.Name, 1, 4) == "gate" then list[#list + 1] = s end end end
			rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = list
		end
	end
'''))
E.append(('''	if not campos then
		for _, pp in ipairs({ pitch + 0.3, pitch + 0.6, 1.0, 1.3 }) do''',
'''	-- KIDS: a wall close behind him brings the view in before it rather than up to a top view, while that leaves him 5 studs of room
	if not campos then
		local o = offAt(pitch, dist)
		local hit = workspace:Raycast(head, o, rpc)
		if hit and (hit.Position - head).Magnitude > 6.5 then campos = hit.Position - o.Unit * 1.5 end
	end
	if not campos then
		for _, pp in ipairs({ pitch + 0.3, pitch + 0.6, 1.0, 1.3 }) do'''))
patch(1, 'NaranxiaKing', 'Fight feel and camera: the left button held keeps striking (asked again every 0.15 s, the server paces the blows at the class period); soft aim (nearest of the dead in reach within a wide cone before the view, a gold square marks it, the yaw goes with "hdrive" when he strikes and is published as the player attribute AimYaw); the camera ray skips gates and a close blocker brings the view in instead of up.',
      'In a wave: hold the left button next to zombies, the hero keeps striking and turns to the nearest one (gold square under it) without touching the camera. Walk under a gate of the village wall: the view must not jump to a top view.', E)

# ---------------------------------------------------------------- 002 NaranxiaBattleHUD
s = src('NaranxiaBattleHUD.client.lua')
old_build = between(s, 'local function buildAbilities()', 'local function readAbilities()')
new_build = '''-- KIDS: the kit's icon of an ability when it has one that fits (else two letters)
local ABICON = { heal = "heart", sanctuary = "heart", revive = "plus", taunt = "skull", roar = "skull", whirl = "sword", rage = "sword", charge = "knight", smash = "hammer",
	guard = "plate", ward = "plate", barrier = "wall", barricade = "wall", rally = "rally", banner = "bannerman", squad = "army", haste = "ff", blink = "ff",
	volley = "archer", pierce_shot = "ballista", turret = "tower", repair = "repair", trap = "dig", snare = "dig", tar = "dig", bomb = "cannon", bombard = "trebuchet",
	fire = "torch", breath = "torch" }
local function buildAbilities()
	if abBox then abBox:Destroy() abBox = nil end
	SLOTS = {}
	local list = json("Abilities") or {}
	local n = math.min(9, #list)
	if n == 0 then return end
	local UW, UH = root:GetAttribute("UW") or 640, root:GetAttribute("UH") or 360
	-- KIDS: the first four are big round buttons with their key (1 to 4); a late build's other abilities are small ones beside them
	-- (keys 5 to 9 still work). A button is lit when its power is ready, dark with the seconds left while it waits.
	local nb = math.min(4, n)
	local s, s2, gap = 40, 24, 10
	local tot = nb * s + (nb - 1) * gap + (n - nb) * (s2 + 5)
	local x, y0 = math.floor(UW / 2 - tot / 2), UH - 46 - s
	abBox = K.box(root, 0, 0, UW, UH)
	abBox.Visible = lp:GetAttribute("InGame") == true and State:GetAttribute("Session") == "run"
	for i = 1, n do
		local a = tbl(list[i])
		local big = i <= nb
		local d = big and s or s2
		local cx, cy = x + d / 2, y0 + s - d / 2
		K.disc(abBox, cx, cy + 1.5, d / 2 + 1, BLACK, 0.4)
		local disc = K.disc(abBox, cx, cy, d / 2, hex("2a4370"), 0.96, K.KC.gold, 1)
		local rim = disc:FindFirstChildOfClass("UIStroke")
		if rim then rim.Thickness = big and 3 or 2 end
		local btn = K.new("TextButton", { Position = K.U2(x, cy - d / 2), Size = K.U2(d, d), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, abBox)
		local face
		if ABICON[a.key] then face = K.icon(btn, ABICON[a.key], d * 0.19, d * 0.19, d * 0.62)
		else face = K.px(btn, letters(a.name, a.key), d / 2, d / 2 + 1, big and 14 or 9, hex("ffe9a8"), { al = "center", max = d - 8 }) end
		local secs = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", FontFace = K.PIX, TextSize = big and 30 or 16, TextColor3 = WHITE,
			TextStrokeTransparency = 0.2, ZIndex = 3 }, btn)
		if big then
			-- its key in a small gold-rimmed disc at the lower left, its name under it
			K.disc(abBox, x + 5, y0 + s - 4, 8, hex("12141b"), 1, K.KC.gold, 1).ZIndex = 4
			local kl = K.px(abBox, tostring(i), x + 5, y0 + s - 3.5, 10, hex("ffe9a8"), { al = "center", max = 14, sh = false })
			kl.ZIndex = 5
			K.T(abBox, tostring(a.name or a.key or ""), cx, y0 + s + 5, 0.8, K.KC.txt, { al = "center", w = s + gap + 4, fit = true })
		end
		local sl = { key = a.key, cd = tonumber(a.cd) or 0, ready = tonumber(a.ready) or 0, disc = disc, rim = rim, face = face, secs = secs, lit = true }
		SLOTS[i] = sl
		btn.MouseButton1Click:Connect(function() use(sl) end)
		x = x + d + (big and gap or 5)
	end
end
'''
E = [(old_build, new_build)]
E.append(('	Cmd:FireServer("hskill", sl.key)',
          '	Cmd:FireServer("hskill", sl.key, lp:GetAttribute("AimYaw")) -- KIDS: cast toward the nearest of the dead (NaranxiaKing\'s soft aim); nil = the way he looks'))
E.append(('''		if rem > 0.05 then
			sl.veil.Size = UDim2.fromScale(1, sl.cd > 0 and math.clamp(rem / sl.cd, 0, 1) or 1)
			sl.secs.Text = rem >= 10 and tostring(math.ceil(rem)) or string.format("%.1f", rem)
		elseif sl.secs.Text ~= "" then
			sl.veil.Size = UDim2.fromScale(1, 0)
			sl.secs.Text = ""
		end''', '''		if rem > 0.05 then
			if sl.lit then
				sl.lit = false
				sl.disc.BackgroundColor3 = hex("0e1118")
				if sl.rim then sl.rim.Transparency = 0.65 end
				if sl.face.ClassName == "ImageLabel" then sl.face.ImageTransparency = 0.75 else sl.face.TextTransparency = 0.75 end
			end
			local t = tostring(math.ceil(rem))
			if sl.secs.Text ~= t then sl.secs.Text = t end
		elseif not sl.lit then
			sl.lit = true
			sl.disc.BackgroundColor3 = hex("2a4370")
			if sl.rim then sl.rim.Transparency = 0 end
			if sl.face.ClassName == "ImageLabel" then sl.face.ImageTransparency = 0 else sl.face.TextTransparency = 0 end
			sl.secs.Text = ""
		end'''))
patch(2, 'NaranxiaBattleHUD', 'Abilities as big round buttons: the first four 80 px wide with their key 1 to 4 in a gold disc, an icon of the kit where one fits (else two letters), lit when ready and dark with whole seconds while waiting; "hskill" carries the soft aim (attribute AimYaw) so a power is cast toward the nearest enemy.',
      'With a class that has abilities (take nodes or press Auto on the wheel): round buttons over the life bar; press 1 near zombies, the hero turns to the nearest and casts; the button goes dark and counts down, then lights again.', E)

# ---------------------------------------------------------------- 003 NaranxiaKids (new)
patch(3, 'NaranxiaKids', "New LocalScript: top-centre castle life bar with the castle icon, WAVE n, the countdown (or the dead left) and the hero's kills; the arrow 'Zombies this way!' / 'Save the castle!'; the last 5 seconds as big numbers; damage numbers and a kill pop from the new Fx 'hits'; a red flash when hurt; four first-time hints (saved in NaranxiaPrefs 'kh'); the lobby class card with two arrows (sends the existing op 'class').",
      'Lobby: a big card with the class over PLAY, the arrows switch the class at once (the hero changes body), a locked class shows a padlock and "Reach level N" for 4 s. Battle: bar, wave, countdown at the top; walk away from the horde, the arrow turns toward it; numbers fly from bodies hit, a pop and +1 on a kill.',
      kind='LocalScript', parent='StarterPlayer.StarterPlayerScripts', source=open(H + 'src/NaranxiaKids.client.lua').read())

# ---------------------------------------------------------------- 004 NaranxiaHero
E = []
E.append(('local info = label(UDim2.new(0.5, -360, 1, -150), UDim2.new(0, 720, 0, 26), 20, GOLD)',
          'local info = label(UDim2.new(0.5, -360, 1, -278), UDim2.new(0, 720, 0, 26), 20, GOLD) -- KIDS: over the class card (NaranxiaKids)'))
E.append(('local mid = label(UDim2.new(0.5, -360, 0.5, -70), UDim2.new(0, 720, 0, 40), 30, Color3.fromRGB(255, 150, 130))',
          'local mid = label(UDim2.new(0.5, -360, 0.5, -100), UDim2.new(0, 720, 0, 64), 52, Color3.fromRGB(255, 150, 130))'))
E.append(('play.Position, play.Size = UDim2.new(0.5, -110, 1, -118), UDim2.new(0, 220, 0, 56)',
          '-- KIDS: one huge PLAY button (340 x 80), which breathes while it waits\nplay.AnchorPoint = Vector2.new(0.5, 0.5)\nplay.Position, play.Size = UDim2.new(0.5, 0, 1, -102), UDim2.new(0, 340, 0, 80)\nlocal playS = Instance.new("UIScale"); playS.Parent = play'))
E.append(('play.Text = "Play"; play.TextColor3 = Color3.new(1, 1, 1); play.Font = Enum.Font.Arcade; play.TextSize = 26',
          'play.Text = "PLAY"; play.TextColor3 = Color3.new(1, 1, 1); play.Font = Enum.Font.Arcade; play.TextSize = 46'))
E.append(('lifeBg.Position, lifeBg.Size = UDim2.new(0.5, -160, 1, -46), UDim2.new(0, 320, 0, 20)',
          'lifeBg.Position, lifeBg.Size = UDim2.new(0.5, -160, 1, -52), UDim2.new(0, 320, 0, 26)'))
E.append(('lifeT.Size = UDim2.new(1, 0, 1, 0); lifeT.BackgroundTransparency = 1; lifeT.Font = Enum.Font.Arcade; lifeT.TextSize = 15',
          'lifeT.Size = UDim2.new(1, 0, 1, 0); lifeT.BackgroundTransparency = 1; lifeT.Font = Enum.Font.Arcade; lifeT.TextSize = 19'))
E.append(('''lifeT.TextColor3 = Color3.new(1, 1, 1); lifeT.TextStrokeTransparency = 0.3; lifeT.Text = ""; lifeT.Parent = lifeBg
''', '''lifeT.TextColor3 = Color3.new(1, 1, 1); lifeT.TextStrokeTransparency = 0.3; lifeT.Text = ""; lifeT.Parent = lifeBg
-- KIDS: a heart in the bar instead of words
pcall(function()
	local ic = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaIcons", 10)).label(lifeBg, "heart", UDim2.new(0, 4, 0.5, -10), UDim2.new(0, 20, 0, 20))
	ic.ZIndex = 2
end)
'''))
E.append(('			if ses == "idle" then it = "Step into the portal or press Play to start the battle"',
          '			if ses == "idle" then it = "" -- KIDS: the PLAY button says it'))
E.append(('''				if State:GetAttribute("Phase") == "rest" then it = "Wave " .. (w + 1) .. " comes in " .. (State:GetAttribute("Timer") or 0) .. " s  -  " .. n .. " in the battle"
				else it = "Wave " .. w .. " is raging  -  " .. n .. " in the battle" end
			else it = "A new world is rising..." end''',
'''				if State:GetAttribute("Phase") == "rest" then it = "Wave " .. (w + 1) .. " in " .. (State:GetAttribute("Timer") or 0)
				else it = "Wave " .. w .. "  -  join now!" end
			else it = "New world..." end'''))
E.append(('mt = "You fell  -  back at the castle in " .. math.ceil(rs - now) .. " s"',
          'mt = "Back in " .. math.ceil(rs - now)'))
E.append(('		set(play, "Visible", not inGame and (ses == "idle" or ses == "run") and (lp:GetAttribute("HeroId") or 0) ~= 0)',
          '		set(play, "Visible", not inGame and (ses == "idle" or ses == "run") and (lp:GetAttribute("HeroId") or 0) ~= 0)\n		set(playS, "Scale", (play.Visible and math.floor(os.clock() * 1.6) % 2 == 0) and 1.05 or 1)'))
E.append(('			set(lifeT, "Text", (CNAME[t] or t) .. "   " .. math.ceil(hp) .. " / " .. math.floor(mx) .. "   Kills " .. (lp:GetAttribute("Kills") or 0))',
          '			set(lifeT, "Text", tostring(math.ceil(hp))) -- KIDS: his life as one number (class and kills are on the card and at the top)'))
patch(4, 'NaranxiaHero', 'Lobby and life bar for children: one huge breathing PLAY button (340 x 80), no sentence to read in the lobby, "Back in N" big when fallen, the life bar taller with a heart and one number.',
      'Lobby: PLAY is the biggest thing on screen and pulses. Fall in battle: "Back in 5" in the middle. Life bar: a heart and a number.', E)

# ---------------------------------------------------------------- 005 NaranxiaClient
E = []
E.append(('local ban = label(gui, UDim2.new(0.5, -400, 0, 156), UDim2.new(0, 800, 0, 50), "", 40, GOLD)',
'''local ban = label(gui, UDim2.new(0.5, -450, 0, 140), UDim2.new(0, 900, 0, 66), "", 40, GOLD)
-- KIDS: the banner ("WAVE 3!") in the pixel font, as big as its box allows
ban.FontFace = NUI.PIX; ban.TextScaled = true
do local c = Instance.new("UITextSizeConstraint"); c.MaxTextSize = 58; c.MinTextSize = 14; c.Parent = ban end'''))
E.append(('local ban2 = label(gui, UDim2.new(0.5, -400, 0, 204), UDim2.new(0, 800, 0, 30), "", 20)',
          'local ban2 = label(gui, UDim2.new(0.5, -400, 0, 212), UDim2.new(0, 800, 0, 30), "", 20)'))
E.append(('local function showBanner(a, b) ban.Text, ban2.Text = a or "", b or ""; banT = 6 end',
'''local function showBanner(a, b)
	a, b = a or "", b or ""
	-- KIDS: a wave's banner is its two words ("WAVE 3!", "WAVE 3 BEATEN"): where the horde comes from is the arrow's, the wait is the clock's
	if string.match(a, "^WAVE %d+") then
		b = ""
		if string.match(a, "^WAVE %d+$") then a = a .. "!" end
	end
	ban.Text, ban2.Text = a, b; banT = (b == "") and 3.5 or 6
end'''))
E.append(('bar.Parent = HEROHID; panel.Parent = HEROHID; wv.Parent = HEROHID; pauseB.Parent = HEROHID; spdB.Parent = HEROHID',
'''bar.Parent = HEROHID; panel.Parent = HEROHID; wv.Parent = HEROHID; pauseB.Parent = HEROHID; spdB.Parent = HEROHID
-- KIDS: a hero spends nothing: the stock row (gold, wood, stone, food, hearts, population, the dead) and the old wave / clock / season row
-- leave the top bar. NaranxiaKids draws the wave, the clock, the castle's life and his kills at the top centre. The name and the menu,
-- guide, settings and sound plates stay.
RESROW.Parent = HEROHID; MIDROW.Parent = HEROHID'''))
E.append(('		if told or not lp:GetAttribute("KingCam") or lp:GetAttribute("Title")',
          '		if HERO or told or not lp:GetAttribute("KingCam") or lp:GetAttribute("Title")')) # KIDS: no sentence strip, the hints of NaranxiaKids replace it
patch(5, 'NaranxiaClient', 'Top bar cleaned for heroes: the stock row (gold, wood, stone, food, hearts, population, zombies, kingdom kills) and the old wave / timer / season row are parked in the hidden frame; the wave banner is two big words in the pixel font ("WAVE 3!"); the one-sentence help strip is no longer shown (NaranxiaKids gives the hints).',
      'In the lobby and in battle the top bar shows the name on the left and the menu / guide / settings / sound plates on the right, nothing else. A wave starts: "WAVE 1!" big and gold, no second line.', E)

# ---------------------------------------------------------------- 006 NaranxiaLobbyUI
E = []
E.append(('	local sbox = K.box(h, lx, b.y + 64, sw, b.h - 64)',
'''	-- KIDS: "Auto" spends every free point on a build that works: the sector already started (the one mainSpec names, else the one with
	-- the most nodes, else the first), ring by ring in the wheel's order, then the other sectors while points are left. Each node is
	-- checked with canTake on the set as it grows and sent as a "node" op, 12 a second, in that order.
	local AY = 0
	if left > 0 and not lockT then
		AY = 28
		local busy = V.autoT ~= nil and os.clock() < V.autoT
		K.bevelBtn(h, lx + 8, b.y + 58, sw - 16, 24, busy and "..." or "Auto", "go", function()
			local have, plan, free = {}, {}, left
			for id in pairs(taken) do have[id] = true end
			local first = C.mainSpec(cid, have)
			if not first then
				local bn = 0
				for i = 1, #c.specOrder do
					local q = per[c.specOrder[i]] or 0
					if q > bn then first, bn = c.specOrder[i], q end
				end
			end
			first = first or c.specOrder[1]
			local ids = { c.core }
			for _, id in ipairs(c.specs[first].nodes) do ids[#ids + 1] = id end
			for i = 1, #c.specOrder do
				if c.specOrder[i] ~= first then for _, id in ipairs(c.specs[c.specOrder[i]].nodes) do ids[#ids + 1] = id end end
			end
			local moved = true
			while free > 0 and moved do
				moved = false
				for i = 1, #ids do
					local id = ids[i]
					if not have[id] and C.canTake(cid, have, id, free) then
						have[id] = true
						free = free - c.nodes[id].cost
						plan[#plan + 1] = id
						moved = true
						break
					end
				end
			end
			if #plan == 0 then say("Nothing to take") return end
			V.autoT = os.clock() + #plan * 0.08 + 0.6
			for i = 1, #plan do task.delay((i - 1) * 0.08, function() send("node", cid, plan[i]) end) end
			task.delay(#plan * 0.08 + 0.7, function() if OPEN == "wheel" then build() end end)
			say("")
			build()
		end, { dis = busy })
	end
	local sbox = K.box(h, lx, b.y + 64 + AY, sw, b.h - 64 - AY)'''))
E.append(('			if y + 11 > b.h - 64 - 4 then break end', '			if y + 11 > b.h - 64 - AY - 4 then break end'))
E.append(('			K.para(nbox, "Point at a node to read it. Click a lit node to take it.", 8, 8, sw - 16, 60, 0.95, K.KC.txt)',
          '			K.para(nbox, "Click a glowing skill to learn it. Or press Auto!", 8, 8, sw - 16, 60, 0.95, K.KC.txt)'))
E.append(('			K.para(nbox, "One point a level. Each ring opens with the nodes of its own sector held in the rings before.", 8, 72, sw - 16, 80, 0.85, DIM)',
          '			K.para(nbox, "1 level = 1 point.", 8, 72, sw - 16, 80, 0.85, DIM)'))
patch(6, 'NaranxiaLobbyUI', 'Skill wheel: a green "Auto" button under "Points left" spends every free point on a valid build (sector already started, else the first; ring by ring; then the other sectors), sent as existing "node" ops in an order checked with NaranxiaClasses.canTake; the wheel explains itself in one line.',
      'Wheel with free points: press Auto, the nodes light up one after the other until "Points left: 0", no red refusal. Reset then Auto again gives the same build. A locked class shows no Auto.', E)

# ---------------------------------------------------------------- 007 NaranxiaHeroKit
E = []
E.append(("local HP_K = 1 -- a hero's life is statsFor's (lot 1 gave three times a soldier's)",
          "local HP_K = 2.5 -- KIDS (was 1): a hero's life is two and a half times statsFor's (a class dragon's too)"))
E.append(('''	local before = z.hp
	A.damageUnit(z, dmg)
''', '''	local before = z.hp
	A.damageUnit(z, dmg)
	-- KIDS: what he hit is shown on his own screen (Fx "hits": x, y, z, damage, 1 if the body fell, five numbers a body; eight bodies
	-- a message, twelve when the last ones fell). K.flush sends it once a blow, an ability or a step.
	local hf = h.hf
	if not hf then hf = {}; h.hf = hf end
	local hn = #hf
	if hn < 40 or (hn < 60 and not U[z.id]) then
		hf[hn + 1], hf[hn + 2], hf[hn + 3], hf[hn + 4], hf[hn + 5] = math.floor(z.x), math.floor(z.y or 0), math.floor(z.z), math.floor(dmg + 0.5), U[z.id] and 0 or 1
	end
'''))
E.append(('	if f(h, b, a, nw) == false then return end\n', '	if f(h, b, a, nw) == false then return end\n	K.flush(h)\n'))
E.append(('function K.respawnK(h)', '''-- KIDS: the bodies he hit since the last call, to his client (NaranxiaKids draws the numbers and the pops)
function K.flush(h)
	local hf = h and h.hf
	if not hf then return end
	h.hf = nil
	if #hf > 0 and h.plr.Parent then A.fx(h.plr, "hits", hf) end
end
function K.respawnK(h)'''))
E.append(('	zoneStep(nw, dt)\n', '	zoneStep(nw, dt)\n	for i = 1, #HL do if HL[i].hf then K.flush(HL[i]) end end -- KIDS: the hits of grounds, posts and breath\n'))
patch(7, 'NaranxiaHeroKit', 'Forgiving: HP_K 1 -> 2.5 (hero life x2.5). Feedback: every body a hero hurts is listed and sent to his own client as the new Fx "hits" (server to client only), once a blow, an ability or a half-second step.',
      'A level 1 knight shows 325 life (130 x 2.5). Hitting zombies shows numbers over them on the striker\'s screen only.', E)

# ---------------------------------------------------------------- 008 NaranxiaBastion
E = []
E.append(('local HERO_REGEN = 0.03 -- of his life a second, six seconds after his last blow given or taken',
'''local HERO_REGEN = 0.08 -- KIDS (was 0.03): of his life a second, three seconds (was six) after his last blow given or taken
local HERO_REST = 3 -- KIDS: seconds without a blow given or taken before his life comes back (was 6)
local EARLY = { 0.5, 0.75, 0.95, 1, 1 } -- KIDS: the size of the first waves (the game's rules gave 1.15, 1.05, 0.95, 1, 1): the first two are small'''))
E.append(('	local t1, t2 = sign(top, "TO THE BASTION", "Step in to start the battle", 30, 7, 5)',
          '	local t1, t2 = sign(top, "PLAY", "Walk in!", 30, 7, 5)'))
E.append(('''	local r = A.res()
	r.w += 120
	r.s += 40
	setSession("run")''', '''	local r = A.res()
	r.w += 120
	r.s += 40
	A.CFG.EARLY = EARLY -- KIDS: small first waves (set again here: a reload of the rules would bring the game's own back)
	State:SetAttribute("CastleLife", 100)
	State:SetAttribute("Horde", nil)
	setSession("run")'''))
E.append(("	if u.hk and u.hk.st then return KIT.strike(u) end -- his class's blow; below, lot 1's blow (kept for a hero without numbers)",
          "	if u.hk and u.hk.st then KIT.strike(u) return KIT.flush(u.hk) end -- his class's blow (and what it hit, to his screen); below, lot 1's blow (kept for a hero without numbers)"))
E.append(('''-- a hero fell (the server's kill): he comes back at the castle after 5 s and one more a wave, 30 at most''',
          '''-- a hero fell (the server's kill): he comes back at the castle after 3 s and half a second more a wave, 12 at most (KIDS: was 5 + 1 a wave, 30 at most)'''))
E.append(('	local d = math.min(30, 5 + A.wave()) * KIT.respawnK(h)', '	local d = math.min(12, 3 + 0.5 * A.wave()) * KIT.respawnK(h)'))
E.append(('''-- ===== the lobby's walk: ten times a second, each hero standing there steps by his own input =====''',
'''-- KIDS: what the clients' arrow and castle bar read when the world streamed round the hero does not show it: the spot of the dead nearest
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
	if best then v = Vector3.new(math.floor(best.x / 8 + 0.5) * 8, 0, math.floor(best.z / 8 + 0.5) * 8) end
	if State:GetAttribute("Horde") ~= v then State:SetAttribute("Horde", v) end
end

-- ===== the lobby's walk: ten times a second, each hero standing there steps by his own input ====='''))
E.append(('				if slowN % 2 == 0 and u.hp < u.max and now - (u.ftT or 0) > 6 and A.units()[u.id] then',
          '				if slowN % 2 == 0 and u.hp < u.max and now - (u.ftT or 0) > HERO_REST and A.units()[u.id] then'))
E.append(('		if M.session == "idle" then t = "Step in to start the battle"', '		if M.session == "idle" then t = "Walk in!"'))
E.append(('	A.CFG.REST = REST\n', '	A.CFG.REST = REST\n	A.CFG.EARLY = EARLY\n'))
patch(8, 'NaranxiaBastion', 'Forgiving rules (constants): respawn 3 s + 0.5 s a wave, 12 at most (was 5 + 1, 30); rest regeneration 8 % of life a second after 3 s (was 3 % after 6 s); first waves x0.5 and x0.75 (were x1.15 and x1.05). New M.horde(Z): State attributes "Horde" and "CastleLife" for the arrow and the castle bar. The hits of a blow go to the striker (KIT.flush). Portal sign: "PLAY / Walk in!".',
      'Die in wave 1: back after 3.5 s. Stop fighting 3 s: life climbs fast. Wave 1 brings about 13 husks for one player (was about 30). Portal sign reads PLAY / Walk in!.', E)

# ---------------------------------------------------------------- 009 NaranxiaServer
E = [('		ASET(State, "Zombies", #Z); ASET(State, "Kills", kills)',
      '		ASET(State, "Zombies", #Z); ASET(State, "Kills", kills)\n		if BASTION and BASTION.horde then BASTION.horde(Z) end -- KIDS: "Horde" and "CastleLife" for the clients\' arrow and castle bar')]
patch(9, 'NaranxiaServer', 'One line in the tick\'s 0.25 s block: hands the tick\'s list of the dead to NaranxiaBastion.horde (no new top-level local).',
      'While a wave runs, ReplicatedStorage.Naranxia.State has the attributes Horde (Vector3) and CastleLife (0 to 100).', E)

# ---------------------------------------------------------------- 010 NaranxiaPrefs
E = [('	keys = {}, seenIntro = false,', '	keys = {}, seenIntro = false,\n	kh = "", -- KIDS: the first-time hints already shown (one letter each, NaranxiaKids)')]
patch(10, 'NaranxiaPrefs', 'A saved option "kh" (string): the first-time hints already shown, so each is shown once per player and not once per visit.',
      'See a hint, leave and come back (with API access on): the hint does not show again.', E)
print('written')
