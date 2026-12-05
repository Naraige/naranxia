-- 01_config_numbers (hd-roblox-qa): ReplicatedStorage.Naranxia.Config against the game's numbers. Edit or Play mode, command bar. Reads only.
-- needs: units builds research scalars buildCards trainable
-- Prints one line per difference: MISSING (the game has it, Config has not), DIFF (both have it, values differ), then a summary.
-- Distances: the game counts px (1 tile = 40 px), Roblox studs (1 tile = 4 studs): speed, range and body radius are compared after / 10.
local CFG = require(game:GetService("ReplicatedStorage"):WaitForChild("Naranxia"):WaitForChild("Config"))
local same, diff, miss = 0, 0, 0
local out = {}
local function line(s) out[#out + 1] = s end
local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= math.max(0.011, math.abs(b) * 0.02) end

-- one number: Roblox value against game value x conv
local function num(what, got, want, conv)
	if want == nil then return end
	local w = want * (conv or 1)
	if got == nil then miss += 1 line("MISSING  " .. what .. "   game " .. tostring(w)) return end
	if near(got, w) then same += 1 return end
	diff += 1
	local hint = (conv and conv ~= 1 and near(got, want)) and "   (game px, not converted to studs)" or ""
	line(string.format("DIFF     %s   roblox %s   game %s%s", what, tostring(got), tostring(w), hint))
end
-- a cost table {g, w, s, f}
local function cost(what, got, want)
	if want == nil then return end
	if got == nil then miss += 1 line("MISSING  " .. what .. ".cost") return end
	for _, k in ipairs({ "g", "w", "s", "f" }) do
		local a, b = got[k] or 0, want[k] or 0
		if a == b then same += 1 else diff += 1 line(string.format("DIFF     %s.cost.%s   roblox %s   game %s", what, k, tostring(a), tostring(b))) end
	end
end
-- a player-facing name (English)
local function name(what, got, want)
	if want == nil then return end
	if got == want then same += 1 elseif got == nil then miss += 1 line("MISSING  " .. what .. ".name   game \"" .. want .. "\"")
	else diff += 1 line(string.format("DIFF     %s.name   roblox \"%s\"   game \"%s\"", what, tostring(got), want)) end
end
local function sorted(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l) return l end

-- units: life, damage, cooldown, speed, reach, body, training time, cost, name
line("== UNITS (CFG.UNITS)")
for _, t in ipairs(sorted(E.units)) do
	local e, d = E.units[t], CFG.UNITS and CFG.UNITS[t]
	if not d then miss += 1 line("MISSING  unit " .. t .. " (" .. tostring(e.name) .. ")")
	else
		num(t .. ".hp", d.hp, e.hp); num(t .. ".dmg", d.dmg, e.dmg); num(t .. ".cdt", d.cdt, e.cdt)
		num(t .. ".spd", d.spd, e.spd, 0.1); num(t .. ".rng", d.rng, e.rng, 0.1); num(t .. ".r", d.r, e.r, 0.1)
		num(t .. ".train", d.train, e.train); cost(t, d.cost, e.cost); name(t, d.name, e.name)
	end
end
-- buildings: cost, life, build time, footprint (Config size is in tiles: the server lays size x 4 studs)
line("== BUILDINGS (CFG.BUILD)")
for _, t in ipairs(sorted(E.builds)) do
	local e, d = E.builds[t], CFG.BUILD and CFG.BUILD[t]
	if not d then miss += 1 line("MISSING  building " .. t .. " (" .. tostring(e.name) .. ")")
	else
		num(t .. ".hp", d.hp, e.hp); num(t .. ".bt", d.bt, e.bt); num(t .. ".size", d.size, e.size)
		if t ~= "castle" then cost(t, d.cost, e.cost) end
		name(t, d.name, e.name)
	end
end
-- research: cost, time, name
line("== RESEARCH (CFG.RESEARCH)")
for _, k in ipairs(sorted(E.research)) do
	local e, d = E.research[k], CFG.RESEARCH and CFG.RESEARCH[k]
	if not d then miss += 1 line("MISSING  research " .. k .. " (" .. e.name .. ")")
	else num(k .. ".t", d.t, e.t); cost(k, d.cost, e.cost); name(k, d.name, e.name) end
end
-- start, waves, population, work
line("== SCALARS")
local S = E.scalars
cost("START", CFG.START, S.START)
num("FIRST_WAVE", CFG.FIRST_WAVE, S.FIRST_WAVE); num("REST", CFG.REST, S.REST)
num("POPBASE", CFG.POPBASE, S.POPBASE); num("POPHOUSE", CFG.POPHOUSE, S.POPHOUSE); num("POPMAX", CFG.POPMAX, S.POPMAX)
num("WORK", CFG.WORK, S.WORK)
for _, k in ipairs({ "g", "w", "s" }) do num("GET." .. k, CFG.GET and CFG.GET[k], S.GET[k]) end
for i, v in ipairs(S.EARLY) do num("EARLY[" .. i .. "]", CFG.EARLY and CFG.EARLY[i], v) end
-- what the cards offer: every trainable unit and every build card of the game
line("== CARDS")
local function has(list, x) for _, v in ipairs(list or {}) do if v == x then return true end end return false end
for _, t in ipairs(E.trainable) do if has(CFG.TRAIN_ORDER, t) then same += 1 else miss += 1 line("MISSING  train card " .. t) end end
for _, t in ipairs(E.buildCards) do if has(CFG.BUILD_ORDER, t) then same += 1 else miss += 1 line("MISSING  build card " .. t) end end

print(string.format("[01_config_numbers] same %d   differ %d   missing %d", same, diff, miss))
for _, s in ipairs(out) do print(s) end
