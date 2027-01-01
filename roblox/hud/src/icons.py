from paint import *
IC={}
def icon(f):IC[f.__name__]=f;return f
@icon
def sword():
    p=Pic();m=rot(45,128,128,.94,-4,6)
    # grip, wrapped in violet leather
    p.shape('M118 172H138V218H118Z','violet',m,r=10,lift=-.10)
    for y in range(176,222,9):p.shape(f'M116 {y+6}L140 {y-3}','violet',m,stroke=5.5,r=3,lift=.02,shade=.3,edge=.9)
    p.shape(circ(128,226,13),'gold',m,rel='round',r=12,spec=.7);p.shape('M128 218L135 226L128 234L121 226Z','ruby',m,rel='tent',r=8,k=.9,edge=1,spec=.8,shade=0)
    # blade: a bright cutting edge, then two planes meeting on the spine
    blade='M128 -44L149 -14L145 152H111L107 -14Z';p.shape(blade,'steel',m,rel='flat',lift=.24,grain=.02)
    p.shape('M128 -32L142 -9L139 152H117L114 -9Z','steel',m,rel='tent',r=20,k=.62,edge=.7,ink=.35,lift=.02,grain=.05,shade=0,tex=noise(.5,9,45,8)*.035)
    p.shape('M128 -4L134 14L133 140L128 148L123 140L122 14Z','violet',m,rel='tent',r=7,k=.9,edge=1.1,lift=.10,spec=.6,shade=0,glow=.15)
    # winged guard: three feathers a side
    for s in(-1,1):
        f=lambda d:re.sub(r'(-?\d+\.?\d*) (-?\d+\.?\d*)',lambda q:f'{128+s*float(q[1])} {q[2]}',d)
        p.shape(f('M8 176C26 184 44 184 62 172C56 188 38 198 20 195C12 193 6 185 8 176Z'),'ivory',m,r=7,lift=-.04)
        p.shape(f('M6 168C30 173 54 167 76 150C70 171 46 187 22 184C12 182 4 176 6 168Z'),'ivory',m,r=7,lift=.0)
        p.shape(f('M4 156C30 160 60 148 88 122C86 148 58 173 24 172C10 170 2 164 4 156Z'),'ivory',m,r=8,lift=.05)
        p.shape(f('M2 150C24 156 46 150 62 138C54 156 34 166 16 166C6 166 0 158 2 150Z'),'gold',m,r=7,spec=.6)
    p.shape('M110 146H146L150 158L140 176H116L106 158Z','gold',m,r=6,spec=.6)
    p.shape('M128 146L142 160L128 175L114 160Z','violet',m,rel='tent',r=13,k=1.0,lift=.10,spec=.9,sharp=18)
    return p

@icon
def bow():
    p=Pic();m=rot(-45,128,128,1.0,0,0)
    top=[(66,6),(82,20),(122,34),(158,74),(168,128)];w=[7,13,21,26,23]
    bot=[(x,256-y) for x,y in top][::-1];full=top+bot[1:];ww=w+w[::-1][1:]
    p.shape('M70 12L74 128L70 244','ivory',m,stroke=4.6,r=2.4,edge=.9,shade=.35)
    body=taper(full,ww);p.shape(body,'violet',m,r=8,spec=.5,lift=.0)
    p.shape(taper(full,[a*.28 for a in ww],.08,.92),'violet',m,rel='flat',lift=.30,ink=0,shade=0,edge=0,grain=.05,soft=.2)
    for a,b in((.0,.055),(.20,.245),(.345,.385),(.615,.655),(.755,.80),(.945,1.)):p.shape(taper(full,ww,a,b,5),'gold',m,r=5,spec=.7)
    p.shape(taper(full,ww,.425,.575,4),'leather',m,r=8)
    for i in range(7):y=104+i*8;p.shape(f'M154 {y+4}L182 {y-2}','leather',m,stroke=4.2,r=2.4,lift=.16,shade=.2,edge=.7)
    # the arrow, nocked and laid across
    p.shape('M22 128H214','wood',m,stroke=8.5,r=4,lift=.14,edge=1.1)
    for x,mt in((18,'ivory'),(40,'violet')):
        p.shape(f'M{x} 128L{x-15} 108H{x+17}L{x+34} 128Z',mt,m,r=4,lift=.06);p.shape(f'M{x} 128L{x-15} 148H{x+17}L{x+34} 128Z',mt,m,r=4,lift=-.12)
    p.shape('M206 104L250 128L206 152L216 128Z','steel',m,rel='tent',r=16,k=.8,spec=.6);p.shape('M200 120H214V136H200Z','gold',m,r=4)
    return p
