-- RPCastle: the rooms of the RP castle that stand in lot 1 (grand hall, throne room), built from RPRooms like the doc's renders
-- (roblox/tools/RPScenes.lua S.hall, S.throne) without the painted people: the players fill the rooms. Each room is closed on all four
-- sides (the renders leave the front open for the camera) and its doors are linked. The server only needs ROOMS (safety floors, spawn);
-- the clients build the rooms with their pixel textures (EditableImages live on the client).
local C = {}
local P, B = 0.16, 16
C.P, C.B = P, B
local function hx(h) return Color3.fromHex(h) end
C.ROOMS = {
	hall = { name = "Grand Hall", base = CFrame.new(0, 60, 0), w = 14, d = 10, h = 6 },
	throne = { name = "Throne Room", base = CFrame.new(120, 60, 0), w = 14, d = 11, h = 6 },
}
local function at(room, x, y, z) return C.ROOMS[room].base * CFrame.new(x * P, y * P, z * P) end
C.at = at
local function W(room) return C.ROOMS[room].w * B end
local function D(room) return C.ROOMS[room].d * B end
-- where players appear: the grand hall, near its gate, facing the throne room door
function C.spawnCF() return at("hall", W("hall") / 2, 6, 30) * CFrame.Angles(0, math.pi, 0) end
-- doors: where the prompt stands, where it leads, and where you arrive (facing into the room)
C.DOORS = {
	{ id = "toThrone", room = "hall", at = function() return at("hall", W("hall") / 2, 20, D("hall") - 6) end, label = "Throne Room",
		to = function() return at("throne", W("throne") / 2, 6, 26) * CFrame.Angles(0, math.pi, 0) end },
	{ id = "toHall", room = "throne", at = function() return at("throne", W("throne") / 2, 20, 6) end, label = "Grand Hall",
		to = function() return at("hall", W("hall") / 2, 6, D("hall") - 30) end },
}

-- a front wall with a door in its middle (the shell has none: the renders look in from there)
local function front(R, F, Wd, H, wall)
	F.b(-B, 0, -B, Wd + 2 * B, H, B, wall)
	R.FUR.door(F.sub(Wd, 0, 0, 2), Wd / 2 - 16, 0)
	F.b(0, 0, 0, Wd, 4, 2, wall == "stonebrick" and "cobble" or wall)
end

local SCENES = {}
SCENES.hall = function(root, base, R)
	local FU = R.FUR
	local F, Wd, Dd, H = R.shell(root, base, 14, 10, 6, "checker", "stonebrick")
	front(R, F, Wd, H, "stonebrick")
	FU.rug(F, Wd / 2 - 24, 0, 48, Dd - 2, "red", "yellow")
	for _, x in ipairs({ 2 * B, Wd - 2 * B - 20 }) do for _, z in ipairs({ 2 * B, 6 * B }) do FU.pillar(F, x, z, H) FU.torch(F.sub(x + 9, 0, z - 2), 0, 30, 0) end end
	FU.door(F, Wd / 2 - 16, Dd - 2)
	R.banner(F, Wd / 2 - 64, 40, Dd - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.4)
	R.banner(F, Wd / 2 + 36, 40, Dd - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.4)
	FU.window(F, 10, 30, Dd - 1, 20, 34); FU.window(F, Wd - 30, 30, Dd - 1, 20, 34)
	FU.chandelier(F, Wd / 2, H - 26, Dd / 2, 18)
	FU.bench(F.sub(4, 0, 4 * B + 4, 1), 40, "darkoak", true)
	FU.bench(F.sub(Wd - 4, 0, 4 * B + 44, 3), 40, "darkoak", true)
	R.dress(root, base, Wd, Dd, H, "hall", 1)
end
SCENES.throne = function(root, base, R)
	local FU = R.FUR
	local F, Wd, Dd, H = R.shell(root, base, 14, 11, 6, "tile", "stonebrick")
	front(R, F, Wd, H, "stonebrick")
	local cx = Wd / 2
	F.b(cx - 56, 0, Dd - 52, 112, 8, 52, "quartz")
	F.b(cx - 40, 8, Dd - 36, 80, 8, 36, "quartz")
	FU.rug(F, cx - 16, 0, 32, Dd - 52, "red", "yellow")
	F.b(cx - 16, 8, Dd - 52, 32, 0.6, 16, "red")
	local T = F.sub(cx - 10, 16, Dd - 22)
	T.b(0, 0, 0, 20, 6, 16, "gold"); T.b(1, 6, 1, 18, 1, 14, "red")
	T.b(-3, 0, 0, 3, 14, 16, "gold"); T.b(20, 0, 0, 3, 14, 16, "gold")
	T.b(0, 6, 14, 20, 34, 3, "gold"); T.b(3, 9, 13, 14, 26, 1, "red")
	T.b(2, 40, 14, 4, 4, 3, "gold"); T.b(14, 40, 14, 4, 4, 3, "gold"); T.b(8, 42, 14, 4, 6, 3, "gold")
	-- the throne can be sat on (the capture itself comes with lot 5)
	local seat = Instance.new("Seat")
	seat.Name = "ThroneSeat"; seat.Anchored = true; seat.Transparency = 1; seat.CanCollide = false
	seat.Size = Vector3.new(16 * P, 1 * P, 12 * P)
	seat.CFrame = T.at(10, 7, 7)
	seat.Parent = root
	local rz, rr = Dd - 82, 22
	for a = 0, 31 do
		local t = a / 32 * math.pi * 2
		F.b(cx + math.cos(t) * rr - 2, 0, rz + math.sin(t) * rr - 2, 4, 0.8, 4, "gold")
	end
	for _, x in ipairs({ 2 * B, Wd - 2 * B - 20 }) do for _, z in ipairs({ 2 * B, 6 * B }) do FU.pillar(F, x, z, H) end end
	R.banner(F, cx - 70, 16, Dd - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.7)
	R.banner(F, cx + 36, 16, Dd - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.7)
	FU.torch(F.sub(cx - 52, 0, Dd - 3), 0, 34, 0); FU.torch(F.sub(cx + 50, 0, Dd - 3), 0, 34, 0)
	FU.chandelier(F, cx, H - 26, Dd / 2, 18)
	R.dress(root, base, Wd, Dd, H, "throne", 2)
end

-- walls, floor and furniture stop the players; light, flames, banners and small things do not
local SOFT = { Flame = true, fire = true, WindowGlow = true }
local function collide(root)
	for _, p in ipairs(root:GetDescendants()) do
		if p:IsA("BasePart") and not p:IsA("Seat") then
			local s = p.Size
			local small = math.max(s.X, s.Y, s.Z) < 0.7
			local thin = s.Y < 0.12 -- rugs: walk over them
			local deco = p.Parent and (p.Parent:IsA("Model") and p.Parent ~= root)
			p.CanCollide = not (SOFT[p.Name] or p.Transparency >= 1 or small or thin or deco)
			p.CanQuery = p.CanCollide
			p.CastShadow = not small
		end
	end
end

function C.build(parent)
	local RP = script.Parent
	local R = require(RP:WaitForChild("RPRooms"))
	R.W3 = require(RP:WaitForChild("RPWeapons"))
	local out = {}
	for key, room in pairs(C.ROOMS) do
		local mdl = Instance.new("Model")
		mdl.Name = room.name
		SCENES[key](mdl, room.base, R)
		collide(mdl)
		mdl.Parent = parent
		out[key] = mdl
		task.wait()
	end
	return out
end
return C
