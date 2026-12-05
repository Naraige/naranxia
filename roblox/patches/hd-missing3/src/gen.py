import json, os
SP = os.path.dirname(os.path.abspath(__file__))
OUT = "/tmp/claude-0/rpwt/roblox/patches/hd-missing3"
rd = lambda f: open(os.path.join(SP, f)).read()
P = []

# 001 server: fortification navigation
fnav = rd("fnav.lua")
P.append(("001-NaranxiaServer-fortnav.json", {
 "script": "NaranxiaServer",
 "why": "Own units walked through walls and towers (only the dead were blocked). Game rule (world/traversal.js solid, gateSolid off for our units; world/pathfinding.js): walls, towers and gate posts are solid for our units, a gate's opening lets them through, the dead must break the gate. Port: a grid of 4-stud cells of fortifications (rebuilt only when a building is added or one is found gone), a straight-line check every 0.6 s, and an A* path of cells (window 24 cells, 4000 cells max, 3000 cells per tick shared) when the way is cut; units steer to the next corner. Zombies are untouched (no cost at wave 21). The driven King is blocked but does not path.",
 "test": "Build a ring of walls with one gate round a spot, put knights inside, right-click outside: they walk out through the gate, never through a wall. Order archers onto a wall: they stop at its foot and garrison. Remove the gate: a move order out ends at the wall. Wave 21 TickMs unchanged (zombies do not use it).",
 "edits": [
  {"old": "local function moveToward(u, tx, tz, dt, stop)\n", "new": fnav + "local function moveToward(u, tx, tz, dt, stop)\n"},
  {"old": "\tlocal ux, uz = dx / dist, dz / dist\n",
   "new": "\tlocal ux, uz = dx / dist, dz / dist\n\t-- FORTNAV: our units steer to the next corner of their way round the fortifications (the driven King only bumps into them)\n\tlocal pl = u.team == \"player\"\n\tif pl and not u.nnav then\n\t\tlocal wx, wz, al = FNAV.step(u, tx, tz)\n\t\tif al then return true end\n\t\tif wx then local ex, ez = wx - u.x, wz - u.z local el = math.sqrt(ex * ex + ez * ez) if el > 0.01 then ux, uz = ex / el, ez / el end end\n\tend\n"},
  {"old": "and not (veilBars and veilBars(u, nx, nz, tx, tz)) then",
   "new": "and not (veilBars and veilBars(u, nx, nz, tx, tz)) and not (pl and FNAV.n > 0 and FNAV.hit(nx, nz) and not FNAV.hit(u.x, u.z)) then"},
  {"old": "moveToward(u, u.x + v.x * 10, u.z + v.z * 10, dt, 0.1)",
   "new": "u.nnav = true moveToward(u, u.x + v.x * 10, u.z + v.z * 10, dt, 0.1) u.nnav = nil"},
 ]}))

# 002 server: parry
P.append(("002-NaranxiaServer-parry.json", {
 "script": "NaranxiaServer",
 "why": "The King's Parry (game king-skills.js KSK.parry cd 1.2, kingSkill0: pryT = time + 0.5; combat.js: a blow on a parrying unit does 15 %, and a parried dead one reels: its cooldown +0.8 s, a sword sound) was missing.",
 "test": "In the King view, let zombies hit the King and quick-right-click (under 0.22 s, no drag): for half a second their blows take only 15 % and they pause; the sword sound plays. Spamming is held to one parry per 1.2 s.",
 "edits": [
  {"old": "rmp = { cd = 75, name = \"Rampart\" } }", "new": "rmp = { cd = 75, name = \"Rampart\" }, parry = { cd = 1.2, name = \"Parry\" } }"},
  {"old": "\tlocal c = os.clock()\n\tlocal near = {}\n",
   "new": "\tlocal c = os.clock()\n\t-- PARRY (game kingSkill0): the King raises his guard for half a second; nothing else (no ring, no horn)\n\tif k == \"parry\" then K.pryT = c + 0.5; State:SetAttribute(\"KCD_parry\", now + sk.cd) return end\n\tlocal near = {}\n"},
  {"old": "if e.cb and e.cb > 0 then m *= 0.8 end", "new": "if e.cb and e.cb > 0 then m *= 0.8 end\n\t\tif e.pryT and e.pryT > os.clock() then m *= 0.15 end -- a parried blow (game combat.js pryT)"},
  {"old": "\t\t\t\tdamageUnit(tg, dm) end", "new": "\t\t\t\tif tg.pryT and tg.pryT > os.clock() then u.cd += 0.8; sfx(\"sword\", Vector3.new(tg.x, tg.y, tg.z)) end -- parried: the dead one reels\n\t\t\t\tdamageUnit(tg, dm) end"},
 ]}))

