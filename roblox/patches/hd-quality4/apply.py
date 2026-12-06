#!/usr/bin/env python3
# Applies patches/hd-quality4/*.json in order to a scratch copy of place_next (merge.py's rules: each "old" exactly once at its turn;
# a "source" patch makes a new script and must not replace one).
import json, glob, os, shutil, sys
R = '/tmp/claude-0/rpwt/roblox/'
H = os.path.dirname(os.path.abspath(__file__)) + '/'
OUT = H + 'applied/'
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
for f in glob.glob(R + 'place_next/*.lua'): shutil.copy(f, OUT)
bad = 0
for p in sorted(glob.glob(H + '[0-9][0-9][0-9]-*.json')):
    d = json.load(open(p)); k = os.path.basename(p)
    if 'source' in d:
        ext = {'LocalScript': 'client', 'Script': 'server', 'ModuleScript': 'module'}[d['kind']]
        fn = OUT + d['script'] + '.' + ext + '.lua'
        if os.path.exists(fn): bad = 1; print('FAIL', k, 'script already exists')
        open(fn, 'w').write(d['source']); print('NEW ', k, '->', d['parent'] + '.' + d['script'], '(%s, %d chars)' % (d['kind'], len(d['source']))); continue
    m = [f for f in os.listdir(OUT) if f.split('.')[0] == d['script']]
    if not m: bad = 1; print('NOFILE', k); continue
    s = open(OUT + m[0]).read(); n = 0
    for i, e in enumerate(d['edits']):
        c = s.count(e['old'])
        if c != 1: bad = 1; print('FAIL', k, 'edit', i, 'occurs', c); continue
        s = s.replace(e['old'], e['new'], 1); n += 1
    open(OUT + m[0], 'w').write(s); print('OK  ', k, '(%d edits)' % n)
sys.exit(bad)
