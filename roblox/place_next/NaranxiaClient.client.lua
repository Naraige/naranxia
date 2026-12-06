--!nocheck
-- Naranxia (Roblox port): client. RTS camera, HUD, build menu, selection and orders.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local NX = RS:WaitForChild("Naranxia")
local CFG = require(NX:WaitForChild("Config"))
-- RULES: the game's numbers sent by the server (roblox/data/rules.json) over this client's Config
task.spawn(function() pcall(function() require(NX:WaitForChild("NaranxiaRules")).applyClient(CFG) end) end)
local Cmd, Fx, State = NX:WaitForChild("Cmd"), NX:WaitForChild("Fx"), NX:WaitForChild("State")
local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local LG = require(RS:WaitForChild("NaranxiaLang"))
local GF = workspace:WaitForChild("Game")
local FU, FS, FN = GF:WaitForChild("Units"), GF:WaitForChild("Structures"), GF:WaitForChild("Nodes")

-- Exact unit skins: a local copy of each unit is painted with the game's pixel textures (EditableImage),
-- follows the server unit smoothly, swings its limbs when walking and strikes when the server unit attacks.
task.spawn(function()
	local AssetService = game:GetService("AssetService")
	local HSv = game:GetService("HttpService")
	local RunS = game:GetService("RunService")
	if game.ReplicatedStorage:WaitForChild("Naranxia"):WaitForChild("UnitTpl", 40) then return end
	local sv = game.ReplicatedStorage:WaitForChild("Naranxia"):WaitForChild("UnitSkins", 60)
	if not sv then return end
	local SK = HSv:JSONDecode(sv.Value)
	local A = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local IDX = {}
	for i = 1, 64 do IDX[A:byte(i)] = i - 1 end
	local FLIPX = { Front = true, Back = true, Right = true, Left = true, Top = false, Bottom = false }
	local cache, pals = {}, {}
	local EDIT_OK = true
	local function pal(t)
		if pals[t] then return pals[t] end
		local p, s = {}, SK[t].pal
		for i = 0, 62 do p[i + 1] = { tonumber(s:sub(i * 6 + 1, i * 6 + 2), 16), tonumber(s:sub(i * 6 + 3, i * 6 + 4), 16), tonumber(s:sub(i * 6 + 5, i * 6 + 6), 16) } end
		pals[t] = p
		return p
	end
	local function image(t, key, nm)
		if not EDIT_OK then return false end
		local id = t .. "/" .. key .. "/" .. nm
		if cache[id] ~= nil then return cache[id] end
		local f = SK[t].parts[key].faces and SK[t].parts[key].faces[nm]
		if not f then cache[id] = false return false end
		local w, h, str = f[1], f[2], f[3]
		local z = math.max(1, math.floor(96 / math.max(w, h)))
		local W, H = w * z, h * z
		local ok, img = pcall(function() return AssetService:CreateEditableImage({ Size = Vector2.new(W, H) }) end)
		if not ok or not img then
			if EDIT_OK then warn("Naranxia skins need Game Settings > Security > Allow Mesh / Image APIs") end
			EDIT_OK = false
			cache[id] = false
			return false
		end
		local P = pal(t)
		local buf = buffer.create(W * H * 4)
		for y = 0, H - 1 do
			local sy = math.floor(y / z)
			for x = 0, W - 1 do
				local sx = math.floor(x / z)
				if FLIPX[nm] then sx = w - 1 - sx end
				local v = IDX[str:byte(sy * w + sx + 1)]
				if v > 0 then
					local c = P[v]
					local o = (y * W + x) * 4
					buffer.writeu8(buf, o, c[1]); buffer.writeu8(buf, o + 1, c[2]); buffer.writeu8(buf, o + 2, c[3]); buffer.writeu8(buf, o + 3, 255)
				end
			end
		end
		img:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
		cache[id] = img
		return img
	end
	local function decorate(part, t, key)
		local any = false
		for _, nm in ipairs({ "Front", "Back", "Left", "Right", "Top", "Bottom" }) do
			local img = image(t, key, nm)
			if img then
				local d = Instance.new("Decal")
				d.Face = Enum.NormalId[nm]
				local ok = pcall(function() d.ColorMapContent = Content.fromObject(img) end)
				if not ok then pcall(function() d.TextureContent = Content.fromObject(img) end) end
				d.Parent = part
				any = true
			end
		end
		return any
	end
	local VIS = Instance.new("Folder")
	VIS.Name = "NaranxiaUnitLooks"
	VIS.Parent = workspace
	local SWING = { Arm = -1, ArmL = 1, Legs = 1, LegL = -1, Shield = 1 }
	local rigs = {}
	local function rig(m)
		if rigs[m] or not m:IsA("Model") or not m.Parent then return end
		local t = m:GetAttribute("Type")
		local body = m:FindFirstChild("Body")
		if not t or not SK[t] or not body or not EDIT_OK then return end
		local look = Instance.new("Model")
		look.Name = t
		local r = { m = m, body = body, look = look, parts = {}, cf = body.CFrame, last = body.Position, amp = 0, ph = math.random() * 6, atk = m:GetAttribute("Atk") or 0, hit = 0 }
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") then
				local key = p:GetAttribute("Skin")
				if key then
					local q = Instance.new("Part")
					q.Anchored = true; q.CanCollide = false; q.CanQuery = false; q.CanTouch = false
					q.Size = p.Size; q.Transparency = 1; q.Name = p.Name
					if decorate(q, t, key) then
						q.Parent = look
						table.insert(r.parts, { q = q, rest = body.CFrame:ToObjectSpace(p.CFrame), s = SWING[p.Name], h = p.Size.Y, arm = (p.Name == "Arm") })
					end
				end
				p.LocalTransparencyModifier = 1
				for _, d in ipairs(p:GetChildren()) do if d:IsA("Decal") then d.Transparency = 1 end end
			end
		end
		if #r.parts == 0 then
			look:Destroy()
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end end
			return
		end
		look.Parent = VIS
		rigs[m] = r
		m.AncestryChanged:Connect(function()
			if not m:IsDescendantOf(workspace) then look:Destroy() rigs[m] = nil end
		end)
	end
	local frameN = 0
	RunS.RenderStepped:Connect(function(dt)
		frameN += 1
		local dt0 = dt
		local camPos = workspace.CurrentCamera.CFrame.Position
		for m, r in pairs(rigs) do
			dt = dt0
			-- level of detail: far units are hidden, middle ones move four times less often and without limbs
			local d = (r.body.Position - camPos).Magnitude
			local far = d > 420
			if far ~= r.hidden then r.hidden = far; r.look.Parent = far and nil or VIS end
			if far then continue end
			local mid = d > 170
			if mid and (frameN + (r.slot or 0)) % 4 ~= 0 then continue end
			if not r.slot then r.slot = math.random(0, 3) end
			if mid then dt = dt * 4 end
			local target = r.body.CFrame
			local jump = (target.Position - r.cf.Position).Magnitude
			if jump > 24 then r.cf = target else r.cf = r.cf:Lerp(target, 1 - math.exp(-dt * 10)) end
			local bp = r.cf.Position
			local v = (Vector3.new(bp.X, 0, bp.Z) - Vector3.new(r.last.X, 0, r.last.Z)).Magnitude / math.max(dt, 1e-3)
			r.last = bp
			r.amp += ((v > 0.6 and 1 or 0) - r.amp) * math.min(1, dt * 8)
			r.ph += dt * (6 + math.min(v, 12) * 0.5)
			local atk = m:GetAttribute("Atk") or 0
			if atk ~= r.atk then r.atk = atk; r.hit = 1 end
			r.hit = math.max(0, r.hit - dt * 3.5)
			local a = math.sin(r.ph) * 0.7 * r.amp
			local strike = math.sin(r.hit * math.pi) * 1.6
			for _, l in ipairs(r.parts) do
				local ang = 0
				if l.s then ang = a * l.s end
				if l.arm then ang -= strike end
				if ang ~= 0 then
					local top = CFrame.new(0, l.h / 2, 0)
					l.q.CFrame = r.cf * l.rest * top * CFrame.Angles(ang, 0, 0) * top:Inverse()
				else
					l.q.CFrame = r.cf * l.rest
				end
			end
		end
	end)
	local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
	local function watch(m)
		if m:IsA("Model") and m:GetAttribute("Type") then task.delay(0.1, rig, m) end
	end
	for _, m in ipairs(Units:GetDescendants()) do watch(m) end
	Units.DescendantAdded:Connect(watch)
end)

-- the game's UI kit (a global: this script is close to the limit of 200 locals)
NUI = require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))
-- ===== HUD =====
local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaHUD"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; -- TOPBAR: the HUD starts at the very top of the window gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
NUI.skinFonts(gui)
local GOLD = Color3.fromRGB(232, 196, 90)
local function frame(parent, pos, size, col, tr)
	local f = Instance.new("Frame")
	f.Position, f.Size = pos, size
	f.BackgroundColor3 = col or Color3.fromRGB(27, 30, 38) -- GAME_LOOK
	f.BackgroundTransparency = tr or 0.06
	do local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(196, 158, 76); st.Thickness = 2; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = f end
	f.BorderSizePixel = 0
	f.Parent = parent
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 3); c.Parent = f
	if not col then NUI.skinPanel(f) end
	return f
end
local function label(parent, pos, size, text, ts, col, align)
	local l = Instance.new("TextLabel")
	l.Position, l.Size = pos, size
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextColor3 = col or Color3.new(1, 1, 1)
	l.FontFace = NUI.BODYB
	l.TextSize = ts or 16
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.TextWrapped = true
	l.Parent = parent
	return l
end
local function button(parent, pos, size, text, ts, col)
	local b = Instance.new("TextButton")
	b.Position, b.Size = pos, size
	b.BackgroundColor3 = col or Color3.fromRGB(44, 48, 60)
	b.AutoButtonColor = true
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = ts or 14
	b.TextWrapped = true
	b.BorderSizePixel = 0
	b.Parent = parent
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 3); c.Parent = b
	local s = Instance.new("UIStroke"); s.Color = GOLD; s.Transparency = 0.5; s.Parent = b
	return b
end

-- HUD_V2: the game's top bar
local top = frame(gui, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 48), Color3.fromRGB(12, 17, 26), 0.26)
do -- the game's top strip (drawing.js CHAT, 24 high): no rim, a cyan glow line along its foot over a dark hairline
	for _, c in ipairs(top:GetChildren()) do if c:IsA("UIStroke") or c:IsA("UICorner") then c:Destroy() end end
	local gl = Instance.new("Frame"); gl.BorderSizePixel = 0; gl.Position = UDim2.new(0, 0, 1, -2); gl.Size = UDim2.new(1, 0, 0, 2); gl.BackgroundColor3 = Color3.fromRGB(120, 210, 255); gl.Parent = top
	local g2 = Instance.new("UIGradient"); g2.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.45), NumberSequenceKeypoint.new(0.92, 0.45), NumberSequenceKeypoint.new(1, 1) }); g2.Parent = gl
	local dk = Instance.new("Frame"); dk.BorderSizePixel = 0; dk.Position = UDim2.new(0, 0, 1, 0); dk.Size = UDim2.new(1, 0, 0, 2); dk.BackgroundColor3 = Color3.fromRGB(5, 4, 8); dk.BackgroundTransparency = 0.25; dk.Parent = top
end
do
	local flag = Instance.new("Frame"); flag.Position = UDim2.new(0, 10, 0, 6); flag.Size = UDim2.new(0, 18, 0, 32); flag.BorderSizePixel = 0
	flag.BackgroundColor3 = Color3.fromRGB(56, 92, 190); flag.Parent = top
	local cross = Instance.new("Frame"); cross.Position = UDim2.new(0, 7, 0, 0); cross.Size = UDim2.new(0, 4, 1, 0); cross.BorderSizePixel = 0; cross.BackgroundColor3 = Color3.fromRGB(232, 196, 90); cross.Parent = flag
end
local kingL = label(top, UDim2.new(0, 36, 0, 0), UDim2.new(0, 150, 1, 0), lp.DisplayName, 19, Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
do
	-- TOPBAR (the King: "le menu in game du hud en haut soit bien tout en haut, adapte avec les menus roblox"): the bar is the top of
	-- the window; what stands in it keeps clear of Roblox's own buttons, wherever Roblox says they are (GuiService.TopbarInset)
	local GS = game:GetService("GuiService")
	local pad = Instance.new("UIPadding"); pad.Parent = top
	local function fitTop()
		local ok, r = pcall(function() return GS.TopbarInset end)
		local w = gui.AbsoluteSize.X
		if ok and r and w > 0 and r.Width > 200 then
			pad.PaddingLeft = UDim.new(0, math.max(0, r.Min.X))
			pad.PaddingRight = UDim.new(0, math.max(0, w - r.Max.X))
		end
	end
	pcall(function() GS:GetPropertyChangedSignal("TopbarInset"):Connect(fitTop) end)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitTop)
	fitTop()
end
kingL.TextTruncate = Enum.TextTruncate.AtEnd
local resL = { Text = "" }
-- RESICONS: the game's stock icons (gold bar, plank crate, stone block, bread, population), 8x8 pixel maps
local RESIC = {
	g = { pal = { Color3.fromRGB(255, 224, 90), Color3.fromRGB(200, 150, 40), Color3.fromRGB(255, 248, 190) }, px = { "........", "........", "..3111..", ".311112.", "31111122", "11111222", ".222222.", "........" } },
	w = { pal = { Color3.fromRGB(214, 160, 96), Color3.fromRGB(150, 100, 56), Color3.fromRGB(240, 196, 130) }, px = { "........", ".333333.", "31111112", "12222221", "11111112", "12222221", "11111112", ".222222." } },
	s = { pal = { Color3.fromRGB(190, 196, 210), Color3.fromRGB(120, 126, 140), Color3.fromRGB(232, 236, 244) }, px = { "........", ".333333.", "31111112", "31121112", "31111212", "31211112", "12222222", "........" } },
	f = { pal = { Color3.fromRGB(226, 170, 80), Color3.fromRGB(160, 104, 40), Color3.fromRGB(250, 220, 150) }, px = { "........", "........", "..3333..", ".311112.", "31313132", "11111112", ".222222.", "........" } },
	p = { pal = { Color3.fromRGB(216, 196, 160), Color3.fromRGB(140, 120, 90), Color3.fromRGB(80, 60, 40) }, px = { "..1111..", "..1331..", "..1111..", "...11...", ".111111.", "1.1111.1", "..1..1..", ".22..22." } },
}
local function pixIcon(parent, key, x, y, sz)
	local d = RESIC[key]
	local holder = Instance.new("Frame"); holder.BackgroundTransparency = 1; holder.Position = UDim2.new(0, x, 0, y); holder.Size = UDim2.new(0, sz, 0, sz); holder.Parent = parent
	local p = sz / 8
	for r = 1, 8 do
		local row = d.px[r]
		for c = 1, 8 do
			local ch = row:sub(c, c)
			if ch ~= "." then
				local f = Instance.new("Frame"); f.BorderSizePixel = 0; f.BackgroundColor3 = d.pal[tonumber(ch)]
				f.Position = UDim2.new(0, math.floor((c - 1) * p), 0, math.floor((r - 1) * p)); f.Size = UDim2.new(0, math.ceil(p), 0, math.ceil(p)); f.Parent = holder
			end
		end
	end
	return holder
end
local ICONS = require(game.ReplicatedStorage:WaitForChild("NaranxiaIcons"))
-- the game's stock row (ui/hud.js): gold, wood, stone, food, the castle's hearts, population, zombies alive, zombies slain, with its own icons
local RESROW = Instance.new("Frame"); RESROW.BackgroundTransparency = 1; RESROW.Position = UDim2.new(0, 168, 0, 0); RESROW.Size = UDim2.new(0, 620, 1, 0); RESROW.Parent = top
do local ly = Instance.new("UIListLayout"); ly.FillDirection = Enum.FillDirection.Horizontal; ly.VerticalAlignment = Enum.VerticalAlignment.Center; ly.Padding = UDim.new(0, 12); ly.SortOrder = Enum.SortOrder.LayoutOrder; ly.Parent = RESROW end
local RESL = {}
local HEARTS = {}
do
	local cols = { g = Color3.fromRGB(255, 210, 60), w = Color3.fromRGB(232, 178, 122), s = Color3.fromRGB(212, 218, 230), f = Color3.fromRGB(242, 193, 78), p = Color3.fromRGB(242, 226, 192), z = Color3.fromRGB(196, 238, 152), k = Color3.fromRGB(251, 240, 220) }
	local ic = { g = "coin", w = "wood", s = "stone", f = "food", p = "bed", z = "skull", k = "sword" }
	for n, k in ipairs({ "g", "w", "s", "f", "h", "p", "z", "k" }) do
		local it = Instance.new("Frame"); it.BackgroundTransparency = 1; it.AutomaticSize = Enum.AutomaticSize.X; it.Size = UDim2.new(0, 0, 1, 0); it.LayoutOrder = n; it.Parent = RESROW
		if k == "h" then
			for i = 1, 5 do HEARTS[i] = ICONS.label(it, "heart", UDim2.new(0, (i - 1) * 16, 0.5, -8), UDim2.new(0, 16, 0, 16)) end
			it.AutomaticSize = Enum.AutomaticSize.None; it.Size = UDim2.new(0, 80, 1, 0)
		else
			ICONS.label(it, ic[k], UDim2.new(0, 0, 0.5, -11), UDim2.new(0, 22, 0, 22))
			local l = label(it, UDim2.new(0, 26, 0, 0), UDim2.new(0, 0, 1, 0), "0", 20, cols[k], Enum.TextXAlignment.Left)
			l.AutomaticSize = Enum.AutomaticSize.X
			RESL[k] = l
		end
	end
