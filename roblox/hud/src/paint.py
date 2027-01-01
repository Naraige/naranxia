"""HD painter for the Naranxia HUD. A picture is a stack of drawn shapes; each has a relief, a material and a light, like a
digital painting: hue-shifted ramps, soft planes, edge highlights, contact shadows, ink lines. View box 256, painted at 1024."""
import numpy as np, cv2, math, re
from svgelements import Path, Matrix, Line, Move, Close
N=1024;S=N/256
def hx(c):c=c.lstrip('#');return np.array([int(c[i:i+2],16)/255 for i in(0,2,4)],np.float32)
def ramp(*cs):return np.stack([hx(c) for c in cs])
M={ # seven tones each, dark to light, the shadows leaning cool and the lights warm
'gold':ramp('#451812','#8a3f10','#cf7c12','#f5ad25','#ffd34d','#ffee9a','#fffdea'),
'goldd':ramp('#2b0f10','#562311','#86430f','#b46d16','#d9992c','#f3c75c','#ffeeb0'),
'steel':ramp('#1b1c38','#353d66','#5d6a98','#8f9dc6','#bdc9e6','#e3ebfb','#ffffff'),
'iron':ramp('#14141f','#262837','#3d4155','#5a6078','#7f869f','#aab1c6','#dfe4f0'),
'blue':ramp('#0b1248','#14298a','#1f4ccc','#3579f0','#66a9ff','#a9d4ff','#effaff'),
'violet':ramp('#1a0a42','#36197f','#562cbd','#7a4be2','#a279fb','#ccb0ff','#f7efff'),
'ruby':ramp('#38031a','#74082a','#b31435','#e42f43','#ff625c','#ffa28f','#fff0e4'),
'green':ramp('#052e22','#0b5d31','#17903c','#3dc248','#7fe65c','#c0f98a','#f8ffdf'),
'wood':ramp('#210c0b','#411c12','#67331b','#8f5128','#b6763d','#d9a262','#f5d6a0'),
'ivory':ramp('#4f3a58','#8a6f80','#c4a795','#ead6b4','#fbf0d6','#fffaec','#ffffff'),'walnut':ramp('#120706','#27100c','#3e1b13','#57291b','#774027','#a2623d','#d59c68'),'skin':ramp('#6b3426','#9a5740','#d08c62','#f3b27e','#ffca98','#ffe0ba','#fff3e0'),'hair':ramp('#100806','#22120d','#382016','#50301f','#6d452f','#906247','#c29a76'),
'stone':ramp('#23203a','#403d5e','#656387','#8d8cb0','#b4b5d2','#d8daee','#ffffff'),
'white':ramp('#5b4f88','#8a7fb8','#b4abdb','#d6d0f0','#ece9fb','#fafaff','#ffffff'),
'amber':ramp('#6b2204','#ad4305','#e2760b','#fda81a','#ffcf3a','#ffe97e','#fffce0'),
'leather':ramp('#1d0b12','#3b1a1c','#5e2c24','#86462f','#ae6a44','#d2966a','#f2cfa6'),
'ink':ramp('#0d0712','#150c1b','#1f1426','#2b1d35','#3a2946','#4d3a5c','#6a557b')}
L=np.array([-.50,-.62,.60],np.float32);L/=np.linalg.norm(L)
HV=L+np.array([0,0,1]);HV/=np.linalg.norm(HV)
B=np.array([.45,.80,.15],np.float32);B/=np.linalg.norm(B)
W=H=N;yy=xx=GR=None
def canvas(w=256,h=256,s=4.):
    global W,H,S,yy,xx,GR
    S=s;W,H=int(round(w*s)),int(round(h*s));yy,xx=np.mgrid[0:H,0:W].astype(np.float32)/S;GR=noise(3.2,3.2,0,1)*.6+noise(1.2,1.2,0,2)*.4
def smooth(a,b,x):t=np.clip((x-a)/(b-a+1e-9),0,1);return t*t*(3-2*t)
def rot(a,cx=128,cy=128,s=1.,dx=0,dy=0):return Matrix(f'translate({dx},{dy}) translate({cx},{cy}) rotate({a}) scale({s}) translate({-cx},{-cy})')
def flat(d,m=None):
    p=Path(d)
    if m is not None:p=abs(p*m)
    out=[];cur=[]
    for s in p:
        if isinstance(s,Move):
            if len(cur)>1:out.append(cur)
            cur=[(s.end.x,s.end.y)]
        elif isinstance(s,(Line,Close)):
            if s.end is not None:cur.append((s.end.x,s.end.y))
        else:
            for t in np.linspace(0,1,26)[1:]:q=s.point(t);cur.append((q.x,q.y))
    if len(cur)>1:out.append(cur)
    return out
def fill(d,m=None):
    im=np.zeros((H,W),np.uint8);ps=[np.round(np.array(c)*S*16).astype(np.int32) for c in flat(d,m)]
    cv2.fillPoly(im,ps,255,cv2.LINE_AA,4);return im.astype(np.float32)/255
