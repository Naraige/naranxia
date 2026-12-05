local CAT = require({ __mod = "NaranxiaCatalog" })
local C = require({ __mod = "NaranxiaClasses" })
local per = {}
for _, id in ipairs(CAT.ORDER) do
	local it = CAT.ITEMS[id]
	assert(it.slot and CAT.SLOT_NAMES[it.slot], "slot of " .. id)
	assert(it.name and it.text and it.look and it.unlock, id)
	assert(type(it.look.color) == "string" and string.match(it.look.color, "^#%x%x%x%x%x%x$"), "look.color of " .. id)
	local k = it.unlock.kind
	assert(k == "start" or k == "account" or k == "pass" or k == "coins", id)
	per[it.slot] = (per[it.slot] or 0) + 1
end
for _, s in ipairs(CAT.SLOTS) do
	assert((per[s] or 0) >= 6, "6 items in " .. s)
	assert(CAT.ITEMS[CAT.DEFAULT[s]].unlock.kind == "start", "default of " .. s)
end
assert(per.banner == 16 and per.colors == 16)
local T = CAT.PASS.tiers
assert(#T == 30)
local seen = {}
for n = 1, 30 do
	assert(n == 1 or T[n].xp > T[n - 1].xp)
	for _, tr in ipairs({ "free", "premium" }) do
		local r = T[n][tr]
		if r.kind == "item" then
			local u = CAT.ITEMS[r.id].unlock
			assert(u.kind == "pass" and u.tier == n and u.track == tr, r.id)
			seen[r.id] = true
		elseif r.kind == "class" then assert(C.CLASSES[r.id])
		else assert(r.kind == "coins" and r.amount > 0) end
	end
end
-- every pass item sits on its tier (none hidden under a class or another item)
for _, id in ipairs(CAT.ORDER) do if CAT.ITEMS[id].unlock.kind == "pass" then assert(seen[id], "pass item lost: " .. id) end end
assert(CAT.tierFor(0) == 0 and CAT.tierFor(T[1].xp) == 1 and CAT.tierFor(1e9) == 30)
assert(CAT.owns({}, "helmet.kettle") and not CAT.owns({ own = {} }, "helmet.plume") and CAT.owns({ own = { ["helmet.plume"] = true } }, "helmet.plume"))
assert(CAT.owns({ acc = 8 }, "helmet.hood") and not CAT.owns({ acc = 7 }, "helmet.hood") and CAT.owns({}, "helmet.hood", 9))
local n = 0 for _ in pairs(CAT.ITEMS) do n = n + 1 end
return n .. " items, pass xp " .. T[1].xp .. " .. " .. T[30].xp