@icon
def helmet():
    p=Pic();T=rot(0,128,128,.92,-2,12);_s=p.shape;p.shape=lambda d,mat,m=None,**k:_s(d,mat,T if m is None else m,**k)
    # plume, strand over strand
    for pts,ws,l in(([(118,52),(150,14),(206,22),(236,78),(226,150)],[10,34,40,30,4],-.10),([(118,52),(146,20),(196,30),(222,84),(206,138)],[10,28,30,22,3],.0),([(116,54),(140,26),(184,38),(208,84),(196,122)],[10,22,22,16,3],.10),([(114,54),(132,34),(168,42),(192,76),(190,104)],[8,15,14,10,2],.22)):
        p.shape(taper(pts,ws),'blue',r=11,lift=l,spec=.25,wear=.05)
    p.shape('M150 138L212 128C216 166 210 200 196 224C176 236 148 240 118 238L146 206Z','steel',r=7,lift=-.20,tex=noise(6,.6,8,3)*.02)   # neck
    p.shape('M52 146C46 92 80 48 134 48C184 48 214 88 212 140L206 152L56 156Z','steel',rel='puff',k=1.15,lift=.04,spec=.45,grain=.045)
    p.shape(taper([(146,47),(112,60),(88,96),(82,146)],[11,14,14,12]),'gold',r=6,spec=.7)
    p.shape('M42 150L172 144C176 170 168 194 150 210L94 244C66 228 46 202 42 150Z','steel',r=9,lift=.03,bulge=(88,190,84,76,24),spec=.5,grain=.045)
    p.shape('M82 152L96 151L98 240L92 243L84 236Z','gold',r=4,spec=.5)
    for a in('M52 168L80 166L80 180L55 182Z','M98 165L154 160L150 175L99 179Z'):p.shape(a,'ink',r=3,k=-.8,lift=-.25,shade=0,edge=1.2)
    for x0,y0,n in((58,196,2),(104,192,4)):
        for i in range(n):p.shape(f'M{x0+i*12} {y0-i*1.2}V{y0+17-i*(3.2 if n==4 else -2)}','ink',stroke=4.6,r=2,k=-.8,lift=-.25,shade=0,edge=.7)
    p.shape(taper([(34,152),(88,150),(150,143),(216,132)],[15,18,18,15]),'gold',r=7,spec=.75)
    p.shape(circ(184,140,15),'gold',r=7,spec=.8);p.shape(circ(184,140,7),'steel',rel='puff',k=1.2,spec=.8,shade=.2)
    p.shape(taper([(54,206),(92,242),(140,238),(200,222)],[8,12,11,9]),'gold',r=5,spec=.6)
    return p
