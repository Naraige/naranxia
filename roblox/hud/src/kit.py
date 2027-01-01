"""Pixel toolkit of the Naranxia interface: palettes, wood, gold, stone, cloth. Every shape is drawn here, pixel by pixel."""
import numpy as np, math, random
from PIL import Image
def H(c,a=255):c=c.lstrip('#');return tuple(int(c[i:i+2],16) for i in(0,2,4))+(a,)
WD=[H(c) for c in('#1e0a09','#341511','#4f2218','#5f2c1c','#803f22','#a9623a','#d08c50')]
GD=[H(c) for c in('#3a1c0e','#7a4c1f','#ae7d2d','#d9ae41','#f5dd76','#fffbd2')]
ST=[H(c) for c in('#211b2e','#3b344b','#575069','#736c87','#938da8','#b9b4cb','#dedbea')]
RF=[H(c) for c in('#2a0914','#4d1022','#761b33','#9c2b42','#c64a52','#ee8370')]
VI=[H(c) for c in('#170930','#291154','#3f1b7e','#5a2aab','#7d49d6','#b189f4')]
PA=[H(c) for c in('#6e4c33','#a98459','#d9bb87','#f0dbaf','#fbeecb','#fffbe9')]
INK=H('#14080a');RUBY=[H(c) for c in('#4d0716','#a3162c','#e8374a','#ffb3a8')];SAPH=[H(c) for c in('#0f1f6b','#2450c8','#5aa2ff','#d9f0ff')]
CLEAR=(0,0,0,0)
class G:
    def __init__(s,w,h):s.w,s.h=w,h;s.a=np.zeros((h,w,4),np.uint8)
    def p(s,x,y,c):
        if 0<=x<s.w and 0<=y<s.h and c is not None:s.a[y,x]=c
    def q(s,x,y):return 0<=x<s.w and 0<=y<s.h and s.a[y,x,3]>0
    def r(s,x0,y0,x1,y1,c):
        for y in range(y0,y1+1):
            for x in range(x0,x1+1):s.p(x,y,c(x,y) if callable(c) else c)
    def m(s,x0,y0,rows,pal,flip=False):
        for j,row in enumerate(rows):
            for i,ch in enumerate(row[::-1] if flip else row):
                if ch in pal:s.p(x0+i,y0+j,pal[ch])
    def img(s):return Image.fromarray(s.a)
    def on(s,o,x,y):im=s.img();im.alpha_composite(o.img(),(x,y));s.a=np.array(im);return s
    def flip(s):o=G(s.w,s.h);o.a=s.a[:,::-1].copy();return o
def R(seed):return random.Random(seed)
def runs(n,rnd,tones,lo=3,hi=14):
    """tone per pixel along an edge, laid in strokes of uneven length, as by hand"""
    out=[];last=None
    while len(out)<n:
        t=rnd.choice([t for t,w in tones for _ in range(w) if t!=last or len(tones)==1]);out+=[t]*rnd.randint(lo,hi);last=t
    return out[:n]
def streaks(g,x0,y0,x1,y1,n,rnd,cols,lo=3,hi=10):
    for _ in range(n):
        l=rnd.randint(lo,hi);x=rnd.randint(x0,max(x0,x1-l));y=rnd.randint(y0,y1);c=rnd.choice(cols)
        for i in range(l):
            if x+i<=x1:g.p(x+i,y,c)
        if rnd.random()<.45 and y<y1:
            for i in range(2,l-1):g.p(x+i,y+1,c)
def board(g,x0,y0,x1,y1,seed,plank=0,base=2,dens=1.):
    """a calm wooden face: lit top edge, shaded foot, a few streaks of grain, joints between planks"""
    rnd=R(seed);g.r(x0,y0,x1,y1,WD[base]);w,h=x1-x0+1,y1-y0+1
    streaks(g,x0,y0+2,x1,y1-2,int(w*h/150*dens),rnd,[WD[base-1],WD[base-1],WD[base+1]])
    if plank:
        for y in range(y0+plank,y1-2,plank):
            for x in range(x0,x1+1):g.p(x,y,WD[1]);g.p(x,y+1,WD[base+1] if rnd.random()<.8 else WD[4])
    a=runs(w,rnd,[(5,4),(4,3),(6,1)]);b=runs(w,rnd,[(4,3),(3,3)]);c=runs(w,rnd,[(1,4),(0,2)])
    for i in range(w):g.p(x0+i,y0,WD[a[i]]);g.p(x0+i,y0+1,WD[b[i]]);g.p(x0+i,y1,WD[0]);g.p(x0+i,y1-1,WD[c[i]])
