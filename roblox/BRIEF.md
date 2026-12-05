# Brief for every studio agent: the Roblox port

Goal (the King's words): an exact copy of Naranxia (browser game, /home/claude/naranxia) in Roblox, identical in every point:
menus, gameplay, models, textures, sound, texts, numbers. Keep going until a side-by-side comparison finds no difference.

Where things are
- The game (reference): /home/claude/naranxia/packages/game/src (read CLAUDE.md there; it is the browser game).
  Reference pictures: /home/claude/naranxia/dist/qa/ref/*.jpg (tools/qa_shots.py, already taken; title, HUD, quests, menus, seasons, night...).
  Build: dist/naranxia_readable.html exists; tools/run.py X.js [out.png] runs a JS function inside the loaded game (headless, slow: one page load per run).
- The port (branch roblox-port, worktree /tmp/claude-0/rpwt): roblox/data (exported data: units5.json, models.json, props.json, icons_rle.json,
  blocktex, music), roblox/tools (exporters), roblox/place (snapshot of every Roblox script), roblox/FIDELITY.md, roblox/CONVERSION.md.
- Scale: 1 tile = 4 studs. Game units drawn at 4 x sc x 1.75 studs. Game camera fov 42. King view: 7.5 tiles back, pitch 0.3, look 2.6 tiles up.
- Architecture: server-authoritative NaranxiaServer (simulation, State attributes, Fx events, Cmd ops from clients), clients draw (HUD, unit meshes,
  title scene). HttpService only on the server (it fetches roblox/data files from raw.githubusercontent.com at a pinned commit).

How you work (Studio is shared: you never touch it)
- Do NOT use any Roblox Studio tool, do not push, do not commit (the lead commits). Do not edit the game under /home/claude/naranxia.
- Compare the game's code and pictures with roblox/place, then write patches in roblox/patches/<your-name>/ (format in roblox/place/README.md):
  exact "old" text from the snapshot, smallest change that makes Roblox match the game, a one-line "test" saying what to look at.
- Data first: when a value, text, model or sound exists in the game, export it with a script in roblox/tools and a file in roblox/data rather than retyping.
  Binary or big data files go in roblox/data/<your-name>/.
- Luau quality: same behaviour as the JS, efficient (no per-frame allocations, buffers, BulkMoveTo, grids), commented in one plain English line per block.
- Finish with roblox/patches/<your-name>/REPORT.md: what differs (ranked by what the player sees first), what your patches fix, what is left.
  Keep it short. Number patches 001, 002... in the order they should be applied.
