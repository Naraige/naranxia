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
	{ -86, -40, -74, 40 }, { 74, -40, 86, 40 }, -- the halls behind the walls
	{ -124, -40, -86, -5 }, { -124, 5, -86, 40 }, -- the Armoury and the Wardrobe
	{ 86, -40, 124, -5 }, { 86, 5, 124, 40 }, -- the Skill wheel and the Pass
}
-- the camera's boxes (a little wider than the floor; the first that holds the head is used), and how high it may rise
M.CAM = {
	{ -46, -34, 46, 34 },
	{ -126, -42, -73, 42 }, { 73, -42, 126, 42 },
	{ -80, -8, -44, 8 }, { 44, -8, 80, 8 },
}
M.CAM_Y = 27

-- the nearest point of the walk to x, z (itself when it is on it)
function M.clamp(x, z)
	local bx, bz, bd = x, z, math.huge
	for _, r in ipairs(M.RECTS) do
		local cx, cz = math.clamp(x, r[1], r[3]), math.clamp(z, r[2], r[4])
		local d = (cx - x) * (cx - x) + (cz - z) * (cz - z)
		if d == 0 then return x, z end
		if d < bd then bd, bx, bz = d, cx, cz end
	end
	return bx, bz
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
