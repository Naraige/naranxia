#!/usr/bin/env python3
# Contact sheet of the whole icon set: dark background, 4x, labels (and a 2x row = 32 px, the size a child sees on a button).
import os, sys
from PIL import Image, ImageDraw
H = os.path.dirname(os.path.abspath(__file__)) + '/'
sys.path.insert(0, H)
import icons_art as A
def img(name, k):
    im = Image.new('RGBA', (16 * k, 16 * k), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for y, r in enumerate(A.ICONS[name]):
        for x, ch in enumerate(r):
            if ch != '.':
                h = A.PAL[ch]
                d.rectangle([x * k, y * k, x * k + k - 1, y * k + k - 1], fill=(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255))
    return im
COLS, CW, CH = 11, 112, 100
rows = sum((len(g[1]) + COLS - 1) // COLS for g in A.GROUPS)
W, Hh = COLS * CW + 16, rows * CH + len(A.GROUPS) * 26 + 16
sheet = Image.new('RGB', (W, Hh), (20, 24, 36))
d = ImageDraw.Draw(sheet)
y = 8
for title, names in A.GROUPS:
    d.text((10, y + 4), title.upper() + '  (%d)' % len(names), fill=(240, 205, 115))
    y += 26
    for i, n in enumerate(names):
        cx, cy = 8 + (i % COLS) * CW, y + (i // COLS) * CH
        d.rectangle([cx + 2, cy, cx + 68, cy + 68], fill=(42, 67, 112))  # the blue of the ability buttons
        sheet.paste(img(n, 4), (cx + 3, cy + 2), img(n, 4))
        d.rectangle([cx + 72, cy, cx + 106, cy + 34], fill=(14, 17, 24))
        sheet.paste(img(n, 2), (cx + 73, cy + 1), img(n, 2))
        d.text((cx + 2, cy + 72), n, fill=(236, 230, 216))
    y += ((len(names) + COLS - 1) // COLS) * CH
sheet.save(H + 'icons.png')
print('icons:', len(A.ICONS), 'sheet', sheet.size)
