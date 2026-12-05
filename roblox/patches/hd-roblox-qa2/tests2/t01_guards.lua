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
-- t01: the royal guards keep their posts beside the King while he walks, runs (charge x2.2) and stands; orders do not take them away
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT: apply hd-roblox-qa2/009, Play, command bar on Server") return end
	N.cmd("play")
	local K = king()
	if not K then say("t01", false, "no King") return end
	local G = list("guard")
	while #G < 2 do N.spawn("guard", K.x + 6, K.z + 3, "player") G = list("guard") end
	task.wait(1)
	local function post(j) local fx, fz = -math.sin(K.face), -math.cos(K.face) local s = (j % 2 == 1) and 1 or -1 return K.x + fz * s * 6.2 - fx * 4, K.z - fx * s * 6.2 - fz * 4 end
	drive(1, 0, 4)
	local far = math.max(d2(G[1], K.x, K.z), d2(G[2], K.x, K.z))
	say("t01a", far < 14, ("guards within 14 studs of the walking King (worst %.1f, rgj %s/%s)"):format(far, tostring(G[1].rgj), tostring(G[2].rgj)))
	task.wait(2.5)
	local p1x, p1z = post(0) local p2x, p2z = post(1)
	local e = math.max(d2(G[1], p1x, p1z), d2(G[2], p2x, p2z))
	say("t01b", e < 2.5, ("guards at their posts after the King stops (worst %.1f studs from post)"):format(e))
	K.chargeT = os.clock() + 4
	drive(0, 1, 3.5)
	far = math.max(d2(G[1], K.x, K.z), d2(G[2], K.x, K.z))
	say("t01c", far < 18, ("guards keep up with the charging King x2.2 (worst %.1f)"):format(far))
	N.cmd("move", { G[1].id, G[2].id }, K.x + 120, K.z)
	task.wait(2)
	far = math.max(d2(G[1], K.x, K.z), d2(G[2], K.x, K.z))
	say("t01d", far < 14, ("a move order does not take the guards from the King (worst %.1f)"):format(far))
	N.cmd("army", "recall")
	task.wait(2)
	far = math.max(d2(G[1], K.x, K.z), d2(G[2], K.x, K.z))
	say("t01e", far < 14, ("Recall leaves the guards with the King (worst %.1f)"):format(far))
end)
