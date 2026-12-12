-- RPCastleClient: the castle on this client, walked on foot (no doors that carry you anywhere). The galleries and the Great Stair
-- are drawn first, then every room, nearest levels first, one per frame (pixel textures are EditableImages, made here).
-- It tells the HUD where the player is: attributes Room (name shown under the clock), RoomKey and Level on the local player.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))

local folder = Instance.new("Folder")
folder.Name = "Castle"
folder.Parent = workspace

local function levelOf()
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if not root then return Castle.ROOMS.hall.level.index end
	local _, li = Castle.where(root.Position)
	return li or Castle.ROOMS.hall.level.index
end

task.spawn(function()
	local R = Castle.kit()
	-- the hall first (everyone arrives there), then the galleries, then the rooms by distance in levels
	local ok, err = pcall(Castle.build, "hall", folder)
	if not ok then warn("castle build hall: " .. tostring(err)) end
	for _, m in ipairs(Castle.buildPassages(R, Instance.new("Folder"))) do Castle.soften(m); m.Parent = folder; task.wait() end
	local here = levelOf()
	local order = {}
	for i, key in ipairs(Castle.ORDER) do
		if key ~= "hall" then order[#order + 1] = { key = key, d = math.abs(Castle.ROOMS[key].level.index - here), i = i } end
	end
	table.sort(order, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.i < b.i end)
	for _, o in ipairs(order) do
		local ok2, err2 = pcall(Castle.build, o.key, folder)
		if not ok2 then warn("castle build " .. o.key .. ": " .. tostring(err2)) end
		task.wait()
	end
	lp:SetAttribute("CastleReady", true)
end)

-- where the player is
task.spawn(function()
	while true do
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local key, li, place
		if root then key, li, place = Castle.where(root.Position) end
		local name = ""
		if key then name = Castle.ROOMS[key].name
		elseif li then name = (place == "stair") and "Great Stair" or (Castle.LEVELS[li].name .. " gallery") end
		if lp:GetAttribute("Room") ~= name then lp:SetAttribute("Room", name) end
		if lp:GetAttribute("RoomKey") ~= (key or "") then lp:SetAttribute("RoomKey", key or "") end
		if li and lp:GetAttribute("Level") ~= li then lp:SetAttribute("Level", li) end
		task.wait(0.3)
	end
end)
