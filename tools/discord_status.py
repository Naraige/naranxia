#!/usr/bin/env python3
"""Live player count of the Roblox place Naranxia in one Discord message.

Reads the public Roblox API (players online, servers, visits) and edits the same message of the status webhook,
so the status channel always shows one up-to-date card. Run by .github/workflows/discord-status.yml every 5 minutes.

Environment:
  HOOK        the status channel's webhook URL (secret DISCORD_STATUS_WEBHOOK; never printed)
  MESSAGE_ID  id of the message to edit (repository variable STATUS_MESSAGE_ID); empty: a new message is posted
              and its id is printed, to be saved as that variable
"""
import json
import os
import sys
import time
import urllib.error
import urllib.request

UNIVERSE = "10781031535"
PLACE = "98517967214956"
GAME_URL = f"https://www.roblox.com/games/{PLACE}"
GOLD = 0xD6A034
GREY = 0x4F545C
UA = {"User-Agent": "naranxia-discord-status/1.0", "Content-Type": "application/json"}


def get(url):
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=20) as r:
        return json.load(r)


def game_info():
    d = get(f"https://games.roblox.com/v1/games?universeIds={UNIVERSE}")["data"][0]
    servers, cursor = [], ""
    for _ in range(10):  # up to 1000 servers
        page = get(f"https://games.roblox.com/v1/games/{PLACE}/servers/Public?limit=100&sortOrder=Desc"
                   + (f"&cursor={cursor}" if cursor else ""))
        servers += page.get("data", [])
        cursor = page.get("nextPageCursor")
        if not cursor:
            break
        time.sleep(1)
    return d, servers


def bar(n, top, width=20):
    full = round(width * n / top) if top else 0
    return "[" + "#" * full + "-" * (width - full) + "]"


def embed(d, servers):
    playing = int(d.get("playing") or 0)
    cap = int(d.get("maxPlayers") or 200)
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
    ]
    if lines:
        fields.append({"name": "Castles open", "value": "\n".join(lines), "inline": False})
    return {
        "title": d.get("name") or "Naranxia",
        "url": GAME_URL,
        "description": "The castle is open." if playing else "The castle is quiet. Be the first in!",
        "color": GOLD if playing else GREY,
        "fields": fields,
        "footer": {"text": "Updated every 5 minutes"},
        "timestamp": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
    }


def send(hook, method, url, body):
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers=UA, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, {}


def main():
    hook = os.environ.get("HOOK", "").strip()
    if not hook:
        sys.exit("DISCORD_STATUS_WEBHOOK secret is not set")
    hook = hook.split("?")[0].rstrip("/")
    d, servers = game_info()
    body = {"username": "Naranxia", "embeds": [embed(d, servers)],
            "components": [], "allowed_mentions": {"parse": []}}
    mid = os.environ.get("MESSAGE_ID", "").strip()
    if mid:
        code, _ = send(hook, "PATCH", f"{hook}/messages/{mid}", body)
        if code == 200:
            print(f"updated: {d.get('playing', 0)} players, {len(servers)} servers")
            return
        print(f"edit failed ({code}): posting a new message")
    code, msg = send(hook, "POST", f"{hook}?wait=true", body)
    if code != 200:
        sys.exit(f"post failed ({code})")
    print(f"NEW MESSAGE ID: {msg.get('id')}  (save it as the repository variable STATUS_MESSAGE_ID)")


if __name__ == "__main__":
    main()
