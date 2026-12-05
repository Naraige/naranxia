# patch definitions (read by build.py)

# ---------- 001 NaranxiaPrefs (new module) ----------
new_patch("001", "NaranxiaPrefs", "ModuleScript", "ReplicatedStorage",
    "The game's options (pref / qpref / volumes / ui size) and key bindings (settings.js KDEF, kbAct) in one table per player, kept on the server like localStorage.",
    "Required by the settings, the HUD and the keys; no visible change on its own. In Studio: require it from the command bar on a client and print P.act on a key press.",
    src("NaranxiaPrefs.lua"))

# ---------- 002 NaranxiaServer ----------
S = []
# prefs DataStore, formation slots (globals: the main chunk is at the 200 locals limit)
S.append(("CMDN, CMDT = {}, {}\n", '''CMDN, CMDT = {}, {}
-- PREFS: each player's options and keys (game: localStorage) in the DataStore NaranxiaPrefs; loaded at join into the player attribute "Prefs",
-- written 7 s after the last change and when he leaves
PREFW, PREFT = {}, {}
pcall(function() PSTORE = DSS:GetDataStore("NaranxiaPrefs") end)
function prefSave(plr)
	local s = PREFW[plr]
	if not s or not PSTORE then return end
	pcall(function() PSTORE:SetAsync("p" .. plr.UserId, s) end)
end
function prefLoad(plr)
	local ok, s = false, nil
	if PSTORE then ok, s = pcall(function() return PSTORE:GetAsync("p" .. plr.UserId) end) end
	if ok and type(s) == "string" then PREFW[plr] = s plr:SetAttribute("Prefs", s) else plr:SetAttribute("Prefs", "{}") end
end
game.Players.PlayerAdded:Connect(function(plr) task.spawn(prefLoad, plr) end)
for _, plr in ipairs(game.Players:GetPlayers()) do task.spawn(prefLoad, plr) end
game.Players.PlayerRemoving:Connect(function(plr) prefSave(plr) PREFW[plr], PREFT[plr] = nil, nil end)
-- an option of the only player (the solo rules of the settings are read when a solo game starts)
function hostPref(k)
	local ps = game.Players:GetPlayers()
	if #ps ~= 1 then return false end
	local s = PREFW[ps[1]]
	if type(s) ~= "string" then return false end
	local ok, t = pcall(function() return game:GetService("HttpService"):JSONDecode(s) end)
	return ok and type(t) == "table" and t[k] == true
end
-- FORMATION (game formations.js formSlots, key V): Line, Block, Wedge, Ring at the clicked point, facing the way the group walks,
-- front ranks first (FPRI), each rank filled from the left
FPRI = { king = 0, guard = 1, knight = 0, spearman = 0.5, captain = 0, archer = 1, bannerman = 2, cannon = 3, peasant = 4, scout = 1, dog = 0, engineer = 4 }
function formSlots(L, wx, wz, ft)
	local n = #L
	local cx, cz = 0, 0
	for _, u in ipairs(L) do cx += u.x cz += u.z end
	cx, cz = cx / n, cz / n
	local fm = math.atan2(wx - cx, wz - cz)
	local f1, f2 = math.sin(fm), math.cos(fm)
	local p1, p2 = f2, -f1
	local SP = 2.6 -- 26 px
	local pos = {}
	local function add(row, col, k) k = k or 1 pos[#pos + 1] = { row = row, col = col, x = wx - f1 * row * SP + p1 * col * SP * k, z = wz - f2 * row * SP + p2 * col * SP * k } end
	if ft == 1 then
		local per = math.max(6, math.ceil(n / 2))
		for i = 0, n - 1 do local r, c = i // per, i % per add(r, c - (math.min(per, n - r * per) - 1) / 2) end
	elseif ft == 2 then
		local cols = math.max(3, math.round(math.sqrt(n * 1.4)))
		for i = 0, n - 1 do local r, c = i // cols, i % cols add(r, c - (math.min(cols, n - r * cols) - 1) / 2) end
	elseif ft == 3 then
		local r, k = 0, 0
		while k < n do local cnt = math.min(n - k, r + 1) for j = 0, cnt - 1 do add(r, j - (cnt - 1) / 2, 1.15) k += 1 end r += 1 end
	else
		local R = math.max(3.4, n * 0.75)
		for i = 0, n - 1 do local a = fm + (i / n) * 6.2832 pos[#pos + 1] = { row = 0, col = i, x = wx + math.sin(a) * R, z = wz + math.cos(a) * R } end
	end
	local function lat(u) return u.x * p1 + u.z * p2 end
	local us = table.clone(L)
	table.sort(us, function(a, b) local pa, pb = FPRI[a.t] or 0, FPRI[b.t] or 0 if pa ~= pb then return pa < pb end return lat(a) < lat(b) end)
	if ft == 4 then
		table.sort(us, function(a, b) return math.atan2(a.x - wx, a.z - wz) < math.atan2(b.x - wx, b.z - wz) end)
		for i, u in ipairs(us) do if pos[i] then u.order = { pos[i].x, pos[i].z } end end
		return
	end
	local rows = {}
	for _, q in ipairs(pos) do rows[q.row + 1] = rows[q.row + 1] or {} table.insert(rows[q.row + 1], q) end
	local i = 0
	for _, R in ipairs(rows) do
		table.sort(R, function(a, b) return a.col < b.col end)
		local take = {}
		for j = 1, #R do if us[i + j] then take[#take + 1] = us[i + j] end end
		i += #R
		table.sort(take, function(a, b) return lat(a) < lat(b) end)
		for j, q in ipairs(R) do if take[j] then take[j].order = { q.x, q.z } end end
	end
end
'''))
# the prefs op (before Play: the title already saves options)
S.append(('''	if op == "play" then
		if not started then''', '''	if op == "prefs" then
		if type(a) == "string" and #a < 4000 then
			PREFW[plr] = a
			if not PREFT[plr] then PREFT[plr] = true task.delay(7, function() PREFT[plr] = nil if plr.Parent then prefSave(plr) end end) end
		end
		return
	end
	if op == "play" then
		if not started then'''))
