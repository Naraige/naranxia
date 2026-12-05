STUDIO = true
STORE_FAIL = true
local P = require({ __mod = "NaranxiaProfile" })
local told = {}
P.init({ tell = function(plr, t) told[#told + 1] = t end, fx = function() end, inLobby = function() return true end, changed = function() end })
local a, b = newPlayer(7, "Bo"), newPlayer(8, "Cy")
ADDED(a); ADDED(b)
assert(P.loaded(a) and P.loaded(b))
assert(#WARNS == 1 and string.find(WARNS[1], "memory"), "one warning: " .. #WARNS)
assert(P.op(a, "class", "king") == "class" and a.attrs.Class == "king", "gamepass classes are open in Studio")
assert(string.find(a.attrs.Profile, '"gp":{"dragon":true,"king":true,"premium":false}', 1, true), a.attrs.Profile)
P.addXp(a, "king", 500)
a.Parent = nil; REMOVING(a)
assert(STORE["u7"] == nil and #WARNS == 1)
-- live server, store down: the profile is played but never written
STUDIO = false
return "ok"
