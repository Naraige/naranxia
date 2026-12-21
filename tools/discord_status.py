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
 "/": ["    #", "    #", "   # ", "  #  ", " #   ", "#    ", "#    "],
 "%": ["##  #", "## # ", "   # ", "  #  ", " #   ", "# ## ", "#  ##"],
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


def grid(W, H, fill=(0, 0, 0, 0)):
    return [[fill] * W for _ in range(H)]


def rect(px, x, y, w, h, col):
    H, W = len(px), len(px[0])
    for yy in range(max(0, y), min(H, y + h)):
        row = px[yy]
        for xx in range(max(0, x), min(W, x + w)):
            row[xx] = (*col, 255)


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


WHITE = ((255, 255, 255), (214, 208, 196))
PANEL, PANEL_IN, FRAME, FRAME_D = (24, 20, 16), (34, 28, 22), (214, 160, 52), (120, 84, 26)
SEP_COL = (150, 108, 34)


def draw_banner(px, cx, y, reign, bs=2):
    """The faction banner, drawn like the game's (a 20 x 40 cloth, notched hem) under its crossbar."""
    a, b = rgb(reign.get("c1", "2a4aa8")), rgb(reign.get("c2", "e2b43c"))
    rod, rod_edge = (92, 62, 36), (58, 38, 22)
    test = PATTERNS.get(reign.get("pat"), PATTERNS["pale"])
    bx = cx - 12 * bs
    for yy in range(43):
        for xx in range(24):
            c = None
            if yy < 2:
                c = rod_edge if yy == 1 or xx in (0, 23) else rod
            elif yy >= 3 and 2 <= xx < 22:
                u, v = xx - 2, yy - 3
                if not (v == 39 and min(u, 19 - u) % 4 == 0):
                    k = 0.94 + 0.06 * (((u * 7 + v * 13) % 5) / 4)  # a little fixed cloth grain
                    c = tuple(min(255, int(t * k)) for t in (b if test(u, v) else a))
            if c:
                rect(px, bx + xx * bs, y + yy * bs, bs, bs, c)
    return 43 * bs


def separator(px, y, W):
    rect(px, 10, y, W - 20, 1, SEP_COL)
    for x in (10, W - 11):
        rect(px, x - 1, y - 1, 3, 3, FRAME)


def short(n):
    """1234 -> 1234, 12500 -> 12.5K, 1250000 -> 1.25M: numbers that fit a cell."""
    n = int(n)
    for div, unit in ((1_000_000, "M"), (1_000, "K")):
        if n >= 10 * div if unit == "K" else n >= div:
            v = f"{n / div:.2f}" if n < 10 * div else f"{n / div:.1f}" if n < 100 * div else f"{n // div}"
            return v.rstrip("0").rstrip(".") + unit
    return str(n)


