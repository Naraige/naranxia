# Naranxia for Roblox (port in progress)

Data exported from the browser game so the Roblox version uses the same models and rules.

- `data/models.json`: every block-built building and fortification, built by the game's own voxel builders
  (`rendering/models/voxel-buildings.js`, `builds/walls.js`), as merged boxes. Format per model:
  `w, h, l` (blocks), `d` (block definitions: kind, colour, facing/type, half, transparent), `b` (8 chars per box:
  x y z, w-1 h-1 l-1, definition index in two chars, base64 alphabet).
- `data/rules.json`: costs, build times, health, footprints, unit stats, training and research times (`gameplay/rules.js`).
- `tools/`: the exporter (`node tools/b.mjs && node tools/exp.mjs && node tools/rules.mjs`, run from this folder).
