exec(open('art.py').read().split("if __name__")[0])
ASCII={
'horn':"""................
.............##.
............###.
...........####.
.##.......#####.
.###..#########.
.####.#########.
.####.########..
..###.#######...
..###.######....
...##.####......
...##...........
...##...........
................
................
................""",
'oak':"""......####......
....########....
..###########...
.##############.
.####.###.#####.
################
################
.#####.########.
..############..
...####.#.###...
.......##.......
.......##.......
.......##.......
......####......
.....######.....
................"""}
def charge(id,w,h):
    if id in ASCII:
        R=[[ch=='#' for ch in l] for l in ASCII[id].split()]
        return [[R[y*16//h][x*16//w] for x in range(w)] for y in range(h)]
    return raster(*A[id],w=w,h=h)
def size(id): return (16,20) if id in TALL else (16,16)
def enc(b):
    sym=all(r==r[::-1] for r in b)
    b=list(b)
    while not any(b[-1]): b.pop()
    while not any(b[0]): b.pop(0)
    n=8 if sym else 16
    return ''.join('%0*x'%(n//4,sum(1<<(n-1-x) for x in range(n) if r[x])) for r in b),sym
out=[]; GR={}
for id in ORDER:
    if id in O: continue
    w,h=size(id); b=charge(id,w,h); code,sym=enc(b)
    out.append('%s="%s%s"'%(id,'' if sym else '+',code))
    g=[[False]*20 for _ in range(30)]
    for y in range(h):
        for x in range(16): g[(30-h)//2+y][x+2]=b[y][x]
    GR[id]=g
lines=[]; cur='    '
for o in out:
    if len(cur)+len(o)>118: lines.append(cur); cur='    '
    cur+=o+','
charges='\n'.join(lines+[cur])
tr=[]
for t in TR[1:]:
    rows=[sum(1<<(9-x) for x in range(10) if trim(t,x,y)) for y in range(15)]
    # the sides repeat below the corner: keep seven rows and one period of four
    tr.append('    %s="%s",'%(t,''.join('%03x'%v for v in rows)))
open('data.lua','w').write("local charges={\n"+charges+"\n}\nlocal ends={\n"+'\n'.join(tr)+"\n}\n")
sheet([GR.get(i) or grid(i) for i in ORDER],'m.png')
