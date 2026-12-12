-- RPJobs: the 13 jobs of the castle (doc: Métiers et mini-jeux), one room and one mini-game each (gesture), played at the stations of the room.
local J = {}
J.list = {
	{ id = "blacksmith", key = "forge", gesture = "timing", name = "Blacksmith", room = "Forge", game = "Strike the red-hot metal at the right moment", makes = "Weapons" },
	{ id = "armourer", key = "armoury", gesture = "order", name = "Armourer", room = "Armoury", game = "Fit the plates together in order", makes = "Armour, helmets, shields" },
	{ id = "tailor", key = "tailorshop", gesture = "trace", name = "Tailor", room = "Tailor's Workshop", game = "Follow the pattern with the needle", makes = "Outfits, capes, tabards" },
	{ id = "dyer", key = "tailorshop", gesture = "colour", name = "Dyer", room = "Tailor's Workshop", game = "Mix the vats to match the colour", makes = "Dyes" },
	{ id = "carpenter", key = "carpentry", gesture = "trace", name = "Carpenter", room = "Carpentry", game = "Saw along the line", makes = "Wooden furniture and decor" },
	{ id = "stonemason", key = "crypt", gesture = "puzzle", name = "Stonemason", room = "Crypts", game = "Cut the blocks to the right shape", makes = "Statues, fireplaces, stone decor" },
	{ id = "cook", key = "kitchen", gesture = "memory", name = "Cook", room = "Kitchens", game = "Add the ingredients in the recipe's order", makes = "Meals (faster job work)" },
	{ id = "baker", key = "bakery", gesture = "timing", name = "Baker", room = "Bakery", game = "Take the bread out of the oven in time", makes = "Bread and pies" },
	{ id = "brewer", key = "cellar", gesture = "gauge", name = "Brewer", room = "Cellar", game = "Fill the barrels without spilling", makes = "Drinks, decorative barrels" },
	{ id = "alchemist", key = "alchemy", gesture = "memory", name = "Alchemist", room = "Alchemy Lab", game = "Pour the flasks in the right order", makes = "Decorative potions, inks" },
	{ id = "jeweller", key = "jeweler", gesture = "puzzle", name = "Jeweller", room = "Jeweller's Workshop", game = "Set the gems on the pattern", makes = "Jewellery, decorative crowns" },
	{ id = "scribe", key = "scriptorium", gesture = "memory", name = "Scribe", room = "Scriptorium", game = "Copy a row of symbols", makes = "Books, maps, pixel paintings" },
	{ id = "minstrel", key = "music", gesture = "rhythm", name = "Minstrel", room = "Music Room", game = "Play the melody in rhythm", makes = "Music for a room" },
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
function J.an(word) return (word:find("^[AEIOU]") and "an " or "a ") .. word end -- "an Armourer", "a Dyer"
function J.tier(level) return math.clamp(math.ceil(level / 10), 1, #J.TIERS) end
-- the shortest time a task can take, per gesture, in seconds: a faster finish is refused (doc: Modération)
J.MIN_TIME = { timing = 1.5, order = 2, trace = 1.5, colour = 2, puzzle = 2, memory = 2.5, gauge = 2, rhythm = 4 }
-- after a paid task the piece is finished at the bench before the next one starts, in seconds: about one paid task a minute,
-- so an active player earns about 400 crowns an hour as an Apprentice (doc: Économie)
J.REST = 40
return J
