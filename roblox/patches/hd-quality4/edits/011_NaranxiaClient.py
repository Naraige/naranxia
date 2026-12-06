SCRIPT = 'NaranxiaClient'
WHY = 'HUD parts only. Toasts: the kingdom\'s bookkeeping (gold, wood, stone, food, research, caravans) is dropped, the world\'s news stays in the battle, good news is green, and the toast sits where NaranxiaUI.hudLayout says (it was drawn over the class card in the lobby and over the ability bar on a tall window). Banners only in the battle, lower (clear of the boss bar and the arrow). Top bar plates wear the pixel icon set and the sound plate follows the one mute state. Autosave and pause-when-away never fire in the heroes\' game. Stale help text gone.'
TEST = 'Lobby during a battle: no WAVE banner, no "+20 food". Battle: "A house was destroyed" over the ability bar; a boss wave: banner under the boss bar and the arrow.'
EDITS = [
 # top bar plates: the pixel icon set
 ('\tlocal l = ic and ICONS.label(b, ic, UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24))\n\treturn b, l\nend\n',
  '\t-- hd-quality4: the plates wear the pixel icon set (NaranxiaIconSet); the old pictures stay as the fallback\n'
  '\tif HICS == nil then\n'
  '\t\tlocal okI, vI = pcall(function() return require(game.ReplicatedStorage:WaitForChild("NaranxiaIconSet", 5)) end)\n'
  '\t\tHICS = (okI and type(vI) == "table" and type(vI.draw) == "function") and vI or false\n'
  '\t\tHICONS = { army = "guide" }\n'
  '\tend\n'
  '\tlocal l\n'
  '\tif ic and HICS and HICS.has(HICONS[ic] or ic) then l = HICS.draw(b, HICONS[ic] or ic, { pos = UDim2.new(0.5, -13, 0.5, -13), size = UDim2.new(0, 26, 0, 26), z = 2 })\n'
  '\telseif ic then l = ICONS.label(b, ic, UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24)) end\n'
  '\treturn b, l\nend\n'
  '-- the icon of a plate, whichever set drew it\n'
  'function HICONSET(l, name)\n'
  '\tif not l then return end\n'
  '\tif l.ClassName == "Frame" then if HICS and HICS.has(name) then HICS.set(l, name) end else ICONS.set(l, name) end\n'
  'end\n'),
 ('\tICONS.set(sndI, MUTED and "mute" or "sound")\nend)\n',
  '\tHICONSET(sndI, MUTED and "mute" or "sound")\nend)\n'
  '-- hd-quality4: one mute state (SoundService\'s attribute Muted): the plate follows the game menu\'s and the title\'s switch too\n'
  'game:GetService("SoundService"):GetAttributeChangedSignal("Muted"):Connect(function()\n'
  '\tMUTED = game:GetService("SoundService"):GetAttribute("Muted") == true\n'
  '\tHICONSET(sndI, MUTED and "mute" or "sound")\n'
  'end)\n'),
 ('\t\t\tICONS.set(sndI, MUTED and "mute" or "sound")\n\t\telseif a == "idle" then', '\t\t\tHICONSET(sndI, MUTED and "mute" or "sound")\n\t\telseif a == "idle" then'),
 ('ICONS.set(pauseI, State:GetAttribute("Paused") and "play" or "pause")', 'HICONSET(pauseI, State:GetAttribute("Paused") and "play" or "pause")'),
 # banners: lower, in the battle only
 ('local ban = label(gui, UDim2.new(0.5, -450, 0, 140), UDim2.new(0, 900, 0, 66), "", 40, GOLD)', 'local ban = label(gui, UDim2.new(0.5, -450, 0, 172), UDim2.new(0, 900, 0, 66), "", 40, GOLD) -- hd-quality4: NaranxiaUI.hudLayout bannerY'),
 ('local ban2 = label(gui, UDim2.new(0.5, -400, 0, 212), UDim2.new(0, 800, 0, 30), "", 20)', 'local ban2 = label(gui, UDim2.new(0.5, -400, 0, 244), UDim2.new(0, 800, 0, 30), "", 20)'),
 ('\ta, b = a or "", b or ""\n',
  '\ta, b = a or "", b or ""\n'
  '\t-- hd-quality4: the battle\'s banners are for the heroes in the battle (the lobby reads the portal); the ring race pays the rider coins\n'
  '\tif HERO and lp:GetAttribute("InGame") ~= true then ban.Text, ban2.Text = "", "" banT = 0 return end\n'
  '\tif a == "RING RACE WON" then b = "" end\n'),
 ('local function showToast(a) toast.Text = a; toastT = 3 * (lp:GetAttribute("P_msgk") or 1) end -- Messages stay: Short, Normal, Long\n',
  '-- hd-quality4: the heroes\' game shows what a hero can use. The kingdom\'s bookkeeping is the steward\'s and is dropped (HERODROP); the\n'
  '-- world\'s news is for the heroes in the battle only (HEROWORLD); "the dead" are "zombies" as on every screen; good news is green.\n'
  'HERODROP = { " gold", " wood", " stone", " food", "^The scholars begin", "^A hunter falls", "^Heavy losses", "caravan", "^Tribute", "^Four towers", "^Wall catapult",\n'
  '\t"^Rule of the day", "^The kingdom is founded", "^King level %d", "^Talent: ", "^Your kingdom is back", "^Wave called early", "^Ruins explored" }\n'
  'HEROWORLD = { "joins the battle", "^Night falls", "^Dawn", "^BLOOD MOON", "^WOLF PACK", "^ECLIPSE", "^A RESPITE", "^Crows", "^The dragon falls", "was destroyed$",\n'
  '\t"^The wave comes", "^The castle is badly hurt" }\n'
  'local function showToast(a, good)\n'
  '\tif HERO and type(a) == "string" then\n'
  '\t\ta = string.gsub(a, ", but relics fall.*$", "!")\n'
  '\t\ta = string.gsub(a, ", 40 gold when it is beaten", "!")\n'
  '\t\tif not string.find(a, "dragon gold") then for _, p in ipairs(HERODROP) do if string.find(a, p) then return end end end\n'
  '\t\tif lp:GetAttribute("InGame") ~= true then for _, p in ipairs(HEROWORLD) do if string.find(a, p) then return end end end\n'
  '\t\ta = string.gsub(string.gsub(a, "^Your (.+) was destroyed$", "A %1 was destroyed"), "the dead grow", "the zombies grow")\n'
  '\tend\n'
  '\ttoast.Text = a; toastT = 3 * (lp:GetAttribute("P_msgk") or 1) -- Messages stay: Short, Normal, Long\n'
  '\ttoast.TextColor3 = good and Color3.fromRGB(150, 230, 140) or Color3.fromRGB(255, 230, 160)\n'
  'end\n'
  '-- the toast sits over the ability bar in the battle and under the top bar in the lobby (NaranxiaUI.hudLayout), whatever the window\n'
  'do\n'
  '\tlocal function place()\n'
  '\t\tlocal a = gui.AbsoluteSize\n'
  '\t\tif a.Y < 1 then return end\n'
  '\t\tlocal L = NUI.hudLayout(a.X, a.Y)\n'
  '\t\ttoast.Position = UDim2.new(0.5, -300, 0, (lp:GetAttribute("InGame") == true) and L.toastY or L.lobbyToastY)\n'
  '\tend\n'
  '\tgui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)\n'
  '\tlp:GetAttributeChangedSignal("InGame"):Connect(function()\n'
  '\t\tplace()\n'
  '\t\tif lp:GetAttribute("InGame") ~= true then ban.Text, ban2.Text = "", "" end\n'
  '\tend)\n'
  '\tplace()\n'
  'end\n'),
 ('\telseif kind == "msg" then showToast(LG.fill(a, b, ...))\n', '\telseif kind == "msg" then showToast(LG.fill(a, b, ...))\n\telseif kind == "ok" then showToast(LG.fill(a, b, ...), true) -- hd-quality4: good news (NaranxiaProfile)\n'),
 ('toast.TextStrokeTransparency = 0.3\n', 'toast.TextStrokeTransparency = 0.3\ntoast.ZIndex = 50 -- hd-quality4: over every panel of this HUD (the dragon\'s skills, the test panel): a refusal is read where the player looks\n'),
 # stale help strip (never shown in the heroes' game)
 ('"Keys walk the King, left click to strike, hold right click to turn the view. Build menu: top view", 15,', '"", 15,'),
 ('help.Text = "Keys walk your hero, left click strikes, right-drag turns the view, 1-9 use abilities. Lobby stands: keys 1-4"', 'help.Text = "Keys walk your hero, hold left click to strike, right-drag turns the view, 1 to 4 use your abilities"'),
 # options that have no meaning for a hero never fire
 ('\t\tif NP.get("ap") and solo() and inGame()', '\t\tif not HERO and NP.get("ap") and solo() and inGame()'),
 ('\t\t\tif not NP.get("as") or not inGame() then last = os.clock()', '\t\t\tif HERO or not NP.get("as") or not inGame() then last = os.clock()'),
 ('\t\t\tif inGame() and State:GetAttribute("Started") and not State:GetAttribute("Paused") then\n\t\t\t\tlocal rm = NP.get("rmd")',
  '\t\t\tif inGame() and State:GetAttribute("Started") and not State:GetAttribute("Paused") and (not HERO or lp:GetAttribute("InGame") == true) then\n\t\t\t\tlocal rm = NP.get("rmd")'),
 ('showToast("The castle is below half its strength")', 'showToast("The castle is badly hurt: go and help!")'),
]
