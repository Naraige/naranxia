-- RPJobs: the jobs of the castle, kept to the two the game needs (the King's choice): the Blacksmith makes weapons at the Forge, the
-- Armourer armour and shields at the Armoury; one mini-game each (gesture), played at the stations of the room.
local J = {}
J.list = {
	{ id = "blacksmith", key = "forge", gesture = "timing", name = "Blacksmith", room = "Forge", game = "Strike the red-hot metal at the right moment", makes = "Weapons" },
	{ id = "armourer", key = "armoury", gesture = "order", name = "Armourer", room = "Armoury", game = "Fit the plates together in order", makes = "Armour, helmets, shields" },
}
J.byId = {}
for _, j in ipairs(J.list) do J.byId[j.id] = j end
-- the five tiers of a job (doc: Progression d'un métier): crowns and XP for each task done, XP needed for each level of the tier
J.TIERS = {
	{ name = "Apprentice", gold = { 4, 8 }, xp = 10, need = 360 },
	{ name = "Journeyman", gold = { 9, 14 }, xp = 12, need = 1080 },
	{ name = "Artisan", gold = { 15, 22 }, xp = 14, need = 1800 },
	{ name = "Master", gold = { 23, 32 }, xp = 16, need = 2520 },
	{ name = "Grand Master", gold = { 33, 45 }, xp = 18, need = 3240 },
}
J.MAX = 50
-- the four work stations of a job room, as fractions of its width and depth (the server puts the prompts there, RPScenes the anvils
-- and workbenches)
J.STATIONS = { { 0.3, 0.45 }, { 0.7, 0.45 }, { 0.3, 0.68 }, { 0.7, 0.68 } }
function J.an(word) return (word:find("^[AEIOU]") and "an " or "a ") .. word end -- "an Armourer", "a Dyer"
function J.tier(level) return math.clamp(math.ceil(level / 10), 1, #J.TIERS) end
-- the shortest time a task can take, per gesture, in seconds: a faster finish is refused (doc: Modération)
J.MIN_TIME = { timing = 1.5, order = 2 }
-- after a paid task the piece is finished at the bench before the next one starts, in seconds: about one paid task a minute,
-- so an active player earns about 400 crowns an hour as an Apprentice (doc: Économie)
J.REST = 40
return J
