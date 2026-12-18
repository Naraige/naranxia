-- RPCamFade: the camera never shows the inside of another character.
-- Roblox cuts every face nearer than its near plane, and the camera passes through characters (their parts do not collide,
-- so the camera's Popper ignores them): close to someone, his helmet, armour and face open up. When the camera comes within
-- reach of another character, that character fades out on this screen only (LocalTransparencyModifier, and its pixel skins and
-- outline switched off), and comes back as the camera leaves. Our own character is left to Roblox (first person already hides it).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer

local NEAR = 2.0 -- studs between the camera and the body's axis where the cut starts to show
local FULL = 1.3 -- from here the character is fully hidden
local faded = {} -- character -> current modifier
local hidden = {} -- character -> the pixel skins, ink outlines and name tag switched off here

-- the pixel textures are SurfaceGuis, the outline a Highlight, the name a BillboardGui: LocalTransparencyModifier does not reach them,
-- so they are switched off while the character is mostly faded, and back on as it returns
local function setOverlays(ch, off)
	if off and not hidden[ch] then
		local list = {}
		for _, d in ipairs(ch:GetDescendants()) do
			if (d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("Highlight")) and d.Enabled then d.Enabled = false; list[#list + 1] = d end
		end
		hidden[ch] = list
	elseif not off and hidden[ch] then
		for _, d in ipairs(hidden[ch]) do if d.Parent then d.Enabled = true end end
		hidden[ch] = nil
	end
end

local function setMod(ch, a)
	if (faded[ch] or 0) == a then return end
	faded[ch] = a > 0 and a or nil
	for _, d in ipairs(ch:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = a end
	end
	setOverlays(ch, a >= 0.5)
end

-- distance from the camera to the vertical axis of a character (feet to head top), from its root part
local function axisDist(p, root)
	local c = root.Position
	local y = math.clamp(p.Y, c.Y - 3, c.Y + 2.6)
	return (Vector3.new(c.X, y, c.Z) - p).Magnitude
end

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 1 / 30 then return end
	acc = 0
	local p = workspace.CurrentCamera.CFrame.Position
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		if pl ~= lp and ch then
			local root = ch:FindFirstChild("HumanoidRootPart")
			local a = 0
			if root then
				local d = axisDist(p, root)
				if d < NEAR then a = math.clamp((NEAR - d) / (NEAR - FULL), 0, 1) end
			end
			-- steps of a quarter, so a slow walk does not rewrite every part each frame
			setMod(ch, math.floor(a * 4 + 0.5) / 4)
		end
	end
	for ch in pairs(faded) do if not ch.Parent then faded[ch] = nil; hidden[ch] = nil end end
end)
