SCRIPT = 'NaranxiaSound'
WHY = 'The lobby has its own calm music and no longer hears the battle\'s horns, alarms and stingers; the hero\'s own moments get the game\'s sounds: an altar opens / closes, through the portal, a fall, back on his feet, a level, a reward (coin), a refusal (error), an ability cast by any hero.'
TEST = 'Lobby during a wave: calm music, no alarm. Open an altar: open / close. Buy an item: coin. Cast an ability: its sound. Fall: die, then spawn.'
EDITS = [
 ('\tif lp:GetAttribute("Title") then return "menu" end\n',
  '\tif lp:GetAttribute("Title") then return "menu" end\n'
  '\tif lp:GetAttribute("InGame") ~= true then return "calm" end -- hd-quality4: the lobby is not the battle\n'),
 ('\tif lastPh == "wave" and ph == "rest" then sting("triumph") elseif ph == "over" then sting("defeat") end',
  '\tif lp:GetAttribute("InGame") ~= true then lastPh = ph return end -- the stingers are the battle\'s\n'
  '\tif lastPh == "wave" and ph == "rest" then sting("triumph") elseif ph == "over" then sting("defeat") end'),
 ('local MSG = {\n',
  '-- hd-quality4: the refusals of the heroes\' game (NaranxiaProfile, NaranxiaBastion) sound like the game\'s refusals\n'
  'local HEROERR = { "is locked$", "^No skill point", "^Only one", "^You already", "not unlocked yet$", "cannot be bought", "not reached yet$", "^Already claimed",\n'
  '\t"^Buy Premium", "^Choose your class", "^Reset your skills", "^The portal is closed", "still loading$", "opens at account level", "^That skill", "could not be loaded" }\n'
  '-- the sound of an ability cast (the unit\'s attribute Cast = "<key>|n", NaranxiaHeroKit); bomb, bombard and roar have the server\'s own\n'
  'CASTSND = { guard = "clank", ward = "clank", barrier = "clank", barricade = "build", taunt = "kingcry", rally = "kingcry", banner = "kingcry", squad = "kingcry",\n'
  '\thaste = "whoosh", charge = "kingcharge", blink = "whoosh", whirl = "sword", smash = "sword", rage = "growl", heal = "heal", sanctuary = "heal", revive = "heal",\n'
  '\tmark = "tick", volley = "arrow", pierce_shot = "bolt", snare = "net", trap = "dirt", tar = "dirt", turret = "build", repair = "build", fire = "fuse", frost = "frost",\n'
  '\tstorm = "bolt", breath = "dragonbreath" }\n'
  'local MSG = {\n'),
 ('\telseif kind == "msg" and type(a) == "string" then local n = match(MSG, a) if n then snd(n) end\n\telseif kind == "banner" and type(a) == "string" and a ~= "" then\n',
  '\telseif kind == "msg" and type(a) == "string" then\n'
  '\t\tlocal n = match(MSG, a)\n'
  '\t\tif not n then for _, p in ipairs(HEROERR) do if a:find(p) then n = "err" break end end end\n'
  '\t\t-- the world\'s own news (night, alarms, caravans) is not for the lobby\n'
  '\t\tif n and (n == "err" or lp:GetAttribute("InGame") == true) then snd(n) end\n'
  '\telseif kind == "ok" and type(a) == "string" then snd(a:find("coin") and "coin" or "ok")\n'
  '\telseif kind == "LevelUp" then snd("fanfare")\n'
  '\telseif kind == "banner" and type(a) == "string" and a ~= "" and lp:GetAttribute("InGame") == true then\n'),
 ('\tif State:GetAttribute("Phase") == "rest" and State:GetAttribute("Timer") == 10 then snd("horn") end',
  '\tif State:GetAttribute("Phase") == "rest" and State:GetAttribute("Timer") == 10 and lp:GetAttribute("InGame") == true then snd("horn") end'),
 ('if hp < hp0 and os.clock() - alertT > 8 and State:GetAttribute("Phase") == "wave" then',
  'if hp < hp0 and os.clock() - alertT > 8 and State:GetAttribute("Phase") == "wave" and lp:GetAttribute("InGame") == true then'),
 ('\tif not zed then hurtWatch(m) end\n',
  '\tif not zed then\n'
  '\t\thurtWatch(m)\n'
  '\t\t-- hd-quality4: a hero\'s ability is heard where he stands\n'
  '\t\tm:GetAttributeChangedSignal("Cast"):Connect(function()\n'
  '\t\t\tlocal c = m:GetAttribute("Cast")\n'
  '\t\t\tlocal n = type(c) == "string" and CASTSND[string.match(c, "^[%a_]+") or ""]\n'
  '\t\t\tif n then snd(n, m:GetPivot().Position) end\n'
  '\t\tend)\n'
  '\tend\n'),
 ('-- every button: a click, and the light hover tick (game: menu-kit.js)\n',
  '-- hd-quality4: the hero\'s own moments: an altar\'s screen opens or closes, through the portal and back, a fall, back on his feet\n'
  'lp:GetAttributeChangedSignal("HeroMenu"):Connect(function() snd(lp:GetAttribute("HeroMenu") and "open" or "close") end)\n'
  'lp:GetAttributeChangedSignal("InGame"):Connect(function() if not lp:GetAttribute("Title") then snd(lp:GetAttribute("InGame") and "whoosh" or "back") end end)\n'
  'do\n'
  '\tlocal had = (lp:GetAttribute("HeroId") or 0) ~= 0\n'
  '\tlp:GetAttributeChangedSignal("HeroId"):Connect(function()\n'
  '\t\tlocal has = (lp:GetAttribute("HeroId") or 0) ~= 0\n'
  '\t\tif has ~= had and lp:GetAttribute("InGame") == true and not lp:GetAttribute("Title") then snd(has and "spawn" or "die") end\n'
  '\t\thad = has\n'
  '\tend)\n'
  'end\n'
  '-- every button: a click, and the light hover tick (game: menu-kit.js)\n'),
]
