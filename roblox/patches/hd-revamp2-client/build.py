#!/usr/bin/env python3
# Writes the numbered patches of this folder from src/ and from the scripts of place_next (the "old" strings are cut from the files
# themselves, so they are exact). Run apply.py after it.
import json, os, glob
H = os.path.dirname(os.path.abspath(__file__)) + '/'
P = '/tmp/claude-0/rpwt/roblox/place_next/'
for f in glob.glob(H + '0*.json'): os.remove(f)
def src(n): return open(H + 'src/' + n).read()
def place(n): return open(P + n).read()
def lines(text, a, b): return '\n'.join(text.split('\n')[a - 1:b])
N = [0]
def out(name, d):
    N[0] += 1
    fn = '%03d-%s.json' % (N[0], name)
    json.dump(d, open(H + fn, 'w'), indent=1, ensure_ascii=False)
    print(fn)
def edits(script, file, why, test, eds):
    s = place(file)
    for i, e in enumerate(eds):
        c = s.count(e['old'])
        assert c == 1, (script, i, c, e['old'][:80])
        s = s.replace(e['old'], e['new'], 1)
    out(script + '-' + why[0], {'script': script, 'why': why[1], 'test': test, 'edits': eds})
SP = 'StarterPlayer.StarterPlayerScripts'

# 1. the kit
edits('NaranxiaUI', 'NaranxiaUI.module.lua', ('kit', 'Helpers for the lobby screens and the battle HUD, added before the module returns (nothing existing changes): K.fitRoot (a root whose design space is never under 530 x 360 units, whatever the window and the Interface size), K.para (wrapped body text), K.bar (progress bar), K.disc, K.line, K.card (clickable card).'),
      'Nothing to see alone: the old menus (title, game menu, settings) must look as before.',
      [{'old': '\nreturn K', 'new': src('kit_add.lua') + '\nreturn K'}])
# 2, 3. new scripts
out('NaranxiaLobbyUI', {'script': 'NaranxiaLobbyUI', 'kind': 'LocalScript', 'parent': SP,
    'why': 'The four stations of the lobby: Armoury (10 class cards and the chosen one in full: role, base stat bars, three specialisations with their weapons, level, tier, lock reason, Choose / Buy), Skill wheel (46 nodes from NaranxiaClasses.wheelLayout, links, states, node panel, build summary with before > after, points left, Reset), Wardrobe (slots, item cards, equip / buy), Pass (30 tiers on a horizontal track, free and premium rows, xp bar, claims). Opens by walking up to a stand, from the button row at the bottom of the lobby, or with keys 1 to 4; Backspace or the X closes. Replaces the stands\' "Soon" on this client. Sets the player attribute HeroMenu while a screen is open.',
    'test': 'Lobby: four plates under Play. Walk to the red stand: the Armoury opens once; Backspace closes it and the game menu does not open. Key 2: the wheel; hover a node (panel on the right, green before > after on the left), click a gold-rimmed node (it fills at once), Reset then Confirm. Keys 3 and 4: "Soon" until NaranxiaCatalog exists, then items and tiers.',
    'source': src('NaranxiaLobbyUI.client.lua')})
out('NaranxiaBattleHUD', {'script': 'NaranxiaBattleHUD', 'kind': 'LocalScript', 'parent': SP,
    'why': 'Battle HUD of the hero: ability bar from the attribute Abilities (letters, key chip 1 to 9, sinking cooldown veil with the seconds, click or key sends "hskill", key), level plate and class xp bar beside NaranxiaHero\'s life bar (from Profile), level-up toast, results panel when the castle falls (attribute Results) with the countdown to the lobby. Sets the player attribute ResultsShown.',
    'test': 'In the battle with a class that has an ability: slots above the life bar, key 1 fires it, the veil sinks with the seconds. "LV n" left of the life bar and a blue xp line under it. Castle destroyed: a panel "The castle has fallen" with six rows and the countdown.',
    'source': src('NaranxiaBattleHUD.client.lua')})
