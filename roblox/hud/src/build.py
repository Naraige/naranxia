import cv2,os,re,json,base64,shutil
import art,ui
os.makedirs('site',exist_ok=True);os.makedirs('m',exist_ok=True)
SP={**{n:f() for n,f in art.A.items()},**{n:f() for n,f in art.FR.items()},**{n:f() for n,f in ui.U.items()}}
uri={}
for n,s in SP.items():
    ok,b=cv2.imencode('.png',s.im(),[cv2.IMWRITE_PNG_COMPRESSION,9]);open(f'm/{n}.png','wb').write(b.tobytes());uri[n]='data:image/png;base64,'+base64.b64encode(b.tobytes()).decode()
h=open('page.html').read().replace('/*FONTS*/',open('fonts.css').read())
h=h.replace('/*SIZES*/',json.dumps({n:[s.w,s.h] for n,s in SP.items()},separators=(',',':'))).replace('/*FRAMES*/',json.dumps([uri[n] for n in('roll','roll1','roll2','roll3')]))
h=re.sub(r'src="i/([a-z0-9_]+)\.png"',lambda m:f'src="{uri[m[1]]}"',h)
# sprites used from the script come from one table
h=h.replace('src="i/${n}.png"','src="${IM[n]}"').replace('src="i/${o.f}.png"','src="${IM[o.f]}"').replace('src="i/${f}.png"','src="${IM[f]}"')
h=h.replace("const $=i=>document","const IM="+json.dumps({n:uri[n] for n in SP if n not in('bar','active','heart_full','heart_empty','heart_trace','heart_rim','portrait','plate_coin','plate_time','rule','roll1','roll2','roll3','key','hidden')},separators=(',',':'))+";\nconst $=i=>document",1)
open('site/index.html','w').write(h);shutil.copy('/home/claude/hd/site/scene.jpg','site/scene.jpg');print(len(h)//1024,'KB',len(SP),'sprites','i/' in re.sub(r'data:[^"]+','',h) and re.findall(r'i/[a-z_$]+[^"]{0,12}',re.sub(r'data:[^"\']+','',h))[:5])
