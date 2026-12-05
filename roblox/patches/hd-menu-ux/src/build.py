#!/usr/bin/env python3
"""Builds the hd-menu-ux patch files from the snapshot (roblox/place) and the sources in this folder.
Every "old" is cut from the snapshot itself and checked to occur exactly once."""
import json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
PLACE = os.path.join(HERE, "..", "..", "..", "place")
OUT = os.path.join(HERE, "..")


def snap(name):
    for ext in (".client.lua", ".server.lua", ".module.lua"):
        p = os.path.join(PLACE, name + ext)
        if os.path.exists(p):
            return open(p).read()
    raise SystemExit("no snapshot for " + name)


def src(name):
    return open(os.path.join(HERE, name)).read()


def between(text, a, b, include_b=False):
    """the exact snapshot text from marker a (included) to marker b (excluded unless include_b)"""
    i = text.index(a)
    j = text.index(b, i) + (len(b) if include_b else 0)
    return text[i:j]


def to_end(text, a):
    return text[text.index(a):]


def patch(num, script, why, test, edits):
    s = snap(script)
    for e in edits:
        n = s.count(e["old"])
        if n != 1:
            raise SystemExit(f"{num} {script}: old occurs {n} times: {e['old'][:80]!r}")
    # the edits must also apply one after the other
    t = s
    for e in edits:
        t = t.replace(e["old"], e["new"], 1)
    out = {"script": script, "why": why, "test": test, "edits": edits}
    name = f"{num:03d}-{script}.json"
    json.dump(out, open(os.path.join(OUT, name), "w"), indent=1, ensure_ascii=False)
    open(os.path.join(HERE, "..", "src", "applied", script + ".lua"), "w").write(t)
    print("wrote", name)


def newscript(num, script, kind, parent, why, test, source):
    out = {"script": script, "kind": kind, "parent": parent, "why": why, "test": test, "source": source}
    name = f"{num:03d}-{script}.json"
    json.dump(out, open(os.path.join(OUT, name), "w"), indent=1, ensure_ascii=False)
    print("wrote", name)


os.makedirs(os.path.join(HERE, "applied"), exist_ok=True)  # full scripts after the patches, for review (not committed)

# 001: the UI kit module
newscript(1, "NaranxiaUI", "ModuleScript", "ReplicatedStorage",
          "The game's canvas UI kit (menuSkin plates, menuPanel, kitCard, bevelBtn, kitRow, kitScreen, footer key caps, logo, flags) in the game's design units, x2, scaled to the screen height.",
          "Required by the title, picker, game menu and HUD patches; no visible change on its own.",
          src("NaranxiaUI.lua"))

# 002: MapGenerator exposes the map number the game shows (Map #)
mg = snap("MapGenerator")
patch(2, "MapGenerator", "The picker shows 'Map #' + (SEED * 1000 | 0) like the game (site-picker.js); the generator now publishes that number.",
      "Play, the picker's bottom line reads 'Map #123456' (6 digits), it changes after New map.",
      [{"old": "\tSEED = rng:NextNumber() * 500\n", "new": "\tSEED = rng:NextNumber() * 500\n\t-- the number the picker shows (game: Map # = SEED * 1000 | 0)\n\tworkspace:SetAttribute(\"MapNum\", math.floor(SEED * 1000))\n"}])

# 003: server ops: newmap (random / daily / code)
sv = snap("NaranxiaServer")
regen = src("server_regen.lua")
patch(3, "NaranxiaServer", "Picker buttons New map, Daily map and Paste map code (site-picker.js codedMap / dailyMap / mapFromCode): a 'newmap' op regenerates the island from a number before the kingdom is founded and moves the castle site.",
      "Play, in the picker press New map: 'Generating the island...' then a new island, the castle on its new site, 'Copy map code' becomes active; Daily map gives the same island all day.",
      [{"old": "\t-- (the game opens without a title banner)\nend\nfunction gameOver()",
        "new": "\t-- (the game opens without a title banner)\nend\n" + regen + "function gameOver()"},
       {"old": "\telseif op == \"found\" then\n",
        "new": "\telseif op == \"newmap\" then\n\t\t-- the picker's New map (random number), Daily map (the day's number) and Paste map code (the number of the code)\n\t\tif State:GetAttribute(\"Founded\") or wave > 0 or workspace:GetAttribute(\"MapBusy\") then return end\n\t\tlocal n\n\t\tif a == \"daily\" then n = ((os.time() // 86400) * 2654435761) % 4294967296\n\t\telseif type(a) == \"number\" and a == a and a >= 1 and a < 4294967296 then n = math.floor(a)\n\t\telse n = math.random(1, 4294967294) end\n\t\ttask.spawn(regenWorld, n)\n\telseif op == \"found\" then\n"}])

