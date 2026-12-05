# Records every sound effect of the game (audio/sound.js SFX table) offline, through the game's own mix chain, to roblox/data/sfx/<name>.ogg
# (mono, trimmed, peak-normalized to -1 dBFS) and roblox/data/sfx/index.json (length, variants, original peak for the relative volume).
# Usage: node roblox/tools/sfx_rec.mjs /tmp/rec.html && python3 roblox/tools/sfx_rec.py /tmp/rec.html
import asyncio, base64, json, math, os, re, struct, subprocess, sys
from array import array
from playwright.async_api import async_playwright
PAGE = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "sfx")
SRC = open("/home/claude/naranxia/packages/game/src/audio/sound.js").read()
SR = 44100
# variants: a sound that picks one of k timbres (alt(k)) gets k takes, name_1..name_k
def variants(n):
    m = re.search(r"\n  " + n + r": \(\) => \{(.*?)\n  \},", SRC, re.S)
    k = re.search(r"alt\((\d)\)", m.group(1)) if m else None
    return int(k.group(1)) if k else 1
def trim(x):
    pk = max((abs(v) for v in x), default=0)
    if pk < 1e-6: return x, pk
    on, off = pk * 10 ** (-60 / 20), pk * 10 ** (-48 / 20)
    a = next(i for i, v in enumerate(x) if abs(v) > on)
    b = len(x) - 1
    w = int(SR * 0.01)
    while b > a and max(abs(v) for v in x[max(a, b - w):b + 1]) < off: b -= w
    a = max(0, a - int(SR * 0.003)); b = min(len(x), b + w)
    y = x[a:b]
    f = min(len(y), int(SR * 0.03))  # 30 ms fade-out at the cut
    for i in range(f): y[len(y) - f + i] *= 1 - i / f
    return y, pk
async def main():
    os.makedirs(OUT, exist_ok=True)
    idx = {}
    async with async_playwright() as p:
        b = await p.chromium.launch()
        pg = await b.new_page()
        pg.on("pageerror", lambda e: print("err", str(e)[:200]))
        # seeded Math.random: the same takes on every run
        await pg.add_init_script("{let s=12345;Math.random=()=>{s|=0;s=s+0x6D2B79F5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}")
        await pg.goto("file://" + os.path.abspath(PAGE))
        names = await pg.evaluate("__names()")
        for n in names:
            meta = await pg.evaluate("n => __meta(n)", n)
            k = variants(n)
            files = []
            for v in range(k):
                b64 = await pg.evaluate("""async ([n, sec]) => { const m = await __rec(n, sec); const u8 = new Uint8Array(m.buffer); let s = '';
                  for (let i = 0; i < u8.length; i += 0x8000) s += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000)); return btoa(s); }""", [n, meta[2] + 3.2])
                x = array("f"); x.frombytes(base64.b64decode(b64))
                y, pk = trim(list(x))
                g = 0.891 / pk if pk > 0 else 1
                pcm = array("h", (int(max(-1, min(1, s * g)) * 32767) for s in y))
                fn = n + ("_%d" % (v + 1) if k > 1 else "") + ".ogg"
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, fn)], input=pcm.tobytes(), check=True)
                files.append({"file": fn, "sec": round(len(y) / SR, 3), "peakDb": round(20 * math.log10(max(pk, 1e-9)), 2)})
            # family 0 menu, 1 alert, 2 combat, 3 work, 4 creature (sound.js META): min gap s, voice length s, pitch range, base volume
            idx[n] = {"family": meta[0], "gap": meta[1], "len": meta[2], "pitch": meta[3], "vol": meta[4], "takes": files}
            print(n, k, files[0]["sec"], files[0]["peakDb"])
        await b.close()
    json.dump(idx, open(os.path.join(OUT, "index.json"), "w"), indent=1)
asyncio.run(main())
