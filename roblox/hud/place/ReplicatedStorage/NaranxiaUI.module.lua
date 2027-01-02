-- NaranxiaUI: the game's canvas UI kit (ui/drawing.js menuSkin, ui/menu-kit.js, ui/menu-footer.js, ui/title-frame.js) as Roblox GUI objects.
-- Every function takes the game's design units (the UW x UH space: 640 x 360 at 1280 x 720) and draws them x2, like the game at UIS 2.
-- K.root() gives a frame that is always 1280 px x (720 px) tall, scaled to the screen height, so the game's coordinates can be used as they are.
local K = {}
local AS = game:GetService("AssetService")
local RS = game:GetService("ReplicatedStorage")
local Z = 2
K.Z = Z

local INTER=Font.fromEnum(Enum.Font.BuilderSans).Family
K.BODY=Font.fromEnum(Enum.Font.BuilderSans)
K.BODYS=Font.fromEnum(Enum.Font.BuilderSansMedium)
K.BODYB=Font.fromEnum(Enum.Font.BuilderSansBold)
K.PIX=K.BODYB -- compatibility for existing menu callers

local function hex(s) return Color3.fromHex(s) end
K.hex = hex
-- The names stay, the metal is gone: "gold" is the bright accent of the Roblox menu (white), "goldD" its hairline.
K.KC={bg=hex("121215"),gold=hex("F7F7F8"),goldD=hex("4A4C55"),txt=hex("F7F7F8"),dim=hex("BABBC1"),sec=hex("BABBC1"),main=hex("335FFF")}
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
    local input=game:GetService("UserInputService")
    local menus=gui:GetAttribute("FullMenu") and require(RS.RP.RPMenuLayout)
    local function fit()
		local a = gui.AbsoluteSize
		if a.X < 1 or a.Y < 1 then return end
		-- the settings' Interface size (Small 0.8, Normal 1, Large 1.25, Huge 1.6)
		local lp0 = game:GetService("Players").LocalPlayer
		local s = a.Y / 720 * math.clamp((lp0 and lp0:GetAttribute("P_ui")) or 1, 0.8, 1.6)
		if gui:GetAttribute("CreatorLayout") and a.X>0 then s=math.min(s,a.X/(520*Z),a.Y/(360*Z)) end
        if menus then
            local unit,w,h,mobile=menus.measure(a.X,a.Y,input.PreferredInput==Enum.PreferredInput.Touch,
                lp0 and lp0:GetAttribute("P_ui"))
            sc.Scale=unit/Z
            f.Size=U2(w,h)
            f:SetAttribute("CompactMenu",mobile)
            f:SetAttribute("MenuHeight",h)
            f:SetAttribute("UW",w)
            return
        end
		sc.Scale = s
		f.Size = UDim2.fromOffset(a.X / s, 720)
		f:SetAttribute("UW", math.floor(a.X / s / Z))
	end
    local resized=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    local device=menus and input:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
    local player=game:GetService("Players").LocalPlayer
    local zoom=player and player:GetAttributeChangedSignal("P_ui"):Connect(fit)
    f.Destroying:Once(function()
        resized:Disconnect()
        if device then device:Disconnect() end
        if zoom then zoom:Disconnect() end
    end)
	fit()
	return f
end
function K.UW(root) return root:GetAttribute("UW") or 640 end

local function round(f,r)
 new("UICorner",{CornerRadius=UDim.new(0,r*Z)},f)
 return f
end
local function outline(f,c,a)
 return new("UIStroke",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Thickness=1,Color=c,Transparency=1-(a or 1)},f)
end
function K.stair(p,x,y,w,h,s,c0,c1,a0,a1)
 local f=round(R(p,x,y,w,h,c0,a0),math.clamp(s*3,2,7))
 if (c1 and c1~=c0) or (a1 and a1~=a0) then
  f.BackgroundColor3=WHITE f.BackgroundTransparency=0
  vgrad(f,c0,c1 or c0,a0 or 1,a1 or a0 or 1)
 end
 return f
