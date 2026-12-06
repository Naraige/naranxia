--!nocheck
-- NaranxiaDragonLook: every dragon drawn as the game draws it (rendering/dragon-rider.js make, dragonFrame): the game's own model
-- (NaranxiaDragonRig) for its look and stage, its Captain riding, posed every frame. The player's own dragon is drawn from his own
-- flight (NaranxiaDragon, no delay); another player's from what the server sends (its frame and the attribute Pose: pitch, roll,
-- flying), smoothed as the game smooths the partner's. A Dragon hero standing in the lobby walks there as the game's dragon walks.
-- The server's own boxes are hidden on this machine.
local RunS = game:GetService("RunService")
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local NX = RS:WaitForChild("Naranxia")
local DR = require(RS:WaitForChild("NaranxiaDragonRig"))
local G = workspace:WaitForChild("Game")
local cam = workspace.CurrentCamera
local VIS = Instance.new("Folder")
VIS.Name = "NaranxiaDragonLooks"; VIS.Parent = workspace
local TS4 = 4 -- studs a tile
local DRK = DR.DRK
DR.MOUTH = DR.MOUTH or {} -- model -> the mouth's frame (NaranxiaDragon starts the breath there)
DR.RIGS = DR.RIGS or {}
local RIGS = DR.RIGS

local function captain()
	local f = NX:FindFirstChild("UnitTpl")
	return f and f:FindFirstChild("captain")
end
local function isDragon(m)
	return m:IsA("Model") and (m:GetAttribute("Kind") == "Dragon" or m.Name == "LobbyDragon")
