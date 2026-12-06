SCRIPT = 'NaranxiaBattleHUD'
WHY = 'The ability bar keeps its foot 58 px over the bottom at any window size (its names ran into the life bar on a small window, the toast sat on it on a tall one); every ability wears its pixel icon (the old kit icons and their table are gone; a class dragon\'s three had letters); the level toast moves to the left, clear of the boss bar, the arrow and the banner; the results rise into place and speak like the rest ("Zombies slain").'
TEST = 'Dragon class: three icons on keys 1 to 3. Gain a level in a boss wave: the toast is on the left, nothing under it. Castle falls: the results slide in.'
EDITS = [
 ('-- ===== level and xp, left of and under the life bar (same pixels as NaranxiaHero\'s bar: 320 x 20, 46 px over the bottom) =====',
  '-- ===== level and xp, left of and under the life bar (NaranxiaHero\'s bar: 320 x 26, 52 px over the bottom; NaranxiaUI.hudLayout) ====='),
 ('\tlocal w = 250\n\tlocal bx = K.box(root, 0, 0, UW, 120)\n\ttoastBox = bx\n\tK.kitCard(bx, UW / 2 - w / 2, 62, w, 46)\n\tK.goldTitle(bx, big, UW / 2, 67, 17, "center", w - 20)\n\tK.T(bx, small, UW / 2, 91, 1, K.KC.txt, { al = "center", w = w - 16, fit = true })\n',
  '\t-- hd-quality4: on the left at mid height: the top centre is the boss bar\'s, the arrow\'s and the banner\'s\n'
  '\tlocal w = 250\n\tlocal bx = K.box(root, 0, 0, w + 16, 210)\n\ttoastBox = bx\n\tK.kitCard(bx, 8, 150, w, 46)\n\tK.goldTitle(bx, big, 8 + w / 2, 155, 17, "center", w - 20)\n\tK.T(bx, small, 8 + w / 2, 179, 1, K.KC.txt, { al = "center", w = w - 16, fit = true })\n\tK.slideIn(bx)\n'),
 ('if t1 > t0 then toast(tier.name .. "!", C.CLASSES[id].name .. " level " .. lv .. ": a new look and a skill point")\n\t\telse toast("Level " .. lv, "One more point for the skill wheel") end',
  'if t1 > t0 then toast(tier.name .. "!", C.CLASSES[id].name .. " level " .. lv .. ": a new look and a skill point")\n\t\telse toast("Level " .. lv .. "!", "+1 point for your Skill wheel") end'),
 ('-- KIDS: the kit\'s icon of an ability when it has one that fits (else two letters)\nlocal ABICON = { heal = "heart", sanctuary = "heart", revive = "plus", taunt = "skull", roar = "skull", whirl = "sword", rage = "sword", charge = "knight", smash = "hammer",\n\tguard = "plate", ward = "plate", barrier = "wall", barricade = "wall", rally = "rally", banner = "bannerman", squad = "army", haste = "ff", blink = "ff",\n\tvolley = "archer", pierce_shot = "ballista", turret = "tower", repair = "repair", trap = "dig", snare = "dig", tar = "dig", bomb = "cannon", bombard = "trebuchet",\n\tfire = "torch", breath = "torch" }\n-- hd-lobby2: the pixel icon set has an icon for every ability key (NaranxiaIconSet); the kit\'s icons and the letters stay as fallbacks\n',
  '-- the pixel icon set has an icon for every ability key, a class dragon\'s three included (NaranxiaIconSet); letters only if it is missing\n'),
 ('\t\telseif ABICON[a.key] then face = K.icon(btn, ABICON[a.key], d * 0.19, d * 0.19, d * 0.62)\n', ''),
 ('\tlocal x, y0 = math.floor(UW / 2 - tot / 2), UH - 46 - s\n',
  '\t-- hd-quality4: the names under the discs end 58 px over the bottom at any scale (NaranxiaUI.hudLayout abilityBottom)\n'
  '\tlocal usc = root:FindFirstChildOfClass("UIScale")\n'
  '\tlocal px1 = K.Z * math.max(0.01, usc and usc.Scale or 1)\n'
  '\tlocal x, y0 = math.floor(UW / 2 - tot / 2), math.floor((gui.AbsoluteSize.Y - 58) / px1) - 16 - s\n'),
 ('\tresBox = K.box(root, 0, 0, UW, UH)\n\tK.R(resBox, 0, 0, UW, UH, hex("090a0f"), 0.55)\n\tK.menuPanel(resBox, x, y, w, h)\n\tK.goldTitle(resBox, "The castle has fallen", UW / 2, y + 12, 18, "center", w - 30)\n',
  '\tresBox = K.box(root, 0, 0, UW, UH)\n\tK.R(resBox, 0, -8, UW, UH + 16, hex("090a0f"), 0.55)\n\tK.menuPanel(resBox, x, y, w, h)\n\tK.goldTitle(resBox, "The castle has fallen!", UW / 2, y + 12, 18, "center", w - 30)\n\tK.slideIn(resBox)\n'),
 ('local rows = { { "Waves held", r.waves }, { "Kills", r.kills }, { "Class xp gained", r.xp and ("+" .. tostring(r.xp)) }, { "Level", lvText },',
  'local rows = { { "Waves held", r.waves }, { "Zombies slain", r.kills }, { "Class xp", r.xp and ("+" .. tostring(r.xp)) }, { "Level", lvText },'),
]
