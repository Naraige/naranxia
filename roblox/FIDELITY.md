# Roblox port: fidelity control (game -> Roblox)

Verdicts: **identical** (side by side shows no visible difference, numbers match), **close**, **different**, **missing**, **not checked**.
Method: one test, one fix, one test (agent hd-roblox-qa). References: `python3 tools/qa_shots.py dist/qa/ref`.
"Last check": a plain date is a side-by-side picture (the lead); "code" is a reading of the game's modules against roblox/place (hd-roblox-qa, 2026-12-05).
Numbers are checked in Studio with the scripts in `roblox/patches/hd-roblox-qa/tests/` (01 Config, 02 live state, 03 waves, 04 assets).

## Differences kept on purpose (the King, 2026-12-05)
- Simulation: the Roblox server computes the game 10 times a second for everyone (server-authoritative), instead of the game's lockstep where each player computes it.
- Dragon role: kept in its Roblox form.

## The 15 most visible gaps (what a player sees first)
1. **Texts in one language**: the game speaks EN FR ES DE IT PT (+ NL PL TR). Roblox is English only, and its Language button does nothing.
2. **Horde size**: a game wave is a swarm of thousands (each husk = 100 swarm bodies, up to 720 units beside it, a lane factor up to x2.2). Roblox stops at 280 dead and has no lane growth.
3. **Keys**: in the game, 1-5 train units, 6-9 build, Q selects the army, Z/X turn the camera, M opens the world map, Space pauses, F sets the speed, and every key can be rebound. In Roblox, 1-6 fire King skills, Q/E turn the camera and M opens the game menu.
4. **Start army**: the game starts with the King, 2 guards, 3 peasants (gold, wood, stone), 2 knights and 3 archers. Roblox starts with the King, 2 guards and 4 peasants.
5. **Construction**: in the game, peasants walk to a site and build it (faster with more builders). In Roblox, buildings rise on their own.
6. **Enemy kinds**: bomber, acid spitter, miner, shield bearer, shaman, giant carrier, frozen dead, chieftain (named) and battering ram are absent.
7. **Wave events**: blood moon, wolf pack, eclipse, meteor shower, respite and horde scouts are absent. Caravan goods are smaller (+8/+5/+4 a wave; the game gives +10/+6/+5).
8. **Title menu**: missing the Solo / Co-op mode screen (host, join, room code), save slots and quicksave, Records (achievements, bestiary, gallery, statistics, line of Kings), King's outfit and What's new.
9. **Settings**: the game has 3 tabs with about 25 rows (music and effects volume, graphics, interface size, language, autosave, health bars, edge scroll, key rebinding, accessibility). Roblox has 6 rows.
10. **Garrisons**: archers inside walls, gates and towers (shooting from them, reach 7.5 / 11 tiles) are absent.
11. **Sound effects**: the game's 59 cues (click, coin, horn, alarm, crumble, kingcry, bloodmoon...) are replaced by 9 library sounds.
12. **Kingdom colours**: in the game, roofs, banners and soldiers' cloth wear the player's colours and banner pattern (King's outfit). Roblox has fixed colours and no banners.
13. **Army control**: missing formations, stances (attack, defend, halt, stop), control groups (Ctrl+1-9), rally points, Tab through attacks, the idle-peasant key and veteran ranks.
14. **World**: the island radius is 260 tiles (the game's is 340), with no lakes, rivers, cliffs, roads or bridges. The site picker has no world map, daily map, map code or "Turn castle".
15. **Rebel camps**: the game's camps (traits such as merchant, spearmen, envoys, trade) are absent. Only the envoy tribute event remains.

## Screens

| Screen / system | Verdict | Last check | Left to do |
|---|---|---|---|
| Launch card (Hammerdawn) | close | 2026-12-05 | compare timing and glow with the game |
| Studio intro (ui/intro-claude.js, setting "Studio intro") | missing | code | the game's studio intro and its "first launch only / every launch" setting |
| Title cinematic: army, horde, poses | close | 2026-12-05 | horde 220 vs 1500, arrows and lightning missing |
| Title cinematic: sky, sun, clouds, fog, light | close | 2026-12-05 | upper sky edge in low-angle shots |
| Title weather (ui/title-weather.js) | not checked | | compare with NaranxiaTitleScene |
| Title menu panels | close | 2026-12-05 | pixel fonts, gold double border, flag on language button, hint icon |
| Title: mode select (ui/mode-select.js) | different | code | Roblox offers Solo / Co-op / Dragon; the game has host, join by room code, "Same world as the host" |
| Title: load game / save menu (ui/save-menu.js) | different | code | the game lists save slots (load, delete, quicksave, autosave, open folder); Roblox shows a text panel |
| Title: Records (achievements, bestiary, gallery, statistics, line of Kings, the fallen) | different | code | the Roblox bestiary is 4 dead kinds as text; the other pages are missing |
| Title: King's outfit (kingdom name, banner pattern, colours; ui/kingdom-theme.js) | missing | code | 16 banner patterns, colour pickers, random name |
| Title: What's new, Credits | close | code | Credits is 3 lines of text; What's new (game/NOTES.md) is missing |
| Title: tutorial (ui/tutorial.js) | different | code | Roblox shows a text panel; the game runs a guided first game |
| Site picker camera and colours | close | 2026-12-05 | buttons New map, Back, Daily map, Paste map code, Turn castle, World map |
| Top bar (stocks, hearts, pop, zombies, kills, buttons) | close | 2026-12-05 | route letters (N S E W) missing |
| Pause and speed buttons | close | code | Roblox: solo only, cycles x1 x2 x3; check icons and the pause veil |
| King's view camera and hint | close | 2026-12-05 | camRoom matches; check right-drag tilt limits |
| King's bar (skills, xp line, orders) | close | 2026-12-05 | banner / horde strip under the orders |
| King's panel (level, talents; setting "King's panel") | close | code | four branches (key K); check talent names and the Full / Compact / Skills only setting |
| Train cards | identical | 2026-12-05 | |
| Build cards | close | 2026-12-05 | tooltips, locked cards, categories |
| Build categories (Defense, Economy, Town, Land, Siege) | not checked | | test 01 (build cards); compare the tab strip |
| Command tab (repair, demolish, rotate, upgrade, stances) | different | code | repair, stances, formation and mode missing |
| Research cards (academy) | close | code | check the exclusive pairs (steel/mail, fire/oil, harvest/tools) and prerequisites |
| Unit / building card (ui/unit-card.js) | close | code | rows exist; range shown in studs; check speed units and flavour lines |
| Tooltips on cards and buttons | missing | code | the game's tooltip with cost, hotkey and tip text |
| Quest panel and journal | close | 2026-12-05 | 20 of 21 quests ("Share the load" missing) |
| Quest arrow (ui/quest-marker.js) | close | code | compare bounce and colour |
| Minimap | close | 2026-12-05 | fog of war (explored land only), framing on the known land |
| Compass (ui/compass.js) | missing | code | |
| Call the wave pill | close | 2026-12-05 | check at wave 1 |
| Banners and messages (ui/notices.js) | close | code | wave and boss banners exist; check timing, the "Messages stay" setting, the chieftain banner |
| King's speech bubble | close | code | compare bubble shape and duration |
| Event bar (caravan, envoys; ui/event-bar.js) | close | code | compare layout and the 30 s auto-choice |
| Boss bar | close | code | name and life bar exist; compare colour (#e9b6ff) and position |
| Wave / night / boss, defeat screen | not checked | | the game-over screen exists (score, waves, kills by who); take both pictures |
| Market panel | close | code | prices, barter, merchant talent present; compare layout |
| Guild panel and worker roles (builders, repairers, terraformers; ui/worker-controls.js) | missing | code | the +1 / -1 role counts and role peasants |
| Envoy / convoy panel (ui/convoy-panel.js) | missing | code | send an envoy or a convoy to a camp or the partner |
| Troop panel (ui/troop-panel.js) | missing | code | the army list panel (Escape closes it) |
| Dragon panel (ui/dragon-panel.js) | close | code | kept in its Roblox form (key B tree) |
| Game menu | close | code | Roblox rows: back, save, options, guide, sound, quit; the game also has quicksave, save and load, exit to desktop |
| Settings | different | code | 6 rows vs about 25 (gap 9); no key rebinding page |
| Video guide (ui/video-guide.js) | close | code | 14 chapters with captions; compare the live scenes |
| Test mode F10 and bug report F8 | close | code | both present; the F8 report has no save and no picture |
| Achievement toasts ("Advancement Made!") | close | code | compare with the game's toast |
| Seasonal events (core/seasonal-events.js, real calendar, visual only) | missing | code | |

## Controls

| Control | Verdict | Last check | Left to do |
|---|---|---|---|
| Camera move W A S D / Z Q S D (physical keys) | close | code | Roblox WASD + arrows; check AZERTY |
| Camera turn Z / X | different | code | Roblox uses Q / E; the game's Q is "select army" |
| Wheel: zoom; Alt+wheel tilt, Ctrl+wheel turn, wheel-button drag pan, double wheel click north | different | code | zoom only; add tilt, turn, pan, north |
| Shift = camera twice as fast | missing | code | |
| Edge scrolling (setting) | missing | code | |
| Home back to castle, End camera to selection, Mouse Back / Forward views | missing | code | |
| Left click select, drag box, Shift add, Ctrl all of a kind, double click all peasants | close | code | drag box and double click present; check the Shift / Ctrl modifiers |
| Right click order (move, attack, gather) | close | code | right click on the minimap to send the selection is missing |
| Ctrl+A every soldier, hold Alt every health bar | missing | code | |
| Control groups Ctrl+1-9, Ctrl+Shift add | missing | code | |
| Train hotkeys 1-5, F4 spearman, / cannon (Shift+click = five) | missing | code | Roblox 1-6 are King skills |
| Build hotkeys 6 wall, 7 gate, 8 tower, 9 path, 0 house, C barracks, J farm, K storage, ; academy, : market, F9 forester, F3 guild, F6 torch | missing | code | Roblox K opens the King's panel |
| King skills < > [ ] ` ! and F1 follow / F2 hold | different | code | Roblox uses 1-6; F1 / F2 orders missing |
| R rotate building, Shift+wheel turn while placing | close | code | R present; Shift+wheel missing |
| Y raise, U dig, I ramp, L tier, P demolish, G masonry, B ballista, T trebuchet | missing | code | only through the cards |
| Q select army, . idle peasants, E all peasants, V formation | missing | code | |
| Space pause, F speed, N call wave, O mute, M world map, H home, * King view / view from above, Tab attacks | different | code | O and M differ (Roblox M = game menu); the others are missing |
| Escape closes panels / game menu | close | code | |
| Ctrl+S quicksave, Ctrl+Shift+S load, Ctrl+Z take back the last building | missing | code | |
| F8 bug report, F10 test mode | close | code | |
| Key rebinding (settings KDEF / ACTL, 62 actions) | missing | code | |
| Touch controls (input/touch.js) | not checked | | Roblox uses default touch only |
| King's view: keys walk the King, click strikes, right drag turns | close | code | check speeds and strike reach |

## Gameplay systems

| System | Verdict | Last check | Left to do |
|---|---|---|---|
| Start resources 200 gold, 150 food | not checked | | test 02 in the first 20 s of a new game |
| Start army (King, 2 guards, 3 peasants g/w/s, 2 knights, 3 archers) | different | code | Roblox: 4 peasants (3 wood, 1 stone), no knights, no archers |
| First wave timer 600 s, rest 600 s | not checked | | test 01 (FIRST_WAVE, REST) |
| Gathering (loads g 10, w 12, s 9; work 3.5 s; storage +15 %; Logistics x1.5) | close | code | storage bonus missing; test 01 GET / WORK |
| Peasant mastery (after 100 loads, a third faster) | missing | code | |
| Construction by peasants (builders, site speed) | different | code | Roblox builds without workers |
| Repair (repairers, Repair command) | missing | code | sappers and engineers repair in Roblox; peasants do not |
| Population (cannon 2, King 2, guard 0, queue counted, house +6 and +2 a level, granary +4, max 120) | different | code | Roblox: every unit 1, King / guard 0, no queue, no granary; test 02 |
| Training queue and times | close | code | test 01 train; the game trains dogs as a pack of 3 |
| Research (13 + Masonry, exclusive pairs, prerequisites) | close | code | test 01; check the exclusive pairs and RALT (Iron age after Chain mail) |
| Masonry, wood / stone tiers, stone upgrades (UPC) | close | code | UPC copied; check wall / gate / tower wood and stone costs (CWOOD / CSTONE) |
| Market: prices, sell, buy, barter | close | code | numbers look copied; compare after many trades |
| Waves: lane count (1 + w>2 + w>6, 25 % chance of one more) | different | code | Roblox: 1 + w>=4 + w>=8, no random extra lane |
| Waves: composition and lane factor (b up to 2.2) | different | code | test 03; Roblox has husk, zombie, runner and brute only |
| Waves: the swarm (each husk = 100 bodies; gameplay/swarm.js) | missing | code | the swarm is how a game wave looks |
| Waves: dead life x (1 + 0.05 x wave) | missing | code | Roblox spawns them at base life; test 02 |
| Waves: end rule (left <= max(6, 2 %) or 15 min; stragglers burn 25 s after dawn) | different | code | Roblox: max(3, 2 % of spawned), all killed at once |
| Wave reward (treasury 3 % of gold, 60 max; "next wave in mm:ss") | different | code | Roblox pays 20 + 3 % (+25 with the talent); banner says "+N gold" |
| Wave tasks paid in gold (gameplay/waves.js objectives) | missing | code | |
| Blood moon, wolf pack, eclipse, meteor shower, respite | missing | code | |
| Horde scouts (they re-pick the roads) | missing | code | |
| Chieftain (named, wave 4+), battering rams (wave 5+) | missing | code | |
| Special dead: shield, shaman, carrier, frost (winter) | missing | code | |
| Bombers (5+), acid spitters (10+), miners (15+) | missing | code | meshes exist in units5.json |
| Bosses every 10th wave (4 names, stomp, life x 3.5 + 0.25 w), Colossus at 50 | close | code | stomp, names and Colossus present; check the bell / frost / hive abilities |
| Caravan event (wave % 4 = 2) | different | code | goods 40+8w / 30+5w / 20+4w; the game's are 40+10w / 30+6w / 20+5w |
| Envoy tribute event (wave % 6 = 4) | close | code | the game names the camp, x1.5 for a merchant camp |
| Combat: melee reach rng + r, cooldowns, armour and weapon research | close | code | test 01 for numbers |
| Spearman x1.6 against big targets | close | code | the game also counts the boss as big |
| Auras: King, captain, bannerman | close | code | compare radii (40 / 32 / 24 studs) and buffs with the game |
| Garrisons (wall 1, gate 2, tower 3; reach 7.5 / 11 tiles) | missing | code | |
| Shooting buildings (tower reach by height, bridge fort) | different | code | Roblox: fixed reach + upgrade, no height bonus |
| Tower upgrades (gameplay/tower-upgrades.js) | close | code | 3 upgrades + wall catapult; check prices |
| Traps: spikes, tar, net | close | code | costs match rules.json; check durability and effects |
| Boiling oil, wall catapult | close | code | |
| Terraforming: raise, dig, ramp, stairs | different | code | raise / lower only; no ramp, no stairs, no terraformer peasants |
| Paths (speed bonus) and auto paths | close | code | compare auto paths (gameplay/auto-paths.js) |
| King: XP levels (KXL 0..500), talents (16) | close | code | |
| King skills (cry 45 s, charge 35, heal 55, iron 60, arms 90, rampart 75) | close | code | keys differ (see Controls) |
| King's round (peasants near the King work 25 % faster) | different | code | Roblox gives it only with talent 9; the game always does |
| Heir when the King falls (wave beaten, half XP, guards) | close | code | Roblox: a King without guards and without half XP |
| King follow / hold orders | missing | code | |
| Army orders (attack, defend, halt, stop) and formations | missing | code | Roblox armyOrder has one set; compare |
| Selection: army, idle peasants | close | code | |
| Night: darkness, light reach, veil (units stay in the light) | close | code | light radii copied; check the veil rule on orders that end in light |
| Seasons every 4 waves | identical | code | same formula ((w // 4) % 4); test 02 |
| Weather by wave (clear, rain, fog, snow) | identical | code | same formula as rendering/weather.js; test 02 compares |
| Weather effects on the simulation (#148) | not checked | | compare simWeather uses |
| Wildlife: deer, wolves, crows, hunters | close | code | models are boxes (game WILD_LOOK) |
| Ruins (loot by kind and distance) | close | code | 3 kinds, chest; check amounts |
| Dead camps (ai/camps.js) | close | code | |
| Rebel camps (traits, spearmen, envoys, trade; ai/kingdoms.js) | missing | code | |
| Roaming hordes (ai/kingdoms.js updateHordes) | missing | code | |
| Shelter (peasants hide during waves; gameplay/shelter.js) | missing | code | |
| Move the castle | missing | code | game "Move castle" (achievement Moving Day) |
| Achievements (33) | different | code | 28 defined; move, fort, gift, race, colduo missing; check the col / egg / chest triggers |
| Statistics (earned, kills by who, best unit, lost) | close | code | |
| Quests (21 in 7 chapters) | close | code | "Share the load" missing; two quests are skipped (guild, envoy) |
| Gentle difficulty (wave after a heavy loss 15 % lighter) | missing | code | |
| Daily map modifiers (CS.dly) | missing | code | |
| Test mode limits (solo only, blocks achievements and best score) | close | code | DEVU present |
| Dragon (role, tree, skills) | close | code | kept in its Roblox form (the King) |

## Units

| Unit | Verdict | Last check | Left to do |
|---|---|---|---|
| Unit meshes (19 types, units5.json) | close | code | test 04; animations approximate unit-animation.js |
| Peasant | close | code | test 01 numbers; no build / repair work |
| Knight | close | code | test 01 |
| Spearman | close | code | test 01 |
| Archer | close | code | test 01; no garrison |
| Bannerman (carries light, aura) | close | code | check light carrying |
| Captain (carries light, aura) | close | code | check light carrying |
| Scout | not checked | | test 01 |
| War dogs (pack of 3) | different | code | Roblox trains one at a time |
| Engineer (repairs) | close | code | |
| Envoy (goes to a rebel camp) | missing | code | no camps to visit |
| Cannon (needs Masonry, pop 2) | close | code | pop 2 missing |
| Royal guard (escort of the King) | close | code | |
| King Naraige | close | code | |
| Militia (call to arms) | close | code | |
| Husk | different | code | game: swarm bodies; Roblox: single units |
| Zombie | close | code | life scaling missing |
| Runner | close | code | life scaling missing |
| Brute | close | code | life scaling missing |
| Bomber | missing | code | |
| Acid spitter | missing | code | |
| Miner | missing | code | |
| Shield bearer, shaman, giant carrier, frozen dead | missing | code | |
| Chieftain, battering ram | missing | code | |
| Wave boss (4) and Colossus | close | code | |
| Veteran ranks (Veteran, Elite, Champion) | missing | code | |
| Health bars (setting: always / when hurt) | close | code | Roblox: hurt units near the camera only |

## Buildings

| Building | Verdict | Last check | Left to do |
|---|---|---|---|
| Castle model | close | 2026-12-05 | |
| Block-built models (models.json, 35 types, wood and stone tiers) | close | code | test 04: every Config type uses its block model |
| Kingdom colours on roofs and banners | missing | code | palette() of the kit; banners from rendering/banner-art.js |
| Walls (one piece per grid cell, wallLook, a fire basket one in five) | not checked | | compare joins and lamp walls |
| Gate, double gate, corner tower, tower, keep | not checked | | check gate passage width (gatePost) |
| Ballista, trebuchet | different | code | the trebuchet is absent from the Roblox scripts |
| Torch, street lamp, watch beacon, lighthouse (light reach) | close | code | |
| House | close | code | house levels (+2 pop a level) missing |
| Farm (Crop rotation, wells) | close | code | |
| Storage (+15 % a load) | different | code | bonus missing |
| Barracks, rally point | close | code | rally point missing |
| Academy | close | code | |
| Market | close | code | |
| Forester | not checked | | check its effect |
| Builders guild | different | code | worker roles missing |
| Observatory | not checked | | no effect found in Roblox |
| Granary (+4 pop) | different | code | pop bonus missing |
| Alarm bell (attack speed) | close | code | |
| Sanctuary (heals) | close | code | |
| Orchard, fishing port, mill, bakery, sawmill, mine, well | not checked | | test 01; check production values |
| Stable, royal forge, war room, embassy, sappers' workshop | close | code | effects present in skillTick |
| Mage tower | not checked | | no reference found in Roblox scripts |
| Tavern (mercenaries) | missing | code | |
| Statue of the King, fountain, bench, hedge, flower bed | close | code | decorations |
| District (house block) | missing | code | |
| Footprints (BSZ), costs, life, build times | not checked | | test 01 |
| Demolish, rotate, take back | close | code | take back (Ctrl+Z) missing |

## World

| World | Verdict | Last check | Left to do |
|---|---|---|---|
| Island generator (same noise, same seed = same world) | close | code | radius 260 vs 340 tiles; no lakes, rivers, cliffs or cliff-foot rubble |
| Grass, lighting by day | close | 2026-12-05 | trees, rocks, gold veins are not the game's models (props.json ready) |
| Trees, rocks, gold veins, bushes, flowers (props.json) | different | code | MapGenerator Trees = false; flowers are 0.8-stud parts |
| Roads and bridges | missing | code | |
| Portals and red route lines | close | code | route letters N S E W missing |
| Territory border (rendering/territory.js) | missing | code | |
| Fog of war, explored land | missing | code | |
| World map (M), daily map, map code | missing | code | |
| Night sky (stars, moon), night veil | close | code | compare stars and veil darkness |
| Weather effects (rain, fog, snow particles) | close | code | compare density and colour |
| Season colours of plants | close | code | |
| Ambient life (civilians, critters, birds, fish, tracks) | missing | code | |
| Block textures (16 x 16 near the camera) | close | code | far blocks keep a plain colour |
| Post-processing (fog, glow of fire and light) | not checked | | |

## Audio

| Audio | Verdict | Last check | Left to do |
|---|---|---|---|
| Music (7 themes) | close | 2026-12-05 | switch to battle / triumph / defeat not heard yet |
| Sound effects (59 cues of audio/sound.js) | different | code | 9 library sounds; record the game's cues (roblox/tools/sfx_rec.mjs exists) |
| Music and effects volumes, mute when hidden | different | code | one on / off switch |

## Texts

| Texts | Verdict | Last check | Left to do |
|---|---|---|---|
| Languages (EN FR ES DE IT PT, NL PL TR) | missing | code | export i18n/translations.js (roblox/tools/i18n_export.mjs) and route every text through it |
| King's name in texts (THEME.k replaces "Naraige") | missing | code | |
| Unit, building and research names | not checked | | test 01 compares every name with ui/build-catalog.js |
| Quest titles and hints | close | code | 20 of 21 |
| Banner and message texts (waves, boss, events) | close | code | most copied word for word; the end-of-wave banner differs |
| Achievement names | close | code | 28 of 33 |
| Lore: boss legends, chieftain names, Chronicle | close | code | boss legends present; chieftain names and Chronicle missing |

## Co-op

| Co-op | Verdict | Last check | Left to do |
|---|---|---|---|
| Simulation model | different | code | kept on purpose (server-authoritative, the King) |
| Two kingdoms, each with its own castle and lanes (SITE2) | different | code | Roblox: every player shares one kingdom |
| Lobby: host, join by room code, second player | different | code | Roblox: join the server |
| Chat, pings on the map | missing | code | Roblox chat only |
| Convoys between partners | missing | code | |
| Co-op objectives and quests paid to both | missing | code | |
| Spectator | missing | code | |
| Partner's colours (owner-theme) | missing | code | |
| Co-op achievements (duo5, duo10, colduo, gift) | close | code | duo5 / duo10 only |

## Saves

| Saves | Verdict | Last check | Left to do |
|---|---|---|---|
| Kingdom kept between sessions | different | code | one DataStore kingdom per place ("main") vs the game's slots |
| Save slots, load, delete | missing | code | |
| Quicksave / load quicksave | missing | code | |
| Autosave (each wave in the game, setting "Autosave every") | different | code | Roblox: every 180 s and on shutdown; no setting |
| What a save keeps (SAVA registry) | different | code | Roblox keeps resources, research, wave, King, structures, units, traps, terraform; not camps, ruins, wildlife, events |
| Best score and records | close | code | best wave kept |
