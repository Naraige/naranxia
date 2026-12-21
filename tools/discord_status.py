#!/usr/bin/env python3
"""Live status of the Roblox place Naranxia in one Discord message.

Reads the public Roblox API (players online, servers, visits, likes, favourites) and, with an Open Cloud key, the
faction record of the game (data store NaranxiaRP_Factions_1, key "world", written by RPFactions) to show the faction
that holds the throne with its banner. Edits the same message of the status webhook, so the channel always shows one
up-to-date card. Run by .github/workflows/discord-status.yml: each run loops, updating every 10 seconds, for a little
under 6 hours (GitHub's job limit); the hourly schedule queues the next run, which takes over when this one ends.

Environment:
  HOOK         the status channel's webhook URL (secret DISCORD_STATUS_WEBHOOK; never printed)
  ROBLOX_KEY   optional: Open Cloud API key with "universe-datastores.objects:read" on the game (secret
               ROBLOX_API_KEY; never printed). Without it the card shows no reigning faction
  MESSAGE_ID   id of the message to edit (variable STATUS_MESSAGE_ID), else the id kept in ID_FILE
  ID_FILE      file keeping the message id between runs (actions cache)
  EVERY        seconds between updates (10); RUN_FOR: seconds to keep looping (0: one update)
"""
import json
import os
import re
import struct
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
import uuid
import zlib

UNIVERSE = "10781031535"
PLACE = "98517967214956"
GAME_URL = f"https://www.roblox.com/games/{PLACE}"
IMAGE = "https://raw.githubusercontent.com/Naraige/naranxia/main/announce/img/status-throne.png"
FACTION_STORE, FACTION_KEY = "NaranxiaRP_Factions_1", "world"
SHOWN_SERVERS = 8
GOLD = 0xD6A034
GREY = 0x4F545C
UA = {"User-Agent": "naranxia-discord-status/1.1"}
SEP = "\u25ac" * 28  # the separator line (▬), the width of the card with its picture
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
                _slow["reign"] = read_reign(key)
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


