"""Registers a new block building everywhere a type must be known, by copying what `port` has (a 12-tile producer without a peasant).
usage: python3 tools/addbuilding.py NAME SIZE "Display name" "tip line 1" "tip line 2" CATEGORY
Still to write by hand: the model (rendering/models/builds/*.js, exported under NAME and imported in voxel-buildings.js), its cost
(gameplay/rules.js C, BT, SH), what it does (gameplay/simulation.js), its translations. CATEGORY is a key of ui/build-catalog.js (eco, mil...)."""
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[1] / 'packages/game/src'
name, size, disp, t1, t2, cat = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4], sys.argv[5], sys.argv[6]


def rw(p, f):
    t = (R / p).read_text()
    n = f(t)
    assert n != t, p
    (R / p).write_text(n)


dupval = lambda t: re.sub(r'^(\s*)port: ([0-9.]+),$', lambda m: m.group(0) + '\n' + m.group(1) + name + ': ' + m.group(2) + ',', t, flags=re.M)
duplist = lambda t: re.sub(r'^(\s*)"port",$', lambda m: m.group(0) + '\n' + m.group(1) + '"' + name + '",', t, flags=re.M)
rw('gameplay/rules.js', lambda t: duplist(t).replace('    port: 12,\n', '    port: 12,\n    %s: %d,\n' % (name, size), 1))
rw('gameplay/construction.js', lambda t: t.replace('    type === "port" ||', '    type === "port" ||\n    type === "%s" ||' % name, 1))
rw('rendering/build-preview.js', duplist)
rw('rendering/fog.js', dupval)
rw('ui/hud.js', dupval)
rw('ai/kingdoms.js', dupval)
rw('rendering/frame.js', lambda t: dupval(t).replace('          sessionState.mode === "port" ||', '          sessionState.mode === "port" ||\n          sessionState.mode === "%s" ||' % name).replace('sessionState.mode === "port"\n', 'sessionState.mode === "port" || sessionState.mode === "%s"\n' % name, 1))
rw('ui/build-menu.js', lambda t: t.replace('  port: [', '  %s: [%s, %s, %s],\n  port: [' % (name, repr(disp).replace("'", '"'), repr(t1).replace("'", '"'), repr(t2).replace("'", '"')), 1))
def catalog(t):
    t = t.replace('    port: "Fishing port",', '    port: "Fishing port",\n    %s: "%s",' % (name, disp), 1)
    if cat == 'eco':
        return t.replace('"port", ', '"port", "%s", ' % name, 1)
    return re.sub(r'(    %s: \[[^\n]*)\]\],' % cat, lambda m: m.group(1) + ', "%s"]],' % name, t, count=1)


rw('ui/build-catalog.js', catalog)
rw('rendering/pixel-icons.js', lambda t: t.replace('  IC2.port = B(st("port", 0, 0));\n  yield;', '  IC2.port = B(st("port", 0, 0));\n  yield;\n  IC2.%s = B(st("%s", 0, 0));\n  yield;' % (name, name), 1))
rw('rendering/models/voxel-buildings.js', lambda t: t.replace('  port: { sz: 12, make: port },', '  port: { sz: 12, make: port },\n  %s: { sz: %d, make: %s },' % (name, size, name), 1))
print('registered', name)
