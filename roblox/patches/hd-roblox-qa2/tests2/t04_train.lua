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
-- t04: training rules: one King, guards need him (2 at most), the cannon needs Masonry; a summoned King brings his 2 guards
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	rich()
	local c = N.castle()
	table.clear(c.queue)
	N.cmd("train", c.id, "king")
	say("t04a", #c.queue == 0, "a second King is refused while the King lives (castle queue " .. #c.queue .. ")")
	N.cmd("train", c.id, "guard")
	say("t04b", #c.queue == 0, "a third guard is refused (2 guards serve him)")
	local K = king()
	for _, g in ipairs(list("guard")) do N.kill(g) end
	if K then N.kill(K) end
	N.cmd("train", c.id, "guard")
	say("t04c", #c.queue == 0, "no guard without a King")
	N.cmd("train", c.id, "king")
	say("t04d", c.queue[1] == "king", "the King can be summoned (queue: " .. table.concat(c.queue, ",") .. ")")
	c.qt = 999 -- finish the summon at the next tick
	task.wait(1)
	say("t04e", king() ~= nil and #list("guard") == 2, ("the King rides out with %d guards"):format(#list("guard")))
	local bx, bz, by = spot("barracks")
	if bx then
		local b = N.addStruct("barracks", bx, bz, by, true, 0)
		N.done().masonry = nil
		N.cmd("train", b.id, "cannon")
		say("t04f", #b.queue == 0, "the cannon needs Masonry (queue " .. #b.queue .. ")")
	end
end)
