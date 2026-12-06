#!/usr/bin/env python3
"""hd-quality4 coherence checker: greps a tree of the place's scripts (default: patches/hd-quality4/applied, else argv[1]) for the classes
of defect this batch fixed, so that they do not come back. Exit 1 when one is found.
  1. RTS / co-op words and old names in the texts a hero reads (string literals of the hero-facing scripts; the server's broadcast
     messages after the client's toast filter).
  2. Icon ids without art in NaranxiaIconSet (literal ids, ids from NaranxiaClasses, the dragon's abilities, the HUD plates).
  3. Numbers typed twice: respawn rule, hero life factor, dragon life, dragon cooldowns, dragon skill prices, xp curve, HUD slots,
     local copies of catalogue data.
  4. Flow guards that must stay (title closes itself, Back to the lobby, one results panel, lobby-only / battle-only pieces)."""
import os, re, sys, glob, lupa
H = os.path.dirname(os.path.abspath(__file__)) + '/'
A = (sys.argv[1].rstrip('/') + '/') if len(sys.argv) > 1 else H + 'applied/'
SRC = {os.path.basename(f).split('.')[0]: open(f, encoding='utf-8').read() for f in glob.glob(A + '*.lua')}
bad, notes = [], []
def fail(kind, msg): bad.append('%-8s %s' % (kind, msg))
def strings(src):
    """(line number, text) of every quoted string outside comments"""
    out = []
    for n, line in enumerate(src.split('\n'), 1):
        i, L = 0, len(line)
        while i < L:
            c = line[i]
            if line.startswith('--', i): break
            if c in '"\'':
                j = i + 1
                while j < L and line[j] != c:
                    if line[j] == '\\': j += 1
                    j += 1
                out.append((n, line[i + 1:j], line)); i = j + 1
            else: i += 1
    return out

# ---------- 1. the words a hero reads ----------
RTS = re.compile(r"\b(co-?op|peasants?|barracks|academy|autosave|quicksave|peaceful|daily (challenge|map)|your (kingdom|men|soldiers|base|partner)|"
                 r"selected|selection|select (all|army|a )|train(ing)? |build (a|an|the|houses|barracks|menu|wall|gate|tower|path|farm|storage|house|academy|market|torch)\b|"
                 r"found (the |your )?kingdom|site|research|market|caravans?|tribute|quests?|load game|save game|rematch|room code|convoy|three\.js|peerjs|electron)\b", re.I)
OLD = re.compile(r"(Gamepass|\bOptions\b|\b(a|the|Pass|lobby|Lobby|each|every|four) stands?\b(?! (up|in|together|near|down|firm|beside|at|on|still|there|along|again))|skill wheel|\bnodes?\b|Video guide|Game Menu|Back to Game)")
HERO_SCRIPTS = ['NaranxiaTitle', 'NaranxiaGameMenu', 'NaranxiaSettings', 'NaranxiaGuide', 'NaranxiaLobbyUI', 'NaranxiaKids', 'NaranxiaHero', 'NaranxiaBattleHUD',
                'NaranxiaDragon', 'NaranxiaPrefs', 'NaranxiaClasses', 'NaranxiaCatalog', 'NaranxiaProfile', 'NaranxiaHeroKit', 'NaranxiaLobby']