@icon
def armour():
    p=Pic()
    p.shape('M98 50C108 34 148 34 158 50L150 74H106Z','ink',rel='flat',lift=-.2)
    for f in(lambda d:d,mir):   # tassets
        p.shape(f('M80 192L124 196L122 240C106 242 92 236 84 228Z'),'blue',r=8,lift=-.10);p.shape(f('M84 222C94 232 108 238 122 238L122 246C104 246 90 240 82 230Z'),'gold',r=3.5,spec=.6)
    p.shape('M74 72L102 50C112 76 144 76 154 50L182 72C194 104 192 140 180 170L170 200H86L76 170C64 140 62 104 74 72Z','blue',rel='puff',k=.95,lift=.0,spec=.35)
    p.shape('M128 70V196','blue',stroke=5,r=3,lift=.20,shade=.25,edge=.6,ink=.4)
    for f in(lambda d:d,mir):p.shape(f(taper([(84,128),(104,142),(126,132)],[3,6,4])),'blue',r=2,lift=-.30,shade=0,ink=0)
    for y,k in((160,0),(178,1)):p.shape(f'M{80+k*4} {y}C100 {y+10} 156 {y+10} {176-k*4} {y}L{174-k*3} {y+9}C156 {y+19} 100 {y+19} {82+k*3} {y+9}Z','blue',r=4,lift=.05,shade=.4)
    p.shape('M98 44L108 42C114 64 142 64 148 42L158 44C154 84 102 84 98 44Z','gold',r=6,spec=.7)
    p.shape('M78 192H178L176 208H80Z','gold',r=6,spec=.6);p.shape('M128 188L140 200L128 212L116 200Z','ruby',rel='tent',r=11,k=.9,lift=.08,spec=.9)
    for f in(lambda d:d,mir):   # shoulders, plate on plate
        p.shape(f('M30 124C24 100 34 84 52 78L84 104L62 142Z'),'blue',r=8,lift=-.10);p.shape(f('M28 120L36 118L66 136L60 146Z'),'gold',r=3.5,spec=.6)
        p.shape(f('M28 104C26 74 50 48 82 46C94 50 100 64 98 82L72 120C58 108 42 102 28 104Z'),'blue',rel='puff',k=1.1,lift=.05,spec=.5)
        p.shape(f(taper([(26,106),(46,104),(64,112),(76,124)],[7,10,10,7])),'gold',r=5,spec=.7);p.shape(f(taper([(80,45),(96,58),(99,82)],[5,8,6])),'gold',r=4,spec=.6)
    p.shape('M128 84L150 106L128 130L106 106Z','gold',r=5,spec=.7);p.shape('M128 92L143 106L128 122L113 106Z','blue',rel='tent',r=14,k=.95,lift=.20,spec=1.,sharp=14,shade=.3)
    return p
@icon
def upgrade():
    p=Pic();d='M128 14L232 118C238 126 234 136 224 136H178V220C178 230 172 236 162 236H94C84 236 78 230 78 220V136H32C22 136 18 126 24 118Z'
    p.shape(d,'green',r=20,k=1.0,spec=.45,lift=-.02);p.shape('M128 44L196 112H156V212H100V112H60Z','green',rel='flat',lift=.10,ink=0,edge=0,shade=0,soft=.2,grad=.42)
    for y,l in((152,.0),(190,.0)):p.shape(f'M128 {y-24}L160 {y+8}V{y+28}L128 {y-4}L96 {y+28}V{y+8}Z','white',r=5,lift=.16,spec=.2,shade=.45,edge=1.5,ramp_=ramp('#0b5d31','#4fae4a','#9be07c','#d8f8b4','#f3ffe0','#ffffff','#ffffff'))
    return p
def cube(p,m=None,pip='#5a1fb8'):
    T,Lf,Rr='M128 18L226 70L128 124L30 70Z','M28 78L124 130V238L28 184Z','M228 78L132 130V238L228 184Z'
    p.shape('M128 12L232 66V188L128 246L24 188V66Z','white',m,r=12,lift=-.22,shade=0)
    p.shape(T,'white',m,r=7,lift=.30,grad=.05);p.shape(Lf,'white',m,r=7,lift=.02,grad=.2);p.shape(Rr,'white',m,r=7,lift=-.26,grad=.2)
    vr=ramp('#1c0745','#35117a','#5222ad','#7438d8','#9a62f5','#c9a4ff','#f0e2ff');rr=ramp('#4a0516','#8c0d28','#c41a38','#ec3d4c','#ff7468','#ffb4a2','#fff0e6')
    def pips(a,b,c,d,e,f,pts,r,rp):
        for x,y in pts:
            q=Matrix(a,b,c,d,e,f)*(m if m is not None else Matrix());p.shape(circ(x,y,r),'violet',q,r=r*.6,k=-.9,lift=.06,ramp_=rp,shade=0,edge=1.4,spec=.5,bounce=.5)
    pips(.90,.49,-.90,.49,128,20,[(54,54)],20,rr);pips(.88,.49,0,1,32,82,[(24,24),(54,52),(84,80)],11.5,vr);pips(.88,-.49,0,1,135,132,[(24,24),(84,24),(24,78),(84,78)],11.5,vr)
