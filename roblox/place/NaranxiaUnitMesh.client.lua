--!nocheck
-- NaranxiaUnitMesh: every unit drawn with the game's own model (rendering/unit-instances.js buildUnitGroup): the Minecraft body,
-- the gear, the weapon in the hand, the shield on the arm, capes and plumes. Built once per type as meshes (EditableMesh), copied
-- for each unit, posed every frame from the server unit (walk swing, strike), far units hidden.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local AS = game:GetService("AssetService")
local HS = game:GetService("HttpService")
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local folder = NX:WaitForChild("UnitTpl", 120)
if not folder then return end
local Units = workspace:WaitForChild("Game"):WaitForChild("Units")

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local DEC = {}
for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
local function unb64(s)
	s = s:gsub("[^%w%+/]", "")
	local n = #s
	local out = buffer.create(math.floor(n * 3 / 4) + 3)
	local o = 0
	for i = 1, n, 4 do
		local a, b, c, d = DEC[s:byte(i)] or 0, DEC[s:byte(i + 1)] or 0, DEC[s:byte(i + 2) or 61] or 0, DEC[s:byte(i + 3) or 61] or 0
		local v = a * 262144 + b * 4096 + c * 64 + d
		buffer.writeu8(out, o, bit32.rshift(v, 16)); o += 1
		if i + 2 <= n then buffer.writeu8(out, o, bit32.band(bit32.rshift(v, 8), 255)); o += 1 end
		if i + 3 <= n then buffer.writeu8(out, o, bit32.band(v, 255)); o += 1 end
	end
	return out, o
end

local TPL = {}
local function template(t)
	if TPL[t] then return TPL[t] end
	local f = folder:FindFirstChild(t)
	if not f then return nil end
	local T = { sc = f:GetAttribute("sc"), hip = f:GetAttribute("hip"), meshes = {} }
	local list = f:GetChildren()
	table.sort(list, function(x, y) return (x:GetAttribute("i") or 0) < (y:GetAttribute("i") or 0) end)
	for _, mp in ipairs(list) do
		local pos, rot, cc = mp:GetAttribute("pos"), mp:GetAttribute("rot"), mp:GetAttribute("c")
		table.insert(T.meshes, { name = mp.Name, parent = mp:GetAttribute("parent"), pos = { pos.X, pos.Y, pos.Z }, rot = rot and { rot.X, rot.Y, rot.Z } or nil, hidden = mp:GetAttribute("hidden"), c = { cc.X, cc.Y, cc.Z }, mp = mp, size = mp.Size })
	end
	TPL[t] = T
	return T
end

local VIS = workspace:FindFirstChild("NaranxiaUnitLooks") or Instance.new("Folder")
VIS.Name = "NaranxiaUnitLooks"; VIS.Parent = workspace
local rigs = {}
local function rig(m)
	if rigs[m] or not m:IsA("Model") or not m.Parent then return end
	local t = m:GetAttribute("Type")
	if not t then return end
	local T = template(t)
	if not m.Parent then return end
	if not T then if T == nil then task.delay(3, rig, m) end return end
	-- one tile = 4 studs; the game draws every unit at sc x UNITK (1.75), a touch of size per man (u.sv)
	local S = 4 * (T.sc or 1.35) * 1.75 * (0.95 + math.random() * 0.1)
	local look = Instance.new("Model")
	look.Name = t
	local r = { m = m, look = look, T = T, S = S, P = {}, cf = m:GetPivot(), last = m:GetPivot().Position, amp = 0, ph = math.random() * 6, atk = m:GetAttribute("Atk") or 0, hit = 0 }
	for _, me in ipairs(T.meshes) do
		local p = me.mp:Clone()
		p.Size = me.size * S
		p.Name = me.name
		p.Transparency = me.hidden and 1 or 0
		p.Parent = look
		r.P[me.name] = { p = p, me = me, off = CFrame.new(me.c[1] * S, me.c[2] * S, -me.c[3] * S) }
	end
	-- the server's own boxes are hidden here
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 elseif p:IsA("Decal") then p.Transparency = 1 end
	end
	look.Parent = VIS
	rigs[m] = r
	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) then look:Destroy() rigs[m] = nil end
	end)
