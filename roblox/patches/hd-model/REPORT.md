# hd-model: world props and building models

## What differs (what the player sees first)
1. Trees, rocks, gold: the port draws hand-made Part boxes (Mo.node). The game's island does NOT use the VAR meshes of props.json:
   by default (blocks.js: on + decor, DBLK = 1) it draws `buildPropsB` (rendering/terrain-props-blocks.js): block trees one block
   per tile (oak / birch / pine, builds 0..5, crowns 3 to 5 tiles wide, 4 to 8 tiles tall), deposits of one rock block per tile with
   boulders, gold nuggets on grey ore. props.json (VAR/DEC) is only used by the title scene and the site picker.
2. Meadow: the port scatters 800 coloured 0.8-stud cubes; the game puts one plant on some free grass tiles (q < 0.06): flowers
   (3 stems, 5 colours), grass tufts, bushes (some with berries), mushrooms, stumps, loose stones, ferns, reeds by water.
3. Buildings: none is drawn with Mo.building while models.json loads (every Config building has a key in models.json, tiers 0 and 1
   checked). What still differs inside NaranxiaVoxel / Config (not patched):
   - banners missing on every building: exp.mjs keeps only `M` and drops the builders' `banner` / `flagPole` marks;
   - special kinds (sacks, wbox, shrub, rack, bench, table, anvil, bell, heap...) are one generic 3 x 2.8 x 3 box (VR.build `else`);
   - walls: one straight run (`wall:t`) for every piece; the game draws each piece from its neighbours (wallLook: corners, posts,
     lamps, footing, stairs);
   - gate: the game's player gate is 3 cells long with a one-cell passage (gate3); Config uses gate2 at size 8 (Config is not in the snapshot);
   - placement ghost: a green box (client); the game shows the building's own model (build-preview.js buildStructMesh0);
   - each box is a Part (hundreds per building); the props approach below (one MeshPart per model from the game's voxelGeo) would fix
     the special kinds and the part count at once.

## Patches (apply in order)
- tools/propsb.mjs (new exporter): runs the game's own buildPropsB on a world of one prop at a time (scene/materials stubbed) and writes
  data/hd-model/propsb.json (65 props, 172 KB, same encoding as props.json, pivot at the foot): tree{sp}_{v}_{0,1} (36), rock0-5 and
  gold0-2 (2 x 2 tiles), flower0-4, tuft0-1, bush0-5, mush0, stump0, stones0-2, fern0, reed0. Colours exactly as the game writes them.
  Must be committed before the patches work (fetched from the roblox-port branch; pin it to the commit if you prefer).
- 001-NaranxiaProps.json: new ModuleScript. After the island is made it builds one MeshPart template per prop (EditableMesh ->
  CreateDataModelContentAsync -> CreateMeshPartAsync, as UNITMESH) into ReplicatedStorage.Naranxia.PropTpl.World, then the props.json set
  into PropTpl.Var (for a title-scene patch). The world keeps the game's axes, so no z reflection and the winding is kept
  (UNITMESH reflects because the units face -z). Gives node models, grove species, the meadow scatter and a per-tile plant grid.
- 002-NaranxiaServer.json: nodes use the game's models (one MeshPart per node, queryable for right clicks), on the tile grid
  (tree on a tile centre, deposit on a tile corner at the lowest of its 4 tiles, no turn: the game's blocks never turn); one species per
  grove (oak 0.66 / birch 0.17 / pine 0.17, one tree in ten swapped, as measured on the game's noise); nodes laid before the meshes exist
  keep Mo.node and are reskinned when ready; the 800 cubes become ~1300 game plants (2400 tries, game kind ratios, no shadow);
  plants under a new building or deposit are removed; starter spacing 6 / 12 studs so snapped trees never share a tile.

## Left to do
- Colours: u5.mjs and props.mjs convert the game's colours with linear-to-sRGB (`toS`), which brightens them (trunk 6b4a2a becomes
  a18866). The game renders with linear output and no conversion, so the game's hex is what it shows. propsb.json keeps the raw hex;
  props.json and units5.json are probably too light: worth a side-by-side check.
- Node layout is not the game's: the game's woods are dense tiles of trees (every tile of a wood, canopies touching) and deposits of many
  tiles; the port spawns sparse random groves. MapGenerator already has resourceAt (Trees = false): placing a node per resource tile
  would match the game (gameplay owner).
- Pines at altitude (game: al >= 7 always conifer), reeds by water, stumps only in old-wood patches: not reproduced.
- Title scene: still hand-made trees; PropTpl.Var holds VAR/DEC, but props.json lacks FOR (forest clumps), DEC.t, DEC.m, DEC.l that
  title-scene.js also places.
- Not tested in Studio (no Studio access by brief); the decode round trip of propsb.json was checked by rendering it.
