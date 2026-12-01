"""Store screenshots (docs/store/itch.md): python3 docs/store/src/store_shots.py town winter autumn [night]  (after npm run build; one scene per page load, name@seed for another seed).
Scenes reuse tools/shots/_prelude.js plus common.js (view from above, no banner or event card). Pictures go to dist/store-shots/. VIEW=1920x1080 is a todo for Steam."""
import sys,os
from pathlib import Path
ROOT=Path(__file__).resolve().parents[3]; sys.path.insert(0,str(ROOT/'tools'))
def optimise(p):
    from PIL import Image
    im=Image.open(p).convert('RGB'); im.save(p,optimize=True)
from playwright.sync_api import sync_playwright
import fontroute
HERE=Path(__file__).parent; OUT=ROOT/'dist'/'store-shots'; OUT.mkdir(parents=True,exist_ok=True)
pre=(ROOT/'tools/shots/_prelude.js').read_text()
common=(HERE/'common.js').read_text()
with sync_playwright() as p:
    b=p.chromium.launch(args=['--use-gl=swiftshader','--enable-webgl','--ignore-gpu-blocklist','--enable-unsafe-swiftshader'])
    for name in sys.argv[1:]:
        seed=name.split('@')[1] if '@' in name else '7'; name=name.split('@')[0]
        src=(HERE/(name+'.js')).read_text().replace('//@PRELUDE',pre.replace('SEED_',seed)+common)
        pg=b.new_page(viewport={'width':1280,'height':720}); errs=[]
        pg.on('pageerror',lambda e:errs.append(str(e)[:300]))
        pg.route('**/three.min.js',lambda r:r.fulfill(path=str(ROOT/'node_modules/three/build/three.min.js'),content_type='application/javascript'))
        fontroute.setup(pg)
        try:
            pg.goto((ROOT/'dist/naranxia_readable.html').as_uri(),timeout=900000); pg.wait_for_timeout(3500)
            print(name,pg.evaluate(src),flush=True)
        except Exception as e: print(name,'EXC',str(e)[:400]); pg.close(); continue
        try:
            pg.wait_for_timeout(2500)
            out=OUT/(name+'.png'); pg.screenshot(path=str(out),timeout=900000); optimise(out)
        except Exception as e: print(name,'SHOT EXC',str(e)[:200]); pg.close(); continue
        print(' ',out.name,errs[:2],flush=True); pg.close()
    b.close()
