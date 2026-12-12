# RP castle: the whole map, walked on foot, sized for 200 players (applied in Studio, place not saved)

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
  - Scholars' wing (west): Scriptorium, Music Room, Crypts. The Great Stair is at its far end.
- **Other levels:** one gallery each, 20 studs wide, starting at the Great Stair, with rooms on both sides.
- **Great Stair:** two straight flights per level and a landing between them. The steps are visual; invisible ramps carry the players.

| file | what |
|---|---|
| `ReplicatedStorage/RP/RPCastle.lua` | the layout (levels, galleries, wings, Grand Hall); `C.where`, `C.walk` (floors and ramps), `C.spawns`, `C.buildPassages`, `C.build` (room plus arch front wall) |
| `ReplicatedStorage/RP/RPScenes.lua` | the 40 room scenes, with people removed |
| `ReplicatedStorage/RP/RPRooms.lua` | the kit: decor themes of all rooms; `shell` reads `M.GROW`; banners wear `M.HERALD`, `M.repaint` |
| `ReplicatedStorage/RP/RPWeapons.lua` | lite weapons and the Minecraft shield; shields wear `M.HERALD`, `M.repaint` rebuilds them |
| `ServerScriptService/RPServer.server.lua` | floors under rooms, walk parts, 16 spawns, profiles |
| `StarterPlayerScripts/RPCastleClient.client.lua` | draws the passages, then every room by distance; sets `Room`, `RoomKey`, `Level` |
| `StarterPlayerScripts/RPHud.client.lua` | castle map (M): every room, with its wing or how many floors up or down |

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
- the stair gets stone nosings, handrails, soffits under the flights and a window with banners on each landing;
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
