#!/usr/bin/env python3
# Patch 008 (the King): no men of the kingdom at the castle (King, guards, knights, archers), the dead come by one way only,
# straight before the castle's gate and farther off; the hero's view turns to that way when he comes out of the portal.
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); PN = HERE + '/../../place_next/'
F = {"NaranxiaServer": "NaranxiaServer.server.lua", "NaranxiaBastion": "NaranxiaBastion.module.lua", "NaranxiaKing": "NaranxiaKing.client.lua"}
P = [
{"script": "NaranxiaServer", "edits": [
 {"old": "\tfor dd = 40, (HEROMODE and 176 or 1800), 8 do\n", "new": "\tfor dd = 40, (HEROMODE and 264 or 1800), 8 do -- ONEWAY: farther (the King), a little under a minute's walk for the dead\n"},
 {"old": "local function addLane()\n\tfor _ = 1, 30 do\n", "new": '''local function addLane()
	-- ONEWAY (the King: "les zombies viennent que d'un meme passage, face au chateau, plus loin"): in the heroes' game there is one
	-- portal, straight before the castle's gate (the side the heroes come out on); a little to one side only when no land is there
	if HEROMODE and castle then
		local bx, bz, ba, bd
		for _, off in ipairs({ 0, 0.1, -0.1, 0.2, -0.2, 0.32, -0.32, 0.45, -0.45, 0.6, -0.6, 0.8, -0.8 }) do
			local a = math.pi / 2 + off
			local x, z = laneSpawn(a)
			if x then
				local d = math.sqrt((x - castle.x) ^ 2 + (z - castle.z) ^ 2)
				if not bd or d > bd + 40 then bx, bz, ba, bd = x, z, a, d end
				if bd >= 170 then break end
			end
		end
		if bx then
			local m = Mo.portal()
			m:PivotTo(CFrame.new(bx, groundY(bx, bz), bz) * CFrame.Angles(0, -ba + math.pi / 2, 0))
			m.Parent = FP
			lanes[#lanes + 1] = { a = ba, x = bx, z = bz, m = m }
			return true
		end
	end
	for _ = 1, 30 do
'''},
 {"old": "\twhile #lanes < want do if not addLane() then break end end\n", "new": "\tif HEROMODE then want = 1 end -- ONEWAY\n\twhile #lanes < want do if not addLane() then break end end\n"},
 {"old": '''	spawnUnit("king", CX, fz - 1, "player")
	spawnUnit("guard", CX - 6, fz, "player")
	spawnUnit("guard", CX + 6, fz, "player")
''', "new": '''	-- NOMEN (the King: "retirer les units de base au chateau archer/soldat/roi"): in the heroes' game the castle is the heroes' to
	-- hold; only the peasants who build the village come with it
	if not HEROMODE then
		spawnUnit("king", CX, fz - 1, "player")
		spawnUnit("guard", CX - 6, fz, "player")
		spawnUnit("guard", CX + 6, fz, "player")
	end
'''},
 {"old": "\t\telseif U[t] then\n\t\t\tns += 1\n", "new": "\t\telseif U[t] and not HEROMODE then\n\t\t\tns += 1\n"},
 {"old": "\tif not hasKing and castle and structs[castle.id] then\n", "new": "\tif not hasKing and not HEROMODE and castle and structs[castle.id] then -- NOMEN: no heir either\n"},
]},
{"script": "NaranxiaBastion", "edits": [
 {"old": '''		if c and M.session == "run" and A.phase() ~= "over" and not A.npcKing() then A.spawnUnit("king", c.x, c.z + c.half + 6, "player") end
''', "new": '''		-- NOMEN: the kingdom has no King of its own any more (the King: no base units at the castle); nothing comes back
		if false and c and M.session == "run" and A.phase() ~= "over" and not A.npcKing() then A.spawnUnit("king", c.x, c.z + c.half + 6, "player") end
'''},
 {"old": '''	if ns < math.min(40, 5 + 2 * w) and pop + 1 < popMax then
''', "new": '''	-- NOMEN: the steward trains no soldier any more: the heroes hold the castle (towers and traps still help them)
	if false and ns < math.min(40, 5 + 2 * w) and pop + 1 < popMax then
'''},
]},
{"script": "NaranxiaKing", "edits": [
 {"old": '''	if jumped then LOBT = os.clock() end
''', "new": '''	if jumped then
		LOBT = os.clock()
		-- ONEWAY: out of the portal he stands before the castle's gate: the view turns away from the castle, to the one way the dead come by
		local cp = NX:FindFirstChild("State") and NX.State:GetAttribute("CastlePos")
		if cp and (tp.X - cp.X) ^ 2 + (tp.Z - cp.Z) ^ 2 < 160 * 160 then
			local ax, az = tp.X - cp.X, tp.Z - cp.Z
			if ax * ax + az * az > 16 then yaw = math.atan2(-ax, -az); pitch = 0.3 end
		end
	end
'''},
]},
]
for e in P:
    f = PN + F[e["script"]]; t = open(f).read()
    for i, ed in enumerate(e["edits"]):
        c = t.count(ed["old"])
        if c != 1: sys.exit("%s edit %d: %d matches" % (e["script"], i + 1, c))
        t = t.replace(ed["old"], ed["new"])
    open(f, 'w').write(t)
json.dump(P, open(HERE + '/008-no-men-one-way.json', 'w'), indent=1)
def q(s):
    for n in range(2, 8):
        e = '=' * n
        if (']' + e + ']') not in s: return '[' + e + '[\n' + s + ']' + e + ']'
out = ['local SES=game:GetService("ScriptEditorService")', 'local res={}', 'local function find(n) for _,d in ipairs(game:GetDescendants()) do if d:IsA("LuaSourceContainer") and d.Name==n and not d:FindFirstAncestor("ServerStorage") then return d end end end', 'local P={']
for e in P:
    out.append('{' + json.dumps(e["script"]) + ',{')
    for d in e["edits"]: out.append('{' + q(d["old"]) + ',' + q(d["new"]) + '},')
    out.append('}},')
out.append('''}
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
return table.concat(res,"\\n")''')
open(sys.argv[1], 'w').write('\n'.join(out)); print("ok")