# 004: the title screen and the picker
ti = snap("NaranxiaTitle")
start_old = between(ti, "-- leaving the title\n", "play.MouseButton1Click:Connect(start)\n", include_b=True)
start_new = """-- leaving the title: the menu fades as one layer (CanvasGroup), the dusk shade after it
function start()
	if not gui.Enabled or not root.Visible then return end
	Cmd:FireServer("play")
	if modes[mi][2] == "dragon" then Cmd:FireServer("role", "dragon") end
	closeOverlay()
	TS:Create(shade, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	TS:Create(root, TweenInfo.new(0.4), { GroupTransparency = 1 }):Play()
	task.wait(0.6)
	root.Visible = false; shade.Visible = false
	lp:SetAttribute("Title", false)
	local h = lp.PlayerGui:FindFirstChild("NaranxiaHUD") if h then h.Enabled = true end
end
"""
patch(4, "NaranxiaTitle",
      "Title, settings and picker drawn like the game (title-menu.js drawLobby, settings.js, site-picker.js): tip banner with its bulb, block logo, splash line, season card with ornate notched corners, kitRow menu rows and NEW pill, leaderboard card, mode band with its figure, bevelled Play, compact buttons with key chips, language button with its flag, key-cap hints; settings as the kitScreen template; picker with every game button (New map, Back, Daily map, map code pills, Turn castle, World map) and the Map # / hint lines. Pixel font = Press Start 2P, body = Inter.",
      "Open the place at 1280x720: compare with dist/qa/ref/01_title_noscores.jpg (same boxes at the same places); Options = ref 06; Play then picker = ref 15; Back returns to the title.",
      [{"old": between(ti, "local PANEL, ROW, ROWH =", "-- leaving the title\n"), "new": src("title_ui.lua")},
       {"old": start_old, "new": start_new},
       {"old": "\t\tif io.KeyCode == Enum.KeyCode.Return then start()\n",
        "new": "\t\tif io.KeyCode == Enum.KeyCode.Return then start()\n\t\telseif io.KeyCode == Enum.KeyCode.T and not overlay and not settings then lp:SetAttribute(\"OpenGuide\", true)\n\t\telseif io.KeyCode == Enum.KeyCode.L and not overlay and not settings then openPanel(\"Load game\", { \"Your kingdom lives on this server: when you come back, the castle and everything you built are still standing.\", \"Saves of the browser game cannot be opened here.\" })\n"},
       {"old": between(ti, "local function playLabel()", "\n", include_b=True),
        "new": "local function playLabel() if playL then playL.Text = State:GetAttribute(\"Started\") and \"Join the kingdom\" or \"Play\" end end\n"},
       {"old": to_end(ti, "-- SITEPICKER:"), "new": src("title_picker.lua")}])

for extra in sys.argv[1:]:
    pass

# 005: the game menu
gm = snap("NaranxiaGameMenu")
patch(5, "NaranxiaGameMenu",
      "The game menu as the game draws it (title-menu.js drawGameMenu): kitScreen template (checker veil .88, red glow, ornate frame, v109 line, gold title, close square), max width 420, sections Game / Sound / Session, rows of 22 with the gold hover bar, On / Off chips, Quit to title in red, amber focus ring, key-cap footer.",
      "In game press M: compare with dist/qa/ref/94_esc_menu.jpg (English labels: Back to Game, Save / Load, Options, Guide, Sound On/Off, Quit to title).",
      [{"old": to_end(gm, "local shade = new("), "new": src("gamemenu.lua")}])

