-- NaranxiaSteward against a fake simulation: the army's posts in every phase, the King's skills, the villagers' shelter, works, goals, loot.
local S = require({ __mod = "NaranxiaSteward" })
local units, nid = {}, 0
local men = {}
local phase, night, wave = "rest", 0, 3
local castle = { x = 0, z = 0, y = 0, half = 14, hp = 100, max = 100 }
local function spawn(t, x, z, team, ranged)
	nid = nid + 1
	local u = { id = nid, t = t, d = { ranged = ranged, rng = 2, r = 1 }, team = team, x = x, z = z, y = 0, hp = 100, max = 100, m = Instance.new("Model"), face = 0, carry = 0 }
	units[nid] = u
	if team == "player" then men[#men + 1] = u end
	return u
end
local used, placed, told, coins, gar = {}, 0, 0, 0, 0
local attrs = {}
local State = { GetAttribute = function(_, k) return attrs[k] end, SetAttribute = function(_, k, v) attrs[k] = v end }
local camps, ruins = { { x = 200, z = 0, n = 8 } }, { { x = 100, z = 50 }, { x = 50, z = 50, done = true } }
local A = {
	State = State, castle = function() return castle end, men = function() return men end, units = function() return units end,
	phase = function() return phase end, night = function() return night end, wave = function() return wave end,
	groundY = function(x, z) return 0 end, litK = function(x, z) return x * x + z * z < 60 * 60 end,
	znear = function(x, z, r) local b, bd for _, u in pairs(units) do if u.team == "zombie" then local d = (u.x - x) ^ 2 + (u.z - z) ^ 2 if d < r * r and (not bd or d < bd) then b, bd = u, d end end end return b end,
	pbox = function(x, z, h) local o = {} for _, u in pairs(units) do if u.team == "player" and math.abs(u.x - x) < h and math.abs(u.z - z) < h then o[#o + 1] = u end end return o end,
	garrison = function() gar = gar + 1 end,
	npcKing = function() for _, u in pairs(units) do if u.t == "king" then return u end end end,
	kingSkill = function(k) used[k] = (used[k] or 0) + 1; attrs["KCD_" .. k] = workspace:GetServerTimeNow() + 30 end,
	kingBanner = function() used.banner = (used.banner or 0) + 1; attrs.KBC = workspace:GetServerTimeNow() + 75 end,
	kingTalent = function(b) used.talent = b; attrs.KPts = 0 end,
	folder = function() return "FU" end, place = function(u) placed = placed + 1 end, msg = function() end, tell = function() told = told + 1 end,
	repair = function() used.repair = true end, research = function() used.research = true return false end,
	towerUp = function() used.tup = true return true end, wallCat = function() used.cat = true return false end,
	trap = function(k, x, z) used.trap = { k, x, z } return true end,
	res = function() return { g = 500, w = 500 } end, feats = function() return camps, ruins end,
}
local HL = {}
local B = { session = "run", count = 1, plan = { wi = 9, cx = 0, cz = 0, walls = { { 1, "gate", 0, 72, 0 }, { 1, "gate", 72, 0, 1 }, { 1, "gate", 0, -72, 0 }, { 1, "gate", -72, 0, 1 }, { 2, "wall", 4, 72, 0 } } } }
local KIT = { reward = function(h, xp, c) coins = coins + c end }
S.init(A, B, KIT, {}, HL)
local king = spawn("king", 0, 21, "player")
local sol = {}
for i = 1, 10 do sol[i] = spawn("knight", i, 30, "player") end
for i = 1, 4 do sol[10 + i] = spawn("archer", i, 34, "player", true) end
local guard = spawn("guard", 3, 20, "player"); guard.rgj = 0
local peas = {}
for i = 1, 5 do peas[i] = spawn("peasant", 100 + i * 20, 80, "player"); peas[i].job = "w" end
local hero = spawn("knight", 150, 150, "player"); hero.owner = 1
local plr = newPlayer(1, "H")
local h = { plr = plr, inGame = true, u = hero, g = {} }
HL[1] = h
local n = 0
local function step(k) for _ = 1, k do n = n + 1; CLOCK = CLOCK + 0.5; S.tick(n) end end
-- rest: a patrol of the gates, archers sent to the walls, a goal (the chest not opened), a talent taken
attrs.KPts = 1
step(8)
assert(sol[1].order and not sol[1].stn and gar >= 2, "patrol")
assert(guard.order == nil and hero.order == nil and king.stn == "def" and king.gz == 21, "the guard, the hero and the King are left alone")
assert(attrs.Goal and attrs.Goal.X == 100 and string.find(attrs.GoalText, "chest"), "goal")
assert(used.talent == 0 and used.repair)
-- idle villagers change trade after 8 s
step(20)
assert(peas[1].job == "s", "idle peasant changes trade: " .. tostring(peas[1].job))
-- a wave, nothing in sight: a line before the door, the escort of the hero is nobody (he is far); move him near
phase, night = "wave", 0.2
for _, u in ipairs(sol) do u.order = nil end
step(4)
assert(sol[1].stn == "def" and sol[1].gz == 14 + 30 and sol[11].gz == 14 + 30 - 12, "ready line " .. tostring(sol[1].gz))
assert(attrs.Goal == nil)
hero.x, hero.z = 10, 60
step(4)
local esc = 0
for i = 1, 10 do if not sol[i].stn then esc = esc + 1 end end
assert(esc == 3, "three soldiers escort the hero: " .. esc)
-- the dead come from the east: the line stands between the castle and them, inside the kingdom's light at deep night
night = 1
local zs = {}
for i = 1, 6 do zs[i] = spawn("zombie", 200, i, "zombie") end
B.near, B.nearD = zs[1], 200 * 200
step(4)
assert(sol[1].stn == "def" and sol[1].gx > 40 and sol[1].gx < 60 and math.abs(sol[1].gz) < 20, "line in the light: " .. sol[1].gx)
assert(sol[11].gx < sol[1].gx, "archers behind")
assert(plr.attrs.Dark == true and h.dark == true, "outside the kingdom's light (60 studs here)")
hero.x, hero.z = 10, 40; step(1); assert(plr.attrs.Dark == false and h.dark == false)
hero.x, hero.z = 300, 300; step(1); assert(plr.attrs.Dark == true)
-- the villagers go to the door and in; they are out of the units
for i = 1, 5 do assert(peas[i].order and peas[i].order[2] == 19, i .. " " .. tostring(peas[i].order and peas[i].order[2]) .. " " .. tostring(units[peas[i].id])) end
peas[1].x, peas[1].z = 0, 19
step(8)
assert(not units[peas[1].id] and S.sheltered() == 1 and peas[1].m.Parent == nil)
-- the dead at the King: cry, then charge / iron as he is hurt, heal for the wounded
for i = 1, 6 do zs[i].x, zs[i].z = 4, 26 + i end
B.near, B.nearD = zs[1], 30 * 30
king.hp = 60
for i = 1, 4 do sol[i].x, sol[i].z, sol[i].hp = i, 22, 30 end
step(12)
assert(used.heal and used.cry and used.iron and used.charge, "king skills")
assert(sol[5].target and not sol[5].stn, "melee charge what is near")
-- works
assert(S.works(B.plan, 6) == true and used.tup)
assert(S.works(B.plan, 6) == false and used.cat)
assert(S.works(B.plan, 6) == false and not used.trap, "no trap while the wave is on")
assert(S.works(B.plan, 6) == false and used.research)
phase = "rest"
S.works(B.plan, 6); S.works(B.plan, 6)
assert(S.works(B.plan, 6) == true and used.trap and math.abs(used.trap[2]) + math.abs(used.trap[3]) > 72, "trap outside a gate")
-- dawn: the villagers come out
night = 0.1
for i = 1, 6 do units[zs[i].id] = nil end
B.near = nil
step(8)
assert(S.sheltered() == 0 and units[peas[1].id] and peas[1].m.Parent == "FU" and placed >= 1)
-- loot
hero.x, hero.z = 100, 50
S.loot("chest", 100, 50, 28); assert(coins == 7 and told == 1)
S.loot("camp", 0, 0, 50); assert(coins == 7)
S.loot("caravan", 0, 0, 0); assert(coins == 9)
-- the battle ends: nothing kept
B.session = "over"; step(4)
return "ok " .. n .. " ticks"
