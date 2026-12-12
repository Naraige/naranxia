-- RPGear (client): the gear every character wears (attribute Gear: weapon, shield, armour; RPItems), drawn on each client and
-- welded to the rig. Weapons stay put away outside the throne hour's fights (doc: a sword at the left hip, an axe in the belt,
-- polearms and lances on the back), the shield hangs on the back in its owner's colours, armour is worn the Minecraft way:
-- plates a little larger than the limbs. Only characters near the camera wear their gear (cheap for 200 players).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local CS = game:GetService("CollectionService")
local RP = RS:WaitForChild("RP")
local ITEMS = require(RP:WaitForChild("RPItems"))
local W3 = require(RP:WaitForChild("RPWeapons"))
local NEAR, FAR = 110, 140
local worn = {} -- character -> { json, model }

local function hx(h) return Color3.fromHex(h) end
local function weld(model, to)
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, false
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = to, p
			w.Parent = p
		end
	end
end
local function box(parent, part, size, offset, col, mat)
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = part.CFrame * offset
	p.Color = col
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- a piece of gear built at the origin, scaled, then moved onto the body
local function place(model, s, cf)
	model.WorldPivot = CFrame.new()
	if s ~= 1 then model:ScaleTo(s) end
	model:PivotTo(cf)
end

local POLE = { spear = true, halberd = true, lance = true, staff = true, warhammer = true }
local function weapon(root, char, it)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	local m = W3.weapon(root, CFrame.new(), it.model)
	local arm = char:FindFirstChild("Right Arm")
	if char:GetAttribute("Drawn") and arm then
		-- in hand during the throne hour's fights: the grip in the fist, the blade forward
		place(m, 0.62, arm.CFrame * CFrame.new(0, -arm.Size.Y / 2 - 0.1, -0.15) * CFrame.Angles(math.rad(-90), 0, 0))
		weld(m, arm)
		return
	end
	if POLE[it.model] or it.model == "battleaxe" then
		-- on the back, slanting, the head over the right shoulder
		place(m, 0.62, torso.CFrame * CFrame.new(-0.25, -1.55, 0.5) * CFrame.Angles(0, 0, math.rad(-28)))
	else
		-- at the left hip, hilt forward and up, blade down and back
		place(m, 0.62, torso.CFrame * CFrame.new(-0.78, -0.35, -0.05) * CFrame.Angles(math.rad(150), 0, 0))
	end
	weld(m, torso)
end
local function shield(root, char, plr)
	local torso = char:FindFirstChild("Torso")
	if not torso then return end
	-- the owner's colours: his faction's when he has one, otherwise plain blue and gold
	local ok, fc = pcall(HttpService.JSONDecode, HttpService, plr:GetAttribute("FactionColours") or "")
	if not ok or type(fc) ~= "table" or not fc.c1 then fc = { c1 = "2a4a8a", c2 = "e2b43c", pat = "pale" } end
	local H = W3.HERALD
	W3.HERALD = nil
	local m = W3.shield(root, CFrame.new(), "heater", hx(fc.c1), hx(fc.c2), fc.pat)
	W3.HERALD = H
	CS:RemoveTag(m, "HeraldryShield")
	local arm = char:FindFirstChild("Left Arm")
	if char:GetAttribute("Drawn") and arm then
		-- on the left arm during the fights, facing forward
		place(m, 0.75, arm.CFrame * CFrame.new(-0.62, -0.2, -0.1) * CFrame.Angles(0, -math.pi / 2, 0))
		weld(m, arm)
		return
	end
	place(m, 0.75, torso.CFrame * CFrame.new(0, -1.0, 0.42) * CFrame.Angles(0, math.pi, 0))
	weld(m, torso)