# autosave says so; pause can be set (pause when away, a click resumes)
S.append(('''		Fx:FireClient(plr, "msg", SAVEOK and "The kingdom is saved" or "Saving is not available here")''',
          '''		Fx:FireClient(plr, "msg", SAVEOK and (a == "auto" and "Autosaved" or "The kingdom is saved") or "Saving is not available here")'''))
S.append(('''		else GPAUSED = not GPAUSED State:SetAttribute("Paused", GPAUSED) msg(GPAUSED and "Paused" or "Resumed") end''',
          '''		else
			local was = GPAUSED
			if type(a) == "boolean" then GPAUSED = a else GPAUSED = not GPAUSED end
			State:SetAttribute("Paused", GPAUSED)
			if was ~= GPAUSED then msg(GPAUSED and "Paused" or "Resumed") end
		end'''))
# move with a formation; a defensive man takes the end of his order as his post (anchored on the next op, so other patches of the move loop still apply)
S.append(("""	elseif op == "attack" then
""", """		local ft = tonumber(d) or 0
		if ft >= 1 and ft <= 4 and n > 1 then formSlots(list, b, c, ft) end
		for _, u in ipairs(list) do if u.order then u.gx, u.gz = u.order[1], u.order[2] end end
	elseif op == "attack" then
"""))
# new ops: stance, quests on / off, rotate a building
S.append(('''	elseif op == "callwave" then''', '''	elseif op == "stance" then
		-- stances of the selected soldiers (game formations.js setStance, keys 1 to 4): aggressive, defensive, halt, stop
		if b ~= "agg" and b ~= "def" and b ~= "hold" and b ~= "stop" then return end
		local n = 0
		for _, u in ipairs(playerUnits(a)) do
			if u.t ~= "peasant" then
				n += 1
				if b == "stop" then u.order, u.target, u.attackOrder = nil, nil, nil
				else
					u.stn = b
					u.gx, u.gz = u.x, u.z
					if b == "hold" then u.order, u.attackOrder = nil, nil end
				end
				u.m:SetAttribute("Stance", u.stn or "agg")
			end
		end
		if n > 0 then Fx:FireClient(plr, "msg", ({ agg = "Aggressive: chase every enemy in sight", def = "Defensive: guard this spot", hold = "Halt: hold position", stop = "Stopped" })[b] .. " (" .. n .. ")") end
	elseif op == "quests" then
		-- quests on / off (game questSwitch: the log's button and the settings row)
		QOFF = a == false
		State:SetAttribute("QuestsOn", not QOFF)
		if questTick then pcall(questTick) end
	elseif op == "rotate" then
		-- a quarter turn of one of his buildings (game: R on the selected building)
		local s = structs[a]
		if not s or s == castle or (B[s.t] and B[s.t].fort) or (s.by and s.by ~= plr.UserId) then return end
		s.rot = ((s.rot or 0) + 1) % 4
		s.m:PivotTo(s.m:GetPivot() * CFrame.Angles(0, math.pi / 2, 0))
		Fx:FireClient(plr, "msg", "Rotated " .. s.rot * 90 .. " deg")
	elseif op == "callwave" then'''))
# stances in the soldier's tick
S.append(('''	if u.order and not u.attackOrder then
		if moveToward(u, u.order[1], u.order[2], dt, 1) then u.order = nil end
		return
	end
	u.scan -= dt''', '''	-- STANCE (game simulation.js): Halt strikes only what comes into reach and never moves; Defensive fights where it stands,
	-- obeys move orders and walks back to its post when pushed more than a tile and a half away
	if u.stn == "hold" or u.stn == "def" then
		if u.stn == "hold" then u.order = nil end
		local tg = GRIDNEAR(ZG, u.x, u.z, d.rng + d.r + 2.2)
		if tg and math.sqrt((tg.x - u.x) ^ 2 + (tg.z - u.z) ^ 2) <= d.rng + d.r + tg.d.r then
			u.order = nil
			u.face = math.atan2(-(tg.x - u.x), -(tg.z - u.z))
			if u.cd <= 0 then
				u.cd = d.cdt * (u.atkSpd or 1); u.m:SetAttribute("Atk", (u.m:GetAttribute("Atk") or 0) + 1)
				if d.ranged then arrow(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(tg.x, tg.y + 2, tg.z)) end
				strike(u, tg)
			end
			return
		end
		if u.stn == "def" and not u.order and u.gx and (u.x - u.gx) ^ 2 + (u.z - u.gz) ^ 2 > 36 then u.order = { u.gx, u.gz } end
		if not u.order then return end
		if moveToward(u, u.order[1], u.order[2], dt, 1) then u.order = nil end
		return
	end
	if u.order and not u.attackOrder then
		if moveToward(u, u.order[1], u.order[2], dt, 1) then u.order = nil end
		return
	end
	u.scan -= dt'''))
