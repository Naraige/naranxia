--!strict
-- RPAmbience (client): the castle's sound and mood. Music by place and by the throne hour, ambience beds by room (the murmur
-- of the hall, fires, water, rain on the stones), the fountain heard where it stands, hammer strokes in the smithies, blades in the Training Hall, the
-- bell before and at the throne hour, reverb by place, flickering fires near the player, a colour grade per floor and dust
-- in the light of the Grand Hall. Volumes follow the Music and Ambience settings (player attributes P_music, P_ambience).
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local Castle = require(RS:WaitForChild("RP"):WaitForChild("RPCastle"))
local rng = Random.new()

local function group(name)
	local g = SoundService:FindFirstChild(name) or Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	return g
end
local MUSIC, AMB, FX = group("RPMusic"), group("RPAmbience"), group("RPEffects")
local function volumes()
	local m, a = lp:GetAttribute("P_music"), lp:GetAttribute("P_ambience")
	-- soft by default: the castle is a place to talk in
	MUSIC.Volume = (type(m) == "number" and m or 1) * 0.22
	AMB.Volume = (type(a) == "number" and a or 1) * 0.4
	FX.Volume = (type(a) == "number" and a or 1) * 0.35
end
volumes()
lp:GetAttributeChangedSignal("P_music"):Connect(volumes)
lp:GetAttributeChangedSignal("P_ambience"):Connect(volumes)

local function sound(id, parent, grp, vol, loop)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = vol or 0.5
	s.Looped = loop or false
	s.SoundGroup = grp
	s.Parent = parent
	return s
end

-- ===== where the player is =====
local function context()
	local key = lp:GetAttribute("RoomKey") or ""
	local place = lp:GetAttribute("Room") or ""
	local li = lp:GetAttribute("Level") or 1
	local lv = Castle.LEVELS[li]
	return key, place, lv and lv.key or "hall"
end
local function throneOpen() return workspace:GetServerTimeNow() % 3600 < 600 end

-- ===== music =====
local TRACKS = {
	-- all medieval: lute, lyre and a dance of about 1400 between the halls, lutes and fiddles in the tavern, drums for the throne
	calm = { 93176902923482, 86731472483471, 1846124410, 124599571588768, 94766055718561 },
	tavern = { 137023744071437, 116079409060113, 138384771239589, 118107681971739, 112148206676703, 93280438567176 },
	battle = { 1848097296, 9048541013 },
	chapel = { 1848113591 },
	crypt = { 1836707211 },
}
local ROOM_MOOD = { tavern = "tavern", banquet = "tavern", market = "tavern", chapel = "chapel", crypt = "crypt", dungeon = "crypt", secret = "crypt", cistern = "crypt" }
local function moodNow()
	local key = context()
	if ROOM_MOOD[key] then return ROOM_MOOD[key] end
	if throneOpen() then return "battle" end
	return "calm"
