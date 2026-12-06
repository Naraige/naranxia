#!/usr/bin/env python3
# hd-perf3: the edits of the client scripts on src/ (copies of place_next)
D='/tmp/claude-0/rpwt/roblox/patches/hd-perf3/'
def load(n): return open(D+'base/'+n).read()
def save(n,s): open(D+'src/'+n,'w').write(s)
def rep(s,a,b,cnt=1):
    assert s.count(a)==cnt,(a[:90],s.count(a))
    return s.replace(a,b)
# ================= NaranxiaUnitMesh
s=load('NaranxiaUnitMesh.client.lua')
s=rep(s,'''local Units = workspace:WaitForChild("Game"):WaitForChild("Units")

local B64''','''local Units = workspace:WaitForChild("Game"):WaitForChild("Units")
-- hd-perf3: the units' packets (ReplicatedStorage.NaranxiaUnitNet) move the boxes this script reads; ensure() at the top of the frame,
-- so they are read after they moved. Missing or broken: the boxes are the server's, as before.
local UNET
do
	local mod = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaUnitNet", 5)
	if mod then
		local ok, v = pcall(require, mod)
		if ok and type(v) == "table" then UNET = v end
	end
end
-- hd-perf3 LOD: SHADOW: the drawn bodies cast shadows until there are more than UnitShadowMax of them (workspace attribute, 300);
-- NEARR: the radius inside which a body is posed every frame, drawn in when more than UnitPoseBudget (150) are posed in a frame
local SHADOW, nRigs, shT, NEARR = true, 0, 0, 170

local B64''')
s=rep(s,'''		p.Transparency = me.hidden and 1 or 0
		p.Parent = look''','''		p.Transparency = me.hidden and 1 or 0
		if not SHADOW then p.CastShadow = false end
		p.Parent = look''')
s=rep(s,'''	look.Parent = VIS
	rigs[m] = r
	m.AncestryChanged:Connect(function()
		if m:IsDescendantOf(workspace) or rigs[m] ~= r then return end
		rigs[m] = nil''','''	look.Parent = VIS
	rigs[m] = r
	nRigs += 1
	m.AncestryChanged:Connect(function()
		if m:IsDescendantOf(workspace) or rigs[m] ~= r then return end
		rigs[m] = nil
		nRigs -= 1''')
s=rep(s,'''RunS.RenderStepped:Connect(function(dt0)
	frameN += 1
	local clock = os.clock()''','''RunS.RenderStepped:Connect(function(dt0)
	frameN += 1
	if UNET then UNET.ensure() end
	local clock = os.clock()
	local posed, posedNear = 0, 0
	-- the shadows of a great crowd go (and come back when it thins), looked at every two seconds
	shT -= dt0
	if shT <= 0 then
		shT = 2
		local mx = tonumber(workspace:GetAttribute("UnitShadowMax")) or 300
		local want = SHADOW
		if nRigs > mx then want = false elseif nRigs < mx * 0.75 then want = true end
		if want ~= SHADOW then
			SHADOW = want
			for _, r in pairs(rigs) do for _, p in pairs(r.pm) do p.CastShadow = want end end
		end
	end''')
s=rep(s,'''		local mid = d > 170 or (d > 40 and rel:Dot(camLook) < offC * d)''','''		local mid = d > NEARR or (d > 40 and rel:Dot(camLook) < offC * d)''')
s=rep(s,'''		if mid then dt *= every end
		local jump = (piv.Position - r.cf.Position).Magnitude
		if jump > 24 then r.cf = piv else r.cf = r.cf:Lerp(piv, 1 - math.exp(-dt * 10)) end''','''		if mid then dt *= every end
		posed += 1
		if not mid then posedNear += 1 end
		local jump = (piv.Position - r.cf.Position).Magnitude
		-- (a box eased from the packets is already smooth: the body follows it closer)
		if jump > 24 then r.cf = piv else r.cf = r.cf:Lerp(piv, 1 - math.exp(-dt * ((UNET and UNET.isLive(m)) and 22 or 10))) end''')
