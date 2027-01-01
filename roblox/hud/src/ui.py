from px import *
C.update({'7':'#5b2d20','8':'#70392a','9':'#41201a','0':'#331813','5':C['5']})
U={}
def ui(f):U[f.__name__]=f;return f
HP=[".###.....###.","#####...#####","######.######","#############","#############","#############",".###########.","..#########..","...#######...","....#####....",".....###.....","......#......"]
HP=["..###...###..",".#####.#####.","#############","#############","#############","#############",".###########.","..#########..","...#######...","....#####....",".....###.....","......#......"]
Q=4;PAD=4;HW,HH=13*Q+2*PAD,12*Q-2+2*PAD
def inside():
    m=np.zeros((HH,HW),bool)
    for j,r in enumerate(HP):
        for i,c in enumerate(r):
            if c=='#':m[PAD+j*Q:PAD+(j+1)*Q if j<11 else PAD+j*Q+2,PAD+i*Q:PAD+(i+1)*Q]=True
    return m
def grow(m,n=1):
    for _ in range(n):
        o=m.copy();o[1:]|=m[:-1];o[:-1]|=m[1:];o[:,1:]|=m[:,:-1];o[:,:-1]|=m[:,1:];m=o
    return m
def square(m,n=1):
    for _ in range(n):m=cv2.dilate(m.astype(np.uint8),np.ones((3,3),np.uint8)).astype(bool)
    return m
IN=inside();R1=square(IN,1);R3=square(IN,3);R4=grow(R3,1)
def heart(full):
    s=S(HW,HH)
    for y in range(HH):
        for x in range(HW):
            if not IN[y,x]:continue
            up_,dn=not IN[y-1,x],not IN[y+1,x];lf,rt=not IN[y,x-1],not IN[y,x+1]
            u2=not IN[max(0,y-2),x];d2=not IN[min(HH-1,y+2),x]
            X,Y=(x-PAD)/Q,(y-PAD)/Q
            if full:
                a,b=int(X),int(Y)   # light and shade follow the blocks of the heart
                c='r' if a+b<5 or (b==0 and a<11) else 'm' if a*1.0+b>=14 or (a==12 and b>2) else 'R'
                if up_:c={'r':'h','R':'r','m':'R'}[c]
                elif lf and a+b<8:c='r'
                if dn or rt:c={'r':'R','h':'r','R':'m','m':'M'}[c]
                s.p(x,y,c)
            else:
                c='N'
                if up_ or u2:c='#'
                if dn and Y>5:c='M'
                s.p(x,y,c)
    if full:
        for a,b,w,h,c in((2,1.5,2,1,'w'),(1.5,2.5,1,1.5,'w'),(2.5,2.5,1,.5,'h')):
            for j in range(int(h*Q)):
                for i in range(int(w*Q)):s.p(PAD+int(a*Q)+i,PAD+int(b*Q)+j,c)
    return s
@ui
def heart_full():return heart(1)
@ui
def heart_empty():
    s=heart(0)
    return s
@ui
def heart_trace():
    s=heart(1);return s.swap({c:'h' for c in 'rRmMhw'})
@ui
def heart_rim():
    s=S(HW,HH)
    for y in range(HH):
        for x in range(HW):
            if IN[y,x]:continue
            if R1[y,x]:s.p(x,y,'#')
            elif R3[y,x]:
                def o(i,j):return not(0<=y+j<HH and 0<=x+i<HW and R3[y+j,x+i])
                outer=o(0,-1) or o(-1,0) or o(1,0) or o(0,1)
                t=o(0,-1);l=o(-1,0);r=o(1,0);b=o(0,1)
                if t:c='W' if x<HW*.45 else 'Y'
                elif l:c='Y' if y<HH*.5 else 'y'
                elif b:c='O'
                elif r:c='o' if y<HH*.5 else 'O'
                else:c='y' if y<HH*.42 and x<HW*.8 else 'o'
                s.p(x,y,c)
            elif R4[y,x]:s.p(x,y,'#')
    return s
