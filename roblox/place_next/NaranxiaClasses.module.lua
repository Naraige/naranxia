--!nocheck
-- NaranxiaClasses: the single source for the playable classes of the revamp "Heroes of the bastion" (roblox/REVAMP.md).
-- Pure data and pure functions: no services, no side effects, the same on the server and on every client.
-- Units: life, damage, range and speed are the browser game's own (gameplay/rules.js: 40 px a tile, speed in px a second);
-- 1 tile = 4 studs, so 1 px = 0.1 stud (M.toStuds). Ability radii and dashes are in tiles, times in seconds.
local M = {}

M.TS = 40 -- game pixels a tile
M.STUDS_PER_TILE = 4
function M.toStuds(px)
	return px * M.STUDS_PER_TILE / M.TS
end
function M.tilesToStuds(t)
	return t * M.STUDS_PER_TILE
end

-- gamepass ids, filled by the King once the passes exist on Roblox; 0 = locked outside Studio
M.GAMEPASS = { king = 0, dragon = 0 }

-- hd-quality4, one truth for the numbers every screen shows:
-- a hero has HERO_LIFE times the health statsFor gives (NaranxiaHeroKit uses it; the screens show M.heroLife)
M.HERO_LIFE = 2.5
-- a fallen hero is back after base + perWave seconds a wave, max at most, cut by his Second wind (percent)
M.RESPAWN = { base = 3, perWave = 0.5, max = 12 }
function M.respawnTime(wave, secondWind)
	return math.min(M.RESPAWN.max, M.RESPAWN.base + M.RESPAWN.perWave * (wave or 0)) * (1 - (secondWind or 0) / 100)
end
-- the Dragon class flies the rider's dragon: its health follows the rider's rule (NaranxiaServer: 220 + 25 a level), not the class base
M.DRAGON_LIFE = { base = 220, perLevel = 25 }

------------------------------------------------------------------------------------------------------------------------
-- VOCABULARY: every node effect is { key = <one of these>, value = n } (abilities also carry cd, dur, radius, count, unit).
------------------------------------------------------------------------------------------------------------------------

-- stat keys: a node adds `value` to the total of its key; "%" keys are percentage points, "flat" keys plain amounts.
-- cap = the most statsFor lets the total reach.
M.STATS = {
	hp = { name = "Health", unit = "%", fmt = "+%s%% health" },
	damage = { name = "Damage", unit = "%", fmt = "+%s%% weapon damage" },
	attack_speed = { name = "Attack speed", unit = "%", fmt = "+%s%% attack speed" },
	range = { name = "Reach", unit = "%", fmt = "+%s%% reach" },
	speed = { name = "Speed", unit = "%", fmt = "+%s%% walking speed" },
	armor = { name = "Armour", unit = "%", cap = 60, fmt = "%s%% less damage taken" },
	block = { name = "Block", unit = "%", cap = 40, fmt = "+%s%% chance to block a blow from the front" },
	regen = { name = "Regeneration", unit = "flat", fmt = "+%s health a second" },
	crit = { name = "Critical hit", unit = "%", cap = 50, fmt = "+%s%% chance of a double-damage hit" },
	lifesteal = { name = "Life steal", unit = "%", cap = 25, fmt = "%s%% of the damage dealt comes back as health" },
	thorns = { name = "Thorns", unit = "%", fmt = "%s%% of a hit you take is sent back" },
	cleave = { name = "Cleave", unit = "%", fmt = "%s%% of each hit also strikes the zombies next to the target" },
	pierce = { name = "Pierce", unit = "flat", fmt = "arrows and thrusts go through +%s more zombie" },
	splash = { name = "Splash", unit = "flat", fmt = "every hit bursts wider around its target" },
	vs_big = { name = "Giant killer", unit = "%", fmt = "+%s%% damage to brutes and bosses" },
	burn = { name = "Burn", unit = "flat", fmt = "hits set alight: +%s damage a second for 3 s" },
	slow = { name = "Slow", unit = "%", cap = 60, fmt = "hits slow by %s%% for 1.5 s" },
	low_hp_damage = { name = "Bloodlust", unit = "%", fmt = "up to +%s%% damage as your health runs out" },
	cooldown = { name = "Cooldown", unit = "%", cap = 40, fmt = "abilities come back %s%% sooner" },
	ability_power = { name = "Ability power", unit = "%", fmt = "+%s%% ability damage" },
	heal_power = { name = "Healing", unit = "%", fmt = "+%s%% healing and shields given" },
	aura_radius = { name = "Aura radius", unit = "%", fmt = "+%s%% aura radius" },
	aura_power = { name = "Aura power", unit = "flat", fmt = "your aura gives +%s%% more damage" },
	build_power = { name = "Craft", unit = "%", fmt = "+%s%% to traps, posts, walls and repairs" },
	squad_size = { name = "Squad size", unit = "flat", fmt = "+%s soldier in your squad" },
	squad_power = { name = "Squad power", unit = "%", fmt = "your squad has +%s%% health and damage" },
	respawn = { name = "Second wind", unit = "%", cap = 50, fmt = "back in the fight %s%% sooner after a fall" },
	light = { name = "Light", unit = "flat", fmt = "carries light: +%s tiles around you at night" },
	mastery = { name = "Weapon mastery", unit = "%", fmt = "+%s%% damage with the weapon of this path" },
}

-- ability keys. scale: "power" = value grows with ability_power (and with the level when unit is flat), "heal" = with heal_power,
-- "craft" = with build_power. unit: what `value` counts. Fields a grant may carry: value, cd, dur, radius, count, unit.
-- A class has one grant per key; a later node with the same key (up = true) ADDS its fields to the grant (cd deltas are negative).
M.ABILITIES = {
	guard = { name = "Guard", unit = "pct", text = "You take {v}% less damage for {dur} s.", textR = "You and the allies within {r} tiles take {v}% less damage for {dur} s." },
	taunt = { name = "Taunt", unit = "none", text = "The zombies within {r} tiles turn on you for {dur} s." },
	charge = { name = "Charge", unit = "pct_weapon", scale = "power", text = "Rush forward and hit everything on the way for {v}% weapon damage." },
	whirl = { name = "Whirl", unit = "pct_weapon", scale = "power", text = "Strike everything within {r} tiles for {v}% weapon damage." },
	smash = { name = "Smash", unit = "pct_weapon", scale = "power", text = "One heavy blow for {v}% weapon damage; the target reels for {dur} s." },
	rage = { name = "Rage", unit = "pct", text = "+{v}% damage and attack speed for {dur} s." },
	heal = { name = "Heal", unit = "pct_life", scale = "heal", text = "Allies within {r} tiles get {v}% of their health back." },
	sanctuary = { name = "Sanctuary", unit = "pct_life", scale = "heal", text = "Hallowed ground {r} tiles wide for {dur} s: allies inside regain {v}% of their health a second." },
	barrier = { name = "Barrier", unit = "pct_life", scale = "heal", text = "Allies within {r} tiles gain a shield worth {v}% of their health for {dur} s." },
	revive = { name = "Revive", unit = "pct_life", scale = "heal", text = "Fallen heroes within {r} tiles stand up with {v}% of their health." },
	rally = { name = "Rally", unit = "pct", text = "Allies within {r} tiles hit {v}% harder for {dur} s." },
	ward = { name = "Ward", unit = "pct", text = "Allies within {r} tiles take {v}% less damage for {dur} s." },
	haste = { name = "Haste", unit = "pct", text = "Allies within {r} tiles move {v}% faster for {dur} s." },
	banner = { name = "Standard", unit = "pct", text = "Plant a standard for {dur} s: allies within {r} tiles hit {v}% harder and stand in its light." },
	mark = { name = "Mark", unit = "pct", text = "Mark a target: it takes {v}% more damage from everyone for {dur} s." },
	volley = { name = "Volley", unit = "pct_weapon", scale = "power", text = "A rain of arrows on a spot {r} tiles wide for {v}% weapon damage." },
	pierce_shot = { name = "Piercing shot", unit = "pct_weapon", scale = "power", text = "One shot through the whole line for {v}% weapon damage." },
	snare = { name = "Snare", unit = "none", text = "The zombies within {r} tiles of the spot are held for {dur} s." },
	trap = { name = "Spike pit", unit = "flat", scale = "craft", text = "Lay a spike pit: {v} damage to each zombie that falls in. {n} at a time." },
	tar = { name = "Slowing ground", unit = "pct", text = "Ground {r} tiles wide for {dur} s where the zombies walk {v}% slower; fire lights tar." },
	turret = { name = "Ballista post", unit = "flat", scale = "craft", text = "Set up a ballista post for {dur} s: {v} damage a second. {n} at a time." },
	repair = { name = "Repair", unit = "flat", scale = "craft", text = "Hold to mend a wall, gate or building: {v} health a second." },
	barricade = { name = "Barricade", unit = "flat", scale = "craft", text = "Raise a wall piece with {v} health for {dur} s." },
	bomb = { name = "Bomb", unit = "flat", scale = "power", text = "Throw a bomb: {v} damage within {r} tiles." },
	bombard = { name = "Bombardment", unit = "flat", scale = "power", text = "{n} heavy shots fall on a spot {r} tiles wide, {v} damage each." },
	fire = { name = "Fire burst", unit = "flat", scale = "power", text = "A burst of fire: {v} damage within {r} tiles, and the ground burns for {dur} s." },
	frost = { name = "Frost ring", unit = "flat", scale = "power", text = "A ring of frost: {v} damage within {r} tiles, the zombies crawl for {dur} s." },
	storm = { name = "Chain lightning", unit = "pct_weapon", scale = "power", text = "Lightning for {v}% weapon damage that jumps to {n} more targets." },
	breath = { name = "Fire breath", unit = "flat", scale = "power", text = "Breathe fire for {dur} s: {v} damage a second, {r} tiles wide." },
	roar = { name = "Roar", unit = "pct", text = "The zombies within {r} tiles walk {v}% slower for {dur} s." },
	blink = { name = "Dash", unit = "tiles", text = "Dash {v} tiles the way you are moving." },
	squad = { name = "Call soldiers", unit = "count", text = "Call {v} x {unit} to fight beside you for {dur} s." },
}

