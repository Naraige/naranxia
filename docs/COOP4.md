# Co-op for up to four players (#47)

Today a co-op game holds two kingdoms: the host (player 0) and one guest (player 1), plus spectators who only watch.
This file lists every place that assumes two players and the order in which to lift the limit without ever breaking 2-player co-op.
The limit lives in one constant, `NPL` in `gameplay/players.js` (2). The lobby must not offer a third or fourth seat until a headless
3-client test (built like `tests/mp8.py`) proves that lockstep, hashes and resync hold.

## Words

- **seat** (`mySlot()`, `MP.slot`): the place of a machine in the lockstep, 0 the host, 1.. the guests in joining order.
- **kingdom / player** (`pl`): the index used by the simulation (`u.pl`, `s.pl`, `RESP[pl]`). `slotPl(seat)` maps a seat to its kingdom;
  `MP.swap` (the host rides the dragon) exchanges the first two only.
- **NKING()**: kingdoms that hold a castle in this game (1 solo or with the dragon rider, 2 with two castles).

## Inventory: what assumes two players

### Done in step 1 (generalised, behaviour unchanged with 2)

| place                                                                | before                                    | now                                                                           |
| -------------------------------------------------------------------- | ----------------------------------------- | ----------------------------------------------------------------------------- |
| `gameplay/players.js` `RESP`                                         | two literal entries                       | `perPl()` sized by `NPL`                                                      |
| `players.js` `PCAS`, `HOMEC`, `LC`                                   | `pl === 1 && CS2 ? CS2 : CS`, `lane >= 3` | `CASTLES()[pl] \|\| CS`, `LANEOWN(lane)` (3 lanes per castle, `LPC`)          |
| `players.js` `killPl`                                                | lane >= 3, else CS vs CS2                 | lane owner, else the nearest castle (first on a tie)                          |
| `players.js` `LPL`                                                   | `(host ? 0 : 1) ^ swap`                   | `slotPl(mySlot())`; `partnerPl()` replaces `1 - LPL()`                        |
| `multiplayer/commands.js` `mpExec(c, mine, pl)`                      | `setPl(mine ? LPL() : 1 - LPL())`         | explicit kingdom from the lockstep; old 2-argument calls (tests) keep working |
| `multiplayer/lockstep.js` `mpFrame`                                  | `[c, mine]`                               | `[c, mine, slotPl(seat)]`, host seat first (same order as before)             |
| `multiplayer/spectate.js` relay and replay                           | `mine ? LPL() : 1 - LPL()`                | the kingdom carried by the tick                                               |
| `gameplay/swarm.js` `SW.gacc` (gold of dead swarm zombies)           | `[0, 0]`, `ln >= 3`, `p < 2`              | `NPL` entries, `LANEOWN`, loop to `NPL` (saved with `SW`)                     |
| `gameplay/quests.js` `B0`, `qBegin`, `qTick`                         | two rows, `p < 2`, `CS2 ? 2 : 1`          | `perPl`, `NPL`, `NKING()`                                                     |
| `ai/worker-roles.js` `ROLE`, `RHAS`, `roleTick`                      | two entries, `CS2 ? 2 : 1`                | `perPl`, `NKING()`, `PCAS(p)` (saved in `SAVA`)                               |
| `gameplay/economy.js` `bastionHas` cache                             | `[{}, {}]`                                | `perPl`                                                                       |
| `shelter.js`, `resources.js`, `ui/notices.js`, `rendering/camera.js` | `pl === 1 && CS2 ? CS2 : CS`              | `PCAS(pl)`                                                                    |
| `squads.js`, `king-round.js`, `construction.js` `inDoor`             | `[CS, CS2]`                               | `CASTLES()`                                                                   |
| `simulation.js` game over, `ui/hud.js` castle hearts                 | CS and CS2                                | every castle of `CASTLES()`                                                   |
| `multiplayer/convoys.js` `cvHome`, destination                       | `from ? CS2 : CS`                         | `PCAS(from)`                                                                  |

### Still two players (later steps)

1. **Castles and sites**: `sessionState.CS` / `CS2` and `SITE` (`terrainState.CX/CY`) / `SITE2` (saved: `SAVA.CS2`, `SAVA.SITE2`).
   Readers: `CASTLES()`, `gameplay/reset.js` (spawns castle, peasants, starting units and King for CS2), `world/terrain.js` (`CTRS`,
   flattening and heights around both sites, chunk key), `world/routes.js` (`CT`: 3 routes per castle), `ai/zombie-lanes.js`
   (spawn far from both castles), `ai/kingdoms.js` (rebel camps kept away from both sites), `gameplay/waves.js` (`nearCastle`, horde
   size ×0.8 with two castles), `gameplay/swarm.js` (`SWFAR`), `construction.js` (moving CS2 moves SITE2), `quests.js` (convoy quest),
   `rendering/live-site-preview.js`, `debug/tools.js`. Plan: `CSL` (castle list) and `SITES` arrays in `sessionState`, saved in `SAVA`,
   with `CS`/`CS2` kept as getters on index 0/1 so saves stay readable; one helper `siteList()` in `gameplay/session.js` for world/.
