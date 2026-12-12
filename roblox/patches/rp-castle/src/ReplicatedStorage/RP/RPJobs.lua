-- RPJobs: the 13 jobs of the castle (doc: Métiers et mini-jeux), one room and one mini-game each. Mini-games come with lot 4.
local J = {}
J.list = {
	{ id = "blacksmith", name = "Blacksmith", room = "Forge", game = "Strike the red-hot metal at the right moment", makes = "Weapons" },
	{ id = "armourer", name = "Armourer", room = "Armoury", game = "Fit the plates together in order", makes = "Armour, helmets, shields" },
	{ id = "tailor", name = "Tailor", room = "Tailor's Workshop", game = "Follow the pattern with the needle", makes = "Outfits, capes, tabards" },
	{ id = "dyer", name = "Dyer", room = "Tailor's Workshop", game = "Mix the vats to match the colour", makes = "Dyes" },
	{ id = "carpenter", name = "Carpenter", room = "Carpentry", game = "Saw along the line", makes = "Wooden furniture and decor" },
	{ id = "stonemason", name = "Stonemason", room = "Crypts", game = "Cut the blocks to the right shape", makes = "Statues, fireplaces, stone decor" },
	{ id = "cook", name = "Cook", room = "Kitchens", game = "Add the ingredients in the recipe's order", makes = "Meals (faster job work)" },
	{ id = "baker", name = "Baker", room = "Bakery", game = "Take the bread out of the oven in time", makes = "Bread and pies" },
	{ id = "brewer", name = "Brewer", room = "Cellar", game = "Fill the barrels without spilling", makes = "Drinks, decorative barrels" },
	{ id = "alchemist", name = "Alchemist", room = "Alchemy Lab", game = "Pour the flasks in the right order", makes = "Decorative potions, inks" },
	{ id = "jeweller", name = "Jeweller", room = "Jeweller's Workshop", game = "Set the gems on the pattern", makes = "Jewellery, decorative crowns" },
	{ id = "scribe", name = "Scribe", room = "Scriptorium", game = "Copy a row of symbols", makes = "Books, maps, pixel paintings" },
	{ id = "minstrel", name = "Minstrel", room = "Music Room", game = "Play the melody in rhythm", makes = "Music for a room" },
}
J.byId = {}
for _, j in ipairs(J.list) do J.byId[j.id] = j end
return J
