import json, re, sys, math, os
from collections import Counter
import lupa

HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, "NaranxiaClasses.lua")).read()

# 1. block balance on the token stream (comments and strings removed)
s = re.sub(r"--\[\[.*?\]\]", "", src, flags=re.S)
s = re.sub(r"--[^\n]*", "", s)
s = re.sub(r'"(?:\\.|[^"\\])*"', '""', s)
tok = Counter(re.findall(r"\b(function|do|then|repeat|end|until|elseif|if|for|while)\b", s))
opens = tok["function"] + tok["do"] + tok["if"] + tok["repeat"]
closes = tok["end"] + tok["until"]
assert tok["if"] + tok["elseif"] == tok["then"], tok
assert tok["for"] + tok["while"] == tok["do"], tok
assert opens == closes, (opens, closes)
for a, b in ("()", "{}", "[]"):
    assert s.count(a) == s.count(b), (a, s.count(a), s.count(b))
# Luau-only or Lua-only syntax that must not appear
for bad in ("+=", "-=", "continue", "goto", "//", "<<", ">>", "~=="):
    assert bad not in s, bad
print("blocks ok:", dict(tok), "| lines", src.count("\n"), "| bytes", len(src))

lua = lupa.LuaRuntime(unpack_returned_tuples=True)
M = lua.execute(src)
G = lua.globals()
assert len(list(G.keys())) == len(list(lua.eval("(function() local t={} for k in pairs(_G) do t[k]=true end return t end)()").keys()))

def T(t):
    if lupa.lua_type(t) != "table":
        return t
    keys = list(t.keys())
    if keys and all(isinstance(k, int) for k in keys) and sorted(keys) == list(range(1, len(keys) + 1)):
        return [T(t[i]) for i in range(1, len(keys) + 1)]
    return {k: T(v) for k, v in t.items()}

STATS = T(M.STATS); ABIL = T(M.ABILITIES); ORDER = T(M.ORDER)
RING_SIZE = T(M.RING_SIZE); GATE = T(M.RING_GATE)
errs = []
rows = []
for cid in ORDER:
    c = T(M.CLASSES[cid])
    nodes = c["nodes"]
    order = c["order"]
    assert len(order) == len(nodes) == len(set(order))
    grants = {}
    perspec = Counter()
    for nid in order:
        n = nodes[nid]
        e = n["effect"]
        for f in ("id", "spec", "ring", "slot", "name", "text", "cost", "needs", "effect"):
            if f not in n: errs.append(f"{nid} lacks {f}")
        if n["cost"] != 1: errs.append(f"{nid} cost")
        if "{" in n["text"] or "%%" in n["text"] or not n["text"].strip(): errs.append(f"{nid} text: {n['text']}")
        k = e["key"]
        if k not in STATS and k not in ABIL: errs.append(f"{nid} unknown key {k}")
        if k in STATS and (set(e) - {"key", "value"}): errs.append(f"{nid} stat with extra fields")
        if k in ABIL:
            if e.get("up"):
                if k not in grants: errs.append(f"{nid} upgrade of {k} before its grant")
                elif n["needs"] != [grants[k]]: errs.append(f"{nid} upgrade does not need its grant")
            else:
                if k in grants: errs.append(f"{nid} second grant of {k} (first {grants[k]})")
                grants[k] = nid
                if k == "squad" and not e.get("unit"): errs.append(f"{nid} squad without unit")
        for need in n["needs"]:
            if need not in nodes: errs.append(f"{nid} needs unknown {need}")
            elif nodes[need]["ring"] > n["ring"]: errs.append(f"{nid} needs {need} of an outer ring")
            elif nodes[need]["spec"] not in ("core", n["spec"]): errs.append(f"{nid} needs {need} of another sector")
        if n["ring"] > 0: perspec[(n["spec"], n["ring"])] += 1
    for sid in c["specOrder"]:
        for r in range(1, 5):
            if perspec[(sid, r)] != RING_SIZE[r - 1]: errs.append(f"{cid}.{sid} ring {r} has {perspec[(sid, r)]}")
        w = c["specs"][sid]["weapon"]
        if not (w.get("model") or w.get("look")): errs.append(f"{cid}.{sid} weapon without model or look")
        if w["type"] not in T(M.DAMAGE_TYPES): errs.append(f"{cid}.{sid} weapon type")
        if w["mastery"]["key"] not in STATS: errs.append(f"{cid}.{sid} mastery key")
    # reachability: closure through needs from the centre, then through the module's own canTake (gates, mastery)
    core = c["core"]
    reach = {core}
    grew = True
    while grew:
        grew = False
        for nid in order:
            if nid not in reach and all(x in reach for x in nodes[nid]["needs"]):
                reach.add(nid); grew = True
    if len(reach) != len(nodes): errs.append(f"{cid}: unreachable {sorted(set(nodes) - reach)}")
    # cheapest way to each node with the real canTake: needs closure plus filler nodes for the ring gate
    worst = 0
    for nid in order:
        taken = lua.table(); pts = 30; have = []
        def take(x):
            global pts
            if x in have: return
            for y in nodes[x]["needs"]: take(y)
            n = nodes[x]
            if n["ring"] >= 2:
                # fill the gate with the lowest-ring nodes of the sector
                sp = [nodes[i] for i in order if nodes[i]["spec"] == n["spec"] and nodes[i]["ring"] < n["ring"]]
                for f in sp:
                    cnt = sum(1 for h in have if nodes[h]["spec"] == n["spec"] and nodes[h]["ring"] < n["ring"])
                    if cnt >= GATE[n["ring"] - 1]: break
                    if f["id"] not in have: take(f["id"])
            ok, why = M.canTake(cid, taken, x, pts)
            if not ok:
                errs.append(f"{cid}: cannot take {x} on the way to {nid}: {why}")
                return
            taken[x] = True; have.append(x); pts -= 1
        take(nid)
        worst = max(worst, len(have))
        ok, why, bad = (list(M.validBuild(cid, 30, taken)) + [None])[:3]
        if not ok: errs.append(f"{cid}: validBuild refuses the path to {nid}: {why} {bad}")
    # layout: every node placed, no two nodes closer than 0.075
    lay = T(M.wheelLayout(cid))
    assert set(lay) == set(nodes)
    ids = list(lay)
    dmin = min(math.hypot(lay[a]["x"] - lay[b]["x"], lay[a]["y"] - lay[b]["y"]) for i, a in enumerate(ids) for b in ids[i + 1:])
    if dmin < 0.075: errs.append(f"{cid}: layout nodes {dmin:.3f} apart")
    rows.append((cid, len(nodes), worst, round(dmin, 3), len(grants)))