# ===== the faction banner, drawn like the game's (RPRooms BPAT: a 20 x 40 cloth, notched hem) =====
PATTERNS = {
    "pale": lambda x, y: 7 <= x <= 12,
    "chevron": lambda x, y: 14 <= y - int(abs(x - 9.5)) <= 19,
    "fess": lambda x, y: 15 <= y <= 24,
    "bend": lambda x, y: abs(x - y * 0.5) < 3,
    "cross": lambda x, y: 8 <= x <= 11 or 12 <= y <= 15,
    "chequy": lambda x, y: (x // 5 + y // 5) % 2 == 0,
    "bordure": lambda x, y: x <= 1 or x >= 18 or y >= 38,
    "stripes": lambda x, y: (x // 4) % 2 == 0,
}


# the 5 x 7 pixel font of the game's store pictures (promo make.py); '#' = filled
FONT = {
 "A": [" ### ", "#   #", "#   #", "#####", "#   #", "#   #", "#   #"],
 "B": ["#### ", "#   #", "#   #", "#### ", "#   #", "#   #", "#### "],
 "C": [" ####", "#    ", "#    ", "#    ", "#    ", "#    ", " ####"],
 "D": ["#### ", "#   #", "#   #", "#   #", "#   #", "#   #", "#### "],
 "E": ["#####", "#    ", "#    ", "#### ", "#    ", "#    ", "#####"],
 "F": ["#####", "#    ", "#    ", "#### ", "#    ", "#    ", "#    "],
 "G": [" ####", "#    ", "#    ", "#  ##", "#   #", "#   #", " ### "],
 "H": ["#   #", "#   #", "#   #", "#####", "#   #", "#   #", "#   #"],
 "I": ["#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "#####"],
 "J": ["  ###", "    #", "    #", "    #", "    #", "#   #", " ### "],
 "K": ["#   #", "#  # ", "# #  ", "##   ", "# #  ", "#  # ", "#   #"],
 "L": ["#    ", "#    ", "#    ", "#    ", "#    ", "#    ", "#####"],
 "M": ["#   #", "## ##", "# # #", "# # #", "#   #", "#   #", "#   #"],
 "N": ["#   #", "##  #", "# # #", "#  ##", "#   #", "#   #", "#   #"],
 "O": [" ### ", "#   #", "#   #", "#   #", "#   #", "#   #", " ### "],
 "P": ["#### ", "#   #", "#   #", "#### ", "#    ", "#    ", "#    "],
 "Q": [" ### ", "#   #", "#   #", "#   #", "# # #", "#  # ", " ## #"],
 "R": ["#### ", "#   #", "#   #", "#### ", "# #  ", "#  # ", "#   #"],
 "S": [" ####", "#    ", "#    ", " ### ", "    #", "    #", "#### "],
 "T": ["#####", "  #  ", "  #  ", "  #  ", "  #  ", "  #  ", "  #  "],
 "U": ["#   #", "#   #", "#   #", "#   #", "#   #", "#   #", " ### "],
 "V": ["#   #", "#   #", "#   #", "#   #", "#   #", " # # ", "  #  "],
 "W": ["#   #", "#   #", "#   #", "# # #", "# # #", "## ##", "#   #"],
 "X": ["#   #", "#   #", " # # ", "  #  ", " # # ", "#   #", "#   #"],
 "Y": ["#   #", "#   #", " # # ", "  #  ", "  #  ", "  #  ", "  #  "],
 "Z": ["#####", "    #", "   # ", "  #  ", " #   ", "#    ", "#####"],
 "0": [" ### ", "#   #", "#  ##", "# # #", "##  #", "#   #", " ### "],
 "1": ["  #  ", " ##  ", "  #  ", "  #  ", "  #  ", "  #  ", " ### "],
 "2": [" ### ", "#   #", "    #", "   # ", "  #  ", " #   ", "#####"],
 "3": ["#### ", "    #", "    #", " ### ", "    #", "    #", "#### "],
 "4": ["   # ", "  ## ", " # # ", "#  # ", "#####", "   # ", "   # "],
 "5": ["#####", "#    ", "#### ", "    #", "    #", "#   #", " ### "],
 "6": [" ### ", "#    ", "#    ", "#### ", "#   #", "#   #", " ### "],
 "7": ["#####", "    #", "   # ", "  #  ", "  #  ", "  #  ", "  #  "],
 "8": [" ### ", "#   #", "#   #", " ### ", "#   #", "#   #", " ### "],
 "9": [" ### ", "#   #", "#   #", " ####", "    #", "    #", " ### "],
 " ": ["   ", "   ", "   ", "   ", "   ", "   ", "   "],
 "-": ["     ", "     ", "     ", " ### ", "     ", "     ", "     "],
 "!": ["#", "#", "#", "#", "#", " ", "#"],
 "'": ["#", "#", " ", " ", " ", " ", " "],
 ",": ["  ", "  ", "  ", "  ", "  ", " #", "# "],
 ".": [" ", " ", " ", " ", " ", " ", "#"],
 "|": [" ", " ", "#", " ", "#", " ", " "],
 "[": ["##", "# ", "# ", "# ", "# ", "# ", "##"],
 "]": ["##", " #", " #", " #", " #", " #", "##"],
 ":": [" ", "#", " ", " ", " ", "#", " "],
 "&": [" ## ", "#  #", " ## ", "# # ", "#  #", "#  #", " ## "],
}

TEXT_TOP, TEXT_BOT, INK = (255, 226, 120), (214, 140, 30), (28, 18, 10)


def plain(s):
    """Upper case letters the font has: accents dropped, anything else a space."""
    s = unicodedata.normalize("NFKD", s.upper())
    return "".join(c if c in FONT else " " for c in s if not unicodedata.combining(c)).strip()


def text_width(s, px):
    return sum((len(FONT[c][0]) + 1) * px for c in s) - px if s else 0


def draw_text(px_grid, s, cx, y, px, top=TEXT_TOP, bot=TEXT_BOT):
    """Gold blocky letters with a dark outline, centred on cx, on a grid of RGBA tuples."""
    H, W = len(px_grid), len(px_grid[0])
    x0 = cx - text_width(s, px) // 2
    cells = []
    x = x0
    for c in s:
        g = FONT[c]
        for r, row in enumerate(g):
            for k, ch in enumerate(row):
                if ch == "#":
                    cells.append((x + k * px, y + r * px, r))
        x += (len(g[0]) + 1) * px
    for cx_, cy_, _ in cells:  # outline
        for yy in range(cy_ - 1, cy_ + px + 1):
            for xx in range(cx_ - 1, cx_ + px + 1):
                if 0 <= yy < H and 0 <= xx < W:
                    px_grid[yy][xx] = (*INK, 255)
    for cx_, cy_, r in cells:
        t = r / 6
        col = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
        for yy in range(cy_, cy_ + px):
            for xx in range(cx_, cx_ + px):
                if 0 <= yy < H and 0 <= xx < W:
                    px_grid[yy][xx] = (*col, 255)


def throne_png(reign, label, scale=3):
    """The throne section as one centred picture: the title, the faction banner, its name and its members."""
    def rgb(h):
        return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
    a, b = rgb(reign["c1"]), rgb(reign["c2"])
    rod, rod_edge = (92, 62, 36), (58, 38, 22)
    test = PATTERNS.get(reign.get("pat"), PATTERNS["pale"])
    name = plain(f"{reign['name']} [{reign.get('tag', '')}]".replace(" []", ""))
    count = reign.get("members")
    W = max(200, text_width(name, 2) + 16)
    BS = 2  # banner pixel size
    by = 16
    H = by + 43 * BS + 6 + 14 + (12 if count else 0) + 4
    px = [[(0, 0, 0, 0)] * W for _ in range(H)]
    draw_text(px, plain(label), W // 2, 3, 1, top=(255, 255, 255), bot=(214, 208, 196))
    bx = W // 2 - 12 * BS
    for y in range(43):
        for x in range(24):
            c = None
            if y < 2:
                c = rod_edge if y == 1 or x in (0, 23) else rod
            elif y >= 3 and 2 <= x < 22:
                cx_, cy_ = x - 2, y - 3
                if not (cy_ == 39 and min(cx_, 19 - cx_) % 4 == 0):  # the notched hem
                    k = 0.94 + 0.06 * (((cx_ * 7 + cy_ * 13) % 5) / 4)  # a little fixed cloth grain
                    c = tuple(min(255, int(v * k)) for v in (b if test(cx_, cy_) else a))
            if c:
                for yy in range(by + y * BS, by + y * BS + BS):
                    for xx in range(bx + x * BS, bx + x * BS + BS):
                        px[yy][xx] = (*c, 255)
    ny = by + 43 * BS + 6
    draw_text(px, name, W // 2, ny, 2)
    if count:
        draw_text(px, f"{count} MEMBER" + ("S" if count != 1 else ""), W // 2, ny + 18, 1,
                  top=(255, 255, 255), bot=(214, 208, 196))
    return png_bytes(px, scale)


def png_bytes(px, scale):
    W, H = len(px[0]), len(px)
    rows = b""
    for y in range(H):
        line = b"".join(bytes(p) * scale for p in px[y])
        rows += (b"\x00" + line) * scale

    def chunk(t, data):
        return struct.pack(">I", len(data)) + t + data + struct.pack(">I", zlib.crc32(t + data) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W * scale, H * scale, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


# ===== the card =====
def join_link(job_id):
    return f"https://www.roblox.com/games/start?placeId={PLACE}&gameInstanceId={job_id}"


def card(d):
    playing = int(d.get("playing") or 0)
    cap = int(d.get("maxPlayers") or 200)
    servers = sorted(_slow["servers"], key=lambda s: -s.get("playing", 0))
    up, down = _slow["likes"], _slow["dislikes"]
    rating = f" ({round(100 * up / (up + down))}%)" if up + down else ""
    reign = _slow["reign"] or _slow["last"] or DEFAULT_REIGN
    label = "Last on the throne" if not _slow["reign"] and _slow["last"] else "On the throne"

    fields = [
        {"name": "Players online", "value": f"**{playing}**", "inline": True},
        {"name": "Servers", "value": f"**{len(servers)}**", "inline": True},
        {"name": "Visits", "value": f"**{int(d.get('visits') or 0):,}**", "inline": True},
        {"name": "Likes", "value": f"**{up:,}**{rating}", "inline": True},
        {"name": "Favorites", "value": f"**{_slow['favs']:,}**", "inline": True},
        {"name": "\u200b", "value": "\u200b", "inline": True},
    ]
    # each section below opens with the separator line (as the field name) and its title in bold
    if reign:
        count = reign.get("members")
        throne = f"**{label}**\n{reign['name']} [{reign['tag']}]"
        if count:
            throne += f"\n{count} member{'s' if count != 1 else ''}"
    else:
        throne = "**On the throne**\nNo faction has taken the throne yet."
    fields.append({"name": SEP, "value": "\u200b", "inline": False})  # the picture below carries the throne, centred
    # the card is two embeds: Discord puts an embed's picture at its bottom, so the faction banner closes the first one,
    # right under the throne, and the throne room picture closes the second one
    top_fields, fields = fields, []

    # the server list, four per field (Discord: 1024 characters per field)
    if servers:
        rows = []
        for i, s in enumerate(servers[:SHOWN_SERVERS], 1):
            n, top = s.get("playing", 0), s.get("maxPlayers") or cap
            rows.append(f"**Server {i}:** `[{n}/{top}]`\nLink: [Join this server]({join_link(s.get('id', ''))})")
        for k in range(0, len(rows), 4):
            head = "**Server list**\n" if k == 0 else ""
            fields.append({"name": SEP if k == 0 else "\u200b", "value": head + "\n".join(rows[k:k + 4]), "inline": False})
        if len(servers) > SHOWN_SERVERS:
            fields[-1]["value"] += f"\n... and {len(servers) - SHOWN_SERVERS} more"
    else:
        fields.append({"name": SEP, "value": "**Server list**\nNo server is open. Join and open the castle!", "inline": False})

    fields.append({"name": SEP, "value": f"**Play :** [Naranxia]({GAME_URL})", "inline": False})
    colour = GOLD if playing else GREY
    top = {
        "title": d.get("name") or "Naranxia",
        "url": GAME_URL,
        "description": SEP,
        "color": colour,
        "fields": top_fields,
    }
    bottom = {
        "color": colour,
        "fields": fields,
        "image": {"url": IMAGE},
        "footer": {"text": "Updated every 10 seconds"},
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }
    png = None
    if reign:
        top["image"] = {"url": "attachment://banner.png"}
        png = throne_png(reign, label)
    return [top, bottom], png


# ===== Discord =====
def send(method, url, body, png):
    if png is None:
        body = {**body, "attachments": []}
        data, ctype = json.dumps(body).encode(), "application/json"
    else:  # the banner goes with the message as a file (re-sent each time, a few KB)
        body = {**body, "attachments": [{"id": 0, "filename": "banner.png"}]}
        b = uuid.uuid4().hex
        data = (f"--{b}\r\nContent-Disposition: form-data; name=\"payload_json\"\r\nContent-Type: application/json\r\n\r\n"
                .encode() + json.dumps(body).encode()
                + f"\r\n--{b}\r\nContent-Disposition: form-data; name=\"files[0]\"; filename=\"banner.png\"\r\n"
                  f"Content-Type: image/png\r\n\r\n".encode() + png + f"\r\n--{b}--\r\n".encode())
        ctype = f"multipart/form-data; boundary={b}"
    req = urllib.request.Request(url, data=data, headers={**UA, "Content-Type": ctype}, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, {}


def update(hook, mid):
    """One update; returns the id of the message shown (a new one is posted only if the old one is gone)."""
    d = read_all()
    embeds, png = card(d)
    body = {"username": "Naranxia", "embeds": embeds, "allowed_mentions": {"parse": []}}
    if mid:
        code, _ = send("PATCH", f"{hook}/messages/{mid}", body, png)
        if code == 200:
            return mid, f"{d.get('playing', 0)} players, {len(_slow['servers'])} servers"
        if code != 404:  # rate limit or Discord hiccup: keep the message, try again next time
            return mid, f"edit failed ({code})"
        print("the status message is gone: posting a new one")
    code, msg = send("POST", f"{hook}?wait=true", body, png)
    if code != 200:
        return mid, f"post failed ({code})"
    print(f"NEW MESSAGE ID: {msg.get('id')}")
    return msg.get("id"), "posted"


def main():
    hook = os.environ.get("HOOK", "").strip().split("?")[0].rstrip("/")
    if not re.match(r"^https://(ptb\.|canary\.)?discord(app)?\.com/api/(v\d+/)?webhooks/\d+/[\w-]+$", hook):
        sys.exit(f"DISCORD_STATUS_WEBHOOK is not a Discord webhook URL ({len(hook)} characters): "
                 "copy it again with the 'Copy Webhook URL' button")
    recall()
    keep = os.environ.get("ID_FILE", "")
    mid = os.environ.get("MESSAGE_ID", "").strip()
    if not mid and keep and os.path.exists(keep):
        mid = open(keep).read().strip()
    every = float(os.environ.get("EVERY", "10"))
    stop = time.time() + float(os.environ.get("RUN_FOR", "0"))
    if not os.environ.get("ROBLOX_KEY", "").strip():
        print("no ROBLOX_API_KEY: the reigning faction is not shown")
    n = 0
    while True:
        t0 = time.time()
        try:
            old = mid
            mid, info = update(hook, mid)
            if keep and mid and mid != old:
                with open(keep, "w") as f:
                    f.write(mid)
        except urllib.error.HTTPError as e:  # Roblox API down or rate limited: the next round tries again
            info = f"Roblox API error {e.code}"
        except Exception as e:
            info = f"error: {type(e).__name__}"
        n += 1
        if n == 1 or n % 60 == 0 or not info[0].isdigit():
            print(time.strftime("%H:%M:%S"), info, flush=True)
        if time.time() >= stop:
            return
        time.sleep(max(1.0, every - (time.time() - t0)))


if __name__ == "__main__":
    main()
