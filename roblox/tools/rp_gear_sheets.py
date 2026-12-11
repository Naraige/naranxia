"""Pixel-art renders of the RP gear: same sprite generators as roblox/tools/RPGearPreview.lua, drawn flat with the
automatic dark outline, plus front/back views of the Minecraft-style character with armour and equipment."""
import math
from PIL import Image, ImageDraw, ImageFont

OUT = '/home/claude/rpshots/gear/'
FONT = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 20)
FONTB = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 24)
PAL = dict(o='2a2622', S='dfe5ec', s='a2abb6', d='626a74', g='eac344', G='a07c1e', w='a77a4b', W='6c4b2c', h='74462a',
           H='432816', r='b0a68e', c='6ab0ff', C='d4f2ff', R='c8263a', E='34a854', i='767d86', I='454a52', f='f2f0e8', b='3a2a1c')
BG = (236, 226, 204)


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[k:k + 2], 16) for k in (0, 2, 4))


class Grid:
    def __init__(s, W, H):
        s.W, s.H = W, H
        s.c = [['.'] * W for _ in range(H)]

    def set(s, x, y, ch):
        x, y = int(x), int(y)
        if 0 <= x < s.W and 0 <= y < s.H:
            s.c[y][x] = ch

    def rect(s, x0, y0, x1, y1, ch):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                s.set(x, y, ch)


def outline(g):
    o = Grid(g.W + 2, g.H + 2)
    for y in range(g.H):
        for x in range(g.W):
            o.c[y + 1][x + 1] = g.c[y][x]
    add = []
    for y in range(o.H):
        for x in range(o.W):
            if o.c[y][x] != '.':
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < o.W and 0 <= yy < o.H and o.c[yy][xx] not in '.or':
                    add.append((x, y))
                    break
    for x, y in add:
        o.c[y][x] = 'o'
    return o


