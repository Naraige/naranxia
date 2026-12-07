--!nocheck
-- NaranxiaCatalog: the wardrobe and the season pass of "Heroes of the bastion" (roblox/REVAMP.md, 8 and 9).
-- Pure data and pure functions, the same on the server and on every client. Everything here is looks only: no item changes a fight.
-- Vocabulary of `look` (what the model code reads):
--   cubes = { { part, size = { x, y, z }, at = { x, y, z }, col, mat } }: extra cubes in model pixels (the Minecraft player model: head 8x8x8,
--     body 8x12x4, limbs 4x12x4; 1 px = 1/16 block). part = "head" | "body" | "back" | "hand"; at = the cube's centre from the part's centre
--     (x right, y up, z towards the back: a cape's "back" cube stands at z = +2.5, a skull's eyes at z = -4.6). col = "primary" | "secondary" | "dark" (the kingdom's colours, thp / ths / thd of the game) or one of
--     "iron" | "gold" | "leather" | "wood" | "bone" | "white" | "black" or "#rrggbb". mat = "neon" for a glowing cube.
--   fur / ermine = true on a cape: its cloth drawn as a pelt / with the King's ermine collar and borders (NaranxiaHeroLook CAPEFIT).
--   banner: pattern = 0..15, the game's PATS (rendering/banner-art.js), laid in the kingdom's two colours on a cloth of 20 x 40 pixels.
--   colors: pal = 1..16, the game's PAL (ui/kingdom-theme.js): primary and secondary of everything the hero wears.
--   weapon: finish = pixel colours laid over the weapon the hero's specialisation carries (blade / head, grip, trim, gem; glow = neon gem).
--   every item: color = "#rrggbb", the one colour a menu may show for it.
--   trail: kind, col, every (seconds between two puffs), life (seconds), size (px). emote: pose (a NaranxiaPose key), dur, fx.
local M = {}

M.SLOTS = { "helmet", "cape", "weapon", "banner", "trail", "emote", "colors" }
M.SLOT_NAMES = { helmet = "Helmet", cape = "Cape", weapon = "Weapon finish", banner = "Banner", trail = "Footsteps", emote = "Victory emote", colors = "Colours" }
-- what a hero wears before he chooses (every one of these is a "start" item)
M.DEFAULT = { helmet = "helmet.none", cape = "cape.none", weapon = "weapon.plain", banner = "banner.plain", trail = "trail.none", emote = "emote.cheer", colors = "colors.azure" }

local START = { kind = "start" }
local function acc(level) return { kind = "account", level = level } end
local function pass(tier, track) return { kind = "pass", tier = tier, track = track or "free" } end
local function coins(price) return { kind = "coins", price = price } end

M.ITEMS = {}
M.ORDER = {} -- every id, in the order the wardrobe shows them
-- named colours as hex, for look.color (the one colour a menu shows for the item; kingdom colours shown as Azure)
local HEX = { primary = "#3f6fd0", secondary = "#8ab4ff", dark = "#27447f", iron = "#8e98a4", gold = "#c9a227", leather = "#7a5a3a", wood = "#966e46", bone = "#e8e0c8", white = "#f0f4f8", black = "#1a1a20" }
local function hexOf(c)
	if type(c) ~= "string" then return nil end
	if string.sub(c, 1, 1) == "#" then return c end
	return HEX[c]
end
local SLOT_HEX = { helmet = HEX.iron, cape = HEX.primary, weapon = HEX.iron, banner = HEX.primary, trail = "#b8a888", emote = HEX.gold, colors = HEX.primary }
local function item(id, name, text, unlock, look)
	local slot = string.match(id, "^(%a+)%.")
	-- look.color: a hex string on every item
	if not look.color then
		local f, cubes = look.finish, look.cubes
		look.color = hexOf(look.primary) or hexOf(look.col) or (f and (hexOf(f.blade) or hexOf(f.trim))) or (cubes and cubes[#cubes] and hexOf(cubes[#cubes].col)) or SLOT_HEX[slot] or "#ffffff"
	end
	M.ITEMS[id] = { id = id, slot = slot, name = name, text = text, unlock = unlock, look = look }
	M.ORDER[#M.ORDER + 1] = id
end

-- helmets: cubes on the head (8 px a side); the class's own helm stays under a "none"
item("helmet.none", "Class helm", "The helm of your class and rank.", START, { cubes = {} })
item("helmet.kettle", "Kettle hat", "A wide iron brim, the helm of the wall's watch.", START,
	{ cubes = { { part = "head", size = { 10, 1, 10 }, at = { 0, 3.5, 0 }, col = "iron" }, { part = "head", size = { 6, 2, 6 }, at = { 0, 5, 0 }, col = "iron" } } })
item("helmet.plume", "Plumed helm", "A tall plume in your colours.", coins(150),
	{ cubes = { { part = "head", size = { 9, 9, 9 }, at = { 0, 0, 0 }, col = "iron" }, { part = "head", size = { 1, 5, 6 }, at = { 0, 7, 1 }, col = "primary" } } })
item("helmet.horned", "Horned helm", "Two bone horns, for those who run at the horde.", coins(300),
	{ cubes = { { part = "head", size = { 9, 5, 9 }, at = { 0, 2, 0 }, col = "iron" }, { part = "head", size = { 2, 4, 2 }, at = { -5, 5, 0 }, col = "bone" }, { part = "head", size = { 2, 4, 2 }, at = { 5, 5, 0 }, col = "bone" } } })
item("helmet.hood", "Ranger's hood", "A deep hood in the kingdom's dark cloth.", acc(8),
	{ cubes = { { part = "head", size = { 9, 9, 9 }, at = { 0, 0.5, 0.5 }, col = "dark" }, { part = "head", size = { 3, 3, 2 }, at = { 0, 2, 5 }, col = "dark" } } })
item("helmet.crownguard", "Crown guard helm", "Gold-edged, with the royal guard's red crest.", pass(6, "premium"),
	{ cubes = { { part = "head", size = { 9, 9, 9 }, at = { 0, 0, 0 }, col = "iron" }, { part = "head", size = { 9.4, 1, 9.4 }, at = { 0, 3, 0 }, col = "gold" }, { part = "head", size = { 2, 4, 8 }, at = { 0, 6.5, 0 }, col = "#c8353a" } } })
item("helmet.skull", "Trophy skull", "The skull of a brute, worn as a warning.", pass(18, "free"),
	{ cubes = { { part = "head", size = { 9, 8, 9 }, at = { 0, 1, 0 }, col = "bone" }, { part = "head", size = { 2, 2, 1 }, at = { -2, 1, -4.6 }, col = "black" }, { part = "head", size = { 2, 2, 1 }, at = { 2, 1, -4.6 }, col = "black" } } })
item("helmet.wizard", "Star hat", "A pointed hat with a gold band.", pass(22, "premium"),
	{ cubes = { { part = "head", size = { 12, 1, 12 }, at = { 0, 4.5, 0 }, col = "primary" }, { part = "head", size = { 7, 4, 7 }, at = { 0, 7, 0 }, col = "primary" }, { part = "head", size = { 4, 4, 4 }, at = { 0, 11, 1 }, col = "primary" }, { part = "head", size = { 7.4, 1, 7.4 }, at = { 0, 5.5, 0 }, col = "gold" } } })

-- capes: one cloth on the back (the Minecraft cape: 10 x 16 x 1), cut and trimmed
item("cape.none", "No cape", "The cape of your class and rank, if it has one.", START, { cubes = {} })
item("cape.short", "Short cape", "Half a cape in your colours.", START,
	{ cubes = { { part = "back", size = { 10, 8, 1 }, at = { 0, 2, 2.5 }, col = "primary" } } })
item("cape.long", "Long cape", "A full cape with a border row.", coins(200),
	{ cubes = { { part = "back", size = { 10, 16, 1 }, at = { 0, -2, 2.5 }, col = "primary" }, { part = "back", size = { 10, 1, 1.2 }, at = { 0, -9.5, 2.5 }, col = "secondary" } } })
item("cape.fur", "Fur mantle", "A wolf pelt over the shoulders, for the winter waves.", acc(12),
	{ fur = true, cubes = { { part = "back", size = { 10, 14, 1 }, at = { 0, -1, 2.5 }, col = "#6e6258" }, { part = "body", size = { 10, 3, 6 }, at = { 0, 5, 0 }, col = "#8a7c6e" } } })
item("cape.tattered", "Tattered cloak", "What is left of a cloak after twenty waves.", pass(4, "free"),
	{ cubes = { { part = "back", size = { 10, 10, 1 }, at = { 0, 1, 2.5 }, col = "dark" }, { part = "back", size = { 3, 5, 1 }, at = { -3, -6, 2.5 }, col = "dark" }, { part = "back", size = { 2, 3, 1 }, at = { 3, -5, 2.5 }, col = "dark" } } })
item("cape.royal", "Royal mantle", "Ermine at the collar, gold along the hem.", pass(12, "premium"),
	{ ermine = true, cubes = { { part = "back", size = { 12, 17, 1 }, at = { 0, -2.5, 2.5 }, col = "primary" }, { part = "back", size = { 12, 1, 1.2 }, at = { 0, -10.5, 2.5 }, col = "gold" }, { part = "body", size = { 10, 2, 6 }, at = { 0, 5.5, 0 }, col = "white" } } })
item("cape.banner", "Banner cape", "Your banner's pattern worn on the back.", pass(27, "premium"),
	{ pattern = true, cubes = { { part = "back", size = { 10, 16, 1 }, at = { 0, -2, 2.5 }, col = "primary" } } })

-- weapon finishes: colours laid over the weapon of the specialisation
item("weapon.plain", "Plain", "The weapon as the armoury hands it out.", START, { finish = {} })
item("weapon.iron", "Blued iron", "Dark blue steel and a leather grip.", START, { finish = { blade = "#5a6a86", grip = "leather", trim = "iron" } })
item("weapon.bronze", "Old bronze", "Bronze of the first kingdom.", coins(180), { finish = { blade = "#b0763a", grip = "wood", trim = "#8a5a2a" } })
item("weapon.gilded", "Gilded", "Gold fittings and a gem pixel.", coins(600), { finish = { blade = "iron", grip = "primary", trim = "gold", gem = "secondary" } })
item("weapon.bone", "Bone", "Carved from what the horde leaves behind.", acc(18), { finish = { blade = "bone", grip = "leather", trim = "bone" } })
item("weapon.ember", "Ember", "A blade that still glows from the forge.", pass(9, "premium"), { finish = { blade = "#e0702a", grip = "black", trim = "#ffc08a", gem = "#ffe08a", glow = true } })
item("weapon.frost", "Frost", "Rimed steel with a pale blue gem.", pass(14, "free"), { finish = { blade = "#c0e8ff", grip = "white", trim = "#8ab4ff", gem = "#8ae8f0", glow = true } })
item("weapon.royal", "Royal", "The King's own fittings: purple stone, gold guard.", pass(30, "premium"), { finish = { blade = "#f0f4f8", grip = "#7a48c8", trim = "gold", gem = "#c8a8ff", glow = true } })

-- banners: the game's 16 patterns, in the kingdom's two colours (patterns only, never an emblem)
local PATS = {
	{ "plain", "Plain", START }, { "perpale", "Per pale", START }, { "chevron", "Chevron", START }, { "bend", "Bend", START },
	{ "quarterly", "Quarterly", coins(60) }, { "fess", "Fess", coins(60) }, { "bordure", "Bordure", coins(60) }, { "saltire", "Saltire", coins(60) },
	{ "cross", "Cross", acc(6) }, { "pale", "Pale", acc(14) }, { "lozenge", "Lozenge", pass(2, "free") }, { "roundel", "Roundel", pass(8, "free") },
	{ "perbend", "Per bend", pass(3, "premium") }, { "pile", "Pile", pass(16, "premium") }, { "checky", "Checky", pass(20, "free") }, { "gradient", "Gradient", pass(24, "premium") },
}
for i = 1, #PATS do
	item("banner." .. PATS[i][1], PATS[i][2], "Banner pattern " .. i .. " of 16.", PATS[i][3], { pattern = i - 1 })
end

-- footsteps: small puffs under the hero's feet
item("trail.none", "None", "No effect.", START, { kind = "none" })
item("trail.dust", "Dust", "A puff of road dust at each step.", START, { kind = "dust", col = "#b8a888", every = 0.3, life = 0.5, size = 3 })
item("trail.leaves", "Leaves", "Autumn leaves lift where you walk.", coins(120), { kind = "leaves", col = "#d9a020", every = 0.3, life = 0.9, size = 2 })
item("trail.sparks", "Sparks", "Forge sparks from your heels.", coins(350), { kind = "sparks", col = "#ffc08a", every = 0.15, life = 0.4, size = 1, mat = "neon" })
item("trail.snow", "Snow", "A little snow falls behind you in every season.", acc(22), { kind = "snow", col = "#f0f4f8", every = 0.25, life = 1, size = 2 })
item("trail.embers", "Embers", "Glowing embers that fade slowly.", pass(11, "free"), { kind = "embers", col = "#e0702a", every = 0.2, life = 1.2, size = 1, mat = "neon" })
item("trail.royal", "Royal dust", "Gold dust, as behind the King's horse.", pass(19, "premium"), { kind = "sparks", col = "#fff0a0", every = 0.12, life = 0.8, size = 1, mat = "neon" })

-- victory emotes: a pose played when a wave is beaten (and on demand in the lobby)
item("emote.cheer", "Cheer", "Both arms up.", START, { pose = "cheer", dur = 1.6 })
item("emote.salute", "Salute", "Weapon to the brow.", START, { pose = "salute", dur = 1.4 })
item("emote.bow", "Bow", "A deep bow to the castle.", coins(100), { pose = "bow", dur = 1.8 })
item("emote.raise", "Raise the weapon", "Weapon held high, three beats.", coins(250), { pose = "raise", dur = 2 })
item("emote.kneel", "Kneel", "One knee down, head low.", acc(10), { pose = "kneel", dur = 2.2 })
item("emote.spin", "Spin", "One full turn on the heel.", pass(5, "free"), { pose = "spin", dur = 1.2 })
item("emote.roar", "War cry", "Head back, a ring of your colour.", pass(13, "premium"), { pose = "roar", dur = 1.6, fx = "ring" })
item("emote.banner", "Plant the banner", "Your banner planted in the ground beside you for a moment.", pass(26, "free"), { pose = "plant", dur = 2.4, fx = "banner" })

-- colours: the game's 16 palettes (name, primary, secondary)
local PAL = {
	{ "azure", "Azure", "#3f6fd0", "#8ab4ff", START }, { "crimson", "Crimson", "#c8353a", "#ff9a8a", START }, { "emerald", "Emerald", "#2f9a55", "#8be0a8", START },
	{ "amber", "Amber", "#d9a020", "#ffe08a", START }, { "violet", "Violet", "#7a48c8", "#c8a8ff", coins(80) }, { "teal", "Teal", "#1f9aa8", "#8ae8f0", coins(80) },
	{ "ember", "Ember", "#e0702a", "#ffc08a", coins(80) }, { "night", "Night", "#3a3f4c", "#c4cad8", coins(80) }, { "rose", "Rose", "#d0507e", "#ffb0cc", acc(4) },
	{ "forest", "Forest", "#2c6a34", "#9ad49a", acc(9) }, { "gold", "Gold", "#c9a227", "#fff0a0", pass(7, "free") }, { "ivory", "Ivory", "#d8cfb8", "#fffaf0", pass(15, "free") },
	{ "sky", "Sky", "#4aa8e0", "#c0e8ff", pass(10, "premium") }, { "wine", "Wine", "#7a2338", "#e08aa0", pass(17, "premium") },
	{ "obsidian", "Obsidian", "#221d2c", "#9a90b8", pass(23, "free") }, { "silver", "Silver", "#8e98a4", "#f0f4f8", pass(29, "premium") },
}
for i = 1, #PAL do
	item("colors." .. PAL[i][1], PAL[i][2], "Kingdom colours: roofs, banners and cloth.", PAL[i][5], { pal = i, primary = PAL[i][3], secondary = PAL[i][4] })
end

-- THE PASS: 30 tiers, every tier shows what it gives (no draw). xp = the pass xp needed in all to stand at the tier.
-- A reward is { kind = "coins", amount } | { kind = "item", id } | { kind = "class", id }.
-- An item with unlock.kind = "pass" sits at its tier; the classes are placed by hand; every other step gives coins.
M.PASS = { season = 1, name = "Season 1: The Last Bastion", premiumPass = 0, tiers = {} }
M.PASS_CLASSES = { free = { [10] = "engineer" }, premium = { [15] = "mage", [25] = "priest" } }
do
	local T = M.PASS.tiers
	for n = 1, 30 do
		T[n] = { xp = 60 * n + 10 * n * n, free = { kind = "coins", amount = 40 + 10 * n }, premium = { kind = "coins", amount = 100 + 20 * n } }
	end
	for i = 1, #M.ORDER do
		local it = M.ITEMS[M.ORDER[i]]
		local u = it.unlock
		if u.kind == "pass" and T[u.tier] then T[u.tier][u.track] = { kind = "item", id = it.id } end
	end
	for track, list in pairs(M.PASS_CLASSES) do
		for n, id in pairs(list) do T[n][track] = { kind = "class", id = id } end
	end
end

-- the tier a total of pass xp stands at (0 = none yet), then the xp of the next tier (nil at the top)
function M.tierFor(passXp)
	local T = M.PASS.tiers
	local t = 0
	passXp = passXp or 0
	while t < #T and passXp >= T[t + 1].xp do
		t = t + 1
	end
	return t, T[t + 1] and T[t + 1].xp or nil
end

-- the key under which profile.own holds a class given by the pass
function M.classKey(classId)
	return "class." .. classId
end

-- does this profile own the item? start items always; account items from the account level (profile.acc of the client view, or the
-- third argument on the server); pass and coins items once they are in profile.own. Returns ok, reason.
function M.owns(profile, itemId, accountLevel)
	local it = M.ITEMS[itemId]
	if not it then
		return false, "unknown"
	end
	local u = it.unlock
	if u.kind == "start" then
		return true, "start"
	end
	if profile and profile.own and profile.own[itemId] then
		return true, "own"
	end
	if u.kind == "account" then
		local a = accountLevel or (profile and profile.acc) or 0
		if a >= u.level then
			return true, "account"
		end
	end
	return false, u.kind
end

-- can this tier's reward be claimed? Returns ok, reason ("tier", "xp", "claimed", "premium").
function M.canClaim(profile, tier, track)
	local T = M.PASS.tiers[tier]
	if not T or (track ~= "free" and track ~= "premium") then
		return false, "tier"
	end
	local p = profile and profile.pass
	if not p or (p.xp or 0) < T.xp then
		return false, "xp"
	end
	local c = p.claimed and p.claimed[track]
	if c and (c[tier] or c[tostring(tier)]) then
		return false, "claimed"
	end
	if track == "premium" and not p.premium then
		return false, "premium"
	end
	return true, "ok"
end

-- hd-quality4: the achievements a hero can earn (ids and names are the server's ACHD; the words are the heroes' game's).
-- { id, name, what to do, difficulty 1..4 }. Everyone on the server earns them together.
M.ACHIEVEMENTS = {
	{ "w1", "Survivor", "Hold your first wave", 1 }, { "k1", "Monster Hunter", "Slay a zombie", 1 },
	{ "w5", "Night Watch", "Hold 5 waves", 2 }, { "k100", "Zombie Slayer", "Slay 100 zombies together", 2 },
	{ "boss", "Boss Breaker", "Beat a wave boss", 2 }, { "chest", "Treasure Hunter", "Open a chest", 2 },
	{ "w10", "Monsters Hunted", "Hold 10 waves", 3 }, { "k500", "The End?", "Slay 500 zombies together", 3 },
	{ "w20", "Unbreakable", "Hold 20 waves", 4 }, { "w30", "Last Bastion", "Hold 30 waves", 4 },
	{ "k2000", "Bane of the Dead", "Slay 2000 zombies together", 4 }, { "col", "Giant Slayer", "Beat the Colossus", 4 },
}
-- by name, for the toast (the server sends the name)
M.ACH_BY_NAME = {}
for i = 1, #M.ACHIEVEMENTS do
	M.ACH_BY_NAME[M.ACHIEVEMENTS[i][2]] = M.ACHIEVEMENTS[i]
end

return M
