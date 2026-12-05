# Roblox port: fidelity control (game -> Roblox)

Verdicts: **identical** (side by side shows no visible difference, numbers match), **close**, **different**, **missing**.
Method: one test, one fix, one test (agent hd-roblox-qa). References: `python3 tools/qa_shots.py dist/qa/ref`.

## Differences kept on purpose (the King, 2026-12-05)
- Simulation: the Roblox server computes the game 10 times a second for everyone (server-authoritative), instead of the game's lockstep where each player computes it.
- Dragon role: kept in its Roblox form.

| Screen / system | Verdict | Last check | Left to do |
|---|---|---|---|
| Launch card (Hammerdawn) | close | 2026-12-05 | compare timing and glow with the game |
| Title cinematic: army, horde, poses | close | 2026-12-05 | horde 220 vs 1500, arrows and lightning missing |
| Title cinematic: sky, sun, clouds, fog, light | close | 2026-12-05 | upper sky edge in low-angle shots |
| Title menu panels | close | 2026-12-05 | pixel fonts, gold double border, flag on language button, hint icon |
| Music (7 themes) | close | 2026-12-05 | switch to battle / triumph / defeat not heard yet |
| Site picker camera and colours | close | 2026-12-05 | buttons New map, Back, Daily map, Paste map code, Turn castle, World map |
| Grass, lighting by day | close | 2026-12-05 | trees, rocks, gold veins are not the game's models (props.json ready) |
| Castle model | close | 2026-12-05 | |
| Top bar (stocks, hearts, pop, zombies, kills, buttons) | close | 2026-12-05 | route letters (N S E W) missing |
| King's view camera and hint | close | 2026-12-05 | camRoom matches; check right-drag tilt limits |
| King's bar (skills, xp line, orders) | close | 2026-12-05 | banner / horde strip under the orders |
| Train cards | identical | 2026-12-05 | |
| Build cards | close | 2026-12-05 | tooltips, locked cards, categories |
| Quest panel and journal | close | 2026-12-05 | |
| Minimap | close | 2026-12-05 | fog of war (explored land only), framing on the known land |
| Call the wave pill | close | 2026-12-05 | check at wave 1 |
| Wave / night / boss, defeat screen | not checked | | |
| Market, research, guild, envoy panels | not checked | | |
| Game menu, settings, guide | not checked | | |
| Co-op | not checked | | |
