#!/usr/bin/env python3
"""Live status of the Roblox place Naranxia in one Discord message.

Reads the public Roblox API (players online, servers, visits, likes, favourites) and, with an Open Cloud key, the
faction record of the game (data store NaranxiaRP_Factions_1, key "world", written by RPFactions) to show the faction
that holds the throne with its banner. Edits the same message of the status webhook, so the channel always shows one
up-to-date card, drawn with Pillow in the look of the game's menus (status_assets). Run by .github/workflows/discord-status.yml: each run loops, checking every 10 seconds, for a little
under 6 hours (GitHub's job limit); the hourly schedule queues the next run, which takes over when this one ends.

Environment:
  HOOK         the status channel's webhook URL (secret DISCORD_STATUS_WEBHOOK; never printed)
  ROBLOX_KEY   optional: Open Cloud API key with "universe-datastores.objects:read" on the game (secret
               ROBLOX_API_KEY; never printed). Without it the card shows no reigning faction
  MESSAGE_ID   id of the message to edit (variable STATUS_MESSAGE_ID), else the id kept in ID_FILE
  ID_FILE      file keeping the message id between runs (actions cache)
  EVERY        seconds between checks (10); RUN_FOR: seconds to keep looping (0: one update)
"""
import io
import json
import math
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
import uuid

from PIL import Image, ImageDraw, ImageFont

UNIVERSE = "10781031535"
PLACE = "98517967214956"
GAME_URL = f"https://www.roblox.com/games/{PLACE}"
FACTION_STORE, FACTION_KEY = "NaranxiaRP_Factions_1", "world"
SHOWN_SERVERS = 8
GOLD = 0xE2B43C  # the edge of the card and the stripe beside it
UA = {"User-Agent": "naranxia-discord-status/1.1"}
# until the game's record names another, the throne is Naranxia's (the King's house: the castle's purple and gold chevron)
DEFAULT_REIGN = {"name": "Naranxia", "tag": "NARA", "c1": "6a2c8a", "c2": "e2b43c", "pat": "chevron"}
SLOW = 60  # seconds between reads of what changes slowly (servers, likes, favourites, the throne)

_slow = {"at": -1e9, "servers": [], "likes": 0, "dislikes": 0, "favs": 0, "reign": None, "last": None}


def last_file():
    keep = os.environ.get("ID_FILE", "")
    return os.path.join(os.path.dirname(keep), "last_reign.json") if keep else ""


def remember(reign):
    """The last faction seen on the throne, kept between runs (actions cache), shown while the throne is empty."""
    if not reign:
        return
    _slow["last"] = reign
    f = last_file()
    if f:
        with open(f, "w") as out:
            json.dump(reign, out)


def recall():
    f = last_file()
    if f and os.path.exists(f):
        try:
            _slow["last"] = json.load(open(f))
        except ValueError:
            pass


def get(url, headers=None):
    req = urllib.request.Request(url, headers={**UA, **(headers or {})})
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


# ===== Roblox =====
def read_servers():
    servers, cursor = [], ""
    for _ in range(10):  # up to 1000 servers
        page = get(f"https://games.roblox.com/v1/games/{PLACE}/servers/Public?limit=100&sortOrder=Desc"
                   + (f"&cursor={cursor}" if cursor else ""))
        servers += page.get("data", [])
        cursor = page.get("nextPageCursor")
        if not cursor:
            break
        time.sleep(1)
    return servers


def read_reign(key):
    """The faction on the throne: {name, tag, c1, c2, pat, members} or None."""
    q = urllib.parse.urlencode({"datastoreName": FACTION_STORE, "entryKey": FACTION_KEY})
    w = get(f"https://apis.roblox.com/datastores/v1/universes/{UNIVERSE}/standard-datastores/datastore/entries/entry?{q}",
            {"x-api-key": key})
    if not isinstance(w, dict):
        return None
    f = (w.get("list") or {}).get(w.get("reign") or "")
    if not isinstance(f, dict) or not f.get("name"):
        return None
    return {"name": f["name"], "tag": f.get("tag", ""), "c1": f.get("c1", "2a4aa8"), "c2": f.get("c2", "e2b43c"),
            "pat": f.get("pat", "pale"), "members": len(f.get("members") or {})}