# quests off, and every quest with its chapter and reward for the log
S.append(('''function questTick()
	local q = QUESTS[QI]
''', '''function questTick()
	-- the log's list: chapter=title=reward for every quest, once
	if not QRWS then
		QRWS = true
		local rr = {}
		for i, qq in ipairs(QUESTS) do
			local t = {}
			for k, a in pairs(qq[4]) do t[#t + 1] = "+" .. a .. " " .. ({ g = "gold", w = "wood", s = "stone", f = "food" })[k] end
			rr[i] = tostring(qq[5] or 1) .. "=" .. qq[1] .. "=" .. table.concat(t, " ")
		end
		State:SetAttribute("QuestRW", table.concat(rr, "|"))
	end
	if QOFF then State:SetAttribute("Quest", 0) return end
	local q = QUESTS[QI]
'''))
# the solo rules when a game starts
S.append(('''	DEVU = false
	State:SetAttribute("DEVU", false)
	GST = {''', '''	DEVU = false
	State:SetAttribute("DEVU", false)
	-- the solo rules of the settings (game: Peaceful, Gentle difficulty, Daily challenge), read when a solo game starts
	PEACE, ADPON, ADPW = hostPref("pz"), hostPref("adp"), nil
	DLY = 0
	if hostPref("dly") then
		-- core/prefs.js dailyRule: the date as YYYYMMDD times 2654435761, 32 bits, mod 4, plus 1 (multiplied in two halves to stay exact)
		local t = os.date("!*t")
		local nd = t.year * 10000 + t.month * 100 + t.day
		DLY = (((nd * 40503) % 65536 * 65536 + nd * 31153) % 4294967296) % 4 + 1
	end
	State:SetAttribute("Peace", PEACE) State:SetAttribute("Daily", DLY)
	if DLY == 1 then res.g += 300 end
	if DLY > 0 then
		local dr = ({ "Rich kingdom: +300 gold to start", "Swift dead: the horde runs 15 % faster", "Iron walls: zombies bite fortifications half as often", "Great hordes: a quarter more zombies, 50 more gold a wave" })[DLY]
		task.delay(2, function() msg("Rule of the day - " .. dr) end)
	end
	GST = {'''))
S.append(('''	local em = (CFG.EARLY[wave] or 1) * (resp and 0.6 or 1)''',
          '''	local em = (CFG.EARLY[wave] or 1) * (resp and 0.6 or 1) * ((ADPW == wave) and 0.85 or 1) * ((DLY == 4) and 1.25 or 1)'''))
S.append(('''	res.g += bonus
	local hasKing = false''', '''	res.g += bonus
	if DLY == 4 then res.g += 50 end
	-- gentle difficulty (solo option): a wave with heavy losses makes the next one 15 % lighter
	if ADPON and WAVELOSS >= 8 + wave then ADPW = wave + 1 msg("Heavy losses: the next wave will be lighter") end
	local hasKing = false'''))
S.append(('''	if phase == "rest" then
		timer -= dt
		if timer <= 0 then startWave() end''', '''	if phase == "rest" then
		-- peaceful (solo option): the rest never ends
		if not PEACE then timer -= dt end
		if timer <= 0 then startWave() end'''))
S.append(("	if not ACHD[k] or DEVU then return end", "	if not ACHD[k] or DEVU or PEACE then return end"))
S.append(("if u.cb == 2 then m *= 1.1 end", "if u.cb == 2 then m *= 1.1 end\n\tif DLY == 2 and u.team == \"zombie\" then m *= 1.15 end -- rule of the day: swift dead"))
S.append(('''if u.cd <= 0 then u.cd = d.cdt * (u.atkSpd or 1); u.m:SetAttribute("AtkS", true)''',
          '''if u.cd <= 0 then u.cd = d.cdt * (u.atkSpd or 1) * ((DLY == 3 and B[tg.t] and B[tg.t].fort) and 2 or 1); u.m:SetAttribute("AtkS", true)'''))
# an attack on a building: where Tab takes the view
S.append(('''	if done.bastion then dmg *= 0.72 end
	s.hp -= dmg''', '''	if done.bastion then dmg *= 0.72 end
	-- ALERT: the last attacked spot, at most once a second (game ALERTS, the Tab key)
	if os.clock() - (ALERTT or 0) > 1 then ALERTT = os.clock() State:SetAttribute("Alert", Vector3.new(s.x, s.y, s.z)) end
	s.hp -= dmg'''))
edit_patch("002", "NaranxiaServer",
    "Server side of the menus and keys: options kept per player (prefs op, DataStore NaranxiaPrefs), stances 1-4 (Halt, Defensive), formations (V: Line, Block, Wedge, Ring), "
    "quests on / off (log button and settings row) and the log's quest list with rewards, rotate a building, autosave line, pause set on focus loss, the solo rules "
    "(Peaceful, Gentle difficulty, Daily challenge: same rules and texts as the game) and the last attacked spot for Tab. No new top-level local.",
    "Select 3 knights, press 3 (Halt): they no longer chase. V then right click: they form a line. Settings > Solo > Peaceful On, new game: the timer stops. Quest log > Turn quests off: the panel goes.",
    S)

# ---------- 003 NaranxiaSettings (new LocalScript) ----------
new_patch("003", "NaranxiaSettings", "LocalScript", "StarterPlayer.StarterPlayerScripts",
    "The game's Settings screen: Game / Display & sound / Controls tabs with every row of settings.js in its order, each wired to a real option (camera speed, edge scrolling, "
    "wheel, boss camera, King's panel, health bars, reminders, tooltips, destination ring, off-screen arrows, tower reach, message time, FPS, clock, reduce motion, bug report, "
    "music and effects sliders, mute when hidden, hover sounds, graphics, interface size, glow, colour-blind), and the rebindable key list. Kept per player on the server.",
    "Title > Options, and the gear in game: three tabs; Controls: click Build farm, press U: the farm card shows U and U places a farm. Leave and rejoin: the options are kept.",
    src("NaranxiaSettings.lua"))

# ---------- 004 NaranxiaTitle ----------
T = []
t0 = open(snapf("NaranxiaTitle")).read()
a = t0.index("-- settings (settings.js drawSettings): the screen template with three tabs")
b = t0.index('lp:GetAttributeChangedSignal("OpenSettings"):Connect(function() if lp:GetAttribute("OpenSettings") then lp:SetAttribute("OpenSettings", false) openSettings() end end)\n')
b += len('lp:GetAttributeChangedSignal("OpenSettings"):Connect(function() if lp:GetAttribute("OpenSettings") then lp:SetAttribute("OpenSettings", false) openSettings() end end)\n')
T.append((t0[a:b], '''-- settings: the whole screen is NaranxiaSettings (every row of the game's settings, kept per player); the title opens it
local PREF = { sound = true }
local settings = nil
local function applyPrefs()
	lp:SetAttribute("Sound", PREF.sound)
	game:GetService("SoundService"):SetAttribute("Muted", not PREF.sound)
end
local function openSettings() lp:SetAttribute("OpenSettings", true) end
local function settingsOpen() local g = lp.PlayerGui:FindFirstChild("NaranxiaSettings") return g and g.Enabled end
'''))
a = t0.index('''	if io.KeyCode == Enum.KeyCode.Escape or io.KeyCode == Enum.KeyCode.Backspace then
		if settings then settings:Destroy() settings = nil''')
