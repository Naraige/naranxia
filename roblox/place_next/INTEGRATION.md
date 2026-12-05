# Roblox port: patch integration

Command (unchanged): `cd /tmp/claude-0/merge && python3 merge.py hd-release,hd-coop,hd-lore,hd-texture,hd-model,hd-gameplay,hd-localization,hd-audio,hd-animation,hd-design,hd-menu-ux,hd-perf,hd-roblox-convert "hd-animation/003-NaranxiaTitleScene.json"`
Result: 72 OK + 6 NEW, 0 FAIL, 0 SKIP. Output: `out/*.lua` (28 scripts) + `out/NEW.json` (NaranxiaProps, NaranxiaRules, NaranxiaLang, NaranxiaLangClient, NaranxiaPose, NaranxiaUI).

## merge.py rules added
- `NNN-x-rebased.json` replaces `NNN-x.json` (and overrides a skip of it). Originals untouched.
- `"after": "<agent>"` holds a patch until that later agent is applied (hd-texture 004 and hd-animation 003 wait for hd-design).
- `patches/hd-integrator/` always runs last (merge-wide fixes written against the merged text).

Order: release, coop, lore, texture (001-003), model, gameplay, localization, audio, animation (001, 002, 004), design, then texture 004 + animation 003, menu-ux, perf, roblox-convert, integrator.

## Conflicts and how they were resolved
| patch | clashed with | resolution |
|---|---|---|
| gameplay 013 e5 | lore 001 (message "King level N!") | lore's text kept, gameplay's heal of 1/4 life on level-up added |
| audio 002 e0 | localization 003 (`msg(t, ...)`) | sfx helpers kept above the varargs msg |
| animation 004 e1 | gameplay 009 (`dt / (tools and 0.75 or 1)`) | `u.wk = true` kept above gameplay's formula (roblox-convert 004 then puts in its cutTime/kingRound formula, as it intended) |
| menu-ux 004 e0 | lore 003 + localization 005 | menu-ux's new title kept. Carried in: lore's bestiary (15 entries), statistics (33 advancements by difficulty), v109 notes, kingdom line, gallery names, credits. Splash lines and tips were already the same. The language button and the settings row go through NaranxiaLang (localization's `require` at the top, menu-ux's duplicate local removed) |
| perf 004 e2, e7 | gameplay 012 (aggro 15), audio 002 (sizzle) | `GRIDNEAR(PG, x, z, 15)`. The oil grid keeps the sizzle sound |
| perf 010 | animation 002 (pose loop rewritten through NaranxiaPose) | only the BEHIND rule ported (men behind the camera are posed every 4th frame). Dropped: MESHKIND/POSECACHE/ATTRWATCH (NaranxiaPose already caches them and reads attributes by signal) and IDLE freeze (it would stop NaranxiaPose's idle breath) |
| perf 012 | localization 006 (`LG.src(d)`) | the cache matches through `LG.src` |
| perf 015 | texture 002 (layered textures, per-part tint, season, budget 300) | TEXPOOL is keyed by layer set and sets the tint again when a texture is reused. STILLSKIP also refreshes when the season changes, when the budget runs out, and every 2 s, because WorldFX recolours parts gradually |
| perf 016 | design 003 (the sky is now a per-frame blend of night, weather and season) | only the lamp brightness is written on change. Sky writes stay every frame |
| texture 004 e1 | design 003 | hd-texture's SeasonGrade dropped: hd-design already tints sun, ambient and sky by SEAST. Its second `local SEAST` (a list of Vector3) also shadowed hd-design's table, and `SEAST[i][1]` would have errored every frame. The title switch now turns hd-design's GameGrade off (the title has its own grade) |
| animation 003 | design 002 (scene rewritten) | ported onto hd-design: the two front ranks, bannermen, King, guards and archers are animated by NaranxiaPose + titlePose. The captain rides from -13 to 13. The reserve stands still (upright pikes) and sways (0.02/0.01). Animated archers draw when hd-design's volleys loose. hd-design's horde (1500, eyes, far bake), volleys and lightning kept. Animation's volleys, lightning and horde shuffle dropped |
| roblox-convert 001-005 | none left | they were written against all other patches. They apply once gameplay 013 and audio 002 do |

## Integrator fixes (hd-integrator)
- 001: the NaranxiaServer main chunk had 214 top-level locals (the snapshot had 201; the limit is 200). 13 new top-level locals became globals (PR, propNode, LStore, LSAVE, langLoad, rankOf, hitDmg, strike, kingRound, cutTime, SEASF, nearAny, beat), plus 3 quest helpers (trapsN, anyRes, siegeN). Now 198. perf's grid and light grid were already in do-blocks.
- 002: every HttpService URL pinned to `4884bbfd251e93fa7255271bc291ba9ecabb1f3e` (all files checked with `git show`; same data bytes as the pushed tip faf2fd0). Bug fixed: `hd-texture/blocktex64.json` was fetched under ec9b87a, where it does not exist. rules.json and i18n.json had used the moving branch.
- 003: NaranxiaProps made a second `Naranxia.PropTpl` (World/Var) beside the flat one from hd-design's title bake. The title scene's `WaitForChild("PropTpl")` could take the wrong one. Renamed `PropSets`, and the duplicate props.json (Var) build dropped. Its URL is pinned.

## Checks done (no Luau checker available; the luau tarball in /home/claude holds only Windows .exe files and was not run)
- A Python tokenizer checks block balance (function/if/do/repeat, brackets, strings, long comments; Luau if-expressions handled): all 28 scripts OK.
- Server top-level locals: 198.
- No duplicate global function definitions. One shadowed duplicate top-level local was found and fixed (WorldFX SEAST/grade). HUDExtra `box` is already doubled in the snapshot.
- Every require/WaitForChild target is a script, a NEW.json entry, or an instance the server creates (BlockTex, RulesJson, UnitSkins, I18N, Icons, TitleHorde, PropTpl, UnitTpl). `Config` exists in the place but not in the snapshot.
- Undefined-name scan: only real globals are reported (grids, WAVEK0, CMDN...).

## Test first in Studio
1. Server starts: no compile error ("Out of local registers"), no "not loaded" warnings (models, block textures, rules, i18n, props, icons).
2. Title: army animated (front ranks breathe, guard/shoulder/rest, captain rides, King leans), reserve sways, archers draw with each volley, horde and lightning as hd-design. Props on the land. Menus: bestiary, statistics, credits, Update notes, language button cycles 9 languages.
3. In game: day/night/season light (no error every frame in WorldFX), lamps light at night, block textures follow camera moves, the season change and building progress.
4. Fights: zombie aggro 15, oil on walls (sizzle), King level-up heal, peasant work speed (tools, King round, tavern), quest arrow.
5. Units: walking, blows, death tip-over; men behind the camera still animate (every 4th frame).
6. Co-op with 2 clients, then a wave-20 TickMs reading (perf grids).
