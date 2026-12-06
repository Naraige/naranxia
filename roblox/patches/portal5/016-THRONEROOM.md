# 016 THRONEROOM: the title cinematic replaced by the throne hall
The King: "retire la cinematique elle prend trop de ressource; fais juste une animation du roi sur le throne avec les gardes royaux
et un bannerman a cote; respecte le style de build du jeu".
- NaranxiaTitleScene rewritten: a hall of the game's blocks (4 studs a block, slabs, block kinds K dressed by NaranxiaBlockTex),
  the King seated on a gold throne, two royal guards on the lower step, a bannerman beside the throne, torches and braziers,
  pattern-only banners in blue and gold, a slow camera drift. About 470 instances, ~16k triangles (the cinematic: ~690k).
- NaranxiaServer: the title bake removed (672 lines, ~90 meshes through DataModel content, ~25 s of work at each start);
  the title's men first are now king, guard, bannerman.
- NaranxiaBlockTex dresses the hall while the title is open; NaranxiaIntro's scene steps renamed.
- 017: men at 1.5x (two blocks tall), darker hall, softer torches, bannerman beside the throne.
Measured: frames over 300 ms 4 (was ~11), worst 683 ms (was 3-5 s), loading card closed at 33 s.

# 018 to 022: loading stutters (measured, Studio Play)
- 018 SOFTDRESS: block textures dressed from a queue, 2 ms a frame (was 120 blocks = ~600 Textures at once, 300 ms every 0.4 s).
- 019 SOFTSTREAM: the lobby is no longer one atomic model; its chunks and fort pieces are atomic each.
- 020 ONEBYONE: the title men's meshes made one a frame (all at once: a 4 to 6 s freeze at the start).
- 021 LOBBYFOCUS: a hero's streaming focus starts at the lobby, not the island (6 000 island blocks + castle arrived at once).
- 022 SOFTGEN: the island generator paces its full-grid loops and its flood fills (300-450 ms steps).
Left: AssetService DataModel content calls (unit pieces 119, props 65) still block 4 to 5 s at random, about one boot in two in
Studio. Only meshes baked into the place (no runtime call) would remove it.

# Baked meshes in the place (2026-12-06)
ServerStorage.NaranxiaBaked pasted from a Studio test (203 meshes, content kept: ContentSourceType Opaque). Boot with it:
frames over 250 ms 3, worst 682 ms (lobby arriving), no multi-second freeze, loading card closed at 19 s.