def read_votes():
    v = get(f"https://games.roblox.com/v1/games/votes?universeIds={UNIVERSE}")["data"][0]
    _slow["likes"], _slow["dislikes"] = int(v.get("upVotes") or 0), int(v.get("downVotes") or 0)


def read_favs():
    _slow["favs"] = int(get(f"https://games.roblox.com/v1/games/{UNIVERSE}/favorites/count").get("favoritesCount") or 0)


def read_all():
    d = get(f"https://games.roblox.com/v1/games?universeIds={UNIVERSE}")["data"][0]
    if time.time() - _slow["at"] >= SLOW:
        _slow["at"] = time.time()
        key = os.environ.get("ROBLOX_KEY", "").strip()
        jobs = [("servers", lambda: _slow.update(servers=read_servers())), ("likes", read_votes), ("favorites", read_favs)]
        if key:
            def throne():
                before = (_slow["reign"] or {}).get("name")
                _slow["reign"] = read_reign(key)
                after = (_slow["reign"] or {}).get("name")
                if after != before or _slow.get("throne_logged") is None:
                    _slow["throne_logged"] = True
                    print(time.strftime("%H:%M:%S"), "throne:", after or "empty in the game record", flush=True)
                remember(_slow["reign"])
            jobs.append(("throne", throne))
        for name, job in jobs:
            try:
                job()
            except urllib.error.HTTPError as e:
                print(time.strftime("%H:%M:%S"), f"{name}: Roblox API error {e.code}", flush=True)
            except Exception as e:
                print(time.strftime("%H:%M:%S"), f"{name}: {type(e).__name__}", flush=True)
    return d


# ===== the picture: the look of the game's own menus (RPRobloxUI): dark see-through rounded panels, thin line
# icons, white words, one blue =====
ASSETS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "status_assets")
W, H = 1280, 720
PAGE, PANEL, RAISED = (18, 18, 21), (28, 29, 33), (39, 41, 47)
TEXT, SOFT, FAINT = (247, 247, 248), (186, 187, 193), (134, 136, 145)
MAIN, OK, EDGE = (51, 95, 255), (95, 224, 150), (208, 217, 251)
ICONS = {n: i for i, n in enumerate(("people", "server", "eye", "like", "star", "crown"))}  # Lucide, ISC licence
_art = {}


def art(name):
    """A picture of status_assets, read once."""
    if name not in _art:
        _art[name] = Image.open(os.path.join(ASSETS, name)).copy()
    return _art[name]


def font(size, bold=False):
    key = (size, bold)
    if key not in _art:
        _art[key] = ImageFont.truetype(os.path.join(ASSETS, "Figtree_700Bold.ttf" if bold else "Figtree_500Medium.ttf"), size)
    return _art[key]


def rgb(h):
    try:
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    except (TypeError, ValueError):
        return 42, 74, 168


def rounded(w, h, r):
    """A smooth rounded mask."""
    key = ("mask", w, h, r)
    if key not in _art:
        m = Image.new("L", (w * 4, h * 4), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, w * 4 - 1, h * 4 - 1), r * 4, fill=255)
        _art[key] = m.resize((w, h), Image.LANCZOS)
    return _art[key]


def panel(im, x, y, w, h, r, colour, alpha=1.0, edge=0.15):
    mask = rounded(w, h, r)
    if edge:
        im.paste(EDGE, (x, y), mask.point(lambda v: int(v * edge)))
        x, y, w, h, r = x + 1, y + 1, w - 2, h - 2, max(1, r - 1)
        mask = rounded(w, h, r)
        alpha = max(alpha, .93)
    im.paste(colour, (x, y), mask.point(lambda v: int(v * alpha)))