def rim(g,x0,y0,x1,y1,seed,t=2,cut=2,ink=True):
    """a raised gold rim: bright strokes above and left, dull below and right; corners are cut"""
    rnd=R(seed);w,h=x1-x0+1,y1-y0+1
    top=[[(5,2),(4,4),(3,1)],[(3,4),(2,2)],[(2,3),(1,2)]];bot=[[(1,3),(0,1)],[(2,3),(3,2)],[(4,1),(3,3)]]
    lf=[[(4,4),(5,1),(3,1)],[(2,3),(3,1)],[(1,1),(2,1)]];rt=[[(1,1),(2,1)],[(2,3),(3,1)],[(3,1),(4,1)]]
    if t==2:top=[top[0],[(2,3),(1,2)]];bot=[[(1,1),(2,1)],[(3,3),(2,1)]];lf=[lf[0],[(1,1),(2,1)]];rt=[[(1,2),(2,2)],[(3,2),(4,1)]]
    for k in range(t):
        T,B,L,Rr=runs(w,rnd,top[k]),runs(w,rnd,bot[k]),runs(h,rnd,lf[k],2,9),runs(h,rnd,rt[k],2,9);c=max(0,cut-k)
        for i in range(k+c,w-k-c):g.p(x0+i,y0+k,GD[T[i]]);g.p(x0+i,y1-k,GD[B[i]])
        for i in range(k+c,h-k-c):g.p(x0+k,y0+i,GD[L[i]]);g.p(x1-k,y0+i,GD[Rr[i]])
        for j in range(c+1):   # the cut corners
            for X,Y,v in((x0+k+j,y0+k+c-j,5 if k==0 else 3),(x1-k-j,y0+k+c-j,4 if k==0 else 2),(x0+k+j,y1-k-c+j,2),(x1-k-j,y1-k-c+j,1)):g.p(X,Y,GD[v])
def stud(g,x,y,c=RUBY):
    """a small jewel in a gold claw, five pixels wide"""
    for dx in range(-2,3):
        for dy in range(-2,3):
            d=abs(dx)+abs(dy)
            if d==2:g.p(x+dx,y+dy,GD[4] if dx+dy<0 else GD[3] if dx+dy==0 else GD[1])
            elif d<2:g.p(x+dx,y+dy,c[3] if (dx,dy)==(0,-1) else c[2] if (dx,dy) in((0,0),(-1,0)) else c[1])
def stone(g,x0,y0,x1,y1,seed,cyl=False,bw=9,bh=5,base=3,keep=None):
    """dressed stone in courses; cyl shades it round, lit from the left"""
    rnd=R(seed);tone={}
    for y in range(y0,y1+1):
        row=(y-y0)//bh;off=(bw//2 if row%2 else 0)
        for x in range(x0,x1+1):
            if keep and not keep(x,y):continue
            col=(x-x0+off)//bw;mx=(x-x0+off)%bw;my=(y-y0)%bh
            t=tone.setdefault((row,col),rnd.choice([0,0,0,0,-1,1]))
            s=0
            if cyl:
                u=(x-x0)/(x1-x0);s=1 if u<.22 else 0 if u<.58 else -1 if u<.84 else -2
            v=base+s
            if my==bh-1 or mx==bw-1:c=ST[max(0,v-2)]
            elif my==0:c=ST[min(6,v+1)] if (mx+row*3+col)%7<5 else ST[max(0,min(6,v+t))]
            elif mx==0:c=ST[min(6,v+1)]
            else:c=ST[max(0,min(6,v+t))]
            g.p(x,y,c)
def outline(g,c=INK,diag=False):
    al=g.a[...,3]>0;pad=np.pad(al,1);n=pad[:-2,1:-1]|pad[2:,1:-1]|pad[1:-1,:-2]|pad[1:-1,2:]
    if diag:n|=pad[:-2,:-2]|pad[:-2,2:]|pad[2:,:-2]|pad[2:,2:]
    g.a[n&~al]=c;return g
CROWN13=["......h......",".....hhh.....","h....hmh....h","hh..hhmhh..hh","hmh.hmmmh.hmh","hmmhhmbmhhmmd","hmmmmbBbmmmmd","hmmmmmbmmmmdd",".hmrmmmmmrmd.",".hhhhhhhhhhd.",".ddddddddddd."]
CROWN9=["....h....","h..hhh..h","hh.hmh.hh","hhhmmmhhm","hmmmmmmmd","hmrmbmrmd","mddddddd."]
CP={'h':GD[4],'m':GD[3],'d':GD[1],'r':RUBY[2],'b':SAPH[2],'B':SAPH[3]}
def save(g,name,k=4):
    im=g.img() if isinstance(g,G) else g;im.save(f'pix/{name}.png');im.resize((im.width*k,im.height*k),0).save(f'site/i/{name}.png',optimize=False)
