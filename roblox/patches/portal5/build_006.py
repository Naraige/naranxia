#!/usr/bin/env python3
# Patch 006 (the King: "respecte le style du jeu et des characters dans le lobby"): the lobby wears the game's own blocks and people.
#  - its walls, towers, gate and keep are the game's fortification models (NaranxiaVoxel), its blocks carry the game's block kinds (K)
#    so NaranxiaBlockTex draws the game's pixel textures on them, its people are the game's units (spawned by NaranxiaBastion).
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
PN = HERE + '/../../place_next/'
FILES = {"NaranxiaLobby": "NaranxiaLobby.module.lua", "NaranxiaBlockTex": "NaranxiaBlockTex.client.lua", "NaranxiaBastion": "NaranxiaBastion.module.lua"}
P = []

# ---------------------------------------------------------------- NaranxiaLobby
L = []
L.append({"old": '''local SOLID = { solid = true }
local NEON = { neon = true }
''', "new": '''local SOLID = { solid = true }
local NEON = { neon = true }
-- GAMESTYLE (the King: "respecte le style du jeu et des characters dans le lobby"). Three things make the yard the game's own:
--  1. its walls, corner towers, gate and keep are the game's fortification models (NaranxiaVoxel: wall, tower1, gate2, keep);
--  2. its blocks carry the game's block kinds (attribute K, as the buildings' blocks do), so NaranxiaBlockTex draws the game's
--     pixel textures on them: stone bricks, flagstones, planks, thatch, wool, metal, grass, leaves;
--  3. its people are the game's units (M.NPCS: NaranxiaBastion spawns them as it spawns a hero's body), not figures of blocks.
-- The block kind of each colour of the yard (NaranxiaBlockTex layersFor): 64 stone bricks, 79 flagstone, 60 planks, 61 upright log,
-- 67 thatch, 69 wool, 74 metal, 21 grass, 30 leaves, 82 water.
local KOF = {
	[STONE] = 64, [STONE2] = 64, [DARK] = 64, [JOINT] = 64, [WOOD] = 60, [DWOOD] = 60, [HAY] = 67,
	[BLUE] = 69, [DBLUE] = 69, [RED] = 69, [WHITE] = 69, [GOLD] = 74, [IRON] = 74, [SILVER] = 74,
	[GRASS] = 21, [GRASS2] = 21, [LEAF] = 30, [LEAF2] = 30, [PINE] = 30, [WATER] = 82,
}
local FLAG = { k = 79, solid = true }
-- who stands where: unit type, x, z (the lobby's own space), facing, height of what he stands on
M.NPCS = {
	{ "king", 0, -37.4, math.pi, 1 }, { "guard", -7.5, -37.5, math.pi, 1 }, { "guard", 7.5, -37.5, math.pi, 1 },
	{ "engineer", -51, -13.5, -math.pi / 2, 0 }, { "scout", -53.6, 19.6, -math.pi / 2, 0 },
	{ "captain", 46.6, -8.4, math.pi / 2, 0 }, { "bannerman", 50, 24.6, math.pi / 2, 0 },
	{ "peasant", -42, 41, 0, 0 }, { "spearman", -11, 41, 0, 0 }, { "spearman", 11, 41, 0, 0 },
}
'''})
L.append({"old": '''	local ORIGIN = CFrame.new(LOBBY.X, LOBBY.Y, LOBBY.Z)
''', "new": '''	local ORIGIN = CFrame.new(LOBBY.X, LOBBY.Y, LOBBY.Z)
	-- GAMESTYLE: the game's block models, when the server has them (they come from the web at its start)
	local VR
	do
		local okv, v = pcall(function() return require(game:GetService("ServerScriptService"):FindFirstChild("NaranxiaVoxel")) end)
		if okv and type(v) == "table" and type(v.has) == "function" then
			local t0 = os.clock()
			while not v.has("wall:1") and os.clock() - t0 < (opt.modelWait or 6) do pause() end
			if v.has("wall:1") and v.has("tower1:1") and v.has("gate2:1") then VR = v end
		end
	end
	L:SetAttribute("GameModels", VR ~= nil)
'''})
L.append({"old": '''			if o.ball then p.Shape = Enum.PartType.Ball end
		end
''', "new": '''			if o.ball then p.Shape = Enum.PartType.Ball end
		end
		-- GAMESTYLE: the game's block kind of this colour (not for lights, glass, or what is too small to show a pixel)
		if not (o and (o.neon or o.mat or o.ball or (o.a and o.a > 0.25))) and math.max(sx, sy, sz) >= 1 then
			local k = (o and o.k) or KOF[col]
			if k then p:SetAttribute("K", k) end
		end
'''})
# one piece of the game's models
L.append({"old": '''	local function light(p, col, range, bri)
''', "new": '''	-- GAMESTYLE: one of the game's block models (one block = 4 studs), its foot at x, z, turned by quarter turns. Nothing of it
	-- stops a ray or a body: the walk is the server's box, the camera's the yard's (attribute Yard).
	local function piece(key, x, z, rot, y0)
		local m = VR and VR.build(key)
		if not m then return nil end
		local n = 0
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CanQuery = false
				p.CanTouch = false
				p.CanCollide = false
				n = n + 1
			end
		end
		m:PivotTo(ORIGIN * CFrame.new(x, y0 or 0, z) * CFrame.Angles(0, (rot or 0) * math.pi / 2, 0))
		m.Parent = cur
		count = count + n
		return m
	end
	local function light(p, col, range, bri)
'''})
# people: the game's units stand there; a mannequin stays a thing of wood
L.append({"old": '''	local function npc(x, z, yaw, o)
		local cf = CFrame.new(x, o.y0 or 0, z) * CFrame.Angles(0, yaw, 0)
''', "new": '''	local function npc(x, z, yaw, o)
		-- GAMESTYLE: the yard's people are the game's units (M.NPCS); only a thing shaped like a man (o.prop: the mannequin) is built
		if not o.prop and not opt.figures then return end
		local cf = CFrame.new(x, o.y0 or 0, z) * CFrame.Angles(0, yaw, 0)
'''})
L.append({"old": "\t\tbp(0, 7, 0, 2, 2, 2, SKIN)\n", "new": "\t\tbp(0, 7, 0, 2, 2, 2, o.prop and WOOD or SKIN)\n"})
L.append({"old": "\t\tnpc(-52, z, -math.pi / 2, { y0 = 1.2, legs = WOOD, shirt = BLUE, arms = WOOD, tabard = GOLD })\n",
          "new": "\t\tnpc(-52, z, -math.pi / 2, { y0 = 1.2, legs = WOOD, shirt = BLUE, arms = WOOD, tabard = GOLD, prop = true })\n"})
