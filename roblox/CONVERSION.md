# Roblox port: code conversion control (JavaScript -> Luau)

Agent hd-roblox-convert, 2026-12-05, against the place snapshot `roblox/place` and the game at `/home/claude/naranxia/packages/game/src`.
Scale: 1 tile = 40 px = 4 studs, so a game length in px is `px / 10` studs; game times are seconds (the port uses `os.clock()`, the game its sim clock).
Fidelity: **=** same formulas, constants and order; **~** same idea, numbers or order differ (listed); **x** big formula error; **-** no counterpart.
Patches: `roblox/patches/hd-roblox-convert/001..005`, written on top of every other agent's NaranxiaServer patch (hd-gameplay 002-015 first: it already lays `roblox/data/rules.json` over Config, bakes SLOWK/SWSP into speeds and fixes much of the waves and research). Rows marked **P00n** are fixed by that patch; **G0nn** by hd-gameplay's.

## Cross-cutting findings

| Topic | Finding | Patch |
|---|---|---|
| Unit stats | Every unit stat lives in a hand-typed `ReplicatedStorage.Naranxia.Config` (not in the snapshot: add it). hd-gameplay's NaranxiaRules lays `roblox/data/rules.json` over it (px x 0.1 = studs): checked equal to rules.js. | G001-003 |
| Speed of the dead | The game moves every zombie unit at `SLOWK = 0.22` of its `spd`, swarm husks at `SWSP = 31 px/s`; the port used the full `spd` (up to 4.5x too fast): fixed in Config by G001. The other moveTo factors (snow, captain aura, mount rule, roar, chill, tar, net) were wrong or missing. | G001, P001 |
| Damage model | Port: armour and Bastion as more life (G009 fixes), buffs multiplied together (x3.3 possible), 1.6x on buildings for husks only, no ranks, no knight charge, no season factors. Game: every factor in `hit()`, buffs `max(charge or cry x era, aura)`. | G009, P002 |
| Waves | Port: lanes accumulate and all spawn, `k = 1/n (x1.4)`, no life scaling, 4 types, cap 280. G005 ports laneK, life, 7 types, rams, chieftain, events; still wrong: road thresholds (3/7 not 4/8), cap 280 (720), no specials, no ram/chief marks. | G005, P003 |
| Economy | Port: farms +25 % per well, no season (G010 fixes season and well), no mill/bakery, generic `d.prod`; peasants lack the King's round 1.25, tavern, master, morale, storage bonus; no orchard/port/mine/sawmill/house income as the game. | G010, P004 |
| King | Port: the King's blow hits one target with his buffed damage; charge flat 60/100 with a push (G013 fixes the damage, keeps the push); Mason heals 100/s around him; home heal a third of the game's. | G013, P005 |
| Clock | Port timers use `os.clock()` (real time) while `GSPEED` speeds the tick: at x2/x3 every buff, slow, cooldown and timer lasts half/a third of its game length. Fix later: a `SIMT += dt` in `tick` and every timer on it (not patched: ~60 call sites across other agents' code). | - |
| Swarm | The game's husks are a typed-array crowd (`gameplay/swarm.js`, up to 30000 bodies of 5 hp, 100 per counted husk, bite caps 24/s on men and 32/s on buildings). The port keeps the game's own non-swarm path (`SWF = 0`: one husk unit of 24 hp per count) and ports the bite caps (`bud`). A faithful swarm needs a server `buffer` simulation (x, y, hp, cd as f32, cell lists), replicated as one compressed attribute per lane and drawn by a client part pool or `EditableMesh`: a project, not a patch. | - |
| Pathing | Game: per-tile lane fields and routes (world/routes.js, ai/zombie-lanes.js, world/pathfinding.js), 1-tile cells, climbing by `canStepZ`. Port: one BFS flow field to the castle, 8-stud (2-tile) cells, step 8.5 studs, built with `task.wait` every 1500 steps (good). Close enough for one castle; lane way points, `ph` phases and miner digging are not ported. | - |

## Mapping table

### gameplay/ (simulation, server)

| Game module (main functions) | Roblox script (functions) | Fidelity | Efficiency notes |
|---|---|---|---|
| gameplay/rules.js (T, C, TRAIN, BT, SH, BSZ, GET, WORK, FARMT/FARMY, POP*, KXL, loadOf, edgeDist) | Config (not in snapshot), NaranxiaRules (G001, rules.json), NaranxiaServer `edgeDist` | = after G001-003 (rules.json checked against rules.js: T, C, TRAIN, GET, WORK, FARMT/FARMY, POP*, KXL, SPEAR_BIG equal) | loaded once at start |
| gameplay/movement.js (moveTo, pushOut, eject, losClear) | NaranxiaServer `moveToward`, `spdMul`, `blockedBy` | **x** speed factors (SLOWK, snow, aura, mount, slows) **P001**; pushOut/eject replaced by 5-direction probing and a stuck timer | struct grid rebuilt every 0.1 s (32-stud cells): good; `groundY` raycast cache per tile: good |
| gameplay/combat.js (target, hit, cannonFire, cannonHit, giveXp, exposed, reach) | NaranxiaServer `nearestEnemy`, `dmgOf`, P002 `hitDmg`, `strike`, `rankOf` | **x** damage factors **P002**; target scan is all-pairs over Z/P lists (game: uniform grid); cannon arc and splash not ported (instant hit); archers' pierce and fire-arrow burn (6 + 0.2 w for 3 s) missing | `nearestEnemy` is O(P x Z) every 0.5 s per unit: needs the 32-stud grid the structures use once past ~300 units |
| gameplay/simulation.js (tick: buff/aura, soldiers, peasants, heal, towers, building effects, orchard/mine/port/sawmill, King home heal, mount, house food) | NaranxiaServer `tick`, `updateSoldier`, `skillTick`, P004 `PROD` and ECO pass | ~ aura radii and values = (King 10 tiles 1.35, captain 8 1.25, bannerman 6 1.15); buff stacking **P002**; cooldown ran only in reach **P002**; aggro 34 studs (G001 via Config.aggro); production **P004**; King heal **P005**; stances (hold, defensive, formation slots) missing | `tick` builds new Z and P tables every tick (reuse with `table.clear`); `pairs(units)` walked ~8 times per tick |
| gameplay/swarm.js (swQueue, swSpawn, swStep, swSplash, swLine, targetZ) | - (husks are units; bite caps in `updateZombie`) | - see Swarm | - |
| gameplay/waves.js (wave, wave0, spawnAnchor, laneK, waveTick, respite, bounties, requests, dayRaid, hordeDist) | NaranxiaServer `startWave`, `endWave`, `laneSpawn`, `addLane`, Heartbeat spawner | **x** composition **P003**; wave-end gold **P003**; bounties, villager requests, day raids, scouts' report, rest `600 x tm` vs `CFG.REST` not ported | spawner did `table.remove(SPAWNQ, 1)` (O(n)) 5 per frame: **P003** pops from the end |
| gameplay/king-skills.js (KSK, kingSkill0, kingXp, kingKillXp, kingWaveXp, kingTalent0, kingReset0, kingGear, kingTick) | NaranxiaServer `useSkill`, `kingXp`, `kingXpKill`, `kingTalent`, `buffMul`, `skillTick` | ~ cooldowns, cry, heal, iron, KXL, XP per kill = ; charge, arms, level heal, Royal plate regen **P005**; boss gear (blade 1.15, mail 0.85, crown 1.2 xp), talent reset (40 gold a talent), parry, war-cry ward 0.5, squad kill share missing | - |
| gameplay/king-strike.js (kingStrikeSim) | NaranxiaServer tick, King block | **x** single target, buffed **P005** (sweep, chain, mend) | - |
| gameplay/king-round.js (kingRound, throneK, siteK) | P004 `kingRound`; research `KT_HAS(10) and 1.6` | ~ round **P004**; throne 1.33 only at home (1.6 Scholar) applied everywhere in the port; Foreman site 1.3 missing | King found once per tick (KINGNOW) |
| gameplay/economy.js (PRICE, FAT, tradeGain, tradeCost, barterGet, priceTick, doUpgrade, mercenaries, popOf) | NaranxiaServer `marketTrade`, `priceTick`, `tradeGain`, `tradeCost`, `barterGet` | = prices and trade formulas (the port's floor(x + 0.5) = JS round for positives); mercenaries (tavern) missing | - |
| gameplay/construction.js (fortPlan, siteFit, mergeTowers, HEAL_RATE) | NaranxiaServer `canPlace`, `addStruct`, `keepTick` | ~ placement is a slope test on a 5x5 sample, not the tile grid / FCELL 4; build progress linear `dt / bt` (the game also mends `max x dp x 0.88` while building); keep merge = | `canPlace` scans all structs and nodes: fine at current counts |
| gameplay/tower-upgrades.js (TUP, towerUp0, repairAll0) | NaranxiaServer tower upgrade op, tick tower shot | ~ upgrades +32 studs range / rate x1.7 / damage x1.5 to check against TUP; towers hit instantly (game: arrows, garrisoned archers) | tower target scan O(towers x Z) per shot |
| gameplay/traps.js (spikes, otherTrap, spkTick) | NaranxiaServer `placeTrap`, `trapTick` | ~ tar 0.7 s at 0.5 and net 2 s / 6 s rearm **P001** (were 1.5 s at 0.45, 2.5 s / 1 s); reach a 2.4-stud box vs a 2.8-stud circle; burning tar (x1.6) missing | scans all units per trap every 0.5 s |
| gameplay/terraforming.js (tfOK, doTf, rampGroup, demolish) | NaranxiaServer `terraform` | ~ raise/lower one block; ramps and reach rules not ported | - |
| gameplay/auto-paths.js (relink, autoPaths) | NaranxiaServer `layPath`, `pathTick`, `pathMul` | = 1.7 / 2.2; path routing straight to the door vs the game's search | `tileKey` built a string per call (every move of every unit): numeric key in hd-perf 002 |
| gameplay/lighting.js, light-state.js (nightTick, lightSources, veilBars) | NaranxiaServer `nightTick`, `litAt`, `veilBars`; NaranxiaWorldFX | ~ light radii `LIGHTR` retyped; the slide along the veil's edge of moveTo differs | - |
| gameplay/achievements.js (ACH, ach, profGet) | NaranxiaServer `ach`, `achTick`, `achWaveEnd` | ~ subset | - |
| gameplay/events.js (evPush, renown, caravan, envoys) | NaranxiaServer `evShow`, `evPush`, `resolveEvent`, `eventTick` | ~ caravan 40+10w / 30+6w / 20+5w = ; tribute = ; renown multiplier not ported | - |
| gameplay/quests.js (QUESTS, QCH, qActive) | NaranxiaServer quest table, `questTick`; NaranxiaHUDExtra, NaranxiaQuestArrow | ~ opening chain ported | - |
| gameplay/dragon.js, dragon-skills.js, dragon-prog.js (dragonTick, DRAGON, skill tree, xp) | NaranxiaServer `dragonTick`, `dragonSkill`, `drBuy`, `drProg`; NaranxiaDragon | ~ DRAGON constants retyped; roar slow 0.35 now used (**P001**), roar length differs | - |
| gameplay/wildlife.js (wildTick) | NaranxiaServer `wildTick`, `addWild` | ~ deer, wolves, crows; speeds 6/16/3/15 studs/s retyped | - |
| gameplay/ruins.js (updateRuins), ai/camps.js (updateCamps) | NaranxiaServer `worldFeatures`, `featureTick`, camp guard block in `tick` | ~ camp dead: port wakes at 70 studs, leash 30; game aggro 260 px (26 studs) while within 22 tiles (88 studs) of home, back home past 2.5 tiles | - |
| gameplay/formations.js, squads.js (royalEscort, garrison, formSlots, slotPos, kingRally) | NaranxiaServer `armyOrder`, ARMYFOLLOW | ~ 3.5-stud grid vs the game's slot shapes; garrisons missing | - |
| gameplay/shelter.js (shelGo, shelTick) | - | - peasants do not take shelter | - |
| gameplay/unit-variants.js (VARS, variant0) | - | - specialists missing | - |
| gameplay/resources.js, ai/workers.js, ai/worker-roles.js, ai/workplaces.js (peasant, nearest, farmer, saplings, roles) | NaranxiaServer `updatePeasant`, `nearestNode`, `nearestDepot`, P004 `kingRound`, `cutTime`, `PROD` | ~ cut time and loads **P004**; farms need a worker in the game (port: passive); saplings, builders, roles not ported; nodes hold resource units (game: harvests per tile) | `nearestNode` scans all nodes per idle peasant: grid past ~200 nodes |
| gameplay/statistics.js, entities.js, spatial-index.js, selection.js, players.js, session.js, reset.js, lifecycle.js, autosave.js, wave-preview.js, trap-state.js, role-hooks.js | NaranxiaServer GST, `startGame`, `gameOver`, `saveKingdom` | ~ bookkeeping; spatial index - (see combat) | - |

### ai/

| Game module | Roblox | Fidelity | Notes |
|---|---|---|---|
| ai/zombies.js (zomb, zTgt, bomberAI, acidAI, minerAI, burn/acid damage over time, absorb into camps) | NaranxiaServer `updateZombie` | ~ aggro 15 studs (G012); bombers, acid spitters and miners now spawn (P003) but walk and bite as zombies (their AIs, blasts, acid damage over time missing); fight noise (12 tiles) missing | - |
| ai/wave-boss.js (bossSpawn, bossAI, stomp, powers, giftSpawn) | NaranxiaServer `bossTick`, `bossNear` | ~ stomp 3.4 tiles, 18 + 1.2 w = ; war-cry ward missing; Frost chill factor 0.6 (P001) | - |
| ai/zombie-lanes.js (zcount, laneSpawnIdx, laneFieldQ, laneWalk) | NaranxiaServer `buildFlow`, `flowStep`, `laneSpawn` | ~ see Pathing | BFS yields every 1500 steps: good |
| ai/kingdoms.js (rebel camps: traits, envoys, hordes) | partial: `worldFeatures`, events | ~ | - |

### world/

| Game module | Roblox | Fidelity | Notes |
|---|---|---|---|
| world/terrain.js, island.js, terrain-state.js, chunk-provider.js, daily-map.js, terrain-queries.js | MapGenerator (`hs`, `fb`, `baseHW`, `smMode`, `tfFlat`...), GenerateMap | = noise and relief; intended: smaller island radius, no roads/bridges, no cliff foot | merged columns 43.7k -> ~27k parts; island ~11 s |
| world/routes.js, pathfinding.js, traversal.js, traversal-rules.js, connectivity.js, terrain-invalidation.js | `groundY`, `buildFlow`, `flowStep` | ~ see Pathing | - |
| world/minimap.js | NaranxiaHUDExtra minimap | ~ raycast image | read once |

### multiplayer/, persistence/, input/, core/

| Game module | Roblox | Fidelity | Notes |
|---|---|---|---|
| multiplayer/lockstep.js, commands.js, resync.js, connection.js, registry.js, session.js | server-authoritative NaranxiaServer, `Cmd.OnServerEvent` | intended: one Roblox server replaces the lockstep; commands map to `Cmd` ops | State attributes every 0.25 s; HP attributes on change only: good |
| multiplayer/chat.js, pings.js, spectate.js, lobby.js, convoys.js, objectives.js, site-preview.js | - / Roblox chat | - convoys, pings, spectate missing | - |
| persistence/save-format.js, restore.js, save-storage.js | `saveKingdom`, `restoreKingdom` (DataStore) | ~ subset of SAVA (units' xp from P002 and the King's chain are not saved yet) | save every 180 s and on close |
| input/desktop.js, touch.js, shortcuts.js, qol.js, control-groups.js, king-view.js | NaranxiaClient, NaranxiaKing | ~ RTS camera and King view; control groups missing | - |
| core/frame-loop.js, background-loop.js, boot.js | NaranxiaServer Heartbeat (0.1 s accumulator), NaranxiaIntro | = 0.1 s sim step | - |
| core/math.js, random.js | MapGenerator `hs`/`fb`; `math.random` elsewhere | = in the map; the simulation uses `math.random` (fine without lockstep) | - |
| core/seasonal-events.js, prefs.js, notes.js, roles.js | NaranxiaTitle settings, role Dragon on the server | ~ | - |

### rendering/ and models (presentation, clients)

| Game module | Roblox | Fidelity | Notes |
|---|---|---|---|
| rendering/models/units.js, unit-parts.js, unit-skins-v2.js, soldier-skins.js, royal-skins.js, zombie-skins.js, zombies.js, mutants.js, weapons.js, gear2.js, unit-accessories.js, dog.js, horse.js, catapult.js, trader.js, heraldry.js, pixel-geometry.js, *-style.js | server UNITMESH (units5.json) + NaranxiaUnitMesh, NaranxiaModels (box fallback) | = exported meshes and skins | built once on the server as DataModel content; one invisible box per unit, BulkMoveTo: good |
| rendering/unit-instances.js, unit-animation.js | NaranxiaUnitMesh, NaranxiaClient (limb swing, strike) | ~ walk and strike only; idle and per-type motion missing | far units hidden |
| rendering/models/voxel-buildings.js, voxel-kit.js, builds/*.js, buildings.js, castles.js, bastion-buildings.js, fortifications.js, structures.js, building-parts.js, banner.js | NaranxiaVoxel (models.json), NaranxiaModels fallback | = exported boxes | merged boxes |
| rendering/voxel-blocks.js, voxel-build.js, voxel-model.js, blocks.js, materials.js | NaranxiaBlockTex, NaranxiaVoxel | = 16x16 shade maps near the camera | up to 1100 textured parts |
| rendering/terrain.js, terrain-props.js, terrain-props-blocks.js | MapGenerator, props.json | ~ | - |
| rendering/title-scene.js, models/title-army.js | NaranxiaTitleScene | = layout, poses, shots | sky as an unlit SurfaceGui ring |
| rendering/lighting.js, night-sky.js, veil.js, fog.js, weather.js, post-processing.js | NaranxiaWorldFX | ~ season and weather from the wave (`wxKindFor` = the game's hash) | - |
| rendering/effects.js (puff, ring, blood, spark, vflash, shake) | Fx events (arrow, ring, banner), NaranxiaClient | ~ arrows and rings only | keep Fx throttled |
| rendering/dragon-rider.js, models/dragon.js | NaranxiaDragon, `dragonModel` (boxes) | ~ box dragon | - |
| rendering/swarm.js, models/swarm.js | - | - (no swarm) | - |
| rendering/camera.js | NaranxiaClient camera, NaranxiaKing | ~ fov 42, King view 7.5 tiles back, pitch 0.3 (BRIEF) | - |
| rendering/civilians.js, critters.js, hunters.js, ambient*.js, wildlife.js, portals.js, routes.js, tracks.js, territory.js, ruins.js, kingdom-banner.js, banner-art.js, banner-icon.js, owner-theme.js, build-preview.js, site-picker.js, live-site-preview.js, model-icons.js, pixel-icons.js, scene.js, frame.js, geometry.js, resolution.js | partial: Mo.portal, wildModel, NaranxiaClient build ghost | ~ / - (civilians, critters, tracks, territory border missing) | - |

### ui/, audio/, i18n/

| Game module | Roblox | Fidelity | Notes |
|---|---|---|---|
| ui/hud.js, hud-state.js, drawing.js, typography.js, unit-card.js, troop-panel.js, worker-controls.js, event-bar.js, notices.js, compass.js, convoy-panel.js, dragon-panel.js | NaranxiaClient, NaranxiaHUDExtra, NaranxiaKingSay | ~ top bar, cards; the unit card shows the client Config's numbers (not P001's) | - |
| ui/build-menu.js, build-catalog.js | NaranxiaClient build menu | ~ | - |
| ui/minimap.js | NaranxiaHUDExtra | ~ | - |
| ui/quest-panel.js, quest-marker.js, tutorial.js | NaranxiaHUDExtra, NaranxiaQuestArrow | ~ | - |
| ui/title-menu.js, title-frame.js, title-weather.js, mode-select.js, menu-kit.js, menu-nav.js, menu-fx.js, menu-footer.js, settings.js, save-menu.js, site-picker.js, kingdom-theme.js, intro-claude.js | NaranxiaTitle, NaranxiaGameMenu, NaranxiaIntro | ~ | - |
| ui/video-guide.js | NaranxiaGuide | ~ 14 chapters | - |
| ui/icons.js | NaranxiaIcons (icons_rle.json) | = 149 icons 32x32 | 278 KB, EditableImage cache |
| audio/music.js, sound.js | NaranxiaSound (recorded themes, sfx) | ~ recorded, not generative | - |
| i18n/translations.js, language.js, langs/*.js | roblox/data/i18n.json (hd-localization) | in progress (another agent) | - |
| debug/*.js | - | not ported (F8/F10 tools) | - |

## Patch conflicts between agents (found while rebasing)

| Patches | Conflict |
|---|---|
| hd-perf 004 vs hd-gameplay 012 | both edit `local e = nearestEnemy(u, P, 11)`; after G012 the line reads `15`, so hd-perf 004 no longer applies: rebase it on G012 |
| hd-release 001 vs hd-gameplay 002 | G002 adds a second `"https://raw.githubusercontent.com/Naraige/naranxia/roblox-port/roblox` string; hd-release 001's edit then matches twice: pin both URLs in one patch |
| hd-roblox-convert 001-005 | apply after all the others; every `old` was checked to occur once in the snapshot with every other NaranxiaServer patch applied (hd-perf 004 and hd-release 001 left out for the reasons above) |

## Measured cost

| What | Before | After | How |
|---|---|---|---|
| title army ready | ~7 s after start | - | earlier pass |
| island generation | ~11 s | - | earlier pass |
| server tick at wave 20 | ~16 ms | to measure after P001-P005 | PROF / TickMs |

Not measured here (no Studio access for this agent). Expected, to confirm in Studio: P001 no cost; P002 one call per blow (negligible); P003 up to 720 dead instead of 280: the zombie share of TickMs grows about linearly (~2.5x at wave 20+); lower `ZCAP` if the budget is passed, and grid `nearestEnemy` first; P004 one extra pass over structs and units per tick (reused lists, no allocation); P005 the King's sweep scans Z once per blow.
