STORE_FAIL = true
local P = require({ __mod = "NaranxiaProfile" })
local told = {}
P.init({ tell = function(plr, t) told[#told + 1] = t end, fx = function() end, inLobby = function() return true end, changed = function() end })
local a = newPlayer(9, "Di")
ADDED(a)
pump(4)
assert(P.loaded(a) and string.find(told[1], "will not be saved"))
P.addXp(a, "knight", 500)
STORE_FAIL = false
a.Parent = nil; REMOVING(a)
assert(STORE["u9"] == nil, "a profile that could not be loaded is never saved")
return "ok"
