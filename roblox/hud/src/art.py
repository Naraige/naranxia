from px import *
A={}
def icon(f):A[f.__name__]=f;return f
@icon
def sword():
    s=S(26,26)
    def f(x,y):
        u=25-y;a=x+u;d=x-u
        # pommel, grip, guard, blade: everything lies on the diagonal, as tools do in Minecraft
        if 19<=a<=48 and abs(d)<=3 and abs(d)<=48-a:
            if a<42 and d in(0,1):return 'pP'[d]
            return {-3:'s',-2:'w',-1:'s',0:'s',1:'S',2:'S',3:'d'}[d]
        if 6<=a<=14 and abs(d)<=1:return ('Y' if a==10 and d<1 else 'o' if a==10 else 'pPv'[d+1])
        if 15<=a<=18 and abs(d)<=9:
            if abs(d)<=1:return {18:'h',17:'r',16:'R',15:'m'}[a]
            return ({18:'W',17:'Y',16:'y',15:'o'} if d<0 else {18:'Y',17:'y',16:'o',15:'O'})[a]
        if 19<=a<=22 and 7<=abs(d)<=9:return ('Y' if abs(d)==9 else 'y') if d<0 else ('y' if abs(d)==7 else 'o')
    s.each(f)
    s.art(1,21,"""
.Yy.
YYyo
yyoO
.oO.""")
    return s.outline()
@icon
def bow():
    s=S(26,26);cx,cy=3.0,22.0
    def f(x,y):
        r=math.hypot(x-cx,y-cy);t=math.degrees(math.atan2(cy-y,x-cx))
        if 16.6<=r<20.1 and -2<=t<=92:
            b=0 if r>=18.9 else 1 if r>=17.7 else 2   # outer, middle, inner face
            k=min(t,90-t)
            if k<5:return 'WYy'[b] if t>45 else 'Yyo'[b]
            if k<20:return 'lpP'[b] if t>45 else 'pPv'[b]
            if k<25:return 'WYo'[b] if t>45 else 'YyO'[b]
            if k<35:return 'lpP'[b] if t>45 else 'pPv'[b]
            return 'tTn'[b] if t>45 else 'TTx'[b]
    s.each(f)
    for i in range(18):
        x,y=4+i,5+i
        if s.at(x,y)=='.':s.p(x,y,'I')
    # the arrow, across the grip
    for i in range(3,19):s.p(i+2,24-i,'t');s.p(i+3,24-i,'n')
    s.art(18,1,"""
..wwws
.wwssS
..ssSd
.sSSdd
n.SdD.
...D..""")
    s.art(3,17,"""
..hr...
.hrR...
hrRn...
rRnmm..
.nRRm..
..mm...""")
    return s.outline()