b = t0.index('''	elseif io.KeyCode == Enum.KeyCode.O and not settings then
		openSettings()
	end
''') + len('''	elseif io.KeyCode == Enum.KeyCode.O and not settings then
		openSettings()
	end
''')
body = t0[a:b]
lkey = re.search(r'elseif io.KeyCode == Enum.KeyCode.L and not overlay and not settings then (openPanel\("Load game".*?\))\n', body).group(1)
T.append((body, '''	-- the title's keys (title-menu.js): Enter plays, L Load game, T Tutorial, O Options; Backspace closes a sub screen. In game the keys are NaranxiaClient's
	if settingsOpen() then return end
	if io.KeyCode == Enum.KeyCode.Escape or io.KeyCode == Enum.KeyCode.Backspace then
		if overlay then closeOverlay() end
	elseif lp:GetAttribute("Title") then
		if io.KeyCode == Enum.KeyCode.Return then start()
		elseif io.KeyCode == Enum.KeyCode.T and not overlay then lp:SetAttribute("OpenGuide", true)
		elseif io.KeyCode == Enum.KeyCode.L and not overlay then ''' + lkey + '''
		elseif io.KeyCode == Enum.KeyCode.O and not overlay then openSettings()
		end
	end
'''))
edit_patch("004", "NaranxiaTitle",
    "The title's own small settings (Quests, Help text, Shadows, Sound, Camera speed and a key table that did nothing) give way to NaranxiaSettings; in game O no longer opens "
    "the settings (it mutes the sound, as in the game) and Backspace no longer opens them (it is the game's Esc: game menu).",
    "Title: O opens the full settings, Backspace closes them. In game: O mutes, Backspace with nothing selected opens the game menu.",
    T)

# ---------- 005 NaranxiaClient ----------
C = []
C.append(('''		label(b, UDim2.new(0, 4, 0, 2), UDim2.new(0, 14, 0, 12), tostring(i), 11, Color3.fromRGB(80, 60, 30), Enum.TextXAlignment.Left)''',
          '''		-- the card's key: the binding of its action (settings.js HK), set by the key block at the end of this script
		BHK = BHK or {}
		BHK[t] = label(b, UDim2.new(0, 4, 0, 2), UDim2.new(0, 22, 0, 12), "", 11, Color3.fromRGB(80, 60, 30), Enum.TextXAlignment.Left)'''))
C.append(('''	b.MouseButton1Click:Connect(function()
		stopPlacing()
		placing = t
''', '''	-- BUILDGO: the card's click, also called by the building's key
	BUILDGO = BUILDGO or {}
	BUILDGO[t] = function()
		stopPlacing()
		placing = t
'''))
C.append(('''(left click to place, R to turn, right click to cancel)")
	end)
end''', '''(left click to place, R to turn, right click to cancel)")
	end
	b.MouseButton1Click:Connect(BUILDGO[t])
end'''))
C.append(('''	b.MouseButton1Click:Connect(function()
		stopPlacing()
		placing = (tr[1]''', '''	TRAPGO = TRAPGO or {}
	TRAPGO[tr[1]] = function()
		stopPlacing()
		placing = (tr[1]'''))
C.append(('''(left click to place, Shift to place more, right click to cancel)")
	end)
end''', '''(left click to place, Shift to place more, right click to cancel)")
	end
	b.MouseButton1Click:Connect(TRAPGO[tr[1]])
	TRAPB = TRAPB or {}
	TRAPB[tr[1]] = b
end
''' + src("buildcats.lua").rstrip("\n")))
C.append(("		table.insert(TCARDS, { b = b, at = d.at, hk = hk })", "		table.insert(TCARDS, { b = b, at = d.at, hk = hk, t = t })"))
C.append(('''	b.MouseButton1Click:Connect(function()
		local best
''', '''	-- TRAINGO: the card's click (Shift + click trains five, like the game), also called by the unit's key
	TRAINGO = TRAINGO or {}
	TRAINGO[t] = function(times)
		local best
'''))
C.append(('''		if best then Cmd:FireServer("train", best:GetAttribute("Id"), t) else showToast("Build a " .. ((CFG.BUILD[d.at] and CFG.BUILD[d.at].name) or d.at):lower() .. " first") end
	end)
end''', '''		if best then for _ = 1, times or 1 do Cmd:FireServer("train", best:GetAttribute("Id"), t) end else showToast("Build a " .. ((CFG.BUILD[d.at] and CFG.BUILD[d.at].name) or d.at):lower() .. " first") end
	end
	b.MouseButton1Click:Connect(function() TRAINGO[t]((UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) and 5 or 1) end)
end'''))
C.append(("			if on then n += 1 tc.hk.Text = tostring(n) end", "			if on then n += 1 tc.hk.Text = (NXP and NXP.KDEF[tc.t]) and NXP.disp(tc.t) or \"\" end"))
C.append(('''	local function nextTab() local i = table.find(TABORDER, curTab) or 1 curTab = TABORDER[i % 3 + 1] showTab(curTab) end''',
          '''	local function nextTab() local i = table.find(TABORDER, curTab) or 1 curTab = TABORDER[i % 3 + 1] showTab(curTab) end
	-- PageUp: the tab before (desktop.js cycleTab -1)
	TABPREV = function() local i = table.find(TABORDER, curTab) or 1 curTab = TABORDER[(i - 2) % 3 + 1] showTab(curTab) end'''))
