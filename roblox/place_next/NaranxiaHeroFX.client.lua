-- NaranxiaHeroFX (hd-heroes3): what the game shows and the hero's ground-level view did not. Visual only, reads what the server already
-- replicates (State: Night, Weather, Goal, GoalText; the buildings, units and features around the player).
--   the dark veil (game: gameplay/light-state.js, rendering/veil.js): while the night is deep the unlit ground lies under a bank of
--     purple mist that towers at the edge of the light; NaranxiaWorldFX makes the darkness and the fog wall, this script the mist, the
--     torches the heroes, bannermen and captains carry, and wider pools of light round the great buildings
--   small life bars over the dead that were just hit, fire and smoke on damaged buildings, lightning in the rain,
--   a beam over the chests and the camps of the dead, and over the State's "Goal"
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local G = workspace:WaitForChild("Game")
local Units = G:WaitForChild("Units")
local FS = G:WaitForChild("Structures")
local pg = lp:WaitForChild("PlayerGui")
-- the server's reach of every building's light, in tiles (NaranxiaServer LIGHTR)
local LIGHTR = { castle = 16, keep = 12, tower = 10, gate = 5, barracks = 5, academy = 5, market = 5, storage = 5, house = 4, lighthouse = 24, forester = 4, guild = 5,
	observatory = 6, granary = 4, bell = 5, sanctuary = 7, beacon = 12, orchard = 3, forge = 6, embassy = 4, warroom = 5, sappers = 4, lamppost = 6, fountain = 3 }
local VEIL = Color3.fromRGB(86, 52, 140)
local local3d = Instance.new("Folder")
local3d.Name = "HeroFX"
local3d.Parent = workspace

local function inGame() return lp:GetAttribute("InGame") == true and not lp:GetAttribute("Title") end
local function anchor(size, cf)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
	p.Transparency = 1; p.Size = size; p.CFrame = cf
	p.Parent = local3d
	return p
end

