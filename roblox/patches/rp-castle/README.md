# RP castle: the whole map, walked on foot, sized for 200 players, all on one level (applied in Studio, place not saved)

The 40 rooms of the doc are built like the renders of `roblox/tools/RPScenes.lua`, at fixed places, with no randomness
(decor seeds fixed, textures hashed). They are grown 1.4 times in width and depth and made one block taller (`GROW`,
read by `RPRooms.shell`). No door carries you anywhere: every room opens on a gallery through an arch.
The plan is also in the design doc, under "Plan de la carte".

- **Six levels**, 24 studs apart. From bottom to top: Cellars, Ground floor, Commons floor, Noble floor, Bedroom floor, Towers.
- **Ground floor: the Grand Hall.** A lobby 102 studs square and 20 studs high, with 16 spawn points, a fountain, pillars and chandeliers.
  The 12 job rooms are grouped around it in four wings:
  - Smiths' wing (north): Forge, Armoury, Carpentry.
  - Crafts wing (east): Tailor's Workshop, Jeweller, Alchemy.
  - Kitchens wing (south): Kitchens, Bakery, Cellar.
  - Scholars' wing (west): Scriptorium, Music Room, Crypts.
- **Great Stair:** a stone tower in the middle of the Grand Hall, entered from the east. Two straight flights per level and a landing between them. The steps are visual; invisible ramps carry the players.
- **Other levels:** one gallery each, 20 studs wide, starting at the stair's landing, with rooms on both sides.