2. **Lanes**: 3 per castle, lane `L` belongs to `LANEOWN(L)` (done). `waves.js` picks lanes with `laneK`; with 4 castles 12 routes
   leave one bridge head: check routing cost (`tools/profile.py`) and the wave size factor (0.8 for 2 castles → a table by NKING).
3. **Lockstep transport** (`lockstep.js`, `connection.js`): one data channel `MP.dc`, `MP.rem[t]` = the partner's commands, the host
   refuses a second player (`if (MP.conn) c.close()`). Plan: star around the host (as spectators already are): each guest sends
   `{k:"c", t, c}` to the host; the host, once it holds every seat's commands for tick t, sends one bundle `{k:"cb", t, c:[[seat, cmds]...]}`
   to every guest and runs it itself; guests run only bundles. Seat order inside a bundle is the execution order (host first, as today).
   The 2-player path can keep its direct exchange; a 3+ game uses bundles (one more hop for guests, MPD = 6 ticks still covers it).
4. **Hashes** (`mpChk`): `MP.hs` / `MP.hr` hold one remote hash per tick. Plan: guests send hashes to the host only; the host compares
   every seat (`MP.hr[t][seat]`) and resyncs everybody on any difference. `mpHash` already sums every `RESP` entry.
5. **Resync** (`resync.js`): the host sends the snapshot (`rs0`/`rs1`) to the one guest and waits for one `rsok`. Plan: send to every
   guest, wait for every `rsok` of the epoch, then `rsgo` to all and `mpResApply` on the host. A guest that never answers in 60 s is dropped.
6. **Lobby** (`lobby.js`): `MP.mine` / `MP.theirs` (two castle sites), `MP.role` / `MP.prole` (dragon rider), `MP.pname`, `MP.pver`,
   `rdyThem`, `sitesFar(a, b)`, `twoDragons`, start message `{cx, cy, cr, cx2, cy2, cr2, dr}`. Plan: `MP.seats = [{name, ver, theme, site, role, ready}]`,
   start message with `sites: [...]`, every pair of sites far apart, at most one dragon rider. Seat assignment message `{k:"seat", s}` from host.
7. **Owner themes** (`rendering/owner-theme.js`): one partner theme `MP.pth`, one `MP.pname`. Plan: `MP.seats[s].theme` per kingdom,
   colour clash resolved in seat order. Visual only.
8. **Convoys** (`convoys.js`, `ui/convoy-panel.js`, `convoyLinked`): pairwise CS ↔ CS2. Plan: a target kingdom in the command (`c.to`).
9. **Disconnect** (`mpLost`, `MP.side`): today the other player goes on solo. Plan: with 3+, a guest leaving keeps the game running;
   his kingdom stays (AI-less, like after a solo continue) and the host tells the others.
10. **Dragon rider** (`DRGP`, `MP.swap`): only one rider, kingdom 1. Keep it limited to 2-player games at first.
11. **Achievements / prestige** (`duo()`, `colduo`, `reset.js` prestige off in co-op): treat any co-op as "duo".
12. **Tests**: every `tests/mp*.py` drives exactly two pages through `tests/mp_harness.py` (`pump(A, B)`, `flush(A, B)`, `observe(A, B)`).
    Plan: harness takes a list of pages and routes messages by seat; new `tests/mp3.py`: 3 clients, economy + wave + a forced corruption on
    one guest, FIRST DIVERGENCE across all three, auto resync must fix it.

## Steps

1. **Per-player state to N behind NPL = 2** (done, this batch): tables and loops above. No visible change; 2-player tests stay green.
2. **Castle list**: `CSL`/`SITES` arrays with `CS`/`CS2` as aliases, save migration (old saves keep CS/CS2), terrain/routes/lanes over
   the list. Gate: `det save mp8 mpk mp_resume` and the seeded world sweeps unchanged (hashes of solo games must not move).
3. **Harness for N pages** (tests only): `mp_harness` with a page list; run the existing 2-page tests through it unchanged.
4. **Bundled lockstep and hashes** behind a flag used only by tests: the host relays bundles. Gate: `mp8`/`mpk` pass both with direct
   and bundled transport.
5. **Multi-guest resync**. Gate: `mp_resync`, `mp_resync_deep` in bundled mode.
6. **`tests/mp3.py`** (3 clients, sites forced, economy, wave, corruption + resync). Only when it passes: raise `NPL` to 4.
7. **Lobby seats** (UI, 6 languages, fitcheck), owner themes per seat, convoys to a chosen kingdom.
8. Balance for 3-4 castles (wave size, lane count), then open the seats in the lobby.