end
local function hide(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
	end
end
local function keyOf(m)
	return table.concat({ m:GetAttribute("Look") or 0, m:GetAttribute("Stage") or 0, m:GetAttribute("Flame") or 0, math.floor((m:GetScale() or 1) * 100 + 0.5) }, ",")
end
local function spmOf(m)
	if m.Name == "LobbyDragon" then return 1.63 * m:GetScale() end
	return TS4 * DRK * DR.SIZE * m:GetScale()
end
local function groundY(x, z, ignore)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignore
	local h = workspace:Raycast(Vector3.new(x, 2000, z), Vector3.new(0, -4000, 0), rp)
	return h and h.Position.Y or nil
end
local function make(m)
	local lk = m:GetAttribute("Look") or 0
	if not DR.ready(lk) then return nil end
	local rig = DR.build({ lk = lk, ev = m:GetAttribute("Stage") or 0, spm = spmOf(m), parent = VIS, rider = captain(),
		flame = DR.flameColor(lk, m:GetAttribute("Flame") or 0), shadow = true })
	if not rig then return nil end
	local pv = m:GetPivot()
	local _, f = pv:ToEulerAnglesYXZ()
	return { rig = rig, key = keyOf(m), t = 0, sm = { pos = pv.Position, yaw = f + math.pi, pit = 0, roll = 0, spd = 0, vy = 0 }, hidT = 0 }
end

local function track(m)
	if RIGS[m] ~= nil or not isDragon(m) then return end
	RIGS[m] = false
	hide(m)
	m.DescendantAdded:Connect(function(p) if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end end)
end
for _, m in ipairs(G:GetChildren()) do track(m) end
G.ChildAdded:Connect(function(m) task.wait() track(m) end)
task.spawn(function()
	local U = G:WaitForChild("Units")
	local function unit(u)
		track(u)
		local ld = u:FindFirstChild("LobbyDragon")
		if ld then track(ld) end
		u.ChildAdded:Connect(function(c) if c.Name == "LobbyDragon" then task.wait() track(c) end end)
	end
	for _, u in ipairs(U:GetChildren()) do unit(u) end
	U.ChildAdded:Connect(function(u) task.wait() unit(u) end)
end)

local angd = function(a, b)
	local d = (b - a) % (2 * math.pi)
	if d > math.pi then d -= 2 * math.pi end
	return d
end
local T0 = os.clock()
RunS.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local now = os.clock() - T0
	local cp = cam.CFrame.Position
	local LOC = DR.LOCAL
	for m, r in pairs(RIGS) do
		local alive = m.Parent ~= nil and m:IsDescendantOf(workspace)
		if not alive then
			if r then DR.destroy(r.rig) end
			DR.MOUTH[m] = nil
			if not m:IsDescendantOf(game) then RIGS[m] = nil else RIGS[m] = false end
			continue
		end
		if r and r.key ~= keyOf(m) then DR.destroy(r.rig); r = false; RIGS[m] = false end
		if not r then
			r = make(m)
			if not r then continue end
			RIGS[m] = r
		end
		local rig = r.rig
		local pv = m:GetPivot()
		local d = (pv.Position - cp).Magnitude
		if d > 1800 then
			if rig.model.Parent then rig.model.Parent = nil end
			continue
		elseif not rig.model.Parent then rig.model.Parent = VIS end
		local spm = rig.spm
		local S
		local mine = LOC and LOC.m == m
		if mine then
			S = LOC
		else
			local sm = r.sm
			local k = 1 - math.exp(-9 * dt)
			local o = sm.pos
			local _, f = pv:ToEulerAnglesYXZ()
			local yaw = f + math.pi
			local pose = m:GetAttribute("Pose")
			local lobby = m.Name == "LobbyDragon"
			local fly = (not lobby) and (pose == nil or pose.Z > 0.5)
			local tgt = pv.Position
			if not fly and not lobby then
				-- on the ground: its feet on the ground under it
				local g = groundY(tgt.X, tgt.Z, { m, VIS, G:FindFirstChild("Units") })
				if g then tgt = Vector3.new(tgt.X, g + rig.cy * spm, tgt.Z) end
			elseif lobby then
				tgt = Vector3.new(tgt.X, tgt.Y - 2.3 + rig.cy * spm, tgt.Z)
			end
			sm.pos = o:Lerp(tgt, k)
			local oyaw = sm.yaw
			sm.yaw += angd(sm.yaw, yaw) * k
			sm.pit += ((pose and pose.X or 0) - sm.pit) * k
			local hv = dt > 0 and Vector3.new(sm.pos.X - o.X, 0, sm.pos.Z - o.Z).Magnitude / dt or 0
			sm.spd += (hv - sm.spd) * math.min(1, dt * 4)
			local turn = dt > 0 and angd(oyaw, sm.yaw) / dt or 0
			sm.vy = dt > 0 and (sm.pos.Y - o.Y) / dt or 0
			S = { x = sm.pos.X, y = sm.pos.Y, z = sm.pos.Z, yaw = sm.yaw, pit = sm.pit, roll = math.clamp(-turn * 0.5, -0.6, 0.6), spd = sm.spd, fly = fly,
				vy = sm.vy, turn = turn, firing = m:GetAttribute("Breath") == true, heat = (m:GetAttribute("Breath") == true) and 70 or 0, boost = false }
		end
		r.t += dt
		local g = 0
		if d < 900 then
			local gy = S.fly and groundY(S.x, S.z, { m, VIS, G:FindFirstChild("Units") }) or (S.y - rig.cy * spm)
			local studsM = TS4 * DRK -- studs a metre of the game's speeds (tiles / DRK)
			DR.anim(rig, { t = r.t, dt = dt, flying = S.fly, speed = S.spd / studsM, boost = S.boost, vy = S.vy / studsM, firing = S.firing, aimPitch = 0, aimYaw = 0,
				turn = S.turn, thrust = false, alt = gy and (S.y - gy) / studsM or 99, heat = S.heat or 0 })
			g = 1
		end
		local holder = CFrame.new(S.x, S.y, S.z) * CFrame.fromEulerAnglesYXZ(-S.pit, S.yaw, S.roll)
		if g == 1 or not r.placed then
			DR.place(rig, holder)
			r.placed = true
		end
		DR.MOUTH[m] = DR.mouth(rig)
	end
end)