# the floor: flagstones out to the game's walls
L.append({"old": '''		g(0, 0, 116, 4, 92, STONE, -4, SOLID)
		-- paving: flags of eight studs, every second row of them a little darker, joints between them
		for i = -5, 5, 2 do g(i * 8, 0, 8, 0.04, 92, STONE2) end
''', "new": '''		g(0, 0, VR and 148 or 116, 4, VR and 124 or 92, STONE, -4, FLAG)
		-- paving: flags of eight studs, every second row of them a little darker, joints between them
		for i = -5, 5, 2 do g(i * 8, 0, 8, 0.04, 92, STONE2, 0, { k = 79 }) end
'''})
L.append({"old": '''	local function walls()
		blk(0, 9, -48, 124, 18, 4, STONE2, SOLID)
''', "new": '''	local function walls()
		if VR then return end -- GAMESTYLE: the game's own walls stand there (chunks Fort..., below)
		blk(0, 9, -48, 124, 18, 4, STONE2, SOLID)
'''})
L.append({"old": '''	chunk("Towers", function()
		for _, c in ipairs({ { -60, -48 }, { 60, -48 }, { -60, 48 }, { 60, 48 } }) do
''', "new": '''	-- GAMESTYLE: the game's fortifications round the yard, their inner faces where the plain walls' were (x = 58, z = 46): pieces of
	-- wall of one cell (16 studs), the camp tower at each corner, the gate on the south side, the keep behind the north wall.
	-- The same side of every piece looks out (a quarter turn from one side of the yard to the next).
	if VR then
		chunk("FortNorth", function() for _, x in ipairs({ -56, -40, -24, -8, 8, 24, 40, 56 }) do piece("wall:1", x, -54, 0) end end)
		chunk("FortWest", function() for _, z in ipairs({ -40, -24, -8, 8, 24, 40 }) do piece("wall:1", -66, z, 1) end end)
		chunk("FortSouth", function()
			for _, x in ipairs({ -56, -40, -24, 24, 40, 56 }) do piece("wall:1", x, 54, 2) end
			piece("gate2:1", 0, 54, 2)
		end)
		chunk("FortEast", function() for _, z in ipairs({ -40, -24, -8, 8, 24, 40 }) do piece("wall:1", 66, z, 3) end end)
		chunk("FortTowersNorth", function() piece("tower1:1", -66, -54, 0) piece("tower1:1", 66, -54, 3) end)
		chunk("FortTowersSouth", function() piece("tower1:1", -66, 54, 1) piece("tower1:1", 66, 54, 2) end)
		if VR.has("keep:1") then chunk("FortKeep", function() piece("keep:1", 0, -80, 2) end) end
	end
	if not VR then chunk("Towers", function()
		for _, c in ipairs({ { -60, -48 }, { 60, -48 }, { -60, 48 }, { 60, 48 } }) do
'''})
L.append({"old": '''			cloth(f, Enum.NormalId.Back, 2, GOLD, WHITE)
		end
	end)
	chunk("Gate", function()
''', "new": '''			cloth(f, Enum.NormalId.Back, 2, GOLD, WHITE)
		end
	end) end
	if not VR then chunk("Gate", function()
'''})
L.append({"old": '''		blk(0, 16, 45.7, 1.4, 3.4, 0.3, GOLD)
	end)
	chunk("Banners", function()
''', "new": '''		blk(0, 16, 45.7, 1.4, 3.4, 0.3, GOLD)
	end) end
	chunk("Banners", function()
'''})
# the land outside: the game's grass, no tree in the walls
L.append({"old": '''		for i, t in ipairs(T) do
			if i % 4 == 0 then oak(t[1], t[2], 30 + rnd() * 6, -0.3) else pine(t[1], t[2], 36 + rnd() * 12, -0.3) end
		end
''', "new": '''		for i, t in ipairs(T) do
			-- GAMESTYLE: the game's walls are thicker than the plain ones were and the keep stands behind the north wall
			local inFort = VR and ((math.abs(t[1]) < 86 and math.abs(t[2]) < 74) or (math.abs(t[1]) < 30 and t[2] < -60 and t[2] > -108))
			if inFort then rnd()
			elseif i % 4 == 0 then oak(t[1], t[2], 30 + rnd() * 6, -0.3) else pine(t[1], t[2], 36 + rnd() * 12, -0.3) end
		end
'''})
P.append({"script": "NaranxiaLobby", "edits": L})

