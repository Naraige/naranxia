-- RPCastleClient: builds the castle rooms of lot 1 on this client (pixel textures are EditableImages, made here), links their doors
-- (E: walk through, a short fade) and tells the HUD which room the player stands in (attribute Room on the local player, local only).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))

local folder = Instance.new("Folder")
folder.Name = "Castle"
folder.Parent = workspace
local ok, err = pcall(Castle.build, folder)
if not ok then warn("castle build: " .. tostring(err)) end
-- the renders' lights are for a cutaway view; in a closed room 30 warm torches wash the pale stone to sand: softer, whiter, shorter
for _, d in ipairs(folder:GetDescendants()) do
	if d:IsA("PointLight") then d.Brightness = 0.45; d.Range = math.min(d.Range, 12); d.Color = d.Color:Lerp(Color3.new(1, 1, 1), 0.55)
	elseif d:IsA("SurfaceLight") then d.Brightness = 0.3 end
end

-- the fade used by the doors
local gui = Instance.new("ScreenGui")
gui.Name = "RPFade"; gui.IgnoreGuiInset = true; gui.ResetOnSpawn = false; gui.DisplayOrder = 50
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1); black.BackgroundColor3 = Color3.new(0, 0, 0); black.BackgroundTransparency = 1; black.BorderSizePixel = 0
black.Parent = gui
gui.Parent = lp:WaitForChild("PlayerGui")

local busy = false
local function go(cf: CFrame)
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if busy or not root or not hum or hum.Health <= 0 then return end
	busy = true
	TweenService:Create(black, TweenInfo.new(0.25), { BackgroundTransparency = 0 }):Play()
	task.wait(0.27)
	if hum.SeatPart then hum.Sit = false; task.wait() end
	ch:PivotTo(cf * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0))
	task.wait(0.1)
	TweenService:Create(black, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	task.wait(0.35)
	busy = false
end

for _, d in ipairs(Castle.DOORS) do
	local a = Instance.new("Part")
	a.Name = "Door_" .. d.id
	a.Anchored, a.CanCollide, a.CanQuery, a.Transparency = true, false, false, 1
	a.Size = Vector3.new(4, 6, 1)
	a.CFrame = d.at()
	a.Parent = folder
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Enter"
	pr.ObjectText = d.label
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.GamepadKeyCode = Enum.KeyCode.ButtonA
	pr.MaxActivationDistance = 9
	pr.RequiresLineOfSight = false
	pr.Parent = a
	pr.Triggered:Connect(function() go(d.to()) end)
end

-- which room: the one whose floor is under the player
local function roomAt(pos: Vector3): string
	for _, room in pairs(Castle.ROOMS) do
		local W, D = room.w * Castle.B * Castle.P, room.d * Castle.B * Castle.P
		local l = room.base:PointToObjectSpace(pos)
		if l.X > -1 and l.X < W + 1 and l.Z > -1 and l.Z < D + 1 and l.Y > -3 and l.Y < room.h * Castle.B * Castle.P then return room.name end
	end
	return ""
end
task.spawn(function()
	while true do
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		local r = root and roomAt(root.Position) or ""
		if lp:GetAttribute("Room") ~= r then lp:SetAttribute("Room", r) end
		task.wait(0.5)
	end
end)
