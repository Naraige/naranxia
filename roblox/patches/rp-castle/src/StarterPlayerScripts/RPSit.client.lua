-- RPSit (client): every chair, stool, bench and the throne of the castle can be sat on. Walk up and press E (prompt "Sit"):
-- the character sits facing the way the seat faces; jump to stand up. A seat someone already uses stays free for him.
-- The places are the SitSpot parts the furniture builders leave (RPRooms FUR.chair, highchair, stool, bench, the throne).
local Players = game:GetService("Players")
local PPS = game:GetService("ProximityPromptService")
local lp = Players.LocalPlayer

local function addPrompt(spot)
	if not spot:IsA("BasePart") or spot.Name ~= "SitSpot" or spot:FindFirstChildOfClass("ProximityPrompt") then return end
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Sit"
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.MaxActivationDistance = 5
	pr.RequiresLineOfSight = false
	pr.HoldDuration = 0
	pr.Parent = spot
end
task.spawn(function()
	local castle = workspace:WaitForChild("Castle")
	for _, d in ipairs(castle:GetDescendants()) do addPrompt(d) end
	castle.DescendantAdded:Connect(function(d) task.defer(addPrompt, d) end)
end)

local sitting
PPS.PromptTriggered:Connect(function(pr, who)
	local spot = pr.Parent
	if who ~= lp or not spot or spot.Name ~= "SitSpot" then return end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return end
	for _, pl in ipairs(Players:GetPlayers()) do
		local r = pl ~= lp and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
		if r and (r.Position - spot.Position).Magnitude < 1.4 then return end -- taken
	end
	if sitting then sitting:Destroy(); sitting = nil end
	hum.Sit = true
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = spot.CFrame * CFrame.new(0, 1.05, 0)
	local w = Instance.new("WeldConstraint")
	w.Name = "RPSitWeld"
	w.Part0, w.Part1 = spot, root
	w.Parent = root
	sitting = w
	pr.Enabled = false
	local conn, died
	local function stand()
		conn:Disconnect(); died:Disconnect()
		if w.Parent then w:Destroy() end
		if sitting == w then sitting = nil end
		pr.Enabled = true
	end
	conn = hum:GetPropertyChangedSignal("Sit"):Connect(function() if not hum.Sit then stand() end end)
	died = hum.Died:Connect(stand) -- a respawn frees the seat too
end)

