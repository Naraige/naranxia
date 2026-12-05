# Block shade maps for the Roblox port, ported line by line from the game's GLSL (packages/game/src/rendering/blocks.js GLBLK, hn3 of materials.js).
# Each map holds the shade t (x edge e, x per-block brightness for terrain kinds) the shader multiplies the block colour by, stored as
# byte = round(255 * t / mx); the client tints it with Color3 = part colour * mx, so the drawn colour is colour * t like the game.
# Ground kinds get 64 x 64 maps (4 x 4 blocks, each block its own noise and brightness), the others 32 x 32 (2 x 2 blocks).
# Overlay maps ("a": 1) use byte 0 for transparent: the grass lip (dirt under a 2 to 4 pixel green rim), brick mortar, barrel hoops,
# ore specks, fruit dots and the winter snow pixels. Output: roblox/data/hd-texture/blocktex64.json. Run: python3 blocktex64.py
import json, os
import numpy as np

F = np.float32
def fract(x): return x - np.floor(x)
def hn3(x, y, z):
    p = fract(np.array([x, y, z], dtype=F) * F(.3183099) + np.array([.71, .113, .419], dtype=F)) * F(17.)
    return float(fract(F(p[0] * p[1] * p[2] * (p[0] + p[1] + p[2]))))
def bq4(t, a, b, c, d): return a if t < .22 else (b if t < .58 else (c if t < .86 else d))
fmod = lambda a, b: a - b * np.floor(a / b)

