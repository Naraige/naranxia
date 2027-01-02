# Naranxia HUD (default Roblox style)

What the King asked for last (2027-01-02, with a capture of the Roblox menu): "transforme le tout par du roblox par default".
Dark see-through rounded panels, white line icons, Builder Sans, one blue main button, his own layout, motion only as an answer to an action.

- `kit/style.json`: fonts, colours, radii, places and motion for Roblox. `kit/icons/`: white PNG, 192 px (`_on` = full, `_off` = struck through).
- `preview/`: the page shown to the King (serve the folder, open `index.html`). Its font is Figtree (OFL), close to Builder Sans, which may only be used on Roblox.
- `src/`: `icons.py` (drawings), `page.html` + `build.py`.
- `place/`: the scripts of the place in this style, same paths as in Studio. Studio is the source of truth. Copy of 2027-01-02, partial (8 of 50): see the journal.

To put it in the place: read the current `RPHud` in Studio first and keep its functions. Build it with plain Frames, UICorner and UIStroke; no picture is
needed except the icons that Roblox's own icon font does not have. That font is not documented: keep the PNG as the fallback.
The weapon pictures of the slots come from the game (those of the preview are cut out of his capture).
Real names: castle = Menu, arrow = Upgrades, calendar = Daily ×2 Luck, leaf = Total Luck, dial = day and night. The die carries auto (left) and upgrades (right); he does not want the word Roll on it.

Earlier looks, refused: pixel castle (34edd56), painted HD (acefa22), Minecraft pixel art (2894c02).
