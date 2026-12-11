"""Runs the RP builder modules (Luau) under Lua with a mock Roblox API and writes a scene JSON for the Three.js renderer.
usage: build.py room NAME out.json | build.py armours K out.json | build.py weapons K out.json"""
import base64, json, re, sys, math
import lupa

SP = '/tmp/claude-0/-home-claude/026e6c9b-ab60-5cac-bad6-a8ab529f7bbb/scratchpad/'
P = 0.16


def luau_to_lua(src):
    src = re.sub(r'(\b[\w\.\[\]]+) \+= ', lambda m: f'{m.group(1)} = {m.group(1)} + ', src)
    src = src.replace('local T = 4', 'local T = 1')
    return src


def runtime():
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    lua.execute(open(SP + 'r3d/mock.lua').read().encode())
    mods = {}
    for name, f in (('C', 'rpchar.lua'), ('R', 'rprooms.lua'), ('S', 'rpscenes.lua')):
        mods[name] = lua.execute(luau_to_lua(open(SP + f).read()).encode())
    return lua, mods


def export(lua, root):
    parts = lua.globals().EXPORT(root)
    out, used = [], set()
    for i in range(1, len(parts) + 1):
        p = parts[i]
        faces = []
        for j in range(1, len(p.faces) + 1):
            f = p.faces[j]
            faces.append(dict(kind=f.kind.decode(), face=f.face.decode(), img=int(f.img), spt=float(f.spt)))
            used.add(int(f.img))
        lights = []
        for j in range(1, len(p.lights) + 1):
            l = p.lights[j]
            lights.append(dict(c=[l.r, l.g, l.b], range=l.range, br=l.br, kind=l.kind.decode()))
        out.append(dict(item=int(p.item), p=[p.p[1], p.p[2], p.p[3]], r=[p.r[k] for k in range(1, 10)], s=[p.s[1], p.s[2], p.s[3]],
                        c=[p.c[1], p.c[2], p.c[3]], t=p.t, faces=faces, lights=lights))
    imgs = {}
    for i in used:
        if i == 0:
            continue
        w, h, data = lua.globals().IMAGEDATA(i)
        w, h = int(w), int(h)
        rows = [data[r * w * 4:(r + 1) * w * 4] for r in range(h)]
        imgs[i] = dict(w=w, h=h, d=base64.b64encode(b''.join(reversed(rows))).decode())
    return out, imgs


def hx(h):
    return [int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)]


def room(name):
    lua, m = runtime()
    root = lua.eval('Instance.new("Model")')
    base = lua.eval('CFrame.new(0, 0, 0)')
    m['S'][name.encode()](root, base, m['C'], m['R'])
    parts, imgs = export(lua, root)
    # room extents from the walls: ceiling = highest part bottom, size from the floor slab
    floor = max(parts, key=lambda p: p['s'][0] * p['s'][2])
    W = floor['s'][0] - 2 * 16 * P
    D = floor['s'][2] - 2 * 16 * P
    H = max(p['s'][1] for p in parts if abs(p['s'][0] - 16 * P) < 1e-3 and p['s'][2] > D * 0.9)
    for p in parts:
        bottom = p['p'][1] - p['s'][1] / 2
        p['hide'] = bottom >= H - 6 * P - 1e-3
        # side walls: thin in x, full height, long in z -> cut down to one block (cutaway view)
        if abs(p['s'][0] - 16 * P) < 1e-3 and abs(p['s'][1] - H) < 1e-3 and p['s'][2] > D * 0.9:
            p['cut'] = 16 * P
    return dict(kind='room', w=560, h=350, parts=parts, imgs=imgs, W=W, D=D, H=H, center=[W / 2, H * 0.3, D / 2])


ARMORS = [
    ('Gambeson', dict(pat='quilt', base='d8ccae', light='e8dcc0', dark='a8987a'), None),
    ('Leather Armor', dict(pat='leather', base='7a5232', light='9a7048', dark='4a2e1a'), dict(kind='cap', b='7a5232', l='9a7048', d='4a2e1a')),
    ('Studded Leather', dict(pat='studs', base='6a4428', light='8a6040', dark='3e2814', extra='c8ced6'), dict(kind='cap', b='6a4428', l='8a6040', d='3e2814')),
    ('Brigandine', dict(pat='brig', base='8a2a2a', light='a83a3a', dark='5a1a1a', extra='eac344'), dict(kind='kettle')),
    ('Chainmail', dict(pat='chain', base='7a7f88', light='9aa0a8', dark='5f666f'), dict(kind='coif', b='7a7f88', l='9aa0a8', d='5f666f')),
    ('Scale Armor', dict(pat='scale', base='7d848e', light='a9b1bb', dark='4f555d'), dict(kind='helm')),
    ('Lamellar Armor', dict(pat='lamellar', base='a07a3a', light='c89a50', dark='6a4a20'), dict(kind='helm')),
    ('Iron Plate', dict(pat='plate', base='8b929c', light='b8c0c8', dark='5d636c', extra='3a3f46', gauntlet=True, sabaton=True), dict(kind='kettle')),
    ('Bronze Plate', dict(pat='plate', base='b0763a', light='d89a58', dark='7a4a20', extra='3a2a1c', gauntlet=True, sabaton=True), dict(kind='barbute', b='b0763a', l='d89a58', d='7a4a20')),
    ('Steel Plate', dict(pat='plate', base='a8b0ba', light='dfe5ec', dark='6f7781', extra='3a3f46', gauntlet=True, sabaton=True), dict(kind='sallet', b='a8b0ba', l='dfe5ec', d='6f7781')),
    ('White Armor', dict(pat='plate', base='e8e8ea', light='ffffff', dark='a8acb4', extra='a3202a', gauntlet=True, sabaton=True), dict(kind='greathelm', b='e8e8ea', l='ffffff', d='a8acb4')),
    ('Black Armor', dict(pat='plate', base='3a3a42', light='5a5a66', dark='1e1c22', extra='8a2a2a', gauntlet=True, sabaton=True), dict(kind='barbute', b='3a3a42', l='5a5a66', d='1e1c22')),
    ('Elven Armor', dict(pat='scale', base='5aa8a0', light='9ad8cc', dark='2a6a64'), dict(kind='sallet', b='5aa8a0', l='9ad8cc', d='2a6a64')),
    ('Dragon Armor', dict(pat='scale', base='a3202a', light='d8483a', dark='4a1014', extra='eac344'), dict(kind='greathelm', b='4a1014', l='a3202a', d='2a0a0c')),
    ('Gold Armor', dict(pat='plate', base='d4af37', light='f0d878', dark='9a7a20', extra='a3202a', gauntlet=True, sabaton=True), dict(kind='greathelm', b='d4af37', l='f0d878', d='9a7a20')),
]


