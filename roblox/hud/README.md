# Naranxia HUD (HD set)

Dark walnut, one thin gold trim, painted HD icons. The King's rules for it: high quality, few elements, little motion, his own layout.

- `kit/`: PNG for Roblox (`icons/` 512 px, `frames/` at twice the size used at 1080p) and `layout.json` (places, sizes, motion).
- `preview/`: the page shown to the King (serve the folder, open `index.html`).
- `src/`: the painter. `paint.py` (engine), `icons.py` + `run.py` (icons to `m/`), `ui.py` (frames), `fonts.py`, `page.html` + `build.py`.

Not in the place yet: read the current `RPHud` in Studio before wiring it. The equipped weapon icons come from the game; those here are samples.
