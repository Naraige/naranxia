import asyncio, base64, sys
from playwright.async_api import async_playwright
THEMES = sys.argv[1].split(",")
SEC = int(sys.argv[2])
async def main():
    async with async_playwright() as p:
        b = await p.chromium.launch(args=["--autoplay-policy=no-user-gesture-required"])
        pg = await b.new_page()
        pg.on("pageerror", lambda e: print("err", str(e)[:200]))
        pg.on("console", lambda m: print("con", m.text[:200]) if m.type=="error" else None)
        await pg.route("**/three.min.js", lambda r: r.fulfill(path="/home/claude/naranxia/node_modules/three/build/three.min.js", content_type="application/javascript"))
        await pg.route("https://**", lambda r: r.abort() if "three" not in r.request.url else r.continue_())
        await pg.add_init_script("""
        window.__nxBootReal = false;
        const O = window.OfflineAudioContext;
        window.OfflineAudioContext = function(...a){ const c = new O(...a); const sr = c.startRendering.bind(c); c.startRendering = async () => { const r = await sr(); window.__lastBuf = r; return r; }; return c; };
        """)
        await pg.goto("file:///home/claude/naranxia/dist/nx_music.html")
        await pg.wait_for_function("!!window.__abench", timeout=60000)
        for th in THEMES:
            b64 = await pg.evaluate("""async ([th, sec]) => {
              await window.__abench(th, sec);
              const buf = window.__lastBuf, n = buf.length, L = buf.getChannelData(0), R = buf.getChannelData(1);
              const out = new Int16Array(n * 2);
              for (let i = 0; i < n; i++) { out[i*2] = Math.max(-1, Math.min(1, L[i])) * 32767; out[i*2+1] = Math.max(-1, Math.min(1, R[i])) * 32767; }
              const u8 = new Uint8Array(out.buffer); let s = ''; const CH = 0x8000;
              for (let i = 0; i < u8.length; i += CH) s += String.fromCharCode.apply(null, u8.subarray(i, i + CH));
              return btoa(s);
            }""", [th, SEC])
            raw = base64.b64decode(b64)
            open(f"/tmp/claude-0/mus/{th}.raw", "wb").write(raw)
            print(th, len(raw))
        await b.close()
asyncio.run(main())