def line(d,w,m=None):
    k=1
    if m is not None:k=math.sqrt(abs(m.a*m.d-m.b*m.c))
    im=np.zeros((H,W),np.uint8)
    for c in flat(d,m):cv2.polylines(im,[np.round(np.array(c)*S*16).astype(np.int32)],False,255,max(1,int(round(w*k*S))),cv2.LINE_AA,4)
    return im.astype(np.float32)/255
def circ(x,y,r,ry=None):ry=ry or r;return f'M{x-r} {y}A{r} {ry} 0 1 1 {x+r} {y}A{r} {ry} 0 1 1 {x-r} {y}Z'
def blur(a,s):return cv2.GaussianBlur(a,(0,0),s*S) if s>0 else a
def dist(a):return cv2.distanceTransform((a>.5).astype(np.uint8),cv2.DIST_L2,5)/S
def puff(a,power=.5):
    """inflate a flat shape into a soft volume (a membrane under pressure)"""
    k=128;m=cv2.resize(a,(k,k),interpolation=cv2.INTER_AREA);ins=m>.35;u=np.zeros_like(m)
    for n in(32,64,128):
        mm=cv2.resize(a,(n,n),interpolation=cv2.INTER_AREA);I=mm>.35;u=cv2.resize(u,(n,n),interpolation=cv2.INTER_LINEAR)*I;h2=(W/S/n)**2
        for _ in range(420):
            p=np.pad(u,1);u=(p[:-2,1:-1]+p[2:,1:-1]+p[1:-1,:-2]+p[1:-1,2:]+h2)*.25*I
    u=cv2.resize(u,(W,H),interpolation=cv2.INTER_CUBIC);return blur(np.sqrt(np.maximum(blur(u,1.6),0)*2),1.1)*(.5/power)*.9
def mir(d,cx=128):
    """the same outline seen in a mirror (absolute commands only, no arcs)"""
    o=[];i=0
    for t in re.findall(r'[A-Za-z]|-?\d*\.?\d+',d):
        if t.isalpha():o.append(t);c=t;i=0
        elif c=='H':o.append(f'{2*cx-float(t):g}')
        elif c=='V':o.append(t)
        else:o.append(f'{2*cx-float(t):g}' if i%2==0 else t);i+=1
    return ' '.join(o)
def curve(pts,n=24):
    P=np.array([pts[0]]+list(pts)+[pts[-1]],float);o=[]
    for i in range(1,len(P)-2):
        for t in np.linspace(0,1,n,endpoint=False):
            a,b,c,d=P[i-1:i+3];o.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    o.append(P[-2]);return np.array(o)
def taper(pts,ws,a=0.,b=1.,extra=0.,cap=True):
    """a limb: a smooth line through pts whose width runs through ws; a..b keeps a part of it"""
    c=curve(pts);u=np.linspace(0,1,len(c));w=np.interp(u,np.linspace(0,1,len(ws)),ws)+extra;k=(u>=a-1e-6)&(u<=b+1e-6);c,w=c[k],w[k]
    g=np.gradient(c,axis=0);g/=np.linalg.norm(g,axis=1,keepdims=True)+1e-9;nn=np.stack([-g[:,1],g[:,0]],1);L_=c+nn*w[:,None]/2;R_=(c-nn*w[:,None]/2)[::-1]
    return 'M'+'L'.join(f'{x:.2f} {y:.2f}' for x,y in np.vstack([L_,R_]))+'Z'
rng=np.random.RandomState(5)
def noise(sx,sy,ang=0,seed=0):
    r=np.random.RandomState(seed).rand(H,W).astype(np.float32);r=cv2.GaussianBlur(r,(0,0),sigmaX=sx*S,sigmaY=sy*S)
    if ang:r=cv2.warpAffine(r,cv2.getRotationMatrix2D((W/2,H/2),-ang,1.5),(W,H),borderMode=cv2.BORDER_REFLECT)
    r-=r.mean();return r/(r.std()+1e-6)