@icon
def dice():p=Pic();cube(p);return p
@icon
def roll():
    p=Pic();cube(p,rot(0,128,128,.84,-16,-16))
    for a in(0,180):
        m=rot(a,186,186,1.0);p.shape(taper([(142,188),(150,160),(178,144),(206,152)],[13,19,19,17]),'green',m,r=8,spec=.5);p.shape('M206 122L250 166L192 182Z','green',m,r=9,spec=.5,lift=.04)
    return p
@icon
def luck():
    p=Pic();p.shape(taper([(130,130),(138,170),(156,206),(190,238)],[9,11,13,15]),'green',r=6,lift=-.06)
    leaf='M128 130C100 120 66 98 70 62C74 34 108 26 128 52C148 26 182 34 186 62C190 98 156 120 128 130Z'
    for i,a in enumerate((90,180,0,270)):
        m=rot(a,128,122,1.0,0,-4);p.shape(leaf,'green',m,rel='puff',k=1.0,lift=[-.10,-.06,.06,.04][i],spec=.4);p.shape('M128 122V66','green',m,stroke=3.6,r=2,lift=.26,shade=0,ink=0)
        for s in(-1,1):p.shape(f'M128 {98}L{128+s*20} {80}','green',m,stroke=2.4,r=1.4,lift=.20,shade=0,ink=0)
    p.shape(circ(128,118,8),'gold',rel='puff',k=1.3,spec=.8);return p
@icon
def castle():
    p=Pic();sx=lambda s:(((yy/9).astype(int)%2)*.5)
    row=(yy/10).astype(int);col=((xx+(row%2)*8)/16).astype(int);rs=np.random.RandomState(3).rand(40,40).astype(np.float32);tone=(rs[np.clip(row,0,39),np.clip(col,0,39)]-.5)*.14;mort=((yy%10<1.3)|((xx+(row%2)*8)%16<1.3)).astype(np.float32)*-.17;br=blur(tone+mort,.18)
    def tower(x,w,y,b,l=0):
        p.shape(f'M{x} {y}H{x+w}V{b}H{x}Z','stone',rel='round',r=w*.5,k=.72,lift=l,tex=br,wear=0);p.shape(f'M{x-6} {y-10}H{x+w+6}V{y+3}H{x-6}Z','stone',r=4,lift=.10)
    def roof(x,w,y,h):
        c=x+w/2;p.shape(f'M{c} {y-h}C{c+w*.16} {y-h*.5} {c+w*.42} {y-h*.2} {x+w+11} {y}H{x-11}C{c-w*.42} {y-h*.2} {c-w*.16} {y-h*.5} {c} {y-h}Z','ruby',rel='round',r=w*.55,k=.6,lift=-.14,tex=blur(((yy+np.abs(xx-c)*.12)%11<1.8).astype(np.float32)*-.16,.2),spec=.2)
        p.shape(f'M{x-13} {y-2}H{x+w+13}V{y+5}H{x-13}Z','gold',r=3,spec=.6);p.shape(circ(c,y-h-3,6),'gold',rel='puff',k=1.3,spec=.9)
    win=lambda x,y,w=9,h=22:(p.shape(f'M{x-w} {y+h}V{y}C{x-w} {y-w*1.3} {x} {y-w*1.9} {x} {y-w*1.9}C{x} {y-w*1.9} {x+w} {y-w*1.3} {x+w} {y}V{y+h}Z','gold',r=3),p.shape(f'M{x-w+3.5} {y+h-3}V{y}C{x-w+3.5} {y-w} {x} {y-w*1.4} {x} {y-w*1.4}C{x} {y-w*1.4} {x+w-3.5} {y-w} {x+w-3.5} {y}V{y+h-3}Z','amber',rel='flat',lift=.22,shade=0,edge=1.2,glow=.2))
    tower(98,60,88,200);roof(98,60,80,66);win(128,108,10,24)
    p.shape('M62 150H194V238H62Z','stone',r=6,lift=-.06,tex=br,wear=0)
    for i in range(6):p.shape(f'M{64+i*23} 136H{77+i*23}V152H{64+i*23}Z','stone',r=3,lift=.12)
    for x in(20,190):tower(x,46,118,238,.02);roof(x,46,110,56);win(x+23,146,8,22)
    p.shape('M96 238V192C96 164 112 156 128 148C144 156 160 164 160 192V238Z','gold',r=5,spec=.6);p.shape('M104 238V194C104 172 116 166 128 159C140 166 152 172 152 194V238Z','wood',rel='flat',lift=-.16,tex=blur((xx%12<1.6).astype(np.float32)*-.25,.2),shade=0,edge=2)
    for y in(190,216):p.shape(f'M104 {y}H152','iron',stroke=5,r=2.4,shade=.3)
    return p