# 4. King: no walk under a lobby screen
edits('NaranxiaKing', 'NaranxiaKing.client.lua', ('menu', 'While a lobby screen is open (player attribute HeroMenu) the keys do not walk the hero and the view does not turn: he stays at the stand, so closing does not open it again.'),
      'Open the Armoury and press W: the hero does not move. Close: he walks again.',
      [{'old': 'local function active() return not lp:GetAttribute("Title") and not lp:GetAttribute("Dragon") and (lp:GetAttribute("HeroId") or 0) ~= 0 end',
        'new': 'local function active() return not lp:GetAttribute("Title") and not lp:GetAttribute("Dragon") and (lp:GetAttribute("HeroId") or 0) ~= 0 and not lp:GetAttribute("HeroMenu") end'}])
# 5. Client: Backspace belongs to the open lobby screen; the help line names the stations
edits('NaranxiaClient', 'NaranxiaClient.client.lua', ('menu', 'Backspace closes the open lobby screen (NaranxiaLobbyUI) and does not open the game menu at the same time. The first-time help line names the stations and the ability keys.'),
      'With the Armoury open, Backspace only closes it. With nothing open, Backspace opens the game menu as before.',
      [{'old': 'if lp:GetAttribute("WorldMap") then lp:SetAttribute("WorldMap", false) else lp:SetAttribute("OpenGameMenu", true) end\n\t\t\telse\n\t\t\t\tlocal ha = NP.act(io)',
        'new': 'if lp:GetAttribute("HeroMenu") then -- a lobby screen is open: it takes the key (NaranxiaLobbyUI)\n\t\t\t\telseif lp:GetAttribute("WorldMap") then lp:SetAttribute("WorldMap", false) else lp:SetAttribute("OpenGameMenu", true) end\n\t\t\telse\n\t\t\t\tlocal ha = NP.act(io)'},
       {'old': 'help.Text = "Keys walk your hero, left click strikes, right-drag turns the view. Step into the portal to join the battle"',
        'new': 'help.Text = "Keys walk your hero, left click strikes, right-drag turns the view, 1-9 use abilities. Lobby stands: keys 1-4"'}])
# 6. Hero
hero = place('NaranxiaHero.client.lua')
edits('NaranxiaHero', 'NaranxiaHero.client.lua', ('class', 'The life bar names the class of the player (attribute Class, names from NaranxiaClasses) instead of the unit type; the "Back to the lobby" line leaves the countdown to the results panel when NaranxiaBattleHUD shows it.'),
      'Life bar text starts with the class name (Mage, Priest...). When the castle falls only one countdown is on screen.',
      [{'old': 'local CNAME = { knight = "Knight", archer = "Archer", spearman = "Spearman", bannerman = "Bannerman", captain = "Captain", engineer = "Engineer", scout = "Scout", king = "King" }',
        'new': 'local CNAME = { knight = "Knight", archer = "Archer", spearman = "Spearman", bannerman = "Bannerman", captain = "Captain", engineer = "Engineer", scout = "Scout", king = "King" }\n-- the class names of the revamp (NaranxiaClasses), read once it is there\ntask.spawn(function()\n\tlocal cm = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaClasses", 30)\n\tif not cm then return end\n\tlocal ok, C = pcall(require, cm)\n\tif ok and type(C) == "table" and type(C.CLASSES) == "table" then for id, c in pairs(C.CLASSES) do CNAME[id] = c.name end end\nend)'},
       {'old': '\t\t\tit = "Back to the lobby in " .. math.max(0, math.ceil((State:GetAttribute("LobbyAt") or 0) - now)) .. " s"',
        'new': '\t\t\t-- the results panel (NaranxiaBattleHUD) carries the countdown when it is shown\n\t\t\tit = lp:GetAttribute("ResultsShown") and "" or ("Back to the lobby in " .. math.max(0, math.ceil((State:GetAttribute("LobbyAt") or 0) - now)) .. " s")'},
       {'old': '\t\t\tlocal t = m:GetAttribute("Type") or ""\n', 'new': '\t\t\tlocal t = lp:GetAttribute("Class") or m:GetAttribute("Type") or ""\n'}])
