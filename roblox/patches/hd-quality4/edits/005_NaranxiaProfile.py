SCRIPT = 'NaranxiaProfile'
WHY = 'A refusal and a success no longer look the same: successes go as Fx "ok" (green line, coin sound), refusals stay "msg" (red, error sound). The level-up line is left to the battle HUD\'s own toast (it was shown twice); "stand" is "altar" like everywhere else.'
TEST = 'Wardrobe: buy an item -> a green line and the coin sound; buy one too dear -> a red line and the error sound.'
EDITS = [
 ('local function tell(plr, text)\n\tif API and API.tell then API.tell(plr, text) end\nend\n',
  'local function tell(plr, text)\n\tif API and API.tell then API.tell(plr, text) end\nend\n'
  '-- hd-quality4: good news (a purchase, a reward, a class opened) goes as Fx "ok": the screens show it green, with the coin sound\n'
  'local function good(plr, text)\n\tif API and API.fx then API.fx(plr, "ok", text) else tell(plr, text) end\nend\n'),
 ('\t\ttell(plr, C.CLASSES[classId].name .. " level " .. l1 .. "! One more point for the skill wheel")\n', ''),
 ('then tell(plr, "New class unlocked: " .. C.CLASSES[u.class].name) end', 'then good(plr, "New class unlocked: " .. C.CLASSES[u.class].name) end'),
 ('tell(plr, "Pass tier " .. t1 .. " reached: a reward waits at the Pass stand")', 'good(plr, "Pass tier " .. t1 .. " reached: a reward waits at the Pass altar")'),
 ('needs = "Take the skill before it first", ring = "Take more skills of this path first"', 'needs = "Learn the skill before it first", ring = "Learn more skills of this path first"'),
 ('tell(plr, C.CLASSES[a].name .. ": skill points returned")', 'good(plr, C.CLASSES[a].name .. ": skill points returned")'),
 ('tell(plr, it.name .. " bought")', 'good(plr, it.name .. " bought")'),
 ('tell(plr, "The premium track needs the season pass")', 'tell(plr, "Buy Premium to claim the premium track")'),
 ('tell(plr, "Pass tier " .. tier .. ": " .. rw.amount .. " coins")', 'good(plr, "Pass tier " .. tier .. ": +" .. rw.amount .. " coins")'),
 ('tell(plr, "Pass tier " .. tier .. ": " .. CAT.ITEMS[rw.id].name', 'good(plr, "Pass tier " .. tier .. ": " .. CAT.ITEMS[rw.id].name'),
 ('tell(plr, "Pass tier " .. tier .. ": the " .. C.CLASSES[rw.id].name .. " joins your armoury")', 'good(plr, "Pass tier " .. tier .. ": the " .. C.CLASSES[rw.id].name .. " joins your Armoury")'),
]
