-- Sounds and music: the game's themes (menu, calm, night, battle, boss, triumph, defeat), and the game's sound cues.
local Players = game:GetService("Players")
local SS = game:GetService("SoundService")
local RunS = game:GetService("RunService")
local Debris = game:GetService("Debris")
local lp = Players.LocalPlayer
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local State, Fx = NX:WaitForChild("State"), NX:WaitForChild("Fx")
local ID = {
	calm = 1839906422, battle = 137177134668386, hit = 138293953015099, horn = 6875748361, groan = 109819443674858,
	arrow = 135439236702677, build = 9120891869, fire = 72170291712338, click = 88442833509532,
}
-- the volumes of the settings (Music, Sound effects: the game squares them; 0.55 is its default) and Mute when the game is hidden
function VOLM() local v = lp:GetAttribute("P_vM") or 0.55 return (v / 0.55) ^ 2 end
function VOLS() local v = lp:GetAttribute("P_vS") or 0.55 return (v / 0.55) ^ 2 end
BGMUTE = false
game:GetService("UserInputService").WindowFocusReleased:Connect(function() BGMUTE = lp:GetAttribute("P_mbg") == true end)
game:GetService("UserInputService").WindowFocused:Connect(function() BGMUTE = false end)
local function on() return lp:GetAttribute("Sound") ~= false and not BGMUTE end
local function mk(id, vol, loop, parent)
	local s = Instance.new("Sound")
	s.SoundId = (id and id ~= 0 and id ~= "") and ("rbxassetid://" .. id) or ""; s.Volume = vol; s.Looped = loop or false -- (QA: no "rbxassetid://0", it failed to load in the log)
	s.Parent = parent or SS
	return s
end
local function at(id, pos, vol, pitch)
	if not on() then return end
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.Transparency = 1; p.Size = Vector3.new(1, 1, 1); p.CFrame = CFrame.new(pos); p.Parent = workspace
	local s = mk(id, vol or 0.6, false, p)
	s.RollOffMaxDistance = 260; s.RollOffMinDistance = 20; s.PlaybackSpeed = pitch or (0.92 + math.random() * 0.16)
	s:Play()
	Debris:AddItem(p, 4)
end
local function ui(id, vol) if on() then local s = mk(id, vol or 0.5) s:Play() Debris:AddItem(s, 3) end end
-- MUSIC: the game's own themes (recorded from its generative music), ids in NX attributes Mus_<theme>; old library tracks as fallback
local THEMES = { "menu", "calm", "night", "battle", "boss", "triumph", "defeat" }
local FALLBACK = { menu = ID.calm, calm = ID.calm, night = ID.calm, battle = ID.battle, boss = ID.battle }
local LEVEL = { menu = 0.45, calm = 0.35, night = 0.35, battle = 0.42, boss = 0.48, triumph = 0.5, defeat = 0.5 }
local MUS = {}
local function musId(th) local v = NX:GetAttribute("Mus_" .. th) return (v and v ~= 0 and v ~= "") and v or FALLBACK[th] end
for _, th in ipairs(THEMES) do
	local id = musId(th)
	local stinger = th == "triumph" or th == "defeat"
	local snd = mk(id or 0, 0, not stinger)
	if not id then snd.SoundId = "" end
	MUS[th] = snd
	if not stinger and id then snd:Play() end
	NX:GetAttributeChangedSignal("Mus_" .. th):Connect(function()
		local nid = musId(th)
		if nid then snd.SoundId = "rbxassetid://" .. tostring(nid); if not stinger then snd:Play() end end
	end)
end
-- themes sharing a fallback track would double it: only one Sound per id plays
local function want()
	if lp:GetAttribute("Title") then return "menu" end
	if lp:GetAttribute("InGame") ~= true then return "calm" end -- hd-quality4: the lobby is not the battle
	local ph = State:GetAttribute("Phase")
	if ph == "over" then return nil end
	local bn = State:GetAttribute("BossName")
	if ph == "wave" and bn and bn ~= "" then return "boss" end
	if ph == "wave" then return "battle" end
	if (State:GetAttribute("Night") or 0) > 0.5 then return "night" end
	return "calm"
end
local function sting(th)
	local snd = MUS[th]
	if not on() or not snd or snd.SoundId == "" then return end
	snd.Volume = LEVEL[th] * VOLM(); snd.TimePosition = 0; snd:Play()
