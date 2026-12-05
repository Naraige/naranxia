#!/usr/bin/env python3
# Runs test_*.lua under Lua (lupa) with stub Roblox services against ../applied (python3 ../apply.py first). Usage: python3 run.py
import lupa, glob, os, sys
D = os.path.dirname(os.path.abspath(__file__)) + '/'
APPLIED = os.path.abspath(D + '../applied') + '/'
bad = 0
for t in sorted(glob.glob(D + 'test_*.lua')):
    L = lupa.LuaRuntime(unpack_returned_tuples=True)
    L.execute('local f = assert(loadfile(%r)); f(%r)' % (D + 'stubs.lua', APPLIED))
    try:
        r = L.execute('local f = assert(loadfile(%r)); return f()' % t)
        print('PASS', os.path.basename(t), r if r is not None else '')
    except Exception as e:
        bad = 1; print('FAIL', os.path.basename(t), str(e)[:1500])
sys.exit(bad)