def cube(s,ox,oy,W,H,pips,tone='wsSd'):
    n=W//4   # pairs of columns from the edge to the middle: stairs of 2 by 1, as block icons
    for x in range(W):
        k=x//2 if x<W//2 else (W-1-x)//2
        for y in range(n-1-k,n+k):s.p(ox+x,oy+y,'w')
        for j in range(H):s.p(ox+x,oy+n+k+j,'s' if x<W//2 else 'S')
    for x in range(W):   # lit ridge, dark foot
        k=x//2 if x<W//2 else (W-1-x)//2;s.p(ox+x,oy+n+k,'w' if x<W//2 else 's');s.p(ox+x,oy+n+k+H-1,'S' if x<W//2 else 'd')
    for j in range(H):s.p(ox+W//2-1,oy+n+n-1+j,'w');s.p(ox+W-1,oy+n+j,'d');s.p(ox+W//2,oy+2*n-1+j,'s' if j<H-1 else 'd')
    for f,i,j,w,h,c in pips:
        for a in range(w):
            for b in range(h):
                if f=='t':s.p(ox+i+a,oy+j+b,c)
                else:
                    X=i+a if f=='l' else W//2+i+a;k=X//2 if X<W//2 else (W-1-X)//2;s.p(ox+X,oy+n+k+j+b,c)
CYC="""
....eeeee....e
..eeggggge..eg
.egggEEggggegg
.eggE..EEggggg
egg......ggggE
egg.....gggggE
gg............
gg............
gE..........EE
gEE.........EF
.EE........EEF
.EEEE....EEEF.
..EEEEEEEEFF..
....EEEFFF...."""
T1=[('t',8,3,4,3,'R'),('t',7,4,6,1,'R'),('t',8,3,2,1,'r'),('t',10,5,2,1,'m')]
def spots(f,ps,c,w=2,h=2):return [(f,a,b,w,h,c) for a,b in ps]
TOP={2:[(4,4),(14,4)],3:[(4,4),(9,4),(14,4)],5:[(4,4),(14,4),(9,1),(9,7),(9,4)],6:[(4,4),(14,4),(7,2),(11,2),(7,6),(11,6)]}
def die(top,l,r_):
    s=S(26,26);t=T1 if top==1 else spots('t',TOP[top],'v',3 if top<6 else 2,1);cube(s,1,1,20,11,t+spots('l',l,'v')+spots('r',r_,'V'))
    s.outline();t=S(26,26);t.art(11,11,CYC);t.outline();return s.paste(t,0,0)
@icon
def roll():return die(1,[(2,2),(6,6)],[(2,2),(6,2)])
FR={'roll1':lambda:die(5,[(4,4)],[(2,1),(6,1)]),'roll2':lambda:die(3,[(2,1),(6,1),(2,7),(6,7)],[(4,2)]),'roll3':lambda:die(6,[(2,1),(4,4),(6,7)],[(2,2),(6,2)])}
@icon
def upgrade():
    s=S(26,26)
    def f(x,y):
        X=min(x,25-x);L=x<13
        if 1<=y<=13 and X>=13-y:
            if X==13-y:return 'e' if L else 'g'
            if y>=12:return 'E' if L else 'F'
            if X==14-y:return 'e' if L else 'E'
            return 'g' if L else 'E'
        if 14<=y<=24 and X>=8:
            if X==8:return 'e' if L else 'F'
            if y>=23:return 'E' if L else 'F'
            return 'g' if L else 'E'
    s.each(f)
    for x,y in((12,2),(11,3),(10,4),(9,15),(9,16)):s.p(x,y,'W')
    return s.outline()
@icon
def castle():
    s=S(20,20)
    s.art(1,1,'''
........oRRr......
........oRRRm.....
........o.........
........Rm........
.......rRmM.......
..o....rRmM....o..
..R...rRRmmM...R..
.rRm..rRRmmM..rRm.
.rRm.rRRRmmMM.rRm.
rRRmMyyyyyoOOrRRmM
wsSSdsSSYYSSdwsSSd
wSSSdsSSyySSdwSSSd
sSYSdsSddddSdsSYSd
sSySdsdXXXXDdsSySd
sSSSdsdnTTnDdsSSSd
sSSSdSdnTTnDDsSSSd
sSSSdSdnTynDDsSSSd
SddddSDnTTnDDSdddD''')
    return s.outline()
@icon
def emote():
    s=S(20,20)
    def f(x,y):
        if math.hypot(x-9.5,y-9.5)>9.1:return
        if math.hypot(x-8.2,y-8.0)>10.1:return 'O'
        if math.hypot(x-8.5,y-8.3)>8.6:return 'o'
        if math.hypot(x-10.6,y-10.9)>8.9:return 'Y'
        return 'y'
    s.each(f)
    s.art(5,3,'''
WW
W.''')
    s.art(6,6,'''
wX....wX
XX....XX
XX....XX''');s.art(4,9,'''
rr........rr
rz........Rr''')
    s.art(6,11,'''
NNNNNNNN
MwwwwwwN
.MmmmmM.
..MrrM..''')
    return s.outline()
@icon
def helmet():
    s=S(20,20)
    s.art(1,1,'''
......cbbbB.......
.....cbbBBBBu.....
....cbbBBBBBBuu...
....cbByyBBBBBuu..
....wsYyosSBBBuU..
...wssYyoSSdBBuU..
..wssSYyoSSSdBuuU.
..wsSSYyoSSSdBBuU.
.YYYYYYyoyyyooBuU.
.yXXXXXyoXXXXOBuU.
.sXXXXXyoXXXXduuU.
.sSSSSSyoSSSSdUU..
.wsXsXsyoSXSXd....
.ssXsXsyoSXSXd....
..sSSSSyoSSSd.....
..YYySSyoSSyo.....
....yyyyoooO......
......oooO........''')
    return s.outline()
@icon
def armour():
    s=S(20,20)
    s.art(1,1,"""
....yY......yo....
.wssyYy....yyoSSd.
wsSSSyYyyyyyoSSSSd
wSSSSSyYyyyoSSSSdd
sSSSSwwsyyoSSdSSdD
sSSSdwsSSSSSSdsSdD
YYyyDwsSbBSSSdyyoO
oyyoDwsSBuSSSdyyOO
.oO..wsSSSSSSd.oO.
.....dddddDDDD....
.....wssSSSSdD....
.....ddddDDDDD....
.....wsSSSSSdD....
....YYyyRmyyoO....
....wsSSooSSdD....
...wsSSSooSSSdD...
...sSSSdooSSSdD...
...YYyyyooyyooO...""")
    return s.outline()
@icon
def dice():
    s=S(16,16);cube(s,2,2,12,7,[('t',4,2,4,1,'R'),('t',5,1,2,1,'r'),('t',5,3,2,1,'m'),('l',2,2,2,2,'v'),('r',0,1,2,2,'V'),('r',4,4,2,2,'V')]);return s.outline()
@icon
def luck():
    s=S(16,16)
    s.art(1,1,"""
...eg..eg.....
..eggEegggE...
.egggEegggEE..
eggggEegggEEE.
gggEEEggEEEEF.
.EEEEFEEEEFF..
..eeeYYeeeF...
.egggEFegggE..
egggEEFggggEE.
gggEEF.EgEEEF.
.EEEEF.EEEEF..
..EFF..FEFFE..
.........FfEF.
...........fEF""")
    return s.outline()
@icon
def coin():
    s=S(15,15)
    s.art(1,1,"""
....YYYYY....
..YYyyyyyoo..
.Yyyyyyyyyyo.
.YyOyyOyyOyo.
YyyOyOOOyOyyo
YyyOOOOOOOyyo
YyyOOOOOOOyyo
YyyWWWWWWWyyo
YyyOOOOOOOyyo
.yyWWWWWWWyo.
.yyyyyyyyyoo.
..oyyyyoooO..
....OOOOO....""")
    return s.outline()
@icon
def crown():
    s=S(20,17)
    s.art(1,1,"""
........Yo........
YY......yO......yo
Yy.....Yyyo.....yO
.y....Yyyyyo....o.
.Yy...YyyyyO...yO.
.YyY.YyyhRyyo.yyO.
.YyyyyyhRRmyyyyoO.
.YyyyyyRRmmyyyyoO.
.YyyyyyyRmyyyyyoO.
.YyhRyyyyyyyhRyoO.
.YyRmyyyyyyyRmyoO.
.yyyyyyyyyyyyyooO.
.WYYYYYYyyyyyyyoO.
.MMmMMmMMmMMmMMMN.
.ooyyyyyyyyooooOO.""")
    return s.outline()
@icon
def sky():
    s=S(24,24)
    def f(x,y):
        X,Y=x-11.5,y-11.5;r=math.hypot(X,Y)
        if r>11.1:return
        if r>8.6:
            if r>10.2:return 'Y' if X+Y<-5 else 'y' if X+Y<3 else 'o' if X+Y<9 else 'O'
            if r>9.3:return 'W' if X+Y<-8 else 'Y' if X+Y<-3 else 'y' if X+Y<5 else 'o'
            return '#'
        if y>=15:return '5' if y==15 else '4'
        return '1' if y<7 else '2' if y<11 else '3'
    s.each(f)
    for x,y in((7,6),(10,4),(17,11),(5,10),(10,9)):s.p(x,y,'c')
    s.p(8,11,'b');s.p(14,4,'b')
    s.art(12,6,"""
wwss
wSsS
ssSs
sSsd""")
    s.art(4,13,"""
.......4........
4.....444...4..4
44..444444.44444""")
    for x,y in((11,1),(12,1),(11,22),(12,22),(1,11),(1,12),(22,11),(22,12)):s.p(x,y,'M')
    return s.outline()
if __name__=='__main__':
    import sys
    k=sys.argv[1:] or list(A);sheet([A[n]() for n in k],'sheet.png',W=min(4,len(k)))
