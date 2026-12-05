# hd-coop: co-op and Cmd security in the Roblox place

Apply 001, 002, 003 in that order (all NaranxiaServer). Each "old" is unique in the snapshot; they apply in sequence on a copy. Not play-tested.
New state is kept in globals (cmdFin, CMDN, CMDT, SAVECD, SAVEOK, KDRV, KDRVT): the main chunk is close to Luau's 200-local limit.

## Patches
- 001 CMDGUARD: finite, bounded numbers on build/move/found/terra/trap/kdrive/dragon; groundY rejects NaN or far points; integer-only talents and tower upgrades; move reads at most 400 ids; 60 commands per second per player; dragon speed and aim limits.
- 002 Ownership and saving: build rotation 0..3; buildings keep the UserId of who placed them (Owner attribute, saved as field 10); demolish refused on another present player's building; test mode (DEVU) saved; Save writes at most once every 10 s.
- 003 One driver, one rider: one player steers the King at a time (released after 0.6 s); one dragon rider at a time.

## Left to do
1. Save key: one key "main" for every server (last writer wins, a game over deletes it). Fix: one key per owner (PrivateServerOwnerId or first player), UpdateAsync with a session lock. Until then keep the place private.
2. Joining mid-game: before founding, both players get the picker and the first "found" wins (the game gives each player his own site). "X joins the kingdom" should be sent on his "play".
3. Pause in co-op: the game lets either player pause both; Roblox refuses. Proposal: allowed with a "Paused by NAME" banner, auto-resume after 60 s, one pause per player per wave.
4. Streaming: call RequestStreamAroundAsync on big focus jumps (minimap, dragon).
5. The game's two-kingdom co-op on the server model: seats, ownership filters on every op, resources per player, a second castle with its own lanes (horde x0.8 with two castles), owner colours, save under the host's key, one King per castle.
