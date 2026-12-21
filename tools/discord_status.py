#!/usr/bin/env python3
"""Live player count of the Roblox place Naranxia in one Discord message.

Reads the public Roblox API (players online, servers, visits) and edits the same message of the status webhook,
so the status channel always shows one up-to-date card. Run by .github/workflows/discord-status.yml: each run loops,
updating every 10 seconds, for a little under 6 hours (GitHub's job limit); the hourly schedule queues the next run,
which takes over as soon as this one ends.

Environment:
  HOOK        the status channel's webhook URL (secret DISCORD_STATUS_WEBHOOK; never printed)
  MESSAGE_ID  id of the message to edit (repository variable STATUS_MESSAGE_ID); empty: a new message is posted
              and its id is printed, to be saved as that variable
"""
import json
import re
import os
import sys
import time
import urllib.error
import urllib.request

UNIVERSE = "10781031535"
PLACE = "98517967214956"
GAME_URL = f"https://www.roblox.com/games/{PLACE}"
IMAGE = "https://raw.githubusercontent.com/Naraige/naranxia/main/announce/img/status-throne.png"
GOLD = 0xD6A034
GREY = 0x4F545C
UA = {"User-Agent": "naranxia-discord-status/1.0", "Content-Type": "application/json"}


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


_servers = {"list": [], "at": -1e9}


def game_info():
    d = get(f"https://games.roblox.com/v1/games?universeIds={UNIVERSE}")["data"][0]
    if time.time() - _servers["at"] < 60:
        return d, _servers["list"]
    servers, cursor = [], ""
    for _ in range(10):  # up to 1000 servers
        page = get(f"https://games.roblox.com/v1/games/{PLACE}/servers/Public?limit=100&sortOrder=Desc"
                   + (f"&cursor={cursor}" if cursor else ""))
        servers += page.get("data", [])
        cursor = page.get("nextPageCursor")
        if not cursor:
            break
        time.sleep(1)
    _servers.update(list=servers, at=time.time())
    # likes and favourites change slowly: read with the servers, once a minute
    try:
        v = get(f"https://games.roblox.com/v1/games/votes?universeIds={UNIVERSE}")["data"][0]
        _servers["likes"], _servers["dislikes"] = int(v.get("upVotes") or 0), int(v.get("downVotes") or 0)
    except Exception:
        pass
    try:
        f = get(f"https://games.roblox.com/v1/games/{UNIVERSE}/favorites/count")
        _servers["favs"] = int(f.get("favoritesCount") or 0)
    except Exception:
        pass
    return d, servers


def bar(n, top, width=20):
    full = round(width * n / top) if top else 0
    return "[" + "#" * full + "-" * (width - full) + "]"


def embed(d, servers):
    playing = int(d.get("playing") or 0)
    cap = int(d.get("maxPlayers") or 200)
    up, down = _servers.get("likes", 0), _servers.get("dislikes", 0)
    likes = f"{up:,}" + (f" ({round(100 * up / (up + down))}%)" if up + down else "")
    lines = []
    for i, s in enumerate(sorted(servers, key=lambda s: -s.get("playing", 0))[:6], 1):
        n = s.get("playing", 0)
        lines.append(f"`Server {i}  {bar(n, s.get('maxPlayers') or cap)}  {n}/{s.get('maxPlayers') or cap}`")
    if len(servers) > 6:
        lines.append(f"... and {len(servers) - 6} more")
    fields = [
        {"name": "Players online", "value": f"**{playing}**", "inline": True},
        {"name": "Servers", "value": f"**{len(servers)}**", "inline": True},
        {"name": "Visits", "value": f"{int(d.get('visits') or 0):,}", "inline": True},
        {"name": "Likes", "value": likes, "inline": True},
        {"name": "Favorites", "value": f"{_servers.get('favs', 0):,}", "inline": True},
    ]
    if lines:
        fields.append({"name": "Castles open", "value": "\n".join(lines), "inline": False})
    fields.append({"name": "Play the game here:", "value": f"[Naranxia on Roblox]({GAME_URL})", "inline": False})
    return {
        "title": d.get("name") or "Naranxia",
        "url": GAME_URL,
        "description": "The castle is open." if playing else "The castle is quiet. Be the first in!",
        "color": GOLD if playing else GREY,
        "fields": fields,
        "image": {"url": IMAGE},
        "footer": {"text": "Updated every 10 seconds"},
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }


def send(hook, method, url, body):
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers=UA, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, {}


def update(hook, mid):
    """One update; returns the id of the message shown (a new one is posted if the old one is gone)."""
    d, servers = game_info()
    body = {"username": "Naranxia", "embeds": [embed(d, servers)],
            "components": [], "allowed_mentions": {"parse": []}}
    if mid:
        code, _ = send(hook, "PATCH", f"{hook}/messages/{mid}", body)
        if code == 200:
            return mid, f"{d.get('playing', 0)} players, {len(servers)} servers"
        if code != 404:  # rate limit or Discord hiccup: keep the message, try again next time
            return mid, f"edit failed ({code})"
        print("the status message is gone: posting a new one")
    code, msg = send(hook, "POST", f"{hook}?wait=true", body)
    if code != 200:
        return mid, f"post failed ({code})"
    print(f"NEW MESSAGE ID: {msg.get('id')}  (save it as the repository variable STATUS_MESSAGE_ID)")
    return msg.get("id"), "posted"


def main():
    hook = os.environ.get("HOOK", "").strip()
    if not hook:
        sys.exit("DISCORD_STATUS_WEBHOOK secret is not set")
    hook = hook.split("?")[0].rstrip("/")
    if hook and not re.match(r"^https://(ptb\.|canary\.)?discord(app)?\.com/api/(v\d+/)?webhooks/\d+/[\w-]+$", hook):
        sys.exit(f"DISCORD_STATUS_WEBHOOK is not a Discord webhook URL ({len(hook)} characters): "
                 "copy it again with the 'Copy Webhook URL' button")
    # the id of the status message: the variable if set, else the file the previous run kept (actions cache)
    keep = os.environ.get("ID_FILE", "")
    mid = os.environ.get("MESSAGE_ID", "").strip()
    if not mid and keep and os.path.exists(keep):
        mid = open(keep).read().strip()
    every = float(os.environ.get("EVERY", "10"))
    stop = time.time() + float(os.environ.get("RUN_FOR", "0"))  # 0: a single update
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
            info = f"error: {type(e).__name__} {str(e)[:80] if 'discord' not in str(e) else ''}"
        n += 1
        if n == 1 or n % 60 == 0 or not info[0].isdigit():
            print(time.strftime("%H:%M:%S"), info, flush=True)
        if time.time() >= stop:
            return
        time.sleep(max(1.0, every - (time.time() - t0)))


if __name__ == "__main__":
    main()
