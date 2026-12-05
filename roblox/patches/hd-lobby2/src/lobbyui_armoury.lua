local function buildArmoury(h, b, p)
	local cur = classOf(p)
	local sel = (V.cls and C.CLASSES[V.cls]) and V.cls or cur
	-- hd-lobby2: one row of classes, a tile each: its icon, a padlock on the ones still closed, a green line under the one in use
	local n = #C.ORDER
	local tw = math.floor((b.w - (n - 1) * 4) / n)
	local th = math.min(tw, 44)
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
	local rows = { { "hp", "Health", (bs.hp or 0) / mx.hp, hex("6fcf78") }, { "damage", "Damage", (bs.damage or 0) / mx.damage, hex("ee7a52") },
		{ "speed", "Speed", (bs.speed or 0) / mx.speed, hex("c49af0") } }
	for i = 1, #rows do
		local r = rows[i]
		local yy = y + (i - 1) * 16
		local ic = icon(h, r[1], b.x + 2, yy, 13, 2)
		txt(h, r[2], b.x + (ic and 19 or 2), yy + 2, 1, K.KC.txt, { w = 56, fit = true })
		K.bar(h, b.x + 78, yy + 3, half - 80, 8, r[3], r[4])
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
		K.plate(h, bx, by, bw, bh, "In use", "ok", nil, {})
		note, nc = "This is the unit you take into the battle", GOOD
	elseif not lock then
		K.bevelBtn(h, bx, by, bw, bh, "Choose", "go", function() say("") send("class", sel) end, {})
		note, nc = "Weapon: " .. c.weapon.name, K.KC.txt
	elseif lock == "Gamepass" then
		local gid = C.GAMEPASS[c.unlock.key or sel] or 0
		if gid ~= 0 then
			K.bevelBtn(h, bx, by, bw, bh, "Buy", "gold", function() buyPass(gid) end, {})
			note, nc = "Gamepass class", K.KC.gold
		else
			K.plate(h, bx, by, bw, bh, "Gamepass", "off", nil, { dis = true })
			note, nc = "Gamepass class: not on sale yet", BAD
		end
	else
		K.plate(h, bx, by, bw, bh, lock, "off", nil, { dis = true })
		note, nc = "Your account level: " .. accOf(p) .. " (the levels of all your classes)", BAD
	end
	txt(h, note, b.x + b.w / 2, by - 14, 0.95, nc, { al = "center", w = b.w, fit = true })
end
