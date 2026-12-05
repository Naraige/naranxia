#!/usr/bin/env python3
# Runs NaranxiaLobby.build under plain Lua (lupa) with a small stand-in for the Roblox API, counts what it makes and draws it:
# plan.png (from above) and view_*.png (perspective, painter's order) so the lobby can be looked at without Studio.
import os, sys, json, math, lupa
from PIL import Image, ImageDraw
H = os.path.dirname(os.path.abspath(__file__)) + '/'
SRC = sys.argv[1] if len(sys.argv) > 1 else H + '../src/NaranxiaLobby.module.lua'
MOCK = r'''
local function any() local t = {} return setmetatable(t, { __index = function(_, k) return k end }) end
Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, k2) return k .. "." .. k2 end }) end })
Vector3 = { new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0 } end }
Vector2 = { new = function(x, y) return { X = x, Y = y } end }
UDim2 = { new = function(a, b, c, d) return { a, b, c, d } end }
NumberRange = { new = function(a, b) return { a, b } end }
NumberSequence = { new = function(a, b) return { a, b } end }
NumberSequenceKeypoint = { new = function(a, b) return { a, b } end }
ColorSequence = { new = function(a, b) return { a, b } end }
local CM = {}
CM.__index = CM
local function cf(p, r) return setmetatable({ p = p, r = r }, CM) end
CM.__mul = function(a, b)
	local r, p = {}, {}
	for i = 1, 3 do
		p[i] = a.p[i] + a.r[i][1] * b.p[1] + a.r[i][2] * b.p[2] + a.r[i][3] * b.p[3]
		r[i] = {}
		for j = 1, 3 do r[i][j] = a.r[i][1] * b.r[1][j] + a.r[i][2] * b.r[2][j] + a.r[i][3] * b.r[3][j] end
	end
	return cf(p, r)
end
local function mm(a, b) local r = {} for i = 1, 3 do r[i] = {} for j = 1, 3 do r[i][j] = a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j] end end return r end
CFrame = {
	new = function(x, y, z) return cf({ x or 0, y or 0, z or 0 }, { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } }) end,
	Angles = function(rx, ry, rz)
		local cx, sx, cy, sy, cz, sz = math.cos(rx), math.sin(rx), math.cos(ry), math.sin(ry), math.cos(rz), math.sin(rz)
		local X = { { 1, 0, 0 }, { 0, cx, -sx }, { 0, sx, cx } }
		local Y = { { cy, 0, sy }, { 0, 1, 0 }, { -sy, 0, cy } }
		local Z = { { cz, -sz, 0 }, { sz, cz, 0 }, { 0, 0, 1 } }
		return cf({ 0, 0, 0 }, mm(mm(X, Y), Z))
	end,
}
local C3 = {}
C3.__index = C3
function C3:Lerp(o, t) return setmetatable({ R = self.R + (o.R - self.R) * t, G = self.G + (o.G - self.G) * t, B = self.B + (o.B - self.B) * t }, C3) end
Color3 = { fromRGB = function(r, g, b) return setmetatable({ R = r / 255, G = g / 255, B = b / 255 }, C3) end, new = function(r, g, b) return setmetatable({ R = r, G = g, B = b }, C3) end }
ALL = {}
local IM = {}
IM.__index = function(t, k) return IM[k] end
function IM:SetAttribute(k, v) self.attr[k] = v end
function IM:Destroy() end
function IM:FindFirstChild() return nil end
Instance = { new = function(c) local o = setmetatable({ ClassName = c, attr = {}, Name = c }, IM) ALL[#ALL + 1] = o return o end }
workspace = setmetatable({ ClassName = "Workspace", Name = "Workspace", attr = {} }, IM)
task = { wait = function() WAITS = (WAITS or 0) + 1 end, spawn = function(f) f() end }
WARN = {}
function warn(s) WARN[#WARN + 1] = s end
function PATH(o) local s = "" local p = o.Parent local n = 0 while p and p ~= workspace and n < 9 do s = p.Name .. "/" .. s p = p.Parent n = n + 1 end return s, p == workspace end
'''
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
lua.execute(MOCK)
mod = lua.execute(open(SRC).read())
L, portal = mod.build(lua.eval('Vector3.new(2400, 300, 0)'))
G = lua.globals()
assert len(G.WARN) == 0, list(G.WARN.values())
assert portal is not None and portal.Text == 'Walk in!', 'portal label'
parts, other, orphans = [], {}, 0
dump = lua.eval(r'''function()
	local out, n = {}, 0
	for _, o in ipairs(ALL) do
		local path, rooted = PATH(o)
		if o.ClassName == "Part" then
			n = n + 1
			out[n] = { o.CFrame.p[1] - 2400, o.CFrame.p[2] - 300, o.CFrame.p[3], o.Size.X, o.Size.Y, o.Size.Z, o.Color.R, o.Color.G, o.Color.B, o.Transparency or 0,
				(tostring(o.Material):find("Neon")) and 1 or 0, o.CanCollide and 1 or 0, o.CastShadow == false and 0 or 1, o.Shape and 1 or 0, path, o.Name, rooted and 1 or 0,
				o.CFrame.r[1][1], o.CFrame.r[1][2], o.CFrame.r[1][3], o.CFrame.r[2][1], o.CFrame.r[2][2], o.CFrame.r[2][3], o.CFrame.r[3][1], o.CFrame.r[3][2], o.CFrame.r[3][3],
				o.Anchored and 1 or 0, o.CanQuery and 1 or 0 }
		else
			n = n + 1
			out[n] = { o.ClassName, rooted and 1 or 0, o.Text or "", path }
		end
	end
	return out
end''')()
signs = []
for v in dump.values():
    v = list(v.values())
    if isinstance(v[0], str):
        other[v[0]] = other.get(v[0], 0) + 1
        if not v[1]: orphans += 1
        if v[0] == 'TextLabel': signs.append(v[2])
    else:
        parts.append(v)
        if not v[16]: orphans += 1
