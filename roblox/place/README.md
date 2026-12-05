# Snapshot of the Roblox place's scripts (read-only copy)

Taken from Roblox Studio (place "Naranxia") on 2026-12-05. The place is the truth; this copy is what agents read.
Client scripts live in StarterPlayer.StarterPlayerScripts, server scripts in ServerScriptService, NaranxiaIcons in ReplicatedStorage,
MapGenerator is the ModuleScript ServerScriptService.MapGenerator.

Agents never edit the place. They write patches to roblox/patches/<agent>/NNN-<script>.json:
{"script": "NaranxiaClient", "why": "...", "test": "how to see it in Studio", "edits": [{"old": "exact text from the snapshot", "new": "replacement"}]}
or {"script": "NewScriptName", "kind": "LocalScript|Script|ModuleScript", "parent": "StarterPlayer.StarterPlayerScripts", "source": "..."} for a new script.
Every "old" must occur exactly once in the snapshot file. The lead applies, play-tests and commits.
