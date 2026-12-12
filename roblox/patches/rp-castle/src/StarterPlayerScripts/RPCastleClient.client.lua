-- RPCastleClient: the castle on this client. A room is built when the player enters it (pixel textures are EditableImages,
-- made here) and the last few rooms visited stay built. Doors (E) and the castle map move the player with a short fade.
-- It tells the HUD which room the player stands in (attribute Room on the local player, local only) and offers two local
-- events to it in ReplicatedStorage.RP: Travel (go to a room by key) and OpenMap (the hall gate asks the HUD for the map).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))

local folder = Instance.new("Folder")
folder.Name = "Castle"
folder.Parent = workspace
local travel = Instance.new("BindableEvent"); travel.Name = "Travel"; travel.Parent = RP
local openMap = Instance.new("BindableEvent"); openMap.Name = "OpenMap"; openMap.Parent = RP

-- the fade used by the doors
local gui = Instance.new("ScreenGui")
gui.Name = "RPFade"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false; gui.DisplayOrder = 50
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1); black.BackgroundColor3 = Color3.new(0, 0, 0); black.BackgroundTransparency = 1; black.BorderSizePixel = 0
black.Parent = gui
gui.Parent = lp:WaitForChild("PlayerGui")

local KEEP = 4 -- rooms kept built besides the one the player is in
local built = {} -- key -> { model, t }
local go
local function ensure(key)
	local b = built[key]
	if b then b.t = os.clock() return end
	local ok, mdl = pcall(Castle.build, key, folder)
	if not ok then warn("castle build " .. key .. ": " .. tostring(mdl)) return end
	for _, d in ipairs(Castle.doors(key)) do
		local a = Instance.new("Part")
		a.Name = "Door"
		a.Anchored, a.CanCollide, a.CanQuery, a.Transparency = true, false, false, 1
		a.Size = Vector3.new(4, 6, 1)
		a.CFrame = d.at
		a.Parent = mdl
		local pr = Instance.new("ProximityPrompt")
		pr.ActionText = d.action
		pr.ObjectText = d.label
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.GamepadKeyCode = Enum.KeyCode.ButtonA
		pr.MaxActivationDistance = 9
		pr.RequiresLineOfSight = false
		pr.Parent = a
		pr.Triggered:Connect(function()
			if d.to == "map" then openMap:Fire() else go(d.to) end
		end)
	end
	built[key] = { model = mdl, t = os.clock() }
	-- forget the rooms visited longest ago
	local list = {}
	for k, v in pairs(built) do list[#list + 1] = { k = k, t = v.t } end
	table.sort(list, function(a, b2) return a.t > b2.t end)
	for i = KEEP + 2, #list do built[list[i].k].model:Destroy(); built[list[i].k] = nil end
end

local busy = false
go = function(key)
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if busy or not root or not hum or hum.Health <= 0 or not Castle.ROOMS[key] then return end
	busy = true
	TweenService:Create(black, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
	task.wait(0.27)
	ensure(key)
	if hum.SeatPart then hum.Sit = false; task.wait() end
	ch:PivotTo(Castle.arrive(key) * CFrame.new(0, 2, 0)) -- the root stands 2.9 studs over the floor
	task.wait(0.15)
	TweenService:Create(black, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.wait(0.35)
	busy = false
end
travel.Event:Connect(function(key) go(key) end)

-- which room: the one whose floor is under the player
local function roomAt(pos: Vector3): string?
	for key, room in pairs(Castle.ROOMS) do
		local W, D, H = Castle.size(key)
		local l = room.base:PointToObjectSpace(pos)
		if l.X > -1 and l.X < W * Castle.P + 1 and l.Z > -1 and l.Z < D * Castle.P + 1 and l.Y > -3 and l.Y < H * Castle.P then return key end
	end
	return nil
end
ensure("hall")
task.spawn(function()
	while true do
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local key = root and roomAt(root.Position)
		if key then ensure(key) end
		local name = key and Castle.ROOMS[key].name or ""
		if lp:GetAttribute("Room") ~= name then lp:SetAttribute("Room", name) end
		if lp:GetAttribute("RoomKey") ~= (key or "") then lp:SetAttribute("RoomKey", key or "") end
		task.wait(0.3)
	end
end)