print('parts %d (budget 900), collide %d, shadow %d, neon %d, not anchored %d, can query %d, task.wait calls %s, orphans %d' % (
    len(parts), sum(p[11] for p in parts), sum(p[12] for p in parts), sum(p[10] for p in parts), sum(1 - p[26] for p in parts), sum(p[27] for p in parts), G.WAITS, orphans))
print('other instances:', dict(sorted(other.items())))
print('signs:', signs)
by = {}
for p in parts:
    k = p[14].split('/')[1] if p[14].count('/') > 1 else '(core)'
    by[k] = by.get(k, 0) + 1
print('per chunk:', by)
assert len(parts) <= 900 and orphans == 0 and all(p[26] for p in parts)
far = max(math.hypot(p[0], p[2]) for p in parts if max(p[3], p[5]) < 600)
print('farthest part centre from the lobby centre: %.0f studs' % far)
# nothing but flat things inside the walk (45 x 33), the portal aside
bad = []
for p in parts:
    if p[9] >= 1 or 'Portal' in p[14] or 'Portal' in p[15]: continue
    top = p[1] + p[4] / 2
    if abs(p[0]) - p[3] / 2 < 44.5 and abs(p[2]) - p[5] / 2 < 32.5 and top > 1.0 and p[1] - p[4] / 2 < 12 and math.hypot(p[0], p[2]) > 12:
        bad.append((p[14], round(p[0], 1), round(p[1], 1), round(p[2], 1)))
print('things standing inside the walk:', len(bad), bad[:12])
json.dump(parts, open(H + 'lobby_parts.json', 'w'))

# ---------- drawing ----------
def corners(p):
    hx, hy, hz = p[3] / 2, p[4] / 2, p[5] / 2
    r = [p[17:20], p[20:23], p[23:26]]
    out = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                l = (sx * hx, sy * hy, sz * hz)
                out.append(tuple(p[i] + r[i][0] * l[0] + r[i][1] * l[1] + r[i][2] * l[2] for i in range(3)))
    return out
FACES = [((0, 1, 3, 2), (-1, 0, 0)), ((4, 6, 7, 5), (1, 0, 0)), ((0, 4, 5, 1), (0, -1, 0)), ((2, 3, 7, 6), (0, 1, 0)), ((0, 2, 6, 4), (0, 0, -1)), ((1, 5, 7, 3), (0, 0, 1))]
SUN = (-0.55, 0.62, -0.56)
def shade(p, n):
    r = [p[17:20], p[20:23], p[23:26]]
    wn = tuple(r[i][0] * n[0] + r[i][1] * n[1] + r[i][2] * n[2] for i in range(3))
    k = 1.0 if p[10] else 0.58 + 0.42 * max(0, wn[0] * SUN[0] + wn[1] * SUN[1] + wn[2] * SUN[2]) + (0.1 if wn[1] > 0.9 else 0)
    warm = (1.04, 0.98, 0.9)
    return tuple(max(0, min(255, int(p[6 + i] * 255 * k * (1 if p[10] else warm[i])))) for i in range(3))
