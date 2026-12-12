--!strict
-- NaranxiaOwnerTag: the game's owner (King Naraige) stands out in game.
-- The owner is the place's creator when a user owns it, or rank 255 of the group that owns it.
-- He gets the player attribute Rank = "Owner" and a gold "OWNER" plate over his head, made here so everyone sees it:
-- over his hero, right above the "HeroName" plate NaranxiaBastion hangs on the hero's box, and over a plain Roblox
-- character when there is one. NaranxiaOwnerChat (on each client) adds "[Owner]" in chat, a gold bubble and an arrival line.
local Players = game:GetService("Players")

local GOLD = Color3.fromRGB(255, 213, 74)
local DARK = Color3.fromRGB(38, 26, 10)
local owners: { [number]: boolean } = {}

local function isOwner(plr: Player): boolean
	if game.CreatorType == Enum.CreatorType.User then return plr.UserId == game.CreatorId end
	local ok, rank = pcall(function() return plr:GetRankInGroup(game.CreatorId) end)
	return ok and rank == 255
end

-- the plate: dark wood, gold rim, "OWNER" in the pixel font of the game with a gold gradient
local function plate(part: BasePart, studs: Vector3, lift: number)
	if part:FindFirstChild("OwnerTag") then return end
	local bb = Instance.new("BillboardGui")
	bb.Name = "OwnerTag"
	bb.Size = UDim2.fromOffset(124, 28)
	bb.StudsOffsetWorldSpace = studs
	bb.SizeOffset = Vector2.new(0, lift) -- in plate heights: stays just above the name at every distance
	bb.LightInfluence = 0
	bb.MaxDistance = 150
	local back = Instance.new("Frame")
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = DARK
	back.BackgroundTransparency = 0.1
	back.Parent = bb
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 5); corner.Parent = back
	local rim = Instance.new("UIStroke"); rim.Color = GOLD; rim.Thickness = 2; rim.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; rim.Parent = back
	local text = Instance.new("TextLabel")
	text.Name = "Label"
	text.BackgroundTransparency = 1
	text.Size = UDim2.new(1, -10, 1, -6)
	text.Position = UDim2.fromOffset(5, 3)
	text.Font = Enum.Font.Arcade
	text.Text = "OWNER"
	text.TextScaled = true
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Parent = back
	local shade = Instance.new("UIGradient") -- lighter on top, like the gilded trims of the castle
	shade.Color = ColorSequence.new(Color3.fromRGB(255, 240, 170), Color3.fromRGB(230, 160, 40))
	shade.Rotation = 90
	shade.Parent = text
	local edge = Instance.new("UIStroke"); edge.Color = Color3.fromRGB(20, 12, 4); edge.Thickness = 1; edge.Parent = text
	bb.Parent = part
end

-- over his hero: same height as his name plate, one plate higher on screen
local function heroName(g: Instance)
	if g.Name ~= "HeroName" or not g:IsA("BillboardGui") then return end
	local m = g:FindFirstAncestorOfClass("Model")
	local id = m and m:GetAttribute("Owner")
	local part = g.Parent
	if typeof(id) == "number" and owners[id] and part and part:IsA("BasePart") then
		plate(part, g.StudsOffsetWorldSpace, 1.25)
	end
end
workspace.DescendantAdded:Connect(heroName)

-- over a plain Roblox character (places where the player walks his own avatar)
local function character(char: Model)
	local head = char:WaitForChild("Head", 10)
	if head and head:IsA("BasePart") then plate(head, Vector3.new(0, head.Size.Y / 2 + 0.5, 0), 0.5 + 50 / 28) end -- right over the name tag (46 px high), at every distance
end

local function joined(plr: Player)
	if not isOwner(plr) then return end
	owners[plr.UserId] = true
	plr:SetAttribute("Rank", "Owner")
	for _, d in ipairs(workspace:GetDescendants()) do heroName(d) end -- his hero may already stand
	if plr.Character then task.spawn(character, plr.Character) end
	plr.CharacterAdded:Connect(character)
end
Players.PlayerAdded:Connect(joined)
Players.PlayerRemoving:Connect(function(plr) owners[plr.UserId] = nil end)
for _, p in ipairs(Players:GetPlayers()) do task.spawn(joined, p) end