# returns (t, e, overlay) for kind m at pixel pc, face seed fz; overlay = shade of an overlay pixel or None
def blk(m, px, py, fz, up, ov=None):
    pinx, piny = fmod(px, 16.), fmod(py, 16.)
    bidx, bidy = np.floor(px / 16.), np.floor(py / 16.)
    pn = hn3(px, py, fz); bn = hn3(bidx, bidy, fz + 1.)
    t, e, o = 1., 1., None
    ed = pinx < .5 or piny < .5
    if m in (1, 8):
        t = bq4(pn, .82, .94, 1.04, 1.13)
        if hn3(np.floor(px * .5), np.floor(py * .5), fz + 2.) > .86: t *= .9
        if ed: e = .95 if up else 1.
    elif m in (2, 7):
        p2 = hn3(np.floor((px + bn * 7.) * .5), np.floor(py * .5), fz + 2.)
        t = .82 if p2 < .16 else bq4(pn, .92, .99, 1.04, 1.1)
        if p2 > .93: t = 1.16
        if ed: e = .9 if m == 7 else (.95 if up else .9)
    elif m in (3, 13, 12):
        r = py; sx = np.floor((px + np.floor(hn3(r, bidx, fz) * 5.)) / 3.)
        t = bq4(hn3(sx, r, fz + 3.), .87, .96, 1.03, 1.1) * (.97 + .06 * pn)
        if m == 13:
            row = np.floor(py / 8.); bx = fmod(px + fmod(row, 2.) * 4., 8.)
            if fmod(py, 8.) < .5 or bx < .5: t *= .76
        elif ed: e = .93 if up else .86
        if m == 12 and ov == "ore":
            cqx, cqy = np.floor(px / 4.), np.floor(py / 4.); qx, qy = fmod(px, 4.), fmod(py, 4.)
            g = hn3(cqx, cqy, fz + 7.); k = hn3(px, py, fz + 8.)
            if g > .4 and qx > .5 and qy > .5 and k > .14: o = 1.08 if k > .7 else .92
    elif m == 4:
        t = .93 if pn < .14 else (1.06 if pn > .86 else 1.)
        if ed: e = .96
    elif m == 5:
        t = .95 if pn < .12 else (1.03 if pn > .9 else 1.)
        if ed: e = .97
    elif m == 6:
        t = bq4(hn3(np.floor(px * .5), np.floor(py * .5), fz + 5.), .8, .94, 1.05, 1.16) * (.97 + .06 * pn)
        if ed: e = .92
    elif m == 9:
        row = np.floor(py / 4.); sx = px + fmod(row, 2.) * 3.
        t = bq4(hn3(np.floor(sx / 6.), row, fz), .86, .96, 1.04, 1.12) * (.66 if (fmod(py, 4.) < .5 or fmod(sx, 6.) < .5) else 1.)
    elif m in (10, 14, 31):
        t = bq4(pn, .7, .9, 1.04, 1.18)
        if ed: e = .86
        if m == 31 and ov == "fruit":
            cqx, cqy = np.floor(px / 5.), np.floor(py / 5.); qx, qy = fmod(px, 5.), fmod(py, 5.)
            if hn3(cqx, cqy, fz + 6.) > .62 and .5 < qx < 3.5 and .5 < qy < 3.5: o = 1.35 if (qx < 1.5 and qy > 2.5) else 1.
    elif m in (11, 15):
        if up:
            rg = max(abs(pinx - 7.5), abs(piny - 7.5))
            t = (.9 if m == 15 else .6) if rg > 6.6 else (1.08 if fmod(np.floor(rg), 2.) < .5 else .92)
        elif m == 11:
            st = hn3(px, np.floor((py + np.floor(hn3(px, 0., fz) * 6.)) / 5.), fz)
            t = bq4(st, .78, .94, 1.04, 1.14)
        else:
            t = .95 if pn < .2 else 1.02
            if hn3(np.floor((px + np.floor(py) * 2.) / 3.), py, fz) > .86 and hn3(py, 1., fz) > .35: t = .28
    elif m == 20:
        row = np.floor(py / 4.); jx = np.floor(hn3(row, 1., fz) * 16.); sx = px + jx; my = fmod(py, 4.)
        t = bq4(hn3(np.floor(sx / 16.), row, fz + 2.), .87, .96, 1.03, 1.1) * (.96 + .08 * pn)
        if hn3(np.floor(px / 3.), py, fz + 6.) > .9: t *= .93
        if my < .5 or fmod(sx, 16.) < .5: t *= .7
        elif my > 2.5: t *= 1.05
    elif m in ("logend",):
        rg = max(abs(pinx - 7.5), abs(piny - 7.5)); t = .68 if rg > 6.6 else (1.08 if fmod(np.floor(rg), 2.) < .5 else .93)
    elif m in ("logv", "logh"):
        ac, al = (px, py) if m == "logv" else (py, px)
        st = hn3(ac, np.floor((al + np.floor(hn3(ac, 0., fz) * 6.)) / 5.), fz); t = bq4(st, .8, .94, 1.04, 1.13)
    elif m == 24:
        row = np.floor(py / 8.); sx = px + fmod(row, 2.) * 8.; bk = np.floor(sx / 16.); my = fmod(py, 8.); mx = fmod(sx, 16.)
        t = bq4(hn3(bk, row, fz + 3.), .9, .97, 1.02, 1.08) * (.95 + .1 * pn)
        if my < .5 or mx < .5: t *= .64
        elif my > 6.5 or mx > 14.5: t *= 1.07
    elif m == 25:
        row = np.floor(py / 4.); sx = px + fmod(row, 2.) * 4.
        t = bq4(hn3(np.floor(sx / 8.), row, fz + 4.), .85, .96, 1.03, 1.12) * (.96 + .08 * pn)
        if fmod(py, 4.) < .5 or fmod(sx, 8.) < .5:
            t = .96 + .08 * pn
            if ov == "mortar": o = t
    elif m == 26:
        row = np.floor(py / 4.); sx = px + fmod(row, 2.) * 2.; my = fmod(py, 4.)
        t = bq4(hn3(np.floor(sx / 4.), row, fz + 5.), .84, .95, 1.04, 1.14) * (.97 + .06 * pn)
        if my < .5 or fmod(sx, 4.) < .5: t *= .7
        elif my > 2.5: t *= 1.06
    elif m == 27:
        jt = np.floor(hn3(px, 1., fz) * 5.); st = hn3(px, np.floor((py + jt) / 5.), fz + 4.)
        t = (.82 if st < .28 else (1. if st < .7 else 1.13)) * (.8 if fmod(py + jt, 5.) < .5 else 1.) * (.97 + .06 * pn)
    elif m == 28:
        b = hn3(np.floor(px / 2.), np.floor(py / 2.), fz); t = bq4(pn, .96, .99, 1.01, 1.04) * (.93 if b < .07 else (1.05 if b > .95 else 1.))
    elif m == 29:
        t = bq4(hn3(np.floor(px / 2.), py, fz), .92, .98, 1.02, 1.07)
        if fmod(px + py, 4.) < .5: t *= .95
    elif m == 32:
        t = .76 if fmod(px, 4.) < 1. else bq4(pn, .92, .99, 1.04, 1.1)
    elif m == 33:
        if up: t = bq4(pn, .8, .95, 1.05, 1.2)
        else:
            st = hn3(px, np.floor(py / 6.), fz); t = .74 if st < .3 else (1. if st < .7 else 1.18)
    elif m == 34:
        if pinx < 1. or piny > 14.5: t = 1.16
        elif pinx > 14.5 or piny < 1.: t = .78
        else: t = (.93 if fmod(py, 4.) < .5 else 1.) * (.98 + .04 * pn)
    elif m == 35:
        if up:
            rg = max(abs(pinx - 7.5), abs(piny - 7.5)); t = .7 if rg > 6.6 else (.8 if fmod(px, 4.) < .5 else 1.)
        else:
            t = .74 if fmod(px, 4.) < .5 else (.95 + .1 * pn)
            if (1.5 < piny < 3.5) or (11.5 < piny < 13.5):
                t = 1.
                if ov == "hoop": o = 1.
    elif m == 36:
        fr = pinx < 2. or pinx > 13.5 or piny < 2. or piny > 13.5
        if fr: t = .7 + .08 * pn
        else:
            t = .82 if fmod(py, 4.) < .5 else (.97 + .06 * pn)
            if abs(pinx - piny) < 1.: t = .72
    elif m in (37, 38):
        t = .78 if fmod(px, 4.) < .5 else (.96 + .08 * pn)
        if pinx < 1. or pinx > 14.5 or (m == 37 and piny < 1.) or (m == 38 and piny > 14.5): t = .64
    elif m == 39:
        row = np.floor(py / 8.); sx = px + fmod(row, 2.) * 4.
        t = bq4(hn3(np.floor(sx / 8.), row, fz), .88, .96, 1.03, 1.1) * (.96 + .08 * pn)
        if fmod(py, 8.) < .5 or fmod(sx, 8.) < .5: t *= .7
    elif m == 42:
        t = bq4(hn3(np.floor(px / 3.), py, fz), .9, .98, 1.04, 1.16)
    elif m == 45:
        t = bq4(pn, .95, .99, 1.02, 1.05)
        if ed: e = .84
    elif m == 46:
        bx = fmod(px, 4.); t = (.95 + .1 * pn) if bx < 2. else .22
        if fmod(py, 8.) < 1.: t = .9
    else:
        t = bq4(pn, .9, .97, 1.03, 1.08)
    # per-block brightness of the terrain kinds (m < 6.5 in the shader)
    if isinstance(m, int) and m < 6.5: t *= .94 + .12 * bn
    return t, e, o

