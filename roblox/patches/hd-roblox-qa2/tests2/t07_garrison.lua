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
-- t07: archers garrison a tower (op onb), stand on its top and shoot far; a wall holds one; a move order brings them down
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	local x, z, y = spot("tower", 80)
	if not x then say("t07", false, "no free spot") return end
	local T = N.addStruct("tower", x, z, y, true, 0)
	local A = {}
	for i = 1, 3 do A[i] = N.spawn("archer", x + T.half + 10 + i * 3, z, "player") end
	local ids = {} for _, u in ipairs(A) do ids[#ids + 1] = u.id end
	N.cmd("onb", ids, T.id, x, z)
	task.wait(8)
	local up = 0 for _, u in ipairs(A) do if u.gar == T.id and u.y > y + 30 then up += 1 end end
	say("t07a", up == 3, ("3 archers on the tower top (%d/3)"):format(up))
	local zb = N.spawn("zombie", x + 90, z, "zombie")
	local h0 = zb.hp
	task.wait(4)
	say("t07b", zb.hp < h0, ("they shoot a dead 90 studs out (hp %d -> %d)"):format(h0, math.max(0, zb.hp)))
	N.cmd("move", ids, x + T.half + 20, z + T.half + 20)
	task.wait(0.5)
	local down = 0 for _, u in ipairs(A) do if not u.gar then down += 1 end end
	say("t07c", down == 3, "a move order brings them down")
	local wx, wz, wy = spot("wall", 60)
	if wx then
		local W = N.addStruct("wall", wx, wz, wy, true, 0)
		N.cmd("onb", { A[1].id, A[2].id }, W.id, wx, wz)
		task.wait(8)
		local n = 0 for _, u in ipairs(A) do if u.gar == W.id then n += 1 end end
		say("t07d", n == 1, ("a wall piece holds one archer (%d)"):format(n))
	end
end)