s=rep(s,'''	if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
end)''','''	if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	-- the radius of the bodies posed every frame follows the load
	local budget = tonumber(workspace:GetAttribute("UnitPoseBudget")) or 150
	if posedNear > budget then NEARR = math.max(48, NEARR * 0.96) elseif posedNear < budget * 0.7 and NEARR < 170 then NEARR = math.min(170, NEARR * 1.03) end
	if UNET then UNET.posedF, UNET.partsF, UNET.rigs = posed, #parts, nRigs end
end)''')
save('NaranxiaUnitMesh.client.lua',s)
# ================= NaranxiaKing
s=load('NaranxiaKing.client.lua')
s=rep(s,'''	if KM and KID == id and KM.Parent == G.Units then return KM end
	KM = nil
	local c = os.clock()''','''	if KM and KID == id and KM.Parent == G.Units then return KM end
	KM = nil
	-- hd-perf3: the units' shared list knows him by his Id (no scan)
	if KNET then
		local m = KNET.model(id)
		if m and m.Parent == G.Units then KM, KID = m, id return m end
	end
	local c = os.clock()''')
s=rep(s,'''RunS.RenderStepped:Connect(function(dt)
	if not active() then return end''','''RunS.RenderStepped:Connect(function(dt)
	if not active() then return end
	-- hd-perf3: the units' boxes are moved from the packets (NaranxiaUnitNet) before the camera reads the hero's
	if KNET == nil then
		local mod = game.ReplicatedStorage:FindFirstChild("NaranxiaUnitNet")
		local ok, v = pcall(require, mod)
		KNET = (mod and ok and type(v) == "table") and v or false
	end
	if KNET then KNET.ensure() end''')
s=rep(s,'''			for _, z in ipairs(G.Units:GetChildren()) do
				if z:GetAttribute("Team") == "zombie" then
					local q = z:GetPivot().Position
					local dx, dz = q.X - tp.X, q.Z - tp.Z
					local d2 = dx * dx + dz * dz
					if d2 < bd and math.abs(q.Y - tp.Y) < 24 and (AIMM or d2 < 49 or dx * fx + dz * fz > 0.2 * math.sqrt(d2)) then
						bd = d2
						AIMZ, AIMYAW = z, math.atan2(-dx, -dz)
					end
				end
			end''','''			local F, FN = nil, 0
			if KNET then F, FN = KNET.foes() end
			if F then
				-- hd-perf3: the shared list of the dead (no GetChildren, no attribute read for every unit, seven times a second)
				for i = 1, FN do
					local e = F[i]
					local qx, qy, qz = KNET.pos(e)
					local dx, dz = qx - tp.X, qz - tp.Z
					local d2 = dx * dx + dz * dz
					if d2 < bd and math.abs(qy - tp.Y) < 24 and (AIMM or d2 < 49 or dx * fx + dz * fz > 0.2 * math.sqrt(d2)) then
						bd = d2
						AIMZ, AIMYAW = e.m, math.atan2(-dx, -dz)
					end
				end
			else
				for _, z in ipairs(G.Units:GetChildren()) do
					if z:GetAttribute("Team") == "zombie" then
						local q = z:GetPivot().Position
						local dx, dz = q.X - tp.X, q.Z - tp.Z
						local d2 = dx * dx + dz * dz
						if d2 < bd and math.abs(q.Y - tp.Y) < 24 and (AIMM or d2 < 49 or dx * fx + dz * fz > 0.2 * math.sqrt(d2)) then
							bd = d2
							AIMZ, AIMYAW = z, math.atan2(-dx, -dz)
						end
					end
				end
			end''')
save('NaranxiaKing.client.lua',s)
# ================= NaranxiaHeroFX
s=load('NaranxiaHeroFX.client.lua')
s=rep(s,'''local CARRY = {} -- model -> { light, radius of lit ground in studs }
local torchB = -1''','''local CARRY = {} -- model -> { light, radius of lit ground in studs }
local torchB = -1
-- hd-perf3: only the torches nearest the view burn (workspace attribute TorchMax, 12): two hundred heroes in one yard were two
-- hundred lights. The lit ground (the veil's mist) still counts every carrier.
local TL = {}
local function torches()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local cp = cam.CFrame.Position
	local mx = tonumber(workspace:GetAttribute("TorchMax")) or 12
	local n = 0
	for _, c in pairs(CARRY) do
		n += 1
		TL[n] = c
		local pp = c[1].Parent
		c[3] = pp and (pp.Position - cp).Magnitude or 1e9
	end
	for i = n + 1, #TL do TL[i] = nil end
	if n > mx then table.sort(TL, function(a, b) return a[3] < b[3] end) end
	for i = 1, n do
		local on = i <= mx
		local L = TL[i][1]
		if L.Enabled ~= on then L.Enabled = on end
	end
end''')
s=rep(s,'''local BARS, FREE, LASTHP = {}, {}, setmetatable({}, { __mode = "k" })''','''local BARS, FREE, LASTHP = {}, {}, {} -- (hd-perf3: plain tables emptied when the model goes: a weak key on an Instance can be dropped while it lives)
Units.ChildRemoved:Connect(function(m) LASTHP[m] = nil end)''')
s=rep(s,'''local HALF = setmetatable({}, { __mode = "k" })''','''local HALF = {}
FS.ChildRemoved:Connect(function(s) HALF[s] = nil end)''')
s=rep(s,'''		local ok, e = pcall(relight, 1.8 * vk)
		if not ok then warn("NaranxiaHeroFX lights: " .. tostring(e)) end''','''		local ok, e = pcall(relight, 1.8 * vk)
		if not ok then warn("NaranxiaHeroFX lights: " .. tostring(e)) end
		if tb > 0 then pcall(torches) end''')
