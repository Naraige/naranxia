#!/usr/bin/env python3
"""Builds the hd-menu-ux2 patches against roblox/place_next. Each "old" must occur exactly once in the snapshot;
the edits of a patch are then applied in order and the result is written to ../out/ for a look (and a block-balance check)."""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
PLACE = os.path.join(HERE, "..", "..", "..", "place_next")
OUT = os.path.join(HERE, "..")
CHK = os.path.join(HERE, "..", "out")
os.makedirs(CHK, exist_ok=True)


def snapf(name):
    for ext in (".client.lua", ".server.lua", ".module.lua"):
        p = os.path.join(PLACE, name + ext)
        if os.path.exists(p):
            return p
    raise SystemExit("no snapshot for " + name)


def src(n):
    return open(os.path.join(HERE, n)).read()


def edit_patch(num, script, why, test, edits):
    p = snapf(script)
    s = open(p).read()
    for o, n in edits:
        c = s.count(o)
        if c != 1:
            raise SystemExit(f"{num} {script}: old occurs {c} times: {o[:90]!r}")
    for o, n in edits:
        s = s.replace(o, n, 1)
    open(os.path.join(CHK, os.path.basename(p)), "w").write(s)
    d = {"script": script, "why": why, "test": test, "edits": [{"old": o, "new": n} for o, n in edits]}
    json.dump(d, open(os.path.join(OUT, f"{num}-{script}.json"), "w"), indent=1, ensure_ascii=False)
    print("ok", num, script, len(edits))


def new_patch(num, script, kind, parent, why, test, source):
    ext = {"LocalScript": "client", "Script": "server", "ModuleScript": "module"}[kind]
    open(os.path.join(CHK, f"{script}.{ext}.lua"), "w").write(source)
    d = {"script": script, "kind": kind, "parent": parent, "why": why, "test": test, "source": source}
    json.dump(d, open(os.path.join(OUT, f"{num}-{script}.json"), "w"), indent=1, ensure_ascii=False)
    print("ok", num, script, "NEW")


exec(open(os.path.join(HERE, "defs.py")).read())
