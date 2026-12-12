# RP lot 1 (foundations) — as applied in Studio, place not saved

The King asked for the menus without classes: lot 1 of the RP doc ("Fondations") in the live place.

- Old hero game: 52 scripts, modules and folders moved, not deleted, to `ServerStorage.NaranxiaArchive_HeroGame` (one sub-folder per former parent).
  Kept: NaranxiaUI, NaranxiaIcons, NaranxiaIconSet, NaranxiaPrefs, NaranxiaOwnerTag, NaranxiaOwnerChat.
- `ReplicatedStorage.RP`: RPRooms and RPWeapons (lot-1 subsets of `roblox/tools/RPRooms.lua` and `RPWeapons.lua`: themes of the two rooms,
  the five weapons and the shield the decor uses), RPCastle (grand hall + throne room, closed, doors linked, throne seat), RPJobs (13 jobs).
- `RPServer`: spawn in the grand hall, safety floors, profile in DataStore `NaranxiaRP_Profile_1` with a session lock, job once a day
  (first job free), settings kept, faction founding announced for lot 2 (400 crowns).
- `RPCastleClient`: builds the rooms on each client (pixel textures are EditableImages), softer lights, door prompts (E) with a fade.
- `RPHud`: identity, throne hour clock (:00 to :10), menu buttons, job frame, item bar, crier; menus Bag (I), Faction (F), Job (J),
  Map (M), Pass (P), Ranking (L), Settings. Shift runs.
- Studio edits: TextChatService chat window off (bubbles only), CameraMaxZoomDistance 22.
