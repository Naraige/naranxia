# hd-localization: languages for the Roblox place

The place was English only (the language button did nothing). The game shows 9 languages (EN FR ES DE IT PT + NL PL TR) through `L()`.

## What differs (what the player sees first)
1. Title: the language button is dead, no flag; every menu, HUD, toast, quest and banner is English whatever the player's language.
2. Server messages are English sentences glued in Luau; several use other words than the game ("Quest done:" for "Quest complete: {0}", "X destroyed" for "Your {0} was destroyed").
3. 143 texts the place shows have no key in the game (list below): the port's own wording, so they stay English until reworded to the game's text or added with `tools/addtexts.py`.

## Data
- `roblox/tools/i18n_export.mjs` (run `node roblox/tools/i18n_export.mjs`): reads every string literal in `roblox/place/*.lua` (concatenations and `string.format` turned into samples, "Wave " .. n -> "Wave 7"),
  runs the game's own lookup on each for the 8 languages and keeps the keys it reads; adds the build catalogue names (the place's `Naranxia.Config` is not in the snapshot).
  Writes `roblox/data/i18n.json` (531 phrases + 29 templates in the game's match order, the 9 flags rasterised from `drawFlag` as 32x32 RLE icons; 125 KB) and `roblox/data/hd-localization/i18n_missing.txt`.
  Re-run after any text change in the place.

## Patches (apply in order)
- 001 `NaranxiaLang` (ModuleScript, ReplicatedStorage): `L()` exactly as `i18n/language.js` (exact, trimmed, templates with numbers kept and words translated, splits on `  -  `, ` - `, ` | `, three spaces, `Text [K]`, lowercased names, German keeps case, "Naraige" -> the player's name except "Made by"),
  plus two Roblox fallbacks (a glued bullet/symbol in front, case-only differences), rich text tags and line breaks kept. `T(key, ...)`, `fill`, `set`, `src`.
  A watcher translates every TextLabel/TextButton under PlayerGui when a script sets its English text (the game's `i18nDom` observer), so no script needs editing per label; label attribute `NoL` opts out.
- 002 `NaranxiaLangClient` (LocalScript): starts it; first visit picks the Roblox locale (game: browser language).
- 003 `NaranxiaServer`: fetches `i18n.json` into `Naranxia.I18N` (60 KB StringValues cut on UTF-8 boundaries) and the flags into `Naranxia.Icons`; op `lang` sets the player attribute `Lang` and keeps it (DataStore `NaranxiaLang`, one write per 6 s);
  `msg(key, ...)` sends keys with values; market and building-destroyed messages now use the game's keys and wording ("Quest complete" is left to hd-lore 001, which edits the same line).
- 004 `NaranxiaClient`: toast fills key + values in English, the watcher translates.
- 005 `NaranxiaTitle`: language button cycles the 9 languages with flag and native name; settings Language row too.
- 006 `NaranxiaQuestArrow`: finds the Build/Train tab by its English text (it matched the shown text).
- 007 `NaranxiaGuide`, 008 `NaranxiaKingSay`: stop replacing "Naraige" before display (it broke the lookup); the module does it after.

## Left to do
- Order with other agents: apply after hd-lore and hd-roblox-convert (no shared `old` text; 003 anchors on `State:SetAttribute("Ready", false)`), then re-run `node roblox/tools/i18n_export.mjs` on the updated snapshot so reworded texts get their keys.
- Not tested in Studio (no Studio tools, no Luau interpreter here): play-test each patch's "test" line. The raw URL uses the branch `roblox-port`; pin a commit like the other fetches once `i18n.json` is committed.
- Flags: if the title opens before `Naranxia.Icons` holds `flag_*`, `NaranxiaIcons` caches the miss (5 s wait) and the button shows no flag until rejoin.
- Text fit: Roblox labels have fixed sizes; German and Portuguese run longer (game checks with `tools/fitcheck.py`). Look at the build cards, the top bar pills and the title buttons in Deutsch.
- Reword to the game's exact text (fidelity and free translation), closest game keys:
  - - Fire, lamps, magic and blasts now glow.  -> close game key:  Fire, lamps, magic and blasts now glow (option "Glow of fire and light" in the settings).
  - +8% speed  -> close game key:  +8% speed, turning and stamina
  - a forgotten treasury  -> close game key:  Ruins explored: a forgotten treasury (+{0} gold)
  - A GIANT COMES  -> close game key:  A giant comes! Hold the line!
  - A merchant caravan  -> close game key:  A merchant caravan passes: + || A merchant caravan passes: +{0} gold, +{1} wood, +{2} stone
  - a ruined granary and woodpile  -> close game key:  Ruins explored: a ruined granary and woodpile (+{0} wood, +{1} food)
  - All research  -> close game key:  2x2 school: all research is bought here. || Unlock all research
  - Also try Co-op! Invite your friends to the server.  -> close game key:  Also try Co-op!
  - an old vault of coins and stone  -> close game key:  Ruins explored: an old vault of coins and stone (+{0} gold, +{1} stone)
  - Backspace  Back        Enter  Select        Space  Play / pause  -> close game key:  Backspace || Enter: select
  - Bug report (F8) - select the text and copy it  -> close game key:  Bug report || Bug report [F8]
  - Call the wave  -> close game key:  Call the wave: +{0} gold
  - Journal  -> close game key:  Named bosses with legends and powers, a realm journal in the Chronicle. || Journal of the realm
  - Left drag  -> close game key:  Left drag: move   Right drag: rotate   Wheel: zoom
  - Take the goods  -> close game key:  Take the goods now
  - TEST MODE (F10)  -> game:  Test mode [F10]
  - Up Down  -> close game key:  Up / Down: move
  - Wall catapult  60w 40s  -> close game key:  Wall catapult
- Texts with no game key, from the snapshot before any patch (003 fixes `{n} destroyed`; hd-lore 001 rewords several server texts to the game's, which then translate with no change here: re-run the exporter after the lead applies them) (stay English; reword to a game text or add to the game's table with its 6+3 languages):
- **NaranxiaTitle** (32): `- Fire, lamps, magic and blasts now glow.` · `{n}   wave {n}` · `Advancements {n}/{n}` · `Also try Co-op! Invite your friends to the server.` · `Build barracks and train knights, archers and spearmen.` · `Build houses to raise your population, farms for food, a storage near the work.` · `by King Naraige.` · `Call the wave early for a bigger reward` · `Click to place the castle  -  WASD: move   Q E: rotate   Wheel: zoom` · `English` · `Every ten minutes a wave of the dead comes out of the portals. Hold the castle.` · `Every unit and building of Naranxia is built block by block from the game's own models.` · `Help text` · `Hold the castle, raise houses, farms and walls, and train an army against the dead.` · `Husks come in every wave, runners from wave 3, a brute every fifth wave.` · `Join the kingdom` · `Keep here` · `Left drag` · `Map #{n}` · `Mouse wheel` · `Peasant, archer, knight, captain, bannerman, guard, King, spearman, scout, engineer, cannon.` · `Peasants gather wood, stone and gold on their own` · `Research iron at the academy for stronger knights` · `Right click` · `Roblox edition of the browser game.` · `Rotate a building` · `Saves of the browser game cannot be opened here.` · `v109 · NARANXIA` · `Walls and gates hold the dead while your archers shoot` · `Walls, gates and towers hold them back. Research at the academy for stronger men.` · `WASD / arrows` · `Waves held: {n}   Dead slain: {n}`
- **NaranxiaClient** (19): `{n} dead slain` · `{n} gold` · `{n} units` · `{n}: {n}  (left click to place, R to turn, right click to cancel)` · `{n}: {n}  (left click to place, Shift to place more, right click to cancel)` · `Build a {n} first` · `Call the wave` · `Defeat` · `Health {n} / {n}` · `Holds a zombie for a moment` · `Keys walk the King, left click to strike, hold right click to turn the view. Build menu: top view` · `Peasants sent to gather {n}` · `Raise the ground one block` · `Right click: move, attack a zombie, or send peasants to a tree, a rock or a gold vein` · `Slows the zombies that cross it` · `Take back a raised block` · `Training: {n}  ({n} %)` · `Wall catapult  60w 40s` · `Zombies on it are hurt until it breaks`
- **NaranxiaHUDExtra** (19): `+1000 of everything` · `{n} food` · `{n} stone` · `{n} wood` · `Advancement Made!` · `All research` · `Best unit: {n}    Units lost: {n}` · `Earned:` · `Heal the army` · `Journal` · `Kill all the dead` · `King +100 XP` · `King Lv {n}  -  a talent to choose [K]{n}` · `Kingdom journal` · `Night on / off` · `Quest done!` · `Skip a wave` · `TEST MODE (F10)` · `THE CASTLE HAS FALLEN`
- **NaranxiaGameMenu** (5): `Back to the game` · `Quit to the title` · `Save the kingdom` · `Up Down` · `Yes`
- **NaranxiaGuide** (2): `Backspace  Back        Enter  Select        Space  Play / pause` · `King {n}`
- **NaranxiaDragon** (3): `{n} gold - lv {n}` · `Fireball (F)` · `Roar (G)`
- **NaranxiaServer** (50): `+{n} gold for calling the wave early` · `+8% speed` · `{n} destroyed` · `{n} flies the dragon` · `{n} joins the kingdom` · `{n} leaves the kingdom` · `{n} researched` · `{n} upgraded to stone` · `A deer is brought down: +20 food` · `A dragon hatches and flies for the kingdom!` · `a forgotten treasury` · `A GIANT COMES` · `A hunter falls` · `A merchant caravan` · `A new King will rise when the wave is beaten` · `a ruined granary and woodpile` · `an old vault of coins and stone` · `Bartered 50 {n} for {n} {n}` · `Dead camp cleared: +{n} gold` · `Dragon skill: {n}` · `Escort it: {n} gold in {n} s` · `Four towers become a keep` · `Generating the island...` · `Its goods: {n} gold, {n} wood, {n} stone` · `Key F: an explosive shot` · `Key G: slows the horde around the dragon` · `Learn {n} first` · `Long live the new King! +{n} gold` · `Needs dragon level {n}` · `Night falls - the horde is coming. Keep your soldiers in the light!` · `No peasant near the King` · `Not here: the ground is too steep` · `Not on a building` · `Not under a building` · `Only raised ground can be taken back` · `Quest done: {n}` · `Refuse: +1 renown` · `Resumed` · `Ruins explored: {n} ({n})` · `Saved: {n}` · `Saving is not available here` · `Someone stands there` · `Speed and pause are for solo games` · `Take the goods` · `Test mode: achievements and the best wave are off for this game` · `They bring a tribute: {n} gold, {n} food` · `Too far from the castle` · `You accept the tribute: +{n} gold, +{n} food` · `You can't build here` · `You send the envoys away: renown {n}`
- **debug** (13): `blocs niveau {n} ({n})` · `Bug report (F8) - select the text and copy it` · `Buildings: {n}` · `lissage 1/4` · `lissage 2/4` · `lissage 3/4` · `lissage 4/4` · `Naranxia (Roblox) report - {n}` · `Player: {n}   players on the server: {n}` · `Recent errors:` · `relief {n}%` · `State: {n}` · `Units: {n}`
