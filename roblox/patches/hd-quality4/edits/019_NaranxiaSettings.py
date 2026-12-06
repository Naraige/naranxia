SRC = open('/tmp/claude-0/rpwt/roblox/place_next/NaranxiaSettings.client.lua').read()
def cut(a, b):
    i = SRC.index(a); j = SRC.index(b, i)
    return SRC[i:j]
SCRIPT = 'NaranxiaSettings'
WHY = 'Only the rows a hero can use. Removed (they changed nothing in the heroes\' game): Quests, Pause when away, Autosave, Autosave every, Peaceful, Gentle difficulty, Daily challenge, Camera speed, Edge scrolling, Invert wheel zoom, Show the boss when it comes, King\'s panel, Tooltips, Show where selected units go, Arrows towards zombies, a tower\'s reach, Report a bug. The key list is the hero\'s: eight keys that can be changed (walk, turn the view, map, mute) and the fixed ones (strike, parry, abilities 1-4, E at an altar, Backspace, the dragon\'s keys); a key the hero already uses cannot be given away.'
TEST = 'Settings > Game: 7 rows in 3 sections. Controls: Walk forward W ... Mute sound O, then Strike / Parry / Abilities / altar / dragon keys. Try to bind Walk forward to 1: refused.'
EDITS = [
 (cut('-- the fixed keys and mouse moves of the port', 'function build()\n'),
  '-- the hero\'s fixed keys and mouse moves (hd-quality4: the RTS list is gone)\n'
  'local QOLKEYS = {\n'
  '\t{ "Strike", "Hold left click" }, { "Parry", "Quick right click" }, { "Turn the view", "Right drag" }, { "Zoom", "Wheel" },\n'
  '\t{ "Abilities", "1 2 3 4" }, { "Open an altar (lobby)", "E" }, { "Close a screen, game menu", "Backspace" }, { "Every health bar", "Hold Alt" },\n'
  '\t{ "Dragon: up and down", "Space, Left Ctrl" }, { "Dragon: breathe fire", "Hold left click" }, { "Dragon: dive, fireball, roar", "1 2 3 (or V F G)" },\n'
  '\t{ "Dragon: turn", "Q, E" }, { "Dragon: skills", "B" },\n'
  '}\n'
  '-- keys the hero already uses: they cannot be given to another action\n'
  'local TAKEN = { ["1"] = true, ["2"] = true, ["3"] = true, ["4"] = true, ["5"] = true, ["6"] = true, ["7"] = true, ["8"] = true, ["9"] = true,\n'
  '\te = true, q = true, b = true, v = true, f = true, g = true, [" "] = true }\n\n'),
 ('"Click a key, then press the new one  (Backspace cancels)"', '"Click a key, then press the new one  (Backspace cancels; 1 to 9, E, Q, B, V, F, G and Space are taken)"'),
 (cut('\tif setTab == 1 then\n\t\tsec("General")\n', '\telseif setTab == 2 then\n'),
  '\tif setTab == 1 then\n'
  '\t\t-- hd-quality4: the rows a hero can use (the list of what left is in the patch\'s "why")\n'
  '\t\tsec("General")\n'
  '\t\trow("Studio intro", "qi", { { "First launch only", true }, { "Every launch", false } })\n'
  '\t\tsec("Interface")\n'
  '\t\trow("Health bars", "hba", { { "When hurt", false }, { "Always", true } })\n'
  '\t\trow("Reminders (wave in 10 seconds, castle in danger)", "rmd", ONOFF)\n'
  '\t\trow("Messages stay", "msgk", { { "Short", 0.6 }, { "Normal", 1 }, { "Long", 1.8 } })\n'
  '\t\trow("Show FPS", "fps", ONOFF)\n'
  '\t\trow("Show the clock", "clk", ONOFF)\n'
  '\t\tsec("Accessibility")\n'
  '\t\trow("Reduce motion", "rm", ONOFF)\n'),
 ('\t\tlocal k = P.keyOf(io)\n\t\tif k then P.bind(rebind, k) rebind = nil build() end\n', '\t\tlocal k = P.keyOf(io)\n\t\tif k and not TAKEN[k] then P.bind(rebind, k) rebind = nil build() elseif k and _G.NxSnd then _G.NxSnd("err") end\n'),
 (cut('-- the quests option follows the game when quests are switched from the quest log\n', '\x00') if False else SRC[SRC.index('-- the quests option follows the game when quests are switched from the quest log\n'):], '-- (hd-quality4: the heroes\' game has no quests: nothing is told to the server from here)\n'),
]