end
local function heartsUpd()
	local c = workspace:FindFirstChild("Game") and workspace.Game:FindFirstChild("Structures") and workspace.Game.Structures:FindFirstChild("castle")
	local f = 1
	if c then local hp, mx = c:GetAttribute("HP"), c:GetAttribute("MaxHP") if hp and mx and mx > 0 then f = math.clamp(hp / mx, 0, 1) end end
	for i = 1, 5 do HEARTS[i].ImageTransparency = (f * 5 >= i - 0.5) and 0 or 0.75 end
end
local function shortN(v) local a = math.abs(v) if a >= 1e6 then return string.format(a >= 1e7 and "%.0fM" or "%.1fM", v / 1e6) elseif a >= 1e4 then return string.format(a >= 1e5 and "%.0fk" or "%.1fk", v / 1e3) end return tostring(v) end
local MIDROW = Instance.new("Frame"); MIDROW.BackgroundTransparency = 1; MIDROW.Position = UDim2.new(0, 650, 0, 0); MIDROW.Size = UDim2.new(1, -650 - 290, 1, 0); MIDROW.Parent = top
do -- the wave and timer row starts after the stock row, which grows with its numbers (no overlap)
	local rl = RESROW:FindFirstChildOfClass("UIListLayout")
	local function fit() local k = math.max(0.01, RESROW.AbsoluteSize.X / 620) local x = math.max(650, 168 + rl.AbsoluteContentSize.X / k + 44) MIDROW.Position = UDim2.new(0, x, 0, 0) MIDROW.Size = UDim2.new(1, -x - 290, 1, 0) end
	rl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit) fit()
end
local mlay = Instance.new("UIListLayout"); mlay.FillDirection = Enum.FillDirection.Horizontal; mlay.Padding = UDim.new(0, 22); mlay.VerticalAlignment = Enum.VerticalAlignment.Center; mlay.HorizontalAlignment = Enum.HorizontalAlignment.Center; mlay.SortOrder = Enum.SortOrder.LayoutOrder; mlay.Parent = MIDROW
local waveL = label(MIDROW, UDim2.new(), UDim2.new(0, 0, 1, 0), "", 19, Color3.fromRGB(196, 168, 255)); waveL.AutomaticSize = Enum.AutomaticSize.X; waveL.LayoutOrder = 1
local timerL = label(MIDROW, UDim2.new(), UDim2.new(0, 0, 1, 0), "", 18, Color3.new(1, 1, 1), Enum.TextXAlignment.Left); timerL.AutomaticSize = Enum.AutomaticSize.X; timerL.LayoutOrder = 2
local seasonL = label(MIDROW, UDim2.new(), UDim2.new(0, 0, 1, 0), "", 19, Color3.fromRGB(140, 220, 120)); seasonL.AutomaticSize = Enum.AutomaticSize.X; seasonL.LayoutOrder = 3; seasonL.TextWrapped = false
do
	local SEAS, SEASC, WXN = { "Spring", "Summer", "Autumn", "Winter" }, { Color3.fromRGB(155, 224, 122), Color3.fromRGB(255, 216, 106), Color3.fromRGB(255, 154, 74), Color3.fromRGB(191, 228, 255) }, { "", "Rain", "Fog", "Snow" }
	local function upd()
		local si, w = (State:GetAttribute("Season") or 0) + 1, State:GetAttribute("Weather") or 0
		seasonL.Text = SEAS[si] .. ((w > 0) and (" - " .. WXN[w + 1]) or "")
		seasonL.TextColor3 = SEASC[si]
	end
	State:GetAttributeChangedSignal("Season"):Connect(upd)
	State:GetAttributeChangedSignal("Weather"):Connect(upd)
	upd()
end
local function topIcon(i, ic, fn, w)
	w = w or 36
	-- the game's right cluster: 18 x 17 plates, 3 apart, 5 from the right edge; the speed plate is 21 wide (x2 on screen)
	if i == 6 then w = 42 end
	local b = button(top, UDim2.new(1, i == 6 and -262 or -(4 + 42 * i), 0, 6), UDim2.new(0, w, 0, 34), "", 14, Color3.fromRGB(34, 40, 64))
	NUI.skinPlate(b)
	b.MouseButton1Click:Connect(fn)
	-- hd-quality4: the plates wear the pixel icon set (NaranxiaIconSet); the old pictures stay as the fallback
	if HICS == nil then
		local okI, vI = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaIconSet", 5)) end)
		HICS = (okI and type(vI) == "table" and type(vI.draw) == "function") and vI or false
		HICONS = { army = "guide" }
	end
	local l
	if ic and HICS and HICS.has(HICONS[ic] or ic) then l = HICS.draw(b, HICONS[ic] or ic, { pos = UDim2.new(0.5, -13, 0.5, -13), size = UDim2.new(0, 26, 0, 26), z = 2 })
	elseif ic then l = ICONS.label(b, ic, UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24)) end
	return b, l
end
-- the icon of a plate, whichever set drew it
function HICONSET(l, name)
	if not l then return end
	if l.ClassName == "Frame" then if HICS and HICS.has(name) then HICS.set(l, name) end else ICONS.set(l, name) end
end
topIcon(1, "menu", function() lp:SetAttribute("OpenGameMenu", true) end)
topIcon(2, "army", function() lp:SetAttribute("OpenGuide", true) end)
topIcon(3, "gear", function() lp:SetAttribute("OpenSettings", true) end)
local pauseB, pauseI = topIcon(4, "pause", function() Cmd:FireServer("pause") end)
local MUTED = false
local sndB, sndI
sndB, sndI = topIcon(5, "sound", function()
	MUTED = not MUTED
	game:GetService("SoundService"):SetAttribute("Muted", MUTED)
	lp:SetAttribute("Sound", not MUTED)
	for _, g in ipairs(game:GetService("SoundService"):GetChildren()) do if g:IsA("SoundGroup") then g.Volume = MUTED and 0 or 1 end end
	HICONSET(sndI, MUTED and "mute" or "sound")
end)
-- hd-quality4: one mute state (SoundService's attribute Muted): the plate follows the game menu's and the title's switch too
game:GetService("SoundService"):GetAttributeChangedSignal("Muted"):Connect(function()
	MUTED = game:GetService("SoundService"):GetAttribute("Muted") == true
	HICONSET(sndI, MUTED and "mute" or "sound")
end)
local spdB = topIcon(6, nil, function() Cmd:FireServer("speed") end)
spdB.TextSize = 18
if spdB:FindFirstChild("Label") then spdB.Label.TextSize = 18 end
local function spdUpd()
	local sp = State:GetAttribute("Speed") or 1
	spdB.Text = "x" .. sp
	spdB.TextColor3 = sp > 1 and Color3.fromRGB(255, 210, 60) or Color3.new(1, 1, 1)
	HICONSET(pauseI, State:GetAttribute("Paused") and "play" or "pause")
end
State:GetAttributeChangedSignal("Speed"):Connect(spdUpd)
State:GetAttributeChangedSignal("Paused"):Connect(spdUpd)
spdUpd()
local helpB
local wv = Instance.new("Frame"); wv.BackgroundTransparency = 1; wv.Position = UDim2.new(0.5, -140, 0, 52); wv.Size = UDim2.new(0, 280, 0, 26); wv.Parent = gui
local callB = button(wv, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), "Call the wave", 15, Color3.fromRGB(34, 40, 64))
NUI.skinPlate(callB)
callB.MouseButton1Click:Connect(function() Cmd:FireServer("callwave") end)

local ban = label(gui, UDim2.new(0.5, -450, 0, 172), UDim2.new(0, 900, 0, 66), "", 40, GOLD) -- hd-quality4: NaranxiaUI.hudLayout bannerY
-- KIDS: the banner ("WAVE 3!") in the pixel font, as big as its box allows
ban.FontFace = NUI.PIX; ban.TextScaled = true
do local c = Instance.new("UITextSizeConstraint"); c.MaxTextSize = 58; c.MinTextSize = 14; c.Parent = ban end
ban.TextStrokeTransparency = 0.3
local ban2 = label(gui, UDim2.new(0.5, -400, 0, 244), UDim2.new(0, 800, 0, 30), "", 20)
ban2.TextStrokeTransparency = 0.4
local toast = label(gui, UDim2.new(0.5, -300, 1, -210), UDim2.new(0, 600, 0, 26), "", 18, Color3.fromRGB(255, 230, 160))
toast.TextStrokeTransparency = 0.3
toast.ZIndex = 50 -- hd-quality4: over every panel of this HUD (the dragon's skills, the test panel): a refusal is read where the player looks
local banT, toastT = 0, 0
local function showBanner(a, b)
	a, b = a or "", b or ""
	-- hd-quality4: the battle's banners are for the heroes in the battle (the lobby reads the portal); the ring race pays the rider coins
	if HERO and lp:GetAttribute("InGame") ~= true then ban.Text, ban2.Text = "", "" banT = 0 return end
	if a == "RING RACE WON" then b = "" end
	-- KIDS: a wave's banner is its two words ("WAVE 3!", "WAVE 3 BEATEN"): where the horde comes from is the arrow's, the wait is the clock's
	if string.match(a, "^WAVE %d+") then
		b = ""
		if string.match(a, "^WAVE %d+$") then a = a .. "!" end
	end
	ban.Text, ban2.Text = a, b; banT = (b == "") and 3.5 or 6
end
-- hd-quality4: the heroes' game shows what a hero can use. The kingdom's bookkeeping is the steward's and is dropped (HERODROP); the
-- world's news is for the heroes in the battle only (HEROWORLD); "the dead" are "zombies" as on every screen; good news is green.
HERODROP = { " gold", " wood", " stone", " food", "^The scholars begin", "^A hunter falls", "^Heavy losses", "caravan", "^Tribute", "^Four towers", "^Wall catapult",
	"^Rule of the day", "^The kingdom is founded", "^King level %d", "^Talent: ", "^Your kingdom is back", "^Wave called early", "^Ruins explored" }
HEROWORLD = { "joins the battle", "^Night falls", "^Dawn", "^BLOOD MOON", "^WOLF PACK", "^ECLIPSE", "^A RESPITE", "^Crows", "^The dragon falls", "was destroyed$",
	"^The wave comes", "^The castle is badly hurt" }
local function showToast(a, good)
	if HERO and type(a) == "string" then
		a = string.gsub(a, ", but relics fall.*$", "!")
		a = string.gsub(a, ", 40 gold when it is beaten", "!")
		if not string.find(a, "dragon gold") then for _, p in ipairs(HERODROP) do if string.find(a, p) then return end end end
		if lp:GetAttribute("InGame") ~= true then for _, p in ipairs(HEROWORLD) do if string.find(a, p) then return end end end
		a = string.gsub(string.gsub(a, "^Your (.+) was destroyed$", "A %1 was destroyed"), "the dead grow", "the zombies grow")
	end
	toast.Text = a; toastT = 3 * (lp:GetAttribute("P_msgk") or 1) -- Messages stay: Short, Normal, Long
	toast.TextColor3 = good and Color3.fromRGB(150, 230, 140) or Color3.fromRGB(255, 230, 160)
end
-- the toast sits over the ability bar in the battle and under the top bar in the lobby (NaranxiaUI.hudLayout), whatever the window
do
	local function place()
		local a = gui.AbsoluteSize
		if a.Y < 1 then return end
		local L = NUI.hudLayout(a.X, a.Y)
		toast.Position = UDim2.new(0.5, -300, 0, (lp:GetAttribute("InGame") == true) and L.toastY or L.lobbyToastY)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	lp:GetAttributeChangedSignal("InGame"):Connect(function()
		place()
		if lp:GetAttribute("InGame") ~= true then ban.Text, ban2.Text = "", "" end
	end)
	place()
end

-- build bar
local bar = frame(gui, UDim2.new(0, 8, 1, -128), UDim2.new(0, 640, 0, 120))
local list = Instance.new("ScrollingFrame")
list.Position, list.Size = UDim2.new(0, 6, 0, 6), UDim2.new(1, -12, 1, -12)
list.BackgroundTransparency = 1; list.BorderSizePixel = 0; list.ScrollBarThickness = 6
list.ScrollingDirection = Enum.ScrollingDirection.X; list.AutomaticCanvasSize = Enum.AutomaticSize.X; list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = bar
local lay = Instance.new("UIListLayout"); lay.FillDirection = Enum.FillDirection.Horizontal; lay.Padding = UDim.new(0, 6); lay.Parent = list
local placing, placeRot, ghost
local function stopPlacing() placing = nil; if ghost then ghost:Destroy(); ghost = nil end end
for i, t in ipairs(CFG.BUILD_ORDER) do
	local d = CFG.BUILD[t]
	-- the game's build card (ui/build-menu.js): a cream card with the building's own icon and its cost in stock icons
	local b = button(list, UDim2.new(), UDim2.new(0, 84, 1, -12), "", 13, Color3.fromRGB(222, 206, 170))
	b.LayoutOrder = i
	do
		local st = b:FindFirstChildWhichIsA("UIStroke") if st then st.Color = Color3.fromRGB(120, 96, 56) st.Transparency = 0 st.Thickness = 2 end
		local inner = Instance.new("Frame"); inner.BackgroundColor3 = Color3.fromRGB(196, 178, 140); inner.BorderSizePixel = 0; inner.Position = UDim2.new(0, 5, 0, 5); inner.Size = UDim2.new(1, -10, 1, -30); inner.Parent = b
		local nm = label(inner, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), d.name or t, 13, Color3.fromRGB(60, 44, 24))
		local il = ICONS.label(inner, t, UDim2.new(0.1, 0, 0.06, 0), UDim2.new(0.8, 0, 0.88, 0))
		task.spawn(function() if ICONS.content(t) then nm.Visible = false else il:Destroy() end end)
		-- the card's key: the binding of its action (settings.js HK), set by the key block at the end of this script
		BHK = BHK or {}
		BHK[t] = label(b, UDim2.new(0, 4, 0, 2), UDim2.new(0, 22, 0, 12), "", 11, Color3.fromRGB(80, 60, 30), Enum.TextXAlignment.Left)
		local row = Instance.new("Frame"); row.BackgroundTransparency = 1; row.Position = UDim2.new(0, 4, 1, -22); row.Size = UDim2.new(1, -8, 0, 18); row.Parent = b
		local ly = Instance.new("UIListLayout"); ly.FillDirection = Enum.FillDirection.Horizontal; ly.Padding = UDim.new(0, 3); ly.VerticalAlignment = Enum.VerticalAlignment.Center; ly.HorizontalAlignment = Enum.HorizontalAlignment.Center; ly.SortOrder = Enum.SortOrder.LayoutOrder; ly.Parent = row
		local ord = 0
		for _, k in ipairs({ "g", "w", "s", "f" }) do
			local v = (d.cost or {})[k]
			if v and v > 0 then
				ord += 1
				local ic = ICONS.label(row, ({ g = "coin", w = "wood", s = "stone", f = "food" })[k], UDim2.new(), UDim2.new(0, 12, 0, 12)); ic.LayoutOrder = ord
				ord += 1
				local l = label(row, UDim2.new(), UDim2.new(0, 0, 1, 0), tostring(v), 11, Color3.fromRGB(70, 50, 26)); l.AutomaticSize = Enum.AutomaticSize.X; l.LayoutOrder = ord
			end
		end
	end
	-- BUILDGO: the card's click, also called by the building's key
	BUILDGO = BUILDGO or {}
	BUILDGO[t] = function()
		stopPlacing()
		placing = t
		placeRot = 0
		local S = d.size * 4
		ghost = Instance.new("Part")
		ghost.Anchored = true; ghost.CanCollide = false; ghost.CanQuery = false; ghost.CastShadow = false
		ghost.Size = Vector3.new(S, 6, S); ghost.Transparency = 0.55; ghost.Color = Color3.fromRGB(90, 220, 90)
		ghost.Material = Enum.Material.SmoothPlastic
		ghost.Parent = workspace
		showToast(d.name .. ": " .. (d.desc or "") .. "  (left click to place, R to turn, right click to cancel)")
	end
	b.MouseButton1Click:Connect(BUILDGO[t])
	b:SetAttribute("Tip", t) -- BUILDTIPS key
