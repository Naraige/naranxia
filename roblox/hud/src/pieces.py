from kit import *
from dock import slot,crest
TAU=math.tau
def rows(s,pal,name):
    R_=s.split();g=G(len(R_[0]),len(R_))
    for y,r in enumerate(R_):
        for x,c in enumerate(r):g.p(x,y,H(pal[int(c)]))
    save(g,name);return g
CUT='4455430 4565330 4553330 3433320 3333220 3332220 2222210 2211110 1111110'
rows(CUT,['#2a0713','#5e0d24','#96152c','#cf2a38','#f0544d','#ffa088','#fff3e4'],'seg_health')
rows(CUT,['#3a1404','#7c3206','#b9570a','#ea8a16','#ffb52e','#ffe07a','#fffbe4'],'seg_roll')
rows(CUT,['#9a8a7c','#c9bcae','#e6dccf','#fff8ec','#ffffff','#ffffff','#ffffff'],'seg_ghost')
rows('1111110 1222110 1211110 1111110 1111110 1111110 1111110 1111110 0000000',['#14080a','#26110f','#33181a'],'seg_empty')
rows('44444430 22222210',['#1a0b34','#4a2391','#6a3cc4','#8c5ae0','#c3a0ff'],'seg_throne')
s=G(27,30)   # the chosen slot
rim(s,1,4,25,28,31,2,2);s.r(3,6,23,26,CLEAR);s.m(9,0,CROWN9,CP)
for x,y in((1,16),(25,16)):s.p(x,y,GD[5]);s.p(x,y-1,GD[4])
outline(s);save(s,'slot_on')
def plate(w,h,seed,name):   # a wooden sign with a pointed gold end
    g=G(w+2,h+2);board(g,1,1,w-9,h,seed,dens=.8);rnd=R(seed);t=runs(w,rnd,[(4,3),(5,2),(3,1)]);b=runs(w,rnd,[(1,2),(2,2)])
    for x in range(1,w-8):g.p(x,1,GD[t[x]]);g.p(x,2,GD[b[x]]);g.p(x,h,GD[b[(x+9)%w]])
    for y in range(1,h+1):
        k=abs(y-(h+1)/2);e=int(w-8+(h/2-k))
        for x in range(w-10,e+1):g.p(x,y,GD[5 if x==e and y<h/2 else 4 if y<h*.3 else 3 if y<h*.55 else 2 if y<h*.8 else 1])
        g.p(w-11,y,INK)
    stud(g,w-6,(h+1)//2);outline(g);save(g,name);return g
plate(70,15,5,'plate_coin')
f=G(38,38)   # the portrait
rim(f,1,1,36,36,41,3,3);rim(f,4,4,33,33,42,1,1,);f.r(5,5,32,32,CLEAR)
for x in range(4,34):f.p(x,4,INK);f.p(x,33,INK);f.p(4,x,INK);f.p(33,x,INK)
for a,b in((4,4),(33,4),(4,33),(33,33)):stud(f,a-1 if a<9 else a+1,b-1 if b<9 else b+1)
outline(f);save(f,'portrait')
t=G(98,34)   # the throne clock
board(t,5,7,92,30,17,plank=12,dens=.8);rim(t,3,5,94,32,18,3,3)
for x0,d in((9,1),(88,-1)):
    for i in range(5):
        for k in range(3):
            X=x0+d*(i if i<3 else 4-i)+d*k*0;t.p(x0+d*i,12+abs(i-2)+k*5,GD[2 if k==1 else 1])
outline(t);save(t,'plate_time')
def cloth(fr,n=8):   # the house pennant: violet, a gold chevron, and wind in it
    g=G(25,50);ph=fr/n*TAU
    for y in range(4,48):
        d=(y-4)/44;sx=round(math.sin(ph-d*4.2)*d*2.4)
        for x in range(-8,9):
            end=46-abs(x) if y>34 else 99
            if y>end:continue
            w=math.sin(x*.62+d*3.5-ph)*.8+math.sin(ph-d*4.2+1.2)*.45;v=2+(1 if w>.62 else -1 if w<-.62 else 0)-(1 if y<7 else 0)
            c=VI[max(0,min(4,v))];hem=abs(x)==8 or y==end
            if hem:c=GD[max(1,min(4,v+(1 if x<0 else 0)))]
            elif abs(x)==7 or y==end-1:c=VI[max(0,v-1)]
            k=y-18-abs(x)
            if 0<=k<4 and abs(x)<7:c=GD[[4,3,3,1][k]] if v>=2 else GD[[3,2,2,0][k]]
            m=(y-9,x+3)
            if 0<=m[0]<4 and 0<=m[1]<7 and ['h..h..h','hh.h.hh','hmhmhmd','dmmdmmd'][m[0]][m[1]] in 'hmd':c=GD[{'h':4,'m':3,'d':1}[['h..h..h','hh.h.hh','hmhmhmd','dmmdmmd'][m[0]][m[1]]]]
            g.p(12+x+sx,y,c)
    for x in range(1,24):g.p(x,2,GD[5] if x<7 else GD[4] if x<15 else GD[3]);g.p(x,3,GD[2] if x<15 else GD[1])
    for X in(1,23):g.p(X,1,GD[4]);g.p(X,2,GD[3]);g.p(X,3,GD[1]);g.p(X+(-1 if X<9 else 1),2,GD[2])
    return outline(g)
def flag(fr,n=8):
    g=G(24,26);ph=fr/n*TAU
    for y in range(1,26):g.p(2,y,GD[4] if y%7 else GD[5]);g.p(3,y,GD[1])
    g.p(2,0,GD[5]);g.p(3,0,GD[3])
    for x in range(18):
        a=x/18;oy=round(math.sin(a*5.2-ph)*a*2.2);sh=math.sin(a*5.2-ph+1.1)
        for y in range(13):
            lim=17-abs(y-6)*.0-(5-abs(y-6)*1.0 if x>11 else 0)*(1)
            if x>11 and abs(y-6)<(x-11)*.9:continue
            v=3 if sh>.35 else 2 if sh>-.5 else 1
            c=VI[v]
            if y in(0,12):c=GD[v+1 if y==0 else v]
            k=x-4-abs(y-6)
            if 0<=k<3 and 0<y<12 and False:c=GD[3]
            k=x-(8-abs(y-6))
            if 0<=k<3 and 0<y<12:c=GD[min(5,v+1)] if k<2 else GD[1]
            g.p(4+x,y+4+oy,c)
    return outline(g)
def sheet(fn,name,n=8):
    fs=[fn(i) for i in range(n)];o=G(fs[0].w*n,fs[0].h)
    for i,q in enumerate(fs):o.a[:,i*q.w:(i+1)*q.w]=q.a
    save(o,name);return fs
sheet(cloth,'pennant');sheet(flag,'flag')
# announcement ribbons, one cloth per rarity
RB={'common':['#1f232f','#3a4154','#5a647c','#7c88a4','#a4b0c8'],'rare':['#0b2a1a','#125030','#1c7a44','#2ea55a','#62d07e'],'epic':['#170930','#2f155f','#4c2394','#6b38c0','#9866e6'],'legend':['#3d1203','#7a3006','#b65a0c','#e08c1a','#ffc247'],'throne':['#2a0914','#5a1226','#8a1d37','#b53249','#dd6159']}
def ribbon(pal,name,w=230,h=36):
    P=[H(c) for c in pal];g=G(w,h)
    for fl in(0,1):
        for y in range(9,34):
            for x in range(0,34):
                if x<2+(11-abs(y-21))*.8:continue
                v=1 if x<20 else 0
                if x<28 and math.sin(x*.55+y*.05)>.7:v+=1
                c=P[v]
                if y in(11,31):c=GD[2 if x<22 else 1]
                g.p(w-1-x if fl else x,y,c)
        for i in range(8):   # the fold
            for y in range(27,27+8-i):g.p(w-1-(26+i) if fl else 26+i,y,P[0])
    X0,X1=26,w-27
    for x in range(X0,X1+1):
        e=min(x-X0,X1-x)
        for y in range(2,27):
            m=x if x<=w/2 else w-1-x;s=math.sin(m*.21+y*.085)+math.sin(m*.083+2+y*.03)*.75;v=2
            if e<9-(y-2)*.16:v=1
            elif e>11 and s>1.38:v=3
            elif e>11 and s>1.2 and (x+y)%2:v=3
            elif e>11 and s<-1.36:v=1
            elif e>11 and s<-1.2 and (x+y)%2:v=1
            c=P[v if y<22 else max(1,v-1)] if y>4 else P[min(4,v+1)]
            if y in(5,23):c=GD[4 if (x//9)%3 else 5] if y==5 else GD[2 if (x//11)%3 else 3]
            if y in(6,24):c=P[max(0,v-1)]
            g.p(x,y,c)
    for cx in(X0+12,X1-12):
        for i in range(-5,6):
            for k in range(3):g.p(cx+i,11+abs(i)+k-1,GD[[4,3,1][k]])
    outline(g);save(g,name)
for n,p in RB.items():ribbon(p,'ribbon_'+n)
ru=G(171,13)   # the rule under the name of the place
rnd=R(3);t=runs(171,rnd,[(4,3),(5,2),(3,2)],5,18);b=runs(171,rnd,[(2,2),(1,2)],5,18)
for x in range(8,163):
    if abs(x-85)>7:ru.p(x,6,GD[t[x]]);ru.p(x,7,GD[b[x]])
for d in(-1,1):
    c=85+d*78
    for y in range(-4,5):
        for x in range(-4,5):
            if abs(x)+abs(y)<=4:ru.p(c+x,6+y,GD[4 if x+y<-1 else 3 if x+y<2 else 1])
    stud(ru,c,6)
    for i in range(3):ru.p(85+d*(12+i*4),4,GD[3]);ru.p(85+d*(12+i*4),9,GD[1])
ru.m(81,2,CROWN9,CP);outline(ru);save(ru,'rule')
k=G(11,12);k.r(1,1,9,8,H('#efe2c4'));k.r(1,1,9,1,H('#fffaf0'));k.r(1,1,1,8,H('#fffaf0'));k.r(9,2,9,8,H('#cdb994'));k.r(1,9,9,10,H('#8d7350'))
for a,b in((1,1),(9,1),(1,10),(9,10)):k.p(a,b,CLEAR)
outline(k);save(k,'key')
b=G(30,20);board(b,1,1,28,18,77,base=3,dens=.3);b.r(4,4,25,15,WD[2])   # a plain wooden button for the page
for x in range(4,26):b.p(x,4,WD[1]);b.p(x,15,WD[4])
for y in range(4,16):b.p(4,y,WD[1])
for a,c in((1,1),(28,1),(1,18),(28,18)):b.p(a,c,CLEAR)
outline(b);save(b,'button')
tp=G(22,16);board(tp,1,1,20,14,9,base=1,dens=.2);rim(tp,1,1,20,14,8,1,1);outline(tp);save(tp,'tip')
# the light in a slot, by kind, dithered up from the foot
for n,c in(('violet','#6a35c8'),('red','#a31d2a'),('green','#1f8a3c'),('gold','#b8700f'),('blue','#2a50b8')):
    o=G(19,19);c=H(c)
    for y in range(19):
        for x in range(19):
            if (x in(0,18)) and (y in(0,18)):continue
            d=math.hypot((x-9)/11,(y-17)/15);v=1-d;B=((x%2)*2+(y%2)*3)%4/4*.16
            a=.85 if v>.62+B else .6 if v>.38+B else .34 if v>.14+B else 0
            if a:o.p(x,y,c[:3]+(int(a*255),))
    save(o,'light_'+n)
b=G(11,10);b.r(1,1,9,8,WD[0]);b.r(1,1,9,1,WD[3]);b.r(3,4,7,5,GD[3]);b.r(3,4,7,4,GD[4]);outline(b);save(b,'badge_off')
c=G(41,41);crest(c,20,20);c.m(14,13,CROWN13,CP);outline(c);save(c,'crest')
gl=G(41,41)
for y in range(41):
    for x in range(41):
        d=abs(x-20)+abs(y-20)
        if d<14.5:gl.p(x,y,H('#ffdf7a',int(150*(1-d/16))))
gl.m(14,13,CROWN13,{k:H('#fffbe0') for k in 'hmdrbB'});save(gl,'crest_glow')
