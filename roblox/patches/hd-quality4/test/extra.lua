-- ---------- 4. hd-quality4: where things sit, and what shows when ----------
local K = MODULES.NaranxiaUI
local CLK = 5000
os.clock = function() return CLK end
local function rectOf(o)
	local chain = {}
	local p = o
	while p and p.ClassName ~= "ScreenGui" do table.insert(chain, 1, p) p = p.Parent end
	local x, y, w, h, s = 0, 0, SCREEN[1], SCREEN[2], 1
	for _, f in ipairs(chain) do
		local pos, size, an = f.Position, f.Size, f._props.AnchorPoint
		local sc = f:FindFirstChildOfClass("UIScale")
		local k = sc and (sc._props.Scale or 1) or 1
		local fw, fh = (size.X.Scale * w + size.X.Offset * s) * k, (size.Y.Scale * h + size.Y.Offset * s) * k
		x, y = x + pos.X.Scale * w + pos.X.Offset * s - (an and an.X or 0) * fw, y + pos.Y.Scale * h + pos.Y.Offset * s - (an and an.Y or 0) * fh
		w, h, s = fw, fh, s * k
	end
	return { x = x, y = y, w = w, h = h }
end
local function hit(a, b) return a.x < b.x + b.w - 0.5 and b.x < a.x + a.w - 0.5 and a.y < b.y + b.h - 0.5 and b.y < a.y + a.h - 0.5 end
local function apart(a, b, what) assert(not hit(a, b), string.format("%s overlap at %.0fx%.0f: %.0f,%.0f %.0fx%.0f and %.0f,%.0f %.0fx%.0f", what, SCREEN[1], SCREEN[2], a.x, a.y, a.w, a.h, b.x, b.y, b.w, b.h)) end
local function find(guiName, cls, w, h)
	local g = lp.PlayerGui:FindFirstChild(guiName)
	for _, d in ipairs(g:GetChildren()) do
		if d.ClassName == cls and d.Size.X.Offset == w and d.Size.Y.Offset == h then return d end
	end
	error("not found: " .. guiName .. " " .. cls .. " " .. w .. "x" .. h)
end
local hint, comp, top, card = find("NaranxiaKids", "Frame", 460, 52), find("NaranxiaKids", "Frame", 420, 70), find("NaranxiaKids", "Frame", 620, 48), find("NaranxiaKids", "Frame", 340, 90)
local lifeBg, info = find("NaranxiaHero", "Frame", 320, 26), find("NaranxiaHero", "TextLabel", 720, 26)
local lvl, xpBg = find("NaranxiaBattleHUD", "Frame", 84, 28), find("NaranxiaBattleHUD", "Frame", 320, 7)
local bgui = lp.PlayerGui:FindFirstChild("NaranxiaBattleHUD")
local broot = bgui:FindFirstChild("UIRoot")
local function resize(w, h)
	SCREEN = { w, h }
	for _, g in ipairs(lp.PlayerGui:GetChildren()) do local s = g._sig["P:AbsoluteSize"] if s then s:Fire() end end
	FLUSH()
end
-- the ability bar's box: every button and label inside the HUD's scaled root
local function abilityBox()
	local y0, y1, x0, x1 = 1e9, -1e9, 1e9, -1e9
	for _, d in ipairs(broot:GetDescendants()) do
		if d.ClassName == "TextButton" then
			local r = rectOf(d)
			y0, y1, x0, x1 = math.min(y0, r.y), math.max(y1, r.y + r.h), math.min(x0, r.x), math.max(x1, r.x + r.w)
		end
	end
	return { x = x0, y = y0, w = x1 - x0, h = y1 - y0 }