@icon
def emote():
    p=Pic();p.shape(circ(128,128,108),'amber',rel='puff',k=.86,spec=.0,lift=-.01,grain=.02,bounce=.45,wear=0)
    g=blur(fill('M52 92C64 54 98 34 134 36C104 46 82 66 72 100C66 112 48 108 52 92Z'),2.2);p.tint(g,'#fffbe0',.85)
    for x in(58,198):p.tint(blur(fill(circ(x,150,20,13)),5),'#ff5a3c',.62)
    for x in(92,164):
        p.shape(circ(x,104,17,27),'ink',rel='puff',k=.5,lift=-.12,shade=0,ramp_=ramp('#14060f','#1f0b18','#2c1222','#41203a','#5c3557','#8a628a','#ffffff'));p.tint(fill(circ(x-5,92,7,9.5)),'#ffffff');p.tint(fill(circ(x+6,118,4)),'#d9b8ff',.8)
    mo='M58 142C92 154 164 154 198 142C202 194 168 222 128 222C88 222 54 194 58 142Z';a=p.shape(mo,'ruby',rel='flat',lift=-.34,shade=0,edge=3.4)
    p.shape('M56 138H200V163C160 173 96 173 56 163Z','white',rel='flat',lift=.30,clip=fill(mo),shade=.5,edge=0,ink=0);p.shape(circ(136,220,46,28),'ruby',rel='puff',k=.7,lift=.16,clip=fill(mo),shade=0,edge=1.4)
    p.shape(mo,'ruby',stroke=5,rel='flat',lift=-.5,shade=0,edge=0,ink=0)
    for f in(lambda d:d,mir):p.shape(f(taper([(66,72),(84,58),(108,62)],[5,9,6])),'amber',r=3,lift=-.46,shade=0,ink=0)
    return p
@icon
def crown():
    p=Pic();p.shape(circ(128,116,86,24),'goldd',r=6,lift=-.15);p.shape(circ(128,118,74,17),'ink',rel='flat',lift=-.3,shade=0)
    p.shape('M58 128C66 84 190 84 198 128L194 180H62Z','ruby',rel='puff',k=.9,lift=-.06,spec=.25)
    b='M30 62L66 112C74 120 82 118 86 108L102 52L122 104C125 112 131 112 134 104L154 52L170 108C174 118 182 120 190 112L226 62L208 190C170 212 86 212 48 190Z'
    p.shape(b,'gold',rel='round',r=11,k=.8,bulge=(128,150,112,160,30),spec=.55,lift=.0,grain=.03)
    p.shape(taper([(47,176),(88,192),(128,196),(168,192),(209,176)],[10]*5),'gold',r=5,spec=.7,lift=.04);p.shape(taper([(51,212),(90,229),(128,233),(166,229),(205,212)],[13]*5),'gold',r=6,spec=.7)
    p.shape(taper([(49,194),(88,211),(128,215),(168,211),(207,194)],[19]*5),'violet',r=6,lift=-.10)
    for x,y,r in((28,54,13),(102,44,13),(154,44,13),(228,54,13)):p.shape(circ(x,y,r),'ivory',rel='puff',k=1.25,spec=.9,lift=.06)
    for x,y,r,c in((128,148,23,'ruby'),(128,214,12,'blue'),(86,209,9,'ruby'),(170,209,9,'ruby')):
        p.shape(f'M{x} {y-r-4}L{x+r+4} {y}L{x} {y+r+4}L{x-r-4} {y}Z','gold',r=4,spec=.7);p.shape(f'M{x} {y-r+1}L{x+r-1} {y}L{x} {y+r-1}L{x-r+1} {y}Z',c,rel='tent',r=r*.8,k=.9,lift=.10,spec=1.,sharp=14,shade=.2,edge=1.2)
    return p
