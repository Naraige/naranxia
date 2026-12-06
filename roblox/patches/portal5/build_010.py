#!/usr/bin/env python3
# Patch 010: the one way of the dead is seen: a road of flagstones from the portal to the castle, the game's gate as the portal's frame.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); PN = HERE + '/../../place_next/'
F = {"NaranxiaServer": "NaranxiaServer.server.lua", "NaranxiaBlockTex": "NaranxiaBlockTex.client.lua"}
P = [
{"script": "NaranxiaServer", "edits": [
 {"old": '''			m.Parent = FP
			lanes[#lanes + 1] = { a = ba, x = bx, z = bz, m = m }
			return true
''', "new": '''			m.Parent = FP
			lanes[#lanes + 1] = { a = ba, x = bx, z = bz, m = m }
			-- ONEWAY: the way is seen (the King: "comme le pont avec le portail"): the game's gate stands round the portal and a road of
			-- flagstones runs from it to the castle, laid on the land. Looks only: nothing of it stops a body or a ray of the walk.
			pcall(function()
				local rot = CFrame.Angles(0, -ba + math.pi / 2, 0)
				local steps = math.floor(bd / 8)
				for i = 0, steps do
					local k = i / steps
					local x, z = bx + (castle.x - bx) * k, bz + (castle.z - bz) * k
					local y = groundY(x, z)
					if y and (x - castle.x) ^ 2 + (z - castle.z) ^ 2 > (castle.half + 6) ^ 2 then
						local p = Instance.new("Part")
						p.Name = "Road"
						p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CastShadow = false
						p.Material = Enum.Material.SmoothPlastic
						p.Color = Color3.fromRGB(118, 116, 110)
						p.Size = Vector3.new(12, 0.4, 8.4)
						p.CFrame = CFrame.new(x, y + 0.2, z) * rot
						p:SetAttribute("K", 79)
						p.Parent = m
					end
				end
				if VR and VR.has("gate2:1") then
					local g = VR.build("gate2:1")
					if g then
						g.Name = "PortalGate"
						g:PivotTo(CFrame.new(bx, groundY(bx, bz), bz) * rot)
						g.Parent = m
					end
				end
			end)
			return true
'''}]},
{"script": "NaranxiaBlockTex", "edits": [
 {"old": '''	local g = workspace:FindFirstChild("Game") if g and g:FindFirstChild("Structures") then roots[#roots + 1] = g.Structures end
''', "new": '''	local g = workspace:FindFirstChild("Game") if g and g:FindFirstChild("Structures") then roots[#roots + 1] = g.Structures end
	if g and g:FindFirstChild("Portals") then roots[#roots + 1] = g.Portals end -- ONEWAY: the road of the dead and its gate
'''}]},
]
for e in P:
    f = PN + F[e["script"]]; t = open(f).read()
    for i, ed in enumerate(e["edits"]):
        c = t.count(ed["old"])
        if c != 1: sys.exit("%s edit %d: %d matches" % (e["script"], i + 1, c))
        t = t.replace(ed["old"], ed["new"])
    open(f, 'w').write(t)
json.dump(P, open(HERE + '/010-road-of-the-dead.json', 'w'), indent=1)
print("ok")