| file | what |
|---|---|
| `ReplicatedStorage/RP/RPCastle.lua` | the layout (levels, galleries, wings, Grand Hall); `C.where`, `C.walk` (floors and ramps), `C.spawns`, `C.buildPassages`, `C.build` (room plus arch front wall) |
| `ReplicatedStorage/RP/RPScenes.lua` | the 40 room scenes, with people removed |
| `ReplicatedStorage/RP/RPRooms.lua` | the kit: decor themes of all rooms; `shell` reads `M.GROW`; banners wear `M.HERALD`, `M.repaint` |
| `ReplicatedStorage/RP/RPWeapons.lua` | lite weapons and the Minecraft shield; shields wear `M.HERALD`, `M.repaint` rebuilds them |
| `ServerScriptService/RPServer.server.lua` | floors under rooms, walk parts, 16 spawns, profiles |
| `StarterPlayerScripts/RPCastleClient.client.lua` | draws the passages, then every room by distance; sets `Room`, `RoomKey`, `Level` |
| `StarterPlayerScripts/RPHud.client.lua` | HUD and menus (full screen, content under Roblox's buttons); castle map (M); settings incl. Music and Ambience |
| `StarterPlayerScripts/RPAmbience.client.lua` | medieval music by place and throne hour, ambience beds, fountain, anvils, blades, bell, reverb, fire flicker, grade per floor, hall dust |
| `ServerScriptService/NaranxiaOwnerTag.server.lua` | the gold OWNER plate, stacked over the name tag |

Checked in play:
- the whole castle builds in about 5 s on the client (about 33 000 parts, no error);
- walked on foot into all three rooms of the smiths', crafts' and kitchens' wings;
- walked from the hall through the scholars' wing and up the Great Stair to the Throne Room.

Build pass ("100/100"):
- every level has its own look: walls, stone trims, floor border, runner colour;
- room arches are stone, with a stepped head and a keystone;
- galleries have skirting, a cornice, beams on corbels and a pilaster with a torch between each pair of rooms;
  long walls get stained glass, benches and banners, and gallery ends get a window, banners and plants;
- the Grand Hall gets quartz trims, pilasters, a floor border with a gold line, plants, benches, hanging banners,
  a great chandelier and a two-tier fountain;
- the stair gets stone nosings (no handrails: not medieval), soffits under the flights and a window with banners on each landing;
- torches cast no shadows.

Heraldry: the server keeps the reign in the `RP` attribute `Reign` (JSON `name`, `c1`, `c2`, `pat`).
The Crown (blue and gold, chevron) reigns until a faction takes the throne. The capture (lot 5) fires
`ServerStorage.SetReign`. Every client then repaints all banners and rebuilds all shields in the new colours.
This was tested with a red and white cross.

Coherence pass:
- The dyer's room is the Tailor's Workshop (the dyehouse is part of it).
- The map opens on your floor. It marks your job room and says where the Great Stair is.
- Only the lights of your floor and the floors next to it are on (about 500 of 836).
- The bell warning comes 5 minutes before the throne hour, as in the doc.
- The menus show "Alpha" instead of "Lot 1".

Map, signs and sound pass:
- The Great Stair moved into a stone tower in the middle of the Grand Hall; the Scholars' wing is the fourth wing (Crypts at its end).
  Walked: hall into the tower, up from the ground floor to the towers, down to the cellars; every ground-floor room from the hall.
- Signs: a framed plaque over every arch (name and trade), a double-sided blade sign at every arch along the galleries,
  a floor plaque ("Up / Down") and a directory on every landing, wing plaques with their rooms, the floors on the tower.
- Rooms: inside front wall with cornice, torches and banners; a soft fill light under each ceiling.
- Name tags: RP name, faction and job, constant size on screen, seen up to 90 studs, hidden from their owner; the OWNER plate sits above.
- Sound (RPAmbience): lute, lyre and a dance of about 1400 between the halls, lutes in the tavern, drums for the throne hour,
  hymn in the chapel, dark music in the crypts; hall murmur, fires, water, rain on the stones; the fountain heard where it stands;
  anvils in the forge and armoury, blades in the Training Hall; the bell at :55 and at the hour; reverb by place.
  Every sound was checked to load (length above 0).

One level, quarters and job mini-games:
- No floors and no stairs. The Grand Hall (fountain in the middle) opens on four passages; eight quarters grow from them like a town:
  lanes widen into yards, courts and squares (wider and higher, with shrubs and benches), side passages branch off with jambs, a lintel
  and a blade sign naming where they lead. Each quarter has its own look. `C.WINGS` holds the whole plan; `C.route(key)` gives the
  passages from the hall to a room (the map shows it). Walked: all 39 rooms reached on foot from the hall.
- Lights are on within 150 studs of the camera only (RPCastleClient); rooms build nearest first.
- Job mini-games (`RPWork.client.lua`): four stations per job room (prompt E), eight gestures (timing, order, trace, colour, puzzle,
  memory, gauge, rhythm), harder per tier. The server (`ACT.startWork`, `ACT.finishWork`) checks job, room, distance and time,
  then pays crowns and XP from `RPJobs.TIERS` (doc tables) and levels the job up. Tested: timing and trace through the real prompt,
  the pay flow, a too-fast finish refused, the wrong room refused.
- Own name tag visible; sound much softer by default (music 0.22, ambience 0.4, effects 0.35 of full).

Merchant, gear, crowns over time, names:
- A merchant's stall in the north-east of the Grand Hall (counter, striped awning, weapon rack, shield, armour stand, sign, the merchant
  built with RPChar). Prompt E opens his shop (HUD menu "Merchant"): 5 weapons, a shield, 5 armours (`RPItems.lua`), one of each.
  The server (`ACT.buy`) checks distance, crowns and ownership; a new item is worn at once if its slot is free. The bag (I) lists what
  you own; click to wear or take off (`ACT.equip`). Attribute `Gear` carries what is worn.
- `RPGear.client.lua` draws every character's gear near the camera: sword or axe at the left hip, polearms on the back, the shield on the
  back in its own colours, armour as Minecraft-style plates over the limbs (helm types: cap, coif, great helm, crowned helm).
  Tested: buying (crowns taken, refused when short or already owned), steel armour with shield and sword seen front and back.
- Crowns over time: 10 crowns every 5 minutes to players who moved in the last 10 minutes (`RPItems.INCOME`), the crier says it.
- Names: a first name belongs to one player; family names may be shared (data store `NaranxiaRP_FirstNames_1`).

Coherence pass (seats, old models):
- Every chair, high chair, stool, bench (galleries, hall, courts, rooms) and the throne leaves a SitSpot; `RPSit.client.lua` gives each a
  prompt "Sit" (E): the character sits facing the way the seat faces, jump to stand up, a taken seat stays taken. 272 places. Tested on a
  hall bench: seated, stays seated, stands up on jump.
- Seats that faced the wrong way: chairs now have their backrest away from their table (sitters face the table, chairs tucked under it);
  the royal apartments' high chair faces its desk; the chapel pews face the altar; the music room's benches face the players.
- Things through a wall: the benches of the Training Hall and the Antechamber, and a library bookcase, stood half outside their rooms
  (checked: no visible part of any room lies outside its walls now).
