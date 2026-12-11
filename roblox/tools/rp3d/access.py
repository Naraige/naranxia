import sys
ARGS = sys.argv[1:]
sys.argv = ['x']
exec(open('/tmp/claude-0/-home-claude/026e6c9b-ab60-5cac-bad6-a8ab529f7bbb/scratchpad/r3d/build.py').read().split("if __name__ == '__main__':")[0])
lua, m = runtime()
sizes0 = dict(hall=(14,10),throne=(14,11),banquet=(14,10),chapel=(12,12),library=(12,9),council=(12,9),gallery=(16,6),kitchen=(12,9),dungeon=(12,8),tower=(9,9),salon=(12,9),bedroom=(10,8),treasury=(10,8),forge=(12,9),
  tavern=(12,9),market=(14,10),armoury=(12,9),training=(14,10),infirmary=(12,9),baths=(12,10),carpentry=(12,9),tailorshop=(12,9),scriptorium=(12,9),alchemy=(11,9),jeweler=(10,8),music=(12,9),ballroom=(16,11),royal=(12,10),wintergarden=(12,10),crypt=(12,9),cellar=(12,9),bakery=(10,8),antechamber=(12,7),trophies=(12,9),
  magetower=(9,9),archives=(9,9),bannertower=(9,9),cistern=(12,9),secret=(12,6),corridor=(16,6))
for name in (ARGS or sizes0):
    root = lua.eval('Instance.new("Model")'); base = lua.eval('CFrame.new(0, 0, 0)')
    m['S'][name.encode()](root, base, m['C'], m['R'])
    W, D = sizes0[name][0] * 16, sizes0[name][1] * 16
    c, f, lost, near = m['R'].accessReport(root, base, W, D, 200)
    print(f'{name:9s} reachable {int(c):4d} / free {int(f):4d}  {100 * c / f:5.1f}%', (lost.decode()[:160] if c < f else ''))
    if c < f: print('   NEAR', near.decode()[:900])
