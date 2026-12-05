#!/usr/bin/env python3
# The pixel icon set of the heroes' game: 16 x 16, one dark outline, 3 or 4 colours each, from one shared palette.
# Each icon is drawn here as ASCII art (letters of PAL, "." = nothing) or with a few primitives; the outline is added by outline().
import math
PAL = {
    'k': '1b1626',  # outline
    'w': 'f6f2e6', 's': 'c3cad8', 'S': '7c88a3', 'd': '3d4254',
    'g': 'f2c95c', 'G': 'b98228', 'y': 'fff08a',
    'r': 'e5503f', 'R': '9a2c2c', 'o': 'f58a2e', 'm': 'f28ab4',
    'b': '4f8cf0', 'B': '2c4fa6', 'c': '8fe0f5',
    'n': '74d15a', 'N': '3a8a3c',
    'p': 'b678f2', 'P': '6b3bb3',
    't': 'c58f55', 'T': '7b4f2c', 'f': 'f3c79a',
}
ICONS = {}
ORDER = []
class Cv:
    def __init__(s): s.g = [['.'] * 16 for _ in range(16)]
    def P(s, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < 16 and 0 <= y < 16: s.g[y][x] = c
    def R(s, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1): s.P(x, y, c)
    def H(s, x0, x1, y, c): s.R(x0, y, x1, y, c)
    def V(s, x, y0, y1, c): s.R(x, y0, x, y1, c)
    def L(s, x0, y0, x1, y1, c, th=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
        for i in range(n + 1):
            t = i / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for a in range(th):
                for b in range(th): s.P(math.floor(x + 0.5) + a, math.floor(y + 0.5) + b, c)
    def D(s, cx, cy, r, c):
        for y in range(16):
            for x in range(16):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r: s.P(x, y, c)
    def RG(s, cx, cy, r, th, c, a0=0, a1=360):
        for y in range(16):
            for x in range(16):
                d = math.hypot(x - cx, y - cy)
                if r - th < d <= r:
                    a = math.degrees(math.atan2(y - cy, x - cx)) % 360
                    if (a0 <= a <= a1) or (a0 <= a + 360 <= a1) or (a0 <= a - 360 <= a1): s.P(x, y, c)
    def A(s, art, ox=None, oy=None, over=True):
        rows = [r for r in art.strip('\n').split('\n')]
        w = max(len(r) for r in rows)
        assert w <= 16 and len(rows) <= 16, (w, len(rows))
        # centred on its filled box unless a place is given
        xs = [x for r in rows for x, ch in enumerate(r) if ch != '.']
        ys = [y for y, r in enumerate(rows) if r.strip('.')]
        if ox is None: ox = (16 - (max(xs) - min(xs) + 1)) // 2 - min(xs)
        if oy is None: oy = (16 - (max(ys) - min(ys) + 1)) // 2 - min(ys)
        for y, r in enumerate(rows):
            for x, ch in enumerate(r):
                if ch != '.': assert ch in PAL, ch; s.P(x + ox, y + oy, ch)
        return s
    def clear(s, x0, y0, x1, y1): s.R(x0, y0, x1, y1, '.')
    def outline(s):
        g = s.g
        o = [r[:] for r in g]
        for y in range(16):
            for x in range(16):
                if g[y][x] == '.':
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < 16 and 0 <= yy < 16 and g[yy][xx] not in '.k': o[y][x] = 'k'; break
        s.g = o
        return s
    def rows(s): return [''.join(r) for r in s.g]
def badge(c, kind):
    # a small mark in the lower right corner, on a dark tile of its own
    c.outline()
    c.R(8, 8, 15, 15, 'k')
    if kind == 'plus': c.R(11, 9, 12, 14, 'n'); c.R(9, 11, 14, 12, 'n'); c.P(11, 9, 'w')
    elif kind == 'up': c.R(11, 9, 12, 14, 'y'); c.H(10, 13, 10, 'y'); c.H(9, 14, 11, 'y')
    return c
def add(name, c):
    assert name not in ICONS, name
    if isinstance(c, str): c = Cv().A(c)
    c.outline()
    ICONS[name] = c.rows(); ORDER.append(name)
def art(name, a, b=None):
    c = Cv().A(a)
    if b: badge(c, b)
    add(name, c)
def alias(name, of): ICONS[name] = ICONS[of]; ORDER.append(name)

# ============================== things everyone knows ==============================
HEART = """
.rrrr....rrrr.
rrwwrr..rrrrrr
rwwrrrrrrrrrrr
rwrrrrrrrrrrrr
rrrrrrrrrrrrrR
rrrrrrrrrrrrrR
.rrrrrrrrrrrR.
..rrrrrrrrrR..
...rrrrrrrR...
....rrrrrR....
.....rrrR.....
......rR......
"""
art('heart', HEART)
c = Cv(); c.D(7.5, 7.5, 6.6, 'g'); c.RG(7.5, 7.5, 6.6, 1.3, 'G', 300, 500); c.RG(7.5, 7.5, 6.6, 1.3, 'y', 150, 280)
c.R(7, 4, 8, 11, 'G'); c.H(6, 9, 4, 'G'); c.H(6, 9, 11, 'G'); add('coin', c)
art('skull', """
...wwwwwwww...
..wwwwwwwwww..
.wwwwwwwwwwww.
.wwwwwwwwwwws.
.wwddwwwwddws.
.wdddwwwwddds.
.wdddwwwwddds.
.wwddwddwddws.
..wwwwddwwws..
...wwwwwwws...
...wdwdwdws...
...wwwwwwss...
....sdsdss....
""")
art('castle', """
.......T......
.......Tbbb...
.......Tbbb...
.ss.ss.T.ss.ss
.ss.ss.s.ss.ss
.ssssssssssssS
.sSsssssssSssS
.ssssssssssssS
.sssssTTTssssS
.ssssTtttTsssS
.ssssTtttTsssS
.SSSSTtttTSSSS
""")
art('lock', """
....ssssss....
...sss..sss...
..ss......ss..
..ss......ss..
..ss......ss..
.gggggggggggg.
.gyyggggggggG.
.ggggddggggGG.
.ggggddggggGG.
.gggggdgggggG.
.gggggdggggGG.
.ggggggggggGG.
.GGGGGGGGGGGG.
""")
art('star', """
......yy......
......yy......
.....yyyy.....
.....yyyy.....
yyyyyyyyyyyyyy
.yyywyyyyyyyg.
..yyyyyyyygg..
...yyyyyygg...
...yyyyyygg...
..yyyyggyygg..
..yyyg..gygg..
.yyg......gg..
.yg........g..
""")
art('arrow', """
.......g......
.......gg.....
.......ggg....
ggggggggggg...
gyyyyyyyyggg..
ggggggggggggg.
gggggggggggG..
GGGGGGGGGGG...
.......GGG....
.......GG.....
.......G......
""")
c = Cv(); c.D(7.5, 7.5, 6.6, 'S'); c.D(7.5, 7.5, 5.2, 'w'); c.R(7, 3, 8, 8, 'd'); c.H(8, 11, 8, 'r'); c.H(8, 11, 7, 'r'); c.P(7, 2, 'd'); c.P(8, 2, 'd'); add('clock', c)
SWORD = """
...........sww
..........swws
.........swwS.
........swwS..
.......swwS...
......swwS....
.g...swwS.....
.gg.swwS......
..ggwwS.......
..GggS........
..tGgg........
.tT..Gg.......
tT............
"""
art('sword', SWORD)
art('zombie', """
..NNNNNNNNNN..
.NnnnnnnnnnnN.
.nnnnnnnnnnnN.
.nddnnnnnddnN.
.ndrnnnnndrnN.
.nnnnnnnnnnnN.
.nnnnnddnnnnN.
.nnnnnnnnnnnN.
.nnddddddddnN.
.nndwdwdwddnN.
..nnnnnnnnnN..
...NNNNNNNN...
""")
c = Cv(); c.R(6, 2, 9, 13, 'n'); c.R(2, 6, 13, 9, 'n'); c.V(9, 10, 13, 'N'); c.H(2, 13, 9, 'N'); c.V(9, 2, 5, 'N'); c.P(6, 2, 'w'); c.P(7, 3, 'w'); c.P(3, 6, 'w'); add('plus', c)

# ============================== the ten classes ==============================
art('knight', """
.....rrrr.....
....rrrrrr....
...ssssssss...
..sswwwwwwsS..
..swssssssSS..
..sssssssssS..
..sddddsdddS..
..sssssssssS..
..ssssdsssSS..
..ssssdsssSS..
..ssssdsssSS..
...sssdssSS...
....sssSSS....
""")
art('archer', """
....TTt.......
...Tt..w......
..Tt....w.....
.Tt......w....
.Tt.......w...
Tt.........w..
TtSSSSSSSSSwss
TtSSSSSSSSSwss
Tt.........w..
.Tt.......w...
.Tt......w....
..Tt....w.....
...Tt..w......
....TTt.......
""")
art('spearman', """
...........sw.
..........sww.
.........swws.
........swws..
.......ttss...
......tT.rr...
.....tT.rrrr..
....tT..rrr...
...tT....r....
..tT..........
.tT...........
tT............
T.............
""")
art('bannerman', """
.gg...........
.TTbbbbbbbbbb.
.TTbbbbbbbbbB.
.TTbbggggbbbB.
.TTbggggggbbB.
.TTbbggggbbbB.
.TTbbbbbbbbbB.
.TTbbbbBbbbbB.
.TTbbB...BbbB.
.TTB.......BB.
.TT...........
.TT...........
.TT...........
.TT...........
""")
c = Cv(); c.D(7.5, 7.5, 5.2, 's')
for a in range(0, 360, 45):
    x, y = 7.5 + math.cos(math.radians(a)) * 5.6, 7.5 + math.sin(math.radians(a)) * 5.6
    c.R(int(x), int(y), int(x) + 1, int(y) + 1, 's')
c.RG(7.5, 7.5, 5.2, 1.2, 'S', 330, 480); c.D(7.5, 7.5, 2.2, 'd'); c.P(5, 4, 'w'); c.P(4, 5, 'w'); c.P(5, 5, 'w'); add('engineer', c)
art('captain', """
......gg......
.....gggg.....
....ggyygg....
...ggy..ygg...
..ggy.gg.ygg..
.gG..gggg..gG.
....ggyygg....
...ggy..ygg...
..ggy.gg.ygg..
.gG..gggg..gG.
....ggGGgg....
...ggG..Ggg...
..gG......Gg..
""")
art('mage', """
.......pp.....
......pppP....
.....ppppP....
.....pppPP....
....ppyppP....
....pyyypPP...
...pppyppPP...
...ppppppPP...
..ggggggggGG..
..ggyyggggGG..
.pppppppppPPP.
pppppppppppPPP
.PPPPPPPPPPPP.
""")
art('priest', """
.bbbbbbbbbbb..
.bgbbbbbbbgBw.
.bbbbbybbbbBw.
.bbbbyyybbbBw.
.bbyyyyyyybBw.
.bbbyyyyybbBw.
.bbbbyyybbbBw.
.bbbbyyybbbBw.
.bbbbbybbbbBw.
.bgbbbbbbbgBw.
.bBBBBBBBBBBw.
.BBBBBBBBBBBs.
..wwwwwwwwwss.
""")
art('king', """
.g....gg....g.
.gg..gggg..gg.
.gy..gyyg..yg.
.ggg.gggg.ggg.
.gggggggggggg.
.gygggggggggG.
.gggggggggggG.
.grggbbggrggG.
.grggbbggrggG.
.gggggggggggG.
.GGGGGGGGGGGG.
""")
art('dragon', """
..........N.N.
.........NnNn.
....nnnnnnnnn.
..nnnnnnnnnnn.
.nnnnnnyynnnnN
nnnnnnnydnnnnN
ndnnnnnnnnnnnN
nnnnnnnnnnnnN.
wnwnwnnnnnnN..
.rrrrrrnnnN...
wrwrwrnnnnN...
nnnnnnnnnnN...
.NNNNNNNNN....
""")

# ============================== the four stations ==============================
art('armoury', """
..........sss.
.........swSs.
....tt..sssS..
.....tTsS.....
......tT......
.......tT.....
.sssssssssss..
SswwsssssssSS.
.SSSSSSSSSS...
...SSSSSS.....
....SSSS......
...SSSSSS.....
..SSSSSSSSd...
..dddddddddd..
""")
c = Cv(); c.D(7.5, 7.5, 6.6, 'd')
c.RG(7.5, 7.5, 6.6, 2.4, 'r', 210, 330); c.RG(7.5, 7.5, 6.6, 2.4, 'n', 330, 450); c.RG(7.5, 7.5, 6.6, 2.4, 'b', 90, 210)
c.D(7.5, 7.5, 2.0, 'g'); c.P(7, 7, 'y')
for a in (270, 30, 150):
    x, y = 7.5 + math.cos(math.radians(a)) * 3.6, 7.5 + math.sin(math.radians(a)) * 3.6
    c.P(x, y, 'w')
add('wheel', c)
art('wardrobe', """
......SS......
.....S..S.....
.......S......
...bbbggbbb...
.bbbbbggbbbbb.
bbbbbbggbbbbbB
bbb.bbggbbB.bB
.b..bbggbbB.B.
....bbggbbB...
....bbggbbB...
....bbggbbB...
....bbggbbB...
....ggggggG...
""")
art('pass', """
..TTTTTTTTTT..
.TttttggttttT.
.TttttggttttT.
.TttttggttttT.
TTTTTGGGGTTTTT
ggggggyygggggG
TTTTTgyygTTTTT
.TtttGggGtttT.
.TttttttttttT.
.TttttttttttT.
.TTTTTTTTTTTT.
""")

# ============================== the 32 abilities ==============================
SHIELD = """
.bbbbbbbbbbbb.
.bwwbbbbbbbbB.
.bwbbbggbbbbB.
.bbbbggggbbbB.
.bbbggggggbbB.
.bbbggggggbbB.
.bbbbggggbbbB.
.bbbbbggbbbBB.
..bbbbbbbbbB..
..bbbbbbbbBB..
...bbbbbbBB...
....bbbbBB....
.....bBBB.....
"""
art('guard', SHIELD)
art('taunt', """
..wwwwwwwwww..
.wwwwwwwwwwww.
.wwwwwrrwwwws.
.wwwwwrrwwwws.
.wwwwwrrwwwws.
.wwwwwrrwwwws.
.wwwwwwwwwwws.
.wwwwwrrwwwws.
.wwwwwwwwwwss.
..wwwwsssss...
...wwws.......
...wws........
...ws.........
""")
art('charge', """
..o.....o.....
..oo....oo....
y.ooo...ooo...
...ooo...ooo..
yy..ooo...ooo.
.....ooo...ooo
yy..ooo...ooo.
...ooo...ooo..
y.ooo...ooo...
..oo....oo....
..o.....o.....
""")
art('whirl', """
.....cccccc...
...cccccccccc.
..cccw....cccc
.ccw........cc
.cc...........
ccccc..ww.....
.ccc..wwww....
..c...wwww.c..
.......ww.ccc.
.........ccccc
cc........wcc.
cccc....wccc..
.cccccccccc...
...cccccc.....
""")
HAMMER = """
....SSSSSSS...
...SsswssssS..
...SsssssssS..
...SsssssssS..
....SSStTSS...
.......tT.....
.......tT.....
.......tT.....
.......tT.....
.......tT.....
.......tT.....
.......TT.....
"""
art('smash', """
....SSSSSSS...
...SsswssssS..
...SsssssssS..
...SsssssssS..
....SSStTSS...
.......tT.....
.......tT.....
.y.....tT...y.
..y....tT..y..
.......TT.....
.yy.oooooo.yy.
...oyyyyyyo...
""")
art('rage', """
...rrrrrrrr...
..rrrrrrrrrr..
.rrrrrrrrrrrr.
.rddrrrrrrddR.
.rrddrrrrddrR.
.rrwdrrrrdwrR.
.rrwwrrrrwwrR.
.rrrrrrrrrrrR.
.rrrddddddrrR.
.rrdwwwwwwdrR.
.rrdrrrrrrdRR.
..rrrrrrrrRR..
...RRRRRRRR...
""")
c = Cv(); c.R(6, 3, 9, 13, 'n'); c.R(2, 7, 13, 10, 'n'); c.V(9, 11, 13, 'N'); c.H(2, 13, 10, 'N'); c.V(9, 3, 6, 'N'); c.P(6, 3, 'w'); c.P(7, 4, 'w')
c.P(2, 2, 'w'); c.P(3, 3, 'w'); c.P(2, 4, 'w'); c.P(1, 3, 'w'); c.P(13, 2, 'y'); c.P(12, 13, 'y'); c.P(13, 14, 'y'); c.P(14, 13, 'y'); c.P(13, 12, 'y'); add('heal', c)
art('sanctuary', """
.....nnnn.....
.....nwnN.....
..nnnnnnnnnn..
..nwnnnnnnnN..
..nnnnnnnNNN..
.....nnnN.....
.....nNNN.....
..............
..yyyyyyyyyy..
.yy........yy.
yy..........yy
.yy........yy.
..yyyyyyyyyy..
""")
c = Cv(); c.D(7.5, 7.5, 6.6, 'b'); c.RG(7.5, 7.5, 6.6, 1.6, 'c'); c.RG(7.5, 7.5, 4.4, 1.2, 'w', 180, 270); c.P(10, 10, 'c'); add('barrier', c)
art('revive', HEART, 'up')
art('rally', """
..........gg..
.........ggg.w
.......ggggg..
.....ggggggg.w
gggggggggggg..
gyyyygggggggww
gggggggggggg..
GGGGGggggggg.w
..G..GGggggg..
..G....GGggg.w
.........GGg..
""")
art('ward', """
.nnnnnnnnnnnn.
.nnnnnwwnnnnN.
.nnnnnwwnnnnN.
.nnnnnwwnnnnN.
.nnwwwwwwwwnN.
.nnwwwwwwwwnN.
.nnnnnwwnnnnN.
.nnnnnwwnnnNN.
..nnnnwwnnnN..
..nnnnnnnnNN..
...nnnnnnNN...
....nnnnNN....
.....nNNN.....
""")
BOOT = """
....tttt......
....ttTT......
....tttT......
....tttT......
....tttT......
....ttttt.....
...tttttttt...
..ttttttttttT.
..tttttttttTT.
..TTTTTTTTTTT.
..ddddddddddd.
"""
c = Cv().A(BOOT, 3, 3); c.H(3, 6, 6, 'w'); c.H(1, 6, 7, 'w'); c.H(2, 6, 8, 'w'); c.H(1, 5, 9, 'w'); c.H(3, 4, 10, 'w'); c.P(2, 6, 'y'); c.P(0, 7, 'y'); c.P(0, 9, 'y'); c.P(2, 10, 'y'); add('haste', c)
art('banner', """
..gg..........
..TTrrrrrrrr..
..TTryrrrryR..
..TTrryyyyrR..
..TTrryyyyrR..
..TTryrrrryR..
..TTrrrrrrrR..
..TTRR..RRRR..
..TT..........
..TT..........
..TT..........
.nTTnn........
nnNNnnn.......
""")
c = Cv(); c.RG(7.5, 7.5, 6.3, 1.7, 'r'); c.R(7, 1, 8, 4, 'r'); c.R(7, 11, 8, 14, 'r'); c.R(1, 7, 4, 8, 'r'); c.R(11, 7, 14, 8, 'r'); c.R(7, 7, 8, 8, 'w'); add('mark', c)
c = Cv()
for x, y in ((3, 1), (8, 4), (12, 0)):
    c.V(x, y, y + 7, 't'); c.H(x - 1, x + 1, y + 7, 's'); c.H(x - 1, x + 1, y + 8, 's'); c.P(x, y + 9, 's'); c.P(x - 1, y, 'r'); c.P(x + 1, y, 'r'); c.P(x - 1, y + 1, 'r'); c.P(x + 1, y + 1, 'r')
add('volley', c)
c = Cv(); c.R(1, 7, 11, 8, 'y'); c.V(10, 4, 11, 'y'); c.V(11, 5, 10, 'y'); c.V(12, 6, 9, 'y'); c.V(13, 7, 8, 'w'); c.V(9, 3, 12, 'y'); c.clear(2, 7, 2, 8); c.clear(5, 7, 5, 8)
c.H(0, 3, 4, 'c'); c.H(1, 4, 11, 'c'); c.R(1, 7, 1, 8, 'c'); c.R(3, 7, 4, 8, 'o'); add('pierce_shot', c)
c = Cv()
for y in range(16):
    for x in range(16):
        d = math.hypot(x - 7.5, y - 7.5)
        if d <= 6.8:
            if d > 5.6: c.P(x, y, 'T')
            elif (x + y) % 4 == 0 or (x - y) % 4 == 0: c.P(x, y, 't')
add('snare', c)
art('trap', """
...s...s...s..
...s...s...s..
..sss.sss.sss.
..sSs.sSs.sSs.
.TsSsTsSsTsSsT
TTTTTTTTTTTTTT
TttttttttttttT
TttTTttttTTttT
.TTTTTTTTTTTT.
""")
art('tar', """
.....dddd.....
...dddddddd.d.
..ddpdddddddd.
.dddppddddddd.
dddddddddwSddd
dddddddddSdddd
.ddddddddddpd.
..ddddddddddd.
.d..dddddd....
.d...dd.d.....
.....d..d.....
........d.....
""")
art('turret', """
S............S
sS..........Ss
.sSS......SSs.
..ssSwttwSss..
...wwwtTwww...
......tT......
....s.tT.s....
....sstTss....
.....sTTs.....
....TTttTT....
...TT.tT.TT...
..TT..tT..TT..
.TT...TT...TT.
""")
art('repair', """
.........ss.s.
........ss..ss
........ss..ss
........sssss.
.......swssS..
......swsS....
.....swsS.....
....swsS......
...swsS.......
..sssS........
.sssS.........
.ssS..........
""")
art('barricade', """
..t....t....t.
.ttT..ttT..ttT
.ttT..ttT..ttT
.ttT..ttT..ttT
dddddddddddddd
dsdddsddddsddd
.ttT..ttT..ttT
.ttT..ttT..ttT
dddddddddddddd
dsdddsddddsddd
.ttT..ttT..ttT
.ttT..ttT..ttT
""")
c = Cv(); c.D(6.5, 9.5, 5.4, 'd'); c.RG(6.5, 9.5, 5.4, 1.3, 'S', 180, 260); c.P(4, 7, 'w'); c.P(5, 6, 'w'); c.L(9, 5, 11, 3, 't', 1); c.L(10, 5, 11, 4, 't', 1)
c.R(12, 1, 13, 2, 'y'); c.P(14, 1, 'o'); c.P(12, 0, 'o'); c.P(14, 3, 'o'); c.P(11, 1, 'o'); c.P(13, 3, 'r'); add('bomb', c)
c = Cv()
for (x, y, r) in ((4.5, 10.5, 3.6), (11, 6, 2.4)):
    c.L(x + r * 0.5, y - r * 0.5, x + r + 3.5, y - r - 3.5, 'r', 2); c.L(x, y - r, x + r + 1.5, y - r - 4, 'o', 1)
    c.D(x, y, r, 'o'); c.D(x - 0.3, y + 0.3, r * 0.55, 'y')
add('bombard', c)
FIRE = """
......o.......
.....oo.......
.....ooo..o...
....oooo.oo...
...ooooooooo..
..oooyooooooo.
..ooyyyoooooo.
.oooyyyyooooo.
.ooyyyyyyoooo.
.ooyywwyyyooo.
.ooyywwyyyoo..
..ooyyyyyoo...
...oooooo.....
"""
art('fire', FIRE)
c = Cv()
c.R(7, 1, 8, 14, 'c'); c.R(1, 7, 14, 8, 'c'); c.L(3, 3, 12, 12, 'c'); c.L(12, 3, 3, 12, 'c'); c.L(4, 3, 13, 12, 'c'); c.L(11, 3, 2, 12, 'c')
for (x, y) in ((5, 1), (10, 1), (5, 14), (10, 14), (1, 5), (1, 10), (14, 5), (14, 10)): c.P(x, y, 'c')
c.P(6, 2, 'c'); c.P(9, 2, 'c'); c.P(6, 13, 'c'); c.P(9, 13, 'c'); c.P(2, 6, 'c'); c.P(2, 9, 'c'); c.P(13, 6, 'c'); c.P(13, 9, 'c'); c.R(6, 6, 9, 9, 'w'); add('frost', c)
art('storm', """
.......yyyy...
......yyyw....
.....yywy.....
....yywy......
...yyyyyyyy...
..yyyyyyyy....
......yyy.....
.....yyy......
....yyg.......
...yyg........
..yyg.........
..yg..........
""")
art('breath', """
..........o...
nnnn....ooo.o.
nynnN.ooyoooo.
nnnnNoyyyyyooo
nnnn.oywwyyyoo
wnwN.oyyyyyooo
nnnnN.ooyoooo.
.NNN....ooo.o.
..........o...
""")
c = Cv(); c.RG(1, 7.5, 13.6, 1.8, 'r', -31, 31); c.RG(1, 7.5, 9.6, 1.8, 'o', -46, 46); c.RG(1, 7.5, 5.6, 1.8, 'y', -62, 62); c.D(0.5, 7.5, 2.2, 'w'); add('roar', c)
c = Cv(); c.R(1, 6, 10, 9, 'c'); c.V(9, 3, 12, 'c'); c.V(10, 4, 11, 'c'); c.V(11, 4, 11, 'c'); c.V(12, 5, 10, 'c'); c.V(13, 6, 9, 'c'); c.V(14, 7, 8, 'w'); c.H(6, 12, 7, 'w'); c.clear(3, 6, 3, 9); c.clear(6, 6, 6, 9); c.clear(1, 6, 1, 6); c.clear(1, 9, 1, 9); add('blink', c)
art('squad', """
..ss......ss..
.ssss....ssss.
.sffs....sffs.
.ssss.bb.ssss.
..ss.bbbb.ss..
.SSS.bffb.SSS.
SSSS.bffb.SSSS
SSSS..bb..SSSS
....bbbbbb....
...bbbbbbbb...
...bbbbbbbB...
""")

# ============================== the 29 stats of the wheel ==============================
alias('hp', 'heart')
alias('damage', 'sword')
c = Cv().A(SWORD, 0, 1); c.L(8, 10, 11, 7, 'y'); c.L(10, 12, 13, 9, 'y'); c.L(12, 14, 14, 12, 'y'); add('attack_speed', c)
art('range', """
...b......b...
..bb......bb..
.bbbbbbbbbbbb.
bbcccccccccbbb
bbbbbbbbbbbbbB
.bbBBBBBBBBbB.
..bB......bB..
...B......B...
""")
c = Cv().A(BOOT, 3, 2); c.H(0, 3, 4, 'y'); c.H(1, 4, 7, 'y'); c.H(0, 2, 10, 'y'); add('speed', c)
art('armor', """
.ss..ssss..ss.
ssss.ssss.ssss
ssssssssssssss
.sswwsssssssS.
..swsssssssS..
..sssssssssS..
..ssssddsssS..
..sssssssssS..
..ssssddsssS..
..sssssssssS..
...sssssssS...
...SSSSSSSS...
""")
c = Cv().A(SHIELD.replace('b', 's').replace('B', 'S').replace('g', 'S')); c.L(1, 1, 6, 6, 'y', 2); c.L(1, 6, 3, 4, 'y'); c.L(5, 1, 3, 3, 'y'); c.R(3, 3, 4, 4, 'w'); add('block', c)
art('regen', HEART, 'plus')
c = Cv()
for a in range(0, 360, 45):
    r = 7 if a % 90 == 0 else 5.5
    c.L(7.5, 7.5, 7.5 + math.cos(math.radians(a)) * r, 7.5 + math.sin(math.radians(a)) * r, 'o', 2)
c.D(7.5, 7.5, 3.6, 'y'); c.R(7, 5, 8, 8, 'r'); c.R(7, 10, 8, 10, 'r'); add('crit', c)
art('lifesteal', """
......r.......
.....rrr......
.....rrr......
....rrrrr.....
...rrrrrrr....
..rrwrrrrrr...
..rwwrrrrrR...
..rwrrrrrrR...
..rrrrrrrRR...
...rrrrrRR....
....RRRRR.....
""", 'plus')
c = Cv()
for a in range(0, 360, 45):
    c.L(7.5, 7.5, 7.5 + math.cos(math.radians(a)) * 6.8, 7.5 + math.sin(math.radians(a)) * 6.8, 'N', 2 if a % 90 == 0 else 1)
c.D(7.5, 7.5, 4.3, 'n'); c.RG(7.5, 7.5, 4.3, 1.2, 'N', 330, 470); c.P(6, 5, 'w'); c.P(5, 6, 'w'); add('thorns', c)
art('cleave', """
.....sss..tT..
...ssssssstT..
..swwsssssttT.
.swsssssssstT.
.sssssssSS.tT.
.ssssssSS..tT.
..ssSSSS...tT.
...SS......tT.
...........tT.
...........tT.
...........tT.
...........TT.
""")
c = Cv(); c.RG(6, 7.5, 5.6, 1.7, 'S'); c.R(0, 7, 12, 8, 'y'); c.V(11, 4, 11, 'y'); c.V(12, 5, 10, 'y'); c.V(13, 6, 9, 'y'); c.V(14, 7, 8, 'w'); c.RG(6, 7.5, 5.6, 1.7, 's', 90, 270); add('pierce', c)
c = Cv(); c.RG(7.5, 7.5, 7, 1.5, 'r', 20, 70); c.RG(7.5, 7.5, 7, 1.5, 'r', 110, 160); c.RG(7.5, 7.5, 7, 1.5, 'r', 200, 250); c.RG(7.5, 7.5, 7, 1.5, 'r', 290, 340)
c.RG(7.5, 7.5, 4.6, 1.4, 'o'); c.D(7.5, 7.5, 2, 'y'); add('splash', c)
art('vs_big', """
N............N
NN..........NN
.NNnnnnnnnnNN.
..nnnnnnnnnn..
.nnddnnnnddnn.
.nnrdnnnnrdnN.
.nnnnnnnnnnnN.
.nnnnnnnnnnnN.
.nwnddddddwnN.
.nwnnnnnnnwnN.
..nnnnnnnnNN..
...NNNNNNNN...
""")
art('burn', FIRE.replace('o', 'r').replace('y', 'o').replace('w', 'y'))
art('slow', """
..........d.d.
..........n.n.
....TTTT..n.n.
..TTttttT.nnn.
.TttTTTttTnnn.
.TtTtttTtTnnn.
.TtTtTtTtTnnN.
.TtTtTTTtTnnN.
.TttTtttTnnnN.
..TTtttTnnnnN.
nnnnnnnnnnnNN.
.NNNNNNNNNNN..
""")
c = Cv().A(HEART.replace('r', 'R').replace('w', 'r')); c.L(7, 2, 9, 5, 'k'); c.L(9, 5, 6, 8, 'k'); c.L(6, 8, 8, 12, 'k'); add('low_hp_damage', c)
art('cooldown', """
.gggggggggggg.
..GssssssssG..
..GsccccccsG..
...GsccccsG...
....GsccsG....
.....GccG.....
.....GscG.....
....Gs.csG....
...Gs..c.sG...
..Gs.cccc.sG..
..GsccccccsG..
.gggggggggggg.
""")
art('ability_power', """
......pp......
......pp......
.....pppp.....
.....pwwp.....
..pppwwwwppp..
ppppwwwwwwpppp
PpppwwwwwwppPP
..PPpwwwwpPP..
.....pwwpP....
.....pppP.....
......pP......
......PP......
""")
c = Cv(); c.R(5, 2, 8, 12, 'n'); c.R(1, 6, 12, 9, 'n'); c.V(8, 10, 12, 'N'); c.H(1, 12, 9, 'N'); c.V(8, 2, 5, 'N'); c.P(5, 2, 'w'); c.P(6, 3, 'w'); badge(c, 'up'); add('heal_power', c)
def aura(c):
    c.D(7.5, 7.5, 2.1, 'y'); c.RG(7.5, 7.5, 4.9, 1.3, 'g')
    for a in (0, 90, 180, 270): c.RG(7.5, 7.5, 7.4, 1.4, 'G', a + 20, a + 70)
    return c
add('aura_radius', aura(Cv()))
add('aura_power', badge(aura(Cv()), 'plus'))
art('build_power', HAMMER)
HEAD = """
....ssssss....
...sswwssSs...
...ssssssSS...
...sffffffS...
...sfdffdfS...
....ffffff....
..bbbbbbbbbb..
.bbbbbbbbbbbB.
.bbbbbbbbbbbB.
.bbbbbbbbbbBB.
"""
art('squad_size', HEAD, 'plus')
art('squad_power', HEAD, 'up')
c = Cv(); c.RG(7.5, 8, 6.4, 2.3, 'n', 45, 280); c.RG(7.5, 8, 6.4, 2.3, 'N', 45, 140)
c.A('n....\nnnn..\nnnnnn\nnnn..\nn....', 9, 0); add('respawn', c)
art('light', """
......o.......
.....ooo......
....ooyoo.....
....oyyyo.....
....oywyo.....
.....oyo......
....dddddd....
.....tttT.....
.....tttT.....
......tT......
......tT......
......tT......
......TT......
""")
art('mastery', """
..bbb....rrr..
..bbbb..rrrr..
...bbbbrrrr...
....bbrrrr....
....gggggg....
...ggyyyygg...
..ggyggggygG..
..gyggwwggyG..
..gyggwwggyG..
..ggyggggygG..
...ggyyyygG...
....gGGGGG....
""")
GROUPS = [
    ('Classes', ['knight', 'archer', 'spearman', 'bannerman', 'engineer', 'captain', 'mage', 'priest', 'king', 'dragon']),
    ('Stations', ['armoury', 'wheel', 'wardrobe', 'pass']),
    ('Things', ['coin', 'heart', 'skull', 'castle', 'lock', 'star', 'arrow', 'clock', 'sword', 'zombie', 'plus']),
    ('Abilities', ['guard', 'taunt', 'charge', 'whirl', 'smash', 'rage', 'heal', 'sanctuary', 'barrier', 'revive', 'rally', 'ward', 'haste', 'banner', 'mark', 'volley',
                   'pierce_shot', 'snare', 'trap', 'tar', 'turret', 'repair', 'barricade', 'bomb', 'bombard', 'fire', 'frost', 'storm', 'breath', 'roar', 'blink', 'squad']),
    ('Stats', ['hp', 'damage', 'attack_speed', 'range', 'speed', 'armor', 'block', 'regen', 'crit', 'lifesteal', 'thorns', 'cleave', 'pierce', 'splash', 'vs_big', 'burn', 'slow',
               'low_hp_damage', 'cooldown', 'ability_power', 'heal_power', 'aura_radius', 'aura_power', 'build_power', 'squad_size', 'squad_power', 'respawn', 'light', 'mastery']),
]
