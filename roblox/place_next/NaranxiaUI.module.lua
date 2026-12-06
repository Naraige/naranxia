-- NaranxiaUI: the game's canvas UI kit (ui/drawing.js menuSkin, ui/menu-kit.js, ui/menu-footer.js, ui/title-frame.js) as Roblox GUI objects.
-- Every function takes the game's design units (the UW x UH space: 640 x 360 at 1280 x 720) and draws them x2, like the game at UIS 2.
-- K.root() gives a frame that is always 1280 px x (720 px) tall, scaled to the screen height, so the game's coordinates can be used as they are.
local K = {}
local AS = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local Z = 2
K.Z = Z

-- fonts: Pixelify Sans (titles, buttons) -> Press Start 2P, the only pixel font of Roblox with real lower case; Inter (body) is in the Roblox library
K.PIX = Font.new("rbxasset://fonts/families/PressStart2P.json")
local INTER = "rbxassetid://12187365364"
K.BODY = Font.new(INTER, Enum.FontWeight.Medium)
K.BODYS = Font.new(INTER, Enum.FontWeight.SemiBold)
K.BODYB = Font.new(INTER, Enum.FontWeight.Bold)
-- Pixelify Sans is about 0.58 em wide per letter, Press Start 2P 1 em: the pixel size is scaled so the words keep the game's widths
local PXK = 2.1 -- (readability: bigger than the width match; a label too wide for its box still shrinks to fit)

local function hex(s) return Color3.fromHex(s) end
K.hex = hex
K.KC = { bg = hex("090a0f"), gold = hex("f0cd73"), goldD = hex("b8954c"), txt = hex("ece6d8"), dim = hex("948e80"), sec = hex("b9a676") }
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)

local function new(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
K.new = new
local function U2(x, y) return UDim2.fromOffset(math.round(x * Z), math.round(y * Z)) end
K.U2 = U2

-- a plain rectangle (design units, a = opacity)
local function R(p, x, y, w, h, col, a, zi)
	return new("Frame", { Position = U2(x, y), Size = U2(math.max(0, w), math.max(0, h)), BackgroundColor3 = col, BackgroundTransparency = 1 - (a or 1),
		BorderSizePixel = 0, ZIndex = zi or 1 }, p)
end
K.R = R
local function vgrad(o, c0, c1, a0, a1)
	return new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c0, c1),
		Transparency = (a0 and NumberSequence.new(1 - a0, 1 - (a1 or a0))) or nil }, o)
end
K.vgrad = vgrad
local function box(p, x, y, w, h)
	return new("Frame", { Position = U2(x, y), Size = U2(w, h), BackgroundTransparency = 1, BorderSizePixel = 0 }, p)
end
K.box = box

-- the root: 1280 px x 720 px tall design space, scaled to the screen height (game: UIS 2 at 1280 x 720)
function K.root(gui, cls)
	local f = new(cls or "Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Name = "UIRoot" }, gui)
	local sc = new("UIScale", {}, f)
	local function fit()
		local a = gui.AbsoluteSize
		if a.Y < 1 then return end
		-- the settings' Interface size (Small 0.8, Normal 1, Large 1.25, Huge 1.6)
		local lp0 = game:GetService("Players").LocalPlayer
		local s = a.Y / 720 * math.clamp((lp0 and lp0:GetAttribute("P_ui")) or 1, 0.8, 1.6)
		sc.Scale = s
		f.Size = UDim2.fromOffset(a.X / s, 720)
		f:SetAttribute("UW", math.floor(a.X / s / Z))
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	do local lp0 = game:GetService("Players").LocalPlayer if lp0 then lp0:GetAttributeChangedSignal("P_ui"):Connect(fit) end end
	fit()
	return f
end
function K.UW(root) return root:GetAttribute("UW") or 640 end

-- stair-cut shape (drawing.js bev / menu-kit.js stair): 5 rects that do not overlap, so translucent fills stay even; vertical gradient c0 -> c1
function K.stair(p, x, y, w, h, s, c0, c1, a0, a1)
	c1 = c1 or c0
	a1 = a1 or a0
	local t = 2 * s
	local f = box(p, x, y, w, h)
	local function lerp(k) return c0:Lerp(c1, k) end
	local function la(k) return (a0 or 1) + ((a1 or 1) - (a0 or 1)) * k end
	R(f, t, 0, w - 2 * t, s, lerp(0), la(0))
	R(f, s, s, w - 2 * s, s, lerp(s / h), la(s / h))
	local m = R(f, 0, t, w, h - 2 * t, WHITE, 1)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(lerp(t / h), lerp(1 - t / h)), Transparency = NumberSequence.new(1 - la(t / h), 1 - la(1 - t / h)) }, m)
	R(f, s, h - t, w - 2 * s, s, lerp(1 - s / h), la(1 - s / h))
	R(f, t, h - s, w - 2 * t, s, lerp(1), la(1))
	return f
end
-- stair-cut 1 px outline (the gold rims)
function K.stairLine(p, x, y, w, h, s, col, a)
	local f = box(p, x, y, w, h)
	local t, l = 2 * s, 1 -- one design pixel = 2 screen pixels, like the game's 1 px line at UIS 2
	R(f, t, 0, w - 2 * t, l, col, a)
	R(f, t, h - l, w - 2 * t, l, col, a)
	R(f, 0, t, l, h - 2 * t, col, a)
	R(f, w - l, t, l, h - 2 * t, col, a)
	for _, c in ipairs({ { s, s, 1, 1 }, { w - t, s, -1, 1 }, { s, h - t, 1, -1 }, { w - t, h - t, -1, -1 } }) do
		-- one step of the stair at each corner: a short level and a short riser
		R(f, c[1], c[4] > 0 and c[2] or c[2] + s - l, s, l, col, a)
		R(f, c[3] > 0 and c[1] or c[1] + s - l, c[2], l, s, col, a)
	end
	return f
end

-- small diamond (msDia)
function K.dia(p, cx, cy, r, col)
	local d = R(p, cx - r * 0.7071, cy - r * 0.7071, r * 1.4142, r * 1.4142, col, 1)
	d.Rotation = 45
	return d
end

-- ===== text =====
-- pixel font text (menu-kit.js pxText): S = the game's pixel size, al = "left" | "center" | "right", max = width it must fit (shrinks), sh = hard shadow colour or false
function K.px(p, t, x, y, S, col, o)
	o = o or {}
	local al = o.al or "left"
	local w = o.max or 400
	local x0 = al == "center" and x - w / 2 or al == "right" and x - w or x
	local h = S * 1.6
	local function lab(dx, dy, c)
		local l = new("TextLabel", { Position = U2(x0 + dx, y - h / 2 + dy), Size = U2(w, h), BackgroundTransparency = 1, Text = t, FontFace = K.PIX, TextColor3 = c,
			TextScaled = true, TextXAlignment = Enum.TextXAlignment[al == "center" and "Center" or al == "right" and "Right" or "Left"],
			TextYAlignment = Enum.TextYAlignment.Center }, p)
		new("UITextSizeConstraint", { MaxTextSize = math.max(8, math.round(S * PXK * Z * 0.5)), MinTextSize = 7 }, l)
		return l
	end
	local sh
	if o.sh ~= false then sh = lab(math.max(0.5, S * 0.07), math.max(0.5, S * 0.09), o.sh or hex("040308")) sh.TextTransparency = o.sh and 0 or 0.2 end
	local l = lab(0, 0, col)
	if sh then l:GetPropertyChangedSignal("Text"):Connect(function() sh.Text = l.Text end) end
	return l, sh
end
-- body text (T_ with fontOf): sc = the game's size factor, top-left at (x, y)
function K.fontPx(sc)
	local px = 9 * sc * 1.25
	if px >= 16 then return math.round(px * 0.8) * Z, K.BODYB end
	return math.round(px * 0.88) * Z, K.BODY