end
local MUSIC_VOL = { calm = 0.45, tavern = 0.5, battle = 0.4, chapel = 0.45, crypt = 0.5 }
local musicFolder = Instance.new("Folder"); musicFolder.Name = "RPMusicTracks"; musicFolder.Parent = SoundService
local playing: Sound? = nil
local curMood = nil
local lastIdx = {}
local function pick(mood)
	local list = TRACKS[mood]
	local i = rng:NextInteger(1, #list)
	if #list > 1 and i == lastIdx[mood] then i = i % #list + 1 end
	lastIdx[mood] = i
	return list[i]
end
local function fadeOut(s: Sound)
	local tw = TweenService:Create(s, TweenInfo.new(2.5), { Volume = 0 })
	tw.Completed:Connect(function() s:Destroy() end)
	tw:Play()
end
local playId = 0
local function startMood(mood)
	curMood = mood
	playId += 1
	local my = playId
	if playing then fadeOut(playing); playing = nil end
	local s = sound(pick(mood), musicFolder, MUSIC, 0, false)
	playing = s
	s:Play()
	TweenService:Create(s, TweenInfo.new(3), { Volume = MUSIC_VOL[mood] }):Play()
	s.Ended:Connect(function()
		if playId ~= my then return end
		playing = nil
		s:Destroy()
		-- calm music leaves a silence between pieces; the others go on
		if mood == "calm" then task.wait(rng:NextNumber(18, 40)) end
		if playId == my then startMood(moodNow()) end
	end)
end

-- ===== ambience beds =====
local beds = {
	walla = sound(9112833422, SoundService, AMB, 0, true),
	fire = sound(9112780438, SoundService, AMB, 0, true),
	water = sound(9120552550, SoundService, AMB, 0, true),
	rain = sound(9112852918, SoundService, AMB, 0, true),
}
for _, s in pairs(beds) do s:Play() end
local WALLA = { tavern = 0.4, market = 0.42, banquet = 0.3, ballroom = 0.22, training = 0.2, kitchen = 0.16, bakery = 0.12 }
local FIRE = { forge = 0.55, kitchen = 0.45, bakery = 0.45, tavern = 0.32, banquet = 0.25, armoury = 0.22, alchemy = 0.2, throne = 0.12, salon = 0.18, bedroom = 0.18, library = 0.14 }
local WATER = { baths = 0.42, cistern = 0.5, wintergarden = 0.3 }
local function bedTargets()
	local key, place, lvk = context()
	local t = { walla = 0, fire = 0, water = 0, rain = 0 }
	if key ~= "" then
		t.walla = WALLA[key] or 0
		t.fire = FIRE[key] or 0
		t.water = WATER[key] or 0
	elseif place == "Grand Hall" then t.walla = 0.34
	elseif place == "Great Stair" then t.walla = 0.06
	else t.walla = 0.12 end
	if lvk == "guard" then t.rain = math.max(t.rain, 0.22) end
	if lvk == "towers" then t.rain = math.max(t.rain, 0.3) end
	return t
end

-- ===== reverb by place =====
local REVERB = {
	chapel = Enum.ReverbType.ConcertHall, throne = Enum.ReverbType.Auditorium, ballroom = Enum.ReverbType.Auditorium,
	banquet = Enum.ReverbType.Auditorium, library = Enum.ReverbType.LivingRoom, bedroom = Enum.ReverbType.LivingRoom,
	salon = Enum.ReverbType.LivingRoom, corridor = Enum.ReverbType.Hallway, baths = Enum.ReverbType.Bathroom,
	cistern = Enum.ReverbType.SewerPipe, crypt = Enum.ReverbType.Cave, dungeon = Enum.ReverbType.Cave, secret = Enum.ReverbType.Cave,
}
local function reverb()
	local key, place, lvk = context()
	if REVERB[key] then return REVERB[key] end
	if key ~= "" then return lvk == "guard" and Enum.ReverbType.Cave or Enum.ReverbType.StoneRoom end
	if place == "Grand Hall" then return Enum.ReverbType.Auditorium end
	if lvk == "guard" then return Enum.ReverbType.Cave end
	return Enum.ReverbType.StoneCorridor
end

-- ===== colour grade per floor =====
local cc = Lighting:FindFirstChild("RPLevelCC") or Instance.new("ColorCorrectionEffect")
cc.Name = "RPLevelCC"
cc.Parent = Lighting
local GRADE = {
	hall = { 0, 0.04, 0, Color3.fromRGB(255, 247, 238) },
	smiths = { 0, 0.06, -0.04, Color3.fromRGB(255, 236, 220) },
	noble = { 0.02, 0.06, 0.1, Color3.fromRGB(255, 244, 228) },
	residence = { 0, 0.03, 0.02, Color3.fromRGB(255, 238, 226) },
	market = { 0.01, 0.05, 0.06, Color3.fromRGB(255, 240, 224) },
	kitchens = { 0.01, 0.04, 0.04, Color3.fromRGB(255, 236, 216) },
	guard = { -0.03, 0.08, -0.22, Color3.fromRGB(208, 216, 236) },
	scholars = { 0, 0.04, -0.02, Color3.fromRGB(246, 242, 236) },
	towers = { 0.02, 0.06, -0.06, Color3.fromRGB(234, 241, 255) },
}
local gradeKey
local function grade(lvk)
	if lvk == gradeKey then return end
	gradeKey = lvk
	local g = GRADE[lvk] or GRADE.hall
	TweenService:Create(cc, TweenInfo.new(2), { Brightness = g[1], Contrast = g[2], Saturation = g[3], TintColor = g[4] }):Play()
end

-- ===== hammer strokes in the smithies =====
local ANVIL = { 9113445305, 9113447467, 9113447191 }
local anvils = {}
for i, id in ipairs(ANVIL) do anvils[i] = sound(id, SoundService, FX, 0.32, false) end
task.spawn(function()
	while true do
		task.wait(rng:NextNumber(1.6, 4.2))
		local key = context()
		if key == "forge" or key == "armoury" then
			for _ = 1, rng:NextInteger(1, 3) do
				local s = anvils[rng:NextInteger(1, #anvils)]
				s.PlaybackSpeed = rng:NextNumber(0.92, 1.08)
				s.Volume = key == "forge" and 0.34 or 0.2
				s.TimePosition = 0
				s:Play()
				task.wait(rng:NextNumber(0.45, 0.75))
			end
		end
	end
end)

-- ===== blades crossing in the Training Hall =====
local CLASH = { 5763723309, 87914869031548 }
local clashes = {}
for i, id in ipairs(CLASH) do clashes[i] = sound(id, SoundService, FX, 0.22, false) end
task.spawn(function()
	while true do
		task.wait(rng:NextNumber(2.5, 6))
		if context() == "training" then
			for _ = 1, rng:NextInteger(2, 4) do
				local c = clashes[rng:NextInteger(1, #clashes)]
				c.PlaybackSpeed = rng:NextNumber(0.9, 1.1)
				c.TimePosition = 0
				c:Play()
				task.wait(rng:NextNumber(0.35, 0.9))
			end
		end
	end
end)

-- ===== the bell: five minutes before the throne hour, and when it opens =====
local bell = sound(9113804436, SoundService, FX, 0.42, false)
task.spawn(function()
	local last = workspace:GetServerTimeNow() % 3600
	while true do
		task.wait(0.5)
		local t = workspace:GetServerTimeNow() % 3600
		if (last < 3300 and t >= 3300) or (t < last) then bell.TimePosition = 0; bell:Play() end
		last = t
	end
end)

-- ===== the fountain, heard where it stands; dust in the light of the Grand Hall =====
task.spawn(function()
	if not lp:GetAttribute("CastleReady") then lp:GetAttributeChangedSignal("CastleReady"):Wait() end
	local castle = workspace:FindFirstChild("Castle")
	if not castle then return end
	for _, d in ipairs(castle:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "FountainSound" then
			local s = sound(9120552550, d, AMB, 0.35, true)
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMinDistance, s.RollOffMaxDistance = 8, 70
			s:Play()
		end
	end
	local hall
	for _, lv in ipairs(Castle.LEVELS) do if lv.lobbyCF then hall = lv.lobbyCF end end
	if hall then
		local P = 0.16
		local p = Instance.new("Part")
		p.Name = "HallDust"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
		p.Size = Vector3.new(600 * P, 14, 600 * P)
		p.CFrame = hall * CFrame.new(320 * P, 10, 0)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Rate = 22
		e.Lifetime = NumberRange.new(8, 14)
		e.Speed = NumberRange.new(0.1, 0.4)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = Vector3.new(0, -0.02, 0)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(0.8, 0.08), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(0.7, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Color = ColorSequence.new(Color3.fromRGB(255, 230, 180))
		e.LightEmission = 0.5
		e.LightInfluence = 0.4
		e.RotSpeed = NumberRange.new(-20, 20)
		e.Enabled = lp:GetAttribute("P_particles") ~= false
		e.Parent = p
		lp:GetAttributeChangedSignal("P_particles"):Connect(function() e.Enabled = lp:GetAttribute("P_particles") ~= false end)
		p.Parent = castle
	end
end)

-- ===== fires flicker near the player =====
local fires = {}
task.spawn(function()
	if not lp:GetAttribute("CastleReady") then lp:GetAttributeChangedSignal("CastleReady"):Wait() end
	local castle = workspace:FindFirstChild("Castle")
	if not castle then return end
	for _, d in ipairs(castle:GetDescendants()) do
		if d:IsA("PointLight") and d.Parent and d.Parent:IsA("BasePart") then
			local c = d.Color
			if c.R > 0.9 and c.G < 0.7 and c.B < 0.4 then
				fires[#fires + 1] = { l = d, b = d.Brightness, p = d.Parent, s = rng:NextNumber(0, 100), k = rng:NextNumber(5, 9) }
			end
		end
	end
end)
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.08 then return end
	acc = 0
	local cam = workspace.CurrentCamera
	if not cam or #fires == 0 then return end
	local here = cam.CFrame.Position
	local t = os.clock()
	for _, f in ipairs(fires) do
		local l = f.l
		if l.Enabled and f.p.Parent and (f.p.Position - here).Magnitude < 70 then
			local n = math.noise(t * f.k * 0.35, f.s) * 0.5 + math.noise(t * f.k, f.s + 7) * 0.25
			l.Brightness = f.b * (0.88 + n * 0.4)
		end
	end
end)

-- ===== the main loop: mood, beds, reverb, grade =====
task.spawn(function()
	while true do
		local mood = moodNow()
		if mood ~= curMood then startMood(mood) end
		local tg = bedTargets()
		for k, s in pairs(beds) do s.Volume += (tg[k] - s.Volume) * 0.25 end
		SoundService.AmbientReverb = reverb()
		local _, _, lvk = context()
		grade(lvk)
		task.wait(0.25)
	end
end)
