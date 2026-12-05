# Roblox port: code conversion control (JavaScript -> Luau)

Agent hd-roblox-convert. One row per system: the game's module, its Luau counterpart, fidelity and efficiency notes, measured cost.

| Game module | Roblox script | Notes | Measured |
|---|---|---|---|
| rendering/unit-parts.js, models/* | server UNITMESH (NaranxiaServer) + NaranxiaUnitMesh | meshes exported (units5.json), built once on the server as DataModel content | title army ~7 s after start |
| rendering/title-scene.js, models/title-army.js | NaranxiaTitleScene | same layout, poses, shots; sky as unlit SurfaceGui ring | |
| world/terrain.js | MapGenerator | merged columns (MERGEUP) 43.7k -> ~27k parts | island ~11 s |
| rendering/blocks.js | NaranxiaBlockTex | 16x16 shade maps as Texture overlays near the camera, colour x shade | up to 1100 parts |
| ui/icons.js | NaranxiaIcons | 149 icons, 32x32 RLE, EditableImage cache | 278 KB |
| ui/hud.js | NaranxiaClient, NaranxiaHUDExtra | top bar, cards, minimap from raycast terrain image | |
| gameplay/* (simulation) | NaranxiaServer | one box per unit, BulkMoveTo, structure grid | tick ~16 ms at wave 20 |
| audio/music.js | NaranxiaSound | recorded themes, crossfade, stingers | |