# 003 server: guild roles + quest + one per kingdom
roles = rd("roles.lua")
P.append(("003-NaranxiaServer-guild-roles.json", {
 "script": "NaranxiaServer",
 "why": "The builders' guild did nothing and the quest Master builders was skipped. Game ai/worker-roles.js: Add / Remove a builder or a repairer (0-30 each, needs a finished guild, 'N builders wanted'), the wanted numbers kept filled each second from the free peasants nearest the guild; role peasants only build (defences first) or repair (paying, REPTICK) and wait by the guild otherwise. Quest progress is the game's two(guild, roles). Also game construction.js UNIQB: one guild, academy, tavern and statue per kingdom. Roles are saved and reset with a new game.",
 "test": "Build a guild, select it, click Add a builder twice: 'N builders wanted', two peasants walk to the guild; lay a house: they build it, then go back to the guild. The quest Master builders shows 1/2 after the guild, completes on the first click. Add a repairer: he mends a damaged wall. Try to lay a second guild: 'Only one Guild per kingdom'.",
 "edits": [
  {"old": "\t-- BUILDER (game ai/workers.js job \"r\")", "new": "\t-- ROLES: a builder or repairer of the guild does only that work (ROLEWORK)\n\tif u.role and ROLEWORK then ROLEWORK(u, dt) return end\n\t-- BUILDER (game ai/workers.js job \"r\")"},
  {"old": "{ \"Master builders\", \"Build a builders guild and ask for a builder there\", function() return 0, 2 end, { w = 40 }, 5, function() return true end },",
   "new": "{ \"Master builders\", \"Build a builders guild and ask for a builder there\", function() return two(countStruct(\"guild\"), ROLES and (ROLES.b + ROLES.r + ROLES.t) or 0), 2 end, { w = 40 }, 5 },"},
  {"old": "if a == \"dragon\" then dragonRole(plr) end", "new": "if a == \"dragon\" then dragonRole(plr) elseif ROLESET then ROLESET(plr, a) end"},
  {"old": "if keepTick then local t0 = os.clock() pcall(keepTick) PROFT(\"keepTick\", t0) end", "new": "if keepTick then local t0 = os.clock() pcall(keepTick) PROFT(\"keepTick\", t0) end\n\t\tif ROLETICK then pcall(ROLETICK, 0.25) end"},
  {"old": "-- REPAIR (game worker-roles.js repTick)", "new": roles + "-- REPAIR (game worker-roles.js repTick)"},
  {"old": "done = {}, qi = QI, kxp = kxp,", "new": "done = {}, qi = QI, ro = ROLES and { ROLES.b, ROLES.r, ROLES.t } or nil, kxp = kxp,"},
  {"old": "\tQI = D.qi or 1\n", "new": "\tQI = D.qi or 1\n\tif ROLES and type(D.ro) == \"table\" then ROLES.b, ROLES.r, ROLES.t = tonumber(D.ro[1]) or 0, tonumber(D.ro[2]) or 0, tonumber(D.ro[3]) or 0 end\n"},
  {"old": "\tQDONE, QGATH, QTR, QSK = {}, { g = 0, w = 0, s = 0, f = 0 }, 0, false\n", "new": "\tQDONE, QGATH, QTR, QSK = {}, { g = 0, w = 0, s = 0, f = 0 }, 0, false\n\tif ROLES then ROLES.b, ROLES.r, ROLES.t = 0, 0, 0 end\n"},
  {"old": "\t\tif not afford(B[t].cost) then Fx:FireClient(plr, \"msg\", \"Not enough resources\"); return end\n",
   "new": "\t\t-- one guild, academy, tavern and statue per kingdom (game construction.js UNIQB)\n\t\tlocal un = ({ guild = \"Guild\", academy = \"Academy\", tavern = \"Tavern\", statue = \"Statue of the King\" })[t]\n\t\tif un then for _, s in pairs(structs) do if s.t == t then Fx:FireClient(plr, \"msg\", \"Only one \" .. un .. \" per kingdom\") return end end end\n\t\tif not afford(B[t].cost) then Fx:FireClient(plr, \"msg\", \"Not enough resources\"); return end\n"},
 ]}))

