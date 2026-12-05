-- KEYS: the game's keyboard (input/desktop.js, input/shortcuts.js) on the bindings of NaranxiaPrefs, and the options of the settings that live in this script
-- (camera, reminders, tooltips, where the selection goes, arrows to the dead out of sight, a tower's reach, FPS, clock, autosave, pause when away).
-- Roblox keeps Esc for its own menu: Backspace does what the game's Esc does (drop the box, the quest log, the world map, the placement, the selection, then the game menu).
do
	local NP = require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
	NXP = NP
	local KC = Enum.KeyCode
	-- Tab is the game's "attacks one after another": Roblox's player list (Tab) is put away; the game has no player list
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
	local Players = game:GetService("Players")
	local function solo() return #Players:GetPlayers() <= 1 end
	local function inGame() return not lp:GetAttribute("Title") and not lp:GetAttribute("Picking") and State:GetAttribute("Phase") ~= "over" end
	-- a menu over the game takes the keys
	local function modal()
		local pg = lp.PlayerGui
		for _, n in ipairs({ "NaranxiaGameMenu", "NaranxiaSettings", "NaranxiaGuide" }) do local g = pg:FindFirstChild(n) if g and g.Enabled then return true end end
		return lp:GetAttribute("BugOpen") == true
	end
	local function snd(n) if _G.NxSnd then _G.NxSnd(n) end end
	local function selWhere(f) clearSel() for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and f(m) then addSel(m) end end end
	local function camTo(p) if p then focus = Vector3.new(p.X, p.Y, p.Z) end end
	local function home() local p = State:GetAttribute("CastlePos") if p then focus = Vector3.new(p.X, p.Y, p.Z + 60) end end
	-- the minimap's Base button and a click on the world map move the view
	lp:GetAttributeChangedSignal("CamHome"):Connect(home)
	lp:GetAttributeChangedSignal("CamTo"):Connect(function() local p = lp:GetAttribute("CamTo") if typeof(p) == "Vector3" then camTo(p) end end)
	local function centre(list)
		local s, n = Vector3.zero, 0
		for _, m in ipairs(list) do if m.Parent then s += m:GetPivot().Position n += 1 end end
		return n > 0 and s / n or nil
	end
	local function idle(m) return m:GetAttribute("Type") == "peasant" and (m:GetAttribute("Job") or "") == "" and (m:GetAttribute("Carry") or 0) == 0 end
	-- the camera keys, read every frame by the camera (CAMDOWN), on the player's bindings
	CAMDOWN = function(a)
		for _, c in ipairs(NP.combos(NP.key(a))) do if c[1] and UIS:IsKeyDown(c[1]) then return true end end
		return false
	end
	-- the hotkey labels of the cards follow the bindings
	local function labels()
		for t, l in pairs(BHK or {}) do l.Text = NP.KDEF[t] and NP.disp(t) or "" end
	end
	labels()
	NP.Changed:Connect(function(k) if k == "keys" then labels() end end)
	FORMI = 0
	local FORMS = { "None", "Line", "Block", "Wedge", "Ring" }
	local idleI, idleT = 0, 0
	local ALERTS, alertI, alertT = {}, 0, 0
	State:GetAttributeChangedSignal("Alert"):Connect(function()
		local p = State:GetAttribute("Alert")
		if typeof(p) ~= "Vector3" then return end
		local last = ALERTS[#ALERTS]
		if last and (last - p).Magnitude < 40 then ALERTS[#ALERTS] = p return end
		table.insert(ALERTS, p)
		if #ALERTS > 8 then table.remove(ALERTS, 1) end
	end)
	local AUTOP = false
	local function act(a)
		if a == "map" then lp:SetAttribute("WorldMap", not lp:GetAttribute("WorldMap")) return end
		-- the dragon rider commands nothing (game: roleHooks.rider)
		if lp:GetAttribute("Dragon") then return end
		if a == "cry" or a == "charge" or a == "heal" or a == "iron" or a == "arms" or a == "rmp" then Cmd:FireServer("skill", a) return end
		if a == "follow" or a == "hold" then Cmd:FireServer("army", a) return end
		if a == "view" then lp:SetAttribute("KingCam", not lp:GetAttribute("KingCam")) return end
		if lp:GetAttribute("WorldMap") then return end
		if TRAINGO and TRAINGO[a] then TRAINGO[a](1) return end
		if BUILDGO and BUILDGO[a] then BUILDGO[a]() return end
		if a == "raise" and TRAPGO and TRAPGO.terra_raise then TRAPGO.terra_raise() return end
		if a == "dig" and TRAPGO and TRAPGO.terra_lower then TRAPGO.terra_lower() return end
		if a == "upgrade" then Cmd:FireServer("research", "masonry") return end
		if a == "demolish" then
			stopPlacing() placing = "demolish" showToast("Demolish: click one of your buildings (right click to cancel)") return
		end
		if a == "rotate" then
			if placing and placing ~= "demolish" then placeRot = (placeRot + 1) % 4 showToast("Rotated " .. placeRot * 90 .. " deg")
			elseif #selected == 1 and selected[1]:GetAttribute("Kind") == "Building" then Cmd:FireServer("rotate", selected[1]:GetAttribute("Id")) end
		elseif a == "form" then FORMI = (FORMI + 1) % 5 showToast("Formation: " .. FORMS[FORMI + 1])
		elseif a == "sound" then
			MUTED = not MUTED
			game:GetService("SoundService"):SetAttribute("Muted", MUTED)
			lp:SetAttribute("Sound", not MUTED)
			for _, g in ipairs(game:GetService("SoundService"):GetChildren()) do if g:IsA("SoundGroup") then g.Volume = MUTED and 0 or 1 end end
			ICONS.set(sndI, MUTED and "mute" or "sound")
		elseif a == "idle" then
			local I = {}
			for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and idle(m) then I[#I + 1] = m end end
			if #I == 0 then showToast("No idle peasants") return end
			-- pressed again within 4 s: the camera goes on to the next idle peasant
			idleI = (os.clock() - idleT < 4) and idleI + 1 or 0
			idleT = os.clock()
			clearSel() for _, m in ipairs(I) do addSel(m) end
			camTo(I[idleI % #I + 1]:GetPivot().Position)
			showToast(#I .. " idle peasant" .. (#I > 1 and "s" or "") .. " selected")
		elseif a == "wave" then Cmd:FireServer("callwave")
		elseif a == "home" then home()
		elseif a == "army" then selWhere(function(m) local t = m:GetAttribute("Type") return t ~= "peasant" and t ~= "king" end)
		elseif a == "peas" then selWhere(function(m) return m:GetAttribute("Type") == "peasant" end)
		elseif a == "pause" then AUTOP = false Cmd:FireServer("pause")
		elseif a == "speed" then if solo() then Cmd:FireServer("speed") showToast("Game speed x" .. ((State:GetAttribute("Speed") or 1) % 3 + 1)) end
		end
	end
	UIS.InputBegan:Connect(function(io, gpe)
		-- a click after the game paused itself (focus lost) resumes it, like the game
		if io.UserInputType == Enum.UserInputType.MouseButton1 and AUTOP and State:GetAttribute("Paused") then AUTOP = false Cmd:FireServer("pause", false) end
		if gpe or io.UserInputType ~= Enum.UserInputType.Keyboard or NP.typing() or not inGame() or modal() then return end
		local k = io.KeyCode
		local ctrl = UIS:IsKeyDown(KC.LeftControl) or UIS:IsKeyDown(KC.RightControl)
		local shift = UIS:IsKeyDown(KC.LeftShift) or UIS:IsKeyDown(KC.RightShift)
		if k == KC.Backspace then
			if dragStart then dragStart = nil selRect.Visible = false
			elseif lp:GetAttribute("QuestLogOpen") then lp:SetAttribute("QuestLogOpen", false)
			elseif lp:GetAttribute("WorldMap") then lp:SetAttribute("WorldMap", false)
			elseif placing then stopPlacing()
			elseif #selected > 0 then clearSel()
			elseif BCAT then BCATSET(nil)
			else lp:SetAttribute("OpenGameMenu", true) end
			return
		end
		-- Delete pulls down the selected building of yours (shortcuts.js)
		if k == KC.Delete then
			local m = selected[1]
			if #selected == 1 and m:GetAttribute("Kind") == "Building" and m:GetAttribute("Type") ~= "castle" then Cmd:FireServer("demolish", m:GetAttribute("Id")) clearSel() end
			return
		end
		if k == KC.PageUp then TABPREV() return end
		-- Tab: the attacks one after another (each press within 4 s goes one further back)
		if k == KC.Tab then
			alertI = (os.clock() - alertT < 4) and alertI + 1 or 0
			alertT = os.clock()
			local p = ALERTS[#ALERTS - (#ALERTS > 0 and alertI % #ALERTS or 0)]
			if p then camTo(p) else showToast("No recent attack") end
			return
		end
		if k == KC.Home then home() return end
		if k == KC.End then
			local c = centre(selected)
			if c then camTo(c) else showToast("Nothing selected") end
			return
		end
		if ctrl and k == KC.A then selWhere(function(m) local t = m:GetAttribute("Type") return t ~= "peasant" and t ~= "king" end) return end
		if ctrl and k == KC.S then Cmd:FireServer("save") return end
		if ctrl then return end
		-- 1 to 4 with soldiers selected: Aggressive, Defensive, Halt, Stop
		if not shift and (k == KC.One or k == KC.Two or k == KC.Three or k == KC.Four) then
			local ids = myUnits(selected)
			local any = false
			for _, m in ipairs(selected) do if m:GetAttribute("Kind") == "Unit" and m:GetAttribute("Type") ~= "peasant" then any = true end end
			if any and #ids > 0 then
				Cmd:FireServer("stance", ids, ({ [KC.One] = "agg", [KC.Two] = "def", [KC.Three] = "hold", [KC.Four] = "stop" })[k])
				snd("order")
				return
			end
		end
		local a = NP.act(io)
		if not a then
			-- hard-wired beside the settings, only for keys bound to nothing: + and = zoom in, - zoom out, , idle peasants
			if k == KC.Equals or k == KC.Plus or k == KC.KeypadPlus then dist = math.clamp(dist * 0.88, 14, 520)
			elseif k == KC.Minus or k == KC.KeypadMinus then dist = math.clamp(dist * 1.14, 14, 520)
			elseif k == KC.Comma then act("idle") end
			return
		end
		act(a)
	end)
	-- PAUSE WHEN AWAY (core/background-loop.js): a solo game pauses itself when the window loses focus
	UIS.WindowFocusReleased:Connect(function()
		if NP.get("ap") and solo() and inGame() and not State:GetAttribute("Paused") and State:GetAttribute("Started") then AUTOP = true Cmd:FireServer("pause", true) end
	end)
	-- AUTOSAVE (settings: Autosave, Autosave every 1 / 3 / 5 / 10 min)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(10)
			if not NP.get("as") or not inGame() then last = os.clock()
			elseif os.clock() - last >= (NP.get("asi") or 3) * 60 then last = os.clock() Cmd:FireServer("save", "auto") end
		end
	end)
	-- SHOW THE BOSS WHEN IT COMES: the view goes to the giant once
	State:GetAttributeChangedSignal("BossName"):Connect(function()
		if (State:GetAttribute("BossName") or "") == "" or not NP.get("bcam") or lp:GetAttribute("KingCam") or not inGame() then return end
		task.wait(0.5)
		for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Boss") then camTo(m:GetPivot().Position) break end end
	end)
	-- FPS and the clock, top left under the bar
	local info = label(gui, UDim2.new(0, 8, 0, 50), UDim2.new(0, 200, 0, 18), "", 13, Color3.fromRGB(200, 210, 225), Enum.TextXAlignment.Left)
	info.TextStrokeTransparency = 0.5
	local fr, ft = 0, 0
	-- tooltip under the pointer (units, buildings, resources), the destination ring, the arrow towards the dead out of sight, a tower's reach
	local tip = label(gui, UDim2.new(), UDim2.new(0, 0, 0, 22), "", 14, Color3.fromRGB(240, 230, 210), Enum.TextXAlignment.Left)
	tip.AutomaticSize = Enum.AutomaticSize.X; tip.BackgroundTransparency = 0.15; tip.BackgroundColor3 = Color3.fromRGB(14, 18, 28); tip.Visible = false; tip.ZIndex = 20
	do local p = Instance.new("UIPadding") p.PaddingLeft = UDim.new(0, 6) p.PaddingRight = UDim.new(0, 6) p.Parent = tip end
	local arrow = label(gui, UDim2.new(), UDim2.new(0, 28, 0, 28), "^", 26, Color3.fromRGB(255, 90, 80))
	arrow.AnchorPoint = Vector2.new(0.5, 0.5); arrow.Visible = false; arrow.TextStrokeTransparency = 0.2
	local function disc(col)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false
		p.Material = Enum.Material.Neon; p.Color = col; p.Transparency = 1
		p.Parent = workspace
		return p
	end
	local ring, reach = disc(Color3.fromRGB(120, 230, 120)), disc(Color3.fromRGB(255, 220, 120))
	DEST = nil
	local mouseT, lastM, acc2 = 0, Vector2.zero, 0
	local N = { popF = false, idleT = 0, w10 = -1, kl = false, cl = false }
	RunService.RenderStepped:Connect(function(dt)
		fr += 1 ft += dt
		if ft >= 0.5 then
			local s = {}
			if NP.get("fps") then s[#s + 1] = "FPS " .. math.round(fr / ft) end
			if NP.get("clk") then s[#s + 1] = os.date("%H:%M") end
			info.Text = table.concat(s, "   ") info.Visible = #s > 0 and inGame()
			fr, ft = 0, 0
		end
		local m = UIS:GetMouseLocation()
		if (m - lastM).Magnitude > 2 then mouseT = 0 lastM = m else mouseT += dt end
		acc2 += dt
		if acc2 < 0.15 then return end
		acc2 = 0
		local on = inGame() and not lp:GetAttribute("KingCam")
		local h = on and mouseHit()
		local hm = h and modelOf(h.Instance)
		-- tooltip after the pointer rests half a second, gone after eight seconds without a move
		if hm and NP.get("utp") and mouseT > 0.5 and mouseT < 8 then
			local t = hm:GetAttribute("Type") or ""
			local d = CFG.BUILD[t] or CFG.UNITS[t]
			local s = (d and d.name) or (hm:GetAttribute("Kind") == "Node" and CFG.RES_NAMES[hm:GetAttribute("Res")]) or t
			if hm:GetAttribute("HP") and hm:GetAttribute("MaxHP") then s ..= "   " .. math.ceil(hm:GetAttribute("HP")) .. " / " .. math.floor(hm:GetAttribute("MaxHP")) end
			if hm:GetAttribute("Amount") then s ..= "   " .. math.floor(hm:GetAttribute("Amount")) end
			tip.Text = s tip.Position = UDim2.new(0, m.X + 16, 0, m.Y + 12) tip.Visible = true
		else tip.Visible = false end
		-- a tower's reach under the pointer
		local rd = hm and hm:GetAttribute("Kind") == "Building" and CFG.BUILD[hm:GetAttribute("Type") or ""]
		if rd and rd.shoot and NP.get("hrg") then
			local r = rd.shoot.range + ((hm:GetAttribute("Up") == 1) and 32 or 0) + (rd.size or 1) * 2
			local p = hm:GetPivot().Position
			reach.Size = Vector3.new(0.3, r * 2, r * 2) reach.CFrame = CFrame.new(p.X, (h and h.Position.Y or p.Y) + 0.3, p.Z) * CFrame.Angles(0, 0, math.pi / 2) reach.Transparency = 0.82
		else reach.Transparency = 1 end
		-- where the selected units go: a ring at the last order until they are there
		local dv = false
		if DEST and NP.get("dst") and on and os.clock() - DEST.t < 30 then
			for _, sm in ipairs(selected) do if sm.Parent and sm:GetAttribute("Kind") == "Unit" and (sm:GetPivot().Position - DEST.p).Magnitude > 6 then dv = true break end end
		end
		if dv then ring.Size = Vector3.new(0.3, 5, 5) ring.CFrame = CFrame.new(DEST.p + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2) ring.Transparency = 0.5 else ring.Transparency = 1 end
		-- an arrow at the edge towards the nearest dead when none is in sight
		arrow.Visible = false
		if on and NP.get("osm") and (State:GetAttribute("Zombies") or 0) > 0 then
			local best, bd, seen = nil, 1e9, false
			for _, z in ipairs(FU:GetChildren()) do
				if z:GetAttribute("Team") == "zombie" then
					local p = z:GetPivot().Position
					local _, vis = cam:WorldToViewportPoint(p)
					if vis then seen = true break end
					local d2 = (p - focus).Magnitude
					if d2 < bd then best, bd = p, d2 end
				end
			end
			if best and not seen then
				local v = cam.CFrame:PointToObjectSpace(best)
				-- the way to it on the screen (up = +Y of the camera); a point behind the camera points the other way
				local sx, sy = v.X, v.Y
				if v.Z > 0 then sx, sy = -sx, -sy end
				local a = math.atan2(sx, sy)
				local vs = cam.ViewportSize
				local r = math.min(vs.X, vs.Y) * 0.42
				arrow.Position = UDim2.new(0, vs.X / 2 + math.sin(a) * r, 0, vs.Y / 2 - math.cos(a) * r)
				arrow.Rotation = math.deg(a)
				arrow.Visible = true
			end
		end
	end)
	-- REMINDERS (ui/notices.js watch, once a second): population full, idle peasants, the wave in 10 s, the King hurt, the castle below half
	task.spawn(function()
		while true do
			task.wait(1)
			if inGame() and State:GetAttribute("Started") and not State:GetAttribute("Paused") then
				local rm = NP.get("rmd")
				local full = (State:GetAttribute("Pop") or 0) >= (State:GetAttribute("PopMax") or 1)
				if full and not N.popF and rm then showToast("Population limit reached: build houses for more") snd("err") end
				N.popF = full
				N.idleT += 1
				if rm and N.idleT >= 60 then
					local n = 0
					for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and idle(m) then n += 1 end end
					N.idleT = 0
					if n > 0 then showToast("Idle peasants - " .. n .. " - Press " .. NP.disp("idle") .. " to find them") end
				end
				local tm = State:GetAttribute("Timer") or 99
				if State:GetAttribute("Phase") == "rest" and not State:GetAttribute("Peace") and tm <= 10 and tm > 8 and N.w10 ~= State:GetAttribute("Wave") and rm then
					N.w10 = State:GetAttribute("Wave") showToast("The wave comes in 10 seconds") snd("horn")
				end
				local K, C
				for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Type") == "king" and m:GetAttribute("Team") == "player" then K = m break end end
				local kl = K and (K:GetAttribute("HP") or 1) > 0 and (K:GetAttribute("HP") or 1) < (K:GetAttribute("MaxHP") or 1) * 0.33
				if kl and not N.kl and rm then showToast("King Naraige is badly hurt - pull him back") snd("alarm") end
				N.kl = kl
				C = FS:FindFirstChild("castle")
				local cl = C and (C:GetAttribute("HP") or 1) > 0 and (C:GetAttribute("HP") or 1) < (C:GetAttribute("MaxHP") or 1) * 0.5
				if cl and not N.cl and rm then showToast("The castle is below half its strength") snd("alarm") end
				N.cl = cl
			end
		end
	end)
end