# 006: the video guide's frame
gd = snap("NaranxiaGuide")
guide_rows = """local function setCh(i)
	cur = (i - 1) % #CH + 1
	t = 0
	for k, it in ipairs(items) do it.mark.Visible = k == cur it.lit.Visible = k == cur end
	numL.Text = cur .. " / " .. #CH
	buildScene(CH[cur])
end
-- chapter rows (kitRow, 160 x 15, every 18): the current one lit with the amber bar
for i, ch in ipairs(CH) do
	local b = K.kitRow(list, 0, (i - 1) * 18, 160, 15, { label = i .. ". " .. ch[1], sc = 0.9, fn = function() setCh(i) playing = true end })
	local lit = K.R(b, 0, 0, 160, 15, Color3.new(1, 1, 1), 0.07)
	local mark = K.R(b, 0, 0, 2, 15, hex("ffd86b"))
	lit.Visible, mark.Visible = false, false
	items[i] = { b = b, mark = mark, lit = lit }
end

"""
patch(6, "NaranxiaGuide",
      "The video guide's screen like the game (ref 10): kitScreen template, chapter rows on the left, stage in a thin ornate frame, centred caption, gold progress bar, bevelled |< > >| controls (play green), time and n / 14 in the pixel font, key-cap footer.",
      "Title > Tutorial (or T): compare with dist/qa/ref/10_guide_build.jpg.",
      [{"old": between(gd, "local shade = new(", "-- scene: a grass slab"), "new": src("guide_frame.lua") + "\n"},
       {"old": between(gd, "local function setCh(i)", "local function hide()"), "new": guide_rows},
       {"old": "close.MouseButton1Click:Connect(hide)\n", "new": "lp:GetAttributeChangedSignal(\"GuideClose\"):Connect(function() if lp:GetAttribute(\"GuideClose\") then lp:SetAttribute(\"GuideClose\", false) hide() end end)\n"},
       {"old": "\tplayB.Text = playing and \"II\" or \">\"\n", "new": "\tplayL.Text = playing and \"II\" or \">\"\n"}])