end
function K.T(p, t, x, y, sc, col, o)
	o = o or {}
	local ts, f = K.fontPx(sc)
	local al = o.al or "left"
	local w = o.w or 600
	local x0 = al == "center" and x - w / 2 or al == "right" and x - w or x
	local l = new("TextLabel", { Position = U2(x0, y - 1), Size = U2(w, 9 * sc + 3), BackgroundTransparency = 1, Text = t, FontFace = o.font or f, TextSize = ts, TextColor3 = col or WHITE,
		TextXAlignment = Enum.TextXAlignment[al == "center" and "Center" or al == "right" and "Right" or "Left"], TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = o.trunc and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None, RichText = o.rich or false }, p)
	if o.fit then l.TextScaled = true new("UITextSizeConstraint", { MaxTextSize = ts, MinTextSize = math.floor(ts * 0.6) }, l) end
	return l
end

-- big gold title (goldTitle): yellow at the top to orange at the bottom, hard dark shadow
function K.goldTitle(p, t, x, y, S, al, max)
	al = al or "left"
	local w = max or 520
	local x0 = al == "center" and x - w / 2 or x
	local d = math.max(1, math.round(S * 0.09))
	local function lab(dx, c)
		local l = new("TextLabel", { Position = U2(x0 + dx, y + dx), Size = U2(w, S * 1.15), BackgroundTransparency = 1, Text = t, FontFace = K.PIX, TextColor3 = c, TextScaled = true,
			TextXAlignment = al == "center" and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left }, p)
		new("UITextSizeConstraint", { MaxTextSize = math.round(S * PXK * Z * 0.5) }, l)
		return l
	end
	local sh = lab(d, hex("1a0d05"))
	local l = lab(0, WHITE)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("fff0a0")), ColorSequenceKeypoint.new(0.45, hex("ffc93c")), ColorSequenceKeypoint.new(1, hex("f07a1c")) }) }, l)
	l:GetPropertyChangedSignal("Text"):Connect(function() sh.Text = l.Text end)
	return l
end

-- ===== icons =====
local ICONS
function K.icon(p, name, x, y, s)
	ICONS = ICONS or require(RS:WaitForChild("NaranxiaIcons"))
	return ICONS.label(p, name, U2(x, y), U2(s, s))
end

-- 7x7 glyphs of the title (title-frame.js GLY)
local GLY = {
	crown = { "X..X..X", "X..X..X", "XX.X.XX", "XXXXXXX", "XXXXXXX", ".......", "XXXXXXX" },
	skull = { ".XXXXX.", "XXXXXXX", "X..X..X", "X..X..X", "XXXXXXX", ".XXXXX.", ".X.X.X." },
	glass = { "XXXXXXX", ".X...X.", "..X.X..", "...X...", "..X.X..", ".X...X.", "XXXXXXX" },
	bulb = { "..XXX..", ".X...X.", ".X.X.X.", ".X.X.X.", "..XXX..", "..XXX..", "...X..." },
}
function K.glyph(p, name, x, y, u, col)
	local P = GLY[name]
	local f = box(p, x, y, 7 * u, 7 * u)
	for j = 1, 7 do
		local row, i = P[j], 1
		while i <= 7 do
			if row:sub(i, i) == "X" then
				local i2 = i
				while i2 < 7 and row:sub(i2 + 1, i2 + 1) == "X" do i2 += 1 end
				R(f, (i - 1) * u, (j - 1) * u, (i2 - i + 1) * u, u, col)
				i = i2 + 1
			else
				i += 1
			end
		end
	end
	return f
end

-- ===== images drawn into an EditableImage (logo, flags) =====
local function img(w, h)
	local ok, e = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(w, h) }) end)
	if ok then return e end
	return nil
end
-- rgba buffer helpers with "source-over" blending
local function canvas(w, h)
	local c = { w = w, h = h, b = buffer.create(w * h * 4) }
	function c.fill(x, y, ww, hh, r, g, b, a)
		x, y = math.floor(x + 0.5), math.floor(y + 0.5)
		ww, hh = math.floor(ww + 0.5), math.floor(hh + 0.5)
		for yy = math.max(0, y), math.min(h - 1, y + hh - 1) do
			for xx = math.max(0, x), math.min(w - 1, x + ww - 1) do
				local o = (yy * w + xx) * 4
				local da = buffer.readu8(c.b, o + 3) / 255
				local oa = a + da * (1 - a)
				if oa > 0 then
					local function mix(k, v) buffer.writeu8(c.b, o + k, math.clamp(math.round((v * a + buffer.readu8(c.b, o + k) * da * (1 - a)) / oa), 0, 255)) end
					mix(0, r) mix(1, g) mix(2, b)
				end
				buffer.writeu8(c.b, o + 3, math.round(oa * 255))
			end
		end
	end
	return c
end
local function toImage(c)
	local e = img(c.w, c.h)
	if not e then return nil end
	e:WritePixelsBuffer(Vector2.zero, Vector2.new(c.w, c.h), c.b)
	return Content.fromObject(e)
end

-- the NARANXIA logo (title-frame.js logoCanvas): block letters 6 x 7 cells, gold to orange rows, keyline, drop shadow, relief edges
local LGF = {
	N = { "XX..XX", "XXX.XX", "XXX.XX", "XXXXXX", "XX.XXX", "XX.XXX", "XX..XX" },
	A = { ".XXXX.", "XX..XX", "XX..XX", "XXXXXX", "XX..XX", "XX..XX", "XX..XX" },
	R = { "XXXXX.", "XX..XX", "XX..XX", "XXXXX.", "XX.XX.", "XX..XX", "XX..XX" },
	X = { "XX..XX", "XX..XX", ".XXXX.", "..XX..", ".XXXX.", "XX..XX", "XX..XX" },
	I = { "XXXXXX", "..XX..", "..XX..", "..XX..", "..XX..", "..XX..", "XXXXXX" },
}
local LGROW = { "fff3ac", "ffe27a", "ffd04e", "ffbb38", "fba42c", "f58c22", "ec741a" }
-- returns an ImageLabel placed like titleLogo(txt, cx, cy, maxW, maxH) and the logo width in design units
function K.logo(p, txt, cx, cy, maxW, maxH)
	local nc = #txt * 6 + (#txt - 1)
	local u = math.max(0.5, math.floor(math.min(maxW / (nc + 1), maxH / 7.9) * Z) / Z)
	local px = math.round(u * Z)
	local sh, ol = math.max(1, math.round(px * 0.55)), math.max(1, math.round(px * 0.22))
	local pad = ol
	local W, H = nc * px + pad * 2 + sh, 7 * px + pad * 2 + sh
	local function at(i, j)
		if j < 0 or j > 6 or i < 0 then return false end
		local li, ci = i // 7, i % 7
		if ci == 6 or li >= #txt then return false end
		local P = LGF[txt:sub(li + 1, li + 1)]
		return P ~= nil and P[j + 1]:sub(ci + 1, ci + 1) == "X"
	end
	local c = canvas(W, H)
	local cells = {}
	for j = 0, 6 do for i = 0, nc - 1 do if at(i, j) then table.insert(cells, { i, j }) end end end
	for _, q in ipairs(cells) do c.fill(pad + q[1] * px + sh - ol, pad + q[2] * px + sh - ol, px + ol * 2, px + ol * 2, 8, 4, 2, 0.78) end
	for _, q in ipairs(cells) do c.fill(pad + q[1] * px - ol, pad + q[2] * px - ol, px + ol * 2, px + ol * 2, 0x2a, 0x16, 0x06, 1) end
	local e = math.max(1, math.round(px * 0.2))
	for _, q in ipairs(cells) do
		local i, j = q[1], q[2]
		local x, y = pad + i * px, pad + j * px
		local col = hex(LGROW[j + 1])
		c.fill(x, y, px, px, math.round(col.R * 255), math.round(col.G * 255), math.round(col.B * 255), 1)
		if not at(i, j - 1) then c.fill(x, y, px, e, 255, 255, 255, 0.6) end
		if not at(i - 1, j) then c.fill(x, y, e, px, 255, 255, 255, 0.28) end
		if not at(i, j + 1) then c.fill(x, y + px - e, px, e, 130, 48, 0, 0.6) end
		if not at(i + 1, j) then c.fill(x + px - e, y, e, px, 130, 48, 0, 0.34) end
		if px >= 6 then c.fill(x + px - 1, y, 1, px, 120, 56, 0, 0.13) c.fill(x, y + px - 1, px, 1, 120, 56, 0, 0.13) end
	end
	local lw, lh = nc * px / Z, 7 * px / Z
	local il = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H), ResampleMode = Enum.ResamplerMode.Pixelated,
		Position = UDim2.fromOffset(math.round((cx - lw / 2) * Z) - pad, math.round((cy - lh / 2) * Z) - pad) }, p)
	task.spawn(function() local ct = toImage(c) if ct then il.ImageContent = ct end end)
	return il, lw
