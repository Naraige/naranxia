SCRIPT = 'NaranxiaKids'
WHY = 'One icon set (the old NaranxiaIcons is no longer required or used); hints sit where NaranxiaUI.hudLayout says (under the top bar in the lobby, over the toast in the battle: they covered the hero and the toast), never over the results or an altar\'s screen; a lobby hint for the altars; the arrow steps under the boss bar; the top strip no longer touches the right plates on a narrow window; a locked class says "Account level N" like the Armoury.'
TEST = 'First visit: "Walk: W A S D" under the top bar, then "Altars: walk up, press E". Boss wave: boss bar, then the arrow under it.'
EDITS = [
 ('local ICONS = require(RS:WaitForChild("NaranxiaIcons"))\n-- hd-lobby2: the pixel icon set (NaranxiaIconSet) when it is there; the game\'s old icons stay as the fallback\n',
  '-- the pixel icon set (NaranxiaIconSet): the only one (hd-quality4: the old NaranxiaIcons is not used any more)\n'),
 ('\tif ICS and ICS.has(id) then return ICS.label(parent, id, pos, size) end\n\treturn ICONS.label(parent, old or id, pos, size)\nend\n',
  '\tif ICS and ICS.has(id) then return ICS.label(parent, id, pos, size) end\n\treturn K.new("Frame", { Position = pos, Size = size, BackgroundTransparency = 1 }, parent)\nend\n'),
 ('\tif l.ClassName == "Frame" then if ICS.has(id) then ICS.set(l, id) end\n\telse ICONS.set(l, old or id) end\nend\n',
  '\tif ICS and ICS.has(id) then ICS.set(l, id) end\nend\n'),
 ('local HINTS = { w = "Walk: W A S D", c = "Protect the castle!", h = "Hold click to hit!", p = "Press 1 for your power!" }',
  'local hintLobby = false -- the hint on screen was shown in the lobby (else in the battle)\nlocal HINTS = { w = "Walk: W A S D", a = "Altars: walk up, press E", c = "Protect the castle!", h = "Hold click to hit!", p = "Press 1: your ability!" }'),
 ('\thint.Position = UDim2.new(0.5, 0, 1, y or -200)\n',
  '\t-- hd-quality4: where NaranxiaUI.hudLayout says: under the top bar in the lobby (y given), over the toast in the battle\n'
  '\tlocal sz = gui.AbsoluteSize\n'
  '\tlocal L = K.hudLayout(math.max(1, sz.X), math.max(1, sz.Y))\n'
  '\thintLobby = y and true or false\n'
  '\tif y then hint.AnchorPoint = Vector2.new(0.5, 0) hint.Position = UDim2.new(0.5, 0, 0, L.lobbyHintY)\n'
  '\telse hint.AnchorPoint = Vector2.new(0.5, 1) hint.Position = UDim2.new(0.5, 0, 0, L.hintBottom) end\n'),
 ('local CICON = { king = "crown", dragon = "torch", knight = "knight", archer = "archer", spearman = "spearman", bannerman = "bannerman", captain = "captain", engineer = "engineer",\n\tmage = "envoy", priest = "envoy" }\n', ''),
 ('\ticoSet(cardI, id, CICON[id] or "knight")\n', '\ticoSet(cardI, id)\n'),
 ('\tif cardI.ClassName == "Frame" then ICS.fade(cardI, ok and 0 or 0.6) else cardI.ImageTransparency = ok and 0 or 0.6 end\n', '\tif ICS then ICS.fade(cardI, ok and 0 or 0.6) end\n'),
 ('cardT.Text = (why == "account") and ("Reach level " .. tostring(c.unlock.level)) or "Game pass"', 'cardT.Text = (why == "account") and ("Account level " .. tostring(c.unlock.level)) or "Game pass"'),
 ('\ttopS.Scale = math.clamp((w - 400) / 620, 0.55, 1)\n', '\ttopS.Scale = math.clamp((w - 440) / 620, 0.55, 1) -- hd-quality4: 220 px each side for the name and the five plates\n'),
 ('\tif hint.Visible and now > hintT then hint.Visible = false end\n',
  '\tif hint.Visible and (now > hintT or lp:GetAttribute("ResultsShown") or lp:GetAttribute("HeroMenu")) then hint.Visible = false end -- never over a panel\n'),
 ('\t\tset(comp, "Visible", tx ~= nil and m ~= nil)\n',
  '\t\tset(comp, "Visible", tx ~= nil and m ~= nil)\n'
  '\t\t-- hd-quality4: the arrow steps down while the boss bar shows (NaranxiaUI.hudLayout)\n'
  '\t\tlocal ay = K.hudLayout(1, 1, (State:GetAttribute("BossName") or "") ~= "").arrowY\n'
  '\t\tif comp.Position.Y.Offset ~= ay then comp.Position = UDim2.new(0.5, 0, 0, ay) end\n'),
 ('\tif lobby then\n\t\tdrawCard()\n\t\tsayHint("w", -300)\n\tend\n',
  '\tif lobby then\n\t\tdrawCard()\n\t\tif not SEEN.w then sayHint("w", true) else sayHint("a", true) end\n\tend\n'
  '\t-- a hint belongs to the place it was shown in: gone when he leaves it (a lobby hint over the battle\'s arrow, a battle hint over PLAY)\n'
  '\tif hint.Visible and ((not fight and not lobby) or (hintLobby and not lobby) or (not hintLobby and not fight)) then hint.Visible = false end\n'),
]
