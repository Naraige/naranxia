import sys
sys.argv = ['x']
exec(open('/tmp/claude-0/-home-claude/026e6c9b-ab60-5cac-bad6-a8ab529f7bbb/scratchpad/r3d/build.py').read().split("if __name__ == '__main__':")[0])
lua, m = runtime()
for name in ['hall', 'throne', 'banquet', 'chapel', 'library', 'council', 'gallery', 'kitchen', 'dungeon', 'tower', 'salon', 'bedroom', 'treasury', 'forge']:
    root = lua.eval('Instance.new("Model")'); base = lua.eval('CFrame.new(0, 0, 0)')
    m['S'][name.encode()](root, base, m['C'], m['R'])
    sizes = dict(hall=(14,10),throne=(14,11),banquet=(14,10),chapel=(12,12),library=(12,9),council=(12,9),gallery=(16,6),kitchen=(12,9),dungeon=(12,8),tower=(9,9),salon=(12,9),bedroom=(10,8),treasury=(10,8),forge=(12,9))
    W, D = sizes[name][0] * 16, sizes[name][1] * 16
    c, f, lost = m['R'].accessReport(root, base, W, D, 200)
    print(f'{name:9s} reachable {int(c):4d} / free {int(f):4d}  {100 * c / f:5.1f}%', (lost.decode()[:200] if c < f else ''))
