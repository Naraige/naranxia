import cv2,os,glob,re
from PIL import Image
for f in glob.glob('site/i/*')+glob.glob('site/b/*'):os.remove(f)
IC=['sword','bow','roll','upgrade','castle','emote','helmet','armour','dice','luck','crown','coin','compass']
for n in IC+['face','heart_empty','heart_full','heart_gloss','heart_frame']:
    im=Image.open(f'm/{n}.png');z=384 if n.startswith('heart') else 200;im.resize((z,z),Image.LANCZOS).save(f'site/i/{n}.webp',quality=94,method=6)
    if not n.startswith('heart'):im.resize((320,320),Image.LANCZOS).save(f'site/b/{n}.webp',quality=92,method=6)
for n in('bar','btn','btn_s','plate_coin','plate_time','active','portrait'):Image.open(f'm/{n}.png').save(f'site/i/{n}.webp',quality=95,method=6)
h=open('page.html').read().replace('/*FONTS*/',open('../hud/font/fonts.css').read());open('site/index.html','w').write(h)
