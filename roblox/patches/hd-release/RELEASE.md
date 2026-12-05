# Roblox place: release safety and publishing checklist (hd-release, 2026-12-05)

## Problems found (fix before publishing)

1. **Unpinned data URL.** `NaranxiaServer.server.lua:131` reads `models.json` and `unitskins.json` from the branch name
   `.../naranxia/roblox-port/roblox/data/`. Any later push changes what live servers load. Patch `001-NaranxiaServer.json` pins it to
   `ec9b87a265ac0fe44182e629346aec91355ded3c` (pushed tip, same bytes as today).
2. **Short SHA.** `NaranxiaServer.server.lua:2824` uses `71ba35f` for `icons_rle.json`. Patch 001 replaces it with the full SHA.
3. **The game depends on raw.githubusercontent.com at runtime.** The port has 5 GetAsync calls to it (units5, models, unitskins, tex16, icons).
   GitHub is suspended for the studio (we cannot push). The repo is still public through the API, but if raw serving stops, every server starts
   with no models, skins, textures or icons (the pcalls only warn). Before publishing, check the 5 URLs answer 200 from a Studio play test.
   Safer for a public release: bake the data into ModuleScripts or StringValues in the place and drop HttpService.
4. **One shared kingdom save for every server.** `KStore` ("NaranxiaKingdom") uses the single key `"main"` (load line 166, save line 946,
   delete at game over line 933). With more than one server running, they overwrite each other's save and a game over in one wipes the other.
   Key it per owner (`"k" .. host.UserId`) or per private server (`game.PrivateServerId`) before going public.
5. **Library audio fallbacks.** `NaranxiaSound.client.lua` plays 9 asset ids from the library (calm, battle, hit, horn, groan, arrow, build,
   fire, click). Each must be usable by the publishing account or group (Audio permissions), or it plays silence. The 7 game themes
   (`roblox/data/music/*.ogg`) must be uploaded and their ids set in the `Mus_<theme>` attributes.
6. Minor: `roblox/tools` scripts hard-code `/home/claude/naranxia/...` paths (not personal data, only portability).

## Branch checks (done, all passed)

- No secrets: no webhook URL, token, key, password, cookie or e-mail in the 11 port commits (diff scan of `834c3ca..roblox-port`).
- No personal data: only the King's in-game name and local `/home/claude` paths.
- main untouched: `origin/main` = merge base `834c3ca`; `roblox-port` is 11 commits ahead, 0 behind; the port changes only `roblox/` and
  `.claude/agents/` (no file outside). Working tree clean, nothing deleted in history.
- Sizes: `roblox/data` is 8.5 MB. Largest blobs: units5.json 1.4 MB, music ogg 1.3 / 1.3 / 1.3 / 0.8 / 0.8 / 0.3 / 0.2 MB. All far under
  GitHub's limits; acceptable in git. Future binaries go in `roblox/data/<agent>/`; consider Git LFS if music is re-recorded often.
- Pinned URLs: every SHA exists on roblox-port and is already on `origin/roblox-port`; each file exists at its SHA and is byte-identical to the tip
  (units5.json @b9fbb15, tex16.json @1d6fa00, icons_rle.json @71ba35f, models.json and unitskins.json @ec9b87a).
- Client scripts use HttpService only for JSONEncode/JSONDecode (no web calls from clients).

## Publishing checklist (when the King says go)

Experience settings (Game Settings in Studio, or the Creator Dashboard)
- [ ] Owner: publish under the account or group that owns the audio and meshes (permissions follow the owner).
- [ ] Security: **Allow HTTP Requests = on** (needed while data comes from GitHub; off once data is baked in).
- [ ] Security: **Enable Studio Access to API Services = on** only for testing DataStores in Studio; it can stay on, live servers do not need it.
- [ ] Security: third-party sales and teleports off (the game uses neither).
- [ ] DataStores: stores used are `NaranxiaKingdom` (key per owner after fix 4), `NaranxiaAch` (`u<UserId>`), `NaranxiaDragon` (`u<UserId>`).
      Play-test save, leave, rejoin; check the Data Stores manager in the dashboard. Note the per-user keys for data deletion requests (Right to Erasure).
- [ ] Workspace: decide **StreamingEnabled**. The map and units are drawn by scripts from replicated State; if on, set `StreamingTargetRadius`
      above the King view distance and make sure client scripts `WaitForChild` everything they read. Play-test on a low-memory device.
- [ ] Audio/assets: all 9 fallback ids and the 7 uploaded themes play in a live server (not only in Studio); meshes/images moderated (no "pending").
- [ ] Maturity questionnaire filled (Experience Guidelines): fantasy violence, no blood, no chat beyond Roblox's own; expected rating Minimal/Mild.
- [ ] Text: any text typed by players and shown to others (kingdom name, if shown) goes through TextService filtering.
- [ ] Places: max players per server set for co-op (2 players + watchers); **private servers** on or off by the King's choice (free or priced).
- [ ] Devices: computer, phone, tablet, console as the King chooses; check the HUD at phone size.
- [ ] Playability: keep Private until the King's go, then Friends, then Public.

Versioning
- [ ] Before publishing, take a fresh script snapshot to `roblox/place/`, commit it on roblox-port with the message "Roblox place vNN".
- [ ] Note the Roblox place version number (File > Publish, Version History) in that commit and in `docs/JOURNAL.md`.
- [ ] Rollback: Version History > Restore keeps the previous version one click away.
- [ ] Shutdown old servers after a publish ("Migrate to latest update") so all servers run the same data pins.

Still forbidden without the King's go: publishing, any Discord post, any push (GitHub is suspended: commit locally only).
