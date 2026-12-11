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
    ('Padded Jack', dict(pat='quilt', base='8a2a2a', light='a83a3a', dark='5a1a1a', belt='3a2a1c'), dict(kind='cap', b='5a3a22', l='7a5232', d='3a2414')),
    ('Hide Armor', dict(pat='fur', base='6a4a30', light='8a6a48', dark='3e2a1a', extra='d8ccb4', belt='3a2a1c'), dict(kind='hood', col='6a4a30')),
    ('Ring Mail', dict(pat='ring', base='7a7f88', light='a6acb4', dark='4a4f57'), dict(kind='helm')),
    ('Coat of Plates', dict(pat='brig', base='1f3478', light='2f4aa0', dark='14224e', extra='d4af37'), dict(kind='kettle', b='7a8088', l='a6acb4', d='4a4f57')),
    ('Splint Armor', dict(pat='splint', base='8b929c', light='b8c0c8', dark='4f555d', extra='c9a227', gauntlet=True), dict(kind='bascinet', b='8b929c', l='b8c0c8', d='4f555d')),
    ('Templar Plate', dict(pat='cross', base='d8d8dc', light='f4f4f6', dark='9a9ea6', extra='b02430', gauntlet=True, sabaton=True), dict(kind='greathelm', b='c4cbd3', l='eef2f6', d='7c8590', plume='eeeae0')),
    ('Gothic Plate', dict(pat='fluted', base='a8b0ba', light='e6ebf0', dark='6a727c', extra='3a3f46', gauntlet=True, sabaton=True), dict(kind='armet', b='a8b0ba', l='e6ebf0', d='6a727c', plume='c8263a')),
    ('Fluted Plate', dict(pat='fluted', base='4a4e58', light='7a808c', dark='26282e', extra='c9a227', gauntlet=True, sabaton=True), dict(kind='armet', b='4a4e58', l='7a808c', d='26282e', plume='eac344')),
    ('Royal Guard', dict(pat='trim', base='1f3478', light='3a56b0', dark='14224e', extra='d4af37', gauntlet=True, sabaton=True), dict(kind='crowned', b='1f3478', l='3a56b0', d='14224e')),
    ('Tourney Plate', dict(pat='plate', base='b8c0c8', light='eef2f6', dark='7c8590', extra='1f3478', gauntlet=True, sabaton=True), dict(kind='bascinet', b='b8c0c8', l='eef2f6', d='7c8590', plume='2f62c8')),
    ('Gilded Black', dict(pat='trim', base='2a2830', light='4a4854', dark='15141a', extra='d4af37', gauntlet=True, sabaton=True), dict(kind='winged', b='2a2830', l='4a4854', d='15141a', wing='d4af37')),
    ('Moonsilver', dict(pat='fluted', base='c8d4e0', light='f4f8ff', dark='8a98aa', extra='8fd0ff', gauntlet=True, sabaton=True), dict(kind='winged', b='c8d4e0', l='f4f8ff', d='8a98aa', wing='f4f8ff')),
    ('Obsidian Plate', dict(pat='plate', base='3a2448', light='5a3a6e', dark='1c1024', extra='8fd0ff', gauntlet=True, sabaton=True), dict(kind='armet', b='3a2448', l='5a3a6e', d='1c1024', plume='6a2c8a')),
    ('Winter Knight', dict(pat='trim', base='e8ecf0', light='ffffff', dark='a8b0bc', extra='8fb8d8', gauntlet=True, sabaton=True), dict(kind='greathelm', b='e8ecf0', l='ffffff', d='a8b0bc', plume='8fb8d8')),
    ('Rose Knight', dict(pat='trim', base='b84a6a', light='d87090', dark='7a2a44', extra='d4af37', gauntlet=True, sabaton=True), dict(kind='winged', b='b84a6a', l='d87090', d='7a2a44', wing='eeeae0')),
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
        if arm['pat'] in ('plate', 'fluted', 'cross', 'trim'): c.cape = lua.table_from({b'col': lua.eval('Color3.fromHex("2a4aa8")'), b'trim': lua.eval('Color3.fromHex("d4af37")')})
        c.armor = lua.table_from({k.encode(): (v.encode() if isinstance(v, str) else v) for k, v in arm.items()})
        if helm:
            c.head = helm['kind'].encode()
            if 'plume' in helm: c.plume = helm['plume'].encode()
            elif k < 3 and helm['kind'] in ('greathelm', 'barbute', 'sallet'): c.plume = b'c8263a' if k != 2 else b'eac344'
            if 'wing' in helm: c.wingCol = helm['wing'].encode()
            if 'col' in helm: c.hoodCol = lua.eval(f'Color3.fromHex("{helm["col"]}")')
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
    W = m['W']
    order = [W.ORDER[i] for i in range(1, len(W.ORDER) + 1)]
    cuts = [0, 8, 16, 24, 31, 39, len(order)]
    groups = [order[cuts[g]:cuts[g + 1]] for g in range(6)]
    SH = k == 6
    if SH:
        items = [('S', 'mc', c) for c in [('2a4aa8', 'e8e2cc', 'chevron'), ('a3202a', '2a2830', 'bend'), ('2f7a3a', 'eac344', 'pale'), ('6a2c8a', 'e8e2cc', 'quarter'), ('d8a92a', '2a2830', 'saltire'), ('e8e2cc', 'a3202a', 'cross')]]
        gap = 18 * P
    else:
        items = groups[k]
        gap = [14, 17, 19, 15, 15, 15][k] * P
    n = len(items)
    for i, it in enumerate(items):
        holder = lua.eval('Instance.new("Model")')
        holder.Parent = root
        x = -(i - (n - 1) / 2) * gap
        cf = lua.eval(f'CFrame.new({x}, 0, 0)')
        if SH:
            _, shp, c = it
            W.shield(holder, cf, shp.encode(), lua.eval(f'Color3.fromHex("{c[0]}")'), lua.eval(f'Color3.fromHex("{c[1]}")'), c[2].encode())
        else:
            W.weapon(holder, cf, it)
    parts, imgs = export(lua, root)
    lo = min(p['p'][1] - p['s'][1] / 2 for p in parts)
    hi = max(p['p'][1] + p['s'][1] / 2 for p in parts)
    maxh = hi - lo
    w, h = (720, 300) if SH else (720, 400)
    return dict(kind='items', parts=parts, imgs=imgs, names=[x.decode() if isinstance(x, bytes) else str(x) for x in items] if not SH else None, center=[0, (lo + hi) / 2, 0], dist=fit(n * gap * 1.04, maxh * 1.1, w, h), elev=0.12, w=w, h=h)


