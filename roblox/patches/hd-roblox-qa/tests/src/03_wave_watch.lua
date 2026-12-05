-- 03_wave_watch (hd-roblox-qa): counts the dead of every wave and prints them beside the game's horde. Play mode, Server command bar.
-- needs: waves lanesBase events
-- Run once; it watches each wave start (State Phase -> "wave"), waits 12 s for the spawn queue, counts workspace.Game.Units by Type.
-- Game husks come as a swarm (100 bodies per husk); the game's kinds that Roblox lacks show as "absent". Stop: _G.NXQA_WAVES:Disconnect()
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local State = NX:WaitForChild("State")
local KINDS = { "husk", "zombie", "runner", "brute", "bomber", "acid", "miner", "shield", "shaman", "carrier", "frost", "chief", "ram", "boss" }
local function report()
	local w = State:GetAttribute("Wave") or 0
	local G = workspace:FindFirstChild("Game")
	if w < 1 or w > #E.waves or not G then return end
	local nl = math.clamp(#G.Portals:GetChildren(), 1, 3)
	local exp = E.waves[w][nl]
	-- count the living dead by type; the boss is a brute with the Boss attribute
	local got, total = {}, 0
	for _, m in ipairs(G.Units:GetChildren()) do
		if m:GetAttribute("Team") == "zombie" then
			local t = m:GetAttribute("Boss") and "boss" or m:GetAttribute("Type")
			got[t] = (got[t] or 0) + 1
			total += 1
		end
	end
	local etotal = 0
	for _, k in ipairs(KINDS) do etotal += exp[k] or 0 end
	print(string.format("[03_wave_watch] wave %d   roblox lanes %d (game %d or %d)   roblox dead %d   game bodies %d (x %.2f life)",
		w, #G.Portals:GetChildren(), E.lanesBase[w], math.min(3, E.lanesBase[w] + 1), total, etotal, exp.hpk))
	for _, k in ipairs(KINDS) do
		local a, b = got[k] or 0, exp[k] or 0
		if a > 0 or b > 0 then
			print(string.format("   %-8s roblox %5d   game %6d%s", k, a, b, (a == 0 and b > 0) and "   absent" or ""))
		end
	end
	for k, n in pairs(got) do
		local known = false
		for _, x in ipairs(KINDS) do if x == k then known = true end end
		if not known then print(string.format("   %-8s roblox %5d   (not a game kind)", k, n)) end
	end
	if exp.events ~= "" then print("   game events this wave: " .. exp.events .. "   (check the banner / message)") end
	if w % 4 == 2 then
		local c = E.events.car
		print(string.format("   game caravan goods: %d gold, %d wood, %d stone", c.g[1] + c.g[2] * w, c.w[1] + c.w[2] * w, c.s[1] + c.s[2] * w))
	end
end
if _G.NXQA_WAVES then _G.NXQA_WAVES:Disconnect() end
_G.NXQA_WAVES = State:GetAttributeChangedSignal("Phase"):Connect(function()
	if State:GetAttribute("Phase") == "wave" then task.delay(12, report) end
end)
print("[03_wave_watch] watching; call the wave (or F10 test mode: wave) to see the first count")
if State:GetAttribute("Phase") == "wave" then report() end