-- ===== who carries a light: heroes (a torch), bannermen, captains, class dragons =====
local CARRY = {} -- model -> { light, radius of lit ground in studs }
local torchB = -1
-- hd-perf3: only the torches nearest the view burn (workspace attribute TorchMax, 12): two hundred heroes in one yard were two
-- hundred lights. The lit ground (the veil's mist) still counts every carrier.
local TL = {}
local function torches()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local cp = cam.CFrame.Position
	local mx = tonumber(workspace:GetAttribute("TorchMax")) or 12
	local n = 0
	for _, c in pairs(CARRY) do
		n += 1
		TL[n] = c
		local pp = c[1].Parent
		c[3] = pp and (pp.Position - cp).Magnitude or 1e9
	end
	for i = n + 1, #TL do TL[i] = nil end
	if n > mx then table.sort(TL, function(a, b) return a[3] < b[3] end) end
	for i = 1, n do
		local on = i <= mx
		local L = TL[i][1]
		if L.Enabled ~= on then L.Enabled = on end
	end
end
local function carrier(m)
	if CARRY[m] or not m:IsA("Model") or m.Parent ~= Units then return end
	local r
	if m:GetAttribute("Kind") == "Dragon" then r = 20
	elseif m:GetAttribute("Team") == "zombie" then return
	elseif m:GetAttribute("Owner") then r = 16
	elseif m:GetAttribute("Type") == "bannerman" then r = 22
	elseif m:GetAttribute("Type") == "captain" then r = 18 end
	if not r then return end
	local pp = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
	if not pp then return end
	local L = Instance.new("PointLight")
	L.Name = "Torch"; L.Color = Color3.fromRGB(255, 190, 110); L.Range = math.min(60, r * 1.9); L.Shadows = false
	L.Brightness = math.max(0, torchB)
	L.Parent = pp
	CARRY[m] = { L, r }
	m.AncestryChanged:Connect(function() if not m:IsDescendantOf(workspace) then CARRY[m] = nil end end)
end

-- ===== life bars over the dead that were just hit =====
local BARS, FREE, LASTHP = {}, {}, {} -- (hd-perf3: plain tables emptied when the model goes: a weak key on an Instance can be dropped while it lives)
Units.ChildRemoved:Connect(function(m) LASTHP[m] = nil end)
local nbars = 0
local function showBar(m, hp)
	local mx = m:GetAttribute("MaxHP") or 0
	local pp = m.PrimaryPart
	if mx <= 0 or not pp or hp <= 0 then return end
	local b = BARS[m]
	if not b then
		if (pp.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > 170 then return end
		b = table.remove(FREE)
		if not b then
			if nbars >= 48 then return end
			nbars += 1
			local g = Instance.new("BillboardGui")
			g.Name = "FoeLife"; g.LightInfluence = 0; g.MaxDistance = 190; g.ResetOnSpawn = false
			local bg = Instance.new("Frame")
			bg.Size = UDim2.fromScale(1, 1); bg.BackgroundColor3 = Color3.fromRGB(20, 12, 14); bg.BorderSizePixel = 0; bg.Parent = g
			local f = Instance.new("Frame")
			f.Name = "Fill"; f.BackgroundColor3 = Color3.fromRGB(230, 60, 50); f.BorderSizePixel = 0; f.Position = UDim2.fromScale(0.04, 0.16); f.Parent = bg
			g.Parent = pg
			b = { g = g, f = f }
		end
		local big = m:GetAttribute("Boss") == true
		b.g.Size = UDim2.new(big and 9 or 3.8, 0, big and 0.9 or 0.5, 0)
		b.g.StudsOffsetWorldSpace = Vector3.new(0, pp.Size.Y / 2 + 1.4, 0)
		b.g.Adornee = pp
		b.g.Enabled = true
		BARS[m] = b
	end
	b.f.Size = UDim2.fromScale(0.92 * math.clamp(hp / mx, 0, 1), 0.68)
	b.t = os.clock() + 3
end
local function foe(m)
	if not m:IsA("Model") or m:GetAttribute("Team") ~= "zombie" then return end
	LASTHP[m] = m:GetAttribute("HP") or 0
	m:GetAttributeChangedSignal("HP"):Connect(function()
		local hp = m:GetAttribute("HP") or 0
		local was = LASTHP[m] or hp
		LASTHP[m] = hp
		if hp < was and inGame() then showBar(m, hp) end
	end)
end
local function unitAdded(m)
	task.wait(0.3)
	if m.Parent ~= Units then return end
	carrier(m)
	foe(m)
end
for _, m in ipairs(Units:GetChildren()) do task.spawn(unitAdded, m) end
Units.ChildAdded:Connect(unitAdded)

-- ===== the lit ground, as the server counts it (NaranxiaServer nightTick), from what is streamed in =====
local LIT, LITN = {}, 0
local HALF = {}
FS.ChildRemoved:Connect(function(s) HALF[s] = nil end)
local function litAt(x, z)
	for i = 1, LITN, 3 do
		local dx, dz = x - LIT[i], z - LIT[i + 1]
		if dx * dx + dz * dz < LIT[i + 2] * LIT[i + 2] then return true end
	end
	return false
end
local POOLS = {} -- building -> { the four far lights of a great building }
local function relight(lb)
	LITN = 0
	for _, s in ipairs(FS:GetChildren()) do
		local t = s:GetAttribute("Type")
		if t and t ~= "wall" and (s:GetAttribute("Built") or 1) >= 1 then
			local h = HALF[s]
			if not h then local e = s:GetExtentsSize() h = math.min(40, math.max(e.X, e.Z) / 2) HALF[s] = h end
			local r = LIGHTR[t] or 4
			local p = s:GetPivot().Position
			local R = h + r * 6 + ((r <= 7) and 20 or 0)
			LIT[LITN + 1], LIT[LITN + 2], LIT[LITN + 3] = p.X, p.Z, R
			LITN += 3
			-- a great light reaches farther than one PointLight (60 studs): four more round it
			if r >= 12 and not POOLS[s] then
				local list = {}
				for k = 0, 3 do
					local a = k * math.pi / 2 + math.pi / 4
					local q = anchor(Vector3.new(1, 1, 1), CFrame.new(p.X + math.cos(a) * R * 0.62, p.Y + 14, p.Z + math.sin(a) * R * 0.62))
					local L = Instance.new("PointLight")
					L.Color = Color3.fromRGB(255, 160, 80); L.Range = 60; L.Shadows = false; L.Brightness = 0; L.Parent = q
					list[k + 1] = L
				end
				POOLS[s] = list
			end
		end
	end
	for s, list in pairs(POOLS) do
		if not s:IsDescendantOf(workspace) then
			for _, L in ipairs(list) do L.Parent:Destroy() end
			POOLS[s] = nil
		else
			for _, L in ipairs(list) do if L.Brightness ~= lb then L.Brightness = lb end end
		end
	end
	for m, c in pairs(CARRY) do
		local p = m:GetPivot().Position
		LIT[LITN + 1], LIT[LITN + 2], LIT[LITN + 3] = p.X, p.Z, c[2]
		LITN += 3
	end
	local hz = G:FindFirstChild("HeroZones")
	if hz then
		for _, q in ipairs(hz:GetChildren()) do
			if q:GetAttribute("Type") == "banner" then
				LIT[LITN + 1], LIT[LITN + 2], LIT[LITN + 3] = q.Position.X, q.Position.Z, q:GetAttribute("R") or 20
				LITN += 3
			end
		end
	end
end

-- ===== the veil's mist: a grid of cells round the hero, fixed to the world; a cell of unlit ground breathes purple mist, taller where it meets the light =====
local CELL, NC = 26, 3
local cells = {}
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local rpw
for i = 1, (2 * NC + 1) ^ 2 do
	local p = anchor(Vector3.new(CELL, 2, CELL), CFrame.new(0, -500, 0))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(VEIL, Color3.fromRGB(34, 22, 66))
	e.LightEmission = 0.25; e.LightInfluence = 0
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.62), NumberSequenceKeypoint.new(0.7, 0.7), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new(11, 19)
	e.Lifetime = NumberRange.new(4, 5.5); e.Speed = NumberRange.new(0.5, 1.6); e.SpreadAngle = Vector2.new(70, 70)
	e.Rotation = NumberRange.new(0, 360); e.RotSpeed = NumberRange.new(-10, 10); e.Acceleration = Vector3.new(0.5, 0.08, 0.3)
	e.Rate = 0
	e.Parent = p
	cells[i] = { p = p, e = e, key = nil, rate = 0 }
end
local function heroSpot()
	local id = lp:GetAttribute("HeroId") or 0
	if id ~= 0 then
		for m in pairs(CARRY) do if m:GetAttribute("Id") == id then return m:GetPivot().Position end end
	end
	local cf = workspace.CurrentCamera.CFrame
	return cf.Position + cf.LookVector * 40
end
local function mist(vk)
	if vk <= 0 then
		for _, c in ipairs(cells) do if c.rate ~= 0 then c.rate = 0; c.e.Rate = 0 end end
		return
	end
	local vw = workspace:FindFirstChild("VoxelWorld")
	if not vw then return end
	if rpw ~= vw then rpw = vw; rp.FilterDescendantsInstances = { vw } end
	local hp = heroSpot()
	local ci, cj = math.floor(hp.X / CELL + 0.5), math.floor(hp.Z / CELL + 0.5)
	local n = 0
	for i = -NC, NC do
		for j = -NC, NC do
			n += 1
			local c = cells[n]
			local x, z = (ci + i) * CELL, (cj + j) * CELL
			local rate, tall = 0, false
			if not litAt(x, z) then
				tall = litAt(x + CELL, z) or litAt(x - CELL, z) or litAt(x, z + CELL) or litAt(x, z - CELL)
				rate = (tall and 6 or 2.5) * vk
			end
			local key = (ci + i) * 65536 + (cj + j)
			if rate > 0 and (c.key ~= key or c.tall ~= tall) then
				local hit = workspace:Raycast(Vector3.new(x, hp.Y + 160, z), Vector3.new(0, -420, 0), rp)
				if hit then
					c.key, c.tall = key, tall
					c.p.Size = Vector3.new(CELL, tall and 16 or 2, CELL)
					c.p.CFrame = CFrame.new(x, hit.Position.Y + (tall and 9 or 2.5), z)
				else rate = 0 end
			end
			if c.rate ~= rate then c.rate = rate; c.e.Rate = rate end
		end
	end
end

-- ===== fire and smoke on a damaged building (half its life: smoke and a small fire; a quarter: a great one) =====
local FIRES = {}
local function fires()
	local n = 0
	for s in pairs(FIRES) do n += 1 end
	for _, s in ipairs(FS:GetChildren()) do
		local hp, mx = s:GetAttribute("HP"), s:GetAttribute("MaxHP")
		local lvl = 0
		if hp and mx and mx > 0 and hp > 0 and (s:GetAttribute("Built") or 1) >= 1 then
			local f = hp / mx
			lvl = (f < 0.25 and 2) or (f < 0.55 and 1) or 0
			if s:GetAttribute("Type") == "wall" and lvl < 2 then lvl = 0 end
		end
		local F = FIRES[s]
		if lvl > 0 and not F and n < 24 then
			local e = s:GetExtentsSize()
			local a = anchor(Vector3.new(math.min(10, e.X * 0.4), 1, math.min(10, e.Z * 0.4)), CFrame.new(s:GetPivot().Position + Vector3.new(0, math.min(30, e.Y * 0.55), 0)))
			local fi = Instance.new("Fire"); fi.Heat = 12; fi.Parent = a
			local sm = Instance.new("Smoke"); sm.Color = Color3.fromRGB(60, 56, 54); sm.RiseVelocity = 7; sm.Opacity = 0.25; sm.Parent = a
			F = { a = a, fi = fi, sm = sm, lvl = 0 }
			FIRES[s] = F
			n += 1
		end
		if F and F.lvl ~= lvl then
			if lvl == 0 then F.a:Destroy(); FIRES[s] = nil
			else F.lvl = lvl; F.fi.Size = (lvl == 2) and 16 or 8; F.sm.Size = (lvl == 2) and 14 or 7 end
		end
	end
	for s, F in pairs(FIRES) do if not s:IsDescendantOf(workspace) then F.a:Destroy(); FIRES[s] = nil end end
end

-- ===== beams: the chests and the camps of the dead a hero can go to, and the State's Goal =====
local BEAMS = {}
local function beam(pos, col, text, far)
	local p = anchor(Vector3.new(0.9, 110, 0.9), CFrame.new(pos + Vector3.new(0, 56, 0)))
	p.Transparency = 0.55; p.Material = Enum.Material.Neon; p.Color = col
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(190, 24); g.AlwaysOnTop = true; g.MaxDistance = far; g.LightInfluence = 0
	g.StudsOffsetWorldSpace = Vector3.new(0, -44, 0)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1); t.BackgroundTransparency = 1; t.Font = Enum.Font.Arcade; t.TextSize = 17; t.TextColor3 = col; t.TextStrokeTransparency = 0.2; t.Text = text
	t.Parent = g
	g.Parent = p
	return p, t
