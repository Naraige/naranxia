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
        s=r.randint(lo,hi); x,y=r.randrange(w),r.randrange(h); c=r.choice([(255,214,110),(255,170,60),(255,240,190)])
        d.rectangle([x,y,x+s,y+s],fill=c); de.rectangle([x-s,y-s,x+2*s,y+2*s],fill=tuple(v//2 for v in c))
    a=np.asarray(img,np.float32); b=np.asarray(g,np.float32)+np.asarray(e.filter(ImageFilter.GaussianBlur(hi)),np.float32)
    return Image.fromarray((255-(255-a)*(1-b.clip(0,255)/255)).clip(0,255).astype(np.uint8))
def topshade(img,to,a0):
    w,h=img.size; a=np.asarray(img,np.float32); t=np.clip(1-np.arange(h)/to,0,1)[:,None,None]
    return Image.fromarray((a*(1-a0*t**.8)+np.array([8,10,30])*a0*t**.8).clip(0,255).astype(np.uint8))
t=Image.open('src/throne_cast.png').convert('RGB')
t=ImageEnhance.Color(t).enhance(1.06); t=light(t,960,430,620,.13,.7); t=topshade(t,330,.72); t=shade(t,bottom=.8,start=.72); t=embers(t,70,7,3,7)
centred(t,"NARANXIA",48,25)
centred(t,"SEIZE THE THRONE",1080-112,9,top=(255,255,255),bot=(214,208,196))
t.save('out/thumbnail.png')
i=Image.open('src/icon.jpg').convert('RGB').crop((222,0,1031,809)).resize((1024,1024),Image.LANCZOS)
i=ImageEnhance.Color(i).enhance(1.08); i=light(i,500,420,560,.12,.75); i=shade(i,bottom=.9,start=.62); i=embers(i,26,3,4,9)
centred(i,"NARANXIA",1024-205,19)
i.save('out/icon.png')
s=Image.new('RGB',(1620,560),(30,30,34)); s.paste(t.resize((960,540),Image.LANCZOS),(10,10)); s.paste(i.resize((400,400),Image.LANCZOS),(985,10)); s.paste(i.resize((150,150),Image.LANCZOS),(1400,10)); s.paste(t.resize((210,118),Image.LANCZOS),(1400,180)); s.save('out/board.png')
