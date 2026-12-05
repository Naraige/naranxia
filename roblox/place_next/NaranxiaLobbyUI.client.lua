--!nocheck
-- NaranxiaLobbyUI: the four stations of the lobby ("Heroes of the bastion", lots 2 to 6): Armoury (the classes), Skill wheel,
-- Wardrobe (looks only) and Pass. A screen opens when the hero walks up to its stand, from the button row at the bottom of the
-- lobby, or with the keys 1 to 4; Backspace or the X closes it. Everything is read from the player's attribute "Profile" (JSON)
-- and from the modules NaranxiaClasses and NaranxiaCatalog; the screen is drawn again when the profile changes.
-- It sends: "class", "node", "respec", "equip", "buy", "passclaim". A refusal comes back as the Fx "msg" and is shown on the screen.
-- While a screen is open the player's attribute HeroMenu holds its name (NaranxiaKing stops the walk, NaranxiaClient leaves Backspace).
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")
local HS = game:GetService("HttpService")
local MPS = game:GetService("MarketplaceService")
local STUDIO = game:GetService("RunService"):IsStudio()
local lp = Players.LocalPlayer
local NX = RS:WaitForChild("Naranxia")
local Cmd, State = NX:WaitForChild("Cmd"), NX:WaitForChild("State")
local K = require(RS:WaitForChild("NaranxiaUI"))
local C = require(RS:WaitForChild("NaranxiaClasses"))
local hex = K.hex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOOD, BAD, DIM = hex("8fe08a"), hex("ff9a8a"), K.KC.dim
local SCOL = { hex("ee7a52"), hex("6fcf78"), hex("6fa4f4") } -- the three sectors of the wheel
local CAT -- NaranxiaCatalog once it is there

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaLobbyUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 40; gui.Enabled = false
gui.Parent = lp:WaitForChild("PlayerGui")
local root = K.fitRoot(gui)

local SCREENS = { "armoury", "wheel", "wardrobe", "pass" }
local TITLE = { armoury = "Armoury", wheel = "Skill wheel", wardrobe = "Wardrobe", pass = "Pass" }
local OPEN -- the screen shown, or nil
local V = { pend = {}, claim = {} } -- what the player looks at: cls, wcls, node, hover, slot, resetT, scroll positions
local STATUS, STATUST = "", 0
local holder, statusL
local build -- defined below

-- ===== the profile (every field may be missing for a while) =====
local PRAW, PROF = false, {}
local function tbl(v) if type(v) == "table" then return v end return {} end
local function profile()
	local raw = lp:GetAttribute("Profile")
	if raw ~= PRAW then
		PRAW = raw
		local ok, v = pcall(function() return HS:JSONDecode(raw) end)
		PROF = (ok and type(v) == "table") and v or {}
	end
	return PROF
end
local function classOf(p)
	local id = lp:GetAttribute("Class") or p.class
	if type(id) == "string" and C.CLASSES[id] then return id end
	return C.ORDER[1]
end
local function xpOf(p, id) return tonumber(tbl(tbl(p.classes)[id]).xp) or 0 end
local function levelOf(p, id) return C.levelFor(xpOf(p, id)) end
-- the nodes held: the profile's list (or map), plus the ones just asked for (for three seconds, until the profile answers)
local function takenOf(p, id)
	local set = {}
	for k, v in pairs(tbl(tbl(tbl(p.classes)[id]).nodes)) do
		if type(v) == "string" then set[v] = true elseif v == true then set[k] = true end
	end
	local now = os.clock()
	for nid, t in pairs(V.pend) do
		if now - t < 3 and C.CLASSES[id].nodes[nid] then set[nid] = true end
	end
	return set
end
local function accOf(p)
	if tonumber(p.acc) then return tonumber(p.acc) end
	local lv = {}
	for id in pairs(tbl(p.classes)) do lv[id] = levelOf(p, id) end
	return C.accountLevel(lv)
end
local function unlockedOf(p, id) return C.unlocked(id, accOf(p), tbl(p.gp), STUDIO) end
local function coinsOf(p) return tonumber(p.coins) or 0 end
local function say(t) STATUS, STATUST = t or "", os.clock() if statusL and statusL.Parent then statusL.Text = STATUS end end
local function send(...) Cmd:FireServer(...) end
local function buyPass(id)
	if type(id) ~= "number" or id == 0 then return end
	pcall(function() MPS:PromptGamePassPurchase(lp, id) end)
end

