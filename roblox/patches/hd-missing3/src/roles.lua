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