end
local lastPh = State:GetAttribute("Phase")
State:GetAttributeChangedSignal("Phase"):Connect(function()
	local ph = State:GetAttribute("Phase")
	if lp:GetAttribute("InGame") ~= true then lastPh = ph return end -- the stingers are the battle's
	if lastPh == "wave" and ph == "rest" then sting("triumph") elseif ph == "over" then sting("defeat") end
	lastPh = ph
end)
-- SNDPOLISH: crossfades. Each loop moves linearly to its level in FADE[target] seconds (the old exponential ease took ~4 s to settle
-- and left a long tail of two tracks). Into a battle is quick, back to calm is slow. A loop that has faded out is paused (resumed
-- where it stopped), so only the audible themes play. Themes that share one track (menu, calm, night all fall back to ID.calm)
-- hand over the playing position and the volume at once: the same music goes on, never two copies of it out of phase.
local FADE = { menu = 2.5, calm = 3, night = 3.5, battle = 1.2, boss = 1 }
local LOBBYK = 0.85 -- SNDPOLISH: the lobby's calm sits a little under the battle's calm: the hall's ambience fills the rest
local lastCur
RunS.Heartbeat:Connect(function(dt)
	local cur = on() and want() or nil
	local stingOn = MUS.triumph.IsPlaying or MUS.defeat.IsPlaying
	if cur ~= lastCur then
		local new = cur and MUS[cur]
		if new and new.SoundId ~= "" then
			-- the same track already sounding under another theme: carry it on
			local src
			for _, th in ipairs(THEMES) do
				local s = MUS[th]
				if th ~= cur and th ~= "triumph" and th ~= "defeat" and s.SoundId == new.SoundId and s.Volume > 0.002
					and (not src or s.Volume > src.Volume) then src = s end
			end
			if src then
				new.TimePosition = src.TimePosition
				new.Volume = math.max(new.Volume, src.Volume); src.Volume = 0
			end
		end
		lastCur = cur
	end
	local lvl = cur and LEVEL[cur] * VOLM() * ((cur == "calm" and lp:GetAttribute("InGame") ~= true) and LOBBYK or 1) or 0
	local step = dt / (cur and FADE[cur] or 1.5)
	for _, th in ipairs(THEMES) do
		local snd = MUS[th]
		if th ~= "triumph" and th ~= "defeat" then
			local tv = (th == cur and not stingOn) and lvl or 0
			local mx = math.max(LEVEL[th] * VOLM(), 0.05) * step
			local d = tv - snd.Volume
			snd.Volume = (math.abs(d) <= mx) and tv or (snd.Volume + (d > 0 and mx or -mx))
			if tv > 0 then
				if not snd.IsPlaying and snd.SoundId ~= "" then if snd.TimePosition > 0 then snd:Resume() else snd:Play() end end
			elseif snd.Volume <= 0.002 and snd.IsPlaying then snd:Pause() end
		elseif not on() and snd.IsPlaying then snd:Stop() end
	end
end)
-- EFFECTS: the game's own sounds (audio/sound.js, recorded by roblox/tools/sfx_rec.py into roblox/data/sfx), asset ids in NX attributes Sfx_<take>
-- (a take is the file name without .ogg: horn, sword_1..sword_4); an effect with no id falls back to the old library sound.
-- META (sound.js META): family (0 menu, 1 alert, 2 combat, 3 work, 4 creature), min gap s, voice length s, pitch range
local META = {
	click = { 0, 0.02, 0.05, 0.02 }, hover = { 0, 0.05, 0.03, 0.03 }, tab = { 0, 0.05, 0.05, 0.03 }, open = { 0, 0.15, 0.15, 0.04 },
	close = { 0, 0.15, 0.15, 0.04 }, tick = { 0, 0.07, 0.04, 0.02 }, ok = { 0, 0.04, 0.15, 0.01 }, back = { 0, 0.04, 0.15, 0.01 },
	notice = { 1, 0.3, 0.4, 0 }, caravan = { 1, 2, 1.3, 0 }, convoy = { 1, 1, 0.6, 0.02 }, meteor = { 1, 2, 1.4, 0.04 }, bloodmoon = { 1, 4, 2.8, 0 },
	wolves = { 1, 3, 2.8, 0 }, eclipse = { 1, 4, 3.2, 0 }, envoy = { 1, 2, 1.8, 0 }, ruin = { 1, 1, 1.8, 0.03 }, select = { 0, 0.03, 0.14, 0.02 },
	order = { 0, 0.03, 0.1, 0.03 }, err = { 0, 0.08, 0.2, 0.02 }, build = { 3, 0.12, 0.25, 0.06 }, path = { 3, 0.05, 0.1, 0.08 },
	spawn = { 3, 0.1, 0.4, 0.01 }, coin = { 0, 0.08, 0.3, 0.03 }, chop = { 3, 0.1, 0.12, 0.08 }, mine = { 3, 0.1, 0.14, 0.06 },
	sword = { 2, 0.06, 0.22, 0.07 }, zhit = { 2, 0.06, 0.15, 0.1 }, arrow = { 2, 0.07, 0.2, 0.09 }, stone = { 2, 0.09, 0.1, 0.1 },
	bolt = { 2, 0.08, 0.28, 0.07 }, trebl = { 2, 0.2, 0.7, 0.06 }, boom = { 2, 0.15, 1, 0.08 }, dragonbreath = { 2, 0.24, 0.5, 0.08 },
	dragonwing = { 2, 0.4, 0.3, 0.1 }, dragonhurt = { 2, 0.9, 0.8, 0.06 }, dragonball = { 2, 0.2, 0.6, 0.05 }, kingcry = { 2, 0.8, 1, 0.2 },
	kingcharge = { 2, 0.6, 0.6, 0.2 }, veil = { 1, 3, 2.8, 0 }, dragonroar = { 2, 1, 1.5, 0.3 }, dragonlevel = { 0, 0.5, 0.6, 0.1 },
	dragonbuy = { 0, 0.2, 0.4, 0.05 }, groan = { 4, 0.5, 0.9, 0.1 }, die = { 4, 0.07, 0.4, 0.1 }, horn = { 1, 1, 1.6, 0 }, fanfare = { 1, 1, 1.4, 0 },
	victory = { 1, 2, 2.1, 0 }, alarm = { 1, 1.5, 0.9, 0 }, night = { 1, 4, 3.2, 0 }, crumble = { 2, 0.3, 1.3, 0.07 }, gate = { 3, 0.3, 0.7, 0.05 },
	heal = { 3, 0.3, 0.45, 0.03 }, clank = { 2, 0.06, 0.15, 0.08 }, dirt = { 3, 0.08, 0.25, 0.1 }, fuse = { 2, 0.4, 1.1, 0.05 },
	spit = { 2, 0.12, 0.2, 0.09 }, sizzle = { 2, 0.5, 0.9, 0.06 }, bark = { 2, 0.25, 0.3, 0.12 }, growl = { 4, 0.6, 0.6, 0.08 },
	crow = { 4, 1.2, 0.85, 0.1 }, peck = { 2, 0.3, 0.08, 0.1 }, chant = { 4, 1.5, 1.2, 0.05 }, frost = { 2, 0.8, 0.4, 0.06 },
	whoosh = { 2, 0.6, 0.9, 0.05 }, net = { 3, 0.4, 0.35, 0.1 }, gate2 = { 3, 0.4, 1.4, 0.04 }, stair = { 3, 0.3, 0.6, 0.05 },
	rampart = { 2, 1, 1.2, 0.04 }, merc = { 1, 2, 1.5, 0 }, falcon = { 3, 5, 1, 0.06 },
}
-- level of each take: its peak through the game's mix, on the music's scale (generated by roblox/tools/sfx_lua.py)
local GAIN = {
	click = { 0.00174 }, hover = { 0.00063 }, tab = { 0.00116 }, open = { 0.00194 }, close = { 0.00100 }, tick = { 0.00148 }, ok = { 0.00625 },
	back = { 0.00489 }, notice = { 0.01011 }, caravan = { 0.02199 }, convoy = { 0.02204 }, meteor = { 0.04652 }, bloodmoon = { 0.04663 },
	wolves = { 0.01213 }, eclipse = { 0.03888 }, envoy = { 0.02990 }, ruin = { 0.01856 }, select = { 0.00712 }, order = { 0.00311 }, err = { 0.00521 },
	build = { 0.02690, 0.03035, 0.02680 }, path = { 0.00713 }, spawn = { 0.01595, 0.01664, 0.01823 }, coin = { 0.01487 },
	chop = { 0.00951, 0.01012, 0.01027 }, mine = { 0.00938, 0.00895, 0.01062 }, sword = { 0.00639, 0.01024, 0.00699, 0.00923 },
	zhit = { 0.01036, 0.01105, 0.00928 }, arrow = { 0.00322, 0.00311, 0.00455 }, stone = { 0.00425, 0.00590, 0.00465 }, bolt = { 0.00681 },
	trebl = { 0.00848 }, boom = { 0.03425 }, dragonbreath = { 0.00788 }, dragonwing = { 0.00316 }, dragonhurt = { 0.00634 }, dragonball = { 0.00832 },
	kingcry = { 0.00844 }, kingcharge = { 0.00598 }, veil = { 0.02422 }, dragonroar = { 0.04057 }, dragonlevel = { 0.01626 }, dragonbuy = { 0.00980 },
	groan = { 0.00623, 0.00684, 0.00529 }, die = { 0.00642, 0.00754, 0.00772 }, horn = { 0.06407 }, fanfare = { 0.03000 }, victory = { 0.03167 },
	alarm = { 0.02740 }, night = { 0.04322 }, crumble = { 0.02882 }, gate = { 0.03336 }, heal = { 0.01034 }, clank = { 0.00584, 0.00679, 0.00612 },
	dirt = { 0.00310, 0.00298 }, fuse = { 0.01998 }, spit = { 0.01793 }, sizzle = { 0.01336 }, bark = { 0.00197, 0.00571, 0.00639 }, growl = { 0.00491 },
	crow = { 0.00294, 0.00291 }, peck = { 0.00292 }, chant = { 0.00933 }, frost = { 0.01204 }, whoosh = { 0.01476 }, net = { 0.01339 },
	gate2 = { 0.05523 }, stair = { 0.03883 }, rampart = { 0.02990 }, merc = { 0.03053 }, falcon = { 0.00236, 0.00101 },
}
local TAKES = {
	click = { "click" }, hover = { "hover" }, tab = { "tab" }, open = { "open" }, close = { "close" }, tick = { "tick" }, ok = { "ok" },
	back = { "back" }, notice = { "notice" }, caravan = { "caravan" }, convoy = { "convoy" }, meteor = { "meteor" }, bloodmoon = { "bloodmoon" },
	wolves = { "wolves" }, eclipse = { "eclipse" }, envoy = { "envoy" }, ruin = { "ruin" }, select = { "select" }, order = { "order" }, err = { "err" },
	build = { "build_1", "build_2", "build_3" }, path = { "path" }, spawn = { "spawn_1", "spawn_2", "spawn_3" }, coin = { "coin" },
	chop = { "chop_1", "chop_2", "chop_3" }, mine = { "mine_1", "mine_2", "mine_3" }, sword = { "sword_1", "sword_2", "sword_3", "sword_4" },
	zhit = { "zhit_1", "zhit_2", "zhit_3" }, arrow = { "arrow_1", "arrow_2", "arrow_3" }, stone = { "stone_1", "stone_2", "stone_3" }, bolt = { "bolt" },
	trebl = { "trebl" }, boom = { "boom" }, dragonbreath = { "dragonbreath" }, dragonwing = { "dragonwing" }, dragonhurt = { "dragonhurt" },
	dragonball = { "dragonball" }, kingcry = { "kingcry" }, kingcharge = { "kingcharge" }, veil = { "veil" }, dragonroar = { "dragonroar" },
	dragonlevel = { "dragonlevel" }, dragonbuy = { "dragonbuy" }, groan = { "groan_1", "groan_2", "groan_3" }, die = { "die_1", "die_2", "die_3" },
	horn = { "horn" }, fanfare = { "fanfare" }, victory = { "victory" }, alarm = { "alarm" }, night = { "night" }, crumble = { "crumble" },
	gate = { "gate" }, heal = { "heal" }, clank = { "clank_1", "clank_2", "clank_3" }, dirt = { "dirt_1", "dirt_2" }, fuse = { "fuse" },
	spit = { "spit" }, sizzle = { "sizzle" }, bark = { "bark_1", "bark_2", "bark_3" }, growl = { "growl" }, crow = { "crow_1", "crow_2" },
	peck = { "peck" }, chant = { "chant" }, frost = { "frost" }, whoosh = { "whoosh" }, net = { "net" }, gate2 = { "gate2" }, stair = { "stair" },
	rampart = { "rampart" }, merc = { "merc" }, falcon = { "falcon_1", "falcon_2" },
}
local OLD = {
	click = ID.click, hover = ID.click, tab = ID.click, open = ID.click, close = ID.click, tick = ID.click, ok = ID.click, back = ID.click,
	notice = ID.horn, caravan = ID.horn, convoy = ID.horn, meteor = ID.horn, bloodmoon = ID.horn, wolves = ID.horn, eclipse = ID.horn, envoy = ID.horn,
	ruin = ID.horn, select = ID.click, order = ID.click, err = ID.click, build = ID.build, path = ID.build, spawn = ID.build, coin = ID.click,
	chop = ID.build, mine = ID.build, sword = ID.hit, zhit = ID.hit, arrow = ID.arrow, stone = ID.hit, bolt = ID.arrow, trebl = ID.arrow, boom = ID.hit,
	dragonbreath = ID.fire, dragonwing = ID.arrow, dragonhurt = ID.hit, dragonball = ID.hit, kingcry = ID.horn, kingcharge = ID.arrow, veil = ID.horn,
	dragonroar = ID.horn, dragonlevel = ID.build, dragonbuy = ID.build, groan = ID.groan, die = ID.hit, horn = ID.horn, fanfare = ID.horn,
	victory = ID.horn, alarm = ID.horn, night = ID.horn, crumble = ID.hit, gate = ID.hit, heal = ID.build, clank = ID.hit, dirt = ID.build,
	fuse = ID.fire, spit = ID.hit, sizzle = ID.fire, bark = ID.hit, growl = ID.groan, crow = ID.groan, peck = ID.hit, chant = ID.groan, frost = ID.arrow,
	whoosh = ID.arrow, net = ID.hit, gate2 = ID.hit, stair = ID.build, rampart = ID.build, merc = ID.horn, falcon = ID.arrow,
}
local OLDV, SFXK = 0.5, 1 -- SFXK: one knob for all effects against the music, 1 = the game's mix
-- voices at once per family and for the world (families 2-4), as in the game
local CAP, CAPW = { [0] = 5, 4, 7, 4, 3 }, 12
-- asset ids, resolved once per take and dropped when the lead changes an Sfx_ attribute
local IDS = {}
local function idOf(take, n)
	local v = IDS[take]
	if v == nil then
		local a = NX:GetAttribute("Sfx_" .. take)
		if (not a or a == 0 or a == "") and take ~= n then a = NX:GetAttribute("Sfx_" .. n) end
		v = (a and a ~= 0 and a ~= "") and ("rbxassetid://" .. tostring(a)) or false
		IDS[take] = v
	end
	return v
