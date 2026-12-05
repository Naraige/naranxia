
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
