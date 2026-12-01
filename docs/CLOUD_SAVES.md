# Cloud saves (issue #39)

Goal: play a kingdom on one machine and continue it on another (desktop launcher or browser). Nothing here is
implemented; this page picks the cheapest design that needs no server of our own.

## Where saves live today

`packages/game/src/persistence/save-storage.js` (`SVST`): one string per slot.

- Browser: IndexedDB database `naranxia_saves` (store `s`, keys = slot names, `meta:<slot>` = `{date, wave}`).
- Desktop: `window.NARX` (apps/desktop/src/preload.js) -> one file `<app-data>/saves/<slot>.nxs`; "open folder" exists.
- The save string is the encoded object graph, gzip-compressed (`CompressionStream`) then base64 (`save-format.js`).
- There is **no export / import to a file** in the game today. On desktop a player can copy `.nxs` files by hand;
  in the browser a save cannot leave IndexedDB at all (clearing site data loses it).

## Options

| option                                                                                                       | cost                                                | pros                                                                                                                                                       | cons                                                                                                                                                                                                               |
| ------------------------------------------------------------------------------------------------------------ | --------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1. Export / import file (button "Export save" downloads `<slot>.nxs`, "Import" reads one)                    | free, no account                                    | works everywhere, offline, no privacy question; also a backup against cleared browser data; a player can put the file in his own Dropbox / Drive / USB key | manual; not "sync"                                                                                                                                                                                                 |
| 2. GitHub Gist with the player's own token                                                                   | free                                                | real sync, no server; a secret gist per player, history for free (gist revisions)                                                                          | each player needs a GitHub account and must paste a personal token (scope `gist`) into the game: unfriendly, and the token sits in localStorage / app-data; browsers can call the Gist API directly (CORS allowed) |
| 3. Small free backend (Cloudflare Workers + KV/D1, Supabase, Firebase)                                       | free tier, then a few EUR                           | one-click "sync code" or sign-in, cross-device, no token handling for players                                                                              | we run and secure a service: accounts, abuse, quotas, GDPR (personal data in the EU), keeping it alive; the King must own the account                                                                              |
| 4. Steam Cloud                                                                                               | needs a Steam release (100 USD app fee, Steamworks) | zero UI work: Steam syncs the saves folder of the launcher                                                                                                 | only for a Steam version; browser players get nothing                                                                                                                                                              |
| 5. Player's own cloud folder (desktop setting "saves folder" pointed at a OneDrive / Dropbox / Drive folder) | free                                                | sync done by tools players already have; tiny change in `main.js` (`SDIR`)                                                                                 | desktop only; conflicts if two machines play at once (the sync tool makes copies)                                                                                                                                  |

## Minimal design (recommended order)

1. **Export / import file** (no server, small): two buttons in the save menu (`ui/save-menu.js`).
   Export = `SVST.get(slot)` -> `Blob` -> download `<slot>.nxs` (desktop: same, through a save dialog or the existing file).
   Import = file input -> check the header / decode with the existing loader in a dry run -> `SVST.put(name, data, meta)`.
   The file is exactly the desktop `.nxs` format, so browser and launcher saves become interchangeable.
   Texts through `T_()` in all 9 languages. Never touches the simulation (determinism unaffected).
2. **Desktop "saves folder" setting** (option 5): a path stored in `<app-data>/config.json`, used by `SDIR()`;
   write stays atomic (`.tmp` + rename), so a sync tool never sees half a file.
3. **Later, only if players ask**: option 3 with a "sync code" (random 128-bit id generated by the game, no account):
   `PUT /save/<code>/<slot>` and `GET`, last-writer-wins with the save's `date` shown before overwriting, size cap
   (a save is a compressed string, typically small, cap at 2 MB). Cloudflare Workers + KV free tier is enough.
   Gist (option 2) is the no-server fallback but the token step makes it a power-user feature.
4. Steam Cloud only comes with a Steam release.

Co-op: the host's save already resumes a co-op game (`mp_resume`); cloud sync changes nothing there.

What the King has to decide: whether option 1 (and 2) goes into a batch; whether he ever wants to own an online
account for option 3 (Cloudflare or Supabase, free tier).
