# Roblox port: plan for the rest (hd-producer, 2026-12-05)

Basis: FIDELITY.md (16 rows close, 1 identical, 4 not checked), CONVERSION.md, roblox/place snapshot.
Biggest gaps found in the snapshot: no translation table (the language button does nothing, every text is English),
no props from props.json (trees, rocks, gold), no routes / castle placement / full island radius, no defeat screen, no daily map,
no spectator, no leaderboard data, Market/Guild/Envoy panels thin, no bloodmoon. One batch = one evening = one patch folder per owner.
"Ref" = /home/claude/naranxia/dist/qa/ref/*.jpg, compared at 1280x720. "Number" = value read in the game with tools/run.py on a fixed seed.

## A. Title and first minutes of play

| # | Batch | Owner (help) | Fidelity check | Risk |
|---|---|---|---|---|
| 1 | Title panels: pixel font, gold double border, flag on the language button, hint icon, launch card timing | hd-menu-ux (hd-texture) | 01_title_noscores, 02_title_scores, 03_title_narrow | M: Roblox fonts lack the pixel font; needs an image font |
| 2 | Translations: export i18n/translations.js + langs/{nl,pl,tr}.js to roblox/data/i18n.json, one T_/L ModuleScript (' - ', ' \| ', 3 spaces split, {0}, King name), language button live | hd-localization (hd-roblox-convert) | 87_back_fr, 80-82_update_fr, 86a-f_guide_de: same words, no overflow | M: every script has hard-coded English; touch many files, do it in one sweep |
| 3 | Title cinematic: horde 1500 (instanced), arrows, lightning | hd-animation (hd-perf) | game title shots at the 5 camera stops; client fps >= 60 | M: part count |
| 4 | Site picker buttons: New map, Back, Daily map (world/daily-map.js seed), Paste map code, Turn castle, World map | hd-menu-ux (hd-gameplay) | 15_picker; daily seed of today = game's seed | S |
| 5 | World: full radius 340 tiles, routes, castle placed, cliffFoot scree, props.json trees/rocks/gold veins | hd-roblox-convert (hd-texture) | 20_day_hud; number: height + prop kind of 200 sampled tiles, same seed | L: island build time (11 s today) and part count; MERGEUP + streaming |
| 6 | HUD of the first minute: route letters N S E W, start message, hint bar, toasts, quest arrow at the edges, minimap fog of war | hd-menu-ux | 60_start_message, 64_hint_bar, 93c-e toasts, 91-93b arrow, 31_hud_narrow | S |
| 7 | Opening numbers: costs, build/train times, worker gather rates, pop caps from rules.json (no retyped values) | hd-gameplay | number: stocks and pop at ticks 600 / 1200 / 3000 of a scripted opening, game vs Roblox print | M: 10 Hz server vs game tick; compare per tick, not per second |
| 8 | Unit motion and skins: walk, strike, idle, outer layer pixels | hd-animation (hd-texture) | 51_spearmen_fight, 70_spearmen_duel, 61/62 marks | S |

## B. Waves

| # | Batch | Owner (help) | Fidelity check | Risk |
|---|---|---|---|---|
| 9 | Wave table and swarm: composition per wave 1-30, spawn routes, call-the-wave pill, stuck-wave safety | hd-gameplay (hd-perf) | number: count per type for waves 1-30 (gameplay/waves.js), kills at wave 5 end | L: swarm is 65 % of the game's time; server tick must stay < 16 ms at 1500 |
| 10 | Defence: towers, cannons, traps, walls on the 4-tile FCELL grid, gate passage, wallLook per piece | hd-gameplay (hd-roblox-convert) | 12_guide_walls, 13a_guide_traps; number: damage/range/hp per tower and trap | M |
| 11 | Night, veil, boss raid, bloodmoon, forced night | hd-design (hd-gameplay) | 50_raid_boss_night, 71_night_bloodmoon, 72_night_forced | M: veil rule (units stop at the dark) is gameplay, not visual |
| 12 | Music switches battle / boss / triumph / defeat, every sound cue of audio/sound.js | hd-audio | list of cues in sound.js all mapped; music state = game's at wave start, boss, win, loss | S |
| 13 | Defeat and victory screens with run stats | hd-menu-ux | new ref shot (hd-roblox-qa adds one to qa_shots) | S |

## C. Menus

| # | Batch | Owner (help) | Fidelity check | Risk |
|---|---|---|---|---|
| 14 | Game menu, Esc menu, 4 settings pages (settings applied, not just drawn) | hd-menu-ux | 33_game_menu, 94_esc_menu(+narrow), 06-09_settings, 95_back_game | S |
| 15 | Guide: 14 chapters, captions, live scenes | hd-menu-ux (hd-lore) | 10-13e_guide_*, 34_guide_ingame, 35_guide_closed | M: live scenes |
| 16 | Market, research, guild, envoy, king skills and talents panels + their effects | hd-menu-ux (hd-gameplay) | 25-30_mark_*; number: prices and research times | M |
| 17 | Quest log full: skipped quests, journal | hd-menu-ux | 21_questlog, 90_questlog_skipped(+narrow), 32_questlog_narrow | S |
| 18 | Save / load / autosave (DataStore, SAVA fields), leaderboard, best score | hd-roblox-convert | round trip: save at wave 5, load, 600 ticks = same stocks/units as without reload; 04_leaderboard | L: DataStore limits (4 MB, rate); test in a published place |

## D. Late game

| # | Batch | Owner (help) | Fidelity check | Risk |
|---|---|---|---|---|
| 19 | Seasons, weather, event bar | hd-design (hd-texture) | 40_summer, 41_autumn, 42_winter, 63_event_bar, 65/66 bars | S |
| 20 | Rebel camps, ruins, convoys, siege and catapult, late quests | hd-gameplay (hd-lore) | 96_rebel_camp, 97_rebel_camp_close; number: camp hp and loot | M |
| 21 | Achievements, Chronicle, update notes screen, lore texts in 9 languages | hd-lore (hd-localization) | 05_update, 83-85b update tr/pl | S |
| 22 | Co-op: owner colours (owner-theme), per-player ownership, chat, pings, spectator; up to 4 players fits issue #47 | hd-coop | Studio "Local Server, 2 players": placement, ownership and shared economy match the mp_build / mp8 test expectations | L: server model differs from lockstep by design; keep ownership rules, not the transport |
| 23 | Perf soak: 6000 ticks, wave 30, 1500 horde, 4 clients | hd-perf | server tick < 16 ms p95, client fps >= 60 at 1280x720, memory flat | M |
| 24 | Full side-by-side sweep, every FIDELITY row "identical" | hd-roblox-qa | all ref shots + numbers above | S, but finds new work |

Known kept differences (write them in FIDELITY.md, ask the King): server-authoritative at 10 Hz instead of lockstep; Dragon role script.

## How the lead applies agent patches safely in one Studio session

1. Before: Ctrl+S, note the place version; refresh roblox/place from Studio so every "old" matches. Reject a patch whose "old" is not found once.
2. Order: data files and new ModuleScripts first (i18n, props), then server scripts (NaranxiaServer, MapGenerator, Models, Voxel), then client
   scripts, last the UI-only patches. Inside one agent folder, follow the numbers 001, 002...
3. Group: one agent folder = one group. After each group: Play (F5), watch title -> Play -> 2 minutes -> call wave 1, read the Output window:
   no red error, no "infinite yield", no new warning spam; check the patch's "test" line. Stop (Shift+F5).
4. A group fails: undo that group only (Ctrl+Z or re-paste the scripts from roblox/place), note it in that agent's REPORT.md, go on.
5. Ctrl+S after every green group (Studio crashes lose everything since the last save); "Publish to Roblox" only at the end of the session.
6. End: one Local Server 2-player test if any server or co-op patch went in, then re-snapshot roblox/place, update FIDELITY.md, commit.
