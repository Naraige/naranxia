#!/usr/bin/env python3
# Builds the hd-lobby2 patches from place_next (the scripts as they run in Studio) and the sources of this folder.
# Each edit's "old" is cut from the current text, so a script that changed since fails here, not in Studio.
import json, os, re, sys, subprocess
H = os.path.dirname(os.path.abspath(__file__)) + '/'
P = '/tmp/claude-0/rpwt/roblox/place_next/'
subprocess.check_call([sys.executable, H + 'icons_sheet.py'])
subprocess.check_call([sys.executable, H + 'icons_lua.py'])
for f in os.listdir(H):
    if re.match(r'\d\d\d-.*\.json$', f): os.remove(H + f)
N = [0]
def out(name, d):
    N[0] += 1
    fn = '%03d-%s.json' % (N[0], name)
    json.dump(d, open(H + fn, 'w'), indent=1)
    print(fn, ('%d edits' % len(d['edits'])) if 'edits' in d else ('new %s, %d chars' % (d['kind'], len(d['source']))))
def new(name, kind, parent, src): out(name, {'script': name, 'kind': kind, 'parent': parent, 'source': open(H + 'src/' + src).read()})
class Ed:
    def __init__(s, script, file): s.script, s.src, s.cur, s.edits = script, open(P + file).read(), open(P + file).read(), []
    def rep(s, old, new):
        assert s.cur.count(old) == 1, (s.script, s.cur.count(old), old[:90])
        s.cur = s.cur.replace(old, new, 1); s.edits.append({'old': old, 'new': new})
    def cut(s, a, b, incl=False):
        # the text from marker a up to marker b (b left in place unless incl)
        assert s.cur.count(a) == 1, (s.script, 'start', s.cur.count(a), a[:80])
        i = s.cur.index(a)
        j = s.cur.index(b, i + len(a)) if b else len(s.cur)
        if incl: j += len(b)
        return s.cur[i:j]
    def region(s, a, b, new, incl=False): s.rep(s.cut(a, b, incl), new)
    def done(s): out(s.script, {'script': s.script, 'edits': s.edits})

new('NaranxiaIconSet', 'ModuleScript', 'ReplicatedStorage', 'NaranxiaIconSet.module.lua')
new('NaranxiaLobby', 'ModuleScript', 'ServerScriptService', 'NaranxiaLobby.module.lua')

# ============================================================ NaranxiaBastion ============================================================
e = Ed('NaranxiaBastion', 'NaranxiaBastion.module.lua')
e.rep('''-- where the n-th hero stands when he comes to the lobby: rows before the portal, on the gate side
local slotN = 0''', '''-- hd-lobby2: the courtyard is built by the module NaranxiaLobby (ServerScriptService): same place, same walk, same portal and stands.
-- The plain yard above stays as the fallback when the module is missing or fails.
local function buildLobby2()
	local ok, e = pcall(function()
		local mod = require(SSS:WaitForChild("NaranxiaLobby", 5))
		local _, label = mod.build(LOBBY)
		if not label then error("no portal label") end
		portalL = label
	end)
	if not ok then
		warn("NaranxiaBastion lobby2: " .. tostring(e))
		buildLobby()
	end
end

-- where the n-th hero stands when he comes to the lobby: rows before the portal, on the gate side
local slotN = 0''')
e.rep('''	setSession("boot")
	buildLobby()
''', '''	setSession("boot")
	buildLobby2()
''')
e.done()

