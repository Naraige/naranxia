# 16 x 16 pixel block textures in the manner of the game's block shader (rendering/blocks.js GLBLK), grey so the part colour tints them
import random
from PIL import Image
R = random.Random(7)
def bq4(t,a,b,c,d): return a if t<.22 else (b if t<.58 else (c if t<.86 else d))
def h(*k):
    return random.Random(hash(k) & 0xffffffff).random()
K = 0.80  # brightness of t = 1 (the part colour is raised to match)
def img(fn, name):
    im = Image.new("L", (16, 16))
    for y in range(16):
        for x in range(16):
            t = fn(x, y)
            im.putpixel((x, y), max(0, min(255, int(t * K * 255))))
    im = im.convert("RGB").resize((256, 256), Image.NEAREST)
    im.save(name + ".png")
def grass(x, y):
    t = bq4(h(x, y, 1), .82, .94, 1.04, 1.13)
    if h(x // 2, y // 2, 2) > .86: t *= .9
    return t
def dirt(x, y):
    p2 = h(x // 2, y // 2, 3)
    t = .82 if p2 < .16 else bq4(h(x, y, 4), .92, .99, 1.04, 1.1)
    if p2 > .93: t = 1.16
    return t
def stone(x, y):
    sx = (x + int(h(y, 5) * 5)) // 3
    return bq4(h(sx, y, 6), .87, .96, 1.03, 1.1) * (.97 + .06 * h(x, y, 7))
def sand(x, y):
    p = h(x, y, 8); return .93 if p < .14 else (1.06 if p > .86 else 1)
def snow(x, y):
    p = h(x, y, 9); return .95 if p < .12 else (1.03 if p > .9 else 1)
def cobble(x, y):
    row = y // 4; sx = x + (row % 2) * 3
    t = bq4(h(sx // 6, row, 10), .86, .96, 1.04, 1.12)
    return t * (.66 if (y % 4 == 0 or sx % 6 == 0) else 1)
def leaves(x, y):
    t = bq4(h(x, y, 11), .7, .9, 1.04, 1.18)
    return t * (.86 if (x == 0 or y == 0) else 1)
def bark(x, y):
    st = h(x, (y + int(h(x, 12) * 6)) // 5, 13)
    return bq4(st, .78, .94, 1.04, 1.14)
def planks(x, y):
    row = y // 4; jx = int(h(row, 14) * 16); sx = x + jx; my = y % 4
    t = bq4(h(sx // 16, row, 15), .87, .96, 1.03, 1.1) * (.96 + .08 * h(x, y, 16))
    if h(x // 3, y, 17) > .9: t *= .93
    if my == 0 or sx % 16 == 0: t *= .7
    elif my == 3: t *= 1.05
    return t
def logend(x, y):
    rg = max(abs(x - 7.5), abs(y - 7.5))
    return .68 if rg > 6.6 else (1.08 if int(rg) % 2 == 0 else .93)
def sbricks(x, y):
    row = y // 8; sx = x + (row % 2) * 8; my = y % 8; mx = sx % 16
    t = bq4(h(sx // 16, row, 18), .9, .97, 1.02, 1.08) * (.95 + .1 * h(x, y, 19))
    if my == 0 or mx == 0: t *= .64
    elif my == 7 or mx == 15: t *= 1.07
    return t
def bricks(x, y):
    row = y // 4; sx = x + (row % 2) * 4
    t = bq4(h(sx // 8, row, 20), .85, .96, 1.03, 1.12) * (.96 + .08 * h(x, y, 21))
    if y % 4 == 0 or sx % 8 == 0: t = 1.25
    return t
def tiles(x, y):
    row = y // 4; sx = x + (row % 2) * 2; my = y % 4
    t = bq4(h(sx // 4, row, 22), .84, .95, 1.04, 1.14) * (.97 + .06 * h(x, y, 23))
    if my == 0 or sx % 4 == 0: t *= .7
    elif my == 3: t *= 1.06
    return t
def thatch(x, y):
    jt = int(h(x, 24) * 5); st = h(x, (y + jt) // 5, 25)
    return (.82 if st < .28 else (1 if st < .7 else 1.13)) * (.8 if (y + jt) % 5 == 0 else 1) * (.97 + .06 * h(x, y, 26))
def flat(x, y):
    b = h(x // 2, y // 2, 27)
    return bq4(h(x, y, 28), .96, .99, 1.01, 1.04) * (.93 if b < .07 else (1.05 if b > .95 else 1))
def wool(x, y):
    t = bq4(h(x // 2, y, 29), .92, .98, 1.02, 1.07)
    return t * (.95 if (x + y) % 4 == 0 else 1)
def farmland(x, y):
    return .76 if x % 4 == 0 else bq4(h(x, y, 30), .92, .99, 1.04, 1.1)
def metal(x, y):
    if x == 0 or y == 15: return 1.16
    if x == 15 or y == 0: return .78
    return (.93 if y % 4 == 0 else 1) * (.98 + .04 * h(x, y, 31))
def flag(x, y):
    row = y // 8; sx = x + (row % 2) * 4
    t = bq4(h(sx // 8, row, 32), .88, .96, 1.03, 1.1) * (.96 + .08 * h(x, y, 33))
    return t * (.7 if (y % 8 == 0 or sx % 8 == 0) else 1)
def crate(x, y):
    if x < 2 or x > 13 or y < 2 or y > 13: return .7 + .08 * h(x, y, 34)
    t = .82 if y % 4 == 0 else (.97 + .06 * h(x, y, 35))
    return .72 if abs(x - y) < 1 else t
for fn, n in [(grass, "grass"), (dirt, "dirt"), (stone, "stone"), (sand, "sand"), (snow, "snow"), (cobble, "cobble"), (leaves, "leaves"), (bark, "bark"), (planks, "planks"), (logend, "logend"), (sbricks, "stonebricks"), (bricks, "bricks"), (tiles, "tiles"), (thatch, "thatch"), (flat, "plaster"), (wool, "wool"), (farmland, "farmland"), (metal, "metal"), (flag, "flagstone"), (crate, "crate")]:
    img(fn, n)
print("ok")
