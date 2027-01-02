"""Game icon and thumbnail of Naranxia [RP], from captures of a scene set up in the throne room."""
import numpy as np, random
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
src=open('/home/claude/promo2/make.py').read().split('SCENES =')[0].replace('__file__','"/home/claude/promo3/make.py"'); exec(src)
def light(img,cx,cy,rad,power,edge):
    w,h=img.size; y,x=np.mgrid[0:h,0:w]; a=np.asarray(img,np.float32)
    d=np.hypot((x-cx)/rad,(y-cy)/rad); glow=np.clip(1-d,0,1)[...,None]**1.6
    v=np.clip(1-edge*np.clip(np.hypot((x-w/2)/(w/2),(y-h/2)/(h/2))-.55,0,1)**1.3,0,1)[...,None]
    a=a*v; a=255-(255-a)*(1-glow*np.array([1,.82,.45])*power)
    return Image.fromarray(a.clip(0,255).astype(np.uint8))
def embers(img,n,seed,lo,hi):
    r=random.Random(seed); w,h=img.size; g=Image.new('RGB',(w,h)); d=ImageDraw.Draw(g); e=g.copy(); de=ImageDraw.Draw(e)
    for _ in range(n):
        s=r.randint(lo,hi); x,y=r.randrange(w),r.randrange(h)
        if abs(x-w/2)<h*.28 and y>h*.08: continue # never over the angel
        c=r.choice([(255,214,110),(255,170,60),(255,240,190)])
        d.rectangle([x,y,x+s,y+s],fill=c); de.rectangle([x-s,y-s,x+2*s,y+2*s],fill=tuple(v//2 for v in c))
    a=np.asarray(img,np.float32); b=np.asarray(g,np.float32)+np.asarray(e.filter(ImageFilter.GaussianBlur(hi)),np.float32)
    return Image.fromarray((255-(255-a)*(1-b.clip(0,255)/255)).clip(0,255).astype(np.uint8))
def topshade(img,to,a0):
    w,h=img.size; a=np.asarray(img,np.float32); t=np.clip(1-np.arange(h)/to,0,1)[:,None,None]
    return Image.fromarray((a*(1-a0*t**.8)+np.array([8,10,30])*a0*t**.8).clip(0,255).astype(np.uint8))

def purple(img):
    """The two painted panels by the throne keep a fixed blue: give them the purple of the banners."""
    h,s,v=[np.asarray(c,np.float32) for c in img.convert('HSV').split()]
    b=(h>143)&(h<172)&(s>120)&(v>70)
    h=np.where(b,197+(h-157)*.3,h); v=np.where(b,v*.9,v)
    return Image.merge('HSV',[Image.fromarray(c.clip(0,255).astype(np.uint8)) for c in (h,s,v)]).convert('RGB')
t=purple(Image.open('src/wide.png').convert('RGB'))
t=ImageEnhance.Color(t).enhance(1.1); t=light(t,960,400,760,.16,.85); t=shade(t,bottom=.88,start=.7); t=embers(t,64,11,3,7)
centred(t,"NARANXIA",1080-236,19)
centred(t,"SEIZE THE THRONE",1080-72,6,top=(255,255,255),bot=(214,208,196))
t.save('out/thumbnail.png')
i=purple(Image.open('src/square.png').convert('RGB'))
i=ImageEnhance.Color(i).enhance(1.12); i=light(i,512,420,600,.16,.9); i=shade(i,bottom=.9,start=.66); i=embers(i,26,5,4,9)
centred(i,"NARANXIA",1024-190,18)
i.save('out/icon.png')
s=Image.new('RGB',(1620,560),(30,30,34)); s.paste(t.resize((960,540),Image.LANCZOS),(10,10)); s.paste(i.resize((400,400),Image.LANCZOS),(985,10)); s.paste(i.resize((150,150),Image.LANCZOS),(1400,10)); s.paste(t.resize((210,118),Image.LANCZOS),(1400,180)); s.save('out/board.png')
