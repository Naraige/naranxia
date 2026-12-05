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


os.makedirs(os.path.join(HERE, "applied"), exist_ok=True)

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