# 004 King client: quick right click parries
P.append(("004-NaranxiaKing-parry.json", {
 "script": "NaranxiaKing",
 "why": "Game input/king-view.js: in the King view a quick right click (under 220 ms, moved under 8 px; the right drag still turns the view) is kingSkill('parry').",
 "test": "King view: a short right click sends the parry (server 002); a right drag still turns the camera and does not parry.",
 "edits": [
  {"old": "UIS.InputChanged:Connect(function(io, gpe)\n",
   "new": "-- PARRY: a quick right click (under 0.22 s, the pointer moved under 8 px) raises the King's guard (game king-view.js kingViewMouse)\nUIS.InputBegan:Connect(function(io, gpe)\n\tif io.UserInputType == Enum.UserInputType.MouseButton2 and not gpe and active() then KPRYT, KPRYP = os.clock(), UIS:GetMouseLocation() end\nend)\nUIS.InputEnded:Connect(function(io)\n\tif io.UserInputType ~= Enum.UserInputType.MouseButton2 or not KPRYT then return end\n\tlocal t, p = KPRYT, KPRYP\n\tKPRYT = nil\n\tlocal m = UIS:GetMouseLocation()\n\tif active() and os.clock() - t < 0.22 and math.abs(m.X - p.X) + math.abs(m.Y - p.Y) < 8 then Cmd:FireServer(\"skill\", \"parry\") end\nend)\nUIS.InputChanged:Connect(function(io, gpe)\n"},
 ]}))