end
NX.AttributeChanged:Connect(function(a) if a:sub(1, 4) == "Sfx_" then table.clear(IDS) end end)
-- a fixed pool of emitters (world) and flat sounds (menu, alerts): no instance per sound
local holder = Instance.new("Part")
holder.Name = "NxSfx"; holder.Anchored = true; holder.CanCollide = false; holder.CanQuery = false; holder.CanTouch = false
holder.Transparency = 1; holder.Size = Vector3.new(1, 1, 1); holder.CFrame = CFrame.new(0, -400, 0); holder.Parent = workspace
local WP, UP, PN, UN, wi, ui2 = {}, {}, 20, 8, 0, 0
for i = 1, PN do
	local a = Instance.new("Attachment"); a.Parent = holder
	local s = Instance.new("Sound"); s.RollOffMode = Enum.RollOffMode.LinearSquare; s.RollOffMinDistance = 1; s.Parent = a
	WP[i] = s
end
for i = 1, UN do UP[i] = mk(0, 0, false); UP[i].SoundId = "" end
-- the ear sits where the camera looks, like the game (distance from the camera target, pan by the camera's yaw)
local FOCUS, MAXD, rp = Vector3.zero, 260, RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = { holder }
local lt = 0
RunS.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lt < 0.1 then return end
	lt = now
	local cf = workspace.CurrentCamera.CFrame
	local hit = workspace:Raycast(cf.Position, cf.LookVector * 1200, rp)
	FOCUS = hit and hit.Position or (cf.Position + cf.LookVector * 120)
	-- game: heard up to CAM.dist + 34 tiles from the target (1 tile = 4 studs)
	MAXD = (cf.Position - FOCUS).Magnitude + 136
	SS:SetListener(Enum.ListenerType.CFrame, cf.Rotation + FOCUS)
end)
-- snd(name, pos): the game's snd() (throttle per name, burst budget, voice caps, crowd softening, pitch pushed away from the last one)
local lastS, lastP, lastT = {}, {}, {}
local VE, VF, VN = table.create(40, 0), table.create(40, 0), 0
local bud, budT = 0, 0
local function snd(n, pos)
	if not on() then return end
	local M = META[n]
	if not M then return end
	local t = os.clock()
	if t - (lastS[n] or -1e9) < M[2] then return end
	local c = M[1]
	if c > 1 then
		if t - budT > 0.12 then budT = t; bud = 0 end
		if bud >= 6 then return end
	end
	-- count the voices still sounding (swap-remove the finished ones)
	local k, w, i = 0, 0, 1
	while i <= VN do
		if VE[i] <= t then VE[i], VF[i] = VE[VN], VF[VN]; VN -= 1
		else
			if VF[i] == c then k += 1 end
			if VF[i] > 1 then w += 1 end
			i += 1
		end
	end
	if k >= CAP[c] or (c > 1 and w >= CAPW) then return end
	-- too far to matter: the game drops a sound under 3 % of its level
	if pos then
		local dx, dz = pos.X - FOCUS.X, pos.Z - FOCUS.Z
		local f = 1 - math.sqrt(dx * dx + dz * dz) / MAXD
		if f <= 0 or f * f < 0.03 then return end
	end
	local v = 1
	if c > 1 then v = (0.88 + math.random() * 0.24) / (1 + k * 0.22) end
	lastS[n] = t
	if c > 1 then bud += 1 end
	VN += 1; VE[VN], VF[VN] = t + M[3], c
	local r = M[4]
	local p = (math.random() * 2 - 1) * r
	local l = lastP[n] or 0
	if r > 0 and math.abs(p - l) < r * 0.3 then p = (l > 0 and -1 or 1) * r * (0.35 + math.random() * 0.65) end
	lastP[n] = p
	-- one of the takes, never the same twice in a row (the game's alt())
	local tk = TAKES[n]
	local j = 1
	if #tk > 1 then
		j = math.random(#tk)
		if j == lastT[n] then j = j % #tk + 1 end
		lastT[n] = j
	end
	local id, g = idOf(tk[j], n), 0
	if id then g = GAIN[n][j] * SFXK
	else
		local o = OLD[n]
		if not o then return end
		id, g = "rbxassetid://" .. o, OLDV
	end
	local s
	if pos then
		wi = wi % PN + 1; s = WP[wi]
		s.Parent.WorldPosition = pos; s.RollOffMaxDistance = MAXD
	else
		ui2 = ui2 % UN + 1; s = UP[ui2]
	end
	s:Stop(); s.SoundId = id; s.Volume = g * v * VOLS(); s.PlaybackSpeed = 1 + p; s:Play()
end
_G.NxSnd = snd
-- server messages: the game's sound for the same moment (refusals are "err")
-- hd-quality4: the refusals of the heroes' game (NaranxiaProfile, NaranxiaBastion) sound like the game's refusals
local HEROERR = { "is locked$", "^No skill point", "^Only one", "^You already", "not unlocked yet$", "cannot be bought", "not reached yet$", "^Already claimed",
	"^Buy Premium", "^Choose your class", "^Reset your skills", "^The portal is closed", "still loading$", "opens at account level", "^That skill", "could not be loaded" }
-- the sound of an ability cast (the unit's attribute Cast = "<key>|n", NaranxiaHeroKit); bomb, bombard and roar have the server's own
CASTSND = { guard = "clank", ward = "clank", barrier = "clank", barricade = "build", taunt = "kingcry", rally = "kingcry", banner = "kingcry", squad = "kingcry",
	haste = "whoosh", charge = "kingcharge", blink = "whoosh", whirl = "sword", smash = "sword", rage = "growl", heal = "heal", sanctuary = "heal", revive = "heal",
	mark = "tick", volley = "arrow", pierce_shot = "bolt", snare = "net", trap = "dirt", tar = "dirt", turret = "build", repair = "build", fire = "fuse", frost = "frost",
	storm = "bolt", breath = "dragonbreath" }
local MSG = {
	{ "^You need", "err" }, { "^Not ", "err" }, { "^Too far", "err" }, { "^Someone stands", "err" }, { "^Only raised", "err" },
	{ "^The ground is high", "err" }, { "^Needs dragon", "err" }, { "^Learn ", "err" }, { "^No peasant", "err" }, { "can't build", "err" },
	{ "^The queue is full", "err" }, { "for solo games", "err" }, { "^Stone upgrades need", "err" }, { "not available", "err" },
	{ "^The King has fallen$", "err" },
	{ "^Sold ", "coin" }, { "^Bought ", "coin" }, { "^Bartered ", "coin" }, { "^Quest done", "coin" }, { "^A deer is brought", "coin" },
	{ "calling the wave early", "coin" }, { "^Dead camp cleared", "coin" },
	{ "caravan", "caravan" }, { "tribute", "envoy" }, { "envoys away", "envoy" }, { "^Ruins explored", "ruin" },
	{ " researched$", "fanfare" }, { "^The King reaches level", "horn" }, { "^Talent: ", "click" },
	{ "upgraded to stone$", "build" }, { "^Four towers", "build" }, { "^Wall catapult", "build" }, { "^Reach %+8", "build" },
	{ "^Faster volleys", "build" }, { "^Fire arrows", "build" }, { "^The kingdom is founded", "build" }, { "^Saved: ", "build" },
	{ "^Dragon skill: ", "dragonbuy" }, { "^Your dragon reaches level", "dragonlevel" }, { "^The dragon falls", "dragonhurt" },
	{ "^A dragon hatches", "dragonroar" }, { " destroyed$", "alarm" }, { "^Night falls", "night" }, { "meteor", "meteor" },
	{ "broad daylight", "horn" }, { "under attack", "alarm" }, { "badly hurt", "alarm" }, { "below half", "alarm" },
}
local BAN = {
	{ "^WAVE %d+ BEATEN", "victory" }, { "^WAVE %d+$", "horn" }, { "^A GIANT COMES", "bloodmoon" }, { "^BOSS SLAIN", "victory" },
	{ "^The King has fallen", "horn" }, { "^KING .* HAS FALLEN", "horn" }, { "HAS FALLEN$", "victory" }, { "LONG LIVE", "fanfare" },
	{ "RAGES$", "dragonroar" }, { "LEGENDARY SWORD", "fanfare" },
}
-- events told in a banner's second line (blood moon, wolf pack, eclipse) have their own sound on top
local BAN2 = { { "BLOOD MOON", "bloodmoon" }, { "WOLF PACK", "wolves" }, { "ECLIPSE", "eclipse" } }
local function match(list, s)
	for _, e in ipairs(list) do if s:find(e[1]) then return e[2] end end
end
-- hd-perf3: the arrows that ride the units' packets are told by NaranxiaUnitNet through the BindableEvent "FxLocal"
task.spawn(function()
	local fl = Fx.Parent:WaitForChild("FxLocal", 60)
	if fl then fl.Event:Connect(function(kind, a, b, c) if kind == "arrow" and typeof(a) == "Vector3" then snd(c == "cat" and "trebl" or "arrow", a) end end) end
end)
Fx.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "sfx" and type(a) == "string" then snd(a, typeof(b) == "Vector3" and b or nil)
	elseif kind == "arrow" and typeof(a) == "Vector3" then snd(c == "cat" and "trebl" or "arrow", a)
	elseif kind == "msg" and type(a) == "string" then
		local n = match(MSG, a)
		if not n then for _, p in ipairs(HEROERR) do if a:find(p) then n = "err" break end end end
		-- the world's own news (night, alarms, caravans) is not for the lobby
		if n and (n == "err" or lp:GetAttribute("InGame") == true) then snd(n) end
	elseif kind == "ok" and type(a) == "string" then snd(a:find("coin") and "coin" or "ok")
	elseif kind == "LevelUp" then snd("fanfare")
	elseif kind == "banner" and type(a) == "string" and a ~= "" and lp:GetAttribute("InGame") == true then
		local n = match(BAN, a) if n then snd(n) end
		if type(b) == "string" then local n2 = match(BAN2, b) if n2 then snd(n2) end end
	end
end)
-- an event to choose (caravan, envoys) shows up; ten seconds before the wave, the horn (game: events.js, notices.js)
State:GetAttributeChangedSignal("EvId"):Connect(function()
	if (State:GetAttribute("EvId") or 0) ~= 0 then snd(State:GetAttribute("EvK") == "car" and "caravan" or "envoy") end
end)
State:GetAttributeChangedSignal("Timer"):Connect(function()
	if State:GetAttribute("Phase") == "rest" and State:GetAttribute("Timer") == 10 and lp:GetAttribute("InGame") == true then snd("horn") end
end)
-- a new building or trap: the hammer
local G = workspace:WaitForChild("Game")
local function hammer(m) task.wait(0.1) if m:IsA("Model") and m.Parent then snd("build", m:GetPivot().Position) end end
local GS, GU = G:WaitForChild("Structures"), G:WaitForChild("Units")
GS.ChildAdded:Connect(hammer)
local function watchTraps(f) if f.Name == "Traps" then f.ChildAdded:Connect(hammer) end end
for _, f in ipairs(G:GetChildren()) do watchTraps(f) end
G.ChildAdded:Connect(watchTraps)
-- under attack: a building or a man of the kingdom loses health, the alarm at most every 8 s (game: swarm.js)
local alertT = -1e9
local function hurtWatch(m)
	local hp0 = m:GetAttribute("HP") or 0
	m:GetAttributeChangedSignal("HP"):Connect(function()
		local hp = m:GetAttribute("HP") or 0
		if hp < hp0 and os.clock() - alertT > 8 and State:GetAttribute("Phase") == "wave" and lp:GetAttribute("InGame") == true then alertT = os.clock(); snd("alarm") end
		hp0 = hp
	end)
end
for _, m in ipairs(GS:GetChildren()) do hurtWatch(m) end
GS.ChildAdded:Connect(hurtWatch)
-- blows: each unit's strike, by kind (game: combat.js, swarm.js); archers are heard through their arrow
local function watchUnit(m)
	if not m:IsA("Model") then return end
	local zed = m:GetAttribute("Team") == "zombie"
	if not zed then
		hurtWatch(m)
		-- hd-quality4: a hero's ability is heard where he stands
		m:GetAttributeChangedSignal("Cast"):Connect(function()
			local c = m:GetAttribute("Cast")
			local n = type(c) == "string" and CASTSND[string.match(c, "^[%a_]+") or ""]
			if n then snd(n, m:GetPivot().Position) end
		end)
	end
	m:GetAttributeChangedSignal("Atk"):Connect(function()
		local ty = m:GetAttribute("Type")
		local n
		if zed then n = (ty == "acid" and "spit") or (m:GetAttribute("AtkS") and "stone") or "zhit"
		elseif ty == "archer" then return
		elseif ty == "dog" then n = "bark"
		elseif ty == "cannon" then n = "boom"
		else n = "sword" end
		snd(n, m:GetPivot().Position)
	end)
end
for _, m in ipairs(GU:GetChildren()) do watchUnit(m) end
GU.ChildAdded:Connect(watchUnit)
-- groans: each dead near the camera groans now and then (game: 0.2 % per dead per tick, zombies.js)
local near = table.create(64)
task.spawn(function()
	while true do
		task.wait(0.5)
		if State:GetAttribute("Phase") == "wave" and on() then
			local nn = 0
			for _, m in ipairs(GU:GetChildren()) do
				if m:GetAttribute("Team") == "zombie" then
					local p = m:GetPivot().Position
					if (p - FOCUS).Magnitude < MAXD * 0.8 then nn += 1; near[nn] = p end
				end
			end
			if nn > 0 and math.random() < 1 - 0.998 ^ (nn * 15) then snd("groan", near[math.random(nn)]) end
			table.clear(near)
		end
	end
end)
-- the dragon: wing beats, breath while it burns, a cry when hurt (game: dragon-rider.js)
local DR = {}
RunS.Heartbeat:Connect(function(dt)
	for m, d in pairs(DR) do
		if not m.Parent then DR[m] = nil continue end
		local hp = m:GetAttribute("HP") or 1
		local p = m:GetPivot().Position
		if hp > 0 then
			d.w -= dt
			if d.w <= 0 then d.w = 0.85; snd("dragonwing", p) end
			if m:GetAttribute("Breath") then
				d.b -= dt
				if d.b <= 0 then d.b = 0.26; snd("dragonbreath", p) end
			end
		end
		d.h -= dt
		if hp < d.hp - 0.01 and d.h <= 0 then d.h = 0.5; snd("dragonhurt", p) end
		d.hp = hp
	end
end)
task.spawn(function()
	while true do
		for _, m in ipairs(G:GetChildren()) do
			if not DR[m] and m:GetAttribute("Kind") == "Dragon" then DR[m] = { w = 0, b = 0, h = 0, hp = m:GetAttribute("HP") or 1 } end
		end
		task.wait(1)
	end
end)
-- hd-quality4: the hero's own moments: an altar's screen opens or closes, through the portal and back, a fall, back on his feet
lp:GetAttributeChangedSignal("HeroMenu"):Connect(function() snd(lp:GetAttribute("HeroMenu") and "open" or "close") end)
lp:GetAttributeChangedSignal("InGame"):Connect(function() if not lp:GetAttribute("Title") then snd(lp:GetAttribute("InGame") and "whoosh" or "back") end end)
do
	local had = (lp:GetAttribute("HeroId") or 0) ~= 0
	lp:GetAttributeChangedSignal("HeroId"):Connect(function()
		local has = (lp:GetAttribute("HeroId") or 0) ~= 0
		if has ~= had and lp:GetAttribute("InGame") == true and not lp:GetAttribute("Title") then snd(has and "spawn" or "die") end
		had = has
	end)
end
-- every button: a click, and the light hover tick (game: menu-kit.js)
-- SNDPOLISH: a button moved out of PlayerGui and back (panels rebuilt, reparented) fired DescendantAdded again and got a second pair of
-- connections: two clicks per press. Each button is hooked once (weak keys: destroyed buttons drop out). A close/back button sounds
-- "close" (the game's close tick) instead of the plain click; a button that is not Active or hidden (Visible false) makes no hover.
local HOOKED = setmetatable({}, { __mode = "k" })
local function btnKind(o)
	local n = string.lower(o.Name)
	local t = o:IsA("TextButton") and o.Text or ""
	if n:find("close") or n:find("back") or t == "X" or t == "x" or t == "\u{2715}" or t == "\u{00D7}" then return "close" end
	return "click"
end
local function hook(o)
	if o:IsA("GuiButton") and not HOOKED[o] then
		HOOKED[o] = true
		o.MouseButton1Click:Connect(function() snd(btnKind(o)) end)
		o.MouseEnter:Connect(function()
			if lp:GetAttribute("P_hvs") ~= false and o.Active and o.Visible then snd("hover") end -- option: sounds over buttons
		end)
	end
end
local pg = lp:WaitForChild("PlayerGui")
for _, o in ipairs(pg:GetDescendants()) do hook(o) end
pg.DescendantAdded:Connect(hook)
-- SNDPOLISH: the castle at night, on the title and in the lobby (never in a battle): torches crackling where they burn, a soft wind,
-- the stone's own echo per area, and the hero's steps on the flags at the pace of his walk. Effects level (P_vS), the Sound switch and
-- mute-in-background all apply (on(), VOLS()). Sounds used: ID.fire (the file's own fire), and two of Roblox's built-in character
-- sounds (rbxasset://sounds/action_falling.ogg, the free-fall wind; rbxasset://sounds/action_jump_land.mp3, a single footfall).
-- Levels on the library scale (OLDV = 0.5): AMB.K is the one knob for all of it (0 turns it off).
local AMB = {
	K = 1, torchV = 0.22, windV = 0.07, stepV = 0.15,
	fires = {}, nf = 0, roots = {}, zone = nil, hero = nil, heroId = 0, t = 0, ph = 0, wasW = false, last = nil, spd = 0, si = 0,
}
-- one SoundGroup for the ambience and the steps: its reverb follows the area; the music and the menu sounds stay dry.
-- (NaranxiaClient's mute plate sets every SoundGroup's Volume to 0 or 1: this one follows it.)
local AG = Instance.new("SoundGroup"); AG.Name = "NxAmbience"; AG.Parent = SS
local AREV = Instance.new("ReverbSoundEffect"); AREV.DecayTime = 1.5; AREV.Density = 1; AREV.Diffusion = 1; AREV.DryLevel = 0; AREV.WetLevel = -12; AREV.Parent = AG
local AEQ = Instance.new("EqualizerSoundEffect"); AEQ.LowGain = 0; AEQ.MidGain = 0; AEQ.HighGain = 0; AEQ.Priority = 1; AEQ.Parent = AG
-- per area: reverb decay (s), reverb wet (dB), the group's high shelf (dB: smaller rooms are duller), the wind's share
local ZONE = {
	title = { 3.0, -8, -2, 0.8 }, -- the throne hall of the title: long stone echo, wind at its high windows
	yard = { 1.3, -15, 0, 1 }, -- the walled yard: short slap off the walls, the most wind
	hall = { 1.9, -10, -1.5, 0.7 }, -- the passages and the halls behind the walls
	room = { 1.1, -12, -3, 0.45 }, -- the four rooms (armoury, wardrobe, wheel, pass): close and warm
	throne = { 3.4, -7, -2, 0.6 }, -- the lobby's throne room (the same hall as the title, the same echo)
}
-- the torches: a pool of 3 looped crackles, each moved onto one of the nearest flames
local TN = 3
local TORCH = {}
for i = 1, TN do
	local a = Instance.new("Attachment"); a.Parent = holder
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. ID.fire; s.Looped = true; s.Volume = 0; s.SoundGroup = AG
	s.RollOffMode = Enum.RollOffMode.LinearSquare; s.RollOffMinDistance = 4; s.RollOffMaxDistance = 34
	s.PlaybackSpeed = 0.78 + i * 0.07 -- three different pitches: no comb of one loop on itself
	s.Parent = a
	TORCH[i] = { s = s, a = a, f = nil }
end
-- the wind: flat, slow gusts, its top cut away (a far draught through the windows, not a storm)
local WIND = Instance.new("Sound")
WIND.SoundId = "rbxasset://sounds/action_falling.ogg"; WIND.Looped = true; WIND.Volume = 0; WIND.PlaybackSpeed = 0.55; WIND.SoundGroup = AG; WIND.Parent = SS
local WEQ = Instance.new("EqualizerSoundEffect"); WEQ.LowGain = 2; WEQ.MidGain = -6; WEQ.HighGain = -20; WEQ.Parent = WIND
-- the steps: two voices taking turns (a step never cuts the one before)
local STEP = {}
for i = 1, 2 do
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/action_jump_land.mp3"; s.Volume = 0; s.SoundGroup = AG; s.Parent = SS
	local e = Instance.new("EqualizerSoundEffect"); e.LowGain = -8; e.MidGain = 1; e.HighGain = 3; e.Parent = s -- less thud, more stone tap
	STEP[i] = s
end
-- the flames of the lobby and of the title's hall (each a Fire on its flame block: NaranxiaLobby fire(), NaranxiaHallBuild torch())
local function addFire(o)
	if o:IsA("Fire") and o.Parent and o.Parent:IsA("BasePart") then AMB.nf += 1; AMB.fires[AMB.nf] = o end
end
local function watchRoot(name)
	if AMB.roots[name] and AMB.roots[name].Parent then return AMB.roots[name] end
	local r = workspace:FindFirstChild(name)
	if r and AMB.roots[name] ~= r then
		AMB.roots[name] = r
		for _, o in ipairs(r:GetDescendants()) do addFire(o) end
		r.DescendantAdded:Connect(addFire)
	end
	return r
end
-- the walk cycle's pace (NaranxiaPose: armoured men 7.6, others 9.5 rad/s, x1.25 out of the title army, x1.4 on the quick march, times
-- s.sp = ground speed / HeroSpd within 0.55..1.2); a foot lands twice per cycle, every pi of the phase
local ARMORED = { knight = true, captain = true, king = true, guard = true }
local function heroModel()
	local id = lp:GetAttribute("HeroId") or 0
	if id == 0 then AMB.hero = nil return nil end
	if AMB.hero and AMB.heroId == id and AMB.hero.Parent == GU then return AMB.hero end
	AMB.hero = nil
	for _, m in ipairs(GU:GetChildren()) do if m:GetAttribute("Id") == id then AMB.hero, AMB.heroId = m, id break end end
	return AMB.hero
end
local function slow()
	-- every 0.25 s: where we are, the area, the torches nearest the ear, the hero
	local title = lp:GetAttribute("Title") == true
	local lobby = not title and lp:GetAttribute("InGame") ~= true
	local zone
	if title then
		watchRoot("NaranxiaTitleScene"); zone = "title"
	elseif lobby then
		local L = watchRoot("NaranxiaLobby")
		local m = heroModel()
		local c = L and L:GetAttribute("Centre")
		if m and typeof(c) == "Vector3" then
			local d = m:GetPivot().Position - c
			local ax, az = math.abs(d.X), math.abs(d.Z)
			if ax > 140 or az > 140 then zone = nil
			elseif ax <= 45 and az <= 33 then zone = "yard"
			elseif d.Z < -33 then zone = "throne"
			elseif ax >= 86 then zone = "room"
			else zone = "hall" end
		elseif L then zone = "yard" end
	end
	AMB.zone = zone
	-- drop the flames that are gone (the title's hall when the title closes, streamed-out lobby parts)
	local n, F = 0, AMB.fires
	for i = 1, AMB.nf do local f = F[i] if f.Parent and f.Parent.Parent then n += 1; F[n] = f end end
	for i = n + 1, AMB.nf do F[i] = nil end
	AMB.nf = n
	-- the TN nearest flames to the ear (FOCUS: where the listener sits) take the TN crackles; a crackle keeps its flame while it stays
	-- among the nearest (no jump of a loop from one torch to another)
	local best, bd = {}, {}
	if zone then
		for i = 1, n do
			local p = F[i].Parent.Position
			local dd = (p - FOCUS).Magnitude
			if dd < 60 then
				local j = #best + 1
				while j > 1 and bd[j - 1] > dd do j -= 1 end
				if j <= TN then table.insert(best, j, F[i]); table.insert(bd, j, dd); best[TN + 1], bd[TN + 1] = nil, nil end
			end
		end
	end
	local taken = {}
	for _, t in ipairs(TORCH) do if t.f and table.find(best, t.f) then taken[t.f] = true else t.f = nil end end
	for _, f in ipairs(best) do
		if not taken[f] then
			for _, t in ipairs(TORCH) do
				if not t.f then
					t.f = f; t.a.WorldPosition = f.Parent.Position; t.s.Volume = 0
					if t.s.TimeLength > 0 then t.s.TimePosition = math.random() * t.s.TimeLength end
					break
				end
			end
		end
	end
end
RunS.Heartbeat:Connect(function(dt)
	local now = os.clock()
	if now - AMB.t >= 0.25 then AMB.t = now; slow() end
	local live = on() and AMB.K > 0 and AMB.zone ~= nil
	local vs = VOLS() * AMB.K
	local Z = ZONE[AMB.zone or "yard"]
	local k = math.min(1, dt * 1.5)
	-- the echo and the tone of the area ease in (no jump at a doorway)
	AREV.DecayTime += (Z[1] - AREV.DecayTime) * k
	AREV.WetLevel += (Z[2] - AREV.WetLevel) * k
	AEQ.HighGain += (Z[3] - AEQ.HighGain) * k
	-- the wind: two slow sines make gusts every few seconds
	local gust = 0.6 + 0.25 * math.sin(now * 0.37) + 0.15 * math.sin(now * 1.13 + 1.7)
	local wv = live and AMB.windV * Z[4] * gust * vs or 0
	WIND.Volume += (wv - WIND.Volume) * k
	if wv > 0 then if not WIND.IsPlaying then WIND:Resume() end elseif WIND.Volume < 0.002 and WIND.IsPlaying then WIND:Pause() end
	-- the torches, each with a slow flicker of its own
	for i, t in ipairs(TORCH) do
		local tv = (live and t.f) and AMB.torchV * vs * (0.85 + 0.15 * math.sin(now * (2.1 + i * 0.6) + i)) or 0
		t.s.Volume += (tv - t.s.Volume) * k
		if tv > 0 then if not t.s.IsPlaying then t.s:Resume() end elseif t.s.Volume < 0.002 and t.s.IsPlaying then t.s:Pause() end
	end
	-- the hero's steps (lobby only: the title has no walker, the battle's din covers them)
	local m = AMB.hero
	if not (live and AMB.zone ~= "title" and m and m.Parent) then AMB.wasW = false; AMB.last = nil return end
	local p = m:GetPivot().Position
	if AMB.last and dt > 0 then
		local v = Vector3.new(p.X - AMB.last.X, 0, p.Z - AMB.last.Z).Magnitude / dt
		AMB.spd += (v - AMB.spd) * math.min(1, dt * 10)
	end
	AMB.last = p
	local w = m:GetAttribute("W") == true
	if not w then AMB.wasW = false return end
	if not AMB.wasW then AMB.wasW = true; AMB.ph = math.pi * 0.55 end -- the first foot lands soon after he sets off
	local run = m:GetAttribute("Run") == true
	local hs = lp:GetAttribute("HeroSpd")
	local sp = (hs and hs > 0) and math.clamp(AMB.spd / hs, 0.55, 1.2) or 1
	AMB.ph += dt * (ARMORED[m:GetAttribute("Type") or ""] and 7.6 or 9.5) * 1.25 * sp * (run and 1.4 or 1)
	if AMB.ph >= math.pi then
		AMB.ph -= math.pi
		AMB.si = AMB.si % 2 + 1
		local s = STEP[AMB.si]
		s.Volume = AMB.stepV * vs * (run and 1.25 or 1) * (0.85 + math.random() * 0.3)
		s.PlaybackSpeed = (run and 1.75 or 1.55) + math.random() * 0.18
		s.TimePosition = 0; s:Play()
	end
end)
