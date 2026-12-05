	holder = K.box(root, 0, 0, UW, UH)
	-- hd-lobby2: a soft veil (the yard stays in sight; a click on it closes) and a panel of about 70 % of the window
	local veil = K.new("TextButton", { Size = K.U2(UW, UH), BackgroundColor3 = BLACK, BackgroundTransparency = 0.6, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, holder)
	veil.MouseButton1Click:Connect(close)
	local pw = math.floor(math.min(UW - 20, 560, math.max(400, UW * 0.8)))
	local ph = math.floor(math.min(UH - 20, UH * 0.84))
	local x0, y0 = math.floor((UW - pw) / 2), math.floor((UH - ph) / 2) - 2
	V.panelEnd = y0 + ph
	K.new("TextButton", { Position = K.U2(x0, y0), Size = K.U2(pw, ph), BackgroundColor3 = hex("0c1019"), BackgroundTransparency = 0.07, BorderSizePixel = 0, Text = "", AutoButtonColor = false }, holder)
	K.kitFrame(holder, x0, y0, pw, ph, true, 0.9)
	local p = profile()
	local m = 16
	-- the station's icon and name, the purse and the account level, the X
	local ti = icon(holder, OPEN, x0 + m, y0 + 9, 24, 2)
	K.goldTitle(holder, TITLE[OPEN], x0 + m + (ti and 30 or 0), y0 + 10, 20, "left", pw * 0.45)
	K.closeBtn(holder, x0 + pw - m - 18, y0 + 10, 18, close)
	local rx = x0 + pw - m - 28
	px(holder, tostring(coinsOf(p)), rx, y0 + 19, 10, K.KC.gold, { al = "right", max = 46 })
	if not icon(holder, "coin", rx - 62, y0 + 12, 14, 2) then txt(holder, "Coins", rx - 50, y0 + 14, 0.85, K.KC.sec, { al = "right", w = 40 }) end
	txt(holder, "Account level " .. accOf(p), rx - 68, y0 + 14, 0.9, K.KC.sec, { al = "right", w = 110, fit = true })
	K.R(holder, x0 + m, y0 + 40, pw - 2 * m, 1, K.KC.goldD, 0.32)
	local b = { x = x0 + m, y = y0 + 48, w = pw - 2 * m, h = ph - 48 - 26 }
	-- what the server answered, under the content
	statusL = txt(holder, (os.clock() - STATUST < 6) and STATUS or "", x0 + pw / 2, y0 + ph - 20, 0.95, BAD, { al = "center", w = pw - 2 * m, fit = true })
