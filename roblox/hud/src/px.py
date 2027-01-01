"""Pixel bench for the Naranxia HUD. One palette, one light (top left), one dark outline, one dot size for every piece.
A sprite is a grid of letters; each letter is one colour of the palette below."""
import numpy as np, cv2, math
C={'#':'#1a0c10',
'W':'#fff8d6','Y':'#ffe27a','y':'#ffbe2e','o':'#e38a1b','O':'#a9560f','q':'#64300f',                 # gold
'w':'#ffffff','s':'#dbe4f4','S':'#a9b6d3','d':'#7583ab','D':'#495480','k':'#2a2f50',                 # steel
'l':'#d3b0ff','p':'#9d66f0','P':'#6b37c6','v':'#442089','V':'#281156',                               # violet
'h':'#ffc2ae','r':'#ff6a5c','R':'#e62a38','m':'#ab1430','M':'#6b0a26','N':'#3c0618',                 # red
'e':'#dcff8f','g':'#8fe540','E':'#43b432','F':'#1d7d33','f':'#0e4a2b',                               # green
'c':'#bfe8ff','b':'#58aeff','B':'#256bec','u':'#1a45b6','U':'#112a74',                               # blue
't':'#d9a066','T':'#a8683c','n':'#78432b','x':'#4b251b','X':'#2a1310',                               # wood
'i':'#fff6de','I':'#ecd6ab','j':'#c29e78','J':'#835f52',                                             # bone
'1':'#0d1436','2':'#141f52','3':'#1e3175','4':'#0a0f22','5':'#1a2334','6':'#2b394c',                 # night
'a':'#ffcb9a','A':'#e8a878','z':'#f79a86','Z':'#96584a','H':'#3a2318','K':'#54362a','G':'#2f6b3c'}   # face
def rgb(c):h=C[c];return tuple(int(h[i:i+2],16) for i in(1,3,5))
class S:
    def __init__(s,w,h):s.w,s.h=w,h;s.g=[['.']*w for _ in range(h)]
    def at(s,x,y):return s.g[y][x] if 0<=x<s.w and 0<=y<s.h else '.'
    def p(s,x,y,c):
        if 0<=x<s.w and 0<=y<s.h and c!=' ':s.g[y][x]='.' if c=='_' else c
    def art(s,x,y,rows,w=None):
        rows=[r for r in rows.strip('\n').split('\n')];n=w or max(map(len,rows))
        for j,r in enumerate(rows):
            assert len(r)<=n,(j,r,len(r),n)
            for i,c in enumerate(r):
                if c!='.':s.p(x+i,y+j,c)
        return s
    def each(s,f):
        for y in range(s.h):
            for x in range(s.w):
                c=f(x,y)
                if c:s.p(x,y,c)
        return s
    def outline(s,c='#',diag=False):
        o=[r[:] for r in s.g];nb=((1,0),(-1,0),(0,1),(0,-1))+(((1,1),(-1,-1),(1,-1),(-1,1)) if diag else ())
        for y in range(s.h):
            for x in range(s.w):
                if s.g[y][x]=='.' and any(s.at(x+i,y+j)!='.' for i,j in nb):o[y][x]=c
        s.g=o;return s
    def paste(s,t,x,y):
        for j in range(t.h):
            for i in range(t.w):
                if t.g[j][i]!='.':s.p(x+i,y+j,t.g[j][i])
        return s
    def swap(s,f):
        s.g=[[f.get(c,c) for c in r] for r in s.g];return s
    def im(s):
        a=np.zeros((s.h,s.w,4),np.uint8)
        for y in range(s.h):
            for x in range(s.w):
                if s.g[y][x]!='.':r,g,b=rgb(s.g[y][x]);a[y,x]=(b,g,r,255)
        return a
def up(a,k):return np.repeat(np.repeat(a,k,0),k,1)
def over(bg,a,x,y):
    h,w=a.shape[:2];al=a[...,3:].astype(np.float32)/255;bg[y:y+h,x:x+w]=(bg[y:y+h,x:x+w]*(1-al)+a[...,:3]*al).astype(np.uint8)
def sheet(its,path,k=10,W=4,cell=27,col=(18,24,58)):
    R=-(-len(its)//W);bg=np.full((R*cell*k,W*cell*k,3),col,np.uint8)
    for i,s in enumerate(its):
        a=up(s.im() if isinstance(s,S) else s,k);over(bg,a,(i%W)*cell*k+(cell*k-a.shape[1])//2//k*k,(i//W)*cell*k+(cell*k-a.shape[0])//2//k*k)
    cv2.imwrite(path,bg)
