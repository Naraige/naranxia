-- RPLooks: what a character may look like at creation (doc: L'écran de création) and how a saved look becomes the RPChar description.
-- Shared by the server (validation) and the clients (creator, dressing every character).
local L = {}
local function hx(h) return Color3.fromHex(h) end

L.SKIN = { "f3d6c2", "ecc8ab", "e0b48f", "d4a37c", "c68e64", "b87a52", "a66a44", "8f5838", "7a482c", "653a22", "4f2c19", "3c2113" }
L.HAIR = { "1e1410", "3a2416", "5a3a22", "7a5232", "a06a3a", "c8a060", "e2c890", "b8b4ac", "eeeae2", "8a2a1a", "b0482a", "2a4aa8", "6a2c8a", "2f7a3a" }
L.EYES = { "3a5a8a", "2f6a3a", "5a3a22", "2a2a2a", "6a7a8a", "8a6a2a" }
L.HAIRSTYLE = {
	{ "short", "Short" }, { "bob", "Bob" }, { "long", "Long" }, { "braid", "Braid" }, { "ponytail", "Ponytail" },
	{ "bun", "Bun" }, { "volume", "Curls" }, { "tonsure", "Tonsure" }, { "bald", "Shaved" },
}
L.BEARD = { { "none", "None" }, { "stubble", "Stubble" }, { "short", "Short" }, { "full", "Full" }, { "long", "Long" }, { "mustache", "Moustache" }, { "goatee", "Goatee" } }
L.PAINT = { "2c4aa0", "a3232d", "2f6e34" }
-- starting outfits (doc: servant, squire, traveller); the shirt colour is the player's choice
L.OUTFIT = {
	servant = { name = "Servant", shirt = "8a6a4a", trim = "c8b890", pants = "4a3a2a", boots = "3a2a20", belt = "3a2a1a", style = "plain" },
	squire = { name = "Squire", shirt = "5a5a60", trim = "c9a227", pants = "4a4a50", boots = "2a2420", belt = "3a2a1a", style = "doublet", tabard = true },
	traveller = { name = "Traveller", shirt = "6a5a3a", trim = "8a7048", pants = "5a4a3a", boots = "4a3020", belt = "4a3020", style = "plain", hood = true, cape = "5a4a2a" },
}
-- job outfits (doc: Catalogue des tenues, "Métier": given when the job is taken, kept after): the blacksmith's sleeveless shirt,
-- leather apron, thick gloves and work boots; the armourer's quilted gambeson with mail sleeves under a leather apron
L.OUTFIT.blacksmith = { name = "Blacksmith", job = "blacksmith", shirt = "d8ccb0", trim = "8a6a48", pants = "4a3a2a", boots = "2e2018", belt = "3a2414",
	style = "plain", bareArms = true, hands = "4a3020", apron = { col = "6a4426", strap = "3a2414" } }
L.OUTFIT.armourer = { name = "Armourer", job = "armourer", shirt = "b8a888", trim = "8a7a5a", pants = "3e3a36", boots = "2a2420", belt = "3a2414",
	style = "quilt", mailSleeves = true, hands = "3e2a1a", apron = { col = "4a3020", strap = "2a1a10" } }
L.OUTFIT_ORDER = { "servant", "squire", "traveller" }
L.JOB_OUTFITS = { "blacksmith", "armourer" }
L.SHIRT = { "8a6a4a", "5a5a60", "6a5a3a", "2c4aa0", "8a2a2a", "2f6a34", "6a2c8a", "e8e2cc" }
-- origins: a title, never an edge (doc)
L.ORIGIN = {
	{ "highlands", "the Highlands" }, { "coast", "the Coast" }, { "city", "the Royal City" }, { "marches", "the Marches" }, { "forest", "the Deep Forest" },
}

local function inList(list, v)
	for _, x in ipairs(list) do
		if (type(x) == "table" and x[1] or x) == v then return true end
	end
	return false
end

-- may this player wear this outfit? the starting ones always, a job's outfit once he has had that job (owned[id])
function L.canWear(id, owned)
	local of = L.OUTFIT[id]
	if not of then return false end
	return of.job == nil or (owned ~= nil and owned[id] == true)
end
-- keep only what the creator can make: anything else falls back to a default
function L.clean(l, owned)
	if type(l) ~= "table" then return nil end
	local o = {}
	o.skin = inList(L.SKIN, l.skin) and l.skin or L.SKIN[3]
	o.hair = inList(L.HAIR, l.hair) and l.hair or L.HAIR[3]
	o.eyes = inList(L.EYES, l.eyes) and l.eyes or L.EYES[1]
	o.hairStyle = inList(L.HAIRSTYLE, l.hairStyle) and l.hairStyle or "short"
	o.beard = inList(L.BEARD, l.beard) and l.beard or "none"
	o.freckles = l.freckles == true
	o.scar = l.scar == true
	o.paint = inList(L.PAINT, l.paint) and l.paint or nil
	o.outfit = (L.OUTFIT[l.outfit] and (owned == true or L.canWear(l.outfit, owned))) and l.outfit or "servant"
	o.shirt = inList(L.SHIRT, l.shirt) and l.shirt or L.OUTFIT[o.outfit].shirt
	o.origin = inList(L.ORIGIN, l.origin) and l.origin or "city"
	return o
end

function L.originTitle(id)
	for _, o in ipairs(L.ORIGIN) do if o[1] == id then return "of " .. o[2] end end
	return ""
end

-- the RPChar description of a look, with what the character wears over it (opts, all optional):
--   armour: an RPItems armour (its layers and helmet), fc: the faction's colours { c1, c2, pat }
-- A faction member wears the faction's tabard over any armour (doc: Le tabard passe toujours par-dessus l'armure), the plume of his
-- helmet in the faction's main colour, and over plate a cape in its colours; a squire's tabard takes them too.
function L.toChar(l, opts)
	opts = opts or {}
	local of = L.OUTFIT[l.outfit] or L.OUTFIT.servant
	local shirt = hx(l.shirt or of.shirt)
	local c = {
		skin = hx(l.skin), hair = hx(l.hair), hairStyle = l.hairStyle, eyes = hx(l.eyes), beard = l.beard ~= "none" and l.beard or nil,
		freckles = l.freckles, scar = l.scar, paint = l.paint and hx(l.paint) or nil,
		shirt = shirt, shirtStyle = of.style, trim = hx(of.trim), pants = hx(of.pants), boots = hx(of.boots), belt = hx(of.belt),
		bareArms = of.bareArms, mailSleeves = of.mailSleeves, hands = of.hands and hx(of.hands) or nil,
		apron = of.apron and { col = hx(of.apron.col), strap = hx(of.apron.strap) } or nil,
	}
	local fc = opts.fc
	if of.tabard then c.tabard = fc and { p = hx(fc.c1), s = hx(fc.c2), pat = fc.pat } or { p = hx("e8e2cc"), s = shirt, pat = "pale" } end
	if of.hood then c.head = "hood"; c.hoodCol = hx(of.cape) end
	if of.cape then c.cape = { col = hx(of.cape) } end
	local it = opts.armour
	if it and it.arm then
		c.armor = it.arm
		c.apron, c.mailSleeves, c.bareArms = nil, nil, nil
		if fc then c.tabard = { p = hx(fc.c1), s = hx(fc.c2), pat = fc.pat } end
		if it.arm.gauntlet then c.cape = fc and { col = hx(fc.c1), trim = hx(fc.c2) } or nil end
		local h = it.helm
		if h then
			c.head = h.kind
			c.helmBase, c.helmLight, c.helmDark = h.b, h.l, h.d
			if h.plume then c.plume = fc and fc.c1 or "c8263a" end
			if h.wing then c.wingCol = h.wing end
		elseif c.head == "hood" and not of.hood then
			c.head = nil
		end
	end
	return c
end

-- plain colours of the far characters (no pixel textures)
function L.rigColours(l, opts)
	local of = L.OUTFIT[l.outfit] or L.OUTFIT.servant
	local it = opts and opts.armour
	local fc = opts and opts.fc
	if it and it.arm then
		local b = hx(it.arm.base)
		return { head = (it.helm and hx(it.helm.b or "8b929c")) or hx(l.skin), torso = fc and hx(fc.c1) or b, arms = b, legs = b }
	end
	return { head = hx(l.skin), torso = hx(l.shirt or of.shirt), arms = of.bareArms and hx(l.skin) or hx(l.shirt or of.shirt), legs = hx(of.pants) }
end

function L.default()
	return { skin = L.SKIN[3], hair = L.HAIR[3], eyes = L.EYES[1], hairStyle = "short", beard = "none", freckles = false, scar = false,
		outfit = "servant", shirt = L.OUTFIT.servant.shirt, origin = "city" }
end
return L