end

-- language flags (i18n/language.js drawFlag), w x h design units
local FLAGS = {
	fr = { { "0055a4", 0, 0, 1 / 3, 1 }, { "ffffff", 1 / 3, 0, 1 / 3, 1 }, { "ef4135", 2 / 3, 0, 1 / 3, 1 } },
	it = { { "009246", 0, 0, 1 / 3, 1 }, { "ffffff", 1 / 3, 0, 1 / 3, 1 }, { "ce2b37", 2 / 3, 0, 1 / 3, 1 } },
	de = { { "000000", 0, 0, 1, 1 / 3 }, { "dd0000", 0, 1 / 3, 1, 1 / 3 }, { "ffce00", 0, 2 / 3, 1, 1 / 3 } },
	es = { { "aa151b", 0, 0, 1, 1 }, { "f1bf00", 0, 0.25, 1, 0.5 } },
	pt = { { "046a38", 0, 0, 0.4, 1 }, { "da291c", 0.4, 0, 0.6, 1 } },
	nl = { { "ae1c28", 0, 0, 1, 1 / 3 }, { "ffffff", 0, 1 / 3, 1, 1 / 3 }, { "21468b", 0, 2 / 3, 1, 1 / 3 } },
	pl = { { "ffffff", 0, 0, 1, 0.5 }, { "dc143c", 0, 0.5, 1, 0.5 } },
	tr = { { "e30a17", 0, 0, 1, 1 } },
}
function K.flag(p, code, x, y, w, h)
	local W, H = math.round(w * Z), math.round(h * Z)
	local c = canvas(W, H)
	local function rgb(s) local q = hex(s) return math.round(q.R * 255), math.round(q.G * 255), math.round(q.B * 255) end
	local function rect(s, a, b, cc, d) local r, g, bb = rgb(s) c.fill(a * W, b * H, cc * W, d * H, r, g, bb, 1) end
	if FLAGS[code] then
		for _, q in ipairs(FLAGS[code]) do rect(q[1], q[2], q[3], q[4], q[5]) end
		-- discs drawn in order: { centre x / w, radius / h, colour }
		local discs = code == "pt" and { { 0.4, 0.22, { 255, 224, 0 } } }
			or code == "tr" and { { 0.38, 0.3, { 255, 255, 255 } }, { 0.43, 0.24, { 0xe3, 0x0a, 0x17 } }, { 0.6, 0.1, { 255, 255, 255 } } } or {}
		for _, d in ipairs(discs) do
			for yy = 0, H - 1 do for xx = 0, W - 1 do
				if (xx + 0.5 - d[1] * W) ^ 2 + (yy + 0.5 - 0.5 * H) ^ 2 <= (H * d[2]) ^ 2 then c.fill(xx, yy, 1, 1, d[3][1], d[3][2], d[3][3], 1) end
			end end
		end
	else
		-- the Union flag: blue field, white and red diagonals, white and red cross
		rect("012169", 0, 0, 1, 1)
		local k = math.sqrt(1 + (H / W) ^ 2)
		for yy = 0, H - 1 do for xx = 0, W - 1 do
			-- distance to both diagonals: white band 0.2 h wide, red band 0.08 h wide
			local d1 = math.abs((yy + 0.5) - (xx + 0.5) * H / W) / k
			local d2 = math.abs((yy + 0.5) - (H - (xx + 0.5) * H / W)) / k
			local dm = math.min(d1, d2)
			if dm <= H * 0.1 then c.fill(xx, yy, 1, 1, 255, 255, 255, 1) end
			if dm <= H * 0.04 then c.fill(xx, yy, 1, 1, 0xc8, 0x10, 0x2e, 1) end
		end end
		rect("ffffff", 0.42, 0, 0.16, 1) rect("ffffff", 0, 0.36, 1, 0.28)
		rect("c8102e", 0.45, 0, 0.1, 1) rect("c8102e", 0, 0.4, 1, 0.2)
	end
	-- the dark hairline round the flag
	for xx = 0, W - 1 do c.fill(xx, 0, 1, 1, 0, 0, 0, 0.55) c.fill(xx, H - 1, 1, 1, 0, 0, 0, 0.55) end
	for yy = 1, H - 2 do c.fill(0, yy, 1, 1, 0, 0, 0, 0.55) c.fill(W - 1, yy, 1, 1, 0, 0, 0, 0.55) end
	local il = new("ImageLabel", { BackgroundTransparency = 1, Position = U2(x, y), Size = UDim2.fromOffset(W, H), ResampleMode = Enum.ResamplerMode.Pixelated }, p)
	task.spawn(function() local ct = toImage(c) if ct then il.ImageContent = ct end end)
	return il
end

-- ===== panels =====
-- ornate corners (menu-kit.js ORN9 big volutes, ORN5 notches): B = bright gold, G = gold
local ORN9 = { "BBBBBBBBB", "BGGGGGGGG", "BG.......", "BG.BBBBB.", "BG.BGGGG.", "BG.BG....", "BG.BG.BB.", "BG.BG.BG.", "BG......." }
local ORN5 = { "BBBBB", "BGGG.", "BG.B.", "BG...", "B...." }
local function orn(p, x, y, fx, fy, P)
	local n = #P
	for j = 1, n do
		local row, i = P[j], 1
		while i <= n do
			local ch = row:sub(i, i)
			if ch ~= "." then
				local i2 = i
				while i2 < n and row:sub(i2 + 1, i2 + 1) == ch do i2 += 1 end
				local x0 = fx and (n - i2) or (i - 1)
				local y0 = fy and (n - j) or (j - 1)
				R(p, x + x0, y + y0, i2 - i + 1, 1, ch == "B" and K.KC.gold or K.KC.goldD)
				i = i2 + 1
			else
				i += 1
			end
		end
	end
end
-- thin gold frame with ornate corners (kitFrame)
function K.kitFrame(p, x, y, w, h, big, alpha)
	x, y, w, h = math.round(x), math.round(y), math.round(w), math.round(h)
	local a = alpha or 0.7
	local f = box(p, 0, 0, 0, 0)
	R(f, x, y, w, 1, K.KC.goldD, a) R(f, x, y + h - 1, w, 1, K.KC.goldD, a)
	R(f, x, y, 1, h, K.KC.goldD, a) R(f, x + w - 1, y, 1, h, K.KC.goldD, a)
	local P = big and ORN9 or ORN5
	local n = #P
	orn(f, x - 1, y - 1, false, false, P)
	orn(f, x + w - n + 1, y - 1, true, false, P)
	orn(f, x - 1, y + h - n + 1, false, true, P)
	orn(f, x + w - n + 1, y + h - n + 1, true, true, P)
	return f
end
-- dark card inside a thin ornate frame (kitCard: season card, leaderboard)
function K.kitCard(p, x, y, w, h, a)
	local f = box(p, 0, 0, 0, 0)
	R(f, x + 1, y + 3, w, h, BLACK, 0.3)
	R(f, x, y, w, h, hex("090b12"), a or 0.86)
	K.kitFrame(f, x, y, w, h, false, 0.8)
	return f