@icon
def coin():
    p=Pic();p.shape(circ(138,130,102,110),'gold',r=7,lift=-.24)
    p.shape(circ(120,128,102,110),'gold',r=13,spec=.7);p.shape(circ(120,128,79,86),'gold',r=5,k=-1.,lift=-.13,shade=0,spec=.2,edge=2.2,grad=-.12)
    p.shape('M70 162L60 94C59 85 68 82 75 88L94 110L113 74C116 68 124 68 127 74L146 110L165 88C172 82 181 85 180 94L170 162C152 171 88 171 70 162Z','gold',r=9,spec=.7,lift=.05);p.shape(taper([(74,180),(120,188),(166,180)],[12,12,12]),'gold',r=6,spec=.6,lift=.04)
    return p
HT='M128 224C58 172 22 132 22 84C22 50 48 28 79 28C101 28 120 40 128 60C136 40 155 28 177 28C208 28 234 50 234 84C234 132 198 172 128 224Z'
def whole(p,size=512):   # parts of the heart share one frame, so that they lie on each other
    a=p.a;q=np.dstack([p.rgb*a[...,None],a]);q=cv2.resize(q,(size,size),interpolation=cv2.INTER_AREA);al=q[...,3:];c=np.where(al>1e-3,q[...,:3]/np.maximum(al,1e-3),0);return np.dstack([c[...,::-1],al[...,0]])
HM=rot(0,128,126,.86,0,2)
def heart_parts():
    f=Pic();ring=line(HT+'M128 224L127 223',30,HM);ring=np.maximum(ring,0);o=line(HT,38,HM);f.over(hx('#170a14')[None,None]*np.ones((H,W,3),np.float32),np.clip(o,0,1))
    f.shape(ring,'gold',r=12,spec=.8,shade=0,k=.95);inner=line(HT,11,HM);f.shape(inner,'goldd',r=5,k=-1,lift=-.12,shade=0,edge=1.2)
    hole=fill(HT,rot(0,128,126,.80,0,2));f.a*=1-hole
    d=f'M128 -2L142 14L128 30L114 14Z'
    f.shape('M128 6L146 26L128 48L110 26Z','gold',r=5,spec=.8);f.shape('M128 14L139 26L128 40L117 26Z','ruby',rel='tent',r=9,k=.9,lift=.12,spec=1.,shade=.2,edge=1.2)
    IM=rot(0,128,126,.83,0,2)
    e=Pic();e.shape(HT,'ink',IM,rel='puff',k=-.35,lift=-.10,shade=0,spec=0,edge=0,ink=0,ramp_=ramp('#0c0309','#16060f','#240a17','#331020','#47182b','#5f243a','#7a3650'))
    l=Pic();l.shape(HT,'ruby',IM,rel='puff',k=.80,lift=-.07,shade=0,spec=.0,edge=0,ink=0,bounce=.55,grain=.02,wear=0,grad=.1);l.tint(blur(fill(circ(112,104,50,40),IM),18),'#ff5a4a',.45);l.tint(blur(fill(circ(150,176,34,22),IM),12),'#ff8a5a',.30)
    g=Pic();w=blur(fill('M44 92C40 64 58 46 80 46C66 58 60 72 60 94C60 104 47 106 44 92Z',IM),.9);w=np.maximum(w,blur(fill(circ(98,50,9,6),IM),.8)*.9);w=np.maximum(w,blur(line('M150 196C182 170 208 142 218 108',5,IM),1.2)*.35)
    g.rgb[:]=1;g.a=w*.9
    return dict(heart_frame=f,heart_empty=e,heart_full=l,heart_gloss=g)
