local function buildWheel(h, b, p)
	local cid = (V.wcls and C.CLASSES[V.wcls]) and V.wcls or classOf(p)
	local c = C.CLASSES[cid]
	local lv = levelOf(p, cid)
	local taken = takenOf(p, cid)
	local spent, per = C.pointsSpent(cid, taken)
	local left = C.pointsFor(lv) - spent
	local lay = C.wheelLayout(cid)
	-- hd-lobby2: no boxes around the sides. A wide panel has the class on the left, the wheel, the skill on the right;
	-- a tall one has the wheel over the two.
	local tall = b.w - 228 < b.h * 0.8
	local D, sw, sh, lx, ly, rx, ry, wx, wy
	if tall then
		sh = 112
		D = math.floor(math.min(b.w, b.h - sh - 6))
		sw = math.floor((b.w - 10) / 2)
		wx, wy = b.x + math.floor((b.w - D) / 2), b.y
		lx, ly, rx, ry = b.x, b.y + b.h - sh, b.x + b.w - sw, b.y + b.h - sh
	else
		D = math.floor(math.min(b.h, b.w - 228))
		sw = math.floor((b.w - D) / 2 - 8)
		sh = b.h
		wx, wy = b.x + sw + 8, b.y + math.floor((b.h - D) / 2)
		lx, ly, rx, ry = b.x, b.y, b.x + b.w - sw, b.y
	end
	local Rr = D / 2 - 11
	local k = Rr / 112
	-- ---- the class: arrows to look at another, its level, the points left, Auto ----
	local function turn(d)
		local i = 1
		for j = 1, #C.ORDER do if C.ORDER[j] == cid then i = j end end
		V.wcls = C.ORDER[(i - 1 + d) % #C.ORDER + 1]
		V.node, V.hover = nil, nil
		build()
	end
	K.plate(h, lx, ly + 2, 18, 20, "<", "rest", function() turn(-1) end, { pix = true })
	K.plate(h, lx + sw - 18, ly + 2, 18, 20, ">", "rest", function() turn(1) end, { pix = true })
	local ci = icon(h, cid, lx + sw / 2 - 11, ly + 1, 22, 2)
	local y = ly + (ci and 26 or 4)
	px(h, c.name, lx + sw / 2, y + 6, 11, K.KC.gold, { al = "center", max = sw - 4 })
	local _, tier = C.tierFor(lv)
	txt(h, "Level " .. lv .. "  " .. tier.name, lx + sw / 2, y + 14, 0.9, K.KC.txt, { al = "center", w = sw, fit = true })
	local lockT = lockLine(p, cid)
	if lockT then
		txt(h, "Locked: " .. lockT, lx + sw / 2, y + 27, 0.9, BAD, { al = "center", w = sw, fit = true })
	else
		px(h, "Points: " .. math.max(0, left), lx + sw / 2, y + 33, 12, left > 0 and GOOD or K.KC.sec, { al = "center", max = sw - 4 })
	end
	y = y + 44
	-- KIDS: "Auto" spends every free point on a build that works: the sector already started (the one mainSpec names, else the one with
	-- the most nodes, else the first), ring by ring in the wheel's order, then the other sectors while points are left. Each node is
	-- checked with canTake on the set as it grows and sent as a "node" op, 12 a second, in that order.
	if left > 0 and not lockT then
		local busy = V.autoT ~= nil and os.clock() < V.autoT
		K.bevelBtn(h, lx + 2, y, sw - 4, 28, busy and "..." or "Auto", "go", function()
--AUTO--
		end, { dis = busy })
		y = y + 34
	end
	-- the three paths and how many skills of each are held
	for i = 1, #c.specOrder do
		if y + 10 <= ly + sh then
			local sp = c.specs[c.specOrder[i]]
			K.R(h, lx + 2, y + 2, 6, 6, SCOL[i])
			txt(h, sp.name, lx + 12, y, 0.9, SCOL[i], { w = sw - 40, fit = true })
			txt(h, tostring(per[sp.id] or 0), lx + sw - 2, y, 0.9, K.KC.txt, { al = "right", w = 24 })
			y = y + 11
		end
	end
	-- ---- the skill under the pointer (or the one clicked): its icon, its name, what it does, what it costs ----
	local nh = sh - 28
	local nbox = K.box(h, rx, ry, sw, nh)
	local function drawNode(id)
		nbox:ClearAllChildren()
		local node = id and c.nodes[id]
		if not node then
			K.para(nbox, "Click a glowing skill to learn it. Or press Auto!", 2, 4, sw - 4, math.min(60, nh - 24), 1, K.KC.txt)
			K.para(nbox, "1 level = 1 point.", 2, math.min(66, nh - 20), sw - 4, 20, 0.9, DIM)
			return
		end
		local si = specIndex(c, node)
		local col = si > 0 and SCOL[si] or K.KC.gold
		local iid, badge = nodeIcon(node)
		local ic = iid and icon(nbox, iid, 2, 2, 24, 2, badge)
		K.para(nbox, node.name, ic and 30 or 2, 2, sw - (ic and 32 or 4), 26, 1.05, col, { font = K.BODYB })
		local kind = node.ring == 0 and "Core" or (c.specs[node.spec].name .. "  ring " .. node.ring)
		if node.ultimate then kind = c.specs[node.spec].name .. "  ultimate" elseif node.mastery then kind = c.specs[node.spec].name .. "  weapon mastery" end
		txt(nbox, kind, 2, 30, 0.85, DIM, { w = sw - 4, fit = true })
		K.para(nbox, node.text or "", 2, 42, sw - 4, math.max(10, nh - 42 - 38), 0.95, K.KC.txt)
		local yy = nh - 36
		txt(nbox, "Cost: " .. node.cost .. (node.cost == 1 and " point" or " points"), 2, yy, 0.85, K.KC.sec, { w = sw - 4 })
		local ok, reason = C.canTake(cid, taken, id, left)
		local line, lc = "Click to take", K.KC.gold
		if taken[id] then line, lc = "Taken", GOOD elseif not ok then line, lc = whyNot(c, taken, node, reason), BAD end
		K.para(nbox, line, 2, yy + 11, sw - 4, 24, 0.85, lc)
	end
	-- Reset: free, asked twice
	do
		local ask = V.resetT and os.clock() - V.resetT < 3 and V.resetC == cid
		K.bevelBtn(h, rx + 2, ry + sh - 24, sw - 4, 22, ask and "Confirm" or "Reset", ask and "red" or "dark", function()
			if spent == 0 then say("Nothing to reset") return end
			if ask then
				V.resetT, V.pend, V.node = nil, {}, nil
				say("")
				send("respec", cid)
				build()
			else
				V.resetT, V.resetC = os.clock(), cid
				say("Reset is free: click Confirm to take every point back")
				build()
				task.delay(3.1, function() if OPEN == "wheel" and V.resetT and os.clock() - V.resetT >= 3 then V.resetT = nil build() end end)
			end
		end, { dis = spent == 0 })
	end
	-- ---- the wheel ----
	local wb = K.box(h, wx, wy, D, D)
