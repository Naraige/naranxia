#!/usr/bin/env python3
# Patch 011: the lobby's four stalls are built of the game's whole blocks (4 studs), not of small free pieces.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); f = HERE + '/../../place_next/NaranxiaLobby.module.lua'
E = [
 {"old": '''	{ "engineer", -51, -13.5, -math.pi / 2, 0 }, { "scout", -53.6, 19.6, -math.pi / 2, 0 },
	{ "captain", 46.6, -8.4, math.pi / 2, 0 }, { "bannerman", 50, 24.6, math.pi / 2, 0 },
''', "new": '''	{ "engineer", -51, -14, -math.pi / 2, 0 }, { "scout", -51, 16, -math.pi / 2, 0 },
	{ "captain", 51, -14, math.pi / 2, 0 }, { "bannerman", 51, 16, math.pi / 2, 0 },
'''},
 {"old": '''	local function chunk(name, f) CHUNKS[#CHUNKS + 1] = { name, f } end
''', "new": '''	-- BLOCKSTALLS: with the game's models the four stalls are built of the game's whole blocks (chunk "Stalls"); the stalls of small
	-- free pieces are only for a server without the models
	local SKIP = VR and { Armoury = true, SkillWheel = true, Wardrobe = true, Pass = true } or {}
	local function chunk(name, f) if not SKIP[name] then CHUNKS[#CHUNKS + 1] = { name, f } end end
	if VR then chunk("Stalls", function()
		for _, s in ipairs(STANDS) do
			local sx = s[1] < 0 and -1 or 1
			local z = s[2]
			-- a market stall as the game builds: a counter of three plank blocks against the wall, four log posts, a roof of wool in the
			-- stall's colour (half a block thick); the stall keeper (a unit of the game, M.NPCS) stands before the counter
			for i = -1, 1 do blk(sx * 56, 2, z + i * 4, 4, 4, 4, WOOD) end
			for _, c in ipairs({ { 46.5, -5.5 }, { 46.5, 5.5 }, { 57.5, -5.5 }, { 57.5, 5.5 } }) do blk(sx * c[1], 5, z + c[2], 1, 10, 1, DWOOD, { k = 61 }) end
			blk(sx * 52, 11, z, 12, 2, 12, s[5], { k = 69 })
			blk(sx * 52, 12.5, z, 8, 1, 8, s[5]:Lerp(WHITE, 0.35), { k = 69 })
			local a, b = z - 4, z + 4
			if s[4] == "armoury" then
				blk(sx * 56, 6, a, 4, 4, 4, IRON)                       -- the anvil's block
				blk(sx * 56, 6, b, 4, 4, 4, WOOD, { k = 75 })           -- a barrel of blades
				blk(sx * 56, 5, z, 4, 2, 4, SILVER)                     -- a plate of mail
			elseif s[4] == "wheel" then
				blk(sx * 56, 6, a, 4, 4, 4, STONE, { k = 85 })
				blk(sx * 56, 6, b, 4, 4, 4, STONE, { k = 85 })
				local orb = blk(sx * 56, 6.5, z, 3, 3, 3, PURPLE, NEON)  -- the wheel's light
				light(orb, PURPLE, 14, 1.2)
			elseif s[4] == "wardrobe" then
				blk(sx * 56, 6, a, 4, 4, 4, RED)                         -- bolts of cloth
				blk(sx * 56, 6, b, 4, 4, 4, BLUE)
				blk(sx * 56, 5, z, 4, 2, 4, GOLD, { k = 69 })
			else
				blk(sx * 56, 6, a, 4, 4, 4, WOOD, { k = 76 })           -- the season's chests
				blk(sx * 56, 6, b, 4, 4, 4, WOOD, { k = 76 })
				blk(sx * 56, 5, z, 4, 2, 4, GOLD)                       -- gold
			end
		end
	end) end
'''},
]
t = open(f).read()
for i, ed in enumerate(E):
    c = t.count(ed["old"])
    if c != 1: sys.exit("edit %d: %d matches" % (i + 1, c))
    t = t.replace(ed["old"], ed["new"])
open(f, 'w').write(t)
json.dump([{"script": "NaranxiaLobby", "edits": E}], open(HERE + '/011-block-stalls.json', 'w'), indent=1)
print("ok")