def sword(W, bl, bw, gw, gl, fuller=False, gem=False, drop=False):
    H = bl + gl + 4
    g = Grid(W, H)
    cx = W // 2
    x0 = cx - bw // 2
    g.set(cx, 0, 'S')
    for y in range(1, bl + 1):
        for k in range(bw):
            ch = 'S' if k == 0 else ('d' if k == bw - 1 else 's')
            if fuller and k == bw // 2 and 2 < y < bl:
                ch = 'd'
            g.set(x0 + k, y, ch)
        if bw == 2 and y == 1:
            g.set(x0 + 1, y, '.')
    gy = bl + 1
    for x in range(cx - gw // 2, cx + gw // 2 + 1):
        g.set(x, gy, 'g')
    g.set(cx - gw // 2, gy, 'G'); g.set(cx + gw // 2, gy, 'G')
    if drop:
        g.set(cx - gw // 2, gy + 1, 'G'); g.set(cx + gw // 2, gy + 1, 'G')
    if gem:
        g.set(cx, gy, 'R')
    for y in range(gy + 1, gy + gl + 1):
        g.set(cx, y, 'h' if y % 2 == 0 else 'H')
    g.rect(cx - 1, H - 2, cx + 1, H - 2, 'g'); g.set(cx, H - 1, 'G')
    if gem:
        g.set(cx, H - 2, 'R')
    return g


def sabre():
    g = Grid(9, 21)
    for y in range(15):
        t = (14 - y) / 14
        x = 3 + int(round(3 * t * t))
        g.set(x, y, 'S')
        if y > 0: g.set(x + 1, y, 's')
        if y > 5: g.set(x + 2, y, 'd')
    g.rect(2, 15, 6, 15, 'g'); g.set(2, 15, 'G'); g.set(6, 15, 'G')
    for y in range(16, 19):
        g.set(4, y, 'h' if y % 2 == 0 else 'H'); g.set(6, y, 'g')
    g.rect(4, 19, 6, 19, 'g'); g.set(4, 20, 'G')
    return g


def rapier():
    g = Grid(9, 26)
    for y in range(19):
        g.set(4, y, 'S')
        if y > 1: g.set(5, y, 'd')
    g.rect(1, 19, 7, 19, 'g'); g.set(1, 19, 'G'); g.set(7, 19, 'G')
    for y in (20, 21): g.set(2, y, 'g'); g.set(6, y, 'g')
    g.rect(2, 22, 6, 22, 'g')
    for y in range(20, 24): g.set(4, y, 'h' if y % 2 == 0 else 'H')
    g.rect(3, 24, 5, 24, 'g'); g.set(4, 25, 'G'); g.set(4, 24, 'E')
    return g


def handle(g, x, y0, y1, wrap=None):
    for y in range(y0, y1 + 1):
        ch = 'W' if y % 3 == 0 else 'w'
        if wrap is not None and y >= wrap:
            ch = 'h' if y % 2 == 0 else 'H'
        g.set(x, y, ch)
    g.set(x, y1, 'I')


def hatchet():
    g = Grid(7, 15); handle(g, 4, 1, 14, 11); g.set(4, 0, 'I')
    g.rect(1, 1, 3, 5, 's'); g.rect(0, 2, 0, 4, 'S'); g.set(1, 1, 'S'); g.set(1, 5, 'S'); g.rect(3, 1, 3, 5, 'i')
    return g


def battleaxe():
    g = Grid(11, 25); handle(g, 7, 1, 24, 20); g.set(7, 0, 'S')
    for y in range(1, 11):
        xl = int(abs(y - 5.5) * 0.7)
        for x in range(xl, 7):
            g.set(x, y, 'S' if x == xl else ('i' if x >= 5 else 's'))
    g.rect(8, 4, 9, 6, 's'); g.set(9, 5, 'S')
    return g


def doubleaxe():
    g = Grid(13, 24); handle(g, 6, 1, 23, 19); g.set(6, 0, 'S')
    for y in range(1, 10):
        d = int(abs(y - 5) * 0.8)
        for x in range(d, 6): g.set(x, y, 'S' if x == d else ('i' if x == 5 else 's'))
        for x in range(7, 13 - d): g.set(x, y, 'S' if x == 12 - d else ('i' if x == 7 else 's'))
    return g


def mace():
    g = Grid(7, 19); handle(g, 3, 7, 18, 15)
    g.rect(1, 1, 5, 5, 'i'); g.set(2, 2, 'S'); g.set(4, 4, 'I'); g.set(5, 5, 'I')
    for x, y in ((3, 0), (0, 3), (6, 3), (0, 2), (0, 4), (6, 2), (6, 4)): g.set(x, y, 's')
    g.rect(2, 6, 4, 6, 'I')
    return g


def flail():
    g = Grid(11, 21); handle(g, 8, 9, 20, 17); g.set(8, 8, 'I')
    for k, (x, y) in enumerate(((7, 7), (6, 6), (5, 5), (4, 4))): g.set(x, y, 'i' if k % 2 else 'I')
    g.rect(1, 1, 3, 3, 'i'); g.set(1, 1, 'S'); g.set(3, 3, 'I')
    for x, y in ((2, 0), (0, 2), (4, 2), (2, 4), (0, 0), (4, 0), (0, 4)): g.set(x, y, 'S')
    return g


def warhammer():
    g = Grid(11, 25); handle(g, 5, 4, 24, 20); g.set(5, 0, 'S'); g.set(5, 1, 's')
    g.rect(6, 1, 9, 3, 'i'); g.rect(9, 1, 9, 3, 'I'); g.rect(6, 1, 9, 1, 's')
    g.rect(1, 2, 4, 2, 's'); g.rect(3, 1, 4, 1, 's'); g.rect(3, 3, 4, 3, 'd'); g.set(1, 2, 'S'); g.rect(5, 2, 5, 3, 'I')
    return g


def spear():
    g = Grid(5, 35); handle(g, 2, 7, 34)
    g.set(2, 0, 'S'); g.rect(1, 1, 3, 2, 's'); g.set(1, 1, 'S'); g.set(1, 2, 'S'); g.rect(0, 3, 4, 3, 's'); g.set(0, 3, 'S')
    g.rect(1, 4, 3, 4, 's'); g.set(2, 5, 'd'); g.rect(1, 6, 3, 6, 'I'); g.set(2, 1, 'S')
    return g


def trident():
    g = Grid(7, 33); handle(g, 3, 6, 32)
    for x in (0, 3, 6): g.set(x, 0, 'S'); g.rect(x, 1, x, 3, 's')
    g.rect(0, 4, 6, 4, 's'); g.rect(2, 5, 4, 5, 'I'); g.set(3, 4, 'g')
    return g


def halberd():
    g = Grid(11, 37); handle(g, 6, 4, 36)
    g.set(6, 0, 'S'); g.rect(6, 1, 6, 3, 's'); g.set(5, 2, 's'); g.set(7, 2, 's')
    for y in range(5, 12):
        xl = int(abs(y - 8) * 0.8)
        for x in range(xl, 6): g.set(x, y, 'S' if x == xl else ('i' if x == 5 else 's'))
    g.rect(7, 6, 9, 6, 's'); g.set(9, 7, 's'); g.set(10, 8, 'S'); g.rect(5, 12, 7, 12, 'I')
    return g


def bow(H):
    g = Grid(8, H)
    mid = (H - 1) / 2
    for y in range(H):
        t = (y - mid) / mid
        lx = int(3.4 * t * t + 0.5)
        grip = abs(y - mid) <= 2
        g.set(lx, y, 'h' if grip else ('W' if y in (0, H - 1) else 'w'))
        if not grip and lx + 1 <= 4: g.set(lx + 1, y, 'W' if y % 4 == 0 else 'w')
        if 1 <= y <= H - 2: g.set(7, y, 'r')
    return g


def crossbow():
    g = Grid(13, 16)
    g.set(6, 0, 'S'); g.set(6, 1, 's'); g.rect(0, 2, 12, 2, 'i'); g.set(0, 2, 'I'); g.set(12, 2, 'I')
    for k in range(1, 6): g.set(k, 2 + k, 'r'); g.set(12 - k, 2 + k, 'r')
    for y in range(2, 16): g.set(6, y, 'W' if y % 3 == 0 else 'w')
    g.set(7, 11, 'I'); g.rect(5, 14, 7, 15, 'W')
    return g


def staff():
    g = Grid(7, 30)
    for y in range(6, 30): g.set(3, y, 'g' if y % 6 == 0 else ('W' if y % 2 == 0 else 'w'))
    g.set(3, 0, 'C'); g.rect(2, 1, 4, 4, 'c'); g.rect(3, 1, 3, 3, 'C'); g.rect(1, 2, 1, 5, 'g'); g.rect(5, 2, 5, 5, 'g')
    g.rect(2, 5, 4, 5, 'G'); g.set(3, 29, 'G')
    return g


def sceptre():
    g = Grid(7, 19)
    for y in range(6, 19): g.set(3, y, 'g' if y % 2 == 0 else 'G')
    for x in (1, 3, 5): g.set(x, 0, 'g')
    g.rect(1, 1, 5, 1, 'g'); g.set(3, 1, 'R'); g.rect(2, 2, 4, 3, 'g'); g.set(3, 2, 'E'); g.set(3, 4, 'G'); g.rect(2, 5, 4, 5, 'G'); g.set(3, 18, 'R')
    return g


def lance():
    g = Grid(9, 40)
    for y in range(0, 40):
        half = min(4, y // 7)
        for x in range(4 - half, 5 + half):
            g.set(x, y, 'S' if x == 4 - half else ('d' if x == 4 + half else 's'))
        if y >= 28: break
    g.rect(1, 29, 7, 29, 'g'); g.rect(2, 30, 6, 31, 'R'); g.rect(1, 32, 7, 32, 'g')
    for y in range(33, 40): g.set(4, y, 'h' if y % 2 else 'H')
    return g


def katana_like_falchion():
    g = Grid(9, 22)
    for y in range(0, 15):
        w = 3 if y > 4 else 2
        x0 = 3
        g.set(x0, y, 'S'); g.set(x0 + 1, y, 's')
        if y > 2: g.set(x0 + 2, y, 's')
        if y > 6: g.set(x0 + 3, y, 'd')
    g.rect(1, 15, 7, 15, 'g'); g.set(1, 15, 'G'); g.set(7, 15, 'G'); g.set(4, 15, 'E')
    for y in range(16, 20): g.set(4, y, 'h' if y % 2 == 0 else 'H')
    g.rect(3, 20, 5, 20, 'g'); g.set(4, 21, 'G')
    return g


SPRITES = [
    ('dagger', 'Dague', lambda: sword(5, 5, 2, 5, 2)),
    ('shortsword', 'Épée courte', lambda: sword(7, 8, 3, 5, 2)),
    ('sword', 'Épée', lambda: sword(7, 12, 3, 7, 3, gem=True)),
    ('falchion', 'Fauchon', katana_like_falchion),
    ('longsword', 'Épée longue', lambda: sword(9, 17, 3, 9, 5, fuller=True)),
    ('claymore', 'Claymore', lambda: sword(11, 21, 4, 11, 6, fuller=True, gem=True, drop=True)),
    ('sabre', 'Sabre', sabre),
    ('rapier', 'Rapière', rapier),
    ('hatchet', 'Hachette', hatchet),
    ('battleaxe', "Hache d'armes", battleaxe),
    ('doubleaxe', 'Hache double', doubleaxe),
    ('mace', 'Masse', mace),
    ('flail', "Fléau d'armes", flail),
    ('warhammer', 'Marteau de guerre', warhammer),
    ('spear', 'Lance', spear),
    ('trident', 'Trident', trident),
    ('halberd', 'Hallebarde', halberd),
    ('lance', 'Lance de joute', lance),
    ('shortbow', 'Arc court', lambda: bow(22)),
    ('longbow', 'Arc long', lambda: bow(32)),
    ('crossbow', 'Arbalète', crossbow),
    ('staff', 'Bâton de mage', staff),
    ('sceptre', 'Sceptre royal', sceptre),
]
GRIP = dict(dagger=2.5, shortsword=3, sword=3.5, falchion=3.5, longsword=5, claymore=6, sabre=3, rapier=3.5, hatchet=3, battleaxe=4,
            doubleaxe=4, mace=3, flail=3, warhammer=4, spear=12, trident=12, halberd=13, lance=4, shortbow=11, longbow=16, crossbow=5,
            staff=11, sceptre=6)
SPR = {k: f for k, _, f in SPRITES}


def draw_grid(img, g, x0, y0, s, pal=None):
    d = ImageDraw.Draw(img)
    for y in range(g.H):
        for x in range(g.W):
            ch = g.c[y][x]
            if ch == '.':
                continue
            col = (pal or {}).get(ch) or PAL.get(ch)
            if col is None:
                continue
            c = rgb(col) if isinstance(col, str) else col
            d.rectangle([x0 + x * s, y0 + y * s, x0 + (x + 1) * s - 1, y0 + (y + 1) * s - 1], fill=c)


def sheet_weapons():
    s = 8
    items = [(k, n, outline(f())) for k, n, f in SPRITES]
    rows = [items[0:8], items[8:14], items[14:23]]
    titles = ['Épées', 'Haches et armes contondantes', "Armes d'hast, arcs, armes de mage"]
    imgs = []
    for title, row in zip(titles, rows):
        maxh = max(g.H for _, _, g in row)
        colw = max(max(g.W for _, _, g in row) * s + 40, 150)
        W = len(row) * colw + 40
        Hh = maxh * s + 120
        im = Image.new('RGB', (W, Hh), BG)
        d = ImageDraw.Draw(im)
        d.text((20, 14), title, font=FONTB, fill=(42, 38, 34))
        for i, (k, n, g) in enumerate(row):
            cx = 20 + i * colw + colw // 2
            draw_grid(im, g, cx - g.W * s // 2, 60 + (maxh - g.H) * s, s)
            tw = d.textlength(n, font=FONT)
            d.text((cx - tw / 2, 60 + maxh * s + 16), n, font=FONT, fill=(42, 38, 34))
        imgs.append(im)
    for k, im in enumerate(imgs):
        im.save(OUT + f'armes-{k + 1}.png')


# SHIELDS
TOWER = ['................', '..a.a.a..a.a.a..', '..aaaaa..aaaaa..', '...aaa....aaa...', '...aaa....aaa...', '...aaaaaaaaaa...',
         '...aaaaaaaaaa...', '...aaba..abaa...', '...aaaaaaaaaa...', '...aaaabbaaaa...', '...aaabbbbaaa...', '...aaabbbbaaa...',
         '...aaabbbbaaa...', '..aaaaaaaaaaaa..', '................', '................']
WOLF = ['................', '...a........a...', '...aa......aa...', '...aaa....aaa...', '...aaaaaaaaaa...', '..aaaaaaaaaaaa..',
        '..aaba.aa.abaa..', '..aaaaaaaaaaaa..', '...aaaaaaaaaa...', '....aaaaaaaa....', '.....aabbaa.....', '.....aaaaaa.....',
        '......aaaa......', '................', '................', '................']
STAR = ['................', '.......aa.......', '.......aa.......', '......aaaa......', '..aaaaaaaaaaaa..', '...aaaaaaaaaa...',
        '....aaaaaaaa....', '.....aaaaaa.....', '....aaaaaaaa....', '....aaa..aaa....', '...aa......aa...', '..a..........a..',
        '................', '................', '................', '................']
PATS = dict(plain=lambda x, y, W, H: False, pale=lambda x, y, W, H: abs(x - (W - 1) / 2) < 1.6,
            chevron=lambda x, y, W, H: 6 <= y - int(abs(x - (W - 1) / 2)) <= 8, quarter=lambda x, y, W, H: (x < W / 2) == (y < H / 2),
            fess=lambda x, y, W, H: abs(y - H / 2) < 2, bend=lambda x, y, W, H: abs(x - y) < 2)


def shield(shape, pat, logo):
    W, H = 14, 18
    g = Grid(W, H)

    def inside(x, y):
        if shape == 'round':
            dx, dy = x - (W - 1) / 2, y - (H - 1) / 2 + 0.5
            return dx * dx / 49 + dy * dy / 64 <= 1
        if shape == 'kite':
            if y < 10: return True
            return abs(x - (W - 1) / 2) <= (W - 1) / 2 * (1 - (y - 10) / 8.5)
        if y < 13: return True
        return abs(x - (W - 1) / 2) <= (W - 1) / 2 * (1 - (y - 13) / 6)
    for y in range(H):
        for x in range(W):
            if inside(x, y):
                g.set(x, y, 'B' if PATS[pat](x, y, W, H) else 'A')
    rim = []
    for y in range(H):
        for x in range(W):
            if g.c[y][x] == '.': continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if not (0 <= xx < W and 0 <= yy < H) or g.c[yy][xx] == '.':
                    rim.append((x, y)); break
    for k, (x, y) in enumerate(rim):
        g.set(x, y, 'S' if k % 5 == 0 else 'i')
    if logo:
        ox, oy = (W - 8) // 2, 4 if shape == 'round' else 3
        for j in range(0, 16, 2):
            for i in range(0, 16, 2):
                ch = logo[j][i]
                if ch != '.': g.set(ox + i // 2, oy + j // 2, 'L' if ch == 'a' else 'K')
    if shape == 'round': g.set(W // 2, H // 2, 'S')
    return g


FACTIONS = [
    dict(name='Blue Towers', A='2a4aa8', B='e8e2cc', L='eac344', K='3a2a1c', logo=TOWER),
    dict(name='Red Wolves', A='a3202a', B='2a2830', L='e8e2cc', K='2a2830', logo=WOLF),
    dict(name='Green Stars', A='2f7a3a', B='eac344', L='f2f0e8', K='1e3a20', logo=STAR),
]


def sheet_shields():
    s = 10
    shapes = [('heater', 'chevron', 'Bouclier'), ('kite', 'pale', 'Bouclier long'), ('round', 'plain', 'Rondache')]
    W = len(shapes) * 3 * 180 // 3 * 3
    im = Image.new('RGB', (3 * 3 * 170 + 40, 2 * 0 + 360), BG)
    d = ImageDraw.Draw(im)
    d.text((20, 14), 'Boucliers aux couleurs et au logo de la faction', font=FONTB, fill=(42, 38, 34))
    k = 0
    for fi, fac in enumerate(FACTIONS):
        for shp, pat, label in shapes:
            g = outline(shield(shp, pat if fi != 1 else 'bend', fac['logo']))
            x0 = 20 + k * 170 + (170 - g.W * s) // 2
            draw_grid(im, g, x0, 70, s, dict(A=fac['A'], B=fac['B'], L=fac['L'], K=fac['K']))
            tw = d.textlength(label, font=FONT)
            d.text((20 + k * 170 + 85 - tw / 2, 70 + g.H * s + 10), label, font=FONT, fill=(42, 38, 34))
            k += 1
        tw = d.textlength(fac['name'], font=FONT)
        d.text((20 + (k - 2) * 170 + 85 - tw / 2, 320), fac['name'], font=FONT, fill=(110, 90, 60))
    im.save(OUT + 'boucliers.png')


# CHARACTER (front / back), 16 x 32 px + armour layers
def char_layers(c, back=False):
    """Returns a 16 x 32 grid of RGB tuples or None."""
    W, H = 16, 32
    px = [[None] * W for _ in range(H)]
    skin, hair = rgb(c['skin']), rgb(c['hair'])
    shirt, pants, boots = rgb(c['shirt']), rgb(c['pants']), rgb(c['boots'])
    dk = lambda col, k: tuple(int(v * k) for v in col)
    lt = lambda col, k: tuple(int(v + (255 - v) * k) for v in col)
    # head 4..11, 0..7
    for y in range(8):
        for x in range(8):
            col = skin
            if back:
                if y <= 5: col = hair
            else:
                if y == 0 or (y == 1 and (x <= 1 or x >= 6)): col = hair
                if y == 3 and x in (1, 2, 5, 6): col = dk(hair, 0.8)
                if y == 4 and x in (1, 6): col = (244, 241, 234)
                if y == 4 and x in (2, 5): col = rgb(c.get('eyes', '3a2a1e'))
                if y == 5 and x in (3, 4): col = dk(skin, 0.86)
                if c.get('beard') and y >= 6: col = rgb(c['beard'])
                if y == 6 and x in (3, 4): col = (140, 70, 60)
            px[y][4 + x] = col
    # torso 4..11, 8..19
    for y in range(12):
        for x in range(8):
            col = shirt
            if x in (0, 7): col = dk(shirt, 0.85)
            if not back and y == 0 and x in (3, 4): col = skin
            px[8 + y][4 + x] = col
    # arms 0..3 and 12..15, 8..19
    for y in range(12):
        for x in range(4):
            col = shirt if y < 8 else skin
            px[8 + y][x] = col
            px[8 + y][12 + x] = col
    # legs 4..7, 8..11 rows 20..31
    for y in range(12):
        for x in range(8):
            col = pants if y < 7 else (lt(boots, 0.15) if y == 7 else (dk(boots, 0.55) if y == 11 else boots))
            px[20 + y][4 + x] = col
    A = c.get('armor')
    if A:
        B, L, D, X = rgb(A['base']), rgb(A['light']), rgb(A['dark']), rgb(A.get('extra', A['dark']))
        pt = A['pat']

        def pat(x, y, w):
            if pt == 'quilt': return D if (x + y) % 3 == 0 or (x - y) % 3 == 0 else B
            if pt == 'chain': return L if (x + y) % 2 == 0 else D
            if pt == 'scale':
                band = y // 2; on = (x + band) % 2 == 0
                return (D if on else B) if y % 2 == 1 else (L if on else B)
            if pt in ('leather', 'studs', 'brig'):
                if pt in ('studs', 'brig') and x % 2 == 1 and y % 3 == 1: return X
                if y % 4 == 3 and x % 2 == 0 and pt != 'brig': return L
                if x in (0, w - 1): return D
                return B
            if pt == 'lamellar':
                return D if y % 2 == 1 else (L if x % 2 == 0 else B)
            if x in (0, w - 1): return D
            if x == 1: return L
            return B
        for y in range(12):
            for x in range(8):
                if not back and y == 0 and x in (3, 4): continue
                col = pat(x, y, 8)
                if pt == 'plate':
                    if y in (8, 10): col = D
                    if y in (9, 11) and x in (1, 6): col = X
                    if not back and y == 4 and x in (3, 4): col = L
                px[8 + y][4 + x] = col
        for y in range(12):
            for x in range(4):
                if y <= 3:
                    col = (D if y == 3 else (L if y == 0 else B)) if pt in ('plate', 'scale', 'lamellar') else pat(x, y, 4)
                elif y <= 9:
                    col = pat(x, y, 4)
                elif A.get('gauntlet'):
                    col = D if y == 10 else B
                else:
                    continue
                px[8 + y][x] = col; px[8 + y][12 + x] = col
        for y in range(12):
            for x in range(4):
                if y >= 8:
                    if not A.get('sabaton'): continue
                    col = L if y == 8 else (D if y == 11 else B)
                else:
                    col = pat(x, y, 4)
                    if pt == 'plate' and y == 3 and not back: col = L
                px[20 + y][4 + x] = col; px[20 + y][8 + x] = col
    T = c.get('tabard')
    if T:
        tp, ts = rgb(T['p']), rgb(T['s'])
        for y in range(12):
            for x in range(1, 7):
                col = tp
                if y == 0: col = dk(tp, 0.7)
                if x in (1, 6): col = dk(tp, 0.78)
                if y == 11: col = ts
                px[8 + y][4 + x] = col
        if T.get('logo') and not back:
            for j in range(0, 16, 2):
                for i in range(0, 16, 2):
                    ch = T['logo'][j][i]
                    if ch != '.' and 2 <= i // 2 + 0 <= 9:
                        xx, yy = 4 + i // 2, 9 + j // 2
                        if 5 <= xx <= 10: px[yy][xx] = rgb(T['L']) if ch == 'a' else rgb(T['K'])
    Hm = c.get('helm')
    if Hm:
        HB, HL, HD = rgb(Hm['base']), rgb(Hm['light']), rgb(Hm['dark'])
        kind = Hm['kind']
        for y in range(8):
            for x in range(8):
                col = None
                if back:
                    col = HB if kind not in ('cap', 'kettle') else (HB if y <= 2 else None)
                    if kind == 'coif': col = HL if (x + y) % 2 == 0 else HD
                elif kind == 'coif':
                    col = None if (1 <= x <= 6 and y >= 2) else (HL if (x + y) % 2 == 0 else HD)
                elif kind in ('cap', 'kettle'):
                    col = (HD if y == 1 else HB) if y <= 1 else None
                elif kind == 'greathelm':
                    col = HB
                    if y == 3 and x not in (3, 4): col = (21, 20, 26)
                    elif x in (3, 4): col = HL
                    if y == 6 and x in (5, 6): col = (21, 20, 26)
                elif kind == 'sallet':
                    col = HB if y <= 2 else ((21, 20, 26) if y == 3 and 0 < x < 7 else (HB if y == 3 else None))
                elif kind == 'barbute':
                    col = None if ((x in (3, 4) and y >= 3) or (y == 3 and 1 <= x <= 6)) else (HL if y == 0 else HB)
                elif kind == 'nasal':
                    col = HB if y <= 1 else (HB if (x in (3, 4) and y <= 5) or (x in (0, 7) and y <= 6) else None)
                if col: px[y][4 + x] = col
    return px


def place(canvas, px, ox, oy, s):
    d = ImageDraw.Draw(canvas)
    for y, row in enumerate(px):
        for x, col in enumerate(row):
            if col: d.rectangle([ox + x * s, oy + y * s, ox + (x + 1) * s - 1, oy + (y + 1) * s - 1], fill=col)


def draw_char(im, c, ox, oy, s, back=False, hand=None, shield_arm=None, hip=None, onback=None, label=None, sub=None):
    """ox, oy: top-left of the 16 x 32 body. hand: weapon held in the viewer-left hand; shield_arm: shield on the viewer-right arm;
    hip: sheathed weapon at the left hip; onback: shield or weapon on the back (back view)."""
    if back and onback == 'shield-under':
        pass
    if hip and not back:
        g = outline(SPR[hip]())
        # sheathed: point down along the viewer-right leg, scabbard dark leather
        rot = Grid(g.W, g.H)
        rot.c = [row[:] for row in reversed(g.c)]
        sc = {k: v for k, v in PAL.items()}
        for k in 'Ssd': sc[k] = '4a3020' if k != 'S' else '6a4428'
        draw_grid(im, rot, ox + 12 * s, oy + 14 * s, s, sc)
    place(im, char_layers(c, back), ox, oy, s)
    if back and onback:
        if isinstance(onback, tuple):
            fac, shp = onback
            g = outline(shield(shp, 'chevron', fac['logo']))
            draw_grid(im, g, ox + 8 * s - g.W * s // 2, oy + 8 * s, s, dict(A=fac['A'], B=fac['B'], L=fac['L'], K=fac['K']))
        else:
            g = outline(SPR[onback]())
            draw_grid(im, g, ox + 8 * s - g.W * s // 2, oy + 2 * s, s)
    if hand:
        g = outline(SPR[hand]())
        gy = GRIP.get(hand, 4)
        # the hand closes around the grip; hands are rows 16..19 of the viewer-left arm (x 0..3)
        hx_, hy_ = ox + 2 * s, oy + 18 * s
        draw_grid(im, g, hx_ - g.W * s // 2, int(hy_ - (g.H - 1 - gy) * s), s)
        place(im, [[c and rgb(c['skin']) if (c.get('armor') is None or not c['armor'].get('gauntlet')) else rgb(c['armor']['base'])] * 4] * 2, ox, oy + 17 * s, s)
    if shield_arm:
        fac, shp, pat = shield_arm
        g = outline(shield(shp, pat, fac['logo']))
        draw_grid(im, g, ox + 14 * s - g.W * s // 2, oy + 9 * s, s, dict(A=fac['A'], B=fac['B'], L=fac['L'], K=fac['K']))
    d = ImageDraw.Draw(im)
    if label:
        tw = d.textlength(label, font=FONT)
        d.text((ox + 8 * s - tw / 2, oy + 34 * s), label, font=FONT, fill=(42, 38, 34))
    if sub:
        for k, line in enumerate(sub.split('\n')):
            tw = d.textlength(line, font=FONT)
            d.text((ox + 8 * s - tw / 2, oy + 34 * s + 26 + k * 24), line, font=FONT, fill=(110, 90, 60))


BASE = dict(skin='e0b48f', hair='5a3a22', shirt='4a4038', pants='3a3a40', boots='3a2a20')
IRON = dict(base='8b929c', light='b8c0c8', dark='5d636c')
ARMORS = [
    ('Gambison', dict(pat='quilt', base='d8ccae', light='e8dcc0', dark='a8987a'), None),
    ('Cuir', dict(pat='leather', base='7a5232', light='9a7048', dark='4a2e1a'), dict(kind='cap', base='7a5232', light='9a7048', dark='4a2e1a')),
    ('Cuir clouté', dict(pat='studs', base='6a4428', light='8a6040', dark='3e2814', extra='c8ced6'), dict(kind='cap', base='6a4428', light='8a6040', dark='3e2814')),
    ('Brigandine', dict(pat='brig', base='8a2a2a', light='a83a3a', dark='5a1a1a', extra='eac344'), dict(kind='kettle', **IRON)),
    ('Cotte de mailles', dict(pat='chain', base='7a7f88', light='9aa0a8', dark='5f666f'), dict(kind='coif', base='7a7f88', light='9aa0a8', dark='5f666f')),
    ('Écailles', dict(pat='scale', base='7d848e', light='a9b1bb', dark='4f555d'), dict(kind='nasal', **IRON)),
    ('Lamellaire', dict(pat='lamellar', base='a07a3a', light='c89a50', dark='6a4a20'), dict(kind='nasal', base='a07a3a', light='c89a50', dark='6a4a20')),
    ('Plates de fer', dict(pat='plate', base='8b929c', light='b8c0c8', dark='5d636c', extra='3a3f46', gauntlet=True, sabaton=True), dict(kind='kettle', **IRON)),
    ("Plates d'acier", dict(pat='plate', base='a8b0ba', light='dfe5ec', dark='6f7781', extra='3a3f46', gauntlet=True, sabaton=True), dict(kind='sallet', base='a8b0ba', light='dfe5ec', dark='6f7781')),
    ('Plates de bronze', dict(pat='plate', base='b0763a', light='d89a58', dark='7a4a20', extra='3a2a1c', gauntlet=True, sabaton=True), dict(kind='barbute', base='b0763a', light='d89a58', dark='7a4a20')),
    ('Armure blanche', dict(pat='plate', base='e8e8ea', light='ffffff', dark='a8acb4', extra='a3202a', gauntlet=True, sabaton=True), dict(kind='greathelm', base='e8e8ea', light='ffffff', dark='a8acb4')),
    ("Armure d'or", dict(pat='plate', base='d4af37', light='f0d878', dark='9a7a20', extra='a3202a', gauntlet=True, sabaton=True), dict(kind='greathelm', base='d4af37', light='f0d878', dark='9a7a20')),
    ('Armure noire', dict(pat='plate', base='3a3a42', light='5a5a66', dark='1e1c22', extra='8a2a2a', gauntlet=True, sabaton=True), dict(kind='barbute', base='3a3a42', light='5a5a66', dark='1e1c22')),
    ('Armure elfique', dict(pat='scale', base='5aa8a0', light='9ad8cc', dark='2a6a64'), dict(kind='sallet', base='5aa8a0', light='9ad8cc', dark='2a6a64')),
    ('Armure de dragon', dict(pat='scale', base='a3202a', light='d8483a', dark='4a1014', extra='eac344'), dict(kind='greathelm', base='4a1014', light='a3202a', dark='2a0a0c')),
]


def sheet_armors():
    s = 9
    per = 5
    rows = [ARMORS[i:i + per] for i in range(0, len(ARMORS), per)]
    cw = 16 * s + 70
    for r, row in enumerate(rows):
        im = Image.new('RGB', (per * cw + 40, 34 * s + 100), BG)
        for k, (name, arm, helm) in enumerate(row):
            c = dict(BASE, armor=arm, helm=helm)
            draw_char(im, c, 20 + k * cw + 35, 20, s, label=name)
        im.save(OUT + f'armures-{r + 1}.png')


def sheet_equip():
    s = 9
    fac = FACTIONS[0]
    knight = dict(BASE, armor=dict(pat='chain', base='7a7f88', light='9aa0a8', dark='5f666f'),
                  tabard=dict(p=fac['A'], s=fac['B'], logo=fac['logo'], L=fac['L'], K=fac['K']), helm=dict(kind='nasal', **IRON))
    cw = 16 * s + 110
    im = Image.new('RGB', (5 * cw + 40, 34 * s + 235), BG)
    draw_char(im, knight, 20 + 0 * cw + 55, 125, s, hip='sword', label='Rangé (face)', sub='épée au fourreau\nà la hanche')
    draw_char(im, knight, 20 + 1 * cw + 55, 125, s, back=True, onback=(fac, 'heater'), label='Rangé (dos)', sub='bouclier dans le dos')
    draw_char(im, knight, 20 + 2 * cw + 55, 125, s, hand='sword', shield_arm=(fac, 'heater', 'chevron'), label='Équipé', sub='épée en main\nbouclier au bras')
    draw_char(im, knight, 20 + 3 * cw + 55, 125, s, hand='claymore', label='Deux mains', sub='pas de bouclier')
    archer = dict(BASE, armor=dict(pat='leather', base='7a5232', light='9a7048', dark='4a2e1a'), helm=dict(kind='cap', base='3f7a3a', light='5a9a50', dark='2a5a2a'))
    draw_char(im, archer, 20 + 4 * cw + 55, 125, s, hand='longbow', label='Arc', sub='touche 1, 2, 3\npour changer')
    d = ImageDraw.Draw(im)
    d.text((20, 8), 'Équiper et ranger : la même arme se porte rangée ou en main', font=FONTB, fill=(42, 38, 34))
    im.save(OUT + 'equipement.png')


if __name__ == '__main__':
    import os
    os.makedirs(OUT, exist_ok=True)
    sheet_weapons()
    sheet_shields()
    sheet_armors()
    sheet_equip()
    print('ok')
