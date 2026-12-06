-- the full scene of the brief: 400 dead, 200 heroes, 100 men of the kingdom, 200 players round one castle: bytes a client a second
local SRC = ...
local PLAYERS = game:GetService("Players")
local plist = {}
for i = 1, 200 do
	local p = inst("Player", "P" .. i)
	p.UserId = 1000 + i
	p:SetAttribute("HeroId", i)
	local f = inst("Part", "Focus")
	f.Position = Vector3.new(0, 0, 0)
	f.Parent = workspace
	p.ReplicationFocus = f
	plist[i] = p
end
function PLAYERS:GetPlayers() return plist end
function PLAYERS:GetPlayerByUserId(id) return plist[id - 1000] end
local N = assert(loadfile(SRC .. "NaranxiaNet.module.lua"))()
local units = {}
N.init({ Fx = FXR, U = {}, units = function() return units end, place0 = function() end, flush0 = function() end,
	castle = function() return nil end, phase = function() return "wave" end, started = function() return true end })
NXF:FindFirstChild("NetR").OnServerEvent:Fire(plist[1], "ok", 1)
math.randomseed(7)
local list = {}
local function add(team, r0, r1, owner, mv, spd)
	local a, r = math.random() * 6.283, r0 + math.random() * (r1 - r0)
	local id = #list + 1
	local u = { id = id, x = math.cos(a) * r, z = math.sin(a) * r, y = 40, face = 0, hp = 100, max = 100, team = team, owner = owner, mvp = mv, spd = spd, a = a }
	u.m = unitModel(id, team, u.x, u.y, u.z)
	N.new(u)
	u.m.Parent = UNITS
	units[id] = u
	list[id] = u
	return u
end
for i = 1, 200 do local h = add("player", 30, 130, 1000 + i, 0.7, 9); h.plr = plist[i] end
for _ = 1, 400 do add("zombie", 60, 320, nil, 0.7, 6) end
for _ = 1, 100 do add("player", 20, 110, nil, 0.4, 7) end
local function run(secs)
	local ure = NXF:FindFirstChild("Net")
	local s0 = ure.sent
	local sum, n = 0, 0
	for t = 1, secs * 10 do
		for _, u in ipairs(list) do
			if t % 20 == 1 then u.moving = math.random() < u.mvp; u.dir = math.random() * 6.283 end
			if u.moving then
				u.x = u.x + math.cos(u.dir) * u.spd * 0.1; u.z = u.z + math.sin(u.dir) * u.spd * 0.1; u.face = u.dir
				if u.aW ~= true then u.aW = true; N.touch(u) end
				N.moved(u)
			elseif u.aW == true then u.aW = false; N.touch(u) end
			-- blows and wounds: one in ten units a tick
			if math.random() < 0.1 then u.ak = (u.ak or 0) + 1; N.touch(u) end
			if math.random() < 0.12 then u.hp = math.max(5, u.hp - 3); N.hp(u) end
			if u.plr and t % 5 == 0 then u.plr.ReplicationFocus.Position = Vector3.new(u.x, 0, u.z) end
		end
		if t % 3 == 0 then for _ = 1, 30 do N.arrow(Vector3.new(0, 60, 0), Vector3.new(math.random(-90, 90), 42, math.random(-90, 90))) end end
		CLOCK = CLOCK + 0.1
		N.tick(true)
		if t % 10 == 0 and t > 30 then sum = sum + (N.kbps or 0); n = n + 1 end
	end
	return sum / math.max(1, n), (ure.sent - s0) / secs / 200
end
workspace:SetAttribute("NetKbps", 99999)
local k0, p0 = run(12)
workspace:SetAttribute("NetKbps", nil)
local k1, p1 = run(20)
assert(#WARNS == 0, table.concat(WARNS, " | "))
assert(N.on, "still on")
return string.format("no budget: %.0f kbps and %.0f packets a client a second; budget 96: %.0f kbps, %.0f packets (k = %d)", k0, p0, k1, p1, N.k)
