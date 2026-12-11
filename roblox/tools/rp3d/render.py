"""render.py scene.json out.gif [frames] [still.png]: renders the scene with Three.js in headless Chromium and encodes a looping GIF."""
import base64, json, os, subprocess, sys, tempfile
from playwright.sync_api import sync_playwright

D = os.path.dirname(os.path.abspath(__file__))
THREE = '/home/claude/naranxia/node_modules/three/build/three.min.js'


def main():
    sc_path, out = sys.argv[1], sys.argv[2]
    n = int(sys.argv[3]) if len(sys.argv) > 3 else 40
    still = sys.argv[4] if len(sys.argv) > 4 else None
    sc = json.load(open(sc_path))
    tmp = tempfile.mkdtemp(dir=D)
    with sync_playwright() as p:
        b = p.chromium.launch(args=['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'])
        pg = b.new_page(viewport={'width': 800, 'height': 500})
        pg.set_content('<html><body style="margin:0;background:#000"></body></html>')
        pg.add_script_tag(path=THREE)
        EX = '/home/claude/naranxia/node_modules/three/examples/js/'
        for f in ['math/SimplexNoise.js', 'shaders/CopyShader.js', 'shaders/SSAOShader.js', 'shaders/LuminosityHighPassShader.js', 'shaders/VignetteShader.js',
                  'postprocessing/EffectComposer.js', 'postprocessing/Pass.js', 'postprocessing/RenderPass.js', 'postprocessing/ShaderPass.js', 'postprocessing/MaskPass.js',
                  'postprocessing/SSAOPass.js', 'postprocessing/UnrealBloomPass.js']:
            if os.path.exists(EX + f):
                pg.add_script_tag(path=EX + f)
        pg.add_script_tag(path=os.path.join(D, 'render.js'))
        pg.on('console', lambda m: print('JS', m.text) if m.type == 'error' else None)
        pg.on('pageerror', lambda e: print('PAGEERR', e))
        pg.evaluate('sc => { window.F = RP(sc, {}); }', sc)
        for i in range(n):
            url = pg.evaluate(f'F({i / n})')
            open(f'{tmp}/f{i:03d}.png', 'wb').write(base64.b64decode(url.split(',')[1]))
        b.close()
    if still:
        subprocess.run(['cp', f'{tmp}/f000.png', still])
    fps = 12
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-framerate', str(fps), '-i', f'{tmp}/f%03d.png', '-vf',
                    'split[a][b];[a]palettegen=max_colors=192:stats_mode=full[p];[b][p]paletteuse=dither=bayer:bayer_scale=4', '-loop', '0', out], check=True)
    subprocess.run(['rm', '-rf', tmp])
    print(out, os.path.getsize(out) // 1024, 'KB')


main()
