# Naranxia HUD (pixel art set)

The HUD of the Roblox place redrawn as the castle: two towers whose stained glass windows are the health and the roll charge, battlements, a crowned crest, a wooden drawbridge of slots. HUD parts only, no menus.

- `kit/`: native-size PNG for Roblox (show with `ResampleMode.Pixelated`), animation sheets (8 frames side by side), fonts, and `layout.json` (positions on a 480 x 270 grid, 1 grid pixel = 4 screen pixels at 1080p).
- `preview/`: the animated page (serve the folder and open `index.html`).
- `src/`: the scripts that draw everything. Order: `draw.py` (icons, SVG to `big/`), `dock.py`, `pieces.py`, `icons2.py`, `fonts.py`. They expect the folders `big pix site/i font`.

Roblox takes no custom font: titles and numbers need glyph images, or the pixel font the place already uses.
Not in the place yet: read the current `RPHud` in Studio before wiring it.