print("class nodes deepest-node-cost min-node-distance abilities")
for r in rows: print(" ", *r)
print("total nodes", sum(r[1] for r in rows))

# rules of canTake
t = lua.table()
assert list(M.canTake("knight", t, "knight.guardian.11", 5)) == [False, "needs"]
assert list(M.canTake("knight", t, "knight.core", 0)) == [False, "points"]
assert list(M.canTake("knight", t, "knight.core", 1)) == [True, "ok"]
t["knight.core"] = True
assert list(M.canTake("knight", t, "knight.core", 1)) == [False, "taken"]
assert list(M.canTake("knight", t, "nope", 1)) == [False, "unknown"]
def full(cid, sid, extra=()):
    c = T(M.CLASSES[cid]); t = lua.table(); t[c["core"]] = True
    for nid in c["specs"][sid]["nodes"]: t[nid] = True
    for x in extra: t[x] = True
    return t
# a second mastery is refused, 31 points are refused, 30 pass
c = T(M.CLASSES["knight"])
t = full("knight", "guardian", [n for n in c["specs"]["paladin"]["nodes"] if c["nodes"][n]["ring"] < 4])
assert list(M.canTake("knight", t, "knight.paladin.42", 3)) == [False, "mastery"]
assert M.pointsSpent("knight", t)[0] == 28, M.pointsSpent("knight", t)[0]
assert M.validBuild("knight", 30, t)[0] and not M.validBuild("knight", 27, t)[0]
t["knight.paladin.42"] = True
assert list(M.validBuild("knight", 30, t))[:2] == [False, "mastery"]
t = lua.table(); t["knight.core"] = True; t["knight.guardian.11"] = True; t["knight.guardian.21"] = True
assert list(M.canTake("knight", t, "knight.guardian.31", 9)) == [False, "ring"]
# unlocks
assert M.unlocked("knight", 0, False, False)[0]
assert not M.unlocked("mage", 19, False, False)[0] and M.unlocked("mage", 20, False, False)[0]
assert not M.unlocked("priest", 24, True, False)[0] and M.unlocked("priest", 25, False, False)[0]
assert not M.unlocked("king", 300, True, False)[0] and M.unlocked("king", 0, False, True)[0]
assert not M.unlocked("dragon", 300, lua.table(dragon=True), False)[0]
M.GAMEPASS.king = 123
assert M.unlocked("king", 0, True, False)[0] and not M.unlocked("king", 0, False, False)[0]
assert M.unlocked("king", 0, lua.table(king=True), False)[0] and not M.unlocked("king", 0, lua.table(dragon=True), False)[0]
M.GAMEPASS.king = 0
# levels
assert M.xpFor(1) == 0 and M.xpFor(2) == 25 and M.xpFor(3) == 70 and M.levelFor(0) == 1 and M.levelFor(M.xpFor(30)) == 30
assert all(M.levelFor(M.xpFor(l)) == l and M.levelFor(M.xpFor(l) - 1) == l - 1 for l in range(2, 31))
assert M.tierFor(9)[0] == 1 and M.tierFor(10)[0] == 2 and M.tierFor(20)[0] == 3 and M.tierFor(30)[1].name == "Champion"
assert M.accountLevel(lua.table(knight=30, archer=5, mage=99)) == 65
print("xp to 10/20/30:", M.xpFor(10), M.xpFor(20), M.xpFor(30))

