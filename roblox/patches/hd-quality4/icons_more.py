#!/usr/bin/env python3
# hd-quality4: the icons the set lacked, drawn with hd-lobby2's own tools (icons_art.py: same palette, same outline, 16 x 16):
# the three abilities of a class dragon (ddive, dball, droar) and the HUD's own plates (menu, guide, gear, sound, mute, zoom in / out,
# turn left / right, map), which still wore the old NaranxiaIcons pictures. Prints the Lua lines; --png writes icons_more.png.
import os, sys
H = os.path.dirname(os.path.abspath(__file__)) + '/'
sys.path.insert(0, H + '../hd-lobby2/')
import icons_art as A
BASE = set(A.ICONS)
A.art('ddive', """
nn..........nn
nnn........nnn
nnnn......nnnn
NnnnnnnnnnnnnN
.NNnnnnnnnnNN.
....nnyynn....
....nndynn....
....nnnnnn....
.....nnnn.....
.....nwwn.....
..o...nn...o..
...o..NN..o...
.o....NN....o.
""")
A.art('dball', """
..........o...
.........oo.o.
.....oo.ooo...
....orrooyo...
...orryyyoo...
..orryywyyro..
..orrywwyyro..
..orryywyyro..
..orrryyyrro..
...orrrrrro...
....oRRRRo....
.....RRRR.....
""")
A.art('droar', """
..........c...
nnnn.......c..
nynnN...c...c.
nnnnN....c..c.
nnnn..w...c.c.
wnwN...w..c.c.
nnnnN.w...c.c.
.NNN.....c..c.
........c...c.
...........c..
..........c...
""")
A.art('menu', """
wwwwwwwwwwww
ssssssssssss
............
............
wwwwwwwwwwww
ssssssssssss
............
............
wwwwwwwwwwww
ssssssssssss
""")
A.art('guide', """
.bbbbb..bbbbb.
bwwwwwbbwwwwwb
bwsswwbbwsswwb
bwwwwwbbwwwwwb
bwssswbbwssswb
bwwwwwbbwwwwwb
bwsswwbbwsswwb
bwwwwwbbwwwwwb
bBBBBBbbBBBBBb
.BBBBBBBBBBBB.
""")
A.art('gear', """
.....sss.....
..ss.sss.ss..
.sssssssssss.
.sssSSSSSsss.
..sSSdddSSs..
sssSd...dSsss
sssSd...dSsss
sssSd...dSsss
..sSSdddSSs..
.sssSSSSSsss.
.sssssssssss.
..ss.sss.ss..
.....sss.....
""")
A.art('sound', """
.....s........
....ss...b....
...sss....b...
ssssss.b..b...
sssSss..b..b..
sssSss..b..b..
ssssss.b..b...
...sss....b...
....ss...b....
.....s........
""")
A.art('mute', """
.....s........
....ss........
...sss.r...r..
ssssss..r.r...
sssSss...r....
sssSss..r.r...
ssssss.r...r..
...sss........
....ss........
.....s........
""")
ZOOM = """
...ssss.......
..swwwws......
.swwAwwws.....
.swBBBwws.....
.swwAwwws.....
..swwwws......
...ssssTT.....
.......TTT....
........TTT...
.........TT...
"""
A.art('zoom_in', ZOOM.replace('A', 'n').replace('B', 'n'))
A.art('zoom_out', ZOOM.replace('A', 'w').replace('B', 'r'))
TURN = """
....gggggg....
..gggyyyyggg..
.ggy......ygg.
.gy........yg.
ggggg......yg.
.ggg.......yg.
..g.......ygg.
.........ggg..
......gggg....
"""
A.art('turn_left', TURN)
A.art('turn_right', '\n'.join(r[::-1] for r in TURN.strip('\n').split('\n')))
A.art('map', """
.ttt..ttt..tt.
tfffttfffttfft
tfffttfnfttfft
tfrfttfffttfft
tfffttfffttnft
tfffttfbfttfft
tfnfttfbfttfft
tfffttfffttfft
tfffttfffttfft
.ttt..ttt..tt.
""")
NEW = [n for n in A.ORDER if n not in BASE]
def rows(n): return ''.join(A.ICONS[n])
for n in NEW:
    s = rows(n)
    assert len(s) == 256, n
    cols = set(s) - {'.'}
    assert 'k' in cols and 2 <= len(cols) <= 9, (n, cols)
    assert all(c in A.PAL for c in cols), n
def lua_lines(): return ''.join('\t%s = "%s",\n' % (n, rows(n)) for n in NEW)
if __name__ == '__main__':
    if '--png' in sys.argv:
        from PIL import Image, ImageDraw
        k = 6
        sheet = Image.new('RGB', (len(NEW) * (16 * k + 12) + 12, 16 * k + 40), (20, 24, 36))
        d = ImageDraw.Draw(sheet)
        for i, n in enumerate(NEW):
            x0 = 12 + i * (16 * k + 12)
            d.rectangle([x0 - 2, 6, x0 + 16 * k + 1, 16 * k + 9], fill=(42, 67, 112))
            for y, r in enumerate(A.ICONS[n]):
                for x, ch in enumerate(r):
                    if ch != '.':
                        h = A.PAL[ch]
                        d.rectangle([x0 + x * k, 8 + y * k, x0 + x * k + k - 1, 8 + y * k + k - 1], fill=(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)))
            d.text((x0, 16 * k + 16), n, fill=(236, 230, 216))
        sheet.save(H + 'icons_more.png'); print('icons_more.png', sheet.size)
    else:
        print(lua_lines(), end='')
