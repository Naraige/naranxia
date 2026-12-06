#!/usr/bin/env python3
# hd-quality4: writes NNN-<script>.json from edits/NNN_<script>.py (SCRIPT, WHY, TEST, EDITS = [(old, new), ...], or SOURCE for a new script),
# checking each "old" occurs exactly once at its turn on a scratch copy of place_next (the copy ends as applied/).
import json, glob, os, shutil, sys, importlib.util
R = '/tmp/claude-0/rpwt/roblox/'
H = os.path.dirname(os.path.abspath(__file__)) + '/'
OUT = H + 'applied/'
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
for f in glob.glob(R + 'place_next/*.lua'): shutil.copy(f, OUT)
for f in glob.glob(H + '[0-9][0-9][0-9]-*.json'): os.remove(f)
bad = 0
only = sys.argv[1:] 
for p in sorted(glob.glob(H + 'edits/[0-9][0-9][0-9]_*.py')):
    name = os.path.basename(p)[:-3]
    spec = importlib.util.spec_from_file_location(name, p); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    out = H + name.replace('_', '-', 1) + '.json'
    fn = [f for f in os.listdir(OUT) if f.split('.')[0] == m.SCRIPT]
    if not fn: print('NOFILE', name); bad = 1; continue
    s = open(OUT + fn[0]).read(); edits = []
    for i, (old, new) in enumerate(m.EDITS):
        c = s.count(old)
        if c != 1: bad = 1; print('FAIL %s edit %d occurs %d: %r' % (name, i, c, old[:90])); continue
        if old == new: bad = 1; print('NOOP %s edit %d' % (name, i)); continue
        s = s.replace(old, new, 1); edits.append({'old': old, 'new': new})
    open(OUT + fn[0], 'w').write(s)
    json.dump({'script': m.SCRIPT, 'why': m.WHY, 'test': m.TEST, 'edits': edits}, open(out, 'w'), indent=1)
    print('OK   %s (%d edits)' % (os.path.basename(out), len(edits)))
sys.exit(bad)
