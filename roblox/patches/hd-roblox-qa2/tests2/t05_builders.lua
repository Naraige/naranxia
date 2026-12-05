-- Shared start of every tests2 script (already pasted at the top of each file). Run in Studio: Play, then the command bar on "Server".
-- Needs hd-roblox-qa2 patch 009 (the Studio-only _G.NXT hook). Each test prints "[NXT] tNN PASS|FAIL what".
local N = _G.NXT
local State = game.ReplicatedStorage.Naranxia.State
local function say(t, ok, s) print(("[NXT] %s %s %s"):format(t, ok and "PASS" or "FAIL", s)) end
local function king() for _, u in pairs(N.units()) do if u.t == "king" and u.team == "player" then return u end end end
local function list(t) local o = {} for _, u in pairs(N.units()) do if u.t == t and u.team == "player" then o[#o + 1] = u end end table.sort(o, function(a, b) return a.id < b.id end) return o end
local function d2(a, x, z) return math.sqrt((a.x - x) ^ 2 + (a.z - z) ^ 2) end
local function rich() local r = N.res() r.g += 3000 r.w += 3000 r.s += 3000 r.f += 3000 end
-- a free spot for a building of type t round the castle (canPlace), and the ground height there
local function spot(t, r0)
	local c = N.castle()
	for r = r0 or 60, 400, 8 do for a = 0, 15 do
		local x, z = math.floor((c.x + math.cos(a * 0.3927) * r) / 4 + 0.5) * 4, math.floor((c.z + math.sin(a * 0.3927) * r) / 4 + 0.5) * 4
		local ok, y = N.canPlace(t, x, z)
		if ok then return x, z, y end
	end end
end
-- walk the King with the King's own command (kdrive) for sec seconds in direction (vx, vz)
local function drive(vx, vz, sec) local t0 = os.clock() while os.clock() - t0 < sec do N.cmd("kdrive", vx, vz, false) task.wait(0.1) end N.cmd("kdrive", 0, 0, false) end
-- t05: a site is raised only by peasants: one is called within 3 s, the house rises while he works there
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	rich()
	if #list("peasant") == 0 then local c = N.castle() N.spawn("peasant", c.x, c.z + c.half + 10, "player") end
	local x, z = spot("house")
	if not x then say("t05", false, "no free spot") return end
	N.cmd("build", "house", x, z, 0)
	local s
	for _, q in pairs(N.structs()) do if q.t == "house" and q.x == x and q.z == z then s = q end end
	if not s then say("t05", false, "the house was not placed") return end
	task.wait(4)
	local b
	for _, u in ipairs(list("peasant")) do if u.job == "r" and u.rb == s.id then b = u end end
	say("t05a", b ~= nil, "a peasant is called to the site (job r)")
	local p0 = s.built
	task.wait(12)
	say("t05b", s.built > p0, ("the site rises while he works (%.2f -> %.2f)"):format(p0, s.built))
	if b then
		N.kill(b)
		for _, u in ipairs(list("peasant")) do if u.job == "r" then u.job = "w"; u.rb = nil end end
		s.at = 99
		local p1 = s.built
		task.wait(2)
		say("t05c", math.abs(s.built - p1) < 0.01, "with nobody on it the site does not rise")
	end
end)