def view(name, eye, look, fov=70, W=1280, Hh=720, sky=((255, 196, 140), (120, 150, 220))):
    im = Image.new('RGB', (W, Hh))
    d = ImageDraw.Draw(im, 'RGBA')
    for y in range(Hh):
        t = y / Hh
        d.line([(0, y), (W, y)], fill=tuple(int(sky[1][i] + (sky[0][i] - sky[1][i]) * min(1, t * 1.6)) for i in range(3)))
    f = [look[i] - eye[i] for i in range(3)]
    n = math.sqrt(sum(v * v for v in f)); f = [v / n for v in f]
    rt = [-f[2], 0, f[0]]; n = math.hypot(rt[0], rt[2]); rt = [v / n for v in rt]
    up = [rt[1] * f[2] - rt[2] * f[1], rt[2] * f[0] - rt[0] * f[2], rt[0] * f[1] - rt[1] * f[0]]
    k = (Hh / 2) / math.tan(math.radians(fov / 2))
    polys = []
    for p in parts:
        if p[9] >= 0.99: continue
        if math.dist(p[0:3], eye) > 340 and max(p[3], p[5]) < 600: continue  # what Roblox would not draw
        cs = corners(p)
        cam = [tuple(sum((c[i] - eye[i]) * a[i] for i in range(3)) for a in (rt, up, f)) for c in cs]
        if p[13]:
            c = tuple(sum((p[i] - eye[i]) * a[i] for i in range(3)) for a in (rt, up, f))
            if c[2] > 1: polys.append((c[2] + 500, 'ball', (W / 2 + c[0] / c[2] * k, Hh / 2 - c[1] / c[2] * k, p[3] / 2 / c[2] * k), shade(p, (0, 1, 0)), p[9]))
            continue
        for idx, nr in FACES:
            pts = [cam[i] for i in idx]
            if any(q[2] < 0.5 for q in pts): 
                if all(q[2] < 0.5 for q in pts): continue
                pts = [(q[0], q[1], max(q[2], 0.5)) for q in pts]
            # back faces
            ctr = [sum(cs[i][j] for i in idx) / 4 for j in range(3)]
            r = [p[17:20], p[20:23], p[23:26]]
            wn = tuple(r[i][0] * nr[0] + r[i][1] * nr[1] + r[i][2] * nr[2] for i in range(3))
            if sum(wn[i] * (eye[i] - ctr[i]) for i in range(3)) <= 0: continue
            depth = sum(q[2] for q in pts) / 4
            big = max(p[3], p[4], p[5])
            if big > 100: depth += big * 0.5  # floors and far ground first
            polys.append((depth, 'poly', [(W / 2 + q[0] / q[2] * k, Hh / 2 - q[1] / q[2] * k) for q in pts], shade(p, nr), p[9]))
    polys.sort(key=lambda a: -a[0])
    for dep, kind, geo, col, tr in polys:
        a = int(255 * (1 - tr))
        if kind == 'ball': d.ellipse([geo[0] - geo[2], geo[1] - geo[2], geo[0] + geo[2], geo[1] + geo[2]], fill=col + (a,))
        else: d.polygon(geo, fill=col + (a,))
    im.save(H + name)
def plan(name, S=8, R=70):
    W = int(2 * R * S)
    im = Image.new('RGB', (W, W), (118, 158, 74))
    d = ImageDraw.Draw(im, 'RGBA')
    for p in sorted(parts, key=lambda p: p[1] + p[4] / 2):
        if p[9] >= 0.99 or max(p[3], p[5]) > 600: continue
        cs = corners(p)
        top = sorted(cs, key=lambda c: -c[1])[:4]
        cx, cz = sum(c[0] for c in top) / 4, sum(c[2] for c in top) / 4
        top.sort(key=lambda c: math.atan2(c[2] - cz, c[0] - cx))
        k = 0.8 + min(0.2, (p[1] + p[4] / 2) / 100)
        d.polygon([((c[0] + R) * S, (c[2] + R) * S) for c in top], fill=tuple(int(p[6 + i] * 255 * k) for i in range(3)) + (int(255 * (1 - p[9])),))
    d.rectangle([(R - 45) * S, (R - 33) * S, (R + 45) * S, (R + 33) * S], outline=(255, 255, 255, 160))
    im.save(H + name)
plan('plan.png')
view('view_spawn.png', (0, 20, 42), (0, 7, -20), fov=75)
view('view_high.png', (40, 50, 44), (-10, 0, -12), fov=75)
view('view_armoury.png', (-20, 12, 4), (-55, 5, -14), fov=70)
view('view_east.png', (14, 13, 2), (56, 4, 2), fov=85)
print('drawn')
