#!/usr/bin/env python3
# Checks that every icon id the scripts name exists in NaranxiaIconSet: the literal ids in the applied scripts (static), and the ids
# that come from NaranxiaClasses (classes, ability keys, stat keys, the effect key of every wheel node), read by running the module.
import os, re, sys, glob, lupa
H = os.path.dirname(os.path.abspath(__file__)) + '/'
A = sys.argv[1] if len(sys.argv) > 1 else H + 'applied/'
sys.path.insert(0, H)
import icons_art as art
have = set(art.ICONS)
bad = []
lit = {}
PAT = [r'\bICS\.(?:draw|label|set|has)\(\s*(?:[\w\.]+\s*,\s*)?"([a-z_]+)"', r'\bS\.(?:draw|has)\(\s*(?:[\w\.]+\s*,\s*)?"([a-z_]+)"', r'(?<![\.\w])icon\(\s*[\w\.]+\s*,\s*"([a-z_]+)"',
       r'(?<![\.\w])ico\(\s*[\w\.]+\s*,\s*"([a-z_]+)"', r'\bicoSet\(\s*[\w\.]+\s*,\s*(?:[^,\n]*?and\s*)?"([a-z_]+)"']
for f in sorted(glob.glob(A + '*.lua')):
    if 'IconSet' in f: continue
    s = open(f).read()
    for p in PAT:
        for m in re.finditer(p, s):
            lit.setdefault(m.group(1), set()).add(os.path.basename(f).split('.')[0])
for k, fs in sorted(lit.items()):
    if k not in have: bad.append('%s (literal in %s)' % (k, ', '.join(sorted(fs))))
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
C = lua.execute(open(A + 'NaranxiaClasses.module.lua').read())
dyn = {'class': list(C.ORDER.values()), 'ability': list(C.ABILITIES.keys()), 'stat': list(C.STATS.keys()), 'station': ['armoury', 'wheel', 'wardrobe', 'pass'], 'node': []}
for cid in C.ORDER.values():
    for nid in C.CLASSES[cid].order.values(): dyn['node'].append(C.CLASSES[cid].nodes[nid].effect.key)
for kind, ids in dyn.items():
    for k in sorted(set(ids)):
        if k not in have: bad.append('%s (%s)' % (k, kind))
used = set(lit) | set(sum(dyn.values(), []))
print('literal ids in the scripts: %d (%s)' % (len(lit), ', '.join(sorted(lit))))
print('from NaranxiaClasses: %d classes, %d ability keys, %d stat keys, %d node effects (%d distinct keys)' % (len(dyn['class']), len(dyn['ability']), len(dyn['stat']), len(dyn['node']), len(set(dyn['node']))))
print('icons in the set never asked for:', ', '.join(sorted(have - used)) or 'none')
print('MISSING: ' + '; '.join(bad) if bad else 'OK: every id exists (%d icons in the set)' % len(have))
sys.exit(1 if bad else 0)
