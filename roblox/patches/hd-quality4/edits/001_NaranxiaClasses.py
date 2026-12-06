SCRIPT = 'NaranxiaClasses'
WHY = 'One voice and one truth: "zombies" and "health" everywhere, Armour, Bomb (two abilities were named Charge), a guard text without "with a radius"; the hero life factor, the respawn rule and the Dragon class life in one place (heroLife, respawnTime) for the server and every screen.'
TEST = 'Skill wheel: hover Shield wall (no "with a radius"), a Cleave node says "zombies"; Armoury shows the same health as the battle bar.'
def L(k): return k
EDITS = [
 ('M.GAMEPASS = { king = 0, dragon = 0 }\n',
  'M.GAMEPASS = { king = 0, dragon = 0 }\n\n'
  '-- hd-quality4, one truth for the numbers every screen shows:\n'
  '-- a hero has HERO_LIFE times the health statsFor gives (NaranxiaHeroKit uses it; the screens show M.heroLife)\n'
  'M.HERO_LIFE = 2.5\n'
  '-- a fallen hero is back after base + perWave seconds a wave, max at most, cut by his Second wind (percent)\n'
  'M.RESPAWN = { base = 3, perWave = 0.5, max = 12 }\n'
  'function M.respawnTime(wave, secondWind)\n'
  '\treturn math.min(M.RESPAWN.max, M.RESPAWN.base + M.RESPAWN.perWave * (wave or 0)) * (1 - (secondWind or 0) / 100)\n'
  'end\n'
  '-- the Dragon class flies the rider\'s dragon: its health follows the rider\'s rule (NaranxiaServer: 220 + 25 a level), not the class base\n'
  'M.DRAGON_LIFE = { base = 220, perLevel = 25 }\n'),
 ('armor = { name = "Armor",', 'armor = { name = "Armour",'),
 ('fmt = "+%s life a second" }', 'fmt = "+%s health a second" }'),
 ('comes back as life" }', 'comes back as health" }'),
 ('fmt = "%s%% of a melee blow taken is returned" }', 'fmt = "%s%% of a hit you take is sent back" }'),
 ('also strikes the dead next to the target" }', 'also strikes the zombies next to the target" }'),
 ('fmt = "missiles and thrusts go through +%s more body" }', 'fmt = "arrows and thrusts go through +%s more zombie" }'),
 ('fmt = "+%s px burst radius on every hit" }', 'fmt = "every hit bursts wider around its target" }'),
 ('as your life runs out" }', 'as your health runs out" }'),
 ('fmt = "your squad has +%s%% life and damage" }', 'fmt = "your squad has +%s%% health and damage" }'),
 ('fmt = "back in the fight %s%% sooner after a death" }', 'fmt = "back in the fight %s%% sooner after a fall" }'),
 ('text = "You take {v}% less damage for {dur} s; with a radius, the allies within it too." }',
  'text = "You take {v}% less damage for {dur} s.", textR = "You and the allies within {r} tiles take {v}% less damage for {dur} s." }'),
 ('text = "The dead within {r} tiles turn on you for {dur} s." }', 'text = "The zombies within {r} tiles turn on you for {dur} s." }'),
 ('get {v}% of their life back." }', 'get {v}% of their health back." }'),
 ('regain {v}% of their life a second." }', 'regain {v}% of their health a second." }'),
 ('a shield worth {v}% of their life for {dur} s." }', 'a shield worth {v}% of their health for {dur} s." }'),
 ('text = "Fallen players within {r} tiles stand up with {v}% of their life." }', 'text = "Fallen heroes within {r} tiles stand up with {v}% of their health." }'),
 ('text = "A rain of missiles on a spot', 'text = "A rain of arrows on a spot'),
 ('text = "The dead within {r} tiles of the spot are held for {dur} s." }', 'text = "The zombies within {r} tiles of the spot are held for {dur} s." }'),
 ('{v} damage to each body that falls in.', '{v} damage to each zombie that falls in.'),
 ('where the dead walk {v}% slower; fire lights tar." }', 'where the zombies walk {v}% slower; fire lights tar." }'),
 ('Hold to mend a wall, gate or building: {v} life a second." }', 'Hold to mend a wall, gate or building: {v} health a second." }'),
 ('text = "Raise a wall piece with {v} life for {dur} s." }', 'text = "Raise a wall piece with {v} health for {dur} s." }'),
 ('bomb = { name = "Charge", unit = "flat", scale = "power", text = "Throw a charge: {v} damage within {r} tiles." }',
  'bomb = { name = "Bomb", unit = "flat", scale = "power", text = "Throw a bomb: {v} damage within {r} tiles." }'),
 ('within {r} tiles, the dead crawl for {dur} s." }', 'within {r} tiles, the zombies crawl for {dur} s." }'),
 ('roar = { name = "Roar", unit = "pct", text = "The dead within {r} tiles', 'roar = { name = "Roar", unit = "pct", text = "The zombies within {r} tiles'),
 ('fantasy = "Rage: the lower his life, the harder the axe falls."', 'fantasy = "Rage: the lower his health, the harder the axe falls."'),
 ('light in the deep night and fire on the dead."', 'light in the deep night and fire on the zombies."'),
 ('no one dies near him, and the dead come back."', 'no one falls near him, and the fallen stand up again."'),
 ('fantasy = "Turns his faith on the dead: smites, banishes and burns them."', 'fantasy = "Turns his faith on the zombies: smites, banishes and burns them."'),
 ('fantasy = "Lightning that jumps from body to body, faster and faster."', 'fantasy = "Lightning that jumps from zombie to zombie, faster and faster."'),
 # the sentence of a grant: the wide form when the grant has a radius
 ('\tlocal ab = M.ABILITIES[e.key]\n\tlocal s = ab.text\n', '\tlocal ab = M.ABILITIES[e.key]\n\tlocal s = (ab.textR and (e.radius or 0) > 0) and ab.textR or ab.text\n'),
 # helpers before the wheel layout
 ('-- where each node sits on the round UI:',
  '-- hd-quality4: the health a hero of this class really has in the battle (st = M.statsFor(...)): what the life bar shows.\n'
  '-- The Dragon class follows the rider\'s rule with the wheel\'s health nodes on top (NaranxiaHeroKit.dragon: hpW).\n'
  'function M.heroLife(classId, st)\n'
  '\tif not st then\n'
  '\t\treturn 0\n'
  '\tend\n'
  '\tlocal c = M.CLASSES[classId]\n'
  '\tif c and c.flies then\n'
  '\t\tlocal plain = c.base.hp * (1 + M.HP_PER_LEVEL * (st.level - 1))\n'
  '\t\treturn math.floor((M.DRAGON_LIFE.base + M.DRAGON_LIFE.perLevel * (st.level - 1)) * M.HERO_LIFE * (plain > 0 and st.hp / plain or 1))\n'
  '\tend\n'
  '\treturn math.floor(st.hp * M.HERO_LIFE + 0.5)\n'
  'end\n\n'
  '-- where each node sits on the round UI:'),
]
