#!/usr/bin/env python3
# Applies roblox/patches/hd-perf3/*.json in order to a scratch copy of place_next (merge.py's rules: each "old" exactly once),
# compares the result with src/ and checks the block balance of every changed script.
import json, glob, os, shutil, sys, subprocess
R = '/tmp/claude-0/rpwt/roblox/'
D = os.path.dirname(os.path.abspath(__file__)) + '/'
OUT = D + 'applied/'
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
for f in glob.glob(R + 'place_next/*.lua'): shutil.copy(f, OUT)
bad = 0; touched = []
for p in sorted(glob.glob(D + '[0-9][0-9][0-9]-*.json')):
    d = json.load(open(p)); k = os.path.basename(p)
    if 'source' in d:
        ext = {'LocalScript': 'client', 'Script': 'server', 'ModuleScript': 'module'}[d['kind']]
        fn = OUT + d['script'] + '.' + ext + '.lua'
        if os.path.exists(fn): bad = 1; print('FAIL', k, 'script already exists')
        open(fn, 'w').write(d['source']); touched.append(fn); print('NEW ', k, '->', d['parent'] + '.' + d['script'], '(%s, %d chars)' % (d['kind'], len(d['source']))); continue
    m = [f for f in os.listdir(OUT) if f.split('.')[0] == d['script']]
    if not m: bad = 1; print('NOFILE', k); continue
    s = open(OUT + m[0]).read(); n = 0
    for i, e in enumerate(d['edits']):
        c = s.count(e['old'])
        if c != 1: bad = 1; print('FAIL', k, 'edit', i, 'occurs', c); continue
        s = s.replace(e['old'], e['new'], 1); n += 1
    open(OUT + m[0], 'w').write(s); touched.append(OUT + m[0]); print('OK  ', k, '(%d edits)' % n)
for fn in touched:
    b = os.path.basename(fn)
    if open(fn).read() != open(D + 'src/' + b).read(): bad = 1; print('DIFF', b, 'is not src/')
r = subprocess.run([sys.executable, R + 'patches/hd-revamp1/luacheck.py'] + touched, capture_output=True, text=True)
print(r.stdout.strip()); print(r.stderr.strip()[:2000])
if r.returncode != 0 or 'OK' not in r.stdout: bad = 1
sys.exit(bad)
