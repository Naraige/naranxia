-- RPItems: what the merchant of the Grand Hall sells (doc: Économie), shared by the server (prices, checks) and the clients
-- (shop, bag, how gear is worn). One of each item is enough; a player wears one weapon, one shield and one armour (attribute Gear).
local I = {}
I.LIST = {
	{ id = "longsword", kind = "weapon", name = "Longsword", price = 120, model = "longsword", text = "A knight's blade, worn at the hip." },
	{ id = "battleaxe", kind = "weapon", name = "Battle Axe", price = 150, model = "battleaxe", text = "A bearded axe with a back spike." },
	{ id = "spear", kind = "weapon", name = "Spear", price = 90, model = "spear", text = "A long ash spear, worn on the back." },
	{ id = "halberd", kind = "weapon", name = "Halberd", price = 180, model = "halberd", text = "Axe, hook and spike on a tall shaft." },
	{ id = "lance", kind = "weapon", name = "Jousting Lance", price = 140, model = "lance", text = "Red and white, for the joust." },
	{ id = "sword", kind = "weapon", name = "Arming Sword", price = 100, model = "sword", text = "A one-handed sword with a ruby in its guard." },
	{ id = "dagger", kind = "weapon", name = "Dagger", price = 40, model = "dagger", text = "A short blade for the belt." },
	{ id = "hatchet", kind = "weapon", name = "Hatchet", price = 60, model = "hatchet", text = "A small axe, worn at the hip." },
	{ id = "mace", kind = "weapon", name = "Flanged Mace", price = 130, model = "mace", text = "An iron head with four flanges." },
	{ id = "warhammer", kind = "weapon", name = "War Hammer", price = 170, model = "warhammer", text = "Hammer, beak and spike, worn on the back." },
	{ id = "staff", kind = "weapon", name = "Crystal Staff", price = 200, model = "staff", text = "A mage's staff crowned with crystal." },
	{ id = "shield", kind = "shield", name = "Knight's Shield", price = 100, text = "Planks, iron rim and rivets, worn on the back." },
	{ id = "leather", kind = "armour", name = "Leather Armour", price = 160, text = "Cap, jerkin, bracers and boots of boiled leather.",
		c = "7a5232", d = "4f331e", l = "a07448", helm = "cap" },
	{ id = "chain", kind = "armour", name = "Chainmail", price = 280, text = "Mail coif and hauberk over a gambeson.",
		c = "8e939a", d = "5c6168", l = "c2c7cd", helm = "coif" },
	{ id = "iron", kind = "armour", name = "Iron Plate", price = 420, text = "Iron plates and a great helm.",
		c = "6e737b", d = "45494f", l = "a3a8af", helm = "great" },
	{ id = "steel", kind = "armour", name = "Steel Plate", price = 600, text = "Polished steel with a gilt edge.",
		c = "c4cbd3", d = "7c8590", l = "eef2f6", trim = "e2b43c", helm = "great" },
	{ id = "gold", kind = "armour", name = "Golden Plate", price = 900, text = "Gilded plate with a crowned helm.",
		c = "e2b43c", d = "9c7620", l = "f6dc80", trim = "fff1b8", helm = "crown" },
}
I.byId = {}
for _, it in ipairs(I.LIST) do I.byId[it.id] = it end
I.SLOTS = { "weapon", "shield", "armour" }
-- crowns for time spent in the castle (doc: Économie), paid by the server to players who moved in the last 10 minutes
I.INCOME = { every = 300, crowns = 10 }
return I
