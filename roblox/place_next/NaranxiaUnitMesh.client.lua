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

-- HEROLOOK (revamp "Heroes of the bastion", lots 3 and 5): what a hero wears over the game's model, read from the attributes the
-- server writes on his unit. Tier (1 recruit, 2 veteran, 3 champion): a plume on the head, iron grey then gold, and gold shoulder
-- pieces for the champion. Cos_helmet: a cap in the item's colour. Cos_cape: a cloth down the back. Cos_colors: a tabard on the chest.
-- Plain blocks that follow the head and the torso of the drawn body (moved with the same BulkMoveTo as the body, tipped over with it
-- when he falls). Looks only: nothing here changes the fight.
local CATALOG
local function heroCol(id, fallback)
	if type(id) ~= "string" or id == "" then return fallback end
	if CATALOG == nil then
		local cm = game:GetService("ReplicatedStorage"):FindFirstChild("NaranxiaCatalog")
		if not cm then return fallback end
		local ok, v = pcall(require, cm)
		CATALOG = (ok and type(v) == "table") and v or false
	end
	local it = CATALOG and type(CATALOG.ITEMS) == "table" and CATALOG.ITEMS[id]
	local v = type(it) == "table" and it.look or nil
	if type(v) == "table" and not v[1] then v = v.color or v.col or v.c or v.main or v.primary end
	if typeof(v) == "Color3" then return v end
	if type(v) == "string" then
		local ok, c = pcall(Color3.fromHex, v)
		if ok then return c end
	end
	if type(v) == "table" and tonumber(v[1]) and tonumber(v[2]) and tonumber(v[3]) then return Color3.fromRGB(v[1], v[2], v[3]) end
	return fallback
