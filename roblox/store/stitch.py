"""One 1920x1080 view from four captures taken at the same point with a narrow lens."""
import numpy as np, sys
from PIL import Image
P=np.array([262,46.3,0.])
T={'a':[280.7447,51.4764,-4.6736],'b':[280.7447,51.4764,4.6736],'c':[281.3321,44.5569,-4.8200],'d':[281.3321,44.5569,4.8200]}
def basis(t):
    f=np.array(t)-P; f/=np.linalg.norm(f); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); return f,r,np.cross(r,f)
def view(W,H,vfov,pitch):
    p=np.radians(pitch); F,R,U=basis(P+[np.cos(p),np.sin(p),0]); t=np.tan(np.radians(vfov)/2)
    S=2; w,h=W*S,H*S
    y,x=np.mgrid[0:h,0:w]; u=((x+.5)/w*2-1)*t*W/H; v=(1-(y+.5)/h*2)*t
    d=F+u[...,None]*R+v[...,None]*U
    best=np.full((h,w),-1.); out=np.zeros((h,w,3),np.float32); tot=np.zeros((h,w),np.float32); tt=np.tan(np.radians(17))
    for k,tg in T.items():
        im=np.asarray(Image.open(f'src/{k}.jpg').convert('RGB'),np.float32); ih,iw=im.shape[:2]
        f,r,up=basis(tg); z=d@f; a=(d@r)/z/(tt*iw/ih); b=(d@up)/z/tt
        m=np.minimum(1-abs(a),1-abs(b)); px=(a+1)/2*iw-.5; py=(1-b)/2*ih-.5
        sel=m>0; x0=np.clip(np.floor(px[sel]).astype(int),0,iw-2); y0=np.clip(np.floor(py[sel]).astype(int),0,ih-2)
        fx=np.clip(px[sel]-x0,0,1)[:,None]; fy=np.clip(py[sel]-y0,0,1)[:,None]
        W_=np.clip((m[sel]-.0)/.10,1e-3,1)[:,None]**3; out[sel]+=W_*((im[y0,x0]*(1-fx)+im[y0,x0+1]*fx)*(1-fy)+(im[y0+1,x0]*(1-fx)+im[y0+1,x0+1]*fx)*fy); tot[sel]+=W_[:,0]; best[sel]=np.maximum(best[sel],m[sel])
    print('holes',(best<0).mean()); out/=np.maximum(tot,1e-6)[...,None]; return Image.fromarray(out.clip(0,255).astype(np.uint8)).resize((W,H),Image.LANCZOS)
view(1920,1080,38,4.5).save('src/wide.png')
view(1024,1024,34.5,4.5).save('src/square.png')
