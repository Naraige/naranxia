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
-- t06: a farm yields only while its peasant works it; right-click (op onb) puts one peasant on it
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	local x, z, y = spot("farm")
	if not x then say("t06", false, "no free spot") return end
	local f = N.addStruct("farm", x, z, y, true, 0)
	local P = list("peasant")
	if #P == 0 then P = { N.spawn("peasant", x, z + 20, "player") } end
	N.cmd("onb", { P[1].id }, f.id, x, z)
	say("t06a", P[1].job == "f" and f.wkr == P[1].id, "the peasant now works the farm (job " .. tostring(P[1].job) .. ")")
	local season = State:GetAttribute("Season")
	task.wait(16)
	say("t06b", f.fon and os.clock() - f.fon < 1, "the farmer is on the field")
	local r = N.res()
	N.kill(P[1])
	local f0 = r.f
	task.wait(13)
	local houses = 0 for _, s in pairs(N.structs()) do if s.t == "house" and s.built >= 1 then houses += 1 end end
	say("t06c", r.f - f0 < 1 + houses * 0.25, ("without a farmer the farm yields nothing (+%.1f food in 13 s, season %s)"):format(r.f - f0, tostring(season)))
end)
