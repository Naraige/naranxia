# RP castle: the whole map (applied in Studio, place not saved)

The 40 rooms of the doc, built exactly like the renders of `roblox/tools/RPScenes.lua`, at fixed places on six levels:
no randomness (decor seeds fixed, textures hashed). Players fill the rooms: the painted people of the renders are left out,
armour on plinths stays as plain voxel suits.

| file | what |
|---|---|
| `ReplicatedStorage/RP/RPCastle.lua` | `C.LEVELS` (40 rooms, six levels), `C.ROOMS`, `C.arrive`, `C.doors`, `C.build` (scene + closed front wall + throne seat, collisions, soft lights) |
| `ReplicatedStorage/RP/RPScenes.lua` | the 40 room scenes, people removed |
| `ReplicatedStorage/RP/RPRooms.lua` | lot-1 kit with the decor themes of all 40 rooms |
| `StarterPlayerScripts/RPCastleClient.client.lua` | builds a room when the player enters it (keeps the last 5), doors (E), `RP.Travel` / `RP.OpenMap` events, `Room` / `RoomKey` attributes |
| `StarterPlayerScripts/RPHud.client.lua` | castle map built from `C.LEVELS`: click a room to go there; the hall gate opens it |

Doors: every room leads back to the Grand Hall; the hall leads to the Throne Room, its gate opens the map.
Checked in play: all 40 rooms build on the client without error (111 to 1337 parts, 0.02 to 0.08 s each), map travel, door back to the hall, no console errors.
