# hd-roblox-convert: JS -> Luau conversion control
Full mapping: roblox/CONVERSION.md. Apply AFTER every other agent's NaranxiaServer patch (hd-gameplay 002-015 first).
Checked: each "old" occurs once with all the others applied (except hd-perf 004 and hd-release 001, which already conflict with hd-gameplay); block balance. Not checked: a Luau compile.
## What differs
1. Fights: buffs multiply (up to x3.3), no ranks or knight's charge, only husks hit buildings 1.6x, no season factors, cooldown only in reach.
2. King's blow: one target, buffed; the game sweeps, chains 3 blows, mends walls.
3. Waves: roads at 4/8 (game 3/7), cap 280 (720), no special dead, rams/chieftain without marks.
4. Movement: snow, captain aura, mount rule, roar/chill/tar/net and trap times wrong.
5. Economy: no King's round, tavern, master, morale, storage +15 %, mill, bakery; production not as the game.
## Patches
001 movement - 002 combat - 003 waves - 004 economy - 005 King.
## Conflicts
hd-perf 004 edits nearestEnemy(u, P, 11), changed to 15 by hd-gameplay 012: rebase. hd-release 001 URL appears twice after hd-gameplay 002: pin both in one go.
## Left
Swarm; one game clock instead of os.clock (speed x2/x3 shortens timers); special zombie behaviours, fire arrows, cannon splash, garrisons, stances, farm workers, King's gear; grid nearestEnemy and measure TickMs at 720 dead; add Config to the snapshot.
