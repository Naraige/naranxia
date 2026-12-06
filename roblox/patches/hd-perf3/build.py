#!/usr/bin/env python3
# hd-perf3: turns the difference between base/ (place_next as it was) and src/ (edited) into numbered patches:
# {"script","kind","parent","source"} for a new script, {"script","edits":[{"old","new"}]} else (each "old" exactly once at its turn).
import json, os, difflib, glob
D = os.path.dirname(os.path.abspath(__file__)) + '/'
NEW = [('NaranxiaNet', 'ModuleScript', 'ServerScriptService', 'module'), ('NaranxiaUnitNet', 'ModuleScript', 'ReplicatedStorage', 'module'),
       ('NaranxiaPerf', 'LocalScript', 'StarterPlayer.StarterPlayerScripts', 'client')]
EDIT = [('NaranxiaServer', 'server', 'netsnap'), ('NaranxiaBastion', 'module', 'net'), ('NaranxiaHeroKit', 'module', 'net'), ('NaranxiaUnitMesh', 'client', 'net-lod'),
        ('NaranxiaKing', 'client', 'net-aim'), ('NaranxiaHeroFX', 'client', 'torches'), ('NaranxiaSound', 'client', 'fxlocal'), ('NaranxiaWorldFX', 'client', 'lightwrites')]
for f in glob.glob(D + '[0-9][0-9][0-9]-*.json'): os.remove(f)
n = 0
for name, kind, parent, ext in NEW:
    n += 1
    src = open(D + 'src/%s.%s.lua' % (name, ext)).read()
    json.dump({'script': name, 'kind': kind, 'parent': parent, 'source': src}, open(D + '%03d-%s.json' % (n, name), 'w'), indent=1)
    print('NEW  %03d %s (%d chars)' % (n, name, len(src)))
def edits(a, b):
    A, B = a.split('\n'), b.split('\n')
    sm = difflib.SequenceMatcher(None, A, B, autojunk=False)
    cur = a
    out = []
    off = 0  # lines of B already in place minus lines of A consumed
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == 'equal': continue
        lo, hi = i1, i2
        while True:
            old = '\n'.join(A[lo:hi])
            new = '\n'.join(A[lo:i1] + B[j1:j2] + A[i2:hi])
            if old and cur.count(old) == 1: break
            if lo == 0 and hi == len(A): raise SystemExit('no unique context')
            if lo > 0: lo -= 1
            if hi < len(A): hi += 1
        cur = cur.replace(old, new, 1)
        out.append({'old': old, 'new': new})
    assert cur == b, 'edits do not rebuild the file'
    return out
for name, ext, tag in EDIT:
    a = open(D + 'base/%s.%s.lua' % (name, ext)).read()
    b = open(D + 'src/%s.%s.lua' % (name, ext)).read()
    if a == b: print('SAME', name); continue
    e = edits(a, b)
    n += 1
    json.dump({'script': name, 'edits': e}, open(D + '%03d-%s-%s.json' % (n, name, tag), 'w'), indent=1)
    print('EDIT %03d %s (%d edits)' % (n, name, len(e)))
