-- RPDress: every character of the castle wears its pixel look (RPChar), built here because pixel textures only live on a client.
-- The server gives each player a plain blocky rig of the Minecraft proportions (StarterCharacter) and the look as JSON (attribute Look);
-- the rig itself is invisible. This script builds the look once per character and welds each piece to its limb.
-- Only the characters near the camera get the pixel look (pixel textures cost memory); the others get six plain blocks in their colours.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local RPChar = require(RP:WaitForChild("RPChar"))
local Looks = require(RP:WaitForChild("RPLooks"))

local NEAR, MAX = 70, 14
local RIG = { "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg" }
local REF = { Head = "Head", Torso = "Torso", ["Right Arm"] = "RightArm", ["Left Arm"] = "LeftArm", ["Right Leg"] = "RightLeg", ["Left Leg"] = "LeftLeg" }
local worn = {} -- character -> { json, model, full }

-- the plain look: one block per limb in the look's colours
local function plain(look)
	local col = Looks.rigColours(look)
	local mdl = Instance.new("Model")
	local P = 0.16
	local function blk(name, size, y, x, c)
		local p = Instance.new("Part")
		p.Name = name; p.Size = size * P; p.Color = c; p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.new(0, -500, 0) * CFrame.new(x * P, y * P, 0)
		p.Anchored = true
		p.Parent = mdl
	end
	blk("Head", Vector3.new(8, 8, 8), 28, 0, col.head)
	blk("Torso", Vector3.new(8, 12, 4), 18, 0, col.torso)
	blk("RightArm", Vector3.new(4, 12, 4), 18, 6, col.arms)
	blk("LeftArm", Vector3.new(4, 12, 4), 18, -6, col.arms)
	blk("RightLeg", Vector3.new(4, 12, 4), 6, 2, col.legs)
	blk("LeftLeg", Vector3.new(4, 12, 4), 6, -2, col.legs)
	return mdl
end

local function undress(char)
	local w = worn[char]
	if not w then return end
	worn[char] = nil
	if w.model then w.model:Destroy() end
end

local function dress(plr, char, full)
	local json = plr:GetAttribute("Look")
	if type(json) ~= "string" then return end
	local w = worn[char]
	if w and w.json == json and w.full == full then return end
	undress(char)
	for _, n in ipairs(RIG) do if not char:FindFirstChild(n) then return end end
	local ok, look = pcall(HttpService.JSONDecode, HttpService, json)
	look = ok and Looks.clean(look)
	if not look then return end
	local mdl = full and RPChar.build(nil, CFrame.new(0, -500, 0), Looks.toChar(look)) or plain(look)
	local refs = {}
	for rig, ref in pairs(REF) do refs[rig] = mdl:FindFirstChild(ref) end
	for _, p in ipairs(mdl:GetDescendants()) do
		if p:IsA("BasePart") then
			local g = RPChar.HEAD[p.Name] and "Head" or RPChar.LIMB[p.Name] or "Torso"
			local ref, limb = refs[g], char:FindFirstChild(g)
			if ref and limb then
				local rel = ref.CFrame:ToObjectSpace(p.CFrame)
				p.Anchored = false
				p.Massless = true
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				p.CFrame = limb.CFrame * rel
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = limb, p
				weld.Parent = p
			end
		end
	end
	mdl.Name = "RPLook"
	mdl.Parent = char
	worn[char] = { json = json, model = mdl, full = full }
end

local function update()
	local cam = workspace.CurrentCamera
	local here = cam and cam.CFrame.Position or Vector3.zero
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and char.Parent then
			local d = (plr == lp) and -1 or (root.Position - here).Magnitude
			list[#list + 1] = { plr = plr, char = char, d = d }
		end
	end
	table.sort(list, function(a, b) return a.d < b.d end)
	for i, it in ipairs(list) do
		local ok, err = pcall(dress, it.plr, it.char, i <= MAX and it.d <= NEAR)
		if not ok then warn("dress: " .. tostring(err)) end
	end
	for char in pairs(worn) do if not char.Parent then undress(char) end end
end

for _, plr in ipairs(Players:GetPlayers()) do plr:GetAttributeChangedSignal("Look"):Connect(update) end
Players.PlayerAdded:Connect(function(plr) plr:GetAttributeChangedSignal("Look"):Connect(update) end)
while true do
	update()
	task.wait(1)
end