class Pic:
    def __init__(s):s.rgb=np.zeros((H,W,3),np.float32);s.a=np.zeros((H,W),np.float32)
    def over(s,c,a):
        a3=a[...,None];s.rgb=s.rgb*(1-a3)+c*a3;s.a=s.a+a*(1-s.a)
    def shape(s,d,mat,m=None,rel='round',r=8,k=1.,tilt=(0,0),lift=0.,spec=.35,sharp=26,bounce=.22,edge=1.7,ink=.85,grain=.035,tex=None,shade=.5,clip=None,stroke=None,gain=.92,glow=0.,ramp_=None,soft=.55,grad=.16,wear=.10,low=0.,bulge=None,lw=None):
        """d: outline; rel: round (rolled edge), tent (planes meeting on a ridge), puff (inflated), flat; r: width of the edge"""
        a=d if isinstance(d,np.ndarray) else (line(d,stroke,m) if stroke else fill(d,m))
        if clip is not None:a=a*clip
        if a.max()<.5:return a
        D=dist(a)
        if rel=='round':e=np.minimum(D,r);h=np.sqrt(np.maximum(r*r-(r-e)**2,0))*k
        elif rel=='tent':h=np.minimum(D,r)*k
        elif rel=='puff':h=puff(a)*k;e=np.minimum(D,3.);h=h+np.sqrt(np.maximum(9-(3-e)**2,0))*.4
        else:e=np.minimum(D,1.6);h=e*.6*k
        if bulge is not None:cx,cy,rx,ry,b=bulge;h=h+b*np.sqrt(np.maximum(1-((xx-cx)/rx)**2-((yy-cy)/ry)**2,0.))
        hs=blur(h,.45);gx=cv2.Sobel(hs,cv2.CV_32F,1,0,ksize=3)*S/8-tilt[0];gy=cv2.Sobel(hs,cv2.CV_32F,0,1,ksize=3)*S/8-tilt[1]
        nz=1/np.sqrt(gx*gx+gy*gy+1);nx,ny=-gx*nz,-gy*nz
        d_=nx*L[0]+ny*L[1]+nz*L[2];t=.50+(d_-.62)*gain+lift
        t+=np.maximum(nx*B[0]+ny*B[1]+nz*B[2]-.35,0)*bounce*1.3
        ys,xs=np.where(a>.5);y0,y1=ys.min()/S,ys.max()/S;t-=((yy-(y0+y1)/2)/max(8,y1-y0))*grad
        cv=-cv2.Laplacian(blur(h,.9),cv2.CV_32F,ksize=3)*S;t+=np.clip(cv,0,1.2)*wear*(d_>.35)   # worn, lit edges
        t+=GR*grain*(.35 if mat in('gold','goldd') else .6)
        if mat in('gold','goldd','steel','iron'):   # what polished metal mirrors: sky, dark land, warm ground
            v=ny*.85+nx*.5;t+=(.15*np.sin(v*6.2-.5)+.075)*np.clip((1-nz)*3.2,0,1)+(.07 if mat=='gold' else 0)
        if tex is not None:t+=tex
        q=6;f=t*q;fl=np.floor(f);qt=(fl+smooth(.30,.70,f-fl))/q;t=np.clip(t*(1-soft)+qt*soft,0,1)
        C=(ramp_ if ramp_ is not None else M[mat]);u=t*(len(C)-1);i=np.clip(u.astype(int),0,len(C)-2);fr=(u-i)[...,None];c=C[i]*(1-fr)+C[i+1]*fr
        sp=np.maximum(nx*HV[0]+ny*HV[1]+nz*HV[2],0)**sharp*spec;c=c+(C[-1]-c)*np.clip(sp,0,1)[...,None]
        if glow:c=c+(C[4]-c)*glow
        w=edge if lw is None else lw
        if ink and w:
            e=(1-smooth(w*.55,w*1.15,D))*ink;c=c*(1-e[...,None])+(C[0]*.72)*e[...,None]
        if shade:   # the shadow it drops on what lies under it
            sh=blur(np.roll(a,(int(3.2*S),int(2.0*S)),(0,1)),2.6)*shade*(1-a);s.rgb*=(1-sh*.85)[...,None]
        s.over(c,a);return a
    def tint(s,a,col,al=1.,mode='mix'):
        c=hx(col) if isinstance(col,str) else col;m=(a*al*(s.a>0))[...,None]
        s.rgb=s.rgb*(1-m)+c*m if mode=='mix' else np.clip(s.rgb+c*m,0,1) if mode=='add' else s.rgb*(1-m*(1-c))
    def done(s,size=256,out=3.2,col='#170a14',pad=10,shadow=.0):
        a=s.a;k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*int(out*S)+1,)*2);o=blur(cv2.dilate(a,k),.35);o=np.clip(o,0,1)
        rgb=hx(col)*(1-a[...,None])+s.rgb*1.0;A=np.maximum(o,a)
        # a thin cool light on the far edge, as painters do
        ys,xs=np.where(A>.02);x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1;w=max(x1-x0,y1-y0)+2*pad;q=np.zeros((w,w,4),np.float32)
        ox,oy=(w-(x1-x0))//2,(w-(y1-y0))//2;q[oy:oy+y1-y0,ox:ox+x1-x0,:3]=rgb[y0:y1,x0:x1]*A[y0:y1,x0:x1,None];q[oy:oy+y1-y0,ox:ox+x1-x0,3]=A[y0:y1,x0:x1]
        q=cv2.resize(q,(size,size),interpolation=cv2.INTER_AREA);al=q[...,3:];rgb=np.where(al>1e-3,q[...,:3]/np.maximum(al,1e-3),0)
        bl=cv2.GaussianBlur(rgb,(0,0),1.1);rgb=np.clip(rgb+(rgb-bl)*.45,0,1)   # a touch of crispness
        return np.dstack([rgb[...,::-1],al[...,0]])
def write(path,im):cv2.imwrite(path,np.clip(im*255+.5,0,255).astype(np.uint8))

canvas()
