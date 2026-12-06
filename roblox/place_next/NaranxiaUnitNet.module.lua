--!nocheck
-- NaranxiaUnitNet (hd-perf3, client half of ServerScriptService.NaranxiaNet): the units' packets are read here and the replicated boxes
-- of the units are moved on this machine, eased between two packets. Nothing else changes for the other scripts: a unit's model is
-- where it should be (GetPivot), and its attributes W, Atk, AtkS and HP are set here (locally) from the packet's bits, so
-- NaranxiaUnitMesh, the hero camera, the aim, the life bars and the sounds read them as before. A unit that gets no packet for a
-- while is left alone: the server's own box and attributes (the old path, or the exact spot written when it stops) stand.
-- Also the one list of the units every script may share instead of scanning Game.Units: model(id), foes(), pos(entry).
-- Written in the common subset of Luau and Lua: it is mock-run outside Studio.
local Players = game:GetService("Players")
local RunS = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local NX = RS:WaitForChild("Naranxia")

local M = { ver = 1, dead = false, bytes = 0, pkts = 0, lost = 0, recs = 0, nlive = 0, posed = 0, posedF = 0 }
local E = {} -- slot -> entry
local BYM = {} -- model -> entry
local BYID = {} -- unit Id -> entry
local FOES, NFOES = {}, 0 -- the dead (entries)
local LIVE, NL = {}, 0 -- entries moved here
local PARTS, CFS = {}, {}
local ARROWS, NAR, APOOL = {}, 0, {}
local r8, r16, ri16 = buffer.readu8, buffer.readu16, buffer.readi16
local floor, clock = math.floor, os.clock
local PI, PI2 = math.pi, math.pi * 2
local CELL = 32
local PRED = 0.6
local stepped, frame, errs, acked = false, 0, 0, false
local myId = 0
local FXL -- BindableEvent "FxLocal": what NaranxiaSound hears of the arrows that came in a packet
local RRE
local lastTick, seen, want = -1, 0, 0

local function fail(e)
	errs = errs + 1
	if errs >= 3 and not M.dead then
		M.dead = true
		for i = 1, NL do LIVE[i].live = false; LIVE[i] = nil end
		NL = 0
		warn("NaranxiaUnitNet: stopped (" .. tostring(e) .. ")")
		if RRE then RRE:FireServer("err", string.sub(tostring(e), 1, 200)) end
	end
end

-- ===== the list of the units =====
local function slotOf(e)
	local n = e.m:GetAttribute("N")
	if n == e.slot then return end
	if e.slot and E[e.slot] == e then E[e.slot] = nil end
	e.slot = n
	if n then E[n] = e end
end
local function read(e)
	local m = e.m
	local id = m:GetAttribute("Id")
	if id ~= e.id then
		if e.id and BYID[e.id] == e then BYID[e.id] = nil end
		e.id = id
		if id then BYID[id] = e end
	end
	local z = m:GetAttribute("Team") == "zombie"
	if z and not e.fi then
		NFOES = NFOES + 1
		FOES[NFOES] = e
		e.fi = NFOES
	end
	slotOf(e)
end
local function watch(m)
	if BYM[m] or not m:IsA("Model") then return end
	local e = { m = m, live = false }
	BYM[m] = e
	read(e)
	m:GetAttributeChangedSignal("N"):Connect(function() if BYM[m] == e then slotOf(e) end end)
	if e.id == nil then task.delay(0.2, function() if BYM[m] == e then read(e) end end) end
end
local function unwatch(m)
	local e = BYM[m]
	if not e then return end
	BYM[m] = nil
	if e.slot and E[e.slot] == e then E[e.slot] = nil end
	if e.id and BYID[e.id] == e then BYID[e.id] = nil end
	if e.fi then
		local l = FOES[NFOES]
		FOES[e.fi] = l
		l.fi = e.fi
		FOES[NFOES] = nil
		NFOES = NFOES - 1
		e.fi = nil
	end
	e.gone = true
end
local function folder(f)
	for _, m in ipairs(f:GetChildren()) do watch(m) end
	f.ChildAdded:Connect(watch)
	f.ChildRemoved:Connect(unwatch)
end