end
local function dress(r)
	if r.acc then for _, a in ipairs(r.acc) do a.p:Destroy() end end
	r.acc = nil
	local m = r.m
	local tier = tonumber(m:GetAttribute("Tier")) or 0
	local helm, cape, cols = m:GetAttribute("Cos_helmet") or "", m:GetAttribute("Cos_cape") or "", m:GetAttribute("Cos_colors") or ""
	-- the default items (nothing worn: "helmet.none", "cape.none", the kingdom's own colours) draw nothing
	if helm:sub(-5) == ".none" then helm = "" end
	if cape:sub(-5) == ".none" then cape = "" end
	if cols == "colors.azure" or cols:sub(-5) == ".none" then cols = "" end
	if tier < 2 and helm == "" and cape == "" and cols == "" then return end
	local head, torso = r.pm and r.pm.head, r.pm and r.pm.torso
	if not head or not torso then return end
	local acc = {}
	local function add(on, size, off, col, mat)
		local p = Instance.new("Part")
		p.Name = "HeroLook"; p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = mat or Enum.Material.SmoothPlastic; p.Color = col; p.Size = size
		p.CFrame = r.cf * off
		p.Parent = r.look
		acc[#acc + 1] = { p = p, on = on, off = off }
	end
	-- the unit looks along -Z: +Z is his back, +Y up; the offsets are from the centre of the head or of the torso
	local hw, hh = math.max(head.Size.X, head.Size.Z), head.Size.Y
	local tw, th, td = math.max(torso.Size.X, torso.Size.Z), torso.Size.Y, math.min(torso.Size.X, torso.Size.Z)
	local GOLD, IRON = Color3.fromRGB(240, 205, 115), Color3.fromRGB(196, 200, 212)
	local top = hh * 0.5
	if helm ~= "" then
		add(head, Vector3.new(hw * 1.14, hh * 0.44, hw * 1.14), CFrame.new(0, hh * 0.34, 0), heroCol(helm, Color3.fromRGB(150, 156, 170)), Enum.Material.Metal)
		top = hh * 0.56
	end
	if tier >= 2 then
		local ph = hh * (tier >= 3 and 0.75 or 0.5)
		add(head, Vector3.new(hw * 0.2, ph, hw * 0.55), CFrame.new(0, top + ph / 2, hw * 0.1), tier >= 3 and GOLD or IRON)
	end
	if tier >= 3 then
		for _, sx in ipairs({ -1, 1 }) do
			add(torso, Vector3.new(tw * 0.34, th * 0.14, td * 1.2), CFrame.new(sx * tw * 0.52, th * 0.44, 0), GOLD, Enum.Material.Metal)
		end
	end
	if cape ~= "" then
		local ct = math.max(0.12, td * 0.16)
		add(torso, Vector3.new(tw * 0.96, th * 1.3, ct), CFrame.new(0, -th * 0.16, td / 2 + ct / 2 + 0.04) * CFrame.Angles(math.rad(-7), 0, 0), heroCol(cape, heroCol(cols, Color3.fromRGB(56, 92, 190))), Enum.Material.Fabric)
	end
	if cols ~= "" then
		local ct = math.max(0.08, td * 0.1)
		add(torso, Vector3.new(tw * 0.52, th * 0.86, ct), CFrame.new(0, -th * 0.05, -(td / 2 + ct / 2 + 0.02)), heroCol(cols, Color3.fromRGB(56, 92, 190)), Enum.Material.Fabric)
	end
	if #acc > 0 then r.acc = acc end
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
	r.R = Pose.rig(T.meshes, S, pm, T.hip, tonumber(m:GetAttribute("Id")) or math.random(1, 999999), t == "king")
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
	end
	read()
	m.AttributeChanged:Connect(function(a)
		if a == "Atk" then r.atkT = Pose.ATKT
		elseif a == "HP" then
			local hp = m:GetAttribute("HP") or 0
			if hp < r.hp then r.hurtT = Pose.HURT end
			r.hp = hp
		elseif a == "Tier" or string.sub(a, 1, 4) == "Cos_" then dress(r) -- HEROLOOK
		else read() end
	end)
	look.Parent = VIS
	rigs[m] = r
	nRigs += 1
	m.AncestryChanged:Connect(function()
		if m:IsDescendantOf(workspace) or rigs[m] ~= r then return end
		rigs[m] = nil
		nRigs -= 1
		if r.hp <= 0 and not r.hidden then corpse(r) else look:Destroy() end
	end)
end

-- after a beaten wave the men cheer for 3 s (waves.js cheer())
local cheerT, lastPhase = 0, State:GetAttribute("Phase")
State:GetAttributeChangedSignal("Phase"):Connect(function()
	local ph = State:GetAttribute("Phase")
	if lastPhase == "wave" and ph == "rest" then cheerT = 3 end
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
		IN.cheer = cheerT > 0
		local kb, dr = false, false
		if r.mine and not r.wl and r.atkT <= 0 then
			for _, kp in ipairs(KINGS) do if math.abs(kp.X - bp.X) < 12 and math.abs(kp.Z - bp.Z) < 12 then kb = true break end end
			if peace and not kb then
				for _, b in ipairs(BAR) do if math.abs(b.X - bp.X) < 56 and math.abs(b.Z - bp.Z) < 56 then dr = true break end end
			end
		end
		IN.kingBy, IN.drill = kb, dr
		Pose.solve(r.R, IN)
		-- the stroke of work throws a puff before the man (18 px of the game = 1.8 studs)
		if r.R.st.fx and d < 170 then
			puff(bp + r.cf.LookVector * 1.8 + Vector3.new(0, 1, 0), Pose.CHOPC[r.job] or Color3.fromRGB(204, 204, 204), 3, 0.6, 0.5, 4, -6)
		end
		local n0 = #parts
		Pose.place(r.R, r.cf, parts, cfs)
		if r.acc then
			-- HEROLOOK: what the hero wears follows his head and his torso (their place of this frame), upright like the unit
			local n1, rot = #parts, r.cf.Rotation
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
		local p = math.min(1, c.t / 0.5)
		local e = p * p * (3 - 2 * p)
		local base = c.cf * CFrame.Angles(0, 0, c.dir * 1.5708 * e)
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