# 007: the HUD (top bar, plates, tabs, fonts)
cl = snap("NaranxiaClient")
topbar_new = """local top = frame(gui, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 48), Color3.fromRGB(12, 17, 26), 0.26)
do -- the game's top strip (drawing.js CHAT, 24 high): no rim, a cyan glow line along its foot over a dark hairline
	for _, c in ipairs(top:GetChildren()) do if c:IsA("UIStroke") or c:IsA("UICorner") then c:Destroy() end end
	local gl = Instance.new("Frame"); gl.BorderSizePixel = 0; gl.Position = UDim2.new(0, 0, 1, -2); gl.Size = UDim2.new(1, 0, 0, 2); gl.BackgroundColor3 = Color3.fromRGB(120, 210, 255); gl.Parent = top
	local g2 = Instance.new("UIGradient"); g2.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.45), NumberSequenceKeypoint.new(0.92, 0.45), NumberSequenceKeypoint.new(1, 1) }); g2.Parent = gl
	local dk = Instance.new("Frame"); dk.BorderSizePixel = 0; dk.Position = UDim2.new(0, 0, 1, 0); dk.Size = UDim2.new(1, 0, 0, 2); dk.BackgroundColor3 = Color3.fromRGB(5, 4, 8); dk.BackgroundTransparency = 0.25; dk.Parent = top
end
"""
patch(7, "NaranxiaClient",
      "HUD in the game's menu skin (hud.js drawUI under menuSkin): full-width dark top strip with its cyan foot line, the right cluster of 36 x 34 night-blue plates with gold rims at the game's spacing (speed plate 42 wide), 24 px icons; Call the wave, command buttons, PgDn and the unit panel's buttons as plates (Demolish and Play again red); Train / Build / Command as tabs (lit active one); panels as dark glass with the gold hairline; every text in Inter or the pixel font.",
      "In game at 1280x720: compare the top bar and the bottom tabs with dist/qa/ref/20_day_hud.jpg (plates, rims, spacing).",
      [{"old": "-- ===== HUD =====\n", "new": "-- the game's UI kit (a global: this script is close to the limit of 200 locals)\nNUI = require(game.ReplicatedStorage:WaitForChild(\"NaranxiaUI\"))\n-- ===== HUD =====\n"},
       {"old": "gui.Parent = lp:WaitForChild(\"PlayerGui\")\nlocal GOLD = Color3.fromRGB(232, 196, 90)\n", "new": "gui.Parent = lp:WaitForChild(\"PlayerGui\")\nNUI.skinFonts(gui)\nlocal GOLD = Color3.fromRGB(232, 196, 90)\n"},
       {"old": "\tlocal c = Instance.new(\"UICorner\"); c.CornerRadius = UDim.new(0, 3); c.Parent = f\n\treturn f\n",
        "new": "\tlocal c = Instance.new(\"UICorner\"); c.CornerRadius = UDim.new(0, 3); c.Parent = f\n\tif not col then NUI.skinPanel(f) end\n\treturn f\n"},
       {"old": "\tl.Font = Enum.Font.BuilderSansBold\n", "new": "\tl.FontFace = NUI.BODYB\n"},
       {"old": "local top = frame(gui, UDim2.new(0, 6, 0, 6), UDim2.new(1, -12, 0, 44))\n", "new": topbar_new},
       {"old": "\tlocal b = button(top, UDim2.new(1, -40 * i - 2, 0, 5), UDim2.new(0, w, 0, 34), \"\", 14, Color3.fromRGB(34, 40, 64))\n\tb.MouseButton1Click:Connect(fn)\n\tlocal l = ic and ICONS.label(b, ic, UDim2.new(0.5, -11, 0.5, -11), UDim2.new(0, 22, 0, 22))\n",
        "new": "\t-- the game's right cluster: 18 x 17 plates, 3 apart, 5 from the right edge; the speed plate is 21 wide (x2 on screen)\n\tif i == 6 then w = 42 end\n\tlocal b = button(top, UDim2.new(1, i == 6 and -262 or -(4 + 42 * i), 0, 6), UDim2.new(0, w, 0, 34), \"\", 14, Color3.fromRGB(34, 40, 64))\n\tNUI.skinPlate(b)\n\tb.MouseButton1Click:Connect(fn)\n\tlocal l = ic and ICONS.label(b, ic, UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24))\n"},
       {"old": "spdB.Font = Enum.Font.BuilderSansBold; spdB.TextSize = 20\n", "new": "spdB.TextSize = 18\nif spdB:FindFirstChild(\"Label\") then spdB.Label.TextSize = 18 end\n"},
       {"old": "callB.MouseButton1Click:Connect(function() Cmd:FireServer(\"callwave\") end)\n", "new": "NUI.skinPlate(callB)\ncallB.MouseButton1Click:Connect(function() Cmd:FireServer(\"callwave\") end)\n"},
       {"old": "\tb.LayoutOrder = i\n\tb.MouseButton1Click:Connect(function() if clearSelFn then cdef[2]() end end)\n", "new": "\tb.LayoutOrder = i\n\tNUI.skinPlate(b)\n\tb.MouseButton1Click:Connect(function() if clearSelFn then cdef[2]() end end)\n"},
       {"old": "b.TextColor3 = (k == name) and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 160) end\n", "new": "b.TextColor3 = (k == name) and Color3.new(1, 1, 1) or Color3.fromRGB(150, 150, 160); b:SetAttribute(\"PlateKind\", (k == name) and \"tabon\" or \"taboff\") end\n"},
       {"old": "\tb.Font = Enum.Font.Arcade\n\t-- TABICONS", "new": "\tb.Font = Enum.Font.Arcade\n\tNUI.skinPlate(b, \"taboff\")\n\t-- TABICONS"},
       {"old": "\tpg.Font = Enum.Font.Arcade\n", "new": "\tpg.Font = Enum.Font.Arcade\n\tNUI.skinPlate(pg)\n"},
       {"old": "restartB.MouseButton1Click:Connect(function() Cmd:FireServer(\"restart\") end)\n", "new": "NUI.skinPlate(restartB, \"bad\")\nrestartB.MouseButton1Click:Connect(function() Cmd:FireServer(\"restart\") end)\n"},
       {"old": "local grid = Instance.new(\"UIGridLayout\"); grid.CellSize", "new": "pBtns.ChildAdded:Connect(function(c) if c:IsA(\"TextButton\") then task.defer(function() NUI.skinPlate(c, c.Text == \"Demolish\" and \"bad\" or \"rest\") end) end end)\nlocal grid = Instance.new(\"UIGridLayout\"); grid.CellSize"}])

