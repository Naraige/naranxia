# 014 NOFREEZE: fewer meshes made through DataModel content (that call now and then held the whole server and a Studio test
# for 4 to 5 s): title clouds made by the client as plain blocks, the far horde in one writer (blocks then eyes, 32 -> 12 meshes).
# Tried and dropped: unit models built by each client (the client may hold only about six EditableMeshes). The applied pairs are
# 014-nofreeze-clouds-horde.json (this script, as first written, also wrote the unit pairs; they were reverted).
import json, os, re
D = os.path.join(os.path.dirname(__file__), '..', '..', 'place_next')
P = []
def rep(fn, a, b):
    p = os.path.join(D, fn)
    s = open(p).read()
    assert s.count(a) == 1, (fn, a[:60], s.count(a))
    open(p, 'w').write(s.replace(a, b))
    P.append({'script': fn.split('.')[0], 'old': a, 'new': b})

S = 'NaranxiaServer.server.lua'
src = open(os.path.join(D, S)).read()
i0 = src.index('\tfor _, t in ipairs(ORDER) do\n\t\tlocal d = data[t]\n\t\tif not FIRST[t] then')
i1 = src.index('\troot:SetAttribute("Done", true)\nend)\n', i0)
old = src[i0:i1]
new = '''\t-- CLIENTMESH: each type's model data goes to the players as text (Naranxia.UnitData, one StringValue per type, the title's
\t-- men first) and every client builds the meshes itself (NaranxiaUnitBuild, into its own Naranxia.UnitTpl). Made here, each of
\t-- the 138 pieces needed DataModel content, and that call now and then froze the server (and a Studio test) for 4 to 5 s.
\tfor _, t in ipairs(ORDER) do
\t\tlocal okT, err = pcall(function()
\t\t\tlocal sv = Instance.new("StringValue")
\t\t\tsv.Name = t
\t\t\tsv.Value = HS:JSONEncode(data[t])
\t\t\tsv.Parent = root
\t\tend)
\t\tif not okT then warn("Naranxia unit model " .. t .. ": " .. tostring(err)) end
\t\tworkspace:SetAttribute("UM_" .. t, os.clock())
\t\ttask.wait()
\tend
'''
rep(S, old, new)
rep(S, '\tlocal root = Instance.new("Folder")\n\troot.Name = "UnitTpl"\n', '\tlocal root = Instance.new("Folder")\n\troot.Name = "UnitData"\n')
rep(S, '\t\tlocal tp = NX:FindFirstChild("UnitTpl")\n', '\t\tlocal tp = NX:FindFirstChild("UnitData")\n')
rep(S, 'if NXR:FindFirstChild("UnitTpl") and NXR.UnitTpl:FindFirstChild(t) then', 'if NXR:FindFirstChild("UnitData") and NXR.UnitData:FindFirstChild(t) then')
# clouds: none baked here any more (the folder is still published, empty, for whoever waits on it)
c0 = src.index('\t\t-- ===== clouds (title-scene.js')
c1 = src.index('\t\t\tpublish(cf)\n\t\tend\n', c0) + len('\t\t\tpublish(cf)\n\t\tend\n')
rep(S, src[c0:c1], '''\t\t-- ===== clouds: made by each client as plain blocks (NaranxiaTitleScene CLIENTCLOUDS); the folder stays, empty =====
\t\tpublish(folderOf("TitleClouds"))
''')
# far horde: all the blocks first, then all the eyes (one writer each, flushed only when full)
h0 = src.index('\t\tfor _, key in ipairs(order) do\n\t\t\tlocal list = bins[key]\n\t\t\tmOpen()')
h1 = src.index('\t\tpublish(hf)\n', h0)
body = src[h0:h1]
nb = body
nb = nb.replace('\t\tfor _, key in ipairs(order) do\n\t\t\tlocal list = bins[key]\n\t\t\tmOpen()\n\t\t\tfor _, z in ipairs(list) do\n\t\t\t\tlocal K = KIND[z.k]',
 '\t\t-- ONEWRITER: every bin into the same writer (a mesh is finished only when full), the blocks first, then the eyes\n\t\tmOpen()\n\t\tfor _, key in ipairs(order) do\n\t\t\tlocal list = bins[key]\n\t\t\tfor _, z in ipairs(list) do\n\t\t\t\tlocal K = KIND[z.k]', 1)