end
function K.stairLine(p,x,y,w,h,s,col,a)
 local f=round(box(p,x,y,w,h),math.clamp(s*3,2,7))
 outline(f,col,a)
 return f
end

-- small diamond (msDia)
function K.dia(p, cx, cy, r, col)
	local d = R(p, cx - r * 0.7071, cy - r * 0.7071, r * 1.4142, r * 1.4142, col, 1)
	d.Rotation = 45
	return d
end

-- ===== text =====

function K.px(p, t, x, y, S, col, o)
	o = o or {}
	local al = o.al or "left"
	local w = o.max or 400
	local x0 = al == "center" and x - w / 2 or al == "right" and x - w or x
	local h = S * 1.6
 local l=new("TextLabel",{Position=U2(x0,y-h/2),Size=U2(math.max(1,w),h),BackgroundTransparency=1,Text=t,FontFace=K.BODYB,TextColor3=col or K.KC.txt,TextScaled=true,TextXAlignment=al=="center" and Enum.TextXAlignment.Center or al=="right" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left},p)
 new("UITextSizeConstraint",{MaxTextSize=math.max(9,math.round(S*Z*1.14)),MinTextSize=7},l)
 return l,nil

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
	local l = new("TextLabel", { Position = U2(x0, y - 1), Size = U2(w, o.height or (9 * sc + 3)), BackgroundTransparency = 1, Text = t, FontFace = o.font or f, TextSize = ts, TextColor3 = col or WHITE,
		TextXAlignment = Enum.TextXAlignment[al == "center" and "Center" or al == "right" and "Right" or "Left"], TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = o.trunc and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None, RichText = o.rich or false }, p)
	if o.fit then l.TextScaled = true new("UITextSizeConstraint", { MaxTextSize = ts, MinTextSize = math.floor(ts * 0.6) }, l) end
	return l
end

function K.goldTitle(p,t,x,y,S,al,max)
 local w=max or 520
 local l=new("TextLabel",{Position=U2(al=="center" and x-w/2 or x,y),Size=U2(w,S*1.15),BackgroundTransparency=1,Text=t,FontFace=K.BODYB,TextColor3=K.KC.gold,TextScaled=true,TextXAlignment=al=="center" and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left},p)
 new("UITextSizeConstraint",{MaxTextSize=math.max(8,math.round(S*Z))},l)
 return l
end

-- ===== icons =====
local function icons() return require(RS.RP.RPVector) end
function K.icon(p,name,x,y,s)
 return icons().draw(p,name,x,y,s,K.KC.txt)
end
function K.glyph(p,name,x,y,u,col)
 return icons().draw(p,name,x,y,7*u,col)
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
function K.kitFrame(p,x,y,w,h,big,alpha)
 local f=box(p,0,0,0,0)
 K.stairLine(f,x,y,w,h,big and 2 or 1.5,K.KC.goldD,alpha or .55)
 return f
end
local function panel(p,x,y,w,h,color,a)
 local f=box(p,0,0,0,0)
 local card=round(R(f,x,y,w,h,color,a or 1),2)
 return f
end
function K.kitCard(p,x,y,w,h,a) return panel(p,x,y,w,h,hex("1C1D21"),a) end
function K.menuPanel(p,x,y,w,h) return panel(p,x,y,w,h,K.KC.bg) end
function K.panFrame(p,x,y,w,h) return panel(p,x,y,w,h,hex("1C1D21"),.98) end
function K.chat(p,x,y,w,h) return round(R(p,x,y,w,h,K.KC.bg,.91),4) end

-- ===== buttons =====
local BV={
 go={"335FFF","FFFFFF"},gold={"335FFF","FFFFFF"},dark={"27292F","F7F7F8"},
 red={"C9353F","FFFFFF"},off={"1C1D21","868891"}
}

