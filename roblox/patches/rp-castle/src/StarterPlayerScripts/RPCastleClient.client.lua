-- RPCastleClient: the castle on this client, walked on foot, all on one level (no doors that carry you anywhere). The Grand Hall
-- and the passages are drawn first, then every room, nearest first, one per frame (pixel textures are EditableImages).
-- It tells the HUD where the player is: attributes Room (name shown under the clock), RoomKey and Level (the quarter's index).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))

-- the lights near the camera only: lights farther than LIT studs are off (walls hide them), which keeps the frame rate up with
-- 200 players and some 900 torches and chandeliers in the castle
local LIT = 150
local lights = {}
local function addLights(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") then lights[#lights + 1] = { l = d, p = d.Parent.Position } end
	end
end
local function lightNear()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local here = cam.CFrame.Position
	for _, t in ipairs(lights) do
		local on = (t.p - here).Magnitude < LIT
		if t.l.Enabled ~= on and t.l.Parent then t.l.Enabled = on end
	end
end
local folder = Instance.new("Folder")
folder.Name = "Castle"
folder.Parent = workspace

local function here()
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	return root and root.Position or Castle.spawnCF().Position
end

-- the reign: banners and shields wear the colours of the faction that holds the throne, and change with it
local HttpService = game:GetService("HttpService")
local function reign()
	local ok, t = pcall(HttpService.JSONDecode, HttpService, RP:GetAttribute("Reign") or "")
	if not ok or type(t) ~= "table" or not t.c1 then t = { name = "The Crown", c1 = "2a3f8f", c2 = "e2b43c", pat = "chevron" } end
	return { name = t.name, c1 = Color3.fromHex(t.c1), c2 = Color3.fromHex(t.c2), pat = t.pat or "pale" }
end
do
	local R = Castle.kit()
	local H = reign()
	R.HERALD, R.W3.HERALD = H, H
	RP:GetAttributeChangedSignal("Reign"):Connect(function()
		local H2 = reign()
		R.HERALD, R.W3.HERALD = H2, H2
		R.repaint(H2)
		R.W3.repaint(H2)
	end)
end

task.spawn(function()
	local R = Castle.kit()
	-- the passages first (the Grand Hall is where everyone arrives), then the rooms, nearest first
	for _, m in ipairs(Castle.buildPassages(R)) do Castle.soften(m); addLights(m); m.Parent = folder; lightNear(); task.wait() end
	local from = here()
	local order = {}
	for i, key in ipairs(Castle.ORDER) do order[#order + 1] = { key = key, d = (Castle.at(key, 0, 0, 0).Position - from).Magnitude, i = i } end
	table.sort(order, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.i < b.i end)
	for _, o in ipairs(order) do
		local ok, err = pcall(Castle.build, o.key, folder)
		if ok then addLights(err); lightNear() end
		if not ok then warn("castle build " .. o.key .. ": " .. tostring(err)) end
		task.wait()
	end
	lp:SetAttribute("CastleReady", true)
end)
task.spawn(function() while true do task.wait(0.5); lightNear() end end)

-- where the player is
task.spawn(function()
	while true do
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local key, li, place
		if root then key, li, place = Castle.where(root.Position) end
		local name = place or ""
		if lp:GetAttribute("Room") ~= name then lp:SetAttribute("Room", name) end
		if lp:GetAttribute("RoomKey") ~= (key or "") then lp:SetAttribute("RoomKey", key or "") end
		if li and lp:GetAttribute("Level") ~= li then lp:SetAttribute("Level", li) end
		task.wait(0.3)
	end
end)