a = '\t\t\tmFlush(hf, "Block")\n\t\t\t-- the red eyes of the block (title-scene.js titleEyes: points 0.26 = cubes of 0.1 tile, at 0.597 x sc up, 0.112 x sc ahead)\n\t\t\tmOpen()\n\t\t\tfor _, z in ipairs(list) do'
assert nb.count(a) == 1
nb = nb.replace(a, '\t\tend\n\t\tmFlush(hf, "Block")\n\t\t-- the red eyes of the blocks (title-scene.js titleEyes: points 0.26 = cubes of 0.1 tile, at 0.597 x sc up, 0.112 x sc ahead)\n\t\tmOpen()\n\t\tfor _, key in ipairs(order) do\n\t\t\tlocal list = bins[key]\n\t\t\tfor _, z in ipairs(list) do')
a2 = '\t\t\tmFlush(hf, "Eyes", function(mp) mp.Material = Enum.Material.Neon; mp.Color = Color3.fromHex("ff3a22") end)\n\t\tend\n'
assert nb.count(a2) == 1
nb = nb.replace(a2, '\t\tend\n\t\tmFlush(hf, "Eyes", function(mp) mp.Material = Enum.Material.Neon; mp.Color = Color3.fromHex("ff3a22") end)\n')
rep(S, body, nb)

B = 'NaranxiaBastion.module.lua'
rep(B, '\ttpl = tpl and tpl:FindFirstChild("UnitTpl")\n', '\ttpl = tpl and tpl:FindFirstChild("UnitData")\n')

TS = 'NaranxiaTitleScene.client.lua'
rep(TS, '''-- clouds: the server's (TITLEBAKE), one mesh each, drifted together in one move per frame
local CLOUDS, CLP, CLC = {}, {}, {}
task.spawn(function()
	bring("TitleClouds", function(c)
		local i = #CLOUDS + 1
		CLOUDS[i] = { v = c:GetAttribute("v") or 1, bx = c.Position.X - O.X }
		CLP[i], CLC[i] = c, c.CFrame
	end)
end)
''', '''-- CLIENTCLOUDS: the game's 26 soft clouds of 4 to 8 boxes drifting east (title-scene.js), made here as plain blocks (they were
-- server meshes, and every server mesh is a call that could freeze the loading); all the blocks moved in one move per frame
local CLOUDS, CLP, CLC = {}, {}, {}
do
	local CR = Random.new()
	for _ = 1, 26 do
		local n = 4 + CR:NextInteger(0, 4)
		local bx, by, bz = CR:NextNumber(-55, 55), CR:NextNumber(6, 11), CR:NextNumber(-53, -48)
		local cl = { v = CR:NextNumber(1.5, 3.5) * 4 * 0.25, bx = bx * T, ix = {} }
		for k = 0, n - 1 do
			local s = Vector3.new(CR:NextNumber(1.8, 3.3), CR:NextNumber(0.6, 1.0), CR:NextNumber(1.2, 2.0)) * T
			local p = part(s, CFrame.new(W(bx + k * 1.6 - n * 0.8 + CR:NextNumber(0, 0.8), by + CR:NextNumber(0, 0.5), bz + CR:NextNumber(0, 1.3))), Color3.fromRGB(60, 42, 58), Enum.Material.Neon, 0.04)
			CLP[#CLP + 1] = p
			CLC[#CLC + 1] = p.CFrame
			cl.ix[#cl.ix + 1] = #CLP
		end
		CLOUDS[#CLOUDS + 1] = cl
	end
end
''')
rep(TS, '''	for i, c in ipairs(CLOUDS) do
		local dx = c.v * dt
		c.bx += dx
		if c.bx > 55 * T then c.bx -= 110 * T dx -= 110 * T end
		CLC[i] += Vector3.new(dx, 0, 0)
	end
''', '''	for _, c in ipairs(CLOUDS) do
		local dx = c.v * dt
		c.bx += dx
		if c.bx > 55 * T then c.bx -= 110 * T dx -= 110 * T end
		local d3 = Vector3.new(dx, 0, 0)
		for _, i in ipairs(c.ix) do CLC[i] += d3 end
	end
''')

N = json.load(open(os.path.join(D, 'NEW.json')))
N['NaranxiaUnitBuild'] = {'kind': 'LocalScript', 'parent': 'StarterPlayer.StarterPlayerScripts', 'file': 'NaranxiaUnitBuild.client.lua'}
json.dump(N, open(os.path.join(D, 'NEW.json'), 'w'), indent=1)
json.dump(P, open(os.path.join(os.path.dirname(__file__), '014-nofreeze-client-meshes.json'), 'w'), indent=1)
print(len(P), 'pairs')