ANIMS = [
    [('idle', dict(armor='plate', head='greathelm', plume='c8263a', cape=True)), ('walk', dict(shirt='8a6a4a', tabard=True, hairStyle='ponytail', hair='8a4a2a')),
     ('run', dict(armor='chain', head='helm', cape=True)), ('sit', dict(armor='chain', cape=True, hairStyle='bob', hair='c8a060')), ('sleep', dict(shirt='6a5a8a'))],
    [('wave', dict(armor='chain', cape=True, hair='2a1a10', beard='short')), ('bow', dict(armor='plate', cape=True, hair='6a4a2a')),
     ('applaud', dict(shirt='2f6a4a', shirtStyle='robe', trim='d4af37', robeLegs=True, hairStyle='long', hair='8a5a2a', head='circlet')),
     ('laugh', dict(armor='chain', beard='full', hair='6a4a2a', cape=True)), ('point', dict(armor='plate', cape=True, head='crown', beard='full'))],
    [('slash', dict(weapon='sword', shield=True, armor='plate', head='greathelm', plume='c8263a', cape=True)), ('chop', dict(weapon='battleaxe', armor='scale', head='helm', cape=True)),
     ('thrust', dict(weapon='spear', along=True, armor='chain', head='barbute', plume='e8e2cc')), ('shoot', dict(weapon='longbow', hand='left', armor='chain', head='kettle')),
     ('block', dict(weapon='sword', shield=True, armor='plate', head='sallet', plume='eac344', cape=True))],
    [('equip', dict(weapon='sword', stow=[('sword', 'hip')], armor='chain', cape=True, hair='2a1a10')), ('hammer', dict(weapon='warhammer', shirt='6a4a2a', beard='full', hair='2a1a10')),
     ('drink', dict(held='goblet', armor='chain', cape=True, beard='short')), ('pray', dict(armor='plate', cape=True, hair='c8a060')),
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
        if 'stow' in o: c[b'stow'] = lua.table_from([lua.table_from([a.encode(), b.encode()]) for a, b in o['stow']])
        if o.get('held'): c[b'held'] = o['held'].encode()
        if o.get('shield'): c[b'shield'] = lua.table_from({b'p': col('2a4aa8'), b's': col('e8e2cc'), b'pat': b'chevron'})
        C.build(holder, lua.eval(f'CFrame.new({x * P}, 0, 0)'), lua.table_from(c))
        rigs.append(dict(item=len(rigs) + 1, x=x * P, z=0, anim=name, hand=o.get('hand', 'right'), weapon=o.get('weapon', o.get('held', ''))))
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


GEAR = [
    ('Sword at the hip, shield on the back', dict(armor='chain', stow=[('sword', 'hip')], shieldBack=True, head='helm')),
    ('Hatchet at the belt, dagger in front', dict(armor='brig', stow=[('hatchet', 'belt'), ('dagger', 'front')], head='kettle')),
    ('Claymore across the back', dict(armor='plate', stow=[('claymore', 'back')], head='greathelm', plume='c8263a')),
    ('Longbow and quiver', dict(armor='leather', stow=[('longbow', 'bow')], head='cap')),
    ('Halberd upright on the back', dict(armor='chain', stow=[('halberd', 'up')], head='barbute', plume='e8e2cc')),
    ('Ready: sword and shield in hand', dict(armor='plate', weapon='sword', shield=True, head='sallet', plume='eac344')),
]
GEAR_ARMS = dict(chain=ARMS['chain'], plate=ARMS['plate'], brig=dict(pat='brig', base='8a2a2a', light='a83a3a', dark='5a1a1a', extra='eac344'),
                 leather=dict(pat='leather', base='7a5232', light='9a7048', dark='4a2e1a'))


def gear():
    lua, m = runtime()
    root = lua.eval('Instance.new("Model")')
    col = lambda h: lua.eval(f'Color3.fromHex("{h}")')
    blue = lambda: lua.table_from({b'p': col('2a4aa8'), b's': col('e8e2cc'), b'pat': b'chevron'})
    n = len(GEAR)
    for i, (name, o) in enumerate(GEAR):
        holder = lua.eval('Instance.new("Model")'); holder.Parent = root
        c = {b'skin': col('e0b48f'), b'hair': col('5a3a22'), b'hairStyle': b'short', b'eyes': col('3a5a8a'), b'shirt': col('5a5a60'),
             b'pants': col('4a4a50'), b'boots': col('3a2a20')}
        c[b'armor'] = lua.table_from({kk.encode(): (vv.encode() if isinstance(vv, str) else vv) for kk, vv in GEAR_ARMS[o['armor']].items()})
        c[b'tabard'] = blue()
        if 'stow' in o: c[b'stow'] = lua.table_from([lua.table_from([a.encode(), b.encode()]) for a, b in o['stow']])
        if o.get('shieldBack'): c[b'shieldBack'] = blue()
        if o.get('shield'): c[b'shield'] = blue()
        if 'weapon' in o: c[b'weapon'] = o['weapon'].encode()
        if 'head' in o: c[b'head'] = o['head'].encode()
        if 'plume' in o: c[b'plume'] = o['plume'].encode()
        x = -(i - (n - 1) / 2) * 22 * P
        m['C'].build(holder, lua.eval(f'CFrame.new({x}, 0, 0)'), lua.table_from(c))
    parts, imgs = export(lua, root)
    return dict(kind='items', parts=parts, imgs=imgs, center=[0, 2.7, 0], dist=fit(n * 22 * P * 1.05, 6.2, 900, 400), elev=0.14, w=900, h=400)


if __name__ == '__main__':
    mode, arg, out = sys.argv[1], sys.argv[2], sys.argv[3]
    if mode == 'room':
        sc = room(arg)
    elif mode == 'anims':
        sc = anims(int(arg))
    elif mode == 'gear':
        sc = gear()
    elif mode == 'armours':
        sc = armours(int(arg))
    else:
        sc = weapons(int(arg))
    json.dump(sc, open(out, 'w'))
    print(mode, arg, len(sc['parts']), 'parts', len(sc['imgs']), 'images')