-- damage types a weapon can have (the server may use them for resistances and effects later)
M.DAMAGE_TYPES = { "slash", "pierce", "blunt", "arrow", "fire", "frost", "storm", "holy", "arcane" }

------------------------------------------------------------------------------------------------------------------------
-- LEVELS
------------------------------------------------------------------------------------------------------------------------

M.MAX_LEVEL = 30
M.HP_PER_LEVEL = 0.025 -- +2.5 % life a level after the first
M.DAMAGE_PER_LEVEL = 0.02 -- +2 % damage a level after the first
M.MASTERY_VALUE = 15

-- total xp needed to stand at `level` (1 -> 0). Same curve as the King's own levels in the game (KXL: 0, 25, 70, 140...).
function M.xpFor(level)
	local n = math.max(0, math.min(M.MAX_LEVEL, math.floor(level)) - 1)
	return 10 * n * n + 15 * n
end
-- xp between `level` and the next one (0 at the top)
function M.xpToNext(level)
	if level >= M.MAX_LEVEL then
		return 0
	end
	return M.xpFor(level + 1) - M.xpFor(level)
end
-- the level a total of xp gives
function M.levelFor(xp)
	local lv = 1
	while lv < M.MAX_LEVEL and xp >= M.xpFor(lv + 1) do
		lv = lv + 1
	end
	return lv
end
-- suggested xp sources (the server decides when to pay them)
M.XP_GAIN = { kill = 1, brute = 5, boss = 60, heal100 = 1, repair100 = 1, wave = 10, wavePerNumber = 2 }

-- one wheel point a level
function M.pointsFor(level)
	return math.max(1, math.min(M.MAX_LEVEL, math.floor(level)))
end

-- evolution: looks only, no stats (the level already carries the numbers)
M.TIERS = {
	{ id = "recruit", level = 1, name = "Recruit", look = "The game's model as it is: plain cloth and leather in the kingdom's colours, no trim." },
	{ id = "veteran", level = 10, name = "Veteran", look = "Armour one grade up (the game's rank 1 to 2 pixel rows): iron shoulder cubes, a short plume or hood trim, weapon with a second material." },
	{ id = "champion", level = 20, name = "Champion", look = "Full dress (the game's rank 3): gold edging pixels, tall plume or crest cube, cape in the kingdom's colours, weapon with gold fittings and a gem pixel." },
}
function M.tierFor(level)
	local t = 1
	for i = 1, #M.TIERS do
		if level >= M.TIERS[i].level then
			t = i
		end
	end
	return t, M.TIERS[t]
end

------------------------------------------------------------------------------------------------------------------------
-- THE WHEEL: centre, three sectors (one a specialisation), four rings; ring 4 = capstone, weapon mastery, ultimate.
------------------------------------------------------------------------------------------------------------------------

M.RING_SIZE = { 3, 4, 5, 3 }
-- nodes of the same sector already owned in lower rings before a ring opens
M.RING_GATE = { 0, 1, 4, 8 }
M.RING_RADIUS = { 0.26, 0.48, 0.70, 0.92 }
M.SECTOR_MARGIN = 0.14 -- radians kept free on each side of a sector

local function S(key, value)
	return { key = key, value = value }
end
-- an ability grant
local function A(key, value, cd, dur, radius, count, unit)
	return { key = key, value = value, cd = cd, dur = dur, radius = radius, count = count, unit = unit }
end
-- an upgrade of an ability the class already grants: the fields add to the grant
local function U(key, f)
	f.key = key
	f.up = true
	f.value = f.value or 0
	return f
end