end

-- traps (Defense in the game): spikes, tar, net
local TRAPS = { { "terra_raise", "Raise", "free", "Raise the ground one block" }, { "terra_lower", "Lower", "free", "Take back a raised block" }, { "spikes", "Spikes", "10g 15w", "Zombies on it are hurt until it breaks" }, { "tar", "Tar", "5g 10w", "Slows the zombies that cross it" }, { "net", "Net", "4g 12w", "Holds a zombie for a moment" } }
for i, tr in ipairs(TRAPS) do
	local b = button(list, UDim2.new(), UDim2.new(0, 96, 1, -12), tr[2] .. "\n\n" .. tr[3], 13, Color3.fromRGB(70, 58, 52))
	b.LayoutOrder = 1000 + i
	TRAPGO = TRAPGO or {}
	TRAPGO[tr[1]] = function()
		stopPlacing()
		placing = (tr[1]:sub(1, 6) == "terra_") and tr[1] or ("trap_" .. tr[1])
		placeRot = 0
		ghost = Instance.new("Part")
		ghost.Anchored = true; ghost.CanCollide = false; ghost.CanQuery = false; ghost.CastShadow = false
		ghost.Size = Vector3.new(4, 1, 4); ghost.Transparency = 0.5; ghost.Color = Color3.fromRGB(220, 160, 90)
		ghost.Material = Enum.Material.SmoothPlastic
		ghost.Parent = workspace
		showToast(tr[2] .. ": " .. tr[4] .. "  (left click to place, Shift to place more, right click to cancel)")
	end
	b.MouseButton1Click:Connect(TRAPGO[tr[1]])
	TRAPB = TRAPB or {}
	TRAPB[tr[1]] = b
	b:SetAttribute("Tip", ({ spikes = "spike", tar = "tar", net = "net" })[tr[1]] or "")
end
-- BUILDCATS: the game's build menu (ui/build-catalog.js BCATS): the Build tab opens on category cards (Defense, Economy, Town, Land, Siege, each with
-- its building's icon), a category shows its buildings and a Back card; Backspace steps back out of a category. Building keys work from anywhere.
do
	local CATS = {
		{ "def", "Defense", "tower", { wall = 1, gate = 1, gate2 = 1, tower = 1, tower1 = 1, torch = 1, beacon = 1, sappers = 1, spike = 1, spikes = 1, tar = 1, net = 1, lighthouse = 1, magetower = 1 } },
		{ "eco", "Economy", "farm", { farm = 1, forester = 1, storage = 1, market = 1, granary = 1, orchard = 1, port = 1, sawmill = 1, mine = 1, mill = 1, well = 1, bakery = 1, embassy = 1 } },
		{ "town", "Town", "house", {} },
		{ "land", "Land", "raise", { raise = 1, dig = 1, ramp = 1, terra_raise = 1, terra_lower = 1 } },
		{ "siege", "Siege", "ballista", { ballista = 1, trebuchet = 1 } },
	}
	local items = {}
	for t, l in pairs(BHK or {}) do items[#items + 1] = { l.Parent, t } end
	for k, b in pairs(TRAPB or {}) do items[#items + 1] = { b, k } end
	-- what no category names goes to Town, like the game's town list (house, barracks, guild, academy, tavern...)
	local catOf = {}
	for _, it in ipairs(items) do
		local c = "town"
		for _, C in ipairs(CATS) do if C[4][it[2]] then c = C[1] end end
		catOf[it[1]] = c
	end
	local catBtns = {}
	local back = button(list, UDim2.new(), UDim2.new(0, 84, 1, -12), "Back", 14, Color3.fromRGB(58, 62, 76))
	back.LayoutOrder = -100
	NUI.skinPlate(back)
	function BCATSET(c)
		BCAT = c
		for _, it in ipairs(items) do it[1].Visible = c ~= nil and catOf[it[1]] == c end
		for _, cb in ipairs(catBtns) do cb.b.Visible = c == nil and cb.n > 0 end
		back.Visible = c ~= nil
		list.CanvasPosition = Vector2.zero
	end
	back.MouseButton1Click:Connect(function() BCATSET(nil) end)
	for i, C in ipairs(CATS) do
		local n = 0
		for _, it in ipairs(items) do if catOf[it[1]] == C[1] then n += 1 end end
		local b = button(list, UDim2.new(), UDim2.new(0, 84, 1, -12), "", 13, Color3.fromRGB(222, 206, 170))
		b.LayoutOrder = -50 + i
		local st = b:FindFirstChildWhichIsA("UIStroke") if st then st.Color = Color3.fromRGB(120, 96, 56) st.Transparency = 0 st.Thickness = 2 end
		local inner = Instance.new("Frame"); inner.BackgroundColor3 = Color3.fromRGB(196, 178, 140); inner.BorderSizePixel = 0; inner.Position = UDim2.new(0, 5, 0, 5); inner.Size = UDim2.new(1, -10, 1, -30); inner.Parent = b
		ICONS.label(inner, C[3], UDim2.new(0.1, 0, 0.06, 0), UDim2.new(0.8, 0, 0.88, 0))
		label(b, UDim2.new(0, 4, 1, -22), UDim2.new(1, -8, 0, 18), C[2], 12, Color3.fromRGB(70, 50, 26))
		b.MouseButton1Click:Connect(function() BCATSET(C[1]) end)
		catBtns[#catBtns + 1] = { b = b, n = n }
		b:SetAttribute("Tip", "cat:" .. C[1])
	end
	BCATSET(nil)
end

-- BUILDTIPS + BUILDLOCK: the game's build menu (ui/build-menu.js): a card shows its TIPS lines in a tooltip by the pointer (one per kingdom
-- buildings add "Built: n / 1"); a card that cannot be laid now is dimmed (not enough resources) or locked with a padlock and its reason
-- (game construction.js UNIQB: one guild, academy, tavern and statue per kingdom). The TIPS table is the game's own, extracted from build-menu.js.
-- PADLOCK: the game's padlock of disabled buttons (ui/drawing.js drawLock, colour #9aa3b4), also used by the academy list
function PADLOCK(parent, pos, s)
	local f = Instance.new("Frame"); f.BackgroundTransparency = 1; f.Position = pos; f.Size = UDim2.new(0, s, 0, s); f.ZIndex = 8; f.Parent = parent
	local sh = Instance.new("Frame"); sh.BackgroundTransparency = 1; sh.Position = UDim2.new(0.24, 0, 0.04, 0); sh.Size = UDim2.new(0.52, 0, 0.62, 0); sh.ZIndex = 8; sh.Parent = f
	local ss = Instance.new("UIStroke"); ss.Color = Color3.fromRGB(154, 163, 180); ss.Thickness = math.max(2, s / 9); ss.Parent = sh
	local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0.5, 0); sc.Parent = sh
	local bd = Instance.new("Frame"); bd.BorderSizePixel = 0; bd.BackgroundColor3 = Color3.fromRGB(154, 163, 180); bd.Position = UDim2.new(0.1, 0, 0.42, 0); bd.Size = UDim2.new(0.8, 0, 0.56, 0); bd.ZIndex = 9; bd.Parent = f
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 2); bc.Parent = bd
	local kh = Instance.new("Frame"); kh.BorderSizePixel = 0; kh.BackgroundColor3 = Color3.fromRGB(40, 36, 44); kh.AnchorPoint = Vector2.new(0.5, 0.5); kh.Position = UDim2.new(0.5, 0, 0.5, 0); kh.Size = UDim2.new(0.18, 0, 0.42, 0); kh.ZIndex = 10; kh.Parent = bd
	return f