FZT, FZS = 7.3, 3.1
def build(m, n, up, fz, ov=None):
    vals = []
    for y in range(n):
        for x in range(n):
            t, e, o = blk(m, float(x), float(y), fz, up, ov)
            vals.append(o if ov else t * e)
    return vals

def pack(vals, alpha):
    if alpha:
        mx = max([v for v in vals if v is not None] or [1.])
        by = [0 if v is None else max(1, min(255, round(255 * v / mx))) for v in vals]
    else:
        mx = max(vals); by = [max(0, min(255, round(255 * v / mx))) for v in vals]
    return round(mx, 4), "".join("%02x" % b for b in by)

maps, alias = {}, {}
def add(name, m, n, up, ov=None):
    fz = FZT if up else FZS
    vals = build(m, n, up, fz, ov)
    mx, hx = pack(vals, ov is not None)
    for k, v in maps.items():
        if v["h"] == hx and v["n"] == n: alias[name] = k; return
    maps[name] = {"n": n, "mx": mx, "a": 1 if ov else 0, "h": hx}

# terrain kinds: top and side, 64 x 64
for name, m in [("grass", 1), ("dirt", 2), ("stone", 3), ("sand", 4), ("snow", 5), ("gravel", 6), ("path", 7), ("cobble", 9), ("leaves", 10), ("bark", 11),
                ("rock", 13), ("pine", 14), ("birch", 15), ("plant", 16)]:
    n = 64 if m in (1, 2, 3, 4, 5, 6, 7) else 32
    add(name, m, n, True)
    if m in (1, 2, 3, 10, 11, 13, 14, 15): add(name + "_s", m, n, False)  # kinds whose side differs from the top (edges, log ends)