# a string is a text when it has a space or a capital and is not an identifier, a path, a pattern or a colour
def is_text(s): return len(s) >= 4 and re.search(r'[A-Za-z]{3}', s) and (' ' in s or s[0].isupper()) and not re.match(r'^[#%^]|^rbx|^[A-Z][a-zA-Z]+$', s)
SKIP_LINE = re.compile(r'WaitForChild|GetService|GetAttribute|SetAttribute|FindFirstChild|\.Name = |Name = "|warn\(|error\(|assert\(|heroNote|tierLook|look = |, "g2|W\("|-- |:find\(|string\.find|string\.match|:match\(')
nt = 0
for name in HERO_SCRIPTS:
    for n, s, line in strings(SRC[name]):
        if not is_text(s) or SKIP_LINE.search(line.split('"' + s + '"')[0][-60:] if ('"' + s + '"') in line else ''): continue
        if re.search(r'WaitForChild\("%s"|GetService\("%s"|Attribute\("%s"|FindFirstChild\("%s"' % ((re.escape(s),) * 4), line): continue
        if name == 'NaranxiaClasses' and re.search(r'look|Look|heroNote|model|W\(', line[:line.find(s)][-40:]): continue
        nt += 1
        m = RTS.search(s)
        if m and name == 'NaranxiaDragon' and re.match(r'\s*\{ "\w\d", "', line): m = None  # a skill's name is the server's (checked below)
        if m and not (name == 'NaranxiaClasses' and m.group(0).lower() in ('site',)): fail('RTS', '%s:%d "%s" (%s)' % (name, n, s[:70], m.group(0)))
        m = OLD.search(s)
        if m and not (name == 'NaranxiaLobbyUI' and m.group(0) == 'skill wheel' and 'SIGN' in line): fail('NAME', '%s:%d "%s" (%s)' % (name, n, s[:70], m.group(0)))
    if name in ('NaranxiaClasses',):
        for n, s, line in strings(SRC[name]):
            if re.search(r'\bfmt = |\btext = |textR = |fantasy = |role = ', line) and re.search(r'\bthe dead\b|\blife\b|\bbod(y|ies)\b| px\b|\bArmor\b', s) and ('fmt' in line or 'text' in line or 'fantasy' in line):
                # only the string that follows fmt / text / fantasy / role
                if re.search(r'(fmt|text|textR|fantasy|role) = "%s"' % re.escape(s), line): fail('VOICE', '%s:%d "%s"' % (name, n, s[:70]))
notes.append('texts read in %d hero-facing scripts: %d' % (len(HERO_SCRIPTS), nt))
# ability names are unique (two were "Charge")
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
C = lua.execute(SRC['NaranxiaClasses'])
seen = {}
for k, a in C.ABILITIES.items():
    if a.name in seen: fail('NAME', 'abilities %s and %s share the name "%s"' % (seen[a.name], k, a.name))
    seen[a.name] = k
# the server's broadcasts through the client's filter (NaranxiaClient HERODROP / HEROWORLD): what survives must not talk of the kingdom's stock
cl = SRC['NaranxiaClient']
def lua_list(nm):
    m = re.search(nm + r' = \{(.*?)\}\n', cl, re.S)
    return [x.replace('%d', r'\d') for x in re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(1))] if m else None
DROP, WORLD = lua_list('HERODROP'), lua_list('HEROWORLD')
if DROP is None or WORLD is None: fail('FLOW', 'NaranxiaClient: the toast filter (HERODROP / HEROWORLD) is gone')
else:
    STOCK = re.compile(r'\b(gold|wood|stone|food|peasants?|research|caravan|tribute|scholars|quest)\b', re.I)
    nb = 0
    for name in ('NaranxiaServer', 'NaranxiaBastion', 'NaranxiaSteward', 'NaranxiaHeroKit'):
        for n, line in enumerate(SRC[name].split('\n'), 1):
            for m in re.finditer(r'(?<![\w.:])(?:A\.)?msg\("((?:[^"\\]|\\.)*)"', line):
                t = m.group(1); nb += 1
                tail = line[m.end():]
                full = t + (' 9 gold' if re.search(r'^\s*\.\.[^)]*" (gold|wood|stone|food)', tail) else '')
                t2 = re.sub(r', but relics fall.*$', '!', full); t2 = re.sub(r', 40 gold when it is beaten', '!', t2)
                if 'dragon gold' not in t2 and any(re.search(p, t2) for p in DROP): continue
                if STOCK.search(t2) and not re.search(r'HEROMODE and "', line[:m.start()] + '"'): fail('RTS', '%s:%d broadcast survives the filter: "%s"' % (name, n, t[:80]))
    notes.append('server broadcasts checked against the toast filter: %d' % nb)

# ---------- 2. icons ----------
ICS = lua.execute(SRC['NaranxiaIconSet'])
have = set(ICS.ICONS.keys()) | set(ICS.ALIAS.keys())
for k, s in ICS.ICONS.items():
    if len(s) != 256: fail('ICON', '%s is %d letters' % (k, len(s)))
