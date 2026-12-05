-- BUILDCATS: the game's build menu (ui/build-catalog.js BCATS): the Build tab opens on category cards (Defense, Economy, Town, Land, Siege, each with
-- its building's icon), a category shows its buildings and a Back card; Backspace steps back out of a category. Building keys work from anywhere.
do
	local CATS = {
		{ "def", "Defense", "tower", { wall = 1, gate = 1, gate2 = 1, tower = 1, tower1 = 1, torch = 1, beacon = 1, sappers = 1, spike = 1, spikes = 1, tar = 1, net = 1, lighthouse = 1, magetower = 1 } },
		{ "eco", "Economy", "farm", { farm = 1, forester = 1, storage = 1, market = 1, granary = 1, orchard = 1, port = 1, sawmill = 1, mine = 1, mill = 1, well = 1, bakery = 1, embassy = 1 } },
		{ "town", "Town", "house", {} },
		{ "land", "Land", "raise", { raise = 1, dig = 1, ramp = 1, terra_raise = 1, terra_lower = 1 } },
		{ "siege", "Siege", "ballista", { ballista = 1, trebuchet = 1 } },
	}
	local items = {}
	for t, l in pairs(BHK or {}) do items[#items + 1] = { l.Parent, t } end
	for k, b in pairs(TRAPB or {}) do items[#items + 1] = { b, k } end
	-- what no category names goes to Town, like the game's town list (house, barracks, guild, academy, tavern...)
	local catOf = {}
	for _, it in ipairs(items) do
		local c = "town"
		for _, C in ipairs(CATS) do if C[4][it[2]] then c = C[1] end end
		catOf[it[1]] = c
	end
	local catBtns = {}
	local back = button(list, UDim2.new(), UDim2.new(0, 84, 1, -12), "Back", 14, Color3.fromRGB(58, 62, 76))
	back.LayoutOrder = -100
	NUI.skinPlate(back)
	function BCATSET(c)
		BCAT = c
		for _, it in ipairs(items) do it[1].Visible = c ~= nil and catOf[it[1]] == c end
		for _, cb in ipairs(catBtns) do cb.b.Visible = c == nil and cb.n > 0 end
		back.Visible = c ~= nil
		list.CanvasPosition = Vector2.zero
	end
	back.MouseButton1Click:Connect(function() BCATSET(nil) end)
	for i, C in ipairs(CATS) do
		local n = 0
		for _, it in ipairs(items) do if catOf[it[1]] == C[1] then n += 1 end end
		local b = button(list, UDim2.new(), UDim2.new(0, 84, 1, -12), "", 13, Color3.fromRGB(222, 206, 170))
		b.LayoutOrder = -50 + i
		local st = b:FindFirstChildWhichIsA("UIStroke") if st then st.Color = Color3.fromRGB(120, 96, 56) st.Transparency = 0 st.Thickness = 2 end
		local inner = Instance.new("Frame"); inner.BackgroundColor3 = Color3.fromRGB(196, 178, 140); inner.BorderSizePixel = 0; inner.Position = UDim2.new(0, 5, 0, 5); inner.Size = UDim2.new(1, -10, 1, -30); inner.Parent = b
		ICONS.label(inner, C[3], UDim2.new(0.1, 0, 0.06, 0), UDim2.new(0.8, 0, 0.88, 0))
		label(b, UDim2.new(0, 4, 1, -22), UDim2.new(1, -8, 0, 18), C[2], 12, Color3.fromRGB(70, 50, 26))
		b.MouseButton1Click:Connect(function() BCATSET(C[1]) end)
		catBtns[#catBtns + 1] = { b = b, n = n }
	end
	BCATSET(nil)
end
