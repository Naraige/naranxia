-- NaranxiaKingSay: the King speaks (game ui/notices.js): a cream bubble over his head for a few seconds
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local Fx = NX:WaitForChild("Fx")
local TS = game:GetService("TweenService")
local cur
local function theKing()
	local looks = workspace:FindFirstChild("NaranxiaUnitLooks")
	local m = looks and looks:FindFirstChild("king")
	if m then return m end
	local g = workspace:FindFirstChild("Game")
	if g and g:FindFirstChild("Units") then
		for _, u in ipairs(g.Units:GetChildren()) do if u:GetAttribute("Type") == "king" and u:GetAttribute("Team") ~= "zombie" then return u end end
	end
end
Fx.OnClientEvent:Connect(function(k, s, t)
	if k ~= "ksay" or type(s) ~= "string" or s == "" then return end
	-- (NaranxiaLang translates the bubble and puts the player's name for Naraige)
	local K = theKing()
	if not K then return end
	if cur then cur:Destroy() end
	local cf, sz = K:GetBoundingBox()
	local bb = Instance.new("BillboardGui")
	bb.Name = "KingSay"; bb.AlwaysOnTop = true; bb.LightInfluence = 0
	bb.Size = UDim2.new(0, 300, 0, 120); bb.SizeOffset = Vector2.new(0, 0.5)
	bb.StudsOffsetWorldSpace = Vector3.new(0, sz.Y / 2 + 1.5, 0)
	bb.Adornee = K.PrimaryPart or K:FindFirstChildWhichIsA("BasePart")
	bb.MaxDistance = 600
	local holder = Instance.new("Frame"); holder.BackgroundTransparency = 1; holder.Size = UDim2.fromScale(1, 1); holder.Parent = bb
	local bub = Instance.new("TextLabel")
	bub.AnchorPoint = Vector2.new(0.5, 1); bub.Position = UDim2.new(0.5, 0, 1, -10)
	bub.AutomaticSize = Enum.AutomaticSize.XY; bub.Size = UDim2.new(0, 0, 0, 0)
	bub.BackgroundColor3 = Color3.fromRGB(250, 244, 228); bub.BackgroundTransparency = 0.06
	bub.TextColor3 = Color3.fromRGB(58, 42, 24); bub.Font = Enum.Font.GothamMedium; bub.TextSize = 15
	bub.TextWrapped = true; bub.Text = s
	local lim = Instance.new("UISizeConstraint"); lim.MaxSize = Vector2.new(280, 200); lim.Parent = bub
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 8); pad.PaddingRight = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 4); pad.PaddingBottom = UDim.new(0, 5); pad.Parent = bub
	local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 6); cr.Parent = bub
	local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(60, 40, 20); st.Transparency = 0.4; st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; st.Parent = bub
	bub.Parent = holder
	-- the tail
	local tail = Instance.new("Frame"); tail.AnchorPoint = Vector2.new(0.5, 0.5); tail.Position = UDim2.new(0.5, 0, 1, -10); tail.Size = UDim2.new(0, 9, 0, 9)
	tail.Rotation = 45; tail.BackgroundColor3 = bub.BackgroundColor3; tail.BorderSizePixel = 0; tail.ZIndex = 0; tail.Parent = holder
	bb.Parent = lp:WaitForChild("PlayerGui")
	cur = bb
	local life = tonumber(t) or 3.5
	task.delay(math.max(0.5, life - 0.5), function()
		if cur ~= bb then return end
		for _, o in ipairs({ bub, tail }) do TS:Create(o, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play() end
		TS:Create(bub, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		TS:Create(st, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		task.wait(0.55)
		if cur == bb then bb:Destroy() cur = nil end
	end)
end)
