#!/usr/bin/env python3
# Patch 013 (the King: "fix the lag spike... we see a lot of freeze"): the title scene drew 1.3 million triangles, half of them the far
# horde (1500 full models past 40 tiles). The dead past 62 tiles are now boxes (one per body part, its commonest colour).
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); f = HERE + '/../../place_next/NaranxiaServer.server.lua'
E = [
 {"old": '''				local PT = newPT()
				local PAL = {}
				for _, m in ipairs(d.meshes) do
					if not m.hidden then
						local p = m.pos
						local M
						if m.name == "torso" then M = torsoM
''', "new": '''				local PT = newPT()
				local PTL = newPT() -- LOWHORDE: the same body as one box a part, for the dead too far to show more
				local PAL = {}
				for _, m in ipairs(d.meshes) do
					if not m.hidden then
						local p = m.pos
						local M
						if m.name == "torso" then M = torsoM
'''},
 {"old": '''							ptFace(PT, L[buffer.readu16(tb, f * 6) + 1], L[buffer.readu16(tb, f * 6 + 2) + 1], L[buffer.readu16(tb, f * 6 + 4) + 1], g.pal[buffer.readu8(kb, f) + 1] or "808080", hcull)
						end
''', "new": '''							ptFace(PT, L[buffer.readu16(tb, f * 6) + 1], L[buffer.readu16(tb, f * 6 + 2) + 1], L[buffer.readu16(tb, f * 6 + 4) + 1], g.pal[buffer.readu8(kb, f) + 1] or "808080", hcull)
						end
						-- LOWHORDE (the King: "fix the lag spike"): the title drew 1.3 million triangles, half of them the far horde. This part
						-- again as one box (its bounds, its commonest colour; the faces the army never sees dropped as above)
						do
							local mn, mx = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
							for i = 1, #L do local w = PT.V[L[i]] mn = mn:Min(w) mx = mx:Max(w) end
							local cnt, best, bn = {}, "808080", 0
							for f = 0, nt // 6 - 1 do
								local hx = g.pal[buffer.readu8(kb, f) + 1] or "808080"
								local c = (cnt[hx] or 0) + 1
								cnt[hx] = c
								if c > bn then bn, best = c, hx end
							end
							local function Vx(a, b, c) return ptVert(PTL, Vector3.new(a and mx.X or mn.X, b and mx.Y or mn.Y, c and mx.Z or mn.Z)) end
							local function quad(a, b, c, d2, want)
								local A, B, C = PTL.V[a], PTL.V[b], PTL.V[c]
								if (B - A):Cross(C - A):Dot(want) < 0 then b, d2 = d2, b end
								ptFace(PTL, a, b, c, best, hcull)
								ptFace(PTL, a, c, d2, best, hcull)
							end
							if #L > 0 then
								quad(Vx(true, false, false), Vx(true, true, false), Vx(true, true, true), Vx(true, false, true), Vector3.new(1, 0, 0))
								quad(Vx(false, false, false), Vx(false, true, false), Vx(false, true, true), Vx(false, false, true), Vector3.new(-1, 0, 0))
								quad(Vx(false, true, false), Vx(true, true, false), Vx(true, true, true), Vx(false, true, true), Vector3.new(0, 1, 0))
								quad(Vx(false, false, true), Vx(true, false, true), Vx(true, true, true), Vx(false, true, true), Vector3.new(0, 0, 1))
							end
						end
'''},
 {"old": "\t\t\t\tKIND[kn] = { PT = PT, PAL = PAL, sc = d.sc or 1.35 }\n", "new": "\t\t\t\tKIND[kn] = { PT = PT, PTL = PTL, PAL = PAL, sc = d.sc or 1.35 }\n"},
 {"old": "\t\t\t\t\ttable.insert(bins[key], { k = kn, x = x2, y = y2, z = z2, s = s, ry =", "new": "\t\t\t\t\ttable.insert(bins[key], { k = kn, zt = z, x = x2, y = y2, z = z2, s = s, ry ="},
 {"old": '''				mRoom(#K.PT.V, #K.PT.FC, hf, "Block")
''', "new": '''				local P = (z.zt < -62) and K.PTL or K.PT -- LOWHORDE: boxes past 62 tiles (four in five of the far horde)
				mRoom(#P.V, #P.FC, hf, "Block")
'''},
 {"old": "\t\t\t\temit(K.PT, CFrame.new(z.x * 4, z.y * 4, z.z * 4) * CFrame.Angles(0, z.ry, 0), Vector3.new(k4, k4, k4), fogCol)\n",
  "new": "\t\t\t\temit(P, CFrame.new(z.x * 4, z.y * 4, z.z * 4) * CFrame.Angles(0, z.ry, 0), Vector3.new(k4, k4, k4), fogCol)\n"},
]
t = open(f).read()
for i, ed in enumerate(E):
    c = t.count(ed["old"])
    if c != 1: sys.exit("edit %d: %d matches" % (i + 1, c))
    t = t.replace(ed["old"], ed["new"])
open(f, 'w').write(t)
json.dump([{"script": "NaranxiaServer", "edits": E}], open(HERE + '/013-low-far-horde.json', 'w'), indent=1)
print("ok")
