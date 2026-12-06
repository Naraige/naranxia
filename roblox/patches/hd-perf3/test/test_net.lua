local SRC = ...
local function load(name) local f = assert(loadfile(SRC .. name)) return f() end
local N = load("NaranxiaNet.module.lua")
local units = {}
local placed = 0
local api = {
	Fx = FXR, U = { knight = {} }, units = function() return units end,
	place0 = function(u) placed = placed + 1 u.m:PivotTo(CFrame.new(u.x, u.y, u.z) * CFrame.Angles(0, u.face, 0)) end, flush0 = function() end,
	castle = function() return nil end, phase = function() return "wave" end, started = function() return true end,
}
LOCALPLR:SetAttribute("HeroId", 1)
workspace:SetAttribute("NetKbps", 500)
N.init(api)
assert(N.alive and N.on, "net on")
local C = load("NaranxiaUnitNet.module.lua")
-- 300 units: zombies walking, two heroes
local list = {}
for i = 1, 300 do
	local u = { id = i, x = (i % 20) * 9 - 90, z = (i // 20) * 9 - 60, y = 40, face = 0, hp = 100, max = 100, team = (i > 2) and "zombie" or "player" }
	if i <= 2 then u.owner = (i == 1) and 7 or 99 end
	u.m = unitModel(i, u.team, u.x, u.y, u.z)
	N.new(u)
	u.m.Parent = UNITS
	units[i] = u
	list[i] = u
end
assert(list[1].ns and list[1].m:GetAttribute("N") == list[1].ns, "slot attribute")
local function frames(n, dt) for _ = 1, n do CLOCK = CLOCK + dt RUN.RenderStepped:Fire(dt) RUN.Heartbeat:Fire(dt) end end
local function tick()
	for _, u in ipairs(list) do
		if u.moving then
			u.x = u.x + u.vx * 0.1; u.z = u.z + u.vz * 0.1; u.face = math.atan(-u.vx, -u.vz)
			if u.aW ~= true then u.aW = true N.touch(u) end
			if not N.moved(u) then api.place0(u) end
		elseif u.aW == true then u.aW = false; N.touch(u) end
	end
	N.tick(true)
	frames(6, 1 / 60)
end
for _, u in ipairs(list) do u.moving = true; u.vx = 6; u.vz = 3 end
ATTRW = 0
local sent0 = NXF:FindFirstChild("Net").sent
for _ = 1, 40 do tick() end
local ure = NXF:FindFirstChild("Net")
assert(ure and ure.sent > sent0, "packets sent")
-- every unit near the player is within a stud or two of the server's spot (one period behind), far ones within their period
local worst, worstFar = 0, 0
for _, u in ipairs(list) do
	local p = u.m:GetPivot().Position
	local d = math.sqrt((p.X - u.x) ^ 2 + (p.Z - u.z) ^ 2)
	local far = math.sqrt(u.x ^ 2 + u.z ^ 2)
	if far < 60 then worst = math.max(worst, d) else worstFar = math.max(worstFar, d) end
	assert(math.abs(p.Y - u.y) < 0.2, "height " .. p.Y)
end
print("k", N.k, "kbps", N.kbps, "worst", worst, worstFar, "lost", C.lost, "pk", C.pkts, "bytes", C.bytes)
assert(worst < 2.2, "near units lag " .. worst)
assert(worstFar < 6, "far units lag " .. worstFar)
assert(list[5].m:GetAttribute("W") == true, "walking flag set on the client")
local movingAttr = ATTRW
-- they stop: after two seconds every box is on its exact spot, the walking flag is down
for _, u in ipairs(list) do u.moving = false end
for _ = 1, 40 do tick() end
local worst2 = 0
for _, u in ipairs(list) do
	local p = u.m:GetPivot().Position
	worst2 = math.max(worst2, math.sqrt((p.X - u.x) ^ 2 + (p.Z - u.z) ^ 2))
	assert(u.m:GetAttribute("W") == false, "walking flag down " .. u.id)
end
assert(worst2 < 0.2, "stopped units off by " .. worst2)
-- a blow and a wound: the counter and the life reach the client; the hero's own life is exact
local z = list[10]
local a0 = z.m:GetAttribute("Atk") or 0
z.ak = (z.ak or 0) + 1; z.as = true; N.touch(z)
z.hp = 37.4; assert(N.hp(z) == true, "hp taken")
local h = list[1]
h.hp = 61.7; assert(N.hp(h))
for _ = 1, 12 do tick() end
assert((z.m:GetAttribute("Atk") or 0) == a0 + 1, "blow counted once: " .. tostring(z.m:GetAttribute("Atk")))
assert(z.m:GetAttribute("AtkS") == true, "AtkS")
local hpv = z.m:GetAttribute("HP")
assert(hpv <= 37.4 and hpv >= 36, "life " .. tostring(hpv))
assert(h.m:GetAttribute("HP") == 61, "own hero's exact life " .. tostring(h.m:GetAttribute("HP")))
-- a death: the caller writes the 0 itself
z.hp = 0; assert(N.hp(z) == false, "death goes to the attribute")
-- a teleport is taken at once
local t = list[20]
t.x, t.z = t.x + 400, t.z - 300; N.moved(t)
for _ = 1, 3 do tick() end
local p = t.m:GetPivot().Position
assert(math.abs(p.X - t.x) < 0.2 and math.abs(p.Z - t.z) < 0.2, "teleport")
-- arrows ride the packets
local got = 0
NXF:FindFirstChild("FxLocal").Event:Connect(function(k) if k == "arrow" then got = got + 1 end end)
assert(N.arrow(Vector3.new(0, 50, 0), Vector3.new(30, 42, 10), "cat"))
tick()
assert(got == 1, "arrow heard " .. got)
-- lossy link: 30 % of the packets lost, units still end on their spots
DROP = 0.3
for _, u in ipairs(list) do u.moving = true; u.vx = -5; u.vz = 4 end
for _ = 1, 30 do tick() end
for _, u in ipairs(list) do u.moving = false end
for _ = 1, 45 do tick() end
DROP = nil
local worst3 = 0
for _, u in ipairs(list) do
	local q = u.m:GetPivot().Position
	worst3 = math.max(worst3, math.sqrt((q.X - u.x) ^ 2 + (q.Z - u.z) ^ 2))
end
assert(worst3 < 0.2, "after loss, off by " .. worst3)
-- the switch: old path, every box and attribute put right by the server itself
workspace:SetAttribute("NetSnap", false)
z = list[11]; z.hp = 50
for _, u in ipairs(list) do u.moving = true end
placed = 0
for _ = 1, 3 do tick() end
assert(not N.on and placed >= 300, "old path places " .. placed)
assert(N.hp(z) == false, "old path: hp by attribute")
workspace:SetAttribute("NetSnap", nil)
tick()
assert(N.on, "on again")
assert(#WARNS == 1, "warnings: " .. table.concat(WARNS, " | "))
assert(not C.dead, "client alive")
return string.format("near lag %.2f, far lag %.2f, kbps %.1f, lost %d", worst, worstFar, N.kbps or 0, C.lost)