@icon
def face():
    """King Naraige, from the portrait of the game: the blocky head, painted"""
    p=Pic();u=21;X,Y=44,62;p.shape('M0 0H256V256H0Z','violet',rel='flat',lift=-.26,grad=.5,ink=0,edge=0,shade=0,tex=blur((np.abs((yy-xx*0)%46-23-np.abs((xx%92)-46)*.5)<5).astype(np.float32),1)*.05)
    q=lambda a,b,c,d:f'M{X+a*u} {Y+b*u}H{X+c*u}V{Y+d*u}H{X+a*u}Z'
    p.shape(q(0,0,8,8.4),'skin',r=7,lift=.02,grad=.2,spec=.1,bulge=(128,160,130,140,10),edge=2.4)
    f=dict(rel='round',r=2.2,shade=.0,edge=.9,ink=.5)
    p.shape(q(3,5,5,6),'skin',lift=-.09,**f);p.shape(q(6,2.2,7,7),'skin',lift=-.05,ramp_=ramp('#6b2420','#9a4034','#d0664f','#ee8a6c','#ffa78a','#ffc6ae','#ffe6da'),**f)
    for a in(1,6):p.shape(q(a,4,a+1,5),'white',lift=.26,**f)
    for a in(2,5):p.shape(q(a,4,a+1,5),'green',lift=-.16,ramp_=ramp('#0a2012','#12361d','#1f5a2c','#33803c','#58a855','#93d184','#dcf7cc'),**f);p.tint(fill(q(a+.12,4.1,a+.42,4.4)),'#eaffdf',.75)
    f['ink']=.8
    p.shape(q(1,3,3,4),'hair',lift=-.06,**f);p.shape(q(5,3,6,4),'hair',lift=-.06,**f);p.shape(q(3,6,5,7),'skin',lift=-.02,ramp_=ramp('#3a1512','#5c2720','#854031','#a65a44','#c47a5f','#e0a184','#f8d4bd'),**f)
    h=dict(rel='round',r=5,shade=.5,edge=1.8,spec=.12,tex=noise(.7,5,0,6)*.045)
    p.shape(q(2,-.5,3.2,1.05),'hair',lift=-.12,**h);p.shape(q(-.35,-.7,2.05,1.8),'hair',lift=.02,**h);p.shape(q(5.95,-1,8.4,2.5),'hair',lift=-.02,**h);p.shape(q(2.95,-1.3,6.35,1.4),'hair',lift=.07,**h)
    return p
@icon
def compass():
    p=Pic();p.shape(circ(128,128,112),'gold',r=14,spec=.7);p.shape(circ(128,128,88),'goldd',r=4,k=-1,lift=-.1,shade=0);p.shape(circ(128,128,83),'blue',rel='puff',k=-.5,lift=-.16,shade=0,grad=.3,spec=0)
    for i in range(8):p.shape('M128 52V68' if i%2==0 else 'M128 54V62','ivory',rot(i*45),stroke=7 if i%2==0 else 4,r=3,lift=.15,shade=.4)
    m=rot(38);p.shape('M128 52L149 128H107Z','ruby',m,rel='tent',r=12,k=.8,lift=.08,spec=.6);p.shape('M128 204L149 128H107Z','steel',m,rel='tent',r=12,k=.8,lift=.05,spec=.6);p.shape(circ(128,128,14),'gold',rel='puff',k=1.2,spec=.9)
    p.tint(blur(fill('M60 112C66 78 94 54 128 52C106 66 84 84 76 118C72 128 58 124 60 112Z'),2.5),'#ffffff',.30);return p
