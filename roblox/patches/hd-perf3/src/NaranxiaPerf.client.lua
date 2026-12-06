--!nocheck
-- NaranxiaPerf (hd-perf3): starts the clients' half of the units' packets (ReplicatedStorage.NaranxiaUnitNet), and in Studio (or when
-- workspace.PerfOn is set) measures this machine once a second: workspace attributes written locally (PerfFrameMs, PerfFrameMax,
-- PerfPosed, PerfParts, PerfRigs, PerfLiveC, PerfRecvKbps, PerfSnapKbpsC, PerfLossC, PerfGui, PerfInstC, PerfMemMbC, PerfDraw,
-- PerfTris) and a small overlay (F7 hides it) that also shows the server's numbers (PerfTick, PerfNetMs, PerfSendKbps, PerfUnits...).
-- A tool's text: not shown to players.
local RunS = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer

local NET
do
	local mod = RS:WaitForChild("NaranxiaUnitNet", 30)
	if mod then
		local ok, v = pcall(require, mod)
		if ok and type(v) == "table" then NET = v else warn("NaranxiaPerf: NaranxiaUnitNet did not load: " .. tostring(v)) end
	end
end
if not (RunS:IsStudio() or workspace:GetAttribute("PerfOn")) then return end

local Stats = game:GetService("Stats")
local frames, acc, worst = 0, 0, 0
local posedAcc, partsAcc = 0, 0
RunS.RenderStepped:Connect(function(dt)
	frames += 1
	acc += dt
	if dt > worst then worst = dt end
	if NET then posedAcc += NET.posedF or 0; partsAcc += NET.partsF or 0 end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "NaranxiaPerf"; gui.ResetOnSpawn = false; gui.DisplayOrder = 900; gui.IgnoreGuiInset = true
local lab = Instance.new("TextLabel")
lab.AnchorPoint = Vector2.new(1, 1); lab.Position = UDim2.new(1, -6, 1, -6); lab.Size = UDim2.fromOffset(330, 150)
lab.BackgroundColor3 = Color3.fromRGB(10, 12, 18); lab.BackgroundTransparency = 0.25; lab.BorderSizePixel = 0
lab.Font = Enum.Font.Code; lab.TextSize = 12; lab.TextColor3 = Color3.fromRGB(190, 255, 190)
lab.TextXAlignment = Enum.TextXAlignment.Left; lab.TextYAlignment = Enum.TextYAlignment.Top; lab.Text = ""
lab.Active = false; lab.Parent = gui
gui.Parent = lp:WaitForChild("PlayerGui")
game:GetService("UserInputService").InputBegan:Connect(function(io) if io.KeyCode == Enum.KeyCode.F7 then gui.Enabled = not gui.Enabled end end)

local function set(k, v) if workspace:GetAttribute(k) ~= v then workspace:SetAttribute(k, v) end end
local function w(k) local v = workspace:GetAttribute(k) if v == nil then return "-" end return tostring(v) end
local lastBytes, lastPk, lastLost, n = 0, 0, 0, 0
local guiN, mem = 0, {}
while true do
	task.wait(1)
	n += 1
	local f = math.max(1, frames)
	local ms, mx = acc / f * 1000, worst * 1000
	set("PerfFrameMs", math.floor(ms * 10) / 10)
	set("PerfFrameMax", math.floor(mx * 10) / 10)
	set("PerfPosed", math.floor(posedAcc / f))
	set("PerfParts", math.floor(partsAcc / f))
	if NET then
		set("PerfRigs", NET.rigs or 0)
		set("PerfLiveC", NET.nlive or 0)
		set("PerfSnapKbpsC", math.floor((NET.bytes - lastBytes) * 8 / 100) / 10)
		set("PerfPktsC", NET.pkts - lastPk)
		set("PerfLossC", NET.lost - lastLost)
		lastBytes, lastPk, lastLost = NET.bytes, NET.pkts, NET.lost
	end
	pcall(function() set("PerfRecvKbps", math.floor(Stats.DataReceiveKbps * 10) / 10) end)
	pcall(function() set("PerfInstC", Stats.InstanceCount) end)
	pcall(function() set("PerfMemMbC", math.floor(Stats:GetTotalMemoryUsageMb())) end)
	pcall(function() set("PerfDraw", Stats.SceneDrawcallCount) end)
	pcall(function() set("PerfTris", Stats.SceneTriangleCount) end)
	if n % 5 == 1 then
		guiN = #lp.PlayerGui:GetDescendants()
		set("PerfGui", guiN)
		-- what holds the memory: the five heaviest tags (MB)
		table.clear(mem)
		pcall(function()
			local list = {}
			for _, tag in ipairs(Enum.DeveloperMemoryTag:GetEnumItems()) do
				local v = Stats:GetMemoryUsageMbForTag(tag)
				if v > 1 then list[#list + 1] = { tag.Name, v } end
			end
			table.sort(list, function(a, b) return a[2] > b[2] end)
			for i = 1, math.min(5, #list) do mem[i] = list[i][1] .. " " .. math.floor(list[i][2]) end
		end)
		set("PerfMemTop", table.concat(mem, ", "))
	end
	frames, acc, worst, posedAcc, partsAcc = 0, 0, 0, 0, 0
	if gui.Enabled then
		lab.Text = string.format(
			" SERVER tick %s ms  net %s ms  hb %s (max %s) ms\n  units %s  moving %s  players %s  bots %s\n  send %s kbps total  snap %s kbps/client  k %s  snap %s %s\n  mem %s MB  inst %s  stream %s\n CLIENT frame %.1f ms (max %.1f)  posed %s  parts %s  rigs %s\n  recv %s kbps  snap %s kbps  pk %s  lost %s  live %s\n  gui %d  inst %s  mem %s MB  draw %s  tris %s\n  %s",
			w("PerfTick"), w("PerfNetMs"), w("PerfHbMs"), w("PerfHbMax"), w("PerfUnits"), w("PerfLive"), w("PerfPlayers"), w("PerfBots"),
			w("PerfSendKbps"), w("PerfSnapKbps"), w("PerfK"), w("PerfSnap"), tostring(workspace:GetAttribute("NetSnapFail") or ""),
			w("PerfMemMb"), w("PerfInst"), w("PerfStream"),
			ms, mx, w("PerfPosed"), w("PerfParts"), w("PerfRigs"),
			w("PerfRecvKbps"), w("PerfSnapKbpsC"), w("PerfPktsC"), w("PerfLossC"), w("PerfLiveC"),
			guiN, w("PerfInstC"), w("PerfMemMbC"), w("PerfDraw"), w("PerfTris"), table.concat(mem, ", "))
	end
end