# 008: HUD extra (quest panel, journal, minimap buttons, King's skills and orders)
hx = snap("NaranxiaHUDExtra")
hb_old = between(hx, "\tORDB.follow.BackgroundColor3", "\tORDB.banner.TextTransparency = (cd > 0 and not up) and 0.45 or 0\n", include_b=True)
hb_new = """	ORDB.follow:SetAttribute("PlateKind", led > 0 and "ok" or "rest")
	-- Hold needs the army led: an off plate with a grey label until then (game: off plate, padlock)
	ORDB.hold.Text = "Hold"
	ORDB.hold:SetAttribute("PlateKind", led > 0 and "rest" or "off")
	ORDB.hold.TextColor3 = led > 0 and Color3.new(1, 1, 1) or Color3.fromRGB(141, 150, 168)
	local up, cd = (State:GetAttribute("KBT") or 0) > now, math.ceil((State:GetAttribute("KBC") or 0) - now)
	ORDB.banner.Text = up and "Banner up" or (cd > 0 and (cd .. "s") or "Banner")
	ORDB.banner:SetAttribute("PlateKind", up and "ok" or "rest")
	ORDB.banner.TextColor3 = (cd > 0 and not up) and Color3.fromRGB(141, 150, 168) or Color3.new(1, 1, 1)
"""
mb_old = between(hx, "mbtn(0, 0, 54, 32, \"+\"", "local baseB, mapB\n")
mb_new = """-- the game draws icons on these four plates (IC zoomIn, zoomOut, rotL, rotR)
for i, d in ipairs({ { "zoomIn", function() RANGE = math.clamp(RANGE * 0.7, 80, 1600) end }, { "zoomOut", function() RANGE = math.clamp(RANGE * 1.4, 80, 1600) end },
	{ "rotL", function() ROT += math.rad(45) end }, { "rotR", function() ROT -= math.rad(45) end } }) do
	local b = mbtn((i - 1) * 58, 0, 54, 32, "", d[2])
	require(game.ReplicatedStorage:WaitForChild("NaranxiaIcons")).label(b, d[1], UDim2.new(0.5, -12, 0.5, -12), UDim2.new(0, 24, 0, 24))
end
"""
patch(8, "NaranxiaHUDExtra",
      "Quest panel, journal, minimap and King's bar buttons in the game's look: dark HUD strip behind the quest, Journal / x / minimap / skill / order buttons as night-blue plates with gold rims, Base / Map and Follow / Banner lit teal when active (ok plate), Hold an off plate while the army is not led, minimap zoom / turn plates with the game's icons, journal on dark glass.",
      "In game: compare the quest panel, the skill and order rows and the minimap buttons with dist/qa/ref/20_day_hud.jpg.",
      [{"old": "if not hud then return end\n", "new": "if not hud then return end\n-- the game's UI kit (skins for plates and panels)\nNUI = require(game.ReplicatedStorage:WaitForChild(\"NaranxiaUI\"))\n"},
       {"old": "BackgroundColor3 = Color3.fromRGB(24, 26, 32), BackgroundTransparency = 0.15, BorderSizePixel = 0 }, hud)\nlocal qn", "new": "BackgroundColor3 = Color3.fromRGB(12, 17, 26), BackgroundTransparency = 0.26, BorderSizePixel = 0 }, hud)\nlocal qn"},
       {"old": "rim(closeB, GOLD, 1)\n", "new": "NUI.skinPlate(closeB)\n"},
       {"old": "rim(jB, GOLD, 1)\n", "new": "NUI.skinPlate(jB)\n"},
       {"old": "rim(jl, GOLD, 1)\n", "new": "NUI.skinPanel(jl)\n"},
       {"old": "\trim(b, GOLD, 2)\n\tnew(\"UICorner\", { CornerRadius = UDim.new(0, 3) }, b)\n\tb.MouseButton1Click:Connect(fn)\n", "new": "\tNUI.skinPlate(b)\n\tb.MouseButton1Click:Connect(fn)\n"},
       {"old": mb_old, "new": mb_new},
       {"old": "\tbaseB.BackgroundColor3 = (m == \"Base\") and Color3.fromRGB(40, 110, 120) or Color3.fromRGB(34, 40, 64)\n\tmapB.BackgroundColor3 = (m == \"Map\") and Color3.fromRGB(40, 110, 120) or Color3.fromRGB(34, 40, 64)\n",
        "new": "\tbaseB:SetAttribute(\"PlateKind\", (m == \"Base\") and \"ok\" or \"rest\")\n\tmapB:SetAttribute(\"PlateKind\", (m == \"Map\") and \"ok\" or \"rest\")\n"},
       {"old": "\trim(b, GOLD, 2)\n\tnew(\"UICorner\", { CornerRadius = UDim.new(0, 4) }, b)\n", "new": "\tNUI.skinPlate(b)\n"},
       {"old": hb_old, "new": hb_new}])