C.append(('''local over = frame(gui, UDim2.new(0.5, -200, 0.5, 170), UDim2.new(0, 400, 0, 70), Color3.fromRGB(40, 10, 14), 0.1)
local restartB = button(over, UDim2.new(0, 20, 0, 14), UDim2.new(1, -40, 1, -28), "Play again", 20, Color3.fromRGB(150, 40, 50))
NUI.skinPlate(restartB, "bad")''', '''-- the game over's actions (hud.js tier 3): Play again (green; Rematch in co-op) and Title Screen under it
local over = frame(gui, UDim2.new(0.5, -200, 0.5, 168), UDim2.new(0, 400, 0, 106), Color3.fromRGB(40, 10, 14), 1)
for _, c in ipairs(over:GetChildren()) do if c:IsA("UIStroke") then c:Destroy() end end
local restartB = button(over, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 48), #Players:GetPlayers() > 1 and "Rematch" or "Play again", 20, Color3.fromRGB(60, 150, 50))
NUI.skinPlate(restartB, "ok")
do
	local tb = button(over, UDim2.new(0, 0, 0, 60), UDim2.new(1, 0, 0, 44), "Title Screen", 18, Color3.fromRGB(40, 44, 56))
	NUI.skinPlate(tb, "rest")
	tb.MouseButton1Click:Connect(function() lp:SetAttribute("QuitTitle", true) end)
end'''))
C.append(('''	if io.UserInputType == Enum.UserInputType.MouseWheel and not gpe then dist = math.clamp(dist * (io.Position.Z > 0 and 0.88 or 1.14), 14, 520) end''',
          '''	-- the wheel (desktop.js): zoom (inverted by the option), Shift turns the building being placed, Ctrl turns the camera, Alt tilts it
	if io.UserInputType == Enum.UserInputType.MouseWheel and not gpe then
		local z = io.Position.Z
		if lp:GetAttribute("P_iz") then z = -z end
		if UIS:IsKeyDown(Enum.KeyCode.LeftShift) and placing then placeRot = (placeRot + (z > 0 and 1 or 3)) % 4
		elseif UIS:IsKeyDown(Enum.KeyCode.LeftControl) then yaw += (z > 0) and -0.12 or 0.12
		elseif UIS:IsKeyDown(Enum.KeyCode.LeftAlt) then pitch = math.clamp(pitch + ((z > 0) and 0.05 or -0.05), math.rad(20), math.rad(85))
		else dist = math.clamp(dist * (z > 0 and 0.88 or 1.14), 14, 520) end
	end'''))
C.append(('''		if placing then
			local h = mouseHit()
			if h then
				local p = h.Position''', '''		if placing == "demolish" then
			-- demolish mode (key P): the building clicked is pulled down
			local h = mouseHit()
			local m = h and modelOf(h.Instance)
			if m and m:GetAttribute("Kind") == "Building" and m:GetAttribute("Type") ~= "castle" then Cmd:FireServer("demolish", m:GetAttribute("Id")) end
			stopPlacing()
			return
		end
		if placing then
			local h = mouseHit()
			if h then
				local p = h.Position'''))
C.append(('''			Cmd:FireServer("move", ids, h.Position.X, h.Position.Z); if _G.NxSnd then _G.NxSnd("order") end''',
          '''			Cmd:FireServer("move", ids, h.Position.X, h.Position.Z, FORMI or 0); DEST = { p = h.Position, t = os.clock() }; if _G.NxSnd then _G.NxSnd("order") end'''))
C.append(('''	elseif io.KeyCode == Enum.KeyCode.R and placing then
		placeRot = (placeRot + 1) % 4
	elseif io.KeyCode == Enum.KeyCode.Escape then
		stopPlacing(); clearSel()
	end''', '''	end'''))
C.append(('''		if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then focus += fwd * spd end
		if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then focus -= fwd * spd end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then focus += right * spd end
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then focus -= right * spd end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then yaw += 1.6 * dt end
		if UIS:IsKeyDown(Enum.KeyCode.E) then yaw -= 1.6 * dt end''', '''		-- the game's camera speed (Slow 0.6, Normal 1, Fast 1.6), Shift twice as fast, the keys of the player's bindings (W A S D, turn Z X)
		spd *= (lp:GetAttribute("P_csp") or 1) * ((UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) and 2 or 1)
		NOKEY = NOKEY or function() return false end
		local kd = (CAMDOWN and not lp:GetAttribute("Title")) and CAMDOWN or NOKEY
		if kd("up") or UIS:IsKeyDown(Enum.KeyCode.Up) then focus += fwd * spd end
		if kd("down") or UIS:IsKeyDown(Enum.KeyCode.Down) then focus -= fwd * spd end
		if kd("right") or UIS:IsKeyDown(Enum.KeyCode.Right) then focus += right * spd end
		if kd("left") or UIS:IsKeyDown(Enum.KeyCode.Left) then focus -= right * spd end
		if kd("rotL") then yaw += 1.6 * dt end
		if kd("rotR") then yaw -= 1.6 * dt end
		-- edge scrolling (option): the pointer at the edge of the window moves the view
		if lp:GetAttribute("P_es") and spd > 0 and not lp:GetAttribute("Title") then
			local m, vs = UIS:GetMouseLocation(), cam.ViewportSize
			if m.X <= 3 then focus -= right * spd elseif m.X >= vs.X - 3 then focus += right * spd end
			if m.Y <= 3 then focus += fwd * spd elseif m.Y >= vs.Y - 3 then focus -= fwd * spd end
		end'''))
