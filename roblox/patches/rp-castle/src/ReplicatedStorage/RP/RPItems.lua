-- RPItems: what the merchant of the Grand Hall sells (doc: Économie), shared by the server (prices, checks) and the clients
-- (shop, bag, how gear is worn). One of each item is enough; a player wears one weapon, one shield and one armour (attribute Gear).
local I = {}
I.LIST = {
	{ id = "longsword", kind = "weapon", hand = 1, name = "Longsword", price = 120, model = "longsword", text = "A knight's blade, worn at the hip." },
	{ id = "battleaxe", kind = "weapon", hand = 2, name = "Battle Axe", price = 150, model = "battleaxe", text = "A bearded axe with a back spike." },
	{ id = "spear", kind = "weapon", hand = "pole", name = "Spear", price = 90, model = "spear", text = "A long ash spear, worn on the back." },
	{ id = "halberd", kind = "weapon", hand = "pole", name = "Halberd", price = 180, model = "halberd", text = "Axe, hook and spike on a tall shaft." },
	{ id = "lance", kind = "weapon", hand = "pole", name = "Jousting Lance", price = 140, model = "lance", text = "Red and white, for the joust." },
	{ id = "sword", kind = "weapon", hand = 1, name = "Arming Sword", price = 100, model = "sword", text = "A one-handed sword with a ruby in its guard." },
	{ id = "dagger", kind = "weapon", hand = 1, name = "Dagger", price = 40, model = "dagger", text = "A short blade for the belt." },
	{ id = "hatchet", kind = "weapon", hand = 1, name = "Hatchet", price = 60, model = "hatchet", text = "A small axe, worn at the hip." },
	{ id = "mace", kind = "weapon", hand = 1, name = "Flanged Mace", price = 130, model = "mace", text = "An iron head with four flanges." },
	{ id = "warhammer", kind = "weapon", hand = 2, name = "War Hammer", price = 170, model = "warhammer", text = "Hammer, beak and spike, worn on the back." },
	{ id = "staff", kind = "weapon", hand = 2, name = "Crystal Staff", price = 200, model = "staff", text = "A mage's staff crowned with crystal." },
	{ id = "shield", kind = "shield", name = "Knight's Shield", price = 100, text = "Planks, iron rim and rivets, worn on the back." },
	-- armour: the doc's sets (Armures), worn the Minecraft way as an outer layer on the torso, arms and legs, painted per set
	-- (arm: pattern and colours, gauntlets, sabatons) with its own helmet (helm: shape, colours; plume = a plume in the
	-- faction's colour). Over any armour a faction member wears the faction's tabard; plate also brings a cape in its colours.
	{ id = "gambeson", kind = "armour", name = "Gambeson", price = 80, text = "A quilted coat of padded linen, no helmet.",
		arm = { pat = "quilt", base = "d8ccae", light = "e8dcc0", dark = "a8987a" } },
	{ id = "leather", kind = "armour", name = "Leather Armour", price = 160, text = "Cap, jerkin, bracers and greaves of boiled leather.",
		arm = { pat = "leather", base = "7a5232", light = "9a7048", dark = "4a2e1a" },
		helm = { kind = "cap", b = "7a5232", l = "9a7048", d = "4a2e1a" } },
	{ id = "brigandine", kind = "armour", name = "Brigandine", price = 220, text = "Cloth riveted over small plates, and a kettle hat.",
		arm = { pat = "brig", base = "8a2a2a", light = "a83a3a", dark = "5a1a1a", extra = "eac344" },
		helm = { kind = "kettle" } },
	{ id = "chain", kind = "armour", name = "Chainmail", price = 280, text = "Mail coif and hauberk over a gambeson.",
		arm = { pat = "chain", base = "7a7f88", light = "9aa0a8", dark = "5f666f" },
		helm = { kind = "coif", b = "7a7f88", l = "9aa0a8", d = "5f666f" } },
	{ id = "scale", kind = "armour", name = "Scale Armour", price = 350, text = "Overlapping iron scales and a nasal helm.",
		arm = { pat = "scale", base = "7d848e", light = "a9b1bb", dark = "4f555d" },
		helm = { kind = "kettle", b = "7d848e", l = "a9b1bb", d = "4f555d" } },
	{ id = "iron", kind = "armour", name = "Iron Plate", price = 420, text = "Iron plates, gauntlets and sabatons, a kettle hat.",
		arm = { pat = "plate", base = "8b929c", light = "b8c0c8", dark = "5d636c", extra = "3a3f46", gauntlet = true, sabaton = true },
		helm = { kind = "kettle" } },
	{ id = "steel", kind = "armour", name = "Steel Plate", price = 600, text = "Polished steel and a sallet with a plume.",
		arm = { pat = "plate", base = "a8b0ba", light = "dfe5ec", dark = "6f7781", extra = "3a3f46", gauntlet = true, sabaton = true },
		helm = { kind = "sallet", b = "a8b0ba", l = "dfe5ec", d = "6f7781", plume = true } },
	{ id = "black", kind = "armour", name = "Black Armour", price = 750, text = "Blackened plate and a barbute with a plume.",
		arm = { pat = "plate", base = "3a3a42", light = "5a5a66", dark = "1e1c22", extra = "8a2a2a", gauntlet = true, sabaton = true },
		helm = { kind = "barbute", b = "3a3a42", l = "5a5a66", d = "1e1c22", plume = true } },
	{ id = "gold", kind = "armour", name = "Golden Plate", price = 900, text = "Gilded plate and a great helm with a plume.",
		arm = { pat = "plate", base = "d4af37", light = "f0d878", dark = "9a7a20", extra = "a3202a", gauntlet = true, sabaton = true },
		helm = { kind = "greathelm", b = "d4af37", l = "f0d878", d = "9a7a20", plume = true } },
}
I.byId = {}
for _, it in ipairs(I.LIST) do I.byId[it.id] = it end
I.SLOTS = { "weapon", "shield", "armour" }
-- the throne hour's fights (doc: Règles du combat): damage, seconds between two blows, reach in studs; no weapon is stronger
-- than another (same damage per second), an empty hand fights like a one-handed weapon, armour protects no better
I.BLOW = { [1] = { dmg = 25, every = 0.6, reach = 7 }, [2] = { dmg = 34, every = 0.9, reach = 7 }, pole = { dmg = 25, every = 0.6, reach = 10 } }
-- crowns for time spent in the castle (doc: Économie), paid by the server to players who moved in the last 10 minutes
I.INCOME = { every = 300, crowns = 10 }
return I