end
-- double gold filet panel with a diamond top and bottom (drawing.js menuPanel: quest journal, big in-game panels)
function K.menuPanel(p, x, y, w, h)
	local s = math.max(0.5, math.min(2, w / 14, h / 14))
	local f = box(p, 0, 0, 0, 0)
	K.stair(f, x, y + 3, w, h, s, BLACK, BLACK, 0.3, 0.3)
	K.stair(f, x, y, w, h, s, Color3.fromRGB(22, 30, 46), Color3.fromRGB(9, 13, 21), 0.92, 0.94)
	K.stairLine(f, x, y, w, h, s, K.KC.goldD, 0.92)
	local i = math.min(5, math.floor(math.min(w, h) / 8))
	K.stairLine(f, x + i, y + i, w - 2 * i, h - 2 * i, s / 2, K.KC.goldD, 0.42)
	if w >= 140 then
		for _, yy in ipairs({ y, y + h - 1 }) do K.dia(f, x + w / 2, yy + 0.5, 3.6, K.KC.gold) K.dia(f, x + w / 2, yy + 0.5, 1.5, hex("0a0e16")) end
	end
	return f
end
-- the small PAN frame (drawing.js frame under 60 x 100: bevel, dark glass, gold hairline)
function K.panFrame(p, x, y, w, h)
	local s = math.max(0.5, math.min(2, w / 14, h / 14))
	local f = box(p, 0, 0, 0, 0)
	K.stair(f, x, y + (h > 40 and 4 or 2), w, h, s, BLACK, BLACK, h > 40 and 0.34 or 0.22)
	K.stair(f, x, y, w, h, s, Color3.fromRGB(20, 27, 40), Color3.fromRGB(10, 14, 22), 0.8, 0.8)
	K.stairLine(f, x, y, w, h, s, K.KC.goldD, 0.9)
	return f
end
-- the HUD's dark strip (drawing.js CHAT): top bar, quest panel
function K.chat(p, x, y, w, h)
	local f = R(p, x, y, w, h, Color3.fromRGB(12, 17, 26), 0.74)
	return f
end

