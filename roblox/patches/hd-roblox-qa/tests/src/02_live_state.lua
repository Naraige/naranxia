-- 02_live_state (hd-roblox-qa): the running kingdom against the game's rules. Play mode, command bar (Server or Client). Reads only.
-- needs: units builds scalars startUnits weather
-- Checks: season and weather of the wave, population used and cap, start resources and start army (right after a new game),
-- the life of every structure and of the dead (wave scaling 1 + 0.05 x wave).
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local G = workspace:FindFirstChild("Game")
local out, ok, bad = {}, 0, 0
local function chk(what, got, want)
	if got == want then ok += 1 else bad += 1 out[#out + 1] = string.format("DIFF   %s   roblox %s   game %s", what, tostring(got), tostring(want)) end
end
local function note(s) out[#out + 1] = "NOTE   " .. s end
if not G then print("[02_live_state] no workspace.Game: start Play first") return end
local wave, phase = State:GetAttribute("Wave") or 0, State:GetAttribute("Phase")

-- season and weather (gameplay/session.js simSeason, rendering/weather.js wxKindFor)
chk("Season of wave " .. wave, State:GetAttribute("Season"), (wave // 4) % 4)
chk("Weather of wave " .. wave, State:GetAttribute("Weather"), wave >= 1 and E.weather[wave] or 0)

-- population cap: base + 6 a built house + 4 a granary, at most POPMAX (gameplay/economy.js popCap)
local S = E.scalars
local cap, byType = S.POPBASE, {}
for _, m in ipairs(G.Structures:GetChildren()) do
	local t, built = m:GetAttribute("Type"), (m:GetAttribute("Built") or 0) >= 1
	byType[t] = (byType[t] or 0) + 1
	if built and t == "house" then cap += S.POPHOUSE elseif built and t == "granary" then cap += S.GRANARY_POP end
end
chk("PopMax", State:GetAttribute("PopMax"), math.min(S.POPMAX, cap))

-- population used: cannon and King 2, guard 0, others 1, queued orders too, a pack of dogs 3 (gameplay/economy.js popUsed)
local function popOf(t) return (t == "cannon" or t == "king") and 2 or (t == "guard" and 0 or 1) end
local used, army = 0, {}
for _, m in ipairs(G.Units:GetChildren()) do
	if m:GetAttribute("Team") == "player" and (m:GetAttribute("HP") or 1) > 0 then
		local t = m:GetAttribute("Type")
		used += popOf(t)
		army[t] = (army[t] or 0) + 1
	end
end
for _, m in ipairs(G.Structures:GetChildren()) do
	for t in string.gmatch(m:GetAttribute("Queue") or "", "[^,]+") do used += (t == "dog") and 3 or popOf(t) end
end
chk("Pop", State:GetAttribute("Pop"), used)

-- a new game: 200 gold, 150 food, the King, two guards, three peasants, two knights, three archers (gameplay/reset.js)
if wave == 0 and (State:GetAttribute("Timer") or 0) >= S.FIRST_WAVE - 20 then
	for k, v in pairs(S.START) do chk("start " .. k:upper(), State:GetAttribute(k:upper()), v) end
	for t, n in pairs(E.startUnits) do chk("start army " .. t, army[t] or 0, n) end
	for t, n in pairs(army) do if not E.startUnits[t] then chk("start army " .. t, n, 0) end end
	chk("first wave timer", State:GetAttribute("Timer"), S.FIRST_WAVE)
else
	note("start resources and army are checked only in the first 20 s of a new game")
end

-- life of the structures (built ones at full life; tier 0 fortifications listed apart)
for _, m in ipairs(G.Structures:GetChildren()) do
	local t, e = m:GetAttribute("Type"), E.builds[m:GetAttribute("Type")]
	if e and e.hp and (m:GetAttribute("Built") or 0) >= 1 then
		local mx = m:GetAttribute("MaxHP")
		if mx ~= e.hp then
			bad += 1
			out[#out + 1] = string.format("DIFF   %s MaxHP   roblox %s   game %s   (tier %s)", t, tostring(mx), tostring(e.hp), tostring(m:GetAttribute("Tier")))
		else ok += 1 end
	end
end

-- life of the dead: type life x (1 + 0.05 x wave) (gameplay/waves.js); one sample a type
if phase == "wave" then
	local seen = {}
	for _, m in ipairs(G.Units:GetChildren()) do
		local t = m:GetAttribute("Type")
		if m:GetAttribute("Team") == "zombie" and not seen[t] and not m:GetAttribute("Boss") and E.units[t] then
			seen[t] = true
			chk(t .. " MaxHP at wave " .. wave, m:GetAttribute("MaxHP"), math.floor(E.units[t].hp * (1 + 0.05 * wave)))
		end
	end
else
	note("the life of the dead is checked during a wave")
end

print(string.format("[02_live_state] wave %d %s   ok %d   differ %d", wave, tostring(phase), ok, bad))
for _, s in ipairs(out) do print(s) end
