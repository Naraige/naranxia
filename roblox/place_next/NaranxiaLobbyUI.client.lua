--!nocheck
-- NaranxiaLobbyUI: the four stations of the lobby ("Heroes of the bastion", lots 2 to 6): Armoury (the classes), Skill wheel,
-- Wardrobe (looks only) and Pass. hd-lobby2: a screen opens only at its altar. Walking up shows a prompt over it (the E key and
-- "Open"; a click or a tap on the altar or on its marker works too); a step away, Backspace, Escape, the X or a click beside the panel
-- closes it. The screens are panels of about 70 % of the window over a soft veil: the yard stays in sight around them. Everything is read from the player's attribute "Profile" (JSON)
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
-- hd-lobby2: the pixel icon set (NaranxiaIconSet); without it the screens fall back on letters
local ICS
do
	local m = RS:WaitForChild("NaranxiaIconSet", 10)
	if m then
		local ok, v = pcall(require, m)
		if ok and type(v) == "table" and type(v.draw) == "function" then ICS = v end
	end
end
-- an icon in the kit's design units (nil when the set or the icon is missing)
local function icon(p, id, x, y, s, z, badge)
	if not ICS or not ICS.has(id) then return nil end
	return ICS.draw(p, id, { pos = K.U2(x, y), size = K.U2(s, s), z = z, badge = badge })
end

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaLobbyUI"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 40; gui.Enabled = false
gui.Parent = lp:WaitForChild("PlayerGui")
local root = K.fitRoot(gui)

local SCREENS = { "armoury", "wheel", "wardrobe", "pass" }
local TITLE = { armoury = "Armoury", wheel = "Skill wheel", wardrobe = "Wardrobe", pass = "Pass" }
local OPEN -- the screen shown, or nil
local V = { pend = {}, claim = {} } -- what the player looks at: cls, wcls, node, hover, slot, resetT, scroll positions
local STATUS, STATUST, STATUSG = "", 0, false -- the line under the content: what the server answered, and whether it is good news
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
local function say(t, good)
	STATUS, STATUST, STATUSG = t or "", os.clock(), good == true
	if statusL and statusL.Parent then statusL.Text = STATUS statusL.TextColor3 = STATUSG and GOOD or BAD end
	-- UIPOLISH: the answer line clears itself after 6 s (it stayed until the next redraw)
	local t0 = STATUST
	task.delay(6, function() if STATUST == t0 and statusL and statusL.Parent then statusL.Text = "" end end)
end
local function send(...) Cmd:FireServer(...) end
local function buyPass(id)
	if type(id) ~= "number" or id == 0 then return end
	pcall(function() MPS:PromptGamePassPurchase(lp, id) end)
end