# ============================================================ NaranxiaLobbyUI ============================================================
e = Ed('NaranxiaLobbyUI', 'NaranxiaLobbyUI.client.lua')
e.rep('''-- Wardrobe (looks only) and Pass. A screen opens when the hero walks up to its stand, from the button row at the bottom of the
-- lobby, or with the keys 1 to 4; Backspace or the X closes it.''', '''-- Wardrobe (looks only) and Pass. hd-lobby2: a screen opens only at its altar. Walking up shows a prompt over it (the E key and
-- "Open"; a click or a tap on the altar or on its marker works too); a step away, Backspace, Escape, the X or a click beside the panel
-- closes it. The screens are panels of about 70 % of the window over a soft veil: the yard stays in sight around them.''')
e.rep('''local CAT -- NaranxiaCatalog once it is there
''', '''local CAT -- NaranxiaCatalog once it is there
-- hd-lobby2: the pixel icon set (NaranxiaIconSet); without it the screens fall back on letters
local ICS
do
	local m = RS:WaitForChild("NaranxiaIconSet", 10)
	if m then
		local ok, v = pcall(require, m)
		if ok and type(v) == "table" and type(v.draw) == "function" then ICS = v end
	end
end
-- an icon in the kit's design units (nil when the set or the icon is missing)
local function icon(p, id, x, y, s, z, badge)
	if not ICS or not ICS.has(id) then return nil end
	return ICS.draw(p, id, { pos = K.U2(x, y), size = K.U2(s, s), z = z, badge = badge })
end
''')
e.region('local function buildArmoury(h, b, p)\n', '\n-- ============================================================ SKILL WHEEL', open(H + 'src/lobbyui_armoury.lua').read())
e.rep('''local function specIndex(c, node) return''', '''-- the icon of a node: its ability or its stat, with a small plus when it makes an ability stronger
local function nodeIcon(node)
	if not ICS then return nil end
	local e = node.effect
	return ICS.forNode(e.key, e.up and C.ABILITIES[e.key] ~= nil)
end
local function specIndex(c, node) return''')
auto = e.cut('\t\t\tlocal have, plan, free = {}, {}, left\n', '\t\tend, { dis = busy })\n')
head = open(H + 'src/lobbyui_wheel.lua').read()
assert head.count('--AUTO--\n') == 1
e.region('local function buildWheel(h, b, p)\n', '\tlocal wb = K.box(h, b.x + sw + 6, b.y + math.floor((b.h - D) / 2), D, D)\n', head.replace('--AUTO--\n', auto), incl=True)
lab = e.cut('\t\tlocal lab = K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = abbr(node)', '\t\tbtn.MouseEnter:Connect(function()\n')
e.rep(lab, '''		-- hd-lobby2: the node shows its icon; the three letters stay for a node without one
		local iid, badge = nodeIcon(node)
		local ic = iid and ICS.draw(btn, iid, { pos = UDim2.fromScale(0.14, 0.14), size = UDim2.fromScale(0.72, 0.72), z = 5, badge = badge })
		if ic then
			if not has and not can then ICS.fade(ic, 0.6) end
		else
''' + ''.join('\t' + l + '\n' for l in lab.rstrip('\n').split('\n')) + '''		end
''')
e.rep('\t\t\tdrawNode(id)\n\t\t\tdrawSummary(can and id or nil)\n', '\t\t\tdrawNode(id)\n')
e.rep('\t\t\tdrawNode(V.node)\n\t\t\tdrawSummary(nil)\n', '\t\t\tdrawNode(V.node)\n')
e.rep('\tdrawNode(V.node)\n\tdrawSummary(nil)\nend\n', '\tdrawNode(V.node)\nend\n')
mark = '''				if mark then K.new("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = mark, FontFace = K.BODYB, TextSize = 18, TextColor3 = hex("2a1804") }, sq) end
'''
e.rep(mark, '''				-- hd-lobby2: coins and classes wear their icon
				local r0 = tbl(tbl(P.tiers[i])[track])
				local rid = (r0.kind == "coins" and "coin") or (r0.kind == "class" and r0.id) or nil
				local ric = rid and ICS and ICS.has(rid) and ICS.draw(sq, rid, { z = 2 })
				if ric then sq.BackgroundTransparency = 1 end
''' + mark.replace('if mark then', 'if mark and not ric then'))
e.region('\tholder = K.box(root, 0, 0, UW, UH)\n\tholder.Active = true\n', '\tlocal ok, err = pcall(function()\n', open(H + 'src/lobbyui_panel.lua').read())
e.rep('''	K.footer(holder, UW, UH, { { "Bksp", "Close" }, { "1", "Armoury" }, { "2", "Skills" }, { "3", "Wardrobe" }, { "4", "Pass" } })
''', '''	K.footer(holder, UW, UH, { { "Bksp", "Close" } }, { band = false, cy = math.min(UH - 8, (V.panelEnd or UH) + 11) })
''')
e.region('-- ============================================================ keys ============================================================\n', None, open(H + 'src/lobbyui_altars.lua').read())
e.done()
open(H + 'src/NaranxiaLobbyUI.client.lua', 'w').write(e.cur)