def icon(im, name, x, y, side, colour):
    i = ICONS[name]
    glyph = art("icons.png").crop((96 * i, 0, 96 * i + 96, 96)).resize((side, side), Image.LANCZOS)
    im.paste(colour, (x, y), glyph)


def clean(s):
    """Words the font can write: anything it does not know is dropped."""
    s = unicodedata.normalize("NFKC", str(s))
    return " ".join("".join(c for c in s if ord(c) < 0x250 and c.isprintable()).split())


def fit(s, size, width, bold=False, least=18):
    """The largest size that fits, then a shorter text."""
    while size > least and font(size, bold).getlength(s) > width:
        size -= 2
    f = font(size, bold)
    if f.getlength(s) > width:
        while s and f.getlength(s + "\u2026") > width:
            s = s[:-1]
        s = s.rstrip() + "\u2026"
    return s, f


def words(im, s, x, y, size, colour=TEXT, bold=False, anchor="lm", width=None):
    s, f = fit(s, size, width, bold) if width else (s, font(size, bold))
    ImageDraw.Draw(im).text((x, y), s, font=f, fill=colour, anchor=anchor)
    return f.getlength(s)


def short(n):
    """1234 -> 1234, 12500 -> 12.5K, 1250000 -> 1.25M: numbers that fit a cell."""
    n = int(n)
    for div, unit in ((1_000_000, "M"), (1_000, "K")):
        if n >= 10 * div if unit == "K" else n >= div:
            v = f"{n / div:.2f}" if n < 10 * div else f"{n / div:.1f}" if n < 100 * div else f"{n // div}"
            return (v.rstrip("0").rstrip(".") if "." in v else v) + unit
    return str(n)


def cloth(reign):
    """The faction's banner, pixel for pixel: the patterns are exported from the game (RPRooms.bannerPatterns),
    20 x 40 with a notched hem."""
    if "patterns" not in _art:
        with open(os.path.join(ASSETS, "banner_patterns.json")) as f:
            _art["patterns"] = json.load(f)
    rows = _art["patterns"].get(reign.get("pat")) or _art["patterns"]["pale"]
    a, b = rgb(reign.get("c1", "2a4aa8")), rgb(reign.get("c2", "e2b43c"))
    im = Image.new("RGBA", (20, 40))
    for y in range(40):
        bits = int(rows[5 * y:5 * y + 5], 16)
        for x in range(20):
            if y == 39 and min(x, 19 - x) % 4 == 0:
                continue
            k = (.9 if y in (0, 38) else 1) * (.982 if y % 4 == 1 else 1)
            im.putpixel((x, y), (*(int(v * k) for v in (b if bits >> (19 - x) & 1 else a)), 255))
    return im