def armours(k):
    lua, m = runtime()
    root = lua.eval('Instance.new("Model")')
    sel = ARMORS[k * 5:(k + 1) * 5]
    names = []
    for i, (name, arm, helm) in enumerate(sel):
        holder = lua.eval('Instance.new("Model")')
        holder.Parent = root
        c = lua.table_from({k.encode(): v for k, v in dict(skin=lua.eval('Color3.fromHex("e0b48f")'), hair=lua.eval('Color3.fromHex("5a3a22")'), hairStyle=b'short',
                                eyes=lua.eval('Color3.fromHex("3a5a8a")'), shirt=lua.eval('Color3.fromHex("4a4038")'), pants=lua.eval('Color3.fromHex("3a3a40")'),
                                boots=lua.eval('Color3.fromHex("3a2a20")')).items()})
        c.armor = lua.table_from({k.encode(): (v.encode() if isinstance(v, str) else v) for k, v in arm.items()})
        if helm:
            c.head = helm['kind'].encode()
            if 'b' in helm:
                c.helmBase, c.helmLight, c.helmDark = helm['b'].encode(), helm['l'].encode(), helm['d'].encode()
        x = -(i - 2) * 22 * P
        cf = lua.eval(f'CFrame.new({x}, 0, 0)')
        m['C'].build(holder, cf, c)
        names.append(name)
    parts, imgs = export(lua, root)
    return dict(kind='items', parts=parts, imgs=imgs, names=names, center=[0, 2.6, 0], dist=19, elev=0.12, w=720, h=400)


def fit(width, height, w, h):
    t = math.tan(math.radians(15))
    return max(width / 2 / (t * w / h), height / 2 / t)


def weapons(k):
    sys.path.insert(0, SP + 'px')
    import gear
    if k == 3:
        items = []
        for fi, fac in enumerate(gear.FACTIONS):
            for shp, pat in (('heater', 'chevron'), ('kite', 'pale'), ('round', 'plain')):
                g = gear.outline(gear.shield(shp, pat if fi != 1 else 'bend', fac['logo']))
                items.append((g, dict(A=fac['A'], B=fac['B'], L=fac['L'], K=fac['K'])))
        items = items[:9]
    else:
        groups = [gear.SPRITES[0:8], gear.SPRITES[8:14], gear.SPRITES[14:23]]
        items = [(gear.outline(f()), None) for _, _, f in groups[k]]
    parts = []
    n = len(items)
    gap = max(g.W for g, _ in items) * P + 6 * P
    for i, (g, pal) in enumerate(items):
        x0 = -(i - (n - 1) / 2) * gap
        for y in range(g.H):
            x = 0
            while x < g.W:
                ch = g.c[y][x]
                if ch == '.':
                    x += 1
                    continue
                e = x
                while e + 1 < g.W and g.c[y][e + 1] == ch:
                    e += 1
                nrun = e - x + 1
                col = (pal or {}).get(ch) or gear.PAL.get(ch) or 'ff00ff'
                dz = 0.4 if ch == 'r' else (0.9 if ch == 'o' else 1.0)
                cx = x0 + ((x + nrun / 2) - g.W / 2) * P
                cy = (g.H - 1 - y + 0.5) * P
                parts.append(dict(item=i + 1, p=[cx, cy, 0], r=[1, 0, 0, 0, 1, 0, 0, 0, 1], s=[nrun * P, P, dz * P], c=hx(col), t=0, faces=[], lights=[]))
                x = e + 1
    maxh = max(g.H for g, _ in items) * P
    return dict(kind='items', parts=parts, imgs={}, center=[0, maxh / 2, 0], dist=fit(n * gap * 1.06, maxh * 1.15, 900 if k == 3 else 720, 300 if k == 3 else 400), elev=0.1, w=900 if k == 3 else 720, h=300 if k == 3 else 400)


if __name__ == '__main__':
    mode, arg, out = sys.argv[1], sys.argv[2], sys.argv[3]
    if mode == 'room':
        sc = room(arg)
    elif mode == 'armours':
        sc = armours(int(arg))
    else:
        sc = weapons(int(arg))
    json.dump(sc, open(out, 'w'))
    print(mode, arg, len(sc['parts']), 'parts', len(sc['imgs']), 'images')