PAT = [r'\bICS\.(?:draw|label|set|has)\(\s*(?:[\w\.]+\s*,\s*)?"([a-z_]+)"', r'\bS\.(?:draw|has)\(\s*(?:[\w\.]+\s*,\s*)?"([a-z_]+)"', r'(?<![\.\w])icon\(\s*[\w\.]+\s*,\s*"([a-z_]+)"',
       r'(?<![\.\w])ico\(\s*[\w\.]+\s*,\s*"([a-z_]+)"', r'\bicoSet\(\s*[\w\.]+\s*,\s*(?:[^,\n]*?and\s*)?"([a-z_]+)"', r'\b(?:IS|HICS)\.(?:draw|has)\(\s*(?:[\w\.]+\s*,\s*)?"([a-z_]+)"',
       r'\bHICONSET\([^,]+,\s*[^"\n]*"([a-z_]+)"\s*or\s*"([a-z_]+)"', r'(?:zoomIn|zoomOut|rotL|rotR|army) = "([a-z_]+)"']
ids = {}
for name, s in SRC.items():
    if name == 'NaranxiaIconSet': continue
    for p in PAT:
        if 'zoomIn' in p and name not in ('NaranxiaHUDExtra', 'NaranxiaClient'): continue
        for m in re.finditer(p, s):
            for g in m.groups(): ids.setdefault(g, set()).add(name)
OLDSET = {'pause', 'play'}  # the old pictures' own names on the hidden pause plate
for k, fs in sorted(ids.items()):
    if k not in have and k not in OLDSET: fail('ICON', 'no art for "%s" (asked in %s)' % (k, ', '.join(sorted(fs))))
dyn = list(C.ORDER.values()) + list(C.ABILITIES.keys()) + list(C.STATS.keys()) + ['armoury', 'wheel', 'wardrobe', 'pass', 'menu', 'guide', 'gear', 'sound', 'mute']
dyn += re.findall(r'(d\w+) = \{ name = "', (re.search(r'local DRAB = \{.*', SRC['NaranxiaHeroKit']) or re.search('()', '')).group(0))
for cid in C.ORDER.values():
    for nid in C.CLASSES[cid].order.values(): dyn.append(C.CLASSES[cid].nodes[nid].effect.key)
for k in sorted(set(dyn)):
    if k not in have: fail('ICON', 'no art for "%s" (classes, abilities, stats, stations, dragon, plates)' % k)
notes.append('icons: %d in the set, %d literal ids and %d ids from the data all have art' % (len(have), len(ids), len(set(dyn))))
for name in ('NaranxiaKids', 'NaranxiaHero', 'NaranxiaBattleHUD', 'NaranxiaLobbyUI', 'NaranxiaTitle'):
    if 'NaranxiaIcons"' in SRC[name]: fail('ICON', '%s still asks for the old NaranxiaIcons' % name)
if re.search(r'\bABICON\b', SRC['NaranxiaBattleHUD']): fail('ICON', 'NaranxiaBattleHUD: the old kit icon table (ABICON) is back')

# ---------- 3. one truth for numbers ----------
for name, s in SRC.items():
    if 'function M.respawnTime' not in SRC['NaranxiaClasses'] and name == 'NaranxiaClasses': fail('NUMBER', 'NaranxiaClasses.respawnTime is gone')
    if re.search(r'math\.min\(\s*12\s*,\s*3\s*\+\s*0\.5', s): fail('NUMBER', '%s types the respawn rule (use NaranxiaClasses.respawnTime)' % name)
    if name != 'NaranxiaClasses' and re.search(r'HP_K\s*=\s*2\.5\b', s): fail('NUMBER', '%s types the hero life factor (use NaranxiaClasses.HERO_LIFE)' % name)
    if name != 'NaranxiaClasses' and re.search(r'10 \* \w+ \* \w+ \+ 15 \* \w+', s): fail('NUMBER', '%s types the xp curve (use NaranxiaClasses.xpFor)' % name)
if 'C.HERO_LIFE' not in SRC['NaranxiaHeroKit']: fail('NUMBER', 'NaranxiaHeroKit does not read C.HERO_LIFE')
for name, word in (('NaranxiaLobbyUI', 'SLOTNAME'), ('NaranxiaLobbyUI', 'passSteps'), ('NaranxiaTitle', 'local ACH = {')):
    if word in SRC[name]: fail('NUMBER', '%s holds its own copy of catalogue data (%s)' % (name, word))
