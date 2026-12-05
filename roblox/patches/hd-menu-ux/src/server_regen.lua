-- NEWMAP: a new island from a number (picker: New map, Daily map, Paste map code), then the castle site, resources and men move to it
function regenWorld(n)
	State:SetAttribute("Banner", "Generating the island...")
	SEED = n
	local ok, out = pcall(MapGen.generate, n)
	if not ok or not out then warn("MapGenerator: " .. tostring(out)) State:SetAttribute("Banner", "") return end
	-- the ground queries and the flow field read the new island
	vw = workspace:WaitForChild("VoxelWorld", 30)
	gp.FilterDescendantsInstances = { vw }
	table.clear(gcache)
	table.clear(FLOWH)
	table.clear(FLOW)
	FLOWREADY = false
	local p = out.Spawn
	if typeof(p) == "CFrame" then p = p.Position end
	if typeof(p) ~= "Vector3" then local s2 = workspace:FindFirstChildOfClass("SpawnLocation") p = s2 and s2.Position end
	if typeof(p) == "Vector3" then CX, CZ = p.X, p.Z end
	CY = groundY(CX, CZ) or 50
	startGame()
	State:SetAttribute("Seed", n % 1000000)
	State:SetAttribute("MapCode", n)
	State:SetAttribute("CastlePos", Vector3.new(CX, CY, CZ))
	State:SetAttribute("Banner", "")
end
