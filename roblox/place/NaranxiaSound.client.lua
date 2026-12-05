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
local function on() return lp:GetAttribute("Sound") ~= false end
local function mk(id, vol, loop, parent)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id; s.Volume = vol; s.Looped = loop or false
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
	snd.Volume = LEVEL[th]; snd.TimePosition = 0; snd:Play()
end
local lastPh = State:GetAttribute("Phase")
State:GetAttributeChangedSignal("Phase"):Connect(function()
	local ph = State:GetAttribute("Phase")
	if lastPh == "wave" and ph == "rest" then sting("triumph") elseif ph == "over" then sting("defeat") end
	lastPh = ph
end)
RunS.Heartbeat:Connect(function(dt)
	local cur = on() and want() or nil
	local stingOn = MUS.triumph.IsPlaying or MUS.defeat.IsPlaying
	local curId = cur and MUS[cur].SoundId
	local k = math.min(1, dt * 0.8)
	for _, th in ipairs(THEMES) do
		local snd = MUS[th]
		if th ~= "triumph" and th ~= "defeat" then
			local tv = 0
			if th == cur and not stingOn then tv = LEVEL[th]
			elseif cur and snd.SoundId == curId and th ~= cur then tv = 0 end
			snd.Volume += (tv - snd.Volume) * k
		elseif not on() and snd.IsPlaying then snd:Stop() end
	end
end)
-- cues from the server
Fx.OnClientEvent:Connect(function(kind, a, b)
	if kind == "arrow" and typeof(a) == "Vector3" then at(ID.arrow, a, 0.35)
	elseif kind == "banner" and type(a) == "string" and (a:find("WAVE") or a:find("GIANT")) then ui(ID.horn, 0.7)
	elseif kind == "ring" and typeof(a) == "Vector3" then at(b == "stomp" and ID.hit or ID.horn, a, 0.5, b == "stomp" and 0.6 or 1)
	end
end)
-- a new building: the hammer
local G = workspace:WaitForChild("Game")
G:WaitForChild("Structures").ChildAdded:Connect(function(m) task.wait(0.1) if m:IsA("Model") then at(ID.build, m:GetPivot().Position, 0.7) end end)
-- blows: every unit that strikes (throttled), the dead groan now and then
local last = 0
G:WaitForChild("Units").DescendantAdded:Connect(function() end)
local function watchUnit(m)
	if not m:IsA("Model") then return end
	m:GetAttributeChangedSignal("Atk"):Connect(function()
		local now = os.clock()
		if now - last < 0.08 then return end
		last = now
		local cam = workspace.CurrentCamera
		local p = m:GetPivot().Position
		if (p - cam.CFrame.Position).Magnitude < 260 then at(ID.hit, p, 0.4) end
	end)
end
for _, m in ipairs(G.Units:GetChildren()) do watchUnit(m) end
G.Units.ChildAdded:Connect(watchUnit)
task.spawn(function()
	while true do
		task.wait(2 + math.random() * 3)
		if State:GetAttribute("Phase") == "wave" then
			local cam = workspace.CurrentCamera
			local best, bd
			for _, m in ipairs(G.Units:GetChildren()) do
				if m:GetAttribute("Team") == "zombie" then
					local d = (m:GetPivot().Position - cam.CFrame.Position).Magnitude
					if not bd or d < bd then best, bd = m, d end
				end
			end
			if best and bd < 220 then at(ID.groan, best:GetPivot().Position, 0.5) end
		end
	end
end)
-- dragon fire
local fireS = {}
RunS.Heartbeat:Connect(function()
	for _, m in ipairs(G:GetChildren()) do
		if m:GetAttribute("Kind") == "Dragon" then
			local s = fireS[m]
			if not s and m.PrimaryPart then s = mk(ID.fire, 0.6, true, m.PrimaryPart) s.RollOffMaxDistance = 300 fireS[m] = s end
			if s then
				local want = m:GetAttribute("Breath") and on()
				if want and not s.IsPlaying then s:Play() elseif not want and s.IsPlaying then s:Stop() end
			end
		end
	end
end)
-- a click on every button
local function hook(o) if o:IsA("GuiButton") then o.MouseButton1Click:Connect(function() ui(ID.click, 0.35) end) end end
local pg = lp:WaitForChild("PlayerGui")
for _, o in ipairs(pg:GetDescendants()) do hook(o) end
pg.DescendantAdded:Connect(hook)
