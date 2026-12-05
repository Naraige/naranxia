local C = require({ __mod = "NaranxiaClasses" })
local CAT = require({ __mod = "NaranxiaCatalog" })
local P = require({ __mod = "NaranxiaProfile" })
local told, fxs, changes, lobby = {}, {}, {}, true
P.init({
	tell = function(plr, t) told[#told + 1] = t end,
	fx = function(plr, ...) fxs[#fxs + 1] = { ... } end,
	inLobby = function() return lobby end,
	changed = function(plr, what) changes[#changes + 1] = what end,
})
local function last() return told[#told] end
-- a stored profile with junk in it
STORE["u1"] = { v = 1, class = "mage", coins = 500.7, classes = { knight = { xp = 100, nodes = { "knight.core", "knight.guardian.11", "bogus" } }, archer = { xp = 25, nodes = { "archer.core" } }, nope = { xp = 5 } },
	cos = { helmet = "helmet.plume", cape = "helmet.kettle", banner = "banner.chevron" }, own = { ["helmet.plume"] = true, junk = true },
	pass = { season = 1, xp = 200, claimed = { free = { [1] = true }, premium = {} } }, best = { wave = 4, kills = 90 } }
local p1 = newPlayer(1, "Ann")
ADDED(p1)
assert(P.loaded(p1))
local pr = P.get(p1)
assert(pr.class == "knight", "mage is locked at account level " .. tostring(pr.class)) -- account level 3+2 = 5 < 20
assert(pr.coins == 500)
assert(#pr.classes.knight.nodes == 0, "a build with an unknown node is cleared")
assert(#pr.classes.archer.nodes == 1 and pr.classes.nope == nil)
assert(pr.cos.helmet == "helmet.plume" and pr.cos.cape == nil and pr.cos.banner == "banner.chevron")
assert(pr.own.junk == nil and pr.pass.claimed.free["1"] == true and pr.best.wave == 4)
assert(p1.attrs.Class == "knight" and type(p1.attrs.Profile) == "string")
assert(string.find(p1.attrs.Profile, '"acc":5', 1, true), p1.attrs.Profile)
assert(changes[1] == "class")
assert(P.level(p1, "knight") == C.levelFor(100))
-- node: points, needs
assert(P.op(p1, "node", "knight", "knight.guardian.11") == nil and last() == "Take the skill before it first")
assert(P.op(p1, "node", "knight", "knight.core") == "build")
assert(P.op(p1, "node", "knight", "knight.guardian.11") == "build")
assert(P.nodes(p1, "knight")["knight.guardian.11"])
local lv = P.level(p1, "knight")
local taken = 2
for _, id in ipairs(C.CLASSES.knight.order) do
	if taken < lv and not P.nodes(p1, "knight")[id] and P.op(p1, "node", "knight", id) then taken = taken + 1 end
end
assert(taken == lv, "all points spent " .. taken .. "/" .. lv)
local w = #p1.attrs.Profile
for _, id in ipairs(C.CLASSES.knight.order) do assert(P.op(p1, "node", "knight", id) == nil) end
assert(C.validBuild("knight", lv, P.nodes(p1, "knight")))
-- class: locked, lobby only
assert(P.op(p1, "class", "mage") == nil and string.find(last(), "account level 20"))
assert(P.op(p1, "class", "king") == nil and last() == "King is locked")
lobby = false
assert(P.op(p1, "class", "archer") == nil and last() == "Choose your class in the lobby")
assert(P.op(p1, "respec", "knight") == nil)
lobby = true
assert(P.op(p1, "class", "archer") == "class" and p1.attrs.Class == "archer")
assert(P.op(p1, "respec", "knight") == "build" and next(P.nodes(p1, "knight")) == nil)
-- equip, buy
assert(P.op(p1, "equip", "helmet", "helmet.horned") == nil and string.find(last(), "not unlocked"))
assert(P.op(p1, "buy", "helmet.horned") == nil and pr.coins == 200 and pr.own["helmet.horned"])
assert(P.op(p1, "buy", "helmet.horned") == nil and pr.coins == 200)
assert(P.op(p1, "equip", "helmet", "helmet.horned") == "cos" and P.cos(p1, "helmet") == "helmet.horned")
assert(P.op(p1, "equip", "cape", "helmet.horned") == nil)
assert(P.op(p1, "equip", "helmet", "") == "cos" and P.cos(p1, "helmet") == "helmet.none")
assert(P.op(p1, "buy", "weapon.gilded") == nil and string.find(last(), "Not enough coins"))
assert(P.op(p1, "buy", "banner.lozenge") == nil and string.find(last(), "cannot be bought"))
-- pass: 200 xp = tier 2 (70, 160)
assert(CAT.tierFor(200) == 2)
assert(P.op(p1, "passclaim", 1, "free") == nil and last() == "Already claimed")
assert(P.op(p1, "passclaim", 2, "premium") == nil and string.find(last(), "premium"))
P.op(p1, "passclaim", 2, "free")
assert(pr.own["banner.lozenge"] and pr.pass.claimed.free["2"])
assert(P.op(p1, "passclaim", 3, "free") == nil and string.find(last(), "not reached"))
P.addPassXp(p1, 2000)
assert(string.find(last(), "Pass tier"))
P.op(p1, "passclaim", 10, "free")
assert(pr.own["class.engineer"], "the free track gives the engineer")
assert(P.op(p1, "class", "engineer") == "class")
-- xp: level up tells and fires LevelUp; the view waits for the loop unless a level came
local n0 = p1.writes
P.addXp(p1, "engineer", 1)
assert(p1.writes == n0, "one xp does not write the attribute at once")
local l0, l1 = P.addXp(p1, "engineer", 30)
assert(l0 == 1 and l1 == 2 and fxs[#fxs][1] == "LevelUp" and fxs[#fxs][2] == "engineer" and fxs[#fxs][3] == 2)
assert(p1.writes > n0)
P.addCoins(p1, 12); P.best(p1, 9, 10)
assert(pr.coins == 212 and pr.best.wave == 9 and pr.best.kills == 90)
-- save on leave, load again: the same profile
p1.Parent = nil
REMOVING(p1)
assert(type(STORE["u1"]) == "string" and string.find(STORE["u1"], '"class":"engineer"', 1, true))
STORE["u1"] = STORE_RAW
local p1b = newPlayer(1, "Ann")
ADDED(p1b)
assert(P.get(p1b).class == "engineer" and P.get(p1b).coins == 212 and P.get(p1b).pass.claimed.free["10"])
-- Studio without API access: memory profile, one warning, gamepass classes open
STUDIO_T = true
return "ok, profile JSON " .. w .. " chars"
