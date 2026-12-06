#!/usr/bin/env python3
# Runs test_*.lua under Lua (lupa) with stub Roblox services against ../src. Usage: python3 run.py
import lupa, glob, os, sys
D = os.path.dirname(os.path.abspath(__file__)) + '/'
SRC = os.path.abspath(D + '../src') + '/'
bad = 0
for t in sorted(glob.glob(D + 'test_*.lua')):
    L = lupa.LuaRuntime(unpack_returned_tuples=True)
    L.execute('local f = assert(loadfile(%r)); f()' % (D + 'stubs.lua'))
    try:
        r = L.execute('local f = assert(loadfile(%r)); return f(%r)' % (t, SRC))
        print('PASS', os.path.basename(t), r if r is not None else '')
    except Exception as e:
        bad = 1; print('FAIL', os.path.basename(t), str(e)[:1500])
sys.exit(bad)
