from paint import *
import paint as P
def oct_(x,y,w,h,c):return f'M{x+c} {y}H{x+w-c}L{x+w} {y+c}V{y+h-c}L{x+w-c} {y+h}H{x+c}L{x} {y+h-c}V{y+c}Z'
def out(p,name,w,h,k=2):
    a=p.a;q=np.dstack([p.rgb*a[...,None],a]);q=cv2.resize(q,(w*k,h*k),interpolation=cv2.INTER_AREA);al=q[...,3:];c=np.where(al>1e-3,q[...,:3]/np.maximum(al,1e-3),0)
    bl=cv2.GaussianBlur(c,(0,0),1.);c=np.clip(c+(c-bl)*.35,0,1);write(f'm/{name}.png',np.dstack([c[...,::-1],al[...,0]]))
def grain(seed=0,s=1.):
    """long fibres of walnut with a few darker veins"""
    a=noise(34,.7,0,10+seed)*.030+noise(12,.45,0,20+seed)*.018;v=noise(60,1.1,0,30+seed);a=a-smooth(1.5,2.3,v)*.10+smooth(1.6,2.4,-v)*.05;return a*s
def ring(p,x,y,w,h,c,t,mat='gold',**k):
    a=fill(oct_(x,y,w,h,c))*(1-fill(oct_(x+t,y+t,w-2*t,h-2*t,max(0,c-t*.58))));o=dict(r=t/2,spec=.55,shade=.35,edge=.55,grad=.06,ink=.9);o.update(k);p.shape(a,mat,**o)
def recess(p,x,y,w,h,c=8):
    p.shape(oct_(x-3,y-3,w+6,h+6,c+1.5),'walnut',r=3,k=-.9,lift=-.10,shade=0,edge=.8,tex=grain(4))
    dk=ramp('#0a0405','#120709','#1a0b0d','#231012','#2d1517','#3a1d1e','#4a2827');a=p.shape(oct_(x,y,w,h,c),'ink',rel='flat',lift=-.12,shade=0,edge=1.4,ramp_=dk,grad=-.30,grain=.03)
    s=1-blur(a,5.);p.tint(a*np.clip(np.roll(s,(int(3*P.S),0),(0,1))*1.5,0,1),'#050203',.75)
def plate(p,w,h,c=9,t=3,seed=0,pad=3):
    d=oct_(pad,pad,w-2*pad,h-2*pad,c);o=blur(cv2.dilate(fill(d),np.ones((int(3*P.S),)*2)),.3);p.over(hx('#12070a')[None,None]*np.ones((P.H,P.W,3),np.float32),np.clip(o,0,1))
    p.shape(d,'walnut',r=5,lift=.0,shade=0,tex=grain(seed),grad=.16,spec=.10,edge=1.2);ring(p,pad,pad,w-2*pad,h-2*pad,c,t)
    p.shape(fill(oct_(pad+t,pad+t,w-2*(pad+t),h-2*(pad+t),c-1.6))*(1-fill(oct_(pad+t+1.3,pad+t+1.3,w-2*(pad+t+1.3),h-2*(pad+t+1.3),c-2))),'walnut',rel='flat',lift=-.34,shade=0,ink=0,edge=0)
S_=3.
def make(name,w,h,f):P.canvas(w,h,S_);p=Pic();f(p);out(p,name,w,h);return p
SL,GP,MG,CT=84,12,17,156;BW=MG*2+SL*4+GP*2+CT;BH=SL+2*MG
XS=[MG,MG+SL+GP,MG+2*SL+GP+CT,MG+3*SL+2*GP+CT]
if __name__=='__main__':
    import os;os.makedirs('m',exist_ok=True);print(BW,BH,XS)
    def bar(p):
        plate(p,BW,BH,13,3.4,0)
        for x in XS:recess(p,x,MG,SL,SL)
    make('bar',BW,BH,bar)
    def b72(p):plate(p,76,76,9,2.8,1);recess(p,10,10,56,56,6)
    make('btn',76,76,b72)
    def b54(p):plate(p,58,58,8,2.5,2);recess(p,8,8,42,42,5)
    make('btn_s',58,58,b54)
    make('plate_coin',190,48,lambda p:plate(p,190,48,10,2.8,3));make('plate_time',214,72,lambda p:plate(p,214,72,12,3.,5))
    def act(p):
        o=blur(cv2.dilate(fill(oct_(4,4,92,92,11)),np.ones((int(2.4*P.S),)*2)),.3);hole=fill(oct_(10.4,10.4,79.2,79.2,7));p.over(hx('#12070a')[None,None]*np.ones((P.H,P.W,3),np.float32),np.clip(o,0,1)*(1-hole));ring(p,4,4,92,92,11,5.6,spec=.8,lift=.08,shade=0);p.a*=1-hole
    make('active',100,100,act)
    def por(p):
        o=blur(cv2.dilate(fill(oct_(4,4,92,92,11)),np.ones((int(2.4*P.S),)*2)),.3);hole=fill(oct_(11,11,78,78,7));p.over(hx('#12070a')[None,None]*np.ones((P.H,P.W,3),np.float32),np.clip(o,0,1)*(1-hole));ring(p,4,4,92,92,11,4.6,shade=0);p.shape(fill(oct_(8.4,8.4,83.2,83.2,8.6))*(1-hole),'walnut',r=1.4,lift=-.2,shade=0,edge=.6);p.a*=1-hole
    make('portrait',100,100,por)
    bg=np.full((760,1240,3),hx('#39466b')[::-1],np.float32)
    def put(n,x,y,w,h=None):
        im=cv2.imread(f'm/{n}.png',-1).astype(np.float32)/255;h=h or w;im=cv2.resize(im,(w,h),interpolation=cv2.INTER_AREA);bg[y:y+h,x:x+w]=bg[y:y+h,x:x+w]*(1-im[...,3:])+im[...,:3]*im[...,3:]
    put('bar',20,60,BW*2,BH*2);put('btn',20,320,152);put('btn_s',200,320,116);put('plate_coin',340,320,380,96);put('plate_time',740,320,428,144);put('active',20,500,200);put('portrait',240,500,200)
    for n in('heart_empty','heart_full','heart_gloss','heart_frame'):put(n,20+BW-172,0,344)
    put('sword',20+XS[0]*2+14,60+MG*2+14,140);put('active',20+XS[0]*2-16,60+MG*2-16,200);put('bow',20+XS[1]*2+14,60+MG*2+14,140);put('roll',20+XS[2]*2+12,60+MG*2+12,144);put('upgrade',20+XS[3]*2+16,60+MG*2+16,136);put('face',262,522,156);put('helmet',40,340,112);put('dice',220,340,76);put('coin',352,328,80);put('crown',762,330,124)
    write('sheet.png',bg)
