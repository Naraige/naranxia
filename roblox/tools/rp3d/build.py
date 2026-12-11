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
    for name, f in (('C', 'rpchar.lua'), ('R', 'rprooms.lua'), ('S', 'rpscenes.lua'), ('W', 'rpweapons.lua')):
        mods[name] = lua.execute(luau_to_lua(open(SP + f).read()).encode())
    mods['C'].W3 = mods['W']
    mods['R'].W3 = mods['W']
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
        out.append(dict(par=(p.par.decode() if isinstance(p.par, bytes) else str(p.par)), name=(p.name.decode() if isinstance(p.name, bytes) else str(p.name)), item=int(p.item), p=[p.p[1], p.p[2], p.p[3]], r=[p.r[k] for k in range(1, 10)], s=[p.s[1], p.s[2], p.s[3]],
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
        p['hide'] = bottom >= H - 6 * P - 1e-3 or p.get('name') == 'SideTrim'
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
        if arm['pat'] == 'plate': c.cape = lua.table_from({b'col': lua.eval('Color3.fromHex("2a4aa8")'), b'trim': lua.eval('Color3.fromHex("d4af37")')})
        c.armor = lua.table_from({k.encode(): (v.encode() if isinstance(v, str) else v) for k, v in arm.items()})
        if helm:
            c.head = helm['kind'].encode()
            if helm['kind'] in ('greathelm', 'barbute', 'sallet'): c.plume = b'c8263a' if k != 2 else b'eac344'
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
    lua, m = runtime()
    root = lua.eval('Instance.new("Model")')
    order = [m['W'].ORDER[i] for i in range(1, 24)]
    groups = [order[0:8], order[8:14], order[14:23]]
    sizes = {}
    if k == 3:
        items = [('S', 'mc', c) for c in [('2a4aa8', 'e8e2cc', 'chevron'), ('a3202a', '2a2830', 'bend'), ('2f7a3a', 'eac344', 'pale'), ('6a2c8a', 'e8e2cc', 'quarter'), ('d8a92a', '2a2830', 'saltire'), ('e8e2cc', 'a3202a', 'cross')]]
        gap, maxh = 18 * P, 24 * P
    else:
        items = groups[k]
        gap = (14 if k == 0 else 16) * P
        maxh = {0: 38, 1: 31, 2: 42}[k] * P
    n = len(items)
    for i, it in enumerate(items):
        holder = lua.eval('Instance.new("Model")')
        holder.Parent = root
        x = -(i - (n - 1) / 2) * gap
        cf = lua.eval(f'CFrame.new({x}, 0, 0)')
        if k == 3:
            _, shp, c = it
            m['W'].shield(holder, cf, shp.encode(), lua.eval(f'Color3.fromHex("{c[0]}")'), lua.eval(f'Color3.fromHex("{c[1]}")'), c[2].encode())
        else:
            m['W'].weapon(holder, cf, it)
    parts, imgs = export(lua, root)
    w, h = (720, 300) if k == 3 else (720, 400)
    return dict(kind='items', parts=parts, imgs=imgs, center=[0, maxh / 2, 0], dist=fit(n * gap * 1.04, maxh * 1.1, w, h), elev=0.12, w=w, h=h)


ANIMS = [
    [('idle', dict(armor='plate', head='greathelm', plume='c8263a', cape=True)), ('walk', dict(shirt='8a6a4a', tabard=True, hairStyle='ponytail', hair='8a4a2a')),
     ('run', dict(armor='chain', head='helm', cape=True)), ('sit', dict(armor='chain', cape=True, hairStyle='bob', hair='c8a060')), ('sleep', dict(shirt='6a5a8a'))],
    [('wave', dict(armor='chain', cape=True, hair='2a1a10', beard='short')), ('bow', dict(armor='plate', cape=True, hair='6a4a2a')),
     ('applaud', dict(shirt='2f6a4a', shirtStyle='robe', trim='d4af37', robeLegs=True, hairStyle='long', hair='8a5a2a', head='circlet')),
     ('laugh', dict(armor='chain', beard='full', hair='6a4a2a', cape=True)), ('point', dict(armor='plate', cape=True, head='crown', beard='full'))],
    [('slash', dict(weapon='sword', shield=True, armor='plate', head='greathelm', plume='c8263a', cape=True)), ('chop', dict(weapon='battleaxe', armor='scale', head='helm', cape=True)),
     ('thrust', dict(weapon='spear', along=True, armor='chain', head='barbute', plume='e8e2cc')), ('shoot', dict(weapon='longbow', hand='left', armor='chain', head='kettle')),
     ('block', dict(weapon='sword', shield=True, armor='plate', head='sallet', plume='eac344', cape=True))],
    [('equip', dict(weapon='sword', armor='chain', cape=True, hair='2a1a10')), ('hammer', dict(weapon='warhammer', shirt='6a4a2a', beard='full', hair='2a1a10')),
     ('drink', dict(armor='chain', cape=True, beard='short')), ('pray', dict(armor='plate', cape=True, hair='c8a060')),
     ('read', dict(shirt='2a3a6a', shirtStyle='robe', trim='c9a227', robeLegs=True, beard='long', hair='b8b4ac'))],
]
ARMS = dict(chain=dict(pat='chain', base='7a7f88', light='9aa0a8', dark='5f666f'), scale=dict(pat='scale', base='7d848e', light='a9b1bb', dark='4f555d'),
            plate=dict(pat='plate', base='a8b0ba', light='dfe5ec', dark='6f7781', extra='3a3f46', gauntlet=True, sabaton=True))


def anims(k):
    lua, m = runtime()
    root = lua.eval('Instance.new("Model")')
    C, R = m['C'], m['R']
    col = lambda h: lua.eval(f'Color3.fromHex("{h}")')
    rigs = []
    gap = 30
    sel = ANIMS[k]
    n = len(sel)
    for i, (name, o) in enumerate(sel):
        x = -(i - (n - 1) / 2) * gap
        holder = lua.eval('Instance.new("Model")')
        holder.Parent = root
        c = {b'skin': col(o.get('skin', 'e0b48f')), b'hair': col(o.get('hair', '5a3a22')), b'hairStyle': o.get('hairStyle', 'short').encode(), b'eyes': col('3a5a8a'),
             b'shirt': col(o.get('shirt', '5a5a60')), b'pants': col(o.get('pants', '4a3a2a')), b'boots': col('3a2a20'), b'belt': col('3a2a1a'), b'arms': b'none', b'rig': True}
        if 'trim' in o: c[b'trim'] = col(o['trim'])
        if 'shirtStyle' in o: c[b'shirtStyle'] = o['shirtStyle'].encode()
        if o.get('robeLegs'): c[b'robeLegs'] = True; c[b'pants'] = c[b'shirt']
        if 'beard' in o: c[b'beard'] = o['beard'].encode()
        if 'head' in o: c[b'head'] = o['head'].encode()
        if 'weapon' in o: c[b'weapon'] = o['weapon'].encode()
        if o.get('hand') == 'left': c[b'weaponHand'] = b'left'
        if o.get('along'): c[b'weaponAlong'] = True
        if 'armor' in o:
            c[b'armor'] = lua.table_from({kk.encode(): (vv.encode() if isinstance(vv, str) else vv) for kk, vv in ARMS[o['armor']].items()})
            c[b'tabard'] = lua.table_from({b'p': col('2a4aa8'), b's': col('e8e2cc'), b'pat': b'chevron'})
        if o.get('cape'): c[b'cape'] = lua.table_from({b'col': col('2a4aa8'), b'trim': col('d4af37')})
        if o.get('tabard') and 'armor' not in o: c[b'tabard'] = lua.table_from({b'p': col('2a4aa8'), b's': col('e8e2cc'), b'pat': b'pale'})
        if 'plume' in o: c[b'plume'] = o['plume'].encode()
        if o.get('shield'): c[b'shield'] = lua.table_from({b'p': col('2a4aa8'), b's': col('e8e2cc'), b'pat': b'chevron'})
        C.build(holder, lua.eval(f'CFrame.new({x * P}, 0, 0)'), lua.table_from(c))
        rigs.append(dict(item=len(rigs) + 1, x=x * P, z=0, anim=name, hand=o.get('hand', 'right'), weapon=o.get('weapon', '')))
    # props for the poses that need furniture (separate items, not rigged)
    for r in rigs:
        F = R.frame(root, lua.eval(f'CFrame.new({r["x"]}, 0, 0)'), 0, 0, 0)
        if r['anim'] == 'sit': R.FUR.stool(F.sub(-6, 0, -2), b'spruce')
        if r['anim'] == 'sleep': R.FUR.bed(F.sub(-9, 0, -1))
        if r['anim'] == 'hammer': F.b(-7, 0, -22, 12, 8, 12, b'log'); F.b(-9, 8, -20, 16, 4, 8, b'darkiron')
        if r['anim'] == 'read': R.FUR.table(F.sub(-10, 0, -18), 20, 10, b'darkoak', 16); F.b(-5, 16, -16, 10, 1, 6, b'parchment')
    parts, imgs = export(lua, root)
    names = {b'name' for b in []}
    w, h = 900, 380
    return dict(kind='anim', parts=parts, imgs=imgs, rigs=rigs, center=[0, 2.3, 0], dist=fit(n * gap * P * 1.2, 6.2, w, h), elev=0.22, yaw=0.18, w=w, h=h)


if __name__ == '__main__':
    mode, arg, out = sys.argv[1], sys.argv[2], sys.argv[3]
    if mode == 'room':
        sc = room(arg)
    elif mode == 'anims':
        sc = anims(int(arg))
    elif mode == 'armours':
        sc = armours(int(arg))
    else:
        sc = weapons(int(arg))
    json.dump(sc, open(out, 'w'))
    print(mode, arg, len(sc['parts']), 'parts', len(sc['imgs']), 'images')