end
local goalP, goalL, goalAt
local function beams()
	local F = G:FindFirstChild("Features")
	local on = inGame()
	if F and on then
		for _, m in ipairs(F:GetChildren()) do
			local k = m:GetAttribute("Kind")
			if (k == "Ruins" or k == "Camp") and not BEAMS[m] and not m:GetAttribute("Done") then
				BEAMS[m] = beam(m:GetPivot().Position, (k == "Ruins") and Color3.fromRGB(255, 214, 90) or Color3.fromRGB(130, 255, 110), (k == "Ruins") and "Treasure" or "Camp of the dead", 420)
			end
		end
	end
	for m, p in pairs(BEAMS) do
		if not on or not m:IsDescendantOf(workspace) or m:GetAttribute("Done") then p:Destroy(); BEAMS[m] = nil end
	end
	local gv = on and State:GetAttribute("Goal") or nil
	if typeof(gv) ~= "Vector3" then gv = nil end
	if gv ~= goalAt then
		goalAt = gv
		if goalP then goalP:Destroy(); goalP, goalL = nil, nil end
		if gv then goalP, goalL = beam(gv, Color3.fromRGB(255, 244, 200), "", 2000) end
	end
	if goalL then
		local d = (heroSpot() - goalAt).Magnitude
		goalL.Text = (State:GetAttribute("GoalText") or "Goal") .. "  " .. math.floor(d / 4) .. " m"
	end