# balance: a level-30 hero against the trained soldier of the game (knight 130 life, 16 damage a 0.8 s)
def ehp(st):
    return st["hp"] / (1 - st["armor"] / 100) / (1 - 0.5 * st["block"] / 100)
ref = 130 * (16 / 0.8)
print("\nclass.spec            L1 hp/dps   L30 bare hp/dps   L30 spec hp/dps arm  x own-L1   x knight(product, sqrt)")
for cid in ORDER:
    c = T(M.CLASSES[cid])
    l1 = T(M.statsFor(cid, 1, lua.table()))
    bare = T(M.statsFor(cid, 30, lua.table()))
    for sid in c["specOrder"]:
        st = T(M.statsFor(cid, 30, full(cid, sid)))
        assert st["spec"] == sid and st["weapon"]["name"] == c["specs"][sid]["weapon"]["name"]
        p = ehp(st) * st["dps"]
        own = p / (ehp(l1) * l1["dps"])
        print(f"{cid+'.'+sid:22s}{l1['hp']:4.0f}/{l1['dps']:4.1f}   {bare['hp']:5.0f}/{bare['dps']:5.1f}     {st['hp']:5.0f}/{st['dps']:5.1f} {st['armor']:3.0f}   {own:5.1f}     {p/ref:5.1f} {math.sqrt(p/ref):4.1f}"
              + (f"  squad {st['squad']['size']}x{st['squad']['unit']}+{st['squad']['power']:.0f}%" if st.get("squad") else "")
              + (f"  aura {st['aura']['damage']:.0f}%/{st['aura']['radius']:.1f}t" if st.get("aura") else ""))

# a whole 30-point build: the full sector, then the 14 best stat nodes elsewhere by life x damage (greedy, real canTake)
print("\n30 points, greedy on raw numbers: x own level-1 unit (product, sqrt)")
for cid in ORDER:
    c = T(M.CLASSES[cid]); l1 = T(M.statsFor(cid, 1, lua.table())); out = []
    for sid in c["specOrder"]:
        t = full(cid, sid); pts = 30 - 16
        val = lambda: (lambda st: ehp(st) * st["dps"])(T(M.statsFor(cid, 30, t)))
        while pts > 0:
            best = None; cur = val()
            for nid in c["order"]:
                if M.canTake(cid, t, nid, pts)[0]:
                    t[nid] = True; g = val() / cur; t[nid] = None
                    if best is None or g > best[0]: best = (g, nid)
            if not best: break
            t[best[1]] = True; pts -= 1
        assert M.validBuild(cid, 30, t)[0] and M.pointsSpent(cid, t)[0] == 30
        r = val() / (ehp(l1) * l1["dps"]); out.append(f"{sid} {r:.1f}/{math.sqrt(r):.1f}")
    print(f"  {cid:10s}", "  ".join(out))

if errs:
    print("\nERRORS"); print("\n".join(errs)); sys.exit(1)
print("\nALL CHECKS PASS")
if len(sys.argv) > 1:
    os.makedirs(os.path.dirname(sys.argv[1]), exist_ok=True)
    json.dump({"script": "NaranxiaClasses", "kind": "ModuleScript", "parent": "ReplicatedStorage", "source": src}, open(sys.argv[1], "w"), indent=1)
    back = json.load(open(sys.argv[1]))
    assert back["source"] == src
    print("wrote", sys.argv[1])
