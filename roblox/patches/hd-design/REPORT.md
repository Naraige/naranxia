# hd-design: look of the scene (title cinematic, day/night light)

Apply 001-NaranxiaServer (bakes the far title horde of 1500 in blocks + PropTpl from props.json), 002-NaranxiaTitleScene (game title terrain cells, props, near horde with sway/pose/eyes, embers/ash, wrapping clouds, volleys of 170 arrows, lightning, colour grade, glow, vignette; far projection into the 40-54 tile band inside the sky ring), 003-NaranxiaWorldFX (game night: sun turns to a blue moon, ClockTime kept; game linear fog from camera distance and weather; season tint; lamp colour ff9a48; GameGrade/Glow/Vignette).
Conflict: hd-animation 003 also adds volleys and lightning to NaranxiaTitleScene. Apply hd-design 002 first, then only the animated ranks and horde pose of hd-animation 003, rebased.
Check in Studio: fog covering the skybox, bloom values, server bake time (5-15 s estimated), title load (about 3500 terrain parts, 1500 props, 620k baked triangles), terrain colours vs 01_title_noscores.jpg.
Left: zombie skin variants, far horde sway, archers drawing, unexported props (tufts, mushrooms, logs, forest trees), ink outlines and split toning, night veil and lamp pools, square particles.