-- ===== the catalogue's items =====
-- the name of a slot is the catalogue's (hd-quality4: the copy kept here said Weapon / Trail / Emote where the server said Weapon finish / Footsteps / Victory emote)
local function slotName(s) return (CAT and type(CAT.SLOT_NAMES) == "table" and CAT.SLOT_NAMES[s]) or tostring(s) end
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
-- UIPOLISH: input kinds (a touch screen shows no key hints; a gamepad reads its own buttons) and the press of a button: it sinks one
-- design pixel while held and clicks (the kit draws the hover). btn / plate are the kit's bevelBtn / plate with that press.
local TOUCHUI = UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true
local function pad() return string.sub(UIS:GetLastInputType().Name, 1, 7) == "Gamepad" end
local function pressFx(b)
	if not b then return b end
	local base
	b.MouseButton1Down:Connect(function() base = base or b.Position b.Position = base + UDim2.fromOffset(0, 2) end) -- (its click is NaranxiaSound's, on every button)
	local function up() if base and b.Parent then b.Position = base end base = nil end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	return b
end
local function btn(p, x, y, w, h, label, kind, fn, o)
	local b, l = K.bevelBtn(p, x, y, w, h, label, kind, fn, o)
	if fn and not (o and o.dis) then pressFx(b) end
	return b, l
end
local function plate(p, x, y, w, h, label, kind, fn, o)
	local b, l, api = K.plate(p, x, y, w, h, label, kind, fn, o)
	if fn and not (o and o.dis) then pressFx(b) end
	return b, l, api
end
local function soon(h, b, what)
	K.goldTitle(h, "Not ready yet", b.x + b.w / 2, b.y + b.h / 2 - 30, 22, "center", 300)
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
	return "Game pass", why
end
local function buildArmoury(h, b, p)
	local cur = classOf(p)
	local sel = (V.cls and C.CLASSES[V.cls]) and V.cls or cur
	-- hd-lobby2: one row of classes, a tile each: its icon, a padlock on the ones still closed, a green line under the one in use
	local n = #C.ORDER
	local tw = math.floor((b.w - (n - 1) * 4) / n)
	local th = math.min(tw, 44)
	local tiles = {}
	for i = 1, n do
		local id = C.ORDER[i]
		local lock = lockLine(p, id)
		local cd = K.card(h, b.x + (i - 1) * (tw + 4), b.y, tw, th, { on = id == sel, dim = lock ~= nil, fn = function() V.cls = id build() end })
		local s = math.min(tw, th) - 10
		local ic = icon(cd, id, (tw - s) / 2, (th - s) / 2, s, 2)
		if not ic then px(cd, string.sub(C.CLASSES[id].name, 1, 3), tw / 2, th / 2, 9, K.KC.txt, { al = "center", max = tw - 4 }) end
		if lock then
			if ic then ICS.fade(ic, 0.55) end
			if not icon(cd, "lock", tw - 15, th - 15, 13, 3) then K.lock(cd, tw - 8, th - 8, 10, hex("c8cedb")) end
		elseif id == cur then
			K.R(cd, 4, th - 4, tw - 8, 2, GOOD)
		end
		tiles[i] = { cd = cd, id = id, lock = lock }
	end
	-- UIPOLISH: the tiles show icons only: under the pointer a tile names its class (and what opens it), drawn over the row below
	do
		local tipW = math.max(tw + 24, 150)
		local tipL = txt(h, "", 0, b.y + th + 4, 0.9, K.KC.txt, { al = "center", w = tipW })
		tipL.BackgroundColor3 = hex("0c1019"); tipL.BackgroundTransparency = 0.05; tipL.ZIndex = 10; tipL.Visible = false
		K.new("UIStroke", { Color = K.KC.goldD, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tipL)
		for i, e in ipairs(tiles) do
			local cx = b.x + (i - 1) * (tw + 4) + tw / 2
			cx = math.clamp(cx, b.x + tipW / 2, b.x + b.w - tipW / 2)
			e.cd.MouseEnter:Connect(function()
				tipL.Text = C.CLASSES[e.id].name .. (e.lock and ("  -  " .. e.lock) or "")
				tipL.TextColor3 = e.lock and hex("c8cedb") or K.KC.gold
				tipL.Position = K.U2(cx - tipW / 2, b.y + th + 3)
				tipL.Visible = true
			end)
			e.cd.MouseLeave:Connect(function() tipL.Visible = false end)
		end
	end
	-- the class looked at: a big icon, its name and level, what it does
	local c = C.CLASSES[sel]
	local y = b.y + th + 12
	local lv = levelOf(p, sel)
	local _, tier = C.tierFor(lv)
	local big = icon(h, sel, b.x + 4, y, 56, 2)
	local x0 = b.x + (big and 72 or 4)
	local w0 = b.w - (x0 - b.x)
	px(h, c.name, x0, y + 9, 16, K.KC.gold, { max = w0 * 0.6 })
	px(h, "Level " .. lv, b.x + b.w, y + 7, 10, K.KC.txt, { al = "right", max = w0 * 0.36 })
	txt(h, tier.name, b.x + b.w, y + 16, 0.95, K.KC.sec, { al = "right", w = w0 * 0.36 })
	K.para(h, c.role or "", x0, y + 24, w0, 34, 1.05, K.KC.txt)
	y = y + 66
	-- three bars on the left, the three paths of the class on the right
	local half = math.floor(b.w / 2) - 8
	local mx, bs = statMax(), c.base
	-- hd-quality4: beside each bar the number this hero really has in the battle, at his level and with his skills (the life bar's own)
	local st = C.statsFor(sel, lv, takenOf(p, sel))
	local rows = { { "hp", "Health", (bs.hp or 0) / mx.hp, hex("6fcf78"), st and C.heroLife(sel, st) }, { "damage", "Damage", (bs.damage or 0) / mx.damage, hex("ee7a52"), st and st.damage },
		{ "speed", "Speed", (bs.speed or 0) / mx.speed, hex("c49af0") } }
	for i = 1, #rows do
		local r = rows[i]
		local yy = y + (i - 1) * 16
		local ic = icon(h, r[1], b.x + 2, yy, 13, 2)
		txt(h, r[2], b.x + (ic and 19 or 2), yy + 2, 1, K.KC.txt, { w = 56, fit = true })
		K.bar(h, b.x + 78, yy + 3, half - 80 - (r[5] and 36 or 0), 8, r[3], r[4])
		if r[5] then px(h, num(r[5]), b.x + half - 2, yy + 7, 9, K.KC.txt, { al = "right", max = 32 }) end
	end
	for i = 1, #c.specOrder do
		local sp = c.specs[c.specOrder[i]]
		local yy = y + (i - 1) * 16
		local sx = b.x + half + 16
		K.R(h, sx, yy + 1, 3, 12, SCOL[i])
		px(h, sp.name, sx + 8, yy + 7, 9, SCOL[i], { max = half * 0.5 })
		txt(h, sp.weapon.name, b.x + b.w, yy + 2, 0.9, K.KC.txt, { al = "right", w = half * 0.46, fit = true })
	end
	-- one action: choose it, or what opens it
	local bw, bh = math.min(220, b.w * 0.6), 30
	local bx, by = b.x + (b.w - bw) / 2, b.y + b.h - bh - 2
	local lock = lockLine(p, sel)
	local note, nc
	if sel == cur then
		plate(h, bx, by, bw, bh, "In use", "ok", nil, {})
		note, nc = "This is the hero you take into the battle", GOOD
	elseif not lock then
		btn(h, bx, by, bw, bh, "Choose", "go", function() say("") send("class", sel) end, {})
		note, nc = "Weapon: " .. c.weapon.name, K.KC.txt
	elseif lock == "Game pass" then
		local gid = C.GAMEPASS[c.unlock.key or sel] or 0
		if gid ~= 0 then
			btn(h, bx, by, bw, bh, "Buy", "gold", function() buyPass(gid) end, {})
			note, nc = "Game pass class", K.KC.gold
		else
			plate(h, bx, by, bw, bh, "Game pass", "off", nil, { dis = true })
			note, nc = "Game pass class: not on sale yet", BAD
		end
	else
		plate(h, bx, by, bw, bh, lock, "off", nil, { dis = true })
		note, nc = "Your account level is " .. math.max(1, accOf(p)) .. ": it adds up the levels of all your classes", BAD
	end
	txt(h, note, b.x + b.w / 2, by - 14, 0.95, nc, { al = "center", w = b.w, fit = true })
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
-- the icon of a node: its ability or its stat, with a small plus when it makes an ability stronger
local function nodeIcon(node)
	if not ICS then return nil end
	local e = node.effect
	return ICS.forNode(e.key, e.up and C.ABILITIES[e.key] ~= nil)
end
local function specIndex(c, node) return node.spec ~= "core" and c.specs[node.spec].index or 0 end
-- the reason a node cannot be taken, in words
local function whyNot(c, taken, node, reason)
	if reason == "points" then return "No point left: one comes with each level" end
	if reason == "needs" then
		local n = c.nodes[node.needs[1]]
		return "Learn first: " .. (n and n.name or "the skill before it")
	end
	if reason == "ring" then
		local below = 0
		local ids = c.specs[node.spec].nodes
		for i = 1, #ids do if taken[ids[i]] and c.nodes[ids[i]].ring < node.ring then below = below + 1 end end
		local gate = C.RING_GATE[node.ring]
		local more = math.max(1, gate - below)
		return "Learn " .. more .. " more " .. c.specs[node.spec].name .. (more == 1 and " skill" or " skills") .. " first"
	end
	if reason == "mastery" then return "Only one weapon mastery can be held: reset to change it" end
	return "Locked"
end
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
	plate(h, lx, ly + 2, 18, 20, "<", "rest", function() turn(-1) end, { pix = true })
	plate(h, lx + sw - 18, ly + 2, 18, 20, ">", "rest", function() turn(1) end, { pix = true })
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
		btn(h, lx + 2, y, sw - 4, 28, busy and "Learning..." or "Auto", "go", function()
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
			if #plan == 0 then say("Nothing to learn") return end
			V.autoT = os.clock() + #plan * 0.08 + 0.6
			for i = 1, #plan do task.delay((i - 1) * 0.08, function() send("node", cid, plan[i]) end) end
			task.delay(#plan * 0.08 + 0.7, function() if OPEN == "wheel" then build() end end)
			say("")
			build()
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
	-- hd-quality4: what this build really has in the battle (the number on the life bar, the damage of one hit)
	do
		local st = C.statsFor(cid, lv, taken)
		if st and y + 28 <= ly + sh then
			y = y + 5
			local rows2 = { { "hp", "Health", C.heroLife(cid, st) }, { "damage", "Damage", st.damage } }
			for i = 1, 2 do
				local ic = icon(h, rows2[i][1], lx + 2, y - 1, 10, 2)
				txt(h, rows2[i][2], lx + (ic and 15 or 2), y, 0.9, K.KC.txt, { w = sw - 62, fit = true })
				txt(h, num(rows2[i][3]), lx + sw - 2, y, 0.9, GOOD, { al = "right", w = 44 })
				y = y + 11
			end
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
		local line, lc = "Click to learn", K.KC.gold
		if taken[id] then line, lc = "Learned", GOOD elseif not ok then line, lc = whyNot(c, taken, node, reason), BAD end
		K.para(nbox, line, 2, yy + 11, sw - 4, 24, 0.85, lc)
	end
	-- Reset: free, asked twice
	do
		local ask = V.resetT and os.clock() - V.resetT < 3 and V.resetC == cid
		btn(h, rx + 2, ry + sh - 24, sw - 4, 22, ask and "Confirm" or "Reset", ask and "red" or "dark", function()
			if spent == 0 then say("Nothing to reset", true) return end
			if ask then
				V.resetT, V.pend, V.node = nil, {}, nil
				say("")
				send("respec", cid)
				build()
			else
				V.resetT, V.resetC = os.clock(), cid
				say("Reset is free: click Confirm to get every point back", true)
				build()
				task.delay(3.1, function() if OPEN == "wheel" and V.resetT and os.clock() - V.resetT >= 3 then V.resetT = nil build() end end)
			end
		end, { dis = spent == 0 })
	end
	-- ---- the wheel ----
	local wb = K.box(h, wx, wy, D, D)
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
		-- hd-lobby2: the node shows its icon; the three letters stay for a node without one
		local iid, badge = nodeIcon(node)
		local ic = iid and ICS.draw(btn, iid, { pos = UDim2.fromScale(0.14, 0.14), size = UDim2.fromScale(0.72, 0.72), z = 5, badge = badge })
		if ic then
			if not has and not can then ICS.fade(ic, 0.6) end
		else
			local lab = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = abbr(node), FontFace = K.BODYB, TextScaled = true, ZIndex = 5,
				TextColor3 = has and WHITE or (can and hex("ffe9a8") or hex("7d8698")) }, btn)
			K.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 9 }, lab)
			K.new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2) }, lab)
		end
		btn.MouseEnter:Connect(function()
			V.hover = id
			st.Thickness = 3.5
			drawNode(id)
		end)
		btn.MouseLeave:Connect(function()
			if V.hover ~= id then return end
			V.hover = nil
			st.Thickness = (has or can) and 2.5 or 1.5
			drawNode(V.node)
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
end

-- ============================================================ WARDROBE ============================================================
local function buildWardrobe(h, b, p)
	if not CAT then soon(h, b, "The Wardrobe is not ready yet. Come back in a moment!") return end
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
		K.kitRow(h, b.x, y, lw, 22, { label = slotName(s), value = it and "On" or "", on = s == sel, fn = function() V.slot = s V.wscroll = nil build() end, sc = 1 })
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
		plate(cd, 6, ch - 24, cw - 12, 19, bare and "In use" or "Take off", bare and "ok" or "rest", (not bare) and function() say("") send("equip", sel, "") end or nil, {})
	end
	-- UIPOLISH: an empty slot says so beside the None card instead of leaving a blank grid
	if #list == 0 then
		local x, yy = cell(2)
		K.para(sf, "Nothing for this slot yet. New looks come with the Pass and with account levels.", x + 4, yy + 8, math.max(cw, gw - x - 16), ch - 12, 0.95, DIM)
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
			plate(cd, bx, byy, bw, 19, "In use", "ok", nil, {})
		elseif e.own then
			plate(cd, bx, byy, bw, 19, "Equip", "rest", function() say("") send("equip", sel, id) end, {})
		else
			local why, price = unlockText(it)
			if price then
				if coinsOf(p) >= price then
					btn(cd, bx, byy, bw, 19, "Buy " .. price, "gold", function() say("") send("buy", id) end, {})
				else
					plate(cd, bx, byy, bw, 19, why, "off", nil, { dis = true })
				end
			else
				plate(cd, bx, byy, bw, 19, why, "off", nil, { dis = true })
			end
		end
	end
end

-- ============================================================ PASS ============================================================
local function rewardLook(r)
	r = tbl(r)
	if r.kind == "coins" then return tostring(r.amount or 0), "Coins", hex("f0cd73"), "$" end
	if r.kind == "item" then
		local it = item(r.id)
		return tostring(it and it.name or r.id or "?"), it and slotName(it.slot) or "Look", lookColor(it and it.look, r.id), nil
	end
	if r.kind == "class" then
		local c = C.CLASSES[r.id]
		return tostring(c and c.name or r.id or "?"), "New class", hex("6fa4f4"), "C"
	end
	return nil
end
local function buildPass(h, b, p)
	local P = CAT and CAT.PASS
	if type(P) ~= "table" or type(P.tiers) ~= "table" or #P.tiers == 0 then soon(h, b, "The Pass is not ready yet. Come back in a moment!") return end
	local pass = tbl(p.pass)
	local xp = tonumber(pass.xp) or 0
	-- the catalogue's tiers hold the total pass xp that opens each of them (NaranxiaCatalog.tierFor reads the same field)
	local steps = {}
	for i = 1, #P.tiers do steps[i] = tonumber(tbl(P.tiers[i]).xp) or 0 end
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
		btn(h, hx - 150, b.y + 2, 150, 26, "Buy premium", "gold", function() buyPass(tonumber(P.premiumPass)) end, {})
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
	-- UIPOLISH: the mouse wheel scrolls the track sideways (a sideways-only list ignores the wheel by itself)
	sf.InputChanged:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseWheel then
			local maxX = math.max(0, sf.CanvasSize.X.Offset - tw * K.Z)
			sf.CanvasPosition = Vector2.new(math.clamp(sf.CanvasPosition.X - io.Position.Z * 120, 0, maxX), 0)
		end
	end)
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
				-- hd-lobby2: coins and classes wear their icon
				local r0 = tbl(tbl(P.tiers[i])[track])
				local rid = (r0.kind == "coins" and "coin") or (r0.kind == "class" and r0.id) or nil
				local ric = rid and ICS and ICS.has(rid) and ICS.draw(sq, rid, { z = 2 })
				if ric then sq.BackgroundTransparency = 1 end
				if mark and not ric then K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = mark, FontFace = K.BODYB, TextSize = 18, TextColor3 = hex("2a1804") }, sq) end
				txt(cd, sub, 25, 8, 0.8, DIM, { w = cw - 30, fit = true })
				K.para(cd, name, 7, 23, cw - 12, rh - 23 - 26, 0.92, K.KC.txt, { font = K.BODYS })
				local bx, bw, byy = 5, cw - 10, rh - 24
				if got then
					plate(cd, bx, byy, bw, 19, "Claimed", "off", nil, { dis = true, lock = false })
				elseif can then
					btn(cd, bx, byy, bw, 19, "Claim", "go", function()
						V.claim[track .. i] = os.clock()
						say("")
						send("passclaim", i, track)
						task.delay(3.2, function() if OPEN == "pass" then build() end end)
						build()
					end, {})
				elseif ti == 2 and not prem then
					plate(cd, bx, byy, bw, 19, "Premium", "off", nil, { dis = true })
				else
					plate(cd, bx, byy, bw, 19, "Tier " .. i, "off", nil, { dis = true })
				end
			end
		end
	end
	-- the view keeps its place while the screen is drawn again; the first time it goes to the tier reached
	local keep = V.pscroll
	task.defer(function()
		if not sf.Parent then return end
		if keep then sf.CanvasPosition = keep
		-- UIPOLISH (bug): CanvasPosition counts unscaled pixels while AbsoluteCanvasSize is the scaled size: under the root's UIScale
		-- the track went to the wrong tier. The canvas' own offset width is in the same pixels as CanvasPosition.
		else sf.CanvasPosition = Vector2.new(sf.CanvasSize.X.Offset * math.max(0, cur - 1.5) / n, 0) end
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
	-- hd-lobby2: a soft veil (the yard stays in sight; a click on it closes) and a panel of about 70 % of the window
	local veil = K.new("TextButton", { Position = K.U2(0, -8), Size = K.U2(UW, UH + 16), BackgroundColor3 = BLACK, BackgroundTransparency = 0.12, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, holder)
	veil.MouseButton1Click:Connect(close) -- UIPOLISH (bug): the header said a click beside the panel closes it; the veil had no handler
	V.veil = veil
	-- FULLSCREEN (the King: "pour les differents menu du hub assure toi que le menu soit en plein ecran"): the panel fills the
	-- window, but for the strip of the keys at its foot
	local pw = UW - 8
	local ph = UH - 24
	local x0, y0 = 4, 4
	V.panelEnd = y0 + ph
	K.new("TextButton", { Position = K.U2(x0, y0), Size = K.U2(pw, ph), BackgroundColor3 = hex("0c1019"), BackgroundTransparency = 0.07, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, holder)
	K.kitFrame(holder, x0, y0, pw, ph, true, 0.9)
	local p = profile()
	local m = 16
	-- the station's icon and name, the purse and the account level, the X
	local ti = icon(holder, OPEN, x0 + m, y0 + 9, 24, 2)
	K.goldTitle(holder, TITLE[OPEN], x0 + m + (ti and 30 or 0), y0 + 10, 20, "left", pw * 0.45)
	pressFx(K.closeBtn(holder, x0 + pw - m - 18, y0 + 10, 18, close))
	local rx = x0 + pw - m - 28
	px(holder, tostring(coinsOf(p)), rx, y0 + 19, 10, K.KC.gold, { al = "right", max = 46 })
	if not icon(holder, "coin", rx - 62, y0 + 12, 14, 2) then txt(holder, "Coins", rx - 50, y0 + 14, 0.85, K.KC.sec, { al = "right", w = 40 }) end
	txt(holder, "Account level " .. math.max(1, accOf(p)), rx - 68, y0 + 14, 0.9, K.KC.sec, { al = "right", w = 110, fit = true }) -- (a new hero reads 1, as on the title)
	K.R(holder, x0 + m, y0 + 40, pw - 2 * m, 1, K.KC.goldD, 0.32)
	local b = { x = x0 + m, y = y0 + 48, w = pw - 2 * m, h = ph - 48 - 26 }
	-- what the server answered, under the content
	statusL = txt(holder, (os.clock() - STATUST < 6) and STATUS or "", x0 + pw / 2, y0 + ph - 20, 0.95, STATUSG and GOOD or BAD, { al = "center", w = pw - 2 * m, fit = true })
	local ok, err = pcall(function()
		if OPEN == "armoury" then buildArmoury(holder, b, p)
		elseif OPEN == "wheel" then buildWheel(holder, b, p)
		elseif OPEN == "wardrobe" then buildWardrobe(holder, b, p)
		else buildPass(holder, b, p) end
	end)
	if not ok then
		warn("NaranxiaLobbyUI: " .. tostring(err))
		soon(holder, b, "This screen has a problem. Close it and open it again.")
	end
	-- UIPOLISH: the key hints of each screen, in the last device's buttons; none on a touch screen (the X closes)
	if not TOUCHUI then
		local gp = pad()
		local hints = { { gp and "B" or "Esc", "Close" } }
		if OPEN == "wheel" then table.insert(hints, 1, { gp and "A" or "Click", "Learn a skill" })
		elseif OPEN == "wardrobe" then table.insert(hints, 1, { gp and "A" or "Click", "Equip" })
		elseif OPEN == "pass" and not gp then table.insert(hints, 1, { "Wheel", "Scroll the tiers" })
		elseif OPEN == "armoury" then table.insert(hints, 1, { gp and "A" or "Click", "Look at a class" }) end
		K.footer(holder, UW, UH, hints, { band = false, cy = math.min(UH - 8, (V.panelEnd or UH) + 11) })
	end
end
local function canLobby()
	return lp:GetAttribute("Title") ~= true and lp:GetAttribute("InGame") ~= true and (lp:GetAttribute("HeroId") or 0) ~= 0 and State:GetAttribute("Session") ~= "over"
end
local function open(name)
	if not canLobby() then return end
	if OPEN == name then return end
	OPEN = name
	-- WELCOME: the first step of the welcome card (NaranxiaWelcome): an altar opened
	do
		local pi = tonumber(profile().intro)
		if pi and pi < 15 and bit32.band(pi, 1) == 0 then Cmd:FireServer("intro", "altar") end
	end
	V.hover, V.resetT, V.pscroll, V.wscroll = nil, nil, nil, nil
	if name == "wheel" then V.wcls, V.node = nil, nil end
	if name == "armoury" then V.cls = nil end
	STATUS = ""
	lp:SetAttribute("HeroMenu", name)
	gui.Enabled = true
	build()
	if holder then K.slideIn(holder) end -- hd-quality4: the panel rises into place
	-- UIPOLISH: the veil darkens in (0.18 s) instead of snapping on (not with Reduce motion)
	if V.veil and V.veil.Parent and lp:GetAttribute("P_rm") ~= true then
		V.veil.BackgroundTransparency = 1
		game:GetService("TweenService"):Create(V.veil, TweenInfo.new(0.18), { BackgroundTransparency = 0.12 }):Play()
	end
	K.snd("click")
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
		if (kind ~= "msg" and kind ~= "ok") or not OPEN or type(a) ~= "string" then return end -- "ok": good news (NaranxiaProfile)
		local args = { ... }
		local t = string.gsub(a, "{(%d)}", function(d) local v = args[tonumber(d) + 1] return v == nil and "" or tostring(v) end)
		-- a refusal: what was shown as done is taken back
		if kind == "msg" then V.pend, V.claim = {}, {} end
		say(t, kind == "ok")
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
-- hd-lobby2: no key opens a screen from afar (the keys 1 to 4 and the button row are gone). E opens the altar the hero stands at;
-- Backspace, Escape or a step away (a walk key) closes.
local NEAR -- the altar the hero is at, or nil
local WALK = { [Enum.KeyCode.W] = true, [Enum.KeyCode.A] = true, [Enum.KeyCode.S] = true, [Enum.KeyCode.D] = true, [Enum.KeyCode.Up] = true, [Enum.KeyCode.Down] = true,
	[Enum.KeyCode.Left] = true, [Enum.KeyCode.Right] = true }
local NP -- the player's own keys (NaranxiaPrefs), when the module is there
task.spawn(function()
	local m = RS:WaitForChild("NaranxiaPrefs", 20)
	if not m then return end
	local ok, v = pcall(require, m)
	if ok and type(v) == "table" and type(v.combos) == "function" and type(v.key) == "function" then NP = v end
end)
local function walkKey(kc)
	if WALK[kc] then return true end
	if not NP then return false end
	local ok, hit = pcall(function()
		for _, a in ipairs({ "up", "down", "left", "right" }) do
			for _, c in ipairs(NP.combos(NP.key(a))) do if c[1] == kc then return true end end
		end
		return false
	end)
	return ok and hit == true
end
local function menuUp()
	local g = lp.PlayerGui:FindFirstChild("NaranxiaGameMenu")
	local s = lp.PlayerGui:FindFirstChild("NaranxiaSettings")
	return (g and g.Enabled) or (s and s.Enabled) or false
end
UIS.InputBegan:Connect(function(io, gpe)
	if UIS:GetFocusedTextBox() then return end
	-- UIPOLISH: a gamepad too: B closes, X opens the altar (X is the action button of the lobby's prompts, NaranxiaWelcome)
	if io.KeyCode == Enum.KeyCode.Backspace or io.KeyCode == Enum.KeyCode.Escape or (io.KeyCode == Enum.KeyCode.ButtonB and OPEN) then
		if OPEN then close() end
		return
	end
	if OPEN then
		if walkKey(io.KeyCode) then close() end
		return
	end
	if gpe then return end
	if (io.KeyCode == Enum.KeyCode.E or io.KeyCode == Enum.KeyCode.ButtonX) and NEAR and canLobby() and not menuUp() then open(NEAR) end
end)

-- ============================================================ the four altars ============================================================
-- The altars are built by the server (NaranxiaLobby): each has a part that carries a sign with its name, found here by that name,
-- and an unseen box "AltarHit" (attribute Altar) that a click finds. Until they are found the places of the plan are used (the
-- lobby's centre is 2400, 300, 0). Over each altar this script hangs a marker: its icon and its name, the same size on the screen
-- from anywhere in the yard. At the altar the marker grows a prompt: the E key and "Open" ("Tap to open" on a touch screen).
local STAND = { armoury = Vector3.new(2400 - 108, 311, -22.5), wheel = Vector3.new(2400 + 105, 311, -22.5), wardrobe = Vector3.new(2400 - 94, 311, 14), pass = Vector3.new(2400 + 99, 311, 22.5) } -- ROOMKEEPERS: in the rooms
local SIGN = { ["armoury"] = "armoury", ["skill wheel"] = "wheel", ["skills"] = "wheel", ["wardrobe"] = "wardrobe", ["pass"] = "pass" }
-- ROOMKEEPERS: a marker is seen within 60 studs only (MaxDistance): in its room and at its door, not through the walls from the hall
local REACH = 16 -- studs (on the ground) from an altar's sign within which its screen opens
local TOUCH = UIS.TouchEnabled == true and UIS.KeyboardEnabled ~= true
local HITS = {} -- the boxes a click finds
local MARK = {} -- key -> the marker's parts
local LOBBYM
local function tryOpen(key)
	if OPEN or not canLobby() or menuUp() then return end
	if NEAR == key then open(key) return end
	-- too far: the marker says so for a moment
	local mk = MARK[key]
	if mk then mk.tipT = os.clock() + 2.5 end
end
local function marker(key, part)
	local mk = MARK[key]
	if mk then mk.gui.Adornee = part return end
	local g = K.new("BillboardGui", { Name = "NaranxiaAltar_" .. key, Adornee = part, Size = UDim2.fromOffset(190, 160), StudsOffset = Vector3.new(0, 3, 0), AlwaysOnTop = true,
		MaxDistance = 60, LightInfluence = 0, Active = true, ResetOnSpawn = false, Enabled = false }, lp.PlayerGui)
	local hit = K.new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, g)
	local tile = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = hex("101624"),
		BackgroundTransparency = 0.1, BorderSizePixel = 0 }, g)
	K.new("UICorner", { CornerRadius = UDim.new(0, 8) }, tile)
	local rim = K.new("UIStroke", { Color = K.KC.gold, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tile)
	local sc = K.new("UIScale", {}, tile)
	local ic = ICS and ICS.has(key) and ICS.draw(tile, key, { pos = UDim2.fromScale(0.1, 0.1), size = UDim2.fromScale(0.8, 0.8), z = 2 })
	if not ic then
		K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = string.sub(TITLE[key], 1, 1), FontFace = K.PIX, TextSize = 34, TextColor3 = K.KC.gold }, tile)
	end
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 76), Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = TITLE[key], FontFace = K.PIX, TextSize = 16,
		TextColor3 = K.KC.gold, TextStrokeColor3 = BLACK, TextStrokeTransparency = 0 }, g)
	-- ALTARROOM (100 players' wishes: "altar or room?"): the altar is the quick way, its room behind the gate shows it all
	K.new("TextLabel", { Position = UDim2.new(0, 0, 0, 96), Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1,
		Text = (key == "armoury" or key == "wardrobe") and "Its room: west gate" or "Its room: east gate", FontFace = K.BODYB, TextSize = 12, -- UIPOLISH: the kit's font
		TextColor3 = Color3.fromRGB(220, 226, 240), TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.2 }, g)
	local prompt = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 114), Size = UDim2.fromOffset(160, 40), BackgroundColor3 = hex("101624"),
		BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false }, g)
	K.new("UICorner", { CornerRadius = UDim.new(0, 6) }, prompt)
	K.new("UIStroke", { Color = K.KC.gold, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, prompt)
	local chip = K.new("TextLabel", { Position = UDim2.fromOffset(6, 5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = hex("2a4370"), BorderSizePixel = 0, Text = "E", FontFace = K.PIX,
		TextSize = 18, TextColor3 = WHITE }, prompt)
	K.new("UICorner", { CornerRadius = UDim.new(0, 4) }, chip)
	K.new("UIStroke", { Color = K.KC.gold, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
	local word = K.new("TextLabel", { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -48, 1, 0), BackgroundTransparency = 1, Text = "Open", FontFace = K.PIX, TextSize = 18,
		TextColor3 = WHITE, TextScaled = true }, prompt)
	K.new("UITextSizeConstraint", { MaxTextSize = 18, MinTextSize = 9 }, word)
	mk = { gui = g, sc = sc, rim = rim, prompt = prompt, chip = chip, word = word, tipT = 0, state = "" }
	MARK[key] = mk
	hit.MouseButton1Click:Connect(function() tryOpen(key) end)
end
-- the markers follow what the hero does: hidden outside the lobby and under a panel, a prompt at the altar he stands at
local function showMarks(can)
	local now = os.clock()
	local beat = math.floor(now * 2.5) % 2 == 0
	for key, mk in pairs(MARK) do
		local on = can and not OPEN
		if mk.gui.Enabled ~= on then mk.gui.Enabled = on end
		if on then
			local near = NEAR == key
			local st = near and ("near" .. (pad() and "p" or "")) or ((now < mk.tipT) and "tip" or "")
			if st ~= mk.state then
				mk.state = st
				local chip = near and not TOUCH
				mk.prompt.Visible = st ~= ""
				mk.chip.Visible = chip
				mk.chip.Text = pad() and "X" or "E" -- UIPOLISH: the gamepad's button
				mk.word.Text = near and (TOUCH and "Tap to open" or "Open") or "Walk here!"
				mk.word.Position = UDim2.fromOffset(chip and 42 or 6, 0)
				mk.word.Size = UDim2.new(1, chip and -48 or -12, 1, 0)
				mk.rim.Color = near and WHITE or K.KC.gold
			end
			local s = near and (beat and 1.16 or 1.06) or 1
			if mk.sc.Scale ~= s then mk.sc.Scale = s end
		end
	end
end
-- what the server's lobby turns by itself on this client: the portal's swirl, the crystal of the skill wheel (models with the attribute Spin)
local SPIN, SPUN, SPINALL = {}, {}, false
local function scanSpin(L)
	for _, m in ipairs(L:GetDescendants()) do
		if m:IsA("Model") and not SPUN[m] and type(m:GetAttribute("Spin")) == "number" then
			local pivot = m:FindFirstChild("Pivot")
			if pivot and pivot:IsA("BasePart") then
				SPUN[m] = true
				local s = { pivot = pivot, cf = pivot.CFrame, spin = m:GetAttribute("Spin"), axis = m:GetAttribute("Axis"), bob = tonumber(m:GetAttribute("Bob")) or 0, parts = {} }
				for _, q in ipairs(m:GetDescendants()) do
					if q:IsA("BasePart") and q ~= pivot then s.parts[#s.parts + 1] = { q, pivot.CFrame:ToObjectSpace(q.CFrame) } end
				end
				SPIN[#SPIN + 1] = s
			end
		end
	end
	if L:GetAttribute("Built") == true then SPINALL = true end
end
game:GetService("RunService").RenderStepped:Connect(function()
	if #SPIN == 0 or lp:GetAttribute("InGame") == true or lp:GetAttribute("Title") == true then return end
	local t = os.clock()
	for i = 1, #SPIN do
		local s = SPIN[i]
		if s.pivot.Parent then
			local a = t * s.spin
			local base = s.cf * ((s.axis == "Z") and CFrame.Angles(0, 0, a) or CFrame.Angles(0, a, 0))
			if s.bob ~= 0 then base = base + Vector3.new(0, math.sin(t * 1.3) * s.bob, 0) end
			for j = 1, #s.parts do s.parts[j][1].CFrame = base * s.parts[j][2] end
		end
	end
end)
local function findStands()
	local L = workspace:FindFirstChild("NaranxiaLobby")
	if not L then return end
	if L == LOBBYM then
		if not SPINALL then pcall(scanSpin, L) end
		return
	end
	local n = 0
	HITS, SPIN, SPUN, SPINALL = {}, {}, {}, false
	for _, g in ipairs(L:GetDescendants()) do
		if g:IsA("BillboardGui") and g.Parent and g.Parent:IsA("BasePart") then
			local labs = {}
			for _, t in ipairs(g:GetChildren()) do if t:IsA("TextLabel") then labs[#labs + 1] = t end end
			table.sort(labs, function(a, c2) return a.Position.Y.Scale < c2.Position.Y.Scale end)
			local key = labs[1] and SIGN[string.lower(labs[1].Text)]
			if key then
				n = n + 1
				STAND[key] = g.Parent.Position
				if labs[2] then labs[2].Text = "" end -- no second line of an older yard under an altar's name
				-- the marker takes the sign's place
				local ok, err = pcall(marker, key, g.Parent)
				if ok then g.Enabled = false else warn("NaranxiaLobbyUI marker: " .. tostring(err)) end
			end
		elseif g:IsA("BasePart") and g.Name == "AltarHit" then
			HITS[#HITS + 1] = g
		end
	end
	if n >= 4 and #HITS >= 4 then LOBBYM = L end -- the yard streams in a part at a time: looked through again until all are there
	pcall(scanSpin, L)
end
-- a click or a tap on an altar (its unseen box) opens it like E does
local clickRay = RaycastParams.new()
clickRay.FilterType = Enum.RaycastFilterType.Include
UIS.InputBegan:Connect(function(io, gpe)
	if gpe or OPEN then return end
	if io.UserInputType ~= Enum.UserInputType.MouseButton1 and io.UserInputType ~= Enum.UserInputType.Touch then return end
	if #HITS == 0 or not canLobby() then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	-- the pointer's place is given without the top inset, which is what ScreenPointToRay wants
	local ray = cam:ScreenPointToRay(io.Position.X, io.Position.Y)
	clickRay.FilterDescendantsInstances = HITS
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 400, clickRay)
	local key = hit and hit.Instance and hit.Instance:GetAttribute("Altar")
	if type(key) == "string" and TITLE[key] then tryOpen(key) end
end)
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
-- ROOMUSE: a room asks for its altar's screen (NaranxiaWelcome sets OpenAltar: the Skill wheel room opens the wheel); a screen opened
-- from a room is not closed for being far from its altar
local ROOMOPEN
lp:GetAttributeChangedSignal("OpenAltar"):Connect(function()
	local v = lp:GetAttribute("OpenAltar")
	if type(v) == "string" and TITLE[v] then
		lp:SetAttribute("OpenAltar", nil)
		if not OPEN and canLobby() and not menuUp() then ROOMOPEN = v open(v) end
	end
end)
local at -- the stand the hero is at (NEAR is what the keys and the markers read)
local tick = 0
while true do
	task.wait(0.2)
	tick = tick + 1
	local can = canLobby()
	if OPEN and not can then close() end
	at = nil
	if can then
		if tick % 10 == 1 then findStands() end
		local m = hero()
		if m then
			local pos = m:GetPivot().Position
			local best = REACH * REACH
			for key, sp in pairs(STAND) do
				local d = (pos.X - sp.X) ^ 2 + (pos.Z - sp.Z) ^ 2
				if d < best and math.abs(pos.Y - sp.Y) < 40 then at, best = key, d end
			end
			-- a screen stays open only at its altar (the walk is held while it is open: this is for a hero moved by the server)
			if not OPEN then ROOMOPEN = nil end
			if OPEN and OPEN ~= ROOMOPEN and STAND[OPEN] and (pos.X - STAND[OPEN].X) ^ 2 + (pos.Z - STAND[OPEN].Z) ^ 2 > (REACH + 10) ^ 2 then close() end
		end
	end
	NEAR = at
	showMarks(can)
end
