# RP castle: the whole map, walked on foot (applied in Studio, place not saved)

The 40 rooms of the doc, built exactly like the renders of `roblox/tools/RPScenes.lua`, at fixed places: no randomness
(decor seeds fixed, textures hashed). No doors that carry you anywhere: every room opens on a gallery through an arch.
Plan (also in the design doc, "Plan de la carte"):

- six levels 24 studs apart, bottom to top: Cellars, Ground floor, Floor of learning, Noble floor, Bedroom floor, Towers;
- on each level a gallery 12.8 studs wide runs east, rooms on its north side (facing south) and south side (turned round);
- at the west end the Great Stair: two straight flights per level (south lane up westward, north lane up eastward) with a landing between;
- the Grand Hall (spawn) is the first room of the ground floor, next to the stair; the Throne Room is two levels up.

| file | what |
|---|---|
| `ReplicatedStorage/RP/RPCastle.lua` | the layout (`C.LEVELS`, `C.ROOMS`), `C.where`, `C.walk` (invisible floors and ramps), `C.buildPassages` (galleries, stair, torches, name boards), `C.build` (room + arch front wall) |
| `ReplicatedStorage/RP/RPScenes.lua` | the 40 room scenes, people removed |
| `ReplicatedStorage/RP/RPRooms.lua` | lot-1 kit with the decor themes of all 40 rooms |
| `ServerScriptService/RPServer.server.lua` | floors under the rooms, the walk parts of galleries and stair, spawn, profiles |
| `StarterPlayerScripts/RPCastleClient.client.lua` | draws the hall, the galleries, then every room by distance; sets `Room`, `RoomKey`, `Level` |
| `StarterPlayerScripts/RPHud.client.lua` | castle map (M): every room, top level first, with how many floors up or down |

Checked in play: the whole castle builds (about 19 500 parts, no error), walked from the hall down to the cellars and up to
the towers on foot, into a north and a south room; map shows the floors; no console errors.