-- ===== the catalogue's items =====
local SLOTNAME = { helmet = "Helmet", cape = "Cape", weapon = "Weapon", banner = "Banner", trail = "Trail", emote = "Emote", colors = "Colours" }
local function slots() return (CAT and type(CAT.SLOTS) == "table" and #CAT.SLOTS > 0) and CAT.SLOTS or { "helmet", "cape", "weapon", "banner", "trail", "emote", "colors" } end
local function item(id) return CAT and type(CAT.ITEMS) == "table" and CAT.ITEMS[id] or nil end
local function owns(p, id)
	if CAT and type(CAT.owns) == "function" then
		local ok, v = pcall(CAT.owns, p, id)
		if ok then return v == true end
	end
	local it = item(id)
	return tbl(p.own)[id] == true or (it ~= nil and tbl(it.unlock).kind == "start")
end
-- the colour an item shows (its look may be a colour, a hex string, three numbers or a table holding one of them)
local function lookColor(look, id)
	local v = look
	if type(v) == "table" and not v[1] then v = v.color or v.col or v.c or v.main or v.primary end
	if typeof(v) == "Color3" then return v end
	if type(v) == "string" then
		local ok, c = pcall(Color3.fromHex, v)
		if ok then return c end
	end
	if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then return Color3.fromRGB(v[1], v[2], v[3]) end
	local h = 0
	for i = 1, #tostring(id) do h = (h * 31 + string.byte(tostring(id), i)) % 360 end
	return Color3.fromHSV(h / 360, 0.55, 0.85)
end
-- why an item is not owned yet, and its price when coins buy it
local function unlockText(it)
	local u = tbl(it.unlock)
	if u.kind == "coins" then
		local price = tonumber(u.price or u.cost or u.amount or u.coins) or 0
		return price .. " coins", price
	elseif u.kind == "account" then return "Account level " .. tostring(u.level or u.acc or "?")
	elseif u.kind == "pass" then
		if u.tier then return "Pass tier " .. tostring(u.tier) end
		return "Pass reward"
	end
	return "Locked"
end

-- ===== small drawing helpers =====
local function px(p, t, x, y, S, col, o) return K.px(p, t, x, y, S, col, o) end
local function txt(p, t, x, y, sc, col, o) return K.T(p, t, x, y, sc, col, o) end
local function num(n)
	if n >= 100 or n == math.floor(n) then return string.format("%d", math.floor(n + 0.5)) end
	return string.format("%.1f", n)
end
local function soon(h, b, what)
	K.goldTitle(h, "Soon", b.x + b.w / 2, b.y + b.h / 2 - 30, 26, "center", 300)
	K.para(h, what, b.x + b.w / 2 - 160, b.y + b.h / 2 + 8, 320, 40, 1, K.KC.txt, { al = "center" })
end

-- ============================================================ ARMOURY ============================================================
local STATMAX
local function statMax()
	if STATMAX then return STATMAX end
	STATMAX = { hp = 1, damage = 1, rate = 1, range = 1, speed = 1 }
	for i = 1, #C.ORDER do
		local bs = C.CLASSES[C.ORDER[i]].base
		STATMAX.hp = math.max(STATMAX.hp, bs.hp or 0)
		STATMAX.damage = math.max(STATMAX.damage, bs.damage or 0)
		STATMAX.rate = math.max(STATMAX.rate, 1 / math.max(0.05, bs.period or 1))
		STATMAX.range = math.max(STATMAX.range, bs.range or 0)
		STATMAX.speed = math.max(STATMAX.speed, bs.speed or 0)
	end
	return STATMAX
end
local function lockLine(p, id)
	local ok, why = unlockedOf(p, id)
	if ok then return nil end
	local u = C.CLASSES[id].unlock
	if why == "account" then return "Account level " .. tostring(u.level) end
	return "Gamepass", why
end
local function buildArmoury(h, b, p)
	local cur = classOf(p)
	local sel = (V.cls and C.CLASSES[V.cls]) and V.cls or cur
	local cw = math.floor(math.min(118, b.w * 0.21))
	local ch = math.floor((b.h - 16) / 5)
	for i = 1, #C.ORDER do
		local id = C.ORDER[i]
		local c = C.CLASSES[id]
		local lock = lockLine(p, id)
		local x, y = b.x + ((i - 1) % 2) * (cw + 4), b.y + math.floor((i - 1) / 2) * (ch + 4)
		local cd = K.card(h, x, y, cw, ch, { on = id == sel, dim = lock ~= nil, fn = function() V.cls = id build() end })
		px(cd, c.name, 7, 11, 10, lock and hex("9aa3b4") or (id == cur and K.KC.gold or K.KC.txt), { max = cw - (lock and 26 or 14) })
		if lock then
			K.lock(cd, cw - 11, 11, 11, hex("9aa3b4"))
			txt(cd, lock, 7, 22, 0.85, BAD, { w = cw - 12, fit = true })
		else
			local lv = levelOf(p, id)
			local _, tier = C.tierFor(lv)
			txt(cd, "Level " .. lv .. "  " .. tier.name, 7, 22, 0.85, K.KC.sec, { w = cw - 12, fit = true })
		end
		txt(cd, id == cur and "In use" or (string.match(c.role or "", "^([^:]+):") or ""), 7, 34, 0.8, id == cur and GOOD or DIM, { w = cw - 12, fit = true })
	end
	-- the chosen card in full
	local c = C.CLASSES[sel]
	local dx, dw = b.x + 2 * cw + 12, b.w - 2 * cw - 12
	K.kitCard(h, dx, b.y, dw, b.h)
	local x0, w0, y = dx + 10, dw - 20, b.y + 6
	local lv = levelOf(p, sel)
	local _, tier = C.tierFor(lv)
	px(h, c.name, x0, y + 9, 15, K.KC.gold, { max = w0 * 0.55 })
	px(h, "Level " .. lv, x0 + w0, y + 5, 9, K.KC.txt, { al = "right", max = w0 * 0.42 })
	px(h, tier.name, x0 + w0, y + 16, 8, K.KC.sec, { al = "right", max = w0 * 0.42, sh = false })
	y = y + 24
	K.para(h, c.role or "", x0, y, w0, 22, 0.9, K.KC.txt)
	y = y + 24
	do
		local xp, need = xpOf(p, sel) - C.xpFor(lv), C.xpToNext(lv)
		K.bar(h, x0, y, w0, 5, need > 0 and xp / need or 1, hex("6fa4f4"))
		txt(h, need > 0 and (xp .. " / " .. need .. " xp to level " .. (lv + 1)) or "Highest level", x0, y + 7, 0.8, DIM, { w = w0 })
	end
	y = y + 20
	K.section(h, x0, y, w0, "Base stats")
	y = y + 14
	local mx, bs = statMax(), c.base
	local lw = 62
	local rows = { { "Health", bs.hp or 0, mx.hp, hex("6fcf78") }, { "Damage", bs.damage or 0, mx.damage, hex("ee7a52") },
		{ "Hits a second", 1 / math.max(0.05, bs.period or 1), mx.rate, hex("f0cd73") }, { "Reach", bs.range or 0, mx.range, hex("6fa4f4") },
		{ "Speed", bs.speed or 0, mx.speed, hex("c49af0") } }
	for i = 1, #rows do
		local r = rows[i]
		txt(h, r[1], x0, y, 0.82, K.KC.txt, { w = lw, fit = true })
		K.bar(h, x0 + lw + 4, y + 2, w0 - lw - 34, 6, r[2] / r[3], r[4])
		txt(h, num(r[2]), x0 + w0, y, 0.82, K.KC.gold, { al = "right", w = 28 })
		y = y + 11
	end
	y = y + 2
	K.section(h, x0, y, w0, "Specialisations")
	y = y + 14
	local room = b.y + b.h - 34 - y
	local sh = math.max(13, math.min(24, math.floor(room / 3)))
	for i = 1, #c.specOrder do
		local sp = c.specs[c.specOrder[i]]
		K.R(h, x0, y + 1, 3, sh - 3, SCOL[i])
		px(h, sp.name, x0 + 8, y + 6, 9, SCOL[i], { max = w0 * 0.4 })
		txt(h, sp.weapon.name, x0 + w0, y + 1, 0.85, K.KC.txt, { al = "right", w = w0 * 0.52, fit = true })
		if sh >= 22 then txt(h, sp.fantasy or "", x0 + 8, y + 12, 0.78, DIM, { w = w0 - 10, trunc = true }) end
		y = y + sh
	end
	-- choose, or what opens the class
	local by, bw = b.y + b.h - 30, math.min(150, w0 * 0.5)
	local lock, why = lockLine(p, sel)
	if sel == cur then
		K.plate(h, x0 + w0 - bw, by, bw, 24, "In use", "ok", nil, {})
		txt(h, "This is the unit you take into the battle", x0, by + 7, 0.85, GOOD, { w = w0 - bw - 6, fit = true })
	elseif not lock then
		K.bevelBtn(h, x0 + w0 - bw, by, bw, 24, "Choose", "go", function() say("") send("class", sel) end, {})
		txt(h, "Weapon: " .. c.weapon.name, x0, by + 7, 0.85, K.KC.txt, { w = w0 - bw - 6, fit = true })
	elseif lock == "Gamepass" then
		local gid = C.GAMEPASS[c.unlock.key or sel] or 0
		if gid ~= 0 then
			K.bevelBtn(h, x0 + w0 - bw, by, bw, 24, "Buy", "gold", function() buyPass(gid) end, {})
			txt(h, "Gamepass class", x0, by + 7, 0.9, K.KC.gold, { w = w0 - bw - 6, fit = true })
		else
			K.plate(h, x0 + w0 - bw, by, bw, 24, "Gamepass", "off", nil, { dis = true })
			txt(h, "Gamepass class: not on sale yet", x0, by + 7, 0.85, BAD, { w = w0 - bw - 6, fit = true })
		end
	else
		K.plate(h, x0 + w0 - bw, by, bw, 24, lock, "off", nil, { dis = true })
		txt(h, "Your account level: " .. accOf(p) .. " (the levels of all your classes)", x0, by + 7, 0.85, BAD, { w = w0 - bw - 6, fit = true })
	end
end

-- ============================================================ SKILL WHEEL ============================================================
local ABBR = { hp = "HP", damage = "DMG", attack_speed = "AS", range = "RNG", speed = "SPD", armor = "ARM", block = "BLK", regen = "REG", crit = "CRT",
	lifesteal = "LS", thorns = "THN", cleave = "CLV", pierce = "PRC", splash = "SPL", vs_big = "BIG", burn = "BRN", slow = "SLW", low_hp_damage = "BLD",
	cooldown = "CD", ability_power = "AP", heal_power = "HEA", aura_radius = "AUR", aura_power = "AU+", build_power = "CRF", squad_size = "SQ+",
	squad_power = "SQD", respawn = "2ND", light = "LGT", mastery = "M" }
local function abbr(node)
	local e = node.effect
	if ABBR[e.key] then return ABBR[e.key] end
	local ab = C.ABILITIES[e.key]
	local s = string.upper(string.sub(string.gsub(ab and ab.name or e.key, "%s", ""), 1, 3))
	if e.up then return string.sub(s, 1, 2) .. "+" end
	return s
end
local function specIndex(c, node) return node.spec ~= "core" and c.specs[node.spec].index or 0 end
-- the reason a node cannot be taken, in words
local function whyNot(c, taken, node, reason)
	if reason == "points" then return "No point left: one comes with each level" end
	if reason == "needs" then
		local n = c.nodes[node.needs[1]]
		return "Take first: " .. (n and n.name or "the node before it")
	end
	if reason == "ring" then
		local below = 0
		local ids = c.specs[node.spec].nodes
		for i = 1, #ids do if taken[ids[i]] and c.nodes[ids[i]].ring < node.ring then below = below + 1 end end
		local gate = C.RING_GATE[node.ring]
		return "Ring " .. node.ring .. " opens with " .. gate .. " " .. c.specs[node.spec].name .. " nodes of the rings before (you hold " .. below .. ")"
	end
	if reason == "mastery" then return "Only one weapon mastery can be held: reset to change it" end
	return "Locked"
end
-- the lines of the build's summary: label, value before, value after
local SUMMARY = { { "Health", "hp" }, { "Damage", "damage" }, { "Hits a second", "rate" }, { "Damage a second", "dps" }, { "Reach", "range" }, { "Speed", "speed" } }
local function summary(st)
	local out = {}
	if not st then return out end
	for i = 1, #SUMMARY do
		local k = SUMMARY[i][2]
		out[#out + 1] = { SUMMARY[i][1], k == "rate" and (1 / math.max(0.05, st.period)) or st[k], "" }
	end
	local keys = {}
	for k in pairs(C.STATS) do keys[#keys + 1] = k end
	table.sort(keys)
	for i = 1, #keys do
		local k = keys[i]
		if k ~= "hp" and k ~= "damage" and k ~= "range" and k ~= "speed" and k ~= "attack_speed" and (st[k] or 0) ~= 0 then
			out[#out + 1] = { C.STATS[k].name, st[k], C.STATS[k].unit == "%" and "%" or "" }
		end
	end
	return out
end
local function buildWheel(h, b, p)
	local cid = (V.wcls and C.CLASSES[V.wcls]) and V.wcls or classOf(p)
	local c = C.CLASSES[cid]
	local lv = levelOf(p, cid)
	local taken = takenOf(p, cid)
	local spent, per = C.pointsSpent(cid, taken)
	local left = C.pointsFor(lv) - spent
	local lay = C.wheelLayout(cid)
	local D = math.floor(math.min(b.h, b.w - 236))
	local sw = math.floor((b.w - D) / 2 - 6)
	local Rr = D / 2 - 11
	local k = Rr / 112
	-- ---- left: the class and what the build gives ----
	local lx = b.x
	K.kitCard(h, lx, b.y, sw, b.h)
	local function turn(d)
		local i = 1
		for j = 1, #C.ORDER do if C.ORDER[j] == cid then i = j end end
		V.wcls = C.ORDER[(i - 1 + d) % #C.ORDER + 1]
		V.node, V.hover = nil, nil
		build()
	end
	K.plate(h, lx + 5, b.y + 5, 18, 18, "<", "rest", function() turn(-1) end, { pix = true })
	K.plate(h, lx + sw - 23, b.y + 5, 18, 18, ">", "rest", function() turn(1) end, { pix = true })
	px(h, c.name, lx + sw / 2, b.y + 14, 11, K.KC.gold, { al = "center", max = sw - 52 })
	local _, tier = C.tierFor(lv)
	txt(h, "Level " .. lv .. "  " .. tier.name, lx + sw / 2, b.y + 27, 0.9, K.KC.txt, { al = "center", w = sw - 10, fit = true })
	px(h, "Points left: " .. math.max(0, left), lx + sw / 2, b.y + 46, 10, left > 0 and GOOD or K.KC.sec, { al = "center", max = sw - 12 })
	local lockT = lockLine(p, cid)
	if lockT then txt(h, "Class locked: " .. lockT, lx + sw / 2, b.y + 54, 0.82, BAD, { al = "center", w = sw - 10, fit = true }) end
	-- KIDS: "Auto" spends every free point on a build that works: the sector already started (the one mainSpec names, else the one with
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
	local sbox = K.box(h, lx, b.y + 64 + AY, sw, b.h - 64 - AY)
	local function drawSummary(preview)
		sbox:ClearAllChildren()
		local st0 = C.statsFor(cid, lv, taken)
		local st1 = st0
		if preview then
			local t2 = {}
			for id in pairs(taken) do t2[id] = true end
			t2[preview] = true
			st1 = C.statsFor(cid, lv, t2)
		end
		local y = 0
		K.section(sbox, 7, y, sw - 14, "Weapon")
		y = y + 14
		local wcol = st1.spec and SCOL[c.specs[st1.spec].index] or K.KC.txt
		txt(sbox, st1.weapon.name, 8, y, 0.92, wcol, { w = sw - 16, fit = true })
		y = y + 11
		txt(sbox, st1.spec and c.specs[st1.spec].name or "No specialisation yet", 8, y, 0.8, DIM, { w = sw - 16, fit = true })
		y = y + 14
		K.section(sbox, 7, y, sw - 14, "Build")
		y = y + 14
		local a, bb = summary(st0), summary(st1)
		local byName = {}
		for i = 1, #a do byName[a[i][1]] = a[i] end
		for i = 1, #bb do
			if y + 11 > b.h - 64 - AY - 4 then break end
			local r = bb[i]
			local was = byName[r[1]]
			local v0 = was and was[2] or 0
			txt(sbox, r[1], 8, y, 0.8, K.KC.txt, { w = sw * 0.56, fit = true })
			if math.abs(r[2] - v0) > 0.004 then
				txt(sbox, num(v0) .. " > " .. num(r[2]) .. r[3], sw - 8, y, 0.8, GOOD, { al = "right", w = sw * 0.5, fit = true })
			else
				txt(sbox, num(r[2]) .. r[3], sw - 8, y, 0.8, K.KC.gold, { al = "right", w = sw * 0.4 })
			end
			y = y + 11
		end
	end
	-- ---- right: the node under the pointer (or the one clicked) ----
	local rx = b.x + b.w - sw
	K.kitCard(h, rx, b.y, sw, b.h)
	local nbox = K.box(h, rx, b.y, sw, b.h - 62)
	local function drawNode(id)
		nbox:ClearAllChildren()
		local node = id and c.nodes[id]
		if not node then
			K.para(nbox, "Click a glowing skill to learn it. Or press Auto!", 8, 8, sw - 16, 60, 0.95, K.KC.txt)
			K.para(nbox, "1 level = 1 point.", 8, 72, sw - 16, 80, 0.85, DIM)
			return
		end
		local si = specIndex(c, node)
		local col = si > 0 and SCOL[si] or K.KC.gold
		K.para(nbox, node.name, 8, 6, sw - 16, 26, 1.05, col, { font = K.BODYB })
		local kind = node.ring == 0 and "Core" or (c.specs[node.spec].name .. "  ring " .. node.ring)
		if node.ultimate then kind = c.specs[node.spec].name .. "  ultimate" elseif node.mastery then kind = c.specs[node.spec].name .. "  weapon mastery" end
		txt(nbox, kind, 8, 34, 0.82, DIM, { w = sw - 16, fit = true })
		K.para(nbox, node.text or "", 8, 47, sw - 16, b.h - 62 - 47 - 40, 0.9, K.KC.txt)
		local y = b.h - 62 - 38
		txt(nbox, "Cost: " .. node.cost .. (node.cost == 1 and " point" or " points"), 8, y, 0.85, K.KC.sec, { w = sw - 16 })
		local ok, reason = C.canTake(cid, taken, id, left)
		local line, lc = "Click to take", K.KC.gold
		if taken[id] then line, lc = "Taken", GOOD elseif not ok then line, lc = whyNot(c, taken, node, reason), BAD end
		K.para(nbox, line, 8, y + 11, sw - 16, 26, 0.85, lc)
	end
	-- the three sectors and Reset
	do
		local y = b.y + b.h - 60
		for i = 1, #c.specOrder do
			local sp = c.specs[c.specOrder[i]]
			K.R(h, rx + 8, y + 2, 6, 6, SCOL[i])
			txt(h, sp.name, rx + 18, y, 0.82, SCOL[i], { w = sw - 50, fit = true })
			txt(h, tostring(per[sp.id] or 0), rx + sw - 8, y, 0.82, K.KC.txt, { al = "right", w = 24 })
			y = y + 10
		end
		local ask = V.resetT and os.clock() - V.resetT < 3 and V.resetC == cid
		K.bevelBtn(h, rx + 8, b.y + b.h - 28, sw - 16, 22, ask and "Confirm" or "Reset", ask and "red" or "dark", function()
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
	local wb = K.box(h, b.x + sw + 6, b.y + math.floor((b.h - D) / 2), D, D)
	local cx, cy = D / 2, D / 2
	-- the layout's angles with radii a little wider for the inner rings, so that no two nodes touch at this size
	local RING_R = { [0] = 0, 0.31, 0.51, 0.715, 0.92 }
	local function at(q) return cx + math.cos(q.a) * RING_R[q.ring] * Rr, cy + math.sin(q.a) * RING_R[q.ring] * Rr end
	for i = 1, 4 do K.disc(wb, cx, cy, RING_R[i] * Rr, BLACK, i == 4 and 0.25 or 0, K.KC.goldD, 0.22).ZIndex = 1 end
	for i = 1, #c.specOrder do
		local from = C.sectorArc(cid, c.specOrder[i])
		K.line(wb, cx + math.cos(from) * Rr * 0.13, cy + math.sin(from) * Rr * 0.13, cx + math.cos(from) * (Rr + 9), cy + math.sin(from) * (Rr + 9), 0.6, K.KC.goldD, 0.45)
	end
	-- the names of the sectors in the free corners of the square: 1 points up, 2 lower right, 3 lower left
	do
		local s1, s2, s3 = c.specs[c.specOrder[1]], c.specs[c.specOrder[2]], c.specs[c.specOrder[3]]
		local mw = D * 0.34
		if s1 then px(wb, s1.name, 0, 7, 9, SCOL[1], { max = mw }) px(wb, s1.weapon.name, D, 7, 7, SCOL[1], { al = "right", max = mw, sh = false }) end
		if s2 then px(wb, s2.name, D, D - 7, 9, SCOL[2], { al = "right", max = mw }) end
		if s3 then px(wb, s3.name, 0, D - 7, 9, SCOL[3], { max = mw }) end
	end
	-- links along `needs`
	for i = 1, #c.order do
		local node = c.nodes[c.order[i]]
		local a = lay[node.id]
		for j = 1, #node.needs do
			local q = lay[node.needs[j]]
			if q then
				local lit = taken[node.id] and taken[node.needs[j]]
				local si = specIndex(c, node)
				local x1, y1 = at(q)
				local x2, y2 = at(a)
				local l = K.line(wb, x1, y1, x2, y2, lit and 1.5 or 1, lit and (SCOL[si] or K.KC.gold) or hex("4a5266"), lit and 1 or 0.7)
				l.ZIndex = 2
			end
		end
	end
	-- the nodes
	local SIZE = { [0] = 20, 14, 16, 17, 18 }
	for i = 1, #c.order do
		local node = c.nodes[c.order[i]]
		local a = lay[node.id]
		local id = node.id
		local s = math.floor(SIZE[node.ring] * k + 0.5)
		if node.ultimate then s = math.floor(s * 0.92) end
		local si = specIndex(c, node)
		local col = si > 0 and SCOL[si] or K.KC.gold
		local has = taken[id] == true
		local can = (not has) and C.canTake(cid, taken, id, left)
		local nx, ny = at(a)
		local btn = K.new("TextButton", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(nx * K.Z, ny * K.Z), Size = UDim2.fromOffset(s * K.Z, s * K.Z),
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 4 }, wb)
		local grant = C.ABILITIES[node.effect.key] ~= nil and not node.effect.up
		local bg = K.new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 4, Rotation = node.ultimate and 45 or 0,
			BackgroundColor3 = has and col:Lerp(BLACK, 0.35) or (can and hex("222c44") or hex("0e1118")) }, btn)
		K.new("UICorner", { CornerRadius = (grant and not node.ultimate or node.mastery) and UDim.new(0.5, 0) or UDim.new(0, 4) }, bg)
		local st = K.new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = (has or can) and 2.5 or 1.5,
			Color = has and col:Lerp(WHITE, 0.35) or (can and K.KC.gold or col:Lerp(BLACK, 0.45)) }, bg)
		if node.mastery or node.ultimate then
			-- the mastery wears a second ring, the ultimate a gold diamond in its top corner
			if node.mastery then
				local o2 = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 8, 1, 8), BackgroundTransparency = 1, ZIndex = 3 }, btn)
				K.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o2)
				K.new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1.5, Color = K.KC.gold, Transparency = has and 0 or 0.45 }, o2)
			else
				K.dia(btn, s / 2, -2, 3, K.KC.gold).ZIndex = 6
			end
		end
		if V.node == id then
			local o3 = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 14, 1, 14), BackgroundTransparency = 1, ZIndex = 3 }, btn)
			K.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o3)
			K.new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2, Color = WHITE }, o3)
		end
		local lab = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = abbr(node), FontFace = K.BODYB, TextScaled = true, ZIndex = 5,
			TextColor3 = has and WHITE or (can and hex("ffe9a8") or hex("7d8698")) }, btn)
		K.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 9 }, lab)
		K.new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }, lab)
		btn.MouseEnter:Connect(function()
			V.hover = id
			st.Thickness = 3.5
			drawNode(id)
			drawSummary(can and id or nil)
		end)
		btn.MouseLeave:Connect(function()
			if V.hover ~= id then return end
			V.hover = nil
			st.Thickness = (has or can) and 2.5 or 1.5
			drawNode(V.node)
			drawSummary(nil)
		end)
		btn.MouseButton1Click:Connect(function()
			V.node = id
			if can then
				V.pend[id] = os.clock()
				say("")
				send("node", cid, id)
				-- the profile answers within a moment; if it does not hold the node after three seconds, the wheel shows the truth again
				task.delay(3.2, function() if OPEN == "wheel" then build() end end)
			end
			build()
		end)
	end
	drawNode(V.node)
	drawSummary(nil)