end
local function armour(root, char, it)
	local c, d, l = hx(it.c), hx(it.d), hx(it.l)
	local trim = it.trim and hx(it.trim) or d
	local metal = it.id ~= "leather"
	local mat = Enum.Material.SmoothPlastic
	local head, torso = char:FindFirstChild("Head"), char:FindFirstChild("Torso")
	local parts = {}
	local function add(part, size, off, col)
		if not part then return end
		local p = box(root, part, size, off, col, mat)
		parts[#parts + 1] = { p, part }
	end
	-- helm
	if head then
		local hs = head.Size
		if it.helm == "cap" then
			add(head, Vector3.new(hs.X + 0.1, hs.Y * 0.4, hs.Z + 0.1), CFrame.new(0, hs.Y * 0.32, 0), c)
		elseif it.helm == "coif" then
			add(head, Vector3.new(hs.X + 0.1, hs.Y * 0.3, hs.Z + 0.1), CFrame.new(0, hs.Y * 0.37, 0), c)
			add(head, Vector3.new(hs.X + 0.1, hs.Y + 0.05, hs.Z * 0.4), CFrame.new(0, 0, hs.Z * 0.32), c)
			add(head, Vector3.new(hs.X * 0.18, hs.Y + 0.05, hs.Z + 0.1), CFrame.new(hs.X * 0.43, 0, 0), c)
			add(head, Vector3.new(hs.X * 0.18, hs.Y + 0.05, hs.Z + 0.1), CFrame.new(-hs.X * 0.43, 0, 0), c)
		else
			add(head, hs + Vector3.new(0.12, 0.12, 0.12), CFrame.new(), c)
			add(head, Vector3.new(hs.X * 0.8, 0.12, 0.06), CFrame.new(0, hs.Y * 0.08, -hs.Z / 2 - 0.08), hx("15141a"))
			add(head, Vector3.new(0.12, hs.Y * 0.6, 0.06), CFrame.new(0, -hs.Y * 0.15, -hs.Z / 2 - 0.08), l)
			if it.helm == "crown" then
				for _, x in ipairs({ -0.45, -0.15, 0.15, 0.45 }) do add(head, Vector3.new(0.16, 0.22, 0.16), CFrame.new(x * hs.X, hs.Y / 2 + 0.14, -hs.Z * 0.42), trim) end
				add(head, Vector3.new(hs.X + 0.14, 0.12, hs.Z + 0.14), CFrame.new(0, hs.Y / 2 - 0.02, 0), trim)
			end
		end
	end
	-- chest, with a belt and a ridge
	if torso then
		local ts = torso.Size
		add(torso, ts + Vector3.new(0.12, 0.06, 0.14), CFrame.new(0, 0.02, 0), c)
		add(torso, Vector3.new(ts.X + 0.16, 0.18, ts.Z + 0.18), CFrame.new(0, -ts.Y * 0.32, 0), metal and trim or d)
		add(torso, Vector3.new(0.12, ts.Y * 0.5, 0.06), CFrame.new(0, ts.Y * 0.08, -ts.Z / 2 - 0.08), l)
	end
	-- pauldrons and bracers on the arms, greaves and boots on the legs
	for _, n in ipairs({ "Right Arm", "Left Arm" }) do
		local a = char:FindFirstChild(n)
		if a then
			local s = a.Size
			add(a, Vector3.new(s.X + 0.14, s.Y * 0.32, s.Z + 0.14), CFrame.new(0, s.Y * 0.34, 0), c)
			add(a, Vector3.new(s.X + 0.1, s.Y * 0.28, s.Z + 0.1), CFrame.new(0, -s.Y * 0.22, 0), metal and d or c)
		end
	end
	for _, n in ipairs({ "Right Leg", "Left Leg" }) do
		local g = char:FindFirstChild(n)
		if g then
			local s = g.Size
			add(g, Vector3.new(s.X + 0.1, s.Y * 0.55, s.Z + 0.12), CFrame.new(0, -s.Y * 0.22, 0), c)
			add(g, Vector3.new(s.X + 0.12, s.Y * 0.14, s.Z + 0.16), CFrame.new(0, -s.Y * 0.43, -0.02), d)
		end
	end
	for _, q in ipairs(parts) do
		local p, part = q[1], q[2]
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = part, p
		w.Parent = p
	end
end

local function undress(char)
	local w = worn[char]
	if w then worn[char] = nil; if w.model then w.model:Destroy() end end
end
-- the leader of the reigning faction wears a gold crown over whatever he has on his head
local function crown(root, char)
	local head = char:FindFirstChild("Head")
	if not head then return end
	local hs, gold, ruby = head.Size, hx("f2c84b"), hx("b8202a")
	local parts = {}
	parts[#parts + 1] = box(root, head, Vector3.new(hs.X + 0.2, 0.18, hs.Z + 0.2), CFrame.new(0, hs.Y / 2 + 0.16, 0), gold, Enum.Material.Metal)
	for _, x in ipairs({ -0.42, 0, 0.42 }) do
		for _, z in ipairs({ -0.42, 0.42 }) do parts[#parts + 1] = box(root, head, Vector3.new(0.18, 0.26, 0.18), CFrame.new(x * hs.X, hs.Y / 2 + 0.36, z * hs.Z), gold, Enum.Material.Metal) end
	end
	parts[#parts + 1] = box(root, head, Vector3.new(0.14, 0.14, 0.06), CFrame.new(0, hs.Y / 2 + 0.16, -hs.Z / 2 - 0.11), ruby)
	for _, p in ipairs(parts) do
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, false, true, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, p
		w.Parent = p
	end
end
-- what decides a character's look: his gear, what he tries on at the merchant (only on his own screen), a drawn weapon,
-- his faction's colours, the crown
local lp = Players.LocalPlayer
local function keyOf(plr, char)
	return tostring(plr:GetAttribute("Gear")) .. "|" .. tostring(plr == lp and plr:GetAttribute("TryOn") or "") .. "|" .. tostring(char:GetAttribute("Drawn"))
		.. "|" .. tostring(plr:GetAttribute("FactionColours")) .. "|" .. tostring(plr:GetAttribute("Crowned"))
end
local function dress(plr, char)
	local json = plr:GetAttribute("Gear")
	if type(json) ~= "string" then return end
	local key = keyOf(plr, char)
	local w = worn[char]
	if w and w.json == key then return end
	undress(char)
	for _, n in ipairs({ "Head", "Torso" }) do if not char:FindFirstChild(n) then return end end
	local ok, gear = pcall(HttpService.JSONDecode, HttpService, json)
	if not ok or type(gear) ~= "table" then return end
	local try = plr == lp and ITEMS.byId[plr:GetAttribute("TryOn") or ""]
	if try then gear[try.kind] = try.id end
	local root = Instance.new("Model")
	root.Name = "Gear"
	local function try(kind, fn)
		local it = ITEMS.byId[gear[kind] or ""]
		if it and it.kind == kind then local okk, err = pcall(fn, root, char, it, plr); if not okk then warn("gear " .. kind .. ": " .. tostring(err)) end end
	end
	try("armour", armour)
	try("weapon", weapon)
	if gear.shield then pcall(shield, root, char, plr) end
	if plr:GetAttribute("Crowned") then pcall(crown, root, char) end
	root.Parent = char
	worn[char] = { json = key, model = root }
end

-- near characters wear their gear; far ones take it off
task.spawn(function()
	while true do
		local cam = workspace.CurrentCamera
		local here = cam and cam.CFrame.Position or Vector3.zero
		for _, plr in ipairs(Players:GetPlayers()) do
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root then
				local d = (root.Position - here).Magnitude
				if d < NEAR then dress(plr, char) elseif d > FAR then undress(char) end
			end
		end
		for char in pairs(worn) do if not char.Parent then worn[char] = nil end end
		task.wait(0.5)
	end
end)
local function hook(plr)
	local function again() if plr.Character then dress(plr, plr.Character) end end
	for _, a in ipairs({ "Gear", "TryOn", "FactionColours", "Crowned" }) do plr:GetAttributeChangedSignal(a):Connect(again) end
	plr.CharacterAdded:Connect(function(char) char:GetAttributeChangedSignal("Drawn"):Connect(again) end)
	if plr.Character then plr.Character:GetAttributeChangedSignal("Drawn"):Connect(again) end
	plr.CharacterRemoving:Connect(undress)
end
for _, plr in ipairs(Players:GetPlayers()) do hook(plr) end
Players.PlayerAdded:Connect(hook)

