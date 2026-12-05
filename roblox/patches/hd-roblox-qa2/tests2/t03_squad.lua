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
-- t03: a captain's squad (op squad): 4 knights follow 3.4 tiles behind him; ungroup frees them
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	local c = N.castle()
	local C = N.spawn("captain", c.x + 30, c.z + c.half + 20, "player")
	local S = {}
	for i = 1, 4 do S[i] = N.spawn("knight", C.x - 8 + i * 3, C.z + 6, "player") end
	local ids = { C.id } for _, u in ipairs(S) do ids[#ids + 1] = u.id end
	N.cmd("squad", ids, true)
	say("t03a", C.sq and #C.sq == 4, ("Group: %s soldiers in the captain's squad"):format(C.sq and #C.sq or 0))
	N.cmd("move", { C.id }, C.x + 50, C.z)
	task.wait(8)
	local far = 0 for _, u in ipairs(S) do far = math.max(far, d2(u, C.x, C.z)) end
	say("t03b", far < 14, ("the squad follows its captain (worst %.1f studs)"):format(far))
	N.cmd("squad", { C.id }, false)
	local free = 0 for _, u in ipairs(S) do if not u.cap then free += 1 end end
	say("t03c", free == 4 and not C.sq, "Ungroup frees them")
end)
