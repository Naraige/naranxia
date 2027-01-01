# Naranxia HUD (Minecraft pixel art)

The King's rules for it: it must look like Minecraft, every icon in the same style, few elements, little motion, his own layout.

- One dot size everywhere: frames, icons and letters share one grid. One dot is a whole number of screen pixels (3 at 1080p).
- One palette (`src/px.py`), one light from the top left, one dark outline.
- `kit/`: PNG for Roblox at 8 pixels per dot (`ResampleMode = Pixelated`), and `layout.json` (places, sizes, motion).
- `preview/`: the page shown to the King (serve the folder, open `index.html`).
- `src/`: `px.py` (bench), `art.py` (icons, drawn as grids of letters), `ui.py` (heart, bar, frames), `page.html` + `build.py`.

Not in the place yet: read the current `RPHud` in Studio before wiring it. The weapon icons of the two slots come from the game; those here are samples.
The round dial is his day and night dial (sky, square moon), not a compass.