- Old models out: the plain block suits of armour (plinths, armour stands, the fountain knight, the merchant's stand) are now built like
  the players' armour (`FUR.suit`: plates, belt, pauldrons, gauntlets, knee cops, sabatons, mail rows, visored helm, plume); the weapons
  the racks name (sword, dagger, mace, staff, hatchet, war hammer) come from the full set instead of stand-ins. The merchant sells them too.
- Stair leftovers removed from RPCastle and RPAmbience.

Code cleanup:
- RPRooms, RPScenes and RPWeapons were flat (no indentation): re-indented by block structure (checked: same code once whitespace is
  removed, compiles, every block closes).
- Unused names and leftovers removed (RunService and a second HttpService in RPServer, GuiService in RPWork, an unused helper in
  RPCastle, an unused armour table in RPScenes, the stair's rod helper), headers brought up to date (no more "lot 1").
- Fixes: the run key (Shift) no longer frees a player from a work station mid-task; a seat is freed when its sitter dies.
- `roblox/tools/lualint.py` checks the sources (unused locals, undeclared names); it reports nothing left but typed parameters.

Playtest pass (all 8 gestures played in Studio, 120 simulated player reviews):
- Fixed: the second mini-game of a session opened as an empty black panel (the shared UIScale was destroyed with the first panel).
- Economy: after a paid task the next one waits 40 s (`RPJobs.REST`), about 400 crowns an hour for an Apprentice as the doc asks;
  the job panel counts down ("next task in 23 s"). The first paid task of each day pays x3 and keeps a daily streak (Pass menu).
- Rhythm: a press on an empty lane costs half a note (pressing every key at once no longer pays); lanes are wide for fingers.
- No jumping during a mini-game (Space is a key of two of them).
- HUD: the item bar shows the worn weapon, shield and armour; the room name has an outline; a newcomer hears "press J" once;
  choosing a job shows the way to its workshop; Ranking lists the craftsmen in the castle by job level.
- Texts: "an Armourer", "an Alchemist"; the wrong-room message names your own workshop.
- In Studio only, the job may be changed at will (tests); live servers keep one change a day.
- Played and paid in Studio: order, colour, puzzle, memory, gauge, trace, timing; rhythm opens, runs and ends; refusal during the rest;
  income +10 crowns after 5 minutes.

Throne update (factions, capture, fights, emotes, try-on):
- `ServerScriptService/RPFactions.lua` (ModuleScript, required by RPServer): factions in one saved record (`NaranxiaRP_Factions_1`,
  key `world`, written only once it has been read). Found one for 400 crowns (name filtered and unique, tag of 2 to 4 letters,
  two of 8 colours, one of 6 banner patterns drawn the same on banners and shields); the leader invites players present without a
  faction and removes members; leaving hands the lead to another member; the last one out dissolves it. The tag shows on the name tag.
- The throne hour (:00 to :10 of the server's clock): a gold circle lights on the carpet before the throne; each second the faction
  with the most members standing in it fills its gauge (a tie fills none). At :10 the highest gauge reigns: attribute `Reign` on RP
  repaints every banner and wall shield (RPCastleClient), its leader wears a crown (RPGear), each member present gets 20 crowns,
  and its hours of reign count in Ranking.
- Fights (`RP.Fight` RemoteEvent): only during those ten minutes, only in the Throne Room and the antechamber, only between members
  of different factions. One-handed 25 damage every 0.6 s, two-handed 34 every 0.9 s, polearms 25 with more reach (`RPItems.BLOW`);
  an empty hand fights like a one-handed weapon, armour protects no better. The shield (right button) takes 80 % of a blow from the
  front and halves the walking speed. A fallen player rises in the bedrooms 3 s later, safe for 5 s. Weapons are drawn in hand and
  the shield goes on the arm while in the zone; health shows above the item bar; a blow flashes the one hit.
- `StarterPlayerScripts/RPFight.client.lua`: strike and shield input (and buttons on touch screens), the gauges, health, hit flashes,
  emotes in the chat: /wave /point /cheer /laugh (Roblox's R6 animations) and /bow /kneel (posed on every client).
- Merchant: the first click on an item tries it on for 10 seconds (only on your screen); the second click buys it.
- In Studio only, RP attributes `TestShift` (seconds added to the throne clock) and `TestCost` (founding cost) help testing.