# building kinds, 32 x 32
for name, m in [("planks", 20), ("stonebricks", 24), ("bricks", 25), ("tiles", 26), ("thatch", 27), ("flat", 28), ("wool", 29), ("fruit", 31), ("farmland", 32),
                ("crop", 33), ("metal", 34), ("barrel", 35), ("crate", 36), ("doorlow", 37), ("doortop", 38), ("flagstone", 39), ("water", 42), ("polished", 45),
                ("bars", 46), ("default", 99), ("logend", "logend"), ("logv", "logv"), ("logh", "logh")]:
    add(name, m, 32, True)
    if m in (33, 35): add(name + "_s", m, 32, False)  # crop and barrel draw their sides differently

# overlays: grass lip (dirt under the rim, kind cap of the shader: ry >= 2 + floor(hn3(px, 3, fz) * 3) becomes dirt), per 16-pixel block row
lip = []
for y in range(32):
    for x in range(32):
        ry = y % 16
        if ry >= 2 + np.floor(hn3(float(x), 3., FZS) * 3.):
            t, e, _ = blk(2, float(x), float(y), FZS, False); lip.append(t * e)
        else: lip.append(None)
mx, hx = pack(lip, True); maps["lip"] = {"n": 32, "mx": mx, "a": 1, "h": hx}
for name, m, ov, up in [("mortar", 25, "mortar", False), ("mortar_t", 25, "mortar", True), ("hoop", 35, "hoop", False), ("ore", 12, "ore", True), ("ore_s", 12, "ore", False),
                        ("fruitdot", 31, "fruit", True)]:
    add(name, m, 32, up, ov)
# winter snow masks (full winter weight), 32 x 32
for name, k in [("snow_g", 1.1), ("snow_d", .5), ("snow_r", .7), ("snow_lt", 1.05), ("snow_ls", .22)]:
    thr = k - (.06 if name.startswith("snow_l") else .08)
    v = [1. if hn3(float(x), float(y), 9.1) < thr else None for y in range(32) for x in range(32)]
    for i in range(len(v)):
        if v[i] is not None:
            x, y = i % 32, i // 32
            if name == "snow_g": v[i] = .94 if hn3(float(x), float(y), FZT) < .15 else 1.
    mx, hx = pack(v, True); maps[name] = {"n": 32, "mx": mx, "a": 1, "h": hx}

out = {"v": 2, "maps": maps, "alias": alias}
here = os.path.dirname(os.path.abspath(__file__))
dst = os.path.join(here, "..", "..", "data", "hd-texture", "blocktex64.json")
s = json.dumps(out, separators=(",", ":"))
open(dst, "w").write(s)
print("maps", len(maps), "aliases", len(alias), "bytes", len(s))
