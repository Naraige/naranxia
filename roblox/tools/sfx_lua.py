# Writes roblox/patches/hd-audio/001-NaranxiaSound.json: the effects part of NaranxiaSound rebuilt on the game's own recorded sounds
# (roblox/data/sfx/index.json from sfx_rec.py): META and per-take levels are generated here, never retyped.
import json, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
idx = json.load(open(os.path.join(R, "data/sfx/index.json")))
snap = open(os.path.join(R, "place/NaranxiaSound.client.lua")).read()
# music themes play at Volume ~0.4 times their raw recording: effects use the same scale, so the game's mix (horn vs music) is kept
REF = 0.4
OLDMAP = {"hit": "sword zhit bark die stone clank boom crumble dragonhurt dragonball spit peck net gate gate2",
          "horn": "horn fanfare victory alarm bloodmoon wolves eclipse night veil caravan convoy envoy meteor merc notice ruin kingcry dragonroar",
          "groan": "groan growl chant crow", "arrow": "arrow bolt trebl whoosh frost falcon dragonwing kingcharge",
          "build": "build chop mine dirt stair rampart spawn path heal dragonlevel dragonbuy", "fire": "dragonbreath sizzle fuse",
          "click": "click hover tab open close tick ok back select order err coin"}
old = {n: k for k, v in OLDMAP.items() for n in v.split()}
meta, gain, takes, oldl = [], [], [], []
for n, e in idx.items():
    meta.append("%s = { %d, %g, %g, %g }" % (n, e["family"], e["gap"], e["len"], e["pitch"]))
    gain.append("%s = { %s }" % (n, ", ".join("%.5f" % (REF * 10 ** (t["peakDb"] / 20) / 0.891) for t in e["takes"])))
    takes.append("%s = { %s }" % (n, ", ".join('"%s"' % t["file"][:-4] for t in e["takes"])))
    if n in old: oldl.append("%s = ID.%s" % (n, old[n]))
def wrap(items, ind="\t"):
    out, line = [], ind
    for it in items:
        if len(line) + len(it) > 150: out.append(line.rstrip()); line = ind
        line += it + ", "
    out.append(line.rstrip())
    return "\n".join(out)
LUA = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "sfx_body.lua")).read()
LUA = LUA.replace("--@META", wrap(meta)).replace("--@GAIN", wrap(gain)).replace("--@TAKES", wrap(takes)).replace("--@OLD", wrap(oldl))
cut = snap.index("-- cues from the server")
edits = [{"old": snap[cut:], "new": LUA}]
for e in edits: assert snap.count(e["old"]) == 1, e["old"][:40]
json.dump({"script": "NaranxiaSound", "why": "Effects: the game's own synthesized sounds (recorded offline from audio/sound.js) instead of Roblox library sounds, played at the same moments with the game's throttles, voice caps, pitch variation and distance curve. Ids come from NX attributes Sfx_<take> (see roblox/data/sfx/index.json), library ids as fallback.",
           "test": "Play a wave: horn at WAVE n, sword/zhit/arrow blows, die groans, victory at WAVE n BEATEN; click a button (click), a refused build (err); with no Sfx_ attributes set the old library sounds still play.",
           "edits": edits}, open(os.path.join(R, "patches/hd-audio/001-NaranxiaSound.json"), "w"), indent=1)
print("ok", len(idx))
