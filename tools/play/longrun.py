import sys
from pathlib import Path
from playwright.sync_api import sync_playwright
ROOT = Path(__file__).resolve().parents[2]; sys.path.insert(0, str(ROOT / 'tools'))
# usage: python3 tools/play/longrun.py SCRIPT.js [page.html]   (after npm run build; page: another build, to compare): runs a long probe with manual frames, prints its console lines
JS = Path(sys.argv[1]).read_text()
with sync_playwright() as p:
    import fontroute
    b = p.chromium.launch(args=['--use-gl=swiftshader', '--enable-webgl', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader'])
    sys.path.insert(0, str(ROOT / 'tests'))
    from browser_fixture import INIT
    cx = b.new_context(viewport={'width': 1280, 'height': 720})
    cx.add_init_script(INIT)
    pg = cx.new_page()
    pg.on('console', lambda m: print('LOG', m.text, flush=True) if m.type in ('log', 'error') else None)
    pg.on('pageerror', lambda e: print('PAGEERR', str(e)[:300], flush=True))
    pg.route('**/three.min.js', lambda r: r.fulfill(path=str(ROOT / 'node_modules/three/build/three.min.js'), content_type='application/javascript'))
    pg.route('**/peerjs**', lambda r: r.abort())
    fontroute.setup(pg)
    pg.goto((Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else ROOT / 'dist/naranxia_readable.html').as_uri(), timeout=900000); pg.wait_for_timeout(5000)
    pg.set_default_timeout(0)
    try:
        print('RESULT', pg.evaluate(JS), flush=True)
    except Exception as e:
        print('RESULT', str(e)[:20000], flush=True)
