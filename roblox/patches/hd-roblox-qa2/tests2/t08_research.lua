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
-- t08: research rules (exclusive pairs, one at a time, an academy) and fire arrows
task.spawn(function()
	if not N then warn("[NXT] no _G.NXT") return end
	N.cmd("play")
	rich()
	local x, z, y = spot("academy")
	if x then N.addStruct("academy", x, z, y, true, 0) end
	local D = N.done()
	D.harvest = true
	N.cmd("research", "tools")
	task.wait(0.4)
	say("t08a", (State:GetAttribute("Researching") or "") == "", "Tools is closed once Harvest is chosen")
	N.cmd("research", "iron")
	task.wait(0.4)
	say("t08b", State:GetAttribute("Researching") == "iron", "Iron weapons starts (Researching " .. tostring(State:GetAttribute("Researching")) .. ")")
	N.cmd("research", "plate")
	task.wait(0.4)
	say("t08c", State:GetAttribute("Researching") == "iron", "one research at a time")
	D.fire = true
	local c = N.castle()
	local a = N.spawn("archer", c.x + 40, c.z + c.half + 30, "player")
	local zb = N.spawn("zombie", a.x + 10, a.z, "zombie")
	task.wait(3)
	say("t08d", zb.burnT ~= nil or not N.units()[zb.id], "an archer's arrow sets the dead alight (burnT " .. tostring(zb.burnT) .. ")")
	D.fire = nil
end)