sv = SRC['NaranxiaServer']
m = re.search(r'd\.max = math\.floor\(\((\d+) \+ (\d+) \* \(l - 1\)\)', sv)
if not m: notes.append('NOTE: the server\'s dragon life line was not found (rewritten?): check NaranxiaClasses.DRAGON_LIFE by hand')
elif C.DRAGON_LIFE is None: fail('NUMBER', 'NaranxiaClasses.DRAGON_LIFE is gone (the screens cannot show a dragon\'s health)')
elif (int(m.group(1)), int(m.group(2))) != (C.DRAGON_LIFE.base, C.DRAGON_LIFE.perLevel): fail('NUMBER', 'dragon life: server %s + %s a level, NaranxiaClasses %s + %s' % (m.group(1), m.group(2), C.DRAGON_LIFE.base, C.DRAGON_LIFE.perLevel))
cool = dict((k, float(v)) for k, v in re.findall(r'\b(ballCool|roarCool|diveCool) = ([\d.]+)', sv))
drab = dict((k, float(v)) for k, v in re.findall(r'(ddive|dball|droar) = \{ name = "[^"]+", cd = ([\d.]+)', SRC['NaranxiaHeroKit']))
for a, b in (('ddive', 'diveCool'), ('dball', 'ballCool'), ('droar', 'roarCool')):
    if a not in drab or b not in cool: notes.append('NOTE: dragon cooldown %s / %s not found: check by hand' % (a, b))
    elif drab[a] != cool[b]: fail('NUMBER', 'dragon %s: the hero bar says %s s, the server waits %s s' % (a, drab[a], cool[b]))
stree = dict((i, (int(p), int(l))) for i, p, l in re.findall(r'\{ "(\w\d)", "\w+", "[^"]+", "[^"]+", (\d+), (\d+), "', sv))
ctree = dict((i, (int(p), int(l))) for i, p, l in re.findall(r'\{ "(\w\d)", "[^"]+", (\d+), (\d+), \d, \d \}', SRC['NaranxiaDragon']))
if not stree or not ctree: notes.append('NOTE: dragon skill tables not found: check by hand')
else:
    for i in sorted(set(stree) | set(ctree)):
        if stree.get(i) != ctree.get(i): fail('NUMBER', 'dragon skill %s: server (price, level) %s, the window shows %s' % (i, stree.get(i), ctree.get(i)))
    sname = dict(re.findall(r'\{ "(\w\d)", "\w+", "([^"]+)", "', sv))
    cname = dict(re.findall(r'\{ "(\w\d)", "([^"]+)", \d+, \d+, \d, \d \}', SRC['NaranxiaDragon']))
    for i in sorted(cname):
        if sname.get(i) != cname[i]: fail('NAME', 'dragon skill %s: the server calls it "%s", the window "%s"' % (i, sname.get(i), cname[i]))
    notes.append('dragon skills: %d names, prices and levels agree between the server and the window' % len(ctree))
# achievements shown exist on the server under the same name
CAT = lua.execute(SRC['NaranxiaCatalog'])
achd = dict(re.findall(r'(\w+) = \{ "([^"]+)", "', sv[sv.find('ACHD = {'):sv.find('ACHD = {') + 6000]))
if CAT.ACHIEVEMENTS is None: fail('NUMBER', 'NaranxiaCatalog.ACHIEVEMENTS is gone')
for a in (CAT.ACHIEVEMENTS.values() if CAT.ACHIEVEMENTS is not None else []):
    if achd and achd.get(a[1]) != a[2]: fail('NUMBER', 'achievement %s: the catalogue says "%s", the server "%s"' % (a[1], a[2], achd.get(a[1])))
# the HUD's slots: the numbers typed where a piece is made are NaranxiaUI.hudLayout's
m = re.search(r'function K\.hudLayout.*?\nend\n', SRC['NaranxiaUI'], re.S)
if not m: fail('NUMBER', 'NaranxiaUI.hudLayout is gone')
else:
    lay = dict((k, int(v)) for k, v in re.findall(r'L\.(\w+) = (?:boss and \d+ or )?(\d+)', m.group(0)))
    if not re.search(r'local ban = label\(gui, UDim2\.new\(0\.5, -450, 0, %d\)' % lay.get('bannerY', -1), cl): fail('NUMBER', 'NaranxiaClient: the banner is not at hudLayout.bannerY')
    if not re.search(r'local bb = new\("Frame", \{ Position = UDim2\.new\(0\.5, -230, 0, %d\)' % lay.get('bossY', -1), SRC['NaranxiaHUDExtra']): fail('NUMBER', 'NaranxiaHUDExtra: the boss bar is not at hudLayout.bossY')
    for name, need in (('NaranxiaKids', 'K.hudLayout('), ('NaranxiaClient', 'NUI.hudLayout('), ('NaranxiaBattleHUD', 'AbsoluteSize.Y - 58')):
        if need not in SRC[name]: fail('NUMBER', '%s places its pieces without the layout (%s)' % (name, need))