end

local TOOL = { w = "tool_axe", s = "tool_pick", g = "tool_pick", f = "tool_hoe", b = "tool_hammer", r = "tool_hammer" }
local frameN = 0
local parts, cfs = {}, {}
RunS.RenderStepped:Connect(function(dt0)
	frameN += 1
	local camPos = workspace.CurrentCamera.CFrame.Position
	table.clear(parts) table.clear(cfs)
	for m, r in pairs(rigs) do
		local dt = dt0
		local piv = m:GetPivot()
		local d = (piv.Position - camPos).Magnitude
		local far = d > 420
		if far ~= r.hidden then r.hidden = far; r.look.Parent = far and nil or VIS end
		if far then continue end
		if not r.slot then r.slot = math.random(0, 3) end
		local mid = d > 170
		if mid and (frameN + r.slot) % 4 ~= 0 then continue end
		if mid then dt *= 4 end
		local jump = (piv.Position - r.cf.Position).Magnitude
		if jump > 24 then r.cf = piv else r.cf = r.cf:Lerp(piv, 1 - math.exp(-dt * 10)) end
		local bp = r.cf.Position
		local v = (Vector3.new(bp.X, 0, bp.Z) - Vector3.new(r.last.X, 0, r.last.Z)).Magnitude / math.max(dt, 1e-3)
		r.last = bp
		r.amp += ((v > 0.6 and 1 or 0) - r.amp) * math.min(1, dt * 8)
		r.ph += dt * (6 + math.min(v, 12) * 0.5)
		local atk = m:GetAttribute("Atk") or 0
		if atk ~= r.atk then r.atk = atk; r.hit = 1 end
		r.hit = math.max(0, r.hit - dt * 3.5)
		local a = math.sin(r.ph) * 0.6 * r.amp
		local strike = math.sin(r.hit * math.pi) * 1.5
		local S, T = r.S, r.T
		local hip = T.hip * S
		local J = {}
		J.root = r.cf
		J.body = r.cf * CFrame.new(0, hip + math.abs(math.sin(r.ph)) * 0.04 * S * r.amp, 0)
		local job = m:GetAttribute("Job")
		for _, me in ipairs(T.meshes) do
			local P = r.P[me.name]
			local pos = me.pos
			local base = CFrame.new(pos[1] * S, pos[2] * S, -pos[3] * S)
			local par = J[me.parent] or J.torso or J.body
			local cf
			if me.name == "torso" then cf = J.body * base
			elseif me.name == "legL" then cf = J.root * base * CFrame.Angles(a, 0, 0)
			elseif me.name == "legR" then cf = J.root * base * CFrame.Angles(-a, 0, 0)
			elseif me.name == "arm" then cf = par * base * CFrame.Angles(-a * 0.8 + strike, 0, 0)
			elseif me.name == "armL" then cf = par * base * CFrame.Angles(a * 0.8, 0, 0)
			elseif me.name == "weapon" or me.name:sub(1, 5) == "tool_" then
				-- armoured men hold the blade a little up (unit-animation.js: wr 0.18)
				cf = par * base * CFrame.Angles(-0.18, 0, 0)
			elseif me.name == "cape" then
				cf = par * base * CFrame.Angles(-(0.1 + r.amp * 0.3 + math.sin(os.clock() * 1.5) * 0.04), 0, 0)
			else
				cf = par * base
				if me.rot then cf = cf * CFrame.Angles(-me.rot[1], -me.rot[2], me.rot[3]) end
			end
			J[me.name] = cf
			if me.hidden then
				local want = job and TOOL[job] == me.name
				local tr = want and 0 or 1
				if P.p.Transparency ~= tr then P.p.Transparency = tr end
			end
			parts[#parts + 1] = P.p
			cfs[#cfs + 1] = cf * P.off
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end)

local function watch(m)
	if m:IsA("Model") and m:GetAttribute("Type") and m.Parent == Units then task.spawn(rig, m) end
end
for _, m in ipairs(Units:GetChildren()) do watch(m) end
Units.ChildAdded:Connect(function(m) task.wait(0.05) watch(m) end)