# 7. UnitMesh
edits('NaranxiaUnitMesh', 'NaranxiaUnitMesh.client.lua', ('herolook', 'Heroes wear their tier and their cosmetics (unit attributes Tier, Cos_helmet, Cos_cape, Cos_colors): veteran plume in iron grey, champion plume and shoulder pieces in gold, a cap, a cape and a tabard in the colour of the catalogue item. Plain blocks that follow the head and the torso of the drawn body; redone when one of these attributes changes. Units without these attributes cost nothing more.'),
      'In Studio set on your hero unit (workspace.Game.Units) Tier = 3, Cos_cape = "x", Cos_helmet = "x", Cos_colors = "x": gold plume and shoulders, a blue cape on the BACK, a grey cap on the head, a tabard on the chest; they follow the walk and tip over with the body on death.',
      [{'old': 'local function rig(m)\n\tif rigs[m] or not m:IsA("Model")', 'new': src('unitmesh_dress.lua') + 'local function rig(m)\n\tif rigs[m] or not m:IsA("Model")'},
       {'old': '\tr.R = Pose.rig(T.meshes, S, pm, T.hip, tonumber(m:GetAttribute("Id")) or math.random(1, 999999), t == "king")\n',
        'new': '\tr.R = Pose.rig(T.meshes, S, pm, T.hip, tonumber(m:GetAttribute("Id")) or math.random(1, 999999), t == "king")\n\tr.pm = pm\n\tdress(r) -- HEROLOOK\n'},
       {'old': '\t\telse read() end\n\tend)\n\tlook.Parent = VIS', 'new': '\t\telseif a == "Tier" or string.sub(a, 1, 4) == "Cos_" then dress(r) -- HEROLOOK\n\t\telse read() end\n\tend)\n\tlook.Parent = VIS'},
       {'old': '\t\tPose.place(r.R, r.cf, parts, cfs)\n',
        'new': '\t\tlocal n0 = #parts\n\t\tPose.place(r.R, r.cf, parts, cfs)\n\t\tif r.acc then\n\t\t\t-- HEROLOOK: what the hero wears follows his head and his torso (their place of this frame), upright like the unit\n\t\t\tlocal n1, rot = #parts, r.cf.Rotation\n\t\t\tfor _, a in ipairs(r.acc) do\n\t\t\t\tlocal at = a.on.Position\n\t\t\t\tfor i = n0 + 1, n1 do if parts[i] == a.on then at = cfs[i].Position break end end\n\t\t\t\tparts[#parts + 1] = a.p; cfs[#cfs + 1] = CFrame.new(at) * rot * a.off\n\t\t\tend\n\t\tend\n'}])
# 8. GameMenu: no Save / Load
gm = place('NaranxiaGameMenu.client.lua')
a = gm.index('\tlocal saveApi\n'); b = gm.index('\trow({ label = "Options"')
edits('NaranxiaGameMenu', 'NaranxiaGameMenu.client.lua', ('nosave', 'The "Save / Load" row is gone (the heroes\' game keeps no kingdom; the profile saves itself on the server). Quit to title no longer sends the old "save" op.'),
      'Game menu (Backspace): Back to Game, Options, Guide, Sound, Quit to title. No Save / Load.',
      [{'old': gm[a:b], 'new': ''},
       {'old': 'local function quit()\n\thide()\n\tCmd:FireServer("save")\n', 'new': 'local function quit()\n\thide()\n'},
       {'old': '-- NaranxiaGameMenu: the game\'s "Menu du jeu" (ui/title-menu.js game menu): back, save, options, guide, sound, quit to title', 'new': '-- NaranxiaGameMenu: the game\'s "Menu du jeu" (ui/title-menu.js game menu): back, options, guide, sound, quit to title'}])
# 9. Title: no Load game, no Tutorial, no co-op splash, hero tips, the mode band's code removed
t = place('NaranxiaTitle.client.lua')
tl = t.split('\n')
def find(prefix, start=0):
    for i in range(start, len(tl)):
        if tl[i].startswith(prefix): return i
    raise SystemExit('not found ' + prefix)
