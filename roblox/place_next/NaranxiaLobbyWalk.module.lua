--!nocheck
-- NaranxiaLobbyWalk: where a hero may walk in the lobby, and the boxes the lobby's camera stays in. Lobby space (studs from the lobby's
-- centre, NaranxiaLobby's own space): the yard, the two passages through the gates in the west and east walls, the hall behind each
-- wall and its two rooms (ROOMS, the King: "fais une salle supplementaire pour chaque PNJ avec des previews"):
--   west: the Armoury (north, every class on its plinth) and the Wardrobe (south, the helmets and capes worn);
--   east: the Skill wheel (north, a class's wheel laid out in stone) and the Pass (south, the thirty tiers and what each gives).
-- Read by NaranxiaBastion (the server's check of a hero's walk), NaranxiaKing (the walk on the player's machine and its camera) and
-- NaranxiaLobby (it builds the rooms where these boxes are). Pure data and pure functions.
local M = {}

-- { x0, z0, x1, z1 }
M.RECTS = {
	{ -45, -33, 45, 33 }, -- the yard
	{ -78, -7, -45, 7 }, { 45, -7, 78, 7 }, -- the passages through the west and east gates
	{ -85, -40, -74, 40 }, { 74, -40, 85, 40 }, -- the halls behind the walls
	-- ROOMDOORS: each room behind its own wall (x 86 to 88), entered by its door (8 studs wide, the walk 6 of them)
	{ -124, -40, -89, -5 }, { -124, 5, -89, 40 }, -- the Armoury and the Wardrobe
	{ 89, -40, 124, -5 }, { 89, 5, 124, 40 }, -- the Skill wheel and the Pass
	{ -90, -25.5, -84, -19.5 }, { -90, 19.5, -84, 25.5 }, { 84, -25.5, 90, -19.5 }, { 84, 19.5, 90, 25.5 }, -- their doors
	{ -6, -52, 6, -33 }, { -36, -102, 36, -52 }, -- the throne room's door and the throne room (the title's hall: its steps begin at z -103)
}
-- the camera's boxes (a little wider than the floor; the first that holds the head is used), and how high it may rise
M.CAM = {
	{ -46, -34, 46, 34 },
	{ -126, -42, -73, 42 }, { 73, -42, 126, 42 },
	{ -80, -8, -44, 8 }, { 44, -8, 80, 8 },
	{ -8, -52, 8, -32 }, { -42, -131, 42, -48 }, -- the throne room's door and the throne room
}
M.CAM_Y = 27

-- SOLIDYARD: what a hero cannot walk through (NaranxiaLobby sets M.OBST on the server; a client reads the lobby model's attribute)
M.OBST = nil
local function obstacles()
	if M.OBST then return M.OBST end
	local L = workspace:FindFirstChild("NaranxiaLobby")
	local raw = L and L:GetAttribute("Obstacles")
	if type(raw) == "string" then
		local ok, v = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
		if ok and type(v) == "table" then M.OBST = v end
	end
	return M.OBST
end
local function inRects(x, z)
	local bx, bz, bd = x, z, math.huge
	for _, r in ipairs(M.RECTS) do
		local cx, cz = math.clamp(x, r[1], r[3]), math.clamp(z, r[2], r[4])
		local d = (cx - x) * (cx - x) + (cz - z) * (cz - z)
		if d == 0 then return x, z end
		if d < bd then bd, bx, bz = d, cx, cz end
	end
	return bx, bz
end
-- the nearest point of the walk to x, z (itself when it is on it), out of the things that stand in the way
function M.clamp(x, z)
	x, z = inRects(x, z)
	local O = obstacles()
	if not O then return x, z end
	local moved = false
	for _, o in ipairs(O) do
		if #o == 3 then
			local dx, dz = x - o[1], z - o[2]
			local d2 = dx * dx + dz * dz
			if d2 < o[3] * o[3] then
				local d = math.sqrt(d2)
				if d < 1e-3 then dx, dz, d = 0, 1, 1 end
				x, z = o[1] + dx / d * o[3], o[2] + dz / d * o[3]
				moved = true
			end
		elseif x > o[1] and x < o[3] and z > o[2] and z < o[4] then
			-- out by the nearest side of the box
			local l, r, b, t = x - o[1], o[3] - x, z - o[2], o[4] - z
			local m = math.min(l, r, b, t)
			if m == l then x = o[1] elseif m == r then x = o[3] elseif m == b then z = o[2] else z = o[4] end
			moved = true
		end
	end
	if moved then x, z = inRects(x, z) end
	return x, z
end
-- the camera's box for a head at x, z: x0, z0, x1, z1 (the yard's when none holds it)
function M.camBox(x, z)
	for _, b in ipairs(M.CAM) do
		if x >= b[1] and x <= b[3] and z >= b[2] and z <= b[4] then return b[1], b[2], b[3], b[4] end
	end
	local b = M.CAM[1]
	return b[1], b[2], b[3], b[4]
end

return M
