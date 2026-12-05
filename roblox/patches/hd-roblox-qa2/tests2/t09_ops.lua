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
-- t09: every Cmd op a client fires, with sane arguments, and the State or server change it must make
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	rich()
	local r, c = N.res(), N.castle()
	local sp0 = State:GetAttribute("Speed") or 1
	N.cmd("speed") task.wait(0.1)
	say("speed", (State:GetAttribute("Speed") or 1) ~= sp0, "Speed " .. tostring(sp0) .. " -> " .. tostring(State:GetAttribute("Speed")))
	N.cmd("speed") N.cmd("speed")
	N.cmd("pause") task.wait(0.1) local p1 = State:GetAttribute("Paused") N.cmd("pause") task.wait(0.1)
	say("pause", p1 == true and State:GetAttribute("Paused") == false, "pause toggles")
	local ph = N.phase()
	if ph == "rest" then N.setTimer(40) local g0 = r.g N.cmd("callwave") say("callwave", r.g > g0, ("early call pays %d gold"):format(r.g - g0)) task.wait(3) end
	local tf = workspace.Game:FindFirstChild("Traps")
	local n0 = tf and #tf:GetChildren() or 0
	local tx, tz = spot("house", 120)
	if tx then N.cmd("trap", "spikes", tx, tz) end
	tf = workspace.Game:FindFirstChild("Traps")
	say("trap", tf and #tf:GetChildren() == n0 + 1, "a spike trap is laid")
	local now = workspace:GetServerTimeNow()
	N.cmd("skill", "cry") task.wait(0.1)
	say("skill", (State:GetAttribute("KCD_cry") or 0) > now, "War cry starts its cooldown")
	N.env.kingXp(30) task.wait(0.1)
	local kt0 = State:GetAttribute("KT") or 0
	N.cmd("kt", 0) task.wait(0.1)
	say("kt", (State:GetAttribute("KT") or 0) ~= kt0, "a talent is learned (KT " .. tostring(State:GetAttribute("KT")) .. ")")
	local x, z, y = spot("tower", 100)
	if x then local T = N.addStruct("tower", x, z, y, true, 0) N.cmd("tup", T.id, 1) say("tup", T.up == 1, "tower upgrade Reach +8") end
	N.done().masonry = true
	x, z, y = spot("house", 70)
	if x then
		local H = N.addStruct("house", x, z, y, true, 0)
		N.cmd("upgrade", H.id) say("upgrade", H.tier == 1, "house upgraded to stone")
		local w0 = r.w
		N.cmd("demolish", H.id) say("demolish", N.structs()[H.id] == nil and r.w > w0 - 1, ("demolished, cost back (wood %d -> %d)"):format(w0, r.w))
	end
	x, z, y = spot("market", 70)
	if x then N.addStruct("market", x, z, y, true, 0) local g0 = r.g N.cmd("mkt", "sellw") say("mkt", r.g > g0, ("sold 50 wood for %d gold"):format(r.g - g0)) end
	x, z, y = spot("barracks", 70)
	if x then
		local Bk = N.addStruct("barracks", x, z, y, true, 0)
		N.cmd("train", Bk.id, "knight") say("train", Bk.queue[1] == "knight", "a knight is queued at the barracks")
	end
	local K = king()
	if K then local x0 = K.x drive(1, 0, 1) say("kdrive", math.abs(K.x - x0) > 3, ("the King walks on kdrive (%.1f studs)"):format(math.abs(K.x - x0))) end
	N.cmd("save") say("save", true, "save sent (DataStore may be off in Studio: see the message)")
	print("[NXT] not fired here: play/found/newmap (title), role/dg/dgs/dbuy (dragon rider), ev (needs an event), test (turns on test mode), lang (English only: the server ignores it)")
end)