-- the model of a unit by its Id (the hero HUDs: no scan of Game.Units)
function M.model(id)
	local e = BYID[id]
	if e and e.m.Parent then return e.m end
	return nil
end
function M.entry(m) return BYM[m] end
-- the dead streamed in: an array of entries (do not keep it: it changes as they come and go) and how many
function M.foes() return FOES, NFOES end
-- where an entry stands (its pivot: the feet of a unit)
function M.pos(e)
	if e.live then return e.x, e.y, e.z end
	local p = e.m:GetPivot().Position
	return p.X, p.Y, p.Z
end
-- true while this machine moves the unit's box from the packets
function M.isLive(m)
	local e = BYM[m]
	return e ~= nil and (e.live == true or (M.own == true and e.id == myId))
end

-- ===== one unit of a packet =====
local function apply(e, x, z, face, fl, y, q, P, now)
	local m = e.m
	local pp = e.pp
	if not pp or pp.Parent == nil then
		pp = m.PrimaryPart
		if not pp then return end
		e.pp = pp
		e.pinv = pp.PivotOffset:Inverse()
	end
	-- HMOVE: his own hero walks on this machine (NaranxiaKing sets M.own): the packets only bring its blows
	if M.own and e.id == myId then
		if e.live then e.wk = false; e.t0 = 0; e.lt = 0 end
		local ak0 = (fl // 2) % 4
		if ak0 ~= e.ak then
			if e.ak ~= nil then
				local as0 = (fl // 8) % 2 == 1
				if as0 ~= e.as then e.as = as0; m:SetAttribute("AtkS", as0) end
				m:SetAttribute("Atk", (m:GetAttribute("Atk") or 0) + 1)
			end
			e.ak = ak0
		end
		return
	end
	local first = not e.live
	if first then
		local cf = pp.CFrame * pp.PivotOffset
		local p = cf.Position
		local _, ry = cf:ToOrientation()
		e.x, e.y, e.z, e.f = p.X, p.Y, p.Z, ry
		e.live = true
		NL = NL + 1
		LIVE[NL] = e
	end
	if y == nil then y = e.ty or e.y end
	local dx, dz = x - e.x, z - e.z
	local dur = P * 0.1
	if e.id == myId then dur = dur * 0.75 end
	-- a jump (the server says so, or it is far): taken at once; so is a unit first heard of whose box (the server's anchor) lags
	local d2 = dx * dx + dz * dz
	if fl % 128 >= 64 or d2 > 576 or (first and d2 > 36) or math.abs(y - e.y) > 40 then
		e.x, e.y, e.z, e.f = x, y, z, face
		e.dirty = true
	end
	e.sx, e.sy, e.sz, e.sf = e.x, e.y, e.z, e.f
	-- a walking unit is aimed a little ahead of its last known spot, along the way it came between its two last packets: the eased
	-- body is then about where the server has it, not a whole period behind (PRED of the way; a unit that stops gets its exact spot)
	local tx, tz = x, z
	local rt = e.rt
	if rt and fl % 2 == 1 and now - rt > 0.04 and now - rt < dur * 2.6 and fl % 128 < 64 then
		local k = PRED * dur / (now - rt)
		local px, pz = (x - e.rx) * k, (z - e.rz) * k
		if px * px + pz * pz < 64 then tx, tz = x + px, z + pz end
	end
	e.rx, e.rz, e.rt = x, z, now
	e.tx, e.ty, e.tz = tx, y, tz
	e.df = ((face - e.f + PI) % PI2) - PI
	e.t0, e.dur, e.lt = now, dur, now
	-- the state bits become the attributes the other scripts read (set on this machine only)
	local w = fl % 2 == 1
	e.wk = w
	if w ~= e.w then
		e.w = w
		m:SetAttribute("W", w)
	end
	local ak = (fl // 2) % 4
	if ak ~= e.ak then
		if e.ak ~= nil then
			local as = (fl // 8) % 2 == 1
			if as ~= e.as then e.as = as; m:SetAttribute("AtkS", as) end
			m:SetAttribute("Atk", (m:GetAttribute("Atk") or 0) + 1)
		end
		e.ak = ak
	end
	if q and e.id ~= myId then
		local mx = m:GetAttribute("MaxHP")
		if mx and mx > 0 then
			local v = floor(mx * q / 255)
			local cur = m:GetAttribute("HP") or mx
			if fl >= 128 then
				if v < cur then m:SetAttribute("HP", v) end
			elseif v > cur then m:SetAttribute("HP", v) end
		end
	end
end

local function units(b, len, now)
	local tk, cnt = r8(b, 1), r8(b, 3)
	if r8(b, 2) ~= 255 then
		if tk ~= lastTick then
			if lastTick >= 0 and want > seen then M.lost = M.lost + (want - seen) end
			lastTick, seen, want = tk, 0, cnt
		end
		seen = seen + 1
	end
	local o = 4
	while o + 4 <= len do
		local cx, cz, n, P = r8(b, o), r8(b, o + 1), r8(b, o + 2), r8(b, o + 3)
		o = o + 4
		local x0, z0 = (cx - 128) * CELL, (cz - 128) * CELL
		if P < 1 then P = 1 end
		for _ = 1, n do
			if o + 6 > len then return end
			local slot, dx, dz, fc, fl = r16(b, o), r8(b, o + 2), r8(b, o + 3), r8(b, o + 4), r8(b, o + 5)
			o = o + 6
			local y, q
			if (fl // 16) % 2 == 1 then
				if o + 2 > len then return end
				y = ri16(b, o) / 8
				o = o + 2
			end
			if (fl // 32) % 2 == 1 then
				if o + 1 > len then return end
				q = r8(b, o)
				o = o + 1
			end
			local e = E[slot]
			if e and not e.gone then apply(e, x0 + dx / 8, z0 + dz / 8, fc / 256 * PI2, fl, y, q, P, now) end
			M.recs = M.recs + 1
		end
	end
end

-- ===== arrows: a pool of sticks moved by the step below (no part made, no tween) =====
local AFOLD
local function arrows(b, len, now)
	local n = r8(b, 2)
	local o = 4
	local snd = 0
	for _ = 1, n do
		if o + 13 > len then return end
		local ax, ay, az = ri16(b, o) / 4, ri16(b, o + 2) / 4, ri16(b, o + 4) / 4
		local bx, by, bz = ri16(b, o + 6) / 4, ri16(b, o + 8) / 4, ri16(b, o + 10) / 4
		local k = r8(b, o + 12)
		o = o + 13
		local a, c = Vector3.new(ax, ay, az), Vector3.new(bx, by, bz)
		if snd < 4 and FXL then
			snd = snd + 1
			FXL:Fire("arrow", a, c, (k == 1) and "cat" or nil)
		end
		local d = (c - a).Magnitude
		if NAR < 64 and d > 0.5 then
			local p = table.remove(APOOL)
			if not p then
				if not AFOLD then
					AFOLD = Instance.new("Folder")
					AFOLD.Name = "NaranxiaArrows"
					AFOLD.Parent = workspace
				end
				p = Instance.new("Part")
				p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.CastShadow = false
				p.Size = Vector3.new(0.25, 0.25, 2.4); p.Color = Color3.fromRGB(90, 60, 40); p.Material = Enum.Material.SmoothPlastic
				p.Parent = AFOLD
			end
			NAR = NAR + 1
			ARROWS[NAR] = { p = p, cf = CFrame.lookAt(a, c), v = c - a, t0 = now, dur = math.max(0.08, math.min(0.6, d / 140)) }
		end
	end
end

local function packet(b)
	if M.dead or typeof(b) ~= "buffer" then return end
	local len = buffer.len(b)
	if len < 4 then return end
	M.bytes = M.bytes + len
	M.pkts = M.pkts + 1
	local kind = r8(b, 0)
	local ok, e
	if kind == 1 then ok, e = pcall(units, b, len, clock())
	elseif kind == 2 then ok, e = pcall(arrows, b, len, clock())
	else return end
	if not ok then fail(e) end
end

-- ===== every frame: the eased spot of each unit that moves, written to its box =====
local HIDE = CFrame.new(0, -1000, 0)
local function step()
	frame = frame + 1
	local now = clock()
	local cam = workspace.CurrentCamera
	local cp = cam and cam.CFrame.Position
	local cx, cz = cp and cp.X or 0, cp and cp.Z or 0
	local n = 0
	local i = NL
	while i >= 1 do
		local e = LIVE[i]
		local a = (now - e.t0) / e.dur
		local stop = false
		if e.gone or e.pp.Parent == nil then stop = true
		elseif a >= 1 then
			if e.wk and a < 1.6 then
				-- no packet yet and it was walking: a little farther the same way (a lost packet does not show)
			else
				a = 1
				-- still, and nothing heard for a while: the server's own box stands from now on
				if now - e.lt > e.dur * 2.5 + 0.6 then stop = true end
			end
		end
		if stop then
			e.live = false
			LIVE[i] = LIVE[NL]
			LIVE[NL] = nil
			NL = NL - 1
		else
			-- far from the view: one frame in three
			local ex, ez = e.x - cx, e.z - cz
			if e.dirty or ex * ex + ez * ez < 48400 or (frame + i) % 3 == 0 then
				local x, y, z = e.sx + (e.tx - e.sx) * a, e.sy + (e.ty - e.sy) * math.min(a, 1), e.sz + (e.tz - e.sz) * a
				local f = e.sf + e.df * math.min(a, 1)
				if x ~= e.x or z ~= e.z or y ~= e.y or f ~= e.f or e.dirty then
					e.x, e.y, e.z, e.f, e.dirty = x, y, z, f, nil
					n = n + 1
					PARTS[n] = e.pp
					CFS[n] = CFrame.new(x, y, z) * CFrame.Angles(0, f, 0) * e.pinv
				end
			end
		end
		i = i - 1
	end
	i = NAR
	while i >= 1 do
		local ar = ARROWS[i]
		local a = (now - ar.t0) / ar.dur
		n = n + 1
		PARTS[n] = ar.p
		if a >= 1 then
			CFS[n] = HIDE
			APOOL[#APOOL + 1] = ar.p
			ARROWS[i] = ARROWS[NAR]
			ARROWS[NAR] = nil
			NAR = NAR - 1
		else
			CFS[n] = ar.cf + ar.v * a
		end
		i = i - 1
	end
	if n > 0 then
		workspace:BulkMoveTo(PARTS, CFS, Enum.BulkMoveMode.FireCFrameChanged)
		for j = 1, n do PARTS[j] = nil; CFS[j] = nil end
	end
	M.nlive = NL
end
-- the readers that draw from the units' models (NaranxiaUnitMesh, the hero camera) call this first: the boxes are moved once a frame,
-- before anyone reads them
function M.ensure()
	if stepped or M.dead then return end
	stepped = true
	local ok, e = pcall(step)
	if not ok then fail(e) end
end

local started = false
function M.start()
	if started then return M end
	started = true
	local G = workspace:WaitForChild("Game")
	folder(G:WaitForChild("Units"))
	-- the animals' folder and the kingdom's own dragon come later
	local function other(f)
		if f.Name == "Wildlife" and f:IsA("Folder") then folder(f)
		elseif f:IsA("Model") then
			watch(f)
		end
	end
	for _, f in ipairs(G:GetChildren()) do other(f) end
	G.ChildAdded:Connect(function(f) task.defer(other, f) end)
	G.ChildRemoved:Connect(unwatch)
	myId = lp:GetAttribute("HeroId") or 0
	lp:GetAttributeChangedSignal("HeroId"):Connect(function() myId = lp:GetAttribute("HeroId") or 0 end)
	FXL = NX:FindFirstChild("FxLocal")
	if not FXL then
		FXL = Instance.new("BindableEvent")
		FXL.Name = "FxLocal"
		FXL.Parent = NX
	end
	RunS.RenderStepped:Connect(M.ensure)
	RunS.Heartbeat:Connect(function() stepped = false end)
	task.spawn(function()
		RRE = NX:WaitForChild("NetR", 60)
		if not RRE then return end
		RRE.OnClientEvent:Connect(function(a, b, c)
			if typeof(a) == "buffer" then packet(a)
			elseif a == "hp" then
				-- the player's own hero: his exact life
				local e = E[b]
				if e and not e.gone and type(c) == "number" then e.m:SetAttribute("HP", c) end
			end
		end)
		local ure = NX:WaitForChild("Net", 10)
		if ure then ure.OnClientEvent:Connect(packet) end
		acked = true
		RRE:FireServer("ok", M.ver)
	end)
	return M
end

M.start()
return M