-- weapon: name, model (the game's weapon builders in rendering/models) or look (what to build), type, reach (px),
-- dmg / period multipliers on the class numbers, mastery = the stat the mastery node adds on top of +15 % damage
local function W(name, model, look, kind, reach, dmg, period, mastery)
	return { name = name, model = model, look = look, type = kind, reach = reach, dmg = dmg or 1, period = period or 1, mastery = mastery }
end

local DEFS = {}

DEFS[1] = {
	id = "knight", name = "Knight", role = "Melee: holds the line in front of the gate.",
	unit = "knight",
	game = { hp = 130, damage = 16, period = 0.8, range = 19, speed = 110 },
	hero = { hp = 130, damage = 16, period = 0.8, range = 19, speed = 110 },
	unlock = { kind = "start" },
	weapon = W("Sword and shield", "g2Sword + pxShield", nil, "slash", 19),
	core = { "Shield arm", S("block", 10) },
	tierLook = { "Kettle helm, kite shield with one banner pattern.", "Closed helm with a short plume, pauldron cubes, shield with an iron rim.", "Great helm with a tall plume, gold-edged plate, cape, engraved blade." },
	specs = {
		{
			id = "guardian", name = "Guardian", fantasy = "A wall with a sword: parries, provokes and covers the men behind him.",
			weapon = W("Sword and pavise", "g2Sword + pxGuardShield", "the guard's tall shield, 12x22x1 planks with an iron rim", "slash", 19, 1, 1, S("block", 10)),
			rings = {
				{ { "Thick plate", S("armor", 6) }, { "Stout heart", S("hp", 8) }, { "Shield wall", A("guard", 50, 20, 4, 0) } },
				{ { "Shield drill", S("block", 8) }, { "Provoke", A("taunt", 0, 25, 4, 5) }, { "Iron skin", S("armor", 6) }, { "Long wall", U("guard", { dur = 2 }) } },
				{ { "Bulwark", S("hp", 10) }, { "Spiked boss", S("thorns", 15) }, { "Loud provoke", U("taunt", { radius = 2, dur = 1 }) }, { "Hold fast", S("regen", 2) }, { "Cover", U("guard", { radius = 3 }) } },
				{ { "Unbreakable", S("armor", 10) }, { "Last bastion", A("ward", 50, 90, 8, 6) } },
			},
		},
		{
			id = "paladin", name = "Paladin", fantasy = "Sacred blows and a small light that mends the wounded around him.",
			weapon = W("Mace", nil, "g2Hammer head shrunk to a flanged cube on a short haft, gold band", "blunt", 18, 1.1, 1.1, S("heal_power", 20)),
			rings = {
				{ { "Holy weight", S("damage", 6) }, { "Devotion", S("hp", 6) }, { "Lay on hands", A("heal", 15, 25, nil, 3) } },
				{ { "Blessed mace", S("vs_big", 15) }, { "Smite", A("smash", 220, 14, 1.5) }, { "Faith", S("heal_power", 15) }, { "Warm light", S("regen", 2) } },
				{ { "Zeal", S("attack_speed", 8) }, { "Heavy smite", U("smash", { value = 60 }) }, { "Wide blessing", U("heal", { radius = 2, value = 5 }) }, { "Aegis", S("armor", 6) }, { "Lantern", S("light", 4) } },
				{ { "Martyr's vow", S("lifesteal", 6) }, { "Consecration", A("sanctuary", 4, 90, 10, 5) } },
			},
		},
		{
			id = "berserker", name = "Berserker", fantasy = "Rage: the lower his health, the harder the axe falls.",
			weapon = W("Two-handed axe", "g2Axe", "the woodcutter's axe at 1.5 scale, double bit, held in both hands, no shield", "slash", 24, 1.45, 1.35, S("cleave", 30)),
			rings = {
				{ { "Fury", S("damage", 8) }, { "Thick blood", S("hp", 6) }, { "Rage", A("rage", 25, 30, 6) } },
				{ { "Blood rush", S("low_hp_damage", 20) }, { "Wide swing", S("cleave", 25) }, { "Whirlwind", A("whirl", 140, 12, nil, 2.5) }, { "Quick hands", S("attack_speed", 8) } },
				{ { "Bloodthirst", S("lifesteal", 6) }, { "Reckless", S("crit", 10) }, { "Storm of iron", U("whirl", { value = 60, radius = 0.5 }) }, { "Long rage", U("rage", { dur = 3, value = 10 }) }, { "Runner", S("speed", 8) } },
				{ { "Deathless", S("low_hp_damage", 30) }, { "Headlong leap", A("charge", 300, 60, nil, 2.5) } },
			},
		},
	},
}

DEFS[2] = {
	id = "archer", name = "Archer", role = "Ranged: thins the horde from the wall.",
	unit = "archer",
	game = { hp = 45, damage = 9, period = 1, range = 160, speed = 100 },
	hero = { hp = 60, damage = 9, period = 1, range = 160, speed = 100 },
	heroNote = "life 45 -> 60: a player archer has no wall of knights in front of him",
	unlock = { kind = "start" },
	weapon = W("Bow", "g2Bow", nil, "arrow", 160),
	core = { "Keen eye", S("range", 5) },
	tierLook = { "Hood and quiver, plain bow.", "Leather bracer and shoulder cube, feathered cap, bow with horn tips.", "Half-cape in the kingdom's colours, gilded quiver, recurved bow with a gold grip." },
	specs = {
		{
			id = "marksman", name = "Marksman", fantasy = "One arrow, one giant: slow, far and deadly.",
			weapon = W("Longbow", "g2Bow", "the bow 1.3 times taller, dark yew pixels", "arrow", 200, 1.3, 1.3, S("crit", 10)),
			rings = {
				{ { "Steady aim", S("damage", 6) }, { "Eagle eye", S("range", 8) }, { "Piercing shot", A("pierce_shot", 250, 10) } },
				{ { "Bodkin heads", S("vs_big", 15) }, { "Keen", S("crit", 8) }, { "Heavy draw", U("pierce_shot", { value = 80, cd = -2 }) }, { "Mark the giant", A("mark", 20, 20, 8) } },
				{ { "Long limbs", S("range", 10) }, { "Deadeye", S("crit", 8) }, { "Calm breath", S("damage", 8) }, { "Hunter's mark", U("mark", { value = 10, dur = 2 }) }, { "Through and through", S("pierce", 1) } },
				{ { "Headhunter", S("vs_big", 25) }, { "Kingslayer", A("smash", 600, 60, 2) } },
			},
		},
		{
			id = "ranger", name = "Ranger", fantasy = "Never still: a short bow, burning arrows and a hail of them.",
			weapon = W("Short bow", "g2Bow", "the bow at 0.85 scale, full quiver on the hip", "arrow", 150, 0.8, 0.65, S("attack_speed", 10)),
			rings = {
				{ { "Quick draw", S("attack_speed", 8) }, { "Light feet", S("speed", 6) }, { "Volley", A("volley", 80, 14, nil, 3) } },
				{ { "Fire arrows", S("burn", 3) }, { "Split arrow", S("pierce", 1) }, { "Thick volley", U("volley", { value = 30, radius = 1 }) }, { "Tumble", A("blink", 4, 12) } },
				{ { "Fletching", S("damage", 8) }, { "Hot tips", S("burn", 3) }, { "Sharp eye", S("crit", 6) }, { "Wind runner", S("speed", 8) }, { "Rapid fire", S("attack_speed", 8) } },
				{ { "Hail", S("pierce", 1) }, { "Arrow storm", A("rage", 60, 75, 8) } },
			},
		},
		{
			id = "hunter", name = "Hunter", fantasy = "Nets, pits and war dogs: the horde arrives slow and bleeding.",
			weapon = W("Hunting bow", "g2Bow", "fur-wrapped grip, green-dyed limbs, a net on the belt", "arrow", 150, 1, 1, S("slow", 20)),
			rings = {
				{ { "Barbed heads", S("slow", 15) }, { "Tracker", S("vs_big", 10) }, { "Net", A("snare", 0, 20, 2.5, 2.5) } },
				{ { "Hamstring", S("slow", 15) }, { "Spike pit", A("trap", 60, 18, nil, nil, 2) }, { "Wide net", U("snare", { radius = 1, dur = 1 }) }, { "Lean", S("hp", 8) } },
				{ { "Skinning knife", S("damage", 6) }, { "More pits", U("trap", { count = 1, value = 20 }) }, { "War dogs", A("squad", 3, 70, 40, nil, nil, "dog") }, { "Pack leader", S("squad_power", 20) }, { "Camouflage", S("armor", 6) } },
				{ { "Apex", S("vs_big", 20) }, { "Pitch field", A("tar", 50, 60, 10, 4) } },
			},
		},
	},
}

DEFS[3] = {
	id = "spearman", name = "Spearman", role = "Long melee: kills brutes and bosses.",
	unit = "spearman",
	game = { hp = 85, damage = 11, period = 1, range = 48, speed = 108 },
	hero = { hp = 85, damage = 11, period = 1, range = 48, speed = 108 },
	unlock = { kind = "start" },
	weapon = W("Spear", "g2Spear", nil, "pierce", 48),
	traits = { vs_big = 60 }, -- SPEAR_BIG 1.6 in the game
	core = { "Braced point", S("vs_big", 10) },
	tierLook = { "Open helm, plain spear.", "Nasal helm, mail collar cube, spear with a pennant in the kingdom's colours.", "Crested helm, breastplate with gold edge, winged spear head." },
	specs = {
		{
			id = "pikeman", name = "Pikeman", fantasy = "The longest point on the wall: nothing big gets close.",
			weapon = W("Pike", "g2Spear", "the spear 1.4 times longer, iron butt cap", "pierce", 64, 1, 1.1, S("vs_big", 20)),
			rings = {
				{ { "Long reach", S("range", 8) }, { "Braced", S("hp", 8) }, { "Impale", A("smash", 200, 12, 1) } },
				{ { "Giant killer", S("vs_big", 20) }, { "Skewer", S("pierce", 1) }, { "Deep thrust", U("smash", { value = 60 }) }, { "Plant feet", S("armor", 6) } },
				{ { "Hedgehog", S("thorns", 20) }, { "Line holder", S("hp", 10) }, { "Longer pike", S("range", 8) }, { "Phalanx", A("guard", 40, 30, 5, 3) }, { "Drill", S("attack_speed", 8) } },
				{ { "Boss breaker", S("vs_big", 30) }, { "Pike wall", A("barricade", 600, 80, 15) } },
			},
		},
		{
			id = "halberdier", name = "Halberdier", fantasy = "The royal guard's weapon: wide sweeps through the pack.",
			weapon = W("Halberd", "g2Halberd", nil, "slash", 37, 1.25, 1.2, S("cleave", 30)),
			rings = {
				{ { "Heavy head", S("damage", 8) }, { "Sweep", S("cleave", 20) }, { "Reaping sweep", A("whirl", 130, 12, nil, 2.5) } },
				{ { "Guard training", S("hp", 8) }, { "Wider arc", S("cleave", 20) }, { "Great sweep", U("whirl", { value = 50, radius = 0.5 }) }, { "Crushing blow", S("crit", 8) } },
				{ { "Plate", S("armor", 8) }, { "Hook", A("snare", 0, 18, 2, 2) }, { "Executioner", S("vs_big", 15) }, { "Momentum", S("attack_speed", 8) }, { "Stalwart", S("regen", 2) } },
				{ { "Royal guard", S("armor", 10) }, { "Reaper's dance", A("rage", 50, 75, 8) } },
			},
		},
		{
			id = "skirmisher", name = "Skirmisher", fantasy = "Throws his javelins, steps back, throws again.",
			weapon = W("Javelins", "g2Spear", "the spear at 0.7 scale, thrown; two spare ones on the back", "pierce", 120, 0.9, 1.1, S("pierce", 1)),
			rings = {
				{ { "Throwing arm", S("range", 8) }, { "Fleet", S("speed", 8) }, { "Javelin volley", A("volley", 90, 14, nil, 2.5) } },
				{ { "Barbed", S("slow", 15) }, { "Sharp tips", S("damage", 8) }, { "Hail", U("volley", { value = 30, radius = 1 }) }, { "Leap back", A("blink", 4, 12) } },
				{ { "Harrier", S("speed", 8) }, { "Run through", S("pierce", 1) }, { "Heavy javelin", A("pierce_shot", 240, 12) }, { "Weak points", S("crit", 8) }, { "Fresh legs", S("attack_speed", 8) } },
				{ { "Hit and run", S("speed", 10) }, { "Thunder spear", A("bomb", 400, 60, nil, 3.5) } },
			},
		},
	},
}

DEFS[4] = {
	id = "bannerman", name = "Bannerman", role = "Support: his banner makes everyone near him fight better.",
	unit = "bannerman",
	game = { hp = 85, damage = 5, period = 1.2, range = 16, speed = 104 },
	hero = { hp = 100, damage = 9, period = 1.2, range = 16, speed = 104 },
	heroNote = "life 85 -> 100 and damage 5 -> 9 (a mace instead of the pole butt)",
	unlock = { kind = "account", level = 5 },
	weapon = W("Banner and mace", "g2Pole", "a small flanged mace in the right hand", "blunt", 16),
	-- the game's cheer: allies within 6 tiles hit 15 % harder and mend 5 life a second within 7; he carries light
	aura = { radius = 6, damage = 15, mend = 5 },
	traits = { light = 5 },
	core = { "Raised colours", S("aura_power", 3) },
	tierLook = { "Tabard, banner of 20 x 40 pixels on a plain pole.", "Mail coif, banner with a fringe row, pole with an iron finial.", "Plumed helm, banner with a gold border row, gilded finial, cape." },
	specs = {
		{
			id = "herald", name = "Herald", fantasy = "The loudest voice of the kingdom: cries, drums and a planted standard.",
			weapon = W("War banner", "g2Pole", "a longer pole with a swallow-tailed cloth (banner-art patterns only)", "blunt", 16, 1, 1, S("aura_power", 5)),
			rings = {
				{ { "Tall banner", S("aura_radius", 15) }, { "Loud voice", S("aura_power", 3) }, { "War cry", A("rally", 20, 45, 8, 8) } },
				{ { "Standard", S("aura_radius", 15) }, { "Fierce cry", U("rally", { value = 10 }) }, { "Long cry", U("rally", { dur = 4 }) }, { "Drummer", A("haste", 20, 40, 6, 8) } },
				{ { "Battle hymn", S("aura_power", 4) }, { "Stirring", S("cooldown", 10) }, { "Wide cry", U("rally", { radius = 3 }) }, { "Quick march", U("haste", { value = 10, dur = 2 }) }, { "Proud", S("hp", 10) } },
				{ { "Warlord", S("aura_power", 5) }, { "Plant the standard", A("banner", 30, 90, 20, 8) } },
			},
		},
		{
			id = "shieldbearer", name = "Shieldbearer", fantasy = "The colours do not fall: an iron banner behind a tower shield.",
			weapon = W("Banner and tower shield", "g2Pole + pxGuardShield", nil, "blunt", 16, 1, 1, S("armor", 8)),
			rings = {
				{ { "Padded", S("armor", 6) }, { "Hardy", S("hp", 10) }, { "Iron banner", A("ward", 30, 60, 8, 8) } },
				{ { "Shield", S("block", 8) }, { "Sturdy", S("hp", 10) }, { "Thick iron", U("ward", { value = 10 }) }, { "Lasting iron", U("ward", { dur = 4 }) } },
				{ { "Rallying point", A("taunt", 0, 25, 4, 5) }, { "Unbowed", S("regen", 3) }, { "Wall of cloth", S("armor", 8) }, { "Stand firm", A("guard", 50, 20, 4, 0) }, { "Second wind", S("respawn", 20) } },
				{ { "Immovable", S("hp", 15) }, { "Hold the line", A("barrier", 30, 90, 8, 8) } },
			},
		},
		{
			id = "torchbearer", name = "Torchbearer", fantasy = "A brazier on a pole: light in the deep night and fire on the zombies.",
			weapon = W("Brazier banner", "g2Pole", "the pole topped with an iron fire basket (3 cubes, glowing), short cloth under it", "fire", 20, 1, 1, S("burn", 4)),
			rings = {
				{ { "Bright flame", S("light", 3) }, { "Cinders", S("burn", 3) }, { "Fire pots", A("bomb", 120, 14, nil, 2.5) } },
				{ { "Beacon", S("light", 3) }, { "Hot coals", S("burn", 3) }, { "Bigger pots", U("bomb", { value = 50, radius = 0.5 }) }, { "Kindle", S("damage", 8) } },
				{ { "Night watch", S("armor", 6) }, { "Warm hearth", A("heal", 12, 30, nil, 5) }, { "Spreading fire", S("cleave", 20) }, { "Flame guard", S("thorns", 15) }, { "Tinder", S("cooldown", 10) } },
				{ { "Pyre", S("burn", 5) }, { "Wall of fire", A("fire", 300, 75, 6, 4) } },
			},
		},
	},
}

DEFS[5] = {
	id = "engineer", name = "Engineer", role = "Builder: traps, ballista posts and repairs under fire.",
	unit = "engineer",
	game = { hp = 50, damage = 2, period = 1.6, range = 12, speed = 110 },
	hero = { hp = 80, damage = 8, period = 1, range = 14, speed = 110 },
	heroNote = "life 50 -> 80 and the hammer 2 a 1.6 s -> 8 a second: the game's engineer does not fight, a player has to",
	unlock = { kind = "account", level = 10 },
	weapon = W("Hammer", "g2Hammer", nil, "blunt", 14),
	core = { "Mend", A("repair", 25, 0) },
	tierLook = { "Leather apron and cap, wooden mallet.", "Tool belt cube, iron cap, goggles pixels on the brow.", "Brass-trimmed apron, backpack frame with rolled plans, hammer with a brass head." },
	specs = {
		{
			id = "sapper", name = "Sapper", fantasy = "Digs the ground in front of the gate into pits, tar and nets.",
			weapon = W("Shovel", "g2Pick", "the pick's haft with a flat spade head", "blunt", 14, 1, 1, S("build_power", 20)),
			rings = {
				{ { "Sharp stakes", A("trap", 60, 12, nil, nil, 3) }, { "Quick hands", S("cooldown", 8) }, { "Deep pits", S("build_power", 15) } },
				{ { "More pits", U("trap", { count = 2 }) }, { "Barbs", U("trap", { value = 30 }) }, { "Tar pool", A("tar", 50, 25, 12, 2.5) }, { "Careful", S("hp", 8) } },
				{ { "Net trap", A("snare", 0, 18, 2, 2.5) }, { "Wide nets", U("snare", { radius = 1 }) }, { "Sticky tar", U("tar", { dur = 4, radius = 0.5 }) }, { "Miner's legs", S("speed", 8) }, { "Tinkerer", S("cooldown", 8) } },
				{ { "Minefield", S("build_power", 25) }, { "Powder kegs", A("bomb", 500, 60, nil, 4) } },
			},
		},
		{
			id = "gunner", name = "Gunner", fantasy = "Sets up his own artillery wherever the wall is thin.",
			weapon = W("Spanner", "g2Hammer", "the hammer recoloured iron with a forked head", "blunt", 14, 1, 1, S("ability_power", 15)),
			rings = {
				{ { "Ballista post", A("turret", 12, 40, 30, nil, 1) }, { "Oiled gears", S("ability_power", 10) }, { "Tool belt", S("hp", 8) } },
				{ { "Heavy bolts", U("turret", { value = 5 }) }, { "Long watch", U("turret", { dur = 15 }) }, { "Spotter", S("range", 10) }, { "Fire pots", A("fire", 150, 20, 4, 2.5) } },
				{ { "Second post", U("turret", { count = 1 }) }, { "Overclock", S("cooldown", 10) }, { "Powder", S("ability_power", 12) }, { "Hotter pots", U("fire", { value = 60 }) }, { "Greek fire", S("burn", 3) } },
				{ { "Master gunner", S("ability_power", 20) }, { "Trebuchet", A("bombard", 300, 80, nil, 3.5, 3) } },
			},
		},
		{
			id = "mason", name = "Mason", fantasy = "Walls that were falling stand again; new ones rise in a breath.",
			weapon = W("Mason's hammer", "g2Hammer", "square stone-grey head, trowel on the belt", "blunt", 14, 1.1, 1, S("build_power", 20)),
			rings = {
				{ { "Fast hands", U("repair", { value = 20 }) }, { "Mortar", S("build_power", 15) }, { "Apron", S("hp", 10) } },
				{ { "Master mender", U("repair", { value = 20 }) }, { "Field wall", A("barricade", 400, 30, 20) }, { "Hard hat", S("armor", 6) }, { "Scaffold", S("speed", 6) } },
				{ { "Bandages", A("heal", 12, 30, nil, 3) }, { "Thick wall", U("barricade", { value = 200 }) }, { "Stone skin", S("armor", 8) }, { "Shore up", A("ward", 25, 50, 8, 5) }, { "Foreman", S("cooldown", 10) } },
				{ { "Architect", S("build_power", 30) }, { "Iron plating", A("barrier", 40, 90, 8, 6) } },
			},
		},
	},
}

DEFS[6] = {
	id = "captain", name = "Captain", role = "Leader: fights with his own squad of soldiers.",
	unit = "captain",
	game = { hp = 230, damage = 22, period = 0.85, range = 20, speed = 108 },
	hero = { hp = 170, damage = 18, period = 0.85, range = 20, speed = 108 },
	heroNote = "life 230 -> 170 and damage 22 -> 18: his squad carries the difference",
	unlock = { kind = "account", level = 15 },
	weapon = W("Sabre", "g2CapSword + pxCaptainShield", nil, "slash", 20),
	-- the game's captain: +25 % damage within 8 tiles; toned to 15 because many players stand together. He carries light.
	aura = { radius = 8, damage = 15 },
	squad = { unit = "knight", size = 2 },
	traits = { light = 4 },
	core = { "Third man", S("squad_size", 1) },
	tierLook = { "Gold-trimmed helm of the game's captain, plain cape.", "Plume cube, gorget, cape with a border row.", "Tall crest, gilded pauldrons, long cape, sabre with a gold guard." },
	specs = {
		{
			id = "commander", name = "Commander", fantasy = "A bigger, harder squad, and one word that sends it on a target.",
			weapon = W("Sabre and shield", "g2CapSword + pxCaptainShield", nil, "slash", 20, 1, 1, S("squad_power", 15)),
			rings = {
				{ { "Extra man", S("squad_size", 1) }, { "Drilled", S("squad_power", 10) }, { "Kill order", A("mark", 20, 20, 8) } },
				{ { "Sergeant", S("squad_size", 1) }, { "Veterans", S("squad_power", 10) }, { "Company colours", S("aura_radius", 15) }, { "That one!", U("mark", { value = 10 }) } },
				{ { "Full squad", S("squad_size", 1) }, { "Iron discipline", S("squad_power", 15) }, { "Forward!", A("haste", 25, 35, 6, 8) }, { "Field promotion", S("aura_power", 4) }, { "Quartermaster", S("respawn", 20) } },
				{ { "Warband", S("squad_size", 2) }, { "Reinforcements", A("squad", 6, 100, 40, nil, nil, "spearman") } },
			},
		},
		{
			id = "duelist", name = "Duelist", fantasy = "Leads from the front with a fast blade: parry, lunge, kill.",
			weapon = W("Rapier", "g2CapSword", "the sabre one pixel thinner and two longer, basket hilt cube, no shield", "pierce", 22, 0.8, 0.8, S("crit", 10)),
			rings = {
				{ { "Fine edge", S("damage", 6) }, { "Footwork", S("speed", 6) }, { "Parry", A("guard", 85, 8, 1.2, 0) } },
				{ { "Riposte", S("thorns", 20) }, { "Lunge", A("charge", 180, 10) }, { "Quick blade", S("attack_speed", 8) }, { "Precise", S("crit", 8) } },
				{ { "Flourish", S("cleave", 20) }, { "Long lunge", U("charge", { value = 60 }) }, { "Killer instinct", S("crit", 8) }, { "Poise", S("armor", 6) }, { "Blade dance", S("attack_speed", 8) } },
				{ { "First blood", S("vs_big", 25) }, { "Duel", A("smash", 500, 50, 2) } },
			},
		},
		{
			id = "tactician", name = "Tactician", fantasy = "A horn and a plan: everyone around him fights as one.",
			weapon = W("Sword and war horn", "g2Sword", "a curved horn (3 cubes, ivory) on the belt, raised to the mouth for abilities", "slash", 19, 1, 1, S("aura_power", 5)),
			rings = {
				{ { "Loud horn", S("aura_radius", 15) }, { "Inspire", S("aura_power", 3) }, { "War horn", A("rally", 20, 45, 8, 8) } },
				{ { "Old hand", S("hp", 10) }, { "Shield order", A("ward", 20, 50, 6, 8) }, { "Long horn", U("rally", { dur = 3 }) }, { "Runner's order", S("cooldown", 8) } },
				{ { "Banner guard", S("armor", 6) }, { "Close ranks", U("ward", { value = 10 }) }, { "Fierce horn", U("rally", { value = 10 }) }, { "Field medic", A("heal", 12, 35, nil, 5) }, { "Strategist", S("cooldown", 10) } },
				{ { "Grand strategist", S("aura_power", 6) }, { "War council", A("banner", 30, 90, 20, 8) } },
			},
		},
	},
}

DEFS[7] = {
	id = "mage", name = "Mage", role = "Area damage: burns, freezes or strikes whole packs.",
	unit = "envoy",
	look = "The envoy's robed body (the closest model). Add: a pointed hat (2 cubes: brim 10x1x10, cone 6x5x6), a staff (1x14x1 with a 3x3x3 crystal cube that glows), a book cube on the belt. Palette: deep robe in the kingdom's colour with a dark hem, the envoy's cream as lining, crystal cyan.",
	game = nil,
	hero = { hp = 55, damage = 14, period = 1.4, range = 140, speed = 100 },
	heroNote = "no unit in the game: an archer's frame with a slower, heavier bolt that bursts",
	unlock = { kind = "account", level = 20 },
	weapon = W("Staff", nil, "1x14x1 dark wood with a 3x3x3 glowing crystal", "arcane", 140),
	traits = { splash = 28 },
	core = { "Attunement", S("ability_power", 10) },
	tierLook = { "Plain robe and a short hat, wooden staff.", "Embroidered hem row, taller hat with a band, crystal in an iron claw.", "Star-patterned robe pixels, gold hat band, floating crystal over a gilded staff, cape." },
	specs = {
		{
			id = "pyromancer", name = "Pyromancer", fantasy = "Fireballs, burning ground and a meteor for the worst nights.",
			weapon = W("Ember staff", nil, "the staff with an orange crystal and a charred top", "fire", 140, 1.1, 1.1, S("burn", 4)),
			rings = {
				{ { "Kindling", S("damage", 6) }, { "Embers", S("burn", 3) }, { "Fireball", A("fire", 120, 10, 3, 2.5) } },
				{ { "Scorch", S("burn", 3) }, { "Wide flames", S("splash", 10) }, { "Bigger blast", U("fire", { value = 40, radius = 0.5 }) }, { "Focus", S("cooldown", 8) } },
				{ { "Heat haze", S("armor", 6) }, { "Wildfire", S("cleave", 25) }, { "Inferno", S("ability_power", 15) }, { "Long burn", U("fire", { dur = 2 }) }, { "Fire breath", A("breath", 40, 20, 3, 2) } },
				{ { "Living flame", S("ability_power", 20) }, { "Meteor", A("bombard", 350, 90, nil, 4, 3) } },
			},
		},
		{
			id = "cryomancer", name = "Cryomancer", fantasy = "Nothing reaches the wall at more than a crawl.",
			weapon = W("Frost staff", nil, "the staff with a pale blue crystal and white rime pixels", "frost", 140, 0.9, 1, S("slow", 20)),
			rings = {
				{ { "Chill", S("slow", 15) }, { "Ice skin", S("armor", 6) }, { "Frost nova", A("frost", 60, 16, 2.5, 3.5) } },
				{ { "Rime", S("slow", 15) }, { "Ice shards", S("pierce", 1) }, { "Deep cold", U("frost", { dur = 1, value = 30 }) }, { "Frozen heart", S("hp", 10) } },
				{ { "Brittle", S("damage", 8) }, { "Ice wall", A("barricade", 350, 30, 10) }, { "Wide nova", U("frost", { radius = 1 }) }, { "Glacier", S("cooldown", 10) }, { "Blink", A("blink", 5, 14) } },
				{ { "Absolute zero", S("ability_power", 20) }, { "Blizzard", A("tar", 70, 90, 10, 5) } },
			},
		},
		{
			id = "stormcaller", name = "Stormcaller", fantasy = "Lightning that jumps from zombie to zombie, faster and faster.",
			weapon = W("Storm rod", nil, "a shorter iron rod with a forked top and a yellow spark cube", "storm", 150, 1, 0.9, S("crit", 10)),
			rings = {
				{ { "Static", S("crit", 8) }, { "Quick cast", S("attack_speed", 8) }, { "Chain lightning", A("storm", 150, 10, nil, nil, 4) } },
				{ { "Surge", S("damage", 8) }, { "Far sight", S("range", 10) }, { "Forked", U("storm", { count = 2 }) }, { "High voltage", U("storm", { value = 50 }) } },
				{ { "Overcharge", S("crit", 8) }, { "Wind step", S("speed", 8) }, { "Thunderclap", A("whirl", 160, 14, nil, 3) }, { "Tempest", S("attack_speed", 8) }, { "Conduit", S("cooldown", 10) } },
				{ { "Eye of the storm", S("ability_power", 20) }, { "Storm's fury", A("rage", 60, 80, 8) } },
			},
		},
	},
}

DEFS[8] = {
	id = "priest", name = "Priest", role = "Healer: keeps the others standing and raises the fallen.",
	unit = "envoy",
	look = "The envoy's robed body (the closest model). Add: a hood or mitre cube (8x4x8), a book in the left hand (6x8x2, gold cross pixel on the cover), a stole (two 2x10 pixel strips on the chest). Palette: white robe, stole and hem in the kingdom's colour, gold pixels.",
	game = nil,
	hero = { hp = 70, damage = 6, period = 1.2, range = 120, speed = 100 },
	heroNote = "no unit in the game: a weak holy bolt, his worth is in the heal of the centre node",
	unlock = { kind = "account", level = 25 },
	weapon = W("Prayer book", nil, "6x8x2 book in the left hand, the right hand casts", "holy", 120),
	core = { "Prayer", A("heal", 15, 12, nil, 4) },
	tierLook = { "White robe and hood, plain book.", "Stole with a pattern row, mitre, book with iron corners.", "Gold-edged vestments, tall mitre with a gem pixel, glowing book, cape." },
	specs = {
		{
			id = "cleric", name = "Cleric", fantasy = "The pure healer: no one falls near him, and the fallen stand up again.",
			weapon = W("Prayer book", nil, "the book open, pages glowing warm white", "holy", 120, 1, 1, S("heal_power", 20)),
			rings = {
				{ { "Gentle hands", S("heal_power", 12) }, { "Wide prayer", U("heal", { radius = 1.5 }) }, { "Mending word", U("heal", { value = 6 }) } },
				{ { "Pure heart", S("heal_power", 12) }, { "Quick prayer", U("heal", { cd = -3 }) }, { "Renewal", A("sanctuary", 3, 30, 8, 4) }, { "Charity", S("regen", 2) } },
				{ { "Halo", S("light", 4) }, { "Devout", S("cooldown", 10) }, { "Long renewal", U("sanctuary", { dur = 4 }) }, { "Shield of faith", A("barrier", 20, 30, 6, 5) }, { "Thick shield", U("barrier", { value = 10 }) } },
				{ { "Saint", S("heal_power", 25) }, { "Resurrection", A("revive", 50, 120, nil, 6) } },
			},
		},
		{
			id = "exorcist", name = "Exorcist", fantasy = "Turns his faith on the zombies: smites, banishes and burns them.",
			weapon = W("Censer", nil, "a 3x3x3 brass cube on a 6-pixel chain, glowing, swung", "holy", 120, 1.6, 1, S("vs_big", 20)),
			rings = {
				{ { "Holy fire", S("damage", 8) }, { "Zeal", S("attack_speed", 8) }, { "Smite", A("smash", 220, 12, 1.5) } },
				{ { "Burning censer", S("burn", 3) }, { "Wrath", S("crit", 8) }, { "Heavy smite", U("smash", { value = 70 }) }, { "Banish", A("roar", 40, 25, 4, 5) } },
				{ { "Incense", S("burn", 3) }, { "Judgement", S("vs_big", 20) }, { "Purge", A("whirl", 150, 14, nil, 3) }, { "Long banishment", U("roar", { dur = 2, radius = 1 }) }, { "Fervour", S("damage", 8) } },
				{ { "Scourge of the dead", S("damage", 12) }, { "Holy fire", A("fire", 300, 80, 6, 4) } },
			},
		},
		{
			id = "chaplain", name = "Chaplain", fantasy = "Blessings before the charge: harder blows, thicker skins, faster feet.",
			weapon = W("Reliquary staff", nil, "a 1x12x1 pole with a small gold box (3x4x3) and a lantern pixel at the top", "holy", 120, 1, 1, S("cooldown", 10)),
			rings = {
				{ { "Blessing", A("rally", 15, 40, 8, 6) }, { "Calm", S("hp", 10) }, { "Litany", S("cooldown", 8) } },
				{ { "Strong blessing", U("rally", { value = 8 }) }, { "Vestments", S("armor", 6) }, { "Guardian prayer", A("ward", 20, 45, 6, 6) }, { "Pilgrim", S("speed", 8) } },
				{ { "Long blessing", U("rally", { dur = 4 }) }, { "Lantern", S("light", 4) }, { "Deep prayer", U("ward", { value = 10 }) }, { "Swift feet", A("haste", 20, 40, 6, 6) }, { "Vigil", S("regen", 3) } },
				{ { "Beacon of hope", S("respawn", 30) }, { "Relic", A("banner", 25, 90, 20, 8) } },
			},
		},
	},
}

DEFS[9] = {
	id = "king", name = "King", role = "The crown itself: royal skills, a guard of halberdiers, the widest aura.",
	unit = "king",
	game = { hp = 950, damage = 44, period = 0.9, range = 23, speed = 100 },
	hero = { hp = 340, damage = 22, period = 0.9, range = 23, speed = 100 },
	heroNote = "life 950 -> 340 and damage 44 -> 22: a level-30 King with his wheel comes close to the game's King (950 life, 44 damage), a pass must not buy a god",
	unlock = { kind = "gamepass", key = "king" },
	weapon = W("Royal sword", "g2RoyalSword", nil, "slash", 23),
	-- the game's King: +35 % damage within 10 tiles; starts at 20, the wheel brings it back. He carries light.
	aura = { radius = 10, damage = 20 },
	squad = { unit = "guard", size = 2 },
	traits = { light = 5 },
	core = { "War cry", A("rally", 20, 45, 8, 10) },
	tierLook = { "The game's King: crown, mantle, royal sword.", "The boss-gear look of the game: gold and red breastplate, dark mail skirt.", "Purple stones on the crown, long ermine-edged mantle, sword with a jewelled guard." },
	specs = {
		{
			id = "warlord", name = "Warlord", fantasy = "The King in the front rank: cry, charge and a blade that breaks bosses.",
			weapon = W("Royal sword and shield", "g2RoyalSword + pxShield", nil, "slash", 23, 1, 1, S("crit", 10)),
			rings = {
				{ { "Long cry", U("rally", { dur = 4 }) }, { "Royal edge", S("damage", 6) }, { "Royal charge", A("charge", 180, 35, nil, 3) } },
				{ { "Fierce cry", U("rally", { value = 15 }) }, { "Boss breaker", S("vs_big", 20) }, { "Heavy charge", U("charge", { value = 60 }) }, { "Parry", A("guard", 85, 8, 1.2, 0) } },
				{ { "Wide cry", U("rally", { radius = 5 }) }, { "Warlord", S("cooldown", 10) }, { "Royal plate", S("armor", 8) }, { "King's wrath", S("crit", 8) }, { "Long stride", S("speed", 8) } },
				{ { "Conqueror", S("damage", 12) }, { "King's strike", A("whirl", 300, 60, nil, 4) } },
			},
		},
		{
			id = "protector", name = "Protector", fantasy = "The father of the bastion: heals his men, hardens them, raises ramparts.",
			weapon = W("Royal sceptre", nil, "a gold mace: 1x10x1 haft, flanged 3x3x3 head, a purple stone on top", "blunt", 20, 1.05, 1.1, S("heal_power", 20)),
			rings = {
				{ { "Royal heal", A("heal", 33, 55, nil, 10) }, { "Crown's weight", S("hp", 8) }, { "Royal mail", S("armor", 6) } },
				{ { "Kind king", U("heal", { cd = -10 }) }, { "Iron banner", A("ward", 30, 60, 8, 10) }, { "Thick banner", U("ward", { dur = 4 }) }, { "Long reign", S("regen", 3) } },
				{ { "Healer king", S("heal_power", 15) }, { "Beloved", S("aura_radius", 15) }, { "Rampart", A("barricade", 600, 75, 20) }, { "High walls", U("barricade", { value = 300 }) }, { "Stone crown", S("armor", 8) } },
				{ { "Undying", S("hp", 15) }, { "Crown's aegis", A("barrier", 30, 100, 8, 10) } },
			},
		},
		{
			id = "sovereign", name = "Sovereign", fantasy = "Rules from the middle of his guard and calls the people to arms.",
			weapon = W("Sword of state", "g2RoyalSword", "the royal sword 1.2 times longer with a pennant in the kingdom's colours under the guard", "slash", 26, 1.1, 1.15, S("squad_power", 15)),
			rings = {
				{ { "Third guard", S("squad_size", 1) }, { "Guard drill", S("squad_power", 10) }, { "Royal presence", S("aura_power", 4) } },
				{ { "Fourth guard", S("squad_size", 1) }, { "Halberd school", S("squad_power", 10) }, { "Royal order", A("mark", 20, 20, 8) }, { "Court", S("aura_radius", 15) } },
				{ { "Call to arms", A("squad", 6, 90, 60, nil, nil, "spearman") }, { "Bigger levy", U("squad", { value = 3 }) }, { "Majesty", S("aura_power", 5) }, { "Elite guard", S("squad_power", 15) }, { "Herald", S("respawn", 20) } },
				{ { "Royal host", S("squad_size", 1) }, { "Royal decree", A("banner", 35, 100, 20, 10) } },
			},
		},
	},
}

DEFS[10] = {
	id = "dragon", name = "Dragon", role = "Flies over the wall and burns the horde from above.",
	unit = "dragon",
	look = "The dragon of the game's rider role (NaranxiaDragon), flown by the player himself, no rider.",
	game = { hp = 220, damage = 85, period = 1, range = 720, speed = nil },
	hero = { hp = 220, damage = 12, period = 0.5, range = 200, speed = 150 },
	heroNote = "life 220 is the game's; the game's breath (85 a second, 18 tiles away) is the whole power of a co-op partner: here a fire spit of 24 a second at 5 tiles, the breath is an ability",
	unlock = { kind = "gamepass", key = "dragon" },
	weapon = W("Fire spit", nil, "small fireball from the mouth", "fire", 200),
	flies = true,
	traits = { splash = 30, light = 4 },
	core = { "Fire breath", A("breath", 40, 12, 4, 2.6) },
	tierLook = { "Young dragon: the game's model at 0.8 scale, short horns.", "Grown: full scale, longer horns and tail spikes (2 cubes each), belly plates in the kingdom's colour.", "Elder: 1.15 scale, crown of horns, wing edges and back ridge in gold pixels, glowing throat." },
	specs = {
		{
			id = "inferno", name = "Inferno", fantasy = "A furnace with wings: hotter breath, fireballs, rain of fire.",
			weapon = W("Flame gland", nil, "glowing orange throat and chest pixels, smoke from the nostrils", "fire", 200, 1.1, 1, S("burn", 5)),
			rings = {
				{ { "Hot breath", U("breath", { value = 10 }) }, { "Long breath", U("breath", { dur = 1 }) }, { "Fireball", A("fire", 70, 6, 2, 2.6) } },
				{ { "Deep lungs", U("breath", { cd = -2 }) }, { "Wide cone", U("breath", { radius = 0.5 }) }, { "Big fireball", U("fire", { value = 30, radius = 0.4 }) }, { "Searing", S("burn", 3) } },
				{ { "Scales", S("hp", 10) }, { "Furnace", S("ability_power", 15) }, { "Twin fireballs", U("fire", { cd = -1.5 }) }, { "Molten", S("burn", 4) }, { "Ash cloud", A("tar", 40, 25, 6, 3) } },
				{ { "Firestorm", S("ability_power", 20) }, { "Rain of fire", A("bombard", 250, 90, nil, 3.5, 4) } },
			},
		},
		{
			id = "ravager", name = "Ravager", fantasy = "Lands in the middle of them: talons, tail and teeth.",
			weapon = W("Talons", nil, "longer claw cubes in bone white, bite animation; fights on the ground", "slash", 26, 1.1, 1, S("lifesteal", 8)),
			rings = {
				{ { "Sharp talons", S("damage", 8) }, { "Thick hide", S("armor", 6) }, { "Dive", A("charge", 250, 14, nil, 3) } },
				{ { "Rend", S("cleave", 25) }, { "Growth", S("hp", 10) }, { "Hard dive", U("charge", { value = 80 }) }, { "Tail sweep", A("whirl", 150, 12, nil, 3.5) } },
				{ { "Bone crusher", S("vs_big", 25) }, { "Bloodscent", S("lifesteal", 6) }, { "Great growth", S("hp", 10) }, { "Wide tail", U("whirl", { radius = 1, value = 40 }) }, { "Predator", S("crit", 8) } },
				{ { "Apex predator", S("damage", 12) }, { "Devour", A("smash", 700, 60, 2) } },
			},
		},
		{
			id = "stormwing", name = "Stormwing", fantasy = "Its roar stops the horde, its wings carry the whole army.",
			weapon = W("Storm breath", nil, "pale blue throat pixels, sparks along the wing edges", "storm", 200, 1, 1, S("cooldown", 10)),
			rings = {
				{ { "Roar", A("roar", 65, 18, 5, 8) }, { "Swift wings", S("speed", 10) }, { "Keen eyes", S("range", 10) } },
				{ { "Deafening", U("roar", { dur = 2 }) }, { "Thick scales", S("armor", 6) }, { "Wing gust", A("snare", 0, 14, 1.5, 3) }, { "Tailwind", A("haste", 20, 40, 6, 8) } },
				{ { "Wide roar", U("roar", { radius = 3 }) }, { "Mending scales", S("regen", 3) }, { "Storm bolt", A("storm", 120, 10, nil, nil, 4) }, { "Thunderhead", U("storm", { count = 2, value = 30 }) }, { "Sky lord", S("speed", 8) } },
				{ { "Tempest wings", S("cooldown", 12) }, { "Dragon's call", A("rally", 30, 90, 10, 10) } },
			},
		},
	},
}

------------------------------------------------------------------------------------------------------------------------
-- BUILD: turn the definitions into M.CLASSES with flat node tables
------------------------------------------------------------------------------------------------------------------------

local function num(n)
	if n == math.floor(n) then
		return string.format("%d", n)
	end
	return string.format("%.1f", n)
end

-- the sentence of a stat effect
local function statText(e)
	local st = M.STATS[e.key]
	return (string.gsub(string.format(st.fmt, num(e.value)), "^%l", string.upper)) .. "."
end
-- the sentence of an ability grant
local function grantText(e)
	local ab = M.ABILITIES[e.key]
	local s = (ab.textR and (e.radius or 0) > 0) and ab.textR or ab.text
	s = string.gsub(s, "{v}", num(e.value or 0))
	s = string.gsub(s, "{dur}", num(e.dur or 0))
	s = string.gsub(s, "{r}", num(e.radius or 0))
	s = string.gsub(s, "{n}", num(e.count or 1))
	s = string.gsub(s, "{unit}", e.unit or "soldier")
	if e.cd and e.cd > 0 then
		s = s .. " " .. num(e.cd) .. " s cooldown."
	end
	return s
end
-- the sentence of an upgrade: what it adds to the ability named `of`
local function upText(e, of)
	local parts = {}
	if e.value and e.value ~= 0 then
		local unit = M.ABILITIES[e.key].unit
		local suffix = (unit == "flat" or unit == "count" or unit == "tiles") and "" or "%"
		table.insert(parts, "+" .. num(e.value) .. suffix)
	end
	if e.dur then
		table.insert(parts, "+" .. num(e.dur) .. " s")
	end
	if e.radius then
		table.insert(parts, "+" .. num(e.radius) .. " tiles wide")
	end
	if e.count then
		table.insert(parts, "+" .. num(e.count) .. " more")
	end
	if e.cd then
		table.insert(parts, num(e.cd) .. " s cooldown")
	end
	return of .. ": " .. table.concat(parts, ", ") .. "."
end

local function buildClass(def)
	local c = {
		id = def.id, name = def.name, role = def.role, unit = def.unit, look = def.look,
		game = def.game, base = def.hero, baseNote = def.heroNote, unlock = def.unlock,
		weapon = def.weapon, traits = def.traits or {}, aura = def.aura, squad = def.squad, flies = def.flies or false,
		tierLook = def.tierLook, specs = {}, specOrder = {}, nodes = {}, order = {}, core = def.id .. ".core",
	}
	local grants = {} -- ability key -> id of the node that grants it
	local function add(node)
		c.nodes[node.id] = node
		table.insert(c.order, node.id)
		local e = node.effect
		if M.ABILITIES[e.key] and not e.up then
			grants[e.key] = node.id
			node.text = grantText(e)
		elseif M.ABILITIES[e.key] then
			local g = grants[e.key]
			node.needs = { g }
			node.text = upText(e, g and c.nodes[g].name or e.key)
		elseif e.key == "mastery" then
			local w = c.specs[node.spec].weapon
			node.text = "+" .. num(e.value) .. "% damage with the " .. string.lower(w.name) .. ". " .. statText(w.mastery) .. " Only one mastery can be held."
		else
			node.text = statText(e)
		end
	end
	add({ id = c.core, spec = "core", ring = 0, slot = 1, name = def.core[1], cost = 1, needs = {}, effect = def.core[2] })
	for si = 1, #def.specs do
		local sd = def.specs[si]
		local spec = { id = sd.id, name = sd.name, fantasy = sd.fantasy, weapon = sd.weapon, index = si, nodes = {} }
		c.specs[sd.id] = spec
		c.specOrder[si] = sd.id
		for ring = 1, 4 do
			local row = {}
			for i = 1, #sd.rings[ring] do
				row[i] = sd.rings[ring][i]
			end
			if ring == 4 then
				-- ring 4: capstone, weapon mastery, ultimate
				table.insert(row, 2, { sd.weapon.name .. " mastery", S("mastery", M.MASTERY_VALUE) })
			end
			local prev = ring > 1 and M.RING_SIZE[ring - 1] or 1
			for slot = 1, #row do
				local id = def.id .. "." .. sd.id .. "." .. ring .. slot
				local needs
				if ring == 1 then
					needs = { c.core }
				elseif ring == 4 then
					-- the mastery hangs under the middle of ring 3; capstone and ultimate under the mastery
					needs = { def.id .. "." .. sd.id .. "." .. (slot == 2 and "33" or "42") }
				else
					needs = { def.id .. "." .. sd.id .. "." .. (ring - 1) .. math.ceil(slot * prev / #row) }
				end
				local node = { id = id, spec = sd.id, ring = ring, slot = slot, name = row[slot][1], cost = 1, needs = needs, effect = row[slot][2] }
				if ring == 4 and slot == 2 then
					node.mastery = true
				elseif ring == 4 and slot == 3 then
					node.ultimate = true
				end
				add(node)
				table.insert(spec.nodes, id)
			end
		end
	end
	return c
end

M.CLASSES = {}
M.ORDER = {}
for i = 1, #DEFS do
	M.CLASSES[DEFS[i].id] = buildClass(DEFS[i])
	M.ORDER[i] = DEFS[i].id
end

-- account level = the sum of the levels of every class the player has (a class never played counts 0)
function M.accountLevel(levels)
	local sum = 0
	for i = 1, #M.ORDER do
		local lv = levels and levels[M.ORDER[i]] or 0
		sum = sum + math.max(0, math.min(M.MAX_LEVEL, math.floor(lv)))
	end
	return sum
end
-- the account levels that open a class, in order
M.ACCOUNT_UNLOCKS = {}
for i = 1, #M.ORDER do
	local c = M.CLASSES[M.ORDER[i]]
	if c.unlock.kind == "account" then
		table.insert(M.ACCOUNT_UNLOCKS, { level = c.unlock.level, class = c.id })
	end
end

------------------------------------------------------------------------------------------------------------------------
-- PURE HELPERS
------------------------------------------------------------------------------------------------------------------------

-- may this player use the class? ownsPass: true / false, or a table { king = true, ... } keyed like GAMEPASS.
-- In Studio every gamepass class is open (tests); outside, a pass id of 0 keeps it locked. Returns ok, reason.
function M.unlocked(classId, accountLevel, ownsPass, inStudio)
	local c = M.CLASSES[classId]
	if not c then
		return false, "unknown"
	end
	local u = c.unlock
	if u.kind == "start" then
		return true, "start"
	elseif u.kind == "account" then
		if (accountLevel or 0) >= u.level then
			return true, "account"
		end
		return false, "account"
	end
	if inStudio then
		return true, "studio"
	end
	if (M.GAMEPASS[u.key] or 0) == 0 then
		return false, "nopass"
	end
	local owns = ownsPass
	if type(ownsPass) == "table" then
		owns = ownsPass[u.key]
	end
	if owns then
		return true, "gamepass"
	end
	return false, "gamepass"
end

-- how many nodes of a set are taken, in all and per sector
function M.pointsSpent(classId, taken)
	local c = M.CLASSES[classId]
	local n, per = 0, {}
	if not c or not taken then
		return 0, per
	end
	for i = 1, #c.order do
		local node = c.nodes[c.order[i]]
		if taken[node.id] then
			n = n + node.cost
			per[node.spec] = (per[node.spec] or 0) + 1
		end
	end
	return n, per
end

-- can the node be taken now? Returns ok, reason ("unknown", "taken", "points", "needs", "ring", "mastery").
-- Rules: every id of `needs` owned; RING_GATE nodes of the same sector owned in lower rings; one weapon mastery per wheel.
function M.canTake(classId, taken, nodeId, pointsLeft)
	local c = M.CLASSES[classId]
	local node = c and c.nodes[nodeId]
	if not node then
		return false, "unknown"
	end
	taken = taken or {}
	if taken[nodeId] then
		return false, "taken"
	end
	if (pointsLeft or 0) < node.cost then
		return false, "points"
	end
	for i = 1, #node.needs do
		if not taken[node.needs[i]] then
			return false, "needs"
		end
	end
	if node.ring >= 2 then
		local below = 0
		local ids = c.specs[node.spec].nodes
		for i = 1, #ids do
			if taken[ids[i]] and c.nodes[ids[i]].ring < node.ring then
				below = below + 1
			end
		end
		if below < M.RING_GATE[node.ring] then
			return false, "ring"
		end
	end
	if node.mastery then
		for i = 1, #c.specOrder do
			local other = c.id .. "." .. c.specOrder[i] .. ".42"
			if other ~= nodeId and taken[other] then
				return false, "mastery"
			end
		end
	end
	return true, "ok"
end

-- is a whole saved set legal at this level? (the server checks a profile with it). Returns ok, reason, bad node id.
function M.validBuild(classId, level, taken)
	local c = M.CLASSES[classId]
	if not c then
		return false, "unknown"
	end
	for id in pairs(taken or {}) do
		if not c.nodes[id] then
			return false, "unknown", id
		end
	end
	local left = M.pointsFor(level)
	local have = {}
	-- replay the set in any order that works: keep taking what can be taken until nothing is left or nothing moves
	local todo = 0
	for _ in pairs(taken or {}) do
		todo = todo + 1
	end
	local moved = true
	local why, bad = "ok", nil
	while todo > 0 and moved do
		moved = false
		for i = 1, #c.order do
			local id = c.order[i]
			if taken[id] and not have[id] then
				local ok, reason = M.canTake(classId, have, id, left)
				if ok then
					have[id] = true
					left = left - c.nodes[id].cost
					todo = todo - 1
					moved = true
				else
					why, bad = reason, id
				end
			end
		end
	end
	if todo > 0 then
		return false, why, bad
	end
	return true, "ok"
end

-- the sector the build belongs to: the one whose mastery is held, else the one with the most nodes (3 at least; a tie
-- goes to the first sector). nil = no specialisation yet, the class weapon is carried.
function M.mainSpec(classId, taken)
	local c = M.CLASSES[classId]
	if not c or not taken then
		return nil
	end
	local best, bestN = nil, 2
	for i = 1, #c.specOrder do
		local sid = c.specOrder[i]
		if taken[c.id .. "." .. sid .. ".42"] then
			return sid
		end
		local n = 0
		local ids = c.specs[sid].nodes
		for j = 1, #ids do
			if taken[ids[j]] then
				n = n + 1
			end
		end
		if n > bestN then
			best, bestN = sid, n
		end
	end
	return best
end

-- the final numbers of a hero. Returns a new table:
--   hp, damage, period, range, speed, dps (critical hits counted), and every stat key of M.STATS with its capped total;
--   level, tier (1..3), spec (main sector or nil), weapon (the table carried), flies,
--   abilities = { key = { value, cd, dur, radius, count, unit, node } } with ability_power / heal_power / build_power,
--     the level (flat damage) and the cooldown stat already applied,
--   aura = { radius (tiles), damage (%), mend } or nil, squad = { unit, size, power (%) } or nil.
function M.statsFor(classId, level, taken)
	local c = M.CLASSES[classId]
	if not c then
		return nil
	end
	level = math.max(1, math.min(M.MAX_LEVEL, math.floor(level or 1)))
	taken = taken or {}
	local tot = {}
	for key in pairs(M.STATS) do
		tot[key] = c.traits[key] or 0
	end
	local spec = M.mainSpec(classId, taken)
	local weapon = spec and c.specs[spec].weapon or c.weapon
	local abil = {}
	-- grants first (c.order puts a grant before its upgrades), fields of upgrades add
	for i = 1, #c.order do
		local node = c.nodes[c.order[i]]
		if taken[node.id] then
			local e = node.effect
			if M.STATS[e.key] then
				if e.key == "mastery" then
					-- the mastery only counts with its own weapon in hand
					if node.spec == spec then
						tot.mastery = tot.mastery + e.value
						local m = weapon.mastery
						if m then
							tot[m.key] = tot[m.key] + m.value
						end
					end
				else
					tot[e.key] = tot[e.key] + e.value
				end
			elseif not e.up then
				abil[e.key] = { value = e.value or 0, cd = e.cd or 0, dur = e.dur or 0, radius = e.radius or 0, count = e.count or 1, unit = e.unit, node = node.id }
			elseif abil[e.key] then
				local a = abil[e.key]
				a.value = a.value + (e.value or 0)
				a.cd = a.cd + (e.cd or 0)
				a.dur = a.dur + (e.dur or 0)
				a.radius = a.radius + (e.radius or 0)
				a.count = a.count + (e.count or 0)
			end
		end
	end
	for key, st in pairs(M.STATS) do
		if st.cap and tot[key] > st.cap then
			tot[key] = st.cap
		end
	end
	local hpLv = 1 + M.HP_PER_LEVEL * (level - 1)
	local dmgLv = 1 + M.DAMAGE_PER_LEVEL * (level - 1)
	local b = c.base
	local out = {}
	for key, v in pairs(tot) do
		out[key] = v
	end
	out.level = level
	out.tier = M.tierFor(level)
	out.spec = spec
	out.weapon = weapon
	out.flies = c.flies
	out.hp = b.hp * hpLv * (1 + tot.hp / 100)
	out.damage = b.damage * dmgLv * weapon.dmg * (1 + (tot.damage + tot.mastery) / 100)
	out.period = b.period * weapon.period / (1 + tot.attack_speed / 100)
	out.range = weapon.reach * (1 + tot.range / 100)
	out.speed = b.speed * (1 + tot.speed / 100)
	out.dps = out.damage / out.period * (1 + tot.crit / 100)
	for key, a in pairs(abil) do
		local def = M.ABILITIES[key]
		if def.scale == "power" then
			a.value = a.value * (1 + tot.ability_power / 100) * (def.unit == "flat" and dmgLv or 1)
		elseif def.scale == "heal" then
			a.value = a.value * (1 + tot.heal_power / 100)
		elseif def.scale == "craft" then
			a.value = a.value * (1 + tot.build_power / 100) * dmgLv
		end
		a.cd = math.max(0, a.cd) * (1 - tot.cooldown / 100)
	end
	out.abilities = abil
	if c.aura then
		-- auras never stack: on each ally only the strongest one counts, as in the game
		out.aura = { radius = c.aura.radius * (1 + tot.aura_radius / 100), damage = c.aura.damage + tot.aura_power, mend = c.aura.mend or 0 }
	end
	if c.squad then
		out.squad = { unit = c.squad.unit, size = c.squad.size + tot.squad_size, power = tot.squad_power }
	end
	return out
end

-- hd-quality4: the health a hero of this class really has in the battle (st = M.statsFor(...)): what the life bar shows.
-- The Dragon class follows the rider's rule with the wheel's health nodes on top (NaranxiaHeroKit.dragon: hpW).
function M.heroLife(classId, st)
	if not st then
		return 0
	end
	local c = M.CLASSES[classId]
	if c and c.flies then
		local plain = c.base.hp * (1 + M.HP_PER_LEVEL * (st.level - 1))
		return math.floor((M.DRAGON_LIFE.base + M.DRAGON_LIFE.perLevel * (st.level - 1)) * M.HERO_LIFE * (plain > 0 and st.hp / plain or 1))
	end
	return math.floor(st.hp * M.HERO_LIFE + 0.5)
end

-- where each node sits on the round UI: { [id] = { r = 0..1, a = radians, x, y, ring, spec } }.
-- Sector 1 points up, sectors run clockwise on a screen (y down): a = -pi/2 is the top; x = r cos a, y = r sin a.
function M.wheelLayout(classId)
	local c = M.CLASSES[classId]
	if not c then
		return nil
	end
	local out = {}
	local sector = 2 * math.pi / 3
	local span = sector - 2 * M.SECTOR_MARGIN
	for i = 1, #c.order do
		local node = c.nodes[c.order[i]]
		local r, a = 0, -math.pi / 2
		if node.ring > 0 then
			local n = M.RING_SIZE[node.ring]
			local mid = -math.pi / 2 + (c.specs[node.spec].index - 1) * sector
			r = M.RING_RADIUS[node.ring]
			a = mid + (node.slot - (n + 1) / 2) * span / n
		end
		out[node.id] = { r = r, a = a, x = r * math.cos(a), y = r * math.sin(a), ring = node.ring, spec = node.spec }
	end
	return out
end

-- the angles of a sector (for the UI to draw its wedge and its name): from, to, mid in radians
function M.sectorArc(classId, specId)
	local c = M.CLASSES[classId]
	local s = c and c.specs[specId]
	if not s then
		return nil
	end
	local sector = 2 * math.pi / 3
	local mid = -math.pi / 2 + (s.index - 1) * sector
	return mid - sector / 2, mid + sector / 2, mid
end

return M
