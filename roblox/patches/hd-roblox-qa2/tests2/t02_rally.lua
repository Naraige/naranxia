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
-- t02: Follow (the 12 nearest free soldiers within 16 tiles march ahead of the King, formations rows / wedge / ring), Hold, Recall, Banner
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	local K = king()
	if not K then say("t02", false, "no King") return end
	local S = {}
	for i = 1, 6 do S[i] = N.spawn("knight", K.x - 10 + i * 3, K.z + 12, "player") end
	task.wait(0.5)
	N.cmd("army", "follow")
	task.wait(0.6)
	local n = 0 for _, u in ipairs(S) do if u.cap == K then n += 1 end end
	say("t02a", n == 6 and (State:GetAttribute("ArmyLed") or 0) >= 6, ("Follow takes the 6 knights (in squad %d, ArmyLed %s)"):format(n, tostring(State:GetAttribute("ArmyLed"))))
	drive(0, -1, 3)
	task.wait(3)
	local fx, fz = -math.sin(K.face), -math.cos(K.face)
	local ahead, near = 0, 0
	for _, u in ipairs(S) do if (u.x - K.x) * fx + (u.z - K.z) * fz > 3 then ahead += 1 end if d2(u, K.x, K.z) < 26 then near += 1 end end
	say("t02b", ahead == 6 and near == 6, ("the squad marches ahead of the King (ahead %d/6, within 26 studs %d/6)"):format(ahead, near))
	N.cmd("army", "follow") task.wait(0.2)
	local k1 = K.kfm
	N.cmd("army", "follow") task.wait(0.2)
	say("t02c", k1 == 1 and K.kfm == 2, ("Follow again: wedge then ring (kfm %s, %s)"):format(tostring(k1), tostring(K.kfm)))
	N.cmd("army", "follow") -- back to rows
	N.cmd("army", "hold")
	task.wait(0.6)
	local held = 0 for _, u in ipairs(S) do if u.hold and not u.cap then held += 1 end end
	local px = {} for i, u in ipairs(S) do px[i] = { u.x, u.z } end
	drive(1, 0, 3)
	local moved = 0 for i, u in ipairs(S) do moved = math.max(moved, d2(u, px[i][1], px[i][2])) end
	say("t02d", held == 6 and moved < 1.5 and (State:GetAttribute("ArmyLed") or 0) == 0, ("Hold: they stand (held %d/6, moved %.1f, ArmyLed %s)"):format(held, moved, tostring(State:GetAttribute("ArmyLed"))))
	N.cmd("army", "recall")
	task.wait(0.3)
	local c = N.castle()
	local home = 0 for _, u in ipairs(S) do if u.order and math.abs(u.order[1] - c.x) < 40 and u.order[2] > c.z then home += 1 end end
	say("t02e", home == 6, ("Recall sends them to the castle door (%d/6)"):format(home))
	local now = workspace:GetServerTimeNow()
	N.cmd("army", "banner")
	task.wait(0.2)
	say("t02f", (State:GetAttribute("KBT") or 0) > now, "Banner planted (KBT set; the client draws its ring without an error)")
end)