end

-- ===== lightning in the rain (game weather.js: a flash, then the rumble), and the purple of the veil on a hero caught in the dark =====
local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "HeroFXFlash"
flash.Parent = Lighting
local nextBolt = os.clock() + 12
local tint = 0

-- ===== FXPOLISH: the hero's own moments, in the game's pixel manner: small cubes of light, never a cloud of particles =====
--   level up (Fx "LevelUp", to his machine only): a ring of gold and white cubes rises round his hero, a ring of flat squares opens on
--     the ground, a short warm flash; dash (player attribute HeroDash counts up, every machine sees it): a puff of grey cubes left
--     behind his feet; emote (unit attribute Emote counts up): a few gold cubes pop over his head.
-- One pool of 40 cubes for all of it: a burst that finds the pool empty is shortened or dropped. Graphics "Fast" halves the cubes;
-- Reduce motion keeps them in place (they only fade) and drops the flash. Visual only.
local okP, PREFS = pcall(function() return require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaPrefs", 10)) end)
if not okP then PREFS = nil end
local function calm() return lp:GetAttribute("ReduceMotion") == true or (PREFS ~= nil and PREFS.get("rm") == true) end
local function fast() return PREFS ~= nil and PREFS.get("gfx") == 0 end
local CUBES, CUBEN = {}, 0
local function cube()
	local c = table.remove(CUBES)
	if c then return c end
	if CUBEN >= 40 then return nil end
	CUBEN += 1
	c = Instance.new("Part")
	c.Name = "PixelFX"; c.Anchored = true; c.CanCollide = false; c.CanQuery = false; c.CanTouch = false; c.CastShadow = false
	c.Material = Enum.Material.Neon; c.TopSurface = Enum.SurfaceType.Smooth; c.BottomSurface = Enum.SurfaceType.Smooth
	return c
end
local function free(c) c.Parent = nil; CUBES[#CUBES + 1] = c end
-- one cube from a to b in t seconds, size s0 to s1, fading from tr0 to fully clear; spin: a quarter turn on the way (none when calm)
local function fly(col, s0, s1, a, b, t, tr0, spin)
	local c = cube()
	if not c then return end
	local still = calm()
	if still then b = a end
	c.Color = col; c.Size = Vector3.one * s0; c.Transparency = tr0
	c.CFrame = CFrame.new(a)
	c.Parent = local3d
	local goal = { Transparency = 1, Size = Vector3.one * s1, CFrame = CFrame.new(b) * ((spin and not still) and CFrame.Angles(0, math.pi / 2, math.pi / 4) or CFrame.identity) }
	local tw = TweenService:Create(c, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tw.Completed:Once(function() free(c) end)
	tw:Play()
end
-- a hero's model: his unit (Owner = his UserId, attribute Hero)
local function heroOf(plr)
	if not plr then return nil end
	for _, m in ipairs(Units:GetChildren()) do
		if m:GetAttribute("Hero") and m:GetAttribute("Owner") == plr.UserId then return m end
	end
	return nil
end
local function feet(m)
	local cf, sz = m:GetBoundingBox()
	return cf.Position - Vector3.new(0, sz.Y / 2, 0), math.clamp(sz.Y, 4, 12)
end
local GOLDC, WHITEC, GREYC = Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 248, 222), Color3.fromRGB(200, 196, 188)
local function levelUp()
	local m = heroOf(lp)
	if not m then return end
	local f, h = feet(m)
	local n = fast() and 6 or 12
	for i = 1, n do
		local a = i / n * math.pi * 2
		local r = 2.2 + (i % 2) * 0.5
		local p0 = f + Vector3.new(math.cos(a) * r, 0.4, math.sin(a) * r)
		local p1 = f + Vector3.new(math.cos(a + 0.9) * r * 0.6, h * (0.9 + (i % 3) * 0.15), math.sin(a + 0.9) * r * 0.6)
		fly((i % 3 == 0) and WHITEC or GOLDC, 0.45, 0.1, p0, p1, 1.0 + (i % 4) * 0.08, 0.05, true)
	end
	for i = 1, (fast() and 4 or 8) do
		local a = i / (fast() and 4 or 8) * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		fly(GOLDC, 0.35, 0.2, f + d * 1.2 + Vector3.new(0, 0.15, 0), f + d * 4.2 + Vector3.new(0, 0.15, 0), 0.7, 0.15, false)
	end
	if not calm() then
		-- a short warm flash on him (one light, gone in half a second)
		local q = anchor(Vector3.one, CFrame.new(f + Vector3.new(0, h * 0.6, 0)))
		local L = Instance.new("PointLight")
		L.Color = Color3.fromRGB(255, 210, 120); L.Range = 14; L.Brightness = 2.2; L.Shadows = false; L.Parent = q
		local tw = TweenService:Create(L, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 })
		tw.Completed:Once(function() q:Destroy() end)
		tw:Play()
	end
end
local FxEv = NX:FindFirstChild("Fx")
if FxEv then
	local lastLv = 0
	FxEv.OnClientEvent:Connect(function(kind)
		if kind ~= "LevelUp" or lp:GetAttribute("Title") or os.clock() - lastLv < 1.5 then return end
		lastLv = os.clock()
		pcall(levelUp)
	end)
end
local function dash(plr)
	local m = heroOf(plr)
	if not m then return end
	local cam = workspace.CurrentCamera
	local f = feet(m)
	if cam and (f - cam.CFrame.Position).Magnitude > 160 then return end
	local look = m:GetPivot().LookVector
	local back = Vector3.new(-look.X, 0, -look.Z)
	if back.Magnitude < 0.1 then back = Vector3.new(0, 0, 1) end
	back = back.Unit
	local side = Vector3.new(-back.Z, 0, back.X)
	for i = 1, (fast() and 3 or 5) do
		local o = side * ((i - 3) * 0.45)
		fly(GREYC, 0.4, 0.05, f + o + Vector3.new(0, 0.3, 0), f + o + back * (1.5 + i * 0.2) + Vector3.new(0, 0.9 + (i % 2) * 0.4, 0), 0.4, 0.3, true)
	end
end
local DASHN = {}
local function watchPlayer(plr)
	DASHN[plr] = plr:GetAttribute("HeroDash") or 0
	plr:GetAttributeChangedSignal("HeroDash"):Connect(function()
		local n = plr:GetAttribute("HeroDash") or 0
		local was = DASHN[plr] or n
		DASHN[plr] = n
		if n > was and not lp:GetAttribute("Title") then pcall(dash, plr) end
	end)
end
for _, plr in ipairs(Players:GetPlayers()) do watchPlayer(plr) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(plr) DASHN[plr] = nil end)
local EMOTEN = {}
local function emote(m)
	local cam = workspace.CurrentCamera
	local f, h = feet(m)
	if cam and (f - cam.CFrame.Position).Magnitude > 140 then return end
	local top = f + Vector3.new(0, h + 0.6, 0)
	for i = 1, (fast() and 3 or 6) do
		local a = i / 6 * math.pi * 2
		fly((i % 2 == 0) and WHITEC or GOLDC, 0.3, 0.12, top, top + Vector3.new(math.cos(a) * 1.6, 1.2 + (i % 3) * 0.4, math.sin(a) * 1.6), 0.8, 0.05, true)
	end