# 005 client: build tips + locks, guild panel, academy list
cb = rd("client_block.lua")
acad_old = """			if t == "academy" then
				local doneS = "," .. (State:GetAttribute("Done") or "") .. ","
				for _, rk in ipairs(CFG.RESEARCH_ORDER) do
					local r = CFG.RESEARCH[rk]
					if not doneS:find("," .. rk .. ",", 1, true) and (not r.pre or doneS:find("," .. r.pre .. ",", 1, true)) then
						local b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "  " .. CFG.costText(r.cost), 11, Color3.fromRGB(50, 70, 110))
						b.MouseButton1Click:Connect(function() Cmd:FireServer("research", rk) end)
						b.MouseEnter:Connect(function() showToast(r.name .. ": " .. r.desc) end)
					end
				end
"""
acad_new = """			if t == "academy" then
				-- ACADEMYLIST: every research as in the game's academy menu: done (green), in progress, locked with a padlock and what it
				-- needs (its prerequisite, or the exclusive choice already made: RXOR), or open with its cost
				local doneS = "," .. (State:GetAttribute("Done") or "") .. ","
				local cur = State:GetAttribute("Researching") or ""
				local function has(k) return doneS:find("," .. k .. ",", 1, true) ~= nil end
				local function nm(k) return (CFG.RESEARCH[k] and CFG.RESEARCH[k].name) or k end
				for _, rk in ipairs(CFG.RESEARCH_ORDER) do
					local r = CFG.RESEARCH[rk]
					local closed
					for _, p in ipairs((CFG.RULES and CFG.RULES.RXOR) or {}) do local o = (p[1] == rk and p[2]) or (p[2] == rk and p[1]) or nil if o and has(o) then closed = o end end
					local pre = r.pre and not has(r.pre) and not (rk == "era" and has("mail")) and r.pre
					local why = (not has(rk)) and ((closed and ("Closed: you chose " .. nm(closed))) or (pre and ("Needs " .. nm(pre)))) or nil
					local b
					if has(rk) then
						b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "\\nDone", 11, Color3.fromRGB(40, 84, 52))
						b.AutoButtonColor = false; b.TextColor3 = Color3.fromRGB(106, 255, 122)
					elseif cur == rk then
						b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "\\nIn progress", 11, Color3.fromRGB(84, 76, 36))
						b.AutoButtonColor = false; b.TextColor3 = Color3.fromRGB(255, 224, 102)
					elseif why then
						b = button(pBtns, UDim2.new(), UDim2.new(), "     " .. r.name .. "\\n     " .. why, 10, Color3.fromRGB(58, 58, 66))
						b.AutoButtonColor = false; b.TextColor3 = Color3.fromRGB(184, 184, 184)
						if PADLOCK then PADLOCK(b, UDim2.new(0, 4, 0.5, -8), 16) end
						b.MouseButton1Click:Connect(function() showToast(r.name .. ": " .. why) end)
					else
						b = button(pBtns, UDim2.new(), UDim2.new(), r.name .. "  " .. CFG.costText(r.cost), 11, Color3.fromRGB(50, 70, 110))
						b.MouseButton1Click:Connect(function() Cmd:FireServer("research", rk) end)
					end
					b.MouseEnter:Connect(function() showToast(r.name .. ": " .. (r.desc or "") .. (why and ("  -  " .. why) or "")) end)
				end
			elseif t == "guild" then
				-- GUILDROLES: the game's guild menu (build-menu.js): Builders and Repairers, - and +, "has / wanted" under each (worker-roles.js)
				local R = (State:GetAttribute("Roles") or "0,0,0,0"):split(",")
				for i, x in ipairs({ { "b", "builder", "A peasant who only builds new buildings and demolishes; he waits at the guild" }, { "r", "repairer", "Repairs damaged buildings by himself (uses resources); stays out at night for the walls" } }) do
					local cnt = (R[i * 2] or "0") .. " / " .. (R[i * 2 - 1] or "0")
					for _, sg in ipairs({ "-", "+" }) do
						local b = button(pBtns, UDim2.new(), UDim2.new(), ((sg == "+") and "Add a " or "Remove a ") .. x[2] .. "\\n" .. cnt, 11, (sg == "+") and Color3.fromRGB(70, 90, 50) or Color3.fromRGB(90, 60, 50))
						b.MouseButton1Click:Connect(function() Cmd:FireServer("role", "r" .. x[1] .. sg) end)
						b.MouseEnter:Connect(function() showToast((sg == "+") and x[3] or "He goes back to gathering") end)
					end
				end
"""
P.append(("005-NaranxiaClient-buildmenu-guild-academy.json", {
 "script": "NaranxiaClient",
 "why": "Game ui/build-menu.js: hover tooltips (TIPS, extracted from the game) on the build and category cards; cards that cannot be laid are dimmed, one-per-kingdom buildings already standing are locked with the game's padlock and their reason (a click says why). The guild's menu (Builders / Repairers, - and +, has / wanted) is added. The academy shows every research: done, in progress, locked with a padlock and what it needs (prerequisite or the exclusive choice made), or open.",
 "test": "Build tab: hover a card: a tooltip with the game's lines above the pointer (Guild: 'Builders' guild ... Built: 0 / 1'). Too poor: card dimmed. After building a guild: its card dimmed with a padlock and 'One per kingdom'; clicking it shows 'Only one Guild per kingdom'. Select the guild: four buttons with 0 / 0, Add a builder raises it. Select the academy: Steel weapons is grey with a padlock 'Needs Iron weapons'; after Iron weapons it opens; done ones show Done.",
 "edits": [
  {"old": "\tb.MouseButton1Click:Connect(BUILDGO[t])\nend\n", "new": "\tb.MouseButton1Click:Connect(BUILDGO[t])\n\tb:SetAttribute(\"Tip\", t) -- BUILDTIPS key\nend\n"},
  {"old": "\tTRAPB[tr[1]] = b\nend\n", "new": "\tTRAPB[tr[1]] = b\n\tb:SetAttribute(\"Tip\", ({ spikes = \"spike\", tar = \"tar\", net = \"net\" })[tr[1]] or \"\")\nend\n"},
  {"old": "\t\tcatBtns[#catBtns + 1] = { b = b, n = n }\n", "new": "\t\tcatBtns[#catBtns + 1] = { b = b, n = n }\n\t\tb:SetAttribute(\"Tip\", \"cat:\" .. C[1])\n"},
  {"old": "-- tabs of the bottom panel, as in the game: Train, Build, Command\n", "new": cb + "-- tabs of the bottom panel, as in the game: Train, Build, Command\n"},
  {"old": "(State:GetAttribute(\"Done\") or \"\") .. (State:GetAttribute(\"Researching\") or \"\")\n", "new": "(State:GetAttribute(\"Done\") or \"\") .. (State:GetAttribute(\"Researching\") or \"\") .. ((t == \"guild\") and tostring(State:GetAttribute(\"Roles\")) or \"\")\n"},
  {"old": acad_old, "new": acad_new},
 ]}))

for fn, d in P:
    json.dump(d, open(os.path.join(OUT, fn), "w"), indent=1, ensure_ascii=False)
print("written", len(P))
