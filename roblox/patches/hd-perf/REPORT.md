# hd-perf: performance review of roblox/place

Rule: NaranxiaServer is at the 200-local limit of its main chunk; patches add no top-level locals.
16 patches (apply in order; estimates, not timings):
001 flow offsets once; 002 numeric path keys; 003 structure grid rebuilt only on new buildings; 004 16-stud unit grids for soldiers, zombies, towers, camps, oil (TickMs 16 -> 6-9 ms at wave 20); 005 light grid for litAt (night -50 % P_P); 006 wild animals search the men list, P_wild; 007 TickMs/P_* written on change; 008 title meshes built in parallel (army ~7 s -> ~2 s); 009 MapGenerator: no lake noise when off, memoised hashes, VoxelWorld parented once, MG_* timings (11 s -> 4-6 s, same island); 010 NaranxiaUnitMesh: reused joints, idle men keep their pose, far-behind men every 4th frame; 011 King cached; 012 quest arrow cached; 013 HUD puffs at 10 Hz; 014 card diamonds list; 015 BlockTex: skip when still, cached K, texture pool; 016 WorldFX writes on change.
Left: unit replication by buffer events, block textures as MaterialVariants (asset upload), MapGenerator yield budget or Parallel Luau, dragonTick on a grid, HP bars by signal, title scene BulkMoveTo, SPAWNQ head index, State sync on change.
Measured column plan: same save and seed, F10 to waves 10/20/30, read TickMs, P_P, P_Z, P_wild, MG_total, UM_*, MicroProfiler per script, DataReceiveKbps.
