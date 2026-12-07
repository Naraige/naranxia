--!nocheck
-- NaranxiaUnitMesh: every unit drawn with the game's own model (rendering/unit-instances.js buildUnitGroup): the Minecraft body,
-- the gear, the weapon in the hand, the shield on the arm, capes and plumes. Built once per type as meshes (EditableMesh), copied
-- for each unit, posed every frame from the server unit (walk swing, strike), far units hidden.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local AS = game:GetService("AssetService")
local HS = game:GetService("HttpService")
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local folder = NX:WaitForChild("UnitTpl", 120)
if not folder then return end
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
-- hd-perf3: the units' packets (ReplicatedStorage.NaranxiaUnitNet) move the boxes this script reads; ensure() at the top of the frame,
-- so they are read after they moved. Missing or broken: the boxes are the server's, as before.
local UNET
do
	local mod = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUnitNet", 5)
	if mod then
		local ok, v = pcall(require, mod)
		if ok and type(v) == "table" then UNET = v end
	end
end
-- hd-perf3 LOD: SHADOW: the drawn bodies cast shadows until there are more than UnitShadowMax of them (workspace attribute, 300);
-- NEARR: the radius inside which a body is posed every frame, drawn in when more than UnitPoseBudget (150) are posed in a frame
local SHADOW, nRigs, shT, NEARR = true, 0, 0, 170

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
local function unb64(s)
	s = s:gsub("[^%w%+/]", "")
	local n = #s
	local out = buffer.create(math.floor(n * 3 / 4) + 3)
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = DEC[s:byte(i)] or 0, DEC[s:byte(i + 1)] or 0, DEC[s:byte(i + 2) or 61] or 0, DEC[s:byte(i + 3) or 61] or 0
		local v = a * 262144 + b * 4096 + c * 64 + d
		buffer.writeu8(out, o, bit32.rshift(v, 16)); o += 1
		if i + 2 <= n then buffer.writeu8(out, o, bit32.band(bit32.rshift(v, 8), 255)); o += 1 end
		if i + 3 <= n then buffer.writeu8(out, o, bit32.band(v, 255)); o += 1 end
	end
	return out, o
end

local TPL = {}
local function template(t)
	if TPL[t] then return TPL[t] end
	local f = folder:FindFirstChild(t)
	if not f then return nil end
	local T = { sc = f:GetAttribute("sc"), hip = f:GetAttribute("hip"), meshes = {} }
	local list = f:GetChildren()
	table.sort(list, function(x, y) return (x:GetAttribute("i") or 0) < (y:GetAttribute("i") or 0) end)
	for _, mp in ipairs(list) do
		local pos, rot, cc = mp:GetAttribute("pos"), mp:GetAttribute("rot"), mp:GetAttribute("c")
		table.insert(T.meshes, { name = mp.Name, parent = mp:GetAttribute("parent"), pos = { pos.X, pos.Y, pos.Z }, rot = rot and { rot.X, rot.Y, rot.Z } or nil, hidden = mp:GetAttribute("hidden"), c = { cc.X, cc.Y, cc.Z }, mp = mp, size = mp.Size })
	end
	TPL[t] = T
	return T
end

local VIS = workspace:FindFirstChild("NaranxiaUnitLooks") or Instance.new("Folder")
VIS.Name = "NaranxiaUnitLooks"; VIS.Parent = workspace
-- the game's animation, joint for joint (rendering/unit-animation.js animUnit), shared with the title army
local Pose = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaPose"))
local lp = Players.LocalPlayer
local State = NX:WaitForChild("State")
local Structs = workspace.Game:WaitForChild("Structures", 30)

-- puffs (effects.js puff): one hidden emitter moved to the spot and fired, for strokes of work and the poof of the dead
local PUFF = Instance.new("Part")
PUFF.Name = "NaranxiaPuff"; PUFF.Anchored = true; PUFF.CanCollide = false; PUFF.CanQuery = false; PUFF.CanTouch = false
PUFF.Transparency = 1; PUFF.Size = Vector3.new(0.2, 0.2, 0.2); PUFF.Parent = VIS
local PE = Instance.new("ParticleEmitter")
PE.Rate = 0; PE.LightInfluence = 1; PE.Shape = Enum.ParticleEmitterShape.Sphere; PE.SpreadAngle = Vector2.new(180, 180)
PE.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) })
PE.Parent = PUFF
local function puff(pos, col, n, life, size, up, grav)
	PUFF.CFrame = CFrame.new(pos)
	PE.Color = ColorSequence.new(col)
	PE.Lifetime = NumberRange.new(life * 0.7, life)
	PE.Size = NumberSequence.new(size)
	PE.Speed = NumberRange.new(up * 0.5, up)
	PE.Acceleration = Vector3.new(0, grav, 0)
	PE:Emit(n)