end
local function watchEmote(m)
	if not m:IsA("Model") or EMOTEN[m] ~= nil then return end
	EMOTEN[m] = m:GetAttribute("Emote") or 0
	m:GetAttributeChangedSignal("Emote"):Connect(function()
		local n = m:GetAttribute("Emote") or 0
		local was = EMOTEN[m] or n
		EMOTEN[m] = n
		if n > was and m:GetAttribute("Hero") and not lp:GetAttribute("Title") then pcall(emote, m) end
	end)
end
for _, m in ipairs(Units:GetChildren()) do watchEmote(m) end
Units.ChildAdded:Connect(watchEmote)
Units.ChildRemoved:Connect(function(m) EMOTEN[m] = nil end)

local a25, a5, a1, a2 = 0, 0, 0, 0
RunS.Heartbeat:Connect(function(dt)
	a25 += dt; a5 += dt; a1 += dt; a2 += dt
	if a25 >= 0.25 then
		a25 = 0
		local now = os.clock()
		for m, b in pairs(BARS) do
			if b.t < now or not m:IsDescendantOf(workspace) then
				b.g.Enabled = false; b.g.Adornee = nil
				BARS[m] = nil
				FREE[#FREE + 1] = b
			end
		end
		-- the veil clings to a hero outside the kingdom's lights (the player's attribute "Dark")
		local want = (lp:GetAttribute("Dark") == true and inGame()) and 1 or 0
		if tint ~= want then
			tint += math.clamp(want - tint, -0.25, 0.25)
			flash.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(214, 190, 255), tint)
		end
	end
	if a5 >= 0.5 then
		a5 = 0
		local nv = State:GetAttribute("Night") or 0
		local on = inGame()
		local vk = on and math.clamp((nv - 0.5) / 0.3, 0, 1) or 0
		local tb = on and 1.6 * math.clamp((nv - 0.2) / 0.4, 0, 1) or 0
		if tb ~= torchB then
			torchB = tb
			for _, c in pairs(CARRY) do c[1].Brightness = tb end
		end
		local ok, e = pcall(relight, 1.8 * vk)
		if not ok then warn("NaranxiaHeroFX lights: " .. tostring(e)) end
		if tb > 0 then pcall(torches) end
		ok, e = pcall(mist, vk)
		if not ok then warn("NaranxiaHeroFX mist: " .. tostring(e)) end
		if on and State:GetAttribute("Weather") == 1 and os.clock() > nextBolt then
			nextBolt = os.clock() + 9 + math.random() * 14
			flash.Brightness = 0.55
			TweenService:Create(flash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
		end
	end
	if a1 >= 1 then
		a1 = 0
		local ok, e = pcall(fires)
		if not ok then warn("NaranxiaHeroFX fires: " .. tostring(e)) end
	end
	if a2 >= 2 then
		a2 = 0
		local ok, e = pcall(beams)
		if not ok then warn("NaranxiaHeroFX beams: " .. tostring(e)) end
	end
end)