-- ===== buttons =====
-- bevelled button (menu-kit.js bevelBtn). kind: go | gold | dark | red | off. o: sc, key (key chip), icon (icon name), flag (code), al ("left"), sub, dis
local BV = {
	go = { "63c93e", "3f9c28", "a6ee78", "1e5a14", "0a2208", "ffffff", "123a0c" },
	gold = { "f6c644", "d98e1e", "ffec9a", "7c4a0c", "2a1604", "2e1a04", "a89a6a" },
	dark = { "3b404d", "2a2e39", "5a6072", "15171d", "06070a", "ece6d8", "0a0b10" },
	red = { "c24a40", "8e2c2a", "ee8a76", "4a1212", "1e0606", "ffffff", "3a0c0c" },
	off = { "23262d", "1c1e24", "30333c", "101114", "06070a", "767a86", "0a0b10" },
}
function K.bevelBtn(p, x, y, w, h, label, kind, fn, o)
	o = o or {}
	x, y, w, h = math.round(x), math.round(y), math.round(w), math.round(h)
	local c = BV[o.dis and "off" or kind] or BV.dark
	local d = h >= 30 and 4 or h >= 18 and 3 or 2
	local s = h >= 30 and 2 or 1
	local bh = h - d
	local b = new("TextButton", { Position = U2(x - 1, y - 1), Size = U2(w + 2, h + 3), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, p)
	K.stair(b, 0, 2, w + 2, h + 2, s, BLACK, BLACK, 0.35)
	K.stair(b, 0, 0, w + 2, h + 2, s, hex(c[5]))
	K.stair(b, 1, 1, w, h, s, hex(c[4]))
	K.stair(b, 1, 1, w, bh, s, hex(c[1]), hex(c[2]))
	R(b, 1 + s * 2, 1 + s, w - s * 4, math.max(1, s), hex(c[3]))
	R(b, 1 + s * 2, 1 + bh - s - 1, w - s * 4, 1, BLACK, 0.16)
	local hv = K.stair(b, 1, 1, w, bh, s, WHITE, WHITE, 0.14)
	hv.Visible = false
	-- label
	local cy = 1 + bh / 2 + 0.5
	local S = math.max(8, math.min(22, bh * 0.5 * (o.sc or 1)))
	local kw = o.key and (math.max(14, #o.key * 5 + 8) + 5) or 0
	local iw = (o.icon or o.flag) and (bh * 0.62 * (o.icw or 1) + 5) or 0
	local room = w - 12 - kw - iw
	local l
	if o.sub then
		l = K.px(b, label, 1 + w / 2, cy - S * 0.28, S, hex(c[6]), { al = "center", max = room, sh = hex(c[7]) })
		K.px(b, o.sub, 1 + w / 2, cy + S * 0.62, math.max(7, S * 0.5), hex(c[6]), { al = "center", max = room, sh = false })
	elseif o.al == "left" or kw > 0 or iw > 0 then
		local lx = 1 + 7
		if o.icon then K.icon(b, o.icon, lx, 1 + (bh - bh * 0.62) / 2, bh * 0.62) lx += iw end
		if o.flag then K.flag(b, o.flag, lx, 1 + (bh - bh * 0.62) / 2 + 1, bh * 0.62 * 1.4, bh * 0.62 - 2) lx += iw end
		l = K.px(b, label, lx, cy, S, hex(c[6]), { max = room, sh = hex(c[7]) })
		if kw > 0 then K.keyChip(b, 1 + w - kw - 1, cy - 6.5, o.key) end
	else
		l = K.px(b, label, 1 + w / 2, cy, S, hex(c[6]), { al = "center", max = room, sh = hex(c[7]) })
	end
	b.MouseEnter:Connect(function() hv.Visible = true end)
	b.MouseLeave:Connect(function() hv.Visible = false end)
	if fn and not o.dis then b.MouseButton1Click:Connect(fn) end
	return b, l
end

-- key chip (menu-kit.js keyChip): small dark cap with a gold rim
function K.keyChip(p, x, y, t)
	local w, h = math.max(14, #t * 5 + 8), 13
	local f = box(p, x, y, w, h + 2)
	R(f, 0, 1.5, w, h, BLACK, 0.4)
	R(f, 0, 0, w, h, hex("12141b"))
	local a = 0.85
	R(f, 0, 0, w, 1, K.KC.goldD, a) R(f, 0, h - 1, w, 1, K.KC.goldD, a) R(f, 0, 0, 1, h, K.KC.goldD, a) R(f, w - 1, 0, 1, h, K.KC.goldD, a)
	K.px(f, t, w / 2, h / 2 + 0.5, 8, hex("f2e4c4"), { al = "center", max = w - 2, sh = false })
	return f, w
end
-- footer key cap (menu-footer.js cap): blue gradient, gold rim, rounded 2.5; "^v" = the up / down arrows
local CAPH = 13
function K.cap(p, x, y, label)
	local w = label == "^v" and 15 or math.max(15, #label * 5 + 9)
	local f = box(p, x, y, w, CAPH + 2)
	local sh = R(f, 0, 1.5, w, CAPH, BLACK, 0.35)
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, sh)
	local b = R(f, 0, 0, w, CAPH, WHITE)
	vgrad(b, hex("46526e"), hex("262e44"))
	new("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
	new("UIStroke", { Color = hex("c9a24f"), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	if label == "^v" then
		local up = new("TextLabel", { Position = U2(0, 0), Size = U2(w, CAPH), BackgroundTransparency = 1, Text = "▲\n▼", TextColor3 = hex("f2e4c4"), FontFace = K.BODYB, TextSize = 9, LineHeight = 0.8 }, f)
		local _ = up
	else
		K.px(f, label, w / 2, CAPH / 2 + 0.5, 8, hex("f2e4c4"), { al = "center", max = w, sh = false })
	end
	return f, w
end
-- the key-hint footer (menuFooter): items = { { key, text }, ... }; o.cy, o.cx, o.band (false = no dark band)
function K.footer(p, UW, UH, items, o)
	o = o or {}
	local h = UH >= 210 and 20 or 0
	local cy = o.cy or (UH - h / 2 - 1)
	local f = box(p, 0, 0, 0, 0)
	if o.band ~= false and h > 0 then
		local band = R(f, 0, UH - h, UW, h, WHITE)
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("04060c")), Transparency = NumberSequence.new(0.45, 0.15) }, band)
		band.BackgroundColor3 = hex("04060c")
		R(f, 0, UH - h, UW, 1, K.KC.goldD, 0.5)
	end
	local sc, gap = 0.85, 12
	local ts = K.fontPx(sc)
	local ws = {}
	local tot = 0
	for i, it in ipairs(items) do
		local cw = it[1] == "^v" and 15 or math.max(15, #it[1] * 5 + 9)
		local tw = game:GetService("TextService"):GetTextSize(it[2], ts, Enum.Font.Gotham, Vector2.new(1000, 100)).X / Z
		ws[i] = { cw, tw }
		tot += cw + 5 + tw + (i > 1 and gap or 0)
	end
	local x = math.round((o.cx or UW / 2) - tot / 2)
	for i, it in ipairs(items) do
		K.cap(f, x, cy - CAPH / 2, it[1])
		K.T(f, it[2], x + ws[i][1] + 5, cy - 4.5, sc, hex("eef2fa"))
		x += ws[i][1] + 5 + ws[i][2] + gap
	end
	return f
end
-- NEW pill (menu-kit.js newPill): yellow tag, glow; right = x is the right edge
function K.newPill(p, x, cy, right, text)
	local t = text or "NEW"
	local w = #t * 4.5 + 7
	if right then x -= w end
	local f = box(p, 0, 0, 0, 0)
	local glow = R(f, x - 2, cy - 7, w + 4, 14, hex("ffc63c"), 0.28)
	R(f, x - 0.5, cy - 5.5, w + 1, 11, hex("0b0810"))
	local body = R(f, x, cy - 5, w, 10, hex("ffd45c"))
	K.px(f, t, x + w / 2, cy + 0.5, 7, hex("3a2400"), { al = "center", max = w, sh = false })
	-- the slow pulse of the game (pulse(): 0.5 + 0.5 sin(4.2 t))
	task.spawn(function()
		while f.Parent do
			local q = 0.5 + 0.5 * math.sin(os.clock() * 4.2)
			glow.BackgroundTransparency = 1 - 0.28 * q
			body.BackgroundColor3 = q > 0.5 and hex("ffd45c") or hex("f2b830")
			task.wait(0.05)
		end
	end)
	return f, w
end

-- night-blue plate with a gold rim (drawing.js menuPlate): every pill of the menus, the picker and the HUD. kind: rest | ok | bad | off
local MPLATE = { rest = { "27385a", "18233b" }, hv = { "37507c", "233657" }, ok = { "1b5a66", "10404a" }, okh = { "25808e", "165662" }, bad = { "5c2231", "3a1521" }, off = { "161b25", "10141b" },
	tabon = { "2e466e", "182238" }, taboff = { "10161f", "0c101a" } }
local MRIM = { rest = { "c9a24f", 0.88 }, hv = { "f0cd73", 1 }, ok = { "79dede", 1 }, okh = { "a8f6f6", 1 }, bad = { "e0707a", 1 }, off = { "b8954c", 0.32 },
	tabon = { "f0cd73", 1 }, taboff = { "b8954c", 0.75 } }
function K.plate(p, x, y, w, h, label, kind, fn, o)
	o = o or {}
	kind = o.dis and "off" or kind or "rest"
	x, y, w, h = math.round(x), math.round(y), math.round(w), math.round(h)
	local s = math.max(0.5, math.min(1.5, h / 12, w / 12))
	local b = new("TextButton", { Position = U2(x, y), Size = U2(w, h + 2), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, p)
	K.stair(b, 0, h > 16 and 2 or 1, w, h, s, BLACK, BLACK, 0.28)
	-- every look of this plate is built once and shown by Visible (no rebuild on hover)
	local looks = {}
	local function look(k)
		if looks[k] then return looks[k] end
		local c, r = MPLATE[k], MRIM[k]
		local g = box(b, 0, 0, w, h)
		K.stair(g, 0, 0, w, h, s, hex(c[1]), hex(c[2]), k == "off" and 0.85 or 1, k == "off" and 0.85 or 1)
		if k ~= "off" then R(g, s * 2, 1, math.max(0, w - s * 4), 1, WHITE, 0.08) end
		K.stairLine(g, 0, 0, w, h, s, hex(r[1]), r[2])
		if (k == "hv") and h >= 16 and w >= 110 then
			K.dia(g, h * 0.55, h / 2, 2.2, K.KC.gold)
			K.dia(g, w - h * 0.55, h / 2, 2.2, K.KC.gold)
		end
		looks[k] = g
		return g
	end
	local function paint(k)
		look(k)
		for n, g in pairs(looks) do g.Visible = (n == k) end
	end
	paint(kind)
	-- label: pixel font for plates of 18 and more (menuLabel), body font for the small ones
	local lab = new("Frame", { Size = U2(w, h), BackgroundTransparency = 1, ZIndex = 3 }, b)
	local ic = o.icon
	local iw = ic and (h * 0.62 + 4) or 0
	local lk = o.dis and o.lock ~= false and h >= 14
	local l
	local col = o.dis and hex("8d96a8") or hex("eef2fa")
	if h >= 18 or o.pix then
		local S = math.round(math.min(15, math.max(8, h * 0.5 * (o.sc or 1))))
		l = K.px(lab, label, w / 2 + (iw + (lk and h * 0.5 or 0)) / 2, h / 2 + 0.4, S, col, { al = "center", max = w - iw - 12, sh = hex("000000") })
	else
		local sc = o.sc or 1
		l = K.T(lab, label, w / 2 + (iw + (lk and h * 0.5 or 0)) / 2, (h - 9 * sc) / 2 + 0.5 * sc, sc, col, { al = "center", w = w - iw - 8, fit = true })
	end
	-- icon (and padlock) left of the label, centred together like the game
	if ic or lk then
		-- placed from the label's advance first, then again once the text is measured
		local grp = box(lab, 0, 0, 0, 0)
		local function lay(tb)
			grp:ClearAllChildren()
			local cx = (w - tb - iw - (lk and h * 0.5 or 0)) / 2
			if lk then
				K.lock(grp, cx + h * 0.2, h / 2, h * 0.46, hex("9aa3b4"))
				cx += h * 0.5
			end
			if ic then K.icon(grp, ic, cx, h / 2 - h * 0.31, h * 0.62) end
		end
		lay(#label * ((h >= 18 or o.pix) and math.min(15, math.max(8, h * 0.5 * (o.sc or 1))) * 0.6 or 9 * (o.sc or 1) * 0.55))
		l:GetPropertyChangedSignal("TextBounds"):Connect(function() if l.TextBounds.X > 0 then lay(l.TextBounds.X / Z) end end)
	end
	local cur = kind
	b.MouseEnter:Connect(function()
		if cur == "off" then return end
		paint(cur == "ok" and "okh" or "hv")
		l.TextColor3 = hex("ffe08a")
	end)
	b.MouseLeave:Connect(function()
		if cur == "off" then return end
		paint(cur)
		l.TextColor3 = col
	end)
	if fn and not o.dis then b.MouseButton1Click:Connect(fn) end
	local api = {}
	function api.set(k) cur = k paint(k) end
	function api.text(t) l.Text = t end
	return b, l, api
end

-- padlock of disabled buttons (drawing.js drawLock, 12 design units): shackle arc over a block with a keyhole
function K.lock(p, cx, cy, sz, col)
	local u = sz / 12
	local f = box(p, cx - 6 * u, cy - 6 * u, 12 * u, 12 * u)
	local sk = new("Frame", { Position = U2(3.3 * u, 1.9 * u), Size = U2(5.4 * u, 6 * u), BackgroundTransparency = 1 }, f)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, sk)
	new("UIStroke", { Color = col, Thickness = math.max(1, 1.6 * u * Z) }, sk)
	R(f, 1.8 * u, 5.2 * u, 8.4 * u, 6 * u, col)
	R(f, 5.3 * u, 7 * u, 1.4 * u, 2.4 * u, Color3.fromRGB(10, 14, 22), 0.9)
	return f
end

-- tab on the top edge of a panel (drawing.js tabPlate): stair-cut upper corners, gold rim, the active one lit
function K.tabPlate(p, x, y, w, h, on)
	local f = box(p, x, y, w, h + 2)
	local s = 1.2
	local c0 = on and Color3.fromRGB(46, 70, 110) or Color3.fromRGB(16, 22, 34)
	local c1 = on and Color3.fromRGB(24, 34, 56) or Color3.fromRGB(12, 16, 26)
	K.stair(f, 0, 0, w, h + 2 * s * 2, s, c0, c1, on and 0.96 or 0.93, on and 0.97 or 0.95)
	local rim = on and K.KC.gold or K.KC.goldD
	local a = on and 1 or 0.75
	R(f, 2 * s, 0, w - 4 * s, 1, rim, a)
	R(f, 0, 2 * s, 1, h - 2 * s, rim, a)
	R(f, w - 1, 2 * s, 1, h - 2 * s, rim, a)
	R(f, s, s, s, 1, rim, a) R(f, w - 2 * s, s, s, 1, rim, a)
	R(f, s, s, 1, s, rim, a) R(f, w - s - 1, s, 1, s, rim, a)
	if not on then R(f, 0, h - 1, w, 1, rim, a) end
	return f
end

-- square close button (menu-kit.js closeBtn)
function K.closeBtn(p, x, y, s, fn)
	local b = new("TextButton", { Position = U2(x - 1, y - 1), Size = U2(s + 2, s + 3), BackgroundColor3 = hex("06070a"), BorderSizePixel = 0, Text = "", AutoButtonColor = false }, p)
	local body = R(b, 1, 1, s, s, hex("2a2d37"))
	local top = R(b, 1, 1, s, 1, hex("3a3e4b"))
	R(b, 1, 1 + s, s, 1, hex("14161c"))
	local q = math.round(s * 0.3)
	local len = (s - 2 * q) * 1.4142
	local cross = {}
	for _, r in ipairs({ 45, -45 }) do
		local c = R(b, 1 + s / 2 - len / 2, 1 + s / 2 - 1, len, 2, hex("d8d2c2"))
		c.Rotation = r
		table.insert(cross, c)
	end
	b.MouseEnter:Connect(function() body.BackgroundColor3 = hex("4a2a2a") top.BackgroundColor3 = hex("6a3a36") for _, c in ipairs(cross) do c.BackgroundColor3 = hex("ffd9b0") end end)
	b.MouseLeave:Connect(function() body.BackgroundColor3 = hex("2a2d37") top.BackgroundColor3 = hex("3a3e4b") for _, c in ipairs(cross) do c.BackgroundColor3 = hex("d8d2c2") end end)
	if fn then b.MouseButton1Click:Connect(fn) end
	return b
end

-- ===== rows =====
-- full-width anthracite row (menu-kit.js kitRow). o: label, value, vcol, fn, on, dis, danger, opts ({ {label, active, fn}, ... }), sc, icon
function K.kitRow(p, x, y, w, h, o)
	local b = new("TextButton", { Position = U2(x, y), Size = U2(w, h + 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, p)
	R(b, 0, 1, w, h, BLACK, 0.3)
	local body = R(b, 0, 0, w, h, WHITE)
	local gr = vgrad(body, hex("2b2e38"), hex("24272f"))
	local hi = R(b, 0, 0, w, 1, WHITE, 0.07)
	R(b, 0, h - 1, w, 1, BLACK, 0.4)
	local bar = R(b, 0, 0, 2, h, o.danger and hex("e0605a") or o.on and hex("ffd86b") or K.KC.gold)
	bar.Visible = o.on == true
	local txtc = o.dis and hex("7c7f8a") or o.danger and hex("ffb4a4") or K.KC.txt
	local rx = w - 8
	local chips = {}
	if o.opts then
		local ch = math.min(15, h - 5)
		local ts = K.fontPx(0.78)
		for i = #o.opts, 1, -1 do
			local q = o.opts[i]
			local tw = game:GetService("TextService"):GetTextSize(q[1], ts, Enum.Font.Gotham, Vector2.new(1000, 100)).X / Z
			local cw = math.max(26, math.ceil(tw) + 12)
			local bx = rx - cw
			local cb = new("TextButton", { Position = U2(bx, math.round(h / 2 - ch / 2)), Size = U2(cw, ch), BorderSizePixel = 0, Text = "", AutoButtonColor = false }, b)
			local t1 = R(cb, 0, 0, cw, 1, WHITE, 0.08)
			local t2 = R(cb, 0, ch - 1, cw, 1, BLACK, 0.5)
			local tl = K.T(cb, q[1], cw / 2, (ch - 9 * 0.78) / 2 + 0.5, 0.78, WHITE, { al = "center", w = cw })
			local function paint(act, hv)
				cb.BackgroundColor3 = act and hex("e9b93c") or hv and hex("454a59") or hex("191b22")
				t1.BackgroundColor3 = act and hex("fff0a8") or WHITE t1.BackgroundTransparency = act and 0 or 0.92
				t2.BackgroundColor3 = act and hex("8a5a10") or BLACK t2.BackgroundTransparency = act and 0 or 0.5
				tl.TextColor3 = act and hex("2a1804") or hv and hex("ffe9a8") or hex("c9c3b4")
			end
			local rec = { paint = paint, act = q[2] }
			chips[i] = rec
			paint(q[2], false)
			cb.MouseEnter:Connect(function() paint(rec.act, true) end)
			cb.MouseLeave:Connect(function() paint(rec.act, false) end)
			cb.MouseButton1Click:Connect(function() if q[3] then q[3](i) end end)
			rx = bx - 3
		end
	elseif o.value ~= nil and o.value ~= "" then
		local vl = K.T(b, tostring(o.value), rx, h / 2 - 9 * (o.vsc or 0.85) / 2, o.vsc or 0.85, o.vcol or K.KC.gold, { al = "right", w = w * 0.5 })
		chips.value = vl
		rx -= vl.TextBounds.X / Z + 8
	end
	local lx = 9
	if o.icon then
		local s2 = math.min(h - 4, 16)
		K.icon(b, o.icon, lx - 1, (h - s2) / 2, s2)
		lx += s2 + 5
	end
	local sc = o.sc or 0.9
	local lab = K.T(b, o.label or "", lx, h / 2 - 9 * sc / 2, sc, txtc, { w = math.max(20, rx - lx - 2), fit = true })
	if not o.dis then
		b.MouseEnter:Connect(function() if o.fn then gr.Color = ColorSequence.new(hex("3c404d"), hex("30343f")) hi.BackgroundTransparency = 0.87 bar.Visible = true lab.TextColor3 = o.danger and txtc or WHITE end end)
		b.MouseLeave:Connect(function() gr.Color = ColorSequence.new(hex("2b2e38"), hex("24272f")) hi.BackgroundTransparency = 0.93 bar.Visible = o.on == true lab.TextColor3 = txtc end)
		if o.fn then b.MouseButton1Click:Connect(o.fn) end
	end
	-- set the active chip: api.choose(i)
	local api = { label = lab, chips = chips }
	function api.choose(k) for i, c in pairs(chips) do if type(i) == "number" then c.act = (i == k) c.paint(c.act, false) end end end
	return b, api
end
-- discreet section heading with a fading rule (kitSection)
function K.section(p, x, y, w, label)
	local f = box(p, 0, 0, 0, 0)
	local l = K.px(f, string.upper(label), x + 1, y + 6, 8, K.KC.sec, { sh = false, max = w })
	-- the fading rule starts after the word (first from the font's advance, then from the measured text)
	local r = R(f, x + #label * 4.8 + 9, y + 6, math.max(0, w - #label * 4.8 - 8), 1, K.KC.goldD, 1)
	new("UIGradient", { Transparency = NumberSequence.new(0.6, 1) }, r)
	l:GetPropertyChangedSignal("TextBounds"):Connect(function()
		local lw = l.TextBounds.X / Z
		if lw > 0 then r.Position = U2(x + lw + 9, y + 6) r.Size = U2(math.max(0, w - lw - 8), 1) end
	end)
	return 14
end

-- ===== screen template (kitScreen): opaque night veil, faint checker, red glow at the bottom, big ornate frame, version line, gold title, close, tabs, rule
-- o: title, close (fn), fh (footer height), maxW (520), tabs ({ {label, fn}, ... }), tab (index), veil (Color3), veilA. Returns the content box and the frame.
function K.screen(p, UW, UH, o)
	local f = box(p, 0, 0, UW, UH)
	R(f, 0, 0, UW, UH, o.veil or K.KC.bg, o.veilA or 1)
	-- faint checker: 16 x 16 squares at 2.2 %
	local chk = new("Frame", { Size = U2(UW, UH), BackgroundTransparency = 1, ClipsDescendants = true }, f)
	for j = 0, math.ceil(UH / 16) do
		for i = j % 2, math.ceil(UW / 16), 2 do R(chk, i * 16, j * 16, 16, 16, WHITE, 0.022) end
	end
	local red = R(f, 0, UH * 0.5, UW, UH * 0.5, Color3.fromRGB(120, 20, 24))
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.64) }, red)
	local fh = o.fh or 0
	local nar = UW < 420
	local m = nar and 4 or 10
	local H = UH - fh
	local low = H < 300
	K.kitFrame(f, m, m, UW - 2 * m, H - 2 * m, not nar)
	local cw = math.min(UW - 2 * m - (nar and 12 or 28), o.maxW or 520)
	local cx0 = math.round((UW - cw) / 2)
	local bs = low and 15 or 18
	local y = m + (low and 5 or 9)
	K.px(f, (o.ver or "v109") .. "  ·  NARANXIA", cx0 + 1, y + 4, 8, K.KC.dim, { sh = false, max = cw })
	y += 9
	local TS = low and 17 or 24
	local tl = K.goldTitle(f, o.title or "", cx0, y, TS, "left", cw - bs - 10)
	if o.close then K.closeBtn(f, UW - m - (nar and 6 or 10) - bs, m + (nar and 6 or 10), bs, o.close) end
	y += TS + (low and 4 or 8)
	local tabs = {}
	if o.tabs then
		y += 3
		local th = low and 17 or 20
		local n = #o.tabs
		local tw1 = math.min(150, math.floor((cw - 4 * (n - 1)) / n))
		for i, t in ipairs(o.tabs) do
			local on = i == (o.tab or 1)
			tabs[i] = K.bevelBtn(f, cx0 + (i - 1) * (tw1 + 4), y - (on and 3 or 0), tw1, th + (on and 3 or 0), t[1], on and "go" or "dark", t[2], { sc = on and 0.95 or 0.9 })
		end
		y += th + (low and 5 or 8)
	end
	R(f, cx0, y - (o.tabs and (low and 3 or 5) or 3), cw, 1, K.KC.goldD, 0.32)
	y += o.tabs and 0 or 3
	return { x = cx0, y = y, w = cw, h = H - m - 8 - y }, f, tl, tabs
end

-- tip banner (title-frame.js tipBanner): dark strip, gold hairlines, gold ends, bulb glyph, the text fitted
function K.tipBanner(p, UW, y, m, text)
	local h = 16
	local sc = 0.82
	local ts = K.fontPx(sc)
	local tw = game:GetService("TextService"):GetTextSize(text, ts, Enum.Font.Gotham, Vector2.new(4000, 100)).X / Z
	local w = math.min(UW - 2 * m, math.ceil(tw) + 34)
	local x = math.round(UW / 2 - w / 2)
	local f = box(p, 0, 0, 0, 0)
	R(f, x + 1, y + 2, w, h, BLACK, 0.35)
	R(f, x, y, w, h, Color3.fromRGB(8, 10, 18), 0.82)
	R(f, x, y, w, 1, K.KC.goldD, 0.75) R(f, x, y + h - 1, w, 1, K.KC.goldD, 0.75)
	R(f, x, y, 2, h, K.KC.gold) R(f, x + w - 2, y, 2, h, K.KC.gold)
	K.glyph(f, "bulb", x + 9, y + 4.5, 1, hex("ffd86b"))
	local l = K.T(f, text, x + 23, y + (h - 9 * sc) / 2, sc, hex("e9e4d6"), { w = w - 30, fit = true, trunc = true })
	return f, l
end

-- ===== skins for the HUD scripts (unscaled pixel layouts): turn an existing button / frame into the game's look in place =====
-- a TextButton becomes a night-blue plate with a gold rim (menuPlate); its text moves to a label above the plate. kind: rest | ok | bad | off
function K.skinPlate(btn, kind)
	if btn:GetAttribute("Skinned") then return end
	btn:SetAttribute("Skinned", true)
	kind = kind or "rest"
	btn.AutoButtonColor = false
	btn.BackgroundTransparency = 1
	for _, c in ipairs(btn:GetChildren()) do if c:IsA("UIStroke") or c:IsA("UICorner") then c:Destroy() end end
	-- tabs (drawing.js tabPlate) are open at the bottom: their plate runs 4 px below the button
	local tab = kind == "tabon" or kind == "taboff"
	local pl = new("Frame", { Size = tab and UDim2.new(1, 0, 1, 4) or UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 0, Name = "Plate" }, btn)
	local gr = vgrad(pl, hex(MPLATE[kind][1]), hex(MPLATE[kind][2]))
	new("UICorner", { CornerRadius = UDim.new(0, 3) }, pl)
	local st = new("UIStroke", { Color = hex(MRIM[kind][1]), Transparency = 1 - MRIM[kind][2], Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pl)
	new("Frame", { Position = UDim2.new(0, 4, 0, 1), Size = UDim2.new(1, -8, 0, 2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, BorderSizePixel = 0, ZIndex = 0 }, pl)
	local lab
	if btn:IsA("TextButton") then
		local pix = btn.TextSize >= 18 or btn.Font == Enum.Font.Arcade
		lab = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = btn.Text, TextSize = btn.TextSize, TextScaled = btn.TextScaled, TextWrapped = btn.TextWrapped,
			FontFace = pix and K.PIX or K.BODY, TextColor3 = hex("eef2fa"), RichText = btn.RichText, ZIndex = 2, Name = "Label",
			TextStrokeColor3 = BLACK, TextStrokeTransparency = 0.6 }, btn)
		if pix then -- (readability) the pixel label fills the plate up to 1.1 x the asked size, smaller only when it would not fit
			lab.TextScaled = true
			new("UITextSizeConstraint", { MaxTextSize = math.max(11, math.round(btn.TextSize * 1.1)), MinTextSize = 8 }, lab)
			new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0) }, lab)
		end
		btn.TextTransparency = 1
		btn:GetPropertyChangedSignal("Text"):Connect(function() lab.Text = btn.Text end)
		lab.TextColor3 = btn.TextColor3
		btn:GetPropertyChangedSignal("TextColor3"):Connect(function() lab.TextColor3 = btn.TextColor3 end)
	end
	local cur = kind
	local function paint(k)
		gr.Color = ColorSequence.new(hex(MPLATE[k][1]), hex(MPLATE[k][2]))
		st.Color = hex(MRIM[k][1]) st.Transparency = 1 - MRIM[k][2]
	end
	btn.MouseEnter:Connect(function() if cur ~= "off" and cur ~= "tabon" then paint(cur == "ok" and "okh" or "hv") if lab then lab.TextColor3 = hex("ffe08a") end end end)
	btn.MouseLeave:Connect(function() paint(cur) if lab then lab.TextColor3 = btn.TextColor3 end end)
	btn:SetAttribute("PlateKind", kind)
	btn:GetAttributeChangedSignal("PlateKind"):Connect(function() cur = btn:GetAttribute("PlateKind") or "rest" paint(cur) end)
	return pl, lab
end
-- a Frame becomes the game's small PAN panel (dark glass, gold hairline) or the dark strip (chat = true)
function K.skinPanel(f, chat)
	for _, c in ipairs(f:GetChildren()) do if c:IsA("UIStroke") or c:IsA("UICorner") then c:Destroy() end end
	if chat then
		f.BackgroundColor3 = Color3.fromRGB(12, 17, 26)
		f.BackgroundTransparency = 0.26
		return
	end
	f.BackgroundColor3 = WHITE
	f.BackgroundTransparency = 0.2
	vgrad(f, Color3.fromRGB(20, 27, 40), Color3.fromRGB(10, 14, 22))
	new("UICorner", { CornerRadius = UDim.new(0, 3) }, f)
	new("UIStroke", { Color = K.KC.goldD, Transparency = 0.1, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
end
-- fonts of an existing tree: the old Roblox fonts become the game's two fonts (Arcade -> pixel font, the rest -> Inter at the same weight)
function K.skinFonts(root)
	local function one(o)
		if not (o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")) then return end
		if o.FontFace.Family == K.PIX.Family or o.FontFace.Family == INTER then return end
		if o.Font == Enum.Font.Arcade then
			o.FontFace = K.PIX
			if not o.TextScaled then o.TextSize = math.max(10, math.round(o.TextSize * 0.85)) end
		elseif o.Font ~= Enum.Font.Code and o.Font ~= Enum.Font.RobotoMono then
			local w = o.FontFace.Weight
			o.FontFace = Font.new(INTER, (w == Enum.FontWeight.Bold or w == Enum.FontWeight.Heavy or w == Enum.FontWeight.ExtraBold) and Enum.FontWeight.Bold or w == Enum.FontWeight.SemiBold and Enum.FontWeight.SemiBold or Enum.FontWeight.Medium, o.FontFace.Style)
		end
	end
	for _, o in ipairs(root:GetDescendants()) do one(o) end
	root.DescendantAdded:Connect(function(o) task.defer(one, o) end)
end

-- ===== revamp "Heroes of the bastion" (patches hd-revamp2-client): helpers of the lobby screens and of the battle HUD =====
-- a root for full screens: the design space is never under 530 x 360 units (1060 x 720 px before the scale), whatever the window's
-- shape and the Interface size. Attributes UW, UH (design units) and N (a count that changes with every new fit).
function K.fitRoot(gui)
	local f = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Name = "UIRoot" }, gui)
	local sc = new("UIScale", {}, f)
	local n = 0
	local function fit()
		local a = gui.AbsoluteSize
		if a.Y < 1 or a.X < 1 then return end
		local s = math.min(a.Y / 720, a.X / 1060)
		sc.Scale = s
		f.Size = UDim2.fromOffset(a.X / s, a.Y / s)
		local uw, uh = math.floor(a.X / s / Z), math.floor(a.Y / s / Z)
		if uw == f:GetAttribute("UW") and uh == f:GetAttribute("UH") then return end
		n = n + 1
		f:SetAttribute("UW", uw)
		f:SetAttribute("UH", uh)
		f:SetAttribute("N", n)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return f
end
-- body text on several lines (top left at x, y; cut with "..." past h). o: font, al
function K.para(p, t, x, y, w, h, sc, col, o)
	o = o or {}
	local ts, f = K.fontPx(sc)
	return new("TextLabel", { Position = U2(x, y), Size = U2(w, h), BackgroundTransparency = 1, Text = t, FontFace = o.font or f, TextSize = ts, TextColor3 = col or WHITE,
		TextWrapped = true, TextXAlignment = Enum.TextXAlignment[o.al == "center" and "Center" or "Left"], TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd, RichText = o.rich or false }, p)
end
-- a progress bar: dark groove, gold hairline, fill. Returns the fill and set(fraction)
function K.bar(p, x, y, w, h, frac, col)
	local g = R(p, x, y, w, h, hex("06080d"), 0.85)
	new("UIStroke", { Color = K.KC.goldD, Transparency = 0.45, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, g)
	local fl = new("Frame", { Size = UDim2.fromScale(math.clamp(frac or 0, 0, 1), 1), BackgroundColor3 = col or K.KC.gold, BorderSizePixel = 0 }, g)
	R(g, 0, 0, w, math.max(0.5, h * 0.25), WHITE, 0.12).ZIndex = 2
	return fl, function(v) fl.Size = UDim2.fromScale(math.clamp(v or 0, 0, 1), 1) end
end
-- a disc (centre cx, cy, radius r); rim = colour of its outline or nil
function K.disc(p, cx, cy, r, col, a, rim, rimA)
	local d = R(p, cx - r, cy - r, 2 * r, 2 * r, col or BLACK, a or 0)
	new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, d)
	if rim then new("UIStroke", { Color = rim, Transparency = 1 - (rimA or 1), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, d) end
	return d
end
-- a straight line between two points, th thick
function K.line(p, x1, y1, x2, y2, th, col, a)
	local dx, dy = x2 - x1, y2 - y1
	local len = math.sqrt(dx * dx + dy * dy)
	local l = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset((x1 + x2) / 2 * Z, (y1 + y2) / 2 * Z), Size = UDim2.fromOffset(len * Z, th * Z),
		BackgroundColor3 = col, BackgroundTransparency = 1 - (a or 1), BorderSizePixel = 0, Rotation = math.deg(math.atan2(dy, dx)) }, p)
	return l
end
-- a card that can be clicked (class, item, reward): o.on (chosen), o.dim (locked), o.fn. Children are laid in its own design units.
function K.card(p, x, y, w, h, o)
	o = o or {}
	x, y, w, h = math.round(x), math.round(y), math.round(w), math.round(h)
	local b = new("TextButton", { Position = U2(x, y), Size = U2(w, h + 2), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, p)
	K.stair(b, 0, 2, w, h, 1, BLACK, BLACK, 0.3)
	local c0 = o.on and hex("2e466e") or o.dim and hex("14171f") or hex("1c2434")
	local c1 = o.on and hex("182238") or o.dim and hex("0e1017") or hex("121826")
	K.stair(b, 0, 0, w, h, 1, c0, c1, 0.97, 0.97)
	K.stairLine(b, 0, 0, w, h, 1, o.on and K.KC.gold or K.KC.goldD, o.on and 1 or (o.dim and 0.35 or 0.7))
	if o.fn then
		local hv = K.stair(b, 0, 0, w, h, 1, WHITE, WHITE, 0.07)
		hv.Visible = false
		b.MouseEnter:Connect(function() hv.Visible = true end)
		b.MouseLeave:Connect(function() hv.Visible = false end)
		b.MouseButton1Click:Connect(o.fn)
	end
	return b
end

-- ===== hd-quality4 =====
-- Where the pieces of the heroes' HUD sit, in pixels of a ScreenGui that keeps the top inset (w, h = its AbsoluteSize: at 1280 x 720
-- that is 1280 x 662, the 58 px of the Roblox bar are not part of it). Every HUD script asks here, so two pieces never share a spot.
-- Bottom, upwards: xp line, life bar, ability names, ability discs (they scale like K.fitRoot), the toast, the hint.
-- Top, downwards: the bar (48), the boss bar, the arrow (lower while a boss bar shows), the banner and its second line.
function K.hudLayout(w, h, boss)
	local s = math.min(h / 720, w / 1060)
	local L = { scale = s }
	L.lifeY = h - 52 -- the life bar, 26 tall (NaranxiaHero)
	L.abilityBottom = h - 58 -- the names under the ability discs end here
	L.abilityTop = L.abilityBottom - math.ceil(114 * s) -- discs of 40 and names of 16 design units (and one of rounding), drawn x2
	L.toastY = L.abilityTop - 34 -- the toast, 26 tall
	L.hintBottom = L.toastY - 6 -- a hint bubble ends here in the battle
	L.bossY = 54 -- the boss bar, 36 tall
	L.arrowY = boss and 96 or 58 -- the arrow and its words, 70 tall
	L.bannerY = 172 -- the banner, 66 tall; its second line 72 lower
	L.lobbyHintY = 64 -- in the lobby the hint and the toast sit at the top: the card and PLAY own the bottom
	L.lobbyToastY = 124
	return L
end
-- a panel that opens: it rises 6 design units into place in a tenth of a second (not with Reduce motion)
function K.slideIn(f)
	local lp0 = game:GetService("Players").LocalPlayer
	if lp0 and lp0:GetAttribute("P_rm") == true then return end
	pcall(function()
		local to = f.Position
		f.Position = to + UDim2.fromOffset(0, 6 * Z)
		game:GetService("TweenService"):Create(f, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = to }):Play()
	end)
end
-- the game's sound of that name (NaranxiaSound keeps the player: _G.NxSnd); nothing when it is not there yet
function K.snd(name)
	local f = _G.NxSnd
	if type(f) == "function" then pcall(f, name) end
end

return K
