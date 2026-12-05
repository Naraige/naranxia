-- BUILDTIPS + BUILDLOCK: the game's build menu (ui/build-menu.js): a card shows its TIPS lines in a tooltip by the pointer (one per kingdom
-- buildings add "Built: n / 1"); a card that cannot be laid now is dimmed (not enough resources) or locked with a padlock and its reason
-- (game construction.js UNIQB: one guild, academy, tavern and statue per kingdom). The TIPS table is the game's own, extracted from build-menu.js.
-- PADLOCK: the game's padlock of disabled buttons (ui/drawing.js drawLock, colour #9aa3b4), also used by the academy list
function PADLOCK(parent, pos, s)
	local f = Instance.new("Frame"); f.BackgroundTransparency = 1; f.Position = pos; f.Size = UDim2.new(0, s, 0, s); f.ZIndex = 8; f.Parent = parent
	local sh = Instance.new("Frame"); sh.BackgroundTransparency = 1; sh.Position = UDim2.new(0.24, 0, 0.04, 0); sh.Size = UDim2.new(0.52, 0, 0.62, 0); sh.ZIndex = 8; sh.Parent = f
	local ss = Instance.new("UIStroke"); ss.Color = Color3.fromRGB(154, 163, 180); ss.Thickness = math.max(2, s / 9); ss.Parent = sh
	local sc = Instance.new("UICorner"); sc.CornerRadius = UDim.new(0.5, 0); sc.Parent = sh
	local bd = Instance.new("Frame"); bd.BorderSizePixel = 0; bd.BackgroundColor3 = Color3.fromRGB(154, 163, 180); bd.Position = UDim2.new(0.1, 0, 0.42, 0); bd.Size = UDim2.new(0.8, 0, 0.56, 0); bd.ZIndex = 9; bd.Parent = f
	local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 2); bc.Parent = bd
	local kh = Instance.new("Frame"); kh.BorderSizePixel = 0; kh.BackgroundColor3 = Color3.fromRGB(40, 36, 44); kh.AnchorPoint = Vector2.new(0.5, 0.5); kh.Position = UDim2.new(0.5, 0, 0.5, 0); kh.Size = UDim2.new(0.18, 0, 0.42, 0); kh.ZIndex = 10; kh.Parent = bd
	return f