def wood(s,x0,y0,x1,y1,seed=3):
    r=np.random.RandomState(seed)
    for y in range(y0,y1):
        for x in range(x0,x1):s.p(x,y,'7')
    for _ in range(int((x1-x0)*(y1-y0)/70)):
        x=r.randint(x0,x1);y=r.randint(y0,y1);n=r.randint(3,11);c='89'[r.randint(2)]
        for i in range(n):
            if x+i<x1:s.p(x+i,y,c)
def frame(s,x,y,w,h,g='YyoO',corner=True):
    """outline, a thin gold line lit from the top left, its shadow"""
    for i in range(w):s.p(x+i,y,'#');s.p(x+i,y+h-1,'#')
    for j in range(h):s.p(x,y+j,'#');s.p(x+w-1,y+j,'#')
    for i in range(1,w-1):s.p(x+i,y+1,g[1]);s.p(x+i,y+h-2,g[3])
    for j in range(1,h-1):s.p(x+1,y+j,g[1] if j<h*.6 else g[2]);s.p(x+w-2,y+j,g[2] if j<h*.6 else g[3])
    for i in range(2,w-2):s.p(x+i,y+2,'0')
    for j in range(2,h-2):s.p(x+2,y+j,'0')
    for a,b in((x,y),(x+w-1,y),(x,y+h-1),(x+w-1,y+h-1)):s.p(a,b,'_')
    for a,b in((x+1,y+1),(x+w-2,y+1),(x+1,y+h-2),(x+w-2,y+h-2)):s.p(a,b,'#')
    if corner:
        for cx,cy,i,j in((x+2,y+2,1,1),(x+w-3,y+2,-1,1),(x+2,y+h-3,1,-1),(x+w-3,y+h-3,-1,-1)):
            c='YyO' if j>0 and i>0 else 'yoO'
            for a,b,t in((0,0,c[0]),(1,0,c[1]),(0,1,c[1]),(2,0,c[1]),(0,2,c[1]),(1,1,c[2])):s.p(cx+a*i,cy+b*j,t)
def slot(s,x,y,n,fillc='X'):
    """a hollow in the wood, as Minecraft slots: dark top left, lit bottom right"""
    for j in range(n):
        for i in range(n):
            e=i==0 or j==0;f=i==n-1 or j==n-1
            c='#' if e and not f else '8' if f and not e else '9' if e and f else fillc
            if not(e or f) and (i==1 or j==1):c='0' if fillc=='X' else c
            s.p(x+i,y+j,c)
    for j in (1,):
        for i in range(1,n-1):s.p(x+i,y+j,'#')
BW,BH=200,42;SL=(7,39,131,163);SN=30
@ui
def bar():
    s=S(BW,BH);wood(s,2,2,BW-2,BH-2);frame(s,0,0,BW,BH)
    for x in range(3,BW-3):
        if s.at(x,3) in '789':s.p(x,3,'8')
        if s.at(x,BH-3) in '789':s.p(x,BH-3,'9')
    for x in SL:slot(s,x,6,SN)
    return s
@ui
def active():
    n=SN+4;s=S(n,n)
    for j in range(n):
        for i in range(n):
            e=min(i,j,n-1-i,n-1-j)
            if e==0:s.p(i,j,'#')
            elif e==1:s.p(i,j,'W' if (j==1 and i<n-2) or (i==1 and j<n-2) else 'o')
            elif e==2:s.p(i,j,'y' if (j==2 and i<n-3) or (i==2 and j<n-3) else 'O')
            elif e==3:s.p(i,j,'#')
    for a,b in((0,0),(n-1,0),(0,n-1),(n-1,n-1)):s.p(a,b,'_')
    return s
def button(n):
    s=S(n,n);wood(s,2,2,n-2,n-2,n);frame(s,0,0,n,n,corner=False);slot(s,3,3,n-6)
    for a,b,c in((2,2,'Y'),(n-3,2,'y'),(2,n-3,'y'),(n-3,n-3,'o')):s.p(a,b,c)
    return s
