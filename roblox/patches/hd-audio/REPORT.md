# hd-audio: sound effects

99 takes of 71 game effects recorded offline from audio/sound.js through the game's mix (roblox/data/sfx/*.ogg, index.json; tools sfx_rec.mjs, sfx_rec.py, sfx_lua.py).
Lead: upload each ogg, set Naranxia attribute Sfx_<file name> (or Sfx_<name> for all takes). Missing attribute = old library id or silence.
Patches: 001 NaranxiaSound (game snd(): gaps, caps, voice limits, crowd softening, pitch spread, take rotation, pooled emitters, listener at the camera's focus, game roll-off; triggers from Fx "sfx", arrows, messages, events, builds, alarms, strikes by unit type, groans, dragon, clicks; _G.NxSnd), 002 NaranxiaServer (sfx(name,pos) helper at deaths, falls, work strokes, depot coin, training, building quarters, terraform, dragon, boss, king skills, catapult, oil, net; AtkS attribute), 003 NaranxiaClient (select, order, sword on attack order).
Left: ambience (wind, birds, crickets, owls, wolves), window sounds, cues for features the server lacks, event sounds keyed to banners not sent yet. Not compiled: watch the Output on the first play.