# ============================================================ NaranxiaKids ============================================================
e = Ed('NaranxiaKids', 'NaranxiaKids.client.lua')
e.rep('''local ICONS = require(RS:WaitForChild("NaranxiaIcons"))
''', '''local ICONS = require(RS:WaitForChild("NaranxiaIcons"))
-- hd-lobby2: the pixel icon set (NaranxiaIconSet) when it is there; the game's old icons stay as the fallback
local ICS
do
	local m = RS:WaitForChild("NaranxiaIconSet", 10)
	if m then
		local ok, v = pcall(require, m)
		if ok and type(v) == "table" and type(v.label) == "function" then ICS = v end
	end
end
local function ico(parent, id, pos, size, old)
	if ICS and ICS.has(id) then return ICS.label(parent, id, pos, size) end
	return ICONS.label(parent, old or id, pos, size)
end
local function icoSet(l, id, old)
	if l.ClassName == "Frame" then if ICS.has(id) then ICS.set(l, id) end
	else ICONS.set(l, old or id) end
end
''')
e.rep('ICONS.label(top, "castle", UDim2.new(0, 160, 0, 6), UDim2.new(0, 36, 0, 36))', 'ico(top, "castle", UDim2.new(0, 160, 0, 6), UDim2.new(0, 36, 0, 36))')
e.rep('local timeI = ICONS.label(top, "clock", ', 'local timeI = ico(top, "clock", ')
e.rep('ICONS.label(top, "sword", UDim2.new(0, 534, 0, 10)', 'ico(top, "sword", UDim2.new(0, 534, 0, 10)')
e.rep('local cardI = ICONS.label(card, "knight", ', 'local cardI = ico(card, "knight", ')
e.rep('	ICONS.set(cardI, CICON[id] or "knight")\n', '	icoSet(cardI, id, CICON[id] or "knight")\n')
e.rep('	cardI.ImageTransparency = ok and 0 or 0.6\n', '	if cardI.ClassName == "Frame" then ICS.fade(cardI, ok and 0 or 0.6) else cardI.ImageTransparency = ok and 0 or 0.6 end\n')
e.rep('if icon ~= timeIcon then timeIcon = icon ICONS.set(timeI, icon) end', 'if icon ~= timeIcon then timeIcon = icon icoSet(timeI, icon == "skull" and "zombie" or icon, icon) end')
e.done()

# ============================================================ NaranxiaBattleHUD ============================================================
e = Ed('NaranxiaBattleHUD', 'NaranxiaBattleHUD.client.lua')
e.rep('''	fire = "torch", breath = "torch" }
local function buildAbilities()''', '''	fire = "torch", breath = "torch" }
-- hd-lobby2: the pixel icon set has an icon for every ability key (NaranxiaIconSet); the kit's icons and the letters stay as fallbacks
local ICS
do
	local m = game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaIconSet", 10)
	if m then
		local ok, v = pcall(require, m)
		if ok and type(v) == "table" and type(v.draw) == "function" then ICS = v end
	end
end
local function fadeFace(f, t)
	if f.ClassName == "ImageLabel" then f.ImageTransparency = t
	elseif f.ClassName == "Frame" then if ICS then ICS.fade(f, t) end
	else f.TextTransparency = t end
end
local function buildAbilities()''')
e.rep('''		if ABICON[a.key] then face = K.icon(btn, ABICON[a.key], d * 0.19, d * 0.19, d * 0.62)''', '''		if ICS and ICS.has(a.key) then face = ICS.draw(btn, a.key, { pos = K.U2(d * 0.15, d * 0.15), size = K.U2(d * 0.7, d * 0.7), z = 2 })
		elseif ABICON[a.key] then face = K.icon(btn, ABICON[a.key], d * 0.19, d * 0.19, d * 0.62)''')
e.rep('				if sl.face.ClassName == "ImageLabel" then sl.face.ImageTransparency = 0.75 else sl.face.TextTransparency = 0.75 end', '				fadeFace(sl.face, 0.75)')
e.rep('			if sl.face.ClassName == "ImageLabel" then sl.face.ImageTransparency = 0 else sl.face.TextTransparency = 0 end', '			fadeFace(sl.face, 0)')
e.done()

# ============================================================ NaranxiaHero ============================================================
e = Ed('NaranxiaHero', 'NaranxiaHero.client.lua')
e.rep('''	local ic = require(game:GetService("ReplicatedStorage"):WaitForChild("NaranxiaIcons", 10)).label(lifeBg, "heart", UDim2.new(0, 4, 0.5, -10), UDim2.new(0, 20, 0, 20))
	ic.ZIndex = 2
''', '''	-- hd-lobby2: the heart of the pixel icon set when it is there
	local RS0 = game:GetService("ReplicatedStorage")
	local okS, S = pcall(function() return require(RS0:WaitForChild("NaranxiaIconSet", 5)) end)
	if okS and type(S) == "table" and S.has("heart") then
		S.draw(lifeBg, "heart", { pos = UDim2.new(0, 4, 0.5, -10), size = UDim2.new(0, 20, 0, 20), z = 2 })
	else
		local ic = require(RS0:WaitForChild("NaranxiaIcons", 10)).label(lifeBg, "heart", UDim2.new(0, 4, 0.5, -10), UDim2.new(0, 20, 0, 20))
		ic.ZIndex = 2
	end
''')
e.rep('''		set(play, "Visible", not inGame and (ses == "idle" or ses == "run") and (lp:GetAttribute("HeroId") or 0) ~= 0)''',
      '''		set(play, "Visible", not inGame and (ses == "idle" or ses == "run") and (lp:GetAttribute("HeroId") or 0) ~= 0 and not lp:GetAttribute("HeroMenu")) -- hd-lobby2: not under an altar's panel''')
e.done()
