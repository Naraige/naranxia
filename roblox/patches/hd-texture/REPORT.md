# hd-texture: block surfaces, ground colours, seasons, water

Apply 001-NaranxiaServer (loads hd-texture/blocktex64.json; pin the URL once committed), 002-NaranxiaBlockTex (whole script), 003-MapGenerator, 004-NaranxiaWorldFX.
Data: roblox/data/hd-texture/blocktex64.json (55 maps + 4 aliases, 176 KB), tool roblox/tools/hd-texture/blocktex64.py (line-by-line port of GLBLK and hn3).

Fixes: shade strength (opaque Texture tinted colour x mx, pixel = colour x t like the shader); grass block sides with the Minecraft lip; per-block brightness on the ground (64x64 maps, 4x4 blocks); seasons by block kind (summer, autumn olive grass and coloured leaves, winter snow, snow pixels on dirt/stone/leaves); every block kind has its map (logs by axis, brick joints, barrels); water colour, opacity 0.84, teal beds; grass keys 8/9 as lush/dry around key 1, grey-green fade high up; side blocks dirt then grey, snow line; seasonal light grade (SeasonGrade); K on MapGenerator trees and rocks.
Check first in Studio: Texture.Color3 above 1, water colour (aim at about 141,176,185 by day), vertical origin of side textures, seasonal tint up to 11 % darker, cost (300 parts dressed per half second).
Left: glass frame, target rings, door details, moss; darkening of the first side block; season fades on parts; decor props need K.