@ui
def btn():return button(28)
@ui
def btn_s():return button(22)
def plate(w,h,seed=5):
    s=S(w,h);wood(s,2,2,w-2,h-2,seed);frame(s,0,0,w,h,corner=False)
    for x in range(3,w-3):
        s.p(x,3,'8')
    for a,b,c in((2,2,'Y'),(w-3,2,'y'),(2,h-3,'y'),(w-3,h-3,'o')):s.p(a,b,c)
    return s
@ui
def plate_coin():return plate(66,19)
@ui
def plate_time():return plate(72,30,9)
@ui
def portrait():
    n=34;s=S(n,n);wood(s,2,2,n-2,n-2,4);frame(s,0,0,n,n)
    for j in range(4,n-4):
        for i in range(4,n-4):s.p(i,j,'#' if i==4 or j==4 or i==n-5 or j==n-5 else '_')
    return s
C.update({'%':'#45291c','&':'#382319','+':'#3a2c22','=':'#594333','$':'#ffc690','~':'#e3ab7c','^':'#965a44','!':'#f49a7d','?':'#37773b','*':'#ffffec','|':'#efb07c'})
FACE="""
%%%%++=+
%%$&++%%
$$$$$$%&
$&&$$&!$
$*?$$?*$
$$$~~$!$
$$$^^$!$
|$$$$$$|"""
@ui
def face():
    s=S(24,24);R=FACE.strip().split('\n')
    s.each(lambda x,y:R[y//3][x//3])
    for x in range(0,6):s.p(x,6,'&')   # the fringe drops one dot lower, as his hair does
    for x in range(9,18):s.p(x,3,'+')
    for x in range(18,24):s.p(x,8,'&')
    for x in range(6,9):s.p(x,2,'&')
    return s
@ui
def rule():
    """the line under the name of a place"""
    w=121;s=S(w,9);m=w//2
    for x in range(1,w-1):
        d=abs(x-m);c='y' if d<30 else 'o' if d<44 else 'O' if d<54 else 'q'
        if d>4:s.p(x,4,c)
    for d in range(4):
        for i in range(-d,d+1):s.p(m+i,1+d,'Y' if i<0 else 'y');s.p(m+i,7-d,'o' if i<0 else 'O')
    for i in range(-3,4):s.p(m+i,4,'y' if i<0 else 'o')
    s.p(m-1,3,'W');return s.outline()
@ui
def key():
    s=S(9,11)
    for y in range(11):
        for x in range(9):
            e=x in(0,8) or y in(0,10);s.p(x,y,'#' if e else 'O' if (x==1 or y==1) else 'q' if (x==7 or y==9) else 'X')
    for a,b in((0,0),(8,0),(0,10),(8,10)):s.p(a,b,'_')
    return s
@ui
def hidden():
    s=S(11,11)
    for y in range(11):
        for x in range(11):
            e=x in(0,10) or y in(0,10);s.p(x,y,'#' if e else 'O' if (x==1 or y==1) else 'q' if (x==9 or y==9) else 'X')
    for a,b in((0,0),(10,0),(0,10),(10,10)):s.p(a,b,'_')
    for x in range(3,8):s.p(x,5,'y')
    return s
if __name__=='__main__':
    sheet([U[n]() for n in('heart_full','heart_empty','btn','btn_s','portrait','face','plate_coin','plate_time')],'ui.png',k=5,W=4,cell=74)
    a=S(HW,HH);a.paste(heart(0),0,0);a.paste(heart(1),0,0);a.paste(U['heart_rim'](),0,0)
    import art
    b=S(206,70);b.paste(U['bar'](),3,22);b.paste(U['active'](),3+5,22+4)
    for x,n in zip(SL,('sword','bow','roll','upgrade')):b.paste(art.A[n](),3+x+2,22+8)
    b.paste(a,3+(BW-HW)//2,2);sheet([b],'bar.png',k=7,W=1,cell=206)
    im=cv2.imread('bar.png');cv2.imwrite('bar.png',im[68*7-10:139*7])
