-- NaranxiaQuestArrow: the game's quest arrow: a bouncing yellow arrow over what the active quest needs next
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local lp = Players.LocalPlayer
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local hud = lp:WaitForChild("PlayerGui"):WaitForChild("NaranxiaHUD", 60)
if not hud then return end
local G = workspace:WaitForChild("Game")
local FS = G:WaitForChild("Structures")

local YEL, DARK = Color3.fromRGB(255, 208, 60), Color3.fromRGB(120, 80, 10)
local PX = { "..1111..", "..1221..", "..1221..", "..1221..", "11122111", ".122221.", "..1221..", "...11..." }
local function arrow(parent)
	local f = Instance.new("Frame"); f.BackgroundTransparency = 1; f.Size = UDim2.new(0, 32, 0, 32); f.AnchorPoint = Vector2.new(0.5, 1); f.Parent = parent
	for r = 1, 8 do for c = 1, 8 do
		local ch = PX[r]:sub(c, c)
		if ch ~= "." then
			local p = Instance.new("Frame"); p.BorderSizePixel = 0; p.BackgroundColor3 = ch == "2" and YEL or DARK
			p.Position = UDim2.new(0, (c - 1) * 4, 0, (r - 1) * 4); p.Size = UDim2.new(0, 4, 0, 4); p.Parent = f
		end
	end end
	return f
end
local ui = arrow(hud); ui.Visible = false; ui.ZIndex = 20
local bb = Instance.new("BillboardGui"); bb.Size = UDim2.new(0, 32, 0, 40); bb.AlwaysOnTop = true; bb.LightInfluence = 0; bb.Parent = lp.PlayerGui
local wa = arrow(bb); wa.Position = UDim2.new(0.5, 0, 1, 0); bb.Enabled = false

-- quest -> what to point at: { tab } or { building type to select, else tab }
local NEED = {
	[3] = { tab = "Build" }, [4] = { tab = "Build" }, [5] = { tab = "Build" },
	[6] = { sel = "barracks", tab = "Train" }, [7] = { sel = "barracks", tab = "Train" },
	[8] = { tab = "Build" }, [9] = { tab = "Build" }, [10] = { tab = "Build" },
	[12] = { sel = "market", tab = "Build" }, [14] = { sel = "academy", tab = "Build" },
	[15] = { sel = "castle" },
}
local function tabButton(name)
	for _, d in ipairs(hud:GetChildren()) do
		if d:IsA("TextButton") and d.Text:match("^%s*" .. name .. "$") then return d end
	end
end
local function built(t)
	for _, m in ipairs(FS:GetChildren()) do if m:GetAttribute("Type") == t and (m:GetAttribute("Built") or 0) >= 1 then return m end end
end
RunS.RenderStepped:Connect(function()
	local q = State:GetAttribute("Quest") or 0
	local n = NEED[q]
	local bob = math.abs(math.sin(os.clock() * 4)) * 8
	ui.Visible, bb.Enabled = false, false
	if not n or lp:GetAttribute("Title") or lp:GetAttribute("Picking") or lp:GetAttribute("Quests") == false then return end
	local target = n.sel and built(n.sel)
	if target then
		bb.Adornee = target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
		local _, sz = target:GetBoundingBox()
		bb.StudsOffsetWorldSpace = Vector3.new(0, sz.Y / 2 + 4 + bob * 0.3, 0)
		bb.Enabled = true
		return
	end
	local t = n.tab and tabButton(n.tab)
	if t and t.Visible then
		local p, s = t.AbsolutePosition, t.AbsoluteSize
		local hp = hud.AbsolutePosition
		ui.Position = UDim2.new(0, p.X - hp.X + s.X / 2, 0, p.Y - hp.Y - 2 - bob)
		ui.Visible = true
	end
end)
