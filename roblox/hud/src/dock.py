from kit import *
W,HH=280,88
def arch(dx,y,hw,sp,r):dx=abs(dx);return dx<=hw if y>=sp else (dx+r-hw)**2+(sp-y)**2<=r*r
SP,BT,HW,RR=42,56,13,16
def tower(seed,glass):
    g=G(46,HH);rnd=R(seed);c=22.5
    for y in range(4,20):   # the roof: crimson tiles, flared at the eaves
        t=(y-4)/15;hw=1.5+14.5*t+6.5*t**3
        for x in range(46):
            d=x-c
            if abs(d)>hw:continue
            u=(d+hw)/(2*hw);v=4 if u<.16 else 3 if u<.42 else 2 if u<.74 else 1
            row=(y-4)//4;k=(y-4)%4
            if k==3:v-=1 if (x+row*2)%4 else 2
            elif k==0 and (x+row*2)%4 in(1,2) and y>5:v+=1
            g.p(x,y,RF[max(0,min(5,v))])
    for x in range(46):   # gold eaves and the shadow they cast
        if abs(x-c)<=22.5:g.p(x,20,GD[5] if 4<x<11 else GD[4] if x<26 else GD[3] if x<38 else GD[2]);g.p(x,21,GD[2] if x<30 else GD[1])
    g.m(20,0,["..hm..",".hhmd.",".hmmd.","..md.."],CP)
    stone(g,3,22,42,83,seed+1,cyl=True)
    for x in range(3,43):g.p(x,22,ST[0]);g.p(x,23,ST[1] if x%2 else g.a[23,x])
    stone(g,1,84,44,87,seed+2,cyl=True,bw=11,bh=4)
    for y in range(20,61):   # the window: gold tracery, then a bed of lead
        for x in range(46):
            d=x-c
            if y<=BT and arch(d,y,HW+4,SP,RR+4) and not arch(d,y,HW+3,SP,RR+3):g.p(x,y,ST[0])
            if y<=BT and arch(d,y,HW+3,SP,RR+3) and not arch(d,y,HW,SP,RR):
                k=next(i for i in range(3) if arch(d,y,HW+1+i,SP,RR+1+i))   # 0 inner .. 2 outer
                if y>=SP:v={2:4,1:3,0:1}[k] if d<0 else {2:1,1:2,0:3}[k]
                else:
                    l=(-d*.75+(SP-y)*.9)/17;v={2:5 if l>.95 else 4 if l>.35 else 2 if l>-.1 else 1,1:3 if l>.1 else 2,0:1 if l>.1 else 3}[k]
                g.p(x,y,GD[v])
            if y<=BT and arch(d,y,HW,SP,RR):
                g.p(x,y,CLEAR if 0 else (INK if not arch(d,y,HW-1,SP,RR-1) else glass(x-10,y-27,False)))
    for i,(a,b) in enumerate(((5,40),(4,41),(5,40))):   # the sill
        for x in range(a,b+1):g.p(x,57+i,GD[[5 if x<14 else 4 if x<30 else 3,3 if x<24 else 2,1][i]])
    for x in range(5,41):g.p(x,60,ST[0])
    return g
def pane(x,y):a,b=(x+y+2)//7,(x-y+40)//7;return a,b,(x+y+2)%7,(x-y+40)%7
def glass(pal):
    """stained glass in lozenges: lit, each pane takes its own tone; unlit, only the lead shows"""
    def f(x,y,lit):
        a,b,i,j=pane(x,y)
        if not lit:return H('#3a2c45') if i==0 or j==0 else H('#150b1c') if (a*5+b*3)%4 else H('#1d1126')
        if i==0 or j==0:return H(pal[0])
        r=random.Random(a*31+b*17);d=math.hypot((x-11)/15,(y-13)/19);v=5.2-d*3.1+r.choice([-1,0,0,.7])
        if i==1 or j==6:v+=.9
        if i==6:v-=.8
        if (i,j)==(1,6):v+=1.4
        return H(pal[max(1,min(7,int(round(v))))])
    return f
RED=['#2d0412','#5f0a20','#8f1229','#bf1f33','#e43c42','#ff6c58','#ffa889','#fff1dc'];AMB=['#351103','#6e2604','#a84307','#da6a0c','#f99a1c','#ffc43d','#ffe681','#fffbe0']
def lit(pal):
    g=G(26,30);f=glass(pal)
    for y in range(30):
        for x in range(26):
            if arch(x-12.5,y+27,HW-1,SP,RR-1):g.p(x,y,f(x,y,True))
    return g