# ---------- 4. flow guards ----------
GUARDS = [
 ('NaranxiaTitle', r'GetAttribute\("HeroId"\) or 0\) ~= 0 or lp:GetAttribute\("InGame"\) == true\) then\s*\n\s*start\(\)', 'the title closes itself over a hero in the lobby or the battle'),
 ('NaranxiaGameMenu', r'"Back to the lobby".*FireServer\("hleave"\).*FireServer\("play"\)', 'the game menu has Back to the lobby'),
 ('NaranxiaGameMenu', r'lp:SetAttribute\("Sound", on\)', 'the game menu writes the one mute state'),
 ('NaranxiaHUDExtra', r'go\.Visible = false\n\tif not go\.Visible then return end', 'the old game-over panel stays off (one results panel)'),
 ('NaranxiaHUDExtra', r'local show = not title and lp:GetAttribute\("InGame"\) == true', 'the minimap is the battle\'s'),
 ('NaranxiaHUDExtra', r'bb\.Visible = name ~= "" and not lp:GetAttribute\("Title"\) and lp:GetAttribute\("InGame"\) == true', 'the boss bar is the battle\'s'),
 ('NaranxiaHUDExtra', r'F10 and not lp:GetAttribute\("Title"\) then\n\t\tif not RunS:IsStudio\(\) then return end', 'the test panel is Studio\'s'),
 ('NaranxiaClient', r'if HERO and lp:GetAttribute\("InGame"\) ~= true then ban\.Text, ban2\.Text = "", ""', 'banners are the battle\'s'),
 ('NaranxiaClient', r'if HERO or not NP\.get\("as"\)', 'no autosave command from a hero'),
 ('NaranxiaKids', r'ResultsShown"\) or lp:GetAttribute\("HeroMenu"\)\) then hint\.Visible = false', 'no hint over the results or an altar\'s screen'),
 ('NaranxiaKing', r'if not lp:GetAttribute\("InGame"\) then\n\t\tif not KLOB', 'the lobby camera stays in the yard'),
 ('NaranxiaLobby', r'L:SetAttribute\("Yard", Vector3\.new', 'the yard tells its box'),
 ('NaranxiaSound', r'if lp:GetAttribute\("InGame"\) ~= true then return "calm" end', 'the lobby has its own music'),
 ('NaranxiaProfile', r'API\.fx\(plr, "ok", text\)', 'good news is not sent as a refusal'),
 ('NaranxiaSettings', r'local TAKEN = \{', 'a key the hero uses cannot be rebound away'),
]
for name, pat, what in GUARDS:
    if not re.search(pat, SRC[name], re.S if '.*' in pat else 0): fail('FLOW', '%s: %s' % (name, what))
for row in ('"Quests"', '"Autosave"', '"Pause when away"', 'Peaceful', 'Daily challenge', '"Camera speed"', '"Edge scrolling"', "King's panel", 'Tooltips over units', 'Report a bug'):
    if row in SRC['NaranxiaSettings']: fail('RTS', 'NaranxiaSettings: the row %s is back' % row)
if len(re.findall(r'"\w+"', (re.search(r'P\.KORD = \{([^}]*)\}', SRC['NaranxiaPrefs']) or re.search('()', '')).group(1))) != 8: fail('RTS', 'NaranxiaPrefs.KORD is not the hero\'s eight actions')
notes.append('flow guards checked: %d' % len(GUARDS))

for n in notes: print(n)
if bad:
    print('\n%d DEFECT(S):' % len(bad))
    for b in bad: print('  ' + b)
else: print('OK: no defect of the checked classes in ' + A)
sys.exit(1 if bad else 0)
