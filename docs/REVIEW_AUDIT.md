# Review audit: the road to 10/10 (2026-11-29, #249)

The King asked for "10/10 en avis". This page reads the game the way a press tester or a Steam reviewer would, scores each area
honestly, lists what was fixed in this pass, and what still needs the King (a decision, an account, or a look on the board).
Scores are a judgment from playing the build headless (screens at 1280x720, nine languages, solo and co-op tests), not player data.

## Scorecard

| Area | Before | After this pass | What keeps it from 10 |
| --- | --- | --- | --- |
| First minutes (onboarding) | 8 | 8.5 | The opening view is the King's back at the castle gate, the screen fills with buttons before the first click. Board row 1 (King panel) would lift it. |
| Controls and comfort (QoL) | 7 | 9.5 | 100 QoL of #248: zoom to the cursor, edge scrolling, Shift/Ctrl selection, quicksave, tooltips, missing resources, rally by right-click. |
| Readability of the screen | 7 | 8 | The middle band carries the hint line, the message line, the caravan bar and banners; tooltips now wait for a resting pointer. King panel: board row 1. |
| Difficulty curve | 6 | 8 | Early waves lighter, more reach for every unit, wider tower splash (#247). Only one difficulty (the King's choice): reviewers often ask for an easy mode. |
| Depth and replay | 9 | 9 | Seasons, events, traps, bosses, rebel camps, envoys, talents, daily map, leaderboard of the kingdom. |
| Art direction | 9 | 9 | Consistent Minecraft/Blockbench style, kingdom colours on everything. |
| Audio | 8 | 8.5 | Mute when hidden and hover-sound options added. |
| Stability | 9 | 9 | 44 headless tests, deterministic co-op with auto resync, frame guard, bug report (F8). |
| Co-op | 8.5 | 8.5 | Two players and a spectator; four players is #47. |
| Trust and polish of the package | 6 | 7 | Credits screen added. Unsigned installers trigger SmartScreen / Gatekeeper warnings (#38), no store page (#40), no LICENSE file. |

## Fixed in this pass

- Tooltips over units, buildings and resources wait for the pointer to rest half a second after it moved, and leave after eight
  seconds without a move: a pointer left over the castle no longer keeps a box over the message line. Names start with a capital.
- Credits screen on the title menu (Leaderboard card): made by Naraige, built with Three.js, PeerJS, Electron, Inter and Pixelify Sans,
  thanks to the clan. The name of the maker is never replaced by the player's king name ("Made by" keys are kept, `i18n/language.js`).
- King panel variants behind `KING_PANEL.v` (`gameplay/king-skills.js`), shown on the board; the game keeps the current one (0) until
  the King picks.

## Waiting for the King

1. Board row 1: King panel A (current), B (compact), C (compact, only the skills from above).
2. LICENSE: all rights reserved, or an open licence.
3. #38 signed installers (needs a code-signing certificate and an Apple developer account).
4. #40 store page (itch.io or Steam account).
5. An easy mode: the game has one difficulty by the King's choice; reviewers of tower defence games often ask for one.