function K.bevelBtn(p, x, y, w, h, label, kind, fn, o)
	o = o or {}
	x, y, w, h = math.round(x), math.round(y), math.round(w), math.round(h)
	local c = BV[o.dis and "off" or kind] or BV.dark
 local bh=h
 local b=new("TextButton",{Position=U2(x-1,y-1),Size=U2(w+2,h+3),BackgroundTransparency=1,Text="",AutoButtonColor=false,BorderSizePixel=0,Selectable=not o.dis},p)
 local body=round(R(b,1,1,w,h,hex(c[1])),4)
 body:SetAttribute("Illuminated",true)
 -- The white outline belongs to the gamepad, as on every Roblox button.
 local border=outline(body,WHITE,0)
 border.Thickness=2
 local base=body.BackgroundColor3

	-- label
	local cy = 1 + bh / 2 + 0.5
	local S = math.max(8, math.min(22, bh * 0.5 * (o.sc or 1)))
	local kw = o.key and (math.max(14, #o.key * 5 + 8) + 5) or 0
	local iw = (o.icon or o.flag) and (bh * 0.62 * (o.icw or 1) + 5) or 0
	local room = w - 12 - kw - iw
	local l
	if o.sub then
		l = K.px(b, label, 1 + w / 2, cy - S * 0.28, S, hex(c[2]), { al = "center", max = room, sh = false })
		K.px(b, o.sub, 1 + w / 2, cy + S * 0.62, math.max(7, S * 0.5), hex(c[2]), { al = "center", max = room, sh = false })
	elseif o.al == "left" or kw > 0 or iw > 0 then
		local lx = 1 + 7
		if o.icon then K.icon(b, o.icon, lx, 1 + (bh - bh * 0.62) / 2, bh * 0.62) lx += iw end
		if o.flag then K.flag(b, o.flag, lx, 1 + (bh - bh * 0.62) / 2 + 1, bh * 0.62 * 1.4, bh * 0.62 - 2) lx += iw end
		l = K.px(b, label, lx, cy, S, hex(c[2]), { max = room, sh = false })
		if kw > 0 then K.keyChip(b, 1 + w - kw - 1, cy - 6.5, o.key) end
	else
		l = K.px(b, label, 1 + w / 2, cy, S, hex(c[2]), { al = "center", max = room, sh = false })
	end
	local function focus(on)
  if o.dis then return end
  body.BackgroundColor3=on and base:Lerp(WHITE,.12) or base
  border.Transparency=on and game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
	end
	b.MouseEnter:Connect(function() focus(true) end)
	b.MouseLeave:Connect(function() focus(false) end)
	b.SelectionGained:Connect(function() focus(true) end)
	b.SelectionLost:Connect(function() focus(false) end)
	b.MouseButton1Down:Connect(function() if not o.dis then body.BackgroundColor3=base:Lerp(BLACK,.2) end end)
	b.MouseButton1Up:Connect(function() body.BackgroundColor3=base end)
	if fn and not o.dis then b.Activated:Connect(fn) end
	return b, l
end

function K.keyChip(p,x,y,t)
 local w,h=math.max(14,#t*5+8),13
 local f=box(p,x,y,w,h+2)
 round(R(f,0,0,w,h,K.KC.bg),3)
 K.px(f,t,w/2,h/2,8,K.KC.txt,{al="center",max=w-2})
 return f,w
end

local CAPH = 13
function K.cap(p, x, y, label)
	local w = label == "^v" and 15 or math.max(15, #label * 5 + 9)
	local f = box(p, x, y, w, CAPH + 2)
 outline(round(R(f,0,0,w,CAPH,hex("1C1D21")),3),K.KC.goldD,.7)

	if label == "^v" then
		local up = new("TextLabel", { Position = U2(0, 0), Size = U2(w, CAPH), BackgroundTransparency = 1, Text = "▲\n▼", TextColor3 = hex("F7F7F8"), FontFace = K.BODYB, TextSize = 9, LineHeight = 0.8 }, f)
		local _ = up
	else
		K.px(f, label, w / 2, CAPH / 2 + 0.5, 8, hex("F7F7F8"), { al = "center", max = w, sh = false })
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
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(hex("121215")), Transparency = NumberSequence.new(0.45, 0.15) }, band)
		band.BackgroundColor3 = hex("121215")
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
		K.T(f, it[2], x + ws[i][1] + 5, cy - 4.5, sc, hex("F7F7F8"))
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
	round(R(f, x, cy - 5, w, 10, K.KC.main), 2.5)
	K.px(f, t, x + w / 2, cy + 0.5, 7, WHITE, { al = "center", max = w, sh = false })
	return f, w
end

local MPLATE,MRIM={},{}
for kind,c in {rest="27292F",hv="363841",ok="335FFF",okh="4D74FF",bad="C9353F",off="1C1D21",tabon="363841",taboff="1C1D21"} do
 MPLATE[kind]={c,c}
 MRIM[kind]={"D0D9FB",0}
end

function K.plate(p, x, y, w, h, label, kind, fn, o)
	o = o or {}
	kind = o.dis and "off" or kind or "rest"
	x, y, w, h = math.round(x), math.round(y), math.round(w), math.round(h)
	local s = math.max(0.5, math.min(1.5, h / 12, w / 12))
	local b = new("TextButton", { Position = U2(x, y), Size = U2(w, h + 2), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, p)
 local body=round(R(b,0,0,w,h,K.KC.bg),math.min(4,h*.3))
 local edge=outline(body,K.KC.goldD)
 local function paint(k)
  local c,r=MPLATE[k] or MPLATE.rest,MRIM[k] or MRIM.rest
  body.BackgroundColor3=hex(c[1]) edge.Color=hex(r[1]) edge.Transparency=1-r[2]
  b.Selectable=k~="off"
 end
 paint(kind)

	local lab = new("Frame", { Size = U2(w, h), BackgroundTransparency = 1, ZIndex = 3 }, b)
	local ic = o.icon
	local iw = ic and (h * 0.62 + 4) or 0
	local lk = o.dis and o.lock ~= false and h >= 14
	local l
	local col = o.dis and hex("868891") or hex("F7F7F8")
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
				K.lock(grp, cx + h * 0.2, h / 2, h * 0.46, hex("868891"))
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
  l.TextColor3=WHITE
	end)
	b.MouseLeave:Connect(function()
		if cur == "off" then return end
		paint(cur)
		l.TextColor3 = col
	end)
 if fn then b.Activated:Connect(function() if cur~="off" then fn() end end) end
	local api = {}
	function api.set(k) cur = k paint(k) end
	function api.text(t) l.Text = t end
	return b, l, api
end

-- padlock of disabled buttons (drawing.js drawLock, 12 design units): shackle arc over a block with a keyhole
function K.lock(p, cx, cy, sz, col)
	return icons().draw(p, "padlock", cx - sz / 2, cy - sz / 2, sz, col, true)
end

function K.tabPlate(p,x,y,w,h,on)
 local f=round(R(p,x,y,w,h+2,hex(on and "363841" or "1C1D21")),4)
 return f
end
function K.closeBtn(p,x,y,s,fn)
 local b=round(new("TextButton",{Position=U2(x-1,y-1),Size=U2(s+2,s+3),BackgroundColor3=hex("27292F"),BorderSizePixel=0,Text="×",TextColor3=K.KC.txt,TextSize=math.round(s*Z),FontFace=K.BODYS},p),5)
 if fn then b.Activated:Connect(fn) end
 return b
end

-- ===== rows =====
-- full-width anthracite row (menu-kit.js kitRow). o: label, value, vcol, fn, on, dis, danger, opts ({ {label, active, fn}, ... }), sc, icon
function K.kitRow(p, x, y, w, h, o)
	local b = new("TextButton", { Position = U2(x, y), Size = U2(w, h + 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, p)
 local idle=hex(o.on and "26335F" or "1C1D21")
 local body=round(R(b,0,0,w,h,idle),4)
 local edge=outline(body,hex("FF8396"),o.danger and .8 or 0)

	local txtc = o.dis and hex("868891") or o.danger and hex("ffb4a4") or K.KC.txt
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
   round(cb,3)

			local tl = K.T(cb, q[1], cw / 2, (ch - 9 * 0.78) / 2 + 0.5, 0.78, WHITE, { al = "center", w = cw })
			local function paint(act, hv)
    cb.BackgroundColor3=act and K.KC.gold or hv and hex("363841") or K.KC.bg
    tl.TextColor3=act and hex("121215") or hv and WHITE or K.KC.sec

			end
			local rec = { paint = paint, act = q[2] }
			chips[i] = rec
			paint(q[2], false)
			cb.MouseEnter:Connect(function() paint(rec.act, true) end)
			cb.MouseLeave:Connect(function() paint(rec.act, false) end)
			cb.Activated:Connect(function() if q[3] then q[3](i) end end)
			rx = bx - 3
		end
	elseif o.value ~= nil and o.value ~= "" then
		local valueWidth=math.clamp(#tostring(o.value)*(o.vsc and 6.7 or 4.7)+6,w*.2,w*.54)
		local vl = K.T(b, tostring(o.value), rx, h / 2 - (o.vsc and 9 or 9 * .85 / 2), o.vsc or .85, o.vcol or K.KC.gold, { al = "right", w = valueWidth, height=o.vsc and 20 or nil, fit=true, trunc=true })
		chips.value = vl
		rx -= valueWidth + 7
	end
	local lx = 9
	if o.icon then
		local s2 = math.min(h - 4, 16)
		K.icon(b, o.icon, lx - 1, (h - s2) / 2, s2)
		lx += s2 + 5
	end
	local sc = o.sc or 0.9
	local lab = K.T(b, o.label or "", lx, h / 2 - (o.vsc and 9 or 9 * sc / 2), sc, txtc, { w = math.max(20, rx - lx - 2), height=o.vsc and 20 or nil, fit = true, trunc=true })
	if not o.dis then
  if o.fn then
   local hover=idle:Lerp(WHITE,.09)
   local function focus(active)
    body.BackgroundColor3=active and hover or idle
    edge.Transparency=o.danger and .2 or 1

    lab.TextColor3=active and not o.danger and WHITE or txtc
   end
   b.MouseEnter:Connect(function() focus(true) end)
   b.MouseLeave:Connect(function() focus(false) end)
   b.SelectionGained:Connect(function() focus(true) end)
   b.SelectionLost:Connect(function() focus(false) end)
  end

		b.Selectable=o.fn~=nil
		if o.fn then b.Activated:Connect(o.fn) end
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
	local veil=R(f,0,0,UW,UH,WHITE,o.veilA or 1)
 vgrad(veil,o.veil or hex("1C1D21"),K.KC.bg)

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
	-- o.safe = { l, r, h }: Roblox's buttons over the top corners of the screen (IgnoreGuiInset). The frame still reaches the top;
	-- the header moves below them only where its column runs under one, and so does the close button
	local sf = o.safe
	if sf and sf.h > 0 and ((sf.l > 0 and cx0 < sf.l) or (sf.r > 0 and cx0 + cw > UW - sf.r)) then y = math.max(y, sf.h + 2) end
	K.px(f, (o.ver or "v109") .. "  ·  NARANXIA", cx0 + 1, y + 4, 8, K.KC.dim, { sh = false, max = cw })
	y += 9
	local TS = low and 17 or 24
	local tl = K.goldTitle(f, o.title or "", cx0, y, TS, "left", cw - bs - 10)
	if o.close then
		local cxb, cyb = UW - m - (nar and 6 or 10) - bs, m + (nar and 6 or 10)
		if sf and sf.h > 0 and ((sf.r > 0 and cxb + bs > UW - sf.r) or (sf.l > 0 and cxb < sf.l)) then cyb = math.max(cyb, sf.h + 2) end
		K.closeBtn(f, cxb, cyb, bs, o.close)
	end
	y += TS + (low and 4 or 8)
	local tabs = {}
	if o.tabs then
		y += 3
		local th = low and 17 or 20
		local n = #o.tabs
		local tw1 = math.min(150, math.floor((cw - 4 * (n - 1)) / n))
		for i, t in ipairs(o.tabs) do
			local on = i == (o.tab or 1)
			tabs[i] = K.bevelBtn(f, cx0 + (i - 1) * (tw1 + 4), y, tw1, th, t[1], on and "go" or "dark", t[2], { sc = on and 0.95 or 0.9 })
		end
		y += th + (low and 5 or 8)
	end
	R(f, cx0, y - (o.tabs and (low and 3 or 5) or 3), cw, 1, K.KC.goldD, 0.32)
	y += o.tabs and 0 or 3
	return { x = cx0, y = y, w = cw, h = H - m - 8 - y }, f, tl, tabs
end

-- One line of news: a dark pill with the information mark, like a Roblox notice.
function K.tipBanner(p, UW, y, m, text)
	local h = 19
	local tw = game:GetService("TextService"):GetTextSize(text, 17, Enum.Font.BuilderSansMedium, Vector2.new(4000, 100)).X / Z
	local w = math.min(UW - 2 * m, math.ceil(tw) + 33)
	local x = math.round(UW / 2 - w / 2)
	local f = box(p, 0, 0, 0, 0)
	local body = round(R(f, x, y - 2, w, h, K.KC.bg, .92), h / 2)
	body:SetAttribute("Illuminated", true)
	icons().draw(body, "info", 7, (h - 11) / 2, 11, K.KC.dim)
	local l = new("TextLabel", { Position = U2(22, 0), Size = U2(math.max(1, w - 31), h), BackgroundTransparency = 1, Text = text, FontFace = K.BODYS, TextColor3 = K.KC.txt,
		TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left }, body)
	new("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 9 }, l)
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
	local st = new("UIStroke", { Color = hex(MRIM[kind][1]), Transparency = 1 - MRIM[kind][2], Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pl)

	local lab
	if btn:IsA("TextButton") then
		local pix = btn.TextSize >= 18 or btn.Font == Enum.Font.Arcade
		lab = new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = btn.Text, TextSize = btn.TextSize, TextScaled = btn.TextScaled, TextWrapped = btn.TextWrapped,
			FontFace = pix and K.PIX or K.BODY, TextColor3 = hex("F7F7F8"), RichText = btn.RichText, ZIndex = 2, Name = "Label",
			TextStrokeColor3 = BLACK, TextStrokeTransparency = 1 }, btn)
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
	btn.MouseEnter:Connect(function() if cur ~= "off" and cur ~= "tabon" then paint(cur == "ok" and "okh" or "hv") if lab then lab.TextColor3 = hex("FFFFFF") end end end)
	btn.MouseLeave:Connect(function() paint(cur) if lab then lab.TextColor3 = btn.TextColor3 end end)
	btn:SetAttribute("PlateKind", kind)
	btn:GetAttributeChangedSignal("PlateKind"):Connect(function() cur = btn:GetAttribute("PlateKind") or "rest" paint(cur) end)
	return pl, lab
end
-- a Frame becomes the game's small PAN panel (dark glass, gold hairline) or the dark strip (chat = true)
function K.skinPanel(f, chat)
	for _, c in ipairs(f:GetChildren()) do if c:IsA("UIStroke") or c:IsA("UICorner") then c:Destroy() end end
 f.BackgroundColor3=K.KC.bg
 f.BackgroundTransparency=chat and .12 or .02
 round(f,4)
 outline(f,K.KC.goldD,.5)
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
	local g = R(p, x, y, w, h, hex("121215"), 0.85)
	round(g, h / 2) g.BackgroundColor3 = hex("D0D9FB") g.BackgroundTransparency = .8
	local fl = new("Frame", { Size = UDim2.fromScale(math.clamp(frac or 0, 0, 1), 1), BackgroundColor3 = col or K.KC.gold, BorderSizePixel = 0 }, g)
	round(fl, h / 2)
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
 local body=round(R(b,0,0,w,h,hex(o.on and "27292F" or "1C1D21")),4)
 if o.on then outline(body,WHITE,1).Thickness=2 end

	if o.fn then
  local hv=round(R(b,0,0,w,h,WHITE,.07),4)
		hv.Visible = false
		b.MouseEnter:Connect(function() hv.Visible = true end)
		b.MouseLeave:Connect(function() hv.Visible = false end)
  b.Activated:Connect(o.fn)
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