save('NaranxiaHeroFX.client.lua',s)
# ================= NaranxiaSound: the arrows that came in a packet are heard through the local event
s=load('NaranxiaSound.client.lua')
s=rep(s,'''Fx.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "sfx" and type(a) == "string" then snd(a, typeof(b) == "Vector3" and b or nil)
	elseif kind == "arrow" and typeof(a) == "Vector3" then snd(c == "cat" and "trebl" or "arrow", a)''','''-- hd-perf3: the arrows that ride the units' packets are told by NaranxiaUnitNet through the BindableEvent "FxLocal"
task.spawn(function()
	local fl = Fx.Parent:WaitForChild("FxLocal", 60)
	if fl then fl.Event:Connect(function(kind, a, b, c) if kind == "arrow" and typeof(a) == "Vector3" then snd(c == "cat" and "trebl" or "arrow", a) end end) end
end)
Fx.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "sfx" and type(a) == "string" then snd(a, typeof(b) == "Vector3" and b or nil)
	elseif kind == "arrow" and typeof(a) == "Vector3" then snd(c == "cat" and "trebl" or "arrow", a)''')
save('NaranxiaSound.client.lua',s)
# ================= NaranxiaWorldFX: Lighting is written when a value really moved, not every frame
s=load('NaranxiaWorldFX.client.lua')
s=rep(s,'''local acc = 0
RunS.RenderStepped:Connect(function(dt)
	-- the title cinematic owns the light while the title is open (and its own grade: the game's grade waits)
	if game.Players.LocalPlayer:GetAttribute("Title") then grade.Enabled = false LDIRTY = true return end
	grade.Enabled = true''','''local acc = 0
-- LSET (hd-perf3): the eased sky never quite reaches its target, so every Lighting property was written again every frame with a
-- value a hair off the last one (and the fog two or three times a frame). The frame now writes into LP; at its end a number goes
-- to Lighting when it moved by a thousandth, a colour by 1/255 on a channel. Workspace attribute LightEveryFrame = true: every frame.
local LC, LN = {}, {}
local LP = setmetatable({}, { __newindex = function(_, k, v) LN[k] = v end,
	__index = function(_, k) local v = LN[k] if v ~= nil then return v end return Lighting[k] end })
local function lcommit()
	local every = workspace:GetAttribute("LightEveryFrame") == true
	for k, v in pairs(LN) do
		local o = LC[k]
		local same = false
		if o ~= nil and not every then
			if type(v) == "number" then same = math.abs(o - v) <= 0.001 * math.max(1, math.abs(v))
			else same = math.abs(o.R - v.R) < 0.0039 and math.abs(o.G - v.G) < 0.0039 and math.abs(o.B - v.B) < 0.0039 end
		end
		if not same then LC[k] = v; Lighting[k] = v end
	end
end
RunS.RenderStepped:Connect(function(dt)
	-- the title cinematic owns the light while the title is open (and its own grade: the game's grade waits)
	if game.Players.LocalPlayer:GetAttribute("Title") then grade.Enabled = false LDIRTY = true table.clear(LC) table.clear(LN) return end
	grade.Enabled = true''')
a=s.index('\tLighting.ClockTime = day.clock\n')
b=s.index('\twx.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 60, 0))\n')
body=s[a:b]
n=body.count('Lighting.'); assert n==21,n
s=s[:a]+body.replace('Lighting.','LP.')+'\tlcommit()\n'+s[b:]
save('NaranxiaWorldFX.client.lua',s)
print('ok')
