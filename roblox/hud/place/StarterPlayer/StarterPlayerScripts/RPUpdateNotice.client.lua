local players = game:GetService("Players")
local gui = Instance.new("ScreenGui")
gui.Name = "UpdateNotice"
gui.ResetOnSpawn = false
gui.DisplayOrder = 200
gui.Parent = players.LocalPlayer:WaitForChild("PlayerGui")
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(.5,0)
label.Position = UDim2.fromScale(.5,.08)
label.Size = UDim2.new(.9,0,0,44)
local limit = Instance.new("UISizeConstraint", label)
limit.MaxSize = Vector2.new(510,44)
label.BackgroundColor3 = Color3.fromHex("121215")
label.BackgroundTransparency = .14
label.BorderSizePixel = 0
label.TextColor3 = Color3.fromHex("F7F7F8")
label.Font = Enum.Font.BuilderSansBold
label.TextScaled = true
Instance.new("UITextSizeConstraint",label).MaxTextSize = 17
Instance.new("UICorner",label).CornerRadius = UDim.new(0,12)
local rim = Instance.new("UIStroke",label)
rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
rim.Color, rim.Transparency = Color3.fromHex("D0D9FB"), .85
label.Visible = false
label.Parent = gui
local function refresh()
	local at = workspace:GetAttribute("UpdateAt")
	label.Visible = false
	if not at then return end
	while workspace:GetAttribute("UpdateAt") == at do
		local left = math.ceil(at - workspace:GetServerTimeNow())
		if left < -90 then label.Visible = false return end
		label.Text = left > 0 and ("Game update  •  Moving to a new server in %ds"):format(left) or "Game update  •  Reconnecting…"
		label.Visible = true
		task.wait(.5)
	end
end
workspace:GetAttributeChangedSignal("UpdateAt"):Connect(refresh)
refresh()