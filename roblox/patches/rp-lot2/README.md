# RP lot 2, part 1: character creation at the first arrival — applied in Studio, place not saved

- `StarterPlayer.StarterCharacter`: invisible R6 rig with the Minecraft proportions (built by `src/StarterCharacter.build.lua`, run in
  Studio's command bar). R6 joint names, so the default animations move it. HipHeight -0.2 puts the feet on the floor.
- `ReplicatedStorage.RP.RPChar`: subset of `roblox/tools/RPCharPreview.lua` (head, hair, face, body, arms, legs, tabard, cape, hood).
- `ReplicatedStorage.RP.RPLooks`: the creator's choices (12 skins, 9 cuts, 14 hair colours, 6 eyes, 7 beards, freckles, scar,
  war paint, 3 starting outfits with 8 shirt colours, 5 origins with a title), validation, look -> RPChar description.
- `RPCreator`: the creation screen (candle-lit bedroom, character turning, steps left, choices right): Name, Skin, Face, Hair,
  Outfit, Origin, Preview. Name filtered by Roblox and unique (DataStore `NaranxiaRP_Names_1`).
- `RPDress`: every client dresses every character: the pixel look for the 14 nearest within 70 studs, plain blocks for the others.
- `RPServer` (in rp-lot1/src): look, RP name and origin in the profile; attributes Look, NeedsLook, RPName, Origin; createCharacter.
- `RPHud` hides during creation and shows the RP name. Lights softened (indoor castle), Owner plate just over the head.
- Not yet: silhouette (build and height), the barber and the tailor, up to 5 saved outfits, character slots.
