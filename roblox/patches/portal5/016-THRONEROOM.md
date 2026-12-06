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