C.append(("	if lp:GetAttribute(\"Title\") then yaw += dt * 0.06 end", "	if lp:GetAttribute(\"Title\") and not lp:GetAttribute(\"P_rm\") then yaw += dt * 0.06 end -- reduce motion stops the drift"))
C.append(("local function showToast(a) toast.Text = a; toastT = 3 end", "local function showToast(a) toast.Text = a; toastT = 3 * (lp:GetAttribute(\"P_msgk\") or 1) end -- Messages stay: Short, Normal, Long"))
C.append(('''	sb.Color3 = (m:GetAttribute("Kind") == "Building") and GOLD or Color3.fromRGB(90, 255, 120)''',
          '''	sb.Color3 = (m:GetAttribute("Kind") == "Building") and GOLD or (lp:GetAttribute("P_cb") and Color3.fromRGB(140, 196, 255) or Color3.fromRGB(90, 255, 120))'''))
C.append(('''		RMB.l = m
	end
end)
''', '''		RMB.l = m
	end
end)
''' + src("client_keys.lua")))
edit_patch("005", "NaranxiaClient",
    "The game's keyboard and the options that live in the HUD script: every action of settings.js on the player's bindings (1-5 train, 6-9 / 0 / C J K ; walls gate tower path house "
    "barracks farm storage academy, Y U ground, G Masonry, P demolish, R rotate, V formation, O sound, N wave, H base, Q army, E peasants, . idle, M world map, F speed, "
    "Space pause, Z X turn, < > [ ] ` ! King skills, F1 F2 follow / hold, * King view), 1-4 stances with soldiers selected, Backspace as the game's Esc, Delete, PgUp, Tab, "
    "Home, End, Ctrl+A, Ctrl+S, + -, the wheel with Shift / Ctrl / Alt, Shift + click trains five; camera speed, edge scrolling, invert zoom, boss camera, reminders, tooltips, "
    "destination ring, off-screen arrows, tower reach, FPS, clock, message time, reduce motion, colour-blind selection, autosave and pause when away; card key labels follow "
    "the bindings; game over: green Play again (Rematch in co-op) and Title Screen.",
    "In game: 6 places a wall, Q selects the army, 3 halts it, V then right click forms a line, Backspace drops the selection then opens the game menu, M opens the world map, Tab goes to the last attack.",
    C)

# ---------- 006 NaranxiaHUDExtra ----------
H = []
H.append(('''local skeys = { [Enum.KeyCode.One] = "cry", [Enum.KeyCode.Two] = "charge", [Enum.KeyCode.Three] = "heal", [Enum.KeyCode.Four] = "iron", [Enum.KeyCode.Five] = "arms", [Enum.KeyCode.Six] = "rmp" }
game:GetService("UserInputService").InputBegan:Connect(function(io, gpe)
	if gpe or lp:GetAttribute("Title") then return end
	local k = skeys[io.KeyCode]
	if k then Cmd:FireServer("skill", k) end
end)''', '''-- (the skill keys are the game's < > [ ] ` !, read with every other key in NaranxiaClient; 1 to 5 train units as in the game)'''))
H.append(('''game:GetService("UserInputService").InputBegan:Connect(function(io, gpe) if not gpe and io.KeyCode == Enum.KeyCode.K and not lp:GetAttribute("Title") then tree.Visible = not tree.Visible end end)''',
          '''-- (K is the storage key in the game: the talent window opens from the King's bar)'''))
H.append(('''	kb.Text = "King Lv " .. l .. "  -  a talent to choose [K]" .. ((pts > 1) and ("  (+" .. pts .. ")") or "")''',
          '''	kb.Text = "King Lv " .. l .. "  -  a talent to choose" .. ((pts > 1) and ("  (+" .. pts .. ")") or "")
	-- King's panel (option): Full also shows the level row, Skills only drops the orders and the xp line unless the King's view is on
	local kp = lp:GetAttribute("P_kpan") or 1
	if kp == 0 and pts <= 0 then kb.Visible = not title kb.Text = "King Lv " .. l .. ((nx > 0) and ("  XP " .. x .. "/" .. nx) or "  MAX") end
	kxpBar.Visible = not title and kp ~= 2
	for _, ob in pairs(ORDB) do ob.Visible = kp ~= 2 or lp:GetAttribute("KingCam") == true end'''))
H.append(('''jB.MouseButton1Click:Connect(function() jl.Visible = not jl.Visible end)''',
          '''-- Log opens the game's centred quest log (QUESTLOGWIN below); the old side list stays hidden
jB.MouseButton1Click:Connect(function() lp:SetAttribute("QuestLogOpen", not lp:GetAttribute("QuestLogOpen")) end)'''))
H.append(('''	qp.Visible = (not hidden) and i > 0 and lp:GetAttribute("Quests") ~= false and not lp:GetAttribute("Title")''',
          '''	qp.Visible = (not hidden) and i > 0 and State:GetAttribute("QuestsOn") ~= false and not lp:GetAttribute("Title") and not lp:GetAttribute("QuestLogOpen") and not lp:GetAttribute("WorldMap")'''))
H.append(('''baseB = mbtn(0, 40, 112, 36, "  Base", function() setMode("Base") end)
mapB = mbtn(116, 40, 112, 36, "  Map", function() setMode("Map") end)''', '''-- the game's two buttons under the minimap: Base takes the view home [H], Map opens the world map [M]
baseB = mbtn(0, 40, 112, 36, "  Base", function() lp:SetAttribute("CamHome", os.clock()) end)
mapB = mbtn(116, 40, 112, 36, "  Map", function() lp:SetAttribute("WorldMap", true) end)'''))
H.append(('''	for m in pairs(HURT) do''', '''	-- every bar with the option Health bars: Always, or while Alt is held (game: Hold Alt)
	local src = HURT
	local ALLB = lp:GetAttribute("P_hba") == true or game:GetService("UserInputService"):IsKeyDown(Enum.KeyCode.LeftAlt)
	if ALLB then src = {} for _, f in ipairs({ G.Units, G.Structures }) do for _, m in ipairs(f:GetChildren()) do src[m] = true end end end
	for m in pairs(src) do'''))