end

-- ============================================================ WARDROBE ============================================================
local function buildWardrobe(h, b, p)
	if not CAT then soon(h, b, "The wardrobe opens as soon as the catalogue is there.") return end
	local sl = slots()
	local sel = V.slot
	local found = false
	for i = 1, #sl do if sl[i] == sel then found = true end end
	if not found then sel = sl[1] V.slot = sel end
	local cos = tbl(p.cos)
	local lw = math.floor(math.min(150, b.w * 0.27))
	local y = b.y
	K.section(h, b.x, y, lw, "Slots")
	y = y + 14
	for i = 1, #sl do
		local s = sl[i]
		local it = item(cos[s])
		K.kitRow(h, b.x, y, lw, 22, { label = SLOTNAME[s] or s, value = it and "On" or "", on = s == sel, fn = function() V.slot = s V.wscroll = nil build() end, sc = 1 })
		y = y + 25
	end
	px(h, "Coins: " .. coinsOf(p), b.x + 2, b.y + b.h - 8, 10, K.KC.gold, { max = lw - 4 })
	-- the items of the slot
	local gx, gw = b.x + lw + 8, b.w - lw - 8
	local list = {}
	if type(CAT.ITEMS) == "table" then
		for id, it in pairs(CAT.ITEMS) do
			if type(it) == "table" and it.slot == sel then list[#list + 1] = { id = id, it = it, own = owns(p, id) } end
		end
	end
	table.sort(list, function(a, c2)
		if a.own ~= c2.own then return a.own end
		return tostring(a.id) < tostring(c2.id)
	end)
	local cols = math.max(2, math.floor((gw - 6 + 4) / 118))
	local cw = math.floor((gw - 8 - (cols - 1) * 4) / cols)
	local ch = 66
	local sf = K.new("ScrollingFrame", { Position = K.U2(gx, b.y), Size = K.U2(gw, b.h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
		ScrollBarImageColor3 = K.KC.goldD, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.fromOffset(0, (math.ceil((#list + 1) / cols) * (ch + 6) + 4) * K.Z) }, h)
	V.wsf = sf
	if V.wscroll then sf.CanvasPosition = V.wscroll end
	local function cell(n) return ((n - 1) % cols) * (cw + 4) + 1, math.floor((n - 1) / cols) * (ch + 6) + 1 end
	-- first card: nothing in this slot
	do
		local x, yy = cell(1)
		local bare = cos[sel] == nil or cos[sel] == ""
		local cd = K.card(sf, x, yy, cw, ch, { on = bare })
		px(cd, "None", 8, 12, 10, K.KC.txt, { max = cw - 16 })
		txt(cd, "Wear nothing in this slot", 8, 24, 0.8, DIM, { w = cw - 14, fit = true })
		K.plate(cd, 6, ch - 24, cw - 12, 19, bare and "In use" or "Take off", bare and "ok" or "rest", (not bare) and function() say("") send("equip", sel, "") end or nil, {})
	end
	for n = 1, #list do
		local e = list[n]
		local id, it = e.id, e.it
		local x, yy = cell(n + 1)
		local on = cos[sel] == id
		local cd = K.card(sf, x, yy, cw, ch, { on = on, dim = not e.own })
		local sw = K.R(cd, 7, 6, 13, 13, lookColor(it.look, id))
		K.new("UIStroke", { Color = BLACK, Transparency = 0.4, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sw)
		px(cd, tostring(it.name or id), 25, 12, 9, e.own and K.KC.txt or hex("9aa3b4"), { max = cw - 31 })
		K.para(cd, tostring(it.text or ""), 8, 22, cw - 14, 19, 0.78, DIM)
		local bx, bw, byy = 6, cw - 12, ch - 24
		if on then
			K.plate(cd, bx, byy, bw, 19, "In use", "ok", nil, {})
		elseif e.own then
			K.plate(cd, bx, byy, bw, 19, "Equip", "rest", function() say("") send("equip", sel, id) end, {})
		else
			local why, price = unlockText(it)
			if price then
				if coinsOf(p) >= price then
					K.bevelBtn(cd, bx, byy, bw, 19, "Buy " .. price, "gold", function() say("") send("buy", id) end, {})
				else
					K.plate(cd, bx, byy, bw, 19, why, "off", nil, { dis = true })
				end
			else
				K.plate(cd, bx, byy, bw, 19, why, "off", nil, { dis = true })
			end
		end
	end
end

-- ============================================================ PASS ============================================================
-- the xp that opens each tier, as a running total (the catalogue's tiers may give it per tier or as a total: tierFor tells which)
local function passSteps(P)
	local n = #P.tiers
	local raw, cum, s = {}, {}, 0
	for i = 1, n do
		raw[i] = tonumber(tbl(P.tiers[i]).xp) or 0
		s = s + raw[i]
		cum[i] = s
	end
	local k = math.min(5, n)
	if type(CAT.tierFor) == "function" and k > 1 then
		local ok, t = pcall(CAT.tierFor, raw[k])
		if ok and t == k then return raw end
		ok, t = pcall(CAT.tierFor, cum[k])
		if ok and t == k then return cum end
	end
	local rising = true
	for i = 2, n do if raw[i] <= raw[i - 1] then rising = false end end
	return rising and raw or cum
end
local function rewardLook(r)
	r = tbl(r)
	if r.kind == "coins" then return tostring(r.amount or 0), "Coins", hex("f0cd73"), "$" end
	if r.kind == "item" then
		local it = item(r.id)
		return tostring(it and it.name or r.id or "?"), it and (SLOTNAME[it.slot] or tostring(it.slot)) or "Look", lookColor(it and it.look, r.id), nil
	end
	if r.kind == "class" then
		local c = C.CLASSES[r.id]
		return tostring(c and c.name or r.id or "?"), "New class", hex("6fa4f4"), "C"
	end
	return nil
end
local function buildPass(h, b, p)
	local P = CAT and CAT.PASS
	if type(P) ~= "table" or type(P.tiers) ~= "table" or #P.tiers == 0 then soon(h, b, "The pass opens as soon as its season is there.") return end
	local pass = tbl(p.pass)
	local xp = tonumber(pass.xp) or 0
	local steps = passSteps(P)
	local n = #P.tiers
	local cur = 0
	for i = 1, n do if xp >= steps[i] then cur = i end end
	if type(CAT.tierFor) == "function" then
		local ok, t = pcall(CAT.tierFor, xp)
		if ok and type(t) == "number" then cur = math.max(0, math.min(n, math.floor(t))) end
	end
	local prem = pass.premium == true or tbl(p.gp).premium == true
	local done = { free = tbl(tbl(pass.claimed).free), premium = tbl(tbl(pass.claimed).premium) }
	local function claimed(track, i)
		local t = V.claim[track .. i]
		return done[track][tostring(i)] == true or done[track][i] == true or (t ~= nil and os.clock() - t < 3)
	end
	-- header: the season, the tier, the xp towards the next one, the premium track
	px(h, tostring(P.name or ("Season " .. tostring(P.season or 1))), b.x, b.y + 8, 12, K.KC.gold, { max = b.w * 0.42 })
	px(h, "Tier " .. cur .. " / " .. n, b.x, b.y + 23, 10, K.KC.txt, { max = 110 })
	do
		local a0, a1 = cur > 0 and steps[cur] or 0, steps[math.min(n, cur + 1)]
		local full = cur >= n
		K.bar(h, b.x + 116, b.y + 19, b.w * 0.42 - 116 + 60, 8, full and 1 or (xp - a0) / math.max(1, a1 - a0), hex("6fa4f4"))
		txt(h, full and "Season complete" or ((xp - a0) .. " / " .. (a1 - a0) .. " xp to tier " .. (cur + 1)), b.x + 116, b.y + 29, 0.82, DIM, { w = 200 })
	end
	local hx = b.x + b.w
	if prem then
		px(h, "Premium track open", hx, b.y + 14, 10, GOOD, { al = "right", max = b.w * 0.4 })
	elseif (tonumber(P.premiumPass) or 0) ~= 0 then
		K.bevelBtn(h, hx - 150, b.y + 2, 150, 26, "Buy premium", "gold", function() buyPass(tonumber(P.premiumPass)) end, {})
	else
		px(h, "Premium track not on sale yet", hx, b.y + 14, 9, K.KC.sec, { al = "right", max = b.w * 0.44 })
	end
	-- the track
	local ty = b.y + 44
	local th = b.h - 44
	local lw = 58
	local rh = math.floor((th - 14 - 4 - 4 - 10) / 2)
	px(h, "Free", b.x, ty + 14 + 4 + rh / 2, 10, K.KC.txt, { max = lw - 6 })
	px(h, "Premium", b.x, ty + 14 + 8 + rh + rh / 2, 10, prem and K.KC.gold or hex("9aa3b4"), { max = lw - 6 })
	if not prem then K.lock(h, b.x + 8, ty + 14 + 8 + rh + rh / 2 + 16, 11, hex("9aa3b4")) end
	local cw = 84
	local tw = b.w - lw
	local sf = K.new("ScrollingFrame", { Position = K.U2(b.x + lw, ty), Size = K.U2(tw, th), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8,
		ScrollBarImageColor3 = K.KC.goldD, ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.fromOffset((n * (cw + 4) + 2) * K.Z, 0) }, h)
	V.psf = sf
	-- the rail under the tier numbers, lit up to the tier reached
	K.R(sf, 0, 6, n * (cw + 4), 2, hex("2a3144"))
	if cur > 0 then K.R(sf, 0, 6, (cur - 0.5) * (cw + 4), 2, K.KC.gold) end
	for i = 1, n do
		local x = (i - 1) * (cw + 4) + 1
		local reached = i <= cur
		K.disc(sf, x + cw / 2, 7, 7, reached and K.KC.gold or hex("1a2030"), 1, reached and hex("fff0a8") or hex("4a5266"), 1)
		K.new("TextLabel", { Position = K.U2(x + cw / 2 - 7, 0), Size = K.U2(14, 14), BackgroundTransparency = 1, Text = tostring(i), FontFace = K.BODYB, TextSize = 15,
			TextColor3 = reached and hex("2a1804") or hex("b8c0d0") }, sf)
		for ti = 1, 2 do
			local track = ti == 1 and "free" or "premium"
			local name, sub, col, mark = rewardLook(tbl(P.tiers[i])[track])
			local yy = 14 + 4 + (ti - 1) * (rh + 4)
			if name then
				local got = claimed(track, i)
				local can = reached and not got and (ti == 1 or prem)
				local cd = K.card(sf, x, yy, cw, rh, { on = can, dim = not reached or (ti == 2 and not prem) })
				local sq = K.R(cd, 7, 6, 14, 14, col)
				K.new("UIStroke", { Color = BLACK, Transparency = 0.4, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, sq)
				if mark then K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = mark, FontFace = K.BODYB, TextSize = 18, TextColor3 = hex("2a1804") }, sq) end
				txt(cd, sub, 25, 8, 0.8, DIM, { w = cw - 30, fit = true })
				K.para(cd, name, 7, 23, cw - 12, rh - 23 - 26, 0.92, K.KC.txt, { font = K.BODYS })
				local bx, bw, byy = 5, cw - 10, rh - 24
				if got then
					K.plate(cd, bx, byy, bw, 19, "Claimed", "off", nil, { dis = true, lock = false })
				elseif can then
					K.bevelBtn(cd, bx, byy, bw, 19, "Claim", "go", function()
						V.claim[track .. i] = os.clock()
						say("")
						send("passclaim", i, track)
						task.delay(3.2, function() if OPEN == "pass" then build() end end)
						build()
					end, {})
				elseif ti == 2 and not prem then
					K.plate(cd, bx, byy, bw, 19, "Premium", "off", nil, { dis = true })
				else
					K.plate(cd, bx, byy, bw, 19, "Tier " .. i, "off", nil, { dis = true })
				end
			end
		end
	end
	-- the view keeps its place while the screen is drawn again; the first time it goes to the tier reached
	local keep = V.pscroll
	task.defer(function()
		if not sf.Parent then return end
		if keep then sf.CanvasPosition = keep
		else sf.CanvasPosition = Vector2.new(sf.AbsoluteCanvasSize.X * math.max(0, cur - 1.5) / n, 0) end
	end)
end

-- ============================================================ the screen ============================================================
local function close()
	if not OPEN then return end
	OPEN = nil
	gui.Enabled = false
	V.hover, V.resetT = nil, nil
	if holder then holder:Destroy() holder = nil end
	-- the attribute is cleared a moment later: the same Backspace must not open the game menu (NaranxiaClient)
	task.delay(0.15, function() if not OPEN then lp:SetAttribute("HeroMenu", nil) end end)
end
function build()
	if not OPEN then return end
	-- remember where the lists stood
	if V.wsf and V.wsf.Parent then V.wscroll = V.wsf.CanvasPosition end
	if V.psf and V.psf.Parent then V.pscroll = V.psf.CanvasPosition end
	V.wsf, V.psf = nil, nil
	if holder then holder:Destroy() end
	local UW, UH = root:GetAttribute("UW") or 640, root:GetAttribute("UH") or 360
	holder = K.box(root, 0, 0, UW, UH)
	holder.Active = true
	local p = profile()
	local b = K.screen(holder, UW, UH, { title = TITLE[OPEN], close = close, fh = 20, maxW = math.min(UW - 48, 700), veil = K.KC.bg, veilA = 0.94, ver = "LOBBY" })
	-- top right: the account and the purse, then what the server answered
	px(holder, "Account level " .. accOf(p) .. "   Coins " .. coinsOf(p), b.x + b.w - 26, 27, 8, K.KC.sec, { al = "right", max = b.w * 0.36, sh = false })
	statusL = txt(holder, (os.clock() - STATUST < 6) and STATUS or "", b.x + b.w - 26, 36, 0.9, BAD, { al = "right", w = b.w * 0.38, fit = true })
	local ok, err = pcall(function()
		if OPEN == "armoury" then buildArmoury(holder, b, p)
		elseif OPEN == "wheel" then buildWheel(holder, b, p)
		elseif OPEN == "wardrobe" then buildWardrobe(holder, b, p)
		else buildPass(holder, b, p) end
	end)
	if not ok then
		warn("NaranxiaLobbyUI: " .. tostring(err))
		soon(holder, b, "This screen could not be drawn: " .. tostring(err))
	end
	K.footer(holder, UW, UH, { { "Bksp", "Close" }, { "1", "Armoury" }, { "2", "Skills" }, { "3", "Wardrobe" }, { "4", "Pass" } })
end
local function canLobby()
	return lp:GetAttribute("Title") ~= true and lp:GetAttribute("InGame") ~= true and (lp:GetAttribute("HeroId") or 0) ~= 0 and State:GetAttribute("Session") ~= "over"
end
local function open(name)
	if not canLobby() then return end
	if OPEN == name then return end
	OPEN = name
	V.hover, V.resetT, V.pscroll, V.wscroll = nil, nil, nil, nil
	if name == "wheel" then V.wcls, V.node = nil, nil end
	if name == "armoury" then V.cls = nil end
	STATUS = ""
	lp:SetAttribute("HeroMenu", name)
	gui.Enabled = true
	build()
end
-- one redraw a frame at most, whatever changed
local dirty = false
local function refresh()
	if dirty or not OPEN then return end
	dirty = true
	task.defer(function() dirty = false build() end)
end
lp:GetAttributeChangedSignal("Profile"):Connect(function() V.pend = {} V.claim = {} refresh() end)
lp:GetAttributeChangedSignal("Class"):Connect(refresh)
root:GetAttributeChangedSignal("N"):Connect(refresh)
task.spawn(function()
	local fx = NX:WaitForChild("Fx", 60)
	if not fx then return end
	fx.OnClientEvent:Connect(function(kind, a, ...)
		if kind ~= "msg" or not OPEN or type(a) ~= "string" then return end
		local args = { ... }
		local t = string.gsub(a, "{(%d)}", function(d) local v = args[tonumber(d) + 1] return v == nil and "" or tostring(v) end)
		-- a refusal: what was shown as done is taken back
		V.pend, V.claim = {}, {}
		say(t)
		refresh()
	end)
end)
-- the catalogue is the server agent's module: it may come late, or not at all (the screens say "Soon")
task.spawn(function()
	while not CAT do
		local m = RS:FindFirstChild("NaranxiaCatalog")
		if m and m:IsA("ModuleScript") then
			local ok, v = pcall(require, m)
			if ok and type(v) == "table" then CAT = v refresh() break end
		end
		task.wait(3)
	end
end)

-- ============================================================ keys ============================================================
local NUMKEY = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.KeypadOne] = 1, [Enum.KeyCode.KeypadTwo] = 2, [Enum.KeyCode.KeypadThree] = 3, [Enum.KeyCode.KeypadFour] = 4 }
UIS.InputBegan:Connect(function(io, gpe)
	if UIS:GetFocusedTextBox() then return end
	if io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape then
		if OPEN then close() end
		return
	end
	if gpe then return end
	local n = NUMKEY[io.KeyCode]
	if n and canLobby() then
		local g = lp.PlayerGui:FindFirstChild("NaranxiaGameMenu")
		local s = lp.PlayerGui:FindFirstChild("NaranxiaSettings")
		if (g and g.Enabled) or (s and s.Enabled) then return end
		if OPEN == SCREENS[n] then close() else open(SCREENS[n]) end
	end
end)

-- ============================================================ the lobby's button row ============================================================
local bar = Instance.new("ScreenGui")
bar.Name = "NaranxiaLobbyBar"; bar.ResetOnSpawn = false; bar.IgnoreGuiInset = false; bar.DisplayOrder = 5; bar.Enabled = false
bar.Parent = lp.PlayerGui
local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 1); row.Position = UDim2.new(0.5, 0, 1, -8); row.Size = UDim2.new(0, 716, 0, 44); row.BackgroundTransparency = 1; row.Parent = bar
do
	local names = { "Armoury", "Skills", "Wardrobe", "Pass" }
	for i = 1, 4 do
		local bt = Instance.new("TextButton")
		bt.Position = UDim2.new((i - 1) * 0.25, 4, 0, 0); bt.Size = UDim2.new(0.25, -8, 1, 0)
		bt.BackgroundColor3 = Color3.fromRGB(34, 40, 64); bt.BorderSizePixel = 0
		bt.Font = Enum.Font.Arcade; bt.TextSize = 22; bt.TextColor3 = WHITE; bt.Text = names[i]
		bt.Parent = row
		K.skinPlate(bt, "rest")
		-- its key, small in the corner
		local kl = Instance.new("TextLabel")
		kl.Position = UDim2.new(0, 6, 0, 3); kl.Size = UDim2.new(0, 16, 0, 16); kl.BackgroundTransparency = 1; kl.FontFace = K.BODYB; kl.TextSize = 14
		kl.TextColor3 = K.KC.gold; kl.Text = tostring(i); kl.ZIndex = 3; kl.Parent = bt
		bt.MouseButton1Click:Connect(function() open(SCREENS[i]) end)
	end
	local function fit() row.Size = UDim2.new(0, math.min(716, bar.AbsoluteSize.X - 16), 0, 44) end
	bar:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- ============================================================ the four stands ============================================================
-- the stands are built by the server (NaranxiaBastion): a block that carries a sign with the stand's name. They are found by that name;
-- until they are, the places of the plan are used (the lobby's centre is 2400, 300, 0).
local STAND = { armoury = Vector3.new(2400 - 44, 300, -14), wheel = Vector3.new(2400 + 44, 300, -14), wardrobe = Vector3.new(2400 - 44, 300, 16), pass = Vector3.new(2400 + 44, 300, 16) }
local SIGN = { ["armoury"] = "armoury", ["skill wheel"] = "wheel", ["skills"] = "wheel", ["wardrobe"] = "wardrobe", ["pass"] = "pass" }
local LOBBYM
local function findStands()
	local L = workspace:FindFirstChild("NaranxiaLobby")
	if not L or L == LOBBYM then return end
	local n = 0
	for _, g in ipairs(L:GetDescendants()) do
		if g:IsA("BillboardGui") and g.Parent and g.Parent:IsA("BasePart") then
			local labs = {}
			for _, t in ipairs(g:GetChildren()) do if t:IsA("TextLabel") then labs[#labs + 1] = t end end
			table.sort(labs, function(a, c2) return a.Position.Y.Scale < c2.Position.Y.Scale end)
			local key = labs[1] and SIGN[string.lower(labs[1].Text)]
			if key then
				n = n + 1
				STAND[key] = g.Parent.Position
				local i = 1
				for j = 1, 4 do if SCREENS[j] == key then i = j end end
				if labs[2] and (labs[2].Text == "Soon" or labs[2].Text == "") then labs[2].Text = "Walk up or press " .. i end
			end
		end
	end
	if n >= 4 then LOBBYM = L end
end
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
local HM, HID = nil, 0
local function hero()
	local id = lp:GetAttribute("HeroId") or 0
	if id == 0 then HM = nil return nil end
	if HM and HID == id and HM.Parent == Units then return HM end
	HM = nil
	for _, m in ipairs(Units:GetChildren()) do if m:GetAttribute("Id") == id then HM, HID = m, id return m end end
	return nil
end
local AWAY = false -- he has stood away from every stand since he came to the lobby
local at -- the stand the hero is at (a screen opens when he arrives, not while he stays)
local tick = 0
while true do
	task.wait(0.2)
	tick = tick + 1
	local can = canLobby()
	if bar.Enabled ~= (can and not OPEN) then bar.Enabled = can and not OPEN end
	if OPEN and not can then close() end
	if can then
		if tick % 10 == 1 then findStands() end
		local m = hero()
		local now
		if m then
			local pos = m:GetPivot().Position
			for key, sp in pairs(STAND) do
				if math.abs(pos.X - sp.X) < 9 and math.abs(pos.Z - sp.Z) < 8 and math.abs(pos.Y - sp.Y) < 30 then now = key end
			end
		end
		-- a screen opens when he walks up to a stand, never because he appeared beside one
		if m and not now then AWAY = true end
		if now ~= at then
			at = now
			if now and not OPEN and AWAY then open(now) end
		end
	else
		at = nil
		AWAY = false
	end
end