def status_png(d, servers, reign, label):
    """The whole card: the game, its numbers, the throne and the servers."""
    playing = int(d.get("playing") or 0)
    cap = int(d.get("maxPlayers") or 200)
    up, down = _slow["likes"], _slow["dislikes"]
    im = Image.new("RGB", (W, H), PAGE)

    # the game
    im.paste(art("icon.jpg").resize((92, 92), Image.LANCZOS), (48, 46), rounded(92, 92, 20))
    words(im, "Naranxia [RP]", 162, 76, 44, bold=True)
    words(im, "Medieval faction roleplay", 162, 116, 24, SOFT)
    tone = OK if playing else FAINT
    state = f"{playing:,} playing now" if playing else "Nobody in the castle"
    wide = int(font(26, True).getlength(state)) + 74
    panel(im, W - 48 - wide, 64, wide, 56, 28, RAISED)
    im.paste(tone, (W - 48 - wide + 24, 85), rounded(14, 14, 7))
    words(im, state, W - 48 - wide + 50, 92, 26, bold=True)

    # the numbers
    rating = f"{round(100 * up / (up + down))}% likes" if up else "Likes"
    cells = [("people", "Players", short(playing)), ("server", "Servers", short(len(servers))),
             ("eye", "Visits", short(d.get("visits") or 0)), ("like", rating, short(up)), ("star", "Favorites", short(_slow["favs"]))]
    gap, left = 16, 48
    cw = (W - 2 * left - 4 * gap) // 5
    for i, (pic, lab, val) in enumerate(cells):
        x = left + i * (cw + gap)
        panel(im, x, 164, cw, 124, 16, PANEL)
        icon(im, pic, x + 20, 184, 30, SOFT)
        words(im, lab, x + 60, 200, 22, SOFT, width=cw - 76)
        words(im, val, x + 20, 251, 46, bold=True, width=cw - 40)

    # the throne
    top, tall = 304, H - 304 - 46
    half = 500
    panel(im, left, top, half, tall, 16, PANEL)
    r = reign or DEFAULT_REIGN
    flag = cloth(r).resize((140, 280), Image.NEAREST)
    fx, fy = left + 28, top + (tall - 280) // 2 + 4
    rod = ImageDraw.Draw(im)
    rod.rounded_rectangle((fx - 10, fy - 11, fx + 149, fy - 3), 4, fill=SOFT)
    im.paste(flag, (fx, fy), flag)
    tx, tw = fx + 140 + 34, half - 28 - 140 - 34 - 24
    icon(im, "crown", tx, top + 74, 28, SOFT)
    words(im, label, tx + 40, top + 89, 22, SOFT, width=tw - 40)
    name = clean(r["name"]) or "Unnamed faction"
    y = top + 200
    if font(30, True).getlength(name) <= tw or " " not in name:
        words(im, name, tx, top + 142, 44, bold=True, width=tw)
    else:  # two lines, cut where they are the most even
        parts = name.split()
        k = min(range(1, len(parts)), key=lambda n: max(font(30, True).getlength(" ".join(q)) for q in (parts[:n], parts[n:])))
        for i, q in enumerate((parts[:k], parts[k:])):
            words(im, " ".join(q), tx, top + 138 + 36 * i, 30, bold=True, width=tw)
        y += 20
    tag = clean(r.get("tag", ""))
    if tag:
        tagw = int(font(22, True).getlength(tag)) + 32
        panel(im, tx, y - 20, tagw, 40, 20, MAIN, 1, 0)
        words(im, tag, tx + tagw // 2, y, 22, bold=True, anchor="mm")
        y += 54
    count = r.get("members")
    if count:
        icon(im, "people", tx, y - 13, 26, SOFT)
        words(im, f"{count} member" + ("s" if count != 1 else ""), tx + 38, y, 22, SOFT)

    # the servers
    sx, sw = left + half + gap, W - left - (left + half + gap)
    panel(im, sx, top, sw, tall, 16, PANEL)
    icon(im, "server", sx + 24, top + 22, 28, SOFT)
    words(im, "Servers", sx + 64, top + 37, 26, bold=True)
    shown = servers[:SHOWN_SERVERS]
    more = len(servers) - len(shown)
    words(im, f"+{more} more" if more > 0 else f"{len(servers)} open", sx + sw - 24, top + 37, 22, SOFT, anchor="rm")
    if not shown:
        words(im, "No server open right now", sx + sw // 2, top + tall // 2, 26, SOFT, anchor="mm")
        words(im, "Press Play to open the first one", sx + sw // 2, top + tall // 2 + 38, 22, FAINT, anchor="mm")
    step = min(64, (tall - 84) // max(1, len(shown)))
    size = 24 if step > 44 else 20
    for i, s in enumerate(shown, 1):
        n, room = int(s.get("playing", 0)), int(s.get("maxPlayers") or cap)
        y = top + 70 + step * (i - 1) + step // 2
        words(im, f"Server {i}", sx + 24, y, size)
        gx, gw, gh = sx + 146, sw - 146 - 148, 12 if step > 44 else 10
        im.paste(RAISED, (gx, y - gh // 2), rounded(gw, gh, gh // 2))
        full = max(gh if n else 0, round(gw * min(1, n / room if room else 0)))
        if full:
            im.paste(MAIN, (gx, y - gh // 2), rounded(full, gh, gh // 2))
        words(im, f"{n} / {room}", sx + sw - 24, y, size, bold=True, anchor="rm")
    # a gold edge, and nothing at all outside it
    m, rim = 20, 5
    w, h = W - 2 * m, H - 2 * m
    done = Image.new("RGBA", (w, h), (*GOLD.to_bytes(3, "big"), 0))
    done.putalpha(rounded(w, h, 26))
    inside = im.crop((m + rim, m + rim, W - m - rim, H - m - rim))
    done.paste(inside, (rim, rim), rounded(w - 2 * rim, h - 2 * rim, 26 - rim))
    out = io.BytesIO()
    done.save(out, "PNG", compress_level=6)
    return out.getvalue()


# ===== the card =====
def join_link(job_id):
    return f"https://www.roblox.com/games/start?placeId={PLACE}&gameInstanceId={job_id}"


def card(d):
    """One live card with the game and server links below it."""
    servers = sorted(_slow["servers"], key=lambda s: -s.get("playing", 0))
    reign = _slow["reign"] or _slow["last"] or DEFAULT_REIGN
    label = "Last on the throne" if not _slow["reign"] and _slow["last"] else "On the throne"
    png = status_png(d, servers, reign, label)

    top = {"color": GOLD, "url": GAME_URL, "image": {"url": "attachment://status.png"}}
    # the links are buttons under the message, side by side, left to right: Play, then one per server (5 per row)
    cap = int(d.get("maxPlayers") or 200)
    buttons = [{"type": 2, "style": 5, "label": "Play Naranxia", "url": GAME_URL}]
    for i, s in enumerate(servers[:SHOWN_SERVERS], 1):
        n, top_ = int(s.get("playing", 0)), int(s.get("maxPlayers") or cap)
        buttons.append({"type": 2, "style": 5, "label": f"Server {i}  {n}/{top_}", "url": join_link(s.get("id", ""))})
    components = [{"type": 1, "components": buttons[k:k + 5]} for k in range(0, len(buttons), 5)]
    return [top], png, components


# ===== Discord =====
def seconds(value):
    try:
        n = float(value)
    except (TypeError, ValueError, OverflowError):
        return 0
    return n if math.isfinite(n) and n > 0 else 0


def response(code, headers, raw):
    try:
        msg = json.loads(raw)
    except (ValueError, UnicodeError):  # some 429 responses are HTML
        msg = {}
    if not isinstance(msg, dict):
        msg = {}
    delay = 0
    if headers.get("X-RateLimit-Remaining") == "0":
        delay = seconds(headers.get("X-RateLimit-Reset-After"))
    if code == 429:
        delay = max(delay, seconds(headers.get("Retry-After")), seconds(msg.get("retry_after"))) or 60
    elif code in (401, 403, 404) and not (code == 404 and msg.get("code") == 10008):
        delay = max(delay, 300)
    # Round up fractional seconds. Never log Discord's response or the webhook.
    return code, msg, math.ceil(delay)


def deadline(path):
    if path:
        try:
            with open(path) as f:
                return seconds(f.read())
        except FileNotFoundError:
            pass
    return 0


def save(path, value):
    with open(path + ".tmp", "w") as f:
        f.write(str(value))
    os.replace(path + ".tmp", path)


def send(method, url, body, png):
    if png is None:
        body = {**body, "attachments": []}
        data, ctype = json.dumps(body).encode(), "application/json"
    else:  # the banner goes with the message as a file (re-sent each time, a few KB)
        body = {**body, "attachments": [{"id": 0, "filename": "status.png"}]}
        b = uuid.uuid4().hex
        data = (f"--{b}\r\nContent-Disposition: form-data; name=\"payload_json\"\r\nContent-Type: application/json\r\n\r\n"
                .encode() + json.dumps(body).encode()
                + f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"files[0]\"; filename=\"status.png\"\r\n"
                  f"Content-Type: image/png\r\n\r\n".encode() + png + f"\r\n--{b}--\r\n".encode())
        ctype = f"multipart/form-data; boundary={b}"
    req = urllib.request.Request(url, data=data, headers={**UA, "Content-Type": ctype}, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return response(r.status, r.headers, r.read())
    except urllib.error.HTTPError as e:
        with e:
            return response(e.code, e.headers, e.read())


def update(hook, mid, last):
    """Check every cycle, only edit on change or after five minutes."""
    d = read_all()
    embeds, png, components = card(d)
    # Compare visible content only. The PNG includes the stats, banner and throne holder.
    visible = (embeds, png, components)
    if mid and last and last[0] == visible and time.time() < last[1]:
        return mid, "0 changes", 0, last
    body = {"username": "Naranxia", "embeds": embeds, "components": components, "allowed_mentions": {"parse": []}}
    if mid:
        code, msg, delay = send("PATCH", f"{hook}/messages/{mid}?with_components=true", body, png)
        if code == 200:
            info = f"{d.get('playing', 0)} players, {len(_slow['servers'])} servers"
            return mid, info, delay, (visible, time.time() + 300)
        # Recreate only a confirmed deleted message, never an unknown webhook.
        if code != 404 or msg.get("code") != 10008 or delay:
            return mid, f"edit failed ({code})", delay, None
        if os.environ.get("MESSAGE_ID", "").strip():
            return mid, "deleted status message: clear STATUS_MESSAGE_ID to replace it", 300, None
        print("the status message is gone: posting a new one")
    code, msg, delay = send("POST", f"{hook}?wait=true&with_components=true", body, png)
    if code != 200 or not msg.get("id"):
        return mid, f"post failed ({code})", delay, None
    return msg["id"], "posted", delay, (visible, time.time() + 300)


def main():
    hook = os.environ.get("HOOK", "").strip().split("?")[0].rstrip("/")
    if not re.match(r"^https://(ptb\.|canary\.)?discord(app)?\.com/api/(v\d+/)?webhooks/\d+/[\w-]+$", hook):
        sys.exit(f"DISCORD_STATUS_WEBHOOK is not a Discord webhook URL ({len(hook)} characters): "
                 "copy it again with the 'Copy Webhook URL' button")
    recall()
    keep = os.environ.get("ID_FILE", "")
    mid = os.environ.get("MESSAGE_ID", "").strip()
    if not mid and keep and os.path.exists(keep):
        with open(keep) as f:
            mid = f.read().strip()
    every = float(os.environ.get("EVERY", "10"))
    stop = time.time() + float(os.environ.get("RUN_FOR", "0"))
    if not os.environ.get("ROBLOX_KEY", "").strip():
        print("no ROBLOX_API_KEY: the reigning faction is not shown")
    # Both processes in the workflow share .status, restored by the next run too.
    retry_file = keep + ".retry_at" if keep else ""
    resume = deadline(retry_file)
    last = None
    n = 0
    while True:
        t0 = time.time()
        if t0 < resume:
            if n == 0:
                print(f"Discord cooldown: {math.ceil(resume - t0)}s left", flush=True)
            if resume >= stop:
                return
            time.sleep(resume - t0)
            continue
        try:
            old = mid
            mid, info, delay, last = update(hook, mid, last)
            if delay:
                resume = time.time() + delay
                info += f", next Discord request in at least {delay}s"
                if retry_file:
                    save(retry_file, resume)
            if keep and mid and mid != old:
                save(keep, mid)
        except urllib.error.HTTPError as e:
            info = f"Roblox API error {e.code}"
        except Exception as e:
            info = f"error: {type(e).__name__}"
        n += 1
        if n == 1 or n % 60 == 0 or not info[0].isdigit():
            print(time.strftime("%H:%M:%S"), info, flush=True)
        now = time.time()
        wake = max(now + 1, t0 + every, resume)
        if wake >= stop:
            return
        time.sleep(wake - now)


if __name__ == "__main__":
    main()
