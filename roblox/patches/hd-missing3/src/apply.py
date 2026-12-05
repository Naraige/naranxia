import json, glob, os, shutil
SRC = "/tmp/claude-0/rpwt/roblox/place_next"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
shutil.rmtree(OUT, ignore_errors=True); os.makedirs(OUT)
files = {}
def path(s):
    for f in glob.glob(SRC + "/" + s + ".*.lua"): return f
for p in sorted(glob.glob("/tmp/claude-0/rpwt/roblox/patches/hd-missing3/0*.json")):
    d = json.load(open(p)); s = d["script"]
    if s not in files: files[s] = open(path(s)).read()
    for i, e in enumerate(d["edits"]):
        c = files[s].count(e["old"])
        if c != 1: print("FAIL", os.path.basename(p), i, c); continue
        files[s] = files[s].replace(e["old"], e["new"])
    print("ok", os.path.basename(p))
for s, t in files.items(): open(os.path.join(OUT, s + ".lua"), "w").write(t)