def status_png(d, servers, reign, label, scale=4):
    """The whole card as one 16:9 picture (the shape of the throne room picture under it, so both embeds are as wide),
    in the game's gold pixel letters: the title, the numbers in a row, the throne on the left, the servers on the right."""
    W, H = 320, 180
    playing = int(d.get("playing") or 0)
    cap = int(d.get("maxPlayers") or 200)
    up, down = _slow["likes"], _slow["dislikes"]
    px = grid(W, H, (*PANEL, 255))
    rect(px, 3, 3, W - 6, H - 6, PANEL_IN)
    for (x, y, w, h) in ((0, 0, W, 2), (0, H - 2, W, 2), (0, 0, 2, H), (W - 2, 0, 2, H)):
        rect(px, x, y, w, h, FRAME)
    for (x, y) in ((0, 0), (W - 6, 0), (0, H - 6), (W - 6, H - 6)):
        rect(px, x, y, 6, 6, FRAME)
        rect(px, x + 2, y + 2, 2, 2, FRAME_D)

    draw_text(px, "NARANXIA", W // 2, 7, 3)
    separator(px, 34, W)

    # the numbers, five in a row: a small white label over a gold value
    rating = f" {round(100 * up / (up + down))}%" if up + down else ""
    cells = [("PLAYERS", short(playing)), ("SERVERS", short(len(servers))), ("VISITS", short(d.get("visits") or 0)),
             ("LIKES" + rating, short(up)), ("FAVORITES", short(_slow["favs"]))]
    for i, (lab, val) in enumerate(cells):
        cx = W * (2 * i + 1) // 10
        draw_text(px, lab, cx, 40, 1, *WHITE)
        draw_text(px, val, cx, 50, 2 if text_width(val, 2) <= W // 5 - 6 else 1)
    separator(px, 68, W)

    # the throne, on the left half
    half = W // 2
    rect(px, half, 74, 1, H - 80, SEP_COL)
    # the banner on the left of the half, its words beside it
    r = reign or DEFAULT_REIGN
    draw_banner(px, 40, 80, r, bs=2)  # 48 x 86: x 16..64, y 80..166
    tx, tw = 64 + (half - 64) // 2, half - 64 - 8
    lines = [(plain(label), WHITE)]
    words, cur, name_lines = (plain(r["name"]) or "NO FACTION").split(), "", []
    for w_ in words:  # the name on up to three lines of the column
        nxt = (cur + " " + w_).strip()
        if text_width(nxt, 1) <= tw:
            cur = nxt
        else:
            if cur:
                name_lines.append(cur)
            cur = w_
    name_lines.append(cur)
    name_lines = [ln if text_width(ln, 1) <= tw else ln[: tw // 6] for ln in name_lines[:3]]
    tag = plain(f"[{r.get('tag', '')}]") if r.get("tag") else ""
    count = r.get("members")
    block = 9 + 6 + len(name_lines) * 10 + (10 if tag else 0) + (14 if count else 0)
    y = 80 + (86 - block) // 2
    draw_text(px, plain(label), tx, y, 1, *WHITE)
    y += 9 + 6
    for ln in name_lines:
        draw_text(px, ln, tx, y, 1)
        y += 10
    if tag:
        draw_text(px, tag, tx, y, 1)
        y += 10
    if count:
        draw_text(px, f"{count} MEMBER" + ("S" if count != 1 else ""), tx, y + 4, 1, *WHITE)

    # the servers, on the right half: number, gauge, count
    draw_text(px, "SERVER LIST", half + half // 2, 74, 1, *WHITE)
    shown = servers[:SHOWN_SERVERS]
    y = 86
    if not shown:
        draw_text(px, "NO SERVER OPEN", half + half // 2, 120, 1)
    for i, s in enumerate(shown, 1):
        n, top = int(s.get("playing", 0)), int(s.get("maxPlayers") or cap)
        lab = f"#{i}" if i < 10 else str(i)
        draw_text(px, f"SERVER {i}", half + 8 + text_width(f"SERVER {i}", 1) // 2, y + 1, 1)
        gx, gw = half + 60, half - 60 - 56
        rect(px, gx, y, gw, 9, (12, 10, 8))
        rect(px, gx + 1, y + 1, max(0, round((gw - 2) * min(1, n / top if top else 0))), 7, FRAME)
        t = f"{n}/{top}"
        draw_text(px, t, W - 10 - text_width(t, 1) // 2, y + 1, 1, *WHITE)
        y += 10
    if len(servers) > len(shown):
        draw_text(px, f"AND {len(servers) - len(shown)} MORE", half + half // 2, y + 1, 1, *WHITE)
    return png_bytes(px, scale)


def png_bytes(px, scale):
    W, H = len(px[0]), len(px)
    rows = []
    for y in range(H):
        line = b"\x00" + b"".join(bytes(p) * scale for p in px[y])
        rows.append(line * scale)
    raw = b"".join(rows)

    def chunk(t, data):
        return struct.pack(">I", len(data)) + t + data + struct.pack(">I", zlib.crc32(t + data) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W * scale, H * scale, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


# ===== the card =====
def join_link(job_id):
    return f"https://www.roblox.com/games/start?placeId={PLACE}&gameInstanceId={job_id}"


_buttons = {"ok": True}  # link buttons under the message; off for good if Discord refuses them on this webhook


def card(d):
    """Two embeds and buttons: the drawn card (everything in the game's lettering), then the throne room picture with
    the way in; the links are buttons (Play, one per server), or text fields if Discord refuses buttons."""
    playing = int(d.get("playing") or 0)
    servers = sorted(_slow["servers"], key=lambda s: -s.get("playing", 0))
    reign = _slow["reign"] or _slow["last"] or DEFAULT_REIGN
    label = "Last on the throne" if not _slow["reign"] and _slow["last"] else "On the throne"
    png = status_png(d, servers, reign, label)
    shown = servers[:SHOWN_SERVERS]
    cap = int(d.get("maxPlayers") or 200)
    colour = GOLD if playing else GREY

    open_ = [s for s in shown if int(s.get("playing", 0)) < int(s.get("maxPlayers") or cap)]
    if not servers:
        lead = "No castle is open yet: press **Play** and open the first one."
    elif open_:
        lead = f"**{len(open_)}** of **{len(servers)}** castles have room. Pick one, or press **Play**."
    else:
        lead = "Every castle is full: press **Play** and Roblox opens a new one."
    bottom = {
        "title": "Play : Naranxia",
        "url": GAME_URL,
        "description": lead,
        "color": colour,
        "image": {"url": IMAGE},
        "footer": {"text": "Updated every 10 seconds"},
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }
    components = []
    if _buttons["ok"]:
        components.append({"type": 1, "components": [{"type": 2, "style": 5, "label": "Play Naranxia", "url": GAME_URL}]})
        row = []
        for i, s in enumerate(shown, 1):
            n, top = int(s.get("playing", 0)), int(s.get("maxPlayers") or cap)
            row.append({"type": 2, "style": 5, "label": f"Server {i}  {n}/{top}", "url": join_link(s.get("id", "")),
                        "disabled": False})
            if len(row) == 4:
                components.append({"type": 1, "components": row})
                row = []
        if row:
            components.append({"type": 1, "components": row})
    else:  # the same links as text, three to a row
        fields = []
        for i, s in enumerate(shown, 1):
            n, top = int(s.get("playing", 0)), int(s.get("maxPlayers") or cap)
            fields.append({"name": f"Server {i}  ·  {n}/{top}", "value": f"[Join this server]({join_link(s.get('id', ''))})",
                           "inline": True})
        while fields and len(fields) % 3:
            fields.append({"name": "\u200b", "value": "\u200b", "inline": True})
        bottom["fields"] = fields
    top = {"color": colour, "url": GAME_URL, "image": {"url": "attachment://status.png"}}
    return [top, bottom], png, components


# ===== Discord =====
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
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, {}


def update(hook, mid):
    """One update; returns the id of the message shown (a new one is posted only if the old one is gone)."""
    d = read_all()
    embeds, png, components = card(d)
    body = {"username": "Naranxia", "embeds": embeds, "components": components, "allowed_mentions": {"parse": []}}
    if mid:
        code, _ = send("PATCH", f"{hook}/messages/{mid}?with_components=true", body, png)
        if code == 400 and components:  # this webhook may not carry buttons: the links go in the card instead
            print("Discord refused the buttons: links shown as text")
            _buttons["ok"] = False
            embeds, png, components = card(d)
            body = {**body, "embeds": embeds, "components": []}
            code, _ = send("PATCH", f"{hook}/messages/{mid}?with_components=true", body, png)
        if code == 200:
            return mid, f"{d.get('playing', 0)} players, {len(_slow['servers'])} servers"
        if code != 404:  # rate limit or Discord hiccup: keep the message, try again next time
            return mid, f"edit failed ({code})"
        print("the status message is gone: posting a new one")
    code, msg = send("POST", f"{hook}?wait=true&with_components=true", body, png)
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
