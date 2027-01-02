"""One 1920x1080 view from four captures taken at the same point with a narrow lens."""
import numpy as np, sys
from PIL import Image
P=np.array([263,46.6,0.])
T={'a':[281.2904,52.4474,-5.5919],'b':[281.2904,52.4474,5.5919],'c':[282.0795,45.2049,-5.8332],'d':[282.0795,45.2049,5.8332]}
def basis(t):
    f=np.array(t)-P; f/=np.linalg.norm(f); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); return f,r,np.cross(r,f)
def view(W,H,vfov,pitch):
    p=np.radians(pitch); F,R,U=basis(P+[np.cos(p),np.sin(p),0]); t=np.tan(np.radians(vfov)/2)
    S=2; w,h=W*S,H*S
    y,x=np.mgrid[0:h,0:w]; u=((x+.5)/w*2-1)*t*W/H; v=(1-(y+.5)/h*2)*t
    d=F+u[...,None]*R+v[...,None]*U
    best=np.full((h,w),-1.); out=np.zeros((h,w,3),np.float32); tt=np.tan(np.radians(20))
    for k,tg in T.items():
        im=np.asarray(Image.open(f'src/{k}.jpg').convert('RGB'),np.float32); ih,iw=im.shape[:2]
        f,r,up=basis(tg); z=d@f; a=(d@r)/z/(tt*iw/ih); b=(d@up)/z/tt
        m=np.minimum(1-abs(a),1-abs(b)); px=(a+1)/2*iw-.5; py=(1-b)/2*ih-.5
        sel=(m>best)&(m>0); x0=np.clip(np.floor(px[sel]).astype(int),0,iw-2); y0=np.clip(np.floor(py[sel]).astype(int),0,ih-2)
        fx=np.clip(px[sel]-x0,0,1)[:,None]; fy=np.clip(py[sel]-y0,0,1)[:,None]
        out[sel]=(im[y0,x0]*(1-fx)+im[y0,x0+1]*fx)*(1-fy)+(im[y0+1,x0]*(1-fx)+im[y0+1,x0+1]*fx)*fy; best[sel]=m[sel]
    print('holes',(best<0).mean()); return Image.fromarray(out.clip(0,255).astype(np.uint8)).resize((W,H),Image.LANCZOS)
view(1920,1080,57,7).save('src/throne_cast.png')
