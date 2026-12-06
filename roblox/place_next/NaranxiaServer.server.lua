PROF = {}
function PROFT(k, t0) local ms = (os.clock() - t0) * 1000 PROF[k] = math.max((PROF[k] or 0) * 0.97, ms) end
-- UNITMESH: the game's own unit models (every mesh: body, gear, weapons, shields, capes), exported from the browser game
-- (roblox/tools/u5.mjs), fetched once at start and built here as meshes (the server has the memory for it; clients do not).
-- The templates go to ReplicatedStorage; each client copies them for its units. Without them the old box skins stay.
task.spawn(function()
	local HS = game:GetService("HttpService")
	local AS = game:GetService("AssetService")
	local URL = "https://raw.githubusercontent.com/Naraige/naranxia/4884bbfd251e93fa7255271bc291ba9ecabb1f3e/roblox/data/units5.json"
	workspace:SetAttribute("UM_t0", os.clock())
	local ok, body = pcall(function() return HS:GetAsync(URL, true) end)
	workspace:SetAttribute("UM_fetch", os.clock())
	if not ok then warn("Naranxia unit models not fetched: " .. tostring(body)) return end
	local ok2, data = pcall(function() return HS:JSONDecode(body) end)
	workspace:SetAttribute("UM_decode", os.clock())
	if not ok2 then warn("Naranxia unit models unreadable") return end
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local DEC = {}
	for i = 1, 64 do DEC[B64:byte(i)] = i - 1 end
	local function unb64(str)
		str = str:gsub("[^%w%+/]", "")
		local n = #str
		local out = buffer.create(math.floor(n * 3 / 4) + 3)
		local o = 0
		for i = 1, n, 4 do
			local x1, x2, x3, x4 = DEC[str:byte(i)] or 0, DEC[str:byte(i + 1)] or 0, DEC[str:byte(i + 2) or 61] or 0, DEC[str:byte(i + 3) or 61] or 0
			local v = x1 * 262144 + x2 * 4096 + x3 * 64 + x4
			buffer.writeu8(out, o, bit32.rshift(v, 16)); o += 1
			if i + 2 <= n then buffer.writeu8(out, o, bit32.band(bit32.rshift(v, 8), 255)); o += 1 end
			if i + 3 <= n then buffer.writeu8(out, o, bit32.band(v, 255)); o += 1 end
		end
		return out, o
	end
	local function buildMesh(g)
		local em = AS:CreateEditableMesh()
		local q = unb64(g.q)
		local vid = table.create(g.n)
		local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
		for i = 0, g.n - 1 do
			-- the game mirrors its units on x and looks down +z; Roblox looks down -z: reflect z
			local x, y, z = buffer.readi16(q, i * 6), buffer.readi16(q, i * 6 + 2), buffer.readi16(q, i * 6 + 4)
			mn[1], mn[2], mn[3] = math.min(mn[1], x), math.min(mn[2], y), math.min(mn[3], z)
			mx[1], mx[2], mx[3] = math.max(mx[1], x), math.max(mx[2], y), math.max(mx[3], z)
			vid[i + 1] = em:AddVertex(Vector3.new(x / 1000, y / 1000, -z / 1000))
		end
		-- a flat piece (banner cloth, cape, blade) is seen from both sides: its faces are laid twice, back to back
		local flat = math.min(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3]) < 40
		local cols = {}
		for i, hx in ipairs(g.pal) do cols[i - 1] = em:AddColor(Color3.fromHex(hx), 1) end
		local t, nt = unb64(g.t)
		local k = unb64(g.k)
		for f = 0, nt // 6 - 1 do
			local va, vb, vc = vid[buffer.readu16(t, f * 6) + 1], vid[buffer.readu16(t, f * 6 + 2) + 1], vid[buffer.readu16(t, f * 6 + 4) + 1]
			local fid = em:AddFace(va, vc, vb)
			local ci = cols[buffer.readu8(k, f)]
			if ci then em:SetFaceColors(fid, { ci, ci, ci }) end
			if flat then
				local fb = em:AddFace(va, vb, vc)
				if ci then em:SetFaceColors(fb, { ci, ci, ci }) end
				-- each side its own normal (shared ones would cancel out and turn the cloth black)
				local nf, nb = em:AddNormal(), em:AddNormal()
				em:SetFaceNormals(fid, { nf, nf, nf })
				em:SetFaceNormals(fb, { nb, nb, nb })
			end
		end
		local res, content = AS:CreateDataModelContentAsync(Content.fromObject(em))
		local mp
		if res == Enum.CreateContentResult.Success then
			mp = AS:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
			em:Destroy()
		else
			mp = AS:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
		end
		mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false
		mp.Material = Enum.Material.SmoothPlastic
		return mp
	end
	-- SAMEPIECE: a piece met before (19 of the 138 are the same mesh in two types) is copied, not made again: every mesh made
	-- here is a DataModel content call, and that call now and then froze the server (and a Studio test) for 4 to 5 s
	local MCACHE = {}
	local buildMesh0 = buildMesh
	buildMesh = function(g)
		local key = g.q .. "|" .. g.t .. "|" .. g.k .. "|" .. table.concat(g.pal, ",")
		local c = MCACHE[key]
		if c then return c:Clone() end
		local mp = buildMesh0(g)
		MCACHE[key] = mp:Clone()
		return mp
	end
	-- TITLEBAKE: everything still in the title scene (rendering/title-scene.js, models/title-army.js), baked here once per server as a few
	-- merged meshes the clients clone: the land (2-tile voxel columns, block textures by UV), the terrain props, the clouds, the army's
	-- reserve (title-army.js buildReserve), one posed model per kind of the near horde, and the far horde (blocks of posed zombies).
	-- A client draws only ~85 tiles: what is farther than 40 tiles is brought nearer along the line of sight of the first shot (proj).
	-- BAKEBUDGET: the bake works ~6 ms a frame (the clients stay smooth), and the meshes are turned into parts on side threads.
	local titleBaked = false
	local function titleBake(data)
		local NXF = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
		local R = Random.new()
		workspace:SetAttribute("TB_t0", os.clock())
		-- yield once ~6 ms of work are done this frame (workspace attribute TBBudget, in seconds, overrides)
		local TBB = workspace:GetAttribute("TBBudget") or 0.006
		local yT = os.clock()
		local function yb() if os.clock() - yT > TBB then task.wait() yT = os.clock() end end
		-- the far projection, the same in NaranxiaTitleScene: depth 40..inf tiles -> 40..54, seen from the eye of shot 1
		local FAR0, FARW, FARK, RING = 40, 14, 60, 54
		local EX, EY, EZ = -5, 2.3, 13
		local function proj(x, y, z)
			local d = -z
			if d <= FAR0 then return x, y, z, 1 end
			local d2 = FAR0 + FARW * (1 - math.exp(-(d - FAR0) / FARK))
			local s = (d2 + EZ) / (d + EZ)
			return EX + (x - EX) * s, EY + (y - EY) * s, -d2, s
		end
		local function unproj(x2, z2)
			local d2 = -z2
			if d2 <= FAR0 then return x2, z2, 1 end
			d2 = math.min(d2, FAR0 + FARW - 0.05)
			local d = FAR0 - FARK * math.log(1 - (d2 - FAR0) / FARW)
			local s = (d2 + EZ) / (d + EZ)
			return EX + (x2 - EX) / s, -d, s
		end
		local FOG = Color3.fromHex("7a3a30")
		local function fogK(dist) return math.clamp((dist - 40) / 290, 0, 1) end

		-- ===== the mesh writer: one EditableMesh at a time, finished into a MeshPart on a side thread (at most 6 waiting) =====
		local pend = 0
		local function finishAsync(em, done)
			while pend >= 6 do task.wait() end
			pend += 1
			task.spawn(function()
				local ok, err = pcall(function()
					local res, content = AS:CreateDataModelContentAsync(Content.fromObject(em))
					local mp
					if res == Enum.CreateContentResult.Success then
						mp = AS:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
						em:Destroy()
					else
						mp = AS:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box })
					end
					mp.Anchored = true; mp.CanCollide = false; mp.CanQuery = false; mp.CanTouch = false; mp.CastShadow = false
					mp.Material = Enum.Material.SmoothPlastic
					done(mp)
				end)
				if not ok then warn("Naranxia title bake mesh: " .. tostring(err)) end
				pend -= 1
			end)
		end
		local function drain() while pend > 0 do task.wait() end end
		local C3, N3 = { 0, 0, 0 }, { 0, 0, 0 }
		local MW = {}
		local function mOpen()
			MW.em = AS:CreateEditableMesh()
			MW.nv, MW.nt, MW.col = 0, 0, {}
			MW.mn, MW.mx = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
		end
		-- the finished mesh goes to folder under name, "at" = its centre in studs from the title origin
		local function mFlush(folder, name, setup)
			local em = MW.em
			MW.em = nil
			if not em then return end
			if MW.nt == 0 then em:Destroy() return end
			local at = (MW.mn + MW.mx) / 2
			finishAsync(em, function(mp)
				mp.Name = name
				mp:SetAttribute("at", at)
				if setup then setup(mp) end
				mp.Parent = folder
			end)
		end
		local function mV(v)
			MW.mn, MW.mx = MW.mn:Min(v), MW.mx:Max(v)
			MW.nv += 1
			return MW.em:AddVertex(v)
		end
		local function mCol(c3, key)
			local id = MW.col[key]
			if not id then id = MW.em:AddColor(c3, 1) MW.col[key] = id end
			return id
		end
		-- room for nv vertices and nt triangles, else the mesh is finished and a new one opened
		local function mRoom(nv, nt, folder, name, setup)
			if MW.em and (MW.nv + nv > 59000 or MW.nt + nt > 19800) then mFlush(folder, name, setup) end
			if not MW.em then mOpen() end
		end

		-- ===== posed templates: the game's models welded (one vertex per corner), a face colour and a normal group per face =====
		-- (a normal of each group is computed by the engine from its faces only: flat shading as before, a third of the vertices)
		local function newPT() return { V = {}, F = {}, FC = {}, FG = {}, NG = 0, key = {}, gk = {} } end
		local function ptVert(PT, w)
			local k = math.round(w.X * 4000) .. "," .. math.round(w.Y * 4000) .. "," .. math.round(w.Z * 4000)
			local id = PT.key[k]
			if not id then PT.V[#PT.V + 1] = w id = #PT.V PT.key[k] = id end
			return id
		end
		local function ptFace(PT, a, b, c, hx, cull)
			local A, Bv, Cv = PT.V[a], PT.V[b], PT.V[c]
			local n = (Bv - A):Cross(Cv - A)
			local nm = n.Magnitude
			if nm <= 0 then return end
			if cull and not cull(n, nm) then return end
			n = n / nm
			local gkey = math.round(n.X * 200) .. "," .. math.round(n.Y * 200) .. "," .. math.round(n.Z * 200)
			local gi = PT.gk[gkey]
			if not gi then PT.NG += 1 gi = PT.NG PT.gk[gkey] = gi end
			local F = PT.F
			F[#F + 1] = a F[#F + 1] = b F[#F + 1] = c
			PT.FC[#PT.FC + 1] = hx
			PT.FG[#PT.FG + 1] = gi
		end
		-- one instance of a template: vertex = CF * (v x k), k a Vector3 (per-axis scale); col(hx) -> colour id of the open mesh
		local GID = {}
		local function emit(PT, CF, k, col)
			local V, F, FC, FG = PT.V, PT.F, PT.FC, PT.FG
			local ids = table.create(#V)
			for i = 1, #V do ids[i] = mV(CF * (V[i] * k)) end
			local em = MW.em
			for g = 1, PT.NG do GID[g] = em:AddNormal() end
			for f = 1, #FC do
				local fid = em:AddFace(ids[F[f * 3 - 2]], ids[F[f * 3 - 1]], ids[F[f * 3]])
				local ci = col(FC[f])
				C3[1], C3[2], C3[3] = ci, ci, ci
				em:SetFaceColors(fid, C3)
				local ni = GID[FG[f]]
				N3[1], N3[2], N3[3] = ni, ni, ni
				em:SetFaceNormals(fid, N3)
			end
			MW.nt += #FC
		end
		local function plainCol(hx) return mCol(Color3.fromHex(hx), hx) end
		local function bounds(q, n)
			local mn, mx = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
			for i = 0, n - 1 do
				for a = 1, 3 do local v = buffer.readi16(q, i * 6 + (a - 1) * 2) mn[a] = math.min(mn[a], v) mx[a] = math.max(mx[a], v) end
			end
			return math.min(mx[1] - mn[1], mx[2] - mn[2], mx[3] - mn[3])
		end
		-- a man posed as the title scene's place() does it (Roblox axes, the game's model mirrored in z), at scale 1; J = its joints
		local function poseArmy(t, pose)
			local d = data[t]
			if not d then return nil end
			local PT = newPT()
			local root = CFrame.new()
			local J = { root = root, body = CFrame.new(0, d.hip, 0) * CFrame.Angles(pose and pose.body or 0, 0, 0) }
			for _, me in ipairs(d.meshes) do
				if not me.hidden then
					local base = CFrame.new(me.pos[1], me.pos[2], -me.pos[3])
					local par = J[me.parent] or J.torso or J.body
					local nm = me.name
					local cfm
					if nm == "torso" then cfm = J.body * base
					elseif nm == "legL" or nm == "legR" then cfm = J.root * base
					elseif nm == "arm" then cfm = par * base * CFrame.Angles(pose and pose.arm or 0, 0, pose and pose.armz or 0)
					elseif nm == "armL" then cfm = par * base * CFrame.Angles(pose and pose.armL or 0, 0, pose and pose.armLz or 0)
					elseif nm == "weapon" and pose and pose.spear then cfm = CFrame.new((par * base).Position) * CFrame.Angles(math.pi / 2, 0, 0)
					elseif nm == "weapon" then cfm = par * base * CFrame.Angles(pose and pose.weap or -0.18, 0, 0)
					elseif nm == "cape" then cfm = par * base * CFrame.Angles(-0.12, 0, 0)
					else
						cfm = par * base
						if me.rot then cfm = cfm * CFrame.Angles(-me.rot[1], -me.rot[2], me.rot[3]) end
					end
					if pose and pose[nm] and (nm == "head" or nm == "legL" or nm == "legR") then cfm = cfm * CFrame.Angles(pose[nm], 0, 0) end
					J[nm] = cfm
					local g = me.g
					local P = cfm * CFrame.new(g.c[1], g.c[2], -g.c[3])
					local q = unb64(g.q)
					local L = table.create(g.n)
					for i = 0, g.n - 1 do
						L[i + 1] = ptVert(PT, P * Vector3.new(buffer.readi16(q, i * 6) / 1000, buffer.readi16(q, i * 6 + 2) / 1000, -buffer.readi16(q, i * 6 + 4) / 1000))
					end
					-- a flat piece (banner, cape, blade) is seen from both sides
					local flat = bounds(q, g.n) < 40
					local tb, nt = unb64(g.t)
					local kb = unb64(g.k)
					for f = 0, nt // 6 - 1 do
						local a, b, c = L[buffer.readu16(tb, f * 6) + 1], L[buffer.readu16(tb, f * 6 + 2) + 1], L[buffer.readu16(tb, f * 6 + 4) + 1]
						local hx = g.pal[buffer.readu8(kb, f) + 1] or "808080"
						ptFace(PT, a, c, b, hx) -- the mirrored winding (as buildMesh)
						if flat then ptFace(PT, a, b, c, hx) end
					end
				end
			end
			return PT, J, d.sc or 1.35
		end
		-- a quad of the land / clouds: corners in any order around, laid so that it faces out (n); uv(i) -> uv id or nil
		local function quad(p1, p2, p3, p4, n, ci, uvs)
			local em = MW.em
			if (p2 - p1):Cross(p3 - p1):Dot(n) < 0 then p2, p4 = p4, p2 if uvs then uvs[2], uvs[4] = uvs[4], uvs[2] end end
			local a, b, c, d = mV(p1), mV(p2), mV(p3), mV(p4)
			local f1, f2 = em:AddFace(a, b, c), em:AddFace(a, c, d)
			if ci then C3[1], C3[2], C3[3] = ci, ci, ci em:SetFaceColors(f1, C3) em:SetFaceColors(f2, C3) end
			if uvs then
				local u1, u2, u3, u4 = em:AddUV(uvs[1]), em:AddUV(uvs[2]), em:AddUV(uvs[3]), em:AddUV(uvs[4])
				C3[1], C3[2], C3[3] = u1, u2, u3 em:SetFaceUVs(f1, C3)
				C3[1], C3[2], C3[3] = u1, u3, u4 em:SetFaceUVs(f2, C3)
			end
			MW.nt += 2
		end
		local UP, DN = Vector3.new(0, 1, 0), Vector3.new(0, -1, 0)
		local SIDES = { Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1) }
		local function box(c, s, ci)
			local h = s / 2
			local function P(x, y, z) return c + Vector3.new(x * h.X, y * h.Y, z * h.Z) end
			quad(P(-1, 1, -1), P(1, 1, -1), P(1, 1, 1), P(-1, 1, 1), UP, ci)
			quad(P(-1, -1, -1), P(1, -1, -1), P(1, -1, 1), P(-1, -1, 1), DN, ci)
			quad(P(1, -1, -1), P(1, 1, -1), P(1, 1, 1), P(1, -1, 1), SIDES[1], ci)
			quad(P(-1, -1, -1), P(-1, 1, -1), P(-1, 1, 1), P(-1, -1, 1), SIDES[2], ci)
			quad(P(-1, -1, 1), P(1, -1, 1), P(1, 1, 1), P(-1, 1, 1), SIDES[3], ci)
			quad(P(-1, -1, -1), P(1, -1, -1), P(1, 1, -1), P(-1, 1, -1), SIDES[4], ci)
		end
		local function folderOf(name) local f = Instance.new("Folder") f.Name = name return f end
		local function publish(f) drain() f:SetAttribute("Done", true) f.Parent = NXF workspace:SetAttribute("TB_" .. f.Name, os.clock()) end

		-- ===== clouds: made by each client as plain blocks (NaranxiaTitleScene CLIENTCLOUDS); the folder stays, empty =====
		publish(folderOf("TitleClouds"))

		-- ===== the land of the game's title: 2-tile voxel columns (title-scene.js), hidden sides left out, block textures by UV =====
		local function sstep(a, b, x) local t = math.clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
		local function noise(x, z)
			return math.sin(x * 0.045 + 1.3) * math.cos(z * 0.05) + 0.55 * math.sin(x * 0.11 + z * 0.07) + 0.35 * math.sin(z * 0.13 - x * 0.09 + 2) + 0.25 * math.sin(x * 0.27 + z * 0.23)
		end
		local function cellAt(x, z)
			local i, j = math.floor((x + 200) / 2), math.floor((z + 330) / 2)
			if i < 0 or j < 0 or i >= 200 or j >= 190 then return nil end
			x, z = -200 + i * 2 + 1, -330 + j * 2 + 1
			local az = -z
			local side, back = sstep(0, 22, math.abs(x) - (26 + 0.72 * math.max(0, az))), sstep(0, 45, az - 150)
			local m = math.max(side, back * 1.2)
			local h, kind = 0, 0
			if m > 0 then
				local lv = math.floor(((noise(x, z) * 0.5 + 0.5) * 3.2 - 0.5) * m * 1.6 + m * 1.2)
				h = math.max(-0.5, lv * 1.4)
				if lv < 0 then kind, h = 3, -0.6 elseif lv >= 3 then kind = 2 end
				if back > 0.8 and lv >= 2 then kind = 2 end
			elseif az < 34 and az > 2 and math.abs(x) < 46 then
				kind = 1
			end
			local jj = 0.93 + 0.14 * (((i * 7 + j * 13) % 9) / 9)
			local dry = math.clamp((math.sin(x * 0.05 + 2) * math.cos(z * 0.06) * 0.5) * 3, 0, 1)
			local r, g, b
			if kind == 3 then r, g, b = 0.24 * jj, 0.52 * jj, 0.84 * jj
			elseif kind == 2 then
				if h >= 5.6 then r, g, b = 0.9, 0.92, 0.97 elseif h >= 4.2 then r, g, b = 0.66 * jj, 0.68 * jj, 0.74 * jj else r, g, b = 0.5 * jj, 0.54 * jj, 0.5 * jj end
			elseif kind == 1 then r, g, b = 0.58 * jj, 0.42 * jj, 0.27 * jj
			else
				r, g, b = 0.3 + 0.16 * dry, 0.62 - 0.006 * dry, 0.26 + 0.02 * dry
				if h >= 2.8 then local t = math.min(1, (h - 2.8) / 3) r, g, b = r + (0.5 - r) * t, g + (0.54 - g) * t, b + (0.42 - b) * t end
				r, g, b = r * jj, g * jj, b * jj
			end
			return h, kind, Color3.new(math.min(1, r), math.min(1, g), math.min(1, b))
		end
		do
			-- TERRTEX: the block maps of NaranxiaBlockTex (grass, dirt, stone, snow and the grass lip) in one atlas the clients draw:
			-- 5 x 5 slots of 192 px (16 studs each); rows 3-4 hold rows 1-0 upside down, so a flipped v convention gives the same picture
			local MX
			local sv = NXF:WaitForChild("BlockTex", 30)
			if sv then
				local okJ, D = pcall(function() return HS:JSONDecode(sv.Value) end)
				if okJ and D.maps and D.maps.grass and D.maps.lip then MX = {} for k, m in pairs(D.maps) do MX[k] = m.mx end end
			end
			local SLOT = { grass = 0, grass_s = 1, dirt = 2, dirt_s = 3, stone = 4, stone_s = 5, snow = 6, lip = 7 }
			local KMAP = { [21] = { "grass", "grass_s" }, [22] = { "dirt", "dirt_s" }, [23] = { "stone", "stone_s" }, [25] = { "snow", "snow" } }
			local DIRTC = Color3.new(0.53, 0.38, 0.26)
			local WHITE = Vector2.new(96 / 960, (2 * 192 + 96) / 960)
			local function uv(map, fu, fv)
				if not map then return WHITE end
				local s = SLOT[map]
				return Vector2.new(((s % 5) * 192 + 1 + fu * 190) / 960, ((s // 5) * 192 + 1 + fv * 190) / 960)
			end
			local lf = folderOf("TitleLand")
			lf:SetAttribute("tex", MX ~= nil)
			-- column tops on each grid (near: 2-tile cells; far strip: 1 x 0.5), for the hidden sides
			local TOPS = {}
			local cols = {}
			local function addCol(x2, z2, w, dpt, grid)
				if x2 * x2 + z2 * z2 > RING * RING then return end
				local x, z, s = unproj(x2, z2)
				local h, kind, col = cellAt(x, z)
				if not h then return end
				local top = EY + (h - EY) * s
				if s < 1 then
					local dist = math.sqrt((x - EX) ^ 2 + (z - EZ) ^ 2)
					col = col:Lerp(FOG, fogK(dist) - fogK(dist * s))
				end
				local K = nil
				if kind ~= 3 then K = (kind == 2 and h >= 5.6) and 25 or ({ [0] = 21, [1] = 22, [2] = 23 })[kind] end
				local key = grid .. ":" .. math.round(x2 * 2) .. ":" .. math.round(z2 * 4)
				TOPS[key] = top
				cols[#cols + 1] = { x2, z2, w, dpt, top, K, col, grid }
			end
			for z2 = -39, 53, 2 do for x2 = -53, 53, 2 do addCol(x2, z2, 2, 2, 0) end yb() end
			for z2 = -40.25, -53.75, -0.5 do for x2 = -53.5, 53.5, 1 do addCol(x2, z2, 1, 0.5, 1) end yb() end
			-- one column: the top and the visible part of each side (above the neighbour's top), sides cut every 16 studs (one map)
			local LIPS = {}
			mOpen()
			for _, c in ipairs(cols) do
				local x2, z2, w, dpt, top, K, col, grid = c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8]
				mRoom(64, 32, lf, "Land")
				local maps = MX and K and KMAP[K]
				local tmap, smap = maps and maps[1], maps and maps[2]
				local ctop = tmap and mCol(Color3.new(col.R * MX[tmap], col.G * MX[tmap], col.B * MX[tmap]), "t" .. tmap .. col:ToHex()) or mCol(col, col:ToHex())
				local cside = smap and mCol(Color3.new(col.R * MX[smap], col.G * MX[smap], col.B * MX[smap]), "t" .. smap .. col:ToHex()) or mCol(col, col:ToHex())
				local x0, x1, z0, z1 = (x2 - w / 2) * 4, (x2 + w / 2) * 4, (z2 - dpt / 2) * 4, (z2 + dpt / 2) * 4
				local yt, yb0 = top * 4, -1.5 * 4
				quad(Vector3.new(x0, yt, z0), Vector3.new(x1, yt, z0), Vector3.new(x1, yt, z1), Vector3.new(x0, yt, z1), UP, ctop,
					MX and { uv(tmap, 0, 0), uv(tmap, (x1 - x0) / 16, 0), uv(tmap, (x1 - x0) / 16, (z1 - z0) / 16), uv(tmap, 0, (z1 - z0) / 16) } or nil)
				-- sides: +x, -x, +z, -z with the neighbour on the same grid
				local stepx, stepz = w, dpt
				for si, n in ipairs(SIDES) do
					local nb = TOPS[grid .. ":" .. math.round((x2 + n.X * stepx) * 2) .. ":" .. math.round((z2 + n.Z * stepz) * 4)]
					local ybot = math.max(yb0, nb and nb * 4 or yb0)
					if ybot < yt then
						-- the face's corners left to right as seen from outside
						local ax, az, bx, bz
						if si == 1 then ax, az, bx, bz = x1, z1, x1, z0 elseif si == 2 then ax, az, bx, bz = x0, z0, x0, z1
						elseif si == 3 then ax, az, bx, bz = x0, z1, x1, z1 else ax, az, bx, bz = x1, z0, x0, z0 end
						local wd = math.abs(bx - ax) + math.abs(bz - az)
						local yA = yt
						while yA > ybot + 1e-3 do
							local yB = math.max(ybot, yA - 16)
							local fv0, fv1 = (yt - yA) / 16 % 1, (yt - yA) / 16 % 1 + (yA - yB) / 16
							local p1, p2, p3, p4 = Vector3.new(ax, yA, az), Vector3.new(bx, yA, bz), Vector3.new(bx, yB, bz), Vector3.new(ax, yB, az)
							quad(p1, p2, p3, p4, n, cside, MX and { uv(smap, 0, fv0), uv(smap, wd / 16, fv0), uv(smap, wd / 16, fv1), uv(smap, 0, fv1) } or nil)
							if K == 21 and MX then LIPS[#LIPS + 1] = { p1 + n * 0.02, p2 + n * 0.02, p3 + n * 0.02, p4 + n * 0.02, n, wd, fv0, fv1 } end
							yA = yB
						end
					end
				end
				yb()
			end
			mFlush(lf, "Land")
			-- the dirt under the grass lip (BlockTex layer "lip", DIRTC): an overlay with see-through pixels, a hair outside the sides
			if MX and #LIPS > 0 then
				mOpen()
				local cl = Color3.new(DIRTC.R * MX.lip, DIRTC.G * MX.lip, DIRTC.B * MX.lip)
				for _, L in ipairs(LIPS) do
					mRoom(4, 2, lf, "Lip")
					quad(L[1], L[2], L[3], L[4], L[5], mCol(cl, "lip"), { uv("lip", 0, L[7]), uv("lip", L[6] / 16, L[7]), uv("lip", L[6] / 16, L[8]), uv("lip", 0, L[8]) })
					yb()
				end
				mFlush(lf, "Lip")
			end
			publish(lf)
		end

		-- ===== the army's reserve (title-army.js buildReserve): the same lines as the title scene, still poses, merged =====
		do
			local RK = { arm = 1.0, armz = -0.28, weap = 1.38, armL = 0.3, head = -0.05 }
			local RP = { arm = 0.62, armz = -0.05, armL = 0.3, head = -0.05, spear = true }
			local RA = { arm = 0.45, armL = 1.28, head = -0.05 }
			local PTS = {}
			for t, ps in pairs({ knight = RK, archer = RA, spearman = RP }) do PTS[t] = { poseArmy(t, ps) } yb() end
			local J = function(a) return (R:NextNumber() - 0.5) * a end
			local L, ARCHS = {}, {}
			local function rsv(t, x, z, face) L[#L + 1] = { t, x, z, face } if t == "archer" then ARCHS[#ARCHS + 1] = string.format("%.2f,%.2f", x, z) end end
			-- third rank of the three knight battalions (the first two are animated by the clients)
			for _, b in ipairs({ { -19.5, 12 }, { 0, 15 }, { 19.5, 12 } }) do
				local cx, files = b[1], b[2]
				local r = 2
				for f = 0, files - 1 - (r % 2) do
					local x = cx + (f - (files - 1) / 2) * 1.12 + ((r % 2 == 1) and 0.56 or 0) + J(0.16)
					local dx = (x - cx) / (files * 0.56)
					rsv("knight", x, -5.25 + r * 1.08 + dx * dx * 0.55 + J(0.14), math.pi + J(0.16))
				end
			end
			-- third rank of the archer companies
			for _, b in ipairs({ { -25.5, 9 }, { -9, 11 }, { 9, 11 }, { 25.5, 9 } }) do
				local r = 2
				for f = 0, b[2] - 1 - (r % 2) do
					local x = b[1] + (f - (b[2] - 1) / 2) * 1.1 + ((r % 2 == 1) and 0.55 or 0) + J(0.18)
					local z = -0.45 + r * 1.05 + J(0.16)
					if not (math.abs(x - 2.8) < 2.4 and z > 1.4) then rsv("archer", x, z, math.pi + J(0.16)) end
				end
			end
			-- knights on both flanks
			for _, s in ipairs({ -1, 1 }) do
				for r = 0, 2 do
					for f = 0, 6 do rsv("knight", s * (30.2 + f * 1.12 + ((r % 2 == 1) and 0.56 or 0)) + J(0.16), -5.0 + r * 1.08 + J(0.14), math.pi + J(0.16)) end
				end
			end
			-- pike blocks
			for _, xr in ipairs({ { -31.5, -7.6 }, { 9.6, 31.5 } }) do
				for r = 0, 3 do
					local x = xr[1] + ((r % 2 == 1) and 0.56 or 0)
					while x <= xr[2] do rsv("spearman", x + J(0.2), 4.0 + r * 1.1 + J(0.18), math.pi + J(0.16)) x += 1.12 end
				end
			end
			local rf = folderOf("TitleReserve")
			rf:SetAttribute("arch", table.concat(ARCHS, ";"))
			for _, m in ipairs(L) do
				local P = PTS[m[1]]
				if P[1] then
					local S = 4 * P[3] * 1.5 * R:NextNumber(0.96, 1.04)
					mRoom(#P[1].V, #P[1].FC, rf, "Reserve")
					emit(P[1], CFrame.new(m[2] * 4, 0, m[3] * 4) * CFrame.Angles(0, math.pi - m[4], 0), Vector3.new(S, S, S), plainCol)
				end
				yb()
			end
			mFlush(rf, "Reserve")
			publish(rf)
		end

		-- ===== the near horde: each kind posed once as the title scene poses it (zPose; brutes on their knuckles), and its red eyes =====
		do
			local nf = folderOf("TitleNear")
			local ZP = { arm = 1.45, armL = 1.35, head = -0.3, legL = -0.35, legR = 0.35 }
			local BP = { body = -0.58, head = 0.42, arm = 0.95, armL = 0.15, legL = -0.35, legR = 0.35 }
			for _, kn in ipairs({ "husk", "zombie", "runner", "brute" }) do
				local PT, J, sc = poseArmy(kn, kn == "brute" and BP or ZP)
				if PT then
					mOpen()
					emit(PT, CFrame.new(), Vector3.new(1, 1, 1), plainCol)
					mFlush(nf, kn)
					-- the eyes: 0.1-tile cubes (0.4 studs at the kind's usual size), laid both ways
					if J.head then
						mOpen()
						local h = 0.2 / (4 * sc * 1.5 * 1.25)
						for _, ex in ipairs({ -0.045, 0.045 }) do
							local c = (J.head * CFrame.new(ex, 0.08, -0.097)).Position
							local P = {}
							for i = 0, 7 do P[i] = mV(c + Vector3.new((i % 2 == 0) and -h or h, (i % 4 < 2) and -h or h, (i < 4) and -h or h)) end
							for _, q in ipairs({ { 0, 1, 3, 2 }, { 4, 6, 7, 5 }, { 0, 4, 5, 1 }, { 2, 3, 7, 6 }, { 0, 2, 6, 4 }, { 1, 5, 7, 3 } }) do
								local a, b, c2, d2 = P[q[1]], P[q[2]], P[q[3]], P[q[4]]
								MW.em:AddFace(a, b, c2) MW.em:AddFace(a, c2, d2) MW.em:AddFace(a, c2, b) MW.em:AddFace(a, d2, c2)
								MW.nt += 4
							end
						end
						mFlush(nf, kn .. "_eyes", function(mp) mp.Material = Enum.Material.Neon; mp.Color = Color3.fromHex("ff3a22") end)
					end
				end
				yb()
			end
			publish(nf)
		end

		-- ===== the game's terrain props (props.json: oaks, pines, birches, rocks, gold, bushes, flowers) on that land, merged =====
		do
			local okP, bodyP = pcall(function() return HS:GetAsync("https://raw.githubusercontent.com/Naraige/naranxia/4884bbfd251e93fa7255271bc291ba9ecabb1f3e/roblox/data/props.json") end)
			local props = okP and select(2, pcall(function() return HS:JSONDecode(bodyP) end))
			if type(props) ~= "table" then props = nil warn("Naranxia props not fetched") end
			local PP = {}
			for name, g in pairs(props or {}) do
				local PT = newPT()
				local q = unb64(g.q)
				local L = table.create(g.n)
				for i = 0, g.n - 1 do L[i + 1] = ptVert(PT, Vector3.new(buffer.readi16(q, i * 6) / 1000, buffer.readi16(q, i * 6 + 2) / 1000, buffer.readi16(q, i * 6 + 4) / 1000)) end
				-- world things keep the game's axes and winding; a flat piece (petals, leaves) is seen from both sides
				local flat = math.min(g.ext[1], g.ext[2], g.ext[3]) < 0.04
				local tb, nt = unb64(g.t)
				local kb = unb64(g.k)
				for f = 0, nt // 6 - 1 do
					local a, b, c = L[buffer.readu16(tb, f * 6) + 1], L[buffer.readu16(tb, f * 6 + 2) + 1], L[buffer.readu16(tb, f * 6 + 4) + 1]
					local hx = g.pal[buffer.readu8(kb, f) + 1] or "808080"
					ptFace(PT, a, b, c, hx)
					if flat then ptFace(PT, a, c, b, hx) end
				end
				PT.c = Vector3.new(g.c[1], g.c[2], g.c[3])
				PP[name] = PT
				yb()
			end
			local function set(prefix, a, b) local S = {} for i = a, b do if PP[prefix .. i] then S[#S + 1] = PP[prefix .. i] end end return S end
			local OAK, PINE, BIRCH, ALLT = set("tree", 0, 5), set("tree", 6, 9), set("tree", 10, 12), set("tree", 0, 12)
			local ROCK, GOLD, BUSH, FLOWER = set("rock", 0, 5), set("gold", 0, 2), set("bush", 0, 2), set("flower", 0, 4)
			local TZ, FAR_KEEP = 1.5, 0.35
			local PL = {}
			local function pick(S) return S[R:NextInteger(1, math.max(1, #S))] end
			local function put(PT, x, y, z, sc)
				if not PT then return end
				local x2, y2, z2, s = proj(x, y, z)
				if x2 * x2 + z2 * z2 > RING * RING then return end
				if s < 1 and R:NextNumber() > FAR_KEEP then return end
				local k, yk = sc * s * 4, R:NextNumber(0.9, 1.15)
				local kv = Vector3.new(k, k * yk, k)
				PL[#PL + 1] = { PT, CFrame.new(x2 * 4, y2 * 4, z2 * 4) * CFrame.Angles(0, R:NextInteger(0, 3) * math.pi / 2, 0) * CFrame.new(PT.c * kv), kv, math.floor(x2 / 27) * 8 + math.floor(z2 / 27) }
			end
			-- the game's loop (14000 tries): flowers and bushes in the field, woods on the hills, rocks and gold up high
			for _ = 1, 14000 do
				yb()
				local x, z = -190 + R:NextNumber() * 380, -320 + R:NextNumber() * 365
				local az = -z
				local h, kind = cellAt(x, z)
				if h and kind ~= 3 then
					local inPlay = math.abs(x) < 26 + 0.72 * math.max(0, az) - 4 and az < 150
					local r = R:NextNumber()
					if inPlay then
						if kind == 0 and R:NextNumber() <= 0.35 then
							if r < 0.5 then put(pick(FLOWER), x, h, z, TZ) elseif r >= 0.8 and r < 0.93 then put(pick(BUSH), x, h, z, TZ) end
						end
					elseif z > 5 or (z > -14 and math.abs(x) < 34) then
						if kind == 0 and r < 0.2 then put(pick(FLOWER), x, h, z, TZ) end
					elseif kind == 2 then
						if r < 0.16 then put(pick(ROCK), x, h, z, TZ * 1.5)
						elseif r < 0.19 then put(pick(GOLD), x, h, z, TZ * 1.5)
						elseif r < 0.3 and h < 5 then put(pick(PINE), x, h, z, TZ * 1.3) end
					elseif r < 0.55 then
						local q = R:NextNumber()
						local S = (q < 0.4) and OAK or (q < 0.74) and PINE or (q < 0.88) and BIRCH or ALLT
						put(pick(S), x, h, z, TZ * (0.9 + R:NextNumber() * 0.4))
					elseif r < 0.66 then put(pick(ROCK), x, h, z, TZ)
					elseif r < 0.82 then put(pick(BUSH), x, h, z, TZ)
					else put(pick(FLOWER), x, h, z, TZ) end
				end
			end
			-- laid by 27-tile squares, so each mesh covers one patch of land (the camera skips what it does not see)
			table.sort(PL, function(a, b) return a[4] < b[4] end)
			local pf = folderOf("TitleProps")
			local bin
			for _, p in ipairs(PL) do
				if p[4] ~= bin and MW.em then mFlush(pf, "Props") end
				bin = p[4]
				mRoom(#p[1].V, #p[1].FC, pf, "Props")
				emit(p[1], p[2], p[3], plainCol)
				yb()
			end
			mFlush(pf, "Props")
			publish(pf)
		end

		-- ===== the far horde: each kind posed once as the game poses it (title-scene.js zPose), faces the army never sees dropped =====
		local KIND = {}
		local function hcull(n, nm) return n.Z > -0.25 * nm and n.Y > -0.5 * nm end
		for _, kn in ipairs({ "husk", "zombie", "runner", "brute" }) do
			local d = data[kn]
			if d then
				local hip = d.hip
				local torsoM = CFrame.new()
				local RX = { head = 0.3, arm = -1.45, armL = -1.35, legL = 0.35, legR = -0.35 }
				if kn == "brute" then
					-- knuckle-walker: bent forward from the hips, long arms down to the ground
					torsoM = CFrame.new(0, hip, 0) * CFrame.Angles(0.58, 0, 0) * CFrame.new(0, -hip, 0)
					RX = { head = -0.42, arm = -0.95, armL = -0.15, legL = 0.35, legR = -0.35 }
				end
				local PT = newPT()
				local PTL = newPT() -- LOWHORDE: the same body as one box a part, for the dead too far to show more
				local PAL = {}
				for _, m in ipairs(d.meshes) do
					if not m.hidden then
						local p = m.pos
						local M
						if m.name == "torso" then M = torsoM
						elseif m.name == "legL" or m.name == "legR" then M = CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(RX[m.name], 0, 0)
						else M = torsoM * CFrame.new(p[1], p[2], p[3]) * CFrame.Angles(RX[m.name] or 0, 0, 0) end
						local g = m.g
						local q = unb64(g.q)
						local L = table.create(g.n)
						for i = 0, g.n - 1 do
							L[i + 1] = ptVert(PT, M * Vector3.new(buffer.readi16(q, i * 6) / 1000 + g.c[1], buffer.readi16(q, i * 6 + 2) / 1000 + g.c[2], buffer.readi16(q, i * 6 + 4) / 1000 + g.c[3]))
						end
						local tb, nt = unb64(g.t)
						local kb = unb64(g.k)
						for f = 0, nt // 6 - 1 do
							-- the army and every camera stand on +z: no back faces, no under faces
							ptFace(PT, L[buffer.readu16(tb, f * 6) + 1], L[buffer.readu16(tb, f * 6 + 2) + 1], L[buffer.readu16(tb, f * 6 + 4) + 1], g.pal[buffer.readu8(kb, f) + 1] or "808080", hcull)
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
					end
				end
				for _, hx in ipairs(PT.FC) do if not PAL[hx] then PAL[hx] = Color3.fromHex(hx) end end
				for _, hx in ipairs(PTL.FC) do if not PAL[hx] then PAL[hx] = Color3.fromHex(hx) end end
				KIND[kn] = { PT = PT, PTL = PTL, PAL = PAL, sc = d.sc or 1.35 }
				yb()
			end
		end
		-- the game's horde (same draw): kinds by share, depth^0.62 to 130 tiles, the field widening; only the part past 40 tiles
		-- and inside the drawn ring is baked here (the near part is drawn one by one by the client, with its sway)
		local SHARE = { { "husk", 0.4 }, { "zombie", 0.42 }, { "runner", 0.12 }, { "brute", 0.06 } }
		local bins, order = {}, {}
		for i = 1, 1500 do
			local roll, kn, acc = R:NextNumber(), "zombie", 0
			for _, kk in ipairs(SHARE) do acc += kk[2] if roll <= acc then kn = kk[1] break end end
			local z = -12 - (R:NextNumber() ^ 0.62) * 130
			local x = (R:NextNumber() * 2 - 1) * (26 + -z * 0.7)
			if z < -FAR0 and KIND[kn] then
				local x2, y2, z2, s = proj(x, R:NextNumber() * 0.16, z)
				if x2 * x2 + z2 * z2 < RING * RING then
					local key = math.floor(x2 / 12) .. ":" .. math.floor(z2 / 7)
					if not bins[key] then bins[key] = {} table.insert(order, key) end
					local dist = math.sqrt((x - EX) ^ 2 + (z - EZ) ^ 2)
					table.insert(bins[key], { k = kn, zt = z, x = x2, y = y2, z = z2, s = s, ry = R:NextNumber(-0.35, 0.35) + (x > 0 and 0.04 or -0.04),
						sc = KIND[kn].sc * 1.5 * 1.25 * R:NextNumber(0.92, 1.08), fog = fogK(dist) - fogK(dist * s) })
				end
			end
		end
		local hf = folderOf("TitleHorde")
		-- colours mixed toward the title fog by what the true distance would have added (quantised, shared per block)
		local FQ, FPAL = 0, nil
		local function fogCol(hx)
			local t = MW.col[FQ]
			if not t then t = {} MW.col[FQ] = t end
			local id = t[hx]
			if not id then id = MW.em:AddColor(FPAL[hx]:Lerp(FOG, FQ / 20), 1) t[hx] = id end
			return id
		end
		-- ONEWRITER: every bin into the same writer (a mesh is finished only when full), the blocks first, then the eyes
		mOpen()
		for _, key in ipairs(order) do
			local list = bins[key]
			for _, z in ipairs(list) do
				local K = KIND[z.k]
				local P = (z.zt < -62) and K.PTL or K.PT -- LOWHORDE: boxes past 62 tiles (four in five of the far horde)
				mRoom(#P.V, #P.FC, hf, "Block")
				-- game instance: T(x, bob, z) * Ry(ry) * S(sc), then brought nearer by s (tiles -> studs x4)
				local k4 = z.sc * z.s * 4
				FQ, FPAL = math.floor(math.clamp(z.fog, 0, 1) * 20 + 0.5), K.PAL
				emit(P, CFrame.new(z.x * 4, z.y * 4, z.z * 4) * CFrame.Angles(0, z.ry, 0), Vector3.new(k4, k4, k4), fogCol)
				yb()
			end
		end
		mFlush(hf, "Block")
		-- the red eyes of the blocks (title-scene.js titleEyes: points 0.26 = cubes of 0.1 tile, at 0.597 x sc up, 0.112 x sc ahead)
		mOpen()
		for _, key in ipairs(order) do
			local list = bins[key]
			for _, z in ipairs(list) do
				local cy, sy = math.cos(z.ry), math.sin(z.ry)
				local h = 0.05 * z.s * 4
				mRoom(16, 96, hf, "Eyes", function(mp) mp.Material = Enum.Material.Neon; mp.Color = Color3.fromHex("ff3a22") end)
				for _, ex in ipairs({ -0.045, 0.045 }) do
					local lx, lz = ex * z.sc, 0.112 * z.sc
					local c = Vector3.new(z.x + (lx * cy + lz * sy) * z.s, z.y + 0.597 * z.sc * z.s, z.z + (-lx * sy + lz * cy) * z.s) * 4
					local P = {}
					for i = 0, 7 do
						P[i] = mV(c + Vector3.new((i % 2 == 0) and -h or h, (i % 4 < 2) and -h or h, (i < 4) and -h or h))
					end
					-- six faces, laid both ways (no winding to get wrong on a speck of light)
					for _, q in ipairs({ { 0, 1, 3, 2 }, { 4, 6, 7, 5 }, { 0, 4, 5, 1 }, { 2, 3, 7, 6 }, { 0, 2, 6, 4 }, { 1, 5, 7, 3 } }) do
						local a, b, c2, d2 = P[q[1]], P[q[2]], P[q[3]], P[q[4]]
						MW.em:AddFace(a, b, c2) MW.em:AddFace(a, c2, d2) MW.em:AddFace(a, c2, b) MW.em:AddFace(a, d2, c2)
						MW.nt += 4
					end
				end
			end
		end
		mFlush(hf, "Eyes", function(mp) mp.Material = Enum.Material.Neon; mp.Color = Color3.fromHex("ff3a22") end)
		publish(hf)
		workspace:SetAttribute("TB_done", os.clock())
	end
	local root = Instance.new("Folder")
	root.Name = "UnitTpl"
	local NXF = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
	-- TITLEFIRST: the men of the title scene are built first and shown at once (the menu waits on them); the rest once the island is made
	local ORDER = {}
	local FIRST = { knight = 1, archer = 2, bannerman = 3, king = 4, guard = 5, zombie = 6, husk = 7, runner = 8, brute = 9, captain = 10 }
	for t in pairs(data) do table.insert(ORDER, t) end
	table.sort(ORDER, function(a, b) return (FIRST[a] or 99) < (FIRST[b] or 99) end)
	root.Parent = NXF
	-- the title bake starts at once, beside the title's men (it needs only the decoded models)
	task.spawn(function()
		titleBaked = true
		local okB, errB = pcall(titleBake, data)
		if not okB then warn("Naranxia title bake: " .. tostring(errB)) end
	end)
	for _, t in ipairs(ORDER) do
		local d = data[t]
		if not FIRST[t] then
			while workspace:GetAttribute("MapBusy") or not workspace:FindFirstChild("VoxelWorld") do task.wait(0.25) end
		end
		local okT, err = pcall(function()
			local f = Instance.new("Folder")
			f.Name = t
			f:SetAttribute("sc", d.sc) f:SetAttribute("hip", d.hip)
			-- MESHPAR: the meshes of a title type are built at the same time (each waits on the asset service), then laid in order
			local built = table.create(#d.meshes)
			if FIRST[t] then
				local left, me, bad = #d.meshes, coroutine.running(), nil
				for i, m in ipairs(d.meshes) do
					task.spawn(function()
						local okM, r = pcall(buildMesh, m.g)
						if okM then built[i] = r else bad = bad or r end
						left -= 1
						if left == 0 and coroutine.status(me) == "suspended" then task.spawn(me) end
					end)
				end
				if left > 0 then coroutine.yield() end
				if bad then error(bad) end
			else
				for i, m in ipairs(d.meshes) do built[i] = buildMesh(m.g) task.wait() end
			end
			for i, m in ipairs(d.meshes) do
				local mp = built[i]
				mp.Name = m.name
				mp:SetAttribute("i", i)
				mp:SetAttribute("parent", m.parent)
				mp:SetAttribute("pos", Vector3.new(m.pos[1], m.pos[2], m.pos[3]))
				if m.rot then mp:SetAttribute("rot", Vector3.new(m.rot[1], m.rot[2], m.rot[3])) end
				mp:SetAttribute("c", Vector3.new(m.g.c[1], m.g.c[2], m.g.c[3]))
				if m.hidden then mp:SetAttribute("hidden", true) end
				mp.Parent = f
			end
			f.Parent = root
			workspace:SetAttribute("UM_" .. t, os.clock())
		end)
		if not okT then warn("Naranxia unit model " .. t .. ": " .. tostring(err)) end
	end
	root:SetAttribute("Done", true)
end)
function kingSay(s, t) pcall(function() game:GetService("ReplicatedStorage").Naranxia.Fx:FireAllClients("ksay", s, t or 3.5) end) end
WAVELOSS = 0
GSPEED, GPAUSED = 1, false
-- HEROMODE (revamp "Heroes of the bastion"): every player is one unit, the kingdom runs itself, a session ends when the castle falls.
-- The module NaranxiaBastion holds the new logic (BASTION, set at the end of this script).
HEROMODE = true
--!nocheck
-- Naranxia (Roblox port): server. One shared kingdom for every player (co-op), lockstep-free authoritative simulation at 10 Hz.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
Players.CharacterAutoLoads = false
local NX = RS:WaitForChild("Naranxia")
local CFG = require(NX:WaitForChild("Config"))
local Mo = require(SSS:WaitForChild("NaranxiaModels"))
local VR = require(SSS:WaitForChild("NaranxiaVoxel"))
PR = require(SSS:WaitForChild("NaranxiaProps"))
local HS = game:GetService("HttpService")
do
	local base = "https://raw.githubusercontent.com/Naraige/naranxia/4884bbfd251e93fa7255271bc291ba9ecabb1f3e/roblox/data/"
	local ok, body = pcall(function() return HS:GetAsync(base .. "models.json") end)
	if ok then VR.load(HS:JSONDecode(body)) else warn("Naranxia models not loaded: " .. tostring(body)) end
	-- BLOCKTEX: the 16 x 16 grey maps of the game's block textures, drawn by the clients over the near blocks
	task.spawn(function()
		-- v2 maps (roblox/data/hd-texture/blocktex64.json): shade x top value per map, ground maps 4 x 4 blocks with the game's per-block brightness
		local okT, bodyT = pcall(function() return HS:GetAsync(base .. "hd-texture/blocktex64.json") end)
		if okT then
			local v = Instance.new("StringValue")
			v.Name = "BlockTex"
			v.Value = bodyT
			v.Parent = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
		else warn("Naranxia block textures not loaded: " .. tostring(bodyT)) end
	end)
	local ok2, body2 = pcall(function() return HS:GetAsync(base .. "unitskins.json") end)
	if ok2 then
		Mo.SK = HS:JSONDecode(body2)
		local sv = NX:FindFirstChild("UnitSkins") or Instance.new("StringValue")
		sv.Name = "UnitSkins"; sv.Value = body2; sv.Parent = NX
	else warn("Naranxia unit skins not loaded: " .. tostring(body2)) end
end
local Cmd, Fx, State = NX.Cmd, NX.Fx, NX.State
-- RULES: the game's numbers (roblox/data/rules.json, exported from gameplay/rules.js) laid over Config, then handed to the clients
do
	local base = "https://raw.githubusercontent.com/Naraige/naranxia/4884bbfd251e93fa7255271bc291ba9ecabb1f3e/roblox/data/"
	local ok, body = pcall(function() return HS:GetAsync(base .. "rules.json") end)
	if ok then
		local okD, D = pcall(function() return HS:JSONDecode(body) end)
		if okD and require(NX:WaitForChild("NaranxiaRules")).apply(CFG, D) then
			local sv = NX:FindFirstChild("RulesJson") or Instance.new("StringValue")
			sv.Name = "RulesJson"; sv.Value = body; sv.Parent = NX
		else warn("Naranxia rules unreadable") end
	else warn("Naranxia rules not loaded: " .. tostring(body)) end
end
local U, B = CFG.UNITS, CFG.BUILD

-- (the game is in English only: no translation table is loaded, no language is stored)
State:SetAttribute("Ready", false)
State:SetAttribute("Phase", "loading")
State:SetAttribute("Banner", "Generating the island...")

-- ===== world (the Naranxia island generator) =====
local MapGen = require(SSS:WaitForChild("MapGenerator"))
-- the kingdom is kept between sessions (DataStore): same island seed, buildings, army, resources, research, wave, King
local DSS = game:GetService("DataStoreService")
local KStore
pcall(function() KStore = DSS:GetDataStore("NaranxiaKingdom") end)
SAVED = nil
if KStore then
	local ok, v = pcall(function() return KStore:GetAsync("main") end)
	if ok then SAVED = v else warn("Naranxia save not loaded: " .. tostring(v)) end
end
if HEROMODE then SAVED = nil end -- a session is never carried over: no kingdom is restored
SEED = (SAVED and SAVED.seed) or math.random(1, 999999)
-- TITLEFIRST: the men of the title scene are built before the island (the menu shows them; the island is needed only after Play): up to 8 s
do
	local t0 = os.clock()
	while os.clock() - t0 < 8 do
		local tp = NX:FindFirstChild("UnitTpl")
		if tp and #tp:GetChildren() >= 10 then break end
		task.wait(0.1)
	end
end
State:SetAttribute("Seed", SEED % 1000000)
local okGen, errGen = pcall(MapGen.generate, SEED)
if not okGen then warn("MapGenerator: " .. tostring(errGen)) end
-- FLOWERS: the game's meadow plants (flowers, tufts, bushes, mushrooms, stumps, stones, ferns) as its own models, one per tile (NaranxiaProps)
task.spawn(function()
	local vwf = workspace:FindFirstChild("VoxelWorld")
	if vwf then PR.scatter(vwf, 2400) end
end)
local vw = workspace:WaitForChild("VoxelWorld", 120)
local sp = workspace:FindFirstChildOfClass("SpawnLocation")
local CX, CZ = 0, 0
if sp then CX, CZ = sp.Position.X, sp.Position.Z; sp.Transparency = 1; sp.CanCollide = false; for _, d in ipairs(sp:GetChildren()) do if d:IsA("Decal") then d:Destroy() end end end

local GF = workspace:FindFirstChild("Game")
if GF then GF:Destroy() end
GF = Instance.new("Folder"); GF.Name = "Game"; GF.Parent = workspace
local function sub(n) local f = Instance.new("Folder"); f.Name = n; f.Parent = GF; return f end
local FU, FS, FN, FP = sub("Units"), sub("Structures"), sub("Nodes"), sub("Portals")

local gp = RaycastParams.new()
gp.FilterType = Enum.RaycastFilterType.Include
gp.FilterDescendantsInstances = { vw }
local gcache = {}
local function groundY(x, z)
	-- NaN, infinite or far-away points have no ground (they also broke the cache key)
	if not (x > -1e6 and x < 1e6 and z > -1e6 and z < 1e6) then return nil end
	local k = (math.floor(x / 4) + 20000) * 40000 + (math.floor(z / 4) + 20000)
	local v = gcache[k]
	if v == nil then
		local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1400, 0), gp)
		v = r and r.Position.Y or false
		gcache[k] = v
	end
	return v or nil
end
local CY = groundY(CX, CZ) or 50
-- a flow field toward the castle over the walkable land (8-stud cells, steps the units can climb), so the horde finds its way round cliffs
local FLOW, FLOWH, FLOWREADY = {}, {}, false
local FC, FR = 8, 220
-- FLOWNB: neighbour offsets built once (they were new tables on every step), same order as before
FLOW4 = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
FLOW8 = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }
local function fkey(i, j) return (i + FR) * (2 * FR + 1) + (j + FR) end
local function fcell(x, z) return math.floor((x - CX) / FC + 0.5), math.floor((z - CZ) / FC + 0.5) end
local function fh(i, j)
	local k = fkey(i, j)
	local v = FLOWH[k]
	if v == nil then v = groundY(CX + i * FC, CZ + j * FC) or false; FLOWH[k] = v end
	return v
end
function buildFlow()
	-- FLOWGEN: a newer run (the kingdom founded elsewhere) replaces an older one still at work
	FLOWGEN = (FLOWGEN or 0) + 1
	local gen = FLOWGEN
	FLOW, FLOWH, FLOWREADY = {}, {}, false
	local FLOW = FLOW
	local qi, qj, head = {}, {}, 1
	local ci, cj = fcell(CX, CZ)
	local R = math.ceil(((castleRef and castleRef()) and castleRef().half or 40) / FC) + 1
	for i = ci - R, ci + R do for j = cj - R, cj + R do FLOW[fkey(i, j)] = 0; qi[#qi + 1] = i; qj[#qj + 1] = j; fh(i, j) end end
	local steps = 0
	local fT = os.clock() -- SOFTFLOW: about 4 ms of work per frame (1500 steps at once were a hitch on every frame of the loading)
	while head <= #qi do
		local i, j = qi[head], qj[head]
		head += 1
		if gen ~= FLOWGEN then return end
		local d = FLOW[fkey(i, j)] or 0
		local h0 = fh(i, j)
		for _, o in ipairs(FLOW4) do
			local a, b = i + o[1], j + o[2]
			if math.abs(a) <= FR and math.abs(b) <= FR then
				local k = fkey(a, b)
				if FLOW[k] == nil then
					local h = fh(a, b)
					if h and h0 and math.abs(h - h0) <= 8.5 then FLOW[k] = d + 1; qi[#qi + 1] = a; qj[#qj + 1] = b end
				end
			end
		end
		steps += 1
		if steps % 32 == 0 and os.clock() - fT > 0.004 then task.wait() fT = os.clock() end
	end
	if gen ~= FLOWGEN then return end
	FLOWREADY = true
end
local function flowStep(u)
	if not FLOWREADY then return nil end
	local i, j = fcell(u.x, u.z)
	local k = fkey(i, j)
	local d = FLOW[k]
	local best, bi, bj = d or 1e9, nil, nil
	for _, o in ipairs(FLOW8) do
		local v = FLOW[fkey(i + o[1], j + o[2])]
		if v and v < best then best, bi, bj = v, i + o[1], j + o[2] end
	end
	if bi then return CX + bi * FC, CZ + bj * FC end
	-- off the field (thrown off a ledge, spawned on a shelf): head for the nearest cell of the field
	if not d then
		for r = 1, 8 do
			local bb, bx, bz = 1e9, nil, nil
			for di = -r, r do for dj = -r, r do
				if math.abs(di) == r or math.abs(dj) == r then
					local v = FLOW[fkey(i + di, j + dj)]
					if v and v < bb then bb, bx, bz = v, i + di, j + dj end
				end
			end end
			if bx then return CX + bx * FC, CZ + bz * FC end
		end
	end
	return nil
end

-- ===== state =====
local res, done = {}, {}
local units, structs, nodes, portals = {}, {}, {}, {}
local nextId = 0
local wave, phase, timer = 0, "rest", CFG.FIRST_WAVE
local researching, researchT = nil, 0
local spawned, kills = 0, 0
local lanes = {}
local castle
local function newId() nextId += 1; return nextId end
-- msg(key, ...): the game's English text, {0} {1} filled by the client before NaranxiaLang translates it
-- sound cue for clients (NaranxiaSound plays the game's snd(name) at pos; no pos = heard everywhere)
SFXT = {} -- the client plays one sound of a name per 50 ms at most (game snd() gap): no need to send more
function sfx(n, p) local c = os.clock() if c - (SFXT[n] or -1) < 0.05 then return end SFXT[n] = c if typeof(p) == "Vector3" and NET and NET.near(p.X, p.Z, 600, "sfx", n, p) then return end Fx:FireAllClients("sfx", n, p) end
BQS = { "chop", "stone", "build" } -- building quarters: frame of wood, stone, roof (game: simulation.js)
KSFX = { cry = { "horn", "kingcry" }, charge = { "kingcharge" }, heal = { "horn" }, iron = { "horn" }, arms = { "horn" }, rmp = { "build" } }
local function msg(t, ...) Fx:FireAllClients("msg", t, ...) end
local function banner(t, t2) State:SetAttribute("Banner", t); State:SetAttribute("Banner2", t2 or ""); Fx:FireAllClients("banner", t, t2 or "") end
local function afford(c) for k, v in pairs(c or {}) do if (res[k] or 0) < v then return false end end; return true end
local function pay(c) for k, v in pairs(c or {}) do res[k] -= v end end
local function gain(c, mul) for k, v in pairs(c or {}) do res[k] = (res[k] or 0) + v * (mul or 1) end end

-- ===== resource nodes =====
-- PROPS: a node drawn with the game's own model (NaranxiaProps), laid on the tile grid as the game lays it: a tree on a tile centre,
-- a deposit (2 x 2 tiles) on a tile corner at the lowest of its four tiles; no turn (the game's blocks keep their faces); nil until built
function propNode(kind, x, z, sp)
	local m = PR.node(kind, sp)
	if not m then return nil end
	local y
	if kind == "w" then
		x, z = math.floor(x / 4) * 4 + 2, math.floor(z / 4) * 4 + 2
		y = groundY(x, z)
	else
		x, z = math.floor(x / 4 + 0.5) * 4, math.floor(z / 4 + 0.5) * 4
		for i = -1, 1, 2 do for j = -1, 1, 2 do local g = groundY(x + i * 2, z + j * 2) if g and (not y or g < y) then y = g end end end
	end
	if not y then m:Destroy() return nil end
	m:PivotTo(CFrame.new(x, y, z))
	m:SetAttribute("Mesh", true)
	PR.clearDecor(x, z, kind == "w" and 2 or 4)
	return m, x, z
end
local function addNode(kind, x, z, sp)
	local m, px, pz = propNode(kind, x, z, sp)
	if m then
		x, z = px, pz
	else
		local y = groundY(x, z)
		if not y then return end
		m = Mo.node(kind)
		m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.random() * 6.28, 0))
	end
	local id = newId()
	m:SetAttribute("Id", id); m:SetAttribute("Kind", "Node"); m:SetAttribute("Res", kind)
	local amt = (kind == "w") and 60 or 150
	m:SetAttribute("Amount", amt)
	m.Parent = FN
	nodes[id] = { id = id, kind = kind, x = x, z = z, amt = amt, r = (kind == "w") and 1.5 or 3.5, m = m }
end
local function clearNear(x, z, r)
	for _, n in pairs(nodes) do if (n.x - x) ^ 2 + (n.z - z) ^ 2 < r * r then return false end end
	return true
end
local function spawnNodes()
	for _, n in pairs(nodes) do n.m:Destroy() end
	nodes = {}
	local rng = Random.new()
	-- MEADOW: the heart around the castle stays open (game world/terrain.js: no grove within CHALF + 16 tiles), groves beyond
	local OPEN = 104
	local function farOK(x, z) return math.max(math.abs(x - CX), math.abs(z - CZ)) > OPEN end
	for _ = 1, 22 do
		local a, d = rng:NextNumber() * 6.28, rng:NextNumber(130, 600)
		local sp = PR.groveSp() -- one species per grove, as the game's woods come in patches
		local fx, fz = CX + math.cos(a) * d, CZ + math.sin(a) * d
		for _ = 1, 9 do
			local x, z = fx + rng:NextNumber(-28, 28), fz + rng:NextNumber(-28, 28)
			if farOK(x, z) and clearNear(x, z, 7) then addNode("w", x, z, sp) end
		end
	end
	for _ = 1, 40 do
		local a, d = rng:NextNumber() * 6.28, rng:NextNumber(130, 650)
		local x, z = CX + math.cos(a) * d, CZ + math.sin(a) * d
		if farOK(x, z) and clearNear(x, z, 16) then addNode("s", x, z) end
	end
	for _ = 1, 20 do
		local a, d = rng:NextNumber() * 6.28, rng:NextNumber(140, 650)
		local x, z = CX + math.cos(a) * d, CZ + math.sin(a) * d
		if farOK(x, z) and clearNear(x, z, 16) then addNode("g", x, z) end
	end
	-- the starter deposits (game: starterTiles): gold, stone and a grove of five trees, a little way out from the castle wall
	local ga, ssp = rng:NextNumber() * 6.283, PR.groveSp()
	for k, g in ipairs({ { "g", 3 }, { "s", 3 }, { "w", 5 } }) do
		local ang = ga + (k - 1) * 2.094
		local r = 74
		local bx, bz = CX + math.cos(ang) * r, CZ + math.sin(ang) * r
		local tx, tz = -math.sin(ang), math.cos(ang)
		for i = 1, g[2] do
			-- spaced so that, once on the tile grid, no two trees share a tile and no two deposits overlap
			local o = (i - (g[2] + 1) / 2) * ((g[1] == "w") and 6 or 12)
			local x, z = bx + tx * o + math.cos(ang) * ((i % 2) * 3), bz + tz * o + math.sin(ang) * ((i % 2) * 3)
			addNode(g[1], x, z, ssp)
		end
	end
end
local function removeNode(n) nodes[n.id] = nil; n.m:Destroy() end
-- PROPS: nodes laid before the prop meshes were built take the game's models once they are
PR.onReady(function()
	for _, n in pairs(nodes) do
		if n.m.Parent and not n.m:GetAttribute("Mesh") then
			local m, px, pz = propNode(n.kind, n.x, n.z)
			if m then
				for k, v in pairs(n.m:GetAttributes()) do m:SetAttribute(k, v) end
				m.Parent = FN
				n.m:Destroy()
				n.m, n.x, n.z = m, px, pz
			end
		end
	end
end)

-- ===== structures =====
local function structHp(t)
	local d = B[t]
	return d.hp
end
local function addStruct(t, x, z, y, built, rot, tier)
	local d = B[t]
	local S = d.size * 4
	tier = tier or 0
	local key = d.model
	local vr = d.variants and math.random(0, d.variants - 1) or 0
	if d.variants then key = t .. ":" .. tier .. ":" .. vr elseif key then key = key:gsub("^([%w]+):%d", "%1:" .. tier) end
	local m = (key and VR.build(key)) or Mo.building(t, S)
	m.Name = t
	local id = newId()
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, (rot or 0) * math.pi / 2, 0))
	PR.clearDecor(x, z, S / 2) -- the plants under a new building go, as the game rebuilds its props round it
	local s = { id = id, t = t, rot = rot or 0, tier = tier, vr = vr, x = x, z = z, y = y, half = S / 2, hp = structHp(t), max = structHp(t), built = built and 1 or 0, m = m, queue = {}, qt = 0, cd = 0, pt = 0 }
	m:SetAttribute("Id", id); m:SetAttribute("Kind", "Building"); m:SetAttribute("Type", t)
	if tier == 0 and d.fort then s.max = math.floor(s.max * 0.5); s.hp = s.max end
	m:SetAttribute("Tier", tier)
	m:SetAttribute("HP", s.hp); m:SetAttribute("MaxHP", s.max); m:SetAttribute("Built", s.built); m:SetAttribute("Queue", "")
	if not built then Mo.setBuilt(m, 0) end
	m.Parent = FS
	structs[id] = s
	SGEN = (SGEN or 0) + 1
	return s
end
local gameOver
local function damageStruct(s, dmg)
	if not structs[s.id] then return end
	if done.bastion then dmg *= 0.72 end
	-- ALERT: the last attacked spot, at most once a second (game ALERTS, the Tab key)
	if os.clock() - (ALERTT or 0) > 1 then ALERTT = os.clock() State:SetAttribute("Alert", Vector3.new(s.x, s.y, s.z)) end
	s.hp -= dmg
	SHP(s)
	if s.hp <= 0 then
		structs[s.id] = nil
		s.m:Destroy()
		sfx("crumble", Vector3.new(s.x, s.y, s.z))
		if s ~= castle and not ({ wall = true, gate = true, tower = true, path = true, trap = true, spikes = true })[s.t] then LOSST = os.clock() end -- morale (players.js)
		if s == castle then gameOver() else msg("Your {0} was destroyed", B[s.t].name:lower()) end
	end
end
local function canPlace(t, x, z)
	local S = B[t].size * 4
	local h = S / 2
	local lo, hi = 1e9, -1e9
	for i = -2, 2 do for j = -2, 2 do
		local y = groundY(x + i * h / 2.2, z + j * h / 2.2)
		if not y then return false end
		lo, hi = math.min(lo, y), math.max(hi, y)
	end end
	if hi - lo > math.max(8.5, S * 0.16) then return false end
	for _, s in pairs(structs) do if math.abs(s.x - x) < s.half + h - 0.1 and math.abs(s.z - z) < s.half + h - 0.1 then return false end end
	for _, n in pairs(nodes) do if math.abs(n.x - x) < h + n.r and math.abs(n.z - z) < h + n.r then return false end end
	return true, (hi - lo > 1) and (lo + (hi - lo) * 0.6) or lo, lo
end

-- ===== units =====
local function unitHpMul(t, team)
	-- armour no longer adds life: it cuts the damage taken (damageUnit), as in the game
	return 1
end
local NXR = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
-- NETSNAP (hd-perf3): the units' moves, life, blows and walking flag reach the clients in NaranxiaNet's packets (ServerScriptService
-- .NaranxiaNet, set below as NET); each helper falls back to the old attribute when the module is missing, off (workspace NetSnap =
-- false) or has failed. Globals: the main chunk has no room for locals.
function UHP(u) if not (NET and NET.hp(u)) then u.m:SetAttribute("HP", math.max(0, math.floor(u.hp))) end end
function UATK(u, s)
	u.ak = (u.ak or 0) + 1
	if s ~= nil then u.as = s end
	if NET and NET.touch(u) then return end
	if s ~= nil then u.m:SetAttribute("AtkS", s) end
	u.ak = math.max(u.ak, (u.m:GetAttribute("Atk") or 0) + 1)
	u.m:SetAttribute("Atk", u.ak)
end
function UWALK(u, mv)
	u.aW = mv
	if NET and NET.touch(u) then return end
	u.m:SetAttribute("W", mv)
end
-- a building's life is written twice a second at most (the dead strike a wall many times a second)
function SHP(s) if not (NET and NET.shp(s)) then s.m:SetAttribute("HP", math.max(0, math.floor(s.hp))) end end
-- a ring or a sound at a spot goes to the players near it only
function RING(p, k) if not (NET and NET.near(p.X, p.Z, 600, "ring", p, k)) then Fx:FireAllClients("ring", p, k) end end
-- ONEROOT: the parts of a dragon or an animal are welded to its root part: a move is one CFrame on the wire, not one a part, and a
-- client can move the whole body by its root (workspace ModelWeld = false: every part anchored, as before)
function WELDM(m)
	local root = m.PrimaryPart
	if not root or workspace:GetAttribute("ModelWeld") == false then return false end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root; w.Part1 = p; w.Parent = p
			p.Anchored = false; p.Massless = true
		end
	end
	return true
end
local function spawnUnit(t, x, z, team, hpMul)
	local d = U[t]
	local m = Mo.unit(t, d)
	-- ONEBOX: once the clients draw every unit from the game's own models, the server keeps one box per unit (its hit box);
	-- six parts moved ten times a second for each of hundreds of units was most of the network and server cost
	if NXR:FindFirstChild("UnitTpl") and NXR.UnitTpl:FindFirstChild(t) then
		local piv = m:GetPivot()
		local cf, sz = m:GetBoundingBox()
		local body = m:FindFirstChild("Body")
		if body then
			for _, p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p ~= body then p:Destroy() end end
			body.Size = sz
			body.CFrame = cf
			body.Transparency = 1
			m.PrimaryPart = body
			body.PivotOffset = body.CFrame:ToObjectSpace(piv)
		end
	end
	local id = newId()
	local hp = d.hp * (hpMul or 1) * unitHpMul(t, team)
	local u = { id = id, t = t, d = d, team = team, x = x, z = z, y = groundY(x, z) or CY, hp = hp, max = hp, m = m, cd = 0, scan = 0, face = 0, carry = 0, work = 0, job = (t == "peasant") and "w" or nil }
	m:SetAttribute("Id", id); m:SetAttribute("Kind", "Unit"); m:SetAttribute("Type", t); m:SetAttribute("Team", team)
	m:SetAttribute("HP", math.floor(hp)); m:SetAttribute("MaxHP", math.floor(hp))
	m:PivotTo(CFrame.new(x, u.y, z))
	if NET then NET.new(u) end -- NETSNAP: its slot in the packets, written on the model before it replicates
	m.Parent = FU
	units[id] = u
	if team ~= "zombie" and PLIST then PLIST[#PLIST + 1] = u end
	return u
end
local function kill(u)
	if not units[u.id] then return end
	units[u.id] = nil
	u.m:Destroy()
	if u.team ~= "zombie" or phase == "wave" then sfx("die", Vector3.new(u.x, u.y, u.z)) end
	-- HERO: a fallen hero comes back (NaranxiaBastion); the kingdom lost no man
	if u.owner then if BASTION then BASTION.died(u) end return end
	if u.team == "player" and achLost then achLost() end
	if u.team == "player" and GST then GST.lost += 1 end
	if u.team == "player" and u.t ~= "militia" then WAVELOSS += 1 end
	if u.team == "zombie" and GST then local k = (u.lastBy == "tower" or u.lastBy == "cannon") and "Towers and cannons" or (u.lastBy and U[u.lastBy] and U[u.lastBy].name) or "other"; GST.by[k] = (GST.by[k] or 0) + 1; GST.wave[wave] = (GST.wave[wave] or 0) + 1 end
	if u.team == "zombie" then
		kills += 1
		if HDEAD then HDEAD(u) end -- HERO (NaranxiaHeroKit.zdead): the xp of the heroes who had a hand in it
		if kingXpKill and phase ~= "rest" then pcall(kingXpKill, u) end
		if u.lastDragon then u.lastDragon.k = (u.lastDragon.k or 0) + 1 end
		if math.random(25) == 1 then res.g += 8 + math.round(wave * 1.5) end
	elseif u.t == "king" then
		if achLost then achLost() end
		banner("KING NARAIGE HAS FALLEN", "His royal guard fights on")
	end
end
local function damageUnit(u, dmg)
	if not units[u.id] then return end
	u.ftT = os.clock()
	if u.ironT and u.ironT > os.clock() then dmg *= 0.7 end
	if u.t == "king" and KT_HAS and KT_HAS(5) then dmg *= 0.8 end
	if u.statue then dmg *= 0.85 end
	if u.team == "player" then dmg *= (done.plate and 0.78 or 1) * (done.mail and 0.85 or 1) * ((u.cryT and u.cryT > os.clock() and u.cryW) or 1) end
	if HDMG then dmg = HDMG(u, dmg) end -- HERO (NaranxiaHeroKit.take): marks, wards, shields, a hero's armour and guard
	u.hp -= dmg
	UHP(u)
	if u.hp <= 0 then kill(u) end
end
local function pop()
	local n = 0
	-- game popOf: cannon and King 2, guard 0, everyone else 1
	for _, u in pairs(units) do if u.team == "player" then n += ((u.t == "guard" or u.owner) and 0) or ((u.t == "king" or u.t == "cannon") and 2) or 1 end end -- heroes take no room
	return n
end
local function popMax()
	local n = CFG.POPBASE
	for _, s in pairs(structs) do if s.built >= 1 then if s.t == "house" then n += CFG.POPHOUSE elseif s.t == "granary" then n += 4 end end end
	return math.min(CFG.POPMAX, n)
end

-- movement on the voxel island; zombies are stopped by structures and attack them
local SGRID, SGRIDT = {}, -1
local function sgridBuild()
	SGRID = {}
	for _, s in pairs(structs) do
		local r = s.half + 3
		for i = math.floor((s.x - r) / 32), math.floor((s.x + r) / 32) do
			for j = math.floor((s.z - r) / 32), math.floor((s.z + r) / 32) do
				local k = i * 100000 + j
				local l = SGRID[k]
				if not l then l = {} SGRID[k] = l end
				l[#l + 1] = s
			end
		end
	end
end
local function blockedBy(u, nx, nz)
	-- SGEN: the grid is rebuilt only when a building was added (removed ones are skipped below), not ten times a second
	if (SGEN or 0) ~= SGRIDT then SGRIDT = SGEN or 0 sgridBuild() end
	local l = SGRID[math.floor(nx / 32) * 100000 + math.floor(nz / 32)]
	if not l then return nil end
	local r = u.d.r
	for _, s in ipairs(l) do
		if structs[s.id] and math.abs(nx - s.x) < s.half + r and math.abs(nz - s.z) < s.half + r then return s end
	end
end
-- FORTNAV (game world/traversal.js solid() and world/pathfinding.js): our units cannot walk through walls, towers or the posts of a gate,
-- and pass through a gate's opening (the dead are kept out of it by blockedBy). The fortifications lie on a grid of 4-stud cells, built again
-- only when a building is added or a fortification is found gone; a unit whose straight way is cut follows an A* path of cells.
-- Globals only (FNAV): the server's main chunk is at its 200 local limit.
do
	local N = { n = 0, ver = 0, gen = -1, dirty = false, bud = 0, bt = 0 }
	FNAV = N
	local G = {} -- cell key -> the fortification standing on it
	local FORT = { wall = 1, tower = 1, tower1 = 1, gate = 2, gate2 = 2 }
	local C, R, OFF = 4, 1.2, 40000
	local function key(i, j) return (i + OFF) * 80000 + (j + OFF) end
	-- every cell a fortification covers; a gate leaves its opening free (one cell wide, two for the double gate, across its long side)
	local function rebuild()
		table.clear(G)
		local n = 0
		for _, s in pairs(structs) do
			local f = FORT[s.t]
			if f then
				local h = s.half
				local pw = (f == 2) and math.min((s.t == "gate2") and 16 or 8, h - 3) or -1
				local ax = (s.rot or 0) % 2 == 0
				for i = math.floor((s.x - h + 0.01) / C), math.floor((s.x + h - 0.01) / C) do
					for j = math.floor((s.z - h + 0.01) / C), math.floor((s.z + h - 0.01) / C) do
						local o = ax and ((i + 0.5) * C - s.x) or ((j + 0.5) * C - s.z)
						if not (pw > 0 and math.abs(o) + C / 2 <= pw + 0.01) then G[key(i, j)] = s; n += 1 end
					end
				end
			end
		end
		N.n, N.ver, N.dirty = n, N.ver + 1, false
	end
	-- the fortification on a point (a fallen one marks the grid for rebuilding)
	local function at(x, z)
		local s = G[key(math.floor(x / C), math.floor(z / C))]
		if s and structs[s.id] ~= s then N.dirty = true return nil end
		return s
	end
	-- a body 1.2 studs round the point touches a fortification
	local function hit(x, z) return at(x - R, z - R) or at(x + R, z - R) or at(x - R, z + R) or at(x + R, z + R) end
	N.hit = hit
	local function free(i, j) local s = G[key(i, j)] return not s or structs[s.id] ~= s end
	-- a straight walk from a to b touches no fortification (a sample every 1.5 studs)
	local function clear(ax, az, bx, bz)
		local dx, dz = bx - ax, bz - az
		local n = math.ceil(math.sqrt(dx * dx + dz * dz) / 1.5)
		for k = 1, n do local t = k / n if hit(ax + dx * t, az + dz * t) then return false end end
		return true
	end
	-- the open list: a binary heap of cell keys by estimated cost (tables reused by every search)
	local GS, PA, CL, HK, HF, CELLS = {}, {}, {}, {}, {}, {}
	local function push(k, f)
		local n = #HK + 1
		HK[n], HF[n] = k, f
		while n > 1 do
			local p = n // 2
			if HF[p] <= HF[n] then break end
			HK[p], HK[n], HF[p], HF[n] = HK[n], HK[p], HF[n], HF[p]
			n = p
		end
	end
	local function pop()
		local k, n = HK[1], #HK
		HK[1], HF[1] = HK[n], HF[n]
		HK[n], HF[n] = nil, nil
		n -= 1
		local i = 1
		while true do
			local l = i * 2
			if l > n then break end
			local m = (l + 1 <= n and HF[l + 1] < HF[l]) and l + 1 or l
			if HF[i] <= HF[m] then break end
			HK[i], HK[m], HF[i], HF[m] = HK[m], HK[i], HF[m], HF[i]
			i = m
		end
		return k
	end
	local function centre(k) return (k // 80000 - OFF + 0.5) * C, (k % 80000 - OFF + 0.5) * C end
	-- A* over the cells (4 neighbours, Manhattan estimate) in a window 24 cells round both ends, at most 4000 cells opened;
	-- a goal on a fortification becomes the nearest free cell (alt: the walk ends there, as the game sends a group to the closest reachable tile)
	local function search(sx, sz, tx, tz)
		local si, sj = math.floor(sx / C), math.floor(sz / C)
		local gi, gj = math.floor(tx / C), math.floor(tz / C)
		local alt = false
		if not free(gi, gj) then
			local bi, bj, bd
			for r = 1, 10 do
				for a = -r, r do
					for b = -r, r do
						if math.max(math.abs(a), math.abs(b)) == r and free(gi + a, gj + b) then
							local d = (gi + a - si) ^ 2 + (gj + b - sj) ^ 2
							if not bd or d < bd then bi, bj, bd = gi + a, gj + b, d end
						end
					end
				end
				if bi then break end
			end
			if not bi then return nil end
			gi, gj, alt = bi, bj, true
		end
		local i0, i1 = math.min(si, gi) - 24, math.max(si, gi) + 24
		local j0, j1 = math.min(sj, gj) - 24, math.max(sj, gj) + 24
		table.clear(GS); table.clear(PA); table.clear(CL); table.clear(HK); table.clear(HF)
		local s0, g0 = key(si, sj), key(gi, gj)
		GS[s0] = 0
		push(s0, math.abs(si - gi) + math.abs(sj - gj))
		local found, cnt = false, 0
		while HK[1] do
			local k = pop()
			if not CL[k] then
				CL[k] = true
				if k == g0 then found = true break end
				cnt += 1
				if cnt > 4000 then break end
				local i, j = k // 80000 - OFF, k % 80000 - OFF
				local g = GS[k] + 1
				for d = 1, 4 do
					local ni = i + ((d == 1) and 1 or (d == 2) and -1 or 0)
					local nj = j + ((d == 3) and 1 or (d == 4) and -1 or 0)
					if ni >= i0 and ni <= i1 and nj >= j0 and nj <= j1 then
						local nk = key(ni, nj)
						if not CL[nk] and (GS[nk] == nil or g < GS[nk]) and free(ni, nj) then
							GS[nk], PA[nk] = g, k
							push(nk, g + math.abs(ni - gi) + math.abs(nj - gj))
						end
					end
				end
			end
		end
		N.bud -= cnt
		if not found then return nil end
		-- the cells from the start to the goal, then only the corners a straight walk cannot cut (looking at most 12 cells ahead)
		table.clear(CELLS)
		local k = g0
		while k and k ~= s0 do CELLS[#CELLS + 1] = k; k = PA[k] end
		local wp = {}
		local ax, az = sx, sz
		local idx = #CELLS
		while idx >= 1 do
			local best, q = idx, idx - 1
			while q >= 1 and q >= idx - 12 do
				local cx, cz = centre(CELLS[q])
				if clear(ax, az, cx, cz) then best = q; q -= 1 else break end
			end
			local cx, cz = centre(CELLS[best])
			wp[#wp + 1] = cx; wp[#wp + 1] = cz
			ax, az = cx, cz
			idx = best - 1
		end
		return wp, alt
	end
	-- the point a unit walking to (tx, tz) steers to now (nil: straight to the target), and true when it stands as close as it can get.
	-- A path is planned again only when the target moves 6 studs or a fortification is added; a straight walk is checked every 0.6 s.
	-- Searches share 3000 opened cells a tick (a unit over budget tries again next tick).
	function N.step(u, tx, tz)
		if (SGEN or 0) ~= N.gen or N.dirty then N.gen = SGEN or 0 rebuild() end
		if N.n == 0 then u.nwp = nil return nil end
		local now = os.clock()
		if now - N.bt > 0.01 then N.bt, N.bud = now, 3000 end
		local need = not u.ntx or math.abs(tx - u.ntx) + math.abs(tz - u.ntz) > 6 or u.nver ~= N.ver
		if need or (not u.nwp and not u.nfail and now > (u.nT or 0)) then
			u.nT = now + 0.6
			if clear(u.x, u.z, tx, tz) then
				u.nwp, u.nfail, u.nalt = nil, nil, nil
				u.ntx, u.ntz, u.nver = tx, tz, N.ver
			elseif N.bud > 0 then
				local wp, alt = search(u.x, u.z, tx, tz)
				u.nwp, u.nwi, u.nalt, u.nfail = wp, 1, alt, (wp == nil) or nil
				u.ntx, u.ntz, u.nver = tx, tz, N.ver
			else u.nT = now end
		end
		local wp = u.nwp
		if not wp then return nil end
		local i = u.nwi or 1
		while wp[2 * i - 1] and (wp[2 * i - 1] - u.x) ^ 2 + (wp[2 * i] - u.z) ^ 2 < 6.25 do i += 1 end
		u.nwi = i
		if not wp[2 * i - 1] then
			u.nwp = nil
			if u.nalt then return nil, true end
			return nil
		end
		return wp[2 * i - 1], wp[2 * i]
	end
end
local function moveToward(u, tx, tz, dt, stop)
	local dx, dz = tx - u.x, tz - u.z
	local dist = math.sqrt(dx * dx + dz * dz)
	if dist <= (stop or 0.5) then return true end
	local stepL = math.min(dist, u.d.spd * (spdMul and spdMul(u) or 1) * dt)
	local ux, uz = dx / dist, dz / dist
	-- FORTNAV: our units steer to the next corner of their way round the fortifications (the driven King only bumps into them)
	local pl = u.team == "player"
	if pl and not u.nnav then
		local wx, wz, al = FNAV.step(u, tx, tz)
		if al then return true end
		if wx then local ex, ez = wx - u.x, wz - u.z local el = math.sqrt(ex * ex + ez * ez) if el > 0.01 then ux, uz = ex / el, ez / el end end
	end
	u.face = math.atan2(-ux, -uz)
	for i = 1, 5 do
		local vx, vz
		if i == 1 then vx, vz = ux, uz
		elseif i == 2 then vx, vz = ux * 0.7 - uz * 0.7, uz * 0.7 + ux * 0.7
		elseif i == 3 then vx, vz = ux * 0.7 + uz * 0.7, uz * 0.7 - ux * 0.7
		elseif i == 4 then vx, vz = -uz, ux
		else vx, vz = uz, -ux end
		local nx, nz = u.x + vx * stepL, u.z + vz * stepL
		local y = groundY(nx, nz)
		if y and math.abs(y - u.y) < ((u.team == "zombie") and 13 or 8.5) and not (veilBars and veilBars(u, nx, nz, tx, tz)) and not (pl and FNAV.n > 0 and FNAV.hit(nx, nz) and not FNAV.hit(u.x, u.z)) then
			if u.team == "zombie" then
				local s = blockedBy(u, nx, nz)
				if s then
					if i == 1 then u.target = s; u.tkind = "s" end
					return false
				end
			end
			u.x, u.z, u.y = nx, nz, y
			u.stuckT = 0
			return false
		end
	end
	-- cliffs and water delay the horde but never keep it out (game: swarm.js): a dead one held too long climbs or drops through
	if u.team == "zombie" then
		u.stuckT = (u.stuckT or 0) + dt
		if u.stuckT > 2.5 then
			local nx, nz = u.x + ux * stepL, u.z + uz * stepL
			local y = groundY(nx, nz)
			if y and not blockedBy(u, nx, nz) then u.x, u.z, u.y = nx, nz, y
			elseif u.stuckT > 4 and u.ftx then
				-- no ground ahead (water, a gap): the horde wades through to the next cell of its way
				local fy = groundY(u.ftx, u.ftz)
				if fy then u.x, u.z, u.y = u.ftx, u.ftz, fy; u.stuckT = 0 end
			end
		end
	end
	return false
end
-- BULKMOVE: one-box units are moved together once per tick (workspace:BulkMoveTo), not one PivotTo each
local MOVEP, MOVEC = {}, {}
function flushMoves()
	if #MOVEP > 0 then
		workspace:BulkMoveTo(MOVEP, MOVEC, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(MOVEP) table.clear(MOVEC)
	end
end
local function place(u)
	if NET and NET.moved(u) then return end -- NETSNAP: the move goes in a packet; the box follows now and then (NaranxiaNet)
	local cf = CFrame.new(u.x, u.y, u.z) * CFrame.Angles(0, u.face, 0)
	local m = u.m
	local pp = m.PrimaryPart
	if pp and #MOVEP < 4000 then
		if not u.pinv then u.pinv = pp.PivotOffset:Inverse() end
		MOVEP[#MOVEP + 1] = pp
		MOVEC[#MOVEC + 1] = cf * u.pinv
	else
		m:PivotTo(cf)
	end
end
local function edgeDist(s, x, z)
	local ex, ez = math.max(0, math.abs(x - s.x) - s.half), math.max(0, math.abs(z - s.z) - s.half)
	return math.sqrt(ex * ex + ez * ez)
end
-- HIT: the damage of one blow, the game's hit() (gameplay/combat.js); armour, iron banner, statue and Bastion are in damageUnit / damageStruct
function rankOf(u): number return math.min(3, (u.xp or 0) // 4) end
local function dmgOf(u): number
	if u.team ~= "player" then return u.d.dmg end
	local d: number = u.d.dmg * (1 + 0.12 * rankOf(u)) * (done.iron and 1.25 or 1) * (done.steel and 1.2 or 1) * (hasForge and 1.08 or 1)
	if u.t == "archer" and done.fletch then d *= 1.25 end
	return d
end
function hitDmg(u, e, isS: boolean): number
	local z: boolean = u.team == "zombie"
	local m: number = dmgOf(u) * (buffMul and buffMul(u) or 1)
	if not z and u.kbu and u.kbu > os.clock() then m *= 1.2 end
	if u.ram then m *= (isS and (e.t == "gate" or e.t == "wall")) and 5 or 0.3 end
	if isS then
		-- a building: the dead strike it 1.6x, and 1.3x more on bare (tier 0) walls in summer
		if z then m *= 1.6 end
		if z and (e.tier or 0) == 0 and (wave // 4) % 4 == 1 then m *= 1.3 end
		return m
	end
	if e.team == "player" then
		if e.cb and e.cb > 0 then m *= 0.8 end
		if e.pryT and e.pryT > os.clock() then m *= 0.15 end -- a parried blow (game combat.js pryT)
		if e.hk and HHIT then m = HHIT(u, e, m) end -- HERO (NaranxiaHeroKit.hit): block and thorns
	elseif not z and (wave // 4) % 4 == 3 then m *= 1.15 end
	if u.t == "spearman" and (e.boss or e.t == "brute") then m *= ((CFG.RULES and CFG.RULES.SPEAR_BIG) or 1.6) end
	if u.t == "knight" and not z then
		if u.lfoe ~= e.id then m *= 2 end
		u.lfoe = e.id
	end
	return m
end
-- one blow of a man on one of the dead: the damage, then the kill counted for his rank (a promotion heals 30 % of his base life)
function strike(u, e)
	u.ftT = os.clock()
	e.lastBy = u.t
	-- FIRE ARROWS (research "fire", game combat.js): an archer's arrow sets the dead alight for 3 s, 6 + 0.2 x wave a second
	if u.t == "archer" and u.team == "player" and done.fire and e.team == "zombie" then e.burnT, e.burnD = 3, 6 + 0.2 * wave end
	damageUnit(e, hitDmg(u, e, false))
	if u.team == "player" and e.team == "zombie" and not units[e.id] then
		local r0: number = rankOf(u)
		u.xp = (u.xp or 0) + 1
		if rankOf(u) > r0 then u.hp = math.min(u.max, u.hp + u.d.hp * 0.3); UHP(u) end
	end
end
local function arrow(a, b, k) if NET and NET.arrow(a, b, k) then return end Fx:FireAllClients("arrow", a, b, k) end
-- SPATIAL: units bucketed in 16-stud cells once per tick; "nearest within range" reads only the cells around a unit,
-- not the whole list. Ties keep the old answer: the unit earlier in the list wins, exactly as in the plain loop.
do
local GCELL = 16
local function gridNew(f) return { cells = {}, used = {}, f = f } end
local function gridBuild(G, list)
	for _, b in ipairs(G.used) do table.clear(b) end
	table.clear(G.used)
	local cells, used, f = G.cells, G.used, G.f
	for i, e in ipairs(list) do
		e[f] = i
		local k = math.floor(e.x / GCELL) * 65536 + math.floor(e.z / GCELL)
		local b = cells[k]
		if not b then b = {} cells[k] = b end
		if #b == 0 then used[#used + 1] = b end
		b[#b + 1] = e
	end
end
-- the nearest unit of the grid closer than range (bd0: the squared range, when the caller has it); live: skip the dead
local function gridNearest(G, x, z, range, bd0, live)
	local best, bd, bi = nil, bd0 or range * range, 0
	local cells, f = G.cells, G.f
	for i = math.floor((x - range) / GCELL), math.floor((x + range) / GCELL) do
		local base = i * 65536
		for j = math.floor((z - range) / GCELL), math.floor((z + range) / GCELL) do
			local b = cells[base + j]
			if b then
				for _, e in ipairs(b) do
					local d2 = (e.x - x) ^ 2 + (e.z - z) ^ 2
					if (d2 < bd or (d2 == bd and best and e[f] < bi)) and (not live or units[e.id]) then best, bd, bi = e, d2, e[f] end
				end
			end
		end
	end
	return best
end
-- is any unit of the grid closer than range
local function gridAny(G, x, z, range)
	local r2 = range * range
	local cells = G.cells
	for i = math.floor((x - range) / GCELL), math.floor((x + range) / GCELL) do
		local base = i * 65536
		for j = math.floor((z - range) / GCELL), math.floor((z + range) / GCELL) do
			local b = cells[base + j]
			if b then for _, e in ipairs(b) do if (e.x - x) ^ 2 + (e.z - z) ^ 2 < r2 then return true end end end
		end
	end
	return false
end
-- the live units of the grid inside a square (half side h), in list order
local OHIT = {}
local function gridBox(G, x, z, h)
	table.clear(OHIT)
	local cells, f = G.cells, G.f
	for i = math.floor((x - h) / GCELL), math.floor((x + h) / GCELL) do
		local base = i * 65536
		for j = math.floor((z - h) / GCELL), math.floor((z + h) / GCELL) do
			local b = cells[base + j]
			if b then for _, e in ipairs(b) do if units[e.id] and math.abs(e.x - x) < h and math.abs(e.z - z) < h then OHIT[#OHIT + 1] = e end end end
		end
	end
	if #OHIT > 1 then table.sort(OHIT, function(a, b) return a[f] < b[f] end) end
	return OHIT
end
ZG, PG, OG = gridNew("gz"), gridNew("gp"), gridNew("go")
GRIDBUILD, GRIDNEAR, GRIDANY, GRIDBOX = gridBuild, gridNearest, gridAny, gridBox
end
local function nearestEnemy(u, list, range)
	local best, bd = nil, range * range
	for _, e in ipairs(list) do
		local d2 = (e.x - u.x) ^ 2 + (e.z - u.z) ^ 2
		if d2 < bd then best, bd = e, d2 end
	end
	return best
end
local function nearestDepot(x, z)
	local best, bd = nil, 1e18
	for _, s in pairs(structs) do
		if s.built >= 1 and (s.t == "castle" or s.t == "storage") then
			local d2 = (s.x - x) ^ 2 + (s.z - z) ^ 2
			if d2 < bd then best, bd = s, d2 end
		end
	end
	return best
end
local function nearestNode(kind, x, z)
	local best, bd = nil, 1e18
	for _, n in pairs(nodes) do
		if n.kind == kind and n.amt > 0 then
			local d2 = (n.x - x) ^ 2 + (n.z - z) ^ 2
			if d2 < bd then best, bd = n, d2 end
		end
	end
	return best
end

-- WORKK: the game's work speed of a gatherer (ai/workers.js, king-round.js, players.js morale)
function kingRound(u): number
	local k = KINGNOW
	if k and units[k.id] and (k.x - u.x) ^ 2 + (k.z - u.z) ^ 2 < 48 * 48 then return (KT_HAS and KT_HAS(9)) and 1.4 or 1.25 end
	return 1
end
function cutTime(u): number
	return (CFG.WORK or 3.5) * (done.tools and 0.75 or 1) * (((ECO and ECO.tavern or 0) > 0) and 0.83 or 1) * (((u.hv or 0) >= 100) and 0.67 or 1) * ((os.clock() - (LOSST or -1e9) > 300) and 0.91 or 1)
end
local function updatePeasant(u, dt)
	u.wk = false -- working at the node this tick (for the Work attribute)
	if u.order then
		if moveToward(u, u.order[1], u.order[2], dt, 1) then u.order = nil end
		return
	end
	-- ROLES: a builder or repairer of the guild does only that work (ROLEWORK)
	if u.role and ROLEWORK then ROLEWORK(u, dt) return end
	-- BUILDER (game ai/workers.js job "r"): walk to the site and work from its edge (a repairer mends a damaged building, paying for it);
	-- when it stands, take a free farm or go back to the old work
	if u.job == "r" then
		local s = u.rb and structs[u.rb]
		if not s or (s.built >= 1 and not (u.rk and s.hp < s.max)) then
			u.rb, u.rk = nil, nil
			local fm = FARMFREE(u)
			if fm then WKSET(u, fm) else u.job = (u.pjob and CFG.GET[u.pjob]) and u.pjob or "w"; u.pjob = nil end
			return
		end
		if edgeDist(s, u.x, u.z) < 6.4 then
			u.wk = true
			u.face = math.atan2(-(s.x - u.x), -(s.z - u.z))
			if s.built < 1 then s.bwC = (s.bwC or 0) + 1 elseif not REPTICK(s, dt) then u.rb, u.rk = nil, nil end
		else moveToward(u, s.x, s.z, dt, s.half + 3) end
		return
	end
	-- FARMER (game ai/workplaces.js farmer): one peasant works a farm, walking its furrows; the farm yields only while he is on it
	if u.job == "f" then
		local s = u.wp and structs[u.wp]
		if not s or s.built < 1 or s.wkr ~= u.id then u.job, u.wp = (u.pjob and CFG.GET[u.pjob]) and u.pjob or "w", nil; u.pjob = nil return end
		if math.abs(u.x - s.x) > s.half + 2.8 or math.abs(u.z - s.z) > s.half + 2.8 then moveToward(u, s.x, s.z, dt, 1) return end
		s.fon = os.clock()
		u.fs = u.fs or (u.id % 4)
		local h = s.half * 0.5
		if moveToward(u, s.x + ((u.fs % 2 == 0) and -h or h), s.z + ((u.fs < 2) and -h or h), dt * 0.55, 1.2) then
			u.wk = true
			u.work += dt
			if u.work > 3.4 then u.work = 0; u.fs = (u.fs + 1) % 4 end
		end
		return
	end
	local load = CFG.GET[u.job] * (done.logi and 1.5 or 1)
	local n = u.node and nodes[u.node]
	if u.carry >= load or (u.carry > 0 and not n) then
		local dep = nearestDepot(u.x, u.z)
		if not dep then return end
		if moveToward(u, dep.x, dep.z, dt, dep.half + 1.5) then
			res[u.ctype] += u.carry * ((dep.t == "storage") and 1.15 or 1) -- game rules.js loadOf
			sfx("coin", Vector3.new(u.x, u.y, u.z))
			QGATH[u.ctype] = (QGATH[u.ctype] or 0) + u.carry
			u.carry = 0
		end
		return
	end
	if not n or n.amt <= 0 then
		n = nearestNode(u.job, u.x, u.z)
		u.node = n and n.id
		if not n then return end
	end
	if moveToward(u, n.x, n.z, dt, n.r + 1.2) then
		u.wk = true
		u.work += dt * kingRound(u)
		if u.work >= cutTime(u) then
			u.work = 0
			u.hv = (u.hv or 0) + 1
			sfx(u.job == "w" and "chop" or "mine", Vector3.new(u.x, u.y, u.z))
			local take = math.min(load, n.amt)
			n.amt -= take
			n.m:SetAttribute("Amount", n.amt)
			u.carry, u.ctype = take, n.kind
			if n.amt <= 0 then removeNode(n); u.node = nil end
		end
	end
end
local function updateSoldier(u, dt, Z)
	local d = u.d
	u.cd -= dt -- game: every unit's cooldown runs each tick (simulation.js)
	-- ROYALGUARD (game: formations.js royalEscort, squads.js royalPost): the King's guards (u.rgj, set each tick: two, a third with Masonry,
	-- a fourth for a King of level 4) strike what comes within their reach and 2.2 tiles more, chase only while the King stands and the dead
	-- are within 3.4 tiles of him, else keep their posts beside and behind him and run to them (up to 2.4x) as he walks. Orders do not move them.
	if u.rgj and u.team == "player" and KINGNOW and units[KINGNOW.id] then
		local K = KINGNOW
		u.order, u.attackOrder, u.hold, u.goG = nil, nil, nil, nil
		local kw = K.aW == true
		local b = GRIDNEAR(ZG, u.x, u.z, d.rng + d.r + 8.8)
		if b then
			local bd = math.sqrt((b.x - u.x) ^ 2 + (b.z - u.z) ^ 2)
			local reach = d.rng + d.r + b.d.r
			if bd <= reach or (not kw and (b.x - K.x) ^ 2 + (b.z - K.z) ^ 2 < 13.6 * 13.6) then
				u.target = b
				if bd > reach then moveToward(u, b.x, b.z, dt, reach * 0.9)
				else
					u.face = math.atan2(-(b.x - u.x), -(b.z - u.z))
					if u.cd <= 0 then u.cd = d.cdt * (u.atkSpd or 1); UATK(u); strike(u, b) end
				end
				return
			end
		end
		u.target = nil
		local j, fa = u.rgj, K.face or 0
		local fx, fz = -math.sin(fa), -math.cos(fa)
		local s, row = (j % 2 == 1) and 1 or -1, j // 2
		local side, back = 6.2 + row * 1.4, 4 + row * 4.8
		local px, pz = K.x + fz * s * side - fx * back, K.z - fx * s * side - fz * back
		local stop = 0.5
		-- a post inside a building or off the ground: straight behind him, else at his side (game: solidAt fallbacks)
		if not groundY(px, pz) or blockedBy(u, px, pz) then
			local bk = 4 * (1.6 + j * 1.1)
			px, pz = K.x - fx * bk, K.z - fz * bk
			if not groundY(px, pz) or blockedBy(u, px, pz) then px, pz, stop = K.x, K.z, 3.4 end
		end
		local dp = math.sqrt((u.x - px) ^ 2 + (u.z - pz) ^ 2)
		if dp <= stop then u.face = fa; u.rgT = 0 return end
		local ox, oz = u.x, u.z
		moveToward(u, px, pz, dt * math.min(2.4, 1 + dp / 4.8), stop)
		-- the game walks a guard round a cliff on its path field; this straight walk can stick: held 3 s far from his post, he takes it
		if (u.x - ox) ^ 2 + (u.z - oz) ^ 2 < 1e-4 and dp > 8 then u.rgT = (u.rgT or 0) + dt else u.rgT = 0 end
		if u.rgT > 3 then local gy = groundY(px, pz) if gy then u.x, u.z, u.y, u.rgT = px, pz, gy, 0 end end
		return
	end
	-- GARRISON: a man on a wall, gate, tower or keep, or walking to one (GARTICK, patch 005)
	if (u.gar or u.goG) and GARTICK and GARTICK(u, dt) then return end
	-- SQUADS: a follower of the King or of a captain walks back to his slot (SLOTPOS) when he is over 1.15 tiles from it, every 0.7 s (game simulation.js)
	if u.cap then
		local C = u.cap
		local j = units[C.id] and C.sq and table.find(C.sq, u)
		if not j then u.cap = nil
		elseif not u.order then
			u.hc = (u.hc or 0) - dt
			if u.hc <= 0 then
				u.hc = 0.7
				local sx, sz = SLOTPOS(C, j - 1)
				if (u.x - sx) ^ 2 + (u.z - sz) ^ 2 > 4.6 * 4.6 then u.order = { sx, sz }; u.target, u.attackOrder = nil, nil end
			end
		end
	end
	-- HOLD (the King's "hold here", game stance "hold"): they stand where they are and strike only what comes within reach
	if u.hold and not u.order then
		local b = GRIDNEAR(ZG, u.x, u.z, d.rng + d.r + 2.2)
		if b then
			u.face = math.atan2(-(b.x - u.x), -(b.z - u.z))
			if u.cd <= 0 and math.sqrt((b.x - u.x) ^ 2 + (b.z - u.z) ^ 2) <= d.rng + d.r + b.d.r then
				u.cd = d.cdt * (u.atkSpd or 1); UATK(u)
				if d.ranged then arrow(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(b.x, b.y + 2, b.z)) end
				strike(u, b)
			end
		end
		return
	end
	-- STANCE (game simulation.js): Halt strikes only what comes into reach and never moves; Defensive fights where it stands,
	-- obeys move orders and walks back to its post when pushed more than a tile and a half away
	if u.stn == "hold" or u.stn == "def" then
		if u.stn == "hold" then u.order = nil end
		local tg = GRIDNEAR(ZG, u.x, u.z, d.rng + d.r + 2.2)
		if tg and math.sqrt((tg.x - u.x) ^ 2 + (tg.z - u.z) ^ 2) <= d.rng + d.r + tg.d.r then
			u.order = nil
			u.face = math.atan2(-(tg.x - u.x), -(tg.z - u.z))
			if u.cd <= 0 then
				u.cd = d.cdt * (u.atkSpd or 1); UATK(u)
				if d.ranged then arrow(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(tg.x, tg.y + 2, tg.z)) end
				strike(u, tg)
			end
			return
		end
		if u.stn == "def" and not u.order and u.gx and (u.x - u.gx) ^ 2 + (u.z - u.gz) ^ 2 > 36 then u.order = { u.gx, u.gz } end
		if not u.order then return end
		if moveToward(u, u.order[1], u.order[2], dt, 1) then u.order = nil end
		return
	end
	if u.order and not u.attackOrder then
		if moveToward(u, u.order[1], u.order[2], dt, 1) then u.order = nil end
		return
	end
	u.scan -= dt
	local tg = u.target and units[u.target.id] and u.target
	if not tg or u.scan <= 0 then
		u.scan = 0.5
		if not (u.attackOrder and tg) then tg = GRIDNEAR(ZG, u.x, u.z, d.aggro or 14) end
		u.target = tg
	end
	if not tg then u.attackOrder = nil; return end
	local dist = math.sqrt((tg.x - u.x) ^ 2 + (tg.z - u.z) ^ 2)
	local reach = d.rng + d.r + tg.d.r
	if dist > reach then
		moveToward(u, tg.x, tg.z, dt, reach * 0.9)
	else
		u.face = math.atan2(-(tg.x - u.x), -(tg.z - u.z))
		if u.cd <= 0 then
			u.cd = d.cdt * (u.atkSpd or 1); UATK(u)
			if d.ranged then arrow(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(tg.x, tg.y + 2, tg.z)) end
			strike(u, tg)
		end
	end
end
local function updateZombie(u, dt, P)
	local d = u.d
	u.scan -= dt
	u.cd -= dt
	local tg = u.target
	if tg and ((u.tkind == "u" and not units[tg.id]) or (u.tkind == "s" and not structs[tg.id])) then tg = nil end
	if not tg or (u.scan <= 0 and u.tkind ~= "s") then
		u.scan = 0.5
		local e = GRIDNEAR(PG, u.x, u.z, 15)
		if e then tg, u.tkind = e, "u"
		elseif not tg then tg, u.tkind = castle, "s" end
		u.target = tg
	end
	if not tg then return end
	if u.tkind == "u" then
		local dist = math.sqrt((tg.x - u.x) ^ 2 + (tg.z - u.z) ^ 2)
		local reach = d.rng + d.r + tg.d.r
		if dist > reach then moveToward(u, tg.x, tg.z, dt, reach * 0.9)
		else
			if u.cd <= 0 then u.cd = d.cdt * (u.atkSpd or 1); UATK(u, false)
				local dm = hitDmg(u, tg, false)
				if u.t == "husk" then local c = os.clock() tg.bud = math.min(24, (tg.bud or 24) + 24 * (c - (tg.budT or c))); tg.budT = c; dm = math.min(dm, tg.bud); tg.bud -= dm end
				if tg.pryT and tg.pryT > os.clock() then u.cd += 0.8; sfx("sword", Vector3.new(tg.x, tg.y, tg.z)) end -- parried: the dead one reels
				damageUnit(tg, dm) end
		end
	else
		if edgeDist(tg, u.x, u.z) > d.rng + d.r + 0.6 then
			local tx, tz = math.clamp(u.x, tg.x - tg.half, tg.x + tg.half), math.clamp(u.z, tg.z - tg.half, tg.z + tg.half)
			if tg == castle and edgeDist(tg, u.x, u.z) > 24 then
				local fx, fz = flowStep(u)
				if not u.jx then u.jx, u.jz = (math.random() - 0.5) * 6, (math.random() - 0.5) * 6 end
				if fx then tx, tz = fx + u.jx, fz + u.jz; u.ftx, u.ftz = fx, fz end
			end
			moveToward(u, tx, tz, dt, 0.2)
		else
			if u.cd <= 0 then u.cd = d.cdt * (u.atkSpd or 1) * ((DLY == 3 and B[tg.t] and B[tg.t].fort) and 2 or 1); UATK(u, true); local dm = hitDmg(u, tg, true)
				if u.t == "husk" then local c = os.clock() tg.bud = math.min(32, (tg.bud or 32) + 32 * (c - (tg.budT or c))); tg.budT = c; dm = math.min(dm, tg.bud); tg.bud -= dm end
				damageStruct(tg, dm) end
		end
	end
end

-- ===== waves =====
local function laneSpawn(a)
	local dx, dz = math.cos(a), math.sin(a)
	local last
	-- HEROMODE: the portals open near the castle (176 studs, half a minute's walk for the dead), not at the island's edge: nobody waits
	-- three minutes for a wave any more. Measured from the castle, wherever the steward founded it.
	local CX, CZ = CX, CZ
	if HEROMODE and castle then CX, CZ = castle.x, castle.z end
	for dd = 40, (HEROMODE and 264 or 1800), 8 do -- ONEWAY: farther (the King), a little under a minute's walk for the dead
		local x, z = CX + dx * dd, CZ + dz * dd
		if FLOWREADY then
			local i, j = fcell(x, z)
			if FLOW[fkey(i, j)] then last = dd end
		elseif groundY(x, z) then last = dd else if last and dd - last > 24 then break end end
	end
	if not last then return nil end
	return CX + dx * (last - 20), CZ + dz * (last - 20)
end
local function addLane()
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
		end
	end
	for _ = 1, 30 do
		local a = math.random() * math.pi * 2
		local far = true
		for _, l in ipairs(lanes) do local da = math.abs((a - l.a + math.pi) % (2 * math.pi) - math.pi); if da < 1.2 then far = false end end
		if far then
			local x, z = laneSpawn(a)
			if x then
				local m = Mo.portal()
				m:PivotTo(CFrame.new(x, groundY(x, z), z) * CFrame.Angles(0, -a + math.pi / 2, 0))
				m.Parent = FP
				lanes[#lanes + 1] = { a = a, x = x, z = z, m = m }
				return true
			end
		end
	end
end
SPAWNQ = {}
local function startWave()
	wave += 1
	phase = "wave"
	WAVELOSS = 0
	kingSay((wave % 5 == 3 and wave >= 8) and "The moon is red... stand together!" or "To the walls!")
	WAVEK0, WAVET0 = kills, os.clock()
	-- lanes (game reset.js pickLanes): 1, 2 after wave 2, 3 after wave 6, one more a quarter of the time (3 at most), drawn among the portals
	local want = math.min(3, 1 + (wave > 2 and 1 or 0) + (wave > 6 and 1 or 0) + ((math.random() < 0.25) and 1 or 0))
	if HEROMODE then want = 1 end -- ONEWAY
	while #lanes < want do if not addLane() then break end end
	local act = table.clone(lanes)
	for i = #act, 2, -1 do local j = math.random(i); act[i], act[j] = act[j], act[i] end
	while #act > want do table.remove(act) end
	spawned = 0
	-- respite after a boss wave (waves 6, 11, 16...): 40 % fewer bodies; every dead has 5 % more life a wave
	local resp = wave > 5 and wave % 5 == 1
	local em = (CFG.EARLY[wave] or 1) * (resp and 0.6 or 1) * ((ADPW == wave) and 0.85 or 1) * ((DLY == 4) and 1.25 or 1)
	local hpK = (1 + 0.05 * wave) * ((BASTION and BASTION.zh) or 1) -- BASTION: more life when many heroes fight
	local zcount = 0
	for _, u in pairs(units) do if u.team == "zombie" then zcount += 1 end end
	-- laneK (game waves.js): the horde grows 15 % a wave up to x2.2, shared between the lanes of this wave
	local n = math.max(1, #act)
	local k = (math.min(2.2, 1 + 0.15 * (wave - 1)) / n) * (1 + 0.15 * (n - 1)) * ((CFG.RULES and CFG.RULES.ZM) or 1) * ((BASTION and BASTION.zk) or 1) -- BASTION: more bodies with the heroes in the battle
	local q0 = #SPAWNQ
	-- one kind of the dead into the queue: count, spread in studs, life factor, marks (ram, chieftain, special)
	local function add(L, t, count, sp, mul, extra)
		if not U[t] then return end
		for _ = 1, count do
			if zcount >= ((BASTION and BASTION.zcap) or 720) then break end -- game: zcount() >= 720
			local x, z = L.x + math.random(-sp, sp), L.z + math.random(-sp, sp)
			if groundY(x, z) then
				SPAWNQ[#SPAWNQ + 1] = { t, x, z, mul, extra }
				zcount += 1
				spawned += 1
			end
		end
	end
	for li, L in ipairs(act) do
		-- a chieftain heads the first lane from wave 4, battering rams come down the last from wave 5 (brutes with more life)
		if wave >= 4 and li == 1 then
			-- the chieftain has a name, the same for the same wave and road (waves.js CHIEFS)
			local CH = { "Gorrak", "Mordrun", "Vashka", "Uldrek", "Skarn", "Brakka", "Ythar", "Drogmar", "Hesk", "Tolvar" }
			local li0 = table.find(lanes, L) or li
			local cn = CH[((wave * 7 + (li0 - 1) * 3) % #CH) + 1]
			add(L, "brute", 1, 1, 1.6 * hpK, { chief = 1, sv = 1.4, cn = cn })
			msg(cn .. " - a chieftain leads the horde: while he lives it runs to your walls")
		end
		if wave >= 5 and li == n then add(L, "brute", math.min(4, 1 + (wave - 5) // 6), 8, 1.5 * hpK, { ram = 1, sv = 1.25 }) end
		add(L, "husk", math.min(260, math.round((16 + wave * 10) * k * em)), 18, hpK)
		add(L, "zombie", math.round(wave * 2.2 * k * em), 12, hpK)
		add(L, "runner", wave >= 3 and math.round(wave * 0.8 * k) or 0, 12, hpK)
		add(L, "brute", (wave % 5 == 0) and math.ceil(wave / 5 * k) or (wave >= 12 and math.round((wave - 10) / 8 * k) or 0), 8, hpK)
		if U.bomber then add(L, "bomber", wave >= 5 and math.round((1.5 + (wave - 5) * 0.45) * k) or 0, 12, hpK) end
		if U.acid then add(L, "acid", wave >= 10 and math.round((2 + (wave - 10) * 0.5) * k) or 0, 12, hpK) end
		if U.miner then add(L, "miner", wave >= 15 and math.round((1 + (wave - 15) * 0.3) * k) or 0, 8, hpK) end
		-- the special dead (waves.js sp): shield bearers, shamans, giants carrying runners, the frozen dead of winter
		if wave >= 6 then add(L, "zombie", math.min(6, 1 + (wave - 6) // 4), 12, 3 * hpK, { zx = "shield" }) end
		if wave >= 9 then add(L, "zombie", math.min(3, 1 + (wave - 9) // 6), 12, 1.5 * hpK, { zx = "shaman" }) end
		if wave >= 12 then add(L, "brute", math.min(3, 1 + (wave - 12) // 8), 12, 1.4 * hpK, { zx = "carrier" }) end
		if (wave // 4) % 4 == 3 then add(L, "zombie", math.min(14, 2 + wave // 2), 12, 1.2 * hpK, { zx = "frost" }) end
		-- blood moon (waves 8, 13, 18...): a bigger horde, a third of it runners
		if wave % 5 == 3 and wave >= 8 then
			local nE = math.round((12 + wave * 5) * k)
			add(L, "runner", math.ceil(nE / 3), 20, hpK)
			add(L, "husk", nE - math.ceil(nE / 3), 20, hpK)
		end
		-- wolf pack (waves 7, 16, 25...): fast raiders from the wild
		if wave >= 7 and wave % 9 == 7 then add(L, "runner", math.round((6 + wave * 2) * k), 20, 1 + 0.03 * wave) end
	end
	-- the wave's words (waves.js wave): respite, blood moon, wolf pack
	if resp then msg("A RESPITE - a smaller horde, 40 gold when it is beaten") end
	if wave % 5 == 3 and wave >= 8 then msg("BLOOD MOON - a bigger, faster horde!") end
	if wave >= 7 and wave % 9 == 7 then msg("WOLF PACK - fast raiders from the wild!") end
	-- eclipse (waves 8, 19, 30...): the dead of the wave grow 15 % stronger, relics fall; meteor shower (waves 5, 12, 19...): stone
	if wave >= 8 and wave % 11 == 8 then
		for i = q0 + 1, #SPAWNQ do SPAWNQ[i][4] *= 1.15 end
		local rg = math.round((40 + wave * 8) * (hasEmbassy and 1.5 or 1))
		res.g += rg
		msg("ECLIPSE - the dead grow stronger, but relics fall: +" .. rg .. " gold")
	end
	if wave % 7 == 5 and wave % 6 ~= 4 then
		local st = math.round((60 + wave * 8) * (hasEmbassy and 1.5 or 1))
		res.s += st
		msg("A meteor shower: rare stone falls near the walls: +" .. st .. " stone")
	end
	-- the game's line: where the horde comes from (a portal's compass point, as world/routes.js names them), brutes every fifth wave
	local DIRS, dl = { "E", "SE", "S", "SW", "W", "NW", "N", "NE" }, {}
	for _, L in ipairs(lanes) do dl[#dl + 1] = DIRS[(math.floor(L.a / 0.7854 + 0.5) % 8) + 1] end
	banner("WAVE " .. wave, "Horde from " .. table.concat(dl, " + ") .. ((wave % 5 == 0) and "  -  BRUTES!" or ""))
end
local function endWave()
	phase = "rest"
	kingSay(WAVELOSS == 0 and "Not one man lost. Well fought!" or "Well fought! Rest while you can.")
	timer = CFG.REST
	for _, u in pairs(units) do if u.team == "zombie" then kill(u) end end
	-- the treasury (3 % of the gold, 60 at most), a flawless wave, a respite, the Treasurer King (game waves.js waveTick)
	local fl = (WAVELOSS == 0 and kills > (WAVEK0 or 0)) and (20 + 5 * wave) or 0
	local bonus = math.min(60, math.floor(math.max(0, res.g) * 0.03)) + fl + ((wave > 5 and wave % 5 == 1) and 40 or 0) + ((KT_HAS and KT_HAS(14)) and 25 or 0)
	if kingXp then pcall(kingXp, 3) end
	if drWaveEnd then pcall(drWaveEnd, wave) end
	if BASTION then pcall(BASTION.waveEnd, wave) end -- the realm's tribute to the steward
	if achWaveEnd then pcall(achWaveEnd, wave) end
	res.g += bonus
	if DLY == 4 then res.g += 50 end
	-- gentle difficulty (solo option): a wave with heavy losses makes the next one 15 % lighter
	if ADPON and WAVELOSS >= 8 + wave then ADPW = wave + 1 msg("Heavy losses: the next wave will be lighter") end
	local hasKing = (BASTION and BASTION.kingH ~= nil) or false -- HERO: a King-class hero wears the crown (even while he waits to rise): no heir
	for _, u in pairs(units) do if u.t == "king" then hasKing = true end end
	if not hasKing and not HEROMODE and castle and structs[castle.id] then -- NOMEN: no heir either
		spawnUnit("king", castle.x, castle.z + castle.half + 6, "player")
		-- game royalSpawn: the guards still standing serve the heir; only the missing ones of his two come
		local ng = 0
		for _, g in pairs(units) do if g.t == "guard" and g.team == "player" then ng += 1 end end
		for i = ng + 1, 2 do spawnUnit("guard", castle.x + ((i == 1) and -6 or 6), castle.z + castle.half + 7, "player") end
		if ach then pcall(ach, "heir") end
		banner("LONG LIVE KING NARAIGE", "King Naraige rides out with his royal guard")
		msg("An heir takes the crown - He learnt half of what his father knew")
	else
		local t = math.max(0, math.ceil(timer))
		banner("WAVE " .. wave .. " BEATEN", "Dawn is coming - next wave in " .. (t // 60) .. ":" .. string.format("%02d", t % 60))
	end
end

-- ===== game lifecycle =====
local function startGame()
	for _, u in pairs(units) do u.m:Destroy() end
	for _, s in pairs(structs) do s.m:Destroy() end
	for _, l in ipairs(lanes) do l.m:Destroy() end
	units, structs, lanes = {}, {}, {}
	res = { g = CFG.START.g, w = CFG.START.w, s = CFG.START.s, f = CFG.START.f }
	done, researching, researchT = {}, nil, 0
	wave, phase, timer, spawned, kills = 0, "rest", CFG.FIRST_WAVE, 0, 0
	spawnNodes()
	QI = 1
	-- a new game starts the quest log, the King's experience and talents, his orders and the traps afresh
	QDONE, QGATH, QTR, QSK = {}, { g = 0, w = 0, s = 0, f = 0 }, 0, false
	if ROLES then ROLES.b, ROLES.r, ROLES.t = 0, 0, 0 end
	kxp, kt, ARMYFOLLOW, KBAN = 0, 0, false, nil
	for _, t in ipairs(traps or {}) do if t.m then t.m:Destroy() end end
	if traps then table.clear(traps) end
	if kingXp then pcall(kingXp, 0) end
	DEVU = false
	State:SetAttribute("DEVU", false)
	-- the solo rules of the settings (game: Peaceful, Gentle difficulty, Daily challenge), read when a solo game starts
	PEACE, ADPON, ADPW = hostPref("pz"), hostPref("adp"), nil
	if HEROMODE then PEACE, ADPON = false, false end -- one player's solo options do not rule the server's battle
	DLY = 0
	if hostPref("dly") and not HEROMODE then
		-- core/prefs.js dailyRule: the date as YYYYMMDD times 2654435761, 32 bits, mod 4, plus 1 (multiplied in two halves to stay exact)
		local t = os.date("!*t")
		local nd = t.year * 10000 + t.month * 100 + t.day
		DLY = (((nd * 40503) % 65536 * 65536 + nd * 31153) % 4294967296) % 4 + 1
	end
	State:SetAttribute("Peace", PEACE) State:SetAttribute("Daily", DLY)
	if DLY == 1 then res.g += 300 end
	if DLY > 0 then
		local dr = ({ "Rich kingdom: +300 gold to start", "Swift dead: the horde runs 15 % faster", "Iron walls: zombies bite fortifications half as often", "Great hordes: a quarter more zombies, 50 more gold a wave" })[DLY]
		task.delay(2, function() msg("Rule of the day - " .. dr) end)
	end
	GST = { earned = { g = 0, w = 0, s = 0, f = 0 }, by = {}, wave = {}, lost = 0, prev = nil }
	PTH = {}; PTHN = {}
	do local g = workspace:FindFirstChild("Game") local pf = g and g:FindFirstChild("Paths") if pf then pf:ClearAllChildren() end end
	castle = addStruct("castle", CX, CZ, CY, true, 0)
	local fz = CZ + castle.half + 6
	-- the King and his guards stand before the castle gate, facing it (game: the opening view)
	-- NOMEN (the King: "retirer les units de base au chateau archer/soldat/roi"): in the heroes' game the castle is the heroes' to
	-- hold; only the peasants who build the village come with it
	if not HEROMODE then
		spawnUnit("king", CX, fz - 1, "player")
		spawnUnit("guard", CX - 6, fz, "player")
		spawnUnit("guard", CX + 6, fz, "player")
	end
	-- game reset.js: three peasants (gold, wood, stone), two knights and three archers (#108)
	local SU = (CFG.RULES and CFG.RULES.START_UNITS) or { "peasant:g", "peasant:w", "peasant:s", "knight", "knight", "archer", "archer", "archer" }
	local np, ns = 0, 0
	for _, e in ipairs(SU) do
		local t, job = e:match("^(%w+):?(%w*)$")
		if t == "peasant" then
			np += 1
			local p = spawnUnit("peasant", CX - 7.2 + np * 3.6, HEROMODE and (CZ - castle.half - 10) or (fz + 8), "player"); p.job = job -- NOMEN: behind the castle, out of the one way of the dead
		elseif U[t] and not HEROMODE then
			ns += 1
			spawnUnit(t, CX - 12 + ns * 4, fz + 14, "player")
		end
	end
	if worldFeatures then pcall(worldFeatures) end
	-- (the game opens without a title banner)
end
-- NEWMAP: a new island from a number (picker: New map, Daily map, Paste map code), then the castle site, resources and men move to it
function regenWorld(n)
	State:SetAttribute("Banner", "Generating the island...")
	SEED = n
	local ok, out = pcall(MapGen.generate, n)
	if not ok or not out then warn("MapGenerator: " .. tostring(out)) State:SetAttribute("Banner", "") return end
	-- the ground queries and the flow field read the new island
	vw = workspace:WaitForChild("VoxelWorld", 30)
	gp.FilterDescendantsInstances = { vw }
	table.clear(gcache)
	table.clear(FLOWH)
	table.clear(FLOW)
	FLOWREADY = false
	local p = out.Spawn
	if typeof(p) == "CFrame" then p = p.Position end
	if typeof(p) ~= "Vector3" then local s2 = workspace:FindFirstChildOfClass("SpawnLocation") p = s2 and s2.Position end
	if typeof(p) == "Vector3" then CX, CZ = p.X, p.Z end
	CY = groundY(CX, CZ) or 50
	startGame()
	State:SetAttribute("Seed", n % 1000000)
	State:SetAttribute("MapCode", n)
	State:SetAttribute("CastlePos", Vector3.new(CX, CY, CZ))
	State:SetAttribute("Banner", "")
end
function gameOver()
	phase = "over"
	State:SetAttribute("Phase", "over"); State:SetAttribute("EvId", 0); State:SetAttribute("BossName", "")
	-- the end of the game, as in the game's screen: score, waves, kills by who, best unit, men lost, kills wave by wave
	pcall(function()
		local HS = game:GetService("HttpService")
		local held = math.max(0, wave - 1)
		if not DEVU then BESTW = math.max(BESTW or 0, held) end
		local best, bn = "-", 0
		for k, v in pairs(GST.by) do if k ~= "other" and k ~= "Towers and cannons" and v > bn then best, bn = k, v end end
		local wl = {}
		for i = 1, math.max(1, wave) do wl[i] = GST.wave[i] or 0 end
		State:SetAttribute("GO_Score", held * 100 + kills); State:SetAttribute("GO_Waves", held); State:SetAttribute("GO_Kills", kills); State:SetAttribute("GO_Best", BESTW)
		State:SetAttribute("GO_Earned", HS:JSONEncode({ math.floor(GST.earned.g), math.floor(GST.earned.w), math.floor(GST.earned.s), math.floor(GST.earned.f) }))
		State:SetAttribute("GO_By", HS:JSONEncode(GST.by)); State:SetAttribute("GO_BestUnit", (bn > 0) and (best .. " (" .. bn .. " kills)") or "-"); State:SetAttribute("GO_Lost", GST.lost)
		State:SetAttribute("GO_Wave", HS:JSONEncode(wl))
	end)
	banner("", "")
end

-- ===== the market (game: gameplay/economy.js): prices move with every trade, fatigue for selling the same thing, drift back every 5 s =====
local MBASE = { w = 0.8, s = 1.3, f = 0.8 }
local PRICE = { w = 0.8, s = 1.3, f = 0.8 }
local FAT = { w = 0, s = 0, f = 0 }
local mktV, priceT = 0, 0
local RN = { w = "wood", s = "stone", f = "food", g = "gold" }
local function merch() return KT_HAS and KT_HAS(12) end
local function tradeGain(k) return math.max(1, math.floor(50 * PRICE[k] * 0.8 * (merch() and 1.1 or 1) + 0.5)) end
local function tradeCost(k) return math.max(1, math.floor(50 * PRICE[k] * 1.25 * (merch() and 0.9 or 1) + 0.5)) end
local function barterGet(a, b) return math.max(1, math.floor(((50 * PRICE[a]) / PRICE[b]) * 0.9)) end
local function mktSync()
	mktV += 1
	for k in pairs(MBASE) do State:SetAttribute("MktSell_" .. k, tradeGain(k)); State:SetAttribute("MktBuy_" .. k, tradeCost(k)) end
	State:SetAttribute("MktX_ws", barterGet("w", "s")); State:SetAttribute("MktX_sw", barterGet("s", "w")); State:SetAttribute("MktX_fw", barterGet("f", "w"))
	State:SetAttribute("MktV", mktV)
end
function marketTrade(plr, k)
	local has = false
	for _, st in pairs(structs) do if st.t == "market" and st.built >= 1 then has = true end end
	if not has then return end
	if k:sub(1, 4) == "sell" then
		local r = k:sub(5, 5)
		if not PRICE[r] then return end
		if res[r] < 50 then Fx:FireClient(plr, "msg", "You need 50 {0} to sell", RN[r]) return end
		local g = tradeGain(r)
		res[r] -= 50; res.g += g
		PRICE[r] = math.max(0.3, PRICE[r] * math.max(0.8, 0.95 - 0.012 * FAT[r]))
		FAT[r] = math.min(8, FAT[r] + 1)
		Fx:FireClient(plr, "msg", "Sold 50 {0} for {1} gold", RN[r], g)
	elseif k:sub(1, 3) == "buy" then
		local r = k:sub(4, 4)
		if not PRICE[r] then return end
		local c = tradeCost(r)
		if res.g < c then Fx:FireClient(plr, "msg", "You need {0} gold to buy 50 {1}", c, RN[r]) return end
		res.g -= c; res[r] += 50
		PRICE[r] = math.min(4, PRICE[r] * 1.05)
		Fx:FireClient(plr, "msg", "Bought 50 {0} for {1} gold", RN[r], c)
	elseif k:sub(1, 1) == "x" then
		local a, b = k:sub(2, 2), k:sub(3, 3)
		if not PRICE[a] or not PRICE[b] or a == b then return end
		if res[a] < 50 then Fx:FireClient(plr, "msg", "You need {0}", "50 " .. RN[a]) return end
		local n = barterGet(a, b)
		res[a] -= 50; res[b] += n
		PRICE[a] = math.max(0.3, PRICE[a] * math.max(0.85, 0.97 - 0.008 * FAT[a]))
		PRICE[b] = math.min(4, PRICE[b] * 1.03)
		FAT[a] = math.min(8, FAT[a] + 1)
		Fx:FireClient(plr, "msg", "Bartered 50 " .. RN[a] .. " for " .. n .. " " .. RN[b])
	end
	mktSync()
end
function priceTick()
	if os.clock() < priceT then return end
	priceT = os.clock() + 5
	for k in pairs(MBASE) do
		local d = MBASE[k] - PRICE[k]
		if math.abs(d) > 0.002 then PRICE[k] += d * 0.12 / (1 + 0.5 * FAT[k]) end
		if FAT[k] > 0 then FAT[k] = math.max(0, FAT[k] - 0.1) end
	end
	mktSync()
end
-- ===== saving and restoring the kingdom =====
function saveKingdom()
	if not KStore or HEROMODE then return false end -- the heroes' game keeps no kingdom between sessions
	if phase == "over" then pcall(function() KStore:RemoveAsync("main") end) return true end
	local D = { v = 1, devu = DEVU and 1 or 0, best = BESTW or 0, seed = SEED, res = { g = res.g, w = res.w, s = res.s, f = res.f }, wave = wave, timer = (phase == "rest") and timer or CFG.REST, kills = kills,
		done = {}, qi = QI, ro = ROLES and { ROLES.b, ROLES.r, ROLES.t } or nil, kxp = kxp, kt = kt, renown = renown, st = {}, un = {}, tr = {} }
	for k in pairs(done) do D.done[#D.done + 1] = k end
	for _, st in pairs(structs) do
		D.st[#D.st + 1] = { st.t, math.floor(st.x * 10) / 10, math.floor(st.z * 10) / 10, st.rot or 0, math.floor(st.hp), (st.built >= 1) and 1 or math.floor(st.built * 100) / 100, st.up or 0, st.cat and 1 or 0, st.tier or 0, st.by or 0 }
	end
	for _, u in pairs(units) do
		if u.team == "player" and u.t ~= "militia" then D.un[#D.un + 1] = { u.t, math.floor(u.x * 10) / 10, math.floor(u.z * 10) / 10, math.floor(u.hp), u.job or "", u.xp or 0 } end
	end
	for _, t in ipairs(traps or {}) do D.tr[#D.tr + 1] = { t.k, t.x, t.z, t.hp } end
	D.tf = {}
	for k, col in pairs(TERRA or {}) do if #col > 0 then D.tf[#D.tf + 1] = { k, #col, col[1].Position.X, col[1].Position.Z } end end
	local ok, e = pcall(function() KStore:SetAsync("main", D) end)
	if not ok then warn("Naranxia save failed: " .. tostring(e)) end
	return ok
end
function restoreKingdom(D)
	if type(D) ~= "table" or not D.st then return end
	for _, u in pairs(units) do u.m:Destroy() end
	units = {}
	for id, st in pairs(structs) do if st ~= castle then st.m:Destroy(); structs[id] = nil end end
	res = { g = D.res.g, w = D.res.w, s = D.res.s, f = D.res.f }
	wave, phase, timer, kills = D.wave or 0, "rest", math.max(60, D.timer or CFG.REST), D.kills or 0
	done = {}
	for _, k in ipairs(D.done or {}) do done[k] = true end
	QI = D.qi or 1
	if ROLES and type(D.ro) == "table" then ROLES.b, ROLES.r, ROLES.t = tonumber(D.ro[1]) or 0, tonumber(D.ro[2]) or 0, tonumber(D.ro[3]) or 0 end
	BESTW = D.best or 0
	-- a game played in test mode stays in test mode after a reload
	DEVU = D.devu == 1
	State:SetAttribute("DEVU", DEVU)
	kxp, kt, renown = D.kxp or 0, D.kt or 0, D.renown or 0
	for _, e in ipairs(D.st) do
		local t, x, z, rot, hp, b, up, cat, tier = e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9]
		if t == "castle" then
			castle.hp = math.min(castle.max, hp); castle.m:SetAttribute("HP", math.floor(castle.hp))
		elseif B[t] then
			local y = groundY(x, z)
			if y then
				local st = addStruct(t, x, z, y, b >= 1, rot, tier)
				st.hp = math.min(st.max, hp); st.m:SetAttribute("HP", math.floor(st.hp))
				if b < 1 then st.built = b; Mo.setBuilt(st.m, b); st.m:SetAttribute("Built", b) end
				if up and up > 0 then st.up = up; st.m:SetAttribute("Up", up) end
				if cat == 1 then st.cat = true; st.m:SetAttribute("Cat", true) end
				if (e[10] or 0) > 0 then st.by = e[10]; st.m:SetAttribute("Owner", e[10]) end
			end
		end
	end
	for _, e in ipairs(D.un or {}) do
		if U[e[1]] then
			local u = spawnUnit(e[1], e[2], e[3], "player"); u.hp = math.min(u.max, e[4]); UHP(u)
			-- a peasant goes back to his work (a farmer to a free farm; builders are called again by the sites), a soldier keeps his rank
			if u.t == "peasant" and type(e[5]) == "string" then
				if e[5] == "f" and FARMFREE then local fm = FARMFREE(u) if fm then WKSET(u, fm) end
				elseif CFG.GET[e[5]] then u.job = e[5] end
			end
			if type(e[6]) == "number" and e[6] > 0 then u.xp = e[6] end
		end
	end
	for _, e in ipairs(D.tr or {}) do
		local k = e[1]
		local cost = ({ spikes = { g = 10, w = 15 }, tar = { w = 10, g = 5 }, net = { w = 12, g = 4 } })[k]
		if cost then gain(cost); pcall(placeTrap, nil, k, e[2], e[3]) end
	end
	for _, e in ipairs(D.tf or {}) do for _ = 1, e[2] do pcall(terraform, nil, "raise", e[3], e[4]) end end
	State:SetAttribute("Founded", true)
	if kingXp then pcall(kingXp, 0) end
	msg("Your kingdom is back: wave " .. wave .. ", " .. #D.un .. " men, " .. #D.st .. " buildings")
end
-- ===== paths laid by the kingdom (game: gameplay/auto-paths.js): a finished building is linked to the castle door by a path; units walk 1.7x faster on it, 2.2x on stone =====
PTH = {}
-- PATHNUM: the same paths keyed by a number (tile x, tile z), so the speed check of every step builds no string
PTHN = {}
function tileNum(x, z) return (math.floor(x / 4) + 32768) * 65536 + (math.floor(z / 4) + 32768) end
local pathFolder
local NOLINK = { wall = true, castle = true, lamppost = true, hedge = true, flowerbed = true, bench = true }
local function tileKey(x, z) return math.floor(x / 4) .. "," .. math.floor(z / 4) end
function pathMul(x, z)
	local v = PTHN[tileNum(x, z)]
	return (v == 2 and 2.2) or (v and 1.7) or 1
end
local function inStruct(x, z)
	for _, st in pairs(structs) do if math.abs(st.x - x) < st.half and math.abs(st.z - z) < st.half then return true end end
	return false
end
function layPath(st)
	if not castle or not structs[castle.id] then return end
	if not pathFolder or not pathFolder.Parent then pathFolder = Instance.new("Folder"); pathFolder.Name = "Paths"; pathFolder.Parent = workspace:FindFirstChild("Game") or workspace end
	local stone = done.masonry and 2 or 1
	local ax, az = castle.x, castle.z + castle.half + 2
	local bx, bz = st.x, st.z + ((st.z > castle.z) and -(st.half + 2) or (st.half + 2))
	-- an L: along x first, then along z (the game finds the cheapest way; this is the short one)
	local pts = {}
	local sx = (bx > ax) and 4 or -4
	for x = ax, bx, sx do pts[#pts + 1] = { x, az } end
	local sz = (bz > az) and 4 or -4
	for z = az, bz, sz do pts[#pts + 1] = { bx, z } end
	for _, p in ipairs(pts) do
		local x, z = math.floor(p[1] / 4) * 4 + 2, math.floor(p[2] / 4) * 4 + 2
		local k = tileKey(x, z)
		if (PTH[k] or 0) < stone and not inStruct(x, z) then
			local y = groundY(x, z)
			if y then
				PTH[k] = stone; PTHN[tileNum(x, z)] = stone
				local t = Instance.new("Part")
				t.Anchored = true; t.CanCollide = false; t.CanQuery = false; t.CastShadow = false
				t.Size = Vector3.new(4, 0.2, 4); t.CFrame = CFrame.new(x, y + 0.08, z)
				t.Color = (stone == 2) and Color3.fromRGB(150, 146, 140) or Color3.fromRGB(176, 146, 100)
				t.Material = Enum.Material.SmoothPlastic; t.TopSurface = Enum.SurfaceType.Smooth
				t.Name = k
				local old = pathFolder:FindFirstChild(k) if old then old:Destroy() end
				t.Parent = pathFolder
			end
		end
	end
end
function pathTick()
	for _, st in pairs(structs) do
		if st.built >= 1 and not st.lnk and not NOLINK[st.t] then st.lnk = true; pcall(layPath, st) end
	end
end
-- ===== terraforming (game: gameplay/terraforming.js): raise the ground one block, or take back a raised block; free, near the kingdom =====
TERRA = {}
local terraFolder
function terraform(plr, k, x, z)
	if not cmdFin(x) or not cmdFin(z) or (k ~= "raise" and k ~= "lower") then return end
	x, z = math.floor(x / 4) * 4 + 2, math.floor(z / 4) * 4 + 2
	if not castle or (x - castle.x) ^ 2 + (z - castle.z) ^ 2 > 260 * 260 then Fx:FireClient(plr, "msg", "Too far from the castle") return end
	for _, st in pairs(structs) do if math.abs(st.x - x) < st.half + 2 and math.abs(st.z - z) < st.half + 2 then Fx:FireClient(plr, "msg", "Not under a building") return end end
	for _, u in pairs(units) do if math.abs(u.x - x) < 2.5 and math.abs(u.z - z) < 2.5 then Fx:FireClient(plr, "msg", "Someone stands there") return end end
	if not terraFolder or not terraFolder.Parent then terraFolder = Instance.new("Folder"); terraFolder.Name = "Terraform"; terraFolder.Parent = vw end
	local key = math.floor(x / 4) .. "," .. math.floor(z / 4)
	local col = TERRA[key] or {}
	local gk = (math.floor(x / 4) + 20000) * 40000 + (math.floor(z / 4) + 20000)
	if k == "raise" then
		if #col >= 4 then Fx:FireClient(plr, "msg", "The ground is high enough here") return end
		local y = groundY(x, z)
		if not y then return end
		local p = Instance.new("Part")
		p.Anchored = true; p.Size = Vector3.new(4, 4, 4); p.CFrame = CFrame.new(x, y + 2, z)
		p.Color = Color3.fromRGB(104, 168, 70); p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = terraFolder
		local under = col[#col]
		if under then under.Color = Color3.fromRGB(134, 98, 64) end
		col[#col + 1] = p
	else
		local p = table.remove(col)
		if not p then Fx:FireClient(plr, "msg", "Only raised ground can be taken back") return end
		p:Destroy()
		if col[#col] then col[#col].Color = Color3.fromRGB(104, 168, 70) end
	end
	TERRA[key] = col
	sfx("dirt", Vector3.new(x, groundY(x, z) or CY, z))
	gcache[gk] = nil
end
-- ===== advancements (game: gameplay/achievements.js): Minecraft-style toasts, kept per player =====
ACHD = {
	house = { "Home Sweet Home", "Build a house" }, barracks = { "Call to Arms", "Build a barracks" }, academy = { "Enchanter", "Build an academy" },
	farm = { "A Seedy Place", "Build a farm" }, storage = { "Storage Box", "Build a storage" }, tower = { "Watchtower", "Build a tower" },
	wall = { "Stone Wall", "Build a wall" }, gate = { "Open Sesame", "Build a gate" },
	w1 = { "Survivor", "Survive your first wave" }, w5 = { "Night Watch", "Survive 5 waves" }, w10 = { "Monsters Hunted", "Survive 10 waves" },
	k1 = { "Monster Hunter", "Slay a zombie" }, k100 = { "Zombie Slayer", "Slay 100 zombies" }, k500 = { "The End?", "Slay 500 zombies" },
	res = { "Getting an Upgrade", "Finish a research" }, col = { "Giant Slayer", "Fell the Colossus" }, heir = { "Long Live the King", "An heir takes the crown" },
	egg = { "Hatchling", "The dragon egg hatches" }, duo5 = { "Shoulder to Shoulder", "Survive 5 waves in co-op" }, duo10 = { "Brothers in Arms", "Survive 10 waves in co-op" },
	w20 = { "Unbreakable", "Survive 20 waves" }, w30 = { "Last Bastion", "Survive 30 waves" }, k2000 = { "Bane of the Dead", "Slay 2000 zombies" },
	flaw = { "Not a Scratch", "Beat a wave without losing a man" }, boss = { "Boss Breaker", "Slay a wave boss" }, wise = { "Wise King", "Learn four talents" },
	chest = { "Treasure Hunter", "Pick up a chest" },
	keep = { "Keep Calm", "Merge four towers into a keep" },
}
local AStore
pcall(function() AStore = game:GetService("DataStoreService"):GetDataStore("NaranxiaAch") end)
local ACHP = {}
local function achOf(plr)
	local a = ACHP[plr.UserId]
	if a then return a end
	a = {}
	if AStore then
		local ok, v = pcall(function() return AStore:GetAsync("u" .. plr.UserId) end)
		if ok and type(v) == "table" then for _, k in ipairs(v) do a[k] = true end end
	end
	ACHP[plr.UserId] = a
	local l = {}
	for k in pairs(a) do l[#l + 1] = k end
	plr:SetAttribute("Ach", table.concat(l, ","))
	return a
end
function ach(k)
	if not ACHD[k] or DEVU or PEACE then return end
	for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do
		local a = achOf(plr)
		if not a[k] then
			a[k] = true
			local l = {}
			for x in pairs(a) do l[#l + 1] = x end
			plr:SetAttribute("Ach", table.concat(l, ","))
			Fx:FireClient(plr, "ach", ACHD[k][1], ACHD[k][2])
			if AStore then task.spawn(function() pcall(function() AStore:SetAsync("u" .. plr.UserId, l) end) end) end
		end
	end
end
game:GetService("Players").PlayerAdded:Connect(function(plr) task.spawn(achOf, plr) end)
for _, plr in ipairs(game:GetService("Players"):GetPlayers()) do task.spawn(achOf, plr) end
local achDone, lostWave, lastWave = 0, false, 0
GST = GST or { earned = { g = 0, w = 0, s = 0, f = 0 }, by = {}, wave = {}, lost = 0 }
BESTW = BESTW or 0
function achTick()
	-- stuck-wave safety (game: waves.js): a wave that has not lost a zombie for two minutes ends, unless a giant still walks
	if phase == "wave" then
		if kills ~= (STUCKK or -1) then STUCKK, STUCKT = kills, os.clock() end
		if os.clock() - (STUCKT or os.clock()) > 120 and not BOSSALIVE then
			STUCKT = os.clock()
			for _, u in pairs(units) do if u.team == "zombie" then u.hp = 0; damageUnit(u, 1) end end
		end
	end
	if GST then
		if GST.prev then for k, v in pairs(GST.prev) do local d = (res[k] or 0) - v if d > 0 and d < 2000 then GST.earned[k] += d end end end
		GST.prev = { g = res.g, w = res.w, s = res.s, f = res.f }
	end
	for _, st in pairs(structs) do if st.built >= 1 and not st.achd then st.achd = true; if ACHD[st.t] then ach(st.t) end end end
	if kills >= 1 then ach("k1") end
	if kills >= 100 then ach("k100") end
	if kills >= 500 then ach("k500") end
	if kills >= 2000 then ach("k2000") end
	local n = 0
	for _ in pairs(done) do n += 1 end
	if n > achDone then if achDone > 0 or n > 0 then ach("res") end achDone = n end
	if kt and KT_HAS then local c = 0 for i = 0, 15 do if KT_HAS(i) then c += 1 end end if c >= 4 then ach("wise") end end
end
function achWaveEnd(w)
	if w >= 1 then ach("w1") end
	if w >= 5 then ach("w5") end
	if w >= 10 then ach("w10") end
	if w >= 20 then ach("w20") end
	if w >= 30 then ach("w30") end
	if #game:GetService("Players"):GetPlayers() >= 2 then if w >= 5 then ach("duo5") end if w >= 10 then ach("duo10") end end
	if not lostWave then ach("flaw") end
	lostWave = false
end
function achLost() if phase == "wave" then lostWave = true end end
-- ===== the rider's progress (game: gameplay/dragon-skills.js, dragon-prog.js): xp, renown, dragon gold and the skill tree, kept per player =====
local DR_TREE = {
	{ "f1", "fire", "Searing Breath", "+30% breath damage", 30, 1, "" }, { "f2", "fire", "Searing Breath II", "+30% breath damage", 80, 3, "f1" },
	{ "b1", "ball", "Fireball", "Key F: an explosive shot", 150, 5, "f2" }, { "f3", "fire", "Searing Breath III", "+30% breath damage", 260, 8, "b1" },
	{ "b2", "ball", "Meteor", "Fireball: wider blast, +35% damage", 420, 11, "f3" }, { "f4", "fire", "Inferno", "+30% breath damage", 700, 15, "b2" },
	{ "l1", "lungs", "Forge Lungs", "The dragon mends faster", 40, 2, "f1" }, { "l2", "lungs", "Forge Lungs II", "The dragon mends faster", 160, 6, "l1" },
	{ "l3", "lungs", "Forge Lungs III", "The dragon mends faster", 340, 10, "l2" }, { "b3", "ball", "Cataclysm", "Fireball: wider blast, +35% damage", 600, 13, "l3" },
	{ "w1", "wings", "Mighty Wings", "+8% speed", 30, 1, "" }, { "w2", "wings", "Mighty Wings II", "+8% speed", 100, 4, "w1" },
	{ "g1", "grow", "Growth", "The dragon grows 6% larger, +10% life", 200, 6, "w2" }, { "w3", "wings", "Mighty Wings III", "+8% speed", 300, 9, "g1" },
	{ "g2", "grow", "Growth II", "The dragon grows 6% larger, +10% life", 450, 12, "w3" }, { "g3", "grow", "Titan", "The dragon grows 6% larger, +10% life", 800, 16, "g2" },
	{ "r1", "roar", "Roar", "Key G: slows the horde around the dragon", 90, 3, "w1" }, { "r2", "roar", "Thunder Roar", "The roar slows the horde 1 s longer", 220, 7, "r1" },
	{ "r3", "roar", "Dread Roar", "The roar slows the horde 1 s longer", 480, 13, "r2" },
	{ "k1", "wide", "Wide Flame", "+10% breath radius", 30, 1, "" }, { "k2", "wide", "Wide Flame II", "+10% breath radius", 100, 4, "k1" },
	{ "k3", "wide", "Wide Flame III", "+10% breath radius", 240, 8, "k2" }, { "k4", "wide", "Wide Flame IV", "+10% breath radius", 400, 12, "k3" },
	{ "k5", "wide", "Wide Flame V", "+10% breath radius", 750, 17, "k4" },
	{ "t1", "gold", "Tribute", "+15% gold earned", 60, 2, "k1" }, { "x1", "bond", "Rider Bond", "+10% dragon XP", 140, 5, "t1" },
	{ "t2", "gold", "Royal Tribute", "+15% gold earned", 300, 9, "x1" }, { "x2", "bond", "Old Bond", "+10% dragon XP", 500, 14, "t2" },
}
local DR_RANKS = { { 0, "Recruit" }, { 30, "Sentinel" }, { 100, "Sky Scout" }, { 250, "Wing Knight" }, { 500, "Warden of the Gate" }, { 900, "Dragon Knight" }, { 1500, "Dragonlord" }, { 2500, "Shield of Naranxia" }, { 4000, "King's Wing" } }
local DR_STAGES, DR_EVS = { "Wyrmling", "Drake", "Wyvern", "Elder Wyvern", "Ancient", "Legend" }, { 0.85, 0.95, 1.04, 1.12, 1.2, 1.28 }
local DRBY = {}
for _, n in ipairs(DR_TREE) do DRBY[n[1]] = n end
local DStore
pcall(function() DStore = game:GetService("DataStoreService"):GetDataStore("NaranxiaDragon") end)
DP = {}
local function drLvl(xp) return math.min(20, 1 + math.floor(math.sqrt(math.max(0, xp) / 40))) end
local function drEv(l) return (l >= 20 and 5) or (l >= 16 and 4) or (l >= 12 and 3) or (l >= 8 and 2) or (l >= 4 and 1) or 0 end
function drCount(p, fx) local n = 0 for id in pairs(p.tree) do if DRBY[id] and DRBY[id][2] == fx then n += 1 end end return n end
local function drRankName(r) local nm = DR_RANKS[1][2] for _, k in ipairs(DR_RANKS) do if r >= k[1] then nm = k[2] end end return nm end
function drProg(plr)
	local p = DP[plr.UserId]
	if p then return p end
	p = { xp = 0, ren = 0, gold = 0, tree = {} }
	if DStore then
		local ok, v = pcall(function() return DStore:GetAsync("u" .. plr.UserId) end)
		if ok and type(v) == "table" then p.xp, p.ren, p.gold = v.xp or 0, v.ren or 0, v.gold or 0; for _, id in ipairs(v.tree or {}) do p.tree[id] = true end end
	end
	DP[plr.UserId] = p
	return p
end
function drSync(plr)
	local p = drProg(plr)
	local l = p.lv or drLvl(p.xp) -- HEROES3: p.lv is the Dragon class level of his profile (set while he flies as that class)
	local ids = {}
	for id in pairs(p.tree) do ids[#ids + 1] = id end
	plr:SetAttribute("DLvl", l); plr:SetAttribute("DXP", math.floor(p.xp)); plr:SetAttribute("DNext", 40 * l * l)
	plr:SetAttribute("DGold", math.floor(p.gold)); plr:SetAttribute("DRank", drRankName(p.ren)); plr:SetAttribute("DStage", DR_STAGES[drEv(l) + 1])
	plr:SetAttribute("DTree", table.concat(ids, ","))
	plr:SetAttribute("DWing", drCount(p, "wings"))
end
function drSave(plr)
	local p = DP[plr.UserId]
	if not p or not DStore then return end
	local ids = {}
	for id in pairs(p.tree) do ids[#ids + 1] = id end
	pcall(function() DStore:SetAsync("u" .. plr.UserId, { xp = p.xp, ren = p.ren, gold = p.gold, tree = ids }) end)
end
function drBuy(plr, id)
	local p = drProg(plr)
	local n = DRBY[id]
	if not n or p.tree[id] then return end
	if (p.lv or drLvl(p.xp)) < n[6] then Fx:FireClient(plr, "msg", "Needs dragon level " .. n[6]) return end
	if n[7] ~= "" and not p.tree[n[7]] then Fx:FireClient(plr, "msg", "Learn " .. DRBY[n[7]][3] .. " first") return end
	if p.gold < n[5] then Fx:FireClient(plr, "msg", "Not enough dragon gold") return end
	p.gold -= n[5]
	p.tree[id] = true
	Fx:FireClient(plr, "msg", "Dragon skill: " .. n[3])
	drSync(plr); drSave(plr)
	for _, d in ipairs(dragons or {}) do if d.plr == plr then drApply(d) end end
end
function drApply(d)
	if not d.plr then return end
	local p = drProg(d.plr)
	local l = d.lv or drLvl(p.xp)
	local g = drCount(p, "grow")
	local f = d.max > 0 and d.hp / d.max or 1
	-- HEROES3: hpW, fireW, mendW are what the class adds (NaranxiaHeroKit.dragon: the kids' life factor and the wheel's nodes)
	d.max = math.floor((220 + 25 * (l - 1)) * (1 + 0.1 * g) * (d.hpW or 1))
	d.hp = d.max * f
	d.fireK = (1 + 0.3 * drCount(p, "fire")) * (d.fireW or 1)
	d.xpK = 1 + 0.1 * drCount(p, "bond")
	d.radK = 1 + 0.1 * drCount(p, "wide")
	d.ballN = drCount(p, "ball")
	d.roarN = drCount(p, "roar")
	d.mendK = (1 + 0.3 * drCount(p, "lungs")) * (d.mendW or 1)
	local sc = DR_EVS[drEv(l) + 1] * (1 + 0.06 * g)
	if d.sc ~= sc then pcall(function() d.m:ScaleTo(sc) end) d.sc = sc end
end
function drWaveEnd(w)
	for _, d in ipairs(dragons or {}) do
		if d.plr and d.plr.Parent then -- HEROES3: a class dragon earns the rider's renown and dragon gold too; its xp and level are its profile's
			local p = drProg(d.plr)
			local k = d.k or 0
			d.k = 0
			local l0 = drLvl(p.xp)
			if not d.cls then p.xp += (k * 2 + (10 + w * 5)) * (1 + 0.1 * drCount(p, "bond")) end
			p.ren += k * 0.4 + w * 2
			p.gold += math.floor((k + 20 + w * 10) * (1 + 0.15 * drCount(p, "gold")) + 0.5)
			if drLvl(p.xp) > l0 then Fx:FireClient(d.plr, "msg", "Your dragon reaches level " .. drLvl(p.xp)) end
			drSync(d.plr); drApply(d); drSave(d.plr)
		end
	end
end
game:GetService("Players").PlayerRemoving:Connect(function(plr) drSave(plr) end)
-- ===== the dragon (game: gameplay/dragon.js): a player may fly it (role Dragon); in a game without a rider it hatches at wave 10 and flies itself =====
local DRAGON = { dps = 85, rad = 10.4, reach = 72, ballCool = 6, roarCool = 18, roarRad = 144, roarSlow = 0.35, hp = 220, low = 24, claw = 14, clawR = 18,
	calm = 4, mend = 5, down = 20, diveCool = 14, diveR = 22, diveDmg = 260, eggWave = 10, aiSpd = 36 }
dragons = {}
local function dragonModel(col)
	local m = Instance.new("Model"); m.Name = "Dragon"
	local function b(name, cf, size, c)
		local p = Instance.new("Part")
		p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.Size = size; p.CFrame = cf; p.Color = c or col; p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth; p.Name = name; p.Parent = m
		return p
	end
	local belly = Color3.fromRGB(230, 196, 120)
	local root = b("Body", CFrame.new(0, 0, 0), Vector3.new(5, 4, 9))
	b("Belly", CFrame.new(0, -1.6, 0), Vector3.new(4, 1, 8), belly)
	b("Neck", CFrame.new(0, 1.6, -5.6) * CFrame.Angles(0.5, 0, 0), Vector3.new(2.4, 2.4, 4))
	b("Head", CFrame.new(0, 3, -8.4), Vector3.new(3.2, 2.6, 3.6))
	b("Snout", CFrame.new(0, 2.6, -10.8), Vector3.new(2.2, 1.6, 2))
	b("EyeL", CFrame.new(-1.62, 3.5, -9.2), Vector3.new(0.2, 0.6, 0.6), Color3.fromRGB(255, 210, 60))
	b("EyeR", CFrame.new(1.62, 3.5, -9.2), Vector3.new(0.2, 0.6, 0.6), Color3.fromRGB(255, 210, 60))
	b("HornL", CFrame.new(-1, 4.8, -7.4) * CFrame.Angles(-0.6, 0, 0), Vector3.new(0.6, 2, 0.6), belly)
	b("HornR", CFrame.new(1, 4.8, -7.4) * CFrame.Angles(-0.6, 0, 0), Vector3.new(0.6, 2, 0.6), belly)
	b("Tail1", CFrame.new(0, 0.4, 6.4), Vector3.new(2.6, 2.4, 4.4))
	b("Tail2", CFrame.new(0, 0.8, 10), Vector3.new(1.6, 1.6, 3.6))
	b("Tail3", CFrame.new(0, 1.2, 13), Vector3.new(1, 1, 3), belly)
	b("WingL", CFrame.new(-8, 1.8, -0.5) * CFrame.Angles(0, 0, 0.18), Vector3.new(11, 0.4, 7))
	b("WingR", CFrame.new(8, 1.8, -0.5) * CFrame.Angles(0, 0, -0.18), Vector3.new(11, 0.4, 7))
	for _, x in ipairs({ -1.8, 1.8 }) do for _, z in ipairs({ -2.6, 2.6 }) do b("Leg", CFrame.new(x, -3, z), Vector3.new(1.2, 2.4, 1.4)) end end
	m.PrimaryPart = root
	return m
end
-- HEROES3: what a dragon's fire, ball or dive does to one of the dead. A class dragon's damage is its hero's (NaranxiaHeroKit.dhit: the
-- kill, its xp, the numbers on his screen); the kingdom's own dragon strikes as before
function DRHIT(z, d, dmg, quiet)
	z.lastDragon = d
	z.lastBy = "dragon"
	if d.hk and BASTION and BASTION.dhit then BASTION.dhit(d.hk, z, dmg, quiet) else damageUnit(z, dmg) end
end
-- what a dragon takes: a class dragon as a hero does (HDMG: armour, guard, wards, shields)
function DRHURT(d, dmg)
	if d.cls and HDMG then dmg = HDMG(d, dmg) end
	d.hp -= dmg
	d.hurtT = os.clock()
end
function DRNEAR(x, z)
	local best, bd = nil, math.huge
	for _, d in ipairs(dragons) do if d.downT <= 0 then local q = (d.x - x) ^ 2 + (d.z - z) ^ 2 if q < bd then best, bd = d, q end end end
	return best
end
-- RINGRACE (game dragon.js race, #197): after each wave five rings hang in the sky round the castle, placed from the wave's number alone.
-- A ridden dragon that takes them in order within 60 s of the first wins gold for the kingdom (and its hero's reward); one race a wave,
-- gone when the next horde walks. d.rc: { rings taken, seconds left }, d.rw: the wave already raced
RACE = { w = -1, rings = {} }
function DRRINGS()
	if RACE.f then RACE.f:Destroy() end
	RACE.w = wave
	table.clear(RACE.rings)
	local f = Instance.new("Folder"); f.Name = "Rings"
	for i = 0, 4 do
		local a, r = wave * 2.4 + i * 1.3, 4 * (15 + 6 * (i % 2))
		local x, z = castle.x + math.cos(a) * r, castle.z + math.sin(a) * r
		local p = Vector3.new(x, math.max(groundY(x, z) or castle.y, castle.y) + 46 + 8 * (i % 3), z)
		RACE.rings[i + 1] = p
		local m = Instance.new("Model"); m.Name = "Ring" .. (i + 1)
		-- eight gold bars, the ring's face turned along the way round the castle
		local cf = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0, math.cos(a)))
		for k = 0, 7 do
			local b = Instance.new("Part")
			b.Anchored = true; b.CanCollide = false; b.CanQuery = false; b.CanTouch = false; b.CastShadow = false
			b.Material = Enum.Material.Neon; b.Color = Color3.fromRGB(255, 210, 60); b.Transparency = 0.5
			b.Size = Vector3.new(1.2, 10, 1.2)
			b.CFrame = cf * CFrame.Angles(0, 0, k * math.pi / 4) * CFrame.new(12, 0, 0)
			b.Parent = m
		end
		m:SetAttribute("Kind", "Ring"); m:SetAttribute("N", i + 1)
		m.Parent = f
	end
	f.Parent = workspace:FindFirstChild("Game") or workspace
	RACE.f = f
end
function DRRACE(d, dt)
	if not (wave >= 1 and phase == "rest") then
		d.rc = nil
		ASET(d.m, "Ring", 0)
		return
	end
	if RACE.w ~= wave or not RACE.f then DRRINGS() end
	if not d.rc then
		if d.rw == wave then return end
		d.rw = wave
		d.rc = { 0, 60 }
		ASET(d.m, "Ring", 1)
		Fx:FireClient(d.plr, "msg", "Ring race: fly through the five gold rings in the sky")
		return
	end
	local rc = d.rc
	if rc[1] > 0 then rc[2] -= dt end
	if rc[2] <= 0 then
		d.rc = nil
		ASET(d.m, "Ring", 0)
		Fx:FireClient(d.plr, "msg", "The race is lost: too slow")
		return
	end
	local g = RACE.rings[rc[1] + 1]
	if g and (d.x - g.X) ^ 2 + (d.z - g.Z) ^ 2 < 16 * 16 and math.abs(d.y - g.Y) < 16 then
		rc[1] += 1
		RING(g, "charge"); sfx("coin", g)
		if rc[1] >= 5 then
			d.rc = nil
			ASET(d.m, "Ring", 0)
			local gold = 60 + 10 * math.min(24, wave)
			res.g += gold
			sfx("fanfare")
			Fx:FireClient(d.plr, "banner", "RING RACE WON", "+" .. gold .. " gold for the kingdom")
			if BASTION and BASTION.drace then pcall(BASTION.drace, d, wave) end
		else ASET(d.m, "Ring", rc[1] + 1) end
	end
end
local function newDragon(plr, cls)
	local d = { plr = plr, x = castle.x, z = castle.z + castle.half + 20, y = castle.y + 80, face = 0, hp = DRAGON.hp, max = DRAGON.hp, ball = 0, roar = 0, dive = 0, hurtT = 0, downT = 0, ai = plr == nil, aim = nil, breath = false }
	d.m = dragonModel(plr and Color3.fromRGB(176, 40, 36) or Color3.fromRGB(60, 120, 70))
	d.weld = WELDM(d.m)
	d.fireK, d.radK, d.ballN, d.roarN, d.mendK, d.k = 1, 1, 1, 1, 1, 0
	d.m:SetAttribute("Kind", "Dragon"); d.m:SetAttribute("Rider", plr and plr.Name or "")
	-- HEROES3: a class dragon is its player's hero: its model lives among the units' with an Id, so every hero HUD finds it (HeroId)
	if cls then
		d.cls, d.id = true, newId()
		d.m:SetAttribute("Id", d.id)
		d.m.Parent = FU
	else d.m.Parent = workspace:FindFirstChild("Game") or workspace end
	dragons[#dragons + 1] = d
	return d
end
function dragonRole(plr)
	for _, d in ipairs(dragons) do if d.plr == plr then return end end
	-- one rider at a time, as in the game
	for _, d in ipairs(dragons) do if d.plr and d.plr.Parent then Fx:FireClient(plr, "msg", d.plr.DisplayName .. " already flies the dragon") return end end
	for i, d in ipairs(dragons) do if d.ai then d.m:Destroy(); table.remove(dragons, i) break end end
	local d = newDragon(plr)
	plr:SetAttribute("Dragon", true)
	drSync(plr); drApply(d)
	msg(plr.DisplayName .. " flies the dragon")
	return d
end
function dragonInput(plr, pos, aim, breath)
	for _, d in ipairs(dragons) do
		if d.plr == plr and d.downT <= 0 and typeof(pos) == "Vector3" and cmdFin(pos.X) and cmdFin(pos.Z) and cmdFin(pos.Y, 3000) then
			-- DRAGONSTEP: the rider moves at most 130 studs a second (Mighty Wings III fly about 55), so a client cannot teleport the dragon
			local now = os.clock()
			local lim = 130 * math.min(1, now - (d.inT or 0)) + 10
			d.inT = now
			local dx, dz = pos.X - d.x, pos.Z - d.z
			local dl = math.sqrt(dx * dx + dz * dz)
			if dl > lim then pos = Vector3.new(d.x + dx / dl * lim, pos.Y, d.z + dz / dl * lim) end
			local g = groundY(pos.X, pos.Z) or castle.y
			local lowOk = (d.lowT or 0) > os.clock()
			local top = g
			for _, st in pairs(structs) do if math.abs(st.x - pos.X) < st.half + 6 and math.abs(st.z - pos.Z) < st.half + 6 then top = math.max(top, st.y + ((st.t == "castle") and 70 or 30)) end end
			-- HEROES3 (landing, as in the game): the dragon may fly low and stand on the ground (the claws reach it under 24 studs, it mends
			-- three times faster landed by its castle); its floor is the ground, or the roof of the building under it
			d.x, d.z, d.y = pos.X, pos.Z, math.clamp(pos.Y, math.max(g + 5, top), g + 180)
			-- the aim is where the rider's mouse ray (600 studs) meets the ground: never farther than that from the dragon
			d.aim = (typeof(aim) == "Vector3" and cmdFin(aim.Y, 3000) and cmdFin(aim.X) and cmdFin(aim.Z) and (aim.X - d.x) ^ 2 + (aim.Z - d.z) ^ 2 < 700 * 700) and aim or nil
			d.breath = breath == true
		end
	end
end
function dragonSkill(plr, k)
	-- HEROES3: true when the skill was used (NaranxiaHeroKit keeps its cooldown for the hero HUD); the damage goes through DRHIT, over
	-- the tick's grid of the dead instead of every unit
	for _, d in ipairs(dragons) do
		if d.plr == plr and d.downT <= 0 then
			local c = os.clock()
			if k == "ball" and d.ball <= c and d.aim and d.ballN > 0 then
				d.ball = c + DRAGON.ballCool
				local a = d.aim
				RING(a, "charge")
				arrow(Vector3.new(d.x, d.y, d.z), a, "bomb")
				sfx("dragonball", Vector3.new(d.x, d.y, d.z)); task.delay(0.7, sfx, "boom", a)
				local br, bd = 16 * (1 + 0.25 * (d.ballN - 1)), 120 * (1 + 0.35 * (d.ballN - 1)) * (d.fireW or 1)
				task.delay(0.7, function()
					if not table.find(dragons, d) then return end
					for _, z in ipairs(table.clone(GRIDBOX(ZG, a.X, a.Z, br))) do
						if units[z.id] and (z.x - a.X) ^ 2 + (z.z - a.Z) ^ 2 < br * br then DRHIT(z, d, bd) end
					end
				end)
				return true
			elseif k == "roar" and d.roar <= c and d.roarN > 0 then
				d.roar = c + DRAGON.roarCool
				RING(Vector3.new(d.x, d.y, d.z), "cry"); sfx("dragonroar", Vector3.new(d.x, d.y, d.z))
				for _, z in pairs(units) do if z.team == "zombie" and (z.x - d.x) ^ 2 + (z.z - d.z) ^ 2 < DRAGON.roarRad ^ 2 then z.rslT = c + 5 + d.roarN end end
				return true
			elseif k == "dive" and d.dive <= c then
				d.dive = c + DRAGON.diveCool
				local g = groundY(d.x, d.z) or castle.y
				d.y = g + 6
				d.lowT = c + 2
				RING(Vector3.new(d.x, g, d.z), "stomp"); sfx("boom", Vector3.new(d.x, g, d.z))
				-- the game's dive: 260, 3 % more a wave, sixty bodies at most
				local n, dd = 0, DRAGON.diveDmg * (1 + 0.03 * wave) * (d.fireW or 1)
				for _, z in ipairs(table.clone(GRIDBOX(ZG, d.x, d.z, DRAGON.diveR))) do
					if n < 60 and units[z.id] and (z.x - d.x) ^ 2 + (z.z - d.z) ^ 2 < DRAGON.diveR ^ 2 then n += 1; DRHIT(z, d, dd) end
				end
				return true
			end
		end
	end
	return false
end
local dClock = os.clock()
-- ASET: an attribute written only when its value changed
function ASET(inst, k, v) if inst:GetAttribute(k) ~= v then inst:SetAttribute(k, v) end end
function dragonTick()
	local c = os.clock()
	local dt = math.min(0.5, c - dClock)
	dClock = c
	if not castle or not structs[castle.id] then return end
	if RACE.f and (phase ~= "rest" or RACE.w ~= wave) then RACE.f:Destroy(); RACE.f = nil; RACE.w = -1 end -- the rings go when the horde walks
	-- the solo dragon hatches at wave 10 when nobody rides one
	if #dragons == 0 and wave >= DRAGON.eggWave then newDragon(nil); banner("THE EGG HAS HATCHED", "A dragon flies for your kingdom"); if ach then pcall(ach, "egg") end end
	for i = #dragons, 1, -1 do
		local d = dragons[i]
		if d.plr and not d.plr.Parent then d.m:Destroy(); table.remove(dragons, i) continue end
		if d.downT > 0 then
			d.downT -= dt
			if d.downT <= 0 then
				d.hp = d.max; d.x, d.z, d.y = castle.x, castle.z + castle.half + 20, castle.y + 80
				d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0))
				d.px, d.ax = nil, nil -- NETSNAP: placed by hand: the next packet and box start from here
				d.m.Parent = d.cls and FU or (workspace:FindFirstChild("Game") or workspace)
				if d.cls and BASTION and BASTION.drose then pcall(BASTION.drose, d) end -- HEROES3: his hero stands again (HeroId, Respawn)
			end
			continue
		end
		local g = groundY(d.x, d.z) or castle.y
		if d.ai then
			-- fly to the thick of the horde, breathe on it, come home when it is clear
			local tx, tz, best = castle.x, castle.z + castle.half + 20, 0
			-- DRAGONGRID: the highest weight is the zombie nearest the castle: the tick's grid in two rings, else all its buckets
			local zn = GRIDNEAR(ZG, castle.x, castle.z, 64, nil, true) or GRIDNEAR(ZG, castle.x, castle.z, 256, nil, true)
			if not zn then
				local bd = math.huge
				for _, bk in ipairs(ZG.used) do for _, z in ipairs(bk) do
					local d2 = (z.x - castle.x) ^ 2 + (z.z - castle.z) ^ 2
					if d2 < bd and units[z.id] then bd, zn = d2, z end
				end end
			end
			if zn then best, tx, tz = 1 / (1 + ((zn.x - castle.x) ^ 2 + (zn.z - castle.z) ^ 2) / 40000), zn.x, zn.z end
			local dx, dz = tx - d.x, tz - d.z
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist > 30 then d.x += dx / dist * DRAGON.aiSpd * dt; d.z += dz / dist * DRAGON.aiSpd * dt; d.face = math.atan2(-dx, -dz) end
			d.y += ((g + 40) - d.y) * math.min(1, dt * 2)
			d.aim = best > 0 and Vector3.new(tx, groundY(tx, tz) or g, tz) or nil
			d.breath = best > 0 and dist < DRAGON.reach
			if best > 0 and d.ball <= c then d.ball = c + DRAGON.ballCool * 1.5 end
		elseif d.aim then
			d.face = math.atan2(-(d.aim.X - d.x), -(d.aim.Z - d.z))
		end
		-- the breath burns what stands in it
		if d.breath and d.aim and (Vector3.new(d.aim.X, 0, d.aim.Z) - Vector3.new(d.x, 0, d.z)).Magnitude < DRAGON.reach then
			local rr = DRAGON.rad * d.radK
			-- the zombies of the grid in the breath's square (a copy: the grid's result table is shared)
			for _, z in ipairs(table.clone(GRIDBOX(ZG, d.aim.X, d.aim.Z, rr + 4))) do
				if units[z.id] and (z.x - d.aim.X) ^ 2 + (z.z - d.aim.Z) ^ 2 < rr ^ 2 then DRHIT(z, d, DRAGON.dps * d.fireK * dt, true) end
			end
		end
		-- the horde claws it when it flies low over them
		if d.y - g < DRAGON.low then
			local n = GRIDNEAR(ZG, d.x, d.z, DRAGON.clawR, nil, true) and 1 or 0
			if n > 0 then DRHURT(d, DRAGON.claw * (1 + 0.03 * wave) * dt) end
		end
		if c - d.hurtT > DRAGON.calm and d.hp < d.max then
			local home = (d.x - castle.x) ^ 2 + (d.z - castle.z) ^ 2 < (castle.half + 40) ^ 2
			d.hp = math.min(d.max, d.hp + DRAGON.mend * d.mendK * (home and 3 or 1) * dt)
		end
		if d.hp <= 0 then
			-- HEROES3: a class dragon falls and rises by the heroes' rules (NaranxiaHeroKit.dfell: the delay, the countdown on his screen)
			local hd = d.cls and BASTION and BASTION.dfell and BASTION.dfell(d)
			d.downT = hd or DRAGON.down
			d.m.Parent = nil
			d.breath, d.rc = false, nil
			if not hd then msg("The dragon falls - it will fly again in " .. DRAGON.down .. " s") end
		else
			-- NETSNAP: written only when it moved; a welded dragon goes in the packets (the aim only while it breathes: nobody reads it else)
			if d.px ~= d.x or d.pz ~= d.z or d.py ~= d.y or d.pf ~= d.face then
				d.px, d.py, d.pz, d.pf = d.x, d.y, d.z, d.face
				if not (d.weld and NET and NET.moved(d, "d")) then d.m:PivotTo(CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, d.face, 0)) end
			end
			ASET(d.m, "HP", math.floor(d.hp)); ASET(d.m, "MaxHP", d.max)
			ASET(d.m, "Breath", d.breath and d.aim ~= nil)
			if d.aim and d.breath then ASET(d.m, "Aim", d.aim) end
			ASET(d.m, "CdBall", d.ball); ASET(d.m, "CdRoar", d.roar); ASET(d.m, "CdDive", d.dive)
			if d.cls then ASET(d.m, "Landed", d.y - g < 8); DRRACE(d, dt) end
		end
	end
end
RunService.Heartbeat:Connect(function() if State:GetAttribute("Started") then local ok, e = pcall(dragonTick) if not ok then warn("dragon: " .. tostring(e)) end end end)
-- ===== wild animals (game: gameplay/wildlife.js) and the dragon's hunters (game: gameplay/dragon.js) =====
-- deer graze and give food, wolves hunt at deep night and never step into the light, crows of the dead fly with the horde from wave 8,
-- winged hunters come for a dragon from wave 6
local WLD = {}
local wildFolder
local WCOL = { deer = Color3.fromRGB(150, 96, 56), wolf = Color3.fromRGB(120, 122, 128), crow = Color3.fromRGB(30, 30, 36), hunt = Color3.fromRGB(70, 40, 90) }
local function wbox(m, cf, size, col)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth; p.Parent = m
	return p
end
local function wildModel(k)
	local m = Instance.new("Model"); m.Name = k
	local c = WCOL[k]
	if k == "deer" or k == "wolf" then
		local h = (k == "deer") and 2.6 or 1.6
		local root = wbox(m, CFrame.new(0, h + 0.9, 0), Vector3.new(1.8, 1.6, 3.6), c)
		wbox(m, CFrame.new(0, h + 1.9, -2.2), Vector3.new(1.2, 1.2, 1.6), c)
		wbox(m, CFrame.new(0, h + 1.8, -3.2), Vector3.new(0.7, 0.6, 0.8), (k == "deer") and Color3.fromRGB(60, 40, 30) or Color3.fromRGB(40, 40, 44))
		for _, x in ipairs({ -0.6, 0.6 }) do for _, z in ipairs({ -1.3, 1.3 }) do wbox(m, CFrame.new(x, h / 2, z), Vector3.new(0.4, h, 0.4), c) end end
		if k == "deer" then
			wbox(m, CFrame.new(0, h + 1.2, 1.9), Vector3.new(1, 0.8, 0.3), Color3.fromRGB(236, 226, 206))
			for _, x in ipairs({ -0.5, 0.5 }) do wbox(m, CFrame.new(x, h + 3, -2.2) * CFrame.Angles(0, 0, x * 0.8), Vector3.new(0.25, 1.6, 0.25), Color3.fromRGB(200, 180, 140)) end
		else
			wbox(m, CFrame.new(0, h + 1.2, 2.2) * CFrame.Angles(0.6, 0, 0), Vector3.new(0.5, 0.5, 1.6), c)
			for _, x in ipairs({ -0.35, 0.35 }) do wbox(m, CFrame.new(x, h + 2.6, -2), Vector3.new(0.3, 0.5, 0.3), c) end
		end
		m.PrimaryPart = root
	else
		local big = (k == "hunt") and 1.8 or 1
		local root = wbox(m, CFrame.new(), Vector3.new(0.8, 0.8, 1.6) * big, c)
		wbox(m, CFrame.new(-1.4 * big, 0.2, 0), Vector3.new(2.2 * big, 0.15, 1.2 * big), c)
		wbox(m, CFrame.new(1.4 * big, 0.2, 0), Vector3.new(2.2 * big, 0.15, 1.2 * big), c)
		wbox(m, CFrame.new(0, 0.1, -1 * big), Vector3.new(0.3, 0.3, 0.5) * big, (k == "hunt") and Color3.fromRGB(255, 80, 80) or Color3.fromRGB(230, 180, 60))
		m.PrimaryPart = root
	end
	return m
end
local function addWild(k, x, z, y)
	if not wildFolder or not wildFolder.Parent then wildFolder = Instance.new("Folder"); wildFolder.Name = "Wildlife"; wildFolder.Parent = workspace:FindFirstChild("Game") or workspace end
	local w = { k = k, x = x, z = z, y = y or groundY(x, z) or castle.y, hp = ({ deer = 30, wolf = 40, crow = 12, hunt = 80 })[k], tx = x, tz = z, think = 0, face = 0 }
	w.m = wildModel(k)
	w.weld = WELDM(w.m)
	w.m:SetAttribute("Kind", "Wild"); w.m:SetAttribute("Type", k)
	w.m.Parent = wildFolder
	WLD[#WLD + 1] = w
	return w
end
-- WILDLIST: the animals look only through the kingdom's men (PLIST, kept by the tick and spawnUnit), not every unit, sixty times a second
PLIST = PLIST or {}
WF_ARCHER = function(v) return v.t == "archer" end
WF_PEASANT = function(v) return v.t == "peasant" end
WF_NOTPEASANT = function(v) return v.t ~= "peasant" end
WCNT = { deer = 0, wolf = 0, crow = 0, hunt = 0 }
local function nearestUnit(x, z, r, filter)
	local best, bd = nil, r * r
	for _, u in ipairs(PLIST) do
		if u.team == "player" and units[u.id] and (not filter or filter(u)) then
			local d2 = (u.x - x) ^ 2 + (u.z - z) ^ 2
			if d2 < bd then best, bd = u, d2 end
		end
	end
	return best, math.sqrt(bd)
end
local wClock = os.clock()
function wildTick()
	local c = os.clock()
	local dt = math.min(0.5, c - wClock)
	wClock = c
	if not castle or not structs[castle.id] then return end
	local cnt = WCNT
	cnt.deer, cnt.wolf, cnt.crow, cnt.hunt = 0, 0, 0, 0
	for _, w in ipairs(WLD) do cnt[w.k] += 1 end
	-- spawning
	if cnt.deer < 6 and math.random() < dt * 0.2 then
		for _ = 1, 20 do
			local a, r = math.random() * 6.28, 160 + math.random() * 260
			local x, z = castle.x + math.cos(a) * r, castle.z + math.sin(a) * r
			if groundY(x, z) then addWild("deer", x, z) break end
		end
	end
	local deep = (nightLv or 0) >= 0.5
	local wantW = deep and math.min(8, 2 + wave // 5) or 0
	if cnt.wolf < wantW and math.random() < dt * 0.5 then
		for _ = 1, 20 do
			local a, r = math.random() * 6.28, 120 + math.random() * 120
			local x, z = castle.x + math.cos(a) * r, castle.z + math.sin(a) * r
			if groundY(x, z) and not (litAt and litAt(x, z)) then addWild("wolf", x, z) break end
		end
	end
	local wantC = (phase == "wave" and wave >= 8) and math.min(8, 2 + (wave - 8) // 4) or 0
	if cnt.crow < wantC and math.random() < dt * 0.5 then
		for _, z in pairs(units) do if z.team == "zombie" then addWild("crow", z.x, z.z, z.y + 14) break end end
		-- the first crows of a wave: the game's warning and the King's word (odd waves / even waves)
		if CROWW ~= wave then
			CROWW = wave
			msg("Crows of the dead fly over the walls: archers bring them down")
			kingSay(wave % 2 == 1 and "The sky goes black. Guard the peasants!" or "Crows! Archers, bring them down!")
		end
	end
	local rider
	for _, d in ipairs(dragons or {}) do if d.downT <= 0 then rider = d break end end
	if rider and wave >= 6 and phase == "wave" and cnt.hunt < math.min(4, 1 + (wave - 6) // 4) and math.random() < dt * 0.3 and #lanes > 0 then
		local L = lanes[math.random(#lanes)]
		addWild("hunt", L.x, L.z, (groundY(L.x, L.z) or castle.y) + 40)
	end
	-- behaviour
	for i = #WLD, 1, -1 do
		local w = WLD[i]
		local g = groundY(w.x, w.z) or w.y
		local spd, gone = 6, false
		if w.k == "deer" then
			local u, d = nearestUnit(w.x, w.z, 24)
			if u then
				local dx, dz = w.x - u.x, w.z - u.z
				local l = math.max(0.1, math.sqrt(dx * dx + dz * dz))
				w.tx, w.tz, spd = w.x + dx / l * 20, w.z + dz / l * 20, 16
				local hunter = nearestUnit(w.x, w.z, 28, WF_ARCHER)
				local melee = nearestUnit(w.x, w.z, 8.8, WF_NOTPEASANT)
				if melee or hunter then res.f += 20; msg("A deer is brought down: +20 food"); gone = true end
			else
				w.think -= dt
				if w.think <= 0 then w.think = 3 + math.random() * 4; w.tx, w.tz = w.x + (math.random() - 0.5) * 30, w.z + (math.random() - 0.5) * 30 end
				spd = 3
			end
		elseif w.k == "wolf" then
			if not deep then gone = true end
			local u = nearestUnit(w.x, w.z, 200, WF_PEASANT) or nearestUnit(w.x, w.z, 200)
			if u then
				w.tx, w.tz, spd = u.x, u.z, 15
				if (u.x - w.x) ^ 2 + (u.z - w.z) ^ 2 < 4.8 * 4.8 then damageUnit(u, 12 * dt) end
			end
			local s2 = nearestUnit(w.x, w.z, 6, WF_NOTPEASANT)
			if s2 then w.hp -= 20 * dt end
			if w.hp <= 0 then res.f += 8; gone = true end
		elseif w.k == "crow" or w.k == "hunt" then
			local tx, tz, ty
			if w.k == "crow" then
				if phase ~= "wave" then gone = true end
				local u = nearestUnit(w.x, w.z, 400, WF_PEASANT) or nearestUnit(w.x, w.z, 400)
				if u then tx, tz, ty = u.x, u.z, u.y + 3; if (u.x - w.x) ^ 2 + (u.z - w.z) ^ 2 < 9 then damageUnit(u, 6 * dt) end end
				local a = nearestUnit(w.x, w.z, 28, WF_ARCHER) or nearestUnit(w.x, w.z, 6, WF_NOTPEASANT)
				if a then w.hp -= 10 * dt end
			else
				if not rider or phase ~= "wave" then gone = true
				else
					local rider = DRNEAR(w.x, w.z) or rider -- HEROES3: several dragons fly at once
					tx, tz, ty = rider.x, rider.z, rider.y
					if (rider.x - w.x) ^ 2 + (rider.z - w.z) ^ 2 + (rider.y - w.y) ^ 2 < 10.4 ^ 2 then DRHURT(rider, 8 * dt) end
					if rider.breath and rider.aim and (rider.aim - Vector3.new(w.x, w.y, w.z)).Magnitude < 18 then w.hp -= 85 * (rider.fireK or 1) * dt end
					if (Vector3.new(w.x, w.y, w.z) - Vector3.new(rider.x, rider.y, rider.z)).Magnitude < 16 and rider.breath then w.hp -= 40 * dt end
				end
			end
			if tx then
				local dx, dy, dz = tx - w.x, ty - w.y, tz - w.z
				local l = math.max(0.1, math.sqrt(dx * dx + dy * dy + dz * dz))
				local v = (w.k == "hunt") and 30 or 18
				w.x += dx / l * v * dt; w.y += dy / l * v * dt; w.z += dz / l * v * dt
				w.face = math.atan2(-dx, -dz)
			end
			if w.hp <= 0 then gone = true; if w.k == "hunt" then msg("A hunter falls") end end
			w.tx, w.tz = w.x, w.z
		end
		if gone then
			w.m:Destroy(); table.remove(WLD, i)
		else
			if w.k == "deer" or w.k == "wolf" then
				local dx, dz = w.tx - w.x, w.tz - w.z
				local l = math.sqrt(dx * dx + dz * dz)
				if l > 0.5 then
					local nx, nz = w.x + dx / l * math.min(l, spd * dt), w.z + dz / l * math.min(l, spd * dt)
					local ny = groundY(nx, nz)
					local blocked = (not ny) or math.abs(ny - g) > 8.5 or (w.k == "wolf" and litAt and #LITL > 0 and litAt(nx, nz))
					if not blocked then w.x, w.z, w.y = nx, nz, ny; w.face = math.atan2(-dx, -dz) end
				end
			end
			-- NETSNAP: written only when it moved (it was sixty writes a second for each part of each animal)
			if w.px ~= w.x or w.pz ~= w.z or w.py ~= w.y or w.pf ~= w.face then
				w.px, w.py, w.pz, w.pf = w.x, w.y, w.z, w.face
				if not (w.weld and NET and NET.moved(w, "w")) then w.m:PivotTo(CFrame.new(w.x, w.y, w.z) * CFrame.Angles(0, w.face, 0)) end
			end
		end
	end
end
RunService.Heartbeat:Connect(function() if State:GetAttribute("Started") then local t0 = os.clock() local ok, e = pcall(wildTick) PROFT("wild", t0) if not ok then warn("wild: " .. tostring(e)) end end end)
-- ===== the keep (game: construction.js): four finished towers standing as a 2 x 2 square merge into a keep =====
function keepTick()
	for _, a in pairs(structs) do
		if a.t == "tower" and a.built >= 1 then
			local S2 = a.half * 2
			local b, c2, d
			for _, o in pairs(structs) do
				if o.t == "tower" and o.built >= 1 and o ~= a then
					if math.abs(o.x - (a.x + S2)) < 1 and math.abs(o.z - a.z) < 1 then b = o end
					if math.abs(o.x - a.x) < 1 and math.abs(o.z - (a.z + S2)) < 1 then c2 = o end
					if math.abs(o.x - (a.x + S2)) < 1 and math.abs(o.z - (a.z + S2)) < 1 then d = o end
				end
			end
			if b and c2 and d then
				local f = (a.hp + b.hp + c2.hp + d.hp) / (a.max + b.max + c2.max + d.max)
				local tier = math.min(a.tier or 0, b.tier or 0, c2.tier or 0, d.tier or 0)
				for _, o in ipairs({ a, b, c2, d }) do structs[o.id] = nil; o.m:Destroy() end
				local k = addStruct("keep", a.x + S2 / 2, a.z + S2 / 2, math.max(a.y, b.y, c2.y, d.y), true, 0, tier)
				k.hp = k.max * f; k.m:SetAttribute("HP", math.floor(k.hp))
				msg("Four towers merged into a keep")
				if ach then pcall(ach, "keep") end
				return
			end
		end
	end
end
-- ===== dead camps and ancient ruins (game: ai/camps.js, gameplay/ruins.js) =====
local camps, ruins = {}, {}
local featFolder
local function blk(m, cf, size, col, mat)
	local p = Instance.new("Part")
	p.Anchored = true; p.CanCollide = false; p.Size = size; p.CFrame = cf; p.Color = col; p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local function freeSpot(rMin, rMax)
	for _ = 1, 60 do
		local a = math.random() * math.pi * 2
		local r = rMin + math.random() * (rMax - rMin)
		local x, z = castle.x + math.cos(a) * r, castle.z + math.sin(a) * r
		local y = groundY(x, z)
		if y and y > castle.y - 30 then
			local ok = true
			for _, n in pairs(nodes) do if math.abs(n.x - x) < 10 and math.abs(n.z - z) < 10 then ok = false break end end
			for _, c in ipairs(camps) do if (c.x - x) ^ 2 + (c.z - z) ^ 2 < 80 * 80 then ok = false end end
			for _, c in ipairs(ruins) do if (c.x - x) ^ 2 + (c.z - z) ^ 2 < 60 * 60 then ok = false end end
			if ok then return x, y, z end
		end
	end
end
function worldFeatures()
	if featFolder then featFolder:Destroy() end
	featFolder = Instance.new("Folder"); featFolder.Name = "Features"; featFolder.Parent = workspace:FindFirstChild("Game") or workspace
	camps, ruins = {}, {}
	for i = 1, 6 do
		local x, y, z = freeSpot(HEROMODE and 150 or 270, HEROMODE and 320 or 470) -- HEROES3: a hero walks there between two waves
		if x then
			local m = Instance.new("Model"); m.Name = "DeadCamp"
			local c = CFrame.new(x, y, z)
			blk(m, c * CFrame.new(0, 0.6, 0), Vector3.new(2.4, 1.2, 2.4), Color3.fromRGB(60, 50, 44))
			local fire = blk(m, c * CFrame.new(0, 1.6, 0), Vector3.new(1.4, 1.2, 1.4), Color3.fromRGB(120, 230, 90), Enum.Material.Neon)
			local L = Instance.new("PointLight"); L.Color = Color3.fromRGB(120, 255, 100); L.Range = 18; L.Brightness = 1.5; L.Parent = fire
			for k = 0, 5 do
				local a = k * math.pi / 3
				blk(m, c * CFrame.new(math.cos(a) * 9, 2, math.sin(a) * 9) * CFrame.Angles(0.25 * math.sin(a), 0, 0.25 * math.cos(a)), Vector3.new(0.7, 4, 0.7), Color3.fromRGB(70, 56, 40))
				blk(m, c * CFrame.new(math.cos(a) * 9, 4.3, math.sin(a) * 9), Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(214, 206, 186))
			end
			for k = 0, 1 do blk(m, c * CFrame.Angles(0, k * 2 + 0.6, 0) * CFrame.new(5, 1.5, 0) * CFrame.Angles(0, 0, 0.6), Vector3.new(0.4, 4.6, 4), Color3.fromRGB(80, 74, 66)) end
			m:SetAttribute("Kind", "Camp")
			m.Parent = featFolder
			local d = math.sqrt((x - castle.x) ^ 2 + (z - castle.z) ^ 2) / 4
			camps[#camps + 1] = { x = x, z = z, y = y, m = m, n = 8 + math.floor(d / 10), act = false, us = {}, d = d }
		end
	end
	local KINDS = { { "an old vault of coins and stone", { g = 1, s = 0.6 } }, { "a ruined granary and woodpile", { w = 1, f = 0.8 } }, { "a forgotten treasury", { g = 1.6 } } }
	for i = 1, 5 do
		local x, y, z = freeSpot(HEROMODE and 90 or 120, HEROMODE and 280 or 440)
		if x then
			local m = Instance.new("Model"); m.Name = "Ruins"
			local c = CFrame.new(x, y, z) * CFrame.Angles(0, math.random() * 6.28, 0)
			for k = 0, 3 do
				local a = k * math.pi / 2
				local h = 3 + (k % 3) * 2.5
				blk(m, c * CFrame.new(math.cos(a) * 6, h / 2, math.sin(a) * 6), Vector3.new(2, h, 2), Color3.fromRGB(150, 146, 136))
			end
			blk(m, c * CFrame.new(0, 0.3, 0), Vector3.new(14, 0.6, 14), Color3.fromRGB(120, 116, 108))
			blk(m, c * CFrame.new(-3, 5.6, 0) * CFrame.Angles(0, 0, 0.2), Vector3.new(9, 1.4, 2), Color3.fromRGB(150, 146, 136))
			local chest = blk(m, c * CFrame.new(0, 1.3, 0), Vector3.new(2.4, 1.6, 1.6), Color3.fromRGB(120, 80, 40))
			blk(m, c * CFrame.new(0, 1.4, -0.82), Vector3.new(0.5, 0.5, 0.1), Color3.fromRGB(230, 190, 70))
			m:SetAttribute("Kind", "Ruins")
			m.Parent = featFolder
			ruins[#ruins + 1] = { x = x, z = z, m = m, chest = chest, k = KINDS[(i - 1) % 3 + 1], d = math.sqrt((x - castle.x) ^ 2 + (z - castle.z) ^ 2) / 4 }
		end
	end
end
local NAME = { g = "gold", w = "wood", s = "stone", f = "food" }
function featureTick()
	for _, r in ipairs(ruins) do
		if not r.done then
			for _, u in pairs(units) do
				if u.team == "player" and (u.owner or not HEROMODE) and (u.x - r.x) ^ 2 + (u.z - r.z) ^ 2 < 10 * 10 then
					r.done = true
					r.m:SetAttribute("Done", true)
					if BASTION and BASTION.loot then pcall(BASTION.loot, "chest", r.x, r.z, r.d) end -- HEROES3: coins and xp to the heroes there
					local base, got = 40 + r.d * 0.8, {}
					for k, f in pairs(r.k[2]) do local n = math.floor(base * f + 0.5); res[k] += n; got[#got + 1] = "+" .. n .. " " .. NAME[k] end
					if ach then pcall(ach, "chest") end
					msg("Ruins explored: " .. r.k[1] .. " (" .. table.concat(got, ", ") .. ")")
					if r.chest then r.chest.Color = Color3.fromRGB(60, 44, 30) end
					break
				end
			end
		end
	end
	local nz = 0
	for _, u in pairs(units) do if u.team == "zombie" then nz += 1 end end
	for _, c in ipairs(camps) do
		if not c.act and c.n > 0 then
			local near = false
			for _, u in pairs(units) do if u.team == "player" and (u.x - c.x) ^ 2 + (u.z - c.z) ^ 2 < 110 * 110 then near = true break end end
			if near and nz < 420 then
				c.act = true
				c.us = {}
				for _ = 1, c.n do
					local r = math.random()
					local ty = r < 0.68 and "husk" or r < 0.93 and "zombie" or r < 0.985 and "runner" or "brute"
					local z = spawnUnit(ty, c.x + (math.random() - 0.5) * 28, c.z + (math.random() - 0.5) * 28, "zombie")
					z.camp = c
					c.us[#c.us + 1] = z
				end
			end
		elseif c.act then
			local alive = {}
			for _, z in ipairs(c.us) do if units[z.id] then alive[#alive + 1] = z end end
			c.us = alive
			c.n = #alive
			if c.n == 0 then
				c.act = false
				local g = math.floor(50 + c.d * 1.2)
				res.g += g
				msg("Dead camp cleared: +" .. g .. " gold")
				c.m:SetAttribute("Done", true)
				if BASTION and BASTION.loot then pcall(BASTION.loot, "camp", c.x, c.z, c.d) end
				for _, p in ipairs(c.m:GetDescendants()) do if p:IsA("BasePart") and p.Material == Enum.Material.Neon then p.Material = Enum.Material.SmoothPlastic; p.Color = Color3.fromRGB(40, 40, 40) end if p:IsA("PointLight") then p.Enabled = false end end
			end
		end
	end
end
-- ===== events with a choice (game: gameplay/events.js): the merchant caravan (wave % 4 = 2) and the rebel envoys (wave % 6 = 4) =====
local EV_TTL, EV_ESC, EV_ESCK = 30, 40, 2.5
local evCur, evQ, evPay, evN, evWave, renown = nil, {}, {}, 0, 0, 0
local function evShow()
	local e = evCur
	State:SetAttribute("EvId", e and e.i or 0)
	if not e then return end
	State:SetAttribute("EvK", e.k); State:SetAttribute("EvExp", e.exp)
	if e.k == "car" then
		-- the game's banner title and buttons; the line under it is the game's tooltip of each button (ui/event-bar.js)
		local em = (hasEmbassy and not e.emb) and 1.5 or 1
		State:SetAttribute("EvT", "Merchant caravan")
		State:SetAttribute("EvD", "You receive " .. math.floor(e.a.g * em + 0.5) .. " gold, " .. math.floor(e.a.w * em + 0.5) .. " wood and " .. math.floor(e.a.s * em + 0.5) .. " stone now   |   Pays " .. math.floor(e.a.g * EV_ESCK * em + 0.5) .. " gold in " .. EV_ESC .. " s, no wood or stone")
		State:SetAttribute("Ev0", "Take the goods now"); State:SetAttribute("Ev1", "Escort it to market")
	else
		local em = (hasEmbassy and not e.emb) and 1.5 or 1
		State:SetAttribute("EvT", "Rebel envoys")
		State:SetAttribute("EvD", "You receive " .. math.floor(e.a.g * em + 0.5) .. " gold and " .. math.floor(e.a.f * em + 0.5) .. " food   |   Renown +1 (now " .. (renown + 1) .. ")")
		State:SetAttribute("Ev0", "Accept the tribute"); State:SetAttribute("Ev1", "Refuse and gain renown")
	end
end
local function evPush(e)
	evN += 1
	e.i = evN
	if evCur then evQ[#evQ + 1] = e else e.exp = workspace:GetServerTimeNow() + EV_TTL; evCur = e; if not HEROMODE then evShow() end end
end
function resolveEvent(id, c)
	local e = evCur
	if not e or e.i ~= id then return end
	evCur = nil
	c = (c == 1) and 1 or 0
	if hasEmbassy and not e.emb then e.emb = true; for k, v in pairs(e.a) do e.a[k] = math.floor(v * 1.5) end end
	if e.k == "car" then
		if c == 0 then res.g += e.a.g; res.w += e.a.w; res.s += e.a.s; msg("A merchant caravan passes: +" .. e.a.g .. " gold, +" .. e.a.w .. " wood, +" .. e.a.s .. " stone")
		else local g = math.floor(e.a.g * EV_ESCK) evPay[#evPay + 1] = { t = os.clock() + EV_ESC, g = g } msg("The caravan is escorted: it pays " .. g .. " gold in " .. EV_ESC .. " s") end
	else
		if c == 0 then res.g += e.a.g; res.f += e.a.f; msg("Tribute of the rebel camps: +" .. e.a.g .. " gold, +" .. e.a.f .. " food")
		else renown += 1; State:SetAttribute("Renown", renown); msg("Tribute refused: renown " .. renown) end
	end
	local nx = table.remove(evQ, 1)
	if nx then nx.exp = workspace:GetServerTimeNow() + EV_TTL; evCur = nx end
	evShow()
end
function eventTick()
	if wave ~= evWave and phase == "wave" then
		evWave = wave
		if wave % 4 == 2 then evPush({ k = "car", a = { g = 40 + wave * 10, w = 30 + wave * 6, s = 20 + wave * 5 } }) end
		if wave % 6 == 4 then evPush({ k = "env", a = { g = 30 + wave * 6, f = 40 + wave * 5 } }) end
	end
	-- HEROES3: no vote in the heroes' game: the first choice at once
	if evCur and HEROMODE then
		if evCur.k == "car" and BASTION and BASTION.loot and castle then pcall(BASTION.loot, "caravan", castle.x, castle.z, 0) end
		resolveEvent(evCur.i, 0)
	end
	if evCur and workspace:GetServerTimeNow() > evCur.exp then resolveEvent(evCur.i, 0) end
	local c = os.clock()
	for i = #evPay, 1, -1 do
		if evPay[i].t <= c then res.g += evPay[i].g; msg("The caravan reaches the market: +" .. evPay[i].g .. " gold"); table.remove(evPay, i) end
	end
end
-- ===== wave bosses (game: ai/wave-boss.js): a giant brute every 10th wave, a stomp every 6.5 s, and one power each =====
BOSSN = { "The Knight of Darkness", "The Bell-Bearer", "The Frost King", "The Hive Queen" }
local BOSSL = { "He swore to hold the light. The dark kept his oath, and kept him.", "He rang the last bell of the old world. The dead still answer.",
	"He ruled the northern snows. The cold still obeys him.", "She fed a whole city to her brood. The brood remembers." }
local bossWave, theBoss = 0, nil
function bossNear(x, z, r)
	return theBoss and units[theBoss.id] and theBoss.bn == 0 and (theBoss.x - x) ^ 2 + (theBoss.z - z) ^ 2 < r * r
end
-- MOVEK: the speed factors of the game's moveTo (gameplay/movement.js), same values (SLOWK and SWSP are in Config spd, NaranxiaRules)
function spdMul(u)
	local c: number, m: number = os.clock(), 1
	if pathMul then m *= pathMul(u.x, u.z) end
	if u.chargeT and u.chargeT > c then m *= 2.2 end
	-- the mount (#121): with a stable the King rides once he has neither struck nor been struck for 5 s
	if hasStable and u.t == "king" and u.team == "player" and c - (u.ftT or -99) > 5 then m *= 2 end
	if u.rslT and u.rslT > c then m *= 0.35 end
	if (wave // 4) % 4 == 3 then m *= 0.92 end
	if u.cb == 2 then m *= 1.1 end
	if DLY == 2 and u.team == "zombie" then m *= 1.15 end -- rule of the day: swift dead
	if u.chillT and u.chillT > c then m *= 0.6 end
	if u.tarT and u.tarT > c then m *= 0.5 end
	if u.hsT and u.hsT > c then m *= u.hsK end -- HERO: slowed by a hero (stat, tar, frost, roar)
	if u.hfT and u.hfT > c then m *= u.hfK end -- HERO: haste, dash
	if u.netT and u.netT > c then m = 0 end
	return m
end
local function bossTick(dt)
	if phase == "wave" and wave % 10 == 0 and wave >= 10 and bossWave ~= wave and #lanes > 0 then
		bossWave = wave
		local L = lanes[1]
		local u = spawnUnit("brute", L.x, L.z, "zombie", 3.5 + wave * 0.25)
		u.boss, u.bn, u.bt, u.bs = true, ((wave // 10) - 1) % 4, 6.5, 8
		if wave == 50 then u.col = true; u.hp *= 3; u.max = u.hp end
		pcall(function() u.m:ScaleTo(u.col and 2.4 or 1.6) end)
		u.m:SetAttribute("Boss", true)
		theBoss = u
		kingSay("A giant comes! Hold the line!")
		local name = u.col and "The Colossus" or BOSSN[u.bn + 1]
		banner("A GIANT COMES", u.col and "The Colossus - the last of the old world walks to your walls" or (name .. " - " .. BOSSL[u.bn + 1]))
		State:SetAttribute("BossName", name)
	end
	local u = theBoss
	BOSSALIVE = (u ~= nil and units[u.id] ~= nil)
	if not u then return end
	if not units[u.id] then
		theBoss = nil
		State:SetAttribute("BossName", "")
		if u.col then banner("THE COLOSSUS HAS FALLEN", "Naranxia stands. A game by King Naraige - thank you for holding the walls")
		else banner("BOSS SLAIN", BOSSN[u.bn + 1] .. " - has fallen") end
		if ach then pcall(ach, u.col and "col" or "boss") end
		return
	end
	State:SetAttribute("BossHP", math.max(0, math.floor(u.hp))); State:SetAttribute("BossMax", math.floor(u.max))
	u.bt -= dt
	if u.bt <= 0 then
		local R = 13.6
		local any = false
		for _, e in pairs(units) do if e.team == "player" and (e.x - u.x) ^ 2 + (e.z - u.z) ^ 2 < R * R then any = true break end end
		if not any then for _, st in pairs(structs) do if math.abs(st.x - u.x) < st.half + R and math.abs(st.z - u.z) < st.half + R then any = true break end end end
		if any then
			u.bt = 6.5
			RING(Vector3.new(u.x, u.y, u.z), "stomp"); sfx("boom", Vector3.new(u.x, u.y, u.z))
			for _, st in pairs(structs) do
				local dd = math.max(0, math.max(math.abs(st.x - u.x), math.abs(st.z - u.z)) - st.half)
				if dd < R and st.built >= 1 then pcall(damageStruct, st, (70 + wave * 5) * (1 - dd / R * 0.6) * ((st.t == "castle") and 0.5 or 1)) end
			end
			for _, e in pairs(units) do
				if e.team == "player" then
					local dd = math.sqrt((e.x - u.x) ^ 2 + (e.z - u.z) ^ 2)
					if dd < R then damageUnit(e, (18 + wave * 1.2) * (1 - dd / R * 0.6)) end
				end
			end
		else u.bt = 0.5 end
	end
	u.bs -= dt
	if u.bs <= 0 then
		local n = u.bn
		if n == 0 then u.bs = 5
		elseif n == 1 or n == 3 then
			u.bs = (n == 1) and 16 or 12
			RING(Vector3.new(u.x, u.y, u.z), n == 1 and "bell" or "hive")
			for _ = 1, (n == 1) and 6 or 4 do
				local z = spawnUnit((n == 1) and "husk" or "runner", u.x + (math.random() - 0.5) * 18, u.z + (math.random() - 0.5) * 18, "zombie", 1 + 0.05 * wave)
				z.lane = u.lane
			end
		elseif n == 2 then
			u.bs = 9
			RING(Vector3.new(u.x, u.y, u.z), "frost"); sfx("frost", Vector3.new(u.x, u.y, u.z))
			local c = os.clock()
			for _, e in pairs(units) do if e.team == "player" and (e.x - u.x) ^ 2 + (e.z - u.z) ^ 2 < 24 * 24 then e.chillT = c + 4 end end
		end
	end
end

-- ===== traps (game: gameplay/traps.js): spikes hurt, tar slows, a net holds; passable, placed on one tile =====
local TRAPDEF = { spikes = { cost = { g = 10, w = 15 }, hp = 30 }, tar = { cost = { w = 10, g = 5 }, hp = 40 }, net = { cost = { w = 12, g = 4 }, hp = 3 } }
local TRAPCOL = { spikes = Color3.fromRGB(150, 150, 160), tar = Color3.fromRGB(30, 26, 22), net = Color3.fromRGB(190, 160, 110) }
traps = {}
local trapFolder = Instance.new("Folder"); trapFolder.Name = "Traps"; trapFolder.Parent = workspace:FindFirstChild("Game") or workspace
function placeTrap(plr, k, x, z)
	local d = TRAPDEF[k]
	if not d or not cmdFin(x) or not cmdFin(z) then return end
	x, z = math.floor(x / 4 + 0.5) * 4, math.floor(z / 4 + 0.5) * 4
	for _, t in ipairs(traps) do if t.x == x and t.z == z then return end end
	for _, st in pairs(structs) do if math.abs(st.x - x) < st.half + 2 and math.abs(st.z - z) < st.half + 2 then Fx:FireClient(plr, "msg", "Not on a building") return end end
	if not afford(d.cost) then Fx:FireClient(plr, "msg", "Not enough resources") return end
	local y = groundY(x, z)
	if not y then return end
	if trapFolder.Parent ~= workspace:FindFirstChild("Game") then trapFolder.Parent = workspace:FindFirstChild("Game") or workspace end
	pay(d.cost)
	local m = Instance.new("Model"); m.Name = k
	local base = Instance.new("Part")
	base.Anchored = true; base.CanCollide = false; base.Size = Vector3.new(3.6, 0.3, 3.6); base.CFrame = CFrame.new(x, y + 0.15, z)
	base.Color = TRAPCOL[k]; base.Material = Enum.Material.SmoothPlastic; base.Parent = m
	if k == "spikes" then
		for i = -1, 1 do for j = -1, 1 do
			local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.Size = Vector3.new(0.4, 1.1, 0.4)
			p.CFrame = CFrame.new(x + i * 1.1, y + 0.75, z + j * 1.1); p.Color = Color3.fromRGB(196, 196, 204); p.Material = Enum.Material.SmoothPlastic; p.Parent = m
		end end
	elseif k == "net" then
		for i = -1, 1 do
			local p = Instance.new("Part"); p.Anchored = true; p.CanCollide = false; p.Size = Vector3.new(3.6, 0.2, 0.2); p.CFrame = CFrame.new(x, y + 0.4, z + i * 1.1); p.Color = TRAPCOL.net; p.Parent = m
			local q = p:Clone(); q.Size = Vector3.new(0.2, 0.2, 3.6); q.CFrame = CFrame.new(x + i * 1.1, y + 0.4, z); q.Parent = m
		end
	end
	m:SetAttribute("Kind", "Trap"); m:SetAttribute("Type", k)
	m.Parent = trapFolder
	traps[#traps + 1] = { k = k, x = x, z = z, hp = d.hp, m = m, t = 0 }
end
local function trapTick(dt)
	local c = os.clock()
	for i = #traps, 1, -1 do
		local t = traps[i]
		t.t -= dt
		if t.t <= 0 then
			t.t = 0.5
			for _, u in pairs(units) do
				if u.team == "zombie" and math.abs(u.x - t.x) < 2.4 and math.abs(u.z - t.z) < 2.4 then
					if t.k == "spikes" then damageUnit(u, 8); t.hp -= 1
					elseif t.k == "tar" then u.tarT = c + 0.7; t.hp -= 0.5
					elseif t.k == "net" and not (u.netCd and u.netCd > c) then u.netT = c + 2; u.netCd = c + 6; t.hp -= 1; sfx("net", Vector3.new(t.x, u.y, t.z)) end
				end
			end
			if t.hp <= 0 then t.m:Destroy(); table.remove(traps, i) end
		end
	end
end
local fxClock = os.clock()
-- boiling oil (research) and the wall catapult (game: traps.js, simulation.js)
local function oilCatTick(dt)
	local c = os.clock()
	if castle and structs[castle.id] and castle.built >= 1 then
		castle.ccd = (castle.ccd or 0) - dt
		if castle.ccd <= 0 then
			local best, bd = nil, 120 * 120
			for _, z in pairs(units) do if z.team == "zombie" then local d2 = (z.x - castle.x) ^ 2 + (z.z - castle.z) ^ 2 if d2 < bd then best, bd = z, d2 end end end
			if best then
				castle.ccd = ((castle.tier or 1) >= 1 and 0.8 or 1.05) / (done.fletch and 1.25 or 1)
				arrow(Vector3.new(castle.x + (math.random() - 0.5) * castle.half, castle.y + 40, castle.z + (math.random() - 0.5) * castle.half), Vector3.new(best.x, best.y + 2, best.z))
				best.lastBy = "tower"
				damageUnit(best, (((castle.tier or 1) >= 1) and 16 or 11) * (done.fletch and 1.4 or 1))
			else castle.ccd = 0.35 end
		end
	end
	local oilGrid = false
	for _, st in pairs(structs) do
		if st.built >= 1 and (st.t == "wall" or st.t == "gate" or st.t == "tower") then
			if done.oil and phase == "wave" and (st.ot or 0) <= c then
				st.ot = c + 1.5
				local dm, oilHit = 12 + 0.5 * wave, false
				-- OILGRID: the live dead in a grid made once per call (in the units' own order), each wall reads its cells only
				if not oilGrid then
					oilGrid = {}
					for _, z in pairs(units) do if z.team == "zombie" then oilGrid[#oilGrid + 1] = z end end
					GRIDBUILD(OG, oilGrid)
				end
				for _, z in ipairs(GRIDBOX(OG, st.x, st.z, st.half + 5.2)) do damageUnit(z, dm); if not oilHit then oilHit = true; if math.random() < 0.4 then sfx("sizzle", Vector3.new(st.x, st.y, st.z)) end end end
			end
			if st.cat and st.t == "wall" then
				st.wcd = (st.wcd or 0) - dt
				if st.wcd <= 0 then
					local tg
					for _, z in pairs(units) do
						if z.team == "zombie" then
							local d2 = (z.x - st.x) ^ 2 + (z.z - st.z) ^ 2
							if d2 > 16 * 16 and d2 < 64 * 64 then tg = z break end
						end
					end
					if tg then
						st.wcd = 4.5
						local tx, tz = tg.x, tg.z
						arrow(Vector3.new(st.x, st.y + 10, st.z), Vector3.new(tx, tg.y + 1, tz), "cat")
						task.delay(1.1, function()
							sfx("boom", Vector3.new(tx, tg.y, tz))
							for _, z in pairs(units) do if z.team == "zombie" and (z.x - tx) ^ 2 + (z.z - tz) ^ 2 < 36 then damageUnit(z, 38) end end
						end)
					else st.wcd = 0.5 end
				end
			end
		end
	end
end
oilTick = oilCatTick
function bossTrapTick()
	local c = os.clock()
	local dt = c - fxClock
	fxClock = c
	pcall(oilCatTick, dt)
	bossTick(dt)
	trapTick(dt)
end
-- ===== night and the dark veil (game: gameplay/lighting.js, light-state.js) =====
-- the night falls while the horde is out; deep in it, the unlit ground is a veil the player's units cannot walk into
local LIGHTR = { castle = 16, keep = 12, tower = 10, gate = 5, barracks = 5, academy = 5, market = 5, storage = 5, house = 4, lighthouse = 24, forester = 4, guild = 5,
	observatory = 6, granary = 4, bell = 5, sanctuary = 7, beacon = 12, orchard = 3, forge = 6, embassy = 4, warroom = 5, sappers = 4, lamppost = 6, fountain = 3 }
nightLv, LITL = 0, {}
local nightClock, hordeEnd, nightMsg = os.clock(), -1e9, false
-- LIGHTGRID: the lights are bucketed in 32-stud cells each time LITL is remade, so "is this spot lit" reads one cell, not every light
LGRID, LGRIDSRC = {}, nil
do
local function lgridBuild()
	LGRID = {}
	for _, l in ipairs(LITL) do
		local r = l[3]
		for i = math.floor((l[1] - r) / 32), math.floor((l[1] + r) / 32) do
			for j = math.floor((l[2] - r) / 32), math.floor((l[2] + r) / 32) do
				local k = i * 65536 + j
				local cl = LGRID[k]
				if not cl then cl = {} LGRID[k] = cl end
				cl[#cl + 1] = l
			end
		end
	end
	LGRIDSRC = LITL
end
function litAt(x, z)
	if LGRIDSRC ~= LITL then lgridBuild() end
	local cl = LGRID[math.floor(x / 32) * 65536 + math.floor(z / 32)]
	if not cl then return false end
	for _, l in ipairs(cl) do local dx, dz = x - l[1], z - l[2] if dx * dx + dz * dz < l[3] * l[3] then return true end end
	return false
end
end
-- HEROES3: lit by the kingdom (a building, a bannerman, a planted standard), a hero's own torch aside: the soft rule of the veil for the
-- heroes (NaranxiaSteward, NaranxiaHeroKit.take) and where the steward's battle line may stand at night
function LITK(x, z)
	litAt(x, z)
	local cl = LGRID[math.floor(x / 32) * 65536 + math.floor(z / 32)]
	if not cl then return false end
	for _, l in ipairs(cl) do if not l[4] then local dx, dz = x - l[1], z - l[2] if dx * dx + dz * dz < l[3] * l[3] then return true end end end
	return false
end
function veilBars(u, nx, nz, tx, tz)
	if u.team ~= "player" or nightLv < 0.5 or #LITL == 0 then return false end
	if u.t == "bannerman" or u.t == "captain" or u.owner then return false end -- a hero walks where his player wants
	return (not litAt(nx, nz)) and litAt(u.x, u.z) and not (tx and litAt(tx, tz))
end
function nightTick()
	local c = os.clock()
	local dt = c - nightClock
	nightClock = c
	local n0 = nightLv
	if phase == "wave" or forceNight then
		nightLv = math.min(1, nightLv + dt / 12)
		hordeEnd = c
	else
		nightLv = math.max(0, nightLv - dt / 25)
	end
	if n0 < 0.3 and nightLv >= 0.3 then msg(HEROMODE and "Night falls - the horde is coming. Stay near the lights!" or "Night falls - the horde is coming. Keep your soldiers in the light!") end
	State:SetAttribute("Night", nightLv)
	LITL = {}
	if nightLv >= 0.55 then
		for _, st in pairs(structs) do
			if st.built >= 1 then
				local r = (st.t == "wall") and 0 or (LIGHTR[st.t] or 4)
				if st.t == "castle" and (st.tier or 0) > 0 then r = 18 end
				-- game lighting.js: the reach x1.5 counted from the walls of the building, 5 tiles more for the ordinary buildings (LIGHTR <= 7)
				if r > 0 and (st.t == "castle" or not (bossNear and bossNear(st.x, st.z, 28))) then LITL[#LITL + 1] = { st.x, st.z, st.half + r * 6 + (((LIGHTR[st.t] or 4) <= 7) and 20 or 0) } end
			end
		end
		-- the bannerman (5.5 tiles) and the captain (4.5) carry their own light: a troop follows them through the night
		for _, u in pairs(units) do
			-- HEROES3: every hero carries a torch (16 studs at least): a child is never blind and the men who escort him walk in his light.
			-- The 4th field marks a hero's own light (LITK leaves it out)
			if u.team == "player" and not u.gar and (u.lt or u.owner or u.t == "bannerman" or u.t == "captain") then
				LITL[#LITL + 1] = { u.x, u.z, (u.owner and math.max(u.lt or 0, 16)) or u.lt or ((u.t == "bannerman") and 22 or 18), u.owner and true or nil }
			end
		end
		-- HEROLIGHT: a hero with the light stat carries it (u.lt, studs); the standards heroes plant light their ground (HLIT)
		if HLIT then for _, l in ipairs(HLIT) do LITL[#LITL + 1] = l end end
		-- HEROES3: a class dragon glows over the ground it flies
		for _, d in ipairs(dragons or {}) do if d.cls and d.downT <= 0 then LITL[#LITL + 1] = { d.x, d.z, 20, true } end end
		-- the darkness hurts the men caught outside the light
		for _, u in pairs(units) do
			if u.team == "player" and not u.gar and not u.owner and u.t ~= "bannerman" and u.t ~= "captain" and not u.lt and not litAt(u.x, u.z) then damageUnit(u, 2 * math.max(0.3, (u.d.hp or 30) * 0.01) * dt) end
		end
	end
end
-- ===== seasons and weather (game: rendering/weather.js): a season lasts 4 waves, each wave has one weather =====
local SEAS = { "Spring", "Summer", "Autumn", "Winter" }
local function wxKindFor(w)
	if w < 1 then return 0 end
	local se = (w // 4) % 4
	local h = ((w * 2654435761 + se * 40503) % 4294967296) % 100
	if se == 0 then return h < 38 and 1 or h < 48 and 2 or 0 end
	if se == 1 then return h < 12 and 2 or h < 22 and 1 or 0 end
	if se == 2 then return h < 30 and 2 or h < 60 and 1 or 0 end
	return h < 55 and 3 or h < 65 and 2 or 0
end
function seasonTick()
	State:SetAttribute("Season", (wave // 4) % 4)
	State:SetAttribute("Weather", wxKindFor(wave))
end
-- ===== the King's XP and talents (game: gameplay/king-skills.js): levels 1 to 7, one point a level, four branches learned in order =====
local KXL = { 0, 25, 70, 140, 240, 360, 500 }
KTAL = {
	{ "Long cry +4s", "Wide cry +5", "Fierce cry +15%", "Warlord: cd -11s" },
	{ "Heavy charge", "Royal plate -20%", "Long charge +2s", "Boss breaker" },
	{ "Mason", "Foreman", "Scholar King", "Hearth of the realm" },
	{ "Merchant", "Strategist", "Treasurer", "Quartermaster" },
}
kxp, kt = 0, 0
local function kLevel() local l = 1 for i = 2, #KXL do if kxp >= KXL[i] then l = i end end return l end
function KT_HAS(i) return (kt // (2 ^ i)) % 2 == 1 end
local function kCount() local n = 0 for i = 0, 15 do if KT_HAS(i) then n += 1 end end return n end
local function kSync()
	local l = kLevel()
	State:SetAttribute("KXP", kxp); State:SetAttribute("KLvl", l); State:SetAttribute("KNext", KXL[l + 1] or 0)
	State:SetAttribute("KT", kt); State:SetAttribute("KPts", (l - 1) - kCount())
end
function kingXp(a)
	local l0 = kLevel()
	kxp += a
	if kLevel() > l0 then
		msg("King level " .. kLevel() .. "!") kingSay("I grow stronger!")
		-- a new level gives the King back a quarter of his life (game kingXp)
		for _, u in pairs(units) do if u.t == "king" and u.team == "player" then u.hp = math.min(u.max, u.hp + u.max * 0.25); UHP(u) end end
	end
	kSync()
end
function kingXpKill(z)
	for _, k in pairs(units) do
		if k.t == "king" and k.team == "player" and (k.x - z.x) ^ 2 + (k.z - z.z) ^ 2 < 40 * 40 then
			kingXp((z.boss and 12) or (z.t == "brute" and 3) or ((z.t == "acid" or z.t == "bomber") and 2) or 1)
			return
		end
	end
	if z.boss then kingXp(12) end
end
function kingTalent(b)
	b = tonumber(b)
	if b ~= 0 and b ~= 1 and b ~= 2 and b ~= 3 then return end
	if (kLevel() - 1) - kCount() <= 0 then return end
	for i = 0, 3 do
		local bit = b * 4 + i
		if not KT_HAS(bit) then kt += 2 ^ bit; msg("Talent: " .. KTAL[b + 1][i + 1]); kSync() return end
	end
end
kSync()
-- ===== king skills (game: War cry, Royal charge, Royal heal, Iron banner, Call to arms, Rampart) and army orders =====
KSK = { cry = { cd = 45, name = "War cry" }, charge = { cd = 35, name = "Royal charge" }, heal = { cd = 55, name = "Royal heal" },
	iron = { cd = 60, name = "Iron banner" }, arms = { cd = 90, name = "Call to arms" }, rmp = { cd = 75, name = "Rampart" }, parry = { cd = 1.2, name = "Parry" } }
local KR = 40 -- 10 tiles
local tempWalls = {}
local function theKing() for _, u in pairs(units) do if u.t == "king" and u.team == "player" then return u end end end
-- BUFF: the game's u.buff (simulation.js): charge 1.8 or the war cry, x1.1 with Iron age, then the best aura around (max, not a product)
function buffMul(u)
	local now: number = os.clock()
	local b: number = ((u.chargeT and u.chargeT > now) and 1.8 or ((u.cryT and u.cryT > now) and (u.cryP or 1.35)) or 1) * ((u.team == "player" and done.era) and 1.1 or 1)
	return math.max(b, u.aura or 1)
end
function useSkill(plr, k)
	local sk = KSK[k]
	if not sk then return end
	local now = workspace:GetServerTimeNow()
	if (State:GetAttribute("KCD_" .. k) or 0) > now then return end
	local K = theKing()
	if not K then if plr then Fx:FireClient(plr, "msg", "The King has fallen") end return end
	local c = os.clock()
	-- PARRY (game kingSkill0): the King raises his guard for half a second; nothing else (no ring, no horn)
	if k == "parry" then K.pryT = c + 0.5; State:SetAttribute("KCD_parry", now + sk.cd) return end
	local near = {}
	for _, u in pairs(units) do
		if u.team == "player" and (u.x - K.x) ^ 2 + (u.z - K.z) ^ 2 <= KR * KR then near[#near + 1] = u end
	end
	if k == "cry" or k == "charge" then QSK = true end
	if k == "cry" then
		local R2 = KR + (KT_HAS(1) and 20 or 0)
		for _, u in pairs(units) do if u.team == "player" and (u.x - K.x) ^ 2 + (u.z - K.z) ^ 2 <= R2 * R2 then u.cryT = c + 8 + (KT_HAS(0) and 4 or 0); u.cryP = KT_HAS(2) and 1.5 or 1.35; u.cryW = KT_HAS(3) and 0.5 or 1 end end
	elseif k == "charge" then
		K.chargeT = c + 4 + (KT_HAS(6) and 2 or 0)
		for _, z in pairs(units) do
			if z.team == "zombie" then
				local dx, dz = z.x - K.x, z.z - K.z
				local d = math.sqrt(dx * dx + dz * dz)
				if d < (KT_HAS(4) and 16 or 12) then
					-- game: no push; Boss breaker also holds the boss's power 6 s (wave-boss.js bs)
					damageUnit(z, (60 + wave * 2) * (KT_HAS(4) and 1.5 or 1) * ((KT_HAS(7) and z.boss) and 2 or 1))
					if KT_HAS(7) and z.boss then z.bs = (z.bs or 8) + 6 end
				end
			end
		end
	elseif k == "heal" then
		for _, u in ipairs(near) do u.hp = math.min(u.max, u.hp + u.max / 3); UHP(u) end
	elseif k == "iron" then
		for _, u in ipairs(near) do u.ironT = c + 10 end
	elseif k == "arms" then
		local n = 0
		-- game militiaOn: a spearman of 60 % life, the peasant's share of life kept
		local kd = U.spearman or U.knight
		for _, u in ipairs(near) do
			if u.t == "peasant" and n < 12 then
				n += 1
				u.t = "militia"; u.milT = c + 60; u.job = nil; u.node = nil; u.carry = 0
				u.d = setmetatable({}, { __index = kd })
				local f = u.hp / u.max
				u.max = math.round(kd.hp * 0.6); u.hp = math.max(1, u.max * f)
				u.m:SetAttribute("MaxHP", u.max); UHP(u)
			end
		end
		if n == 0 then if plr then Fx:FireClient(plr, "msg", "No idle peasant near the King") end return end
		-- the game's words when peasants take up spears
		kingSay("Peasants of Naranxia, take up your spears!")
		if plr then Fx:FireClient(plr, "msg", "Call to arms! " .. n .. " peasants take up spears for a minute") end
	elseif k == "rmp" then
		local fx, fz = -math.sin(K.face), -math.cos(K.face)
		local rx, rz = fz, -fx
		local rot = (math.floor((K.face / (math.pi / 2)) + 0.5)) % 2
		for i = -1, 1 do
			local x = math.floor((K.x + fx * 10 + rx * i * 4) / 4 + 0.5) * 4
			local z = math.floor((K.z + fz * 10 + rz * i * 4) / 4 + 0.5) * 4
			local y = groundY(x, z)
			if y then
				local ok, st = pcall(addStruct, "wall", x, z, y, true, rot)
				if ok and st then st.tmp = true; tempWalls[#tempWalls + 1] = { s = st, t = c + 20 } end
			end
		end
	end
	State:SetAttribute("KCD_" .. k, now + sk.cd - ((k == "cry" and KT_HAS(3)) and 11 or 0) - ((k == "charge" and KT_HAS(6)) and 7 or 0))
	RING(Vector3.new(K.x, K.y, K.z), k)
	for _, n in ipairs(KSFX[k] or {}) do sfx(n, Vector3.new(K.x, K.y, K.z)) end
	msg(sk.name)
end
hasForge, hasEmbassy, hasWarroom, hasStable = false, false, false, false
function skillTick()
	local c = os.clock()
	-- the buildings that act on the kingdom (game: build-menu tips, simulation.js)
	hasForge, hasEmbassy, hasWarroom, hasStable = false, false, false, false
	local bells, statues, sappers = {}, {}, {}
	for _, st in pairs(structs) do
		if st.built >= 1 then
			if st.t == "forge" then hasForge = true elseif st.t == "embassy" then hasEmbassy = true elseif st.t == "warroom" then hasWarroom = true elseif st.t == "stable" then hasStable = true
			elseif st.t == "bell" then bells[#bells + 1] = st elseif st.t == "statue" then statues[#statues + 1] = st elseif st.t == "sappers" then sappers[#sappers + 1] = st end
		end
	end
	for _, u in pairs(units) do
		if u.team == "player" then
			u.atkSpd, u.statue = 1, false
			for _, b in ipairs(bells) do if (u.x - b.x) ^ 2 + (u.z - b.z) ^ 2 < 48 * 48 then u.atkSpd = 0.85 end end
			for _, b in ipairs(statues) do if (u.x - b.x) ^ 2 + (u.z - b.z) ^ 2 < 48 * 48 then u.statue = true end end
		end
	end
	for _, sp in ipairs(sappers) do
		for _, st in pairs(structs) do
			if st.built >= 1 and st.hp < st.max and math.abs(st.x - sp.x) < st.half + 32 and math.abs(st.z - sp.z) < st.half + 32 then st.hp = math.min(st.max, st.hp + 0.5); st.m:SetAttribute("HP", math.floor(st.hp)) end
		end
	end
	local AUR = { king = { 40, 1.35 }, captain = { 32, 1.25 }, bannerman = { 24, 1.15 } }
	local src = {}
	for _, u in pairs(units) do u.aura = 1; u.cb = 0; if u.team == "player" and AUR[u.t] then src[#src + 1] = u end end
	for _, a in ipairs(src) do
		local R, bf = a.auR or AUR[a.t][1], a.auP or AUR[a.t][2] -- HERO: a hero's aura has his own radius and power (aura_radius, aura_power)
		-- AURAGRID (hd-perf3): the men's grid of this tick (PG, 16-stud cells), not every unit for every source (60 sources x 750 units)
		local gc = PG.cells
		for gi = math.floor((a.x - R) / 16), math.floor((a.x + R) / 16) do
			for gj = math.floor((a.z - R) / 16), math.floor((a.z + R) / 16) do
				local gb = gc[gi * 65536 + gj]
				if gb then
					for _, u in ipairs(gb) do
						if u.team == "player" and units[u.id] and (u.x - a.x) ^ 2 + (u.z - a.z) ^ 2 < R * R then u.aura = math.max(u.aura, bf); u.cb = (a.t == "captain") and 2 or math.max(u.cb, 1) end
					end
				end
			end
		end
	end
	for _, K in pairs(units) do
		if K.t == "king" and K.team == "player" then
			-- Mason (talent 8) mends with the King's blow (KSTRIKE), as king-strike.js; Royal plate (talent 5) mends him 0.8 a second (kingTick)
			if KT_HAS(5) and K.hp < K.max then K.hp = math.min(K.max, K.hp + 0.8 * 0.25) end
			-- the Foreman (talent 9) is in kingRound (updatePeasant), as the game's king-round.js
			-- the King mends at home (simulation.js): within 14 tiles of the castle's middle, 1.5 % a second (Hearth 3 %), not while struck
			if castle and (K.x - castle.x) ^ 2 + (K.z - castle.z) ^ 2 < 56 * 56 and K.hp < K.max and os.clock() - (K.ftT or -9) > 0.25 then
				K.hp = math.min(K.max, K.hp + K.max * 0.015 * 0.25 * (KT_HAS(11) and 2 or 1)); UHP(K)
			end
		end
	end
	for _, u in pairs(units) do
		if u.t == "engineer" and u.team == "player" then
			for _, st in pairs(structs) do
				if st.built >= 1 and st.hp < st.max and math.abs(st.x - u.x) < st.half + 24 and math.abs(st.z - u.z) < st.half + 24 then
					st.hp = math.min(st.max, st.hp + ((u.rpT and u.rpT > c and u.rpv) or 12) * 0.25); st.m:SetAttribute("HP", math.floor(st.hp))
					break
				end
			end
		end
	end
	for _, u in pairs(units) do
		if u.milT and u.milT <= c then
			u.milT = nil; u.t = "peasant"; u.d = U.peasant; u.job = "w"; u.target = nil; u.order = nil
			-- back to a peasant's life, keeping the share of life left
			local f = u.hp / u.max
			u.max = U.peasant.hp; u.hp = math.max(1, u.max * f)
			u.m:SetAttribute("MaxHP", u.max); UHP(u)
		end
	end
	for i = #tempWalls, 1, -1 do
		local w = tempWalls[i]
		if w.t <= c then
			table.remove(tempWalls, i)
			for id, st in pairs(structs) do if st == w.s then structs[id] = nil; st.m:Destroy() end end
		end
	end
end
-- SQUADS (game: gameplay/squads.js slotPos): where the j-th follower (0-based) of a King or a captain stands. The King's soldiers stand
-- ahead of him, the way he looks, in his formation kfm (0 rows of five, 1 a wedge, 2 a ring); a captain's in rows of five behind him
function SLOTPOS(C, j)
	local a = C.face or 0
	local fx, fz = -math.sin(a), -math.cos(a)
	local px, pz = fz, -fx
	if C.t == "king" then
		local k, x, z = C.kfm or 0, 0, 0
		if k == 2 then
			local t = j / math.max(6, #C.sq) * 6.2832
			x, z = C.x + math.sin(t) * 10.5, C.z + math.cos(t) * 10.5
		elseif k == 1 then
			local r = math.ceil((math.sqrt(8 * j + 1) - 1) / 2 + 1e-9)
			local side = (j - r * (r - 1) / 2) - (r - 1) / 2
			x, z = C.x + fx * (20 - r * 4) + px * side * 4.6, C.z + fz * (20 - r * 4) + pz * side * 4.6
		else
			local row, col = j // 5, j % 5 - 2
			x, z = C.x + fx * (9.5 + row * 4.4) + px * col * 4.6, C.z + fz * (9.5 + row * 4.4) + pz * col * 4.6
		end
		-- inside a wall or off a cliff (he faces it): the same place behind him
		if not groundY(x, z) or blockedBy(C, x, z) then x, z = 2 * C.x - x, 2 * C.z - z end
		return x, z
	end
	local row, col = (j >= 5) and 1 or 0, j % 5 - 2
	return C.x - fx * (3.4 + row * 3) + px * col * 2.6, C.z - fz * (3.4 + row * 3) + pz * col * 2.6
end
function RGSORT(a, b) return a.id < b.id end
-- a soldier who may join a squad: of the kingdom, following nobody, on no wall, not a guard, peasant, captain, King or militia (cannons: captains only)
function SQFREE(u, cannonOk)
	return u.team == "player" and not u.cap and not u.gar and u.t ~= "guard" and u.t ~= "peasant" and u.t ~= "captain" and u.t ~= "king" and u.t ~= "militia" and (cannonOk or u.t ~= "cannon")
end
-- the King's orders in the field (game: squads.js kingRally on/off, kingRecall; #116 #169 #173) and his banner (#158)
function armyOrder(k)
	local K = theKing()
	-- KBANNER: the King plants his banner (game #158): 30 s, men within 10 tiles strike a fifth harder, 75 s before the next
	if k == "banner" then
		if not K then return end
		local now = workspace:GetServerTimeNow()
		if (State:GetAttribute("KBC") or 0) > now then return end
		KBAN = { x = K.x, z = K.z, t = os.clock() + 30 }
		State:SetAttribute("KBT", now + 30) State:SetAttribute("KBC", now + 75)
		RING(Vector3.new(K.x, K.y or CY, K.z), "banner")
		return
	end
	if k == "recall" then
		-- every soldier who follows nobody and stands on no wall walks back to the castle door
		if not castle or not structs[castle.id] then return end
		local list = {}
		for _, u in pairs(units) do
			if u.team == "player" and not u.cap and not u.rgj and not u.gar and u.t ~= "peasant" and u.t ~= "king" and u.t ~= "cannon" and u.t ~= "militia" then list[#list + 1] = u end
		end
		table.sort(list, RGSORT)
		local cols = math.max(1, math.ceil(math.sqrt(#list)))
		local cx, cz = castle.x, castle.z + castle.half + 8
		for i, u in ipairs(list) do
			local r, q = (i - 1) // cols, (i - 1) % cols
			u.order = { cx + (q - (cols - 1) / 2) * 3.5, cz + r * 3.5 }
			u.target, u.attackOrder, u.node, u.hold, u.goG = nil, nil, nil, nil, nil
		end
		msg(#list > 0 and "The bell calls the army home" or "No soldier to call")
		if #list > 0 then sfx("horn") end
		return
	end
	if not K or (k ~= "follow" and k ~= "hold") then return end
	K.sq = K.sq or {}
	for i = #K.sq, 1, -1 do local f = K.sq[i] if not units[f.id] or f.cap ~= K then table.remove(K.sq, i) end end
	if k == "hold" then
		-- off: they stop where they stand and hold that ground
		for _, f in ipairs(K.sq) do f.cap, f.order, f.hold, f.target, f.attackOrder = nil, nil, true, nil, nil end
		table.clear(K.sq)
		ARMYFOLLOW = false
		State:SetAttribute("ArmyLed", 0)
		return
	end
	-- on: the soldiers within 16 tiles who follow nobody, the nearest first, fall in ahead of him up to 12; called again with nobody new: the next formation
	local cand = {}
	for _, u in pairs(units) do if SQFREE(u) and (u.x - K.x) ^ 2 + (u.z - K.z) ^ 2 < 64 * 64 then cand[#cand + 1] = u end end
	table.sort(cand, function(p, q)
		local dp, dq = (p.x - K.x) ^ 2 + (p.z - K.z) ^ 2, (q.x - K.x) ^ 2 + (q.z - K.z) ^ 2
		if dp ~= dq then return dp < dq end
		return p.id < q.id
	end)
	if #K.sq > 0 and #cand == 0 then K.kfm = ((K.kfm or 0) + 1) % 3 end
	for _, u in ipairs(cand) do
		if #K.sq >= 12 then break end
		K.sq[#K.sq + 1] = u
		u.cap, u.order, u.hold, u.target, u.attackOrder, u.node, u.hc = K, nil, nil, nil, nil, nil, 0
	end
	ARMYFOLLOW = #K.sq > 0
	State:SetAttribute("ArmyLed", #K.sq)
end
-- ===== quests (the game's opening chain): checked on the server, rewards paid to the kingdom =====
local function countStruct(t) local n = 0 for _, x in pairs(structs) do if x.t == t and x.built >= 1 then n += 1 end end return n end
local function countUnit(t) local n = 0 for _, x in pairs(units) do if x.t == t and x.team == "player" then n += 1 end end return n end
QGATH = { g = 0, w = 0, s = 0, f = 0 }
QTR, QSK = 0, false
QCH = { "First steps", "A village", "An army", "Defences", "Trade and craft", "The crown", "Beyond the walls" }
local function wavesDone() return math.max(0, wave - ((phase == "wave") and 1 or 0)) end
local function two(x, y) return (x and x ~= 0) and (1 + ((y and y ~= 0) and 1 or 0)) or 0 end
function trapsN() local n = 0 for _, t in ipairs(traps or {}) do if (t.hp or 1) > 0 then n += 1 end end return n end
function anyRes() for _, v in pairs(done) do if v then return 1 end end return 0 end
-- game quests.js siege: ballistas, trebuchets and cannons (the port also counts a tower upgrade or a wall catapult, its engines)
function siegeN() local n = 0 for _, st in pairs(structs) do if st.built >= 1 and ((st.up or 0) > 0 or st.cat or st.t == "ballista" or st.t == "trebuchet") then n += 1 end end for _, u in pairs(units) do if u.t == "cannon" and u.team == "player" then n += 1 end end return n end
-- { title, what to do, progress -> (value, goal), reward, chapter, skip }
QUESTS = {
	{ "Gather wood", "Double-click a peasant to select them all, then right-click a tree", function() return QGATH.w, 40 end, { g = 20 }, 1 },
	{ "Stone and gold", "Send peasants to a rock and to a gold vein", function() return math.min(30, QGATH.s) + math.min(30, QGATH.g), 60 end, { w = 20 }, 1 },
	{ "A roof for your people", "Build a house: each one raises the population limit", function() return countStruct("house"), 1 end, { w = 30 }, 2 },
	{ "Fill the granary", "Build a farm: a peasant working it makes food", function() return countStruct("farm"), 1 end, { f = 30 }, 2 },
	{ "Raise a barracks", "Build a barracks to train soldiers", function() return countStruct("barracks"), 1 end, { g = 40 }, 3 },
	{ "First knights", "Train 2 knights at the barracks: knights fight the zombies", function() return countUnit("knight"), 2 end, { g = 40 }, 3 },
	{ "Bows on the wall", "Train 2 archers: they can garrison walls and towers", function() return countUnit("archer"), 2 end, { w = 30 }, 3 },
	{ "Close the road", "Zombies follow the red lines: build 6 walls and a gate across one", function() return math.min(6, countStruct("wall")) + math.min(1, countStruct("gate")), 7 end, { w = 40 }, 4 },
	{ "Eyes on the road", "Build a tower: archers inside shoot far", function() return countStruct("tower"), 1 end, { g = 30 }, 4 },
	{ "Sharp welcome", "Place 3 spike traps where the zombies walk", function() return trapsN(), 3 end, { g = 30 }, 4 },
	{ "The first night", "Survive wave 1: keep your castle standing", function() return wavesDone(), 1 end, { g = 60 }, 4 },
	{ "Open for trade", "Build a market, then sell, buy or swap something there", function() return two(countStruct("market") > 0 or QTR > 0, QTR > 0), 2 end, { w = 40 }, 5 },
	{ "Master builders", "Build a builders guild and ask for a builder there", function() return two(countStruct("guild"), ROLES and (ROLES.b + ROLES.r + ROLES.t) or 0), 2 end, { w = 40 }, 5 },
	{ "Knowledge", "Build an academy and finish a research", function() return two(countStruct("academy") > 0 or anyRes() > 0, anyRes() > 0), 2 end, { g = 60 }, 5 },
	{ "Long live the King", "Summon King Naraige at the castle", function() return countUnit("king"), 1 end, { f = 50 }, 6 },
	{ "Royal might", "Use War cry or Royal charge with the King", function() return QSK and 1 or 0, 1 end, { g = 40 }, 6 },
	{ "Hold the line", "Survive wave 5", function() return wavesDone(), 5 end, { g = 100 }, 6 },
	{ "Engines of war", "Research Masonry, then put a ballista on a tower or train a cannon", function() return two(done.masonry or siegeN() > 0, siegeN() > 0), 2 end, { s = 60 }, 7 },
	{ "Friends in the wild", "Build an embassy, train an envoy at the castle and send it to a rebel camp", function() return 0, 2 end, { g = 60 }, 7, function() return true end },
	{ "The last bastion", "Survive wave 10", function() return wavesDone(), 10 end, { g = 150 }, 7 },
}
QDONE = {}
QI = 1
function questTick()
	-- the log's list: chapter=title=reward for every quest, once
	if not QRWS then
		QRWS = true
		local rr = {}
		for i, qq in ipairs(QUESTS) do
			local t = {}
			for k, a in pairs(qq[4]) do t[#t + 1] = "+" .. a .. " " .. ({ g = "gold", w = "wood", s = "stone", f = "food" })[k] end
			rr[i] = tostring(qq[5] or 1) .. "=" .. qq[1] .. "=" .. table.concat(t, " ")
		end
		State:SetAttribute("QuestRW", table.concat(rr, "|"))
	end
	if QOFF then State:SetAttribute("Quest", 0) return end
	local q = QUESTS[QI]
	if not q then State:SetAttribute("Quest", 0) return end
	while q and q[6] and q[6]() do QDONE[QI] = 2 QI += 1 q = QUESTS[QI] end
	if not q then State:SetAttribute("Quest", 0) return end
	local v, n = q[3]()
	v = math.min(n, math.floor(v))
	if v >= n then
		for k, a in pairs(q[4]) do res[k] += a end
		Fx:FireAllClients("msg", "Quest complete: " .. q[1])
		QDONE[QI] = 1
		QGATH = { g = 0, w = 0, s = 0, f = 0 }
		do
			local QSTORY = { "The old kingdoms fell. This hill is all that is left of ours.", "Smoke from our own chimneys. The village lives again.", "Men with spears. Now the dead will find someone waiting.", "Walls of our own. Let the night come.", "Coin and craft. A kingdom, not a camp.", "A crown is a promise: no one is left outside the walls.", "Out there are others who still stand. We are not the last." }
			local nx = QUESTS[QI + 1]
			if not nx or nx[5] ~= q[5] then kingSay(QSTORY[q[5]] or "", 7) end
		end
		QI += 1
		while QUESTS[QI] and QUESTS[QI][6] and QUESTS[QI][6]() do QDONE[QI] = 2 QI += 1 end
		q = QUESTS[QI]
		if not q then State:SetAttribute("Quest", 0) return end
		v, n = q[3]()
		v = math.min(n, math.floor(v))
	end
	local rw = {}
	for k, a in pairs(q[4]) do rw[#rw + 1] = "+" .. a .. " " .. ({ g = "gold", w = "wood", s = "stone", f = "food" })[k] end
	State:SetAttribute("Quest", QI); State:SetAttribute("QuestN", #QUESTS)
	State:SetAttribute("QuestT", q[1]); State:SetAttribute("QuestD", q[2]); State:SetAttribute("QuestP", v); State:SetAttribute("QuestM", n)
	State:SetAttribute("QuestR", table.concat(rw, " "))
	local log = {}
	for i = 1, #QUESTS do log[i] = tostring(QDONE[i] or ((i == QI) and 3 or 0)) end
	State:SetAttribute("QuestLog", table.concat(log))
	State:SetAttribute("QuestC", q[5] or 1)
end
local started = false
State:SetAttribute("Started", false)
-- ===== commands from the players =====
local function playerUnits(ids)
	local out = {}
	if type(ids) ~= "table" then return out end
	for i, id in ipairs(ids) do if i > 400 then break end local u = units[id]; if u and u.team == "player" then out[#out + 1] = u end end
	return out
end
-- STREAMFOCUS: the world streams around what each player looks at (an RTS camera is rarely near the character)
local FOCUS = {}
local function focusPart(plr)
	local p = FOCUS[plr]
	if p and p.Parent then return p end
	p = Instance.new("Part")
	p.Name = "Focus_" .. plr.UserId
	p.Anchored = true; p.CanCollide = false; p.CanQuery = false; p.CanTouch = false; p.Transparency = 1; p.Size = Vector3.new(1, 1, 1)
	p.Position = State:GetAttribute("CastlePos") or Vector3.new(0, 50, 0)
	p.Parent = workspace
	FOCUS[plr] = p
	plr.ReplicationFocus = p
	return p
end
game.Players.PlayerAdded:Connect(function(plr) task.defer(focusPart, plr) end)
for _, plr in ipairs(game.Players:GetPlayers()) do task.defer(focusPart, plr) end
game.Players.PlayerRemoving:Connect(function(plr) if FOCUS[plr] then FOCUS[plr]:Destroy() FOCUS[plr] = nil end end)
-- CMDGUARD: a number from a client must be finite and on the island (globals: the main chunk is near the 200 locals limit)
function cmdFin(v, lim) lim = lim or 4000 return type(v) == "number" and v > -lim and v < lim end
CMDN, CMDT = {}, {}
-- PREFS: each player's options and keys (game: localStorage) in the DataStore NaranxiaPrefs; loaded at join into the player attribute "Prefs",
-- written 7 s after the last change and when he leaves
PREFW, PREFT = {}, {}
pcall(function() PSTORE = DSS:GetDataStore("NaranxiaPrefs") end)
function prefSave(plr)
	local s = PREFW[plr]
	if not s or not PSTORE then return end
	pcall(function() PSTORE:SetAsync("p" .. plr.UserId, s) end)
end
function prefLoad(plr)
	local ok, s = false, nil
	if PSTORE then ok, s = pcall(function() return PSTORE:GetAsync("p" .. plr.UserId) end) end
	if ok and type(s) == "string" then PREFW[plr] = s plr:SetAttribute("Prefs", s) else plr:SetAttribute("Prefs", "{}") end
end
game.Players.PlayerAdded:Connect(function(plr) task.spawn(prefLoad, plr) end)
for _, plr in ipairs(game.Players:GetPlayers()) do task.spawn(prefLoad, plr) end
game.Players.PlayerRemoving:Connect(function(plr) prefSave(plr) PREFW[plr], PREFT[plr] = nil, nil end)
-- an option of the only player (the solo rules of the settings are read when a solo game starts)
function hostPref(k)
	local ps = game.Players:GetPlayers()
	if #ps ~= 1 then return false end
	local s = PREFW[ps[1]]
	if type(s) ~= "string" then return false end
	local ok, t = pcall(function() return game:GetService("HttpService"):JSONDecode(s) end)
	return ok and type(t) == "table" and t[k] == true
end
-- FORMATION (game formations.js formSlots, key V): Line, Block, Wedge, Ring at the clicked point, facing the way the group walks,
-- front ranks first (FPRI), each rank filled from the left
FPRI = { king = 0, guard = 1, knight = 0, spearman = 0.5, captain = 0, archer = 1, bannerman = 2, cannon = 3, peasant = 4, scout = 1, dog = 0, engineer = 4 }
function formSlots(L, wx, wz, ft)
	local n = #L
	local cx, cz = 0, 0
	for _, u in ipairs(L) do cx += u.x cz += u.z end
	cx, cz = cx / n, cz / n
	local fm = math.atan2(wx - cx, wz - cz)
	local f1, f2 = math.sin(fm), math.cos(fm)
	local p1, p2 = f2, -f1
	local SP = 2.6 -- 26 px
	local pos = {}
	local function add(row, col, k) k = k or 1 pos[#pos + 1] = { row = row, col = col, x = wx - f1 * row * SP + p1 * col * SP * k, z = wz - f2 * row * SP + p2 * col * SP * k } end
	if ft == 1 then
		local per = math.max(6, math.ceil(n / 2))
		for i = 0, n - 1 do local r, c = i // per, i % per add(r, c - (math.min(per, n - r * per) - 1) / 2) end
	elseif ft == 2 then
		local cols = math.max(3, math.round(math.sqrt(n * 1.4)))
		for i = 0, n - 1 do local r, c = i // cols, i % cols add(r, c - (math.min(cols, n - r * cols) - 1) / 2) end
	elseif ft == 3 then
		local r, k = 0, 0
		while k < n do local cnt = math.min(n - k, r + 1) for j = 0, cnt - 1 do add(r, j - (cnt - 1) / 2, 1.15) k += 1 end r += 1 end
	else
		local R = math.max(3.4, n * 0.75)
		for i = 0, n - 1 do local a = fm + (i / n) * 6.2832 pos[#pos + 1] = { row = 0, col = i, x = wx + math.sin(a) * R, z = wz + math.cos(a) * R } end
	end
	local function lat(u) return u.x * p1 + u.z * p2 end
	local us = table.clone(L)
	table.sort(us, function(a, b) local pa, pb = FPRI[a.t] or 0, FPRI[b.t] or 0 if pa ~= pb then return pa < pb end return lat(a) < lat(b) end)
	if ft == 4 then
		table.sort(us, function(a, b) return math.atan2(a.x - wx, a.z - wz) < math.atan2(b.x - wx, b.z - wz) end)
		for i, u in ipairs(us) do if pos[i] then u.order = { pos[i].x, pos[i].z } end end
		return
	end
	local rows = {}
	for _, q in ipairs(pos) do rows[q.row + 1] = rows[q.row + 1] or {} table.insert(rows[q.row + 1], q) end
	local i = 0
	for _, R in ipairs(rows) do
		table.sort(R, function(a, b) return a.col < b.col end)
		local take = {}
		for j = 1, #R do if us[i + j] then take[#take + 1] = us[i + j] end end
		i += #R
		table.sort(take, function(a, b) return lat(a) < lat(b) end)
		for j, q in ipairs(R) do if take[j] then take[j].order = { q.x, q.z } end end
	end
end
game.Players.PlayerRemoving:Connect(function(plr) CMDN[plr], CMDT[plr] = nil, nil end)
-- CMDH: the players' commands (also called by the Studio test hook below)
CMDH = function(plr, op, a, b, c, d)
	-- a player sends at most 60 commands a second (the dragon and the King send 10 each); the rest of that second is ignored
	local now = os.clock()
	if now - (CMDT[plr] or 0) >= 1 then CMDT[plr], CMDN[plr] = now, 0 end
	CMDN[plr] = (CMDN[plr] or 0) + 1
	if CMDN[plr] > 60 or type(op) ~= "string" then return end
	-- BASTION (hero mode): the players command nothing of the kingdom. Their hero's ops go to NaranxiaBastion; of the old ops only the
	-- settings, the vote of an event and (in Studio) the test tools still pass. The stream's focus is the server's (the hero's spot).
	if HEROMODE then
		if not BASTION then return end
		if op == "play" or op == "hdrive" or op == "hmove" or op == "hplay" or op == "hskill" or op == "hleave" or HOPS[op] then BASTION.cmd(plr, op, a, b, c, d) return end
		-- a Dragon-class hero flies the rider's dragon: its two ops pass ("dg" flight, aim and held fire; "dgs" the dive)
		-- HEROES3: its skills go through the hero kit (cooldowns on the hero HUD), and the rider's skill tree is bought as before ("dbuy")
		if (op == "dg" or op == "dgs" or op == "dbuy") and plr:GetAttribute("Dragon") then
			if op == "dg" then dragonInput(plr, a, b, c)
			elseif op == "dbuy" then
				if type(a) == "string" then drBuy(plr, a); if BASTION.dref then BASTION.dref(plr) end end
			else BASTION.cmd(plr, "hskill", (a == "ball" and "dball") or (a == "roar" and "droar") or "ddive") end
			return
		end
		-- hd-perf3 (Studio only): "dbgbots", n: n fake heroes who walk and strike round the castle, to measure load with one player
		if op == "dbgbots" then if RunService:IsStudio() and NET then NET.bots(a) end return end
		if op ~= "prefs" and op ~= "ev" and not (RunService:IsStudio() and (op == "test" or string.sub(op, 1, 3) == "dbg")) then return end
	end
	if op == "focus" then
		if type(a) == "number" and type(b) == "number" and a == a and b == b then
			local p = focusPart(plr)
			p.Position = Vector3.new(math.clamp(a, -4000, 4000), (State:GetAttribute("CastlePos") or Vector3.new(0, 50, 0)).Y, math.clamp(b, -4000, 4000))
		end
		return
	end
	if op == "prefs" then
		if type(a) == "string" and #a < 4000 then
			PREFW[plr] = a
			if not PREFT[plr] then PREFT[plr] = true task.delay(7, function() PREFT[plr] = nil if plr.Parent then prefSave(plr) end end) end
		end
		return
	end
	if op == "play" then
		if not started then
			started = true
			State:SetAttribute("Started", true)
			-- (the game opens without a title banner)
		end
		return
	end
	if not started then return end
	if op == "restart" then if phase == "over" then startGame() end; return end
	if phase == "over" or phase == "loading" then return end
	-- SPEEDPAUSE: x1 x2 x3 and pause (game: top bar buttons; solo only, a shared world keeps its pace)
	if op == "save" then
		-- one DataStore write per 10 s whoever asks (the same key cannot be written more than once every 6 s)
		if os.clock() >= (SAVECD or 0) then
			SAVECD = os.clock() + 10
			local ok, r = pcall(saveKingdom)
			SAVEOK = ok and r
		end
		Fx:FireClient(plr, "msg", SAVEOK and (a == "auto" and "Autosaved" or "The kingdom is saved") or "Saving is not available here")
		return
	end
	if op == "speed" or op == "pause" then
		if #game.Players:GetPlayers() > 1 then Fx:FireClient(plr, "msg", "Speed and pause are for solo games") return end
		if op == "speed" then GSPEED = (GSPEED % 3) + 1 State:SetAttribute("Speed", GSPEED)
		else
			local was = GPAUSED
			if type(a) == "boolean" then GPAUSED = a else GPAUSED = not GPAUSED end
			State:SetAttribute("Paused", GPAUSED)
			if was ~= GPAUSED then msg(GPAUSED and "Paused" or "Resumed") end
		end
		return
	end
	if op == "build" then
		local t = a
		if type(t) ~= "string" or not B[t] or t == "castle" or not cmdFin(b) or not cmdFin(c) then return end
		-- one guild, academy, tavern and statue per kingdom (game construction.js UNIQB)
		local un = ({ guild = "Guild", academy = "Academy", tavern = "Tavern", statue = "Statue of the King" })[t]
		if un then for _, s in pairs(structs) do if s.t == t then Fx:FireClient(plr, "msg", "Only one " .. un .. " per kingdom") return end end end
		if not afford(B[t].cost) then Fx:FireClient(plr, "msg", "Not enough resources"); return end
		local ok, y, lo = canPlace(t, b, c)
		if not ok then Fx:FireClient(plr, "msg", "You can't build here"); return end
		pay(B[t].cost)
		-- the rotation is a quarter turn 0 to 3 (anything else made the model's CFrame NaN)
		local rot = tonumber(d)
		if rot ~= 1 and rot ~= 2 and rot ~= 3 then rot = 0 end
		local st = addStruct(t, b, c, y, false, rot)
		-- OWNERSHIP: the building is the placer's (game co-op: s.pl); clients may tint it with his colours
		if st then st.by = plr.UserId; st.m:SetAttribute("Owner", plr.UserId) end
		if st and lo and y - lo > 0.5 then
			local S2 = B[t].size * 4
			local f = Instance.new("Part")
			f.Anchored = true; f.CanCollide = true; f.Name = "Foundation"
			f.Size = Vector3.new(S2, y - lo + 3, S2); f.CFrame = CFrame.new(b, (y + lo) / 2 - 1.5, c)
			f.Color = Color3.fromRGB(122, 112, 98); f.Material = Enum.Material.SmoothPlastic
			f.TopSurface = Enum.SurfaceType.Smooth; f.BottomSurface = Enum.SurfaceType.Smooth
			f.Parent = st.m
		end
	elseif op == "move" then
		if not cmdFin(b) or not cmdFin(c) then return end
		local list = playerUnits(a)
		local n = #list
		local cols = math.max(1, math.ceil(math.sqrt(n)))
		for i, u in ipairs(list) do
			local r, q = (i - 1) // cols, (i - 1) % cols
			u.order = { b + (q - (cols - 1) / 2) * 3.5, c + (r - (math.ceil(n / cols) - 1) / 2) * 3.5 }
			u.target, u.attackOrder, u.node = nil, nil, nil
			-- a move order ends a hold and brings a man down from his wall
			u.hold, u.goG = nil, nil
			if u.gar and UNGAR then UNGAR(u) end
			-- ordered away without his leader in the selection, a follower leaves the squad (game formations.js leaveSquad)
			if u.cap and not table.find(list, u.cap) then local k = u.cap.sq and table.find(u.cap.sq, u) if k then table.remove(u.cap.sq, k) end u.cap = nil end
		end
		local ft = tonumber(d) or 0
		if ft >= 1 and ft <= 4 and n > 1 then formSlots(list, b, c, ft) end
		for _, u in ipairs(list) do if u.order then u.gx, u.gz = u.order[1], u.order[2] end end
	elseif op == "attack" then
		local tg = units[b]
		if not tg or tg.team ~= "zombie" then return end
		for _, u in ipairs(playerUnits(a)) do if u.t ~= "peasant" and not u.gar then u.target, u.attackOrder, u.order, u.hold = tg, true, nil, nil end end
	elseif op == "gather" then
		local n = nodes[b]
		if not n then return end
		for _, u in ipairs(playerUnits(a)) do
			if u.t == "peasant" then
				if u.job ~= n.kind then u.carry = 0 end
				u.job, u.node, u.order = n.kind, n.id, nil
			end
		end
	elseif op == "train" then
		local s, t = structs[a], b
		local d = U[t]
		if not s or not d or d.at ~= s.t or s.built < 1 then return end
		if #s.queue >= 5 then Fx:FireClient(plr, "msg", "The queue is full"); return end
		-- game economy.js train: the cannon needs Masonry; one King; guards serve a living King (two, three with Masonry, four for a King of
		-- level 4); the population counts what every building has in its queue (King and cannon 2, guard 0)
		if t == "cannon" and not done.masonry then Fx:FireClient(plr, "msg", "The cannon needs Masonry") return end
		local qk, qg, qp = 0, 0, 0
		for _, q in pairs(structs) do for _, x in ipairs(q.queue) do
			if x == "king" then qk += 1 elseif x == "guard" then qg += 1 end
			qp += ((x == "guard") and 0) or ((x == "king" or x == "cannon") and 2) or 1
		end end
		if t == "king" and (theKing() or qk > 0) then Fx:FireClient(plr, "msg", "Your kingdom already has a king") return end
		if t == "guard" then
			if not theKing() then Fx:FireClient(plr, "msg", "Royal guards serve King Naraige: summon him first") return end
			local ng, mx = qg, 2 + (done.masonry and 1 or 0) + ((kLevel() >= 4) and 1 or 0)
			for _, g in pairs(units) do if g.t == "guard" and g.team == "player" then ng += 1 end end
			if ng >= mx then Fx:FireClient(plr, "msg", "King Naraige already has his " .. mx .. " royal guards") return end
		end
		local pq = ((t == "guard") and 0) or ((t == "king" or t == "cannon") and 2) or 1
		if t ~= "king" and pop() + qp + pq > popMax() then Fx:FireClient(plr, "msg", "Population limit: build houses"); return end
		if not afford(d.cost) then Fx:FireClient(plr, "msg", (res.f < (d.cost.f or 0)) and "Not enough food: build farms" or "Not enough resources"); return end
		pay(d.cost)
		table.insert(s.queue, t)
		s.m:SetAttribute("Queue", table.concat(s.queue, ","))
	elseif op == "research" then
		local r = CFG.RESEARCH[a]
		if not r or done[a] then return end
		local RE = CFG.RESEARCH
		-- game economy.js startResearch2: one at a time, an academy, the prerequisite (Iron age also after Chain mail: RALT), then the
		-- exclusive pairs (RXOR: Steel or Chain mail, Fire arrows or Boiling oil, Harvest or Tools)
		if researching then Fx:FireClient(plr, "msg", "One research at a time: " .. ((RE[researching] and RE[researching].name) or researching) .. " is in progress") return end
		local hasAcademy = false
		for _, s in pairs(structs) do if s.t == "academy" and s.built >= 1 then hasAcademy = true end end
		if not hasAcademy then Fx:FireClient(plr, "msg", "Build an Academy to research") return end
		if r.pre and not done[r.pre] and not (a == "era" and done.mail) then Fx:FireClient(plr, "msg", r.name .. " needs " .. ((RE[r.pre] and RE[r.pre].name) or r.pre)) return end
		for _, p in ipairs((CFG.RULES and CFG.RULES.RXOR) or {}) do
			local o = (p[1] == a and p[2]) or (p[2] == a and p[1]) or nil
			if o and done[o] then Fx:FireClient(plr, "msg", r.name .. " is closed: you chose " .. ((RE[o] and RE[o].name) or o)) return end
		end
		if not afford(r.cost) then Fx:FireClient(plr, "msg", r.name .. " is too expensive"); return end
		pay(r.cost)
		researching, researchT = a, 0
	elseif op == "trade" then
		for _, tr in ipairs(CFG.TRADES) do
			if tr.id == a then
				local hasMarket = false
				for _, s in pairs(structs) do if s.t == "market" and s.built >= 1 then hasMarket = true end end
				if hasMarket and afford(tr.give) then pay(tr.give); gain(tr.get, (KT_HAS and KT_HAS(12)) and 1.1 or 1) end
			end
		end
	elseif op == "demolish" then
		local s = structs[a]
		-- a building placed by another player who is still here is his to pull down (game co-op: each demolishes his own)
		local ow = s and s.by and s.by ~= plr.UserId and game.Players:GetPlayerByUserId(s.by)
		if ow then Fx:FireClient(plr, "msg", "This building belongs to " .. ow.DisplayName) return end
		if s and s ~= castle then
			-- game terraforming.js demolish: the men on it step down and its cost comes back (not for the Rampart's walls)
			for _, g in ipairs(s.garr or {}) do if units[g.id] and g.gar == s.id then UNGAR(g) end end
			structs[s.id] = nil; s.m:Destroy()
			if not s.tmp then gain(B[s.t].cost); Fx:FireClient(plr, "msg", "Demolished: resources recovered") end
		end
	elseif op == "dbgres" and RunService:IsStudio() then
		res.g += 5000; res.w += 5000; res.s += 5000; res.f += 5000; done.masonry = true
		for _, st in pairs(structs) do st.built = 1; Mo.setBuilt(st.m, 1); st.m:SetAttribute("Built", 1) end
	elseif op == "dbgsave" and RunService:IsStudio() then
		Fx:FireClient(plr, "msg", "Saved: " .. tostring(saveKingdom()))
	elseif op == "test" then
		-- test mode (game: F10): solo only; achievements and the best wave are blocked for the rest of the game
		if #game:GetService("Players"):GetPlayers() > 1 then Fx:FireClient(plr, "msg", "Test mode is for solo games") return end
		if not DEVU then DEVU = true; State:SetAttribute("DEVU", true); msg("Test mode: achievements and the best wave are off for this game") end
		if a == "res" then res.g += 1000; res.w += 1000; res.s += 1000; res.f += 1000
		elseif a == "wave" then timer = 0
		elseif a == "skip" then wave += 1; timer = 0
		elseif a == "build" then for _, st in pairs(structs) do st.built = 1; Mo.setBuilt(st.m, 1); st.m:SetAttribute("Built", 1) end
		elseif a == "heal" then for _, u in pairs(units) do if u.team == "player" then u.hp = u.max; UHP(u) end end
		elseif a == "clear" then for _, u in pairs(units) do if u.team == "zombie" then kill(u) end end
		elseif a == "research" then for k in pairs(CFG.RESEARCH) do done[k] = true end
		elseif a == "kxp" then if kingXp then kingXp(100) end
		elseif a == "night" then forceNight = not forceNight end
	elseif op == "dbglose" and RunService:IsStudio() then
		gameOver()
	elseif op == "dbgwave" and RunService:IsStudio() then
		wave = (tonumber(a) or 1) - 1; timer = 0
	elseif op == "tup" then
		-- tower upgrades (game: gameplay/tower-upgrades.js): one for good, 80 gold and 60 wood
		local st, k = structs[a], tonumber(b)
		if k ~= 1 and k ~= 2 and k ~= 3 and k ~= 4 then return end
		local TUP_G, TUP_W = 80, 60
		if st and st.t == "wall" and k == 4 and st.built >= 1 and not st.cat then
			if not afford({ w = 60, s = 40 }) then Fx:FireClient(plr, "msg", "Not enough resources") return end
			pay({ w = 60, s = 40 }); st.cat = true; st.m:SetAttribute("Cat", true); msg("Wall catapult") return
		end
		if not st or st.t ~= "tower" or st.built < 1 or st.up or not k or k < 1 or k > 3 then return end
		if not afford({ g = TUP_G, w = TUP_W }) then Fx:FireClient(plr, "msg", "Not enough resources") return end
		pay({ g = TUP_G, w = TUP_W })
		st.up = k
		st.m:SetAttribute("Up", k)
		msg(({ "Reach +8", "Faster volleys", "Fire arrows" })[k])
	elseif op == "upgrade" then
		-- stone upgrade of one building (game: economy.js doUpgrade), after Masonry
		local UPC = { barracks = { s = 70 }, wall = { s = 30 }, gate = { s = 70 }, tower = { s = 140, w = 20 }, castle = { s = 300, w = 100 }, house = { s = 40 }, farm = { s = 20 },
			storage = { s = 40 }, academy = { s = 80 }, market = { s = 60 }, forester = { s = 30 }, guild = { s = 60 } }
		local st = structs[a]
		if not st or st.built < 1 or (st.tier or 0) ~= 0 then return end
		if not done.masonry then Fx:FireClient(plr, "msg", "Stone upgrades need Masonry (Academy)") return end
		local cost = UPC[st.t] or { s = 40 }
		if not afford(cost) then Fx:FireClient(plr, "msg", "Not enough resources to upgrade") return end
		pay(cost)
		local d = B[st.t]
		local key = d.variants and (st.t .. ":1:" .. (st.vr or 0)) or (d.model and (d.model:gsub("^([%w]+):%d", "%1:1")))
		local nm = key and VR.build(key)
		if nm then
			nm.Name = st.t
			nm:PivotTo(st.m:GetPivot())
			for k, v in pairs(st.m:GetAttributes()) do nm:SetAttribute(k, v) end
			local old = st.m
			st.m = nm
			nm.Parent = old.Parent
			old:Destroy()
		end
		local r = st.hp / st.max
		st.max = d.fort and st.max * 2 or structHp(st.t)
		st.hp = st.max * r
		st.tier = 1
		st.m:SetAttribute("Tier", 1); st.m:SetAttribute("MaxHP", math.floor(st.max)); st.m:SetAttribute("HP", math.floor(st.hp))
		msg(d.name .. " upgraded to stone")
	elseif op == "role" then
		if a == "dragon" then dragonRole(plr) elseif ROLESET then ROLESET(plr, a) end
	elseif op == "dg" then
		dragonInput(plr, a, b, c)
	elseif op == "dbuy" then
		drBuy(plr, a)
	elseif op == "dgs" then
		dragonSkill(plr, a)
	elseif op == "terra" then
		terraform(plr, a, b, c)
	elseif op == "mkt" then
		if type(a) == "string" then
			local b0 = res.g + res.w * 1000 + res.s * 1e6 + res.f * 1e9
			marketTrade(plr, a)
			if res.g + res.w * 1000 + res.s * 1e6 + res.f * 1e9 ~= b0 then QTR = (QTR or 0) + 1 end
		end
	elseif op == "newmap" then
		-- the picker's New map (random number), Daily map (the day's number) and Paste map code (the number of the code)
		if State:GetAttribute("Founded") or wave > 0 or workspace:GetAttribute("MapBusy") then return end
		local n
		if a == "daily" then n = ((os.time() // 86400) * 2654435761) % 4294967296
		elseif type(a) == "number" and a == a and a >= 1 and a < 4294967296 then n = math.floor(a)
		else n = math.random(1, 4294967294) end
		task.spawn(regenWorld, n)
	elseif op == "found" then
		if State:GetAttribute("Founded") or wave > 0 then return end
		local x, z = tonumber(a), tonumber(b)
		if not cmdFin(x) or not cmdFin(z) then return end
		x, z = math.floor(x / 4 + 0.5) * 4, math.floor(z / 4 + 0.5) * 4
		local y = groundY(x, z)
		if not y then Fx:FireClient(plr, "msg", "Not here: the castle needs land") return end
		local S2 = B.castle.size * 4
		local lo, hi = y, y
		for i = -2, 2 do for j = -2, 2 do local yy = groundY(x + i * S2 / 4.4, z + j * S2 / 4.4) if not yy then Fx:FireClient(plr, "msg", "Not here: the castle needs land") return end lo, hi = math.min(lo, yy), math.max(hi, yy) end end
		if hi - lo > 12 then Fx:FireClient(plr, "msg", "Not here: the ground is too steep") return end
		State:SetAttribute("Founded", true)
		for _, nd in pairs(nodes) do if nd.m then nd.m:Destroy() end end
		for k in pairs(nodes) do nodes[k] = nil end
		FN:ClearAllChildren()
		CX, CZ, CY = x, z, lo
		startGame()
		State:SetAttribute("CastlePos", Vector3.new(CX, CY, CZ))
		task.spawn(function() pcall(buildFlow) end)
		msg("The kingdom is founded")
	elseif op == "kdrive" then
		-- KDRIVER: one player steers the King at a time; another takes him once the driver has let go for 0.6 s
		if KDRV and KDRV ~= plr and KDRV.Parent and os.clock() - (KDRVT or 0) < 0.6 then return end
		if a ~= 0 or b ~= 0 or c then KDRV, KDRVT = plr, os.clock() end
		for _, u in pairs(units) do
			if u.t == "king" and u.team == "player" then
				local vx, vz = cmdFin(a, 2) and a or 0, cmdFin(b, 2) and b or 0
				local l = math.sqrt(vx * vx + vz * vz)
				if l > 1 then vx, vz = vx / l, vz / l end
				u.drive = { x = vx, z = vz, t = os.clock() }
				if c then u.strikeReq = true end
			end
		end
	elseif op == "kt" then
		kingTalent(a)
	elseif op == "ev" then
		resolveEvent(a, b)
	elseif op == "onb" then
		-- right-click on one of the kingdom's buildings (game: formations.js order on a structure): archers (cannons too on fortifications)
		-- garrison a wall, gate, tower or keep; peasants build a site or repair damage, or one of them works a farm; the rest walk to the spot
		local s = structs[b]
		if not s or not cmdFin(c) or not cmdFin(d) then return end
		local list = playerUnits(a)
		local cap = (s.built >= 1 and GCAP[s.t]) or 0
		local room = cap
		if room > 0 then
			for _, g in ipairs(s.garr or {}) do if units[g.id] and g.gar == s.id then room -= 1 end end
			for _, g in pairs(units) do if g.goG == s.id and not g.gar then room -= 1 end end
		end
		local mv, ng, nar, np, farmed = {}, 0, 0, 0, false
		for _, u in ipairs(list) do
			local ar = (u.t == "archer" or u.t == "cannon") and cap > 0 and not u.rgj
			if ar then nar += 1 end
			if ar and u.gar == s.id then
				-- already up there
			elseif ar and room > 0 then
				room -= 1; ng += 1
				if u.gar then UNGAR(u) end
				if u.cap and u.cap.sq then local i = table.find(u.cap.sq, u) if i then table.remove(u.cap.sq, i) end end
				u.cap, u.hold, u.target, u.attackOrder, u.node = nil, nil, nil, nil, nil
				u.goG, u.order = s.id, { s.x, s.z }
			elseif u.t == "peasant" and (s.built < 1 or s.hp < s.max) then
				np += 1
				if u.job ~= "r" and u.job ~= "f" then u.pjob = u.job end
				u.job, u.rb, u.rk, u.order, u.node = "r", s.id, (s.built >= 1) and true or nil, nil, nil
			elseif u.t == "peasant" and s.t == "farm" and not farmed then
				farmed = true
				WKSET(u, s)
			elseif not ar then mv[#mv + 1] = u end
		end
		local cols = math.max(1, math.ceil(math.sqrt(#mv)))
		for i, u in ipairs(mv) do
			local r, q = (i - 1) // cols, (i - 1) % cols
			u.order = { c + (q - (cols - 1) / 2) * 3.5, d + r * 3.5 }
			u.target, u.attackOrder, u.node, u.hold, u.goG = nil, nil, nil, nil, nil
			if u.gar then UNGAR(u) end
		end
		local nm = (B[s.t] and B[s.t].name or s.t)
		if ng > 0 then Fx:FireClient(plr, "msg", "Archers walking to the " .. nm:lower())
		elseif nar > 0 and room <= 0 then Fx:FireClient(plr, "msg", nm .. " is full")
		elseif farmed then Fx:FireClient(plr, "msg", "A peasant now works the " .. nm:lower())
		elseif np > 0 and s.built >= 1 then Fx:FireClient(plr, "msg", "Repairing the " .. nm:lower() .. " (uses resources)") end
	elseif op == "trap" then
		placeTrap(plr, a, b, c)
	elseif op == "skill" then
		useSkill(plr, a)
	elseif op == "army" then
		armyOrder(a)
	elseif op == "squad" then
		-- a captain's squad (game: squads.js groupSel / ungroupSel; b true groups, false disbands): up to 10 free soldiers of the selection,
		-- else the nearest within 16 tiles; they follow him in rows of five behind (SLOTPOS) and carry his aura
		local list = playerUnits(a)
		if b then
			local C
			for _, u in ipairs(list) do if u.t == "captain" then C = u break end end
			if not C then Fx:FireClient(plr, "msg", "Select a captain first") return end
			C.sq = C.sq or {}
			for i = #C.sq, 1, -1 do local f = C.sq[i] if not units[f.id] or f.cap ~= C then table.remove(C.sq, i) end end
			local cand = {}
			for _, u in ipairs(list) do if SQFREE(u, true) then cand[#cand + 1] = u end end
			if #cand == 0 then
				for _, u in pairs(units) do if SQFREE(u, true) and (u.x - C.x) ^ 2 + (u.z - C.z) ^ 2 < 64 * 64 then cand[#cand + 1] = u end end
				table.sort(cand, function(p, q) return (p.x - C.x) ^ 2 + (p.z - C.z) ^ 2 < (q.x - C.x) ^ 2 + (q.z - C.z) ^ 2 end)
			end
			for _, u in ipairs(cand) do
				if #C.sq >= 10 then break end
				C.sq[#C.sq + 1] = u
				u.cap, u.order, u.hold, u.hc = C, nil, nil, 0
			end
			Fx:FireClient(plr, "msg", "Squad: " .. #C.sq .. " / 10 soldiers")
		else
			local n = 0
			for _, C in ipairs(list) do
				if C.t == "captain" and C.sq and #C.sq > 0 then
					n += #C.sq
					for _, f in ipairs(C.sq) do f.cap = nil end
					C.sq = nil
				end
			end
			if n > 0 then Fx:FireClient(plr, "msg", "Squad disbanded") end
		end
	elseif op == "stance" then
		-- stances of the selected soldiers (game formations.js setStance, keys 1 to 4): aggressive, defensive, halt, stop
		if b ~= "agg" and b ~= "def" and b ~= "hold" and b ~= "stop" then return end
		local n = 0
		for _, u in ipairs(playerUnits(a)) do
			if u.t ~= "peasant" then
				n += 1
				if b == "stop" then u.order, u.target, u.attackOrder = nil, nil, nil
				else
					u.stn = b
					u.gx, u.gz = u.x, u.z
					if b == "hold" then u.order, u.attackOrder = nil, nil end
				end
				u.m:SetAttribute("Stance", u.stn or "agg")
			end
		end
		if n > 0 then Fx:FireClient(plr, "msg", ({ agg = "Aggressive: chase every enemy in sight", def = "Defensive: guard this spot", hold = "Halt: hold position", stop = "Stopped" })[b] .. " (" .. n .. ")") end
	elseif op == "quests" then
		-- quests on / off (game questSwitch: the log's button and the settings row)
		QOFF = a == false
		State:SetAttribute("QuestsOn", not QOFF)
		if questTick then pcall(questTick) end
	elseif op == "rotate" then
		-- a quarter turn of one of his buildings (game: R on the selected building)
		local s = structs[a]
		if not s or s == castle or (B[s.t] and B[s.t].fort) or (s.by and s.by ~= plr.UserId) then return end
		s.rot = ((s.rot or 0) + 1) % 4
		s.m:PivotTo(s.m:GetPivot() * CFrame.Angles(0, math.pi / 2, 0))
		Fx:FireClient(plr, "msg", "Rotated " .. s.rot * 90 .. " deg")
	elseif op == "callwave" then
		if phase == "rest" and timer >= 8 then
			local bonus = math.round(10 + wave * 4 + timer * (0.15 + 0.02 * wave))
			res.g += bonus
			timer = 0
			if bonus > 0 then msg("Wave called early: +" .. bonus .. " gold") end
		end
	end
end
Cmd.OnServerEvent:Connect(function(plr, ...) CMDH(plr, ...) end)
-- TESTHOOK (Studio only): the server's tables and calls for the test scripts of roblox/patches/hd-roblox-qa2/tests2 (command bar, Server)
if RunService:IsStudio() then
	_G.NXT = { units = function() return units end, structs = function() return structs end, nodes = function() return nodes end,
		res = function() return res end, done = function() return done end, castle = function() return castle end,
		phase = function() return phase, timer, wave end, setTimer = function(t) timer = t end,
		spawn = spawnUnit, addStruct = addStruct, kill = kill, groundY = groundY, canPlace = canPlace, env = getfenv(),
		cmd = function(op, ...) local p = game:GetService("Players"):GetPlayers()[1] if p then CMDN[p] = 0 end CMDH(p, op, ...) end }
end

-- PROD: the buildings that bring resources (game: simulation.js, ai/workplaces.js), the same amounts on the same beat
SEASF = { [0] = 1, 2, 1, 0 } -- spring, summer, autumn, winter
ECO = { tavern = 0, bakery = 0, houses = 0, wells = {}, mills = {}, foresters = {} }
function nearAny(list, s, r: number): boolean
	local r2 = r * r
	for _, q in ipairs(list) do if (q.x - s.x) ^ 2 + (q.z - s.z) ^ 2 < r2 then return true end end
	return false
end
function beat(s, dt: number, T: number): boolean
	s.pt += dt
	if s.pt >= T then s.pt -= T return true end
	return false
end
PROD = {
	farm = function(s, dt)
		local R = CFG.RULES or {}
		-- the field yields only while its peasant works on it (game workplaces.js s.fw)
		if os.clock() - (s.fon or -9) > 0.5 then return end
		if beat(s, dt, R.FARMT or 6) then
			res.f += (R.FARMY or 6) * (done.harvest and 1.5 or 1) * (nearAny(ECO.mills, s, 64) and 2 or 1) * SEASF[(wave // 4) % 4]
				* (nearAny(ECO.wells, s, 32) and 1.1 or 1) * (1 + 0.2 * math.min(2, ECO.bakery))
		end
	end,
	orchard = function(s, dt) if beat(s, dt, 6) then res.f += 2 end end,
	port = function(s, dt) if beat(s, dt, 6) then res.f += 3 end end,
	mine = function(s, dt)
		if beat(s, dt, 6) then s.mn = (s.mn or 0) + 1; res.s += (s.mn > 800 and 0.5) or (s.mn > 400 and 1) or 2 end
	end,
	sawmill = function(s, dt)
		if beat(s, dt, 6) then
			local n = 0
			for _, q in ipairs(ECO.foresters) do if n < 3 and (q.x - s.x) ^ 2 + (q.z - s.z) ^ 2 < 64 * 64 then n += 1 end end
			res.w += 2 * n
		end
	end,
}
-- WORKPLACES (game ai/workplaces.js): a farm is worked by one peasant (s.wkr); FARMFREE: the nearest finished farm within 70 tiles without one
function FARMFREE(u)
	local best, bd = nil, 280 * 280
	for _, s in pairs(structs) do
		if s.t == "farm" and s.built >= 1 then
			local w = s.wkr and units[s.wkr]
			if not (w and w.job == "f" and w.wp == s.id) then
				local d2 = (s.x - u.x) ^ 2 + (s.z - u.z) ^ 2
				if d2 < bd then best, bd = s, d2 end
			end
		end
	end
	return best
end
function WKSET(u, s)
	if u.job ~= "f" and u.job ~= "r" then u.pjob = u.job end
	u.job, u.wp, u.node, u.rb, u.rk, u.order, u.carry, u.work = "f", s.id, nil, nil, nil, nil, 0, 0
	s.wkr = u.id
end
-- BUILDERS: while the kingdom has fewer than min(2 x sites, 6) builders, the nearest free peasant (no load, no order, not farming or
-- building) is called to the site (game simulation.js)
function CALLBUILDER(s)
	local ns, nb = 0, 0
	for _, q in pairs(structs) do if q.built < 1 then ns += 1 end end
	for _, u in pairs(units) do if u.t == "peasant" and u.team == "player" and u.job == "r" then nb += 1 end end
	if nb >= math.min(ns * 2, 6) then return end
	local best, bd = nil, 1e18
	for _, u in pairs(units) do
		if u.t == "peasant" and u.team == "player" and (u.carry or 0) == 0 and not u.order and u.job ~= "f" and u.job ~= "r" then
			local d2 = (u.x - s.x) ^ 2 + (u.z - s.z) ^ 2
			if d2 < bd then best, bd = u, d2 end
		end
	end
	if best then best.pjob = best.job; best.job, best.rb, best.rk, best.node, best.work = "r", s.id, nil, nil, 0 end
end
-- ROLES (game ai/worker-roles.js): while a builders' guild stands, it keeps as many builders (b) and repairers (r) as the players asked for
-- there; they do only that work (builders the sites, defences first; repairers the damaged buildings, paying as they mend) and wait by the
-- guild when there is none. Terraformers are not ported. ROLETICK runs once a second from the sync step.
ROLES, RHAS = { b = 0, r = 0, t = 0 }, { b = 0, r = 0, t = 0 }
function GUILDOF(x, z)
	local best, bd = nil, 1e18
	for _, s in pairs(structs) do
		if s.t == "guild" and s.built >= 1 then local d2 = (s.x - x) ^ 2 + (s.z - z) ^ 2 if d2 < bd then best, bd = s, d2 end end
	end
	return best
end
function ROLEON(u, r)
	if u.cap and u.cap.sq then local i = table.find(u.cap.sq, u) if i then table.remove(u.cap.sq, i) end end
	u.cap = nil
	if u.job ~= "r" and u.job ~= "f" then u.pjob = u.job end
	u.role, u.job, u.rb, u.rk, u.node, u.work, u.rsc = r, "r", nil, nil, nil, 0, 0
end
function ROLEOFF(u)
	u.role, u.rb, u.rk, u.work = nil, nil, nil, 0
	u.job = (u.pjob and CFG.GET[u.pjob]) and u.pjob or "w"
	u.pjob = nil
end
-- the "Add / Remove a builder" buttons of the guild (game roleAdj0: 0 to 30 each; the guild must stand)
function ROLESET(plr, a)
	if type(a) ~= "string" then return end
	local r, sg = a:match("^r([br])([%+%-])$")
	if not r then return end
	ROLES[r] = math.clamp(ROLES[r] + ((sg == "+") and 1 or -1), 0, 30)
	if not GUILDOF(0, 0) then Fx:FireClient(plr, "msg", "Build a guild first") return end
	local n = ROLES[r]
	Fx:FireClient(plr, "msg", n .. " " .. ((r == "b") and "builder" or "repairer") .. ((n == 1) and "" or "s") .. " wanted")
	ROLETICK(1)
end
-- the wanted numbers kept filled: extra role peasants go back to gathering; missing ones are the free peasants nearest the guild
function ROLETICK(dt)
	RTACC = (RTACC or 0) + dt
	if RTACC < 1 then return end
	RTACC = 0
	local Gd = GUILDOF((castle and castle.x) or 0, (castle and castle.z) or 0)
	ROLEG = Gd
	for _, r in ipairs({ "b", "r" }) do
		local W = Gd and ROLES[r] or 0
		local cur = {}
		for _, u in pairs(units) do if u.role == r and u.team == "player" then cur[#cur + 1] = u end end
		table.sort(cur, function(a, b) return a.id < b.id end)
		local has = #cur
		if has > W then
			for i = W + 1, has do ROLEOFF(cur[i]) end
			has = W
		elseif has < W then
			local C2 = {}
			for _, u in pairs(units) do
				if u.t == "peasant" and u.team == "player" and not u.role and not u.gar and not u.order and u.job ~= "f" then C2[#C2 + 1] = u end
			end
			table.sort(C2, function(a, b) return (a.x - Gd.x) ^ 2 + (a.z - Gd.z) ^ 2 < (b.x - Gd.x) ^ 2 + (b.z - Gd.z) ^ 2 end)
			for i = 1, math.min(#C2, W - has) do ROLEON(C2[i], r) end
			has += math.min(#C2, W - has)
		end
		RHAS[r] = has
	end
	local s = ROLES.b .. "," .. RHAS.b .. "," .. ROLES.r .. "," .. RHAS.r
	if s ~= ROLESTR then ROLESTR = s; State:SetAttribute("Roles", s) end
end
-- one tick of a role peasant (called by updatePeasant): his site or damaged building, else a stroll back to the guild
function ROLEWORK(u, dt)
	u.job = "r"
	local s = u.rb and structs[u.rb]
	if s and not (s.built < 1 or (u.rk and s.hp < s.max)) then s = nil end
	if not s then
		u.rb = nil
		u.rsc = (u.rsc or 0) - dt
		if u.rsc <= 0 then
			u.rsc = 1
			local best, bd = nil, 1e18
			for _, q in pairs(structs) do
				local ok = (u.role == "b" and q.built < 1) or (u.role == "r" and q.built >= 1 and q.hp < q.max and not q.tmp and os.clock() > (q.rpm or 0))
				if ok then
					local d2 = (q.x - u.x) ^ 2 + (q.z - u.z) ^ 2 - ((u.role == "b" and B[q.t] and B[q.t].fort) and 1e8 or 0)
					if d2 < bd then best, bd = q, d2 end
				end
			end
			if best then s = best; u.rb, u.rk = best.id, (u.role == "r") or nil end
		end
	end
	if s then
		if edgeDist(s, u.x, u.z) < 6.4 then
			u.wk = true
			u.face = math.atan2(-(s.x - u.x), -(s.z - u.z))
			if s.built < 1 then s.bwC = (s.bwC or 0) + 1 elseif not REPTICK(s, dt) then u.rb = nil; u.rsc = 4 end
		else moveToward(u, s.x, s.z, dt, s.half + 3) end
		return
	end
	local Gd = ROLEG and structs[ROLEG.id] and ROLEG
	if Gd and edgeDist(Gd, u.x, u.z) > 20 then moveToward(u, Gd.x, Gd.z, dt, Gd.half + 8) end
end
-- REPAIR (game worker-roles.js repTick): a peasant mends max(20, 3 % of its life) a second; the building's cost is paid as it mends
-- (half of it for a full repair); false when the kingdom cannot pay
function REPTICK(s, dt)
	local add = math.min(s.max - s.hp, math.max(20, s.max * 0.03) * dt)
	if add <= 0 then return false end
	local c = (B[s.t] and B[s.t].cost and next(B[s.t].cost)) and B[s.t].cost or { w = 150, s = 100 }
	s.rpa = s.rpa or {}
	for k, v in pairs(c) do
		if v > 0 and (s.rpa[k] or 0) + v * 0.5 * add / s.max >= 1 and (res[k] or 0) < 1 then
			if os.clock() > (s.rpm or 0) then s.rpm = os.clock() + 4; msg("Not enough " .. (({ g = "gold", w = "wood", s = "stone", f = "food" })[k] or k) .. " to repair the " .. B[s.t].name:lower()) end
			return false
		end
	end
	for k, v in pairs(c) do
		if v > 0 then
			s.rpa[k] = (s.rpa[k] or 0) + v * 0.5 * add / s.max
			if s.rpa[k] >= 1 then local n = math.floor(s.rpa[k]); res[k] -= n; s.rpa[k] -= n end
		end
	end
	s.hp = math.min(s.max, s.hp + add)
	s.m:SetAttribute("HP", math.floor(s.hp))
	return true
end
-- ===== simulation =====
local prodAcc, syncAcc = 0, 0
local function tick(dt)
	if phase == "over" then return end
	if phase == "rest" then
		-- peaceful (solo option): the rest never ends
		if not PEACE then timer -= dt end
		if timer <= 0 then startWave() end
	else
		local alive = 0
		for _, u in pairs(units) do if u.team == "zombie" then alive += 1 end end
		if (alive <= math.max(6, spawned * 0.02) or os.clock() - (WAVET0 or 0) > 900) and not BOSSALIVE and #SPAWNQ == 0 then endWave() end
	end
	if researching then
		researchT += dt * ((KT_HAS and KT_HAS(10)) and 1.6 or 1)
		if researchT >= CFG.RESEARCH[researching].t then
			done[researching] = true
			msg(CFG.RESEARCH[researching].name .. " researched")
			if researching == "bastion" then for _, s in pairs(structs) do if B[s.t].fort then local f = s.hp / s.max; s.max = structHp(s.t) * ((s.tier == 0) and 0.5 or 1); s.hp = s.max * f; s.m:SetAttribute("MaxHP", s.max) end end end
			researching = nil
		end
	end
	-- one pass over the kingdom for the economy: wells, mills, huts, taverns, bakeries, houses and the King (lists reused, not rebuilt)
	ECO.tavern, ECO.bakery, ECO.houses = 0, 0, 0
	table.clear(ECO.wells) table.clear(ECO.mills) table.clear(ECO.foresters)
	for _, s in pairs(structs) do
		if s.built >= 1 then
			local t = s.t
			if t == "well" then ECO.wells[#ECO.wells + 1] = s elseif t == "mill" then ECO.mills[#ECO.mills + 1] = s
			elseif t == "forester" then ECO.foresters[#ECO.foresters + 1] = s elseif t == "tavern" then ECO.tavern += 1
			elseif t == "bakery" then ECO.bakery += 1 elseif t == "house" then ECO.houses += 1 end
		end
	end
	if started then res.f += ECO.houses * dt / 60 end
	KINGNOW = nil
	for _, u in pairs(units) do if u.t == "king" and u.team == "player" then KINGNOW = u break end end
	-- ROYALGUARD: the guards serve the King in the order they came (game K.sq): two, a third with Masonry, a fourth for a King of level 4
	RGL = RGL or {}
	table.clear(RGL)
	for _, u in pairs(units) do if u.t == "guard" and u.team == "player" then u.rgj = nil; RGL[#RGL + 1] = u end end
	if KINGNOW and #RGL > 0 then
		table.sort(RGL, RGSORT)
		local mx = 2 + (done.masonry and 1 or 0) + ((kLevel() >= 4) and 1 or 0)
		for i = 1, math.min(mx, #RGL) do RGL[i].rgj = i - 1 end
	end
	local Z, P = {}, {}
	for _, u in pairs(units) do if u.team == "zombie" then Z[#Z + 1] = u else P[#P + 1] = u end end
	GRIDBUILD(ZG, Z)
	for _, s in pairs(structs) do
		local d = B[s.t]
		if s.built < 1 then
			local q0 = math.floor(s.built * 4)
			-- BUILDERS (game simulation.js): the peasants at the site (counted by updatePeasant last tick) raise it, 1.4 x each, 1.3 x more with
			-- the Foreman King within 12 tiles; with nobody there, every 3 s the nearest free peasant is called (two a site, six in all)
			local w = s.bwC or 0
			s.bwC = 0
			if w == 0 then
				s.at = (s.at or 0) - dt
				if s.at <= 0 then s.at = 3; CALLBUILDER(s) end
			end
			local sk = (KINGNOW and KT_HAS and KT_HAS(9) and (KINGNOW.x - s.x) ^ 2 + (KINGNOW.z - s.z) ^ 2 < 48 * 48) and 1.3 or 1
			s.built = math.min(1, s.built + dt * w * 1.4 * sk / d.bt)
			local q1 = math.floor(s.built * 4)
			if s.built < 1 and q1 ~= q0 then sfx(BQS[q1] or "build", Vector3.new(s.x, s.y, s.z)) end
			s.pt += dt
			if s.pt >= 0.5 or s.built >= 1 then s.pt = 0; Mo.setBuilt(s.m, s.built); s.m:SetAttribute("Built", s.built) end
		else
			local pf = PROD[s.t]
			if pf then pf(s, dt)
			elseif d.prod then
				s.pt += dt
				if s.pt >= d.every then
					s.pt = 0
					gain(d.prod, 1)
				end
			end
			if #s.queue > 0 then
				s.qt += dt * (hasWarroom and 1.15 or 1)
				local t = s.queue[1]
				-- game economy.js train: x0.65 away from the castle, Drill training x0.75, the Quartermaster King x0.8
				local tt = U[t].train * ((s.t == "castle") and 1 or 0.65) * (done.drill and 0.75 or 1) * ((KT_HAS and KT_HAS(15)) and 0.8 or 1)
				if s.qt >= tt then
					s.qt = 0
					table.remove(s.queue, 1)
					s.m:SetAttribute("Queue", table.concat(s.queue, ","))
					local nu = spawnUnit(t, s.x + math.random(-4, 4), s.z + s.half + 4, "player"); sfx("spawn")
					-- game royalSpawn: a summoned King rides out with his two guards (those still standing serve him, the missing ones come)
					if t == "king" then
						local ng = 0
						for _, g in pairs(units) do if g.t == "guard" and g.team == "player" then ng += 1 end end
						for i = ng + 1, 2 do spawnUnit("guard", nu.x + ((i == 1) and -6 or 6), nu.z + 1, "player") end
						banner("LONG LIVE KING NARAIGE", "King Naraige rides out with his royal guard"); sfx("fanfare")
					end
					if t == "peasant" then
						local cw, cs, cg = 0, 0, 0
						for _, o in pairs(units) do if o.t == "peasant" and o ~= nu then if o.job == "w" then cw += 1 elseif o.job == "s" then cs += 1 else cg += 1 end end end
						nu.job = (cs * 2 < cw and "s") or (cg * 3 < cw and "g") or "w"
						-- game workers.js: a new peasant takes a free farm first
						local fm = FARMFREE(nu)
						if fm then WKSET(nu, fm) end
					end
				end
				s.m:SetAttribute("Progress", s.qt / tt)
			end
			if d.heal then
				s.cd -= dt
				if s.cd <= 0 then
					s.cd = 2
					for _, u in ipairs(P) do
						if (u.x - s.x) ^ 2 + (u.z - s.z) ^ 2 < (s.half + 24) ^ 2 and u.hp < u.max then u.hp = math.min(u.max, u.hp + 10); UHP(u) end
					end
				end
			end
			if d.shoot and #Z > 0 then
				s.cd -= dt
				if s.cd <= 0 then
					local best, bd = nil, (d.shoot.range + ((s.up == 1) and 32 or 0) + s.half) ^ 2
					best = GRIDNEAR(ZG, s.x, s.z, d.shoot.range + ((s.up == 1) and 32 or 0) + s.half, bd)
					if best then
						s.cd = (s.up == 2) and (d.shoot.cdt * 1.1 / 1.7) or d.shoot.cdt
						local top = s.y + ((s.t == "tower") and 42 or 26)
						arrow(Vector3.new(s.x, top, s.z), Vector3.new(best.x, best.y + 2, best.z))
						best.lastBy = "tower"; damageUnit(best, d.shoot.dmg * d.shoot.n * (done.fletch and 1.3 or 1) * ((s.up == 3) and 1.5 or 1))
					end
				end
			end
		end
	end
	local tP = os.clock()
	for _, u in ipairs(P) do
		if units[u.id] then
			local ox, oz, of = u.x, u.z, u.face
			-- the player walks the King himself (game: keys move the King, left click strikes)
			-- HERO: a player's own unit (u.owner) is walked by him and strikes when he asks (NaranxiaBastion.strike), as the King once was;
			-- his walk is repeated every 0.25 s by his client and dropped after 0.6 s of silence
			local hero = u.owner ~= nil
			local drive = (hero or u.t == "king") and u.drive and (os.clock() - u.drive.t < (hero and 0.6 or 0.4))
			if hero then
				if u.strikeReq then u.strikeReq = false; BASTION.strike(u) end
			elseif u.t == "king" and u.strikeReq then
				u.strikeReq = false
				if (u.cd or 0) <= 0 then
					-- KSTRIKE: the game's kingStrikeSim (gameplay/king-strike.js): a sweep in front of him, chained blows, his blow mends
					local now: number = os.clock()
					u.cmb = (now - (u.cmbT or -9) < u.d.cdt + 1.2) and (((u.cmb or 0) % 3) + 1) or 1
					local ch: boolean = u.cmb == 3
					u.cmbT = now
					u.cd = u.d.cdt
					u.ftT = now
					UATK(u)
					local fx, fz = -math.sin(u.face), -math.cos(u.face)
					local px, pz = u.x + fx * 5.2, u.z + fz * 5.2
					local R: number = 6.8 * (ch and 1.4 or 1)
					local dm: number = u.d.dmg * 1.25 * (ch and 1.6 or 1)
					for _, z in ipairs(Z) do
						if units[z.id] and (z.x - px) ^ 2 + (z.z - pz) ^ 2 < R * R then z.lastBy = "king"; damageUnit(z, dm) end
					end
					local heal: number = (KT_HAS and KT_HAS(8)) and 100 or 40
					for _, st in pairs(structs) do
						if st.built >= 1 and st.hp < st.max and math.abs(st.x - px) < st.half + 6.8 and math.abs(st.z - pz) < st.half + 6.8 then
							st.hp = math.min(st.max, st.hp + heal); st.m:SetAttribute("HP", math.floor(st.hp))
						end
					end
				end
			end
			if drive then
				u.cd = math.max(0, (u.cd or 0) - dt)
				local v = u.drive
				if v.x ~= 0 or v.z ~= 0 then u.nnav = true moveToward(u, u.x + v.x * 10, u.z + v.z * 10, dt, 0.1) u.nnav = nil end
				u.order, u.target, u.attackOrder = nil, nil, nil
			elseif hero then u.cd = math.max(0, (u.cd or 0) - dt) -- a hero does nothing by himself
			elseif u.t == "peasant" then updatePeasant(u, dt) else updateSoldier(u, dt, Z) end
			if u.x ~= ox or u.z ~= oz or u.face ~= of then place(u) end
			-- what the unit meshes animate from (unit-animation.js u.walk, u.job, u.work, u.carry), sent only when it changes
			local mv = u.x ~= ox or u.z ~= oz or (u.cmT ~= nil and os.clock() - u.cmT < 0.3) -- HMOVE: or a hero walked by his player's machine
			if mv ~= u.aW then UWALK(u, mv) end
			if u.t == "peasant" then
				if u.job ~= u.aJ then u.aJ = u.job; u.m:SetAttribute("Job", u.job or "") end
				local wk = u.wk == true
				if wk ~= u.aWk then u.aWk = wk; u.m:SetAttribute("Work", wk) end
				local cr = ((u.carry or 0) > 0) and (u.ctype or "x") or ""
				if cr ~= u.aC then u.aC = cr; u.m:SetAttribute("Carry", cr) end
			end
		end
	end
	PROFT("P", tP)
	GRIDBUILD(PG, P)
	local tZ = os.clock()
	for _, u in ipairs(Z) do
		if units[u.id] then
			local ox, oz, of = u.x, u.z, u.face
			-- burning (fire arrows, game ai/zombies.js): burnD a second until it goes out (three times sooner in the rain)
			if u.burnT and u.burnT > 0 then
				u.burnT -= dt * ((State:GetAttribute("Weather") == 1) and 3 or 1)
				damageUnit(u, u.burnD * dt)
				if not units[u.id] then continue end
			end
			-- the dead of a camp guard their camp (game: ai/camps.js): they leave it only for a man close by
			local guard = false
			if u.camp then
				local near = false
				near = GRIDANY(PG, u.x, u.z, 70)
				if not near then
					guard = true
					if (u.x - u.camp.x) ^ 2 + (u.z - u.camp.z) ^ 2 > 30 * 30 then moveToward(u, u.camp.x, u.camp.z, dt, 4) end
				end
			end
			if not guard then updateZombie(u, dt, P) end
			if units[u.id] and (u.x ~= ox or u.z ~= oz or u.face ~= of) then place(u) end
			-- walking flag for the unit meshes (u.walk), sent only when it changes
			if units[u.id] then local mv = u.x ~= ox or u.z ~= oz if mv ~= u.aW then UWALK(u, mv) end end
		end
	end
	PROFT("Z", tZ)
	-- PLIST: the kingdom's men in the units' order, for the animals between two ticks
	if PLIST then table.clear(PLIST) for _, u in pairs(units) do if u.team ~= "zombie" then PLIST[#PLIST + 1] = u end end end
	flushMoves()
	if NET then NET.tick(true) end -- NETSNAP: this tick's packets
	syncAcc += dt
	if syncAcc >= 0.25 then
		syncAcc = 0
		-- SYNCCHANGE: written only when the value changed
		ASET(State, "G", math.floor(res.g)); ASET(State, "W", math.floor(res.w))
		ASET(State, "S", math.floor(res.s)); ASET(State, "F", math.floor(res.f))
		ASET(State, "Pop", pop()); ASET(State, "PopMax", popMax())
		ASET(State, "Wave", wave); ASET(State, "Phase", phase); ASET(State, "Timer", math.max(0, math.floor(timer)))
		ASET(State, "Zombies", #Z); ASET(State, "Kills", kills)
		if BASTION and BASTION.horde then BASTION.horde(Z) end -- KIDS: "Horde" and "CastleLife" for the clients' arrow and castle bar
		if questTick then local t0 = os.clock() pcall(questTick) PROFT("questTick", t0) end
		if skillTick then local t0 = os.clock() pcall(skillTick) PROFT("skillTick", t0) end
		if nightTick then local t0 = os.clock() pcall(nightTick) PROFT("nightTick", t0) end
		if eventTick then local t0 = os.clock() pcall(eventTick) PROFT("eventTick", t0) end
		if priceTick then local t0 = os.clock() pcall(priceTick) PROFT("priceTick", t0) end
		if pathTick then local t0 = os.clock() pcall(pathTick) PROFT("pathTick", t0) end
		if achTick then local t0 = os.clock() pcall(achTick) PROFT("achTick", t0) end
		if keepTick then local t0 = os.clock() pcall(keepTick) PROFT("keepTick", t0) end
		if ROLETICK then pcall(ROLETICK, 0.25) end
		if featureTick then local t0 = os.clock() local ok, e = pcall(featureTick) PROFT("featureTick", t0) if not ok then warn(e) end end
		if bossTrapTick then local t0 = os.clock() local ok, e = pcall(bossTrapTick) PROFT("bossTrapTick", t0) if not ok then warn(e) end end
		if seasonTick then local t0 = os.clock() pcall(seasonTick) PROFT("seasonTick", t0) end
		ASET(State, "Researching", researching or ""); ASET(State, "ResearchT", researchT)
		local dl = {}
		for k in pairs(done) do dl[#dl + 1] = k end
		ASET(State, "Done", table.concat(dl, ","))
	end
end

-- NETSNAP (hd-perf3): the module that packs the units for the clients. Missing or broken: NET stays nil and everything above
-- takes the old path.
do
	local ok, e = pcall(function()
		local mod = require(SSS:WaitForChild("NaranxiaNet", 5))
		mod.init({
			Fx = Fx, State = State, U = U,
			units = function() return units end,
			castle = function() return (castle and structs[castle.id] == castle) and castle or nil end,
			phase = function() return phase end, started = function() return started end,
			place0 = place, flush0 = flushMoves, spawnUnit = spawnUnit,
			znear = function(x, z, r) return GRIDNEAR(ZG, x, z, r, nil, true) end,
			bastion = function() return BASTION end,
		})
		NET = mod
	end)
	if not ok then NET = nil; warn("NaranxiaNet: " .. tostring(e)) end
end
startGame()
task.spawn(function() local ok, e = pcall(buildFlow) if not ok then warn("flow: " .. tostring(e)) end end)
if SAVED then local ok, e = pcall(restoreKingdom, SAVED) if not ok then warn("Naranxia restore: " .. tostring(e)) end end
task.spawn(function()
	while true do
		task.wait(180)
		if started then saveKingdom() end
	end
end)
-- co-op: everyone on the server shares the kingdom; say who comes and goes
game:GetService("Players").PlayerAdded:Connect(function(p) task.wait(2) if State:GetAttribute("Started") then msg(p.DisplayName .. " joins the kingdom") end end)
game:GetService("Players").PlayerRemoving:Connect(function(p) if State:GetAttribute("Started") then msg(p.DisplayName .. " leaves the kingdom") end end)
game:BindToClose(function() if started then saveKingdom() end end)
State:SetAttribute("CastlePos", Vector3.new(CX, CY, CZ))
State:SetAttribute("Ready", true)
local acc = 0
local idleSync = 0
-- CHANGEONLY: last written cost values and their attribute names
PLASTV, PNAMES = {}, {}
RunService.Heartbeat:Connect(function()
	for _ = 1, 5 do
		-- taken from the end of the queue (O(1)); each body keeps its life factor and its marks
		local q = table.remove(SPAWNQ)
		if not q then break end
		if phase == "wave" then
			local ok, zu = pcall(spawnUnit, q[1], q[2], q[3], "zombie", q[4] or 1)
			if ok and zu and q[5] then for key, v in pairs(q[5]) do zu[key] = v end end
		end
	end
end)
RunService.Heartbeat:Connect(function(dt)
	if not started then
		idleSync += dt
		if idleSync > 0.5 then idleSync = 0; pcall(tick, 0) end
		return
	end
	if GPAUSED then if #game.Players:GetPlayers() > 1 then GPAUSED = false State:SetAttribute("Paused", false) else acc = 0 return end end
	if GSPEED > 1 and #game.Players:GetPlayers() > 1 then GSPEED = 1 State:SetAttribute("Speed", 1) end
	acc += dt
	if acc < 0.1 then return end
	local step = math.min(acc, 0.25)
	acc = 0
	for _ = 1, GSPEED do
		local t0 = os.clock()
		local ok, e = pcall(tick, step)
		-- TICKMS: the cost of a tick, for the test tools (worst of the last seconds)
		local ms = (os.clock() - t0) * 1000
		TICKW = math.max((TICKW or 0) * 0.98, ms)
		-- CHANGEONLY: the cost attributes are written only when their shown value changes
		local tms = math.floor(TICKW * 10) / 10
		if tms ~= PLASTV[1] then PLASTV[1] = tms workspace:SetAttribute("TickMs", tms) end
		for k, v in pairs(PROF) do
			local r = math.floor(v * 10) / 10
			if PLASTV[k] ~= r then
				PLASTV[k] = r
				local n = PNAMES[k]
				if not n then n = "P_" .. k PNAMES[k] = n end
				workspace:SetAttribute(n, r)
			end
		end
		if not ok then warn("tick: " .. tostring(e)) break end
	end
end)

-- ARMYFOLLOW: the King leads his army (game: Follow keeps the squad on him); banner marks
ARMYFOLLOW = ARMYFOLLOW or false
do
	local acc = 0
	game:GetService("RunService").Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then return end
		acc = 0
		pcall(function()
			local K = theKing()
			local led = 0
			-- the King's followers still alive (they walk to their slots themselves: SQUADS in updateSoldier)
			if K and K.sq then
				for i = #K.sq, 1, -1 do local f = K.sq[i] if not units[f.id] or f.cap ~= K then table.remove(K.sq, i) end end
				led = #K.sq
			end
			ARMYFOLLOW = led > 0
			if (State:GetAttribute("ArmyLed") or 0) ~= led then State:SetAttribute("ArmyLed", led) end
			if KBAN and KBAN.t > os.clock() then
				for _, u in pairs(units) do
					if u.team == "player" and u.hp > 0 and (u.x - KBAN.x) ^ 2 + (u.z - KBAN.z) ^ 2 < 1600 then u.kbu = os.clock() + 0.7 end
				end
			end
		end)
	end)
end

-- ATOMIC: units, buildings, resources and features stream to clients whole, never half a model
do
	local g = workspace:WaitForChild("Game")
	local function atom(m) if m:IsA("Model") then m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic end end
	local function watchF(f) for _, m in ipairs(f:GetChildren()) do atom(m) end f.ChildAdded:Connect(atom) end
	for _, f in ipairs(g:GetChildren()) do watchF(f) end
	g.ChildAdded:Connect(watchF)
end

game:GetService("RunService").Heartbeat:Connect(function() if flushMoves then flushMoves() end if NET then NET.tick(false) end end)

-- GARRISON (game formations.js garrison, simulation.js u.gar): archers (cannons too) stand on a wall (1), a gate (2), a tower (4) or a
-- keep (12) and shoot from its top, farther (their reach x GRNG, x1.2 for archers, x0.85 in the rain); a fallen post drops them, hurt
GCAP = { wall = 1, gate = 2, tower = 4, keep = 12 }
GRNG = { wall = 7.5, gate = 7.5, tower = 11, keep = 13 }
GTOP = { wall = 5, gate = 8, tower = 11, keep = 15 }
-- where the j-th man (0-based) of a garrison stands: a ring on a keep, the four corners of a tower, the two ends of a gate, a wall's middle
function GARSLOT(s, j)
	if s.t == "keep" then local a = j / 12 * 6.283 return s.x + math.cos(a) * 10.4, s.z + math.sin(a) * 10.4 end
	if s.t == "tower" then
		local r = math.min(10, s.half * 0.6)
		return s.x + ((j % 2 == 0) and -r or r), s.z + ((j % 4 < 2) and -r or r)
	end
	if s.t == "gate" then
		local r = (j % 2 == 0) and -4 or 4
		if (s.rot or 0) % 2 == 1 then return s.x, s.z + r end
		return s.x + r, s.z
	end
	return s.x, s.z
end
-- down from the post: out beside the building on free ground
function UNGAR(u)
	local s = u.gar and structs[u.gar]
	if s and s.garr then local i = table.find(s.garr, u) if i then table.remove(s.garr, i) end end
	u.gar = nil
	if s then
		for k = 0, 7 do
			local x, z = s.x + math.cos(k * 0.785) * (s.half + 3), s.z + math.sin(k * 0.785) * (s.half + 3)
			local y = groundY(x, z)
			if y then u.x, u.z, u.y = x, z, y break end
		end
	else u.y = groundY(u.x, u.z) or u.y end
end
function GARRISON(u, s)
	s.garr = s.garr or {}
	for i = #s.garr, 1, -1 do local g = s.garr[i] if not units[g.id] or g.gar ~= s.id then table.remove(s.garr, i) end end
	if #s.garr >= (GCAP[s.t] or 0) then return false end
	if u.cap and u.cap.sq then local i = table.find(u.cap.sq, u) if i then table.remove(u.cap.sq, i) end end
	u.cap, u.goG, u.order, u.target, u.attackOrder, u.hold = nil, nil, nil, nil, nil, nil
	u.gar = s.id
	s.garr[#s.garr + 1] = u
	return true
end
-- one tick of a man on his post or walking to it (called by updateSoldier); true when his tick is done
function GARTICK(u, dt)
	local d = u.d
	if u.goG and not u.gar then
		local s = structs[u.goG]
		if not s or s.built < 1 then u.goG = nil return false end
		if edgeDist(s, u.x, u.z) < 6 then
			if not GARRISON(u, s) then u.goG = nil; u.order = nil end
			return true
		end
		if not u.order then u.order = { s.x, s.z } end
		return false
	end
	local s = structs[u.gar]
	if not s then u.gar = nil; u.y = groundY(u.x, u.z) or u.y; damageUnit(u, 8) return true end
	local x, z = GARSLOT(s, ((s.garr and table.find(s.garr, u)) or 1) - 1)
	u.x, u.z, u.y = x, z, s.y + (GTOP[s.t] or 5) * 4
	if u.cd <= 0 then
		local rg = (u.t == "cannon") and (d.rng + 8) or (d.rng * (GRNG[s.t] or 7.5) * ((u.t == "archer") and 1.2 or 1) * ((State:GetAttribute("Weather") == 1) and 0.85 or 1) + 2)
		local b = GRIDNEAR(ZG, u.x, u.z, rg)
		if b then
			u.cd = d.cdt * (u.atkSpd or 1)
			u.face = math.atan2(-(b.x - u.x), -(b.z - u.z))
			UATK(u)
			arrow(Vector3.new(u.x, u.y + 3, u.z), Vector3.new(b.x, b.y + 2, b.z))
			strike(u, b)
		else u.cd = 0.3 end
	end
	return true
end
-- ICONS: the game's HUD icons (ui/icons.js drawn at 32x32, RLE) as one StringValue each under Naranxia.Icons
task.spawn(function()
	local HS = game:GetService("HttpService")
	local ok, body = pcall(function() return HS:GetAsync("https://raw.githubusercontent.com/Naraige/naranxia/4884bbfd251e93fa7255271bc291ba9ecabb1f3e/roblox/data/icons_rle.json") end)
	if not ok then warn("icons: " .. tostring(body)) return end
	local T = HS:JSONDecode(body)
	local f = Instance.new("Folder"); f.Name = "Icons"
	for k, v in pairs(T) do local s = Instance.new("StringValue"); s.Name = k; s.Value = v; s.Parent = f end
	f.Parent = game.ReplicatedStorage:WaitForChild("Naranxia")
end)
-- BASTION (hero mode, patches hd-revamp1): the session, the lobby, the heroes and the steward live in the ModuleScript NaranxiaBastion.
-- This block hands it the simulation's tables and calls. Globals and closures only: the main chunk is at its limit of 200 locals.
if HEROMODE then
	-- the State attributes the clients read while the simulation is stopped (the tick writes them only while it runs)
	function BSYNC()
		State:SetAttribute("Phase", phase); State:SetAttribute("Wave", wave); State:SetAttribute("Timer", math.max(0, math.floor(timer)))
		State:SetAttribute("Kills", kills); State:SetAttribute("Zombies", 0)
	end
	BAPI = {
		State = State, CFG = CFG, U = U, B = B,
		units = function() return units end, structs = function() return structs end, res = function() return res end,
		castle = function() return (castle and structs[castle.id] == castle) and castle or nil end,
		king = function() return KINGNOW end,
		phase = function() return phase end, wave = function() return wave end, timer = function() return timer end,
		setTimer = function(t) timer = t end,
		setStarted = function(v) started = v; State:SetAttribute("Started", v) end,
		sync = BSYNC,
		spawnUnit = spawnUnit, damageUnit = damageUnit, groundY = groundY, canPlace = canPlace, place = place,
		afford = afford, pay = pay, pop = pop, popMax = popMax, hitDmg = hitDmg, arrow = arrow, banner = banner, msg = msg,
		tell = function(plr, t) Fx:FireClient(plr, "msg", t) end,
		-- hd-revamp2 (classes, abilities, profile): what NaranxiaHeroKit and NaranxiaProfile need of the simulation
		fx = function(plr, ...) Fx:FireClient(plr, ...) end,
		fxAll = function(...) Fx:FireAllClients(...) end,
		sfx = sfx, buffMul = buffMul,
		-- the kingdom's men inside a square (the tick's grid; the list is shared with zbox: copy it before the next call)
		pbox = function(x, z, h) return GRIDBOX(PG, x, z, h) end,
		znear = function(x, z, r) return GRIDNEAR(ZG, x, z, r, nil, true) end,
		npcKing = function() for _, u in pairs(units) do if u.t == "king" and u.team == "player" and not u.owner then return u end end end,
		setLights = function(t) HLIT = t end,
		-- HEROES3: what the steward's AI (NaranxiaSteward) and the class dragon (NaranxiaHeroKit) need
		men = function() return PLIST end,
		folder = function() return FU end,
		lit = function(x, z) return litAt(x, z) end,
		litK = function(x, z) return LITK(x, z) end,
		night = function() return nightLv end,
		feats = function() return camps, ruins end,
		kingSkill = function(k) return pcall(useSkill, nil, k) end,
		kingBanner = function() return pcall(armyOrder, "banner") end,
		kingTalent = function(b) return pcall(kingTalent, b) end,
		-- the next research the kingdom can pay, in a fixed order (the players' old "research" op: one at a time, an academy, the
		-- prerequisite, the exclusive pairs: steel, fire arrows and tools are the steward's choices)
		research = function()
			local RE = CFG.RESEARCH
			if researching or not RE then return false end
			local has = false
			for _, s in pairs(structs) do if s.t == "academy" and s.built >= 1 then has = true break end end
			if not has then return false end
			for _, k in ipairs({ "iron", "fletch", "plate", "drill", "steel", "tools", "logi", "bastion", "fire", "era" }) do
				local r = RE[k]
				if r and not done[k] and (not r.pre or done[r.pre] or (k == "era" and done.mail)) and afford(r.cost) then
					local shut = false
					for _, p in ipairs((CFG.RULES and CFG.RULES.RXOR) or {}) do
						local o = (p[1] == k and p[2]) or (p[2] == k and p[1]) or nil
						if o and done[o] then shut = true end
					end
					if not shut then
						pay(r.cost)
						researching, researchT = k, 0
						msg("The scholars begin: " .. r.name)
						return true
					end
				end
			end
			return false
		end,
		-- the first tower without an upgrade takes one (reach, faster volleys, fire arrows in turn: the old "tup" op, 80 gold and 60 wood)
		towerUp = function()
			for _, st in pairs(structs) do
				if st.t == "tower" and st.built >= 1 and not st.up then
					if not afford({ g = 80, w = 60 }) then return false end
					pay({ g = 80, w = 60 })
					STWUP = (STWUP or 0) % 3 + 1
					st.up = STWUP
					st.m:SetAttribute("Up", st.up)
					return true
				end
			end
			return false
		end,
		-- a catapult on a wall piece, four at most (the old "tup" 4: 60 wood and 40 stone)
		wallCat = function()
			local n, pick = 0, nil
			for _, st in pairs(structs) do
				if st.t == "wall" and st.built >= 1 and not st.tmp then
					if st.cat then n += 1 elseif not pick then pick = st end
				end
			end
			if n >= 4 or not pick or not afford({ w = 60, s = 40 }) then return false end
			pay({ w = 60, s = 40 })
			pick.cat = true
			pick.m:SetAttribute("Cat", true)
			return true
		end,
		-- a trap (spikes, tar, net) laid by the steward, ten at most on the map
		trap = function(k, x, z)
			if not TRAPDEF[k] or #traps >= 10 or not afford(TRAPDEF[k].cost) then return false end
			local n = #traps
			pcall(placeTrap, nil, k, x, z)
			return #traps > n
		end,
		-- one free peasant goes to mend the first damaged building nobody mends (the old repair order; he pays as he mends)
		repair = function()
			local busy = {}
			for _, u in pairs(units) do if u.job == "r" and u.rb then busy[u.rb] = true end end
			for _, s in pairs(structs) do
				if s.built >= 1 and not s.tmp and s.hp < s.max * 0.85 and not busy[s.id] then
					local best, bd = nil, 1e18
					for _, u in pairs(units) do
						if u.t == "peasant" and u.team == "player" and (u.carry or 0) == 0 and not u.order and u.job ~= "f" and u.job ~= "r" then
							local d2 = (u.x - s.x) ^ 2 + (u.z - s.z) ^ 2
							if d2 < bd then best, bd = u, d2 end
						end
					end
					if best then best.pjob = best.job; best.job, best.rb, best.rk, best.node, best.work = "r", s.id, true, nil, 0 end
					return best ~= nil
				end
			end
			return false
		end,
		-- the rider's dragon as a body for the lobby, his skills, and his old progress applied with the class level (d.lv)
		dragonBody = function() local m = dragonModel(Color3.fromRGB(176, 40, 36)) WELDM(m) return m end,
		-- hd-perf3: the helpers of NaranxiaNet for the modules (life, blow, walking flag, rings near a spot)
		hp = UHP, atk = UATK, walk = UWALK, ring = RING,
		dragonSkill = dragonSkill,
		dragonApply = function(d)
			local p = drProg(d.plr)
			p.lv = d.lv
			drSync(d.plr)
			drApply(d)
		end,
		-- a wall piece that stands for a while (the King's Rampart, one piece): refused on a building or off the land
		tempWall = function(x, z, rot, life, hp)
			x, z = math.floor(x / 4 + 0.5) * 4, math.floor(z / 4 + 0.5) * 4
			local y = groundY(x, z)
			if not y or not B.wall then return false end
			for _, s in pairs(structs) do if math.abs(s.x - x) < s.half + 2 and math.abs(s.z - z) < s.half + 2 then return false end end
			local ok, st = pcall(addStruct, "wall", x, z, y, true, rot)
			if not (ok and st) then return false end
			st.tmp = true
			if hp and hp > 0 then st.max = math.floor(hp); st.hp = st.max; st.m:SetAttribute("MaxHP", st.max); st.m:SetAttribute("HP", st.hp) end
			tempWalls[#tempWalls + 1] = { s = st, t = os.clock() + life }
			return true
		end,
		-- the Dragon class: the rider's dragon without the old role's own progress, one for each such hero
		dragonNew = function(plr)
			if not castle or structs[castle.id] ~= castle then return nil end
			for _, d in ipairs(dragons) do if d.plr == plr then return d end end
			local d = newDragon(plr, true)
			plr:SetAttribute("Dragon", true)
			return d
		end,
		dragonDrop = function(plr)
			for i = #dragons, 1, -1 do
				local d = dragons[i]
				if d.plr == plr then d.m:Destroy(); table.remove(dragons, i) end
			end
			if plr.Parent then plr:SetAttribute("Dragon", false) end
		end,
		-- the live dead inside a square (this tick's grid; the list is reused by the next call)
		zbox = function(x, z, h) return GRIDBOX(ZG, x, z, h) end,
		-- the player's stream follows his hero (lobby or map), not a camera spot sent by his client
		focus = function(plr, x, y, z) focusPart(plr).Position = Vector3.new(x, y, z) end,
		site = function() return CX, CZ end,
		regen = regenWorld,
		-- the same world again, kingdom new (when no site or no island could be made)
		restart = function()
			startGame()
			State:SetAttribute("Founded", true)
			State:SetAttribute("CastlePos", Vector3.new(CX, CY, CZ))
			BSYNC()
		end,
		-- the kingdom founded at a spot: the rules and the steps of the players' old "found" op (land under the castle, 12 studs of slope)
		found = function(x, z)
			x, z = math.floor(x / 4 + 0.5) * 4, math.floor(z / 4 + 0.5) * 4
			local y = groundY(x, z)
			if not y then return false end
			local S2 = B.castle.size * 4
			local lo, hi = y, y
			for i = -2, 2 do for j = -2, 2 do
				local yy = groundY(x + i * S2 / 4.4, z + j * S2 / 4.4)
				if not yy then return false end
				lo, hi = math.min(lo, yy), math.max(hi, yy)
			end end
			if hi - lo > 12 then return false end
			State:SetAttribute("Founded", true)
			for _, nd in pairs(nodes) do if nd.m then nd.m:Destroy() end end
			for k in pairs(nodes) do nodes[k] = nil end
			FN:ClearAllChildren()
			CX, CZ, CY = x, z, lo
			startGame()
			State:SetAttribute("CastlePos", Vector3.new(CX, CY, CZ))
			task.spawn(function() pcall(buildFlow) end)
			BSYNC()
			return true
		end,
		-- one building of the steward's plan: the players' old "build" op without a player (paid, laid as a site, a foundation on a slope)
		build = function(t, x, z, rot)
			if not B[t] or not afford(B[t].cost) then return nil end
			local ok, y, lo = canPlace(t, x, z)
			if not ok then return nil end
			pay(B[t].cost)
			local st = addStruct(t, x, z, y, false, rot or 0)
			if st and lo and y - lo > 0.5 then
				local S2 = B[t].size * 4
				local f = Instance.new("Part")
				f.Anchored = true; f.CanCollide = true; f.Name = "Foundation"
				f.Size = Vector3.new(S2, y - lo + 3, S2); f.CFrame = CFrame.new(x, (y + lo) / 2 - 1.5, z)
				f.Color = Color3.fromRGB(122, 112, 98); f.Material = Enum.Material.SmoothPlastic
				f.TopSurface = Enum.SurfaceType.Smooth; f.BottomSurface = Enum.SurfaceType.Smooth
				f.Parent = st.m
			end
			return st
		end,
		spdMul = function(u) return spdMul(u) end, -- HMOVE: how fast a hero may walk where he stands
		-- one free archer of the kingdom walks to a wall, gate, tower or keep that has room (what a right click on it ordered)
		garrison = function()
			local a
			local going = {}
			for _, u in pairs(units) do
				if u.goG and not u.gar then going[u.goG] = (going[u.goG] or 0) + 1
				elseif not a and u.t == "archer" and u.team == "player" and not u.owner and not u.gar and not u.cap and not u.order and not u.target and not u.rgj then a = u end
			end
			if not a then return end
			for _, s in pairs(structs) do
				local room = ((s.built >= 1 and GCAP[s.t]) or 0) - (going[s.id] or 0)
				if room > 0 then
					for _, g in ipairs(s.garr or {}) do if units[g.id] and g.gar == s.id then room -= 1 end end
					if room > 0 then
						a.hold, a.attackOrder, a.node = nil, nil, nil
						a.goG, a.order = s.id, { s.x, s.z }
						return
					end
				end
			end
		end,
	}
	-- no quest log in the heroes' game
	QOFF = true
	State:SetAttribute("QuestsOn", false)
	BASTION = require(SSS:WaitForChild("NaranxiaBastion"))
	-- the profile's ops NaranxiaBastion takes besides the hero's own (CMDH)
	HOPS = { class = true, node = true, respec = true, equip = true, buy = true, passclaim = true, hxp = true }
	BASTION.init(BAPI)
	-- the kit's three hooks: damageUnit, hitDmg, kill
	HDMG, HHIT, HDEAD = BASTION.take, BASTION.hit, BASTION.zdead
end
