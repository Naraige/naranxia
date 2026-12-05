
-- QUESTLOGWIN: the game's quest log (ui/quest-panel.js questLog, ref 21): night veil, a centred window, the chapters and quests in two columns
-- (one when it fits), each with its box, title and reward (progress and reward on the current one), the current quest's line under them,
-- then Turn quests off / on, Hide panel / Show panel and Close
do
	local K = NUI
	local lg = Instance.new("ScreenGui")
	lg.Name = "NaranxiaQuestLog"; lg.ResetOnSpawn = false; lg.IgnoreGuiInset = true; lg.DisplayOrder = 60; lg.Enabled = false
	lg.Parent = lp:WaitForChild("PlayerGui")
	local root = K.root(lg)
	local holder
	-- the box of a quest (quest-panel.js box): 0 to come, 1 now, 2 done, 3 skipped
	local function qbox(p, x, y, s, st)
		K.R(p, x, y, s, s, K.hex(st == 2 and "2f7a3a" or "0c1018"), st == 2 and 1 or 0.6)
		local c = K.hex(st == 1 and "f2c862" or st == 2 and "9af0a8" or "7d8696")
		K.R(p, x, y, s, 1, c) K.R(p, x, y + s - 1, s, 1, c) K.R(p, x, y, 1, s, c) K.R(p, x + s - 1, y, 1, s, c)
		if st == 1 then K.R(p, x + s / 2 - 1.5, y + s / 2 - 1.5, 3, 3, c) end
		if st == 2 then K.T(p, "✓", x + s / 2, y - 0.5, s / 9, K.hex("ffffff"), { al = "center", w = s }) end
	end
	local function build()
		if holder then holder:Destroy() holder = nil end
		if not lg.Enabled then return end
		local UW, UH = K.UW(root), 360
		holder = K.box(root, 0, 0, UW, UH)
		K.R(holder, 0, 0, UW, UH, K.hex("050810"), 0.78)
		-- the quests from the server: chapter=title=reward, | apart; their state from QuestLog
		local QS = {}
		for e in string.gmatch(State:GetAttribute("QuestRW") or "", "[^|]+") do
			local c, t, r = e:match("^(%d+)=(.-)=(.*)$")
			if c then QS[#QS + 1] = { c = tonumber(c), t = t, r = r } end
		end
		if #QS == 0 then for i, t in ipairs(QT) do QS[i] = { c = QC[i] or 1, t = t, r = "" } end end
		local log = State:GetAttribute("QuestLog") or ""
		local on = State:GetAttribute("QuestsOn") ~= false
		local cur = State:GetAttribute("Quest") or 0
		local rows, lc, nd = {}, -1, 0
		for i, q in ipairs(QS) do
			local s = tonumber(log:sub(i, i)) or 0
			if s == 1 or s == 2 then nd += 1 end
			if q.c ~= lc then lc = q.c rows[#rows + 1] = { h = QCH[q.c] or "" } end
			rows[#rows + 1] = { q = q, i = i, st = (s == 2 and 3) or (s == 1 and 2) or (i == cur and 1) or 0 }
		end
		local availH = UH - 12 - 30 - 44
		local cols = (availH / #rows < 11 and UW >= 440) and 2 or 1
		local per = math.ceil(#rows / cols)
		local w = math.min(UW - 12, cols == 2 and 600 or 330)
		local rh = math.max(8, math.min(13, math.floor(availH / per)))
		local sc = math.min(0.85, rh / 13)
		local h = 30 + per * rh + 44
		local x = math.round((UW - w) / 2)
		local y = math.max(6, math.round((UH - h) / 2))
		local cw = (w - 16 - (cols - 1) * 14) / cols
		K.menuPanel(holder, x, y, w, h)
		K.kitFrame(holder, x + 2, y + 2, w - 4, h - 4, false, 0.5)
		K.goldTitle(holder, "Quest log", x + w / 2, y + 7, 13, "center", w - 80)
		K.T(holder, nd .. "/" .. #QS, x + w - 12, y + 11, 0.8, K.hex("f2d48a"), { al = "right", w = 60 })
		for k, r in ipairs(rows) do
			local cx = x + 8 + math.floor((k - 1) / per) * (cw + 14)
			local ry = y + 28 + ((k - 1) % per) * rh
			if r.h then
				local l = K.T(holder, r.h, cx, ry + rh - 9 * sc - 1, sc, K.hex("f2d48a"))
				local tw = game:GetService("TextService"):GetTextSize(r.h, K.fontPx(sc), Enum.Font.Gotham, Vector2.new(1000, 100)).X / K.Z
				K.R(holder, cx + tw + 5, ry + rh - 4, math.max(0, cw - tw - 5), 1, K.KC.goldD, 0.8)
				l.TextTruncate = Enum.TextTruncate.AtEnd
			else
				local st = r.st
				if st == 1 then K.R(holder, cx - 2, ry, cw + 4, rh, K.hex("f2c862"), 0.12) end
				qbox(holder, cx + 2, ry + (rh - math.min(9, rh - 2)) / 2, math.min(9, rh - 2), st)
				local right = st == 3 and "Skipped" or (st == 1 and on) and ((State:GetAttribute("QuestP") or 0) .. "/" .. (State:GetAttribute("QuestM") or 1) .. "  " .. r.q.r) or r.q.r
				local rc = st == 1 and K.hex("f2d48a") or (st == 0 or st == 3) and K.hex("7d8696") or K.hex("c9d2e0")
				K.T(holder, right, cx + cw, ry + (rh - 9 * sc * 0.9) / 2, sc * 0.9, rc, { al = "right", w = cw * 0.45 })
				local tl = K.T(holder, r.q.t, cx + 16, ry + (rh - 9 * sc) / 2, sc, K.hex(st == 2 and "9af0a8" or st == 1 and "ffffff" or "8f98a8"), { w = cw * 0.55 - 16, fit = true })
				tl.TextTruncate = Enum.TextTruncate.AtEnd
			end
		end
		local fy = y + 28 + per * rh + 4
		local s = (not on) and "Quests are off" or (cur > 0 and (State:GetAttribute("QuestD") or "")) or "All quests complete"
		K.T(holder, s, x + w / 2, fy + 2, 0.8, K.hex((on and cur > 0) and "ffffff" or "c9d2e0"), { al = "center", w = w - 20, fit = true })
		local bw = math.min(104, (w - 16 - 12) / 3)
		local bx, by = x + (w - (bw * 3 + 12)) / 2, fy + 17
		K.bevelBtn(holder, bx, by, bw, 17, on and "Turn quests off" or "Turn quests on", on and "red" or "go", function() Cmd:FireServer("quests", not on) end, { sc = 0.75 })
		K.bevelBtn(holder, bx + bw + 6, by, bw, 17, hidden and "Show panel" or "Hide panel", "dark", function() hidden = not hidden build() end, { sc = 0.75 })
		K.bevelBtn(holder, bx + 2 * (bw + 6), by, bw, 17, "Close", "dark", function() lp:SetAttribute("QuestLogOpen", false) end, { sc = 0.75 })
	end
	local function sync()
		lg.Enabled = lp:GetAttribute("QuestLogOpen") == true and not lp:GetAttribute("Title") and State:GetAttribute("Phase") ~= "over"
		build()
	end
	lp:GetAttributeChangedSignal("QuestLogOpen"):Connect(sync)
	for _, a in ipairs({ "QuestLog", "QuestsOn", "QuestP", "Quest", "QuestRW" }) do State:GetAttributeChangedSignal(a):Connect(function() if lg.Enabled then build() end end) end
	root:GetAttributeChangedSignal("UW"):Connect(function() if lg.Enabled then build() end end)
	-- the folded panel: a small plate where the panel was, a click shows it again
	local qmini = new("TextButton", { Position = UDim2.new(0, 6, 0, 58), Size = UDim2.new(0, 120, 0, 26), BackgroundColor3 = Color3.fromRGB(34, 40, 64), Text = "Quests", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Arcade, TextSize = 14, BorderSizePixel = 0, Visible = false }, hud)
	NUI.skinPlate(qmini)
	qmini.MouseButton1Click:Connect(function() hidden = false end)
	RunS.Heartbeat:Connect(function()
		qmini.Visible = hidden and State:GetAttribute("QuestsOn") ~= false and (State:GetAttribute("Quest") or 0) > 0 and not lp:GetAttribute("Title") and not lg.Enabled
	end)
end

-- WORLDMAP: the game's world map (ui/minimap.js drawMapModal, key M, the Map button): veil, panel, title and legend, the island, a click jumps the view there
do
	local K = NUI
	local wg = Instance.new("ScreenGui")
	wg.Name = "NaranxiaWorldMap"; wg.ResetOnSpawn = false; wg.IgnoreGuiInset = true; wg.DisplayOrder = 61; wg.Enabled = false
	wg.Parent = lp:WaitForChild("PlayerGui")
	local root = K.root(wg)
	local holder
	local function build()
		if holder then holder:Destroy() holder = nil end
		if not wg.Enabled then return end
		local UW, UH = K.UW(root), 360
		holder = K.box(root, 0, 0, UW, UH)
		local veil = K.new("TextButton", { Size = K.U2(UW, UH), BackgroundColor3 = K.hex("050810"), BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, holder)
		veil.MouseButton1Click:Connect(function() end)
		local ah = UH - 68
		local mw = math.min(UW - 20, ah)
		local pw, ph = mw + 16, mw + 50
		local px, py = (UW - pw) / 2, (UH - ph) / 2
		local mx, my = px + 8, py + 30
		K.panFrame(holder, px, py, pw, ph)
		K.icon(holder, "map", px + 8, py + 7, 15)
		K.goldTitle(holder, "World map", px + 26, py + 8, 12, "left", pw * 0.4)
		-- legend, right to left from the close button
		local lx = px + pw - 8 - 18 - 6
		for _, e in ipairs({ { "Spawn", K.hex("a050e6") }, { "Your base", K.hex("e8c45a") } }) do
			local tw = game:GetService("TextService"):GetTextSize(e[1], K.fontPx(0.85), Enum.Font.Gotham, Vector2.new(1000, 100)).X / K.Z
			lx -= tw + 13 + 8
			K.R(holder, lx, py + 11, 9, 9, e[2])
			K.T(holder, e[1], lx + 13, py + 10.5, 0.85, K.hex("ead8ba"))
		end
		local cb = K.bevelBtn(holder, px + pw - 8 - 18, py + 6, 18, 18, "x", "red", function() lp:SetAttribute("WorldMap", false) end, { sc = 0.9 })
		cb.Name = "Close"
		K.R(holder, mx - 2, my - 2, mw + 4, mw + 4, K.hex("0b0f1a"))
		local img = K.new("ImageButton", { Position = K.U2(mx, my), Size = K.U2(mw, mw), BackgroundColor3 = Color3.fromRGB(14, 20, 34), BorderSizePixel = 0, AutoButtonColor = false,
			ResampleMode = Enum.ResamplerMode.Pixelated }, holder)
		pcall(function() img.ImageContent = land.ImageContent end)
		-- markers: the castle and the buildings, the portals of the horde, the rebel camps and ruins, the army and the dead
		local cp = State:GetAttribute("CastlePos") or Vector3.zero
		local function mark(p, s, col)
			local u, v = (p.X - cp.X + MAPR) / (2 * MAPR), (p.Z - cp.Z + MAPR) / (2 * MAPR)
			if u < 0 or u > 1 or v < 0 or v > 1 then return end
			K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(u, v), Size = K.U2(s, s), BackgroundColor3 = col, BorderSizePixel = 0 }, img)
		end
		for _, m in ipairs(FS:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, m:GetAttribute("Type") == "castle" and 6 or 3, Color3.fromRGB(232, 196, 90)) end end
		if FP then for _, m in ipairs(FP:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, 6, Color3.fromRGB(160, 80, 230)) end end end
		local FF = G:FindFirstChild("Features")
		if FF then for _, m in ipairs(FF:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, 4, m:GetAttribute("Kind") == "Camp" and Color3.fromRGB(110, 220, 80) or Color3.fromRGB(200, 170, 110)) end end end
		for _, m in ipairs(FU:GetChildren()) do if m:IsA("Model") then mark(m:GetPivot().Position, 2, m:GetAttribute("Team") == "player" and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(220, 50, 50)) end end
		img.MouseButton1Click:Connect(function()
			-- the GUI ignores the top inset, like the pointer position
			local m = game:GetService("UserInputService"):GetMouseLocation()
			local u = math.clamp((m.X - img.AbsolutePosition.X) / img.AbsoluteSize.X, 0, 1)
			local v = math.clamp((m.Y - img.AbsolutePosition.Y) / img.AbsoluteSize.Y, 0, 1)
			lp:SetAttribute("CamTo", Vector3.new(cp.X - MAPR + u * 2 * MAPR, cp.Y, cp.Z - MAPR + v * 2 * MAPR))
			lp:SetAttribute("WorldMap", false)
		end)
		K.T(holder, "Map #" .. tostring(State:GetAttribute("Seed") or 0) .. "   Click to jump there", mx, my + mw + 6, 0.85, K.hex("b59773"))
	end
	local function sync()
		wg.Enabled = lp:GetAttribute("WorldMap") == true and not lp:GetAttribute("Title")
		build()
	end
	lp:GetAttributeChangedSignal("WorldMap"):Connect(sync)
	root:GetAttributeChangedSignal("UW"):Connect(function() if wg.Enabled then build() end end)
end