# ---------------------------------------------------------------- NaranxiaBlockTex
T = []
T.append({"old": '''local dirty, lastCenter, lastN, still = true, nil, -1, 0
''', "new": '''local dirty, lastCenter, lastN, still = true, nil, -1, 0
-- GAMESTYLE: the heroes' lobby wears the game's blocks too. Its parts answer no query (nothing there stops a ray), so they are listed
-- once (those that carry a kind K) and taken by distance; the list is made again when the lobby streams back in or grows.
local LBM, LBP
'''})
T.append({"old": '''	local center = cf.Position + lv * d
''', "new": '''	local lb = workspace:FindFirstChild("NaranxiaLobby")
	if lb ~= LBM then LBM = lb; LBP = nil end
	local lc = lb and lb:GetAttribute("Centre")
	local inLobby = lc ~= nil and (cf.Position - lc).Magnitude < 240
	-- in the lobby the ground is its floor, not the island's
	if inLobby and lv.Y < -0.05 then d = math.clamp((cf.Position.Y - lc.Y) / -lv.Y, 10, 90) end
	local center = cf.Position + lv * d
'''})
T.append({"old": '''	table.sort(list, function(a, b) return a[3] < b[3] end)
''', "new": '''	if inLobby then
		if not hooked[lb] then
			hooked[lb] = true
			lb.DescendantAdded:Connect(function() if LBM == lb then LBP = nil end dirty = true end)
		end
		if not LBP then
			LBP = {}
			for _, p in ipairs(lb:GetDescendants()) do
				if p:IsA("BasePart") then
					local k = p:GetAttribute("K")
					if k then KC[p] = k; LBP[#LBP + 1] = p end
				end
			end
		end
		local R2 = (R + 40) * (R + 40)
		for _, p in ipairs(LBP) do
			if p.Parent then
				local dp = p.Position - center
				local ls = layers(KC[p], false) -- no winter in the yard
				if ls and p.Transparency < 0.3 and dp.X * dp.X + dp.Y * dp.Y + dp.Z * dp.Z < R2 + p.Size.Magnitude ^ 2 then
					list[#list + 1] = { p, ls, dp.Magnitude - p.Size.Magnitude / 2 }
				end
			end
		end
	end
	table.sort(list, function(a, b) return a[3] < b[3] end)
'''})
T.append({"old": '''	for i = 1, math.min(#list, MAXP) do
''', "new": '''	for i = 1, math.min(#list, inLobby and 1400 or MAXP) do
'''})
P.append({"script": "NaranxiaBlockTex", "edits": T})

