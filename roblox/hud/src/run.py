import sys;from icons import *
n=sys.argv[1:] or list(IC)
import os;os.makedirs('m',exist_ok=True)
for k in n:
    if k=='hearts':continue
    write(f'm/{k}.png',whole(IC[k]()) if k=='face' else IC[k]().done(512))
if 'hearts' in n or len(sys.argv)==1:
    for k,v in heart_parts().items():write(f'm/{k}.png',whole(v))
a=list(IC)+['heart_empty','heart_full','heart_frame','heart_gloss'];W=5;c=300;bg=np.full((-(-len(a)//W)*c,W*c,3),hx('#2b1a22')[::-1],np.float32)
for i,k in enumerate(a):
    im=cv2.imread(f'm/{k}.png',-1)
    if im is None:continue
    im=im.astype(np.float32)/255;q=cv2.resize(im,(210,210),interpolation=cv2.INTER_AREA);x,y=(i%W)*c+6,(i//W)*c+6
    for z,ox,oy in((q,0,0),(cv2.resize(im,(72,72),interpolation=cv2.INTER_AREA),214,130)):h=z.shape[0];bg[y+oy:y+oy+h,x+ox:x+ox+h]=bg[y+oy:y+oy+h,x+ox:x+ox+h]*(1-z[...,3:])+z[...,:3]*z[...,3:]
write('sheet.png',bg)
