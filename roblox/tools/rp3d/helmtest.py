import sys, json
import build
from build import runtime, export, P
H = [('greathelm', 'c8263a', None), ('barbute', 'eac344', None), ('armet', 'c8263a', None), ('bascinet', '2f62c8', None),
     ('crowned', None, None), ('winged', None, 'd4af37'), ('sallet', 'eeeae0', None), ('kettle', None, None)]
lua, m = runtime()
root = lua.eval('Instance.new("Model")')
for i, (kind, plume, wing) in enumerate(H):
    holder = lua.eval('Instance.new("Model")'); holder.Parent = root
    c = lua.table_from({k.encode(): v for k, v in dict(skin=lua.eval('Color3.fromHex("e0b48f")'), hair=lua.eval('Color3.fromHex("5a3a22")'), hairStyle=b'short',
        eyes=lua.eval('Color3.fromHex("3a5a8a")'), shirt=lua.eval('Color3.fromHex("4a4038")'), pants=lua.eval('Color3.fromHex("3a3a40")'), boots=lua.eval('Color3.fromHex("3a2a20")')).items()})
    c.armor = lua.table_from({b'pat': b'plate', b'base': b'a8b0ba', b'light': b'dfe5ec', b'dark': b'6f7781', b'extra': b'3a3f46'})
    c.head = kind.encode()
    if kind == 'crowned': c.helmBase, c.helmLight, c.helmDark = b'1f3478', b'3a56b0', b'14224e'
    if plume: c.plume = plume.encode()
    if wing: c.wingCol = wing.encode()
    x = -(i - 3.5) * 16 * P
    m['C'].build(holder, lua.eval(f'CFrame.new({x}, 0, 0)'), c)
parts, imgs = export(lua, root)
json.dump(dict(kind='items', parts=parts, imgs=imgs, center=[0, 4.6, 0], dist=float(sys.argv[2]), elev=float(sys.argv[3]), w=1200, h=400), open(sys.argv[1], 'w'))
print(len(parts))