end

local rigs = {}
local CORPSES = {}
local nHi = 0
-- Minecraft death (animCorpses): tip over sideways in 0.5 s, red, then a white poof at 1 s (green sparks for the dead)
local function corpse(r)
	local look = r.look
	local list, rel = {}, {}
	for _, p in ipairs(look:GetChildren()) do
		if p:IsA("BasePart") and p.Transparency < 1 then list[#list + 1] = p; rel[#rel + 1] = r.cf:ToObjectSpace(p.CFrame) end
	end
	local hi
	if nHi < 30 then
		hi = Instance.new("Highlight")
		hi.FillColor = Color3.fromRGB(255, 30, 30); hi.FillTransparency = 0.45; hi.OutlineTransparency = 1
		hi.DepthMode = Enum.HighlightDepthMode.Occluded; hi.Parent = look
		nHi += 1
	end
	table.insert(CORPSES, { look = look, list = list, rel = rel, cf = r.cf, t = 0, dir = (math.random() < 0.5) and 1 or -1, z = r.z, big = r.ty == "brute", hi = hi })
	while #CORPSES > 48 do
		local o = table.remove(CORPSES, 1)
		if o.hi then nHi -= 1 end
		o.look:Destroy()
	end
end

-- HEROLOOK: what a hero wears (helm, cape, the rank's plume), drawn by NaranxiaHeroLook from the attributes the server writes on his unit
local HL = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaHeroLook"))
local DRESSA = { "Tier", "Cos_helmet", "Cos_cape", "Cos_colors" }
local function dress(r)
	if r.acc then for _, a in ipairs(r.acc) do a.p:Destroy() end end
	r.acc = nil
	local at = {}
	for _, k in ipairs(DRESSA) do at[k] = r.m:GetAttribute(k) end
	if r.try then for k, v in pairs(r.try) do at[k] = v end end -- TRYON: what he tries on in the Wardrobe (this machine only)
	r.acc = HL.dress(r, at)
	-- STOWED: how far what he wears reaches out of his back (from the torso's centre, studs), so what he carries there in the lobby
	-- (NaranxiaPose M.gear) hangs over it and not through it
	local bz
	local torso = r.pm and r.pm.torso
	for _, a in ipairs(r.acc or {}) do
		if a.on == torso then
			local o, sz = a.off, a.p.Size
			local z = o.Position.Z + math.abs(o.XVector.Z) * sz.X / 2 + math.abs(o.YVector.Z) * sz.Y / 2 + math.abs(o.ZVector.Z) * sz.Z / 2
			if not bz or z > bz then bz = z end
		end
	end
	if r.R then r.R.backZ = bz end
end

-- NAMEPLATE (a hundred players' wishes): under a hero's name, his class, his level and his rank's colour (the server's name card,
-- grown on this machine)
local CLSN
local PLATEC = { Color3.fromRGB(210, 214, 222), Color3.fromRGB(170, 205, 245), Color3.fromRGB(255, 205, 80) }
local function plate(m)
	if CLSN == nil then
		CLSN = false
		pcall(function() CLSN = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaClasses", 10)) end)
	end
	local pp = m.PrimaryPart
	local g = pp and pp:WaitForChild("HeroName", 5)
	if not g or g:FindFirstChild("Sub") then return end
	local top = g:FindFirstChildWhichIsA("TextLabel")
	if not top then return end
	g.Size = UDim2.new(0, 170, 0, 34)
	top.Size = UDim2.new(1, 0, 0.56, 0)
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"; sub.Position = UDim2.new(0, 0, 0.56, 0); sub.Size = UDim2.new(1, 0, 0.44, 0); sub.BackgroundTransparency = 1
	sub.Font = Enum.Font.GothamBold; sub.TextSize = 12; sub.TextStrokeTransparency = 0.3
	sub.Parent = g
	local function fill()
		local cls = m:GetAttribute("Class")
		local c = CLSN and CLSN.CLASSES and CLSN.CLASSES[cls]
		local lv = tonumber(m:GetAttribute("Lvl"))
		sub.Text = ((c and c.name) or "") .. (lv and ("  Lv " .. lv) or "")
		sub.TextColor3 = PLATEC[tonumber(m:GetAttribute("Tier")) or 1] or PLATEC[1]
	end
	fill()
	m:GetAttributeChangedSignal("Class"):Connect(fill)
	m:GetAttributeChangedSignal("Lvl"):Connect(fill)
	m:GetAttributeChangedSignal("Tier"):Connect(fill)
end

local function rig(m)
	if rigs[m] or not m:IsA("Model") or not m.Parent then return end
	local t = m:GetAttribute("Type")
	if not t then return end
	local T = template(t)
	if not m.Parent then return end
	if not T then if T == nil then task.delay(3, rig, m) end return end
	-- one tile = 4 studs; the game draws every unit at sc x UNITK (1.75), a touch of size per man (u.sv)
	local S = 4 * (T.sc or 1.35) * 1.75 * (0.95 + math.random() * 0.1)
	local look = Instance.new("Model")
	look.Name = t
	local r = { m = m, look = look, T = T, S = S, cf = m:GetPivot(), last = m:GetPivot().Position, ty = t, atkT = 0, hurtT = 0, hp = m:GetAttribute("HP") or 0 }
	local pm = {}
	for _, me in ipairs(T.meshes) do
		local p = me.mp:Clone()
		p.Size = me.size * S
		p.Name = me.name
		p.Transparency = me.hidden and 1 or 0
		if not SHADOW then p.CastShadow = false end
		p.Parent = look
		pm[me.name] = p
	end
	-- ATEASE: the King, and a hero who fights with a sword, have a planted sword to lean on at rest
	r.R = Pose.rig(T.meshes, S, pm, T.hip, tonumber(m:GetAttribute("Id")) or math.random(1, 999999), t == "king" or (m:GetAttribute("Hero") ~= nil and (t == "knight" or t == "captain")))
	r.pm = pm
	dress(r) -- HEROLOOK
	-- the server's own boxes are hidden here
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 elseif p:IsA("Decal") then p.Transparency = 1 end
	end
	-- what the server tells: a blow (Atk counter), a hit (HP down), walking, the peasant's job, work and load
	local function read()
		r.z = m:GetAttribute("Team") == "zombie"
		r.mine = m:GetAttribute("Team") == "player"
		r.boss = m:GetAttribute("Boss") == true
		r.wA = m:GetAttribute("W")
		r.job = m:GetAttribute("Job")
		r.work = m:GetAttribute("Work") == true
		r.carry = (m:GetAttribute("Carry") or "") ~= ""
		r.seat = m:GetAttribute("Seat") == true
		r.hero = m:GetAttribute("Hero") ~= nil
		r.run = m:GetAttribute("Run") == true
	end
	read()
	m.AttributeChanged:Connect(function(a)
		if a == "Atk" then r.atkT = Pose.ATKT
		elseif a == "HP" then
			local hp = m:GetAttribute("HP") or 0
			if hp < r.hp then r.hurtT = Pose.HURT end
			r.hp = hp
		elseif a == "Tier" or string.sub(a, 1, 4) == "Cos_" then dress(r) -- HEROLOOK
		elseif a == "Emote" then r.emNew = true -- CHEER: he plays his emote (the lobby's emote, NaranxiaWelcome C / button); ANIMPOLISH EMOTE
		else read() end
	end)
	look.Parent = VIS
	rigs[m] = r
	if m:GetAttribute("Hero") then task.spawn(plate, m) end -- NAMEPLATE
	nRigs += 1
	m.AncestryChanged:Connect(function()
		if m:IsDescendantOf(workspace) or rigs[m] ~= r then return end
		rigs[m] = nil
		nRigs -= 1
		if r.hp <= 0 and not r.hidden then corpse(r) else look:Destroy() end
	end)
end

-- LOBBYROOMS (a hundred players' wishes, lot 1): what the rooms of the lobby do on this machine
--  TRYON: a hero who steps up to a mannequin of the Wardrobe wears its helm or cape on his own body (this machine only) for as long as
--   he stands by it, and the mannequin offers what he can do with it (a button, E): Equip, Take off, or Buy for its coins (the server's own ops,
--   "equip" and "buy", checked there); a card over it says he is trying it on, or how the item is unlocked
--  RANKS: the class mannequins of the Armoury wear, in turn, the three ranks of their class (Recruit, Veteran, Champion), three
--   seconds each, the rank's name and level on a card under their name
local RSV = game:GetService("ReplicatedStorage")
local CLS, CAT
pcall(function() CLS = require(RSV:WaitForChild("NaranxiaClasses", 10)) end)
pcall(function() CAT = require(RSV:WaitForChild("NaranxiaCatalog", 10)) end)
local Cmd = NX:WaitForChild("Cmd", 10)
local LOBBY = Vector3.new(2400, 300, 0) -- the courtyard's centre (NaranxiaBastion LOBBY)
local function room(pos)
	local x, z = pos.X - LOBBY.X, pos.Z - LOBBY.Z
	if math.abs(pos.Y - LOBBY.Y) > 30 or x > -86 or x < -128 then return nil end
	return (z > 4) and "wardrobe" or ((z < -4) and "armoury" or nil)
end
local PRAW, PROF = nil, {}
local function profile()
	local raw = lp:GetAttribute("Profile")
	if raw ~= PRAW then
		PRAW = raw
		local ok, v = pcall(function() return HS:JSONDecode(raw) end)
		PROF = (ok and type(v) == "table") and v or {}
	end
	return PROF
end
local function card(parent, adornee, y, text, col, w)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(w or 130, 20); g.StudsOffsetWorldSpace = Vector3.new(0, y, 0); g.LightInfluence = 0; g.MaxDistance = 30
	local t = Instance.new("TextLabel")
	t.Name = "T"; t.Size = UDim2.fromScale(1, 1); t.BackgroundColor3 = Color3.fromRGB(24, 22, 30); t.BackgroundTransparency = 0.25
	t.Font = Enum.Font.GothamBold; t.TextScaled = true; t.TextColor3 = col; t.Text = text
	local u = Instance.new("UICorner"); u.CornerRadius = UDim.new(0, 6); u.Parent = t
	local pd = Instance.new("UIPadding"); pd.PaddingLeft = UDim.new(0, 6); pd.PaddingRight = UDim.new(0, 6); pd.PaddingTop = UDim.new(0, 3); pd.PaddingBottom = UDim.new(0, 3); pd.Parent = t
	t.Parent = g
	g.Adornee = adornee
	g.Parent = parent
	return g, t
end
local TRY = { r = nil, m = nil, gui = nil, pp = nil, key = nil, press = nil }
-- what the hero may do with the item he tries on: an action and the op that does it, or nil (and the unlock to show)
local function offer(id)
	local it = CAT and CAT.ITEMS and CAT.ITEMS[id]
	if not it then return nil end
	local p = profile()
	local cos = type(p.cos) == "table" and p.cos or {}
	local owns = false
	pcall(function() owns = CAT.owns(p, id, tonumber(p.acc) or 0) end)
	if owns then
		if cos[it.slot] == id then return "Take off", { "equip", it.slot, "" } end
		return "Equip", { "equip", it.slot, id }
	end
	local u = it.unlock or {}
	if u.kind == "coins" then return "Buy (" .. tostring(u.price) .. " coins)", { "buy", id } end
	return nil
end
local function tryUi(m)
	if TRY.gui then TRY.gui:Destroy() TRY.gui = nil end
	if TRY.pp then TRY.pp:Destroy() TRY.pp = nil end
	TRY.key = nil
	TRY.press = nil
	if not m then return end
	local ad = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not ad then return end
	local id = (m:GetAttribute("Cos_helmet") or "") ~= "" and m:GetAttribute("Cos_helmet") or m:GetAttribute("Cos_cape")
	local act, op = offer(id)
	TRY.key = tostring(act)
	-- WELCOME: the second step of the welcome card (NaranxiaWelcome): an item tried on
	do
		local pi = tonumber(profile().intro)
		if pi and pi < 15 and bit32.band(pi, 2) == 0 and Cmd then Cmd:FireServer("intro", "try") end
	end
	TRY.gui = card(m, ad, 5.2, act and "Trying it on" or "Trying it on - locked", Color3.fromRGB(255, 226, 140))
	if act then
		-- the hero has no Roblox character (he is a unit), so no ProximityPrompt shows: a button of our own at the foot of the screen,
		-- E or a click / tap; buying asks a second press within 3 s
		local g = Instance.new("ScreenGui")
		g.Name = "TryAct"; g.ResetOnSpawn = false; g.DisplayOrder = 5
		local bt = Instance.new("TextButton")
		bt.AnchorPoint = Vector2.new(0.5, 1); bt.Position = UDim2.new(0.5, 0, 1, -178); bt.Size = UDim2.fromOffset(300, 40)
		bt.BackgroundColor3 = (op[1] == "buy") and Color3.fromRGB(196, 150, 40) or Color3.fromRGB(60, 130, 74)
		bt.Font = Enum.Font.GothamBold; bt.TextScaled = true; bt.TextColor3 = Color3.new(1, 1, 1); bt.AutoButtonColor = true
		local nm = (CAT.ITEMS[id] and CAT.ITEMS[id].name) or ""
		local key = game:GetService("UserInputService").TouchEnabled and "" or "[E] "
		local label = key .. act .. "  -  " .. nm
		bt.Text = label
		local u = Instance.new("UICorner"); u.CornerRadius = UDim.new(0, 8); u.Parent = bt
		local st = Instance.new("UIStroke"); st.Thickness = 2; st.Color = Color3.fromRGB(24, 22, 30); st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = bt
		local pd = Instance.new("UIPadding"); pd.PaddingLeft = UDim.new(0, 10); pd.PaddingRight = UDim.new(0, 10); pd.PaddingTop = UDim.new(0, 7); pd.PaddingBottom = UDim.new(0, 7); pd.Parent = bt
		bt.Parent = g
		g.Parent = lp:WaitForChild("PlayerGui")
		local armed = 0
		TRY.press = function()
			if op[1] == "buy" and os.clock() > armed then
				armed = os.clock() + 3
				bt.Text = key .. "again to buy " .. nm
				task.delay(3, function() if bt.Parent and os.clock() >= armed then bt.Text = label end end)
				return
			end
			armed = 0
			if Cmd then Cmd:FireServer(table.unpack(op)) end
		end
		bt.Activated:Connect(function() if TRY.press then TRY.press() end end)
		TRY.pp = g
	else
		TRY.press = nil
	end
end
game:GetService("UserInputService").InputBegan:Connect(function(io, gpe)
	if gpe or io.KeyCode ~= Enum.KeyCode.E or not TRY.press then return end
	TRY.press()
end)
local RANKC = { Color3.fromRGB(220, 220, 220), Color3.fromRGB(190, 210, 235), Color3.fromRGB(255, 210, 90) }
local RANKG = {} -- the rank cards of the Armoury's mannequins, by model
task.spawn(function()
	while true do
		task.wait(0.25)
		local id = lp:GetAttribute("HeroId")
		local me
		if id and id ~= 0 then for m, r in pairs(rigs) do if r.m:GetAttribute("Id") == id then me = r break end end end
		local near, nd = nil, 4.5
		local inLobby = lp:GetAttribute("InGame") ~= true
		if me and inLobby then
			local p = me.cf.Position
			for m, r in pairs(rigs) do
				if r ~= me and m:GetAttribute("Lobby") and room(r.cf.Position) == "wardrobe" and ((m:GetAttribute("Cos_helmet") or "") ~= "" or (m:GetAttribute("Cos_cape") or "") ~= "") then
					local q = r.cf.Position
					local d = Vector2.new(q.X - p.X, q.Z - p.Z).Magnitude
					if d < nd and math.abs(q.Y - p.Y) < 6 then nd, near = d, m end
				end
			end
		end
		-- TRYCAM (100 players' wishes: "I cannot see my helm"): standing still by a mannequin, the view swings in front of him (NaranxiaKing
		-- eases to the CFrame of the attribute TryCam); one step and it goes back
		if me and near then
			local p = me.cf.Position
			if TRY.lastP and (p - TRY.lastP).Magnitude > 0.3 then TRY.stillT = os.clock() end
			TRY.lastP = p
			TRY.stillT = TRY.stillT or os.clock()
			if os.clock() - TRY.stillT > 0.7 then
				local lv = me.cf.LookVector
				local fl = Vector3.new(lv.X, 0, lv.Z)
				fl = fl.Magnitude > 0.01 and fl.Unit or Vector3.new(0, 0, -1)
				local rt = fl:Cross(Vector3.yAxis)
				local head = p + Vector3.new(0, me.S * 0.55, 0)
				lp:SetAttribute("TryCam", CFrame.lookAt(head + fl * 9 + rt * 3.5 + Vector3.new(0, 1.6, 0), head - Vector3.new(0, 0.8, 0)))
			else
				lp:SetAttribute("TryCam", nil)
			end
		else
			TRY.stillT, TRY.lastP = nil, nil
			if lp:GetAttribute("TryCam") ~= nil then lp:SetAttribute("TryCam", nil) end
		end
		if TRY.r ~= me or TRY.m ~= near then
			if TRY.r and TRY.r ~= me then TRY.r.try = nil if rigs[TRY.r.m] then dress(TRY.r) end end
			TRY.r, TRY.m = me, near
			if me then
				me.try = near and { Cos_helmet = near:GetAttribute("Cos_helmet"), Cos_cape = near:GetAttribute("Cos_cape") } or nil
				if me.try then for k, v in pairs(me.try) do if v == nil or v == "" then me.try[k] = nil end end end
				dress(me)
			end
			tryUi(near)
		elseif near then
			-- bought or equipped since: the offer changes
			local idn = (near:GetAttribute("Cos_helmet") or "") ~= "" and near:GetAttribute("Cos_helmet") or near:GetAttribute("Cos_cape")
			if tostring((offer(idn))) ~= TRY.key then tryUi(near) end
		end
		-- RANKS: the Armoury's class mannequins wear their class's ranks in turn
		if inLobby and CLS and CLS.TIERS then
			local k = math.floor(os.clock() / 3) % #CLS.TIERS + 1
			for m, r in pairs(rigs) do
				if m:GetAttribute("Lobby") and room(r.cf.Position) == "armoury" then
					if r.rank ~= k then
						r.rank = k
						r.try = { Tier = k }
						dress(r)
						local ad = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
						local g = RANKG[m]
						if (not g or not g.Parent) and ad then g = card(m, ad, 4.6, "", RANKC[1], 110) g.MaxDistance = 26 RANKG[m] = g end
						if g then
							local tr = CLS.TIERS[k]
							g.T.Text = tr.name .. " - level " .. tr.level
							g.T.TextColor3 = RANKC[k] or RANKC[1]
						end
					end
				end
			end
		end
	end
end)

-- after a beaten wave the men cheer for 3 s (waves.js cheer())
local cheerT, lastPhase = 0, State:GetAttribute("Phase")
local cheerN = 0 -- ANIMPOLISH EMOTE: beaten waves counted, so each hero plays his victory emote once at the cheer
State:GetAttributeChangedSignal("Phase"):Connect(function()
	local ph = State:GetAttribute("Phase")
	if lastPhase == "wave" and ph == "rest" then cheerT = 3; cheerN += 1 end
	lastPhase = ph
end)
-- barracks of the player for the drills, refreshed every 2 s
local BAR, barT = {}, 0
local function barracks()
	table.clear(BAR)
	if not Structs then return end
	for _, s in ipairs(Structs:GetChildren()) do
		if s:GetAttribute("Type") == "barracks" and (s:GetAttribute("Built") or 0) >= 1 and (s:GetAttribute("HP") or 0) > 0 then BAR[#BAR + 1] = s:GetPivot().Position end
	end
end
local KINGS = {}
local IN = { dt = 0, clock = 0, ty = "", z = false, wl = false, atk = 0, hurt = 0, job = nil, work = false, carry = false, ttl = false, mine = false, cheer = false, kingBy = false, drill = false, calm = false, boss = false }

local frameN = 0
local parts, cfs = {}, {}
RunS.RenderStepped:Connect(function(dt0)
	frameN += 1
	if UNET then UNET.ensure() end
	local clock = os.clock()
	local posed, posedNear = 0, 0
	-- the shadows of a great crowd go (and come back when it thins), looked at every two seconds
	shT -= dt0
	if shT <= 0 then
		shT = 2
		local mx = tonumber(workspace:GetAttribute("UnitShadowMax")) or 300
		local want = SHADOW
		if nRigs > mx then want = false elseif nRigs < mx * 0.75 then want = true end
		if want ~= SHADOW then
			SHADOW = want
			for _, r in pairs(rigs) do for _, p in pairs(r.pm) do p.CastShadow = want end end
		end
	end
	local camPos = workspace.CurrentCamera.CFrame.Position
	table.clear(parts) table.clear(cfs)
	cheerT = math.max(0, cheerT - dt0)
	barT -= dt0
	if barT <= 0 then barT = 2; barracks() end
	local calm = lp:GetAttribute("ReduceMotion") == true
	local lobbyNow = lp:GetAttribute("InGame") ~= true
	local peace = (State:GetAttribute("Zombies") or 0) == 0
	-- the Kings walking this frame, for the salute
	table.clear(KINGS)
	for _, r in pairs(rigs) do if r.ty == "king" and r.mine and r.wl then KINGS[#KINGS + 1] = r.cf.Position end end
	local camLook = workspace.CurrentCamera.CFrame.LookVector
	-- OFFSCREEN: the cosine of the screen's half diagonal + 10 degrees
	local vs = workspace.CurrentCamera.ViewportSize
	local offC = math.cos(math.min(3, math.atan(math.tan(math.rad(workspace.CurrentCamera.FieldOfView) / 2) * math.sqrt(1 + (vs.X / math.max(1, vs.Y)) ^ 2)) + 0.17))
	for m, r in pairs(rigs) do
		local dt = dt0
		local piv = m:GetPivot()
		local rel = piv.Position - camPos
		local d = rel.Magnitude
		local far = d > 420
		if far ~= r.hidden then r.hidden = far; r.look.Parent = far and nil or VIS end
		r.atkT -= dt0; r.hurtT -= dt0
		if far then continue end
		-- units beyond 170 studs are posed every fourth frame
		if not r.slot then r.slot = math.random(0, 7) end
		-- BEHIND: men well behind the camera (over 107 degrees off the view, beyond 40 studs) are posed like the middle distance
		-- OFFSCREEN / FAR: out of the view like the middle distance; beyond 300 studs every eighth frame
		local mid = d > NEARR or (d > 40 and rel:Dot(camLook) < offC * d)
		local every = (d > 300) and 8 or 4
		if mid and (frameN + r.slot) % every ~= 0 then continue end
		if mid then dt *= every end
		posed += 1
		if not mid then posedNear += 1 end
		local jump = (piv.Position - r.cf.Position).Magnitude
		-- (a box eased from the packets is already smooth: the body follows it closer)
		if jump > 24 then r.cf = piv else r.cf = r.cf:Lerp(piv, 1 - math.exp(-dt * ((UNET and UNET.isLive(m)) and 22 or 10))) end
		local bp = r.cf.Position
		local v = (Vector3.new(bp.X, 0, bp.Z) - Vector3.new(r.last.X, 0, r.last.Z)).Magnitude / math.max(dt, 1e-3)
		r.last = bp
		-- walking: the server's W flag (u.walk), or the ground speed when the server does not send it
		if r.wA ~= nil then r.wl = r.wA else r.wl = v > 0.6 end
		IN.dt, IN.clock, IN.ty, IN.z, IN.wl, IN.atk, IN.hurt = dt, clock, r.ty, r.z, r.wl, r.atkT, r.hurtT
		IN.job, IN.work, IN.carry, IN.mine, IN.boss, IN.calm = r.job, r.work, r.carry, r.mine, r.boss, calm
		-- ANIMPOLISH EMOTE: a hero plays the victory emote he wears (attribute Cos_emote, NaranxiaCatalog emote.*: its pose and length)
		-- when he asks for it, and once when a wave is beaten; the other men cheer as in the game
		if r.cheerN == nil then r.cheerN = cheerN end
		if r.cheerN ~= cheerN then
			r.cheerN = cheerN
			if r.hero and cheerT > 0 then r.emNew = true end
		end
		if r.emNew then
			r.emNew = nil
			local it = CAT and CAT.ITEMS and CAT.ITEMS[m:GetAttribute("Cos_emote") or ""]
			local lk = it and it.look
			r.emK = (lk and Pose.EMOTES and Pose.EMOTES[lk.pose]) and lk.pose or "cheer"
			r.emD = math.max(0.6, tonumber(lk and lk.dur) or 2.2)
			r.emoteT = r.emD
		end
		r.emoteT = math.max(0, (r.emoteT or 0) - dt)
		IN.cheer = cheerT > 0 and not r.hero
		IN.emote = r.emoteT > 0 and r.emK or nil
		IN.emoteP = r.emoteT > 0 and 1 - r.emoteT / r.emD or 0
		-- ATEASE in the battle; STOWED in the lobby (weapon and shield on the back; the banner stays in hand); QUICKMARCH
		-- ROOMEASE (the 8/10 pass: the rooms' mannequins held their swords up and out, a crowd of blades over the capes): the men
		-- the lobby stands about (attribute Lobby) hold their weapon at ease, as a hero does in the battle
		IN.hero = (r.hero and not lobbyNow) or (lobbyNow and not r.hero and m:GetAttribute("Lobby") == true)
		IN.stow = r.hero and lobbyNow and r.ty ~= "bannerman"
		IN.run = r.run
		-- SMOOTHSTRIDE / ANIMPOLISH STRIDE: every man's steps follow how fast he goes over the ground (studs a second), his turning
		-- (yaw, + to his left) leans him into the turn, his height tells a landing; the middle distance skips the idle extras
		IN.sp = 1
		IN.gv = v
		local lv = r.cf.LookVector
		IN.yaw = math.atan2(-lv.X, -lv.Z)
		IN.y = bp.Y
		IN.mid = mid
		local kb, dr = false, false
		if r.mine and not r.wl and r.atkT <= 0 then
			for _, kp in ipairs(KINGS) do if math.abs(kp.X - bp.X) < 12 and math.abs(kp.Z - bp.Z) < 12 then kb = true break end end
			if peace and not kb then
				for _, b in ipairs(BAR) do if math.abs(b.X - bp.X) < 56 and math.abs(b.Z - bp.Z) < 56 then dr = true break end end
			end
		end
		IN.kingBy, IN.drill = kb, dr
		Pose.solve(r.R, IN)
		if r.seat then
			-- THRONEYARD: seated as on the title's throne: legs out before him, hands on the throne's arms, his head looking about slowly
			local st = r.R.st
			st.lL, st.lR = -1.5, -1.5
			st.ax, st.az = -0.28 + math.sin(clock * 0.7) * 0.02, -0.18
			st.lx, st.lz = -0.28, 0.18
			st.by, st.bx = 0, -0.04
			st.hy = math.sin(clock * 0.23) * 0.35
			st.hx = 0.04 + math.sin(clock * 0.31) * 0.05
			st.lunge, st.rc, st.hop = 0, 0, 0
			st.bz, st.bty, st.spin = 0, 0, 0 -- ANIMPOLISH: no weight shift, turn lean or spin on the throne
			if r.R.rsw then r.R.rsw.p.Transparency = 1 end
		end
		-- the stroke of work throws a puff before the man (18 px of the game = 1.8 studs)
		if r.R.st.fx and d < 170 then
			puff(bp + r.cf.LookVector * 1.8 + Vector3.new(0, 1, 0), Pose.CHOPC[r.job] or Color3.fromRGB(204, 204, 204), 3, 0.6, 0.5, 4, -6)
		end
		local n0 = #parts
		Pose.place(r.R, r.cf, parts, cfs)
		if r.acc then
			-- HEROLOOK: what the hero wears follows his head and his torso (their place of this frame), upright like the unit
			local n1, rot = #parts, r.cf.Rotation
			if r.R.st.spin ~= 0 then rot = rot * CFrame.Angles(0, r.R.st.spin, 0) end -- ANIMPOLISH EMOTE: the cape turns with the spin
			for _, a in ipairs(r.acc) do
				local at = a.on.Position
				for i = n0 + 1, n1 do if parts[i] == a.on then at = cfs[i].Position break end end
				parts[#parts + 1] = a.p; cfs[#cfs + 1] = CFrame.new(at) * rot * a.off
			end
		end
	end
	-- the dead tip over, then vanish in a poof
	for i = #CORPSES, 1, -1 do
		local c = CORPSES[i]
		c.t += dt0
		-- ANIMPOLISH DEATH: the same timing (down by 0.5 s, the poof at 1 s), with weight: the knees buckle a moment (0.1 s, the body
		-- sinks), then he topples gathering speed (eased in, as a fall) and bounces once on the ground before lying still
		local t = c.t
		local ang, sink
		if t < 0.1 then
			ang, sink = c.dir * 0.08 * (t / 0.1), -0.25 * (t / 0.1)
		elseif t < 0.5 then
			local q = (t - 0.1) / 0.4
			ang, sink = c.dir * (0.08 + 1.4908 * q * q), -0.25 * (1 - q)
		else
			local q = math.min(1, (t - 0.5) / 0.22)
			ang, sink = c.dir * (1.5708 - 0.14 * math.sin(q * math.pi) * (1 - q * 0.5)), 0
		end
		local base = c.cf * CFrame.new(0, sink, 0) * CFrame.Angles(0, 0, ang)
		for j, pt in ipairs(c.list) do parts[#parts + 1] = pt; cfs[#cfs + 1] = base * c.rel[j] end
		if c.t > 1.0 then
			local pos = c.cf.Position + Vector3.new(0, 1.4, 0)
			puff(pos, Color3.fromRGB(239, 239, 239), c.big and 16 or 9, 0.85, c.big and 0.8 or 0.52, 6, 2.8)
			puff(pos, Color3.fromRGB(189, 189, 189), c.big and 8 or 4, 0.7, 0.4, 4, 2)
			if c.z then
				puff(pos, Color3.fromRGB(184, 240, 64), 2, 1.4, 0.32, 9.6, -13.6)
				puff(pos, Color3.fromRGB(240, 255, 96), 1, 1.4, 0.28, 10.4, -13.6)
			end
			if c.hi then nHi -= 1 end
			c.look:Destroy()
			table.remove(CORPSES, i)
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	-- the radius of the bodies posed every frame follows the load
	local budget = tonumber(workspace:GetAttribute("UnitPoseBudget")) or 150
	if posedNear > budget then NEARR = math.max(48, NEARR * 0.96) elseif posedNear < budget * 0.7 and NEARR < 170 then NEARR = math.min(170, NEARR * 1.03) end
	if UNET then UNET.posedF, UNET.partsF, UNET.rigs = posed, #parts, nRigs end
end)

local function watch(m)
	if m:IsA("Model") and m:GetAttribute("Type") and m.Parent == Units then task.spawn(rig, m) end
end
for _, m in ipairs(Units:GetChildren()) do watch(m) end
Units.ChildAdded:Connect(function(m) task.wait(0.05) watch(m) end)
