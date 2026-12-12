-- RPCastleClient: the castle on this client, walked on foot (no doors that carry you anywhere). The Grand Hall, the galleries and
-- the Great Stair are drawn first, then every room, nearest levels first, one per frame (pixel textures are EditableImages).
-- It tells the HUD where the player is: attributes Room (name shown under the clock), RoomKey and Level on the local player.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))

-- the lights of each level: only the player's level and the levels next to it are lit (the rest is behind walls), which keeps
-- the frame rate up with 200 players and some 800 torches and chandeliers in the castle
local lightsByLevel = {}
local function addLights(model, li)
	local t = lightsByLevel[li] or {}
	lightsByLevel[li] = t
	for _, d in ipairs(model:GetDescendants()) do if d:IsA("Light") then t[#t + 1] = d end end
end
local litLevel
local function lightLevels(li)
	if not li or li == litLevel then return end
	litLevel = li
	for L, list in pairs(lightsByLevel) do
		local on = math.abs(L - li) <= 1
		for _, l in ipairs(list) do if l.Parent then l.Enabled = on end end
	end
end
local folder = Instance.new("Folder")
folder.Name = "Castle"
folder.Parent = workspace

local function levelOf()
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then return 2 end
	local _, li = Castle.where(root.Position)
	return li or 2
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
	-- the passages first (the Grand Hall is where everyone arrives), then the rooms by distance in levels
	for li, m in ipairs(Castle.buildPassages(R)) do Castle.soften(m); addLights(m, li); m.Parent = folder; task.wait() end
	local here = levelOf()
	local order = {}
	for i, key in ipairs(Castle.ORDER) do order[#order + 1] = { key = key, d = math.abs(Castle.ROOMS[key].level.index - here), i = i } end
	table.sort(order, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.i < b.i end)
	for _, o in ipairs(order) do
		local ok, err = pcall(Castle.build, o.key, folder)
		if ok then addLights(err, Castle.ROOMS[o.key].level.index) end
		if not ok then warn("castle build " .. o.key .. ": " .. tostring(err)) end
		task.wait()
	end
	litLevel = nil
	lightLevels(levelOf())
	lp:SetAttribute("CastleReady", true)
end)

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
		if li and lp:GetAttribute("CastleReady") then lightLevels(li) end
		task.wait(0.3)
	end
end)