H.append(('''			if hp and mx and mx > 0 and hp < mx and hp > 0 and m.Parent then''', '''			if hp and mx and mx > 0 and (hp < mx or ALLB) and hp > 0 and m.Parent then'''))
H.append(('''						b.fill.BackgroundColor3 = (team == "zombie") and Color3.fromRGB(200, 60, 60) or ((f > 0.5) and Color3.fromRGB(90, 200, 80) or (f > 0.25 and Color3.fromRGB(230, 190, 60) or Color3.fromRGB(220, 70, 60)))''',
          '''						-- colour-blind mode: green becomes blue and red orange (drawing.js CBP)
						local cbm = lp:GetAttribute("P_cb") == true
						b.fill.BackgroundColor3 = (team == "zombie") and (cbm and Color3.fromRGB(255, 179, 71) or Color3.fromRGB(200, 60, 60)) or ((f > 0.5) and (cbm and Color3.fromRGB(42, 104, 184) or Color3.fromRGB(90, 200, 80)) or (f > 0.25 and Color3.fromRGB(230, 190, 60) or (cbm and Color3.fromRGB(138, 74, 0) or Color3.fromRGB(220, 70, 60))))'''))
H.append(('''	elseif io.KeyCode == Enum.KeyCode.F8 then
		rp.Visible = not rp.Visible
		if rp.Visible then box.Text = report() end
	end
end)''', '''	elseif io.KeyCode == Enum.KeyCode.F8 then
		rp.Visible = not rp.Visible
		if rp.Visible then box.Text = report() end
	elseif io.KeyCode == Enum.KeyCode.Backspace and rp.Visible then
		task.defer(function() rp.Visible = false lp:SetAttribute("BugOpen", false) end)
	end
	if rp.Visible then lp:SetAttribute("BugOpen", true) elseif io.KeyCode == Enum.KeyCode.F8 then lp:SetAttribute("BugOpen", false) end
end)
-- the settings' Report a bug [F8]
lp:GetAttributeChangedSignal("OpenBug"):Connect(function()
	if lp:GetAttribute("OpenBug") then lp:SetAttribute("OpenBug", false) rp.Visible = true box.Text = report() lp:SetAttribute("BugOpen", true) end
end)'''))
H.append(('''	TS:Create(f, TweenInfo.new(0.35), { Position = UDim2.new(1, -310, 0, 150) }):Play()''', '''	TS:Create(f, TweenInfo.new(lp:GetAttribute("P_rm") and 0 or 0.35), { Position = UDim2.new(1, -310, 0, 150) }):Play() -- reduce motion: no slide'''))
H.append(('''		TS:Create(f, TweenInfo.new(0.35), { Position = UDim2.new(1, 10, 0, 150) }):Play()''', '''		TS:Create(f, TweenInfo.new(lp:GetAttribute("P_rm") and 0 or 0.35), { Position = UDim2.new(1, 10, 0, 150) }):Play()'''))
H.append(('''		if ok then puff(cf.Position + Vector3.new(0, 6, 0), Color3.fromRGB(150, 146, 136), 30, 6) end
	end
end)
''', '''		if ok then puff(cf.Position + Vector3.new(0, 6, 0), Color3.fromRGB(150, 146, 136), 30, 6) end
	end
end)
''' + src("hud_log_map.lua")))
edit_patch("006", "NaranxiaHUDExtra",
    "HUD panels as in the game: the quest log is the centred two-column window of ref 21 (chapters, boxes, rewards, progress, Turn quests off / on, Hide / Show panel, Close) "
    "and a folded panel comes back from a small plate; the world map (M, Map button) is the game's modal (island, base, portals, camps, a click jumps the view); Base takes "
    "the view home; 1-6 no longer fire King skills (they train, as in the game) and K no longer opens the talents (K builds storage); King's panel option; health bars "
    "always / Alt; colour-blind bars; F8 from the settings; reduce motion on the toasts.",
    "In game: Log opens the centred window like dist/qa/ref/21_questlog.jpg; Turn quests off hides the panel; Map opens the world map, a click on it moves the view.",
    H)

# ---------- 007 NaranxiaGameMenu ----------
G = []
G.append(('''	if io.KeyCode == Enum.KeyCode.M then
		if lp:GetAttribute("Title") or lp:GetAttribute("Picking") then return end
		if gui.Enabled then hide() else build() show() end''', '''	-- Backspace (the game's Esc; Roblox keeps Esc for its own menu) closes the menu; it opens from the top bar's menu button and from Backspace
	-- in game (NaranxiaClient). M is the world map, as in the game. Closing is deferred so the same press does not open it again.
	if (io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape) and gui.Enabled then
		if os.clock() - (SHOWNT or 0) > 0.15 then task.defer(hide) end'''))
G.append(('''local function show() sel = 1 gui.Enabled = true end''', '''local function show() sel = 1 gui.Enabled = true SHOWNT = os.clock() end'''))
G.append(('''	K.footer(holder, UW, UH, { { "^v", "Move" }, { "Enter", "Select" }, { "M", "Back to Game" } })''',
          '''	K.footer(holder, UW, UH, { { "^v", "Move" }, { "Enter", "Select" }, { "Bksp", "Back to Game" } })'''))
G.append(('''lp:GetAttributeChangedSignal("OpenGameMenu"):Connect(function()''', '''-- the game over's Title Screen button
lp:GetAttributeChangedSignal("QuitTitle"):Connect(function() if lp:GetAttribute("QuitTitle") then lp:SetAttribute("QuitTitle", false) quit() end end)
lp:GetAttributeChangedSignal("OpenGameMenu"):Connect(function()'''))
edit_patch("007", "NaranxiaGameMenu",
    "The game menu closes with Backspace (the game's Esc) instead of M (M is the world map in the game); the game over's Title Screen goes through its quit.",
    "In game: Backspace opens the menu, Backspace again closes it; M opens the world map. Game over > Title Screen: back to the title.",
    G)