end
-- a class dragon's three abilities wear icons
JSONS.drab = { { key = "ddive", name = "Dive", cd = 14, ready = 0 }, { key = "dball", name = "Fireball", cd = 6, ready = 0 }, { key = "droar", name = "Roar", cd = 18, ready = 0 } }
lp:SetAttribute("Abilities", "drab") FLUSH() frames(1)
assert(ASKED.ddive and ASKED.dball and ASKED.droar and not MISSING.ddive, "the dragon's abilities have no icon")
JSONS.ab4 = { { key = "guard", name = "Shield wall", cd = 20, ready = 0 }, { key = "taunt", name = "Provoke", cd = 25, ready = 0 }, { key = "whirl", name = "Whirlwind", cd = 12, ready = 0 }, { key = "charge", name = "Headlong leap", cd = 60, ready = 0 },
	{ key = "heal", name = "Lay on hands", cd = 25, ready = 0 }, { key = "smash", name = "Smite", cd = 14, ready = 0 } }
lp:SetAttribute("Abilities", "ab4") FLUSH() frames(1)
local nsize, nbh, nlh = 0, 0, 0
for _, size in ipairs({ { 1280, 662 }, { 1234, 780 }, { 1920, 1022 }, { 800, 442 }, { 1060, 500 } }) do
	nsize = nsize + 1
	local W, H = size[1], size[2]
	-- ===== the battle =====
	lp:SetAttribute("InGame", true) State:SetAttribute("Session", "run") State:SetAttribute("Phase", "wave") State:SetAttribute("Wave", 3) State:SetAttribute("BossName", "")
	resize(W, H)
	CLK = CLK + 20 frames(3)
	local L = K.hudLayout(W, H)
	local ab = abilityBox()
	local life, lv, xp = rectOf(lifeBg), rectOf(lvl), rectOf(xpBg)
	assert(math.abs(life.y - L.lifeY) < 1, "life bar is not where the layout says")
	assert(ab.y >= L.abilityTop - 1.5, string.format("ability discs start at %.1f, over the layout top %.1f (%.0fx%.0f)", ab.y, L.abilityTop, W, H))
	assert(ab.y + ab.h <= L.abilityBottom - 16 * 2 * L.scale + 2, "ability discs reach into their names")
	local names = { x = ab.x, y = ab.y + ab.h, w = ab.w, h = L.abilityBottom - (ab.y + ab.h) }
	apart(names, life, "ability names / life bar") apart(ab, life, "abilities / life bar") apart(lv, life, "level / life bar") apart(xp, life, "xp / life bar")
	local toast = { x = W / 2 - 300, y = L.toastY, w = 600, h = 26 }
	apart(toast, ab, "toast / abilities")
	local mini, zoom = { x = W - 236, y = H - 236, w = 228, h = 228 }, { x = W - 236, y = H - 318, w = 228, h = 78 }
	if W >= 1060 then apart(ab, mini, "abilities / minimap") apart(life, mini, "life bar / minimap") apart(lv, mini, "level / minimap") end
	-- the top: bar strip, boss bar, arrow, banner
	local tp = rectOf(top)
	assert(tp.x >= 186 and tp.x + tp.w <= W - 214, string.format("the wave strip (%.0f..%.0f) runs under the name or the plates at %.0f", tp.x, tp.x + tp.w, W))
	local banner, banner2, boss = { x = W / 2 - 450, y = L.bannerY, w = 900, h = 66 }, { x = W / 2 - 400, y = L.bannerY + 72, w = 800, h = 30 }, { x = W / 2 - 230, y = L.bossY, w = 460, h = 36 }
	local c0 = rectOf(comp)
	assert(c0.y == 58, "arrow without a boss at " .. c0.y)
	apart(c0, banner, "arrow / banner") apart(c0, tp, "arrow / top strip")
	State:SetAttribute("BossName", "Gorm") frames(2)
	local c1 = rectOf(comp)
	assert(c1.y == K.hudLayout(W, H, true).arrowY and c1.y == 96, "arrow with a boss at " .. c1.y)
	apart(c1, boss, "arrow / boss bar") apart(c1, banner, "arrow / banner") apart(boss, banner, "boss bar / banner") apart(boss, tp, "boss bar / top strip")
	State:SetAttribute("BossName", "")
	-- a battle hint: over the toast, never on the abilities
	PREF.kh = "" for k in pairs(KSEEN) do KSEEN[k] = nil end
	CLK = CLK + 20 frames(2)
	if hint.Visible == true then
		nbh = nbh + 1
		local hr = rectOf(hint)
		assert(math.abs(hr.y + hr.h - L.hintBottom) < 1, "battle hint ends at " .. (hr.y + hr.h))
		apart(hr, toast, "hint / toast") apart(hr, ab, "hint / abilities")
	end
	-- the results: the hint leaves
	lp:SetAttribute("ResultsShown", true) frames(1)
	assert(hint.Visible ~= true, "a hint over the results")
	lp:SetAttribute("ResultsShown", false)
	-- ===== the lobby =====
	lp:SetAttribute("InGame", false) State:SetAttribute("Session", "idle") State:SetAttribute("Phase", "rest")
	PREF.kh = "" for k in pairs(KSEEN) do KSEEN[k] = nil end
	CLK = CLK + 20 frames(1)
	assert(hint.Visible ~= true or rectOf(hint).y == L.lobbyHintY, "a battle hint stayed in the lobby")
	CLK = CLK + 20 frames(3)
	local play
	for _, d in ipairs(lp.PlayerGui:FindFirstChild("NaranxiaHero"):GetChildren()) do if d.ClassName == "TextButton" then play = d end end
	assert(play.Visible == true and card.Visible == true, "no PLAY or no card in the lobby")
	local pr, cr, ir = rectOf(play), rectOf(card), rectOf(info)
	apart(pr, cr, "PLAY / class card") apart(cr, ir, "class card / lobby line")
	assert(pr.y + pr.h <= H and cr.x >= 0, "PLAY or the card leaves the screen")
	local ltoast = { x = W / 2 - 300, y = L.lobbyToastY, w = 600, h = 26 }
	if hint.Visible == true then
		nlh = nlh + 1
		local hr = rectOf(hint)
		assert(hr.y == L.lobbyHintY, "lobby hint at " .. hr.y)
		apart(hr, ltoast, "lobby hint / lobby toast") apart(hr, cr, "lobby hint / class card") apart(hr, ir, "lobby hint / lobby line")
		assert(hr.y >= 48, "lobby hint under the top bar")
	end
	if H >= 600 then apart(ltoast, ir, "lobby toast / lobby line") apart(ltoast, cr, "lobby toast / class card") end
	-- into the battle: the lobby's hint does not come along
	lp:SetAttribute("InGame", true) State:SetAttribute("Session", "run") State:SetAttribute("Phase", "wave") frames(1)
	assert(hint.Visible ~= true or rectOf(hint).y ~= L.lobbyHintY, "a lobby hint stayed in the battle")
end
log[#log + 1] = "hd-quality4 layout: " .. nsize .. " window sizes: life bar, ability bar and names, toast, hint, minimap, wave strip, boss bar, arrow (with and without a boss), banner, PLAY, class card, lobby line: no overlap; hints leave with their place and under the results (battle hints seen " .. nbh .. ", lobby hints seen " .. nlh .. ")"
-- the texts a hero reads in these four scripts: no RTS word, no old name
local seen = 0
for _, g in ipairs(lp.PlayerGui:GetChildren()) do
	for _, d in ipairs(g:GetDescendants()) do
		local t = d._props.Text
		if type(t) == "string" and t ~= "" then
			seen = seen + 1
			local l = " " .. string.lower(t) .. " "
			for _, bad in ipairs({ "gamepass", " unit ", " stand ", "peasant", "co%-op", " nodes", "soon" }) do assert(not string.find(l, bad), "old word in a text on screen: " .. t) end
		end
	end
end
log[#log + 1] = "texts on screen checked: " .. seen
