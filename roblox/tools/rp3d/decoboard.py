"""decoboard.py OUTDIR: renders every helmet-decoration variant (rows of the King's board) as close-ups, 3/4 view over profile."""
import sys, json, os, subprocess
from build import runtime, export, P, fit
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
ROWS = [
    ('plume', 'greathelm', dict(plume='c8263a'), [('panache', 'Panache de 3 plumes'), ('feather', 'Grande plume seule'), ('tuft', 'Touffe de crin'), ('roman', 'Crête de crin (romaine)'), ('none', 'Sans plumet')]),
    ('crest', 'greathelm', dict(), [('comb', 'Crête rivetée'), ('fin', 'Haute crête en marches'), ('none', 'Sans crête')]),
    ('crown', 'crowned', dict(helmBase='1f3478', helmLight='3a56b0', helmDark='14224e'), [('fleurons', 'Fleurons'), ('points', 'Couronne de pointes'), ('closed', 'Couronne fermée, globe et croix')]),
    ('wings', 'winged', dict(wingCol='eeeae0'), [('fan', 'Éventail'), ('great', 'Grandes ailes'), ('small', 'Ailettes')]),
    ('visor', 'bascinet', dict(), [('snout', 'Museau pointu'), ('grille', 'Visière plate à grille'), ('open', 'Ouvert, camail de mailles')]),
]
W, H = 1500, 460
spec = []
for key, helm, extra, variants in ROWS:
    lua, m = runtime()
    root = lua.eval('Instance.new("Model")')
    n = len(variants); gap = 17 * P
    for i, (vid, _) in enumerate(variants):
        holder = lua.eval('Instance.new("Model")'); holder.Parent = root
        col = lambda h: lua.eval(f'Color3.fromHex("{h}")')
        c = lua.table_from({b'skin': col('e0b48f'), b'hair': col('5a3a22'), b'hairStyle': b'short', b'eyes': col('3a5a8a'), b'shirt': col('4a4038'), b'pants': col('3a3a40'), b'boots': col('3a2a20')})
        c.armor = lua.table_from({b'pat': b'plate', b'base': b'a8b0ba', b'light': b'dfe5ec', b'dark': b'6f7781', b'extra': b'3a3f46'})
        c.head = helm.encode()
        for k2, v in extra.items(): c[k2.encode()] = v.encode()
        if key in ('crown', 'wings', 'visor', 'crest'): pass
        c.deco = lua.table_from({key.encode(): vid.encode()})
        x = -(i - (n - 1) / 2) * gap
        m['C'].build(holder, lua.eval(f'CFrame.new({x}, 0, 0)'), c)
    parts, imgs = export(lua, root)
    sc = dict(kind='items', parts=parts, imgs=imgs, center=[0, 5.5, 0], dist=fit(n * gap * 1.02, 4.2, W, H), elev=0.16, w=W, h=H)
    js = f'{OUT}/{key}.json'; json.dump(sc, open(js, 'w'))
    subprocess.run(['python3', 'render.py', js, f'{OUT}/{key}.gif', '8'], check=True, capture_output=True)
    for fr, tag in ((1, 'a'), (2, 'b')):
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'{OUT}/{key}.gif', '-vf', f'select=eq(n\\,{fr})', '-frames:v', '1', f'{OUT}/{key}_{tag}.png'], check=True)
    tw = W // n
    vs = []
    for i, (vid, note) in enumerate(variants):
        # the scene is mirrored left-right on screen (x = -(i - mid)), so variant i sits at tile n-1-i
        t = n - 1 - i
        crop = f'crop={tw}:{H}:{t * tw}:0'
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'{OUT}/{key}_a.png', '-i', f'{OUT}/{key}_b.png', '-filter_complex',
                        f'[0]{crop}[a];[1]{crop}[b];[a][b]vstack=2', f'{OUT}/{key}_{vid}.png'], check=True)
        vs.append(dict(id='ABCDE'[i], img=f'{key}_{vid}.png', note=note))
    spec.append(vs)
    print(key, 'ok')
json.dump(spec, open(f'{OUT}/variants.json', 'w'), ensure_ascii=False)