# ---------- 008 NaranxiaSound ----------
D = []
D.append(('''local function on() return lp:GetAttribute("Sound") ~= false end''', '''-- the volumes of the settings (Music, Sound effects: the game squares them; 0.55 is its default) and Mute when the game is hidden
function VOLM() local v = lp:GetAttribute("P_vM") or 0.55 return (v / 0.55) ^ 2 end
function VOLS() local v = lp:GetAttribute("P_vS") or 0.55 return (v / 0.55) ^ 2 end
BGMUTE = false
game:GetService("UserInputService").WindowFocusReleased:Connect(function() BGMUTE = lp:GetAttribute("P_mbg") == true end)
game:GetService("UserInputService").WindowFocused:Connect(function() BGMUTE = false end)
local function on() return lp:GetAttribute("Sound") ~= false and not BGMUTE end'''))
D.append(('''			if th == cur and not stingOn then tv = LEVEL[th]''', '''			if th == cur and not stingOn then tv = LEVEL[th] * VOLM()'''))
D.append(('''	snd.Volume = LEVEL[th]; snd.TimePosition = 0; snd:Play()''', '''	snd.Volume = LEVEL[th] * VOLM(); snd.TimePosition = 0; snd:Play()'''))
D.append(('''	s:Stop(); s.SoundId = id; s.Volume = g * v; s.PlaybackSpeed = 1 + p; s:Play()''', '''	s:Stop(); s.SoundId = id; s.Volume = g * v * VOLS(); s.PlaybackSpeed = 1 + p; s:Play()'''))
D.append(('''		o.MouseEnter:Connect(function() snd("hover") end)''', '''		o.MouseEnter:Connect(function() if lp:GetAttribute("P_hvs") ~= false then snd("hover") end end) -- option: sounds over buttons'''))
edit_patch("008", "NaranxiaSound",
    "The settings' Music and Sound effects sliders, Mute when the game is hidden and Sounds when the pointer passes over buttons change the real volumes.",
    "Settings > Display & sound: Music at 0 silences the music, effects at 100 are louder; hover sounds Off: no tick over buttons.",
    D)

# ---------- 009 NaranxiaKing ----------
KG = []
KG.append(('''		if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then v += fwd end
		if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then v -= fwd end
		if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then v += right end
		if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then v -= right end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then yaw += 1.6 * dt end
		if UIS:IsKeyDown(Enum.KeyCode.E) then yaw -= 1.6 * dt end''', '''		-- the camera keys of the player's bindings (W A S D, turn Z X; Q and E select the army and the peasants in the game)
		KNP = KNP or require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
		KKD = KKD or function(a) for _, c in ipairs(KNP.combos(KNP.key(a))) do if c[1] and UIS:IsKeyDown(c[1]) then return true end end return false end
		local kd = KKD
		if kd("up") or UIS:IsKeyDown(Enum.KeyCode.Up) then v += fwd end
		if kd("down") or UIS:IsKeyDown(Enum.KeyCode.Down) then v -= fwd end
		if kd("right") or UIS:IsKeyDown(Enum.KeyCode.Right) then v += right end
		if kd("left") or UIS:IsKeyDown(Enum.KeyCode.Left) then v -= right end
		if kd("rotL") then yaw += 1.6 * dt end
		if kd("rotR") then yaw -= 1.6 * dt end'''))
edit_patch("009", "NaranxiaKing",
    "The King's view turns with Z / X (the game's rotL / rotR) and walks on the player's camera bindings; Q / E are Select army / Select peasants in the game.",
    "King's view: Z and X turn, Q selects the army instead of turning.",
    KG)

# ---------- 010 NaranxiaGuide ----------
GD = [('''	if io.KeyCode == Enum.KeyCode.Backspace then hide()''', '''	if io.KeyCode == Enum.KeyCode.Backspace then task.defer(hide) -- deferred: the same press must not open the game menu behind''')]
edit_patch("010", "NaranxiaGuide", "Backspace closes the guide without the same press reaching the game's Backspace (which would open the game menu).",
    "In game: open the guide, press Backspace: it closes and the game menu does not open.", GD)

# ---------- 011 NaranxiaUI ----------
U = [('''		local s = a.Y / 720
''', '''		-- the settings' Interface size (Small 0.8, Normal 1, Large 1.25, Huge 1.6)
		local lp0 = game:GetService("Players").LocalPlayer
		local s = a.Y / 720 * math.clamp((lp0 and lp0:GetAttribute("P_ui")) or 1, 0.8, 1.6)
'''), ('''	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()''', '''	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	do local lp0 = game:GetService("Players").LocalPlayer if lp0 then lp0:GetAttributeChangedSignal("P_ui"):Connect(fit) end end
	fit()''')]
edit_patch("011", "NaranxiaUI", "Interface size of the settings scales every screen built on the kit (title, settings, game menu, guide, quest log, world map).",
    "Settings > Interface size Large: the menus grow at once.", U)

# ---------- 012 NaranxiaIntro ----------
I = [('''task.wait(0.4)
-- the sun rises''', '''-- Studio intro (option): First launch only skips the studio card after the first time (the loading card stays)
local NPI = require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
NPI.ready(3)
local QUICK = NPI.get("qi") and NPI.get("seenIntro")
NPI.set("seenIntro", true)
if QUICK then c1.Visible = false else
task.wait(0.4)
-- the sun rises'''), ('''task.wait(0.44)
if skipped then return end
-- LOADGATE''', '''task.wait(0.44)
if skipped then return end
end
-- LOADGATE''')]
edit_patch("012", "NaranxiaIntro", "The settings' Studio intro row: First launch only plays the Hammerdawn card once, then goes straight to the loading card.",
    "Settings > Studio intro: First launch only, rejoin twice: the second time the studio card does not play.", I)