end
do
	local TIPS = 
{
	["convoy"] = { "Convoy", "Peasants carry gold, wood, stone or food", "to your partner's castle, then come back" },
	["jw"] = { "Cut wood", "Sends the selected peasants to the nearest trees" },
	["js"] = { "Quarry stone", "Sends the selected peasants to the nearest rocks" },
	["jg"] = { "Mine gold", "Sends the selected peasants to the nearest gold" },
	["jf"] = { "Farm", "One selected peasant works the nearest free farm" },
	["jr"] = { "Build and repair", "Sends the selected peasants to the nearest building site", "or damaged building" },
	["repair"] = { "Repair", "Peasants fix the selected building", "Costs part of its wood / stone / gold" },
	["agg"] = { "Aggressive [1]", "Chase and attack every enemy in sight" },
	["def"] = { "Defensive [2]", "Strike what is in reach, never chase", "Walk back to the post if pushed away" },
	["hold"] = { "Halt [3]", "Hold position: never move, only strike", "enemies within weapon range" },
	["stop"] = { "Stop [4]", "Cancel current orders and stay here" },
	["work"] = { "Gather", "Send these peasants back to work now" },
	["movec"] = { "Move castle", "Relocate your castle up to 40 tiles away", "Costs 100 gold, 150 wood" },
	["rotate"] = { "Rotate [R]", "Turns the selected building 90 degrees", "The castle door turns with it" },
	["academy"] = { "Academy", "2x2 school: all research is bought here.", "Select it to open the research menu" },
	["market"] = { "Market", "2x2 trading post: select it to sell", "wood, stone or food for gold, or buy them" },
	["forester"] = { "Forester's hut", "2x2 log cabin: its peasant plants saplings", "around it; they grow into trees (wood)" },
	["guild"] = { "Builders' guild", "2x2 workshop: select it to choose how many", "peasants build, repair and reshape the land" },
	["scout"] = { "Scout", "Fast and fragile, sees very far", "Trained at the barracks" },
	["dog"] = { "War dogs", "A pack of three fast biters", "Cheap, fragile, they run the stragglers down" },
	["engineer"] = { "Engineer", "Repairs nearby buildings fast", "Trained at the castle" },
	["envoy"] = { "Envoy", "Send to a rebel camp: tribute of gold and food, once per camp", "Needs an embassy" },
	["observatory"] = { "Observatory", "2x2 tower with a telescope: you see", "far over the land around it" },
	["granary"] = { "Granary", "2x2 food store on stilts:", "+4 population limit" },
	["bell"] = { "Alarm bell", "2x2 bell frame: troops around it", "attack 15% faster" },
	["sanctuary"] = { "Sanctuary", "2x2 chapel: troops around it", "slowly heal", "The dragon mends here and returns sooner" },
	["beacon"] = { "Watch beacon", "2x2 tower with a living flame: a wide", "light at night, and a far view" },
	["orchard"] = { "Orchard", "2x2 apple grove: a trickle of food", "without a peasant" },
	["mill"] = { "Mill", "Doubles the harvest of the farms nearby", "One mill serves the farms within 16 tiles" },
	["well"] = { "Well", "Farms within 8 tiles bring 10% more food" },
	["fountain"] = { "Fountain", "The heart of the kingdom square" },
	["bench"] = { "Bench", "A seat for the square" },
	["lamppost"] = { "Street lamp", "Lights the road around it at night" },
	["hedge"] = { "Hedge", "A low green border" },
	["flowerbed"] = { "Flower bed", "Flowers in a little frame" },
	["bakery"] = { "Bakery", "Bakes the grain into bread: every farm brings 20% more food", "Two bakeries at most count" },
	["tavern"] = { "Tavern", "Good cheer: peasants work a fifth faster", "One per kingdom" },
	["mine"] = { "Mine", "Stone from the rock, without a peasant", "Must stand by rock or a cliff" },
	["statue"] = { "Statue of the King", "Soldiers within 12 tiles take less damage", "One per kingdom" },
	["sawmill"] = { "Sawmill", "Wood without a peasant", "2 for each forester's hut within 16 tiles" },
	["lighthouse"] = { "Lighthouse", "A great light: it lights the night far around", "and burns the veil back" },
	["magetower"] = { "Mage tower", "A slow bolt that fells the strongest", "and scatters the crowd around it" },
	["stable"] = { "Stable", "The King rides out of combat: twice as fast", "Knights can be made riders here: fast, deadly to scouts" },
	["port"] = { "Fishing port", "Food from the sea, without a peasant", "Must stand by the water" },
	["forge"] = { "Royal forge", "2x2 smithy: all your troops", "deal 8% more damage" },
	["embassy"] = { "Embassy", "2x2 hall for rebel envoys: tribute", "and caravans bring 50% more" },
	["warroom"] = { "War room", "2x2 map hall: your barracks", "train units 15% faster" },
	["sappers"] = { "Sappers' workshop", "2x2 workshop: buildings around it", "slowly repair themselves" },
	["torch"] = { "Torch", "Cheap light: at night whatever stands", "outside the light is hurt by the dark" },
	["rallyc"] = { "Rally", "Click the map: new peasants walk there;", "on a tree, rock or gold they start working it" },
	["house"] = { "House [0]", "2x2 cottage: +6 population", "Your castle alone supports 18" },
	["rally"] = { "Rally", "Click the map: new soldiers from", "barracks walk there by themselves" },
	["steel"] = { "Steel weapons", "Research (60 s): soldiers hit", "another 20% harder", "Needs Iron weapons" },
	["mail"] = { "Chain mail", "Research (70 s): your side takes", "another 15% less damage", "Needs Plate armor" },
	["tools"] = { "Better tools", "Research (30 s): peasants gather", "33% faster" },
	["logi"] = { "Logistics", "Research (35 s): peasants carry", "50% more in each load" },
	["district"] = { "District", "A house, a farm and a storage in one placement", "Each one is paid and built as usual" },
	["stair"] = { "Stairs", "Steps up this wall: 2 more places on its walk", "Spearmen climb it too - 20 wood" },
	["reinforce"] = { "Reinforced stone", "60% more life for this wall, gate or tower", "Wall 45 stone 10 gold, gate 100 stone 25 gold, tower 200 stone 40 gold", "Needs Bastion walls" },
	["ammo"] = { "Ammunition", "Stones, or fire pots: 2 wood a shot, a quarter less damage, a wider blast and the dead burn" },
	["move"] = { "Move", "Take it down and place it again elsewhere", "All it cost comes back; it is built anew" },
	["merc"] = { "Mercenaries", "Three knights fight for you until the next wave is beaten", "Once per wave" },
	["harvest"] = { "Crop rotation", "Research (40 s): farms yield 50% more food" },
	["fletch"] = { "Fletching", "Research (45 s): archers +25%,", "towers +40% damage" },
	["fire"] = { "Fire arrows", "Research (50 s, after Fletching): archers set", "zombies on fire, they burn for 3 seconds" },
	["era"] = { "Iron age", "Research (70 s, after Steel weapons or Chain mail): your units", "hit 10% harder and buildings slowly mend" },
	["oil"] = { "Boiling oil", "Research (55 s, after Bastion walls): walls, gates", "and towers scald zombies next to them" },
	["spike"] = { "Spike trap", "Passable: zombies standing on it are hurt", "every half second until the spikes break" },
	["tar"] = { "Tar pool", "Zombies wade through it at half speed", "A fire arrow sets it alight: it burns them for 6 s" },
	["net"] = { "Net trap", "Holds a zombie still for 2 s", "Six catches before it tears" },
	["bastion"] = { "Bastion walls", "Research (60 s): buildings take", "28% less damage", "Needs Masonry" },
	["tier"] = { "Building tier [L]", "Choose wood or stone for what you build", "Stone needs Masonry" },
	["demolish"] = { "Demolish [P]", "Click a building: peasants tear it down", "and you recover 100% of its cost" },
	["storage"] = { "Storage [K]", "2x2 depot: peasants drop wood, stone", "and gold here: build it next to resources" },
	["ramp"] = { "Ramp [I]", "Places a ramp block that climbs 1 level", "[R] turns it - peasants build it (free)" },
	["farm"] = { "Farm [J]", "2x2 field worked by one peasant:", "+6 food every 6 s while he farms it" },
	["iron"] = { "Iron weapons", "Research (40 s): your soldiers", "and towers hit 25% harder" },
	["plate"] = { "Plate armor", "Research (50 s): your side takes", "22% less damage" },
	["drill"] = { "Drill training", "Research (35 s): units are trained", "25% faster, at the castle or barracks" },
	["peasant"] = { "Peasant", "Select, then right-click a tree, rock", "or gold to harvest it. Click a building to repair" },
	["knight"] = { "Knight", "Tough melee fighter" },
	["spearman"] = { "Spearman", "Cheap line holder with a long spear", "Strikes over the front rank", "Hits brutes and bosses 60% harder" },
	["archer"] = { "Archer", "Ranged attacker", "Right-click a wall, gate or tower", "to garrison it for more range" },
	["bannerman"] = { "Bannerman", "Heals nearby allies in a wide area", "and speeds up their attacks", "Keep him behind the line" },
	["captain"] = { "Captain", "Allies within 8 tiles hit 25% harder", "and take 20% less damage" },
	["king"] = { "King Naraige", "Summoned at the castle with his 2 royal guards - one king only", "His sword cuts through the horde; allies within 10 tiles", "hit 35% harder and take 20% less damage" },
	["guard"] = { "Royal guard", "A new halberdier to escort the king (2 at most)", "Long reach, sweeps several zombies at once" },
	["stoneup"] = { "Upgrade to stone", "Rebuilds this building in stone:", "twice the hit points", "Needs Masonry" },
	["upgtool"] = { "Stone upgrade tool", "Click or drag over wooden buildings", "to rebuild them in stone (walls...)" },
	["cannon"] = { "Cannon", "Field gun pushed by a crew of 2 (2 population)", "Its cannonballs blast whole groups of zombies", "Slow, and weak up close. Needs Masonry" },
	["barracks"] = { "Barracks [C]", "2x2 building, click it to select", "Units trained while it is selected", "come out of it, 35% faster" },
	["upgrade"] = { "Masonry [G]", "Research (45 s): every wooden building,", "castle included, becomes stone", "New buildings are stone afterwards" },
	["wall"] = { "Wooden wall", "Cheap and links to its neighbours", "Upgrade it to stone later" },
	["gate"] = { "Wooden gate", "12 tiles long. R rotates it", "Your units pass, zombies must break it" },
	["gate2"] = { "Double gate", "16 tiles long, a passage twice as wide", "Half as strong again. R rotates it" },
	["tower"] = { "Wooden tower", "Long range: volleys of 9 arrows", "Lights the night. Archers garrison (3)" },
	["tower1"] = { "Corner tower", "A tower of one cell, laid in the line", "of the walls where two of them meet" },
	["ballista"] = { "Ballista [B]", "Click a finished tower to mount it", "Pierces a whole line of zombies" },
	["trebuchet"] = { "Trebuchet [T]", "Click a finished tower to mount it", "Huge range, boulders crush a crowd" },
	["raise"] = { "Raise ground [Y]", "Paint tiles: idle or selected peasants", "raise them by 1 block (free)", "Click a marked tile again to cancel" },
	["dig"] = { "Dig ground [U]", "Paint tiles: peasants lower them by 1", "and give back 2 stone each" },
	["form"] = { "Formation [V]", "Cycles None / Line / Block / Wedge / Ring", "Used when you move 3+ selected soldiers" },
	["idle"] = { "Idle peasants [.]", "Selects peasants with no job", "and centers the camera on them" },
	["path"] = { "Path", "Faster travel", "Click or drag to paint" },
	["army"] = { "Select army", "Selects all fighters" },
	["rb+"] = { "Add a builder", "A peasant who only builds new buildings", "and demolishes; he waits at the guild" },
	["rb-"] = { "Remove a builder", "He goes back to gathering" },
	["rr+"] = { "Add a repairer", "Repairs damaged buildings by himself (uses", "resources); stays out at night for the walls" },
	["rr-"] = { "Remove a repairer", "He goes back to gathering" },
	["rt+"] = { "Add a terraformer", "Digs, raises and builds the ramps you order;", "the other peasants keep gathering" },
	["rt-"] = { "Remove a terraformer", "He goes back to gathering" },
	["mode"] = { "Mouse mode", "Select: drag draws a box", "Pan: drag moves the camera" },
	["cat:def"] = { "Defense", "Walls, gates, towers, traps and lights", "Wood row on top, stone row below" },
	["cat:siege"] = { "Siege", "Ballista and trebuchet" },
	["cat:eco"] = { "Economy", "Farms, forester hut, storage, market" },
	["cat:town"] = { "Town", "Houses, barracks, builders guild, academy" },
	["cat:land"] = { "Land", "Paths, raise and dig ground, ramps" },
}
	local UNIQB = { guild = "Guild", academy = "Academy", tavern = "Tavern", statue = "Statue of the King" }
	local WHY, BUILT = {}, {}
	-- the tooltip: a dark plate with a gold rim above the pointer, title in gold, the reason of a lock in red
	local tip = Instance.new("Frame")
	tip.BackgroundColor3 = Color3.fromRGB(16, 18, 26); tip.BackgroundTransparency = 0.08; tip.BorderSizePixel = 0
	tip.AutomaticSize = Enum.AutomaticSize.XY; tip.Size = UDim2.new(); tip.AnchorPoint = Vector2.new(0, 1); tip.Visible = false; tip.ZIndex = 50; tip.Parent = gui
	do
		local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(200, 160, 70); s.Thickness = 1.5; s.Parent = tip
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = tip
		local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 8); p.PaddingRight = UDim.new(0, 8); p.PaddingTop = UDim.new(0, 5); p.PaddingBottom = UDim.new(0, 6); p.Parent = tip
		local l = Instance.new("UIListLayout"); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Padding = UDim.new(0, 1); l.Parent = tip
	end
	local tipK, tipB
	local function show(k, b)
		local T = TIPS[k]
		if not T then tip.Visible = false return end
		for _, c in ipairs(tip:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
		local L2 = table.clone(T)
		if L2[#L2] == "" then L2[#L2] = nil end
		if UNIQB[k] then L2[#L2 + 1] = "Built: " .. (BUILT[k] or 0) .. " / 1" end
		if WHY[k] then L2[#L2 + 1] = WHY[k] end
		for i, s in ipairs(L2) do
			local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.AutomaticSize = Enum.AutomaticSize.XY; l.Size = UDim2.new()
			l.FontFace = NUI.BODYB; l.TextSize = (i == 1) and 16 or 14; l.LayoutOrder = i; l.ZIndex = 51
			l.TextColor3 = (i == 1) and Color3.fromRGB(255, 224, 138) or ((s == WHY[k]) and Color3.fromRGB(255, 138, 106)) or Color3.fromRGB(232, 232, 238)
			l.Text = s; l.Parent = tip
		end
		tipK, tipB = k, b
		tip.Visible = true
	end
	local function hide(k) if tipK == k then tip.Visible = false; tipK, tipB = nil, nil end end
	RunService.RenderStepped:Connect(function()
		if not tip.Visible then return end
		if not (tipB and tipB.Parent and tipB.Visible and list.Visible) then tip.Visible = false; tipK, tipB = nil, nil return end
		local m = UIS:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
		local w = tip.AbsoluteSize.X
		tip.Position = UDim2.fromOffset((m.X + 16 + w > gui.AbsoluteSize.X) and (m.X - 12 - w) or (m.X + 16), m.Y - 10)
	end)
	-- every card and category card of the Build tab carries its TIPS key (attribute Tip); the building cards also get their lock
	local cards = {}
	for _, b in ipairs(list:GetChildren()) do
		local k = b:IsA("GuiButton") and b:GetAttribute("Tip")
		if k and k ~= "" then
			b.MouseEnter:Connect(function() show(k, b) end)
			b.MouseLeave:Connect(function() hide(k) end)
			if CFG.BUILD[k] then
				local dim = Instance.new("Frame"); dim.BackgroundColor3 = Color3.new(0, 0, 0); dim.BackgroundTransparency = 0.55; dim.BorderSizePixel = 0; dim.Size = UDim2.fromScale(1, 1); dim.ZIndex = 5; dim.Visible = false; dim.Parent = b
				local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0, 3); dc.Parent = dim
				-- the lock is a button over the card: a click on it says why instead of starting the placement
				local lk = Instance.new("TextButton"); lk.Text = ""; lk.AutoButtonColor = false; lk.BackgroundTransparency = 1; lk.Size = UDim2.fromScale(1, 1); lk.ZIndex = 6; lk.Visible = false; lk.Parent = b
				PADLOCK(lk, UDim2.new(0.5, -12, 0.3, -12), 24)
				local why = label(lk, UDim2.new(0, 3, 1, -23), UDim2.new(1, -6, 0, 19), "", 11, Color3.fromRGB(255, 138, 106))
				why.ZIndex = 7; why.BackgroundTransparency = 0.2; why.BackgroundColor3 = Color3.fromRGB(30, 24, 20)
				lk.MouseButton1Click:Connect(function() if WHY[k] then showToast(WHY[k]) end end)
				lk.MouseEnter:Connect(function() show(k, b) end)
				lk.MouseLeave:Connect(function() hide(k) end)
				cards[#cards + 1] = { k = k, dim = dim, lk = lk, why = why }
			end
		end
	end
	-- twice a second while the Build tab is open: what stands (one per kingdom) and what the stock affords
	task.spawn(function()
		while true do
			task.wait(0.5)
			if list.Visible then
				table.clear(BUILT)
				for _, m in ipairs(FS:GetChildren()) do local t = m:GetAttribute("Type") if t and UNIQB[t] then BUILT[t] = (BUILT[t] or 0) + 1 end end
				local R = { g = State:GetAttribute("G") or 0, w = State:GetAttribute("W") or 0, s = State:GetAttribute("S") or 0, f = State:GetAttribute("F") or 0 }
				for _, c in ipairs(cards) do
					local d = CFG.BUILD[c.k]
					local why = (UNIQB[c.k] and (BUILT[c.k] or 0) > 0) and ("Only one " .. UNIQB[c.k] .. " per kingdom") or nil
					local poor = false
					for r, v in pairs(d.cost or {}) do if (R[r] or 0) < v then poor = true end end
					WHY[c.k] = why
					c.lk.Visible = why ~= nil
					c.why.Text = why and "One per kingdom" or ""
					c.dim.Visible = why ~= nil or poor
				end
			end
		end
	end)
end

-- tabs of the bottom panel, as in the game: Train, Build, Command
local tabLists = { Build = list }
local function mkList()
	local l = Instance.new("ScrollingFrame")
	l.Position, l.Size = list.Position, list.Size
	l.BackgroundTransparency = 1; l.BorderSizePixel = 0; l.ScrollBarThickness = 6
	l.ScrollingDirection = Enum.ScrollingDirection.X; l.AutomaticCanvasSize = Enum.AutomaticSize.X; l.CanvasSize = UDim2.new()
	l.Visible = false; l.Parent = bar
	local ly = Instance.new("UIListLayout"); ly.FillDirection = Enum.FillDirection.Horizontal; ly.Padding = UDim.new(0, 6); ly.Parent = l
	return l
end
tabLists.Train = mkList()
tabLists.Command = mkList()
for i, t in ipairs(CFG.TRAIN_ORDER) do
	local d = CFG.UNITS[t]
	-- TRAINCARD: the game's card: the unit itself, its cost with stock icons
	local b = button(tabLists.Train, UDim2.new(), UDim2.new(0, 84, 1, -12), "", 13, Color3.fromRGB(222, 206, 170))
	b.LayoutOrder = i
	do
		local st = b:FindFirstChildWhichIsA("UIStroke") if st then st.Color = Color3.fromRGB(120, 96, 56) st.Transparency = 0 st.Thickness = 2 end
		local inner = Instance.new("Frame"); inner.BackgroundColor3 = Color3.fromRGB(196, 178, 140); inner.BorderSizePixel = 0; inner.Position = UDim2.new(0, 5, 0, 5); inner.Size = UDim2.new(1, -10, 1, -30); inner.Parent = b
		local vp = Instance.new("ViewportFrame"); vp.BackgroundTransparency = 1; vp.Size = UDim2.fromScale(1, 1); vp.Ambient = Color3.fromRGB(235, 235, 235); vp.LightColor = Color3.fromRGB(255, 255, 255); vp.LightDirection = Vector3.new(0.3, -1, 0.6); vp.Parent = inner
		local vc = Instance.new("Camera"); vc.FieldOfView = 30; vc.Parent = vp; vp.CurrentCamera = vc
		local nm = label(inner, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 1, 0), d.name or t, 13, Color3.fromRGB(60, 44, 24))
		-- the game's card shows the unit's own pixel icon (ui/icons.js IC.<type>)
		do
			local il = ICONS.label(inner, t, UDim2.new(0.08, 0, 0.04, 0), UDim2.new(0.84, 0, 0.92, 0))
			task.spawn(function() if ICONS.content(t) then nm.Visible = false vp:Destroy() else il:Destroy() end end)
		end
		local hk = label(b, UDim2.new(0, 4, 0, 2), UDim2.new(0, 14, 0, 12), tostring(i), 11, Color3.fromRGB(80, 60, 30), Enum.TextXAlignment.Left)
		TCARDS = TCARDS or {}
		table.insert(TCARDS, { b = b, at = d.at, hk = hk, t = t })
		local row = Instance.new("Frame"); row.BackgroundTransparency = 1; row.Position = UDim2.new(0, 4, 1, -22); row.Size = UDim2.new(1, -8, 0, 18); row.Parent = b
		local ly = Instance.new("UIListLayout"); ly.FillDirection = Enum.FillDirection.Horizontal; ly.Padding = UDim.new(0, 3); ly.VerticalAlignment = Enum.VerticalAlignment.Center; ly.HorizontalAlignment = Enum.HorizontalAlignment.Center; ly.SortOrder = Enum.SortOrder.LayoutOrder; ly.Parent = row
		local ord = 0
		for _, k in ipairs({ "g", "w", "s", "f" }) do
			local v = (d.cost or {})[k]
			if v and v > 0 then
				ord += 1
				local ic = ICONS.label(row, ({ g = "coin", w = "wood", s = "stone", f = "food" })[k], UDim2.new(), UDim2.new(0, 12, 0, 12)); ic.LayoutOrder = ord
				ord += 1
				local l = label(row, UDim2.new(), UDim2.new(0, 0, 1, 0), tostring(v), 11, Color3.fromRGB(70, 50, 26)); l.AutomaticSize = Enum.AutomaticSize.X; l.LayoutOrder = ord
			end
		end
		-- the unit model: a copy of one of the kingdom's own looks once one exists
		task.spawn(function()
			while vp.Parent do
				local looks = workspace:FindFirstChild("NaranxiaUnitLooks")
				local src
				if looks then for _, m in ipairs(looks:GetChildren()) do if m:IsA("Model") and (m:GetAttribute("Type") == t or m.Name == t) then src = m break end end end
				if src then
					local ok, cl = pcall(function() local a = src.Archivable src.Archivable = true local x = src:Clone() src.Archivable = a return x end)
					if ok and cl then
						for _, x in ipairs(cl:GetDescendants()) do if x:IsA("BillboardGui") or x:IsA("Script") or x:IsA("LocalScript") or x:IsA("Sound") then x:Destroy() end end
						cl:PivotTo(CFrame.new())
						cl.Parent = vp
						local cf, sz = cl:GetBoundingBox()
						-- the head and shoulders, turned to face the viewer (game: head icons)
						local head = cf.Position + Vector3.new(0, sz.Y * 0.28, 0)
						local h = math.max(sz.Y * 0.5, 1)
						local fwd = -cl:GetPivot().LookVector
						vc.CFrame = CFrame.lookAt(head + (fwd + Vector3.new(0.45, 0.25, 0)).Unit * h * 2.6, head)
						nm.Visible = false
						break
					end
				end
				task.wait(2)
			end
		end)
	end
	-- TRAINGO: the card's click (Shift + click trains five, like the game), also called by the unit's key
	TRAINGO = TRAINGO or {}
	TRAINGO[t] = function(times)
		local best
		for _, m in ipairs(FS:GetChildren()) do
			if m:GetAttribute("Type") == d.at and (m:GetAttribute("Built") or 0) >= 1 then
				if not best or #(m:GetAttribute("Queue") or "") < #(best:GetAttribute("Queue") or "") then best = m end
			end
		end
		if best then for _ = 1, times or 1 do Cmd:FireServer("train", best:GetAttribute("Id"), t) end else showToast("Build a " .. ((CFG.BUILD[d.at] and CFG.BUILD[d.at].name) or d.at):lower() .. " first") end
	end
	b.MouseButton1Click:Connect(function() TRAINGO[t]((UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) and 5 or 1) end)
end
-- the Train bar lists what the kingdom's buildings can train (game: only units of standing buildings)
task.spawn(function()
	while true do
		local have = {}
		for _, m in ipairs(FS:GetChildren()) do if (m:GetAttribute("Built") or 0) >= 1 then have[m:GetAttribute("Type")] = true end end
		local n = 0
		local only = SELBTYPE
		if only then local any = false for _, tc in ipairs(TCARDS or {}) do if tc.at == only then any = true end end if not any then only = nil end end
		for _, tc in ipairs(TCARDS or {}) do
			local on = have[tc.at] == true and (not only or tc.at == only)
			tc.b.Visible = on
			if on then n += 1 tc.hk.Text = (NXP and NXP.KDEF[tc.t]) and NXP.disp(tc.t) or "" end
		end
		task.wait(only ~= LASTONLY and 0.05 or 0.3)
		LASTONLY = only
	end
end)
local CMDS = {
	{ "Army", function()
		clearSelFn()
		for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and m:GetAttribute("Type") ~= "peasant" then addSelFn(m) end end
	end },
	{ "Peasants", function()
		clearSelFn()
		for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and m:GetAttribute("Type") == "peasant" then addSelFn(m) end end
	end },
	{ "King", function()
		clearSelFn()
		for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and m:GetAttribute("Type") == "king" then addSelFn(m) end end
	end },
	{ "Call the wave", function() Cmd:FireServer("callwave") end },
}
for i, cdef in ipairs(CMDS) do
	local b = button(tabLists.Command, UDim2.new(), UDim2.new(0, 112, 1, -12), cdef[1], 14, Color3.fromRGB(58, 62, 76))
	b.LayoutOrder = i
	NUI.skinPlate(b)
	b.MouseButton1Click:Connect(function() if clearSelFn then cdef[2]() end end)
end
local tabBtns = {}
local function showTab(name)
	for k, l in pairs(tabLists) do l.Visible = (k == name) end
	lp:SetAttribute("KingCam", true) -- HERO: the top view of the Build tab is gone
	for k, b in pairs(tabBtns) do b.BackgroundColor3 = (k == name) and Color3.fromRGB(40, 46, 70) or Color3.fromRGB(24, 26, 34); b.TextColor3 = (k == name) and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 160); b:SetAttribute("PlateKind", (k == name) and "tabon" or "taboff") end
end
for i, name in ipairs({ "Train", "Build", "Command" }) do
	local b = button(gui, UDim2.new(0, 14 + (i - 1) * 140, 1, -160), UDim2.new(0, 134, 0, 30), name, 15, Color3.fromRGB(24, 26, 34))
	b.Font = Enum.Font.Arcade
	NUI.skinPlate(b, "taboff")
	-- TABICONS: each tab has its icon, like the game's tab strip
	b.Text = "     " .. name
	pixIcon(b, ({ Train = "p", Build = "w", Command = "s" })[name], 10, 8, 14)
	tabBtns[name] = b
	b.MouseButton1Click:Connect(function() showTab(name) end)
end
local TABORDER, curTab = { "Train", "Build", "Command" }, "Train"
do
	local pg = button(gui, UDim2.new(0, 14 + 3 * 140, 1, -156), UDim2.new(0, 50, 0, 22), "PgDn", 12, Color3.fromRGB(40, 46, 70))
	PGDNB = pg
	pg.Font = Enum.Font.Arcade
	NUI.skinPlate(pg)
	local function nextTab() local i = table.find(TABORDER, curTab) or 1 curTab = TABORDER[i % 3 + 1] showTab(curTab) end
	-- PageUp: the tab before (desktop.js cycleTab -1)
	TABPREV = function() local i = table.find(TABORDER, curTab) or 1 curTab = TABORDER[(i - 2) % 3 + 1] showTab(curTab) end
	pg.MouseButton1Click:Connect(nextTab)
	UIS.InputBegan:Connect(function(io, gp) if not gp and io.KeyCode == Enum.KeyCode.PageDown and not lp:GetAttribute("Title") then nextTab() end end)
	for _, n in ipairs(TABORDER) do tabBtns[n].MouseButton1Click:Connect(function() curTab = n end) end
end
showTab("Train")
-- a selected building that trains: Train shows its units and the Build tab steps aside (game: Former / Commandement)
do
	local last
	game:GetService("RunService").Heartbeat:Connect(function()
		local t = SELBTYPE
		local trains = false
		if t then for _, ut in ipairs(CFG.TRAIN_ORDER) do if CFG.UNITS[ut].at == t then trains = true break end end end
		local key = trains and t or nil
		if key == last then return end
		last = key
		local bb = tabBtns.Build
		if key then
			bb.Visible = false
			tabBtns.Command.Position = UDim2.new(0, 14 + 140, 1, -160)
			if PGDNB then PGDNB.Position = UDim2.new(0, 14 + 2 * 140, 1, -156) end
			curTab = "Train" showTab("Train")
		else
			bb.Visible = true
			tabBtns.Command.Position = UDim2.new(0, 14 + 2 * 140, 1, -160)
			if PGDNB then PGDNB.Position = UDim2.new(0, 14 + 3 * 140, 1, -156) end
		end
	end)
end

-- selection panel
local panel = frame(gui, UDim2.new(0, 660, 1, -262), UDim2.new(0, 330, 0, 252))
local pTitle = label(panel, UDim2.new(0, 10, 0, 6), UDim2.new(1, -20, 0, 24), "", 18, GOLD, Enum.TextXAlignment.Left)
local pInfo = label(panel, UDim2.new(0, 10, 0, 30), UDim2.new(1, -20, 0, 44), "", 14, Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
pInfo.TextYAlignment = Enum.TextYAlignment.Top
local pBtns = Instance.new("Frame"); pBtns.Position, pBtns.Size = UDim2.new(0, 8, 0, 78), UDim2.new(1, -16, 1, -86); pBtns.BackgroundTransparency = 1; pBtns.Parent = panel
pBtns.ChildAdded:Connect(function(c) if c:IsA("TextButton") then task.defer(function() NUI.skinPlate(c, c.Text == "Demolish" and "bad" or "rest") end) end end)
local grid = Instance.new("UIGridLayout"); grid.CellSize = UDim2.new(0, 101, 0, 32); grid.CellPadding = UDim2.new(0, 4, 0, 4); grid.Parent = pBtns
panel.Visible = false

-- the game over's actions (hud.js tier 3): Play again (green; Rematch in co-op) and Title Screen under it
local over = frame(gui, UDim2.new(0.5, -200, 0.5, 168), UDim2.new(0, 400, 0, 106), Color3.fromRGB(40, 10, 14), 1)
for _, c in ipairs(over:GetChildren()) do if c:IsA("UIStroke") then c:Destroy() end end
local restartB = button(over, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 48), #Players:GetPlayers() > 1 and "Rematch" or "Play again", 20, Color3.fromRGB(60, 150, 50))
NUI.skinPlate(restartB, "ok")
do
	local tb = button(over, UDim2.new(0, 0, 0, 60), UDim2.new(1, 0, 0, 44), "Title Screen", 18, Color3.fromRGB(40, 44, 56))
	NUI.skinPlate(tb, "rest")
	tb.MouseButton1Click:Connect(function() lp:SetAttribute("QuitTitle", true) end)
end
restartB.MouseButton1Click:Connect(function() Cmd:FireServer("restart") end)
over.Visible = false
-- HERO (revamp): the players command nothing. The build bar, the tabs, the selection panel, the wave call and the pause and speed
-- plates go into a hidden frame (globals: this script is close to its 200 locals)
HERO = true
HEROHID = Instance.new("Frame")
HEROHID.Name = "HeroHidden"; HEROHID.Visible = false; HEROHID.Size = UDim2.new(); HEROHID.Parent = gui
bar.Parent = HEROHID; panel.Parent = HEROHID; wv.Parent = HEROHID; pauseB.Parent = HEROHID; spdB.Parent = HEROHID
-- KIDS: a hero spends nothing: the stock row (gold, wood, stone, food, hearts, population, the dead) and the old wave / clock / season row
-- leave the top bar. NaranxiaKids draws the wave, the clock, the castle's life and his kills at the top centre. The name and the menu,
-- guide, settings and sound plates stay.
RESROW.Parent = HEROHID; MIDROW.Parent = HEROHID
for _, b in pairs(tabBtns) do b.Parent = HEROHID end
if PGDNB then PGDNB.Parent = HEROHID end

-- HELPSTRIP: the game's hint strip, top centre under the King's orders
local help = label(gui, UDim2.new(0, 372, 0, 138), UDim2.new(0, 0, 0, 28), "", 15, Color3.fromRGB(235, 235, 235))
help.AutomaticSize = Enum.AutomaticSize.X
help.BackgroundTransparency = 0.25; help.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
do local p = Instance.new("UIPadding") p.PaddingLeft = UDim.new(0, 14) p.PaddingRight = UDim.new(0, 14) p.Parent = help end
help.TextStrokeTransparency = 1
-- the game says it once, for 7 s, the first time the King's view opens (input/king-view.js), then the strip goes
help.Text = "Keys walk your hero, hold left click to strike, right-drag turns the view, 1 to 4 use your abilities"
help.Visible = false
do
	local told = false
	local function tell()
		if HERO or told or not lp:GetAttribute("KingCam") or lp:GetAttribute("Title") or lp:GetAttribute("Picking") or lp:GetAttribute("Help") == false then return end
		told = true
		help.Visible = true
		task.delay(7, function() help.Visible = false end)
	end
	lp:GetAttributeChangedSignal("KingCam"):Connect(tell)
	lp:GetAttributeChangedSignal("Title"):Connect(tell)
	lp:GetAttributeChangedSignal("Picking"):Connect(tell)
end

-- ===== camera =====
while not State:GetAttribute("Ready") do
	ban.Text = State:GetAttribute("Banner") or "Loading..."
	task.wait(0.2)
end
local cp = State:GetAttribute("CastlePos") or Vector3.new()
-- game (camera.js resetCamera): on the castle, pitch 0.92, 62 tiles back, far enough to see the castle and the first buildings
local focus = Vector3.new(cp.X, cp.Y, cp.Z)
local yaw, pitch, dist = 0, 0.92, 248
State:GetAttributeChangedSignal("CastlePos"):Connect(function() local p = State:GetAttribute("CastlePos") if p then focus = Vector3.new(p.X, p.Y, p.Z) yaw, pitch, dist = 0, 0.92, 248 end end)
cam.CameraType = Enum.CameraType.Scriptable
UIS.InputChanged:Connect(function(io, gpe)
	-- the wheel (desktop.js): zoom (inverted by the option), Shift turns the building being placed, Ctrl turns the camera, Alt tilts it
	if io.UserInputType == Enum.UserInputType.MouseWheel and not gpe then
		local z = io.Position.Z
		if lp:GetAttribute("P_iz") then z = -z end
		if UIS:IsKeyDown(Enum.KeyCode.LeftShift) and placing then placeRot = (placeRot + (z > 0 and 1 or 3)) % 4
		elseif UIS:IsKeyDown(Enum.KeyCode.LeftControl) then yaw += (z > 0) and -0.12 or 0.12
		elseif UIS:IsKeyDown(Enum.KeyCode.LeftAlt) then pitch = math.clamp(pitch + ((z > 0) and 0.05 or -0.05), math.rad(20), math.rad(85))
		else dist = math.clamp(dist * (z > 0 and 0.88 or 1.14), 14, 520) end
	end
end)

-- ===== selection =====
local selected = {}
local boxes = {}
local function clearSel()
	for _, b in pairs(boxes) do b:Destroy() end
	selected, boxes = {}, {}
end
local addSel
clearSelFn = function() clearSel() end
addSelFn = function(m) addSel(m) end
function addSel(m)
	if boxes[m] then return end
	selected[#selected + 1] = m
	if _G.NxSnd then _G.NxSnd("select") end
	local sb = Instance.new("SelectionBox")
	sb.Adornee = m
	sb.LineThickness = 0.08
	sb.Color3 = (m:GetAttribute("Kind") == "Building") and GOLD or (lp:GetAttribute("P_cb") and Color3.fromRGB(140, 196, 255) or Color3.fromRGB(90, 255, 120))
	sb.SurfaceTransparency = 1
	sb.Parent = gui
	boxes[m] = sb
end
local function modelOf(inst)
	while inst and inst.Parent do
		if inst.Parent == FU or inst.Parent == FS or inst.Parent == FN then return inst end
		inst = inst.Parent
	end
end
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
local function mouseHit()
	local m = UIS:GetMouseLocation()
	local r = cam:ViewportPointToRay(m.X, m.Y)
	rayP.FilterDescendantsInstances = { ghost }
	return workspace:Raycast(r.Origin, r.Direction * 3000, rayP)
end
local selRect = Instance.new("Frame")
selRect.BackgroundColor3 = Color3.fromRGB(90, 255, 120); selRect.BackgroundTransparency = 0.8; selRect.BorderSizePixel = 0; selRect.Visible = false
local SELGUI = Instance.new("ScreenGui"); SELGUI.Name = "NaranxiaSel"; SELGUI.ResetOnSpawn = false; SELGUI.IgnoreGuiInset = true; SELGUI.DisplayOrder = 5; SELGUI.Parent = lp:WaitForChild("PlayerGui")
selRect.Parent = SELGUI
local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(90, 255, 120); st.Parent = selRect
local dragStart

local function myUnits(sel)
	local ids = {}
	for _, m in ipairs(sel) do
		if m.Parent and m:GetAttribute("Kind") == "Unit" and m:GetAttribute("Team") == "player" then ids[#ids + 1] = m:GetAttribute("Id") end
	end
	return ids
end

UIS.InputBegan:Connect(function(io, gpe)
	if gpe or HERO then return end -- HERO: nothing is selected, placed or ordered
	if lp:GetAttribute("Dragon") and (io.UserInputType == Enum.UserInputType.MouseButton1 or io.UserInputType == Enum.UserInputType.MouseButton2) then return end
	if io.UserInputType == Enum.UserInputType.MouseButton1 then
		if placing == "demolish" then
			-- demolish mode (key P): the building clicked is pulled down
			local h = mouseHit()
			local m = h and modelOf(h.Instance)
			if m and m:GetAttribute("Kind") == "Building" and m:GetAttribute("Type") ~= "castle" then Cmd:FireServer("demolish", m:GetAttribute("Id")) end
			stopPlacing()
			return
		end
		if placing then
			local h = mouseHit()
			if h then
				local p = h.Position
				if placing:sub(1, 6) == "terra_" then Cmd:FireServer("terra", placing:sub(7), p.X, p.Z) elseif placing:sub(1, 5) == "trap_" then Cmd:FireServer("trap", placing:sub(6), p.X, p.Z) else Cmd:FireServer("build", placing, math.floor(p.X / 4 + 0.5) * 4, math.floor(p.Z / 4 + 0.5) * 4, placeRot) end
				if not UIS:IsKeyDown(Enum.KeyCode.LeftShift) then stopPlacing() end
			end
			return
		end
		dragStart = UIS:GetMouseLocation()
	elseif io.UserInputType == Enum.UserInputType.MouseButton2 then
		if placing then stopPlacing(); return end
		RMB = { s = UIS:GetMouseLocation(), l = UIS:GetMouseLocation(), moved = false }
		RMBORDER = function()
		local ids = myUnits(selected)
		if #ids == 0 then return end
		local h = mouseHit()
		if not h then return end
		local m = modelOf(h.Instance)
		if m and m:GetAttribute("Kind") == "Unit" and m:GetAttribute("Team") == "zombie" then
			Cmd:FireServer("attack", ids, m:GetAttribute("Id")); if _G.NxSnd then _G.NxSnd("sword") end
		elseif m and m:GetAttribute("Kind") == "Node" then
			Cmd:FireServer("gather", ids, m:GetAttribute("Id")); if _G.NxSnd then _G.NxSnd("order") end
			showToast("Peasants sent to gather " .. CFG.RES_NAMES[m:GetAttribute("Res")]:lower())
		elseif m and m:GetAttribute("Kind") == "Building" and m:GetAttribute("Id") then
			-- on one of the kingdom's buildings: archers garrison it, peasants build, repair or farm it (server op onb), the others walk there
			Cmd:FireServer("onb", ids, m:GetAttribute("Id"), h.Position.X, h.Position.Z); if _G.NxSnd then _G.NxSnd("order") end
		else
			Cmd:FireServer("move", ids, h.Position.X, h.Position.Z, FORMI or 0); DEST = { p = h.Position, t = os.clock() }; if _G.NxSnd then _G.NxSnd("order") end
		end
		end
	end
end)
UIS.InputEnded:Connect(function(io)
	if io.UserInputType ~= Enum.UserInputType.MouseButton1 or not dragStart then return end
	local a, b = dragStart, UIS:GetMouseLocation()
	dragStart = nil
	selRect.Visible = false
	local shift = UIS:IsKeyDown(Enum.KeyCode.LeftShift)
	if (a - b).Magnitude > 6 then
		if not shift then clearSel() end
		local x0, x1, y0, y1 = math.min(a.X, b.X), math.max(a.X, b.X), math.min(a.Y, b.Y), math.max(a.Y, b.Y)
		for _, m in ipairs(FU:GetChildren()) do
			if m:GetAttribute("Team") == "player" and m:IsA("Model") then
				local v, on = cam:WorldToViewportPoint(m:GetPivot().Position + Vector3.new(0, 3, 0))
				if on and v.X >= x0 and v.X <= x1 and v.Y >= y0 and v.Y <= y1 then addSel(m) end
			end
		end
	else
		local h = mouseHit()
		local m = h and modelOf(h.Instance)
		if not shift then clearSel() end
		if m and (m:GetAttribute("Kind") == "Building" or (m:GetAttribute("Kind") == "Unit" and m:GetAttribute("Team") == "player")) then addSel(m) end
	end
end)

-- ===== panel contents =====
local panelKey = ""
local function clearBtns() for _, c in ipairs(pBtns:GetChildren()) do if c:IsA("GuiButton") then c:Destroy() end end end
-- UNITCARD: the game's detail card (ui/unit-card.js): name, role tag, rows with the real numbers, a line of flavour
local CROLE = { knight = "Front line", spearman = "Line holder", dog = "Pack hunter", archer = "Ranged", peasant = "Worker", bannerman = "Support", captain = "Commander", cannon = "Siege", king = "Royal", guard = "Royal guard", scout = "Scout", engineer = "Builder",
	castle = "Stronghold", barracks = "Troops", tower = "Defense", wall = "Defense", gate = "Defense", house = "Housing", farm = "Food", storage = "Supplies", market = "Trade", academy = "Research", keep = "Stronghold" }
local CFLAV = { knight = "He holds the wall so the others do not have to.", spearman = "A long spear and good neighbours: the big ones stop here.", dog = "Three noses, twelve legs, and no fear of the dark.",
	archer = "Patient eyes and a steady hand: the horde never reaches the wall twice.", peasant = "Without his axe and his plough the bastion would starve before dawn.", bannerman = "Where his banner stands, the line remembers it is not alone.",
	captain = "Soldiers fight harder when someone is shouting orders.", cannon = "Slow and loud. The horde hears it coming too late.", king = "The last light of Naranxia walks at the front.", guard = "A halberd, a vow, and no plans to retreat.",
	castle = "The last light of humanity. If it falls, the night wins.", barracks = "The drills never stop here, day or night.", tower = "It sees the horde long before the horde sees it.", wall = "Cheap, ugly, and it works.",
	gate = "A door that only opens for the living.", house = "Every new roof is six more reasons to hold.", farm = "Bread is a weapon too.", storage = "Full barrels hold better than empty hopes.",
	market = "Everything has a price, even at the end of the world.", academy = "Scholars who still believe in tomorrow." }
RESIC.heart = { pal = { Color3.fromRGB(230, 60, 70), Color3.fromRGB(150, 30, 40), Color3.fromRGB(255, 170, 170) }, px = { "........", ".11..11.", "13111111", "11111111", "11111112", ".111112.", "..1112..", "...12..." } }
RESIC.sword = { pal = { Color3.fromRGB(220, 226, 236), Color3.fromRGB(140, 100, 50), Color3.fromRGB(240, 200, 80) }, px = { "......11", ".....111", "....111.", "3..111..", ".3111...", "..33....", ".2.3....", "2......." } }
RESIC.range = { pal = { Color3.fromRGB(190, 140, 80), Color3.fromRGB(230, 230, 230), Color3.fromRGB(120, 80, 40) }, px = { ".11.....", "1..1....", "1...1..2", ".1...12.", "..1.12..", "...12...", "..2.1...", ".2...11." } }
RESIC.speed = { pal = { Color3.fromRGB(150, 220, 255), Color3.fromRGB(90, 160, 210), Color3.fromRGB(255, 255, 255) }, px = { "........", "1...1...", ".1...1..", "..1...1.", "..1...1.", ".1...1..", "1...1...", "........" } }
RESIC.clock = { pal = { Color3.fromRGB(240, 220, 160), Color3.fromRGB(120, 90, 50), Color3.fromRGB(60, 40, 20) }, px = { "..2222..", ".211112.", "21113112", "21113112", "21133312", "21111112", ".211112.", "..2222.." } }
RESIC.hammer = { pal = { Color3.fromRGB(170, 176, 190), Color3.fromRGB(140, 100, 50), Color3.fromRGB(90, 96, 110) }, px = { ".1111...", ".11113..", ".1111...", "...2....", "....2...", ".....2..", "......2.", "........" } }
local ucard = frame(gui, UDim2.new(1, -308, 0, 176), UDim2.new(0, 300, 0, 10), Color3.fromRGB(26, 24, 30), 0.06)
ucard.AutomaticSize = Enum.AutomaticSize.Y
ucard.Visible = false
do local s = ucard:FindFirstChildWhichIsA("UIStroke") if s then s.Color = Color3.fromRGB(200, 160, 70) s.Transparency = 0.1 s.Thickness = 2 end end
local ucl = Instance.new("UIListLayout"); ucl.SortOrder = Enum.SortOrder.LayoutOrder; ucl.Padding = UDim.new(0, 0); ucl.Parent = ucard
local ucp = Instance.new("UIPadding"); ucp.PaddingLeft = UDim.new(0, 12); ucp.PaddingRight = UDim.new(0, 12); ucp.PaddingTop = UDim.new(0, 8); ucp.PaddingBottom = UDim.new(0, 10); ucp.Parent = ucard
local UCDIAM = Instance.new("Folder")
local UCD = {} -- the card's two diamonds, kept when made (they were searched among the HUD's children every frame)
for _, y in ipairs({ 0, 1 }) do
	local d = Instance.new("Frame"); d.Name = "Diamond"; d.BackgroundColor3 = Color3.fromRGB(26, 24, 30); d.BorderSizePixel = 0
	d.AnchorPoint = Vector2.new(0.5, 0.5); d.Position = UDim2.new(1, -158, 0, 0); d.Size = UDim2.new(0, 11, 0, 11); d.Rotation = 45; d.ZIndex = 5; d.Visible = false; d.Parent = gui
	local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(240, 205, 115); s.Thickness = 1.5; s.Parent = d
	d:SetAttribute("Y", y)
	UCD[#UCD + 1] = d
end
game:GetService("RunService").RenderStepped:Connect(function()
	for _, d in ipairs(UCD) do
		if d.Name == "Diamond" then
			d.Visible = ucard.Visible
			if ucard.Visible then
				local p, s = ucard.AbsolutePosition - gui.AbsolutePosition, ucard.AbsoluteSize
				d.Position = UDim2.new(0, p.X + s.X / 2, 0, p.Y + s.Y * d:GetAttribute("Y"))
			end
		end
	end
end)
local ucKey = ""
function UNITCARD()
	local first = selected[1]
	SELBTYPE = (first and #selected == 1 and first:GetAttribute("Kind") == "Building" and (first:GetAttribute("Built") or 0) >= 1) and first:GetAttribute("Type") or nil
	if not first or lp:GetAttribute("Title") then ucard.Visible = false ucKey = "" return end
	local t = first:GetAttribute("Type")
	local isB = first:GetAttribute("Kind") == "Building"
	for _, o in ipairs(selected) do if o:GetAttribute("Type") ~= t then ucard.Visible = false ucKey = "" return end end
	local d = isB and CFG.BUILD[t] or CFG.UNITS[t]
	if not d then ucard.Visible = false return end
	local rows = {}
	if isB then
		local built = first:GetAttribute("Built") or 1
		table.insert(rows, { "heart", "Health", math.ceil(first:GetAttribute("HP") or 0) .. " / " .. math.floor(first:GetAttribute("MaxHP") or 0) })
		if built < 1 then table.insert(rows, { "hammer", "Construction", math.floor(built * 100) .. " %" })
		elseif d.bt then table.insert(rows, { "hammer", "Build time", d.bt .. " s" }) end
		if t == "tower" then table.insert(rows, { "range", "Garrison", "2 archers" }) end
		if d.cost and next(d.cost) then table.insert(rows, { "g", "Cost", d.cost }) end
	else
		table.insert(rows, { "heart", "Health", tostring(d.hp) })
		if d.dmg then table.insert(rows, { "sword", "Damage", d.dmg .. " (every " .. d.cdt .. " s)" }) end
		if d.rng then table.insert(rows, { "range", "Range", math.floor(d.rng * 10 + 0.5) / 10 .. (d.rng <= 2.5 and " (melee)" or " (ranged)") }) end
		if d.spd then table.insert(rows, { "speed", "Speed", tostring(d.spd) }) end
		if d.train then table.insert(rows, { "clock", "Training", d.train .. " s" }) elseif d.cost and next(d.cost) then table.insert(rows, { "g", "Cost", d.cost }) end
	end
	local key = t .. #selected
	for _, r in ipairs(rows) do key ..= "|" .. (type(r[3]) == "string" and r[3] or "c") end
	ucard.Visible = true
	if key == ucKey then return end
	ucKey = key
	for _, ch in ipairs(ucard:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
	local o = 0
	local function nx() o += 1 return o end
	local hd = Instance.new("Frame"); hd.BackgroundTransparency = 1; hd.Size = UDim2.new(1, 0, 0, 30); hd.LayoutOrder = nx(); hd.Parent = ucard
	local tl = label(hd, UDim2.new(), UDim2.new(1, -40, 1, 0), d.name or t, 24, Color3.fromRGB(255, 200, 80), Enum.TextXAlignment.Left)
	tl.Font = Enum.Font.Arcade
	if #selected > 1 then label(hd, UDim2.new(1, -40, 0, 0), UDim2.new(0, 40, 1, 0), "×" .. #selected, 16, Color3.fromRGB(255, 224, 138), Enum.TextXAlignment.Right) end
	if CROLE[t] then
		local rr = Instance.new("Frame"); rr.BackgroundTransparency = 1; rr.Size = UDim2.new(1, 0, 0, 24); rr.LayoutOrder = nx(); rr.Parent = ucard
		local tag = label(rr, UDim2.new(0, 0, 0, 2), UDim2.new(0, 0, 0, 18), string.upper(CROLE[t]), 11, Color3.fromRGB(240, 205, 115))
		tag.AutomaticSize = Enum.AutomaticSize.X; tag.Font = Enum.Font.GothamBold
		local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 8); p.PaddingRight = UDim.new(0, 8); p.Parent = tag
		local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(240, 205, 115); s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Transparency = 0.15; s.Parent = tag
		local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 3); cr.Parent = tag
	end
	local orn = Instance.new("Frame"); orn.BackgroundTransparency = 1; orn.Size = UDim2.new(1, 0, 0, 10); orn.LayoutOrder = nx(); orn.Parent = ucard
	do
		local ln = Instance.new("Frame"); ln.BackgroundColor3 = Color3.fromRGB(200, 160, 70); ln.BackgroundTransparency = 0.35; ln.BorderSizePixel = 0; ln.AnchorPoint = Vector2.new(0.5, 0.5); ln.Position = UDim2.fromScale(0.5, 0.5); ln.Size = UDim2.new(0.8, 0, 0, 1); ln.Parent = orn
		local dm = Instance.new("Frame"); dm.BackgroundColor3 = Color3.fromRGB(240, 205, 115); dm.BorderSizePixel = 0; dm.AnchorPoint = Vector2.new(0.5, 0.5); dm.Position = UDim2.fromScale(0.5, 0.5); dm.Size = UDim2.new(0, 7, 0, 7); dm.Rotation = 45; dm.Parent = orn
		for _, x in ipairs({ 0.1, 0.9 }) do local t = Instance.new("Frame"); t.BackgroundColor3 = Color3.fromRGB(200, 160, 70); t.BorderSizePixel = 0; t.AnchorPoint = Vector2.new(0.5, 0.5); t.Position = UDim2.fromScale(x, 0.5); t.Size = UDim2.new(0, 4, 0, 4); t.Rotation = 45; t.Parent = orn end
	end
	local gap = Instance.new("Frame"); gap.BackgroundTransparency = 1; gap.Size = UDim2.new(1, 0, 0, 6); gap.LayoutOrder = nx(); gap.Parent = ucard
	for i, r in ipairs(rows) do
		local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 24); row.BorderSizePixel = 0; row.LayoutOrder = nx()
		row.BackgroundColor3 = Color3.new(1, 1, 1); row.BackgroundTransparency = (i % 2 == 1) and 0.96 or 1; row.Parent = ucard
		pixIcon(row, r[1], 4, 5, 14)
		label(row, UDim2.new(0, 26, 0, 0), UDim2.new(0.45, 0, 1, 0), r[2], 14, Color3.fromRGB(201, 191, 168), Enum.TextXAlignment.Left)
		if type(r[3]) == "table" then
			local cf = Instance.new("Frame"); cf.BackgroundTransparency = 1; cf.Position = UDim2.new(0.42, 0, 0, 0); cf.Size = UDim2.new(0.58, -4, 1, 0); cf.Parent = row
			local ly = Instance.new("UIListLayout"); ly.FillDirection = Enum.FillDirection.Horizontal; ly.HorizontalAlignment = Enum.HorizontalAlignment.Right; ly.VerticalAlignment = Enum.VerticalAlignment.Center; ly.Padding = UDim.new(0, 4); ly.SortOrder = Enum.SortOrder.LayoutOrder; ly.Parent = cf
			local oo = 0
			for _, k in ipairs({ "g", "w", "s", "f" }) do
				local v = r[3][k]
				if v and v > 0 then
					oo += 1 local ic = pixIcon(cf, k, 0, 0, 13) ic.LayoutOrder = oo
					oo += 1 local l = label(cf, UDim2.new(), UDim2.new(0, 0, 1, 0), tostring(v), 14, Color3.fromRGB(255, 241, 200)) l.AutomaticSize = Enum.AutomaticSize.X l.LayoutOrder = oo
				end
			end
		else
			label(row, UDim2.new(0.4, 0, 0, 0), UDim2.new(0.6, -6, 1, 0), r[3], 14, Color3.fromRGB(255, 241, 200), Enum.TextXAlignment.Right)
		end
	end
	if CFLAV[t] then
		local g2 = Instance.new("Frame"); g2.BackgroundTransparency = 1; g2.Size = UDim2.new(1, 0, 0, 8); g2.LayoutOrder = nx(); g2.Parent = ucard
		local fl = label(ucard, UDim2.new(), UDim2.new(1, 0, 0, 0), (CFLAV[t]:gsub("Naranxia", "Naranxia")), 13, Color3.fromRGB(216, 207, 184), Enum.TextXAlignment.Left)
		fl.AutomaticSize = Enum.AutomaticSize.Y; fl.TextWrapped = true; fl.Font = Enum.Font.SourceSansItalic; fl.TextSize = 16; fl.LayoutOrder = nx()
	end
end
local function refreshPanel()
	for i = #selected, 1, -1 do
		if not selected[i].Parent then if boxes[selected[i]] then boxes[selected[i]]:Destroy(); boxes[selected[i]] = nil end; table.remove(selected, i) end
	end
	if #selected == 0 then panel.Visible = false; panelKey = ""; return end
	panel.Visible = true
	local first = selected[1]
	if first:GetAttribute("Kind") == "Building" and #selected == 1 then
		local t = first:GetAttribute("Type")
		local d = CFG.BUILD[t]
		local built = first:GetAttribute("Built") or 1
		pTitle.Text = d.name
		local q = first:GetAttribute("Queue") or ""
		local info = ""
		if q ~= "" then info = info .. "\nTraining: " .. q:gsub(",", ", ") .. "  (" .. math.floor((first:GetAttribute("Progress") or 0) * 100) .. " %)" end
		if t == "academy" then
			local r = State:GetAttribute("Researching") or ""
			if r ~= "" then info = info .. "\nResearching " .. CFG.RESEARCH[r].name .. " " .. math.floor((State:GetAttribute("ResearchT") or 0) / CFG.RESEARCH[r].t * 100) .. " %" end
		end
		if d.desc then info = info .. (info ~= "" and "\n" or "") .. d.desc end
		info = info:gsub("^\n", "")
		pInfo.Text = info
		local key = "b" .. first:GetAttribute("Id") .. ":" .. built .. ":" .. tostring(first:GetAttribute("Up")) .. tostring(first:GetAttribute("Cat")) .. tostring(first:GetAttribute("Tier")) .. tostring(State:GetAttribute("MktV")) .. ":" .. (State:GetAttribute("Done") or "") .. (State:GetAttribute("Researching") or "") .. ((t == "guild") and tostring(State:GetAttribute("Roles")) or "")
		if key == panelKey then return end
		panelKey = key
		clearBtns()
		if built >= 1 then
			for _, ut in ipairs(CFG.TRAIN_ORDER) do
				local ud = CFG.UNITS[ut]
				if ud.at == t then
					local b = button(pBtns, UDim2.new(), UDim2.new(), ud.name .. "  " .. CFG.costText(ud.cost), 12)
					b.MouseButton1Click:Connect(function() Cmd:FireServer("train", first:GetAttribute("Id"), ut) end)
				end
			end
			if (first:GetAttribute("Tier") or 1) == 0 and ("," .. (State:GetAttribute("Done") or "") .. ","):find(",masonry,", 1, true) then
				local b = button(pBtns, UDim2.new(), UDim2.new(), "Upgrade to stone", 11, Color3.fromRGB(110, 110, 120))
				b.MouseButton1Click:Connect(function() Cmd:FireServer("upgrade", first:GetAttribute("Id")) end)
			end
			if t == "wall" and not first:GetAttribute("Cat") then
				local b = button(pBtns, UDim2.new(), UDim2.new(), "Wall catapult  60w 40s", 11, Color3.fromRGB(90, 70, 40))
				b.MouseButton1Click:Connect(function() Cmd:FireServer("tup", first:GetAttribute("Id"), 4) end)
			end
			if t == "tower" and not first:GetAttribute("Up") then
				for k, nm in ipairs({ "Reach +8", "Faster volleys", "Fire arrows" }) do
					local b = button(pBtns, UDim2.new(), UDim2.new(), nm .. "  80g 60w", 11, Color3.fromRGB(90, 70, 40))
					b.MouseButton1Click:Connect(function() Cmd:FireServer("tup", first:GetAttribute("Id"), k) end)
				end
			end
			if t == "academy" then
				-- ACADEMYLIST: every research as in the game's academy menu: done (green), in progress, locked with a padlock and what it
				-- needs (its prerequisite, or the exclusive choice already made: RXOR), or open with its cost
				local doneS = "," .. (State:GetAttribute("Done") or "") .. ","
				local cur = State:GetAttribute("Researching") or ""
				local function has(k) return doneS:find("," .. k .. ",", 1, true) ~= nil end
				local function nm(k) return (CFG.RESEARCH[k] and CFG.RESEARCH[k].name) or k end
				for _, rk in ipairs(CFG.RESEARCH_ORDER) do
					local r = CFG.RESEARCH[rk]
					local closed
					for _, p in ipairs((CFG.RULES and CFG.RULES.RXOR) or {}) do local o = (p[1] == rk and p[2]) or (p[2] == rk and p[1]) or nil if o and has(o) then closed = o end end
					local pre = r.pre and not has(r.pre) and not (rk == "era" and has("mail")) and r.pre
					local why = (not has(rk)) and ((closed and ("Closed: you chose " .. nm(closed))) or (pre and ("Needs " .. nm(pre)))) or nil
					local b
					if has(rk) then
						b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "\nDone", 11, Color3.fromRGB(40, 84, 52))
						b.AutoButtonColor = false; b.TextColor3 = Color3.fromRGB(106, 255, 122)
					elseif cur == rk then
						b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "\nIn progress", 11, Color3.fromRGB(84, 76, 36))
						b.AutoButtonColor = false; b.TextColor3 = Color3.fromRGB(255, 224, 102)
					elseif why then
						b = button(pBtns, UDim2.new(), UDim2.new(), "     " .. r.name .. "\n     " .. why, 10, Color3.fromRGB(58, 58, 66))
						b.AutoButtonColor = false; b.TextColor3 = Color3.fromRGB(184, 184, 184)
						if PADLOCK then PADLOCK(b, UDim2.new(0, 4, 0.5, -8), 16) end
						b.MouseButton1Click:Connect(function() showToast(r.name .. ": " .. why) end)
					else
						b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "  " .. CFG.costText(r.cost), 11, Color3.fromRGB(50, 70, 110))
						b.MouseButton1Click:Connect(function() Cmd:FireServer("research", rk) end)
					end
					b.MouseEnter:Connect(function() showToast(r.name .. ": " .. (r.desc or "") .. (why and ("  -  " .. why) or "")) end)
				end
			elseif t == "guild" then
				-- GUILDROLES: the game's guild menu (build-menu.js): Builders and Repairers, - and +, "has / wanted" under each (worker-roles.js)
				local R = (State:GetAttribute("Roles") or "0,0,0,0"):split(",")
				for i, x in ipairs({ { "b", "builder", "A peasant who only builds new buildings and demolishes; he waits at the guild" }, { "r", "repairer", "Repairs damaged buildings by himself (uses resources); stays out at night for the walls" } }) do
					local cnt = (R[i * 2] or "0") .. " / " .. (R[i * 2 - 1] or "0")
					for _, sg in ipairs({ "-", "+" }) do
						local b = button(pBtns, UDim2.new(), UDim2.new(), ((sg == "+") and "Add a " or "Remove a ") .. x[2] .. "\n" .. cnt, 11, (sg == "+") and Color3.fromRGB(70, 90, 50) or Color3.fromRGB(90, 60, 50))
						b.MouseButton1Click:Connect(function() Cmd:FireServer("role", "r" .. x[1] .. sg) end)
						b.MouseEnter:Connect(function() showToast((sg == "+") and x[3] or "He goes back to gathering") end)
					end
				end
			elseif t == "market" then
				local RN = { w = "wood", s = "stone", f = "food" }
				for _, r in ipairs({ "w", "s", "f" }) do
					local b = button(pBtns, UDim2.new(), UDim2.new(), "Sell 50 " .. RN[r] .. "\n+" .. (State:GetAttribute("MktSell_" .. r) or "?") .. " gold", 11, Color3.fromRGB(70, 90, 50))
					b.MouseButton1Click:Connect(function() Cmd:FireServer("mkt", "sell" .. r) end)
				end
				for _, r in ipairs({ "w", "s", "f" }) do
					local b = button(pBtns, UDim2.new(), UDim2.new(), "Buy 50 " .. RN[r] .. "\n" .. (State:GetAttribute("MktBuy_" .. r) or "?") .. " gold", 11, Color3.fromRGB(90, 76, 40))
					b.MouseButton1Click:Connect(function() Cmd:FireServer("mkt", "buy" .. r) end)
				end
				for _, x in ipairs({ { "ws", "w", "s" }, { "sw", "s", "w" } }) do
					local b = button(pBtns, UDim2.new(), UDim2.new(), "50 " .. RN[x[2] ] .. " -> " .. (State:GetAttribute("MktX_" .. x[1]) or "?") .. " " .. RN[x[3] ], 11, Color3.fromRGB(60, 70, 90))
					b.MouseButton1Click:Connect(function() Cmd:FireServer("mkt", "x" .. x[1]) end)
				end
			end
		end
		if t ~= "castle" then
			local b = button(pBtns, UDim2.new(), UDim2.new(), "Demolish", 12, Color3.fromRGB(110, 40, 40))
			b.MouseButton1Click:Connect(function() Cmd:FireServer("demolish", first:GetAttribute("Id")); clearSel() end)
		end
	else
		local counts, order = {}, {}
		local hp, mhp = 0, 0
		for _, m in ipairs(selected) do
			if m:GetAttribute("Kind") == "Unit" then
				local t = m:GetAttribute("Type")
				if not counts[t] then counts[t] = 0; order[#order + 1] = t end
				counts[t] += 1
				hp += m:GetAttribute("HP") or 0; mhp += m:GetAttribute("MaxHP") or 0
			end
		end
		local parts = {}
		for _, t in ipairs(order) do parts[#parts + 1] = counts[t] .. " " .. CFG.UNITS[t].name end
		pTitle.Text = #selected == 1 and CFG.UNITS[order[1] or "peasant"].name or (#selected .. " units")
		pInfo.Text = table.concat(parts, ", ") .. "\nHealth " .. math.floor(hp) .. " / " .. math.floor(mhp) .. "\nRight click: move, attack a zombie, or send peasants to a tree, a rock or a gold vein"
		if panelKey ~= "units" then panelKey = "units"; clearBtns() end
	end
end

-- ===== effects =====
Fx.OnClientEvent:Connect(function(kind, a, b, ...)
	if kind == "arrow" then
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false
		p.Size = Vector3.new(0.25, 0.25, 2.4); p.Color = Color3.fromRGB(90, 60, 40); p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.lookAt(a, b)
		p.Parent = workspace
		local t = math.clamp((b - a).Magnitude / 140, 0.08, 0.6)
		TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(b, b + (b - a).Unit) }):Play()
		task.delay(t, function() p:Destroy() end)
	elseif kind == "msg" then showToast(LG.fill(a, b, ...))
	elseif kind == "ok" then showToast(LG.fill(a, b, ...), true) -- hd-quality4: good news (NaranxiaProfile)
	elseif kind == "banner" then showBanner(a, b) end
end)
showBanner(State:GetAttribute("Banner") or "", State:GetAttribute("Banner2") or "")

-- ===== frame loop =====
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	local spd = dist * 1.1 * dt
	local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	if not UIS:GetFocusedTextBox() then
		if lp:GetAttribute("KingCam") then spd = 0 end
		-- the game's camera speed (Slow 0.6, Normal 1, Fast 1.6), Shift twice as fast, the keys of the player's bindings (W A S D, turn Z X)
		spd *= (lp:GetAttribute("P_csp") or 1) * ((UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)) and 2 or 1)
		NOKEY = NOKEY or function() return false end
		local kd = (CAMDOWN and not lp:GetAttribute("Title")) and CAMDOWN or NOKEY
		if kd("up") or UIS:IsKeyDown(Enum.KeyCode.Up) then focus += fwd * spd end
		if kd("down") or UIS:IsKeyDown(Enum.KeyCode.Down) then focus -= fwd * spd end
		if kd("right") or UIS:IsKeyDown(Enum.KeyCode.Right) then focus += right * spd end
		if kd("left") or UIS:IsKeyDown(Enum.KeyCode.Left) then focus -= right * spd end
		if kd("rotL") then yaw += 1.6 * dt end
		if kd("rotR") then yaw -= 1.6 * dt end
		-- edge scrolling (option): the pointer at the edge of the window moves the view
		if lp:GetAttribute("P_es") and spd > 0 and not lp:GetAttribute("Title") then
			local m, vs = UIS:GetMouseLocation(), cam.ViewportSize
			if m.X <= 3 then focus -= right * spd elseif m.X >= vs.X - 3 then focus += right * spd end
			if m.Y <= 3 then focus += fwd * spd elseif m.Y >= vs.Y - 3 then focus -= fwd * spd end
		end
	end
	if lp:GetAttribute("Title") and not lp:GetAttribute("P_rm") then yaw += dt * 0.06 end -- reduce motion stops the drift
	local off = Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)) * dist
	if not lp:GetAttribute("Dragon") and not lp:GetAttribute("Title") and not lp:GetAttribute("KingCam") and not lp:GetAttribute("Picking") then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 42
		cam.CFrame = CFrame.lookAt(focus + off, focus)
	end
	if dragStart then
		local a, b = dragStart, UIS:GetMouseLocation()
		if (a - b).Magnitude > 6 then
			selRect.Visible = true
			selRect.Position = UDim2.new(0, math.min(a.X, b.X), 0, math.min(a.Y, b.Y))
			selRect.Size = UDim2.new(0, math.abs(a.X - b.X), 0, math.abs(a.Y - b.Y))
		end
	end
	if ghost and placing then
		local h = mouseHit()
		if h then
			local p = h.Position
			ghost.CFrame = CFrame.new(math.floor(p.X / 4 + 0.5) * 4, p.Y + 3, math.floor(p.Z / 4 + 0.5) * 4) * CFrame.Angles(0, placeRot * math.pi / 2, 0)
			local ok = modelOf(h.Instance) == nil and h.Instance:IsDescendantOf(workspace:FindFirstChild("VoxelWorld") or workspace)
			ghost.Color = ok and Color3.fromRGB(90, 220, 90) or Color3.fromRGB(230, 70, 60)
		end
	end
	if banT > 0 then banT -= dt; if banT <= 0 then ban.Text, ban2.Text = "", "" end end
	if toastT > 0 then toastT -= dt; if toastT <= 0 then toast.Text = "" end end
	acc += dt
	if acc >= 0.2 then
		acc = 0
		local g, w, s, f = State:GetAttribute("G") or 0, State:GetAttribute("W") or 0, State:GetAttribute("S") or 0, State:GetAttribute("F") or 0
		RESL.g.Text = shortN(g) RESL.w.Text = shortN(w) RESL.s.Text = shortN(s) RESL.f.Text = shortN(math.floor(f)) do local pu, pc = State:GetAttribute("Pop") or 0, State:GetAttribute("PopMax") or 0 RESL.p.Text = pu .. "/" .. pc RESL.p.TextColor3 = pu >= pc and Color3.fromRGB(255, 138, 122) or (pu >= pc * 0.9 and Color3.fromRGB(255, 179, 92) or Color3.fromRGB(242, 226, 192)) end
		RESL.z.Text = tostring(State:GetAttribute("Zombies") or 0) RESL.k.Text = tostring(State:GetAttribute("Kills") or 0) pcall(heartsUpd)
		local ph = State:GetAttribute("Phase")
		local tm = State:GetAttribute("Timer") or 0
		if ph == "rest" then
			waveL.Text = "Wave " .. (State:GetAttribute("Wave") or 0)
			timerL.Text = string.format("Next %d:%02d", tm // 60, tm % 60)
			timerL.TextColor3 = (tm < 10 and math.floor(os.clock() * 3) % 2 == 1) and Color3.fromRGB(255, 138, 138) or Color3.new(1, 1, 1)
			local wn = State:GetAttribute("Wave") or 0
			callB.Visible = wn >= 1 and tm >= 30
			callB.Text = "Call the wave: +" .. math.floor((10 + wn * 4) * math.max(1, tm / 200) + 0.5) .. " gold"
		elseif ph == "wave" then
			waveL.Text = "Wave " .. (State:GetAttribute("Wave") or 0)
			local night = (State:GetAttribute("Night") or 0) >= 0.5
			timerL.Text = night and "Night" or "Horde"
			timerL.TextColor3 = night and Color3.fromRGB(159, 180, 255) or Color3.fromRGB(255, 179, 138)
			callB.Visible = false
		else
			waveL.Text = "Defeat"
			timerL.Text = (State:GetAttribute("Kills") or 0) .. " dead slain"
			callB.Visible = false
		end
		over.Visible = false -- HERO: no Play again: the server sends everyone back to the lobby
		refreshPanel() pcall(UNITCARD)
	end
end)
-- RIGHTDRAG: as in the game, a right drag turns the view and a right click without moving gives the order
UIS.InputEnded:Connect(function(io)
	if io.UserInputType == Enum.UserInputType.MouseButton2 and RMB then
		local r = RMB
		RMB = nil
		if not r.moved and RMBORDER then RMBORDER() end
		RMBORDER = nil
	end
end)
RunService.RenderStepped:Connect(function()
	if RMB and not lp:GetAttribute("KingCam") then
		local m = UIS:GetMouseLocation()
		if (m - RMB.s).Magnitude > 6 then RMB.moved = true end
		if RMB.moved then
			local d = m - RMB.l
			yaw -= d.X * 0.006
			pitch = math.clamp(pitch + d.Y * 0.004, math.rad(20), math.rad(85))
		end
		RMB.l = m
	end
end)
-- KEYS: the game's keyboard (input/desktop.js, input/shortcuts.js) on the bindings of NaranxiaPrefs, and the options of the settings that live in this script
-- (camera, reminders, tooltips, where the selection goes, arrows to the dead out of sight, a tower's reach, FPS, clock, autosave, pause when away).
-- Roblox keeps Esc for its own menu: Backspace does what the game's Esc does (drop the box, the quest log, the world map, the placement, the selection, then the game menu).
do
	local NP = require(game.ReplicatedStorage:WaitForChild("NaranxiaPrefs"))
	NXP = NP
	local KC = Enum.KeyCode
	-- Tab is the game's "attacks one after another": Roblox's player list (Tab) is put away; the game has no player list
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end)
	local Players = game:GetService("Players")
	local function solo() return #Players:GetPlayers() <= 1 end
	local function inGame() return not lp:GetAttribute("Title") and not lp:GetAttribute("Picking") and State:GetAttribute("Phase") ~= "over" end
	-- a menu over the game takes the keys
	local function modal()
		local pg = lp.PlayerGui
		for _, n in ipairs({ "NaranxiaGameMenu", "NaranxiaSettings", "NaranxiaGuide" }) do local g = pg:FindFirstChild(n) if g and g.Enabled then return true end end
		return lp:GetAttribute("BugOpen") == true
	end
	local function snd(n) if _G.NxSnd then _G.NxSnd(n) end end
	local function selWhere(f) clearSel() for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and f(m) then addSel(m) end end end
	local function camTo(p) if p then focus = Vector3.new(p.X, p.Y, p.Z) end end
	local function home() local p = State:GetAttribute("CastlePos") if p then focus = Vector3.new(p.X, p.Y, p.Z) yaw, pitch, dist = 0, 0.92, 248 end end
	-- the minimap's Base button and a click on the world map move the view
	lp:GetAttributeChangedSignal("CamHome"):Connect(home)
	lp:GetAttributeChangedSignal("CamTo"):Connect(function() local p = lp:GetAttribute("CamTo") if typeof(p) == "Vector3" then camTo(p) end end)
	local function centre(list)
		local s, n = Vector3.zero, 0
		for _, m in ipairs(list) do if m.Parent then s += m:GetPivot().Position n += 1 end end
		return n > 0 and s / n or nil
	end
	local function idle(m) return m:GetAttribute("Type") == "peasant" and (m:GetAttribute("Job") or "") == "" and (m:GetAttribute("Carry") or 0) == 0 end
	-- the camera keys, read every frame by the camera (CAMDOWN), on the player's bindings
	CAMDOWN = function(a)
		for _, c in ipairs(NP.combos(NP.key(a))) do if c[1] and UIS:IsKeyDown(c[1]) then return true end end
		return false
	end
	-- the hotkey labels of the cards follow the bindings
	local function labels()
		for t, l in pairs(BHK or {}) do l.Text = NP.KDEF[t] and NP.disp(t) or "" end
	end
	labels()
	NP.Changed:Connect(function(k) if k == "keys" then labels() end end)
	FORMI = 0
	local FORMS = { "None", "Line", "Block", "Wedge", "Ring" }
	local idleI, idleT = 0, 0
	local ALERTS, alertI, alertT = {}, 0, 0
	State:GetAttributeChangedSignal("Alert"):Connect(function()
		local p = State:GetAttribute("Alert")
		if typeof(p) ~= "Vector3" then return end
		local last = ALERTS[#ALERTS]
		if last and (last - p).Magnitude < 40 then ALERTS[#ALERTS] = p return end
		table.insert(ALERTS, p)
		if #ALERTS > 8 then table.remove(ALERTS, 1) end
	end)
	local AUTOP = false
	local function act(a)
		if a == "map" then lp:SetAttribute("WorldMap", not lp:GetAttribute("WorldMap")) return end
		-- the dragon rider commands nothing (game: roleHooks.rider)
		if lp:GetAttribute("Dragon") then return end
		if a == "cry" or a == "charge" or a == "heal" or a == "iron" or a == "arms" or a == "rmp" then Cmd:FireServer("skill", a) return end
		if a == "follow" or a == "hold" then Cmd:FireServer("army", a) return end
		if a == "view" then lp:SetAttribute("KingCam", not lp:GetAttribute("KingCam")) return end
		if lp:GetAttribute("WorldMap") then return end
		if TRAINGO and TRAINGO[a] then TRAINGO[a](1) return end
		if BUILDGO and BUILDGO[a] then BUILDGO[a]() return end
		if a == "raise" and TRAPGO and TRAPGO.terra_raise then TRAPGO.terra_raise() return end
		if a == "dig" and TRAPGO and TRAPGO.terra_lower then TRAPGO.terra_lower() return end
		if a == "upgrade" then Cmd:FireServer("research", "masonry") return end
		if a == "demolish" then
			stopPlacing() placing = "demolish" showToast("Demolish: click one of your buildings (right click to cancel)") return
		end
		if a == "rotate" then
			if placing and placing ~= "demolish" then placeRot = (placeRot + 1) % 4 showToast("Rotated " .. placeRot * 90 .. " deg")
			elseif #selected == 1 and selected[1]:GetAttribute("Kind") == "Building" then Cmd:FireServer("rotate", selected[1]:GetAttribute("Id")) end
		elseif a == "form" then FORMI = (FORMI + 1) % 5 showToast("Formation: " .. FORMS[FORMI + 1])
		elseif a == "sound" then
			MUTED = not MUTED
			game:GetService("SoundService"):SetAttribute("Muted", MUTED)
			lp:SetAttribute("Sound", not MUTED)
			for _, g in ipairs(game:GetService("SoundService"):GetChildren()) do if g:IsA("SoundGroup") then g.Volume = MUTED and 0 or 1 end end
			HICONSET(sndI, MUTED and "mute" or "sound")
		elseif a == "idle" then
			local I = {}
			for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and idle(m) then I[#I + 1] = m end end
			if #I == 0 then showToast("No idle peasants") return end
			-- pressed again within 4 s: the camera goes on to the next idle peasant
			idleI = (os.clock() - idleT < 4) and idleI + 1 or 0
			idleT = os.clock()
			clearSel() for _, m in ipairs(I) do addSel(m) end
			camTo(I[idleI % #I + 1]:GetPivot().Position)
			showToast(#I .. " idle peasant" .. (#I > 1 and "s" or "") .. " selected")
		elseif a == "wave" then Cmd:FireServer("callwave")
		elseif a == "home" then home()
		elseif a == "army" then selWhere(function(m) local t = m:GetAttribute("Type") return t ~= "peasant" and t ~= "king" end)
		elseif a == "peas" then selWhere(function(m) return m:GetAttribute("Type") == "peasant" end)
		elseif a == "pause" then AUTOP = false Cmd:FireServer("pause")
		elseif a == "speed" then if solo() then Cmd:FireServer("speed") showToast("Game speed x" .. ((State:GetAttribute("Speed") or 1) % 3 + 1)) end
		end
	end
	UIS.InputBegan:Connect(function(io, gpe)
		-- a click after the game paused itself (focus lost) resumes it, like the game
		if io.UserInputType == Enum.UserInputType.MouseButton1 and AUTOP and State:GetAttribute("Paused") then AUTOP = false Cmd:FireServer("pause", false) end
		if gpe or io.UserInputType ~= Enum.UserInputType.Keyboard or NP.typing() or not inGame() or modal() then return end
		local k = io.KeyCode
		-- HERO: no RTS keys. Backspace puts the world map away, else opens the game menu; the world map and sound keys stay
		if HERO then
			if k == KC.Backspace then
				if lp:GetAttribute("HeroMenu") then -- a lobby screen is open: it takes the key (NaranxiaLobbyUI)
				elseif lp:GetAttribute("WorldMap") then lp:SetAttribute("WorldMap", false) else lp:SetAttribute("OpenGameMenu", true) end
			else
				local ha = NP.act(io)
				if ha == "map" or ha == "sound" then act(ha) end
			end
			return
		end
		local ctrl = UIS:IsKeyDown(KC.LeftControl) or UIS:IsKeyDown(KC.RightControl)
		local shift = UIS:IsKeyDown(KC.LeftShift) or UIS:IsKeyDown(KC.RightShift)
		if k == KC.Backspace then
			if dragStart then dragStart = nil selRect.Visible = false
			elseif lp:GetAttribute("QuestLogOpen") then lp:SetAttribute("QuestLogOpen", false)
			elseif lp:GetAttribute("WorldMap") then lp:SetAttribute("WorldMap", false)
			elseif placing then stopPlacing()
			elseif #selected > 0 then clearSel()
			elseif BCAT then BCATSET(nil)
			else lp:SetAttribute("OpenGameMenu", true) end
			return
		end
		-- Delete pulls down the selected building of yours (shortcuts.js)
		if k == KC.Delete then
			local m = selected[1]
			if #selected == 1 and m:GetAttribute("Kind") == "Building" and m:GetAttribute("Type") ~= "castle" then Cmd:FireServer("demolish", m:GetAttribute("Id")) clearSel() end
			return
		end
		if k == KC.PageUp then TABPREV() return end
		-- Tab: the attacks one after another (each press within 4 s goes one further back)
		if k == KC.Tab then
			alertI = (os.clock() - alertT < 4) and alertI + 1 or 0
			alertT = os.clock()
			local p = ALERTS[#ALERTS - (#ALERTS > 0 and alertI % #ALERTS or 0)]
			if p then camTo(p) else showToast("No recent attack") end
			return
		end
		if k == KC.Home then home() return end
		if k == KC.End then
			local c = centre(selected)
			if c then camTo(c) else showToast("Nothing selected") end
			return
		end
		if ctrl and k == KC.A then selWhere(function(m) local t = m:GetAttribute("Type") return t ~= "peasant" and t ~= "king" end) return end
		if ctrl and k == KC.S then Cmd:FireServer("save") return end
		if ctrl then return end
		-- 1 to 4 with soldiers selected: Aggressive, Defensive, Halt, Stop
		if not shift and (k == KC.One or k == KC.Two or k == KC.Three or k == KC.Four) then
			local ids = myUnits(selected)
			local any = false
			for _, m in ipairs(selected) do if m:GetAttribute("Kind") == "Unit" and m:GetAttribute("Type") ~= "peasant" then any = true end end
			if any and #ids > 0 then
				Cmd:FireServer("stance", ids, ({ [KC.One] = "agg", [KC.Two] = "def", [KC.Three] = "hold", [KC.Four] = "stop" })[k])
				snd("order")
				return
			end
		end
		local a = NP.act(io)
		if not a then
			-- hard-wired beside the settings, only for keys bound to nothing: + and = zoom in, - zoom out, , idle peasants
			if k == KC.Equals or k == KC.Plus or k == KC.KeypadPlus then dist = math.clamp(dist * 0.88, 14, 520)
			elseif k == KC.Minus or k == KC.KeypadMinus then dist = math.clamp(dist * 1.14, 14, 520)
			elseif k == KC.Comma then act("idle") end
			return
		end
		act(a)
	end)
	-- PAUSE WHEN AWAY (core/background-loop.js): a solo game pauses itself when the window loses focus
	UIS.WindowFocusReleased:Connect(function()
		if not HERO and NP.get("ap") and solo() and inGame() and not State:GetAttribute("Paused") and State:GetAttribute("Started") then AUTOP = true Cmd:FireServer("pause", true) end
	end)
	-- AUTOSAVE (settings: Autosave, Autosave every 1 / 3 / 5 / 10 min)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(10)
			if HERO or not NP.get("as") or not inGame() then last = os.clock()
			elseif os.clock() - last >= (NP.get("asi") or 3) * 60 then last = os.clock() Cmd:FireServer("save", "auto") end
		end
	end)
	-- SHOW THE BOSS WHEN IT COMES: the view goes to the giant once
	State:GetAttributeChangedSignal("BossName"):Connect(function()
		if (State:GetAttribute("BossName") or "") == "" or not NP.get("bcam") or lp:GetAttribute("KingCam") or not inGame() then return end
		task.wait(0.5)
		for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Boss") then camTo(m:GetPivot().Position) break end end
	end)
	-- FPS and the clock, top left under the bar
	local info = label(gui, UDim2.new(0, 8, 0, 50), UDim2.new(0, 200, 0, 18), "", 13, Color3.fromRGB(200, 210, 225), Enum.TextXAlignment.Left)
	info.TextStrokeTransparency = 0.5
	local fr, ft = 0, 0
	-- tooltip under the pointer (units, buildings, resources), the destination ring, the arrow towards the dead out of sight, a tower's reach
	local tip = label(gui, UDim2.new(), UDim2.new(0, 0, 0, 22), "", 14, Color3.fromRGB(240, 230, 210), Enum.TextXAlignment.Left)
	tip.AutomaticSize = Enum.AutomaticSize.X; tip.BackgroundTransparency = 0.15; tip.BackgroundColor3 = Color3.fromRGB(14, 18, 28); tip.Visible = false; tip.ZIndex = 20
	do local p = Instance.new("UIPadding") p.PaddingLeft = UDim.new(0, 6) p.PaddingRight = UDim.new(0, 6) p.Parent = tip end
	local arrow = label(gui, UDim2.new(), UDim2.new(0, 28, 0, 28), "^", 26, Color3.fromRGB(255, 90, 80))
	arrow.AnchorPoint = Vector2.new(0.5, 0.5); arrow.Visible = false; arrow.TextStrokeTransparency = 0.2
	local function disc(col)
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CastShadow = false
		p.Material = Enum.Material.Neon; p.Color = col; p.Transparency = 1
		p.Parent = workspace
		return p
	end
	local ring, reach = disc(Color3.fromRGB(120, 230, 120)), disc(Color3.fromRGB(255, 220, 120))
	DEST = nil
	local mouseT, lastM, acc2 = 0, Vector2.zero, 0
	local N = { popF = false, idleT = 0, w10 = -1, kl = false, cl = false }
	RunService.RenderStepped:Connect(function(dt)
		fr += 1 ft += dt
		if ft >= 0.5 then
			local s = {}
			if NP.get("fps") then s[#s + 1] = "FPS " .. math.round(fr / ft) end
			if NP.get("clk") then s[#s + 1] = os.date("%H:%M") end
			info.Text = table.concat(s, "   ") info.Visible = #s > 0 and inGame()
			fr, ft = 0, 0
		end
		local m = UIS:GetMouseLocation()
		if (m - lastM).Magnitude > 2 then mouseT = 0 lastM = m else mouseT += dt end
		acc2 += dt
		if acc2 < 0.15 then return end
		acc2 = 0
		local on = inGame() and not lp:GetAttribute("KingCam")
		local h = on and mouseHit()
		local hm = h and modelOf(h.Instance)
		-- tooltip after the pointer rests half a second, gone after eight seconds without a move
		if hm and NP.get("utp") and mouseT > 0.5 and mouseT < 8 then
			local t = hm:GetAttribute("Type") or ""
			local d = CFG.BUILD[t] or CFG.UNITS[t]
			local s = (d and d.name) or (hm:GetAttribute("Kind") == "Node" and CFG.RES_NAMES[hm:GetAttribute("Res")]) or t
			if hm:GetAttribute("HP") and hm:GetAttribute("MaxHP") then s ..= "   " .. math.ceil(hm:GetAttribute("HP")) .. " / " .. math.floor(hm:GetAttribute("MaxHP")) end
			if hm:GetAttribute("Amount") then s ..= "   " .. math.floor(hm:GetAttribute("Amount")) end
			tip.Text = s tip.Position = UDim2.new(0, m.X + 16, 0, m.Y + 12) tip.Visible = true
		else tip.Visible = false end
		-- a tower's reach under the pointer
		local rd = hm and hm:GetAttribute("Kind") == "Building" and CFG.BUILD[hm:GetAttribute("Type") or ""]
		if rd and rd.shoot and NP.get("hrg") then
			local r = rd.shoot.range + ((hm:GetAttribute("Up") == 1) and 32 or 0) + (rd.size or 1) * 2
			local p = hm:GetPivot().Position
			reach.Size = Vector3.new(0.3, r * 2, r * 2) reach.CFrame = CFrame.new(p.X, (h and h.Position.Y or p.Y) + 0.3, p.Z) * CFrame.Angles(0, 0, math.pi / 2) reach.Transparency = 0.82
		else reach.Transparency = 1 end
		-- where the selected units go: a ring at the last order until they are there
		local dv = false
		if DEST and NP.get("dst") and on and os.clock() - DEST.t < 30 then
			for _, sm in ipairs(selected) do if sm.Parent and sm:GetAttribute("Kind") == "Unit" and (sm:GetPivot().Position - DEST.p).Magnitude > 6 then dv = true break end end
		end
		if dv then ring.Size = Vector3.new(0.3, 5, 5) ring.CFrame = CFrame.new(DEST.p + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2) ring.Transparency = 0.5 else ring.Transparency = 1 end
		-- an arrow at the edge towards the nearest dead when none is in sight
		arrow.Visible = false
		if on and NP.get("osm") and (State:GetAttribute("Zombies") or 0) > 0 then
			local best, bd, seen = nil, 1e9, false
			for _, z in ipairs(FU:GetChildren()) do
				if z:GetAttribute("Team") == "zombie" then
					local p = z:GetPivot().Position
					local _, vis = cam:WorldToViewportPoint(p)
					if vis then seen = true break end
					local d2 = (p - focus).Magnitude
					if d2 < bd then best, bd = p, d2 end
				end
			end
			if best and not seen then
				local v = cam.CFrame:PointToObjectSpace(best)
				-- the way to it on the screen (up = +Y of the camera); a point behind the camera points the other way
				local sx, sy = v.X, v.Y
				if v.Z > 0 then sx, sy = -sx, -sy end
				local a = math.atan2(sx, sy)
				local vs = cam.ViewportSize
				local r = math.min(vs.X, vs.Y) * 0.42
				arrow.Position = UDim2.new(0, vs.X / 2 + math.sin(a) * r, 0, vs.Y / 2 - math.cos(a) * r)
				arrow.Rotation = math.deg(a)
				arrow.Visible = true
			end
		end
	end)
	-- REMINDERS (ui/notices.js watch, once a second): population full, idle peasants, the wave in 10 s, the King hurt, the castle below half
	task.spawn(function()
		while true do
			task.wait(1)
			if inGame() and State:GetAttribute("Started") and not State:GetAttribute("Paused") and (not HERO or lp:GetAttribute("InGame") == true) then
				local rm = NP.get("rmd")
				local full = (State:GetAttribute("Pop") or 0) >= (State:GetAttribute("PopMax") or 1)
				if full and not N.popF and rm and not HERO then showToast("Population limit reached: build houses for more") snd("err") end
				N.popF = full
				N.idleT += 1
				if rm and not HERO and N.idleT >= 60 then
					local n = 0
					for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Team") == "player" and idle(m) then n += 1 end end
					N.idleT = 0
					if n > 0 then showToast("Idle peasants - " .. n .. " - Press " .. NP.disp("idle") .. " to find them") end
				end
				local tm = State:GetAttribute("Timer") or 99
				if State:GetAttribute("Phase") == "rest" and not State:GetAttribute("Peace") and tm <= 10 and tm > 8 and N.w10 ~= State:GetAttribute("Wave") and rm then
					N.w10 = State:GetAttribute("Wave") showToast("The wave comes in 10 seconds") snd("horn")
				end
				local K, C
				for _, m in ipairs(FU:GetChildren()) do if m:GetAttribute("Type") == "king" and m:GetAttribute("Team") == "player" then K = m break end end
				local kl = K and (K:GetAttribute("HP") or 1) > 0 and (K:GetAttribute("HP") or 1) < (K:GetAttribute("MaxHP") or 1) * 0.33
				if kl and not N.kl and rm and not HERO then showToast("King Naraige is badly hurt - pull him back") snd("alarm") end
				N.kl = kl
				C = FS:FindFirstChild("castle")
				local cl = C and (C:GetAttribute("HP") or 1) > 0 and (C:GetAttribute("HP") or 1) < (C:GetAttribute("MaxHP") or 1) * 0.5
				if cl and not N.cl and rm then showToast("The castle is badly hurt: go and help!") snd("alarm") end
				N.cl = cl
			end
		end
	end)
end
