-- Night, lights, seasons and weather of the game (visual only, reads State: Night, Season, Weather).
local RunS = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local NX = game.ReplicatedStorage:WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local G = workspace:WaitForChild("Game")
local FS = G:WaitForChild("Structures")
local LIGHTR = { castle = 16, keep = 12, tower = 10, gate = 5, barracks = 5, academy = 5, market = 5, storage = 5, house = 4, lighthouse = 24, forester = 4, guild = 5,
	observatory = 6, granary = 4, bell = 5, sanctuary = 7, beacon = 12, orchard = 3, forge = 6, embassy = 4, warroom = 5, sappers = 4, lamppost = 6, fountain = 3 }

-- the day light is read once the title has given the lighting back (the title scene lights its own sunset)
local lpw = game:GetService("Players").LocalPlayer
while lpw:GetAttribute("Title") do task.wait(0.2) end
task.wait(0.5)
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atm.Parent = Lighting
local day = { clock = Lighting.ClockTime, amb = Lighting.Ambient, out = Lighting.OutdoorAmbient, bri = Lighting.Brightness, dens = atm.Density, haze = atm.Haze, col = atm.Color }
local NIGHT = { clock = 0.3, amb = Color3.fromRGB(30, 34, 56), out = Color3.fromRGB(56, 72, 120), bri = 0.9 }
local nv = 0

-- lights of the buildings (the game's light reach, a warm pool around every building)
local lights = {}
local function lightFor(m)
	if lights[m] or not m:IsA("Model") then return end
	local t = m:GetAttribute("Type")
	local r = (t == "wall") and 0 or (LIGHTR[t] or 4)
	if r == 0 then return end
	local a = Instance.new("Part")
	a.Anchored = true; a.CanCollide = false; a.CanQuery = false; a.Transparency = 1; a.Size = Vector3.new(1, 1, 1)
	a.CFrame = m:GetPivot() + Vector3.new(0, 10, 0)
	local L = Instance.new("PointLight")
	L.Color = Color3.fromRGB(255, 180, 100); L.Range = math.min(60, 12 + r * 3); L.Brightness = 0; L.Shadows = false
	L.Parent = a
	a.Parent = m
	lights[m] = L
	m.AncestryChanged:Connect(function() if not m.Parent then lights[m] = nil end end)
end
for _, m in ipairs(FS:GetChildren()) do lightFor(m) end
FS.ChildAdded:Connect(function(m) task.wait(0.2) lightFor(m) end)

-- seasons: the plants of the island change colour every 4 waves (Spring, Summer, Autumn, Winter)
local SEASON_TO = { nil, { Color3.fromRGB(170, 176, 70), 0.14 }, { Color3.fromRGB(196, 110, 46), 0.28 }, { Color3.fromRGB(236, 240, 246), 0.72 } }
local orig = setmetatable({}, { __mode = "k" })
local curSeason = 0
local function plant(c) return c.G > c.R * 1.08 and c.G > c.B * 1.08 end
local function applySeason(si)
	local W = workspace:FindFirstChild("VoxelWorld")
	if not W then return end
	local tgt = SEASON_TO[si + 1]
	local n = 0
	for _, p in ipairs(W:GetDescendants()) do
		if p:IsA("BasePart") then
			local o = orig[p]
			if not o then o = p.Color orig[p] = o end
			if plant(o) then p.Color = tgt and o:Lerp(tgt[1], tgt[2]) or o end
			n += 1
			if n % 3000 == 0 then task.wait() if curSeason ~= si then return end end
		end
	end
end

-- weather: rain, fog, snow around the camera
local wx = Instance.new("Part")
wx.Anchored = true; wx.CanCollide = false; wx.CanQuery = false; wx.Transparency = 1; wx.Size = Vector3.new(220, 1, 220)
wx.Parent = workspace
local rain = Instance.new("ParticleEmitter")
rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
rain.Color = ColorSequence.new(Color3.fromRGB(170, 190, 230)); rain.LightEmission = 0.2
rain.Size = NumberSequence.new(0.18); rain.Lifetime = NumberRange.new(1.2, 1.6); rain.Speed = NumberRange.new(80, 100)
rain.EmissionDirection = Enum.NormalId.Bottom; rain.Rate = 0; rain.Squash = NumberSequence.new(3)
rain.Parent = wx
local snow = rain:Clone()
snow.Color = ColorSequence.new(Color3.new(1, 1, 1)); snow.Size = NumberSequence.new(0.35); snow.Speed = NumberRange.new(10, 16); snow.Lifetime = NumberRange.new(6, 8)
snow.Squash = NumberSequence.new(0); snow.SpreadAngle = Vector2.new(20, 20)
snow.Parent = wx

local acc = 0
RunS.RenderStepped:Connect(function(dt)
	-- the title cinematic owns the light while the title is open
	if game.Players.LocalPlayer:GetAttribute("Title") then return end
	local target = State:GetAttribute("Night") or 0
	nv += (target - nv) * math.min(1, dt * 1.5)
	Lighting.ClockTime = (day.clock + ((24 + NIGHT.clock - day.clock) % 24) * nv) % 24
	Lighting.Ambient = day.amb:Lerp(NIGHT.amb, nv)
	Lighting.OutdoorAmbient = day.out:Lerp(NIGHT.out, nv)
	Lighting.Brightness = day.bri + (NIGHT.bri - day.bri) * nv
	for _, L in pairs(lights) do L.Brightness = 2.2 * math.clamp((nv - 0.15) / 0.5, 0, 1) end
	local cam = workspace.CurrentCamera
	local w = State:GetAttribute("Weather") or 0
	wx.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 60, 0))
	rain.Rate = (w == 1) and 900 or 0
	snow.Rate = (w == 3) and 500 or 0
	local fog = (w == 2) and 0.55 or 0
	atm.Density += ((day.dens + fog) - atm.Density) * math.min(1, dt)
	atm.Color = day.col:Lerp(Color3.fromRGB(30, 34, 60), nv)
	acc += dt
	if acc > 1 then
		acc = 0
		local si = State:GetAttribute("Season") or 0
		if si ~= curSeason then curSeason = si task.spawn(applySeason, si) end
	end
end)