def slot(g,x,y,n=23,seed=0):
    """a carved recess: shadow under the top lip, light caught on the bottom one"""
    rnd=R(seed*7+3)
    for i in range(2,n-2):
        for j in range(2,n-2):g.p(x+i,y+j,WD[1] if j>3 else WD[0])
    for j in range(2,n-2):g.p(x+2,y+j,WD[0])
    for a,b in((2,2),(n-3,2),(2,n-3),(n-3,n-3)):g.p(x+a,y+b,WD[2])
    L=runs(n,rnd,[(4,3),(5,2)],3,8)
    for i in range(3,n-3):g.p(x+i,y+n-2,WD[L[i]]);g.p(x+i,y+1,WD[1])
    for j in range(3,n-3):g.p(x+n-2,y+j,WD[3] if j<12 else WD[4]);g.p(x+1,y+j,WD[1])
    g.p(x+2,y+n-3,WD[4]);g.p(x+n-3,y+n-3,WD[5])
def crest(g,cx,cy,r=19):
    for y in range(cy-r,cy+r+1):
        for x in range(int(cx-r),int(cx+r)+2):
            dx,dy=x-cx,y-cy;d=abs(dx)+abs(dy)
            if d>r+.5:continue
            if d>r-.6:v=INK
            elif d>r-3.6:
                k=int(r-.6-d);tl=dx+dy<0 if abs(dx)>1 else dy<0;tr=dy<0
                v=GD[[5,4,2][min(2,k)]] if dx<0 and dy<0 else GD[[4,3,1][min(2,k)]] if dy<0 else GD[[3,2,1][min(2,k)]] if dx<0 else GD[[1,2,3][min(2,k)]]
            elif d>r-4.6:v=INK
            else:v=RF[3] if dx<-1 and dy<0 else RF[2] if dy<0 else RF[2] if dx<-3 else RF[1]
            g.p(x,y,v)
if __name__=='__main__':
    g=G(W,HH);cx=139.5
    # curtain wall and battlements
    for i,x in enumerate(range(50,232,13)):
        if 118<x<158:continue
        stone(g,x,29,x+7,36,40+i,bw=9,bh=5,base=3)
        for k in range(8):g.p(x+k,29,ST[5] if k<5 else ST[4])
    stone(g,44,35,235,59,9,base=3)
    for x in range(44,236):g.p(x,35,ST[5] if (x//7)%4 else ST[4])
    # the two gauges
    for s,x0 in((1,47),(2,157)):
        g.r(x0-1,36,x0+76,52,ST[1]);g.r(x0+1,38,x0+74,50,INK);rim(g,x0,37,x0+75,51,s*5,2,1)
    # the drawbridge
    board(g,44,57,235,87,21,base=2,dens=.5)
    g.r(46,53,233,56,INK)
    for x in range(44,236):g.p(x,52,ST[1])
    rnd=R(4);t=runs(192,rnd,[(4,3),(5,1),(3,2)]);b=runs(192,rnd,[(2,3),(1,2)])
    for i in range(192):g.p(44+i,85,GD[t[i]]);g.p(44+i,86,GD[b[i]]);g.p(44+i,87,WD[0]);g.p(44+i,84,WD[1])
    for i in range(8):slot(g,48+i*23,61,23,i)
    for i in range(1,8):
        X=48+i*23
        if i!=4:g.p(X-1,60,GD[4]);g.p(X,60,GD[2]);g.p(X-1,83,GD[3]);g.p(X,83,GD[1])
    for y in range(59,84):g.p(139,y,GD[3] if y%9 else GD[5]);g.p(140,y,GD[1])
    f1,f2=glass(RED),glass(AMB)
    L,Rt=tower(11,f1),tower(12,f2)
    for t,x in((L,0),(Rt,W-46)):
        t.r(10,61,35,83,ST[1]);board(t,11,61,34,83,x+5,base=2,dens=.4);slot(t,11,61,23,x);t.a[61:84,34]=WD[2]
        rim(t,9,60,35,84,x+9,1,1) if 0 else None
    g.on(L,0,0).on(Rt,W-46,0)
    crest(g,cx,38);g.m(133,31,CROWN13,CP)
    outline(g);save(g,'dock');save(lit(RED),'glass_health');save(lit(AMB),'glass_roll')
    o=g.img();l=lit(RED).img();a=lit(AMB).img();o.alpha_composite(l.crop((0,9,26,30)),(10,36));o.alpha_composite(a,(W-36,27))
    bg=Image.new('RGB',(1500,500),(48,58,92));o=o.resize((W*5,HH*5),0);bg.paste(o,(50,30),o);bg.save('sheet.png')
