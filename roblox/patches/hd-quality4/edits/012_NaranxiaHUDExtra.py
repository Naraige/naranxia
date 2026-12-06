SCRIPT = 'NaranxiaHUDExtra'
WHY = 'Each leftover piece is right in the heroes\' game or off: the old game-over panel is off (it showed under the results: the "Defeat" overlap); the minimap, its plates, the boss bar and the world map are the battle\'s only (they showed in the lobby); the boss bar sits right under the top bar (it was drawn over the banner); the minimap and the world map show the hero as a white square instead of a top-view frame, the world map no longer says "Click to jump there" and closes on a click; achievements: only the heroes\' ones, in the battle; the F10 test panel opens in Studio only (its buttons did nothing elsewhere); minimap plates wear the pixel icon set.'
TEST = 'Lobby: no minimap, no boss bar. Battle: minimap with a white square for you, M opens the map (legend Castle / Zombie portal / You). Castle falls: one results panel only.'
EDITS = [
 ('rim(view, Color3.fromRGB(80, 120, 255), 2)\n', 'rim(view, Color3.fromRGB(80, 120, 255), 2)\nview.Visible = false -- hd-quality4: no top view to frame: the hero is the white square\n'),
 ('\trequire(game.ReplicatedStorage:WaitForChild("NaranxiaIcons")).label(b, d[1], UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24))\n',
  '\t-- hd-quality4: the pixel icon set (NaranxiaIconSet); the old pictures stay as the fallback\n'
  '\tlocal okI, IS = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaIconSet", 5)) end)\n'
  '\tlocal nid = ({ zoomIn = "zoom_in", zoomOut = "zoom_out", rotL = "turn_left", rotR = "turn_right" })[d[1]]\n'
  '\tif okI and type(IS) == "table" and type(IS.draw) == "function" and IS.has(nid) then IS.draw(b, nid, { pos = UDim2.new(0.5, -13, 0.5, -13), size = UDim2.new(0, 26, 0, 26), z = 2 })\n'
  '\telse require(game.ReplicatedStorage:WaitForChild("NaranxiaIcons")).label(b, d[1], UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24)) end\n'),
 ('mapB = mbtn(116, 40, 112, 36, "  Map", function()', 'mapB = mbtn(116, 40, 112, 36, "  Map [M]", function()'),
 ('\tmm.Visible = not title; zoomRow.Visible = not title\n\tif title then return end\n',
  '\t-- hd-quality4: the minimap is the battle\'s (there is no island to show in the lobby)\n'
  '\tlocal show = not title and lp:GetAttribute("InGame") == true\n'
  '\tmm.Visible = show; zoomRow.Visible = show\n'
  '\tif not show then return end\n'
  '\tlocal hid = lp:GetAttribute("HeroId") or 0\n'),
 ('\tput(FU, function(m, x, y) dot(x, y, 4, m:GetAttribute("Team") == "player" and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(220, 50, 50)) end)',
  '\tput(FU, function(m, x, y)\n'
  '\t\tif hid ~= 0 and m:GetAttribute("Id") == hid then dot(x, y, 8, Color3.new(1, 1, 1)) -- the hero himself\n'
  '\t\telse dot(x, y, 4, m:GetAttribute("Team") == "player" and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(220, 50, 50)) end\n'
  '\tend)'),
 ('local bb = new("Frame", { Position = UDim2.new(0.5, -230, 0, 148), Size = UDim2.new(0, 460, 0, 40),', 'local bb = new("Frame", { Position = UDim2.new(0.5, -230, 0, 54), Size = UDim2.new(0, 460, 0, 40), -- hd-quality4: NaranxiaUI.hudLayout bossY\n\t'),
 ('\tbb.Visible = name ~= "" and not lp:GetAttribute("Title")\n', '\tbb.Visible = name ~= "" and not lp:GetAttribute("Title") and lp:GetAttribute("InGame") == true\n'),
 ('Fx.OnClientEvent:Connect(function(kind, name, desc) if kind == "ach" then table.insert(tq, { name, desc }) showNext() end end)',
  'Fx.OnClientEvent:Connect(function(kind, name, desc)\n'
  '\tif kind ~= "ach" then return end\n'
  '\t-- hd-quality4: only the achievements of the heroes\' game (NaranxiaCatalog.ACHIEVEMENTS), and only for a hero in the battle\n'
  '\t-- (the server still gives the old ones when the steward builds a house)\n'
  '\tlocal okC, CAT = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaCatalog", 5)) end)\n'
  '\tlocal a = okC and type(CAT) == "table" and CAT.ACH_BY_NAME and CAT.ACH_BY_NAME[name]\n'
  '\tif not a or lp:GetAttribute("InGame") ~= true then return end\n'
  '\ttable.insert(tq, { name, a[3] })\n'
  '\tNUI.snd("fanfare")\n'
  '\tshowNext()\n'
  'end)'),
 ('\tlocal over = State:GetAttribute("Phase") == "over"\n\tgo.Visible = over and not lp:GetAttribute("Title")\n',
  '\t-- hd-quality4: off. The heroes\' game has its own results (NaranxiaBattleHUD); this panel showed under them.\n'
  '\tgo.Visible = false\n'),
 ('\tif io.KeyCode == Enum.KeyCode.F10 and not lp:GetAttribute("Title") then\n',
  '\tif io.KeyCode == Enum.KeyCode.F10 and not lp:GetAttribute("Title") then\n'
  '\t\tif not RunS:IsStudio() then return end -- hd-quality4: the server answers the test tools in Studio only\n'),
 ('\t\tveil.MouseButton1Click:Connect(function() end)\n', '\t\tveil.MouseButton1Click:Connect(function() lp:SetAttribute("WorldMap", false) end) -- hd-quality4: a click beside the map closes it\n'),
 ('for _, e in ipairs({ { "Spawn", K.hex("a050e6") }, { "Your base", K.hex("e8c45a") } }) do', 'for _, e in ipairs({ { "Zombie portal", K.hex("a050e6") }, { "Castle", K.hex("e8c45a") }, { "You", K.hex("ffffff") } }) do'),
 ('\t\timg.MouseButton1Click:Connect(function()\n\t\t\t-- the GUI ignores the top inset, like the pointer position\n',
  '\t\t-- hd-quality4: the hero himself, a white square over everything\n'
  '\t\tdo\n'
  '\t\t\tlocal hid = lp:GetAttribute("HeroId") or 0\n'
  '\t\t\tif hid ~= 0 then for _, m in ipairs(FU:GetChildren()) do if m:IsA("Model") and m:GetAttribute("Id") == hid then mark(m:GetPivot().Position, 5, Color3.new(1, 1, 1)) end end end\n'
  '\t\tend\n'
  '\t\timg.MouseButton1Click:Connect(function()\n'
  '\t\t\tif true then lp:SetAttribute("WorldMap", false) return end -- hd-quality4: a hero walks there himself: a click only closes the map\n'
  '\t\t\t-- the GUI ignores the top inset, like the pointer position\n'),
 ('K.T(holder, "Map #" .. tostring(State:GetAttribute("Seed") or 0) .. "   Click to jump there",', 'K.T(holder, "You are the white square.   M or Backspace: close",'),
 ('\t\twg.Enabled = lp:GetAttribute("WorldMap") == true and not lp:GetAttribute("Title")\n',
  '\t\t-- hd-quality4: the world map is the battle\'s\n'
  '\t\tif lp:GetAttribute("WorldMap") == true and lp:GetAttribute("InGame") ~= true then lp:SetAttribute("WorldMap", false) return end\n'
  '\t\twg.Enabled = lp:GetAttribute("WorldMap") == true and not lp:GetAttribute("Title")\n'),
 ('\tlp:GetAttributeChangedSignal("WorldMap"):Connect(sync)\n\troot:GetAttributeChangedSignal("UW"):Connect(function() if wg.Enabled then build() end end)\n',
  '\tlp:GetAttributeChangedSignal("WorldMap"):Connect(sync)\n'
  '\tlp:GetAttributeChangedSignal("InGame"):Connect(function() if lp:GetAttribute("WorldMap") then sync() end end)\n'
  '\troot:GetAttributeChangedSignal("UW"):Connect(function() if wg.Enabled then build() end end)\n'),
]