# ---------------------------------------------------------------- NaranxiaBastion: the lobby's people are the game's units
B = []
B.append({"old": '''-- where the n-th hero stands when he comes to the lobby: rows before the portal, on the gate side
''', "new": '''-- GAMESTYLE (the King: "respecte le style du jeu et des characters dans le lobby"): the lobby's people are the game's own units
-- (NaranxiaLobby.NPCS: the King on his throne, his guards, the smith, the gate's spearmen...), spawned as a hero's body is and kept
-- out of the simulation: nothing sees them, nothing moves them. Looked at now and then: one that is gone is put back.
local LFOLK = {}
local function lobbyFolk()
	local tpl = game:GetService("ReplicatedStorage"):FindFirstChild("Naranxia")
	tpl = tpl and tpl:FindFirstChild("UnitTpl")
	if not tpl then return end -- the units' own looks are not there yet
	local okm, mod = pcall(function() return require(SSS:FindFirstChild("NaranxiaLobby")) end)
	local list = okm and type(mod) == "table" and mod.NPCS
	local Lm = workspace:FindFirstChild("NaranxiaLobby")
	if type(list) ~= "table" or not Lm then return end
	for i, n in ipairs(list) do
		local u = LFOLK[i]
		if not (u and u.m and u.m.Parent) and A.U[n[1]] and tpl:FindFirstChild(n[1]) then
			local ok, e = pcall(function()
				local x, z = LOBBY.X + n[2], LOBBY.Z + n[3]
				local nu = A.spawnUnit(n[1], x, z, "player", 1)
				A.units()[nu.id] = nil
				nu.x, nu.z, nu.y, nu.face = x, z, LOBBY.Y + (n[5] or 0), n[4] or 0
				nu.m:SetAttribute("Lobby", true)
				nu.m:PivotTo(CFrame.new(nu.x, nu.y, nu.z) * CFrame.Angles(0, nu.face, 0))
				LFOLK[i] = nu
			end)
			if not ok then warn("NaranxiaBastion lobby folk: " .. tostring(e)) return end
		end
	end
end
-- where the n-th hero stands when he comes to the lobby: rows before the portal, on the gate side
'''})
B.append({"old": '''	if slowN % 2 == 0 and portalL then
''', "new": '''	if slowN % 6 == 3 and M.session ~= "boot" then lobbyFolk() end
	if slowN % 2 == 0 and portalL then
'''})
P.append({"script": "NaranxiaBastion", "edits": B})

for e in P:
    f = PN + FILES[e["script"]]
    t = open(f).read()
    for i, ed in enumerate(e["edits"]):
        c = t.count(ed["old"])
        if c != 1:
            sys.exit("%s edit %d: %d matches: %r" % (e["script"], i + 1, c, ed["old"][:70]))
        t = t.replace(ed["old"], ed["new"])
    open(f, 'w').write(t)
json.dump(P, open(HERE + '/006-lobby-game-style.json', 'w'), indent=1)

# the Studio script that applies it (one per script)
def q(s):
    for n in range(2, 8):
        e = '=' * n
        if (']' + e + ']') not in s:
            return '[' + e + '[\n' + s + ']' + e + ']'
HEAD = ['local SES=game:GetService("ScriptEditorService")', 'local res={}',
        'local function find(n) for _,d in ipairs(game:GetDescendants()) do if d:IsA("LuaSourceContainer") and d.Name==n and not d:FindFirstAncestor("ServerStorage") then return d end end end', 'local P={']
TAIL = '''}
for _,e in ipairs(P) do
 local s=find(e[1])
 if not s then res[#res+1]=e[1].." MISSING" else
  local src=SES:GetEditorSource(s) local ok=true
  for i,ed in ipairs(e[2]) do
   local a,b=string.find(src,ed[1],1,true)
   if not a then ok=false res[#res+1]=e[1].." edit "..i.." not found" break end
   src=string.sub(src,1,a-1)..ed[2]..string.sub(src,b+1)
  end
  if ok then SES:UpdateSourceAsync(s,function() return src end) res[#res+1]=e[1].." ok "..#src end
 end
end
return table.concat(res,"\\n")'''
out = list(HEAD)
for e in P:
    out.append('{' + json.dumps(e["script"]) + ',{')
    for d in e["edits"]:
        out.append('{' + q(d["old"]) + ',' + q(d["new"]) + '},')
    out.append('}},')
out.append(TAIL)
open(sys.argv[1] if len(sys.argv) > 1 else HERE + '/apply_006.lua', 'w').write('\n'.join(out))
print("applied", len(P))