i_tips = find('local TIPS = {'); i_tipn = find('local TIPN')
i_modes = find('-- the lobby (title-menu.js drawLobby)'); i_play = find('local play, playL')
i_icon = find('-- the little pixel figures of the mode band'); i_start = find('local start -- defined below')
i_band = find('\t-- (revamp: no mode band any more'); i_playb = find('\tplay, playL = K.bevelBtn(UI, px, py, pw, ph, "Play", "go"')
i_key = find('\tlocal key = { { "Load game"'); i_kh = find('\tlocal kh, kg = 20, 4')
i_T = find('\t\telseif io.KeyCode == Enum.KeyCode.T and not overlay'); i_O = find('\t\telseif io.KeyCode == Enum.KeyCode.O and not overlay')
assert i_O == i_T + 2
blk = lambda a, b: '\n'.join(tl[a:b]) + '\n'
tips = '''local TIPS = { "Walk up to a stand in the lobby: Armoury, Skill wheel, Wardrobe, Pass", "Every class has its own level: one point for the skill wheel a level",
	"Three specialisations a class, each with its own weapon: the wheel decides which one you carry", "Resetting the skill wheel is free in the lobby",
	"Step into the portal to join the battle, even when it has begun", "When the castle falls, everyone goes back to the lobby with what he earned",
	"A fallen hero rises again at the castle: the wait grows with the waves", "Keys 1 to 9 use your abilities in the battle" }
'''
edits('NaranxiaTitle', 'NaranxiaTitle.client.lua', ('norts', 'Title screen without the RTS and co-op leftovers: no "Load game" and no "Tutorial" button (nor their keys L and T; the guide is still in the game menu), the splash "Also try Co-op!" and the builder splashes are replaced, the tips speak of the heroes\' game, and the mode band\'s unbuilt code (modes, modeIcon, the "if false" block) is removed.'),
      'Title: bottom right shows only Options and Sound; L and T do nothing; the tip banner speaks of the lobby and the classes; Play still opens the lobby.',
      [{'old': blk(i_tips, i_tipn), 'new': tips},
       {'old': '"Survive the night!", "Also try Co-op!", "Hold the line!", "100% blocky!", "Mind the swarm!", "Build towers!", "Zombies hate walls!", "Protect the castle!",\n\t"Now with keeps!", "Gold! Wood! Stone!",',
        'new': '"Survive the night!", "Pick your class!", "Hold the line!", "100% blocky!", "Mind the swarm!", "Spin the wheel!", "Zombies hate walls!", "Protect the castle!",\n\t"Now with heroes!", "Ten classes!",'},
       {'old': blk(i_modes, i_play), 'new': '-- the lobby (title-menu.js drawLobby): tip banner, logo and splash line, season card, leaderboard card, Play, compact key buttons\n'},
       {'old': blk(i_icon, i_start), 'new': ''},
       {'old': blk(i_key, i_kh), 'new': '\tlocal key = { { "Options", "o", openSettings },\n\t\t{ PREF.sound and "Sound: on" or "Sound: off", "", function() end, false, "sound" } } -- English only: no language button\n'},
       {'old': blk(i_band, i_playb), 'new': ''},
       {'old': blk(i_T, i_O), 'new': ''},
       {'old': '-- the title\'s keys (title-menu.js): Enter plays, L Load game, T Tutorial, O Options;', 'new': '-- the title\'s keys (title-menu.js): Enter plays, O Options;'}])
# 10. HUDExtra: no Base button
edits('NaranxiaHUDExtra', 'NaranxiaHUDExtra.client.lua', ('nobase', 'The Base button under the minimap is hidden (there is no top view to bring home); Map takes the whole width.'),
      'Under the minimap: the four zoom / turn plates and one wide Map button.',
      [{'old': 'setMode("Base")\n', 'new': 'setMode("Base")\n-- HERO (revamp): no Base button (no view to bring home): Map takes the row\nbaseB.Visible = false\nmapB.Position = UDim2.new(0, 0, 0, 40); mapB.Size = UDim2.new(0, 228, 0, 36)\n'}])