end
do
	local TIPS = 
{
	["convoy"] = { "Convoy", "Peasants carry gold, wood, stone or food", "to your partner's castle, then come back" },
	["jw"] = { "Cut wood", "Sends the selected peasants to the nearest trees" },
	["js"] = { "Quarry stone", "Sends the selected peasants to the nearest rocks" },
	["jg"] = { "Mine gold", "Sends the selected peasants to the nearest gold" },
	["jf"] = { "Farm", "One selected peasant works the nearest free farm" },
	["jr"] = { "Build and repair", "Sends the selected peasants to the nearest building site", "or damaged building" },
	["repair"] = { "Repair", "Peasants fix the selected building", "Costs part of its wood / stone / gold" },
	["agg"] = { "Aggressive [1]", "Chase and attack every enemy in sight" },
	["def"] = { "Defensive [2]", "Strike what is in reach, never chase", "Walk back to the post if pushed away" },
	["hold"] = { "Halt [3]", "Hold position: never move, only strike", "enemies within weapon range" },
	["stop"] = { "Stop [4]", "Cancel current orders and stay here" },
	["work"] = { "Gather", "Send these peasants back to work now" },
	["movec"] = { "Move castle", "Relocate your castle up to 40 tiles away", "Costs 100 gold, 150 wood" },
	["rotate"] = { "Rotate [R]", "Turns the selected building 90 degrees", "The castle door turns with it" },
	["academy"] = { "Academy", "2x2 school: all research is bought here.", "Select it to open the research menu" },
	["market"] = { "Market", "2x2 trading post: select it to sell", "wood, stone or food for gold, or buy them" },
	["forester"] = { "Forester's hut", "2x2 log cabin: its peasant plants saplings", "around it; they grow into trees (wood)" },
	["guild"] = { "Builders' guild", "2x2 workshop: select it to choose how many", "peasants build, repair and reshape the land" },
	["scout"] = { "Scout", "Fast and fragile, sees very far", "Trained at the barracks" },
	["dog"] = { "War dogs", "A pack of three fast biters", "Cheap, fragile, they run the stragglers down" },
	["engineer"] = { "Engineer", "Repairs nearby buildings fast", "Trained at the castle" },
	["envoy"] = { "Envoy", "Send to a rebel camp: tribute of gold and food, once per camp", "Needs an embassy" },
	["observatory"] = { "Observatory", "2x2 tower with a telescope: you see", "far over the land around it" },
	["granary"] = { "Granary", "2x2 food store on stilts:", "+4 population limit" },
	["bell"] = { "Alarm bell", "2x2 bell frame: troops around it", "attack 15% faster" },
	["sanctuary"] = { "Sanctuary", "2x2 chapel: troops around it", "slowly heal", "The dragon mends here and returns sooner" },
	["beacon"] = { "Watch beacon", "2x2 tower with a living flame: a wide", "light at night, and a far view" },
	["orchard"] = { "Orchard", "2x2 apple grove: a trickle of food", "without a peasant" },
	["mill"] = { "Mill", "Doubles the harvest of the farms nearby", "One mill serves the farms within 16 tiles" },
	["well"] = { "Well", "Farms within 8 tiles bring 10% more food" },
	["fountain"] = { "Fountain", "The heart of the kingdom square" },
	["bench"] = { "Bench", "A seat for the square" },
	["lamppost"] = { "Street lamp", "Lights the road around it at night" },
	["hedge"] = { "Hedge", "A low green border" },
	["flowerbed"] = { "Flower bed", "Flowers in a little frame" },
	["bakery"] = { "Bakery", "Bakes the grain into bread: every farm brings 20% more food", "Two bakeries at most count" },
	["tavern"] = { "Tavern", "Good cheer: peasants work a fifth faster", "One per kingdom" },
	["mine"] = { "Mine", "Stone from the rock, without a peasant", "Must stand by rock or a cliff" },
	["statue"] = { "Statue of the King", "Soldiers within 12 tiles take less damage", "One per kingdom" },
	["sawmill"] = { "Sawmill", "Wood without a peasant", "2 for each forester's hut within 16 tiles" },
	["lighthouse"] = { "Lighthouse", "A great light: it lights the night far around", "and burns the veil back" },
	["magetower"] = { "Mage tower", "A slow bolt that fells the strongest", "and scatters the crowd around it" },
	["stable"] = { "Stable", "The King rides out of combat: twice as fast", "Knights can be made riders here: fast, deadly to scouts" },
	["port"] = { "Fishing port", "Food from the sea, without a peasant", "Must stand by the water" },
	["forge"] = { "Royal forge", "2x2 smithy: all your troops", "deal 8% more damage" },
	["embassy"] = { "Embassy", "2x2 hall for rebel envoys: tribute", "and caravans bring 50% more" },
	["warroom"] = { "War room", "2x2 map hall: your barracks", "train units 15% faster" },
	["sappers"] = { "Sappers' workshop", "2x2 workshop: buildings around it", "slowly repair themselves" },
	["torch"] = { "Torch", "Cheap light: at night whatever stands", "outside the light is hurt by the dark" },
	["rallyc"] = { "Rally", "Click the map: new peasants walk there;", "on a tree, rock or gold they start working it" },
	["house"] = { "House [0]", "2x2 cottage: +6 population", "Your castle alone supports 18" },
	["rally"] = { "Rally", "Click the map: new soldiers from", "barracks walk there by themselves" },
	["steel"] = { "Steel weapons", "Research (60 s): soldiers hit", "another 20% harder", "Needs Iron weapons" },
	["mail"] = { "Chain mail", "Research (70 s): your side takes", "another 15% less damage", "Needs Plate armor" },
	["tools"] = { "Better tools", "Research (30 s): peasants gather", "33% faster" },
	["logi"] = { "Logistics", "Research (35 s): peasants carry", "50% more in each load" },
	["district"] = { "District", "A house, a farm and a storage in one placement", "Each one is paid and built as usual" },
	["stair"] = { "Stairs", "Steps up this wall: 2 more places on its walk", "Spearmen climb it too - 20 wood" },
	["reinforce"] = { "Reinforced stone", "60% more life for this wall, gate or tower", "Wall 45 stone 10 gold, gate 100 stone 25 gold, tower 200 stone 40 gold", "Needs Bastion walls" },
	["ammo"] = { "Ammunition", "Stones, or fire pots: 2 wood a shot, a quarter less damage, a wider blast and the dead burn" },
	["move"] = { "Move", "Take it down and place it again elsewhere", "All it cost comes back; it is built anew" },
	["merc"] = { "Mercenaries", "Three knights fight for you until the next wave is beaten", "Once per wave" },
	["harvest"] = { "Crop rotation", "Research (40 s): farms yield 50% more food" },
	["fletch"] = { "Fletching", "Research (45 s): archers +25%,", "towers +40% damage" },
	["fire"] = { "Fire arrows", "Research (50 s, after Fletching): archers set", "zombies on fire, they burn for 3 seconds" },
	["era"] = { "Iron age", "Research (70 s, after Steel weapons or Chain mail): your units", "hit 10% harder and buildings slowly mend" },
	["oil"] = { "Boiling oil", "Research (55 s, after Bastion walls): walls, gates", "and towers scald zombies next to them" },
	["spike"] = { "Spike trap", "Passable: zombies standing on it are hurt", "every half second until the spikes break" },
	["tar"] = { "Tar pool", "Zombies wade through it at half speed", "A fire arrow sets it alight: it burns them for 6 s" },
	["net"] = { "Net trap", "Holds a zombie still for 2 s", "Six catches before it tears" },
	["bastion"] = { "Bastion walls", "Research (60 s): buildings take", "28% less damage", "Needs Masonry" },
	["tier"] = { "Building tier [L]", "Choose wood or stone for what you build", "Stone needs Masonry" },
	["demolish"] = { "Demolish [P]", "Click a building: peasants tear it down", "and you recover 100% of its cost" },
	["storage"] = { "Storage [K]", "2x2 depot: peasants drop wood, stone", "and gold here: build it next to resources" },
	["ramp"] = { "Ramp [I]", "Places a ramp block that climbs 1 level", "[R] turns it - peasants build it (free)" },
	["farm"] = { "Farm [J]", "2x2 field worked by one peasant:", "+6 food every 6 s while he farms it" },
	["iron"] = { "Iron weapons", "Research (40 s): your soldiers", "and towers hit 25% harder" },
	["plate"] = { "Plate armor", "Research (50 s): your side takes", "22% less damage" },
	["drill"] = { "Drill training", "Research (35 s): units are trained", "25% faster, at the castle or barracks" },
	["peasant"] = { "Peasant", "Select, then right-click a tree, rock", "or gold to harvest it. Click a building to repair" },
	["knight"] = { "Knight", "Tough melee fighter" },
	["spearman"] = { "Spearman", "Cheap line holder with a long spear", "Strikes over the front rank", "Hits brutes and bosses 60% harder" },
	["archer"] = { "Archer", "Ranged attacker", "Right-click a wall, gate or tower", "to garrison it for more range" },
	["bannerman"] = { "Bannerman", "Heals nearby allies in a wide area", "and speeds up their attacks", "Keep him behind the line" },
	["captain"] = { "Captain", "Allies within 8 tiles hit 25% harder", "and take 20% less damage" },
	["king"] = { "King Naraige", "Summoned at the castle with his 2 royal guards - one king only", "His sword cuts through the horde; allies within 10 tiles", "hit 35% harder and take 20% less damage" },
	["guard"] = { "Royal guard", "A new halberdier to escort the king (2 at most)", "Long reach, sweeps several zombies at once" },
	["stoneup"] = { "Upgrade to stone", "Rebuilds this building in stone:", "twice the hit points", "Needs Masonry" },
	["upgtool"] = { "Stone upgrade tool", "Click or drag over wooden buildings", "to rebuild them in stone (walls...)" },
	["cannon"] = { "Cannon", "Field gun pushed by a crew of 2 (2 population)", "Its cannonballs blast whole groups of zombies", "Slow, and weak up close. Needs Masonry" },
	["barracks"] = { "Barracks [C]", "2x2 building, click it to select", "Units trained while it is selected", "come out of it, 35% faster" },
	["upgrade"] = { "Masonry [G]", "Research (45 s): every wooden building,", "castle included, becomes stone", "New buildings are stone afterwards" },
	["wall"] = { "Wooden wall", "Cheap and links to its neighbours", "Upgrade it to stone later" },
	["gate"] = { "Wooden gate", "12 tiles long. R rotates it", "Your units pass, zombies must break it" },
	["gate2"] = { "Double gate", "16 tiles long, a passage twice as wide", "Half as strong again. R rotates it" },
	["tower"] = { "Wooden tower", "Long range: volleys of 9 arrows", "Lights the night. Archers garrison (3)" },
	["tower1"] = { "Corner tower", "A tower of one cell, laid in the line", "of the walls where two of them meet" },
	["ballista"] = { "Ballista [B]", "Click a finished tower to mount it", "Pierces a whole line of zombies" },
	["trebuchet"] = { "Trebuchet [T]", "Click a finished tower to mount it", "Huge range, boulders crush a crowd" },
	["raise"] = { "Raise ground [Y]", "Paint tiles: idle or selected peasants", "raise them by 1 block (free)", "Click a marked tile again to cancel" },
	["dig"] = { "Dig ground [U]", "Paint tiles: peasants lower them by 1", "and give back 2 stone each" },
	["form"] = { "Formation [V]", "Cycles None / Line / Block / Wedge / Ring", "Used when you move 3+ selected soldiers" },
	["idle"] = { "Idle peasants [.]", "Selects peasants with no job", "and centers the camera on them" },
	["path"] = { "Path", "Faster travel", "Click or drag to paint" },
	["army"] = { "Select army", "Selects all fighters" },
	["rb+"] = { "Add a builder", "A peasant who only builds new buildings", "and demolishes; he waits at the guild" },
	["rb-"] = { "Remove a builder", "He goes back to gathering" },
	["rr+"] = { "Add a repairer", "Repairs damaged buildings by himself (uses", "resources); stays out at night for the walls" },
	["rr-"] = { "Remove a repairer", "He goes back to gathering" },
	["rt+"] = { "Add a terraformer", "Digs, raises and builds the ramps you order;", "the other peasants keep gathering" },
	["rt-"] = { "Remove a terraformer", "He goes back to gathering" },
	["mode"] = { "Mouse mode", "Select: drag draws a box", "Pan: drag moves the camera" },
	["cat:def"] = { "Defense", "Walls, gates, towers, traps and lights", "Wood row on top, stone row below" },
	["cat:siege"] = { "Siege", "Ballista and trebuchet" },
	["cat:eco"] = { "Economy", "Farms, forester hut, storage, market" },
	["cat:town"] = { "Town", "Houses, barracks, builders guild, academy" },
	["cat:land"] = { "Land", "Paths, raise and dig ground, ramps" },
}
	local UNIQB = { guild = "Guild", academy = "Academy", tavern = "Tavern", statue = "Statue of the King" }
	local WHY, BUILT = {}, {}
	-- the tooltip: a dark plate with a gold rim above the pointer, title in gold, the reason of a lock in red
	local tip = Instance.new("Frame")
	tip.BackgroundColor3 = Color3.fromRGB(16, 18, 26); tip.BackgroundTransparency = 0.08; tip.BorderSizePixel = 0
	tip.AutomaticSize = Enum.AutomaticSize.XY; tip.Size = UDim2.new(); tip.AnchorPoint = Vector2.new(0, 1); tip.Visible = false; tip.ZIndex = 50; tip.Parent = gui
	do
		local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(200, 160, 70); s.Thickness = 1.5; s.Parent = tip
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 4); c.Parent = tip
		local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 8); p.PaddingRight = UDim.new(0, 8); p.PaddingTop = UDim.new(0, 5); p.PaddingBottom = UDim.new(0, 6); p.Parent = tip
		local l = Instance.new("UIListLayout"); l.SortOrder = Enum.SortOrder.LayoutOrder; l.Padding = UDim.new(0, 1); l.Parent = tip
	end
	local tipK, tipB
	local function show(k, b)
		local T = TIPS[k]
		if not T then tip.Visible = false return end
		for _, c in ipairs(tip:GetChildren()) do if c:IsA("TextLabel") then c:Destroy() end end
		local L2 = table.clone(T)
		if L2[#L2] == "" then L2[#L2] = nil end
		if UNIQB[k] then L2[#L2 + 1] = "Built: " .. (BUILT[k] or 0) .. " / 1" end
		if WHY[k] then L2[#L2 + 1] = WHY[k] end
		for i, s in ipairs(L2) do
			local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.AutomaticSize = Enum.AutomaticSize.XY; l.Size = UDim2.new()
			l.FontFace = NUI.BODYB; l.TextSize = (i == 1) and 16 or 14; l.LayoutOrder = i; l.ZIndex = 51
			l.TextColor3 = (i == 1) and Color3.fromRGB(255, 224, 138) or ((s == WHY[k]) and Color3.fromRGB(255, 138, 106)) or Color3.fromRGB(232, 232, 238)
			l.Text = s; l.Parent = tip
		end
		tipK, tipB = k, b
		tip.Visible = true
	end
	local function hide(k) if tipK == k then tip.Visible = false; tipK, tipB = nil, nil end end
	RunService.RenderStepped:Connect(function()
		if not tip.Visible then return end
		if not (tipB and tipB.Parent and tipB.Visible and list.Visible) then tip.Visible = false; tipK, tipB = nil, nil return end
		local m = UIS:GetMouseLocation() - game:GetService("GuiService"):GetGuiInset()
		local w = tip.AbsoluteSize.X
		tip.Position = UDim2.fromOffset((m.X + 16 + w > gui.AbsoluteSize.X) and (m.X - 12 - w) or (m.X + 16), m.Y - 10)
	end)
	-- every card and category card of the Build tab carries its TIPS key (attribute Tip); the building cards also get their lock
	local cards = {}
	for _, b in ipairs(list:GetChildren()) do
		local k = b:IsA("GuiButton") and b:GetAttribute("Tip")
		if k and k ~= "" then
			b.MouseEnter:Connect(function() show(k, b) end)
			b.MouseLeave:Connect(function() hide(k) end)
			if CFG.BUILD[k] then
				local dim = Instance.new("Frame"); dim.BackgroundColor3 = Color3.new(0, 0, 0); dim.BackgroundTransparency = 0.55; dim.BorderSizePixel = 0; dim.Size = UDim2.fromScale(1, 1); dim.ZIndex = 5; dim.Visible = false; dim.Parent = b
				local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(0, 3); dc.Parent = dim
				-- the lock is a button over the card: a click on it says why instead of starting the placement
				local lk = Instance.new("TextButton"); lk.Text = ""; lk.AutoButtonColor = false; lk.BackgroundTransparency = 1; lk.Size = UDim2.fromScale(1, 1); lk.ZIndex = 6; lk.Visible = false; lk.Parent = b
				PADLOCK(lk, UDim2.new(0.5, -12, 0.3, -12), 24)
				local why = label(lk, UDim2.new(0, 3, 1, -23), UDim2.new(1, -6, 0, 19), "", 11, Color3.fromRGB(255, 138, 106))
				why.ZIndex = 7; why.BackgroundTransparency = 0.2; why.BackgroundColor3 = Color3.fromRGB(30, 24, 20)
				lk.MouseButton1Click:Connect(function() if WHY[k] then showToast(WHY[k]) end end)
				lk.MouseEnter:Connect(function() show(k, b) end)
				lk.MouseLeave:Connect(function() hide(k) end)
				cards[#cards + 1] = { k = k, dim = dim, lk = lk, why = why }
			end
		end
	end
	-- twice a second while the Build tab is open: what stands (one per kingdom) and what the stock affords
	task.spawn(function()
		while true do
			task.wait(0.5)
			if list.Visible then
				table.clear(BUILT)
				for _, m in ipairs(FS:GetChildren()) do local t = m:GetAttribute("Type") if t and UNIQB[t] then BUILT[t] = (BUILT[t] or 0) + 1 end end
				local R = { g = State:GetAttribute("G") or 0, w = State:GetAttribute("W") or 0, s = State:GetAttribute("S") or 0, f = State:GetAttribute("F") or 0 }
				for _, c in ipairs(cards) do
					local d = CFG.BUILD[c.k]
					local why = (UNIQB[c.k] and (BUILT[c.k] or 0) > 0) and ("Only one " .. UNIQB[c.k] .. " per kingdom") or nil
					local poor = false
					for r, v in pairs(d.cost or {}) do if (R[r] or 0) < v then poor = true end end
					WHY[c.k] = why
					c.lk.Visible = why ~= nil
					c.why.Text = why and "One per kingdom" or ""
					c.dim.Visible = why ~= nil or poor
				end
			end
		end
	end)
end

