-- SITEPICKER: choose where to found the kingdom (game ui/site-picker.js drawPicker: title strip with Turn castle / World map, bottom panel with
-- the map code pills, Random spot, New map, Back, Daily map, Found kingdom, the Map # line and the hint)
local picker
local function b36(n)
	local d, s = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ", ""
	n = math.floor(n)
	repeat local r = n % 36 s = d:sub(r + 1, r + 1) .. s n = n // 36 until n == 0
	return s
end
local function mapCode() local n = State:GetAttribute("MapCode") return (n and n > 0) and ("NX-" .. b36(n)) or "" end
local function fromCode(s)
	local c = string.match(string.upper(tostring(s or "")), "^%s*NX%-([0-9A-Z]+)%s*$")
	if not c or #c > 7 then return nil end
	local n = tonumber(c, 36)
	if n and n > 0 and n < 4294967296 then return n end
	return nil
end
local function openPicker()
	if State:GetAttribute("Founded") or (State:GetAttribute("Wave") or 0) > 0 then return end
	lp:SetAttribute("KingCam", false)
	lp:SetAttribute("Picking", true)
	picker = new("ScreenGui", { Name = "NaranxiaPicker", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, lp.PlayerGui)
	local proot = K.root(picker)
	local ghost = Instance.new("Part")
	ghost.Anchored = true; ghost.CanCollide = false; ghost.CanQuery = false; ghost.Transparency = 0.5; ghost.Color = Color3.fromRGB(90, 220, 90)
	ghost.Size = Vector3.new(80, 2, 80); ghost.Material = Enum.Material.SmoothPlastic; ghost.Parent = workspace
	-- the door side of the castle (Turn castle turns it a quarter turn)
	local door = Instance.new("Part")
	door.Anchored = true; door.CanCollide = false; door.CanQuery = false; door.Transparency = 0.3; door.Color = Color3.fromRGB(240, 205, 115)
	door.Size = Vector3.new(16, 2.4, 6); door.Material = Enum.Material.SmoothPlastic; door.Parent = ghost
	local cp = State:GetAttribute("CastlePos") or Vector3.zero
	local spot = Vector3.new(cp.X, cp.Y, cp.Z)
	local rot = 0
	local PC = { t = spot, yaw = 0, pitch = 0.9, dist = 260, world = false }
	local msgT = "" -- pickMsg: a red line in place of Map # (clipboard, bad site)
	local function place()
		local cf = CFrame.new(spot + Vector3.new(0, 1, 0)) * CFrame.Angles(0, -rot * math.pi / 2, 0)
		ghost.CFrame = cf
		door.CFrame = cf * CFrame.new(0, 0.3, 40)
	end
	place()
	local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include
	local function refreshRp() rp.FilterDescendantsInstances = { workspace:FindFirstChild("VoxelWorld") } end
	refreshRp()
	local function randomSite()
		for _ = 1, 40 do
			local a, r = math.random() * 6.28, math.random() * 500
			local o = Vector3.new(cp.X + math.cos(a) * r, 600, cp.Z + math.sin(a) * r)
			local h = workspace:Raycast(o, Vector3.new(0, -1200, 0), rp)
			if h and h.Normal.Y > 0.95 then spot = h.Position place() PC.t = spot break end
		end
	end

	local UW, UH
	local UIp
	local mapL, hintL, codeA, worldA
	local function setMsg(s) msgT = s or "" end
	-- the code box: Roblox cannot read or write the clipboard, so the code shows in a text box (Ctrl+C / Ctrl+V)
	local function codeBox(text, editable, onDone)
		local old = proot:FindFirstChild("CodeBox") if old then old:Destroy() end
		local pw = math.min(UW - 12, 600)
		local px = (UW - pw) / 2
		local tb = new("TextBox", { Name = "CodeBox", Position = K.U2(px + 8, UH - 50 - 6 - 22 - 22), Size = K.U2(150 * 2 + 5, 18), BackgroundColor3 = hex("12141b"), BorderSizePixel = 0,
			Text = text, PlaceholderText = "NX-...", ClearTextOnFocus = false, TextEditable = true, FontFace = K.PIX, TextSize = 14, TextColor3 = hex("f2e4c4") }, proot)
		new("UIStroke", { Color = hex("c9a24f"), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tb)
		tb:CaptureFocus()
		tb.SelectionStart = 1
		tb.CursorPosition = #tb.Text + 1
		tb.FocusLost:Connect(function(enter)
			if onDone and enter then onDone(tb.Text) end
			tb:Destroy()
		end)
	end
	local function buildUI()
		if UIp then UIp:Destroy() end
		UW, UH = K.UW(proot), 360
		UIp = K.box(proot, 0, 0, UW, UH)
		local pw = math.min(UW - 12, 600)
		local px, ph = (UW - pw) / 2, 50
		local py = UH - ph - 6
		local rw = pw >= 420 and 112 or 0
		-- title strip
		K.panFrame(UIp, px, 5, pw, 22)
		K.icon(UIp, "home", px + 8, 8, 15)
		K.px(UIp, "Choose where to found your kingdom", px + 26, 16, 11, K.KC.gold, { max = pw - (pw >= 300 and 132 or 34) - rw })
		if pw >= 300 then
			local _, _, a = K.plate(UIp, px + pw - 96, 7, 90, 18, PC.world and "Castle view" or "World map", "rest", function()
				PC.world = not PC.world
				if worldA then worldA.text(PC.world and "Castle view" or "World map") end
			end, { icon = "map", sc = 0.8 })
			worldA = a
		end
		if rw > 0 then
			K.plate(UIp, px + pw - 96 - rw, 7, rw - 6, 18, "Turn castle [R]", "rest", function() rot = (rot + 1) % 4 place() setMsg("") end, { icon = "rotate", sc = 0.8 })
		end
		-- bottom panel
		K.panFrame(UIp, px, py, pw, ph)
		local by = py + 7
		local bw = math.min(92, (pw - 24) / 4)
		K.plate(UIp, px + 8, by, bw, 18, "Random spot", "rest", function() randomSite() setMsg("") end, { icon = "dice", sc = 0.85 })
		K.plate(UIp, px + 8 + bw + 5, by, bw, 18, "New map", "rest", function() Cmd:FireServer("newmap") setMsg("") end, { icon = "map", sc = 0.85 })
		K.plate(UIp, px + 8 + (bw + 5) * 2, by, bw, 18, "Back", "rest", function() lp:SetAttribute("PickBack", true) end, { sc = 0.85 })
		if pw >= 560 then
			K.plate(UIp, px + 8 + (bw + 5) * 3, by, bw, 18, "Daily map", "rest", function() Cmd:FireServer("newmap", "daily") setMsg("") end, { icon = "map", sc = 0.85 })
			-- the code of this map: copy it for a friend, paste one to play the same island
			local cw = math.min(150, bw * 1.6)
			local cy = by - 22
			local code = mapCode()
			local _, _, a = K.plate(UIp, px + 8, cy, cw, 16, code ~= "" and "Copy map code" or "New map: then copy its code", "rest", function()
				local c = mapCode()
				if c ~= "" then codeBox(c, false, nil) setMsg("Map code copied") end
			end, { sc = 0.72, dis = code == "" })
			codeA = a
			K.plate(UIp, px + 8 + cw + 5, cy, cw, 16, "Paste map code", "rest", function()
				codeBox("", true, function(s)
					local n = fromCode(s)
					if not n then setMsg("No map code in the clipboard") return end
					Cmd:FireServer("newmap", n)
					setMsg("")
				end)
			end, { sc = 0.72 })
		end
		local sw = math.max(44, math.min(140, pw - 16 - (bw + 5) * (pw >= 560 and 4 or 3)))
		K.bevelBtn(UIp, px + pw - 8 - sw, by - 1, sw, 20, "Found kingdom", "go", function()
			if workspace:GetAttribute("MapBusy") then return end
			Cmd:FireServer("found", spot.X, spot.Z, rot)
		end, { sc = 0.9 })
		mapL = K.T(UIp, "", px + 8, py + 31, 0.8, hex("b59773"), { w = pw - 16 })
		hintL = K.T(UIp, "", px + 8, py + 40, 0.7, hex("b59773"), { w = pw - 16, fit = true })
	end
	buildUI()
	proot:GetAttributeChangedSignal("UW"):Connect(buildUI)
	-- a new island (New map / Daily map / a pasted code): the server rebuilds it, the spot goes back to its castle site
	local function onNewMap()
		refreshRp()
		cp = State:GetAttribute("CastlePos") or cp
		spot = Vector3.new(cp.X, cp.Y, cp.Z)
		PC.t = spot
		place()
		buildUI()
	end
	local mapConn = State:GetAttributeChangedSignal("CastlePos"):Connect(onNewMap)
	-- the picker's camera (game: centred on the chosen spot, seen from the south at about 50 degrees): WASD / arrows move, wheel zooms, Q E or right drag turn;
	-- World map: the same spot seen from high above
	local cam = workspace.CurrentCamera
	local held = {}
	local hover = nil
	local RS2 = game:GetService("RunService")
	RS2:BindToRenderStep("NaranxiaPickerCam", Enum.RenderPriority.Camera.Value + 30, function(dt)
		if not lp:GetAttribute("Picking") then return end
		local mv = Vector3.zero
		local f, r = Vector3.new(-math.sin(PC.yaw), 0, -math.cos(PC.yaw)), Vector3.new(math.cos(PC.yaw), 0, -math.sin(PC.yaw))
		if held.W or held.Up then mv += f end
		if held.S or held.Down then mv -= f end
		if held.D or held.Right then mv += r end
		if held.A or held.Left then mv -= r end
		if held.Q then PC.yaw += dt * 1.6 end
		if held.E then PC.yaw -= dt * 1.6 end
		if held.MouseButton2 then local d = UIS:GetMouseDelta() PC.yaw -= d.X * 0.006 end
		local dist = PC.world and 900 or PC.dist
		local pitch = PC.world and 1.45 or PC.pitch
		PC.t += mv * dt * dist * 0.9
		local cp2 = math.cos(pitch)
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 42
		cam.CFrame = CFrame.lookAt(PC.t + Vector3.new(math.sin(PC.yaw) * cp2 * dist, math.sin(pitch) * dist, math.cos(PC.yaw) * cp2 * dist), PC.t)
		-- the line under the buttons: message, or what the site under the mouse is worth, or the map number
		if mapL then
			local ml = UIS:GetMouseLocation()
			local ray = cam:ViewportPointToRay(ml.X, ml.Y)
			local h = workspace:Raycast(ray.Origin, ray.Direction * 3000, rp)
			hover = h and { ok = h.Normal.Y > 0.95 and not (h.Instance.Color.B > h.Instance.Color.R * 1.3 and h.Instance.Color.B > h.Instance.Color.G) } or nil
			if workspace:GetAttribute("MapBusy") then
				mapL.Text = "Generating the island..." mapL.TextColor3 = hex("b59773")
			elseif msgT ~= "" then
				mapL.Text = msgT mapL.TextColor3 = hex("ff9a9a")
			elseif hover then
				mapL.Text = hover.ok and "Good site - click to place your castle here" or "Not suitable: needs dry, gentle land away from the edge"
				mapL.TextColor3 = hover.ok and hex("9ff0b0") or hex("b59773")
			else
				mapL.Text = "Map #" .. tostring(workspace:GetAttribute("MapNum") or State:GetAttribute("Seed") or "") mapL.TextColor3 = hex("b59773")
			end
			hintL.Text = PC.world and "Left drag: move   Right drag: rotate   Wheel: zoom" or "Click to place the castle  -  drag / WASD: move   Right drag: rotate   Wheel: zoom"
		end
	end)
	local keyConn = UIS.InputBegan:Connect(function(io, gpe)
		if gpe then return end
		if io.UserInputType == Enum.UserInputType.MouseButton2 then held.MouseButton2 = true UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition return end
		if io.KeyCode == Enum.KeyCode.R then rot = (rot + 1) % 4 place() setMsg("") end
		if io.KeyCode then held[io.KeyCode.Name] = true end
	end)
	local keyUp = UIS.InputEnded:Connect(function(io)
		if io.UserInputType == Enum.UserInputType.MouseButton2 then held.MouseButton2 = nil UIS.MouseBehavior = Enum.MouseBehavior.Default return end
		if io.KeyCode then held[io.KeyCode.Name] = nil end
	end)
	local wheel = UIS.InputChanged:Connect(function(io, gpe)
		if not gpe and io.UserInputType == Enum.UserInputType.MouseWheel then PC.dist = math.clamp(PC.dist * (io.Position.Z > 0 and 0.88 or 1.14), 110, 700) end
	end)
	local conn = UIS.InputBegan:Connect(function(io, gpe)
		if gpe or io.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local ml = UIS:GetMouseLocation()
		local r = workspace.CurrentCamera:ViewportPointToRay(ml.X, ml.Y)
		local h = workspace:Raycast(r.Origin, r.Direction * 3000, rp)
		if h then spot = h.Position place() setMsg("") end
	end)
	local function teardown()
		conn:Disconnect(); RS2:UnbindFromRenderStep("NaranxiaPickerCam"); keyConn:Disconnect(); keyUp:Disconnect(); wheel:Disconnect(); mapConn:Disconnect()
		ghost:Destroy(); picker:Destroy(); picker = nil
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		cam.CameraType = Enum.CameraType.Custom; cam.FieldOfView = 70
		lp:SetAttribute("Picking", false)
	end
	local done, back
	done = State:GetAttributeChangedSignal("Founded"):Connect(function()
		if not State:GetAttribute("Founded") then return end
		done:Disconnect(); back:Disconnect()
		teardown()
		lp:SetAttribute("KingCam", true)
	end)
	-- Back: return to the title (the same fresh title and cinematic as Quit to title of the game menu)
	lp:SetAttribute("PickBack", false)
	back = lp:GetAttributeChangedSignal("PickBack"):Connect(function()
		if not lp:GetAttribute("PickBack") then return end
		lp:SetAttribute("PickBack", false)
		done:Disconnect(); back:Disconnect()
		teardown()
		local ps = lp:FindFirstChild("PlayerScripts")
		local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
		local tpl, ts = SPS:FindFirstChild("NaranxiaTitle"), SPS:FindFirstChild("NaranxiaTitleScene")
		if not (ps and tpl) then return end
		-- the windows hidden while picking come back (they hide themselves on the title), the HUD stays off
		for g in pairs(HIDDENBYPICK) do if g.Parent and g.Name ~= "NaranxiaHUD" then g.Enabled = true end end
		lp:SetAttribute("Title", true)
		local old2 = ps:FindFirstChild("NaranxiaTitleScene")
		if old2 then old2:Destroy() end
		if ts then ts:Clone().Parent = ps end
		gui:Destroy()
		tpl:Clone().Parent = ps
		script:Destroy()
	end)
end
lp:GetAttributeChangedSignal("Title"):Connect(function() if not lp:GetAttribute("Title") then task.wait(0.3) openPicker() end end)
