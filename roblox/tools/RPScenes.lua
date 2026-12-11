-- The 14 castle rooms, furnished to the character's scale, each with people using the furniture.
-- S[name](root, base, C, R) builds the room and returns the camera position and the point it looks at.
local S = {}
local function hx(h) return Color3.fromHex(h) end
local BL = 16

-- PEOPLE
local function person(t)
	local c = {
		skin = hx(t.skin or "e0b48f"), hair = hx(t.hair or "5a3a22"), hairStyle = t.hairStyle or "short", eyes = hx(t.eyes or "3a5a8a"),
		beard = t.beard, beardCol = t.beardCol and hx(t.beardCol), shirt = hx(t.shirt or "7a5a3a"), shirtStyle = t.shirtStyle,
		trim = t.trim and hx(t.trim), belt = t.belt ~= false and hx(t.belt or "3a2a1a") or nil, sleeves = t.sleeves and hx(t.sleeves),
		pants = hx(t.pants or "4a3a2a"), boots = hx(t.boots or "3a2a20"), head = t.head, armor = t.armor, robeLegs = t.robeLegs,
		arms = t.arms, legs = t.legs, weapon = t.weapon, weaponGrip = t.grip, shield = t.shield, plume = t.plume,
		helmBase = t.helmBase, helmLight = t.helmLight, helmDark = t.helmDark, hoodCol = t.hoodCol and hx(t.hoodCol),
	}
	if t.tabard then c.tabard = { p = hx(t.tabard[1]), s = hx(t.tabard[2]), pat = t.tabard[3] } end
	if t.cape then c.cape = { col = hx(t.cape[1]), trim = t.cape[2] and hx(t.cape[2]), ermine = t.cape[3] } end
	return c
end
local BLUE = { "2a4aa8", "e8e2cc", "chevron" }
local CHAIN = { pat = "chain", base = "7a7f88", light = "9aa0a8", dark = "5f666f" }
local PLATE = { pat = "plate", base = "a8b0ba", light = "dfe5ec", dark = "6f7781", extra = "3a3f46", gauntlet = true, sabaton = true }
local P_ = {
	-- the castle is a castle of knights: men-at-arms in mail and tabard, knights in plate with plumed helms and capes,
	-- squires in the faction's tabard, nobles who wear their mail and cape even at table
	guard = function(o) return person(setmetatable(o or {}, { __index = { armor = CHAIN, tabard = BLUE, head = "helm", shirt = "5a5a60", pants = "4a4a50", cape = { "2a4aa8", "d4af37" } } })) end,
	knight = function(o) return person(setmetatable(o or {}, { __index = { armor = PLATE, tabard = BLUE, head = "greathelm", plume = "c8263a", shirt = "5a5a60", pants = "4a4a50", cape = { "2a4aa8", "d4af37" } } })) end,
	servant = function(o) return person(setmetatable(o or {}, { __index = { shirt = "8a6a4a", trim = "c8b890", pants = "4a3a2a", tabard = { "2a4aa8", "e8e2cc", "pale" } } })) end,
	noble = function(o) return person(setmetatable(o or {}, { __index = { armor = CHAIN, tabard = BLUE, shirt = "5a5a60", pants = "2a2a34", boots = "1e1a18", cape = { "2a4aa8", "d4af37" } } })) end,
	lady = function(o) return person(setmetatable(o or {}, { __index = { hairStyle = "long", hair = "8a5a2a", shirt = "2f6a4a", shirtStyle = "robe", trim = "d4af37", robeLegs = true, pants = "2f6a4a", boots = "3a2a20", head = "circlet" } })) end,
	scholar = function(o) return person(setmetatable(o or {}, { __index = { shirt = "2a3a6a", shirtStyle = "robe", trim = "c9a227", robeLegs = true, pants = "2a3a6a", beard = "long", hair = "b8b4ac", beardCol = "c8c4bc" } })) end,
}

local function stand(root, C, F, x, z, c, r)
	return C.build(root, F.at(x, 0, z) * CFrame.Angles(0, (r or 0) * math.pi / 2, 0), c)
end
local function sit(root, C, F, x, seat, z, c, r) -- the hip rests 2 px above the seat top
	c.legs = "sit"
	return C.build(root, F.at(x, seat - 10, z) * CFrame.Angles(0, (r or 0) * math.pi / 2, 0), c)
end
local function cam(F, W, H, D, hgt, back)
	return F.at(W / 2, hgt or H * 0.55, -(back or 6)).Position, F.at(W / 2, (hgt or H * 0.55) * 0.45, D * 0.7).Position
end

S.hall = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 10, 6, "checker", "stonebrick")
	FU.rug(F, W / 2 - 24, 0, 48, D - 2, "red", "yellow")
	for _, x in ipairs({ 2 * BL, W - 2 * BL - 20 }) do for _, z in ipairs({ 2 * BL, 6 * BL }) do FU.pillar(F, x, z, H) FU.torch(F.sub(x + 9, 0, z - 2), 0, 30, 0) end end
	FU.door(F, W / 2 - 16, D - 2)
	R.banner(F, W / 2 - 64, 40, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.4)
	R.banner(F, W / 2 + 36, 40, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.4)
	FU.window(F, 10, 30, D - 1, 20, 34); FU.window(F, W - 30, 30, D - 1, 20, 34)
	FU.chandelier(F, W / 2, H - 26, D / 2, 18)
	FU.bench(F.sub(4, 0, 4 * BL + 4, 1), 40, "darkoak", true)
	FU.bench(F.sub(W - 4, 0, 4 * BL + 44, 3), 40, "darkoak", true)
	stand(root, C, F, W / 2 - 34, D - 14, P_.knight({ weapon = "halberd", grip = 13 }))
	stand(root, C, F, W / 2 + 34, D - 14, P_.knight({ weapon = "halberd", grip = 13 }))
	stand(root, C, F, W / 2 - 10, 60, P_.noble({ hair = "2a1a10", beard = "short" }), 1)
	stand(root, C, F, W / 2 + 10, 60, P_.lady({}), 3)
	stand(root, C, F, W / 2 + 4, 26, P_.servant({ hairStyle = "bob", hair = "c8a060" }))
	sit(root, C, F, 9, 6, 4 * BL + 24, P_.servant({ shirt = "3f6a3a" }), 1)
	R.dress(root, base, W, D, H, "hall", 1)
	return cam(F, W, H, D, 52, 8)
end

S.throne = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 11, 6, "tile", "stonebrick")
	local cx = W / 2
	-- dais: two steps of half a block, then the throne
	F.b(cx - 56, 0, D - 52, 112, 8, 52, "quartz")
	F.b(cx - 40, 8, D - 36, 80, 8, 36, "quartz")
	FU.rug(F, cx - 16, 0, 32, D - 52, "red", "yellow")
	F.b(cx - 16, 8, D - 52, 32, 0.6, 16, "red")
	-- throne: seat at 6 above the dais top, armrests, tall back
	local T = F.sub(cx - 10, 16, D - 22)
	T.b(0, 0, 0, 20, 6, 16, "gold"); T.b(1, 6, 1, 18, 1, 14, "red")
	T.b(-3, 0, 0, 3, 14, 16, "gold"); T.b(20, 0, 0, 3, 14, 16, "gold")
	T.b(0, 6, 14, 20, 34, 3, "gold"); T.b(3, 9, 13, 14, 26, 1, "red")
	T.b(2, 40, 14, 4, 4, 3, "gold"); T.b(14, 40, 14, 4, 4, 3, "gold"); T.b(8, 42, 14, 4, 6, 3, "gold")
	-- capture point: a gold ring set in the floor in front of the dais
	local rz, rr = D - 82, 22
	for a = 0, 31 do
		local t = a / 32 * math.pi * 2
		F.b(cx + math.cos(t) * rr - 2, 0, rz + math.sin(t) * rr - 2, 4, 0.8, 4, "gold")
	end
	for _, x in ipairs({ 2 * BL, W - 2 * BL - 20 }) do for _, z in ipairs({ 2 * BL, 6 * BL }) do FU.pillar(F, x, z, H) end end
	R.banner(F, cx - 70, 16, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.7)
	R.banner(F, cx + 36, 16, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.7)
	FU.torch(F.sub(cx - 52, 0, D - 3), 0, 34, 0); FU.torch(F.sub(cx + 50, 0, D - 3), 0, 34, 0)
	FU.chandelier(F, cx, H - 26, D / 2, 18)
	sit(root, C, F, cx, 16 + 6, D - 14, person({ shirt = "5a2a7a", shirtStyle = "doublet", trim = "d4af37", head = "crown", beard = "full", hair = "6a4a2a",
		cape = { "a3202a", "d4af37", true }, arms = "rest", pants = "2a2234", boots = "1e1a18" }))
	stand(root, C, F, cx - 34, D - 44, P_.knight({ weapon = "spear", grip = 12, plume = "e8e2cc" }), 0)
	stand(root, C, F, cx + 34, D - 44, P_.knight({ weapon = "spear", grip = 12, plume = "e8e2cc" }), 0)
	stand(root, C, F, cx - 8, rz, P_.knight({ weapon = "sword", grip = 3.5, shield = { p = hx("a3202a"), s = hx("2a2830"), pat = "pale" }, tabard = { "a3202a", "2a2830", "pale" }, head = "barbute", plume = "2a2830", cape = { "a3202a", "2a2830" } }), 2)
	stand(root, C, F, cx + 12, rz + 4, P_.guard({ weapon = "sword", grip = 3.5, tabard = { "a3202a", "2a2830", "pale" }, head = "coif", cape = { "a3202a", "2a2830" } }), 2)
	R.dress(root, base, W, D, H, "throne", 2)
	return cam(F, W, H, D, 54, 8)
end

S.banquet = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 10, 5, "oak", "stonebrick")
	local tx, tz, tw, td = W / 2 - 56, 60, 112, 28
	FU.table(F.sub(tx, 0, tz), tw, td, "darkoak", 15)
	F.b(tx, 15, tz + 6, tw, 0.4, 16, "white")
	for i = 0, 5 do
		local x = tx + 8 + i * 18
		F.b(x, 15.4, tz + 3, 6, 0.8, 6, "quartz"); F.b(x + 1.5, 15.4, tz + 19, 6, 0.8, 6, "quartz")
		F.b(x + 8, 15.4, tz + 10, 2, 4, 2, "gold")
	end
	F.b(tx + 50, 15.4, tz + 9, 12, 6, 9, nil, hx("8a4a1e")); F.b(tx + 52, 21.4, tz + 11, 8, 2, 5, nil, hx("a8602a"))
	F.b(tx + 24, 15.4, tz + 11, 8, 3, 5, nil, hx("c89a4a")); F.b(tx + 82, 15.4, tz + 11, 8, 3, 5, nil, hx("c89a4a"))
	for i = 0, 4 do
		local x = tx + 6 + i * 22
		FU.chair(F.sub(x + 12, 0, tz + td + 2, 2), "spruce", "red")
		if i ~= 2 then FU.chair(F.sub(x, 0, tz - 14), "spruce", "red") end
	end
	-- far side faces the camera, near side has its back to it
	local seated = { P_.noble({}), P_.lady({ hair = "2a1a10" }), P_.scholar({}), P_.noble({ shirt = "2a4a6a", hair = "c8a060", beard = "stubble" }), P_.lady({ shirt = "6a2a2a", hair = "d8b070", head = "flowers" }) }
	for i = 0, 4 do
		local c = seated[i + 1]; c.arms = (i % 2 == 0) and "work" or nil
		sit(root, C, F, tx + 12 + i * 22, 6, tz + td + 8, c, 0)
	end
	sit(root, C, F, tx + 12, 6, tz - 8, P_.guard({ head = nil, arms = "work" }), 2)
	sit(root, C, F, tx + 78, 6, tz - 8, P_.servant({ arms = "work" }), 2)
	stand(root, C, F, tx + tw + 14, tz + 10, P_.servant({ arms = "work", shirt = "e8e2d0", hairStyle = "ponytail" }), 3)
	-- fireplace in the back wall
	F.b(W / 2 - 28, 0, D - 12, 56, 40, 12, "bricks"); F.b(W / 2 - 18, 0, D - 13, 36, 24, 6, "black")
	local fire = F.b(W / 2 - 10, 0, D - 11, 20, 8, 4, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 30; l.Brightness = 2.2; l.Parent = fire
	FU.chandelier(F, tx + 30, H - 26, tz + 14, 12); FU.chandelier(F, tx + 82, H - 26, tz + 14, 12)
	R.banner(F, 20, 20, D - 4, hx("a3202a"), hx("d4af37"), "fess", 1.2); R.banner(F, W - 44, 20, D - 4, hx("a3202a"), hx("d4af37"), "fess", 1.2)
	R.dress(root, base, W, D, H, "banquet", 3)
	return cam(F, W, H, D, 46, 8)
end

S.chapel = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 12, 6, "quartz", "stonebrick")
	FU.rug(F, W / 2 - 14, 0, 28, D, "purple", "yellow")
	F.b(W / 2 - 40, 0, D - 40, 80, 8, 40, "quartz")
	F.b(W / 2 - 24, 8, D - 28, 48, 16, 14, "quartz"); F.b(W / 2 - 26, 24, D - 30, 52, 2, 18, "white")
	F.b(W / 2 - 4, 26, D - 22, 8, 1, 6, "gold")
	for _, x in ipairs({ -22, -14, 12, 20 }) do FU.candle(F, W / 2 + x, 26, D - 20) end
	FU.window(F, W / 2 - 22, 36, D - 1, 44, 46)
	FU.window(F, 10, 30, D - 1, 18, 36); FU.window(F, W - 28, 30, D - 1, 18, 36)
	for row = 0, 2 do
		local z = 26 + row * 26
		FU.bench(F.sub(10, 0, z), W / 2 - 26, "darkoak", true)
		FU.bench(F.sub(W / 2 + 16, 0, z), W / 2 - 26, "darkoak", true)
	end
	stand(root, C, F, W / 2, D - 10, person({ shirt = "efe9dc", shirtStyle = "robe", trim = "d4af37", robeLegs = true, pants = "efe9dc", hairStyle = "tonsure", hair = "8a7a6a", arms = "pray" }), 0)
	local k1 = P_.knight({ arms = "pray", legs = "kneel", head = "none" })
	C.build(root, F.at(W / 2 - 10, -10, D - 52) * CFrame.Angles(0, math.pi, 0), k1)
	local k2 = P_.lady({ arms = "pray", legs = "kneel", head = "flowers", hair = "2a1a10" })
	C.build(root, F.at(W / 2 + 10, -10, D - 52) * CFrame.Angles(0, math.pi, 0), k2)
	sit(root, C, F, 30, 6, 26 + 26 + 3, P_.noble({}), 2)
	sit(root, C, F, W - 34, 6, 26 + 3, P_.lady({ shirt = "6a2a4a" }), 2)
	R.dress(root, base, W, D, H, "chapel", 4)
	return cam(F, W, H, D, 48, 8)
end

S.library = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "spruce", "stonebrick")
	FU.shelf(F.sub(0, 0, D - BL), 5, 3); FU.shelf(F.sub(7 * BL, 0, D - BL), 5, 3)
	FU.shelf(F.sub(0, 0, 2 * BL, 1), 4, 3)
	F.b(5 * BL + 4, 0, D - 4, 2 * BL - 8, 3 * BL, 4, "darkoak")
	-- ladder against the shelves
	F.b(2 * BL, 0, D - BL - 3, 1.5, 3 * BL, 1.5, "oak"); F.b(2 * BL + 12, 0, D - BL - 3, 1.5, 3 * BL, 1.5, "oak")
	for i = 1, 11 do F.b(2 * BL, i * 4, D - BL - 3, 13.5, 1, 1.5, "oak") end
	-- desk and chair: the reader sits facing the camera
	FU.table(F.sub(W / 2 - 20, 0, 50), 40, 20, "darkoak", 15)
	F.b(W / 2 - 14, 15, 54, 12, 1, 9, "parchment"); F.b(W / 2 + 4, 15, 55, 8, 4, 6, "books")
	FU.candle(F, W / 2 + 14, 15, 62)
	FU.chair(F.sub(W / 2 + 6, 0, 72, 2), "darkoak", "blue")
	sit(root, C, F, W / 2, 6, 78, P_.scholar({ arms = "work" }), 0)
	-- lectern
	F.b(30, 0, 40, 6, 14, 6, "darkoak"); F.b(26, 14, 38, 14, 2, 10, "darkoak"); F.b(28, 16, 40, 10, 1, 7, "parchment")
	stand(root, C, F, 33, 30, P_.noble({ shirt = "3a5a3a", arms = "work" }), 2)
	stand(root, C, F, W - 3 * BL, D - BL - 10, P_.servant({ arms = "reach", shirt = "6a5a8a" }), 2)
	FU.rug(F, W / 2 - 34, 30, 68, 50, "red", "yellow")
	FU.chandelier(F, W / 2, H - 26, 56, 12)
	FU.torch(F.sub(5 * BL + 14, 0, D - 5), 0, 30, 0)
	R.dress(root, base, W, D, H, "library", 5)
	return cam(F, W, H, D, 44, 8)
end

S.council = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "darkoak", "stonebrick")
	FU.rug(F, W / 2 - 52, 30, 104, 70, "blue", "yellow")
	local tx, tz = W / 2 - 40, 52
	FU.table(F.sub(tx, 0, tz), 80, 28, "darkoak", 15)
	F.b(tx + 14, 15, tz + 5, 52, 0.6, 18, "parchment")
	F.b(tx + 30, 15.6, tz + 10, 3, 3, 3, nil, hx("2a4aa8")); F.b(tx + 44, 15.6, tz + 14, 3, 3, 3, nil, hx("a3202a"))
	for i = 0, 3 do FU.highchair(F.sub(tx + 8 + i * 18, 0, tz + 30), "darkoak", "red") end
	FU.highchair(F.sub(tx - 2, 0, tz + 8, 3), "darkoak", "purple")
	local who = { P_.noble({ arms = "work" }), P_.scholar({ arms = "rest" }), P_.lady({ arms = "work", hair = "2a1a10" }), P_.noble({ shirt = "2a4a2a", beard = "full", arms = "rest" }) }
	for i = 0, 3 do sit(root, C, F, tx + 14 + i * 18, 6, tz + 36, who[i + 1], 0) end
	sit(root, C, F, tx - 8, 6, tz + 14, person({ shirt = "5a2a7a", shirtStyle = "doublet", trim = "d4af37", head = "circlet", arms = "rest" }), 1)
	stand(root, C, F, tx + 92, tz + 14, P_.noble({ arms = "point", shirt = "6a4a2a", hair = "c8a060" }), 1)
	R.banner(F, W / 2 - 15, 12, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.5)
	FU.window(F, 20, 28, D - 1, 20, 36); FU.window(F, W - 40, 28, D - 1, 20, 36)
	FU.chandelier(F, W / 2, H - 26, tz + 14, 16)
	R.dress(root, base, W, D, H, "council", 6)
	return cam(F, W, H, D, 46, 8)
end

S.gallery = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 16, 6, 5, "tile", "stonebrick")
	FU.rug(F, 8, 30, W - 16, 30, "red", "yellow")
	local pats = { "pale", "chevron", "fess", "bend", "cross", "chequy", "bordure", "stripes" }
	local cols = { { "2a4aa8", "e8e2cc" }, { "a3202a", "2a2830" }, { "2f7a3a", "eac344" }, { "6a2c8a", "e8e2cc" }, { "d8a92a", "2a2830" }, { "e8e2cc", "a3202a" }, { "2a2830", "eac344" }, { "2a8a9a", "e8e2cc" } }
	for i = 0, 7 do R.banner(F, 10 + i * 30, 26, D - 4, hx(cols[i + 1][1]), hx(cols[i + 1][2]), pats[i + 1], 1.1) end
	for _, x in ipairs({ 40, W - 56 }) do
		F.b(x, 0, D - 34, 16, 6, 16, "quartz")
		C.build(root, F.at(x + 8, 6, D - 26), person({ armor = PLATE, head = "greathelm", skin = "a8b0ba", shirt = "6f7781", pants = "6f7781", boots = "6f7781" }))
	end
	for i = 0, 3 do FU.torch(F.sub(30 + i * 64, 0, D - 3), 0, 30, 0) end
	stand(root, C, F, W / 2 - 20, D - 40, P_.noble({ arms = "point" }), 2)
	stand(root, C, F, W / 2 + 4, D - 44, P_.lady({}), 2)
	stand(root, C, F, W / 2 + 70, 34, P_.knight({ weapon = "spear", grip = 12, head = "barbute" }), 3)
	R.dress(root, base, W, D, H, "gallery", 7)
	return cam(F, W, H, D, 42, 10)
end

S.kitchen = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "bricks")
	-- hearth and ovens on the back wall
	F.b(8, 0, D - 16, 3 * BL, 3 * BL, 16, "bricks"); F.b(14, 0, D - 17, 36, 24, 6, "black")
	local fire = F.b(20, 0, D - 15, 24, 8, 6, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 32; l.Brightness = 2.4; l.Parent = fire
	F.b(28, 8, D - 26, 12, 10, 12, "darkiron"); F.b(29, 18, D - 25, 10, 1, 10, nil, hx("8a6a3a"))
	F.b(33, 18, D - 20, 1, 30, 1, nil, hx("2a2a2e"))
	F.b(4 * BL, 0, D - BL, BL, BL, BL, { "furnace", "cobble" }); F.b(5 * BL, 0, D - BL, BL, BL, BL, { "furnace", "cobble" })
	-- counter: 16 px high, the cook stands behind it facing the camera
	FU.table(F.sub(W / 2 - 24, 0, 54), 64, 18, "oak", 16)
	F.b(W / 2 - 8, 16, 58, 14, 1, 9, "spruce"); F.b(W / 2, 17, 60, 6, 3, 4, nil, hx("c88a5a")); F.b(W / 2 + 12, 16, 58, 6, 4, 6, nil, hx("d8a050"))
	F.b(W / 2 - 20, 16, 60, 8, 5, 8, "darkiron"); F.b(W / 2 + 24, 16, 57, 10, 3, 10, nil, hx("6a8a3a"))
	stand(root, C, F, W / 2 + 4, 78, person({ shirt = "f0ece2", trim = "c8c0b0", head = "toque", arms = "work", pants = "4a4a50" }), 0)
	stand(root, C, F, W - 30, 44, P_.servant({ arms = "work", hairStyle = "bun", hair = "8a4a2a" }), 3)
	FU.barrel(F, W - 20, D - 18); FU.barrel(F, W - 36, D - 18); FU.barrel(F, W - 20, D - 34)
	F.b(W - 2 * BL, 0, D - 64, BL, 8, BL, "hay")
	for i = 0, 3 do F.b(70 + i * 12, H - 22, D - 30, 4, 10, 4, nil, hx("8a4a2a")); F.b(71.5 + i * 12, H - 12, D - 28.5, 1, 6, 1, nil, hx("c8b890")) end
	FU.torch(F.sub(W - 12, 0, D - 3), 0, 30, 0)
	R.dress(root, base, W, D, H, "kitchen", 8)
	return cam(F, W, H, D, 44, 8)
end

S.dungeon = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 8, 4, "deepslate", "darkbrick", "deepslate")
	-- two cells behind iron bars
	local bz = D - 46
	for x = 0, W - 2, 6 do
		if not (x > 36 and x < 66) and not (x > W - 66 and x < W - 36) then F.b(x, 0, bz, 1.4, H, 1.4, "darkiron") end
	end
	F.b(0, H - 4, bz, W, 2, 2, "darkiron")
	for _, sg in ipairs({ { 0, 36 }, { 66, W - 66 }, { W - 36, W } }) do F.b(sg[1], 20, bz, sg[2] - sg[1], 1.4, 1.4, "darkiron") end
	F.b(W / 2 - 4, 0, bz, 8, H, 46, "darkbrick")
	F.b(38, 0, bz - 24, 2, 52, 24, "darkiron"); F.b(W - 64, 0, bz - 24, 2, 52, 24, "darkiron") -- cell doors stand open
	F.b(6, 0, D - 26, 34, 2, 22, "hay"); F.b(W - 44, 0, D - 26, 34, 2, 22, "hay")
	FU.stool(F.sub(70, 0, D - 26))
	sit(root, C, F, 76, 6, D - 18, person({ shirt = "7a7468", pants = "5a5448", hairStyle = "bald", beard = "stubble", belt = false }), 0)
	F.b(W - 30, 30, D - 3, 1, 14, 1, "darkiron"); F.b(W - 32, 28, D - 4, 5, 3, 3, "darkiron")
	stand(root, C, F, W / 2 + 10, 24, P_.guard({ weapon = "mace", grip = 3, head = "coif" }), 1)
	stand(root, C, F, 30, 30, P_.guard({ arms = "point", head = "kettle" }), 2)
	FU.torch(F.sub(W / 2 - 1, 0, bz - 2), 0, 28, 0)
	FU.barrel(F, W - 22, 16)
	R.dress(root, base, W, D, H, "dungeon", 9)
	return cam(F, W, H, D, 40, 6)
end

S.tower = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 9, 9, 7, "cobble", "stonebrick")
	-- stair of half blocks climbing the back and right walls
	local n = 0
	for i = 0, 7 do F.b(i * BL, 8 * i, D - BL, BL, 8, BL, "cobble") n = i end
	for i = 0, 5 do F.b(W - BL, 8 * (n + 1 + i), D - 2 * BL - i * BL, BL, 8, BL, "cobble") end
	-- blind arrow slits: a dark recess with stone behind, they show nothing outside
	for _, x in ipairs({ 2 * BL, 5 * BL }) do F.b(x, 70, D - 1, 4, 22, 1, nil, hx("1a1816")) end
	F.b(-1, 30, 3 * BL, 1, 22, 4, nil, hx("1a1816"))
	-- weapon rack
	F.b(BL, 0, 3 * BL, 4, 26, 36, "darkoak"); F.b(BL, 24, 3 * BL, 6, 2, 36, "darkoak")
	for i = 0, 3 do C.weapon(root, F.at(BL + 3, 2, 3 * BL + 6 + i * 9) * CFrame.Angles(0, math.pi / 2, 0), ({ "spear", "halberd", "spear", "staff" })[i + 1]) end
	R.banner(F, 3 * BL, 40, D - BL - 2, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.3)
	stand(root, C, F, 3 * BL + 4, D - BL - 12, P_.guard({ weapon = "bow", grip = 13, head = "kettle" }), 2)
	stand(root, C, F, 5 * BL, 40, P_.knight({ weapon = "spear", grip = 12, head = "barbute" }), 0)
	FU.torch(F.sub(W - BL - 2, 0, 3 * BL), 0, 30, 0)
	FU.chest(F, 2 * BL, 2 * BL)
	R.dress(root, base, W, D, H, "tower", 10)
	return cam(F, W, H, D, 58, 6)
end

S.salon = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "darkoak", "stonebrick")
	FU.rug(F, 20, 24, W - 40, D - 50, "red", "black")
	-- fireplace with the faction banners each side and its logo above
	F.b(W / 2 - 28, 0, D - 12, 56, 44, 12, "stonebrick"); F.b(W / 2 - 18, 0, D - 13, 36, 24, 6, "black")
	local fire = F.b(W / 2 - 10, 0, D - 11, 20, 8, 4, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 34; l.Brightness = 2.4; l.Parent = fire
	local logo = { "................", "..a.a.a..a.a.a..", "..aaaaa..aaaaa..", "...aaa....aaa...", "...aaa....aaa...", "...aaaaaaaaaa...",
		"...aaaaaaaaaa...", "...aaba..abaa...", "...aaaaaaaaaa...", "...aaaabbaaaa...", "...aaabbbbaaa...", "...aaabbbbaaa...",
		"...aaabbbbaaa...", "..aaaaaaaaaaaa..", "................", "................" }
	F.b(W / 2 - 18, 48, D - 3, 36, 36, 2, "darkoak")
	for y = 1, 16 do for x = 1, 16 do
		local ch = logo[y]:sub(x, x)
		local col = ch == "a" and hx("eac344") or (ch == "b" and hx("3a2a1c") or hx("2a4aa8"))
		F.b(W / 2 - 16 + (x - 1) * 2, 48 + 2 + (16 - y) * 2, D - 3.6, 2, 2, 0.6, nil, col)
	end end
	R.banner(F, W / 2 - 64, 24, D - 4, hx("2a4aa8"), hx("eac344"), "pale", 1.5); R.banner(F, W / 2 + 34, 24, D - 4, hx("2a4aa8"), hx("eac344"), "pale", 1.5)
	-- sofas (benches with backs and cushions) facing each other, low table between
	local function sofa(Fs) FU.bench(Fs, 40, "darkoak", true); Fs.b(1, 6, 1, 38, 2, 8, "blue"); Fs.b(-2, 0, 0, 2, 12, 10, "darkoak"); Fs.b(40, 0, 0, 2, 12, 10, "darkoak") end
	sofa(F.sub(36, 0, 44, 3)); sofa(F.sub(W - 36, 0, 84, 1))
	FU.table(F.sub(W / 2 - 14, 0, 50), 28, 22, "darkoak", 10)
	F.b(W / 2 - 6, 10, 56, 2, 4, 2, "gold"); F.b(W / 2 + 4, 10, 60, 2, 4, 2, "gold")
	sit(root, C, F, 31, 6, 52, person({ tabard = { "2a4aa8", "eac344", "pale" }, shirt = "3a3a44", arms = "rest" }), 3)
	sit(root, C, F, 31, 6, 74, P_.lady({ shirt = "2a4aa8", trim = "eac344", head = nil }), 3)
	sit(root, C, F, W - 31, 6, 62, P_.guard({ tabard = { "2a4aa8", "eac344", "pale" }, head = nil, arms = "rest" }), 1)
	stand(root, C, F, W / 2 + 26, D - 26, P_.noble({ shirt = "2a4aa8", trim = "eac344", arms = "point" }), 0)
	R.dress(root, base, W, D, H, "salon", 11)
	return cam(F, W, H, D, 44, 8)
end

S.bedroom = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 5, "oak", "stonebrick")
	FU.rug(F, 20, 20, 90, 60, "red", "yellow")
	FU.bed(F.sub(W / 2 - 9, 0, D - 36), "blue")
	-- the sleeper lies on the mattress (top at 9), head on the pillow, blanket over the body
	C.build(root, F.at(W / 2, 11.5, D - 34) * CFrame.Angles(math.pi / 2, 0, 0), P_.noble({ shirt = "e8e2d0", shirtStyle = "plain" }))
	F.b(W / 2 - 8, 9, D - 35, 16, 5, 22, "blue")
	-- nightstands with candles, wardrobe, chest at the foot of the bed
	F.b(W / 2 - 26, 0, D - 16, 12, 12, 12, "spruce"); FU.candle(F, W / 2 - 21, 12, D - 11)
	F.b(W / 2 + 14, 0, D - 16, 12, 12, 12, "spruce"); FU.candle(F, W / 2 + 19, 12, D - 11)
	F.b(4, 0, D - 22, 28, 40, 18, "darkoak"); F.b(17.5, 2, D - 23, 1, 36, 1, nil, hx("2a1a10"))
	F.b(13, 18, D - 23.4, 2, 2, 0.6, nil, hx("c9a227")); F.b(21, 18, D - 23.4, 2, 2, 0.6, nil, hx("c9a227"))
	FU.chest(F, W / 2 - 7, D - 52)
	FU.window(F, W - 40, 26, D - 1, 22, 34)
	stand(root, C, F, W - 30, 40, P_.servant({ hairStyle = "bob", hair = "2a1a10", arms = "work", shirt = "6a5a8a" }), 3)
	F.b(W - 46, 0, 32, 8, 8, 8, "barrel")
	R.dress(root, base, W, D, H, "bedroom", 12)
	return cam(F, W, H, D, 44, 6)
end

S.treasury = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 4, "tile", "stonebrick", "stonebrick")
	-- gold piles: stepped blocks
	for _, q in ipairs({ { 4, D - 34, 3 }, { W - 52, D - 34, 3 }, { 4, D - 70, 2 } }) do
		for s = 0, q[3] - 1 do F.b(q[1] + s * 4, s * 8, q[2] + s * 3, 48 - s * 8, 8, 30 - s * 6, "gold") end
	end
	FU.chest(F, 54, D - 16, true); FU.chest(F, 72, D - 16, true); FU.chest(F, W - 70, 40, true)
	-- pedestal with the crown
	F.b(W / 2 - 8, 0, D - 50, 16, 20, 16, "quartz"); F.b(W / 2 - 10, 20, D - 52, 20, 2, 20, "red")
	for i = 0, 3 do F.b(W / 2 - 4 + (i % 2) * 6, 22, D - 46 + math.floor(i / 2) * 6, 2, 5, 2, "gold") end
	F.b(W / 2 - 5, 22, D - 47, 10, 2, 10, "gold")
	-- treasurer counting at a table, facing the camera
	FU.table(F.sub(W / 2 - 18, 0, 30), 36, 16, "darkoak", 15)
	F.b(W / 2 - 10, 15, 34, 6, 3, 6, "gold"); F.b(W / 2 + 2, 15, 33, 10, 1, 8, "parchment")
	FU.chair(F.sub(W / 2 + 6, 0, 48, 2), "darkoak", "red")
	sit(root, C, F, W / 2, 6, 54, P_.scholar({ arms = "work", shirt = "6a4a2a", beard = "short" }), 0)
	stand(root, C, F, 20, 30, P_.knight({ weapon = "halberd", grip = 13, head = "sallet", plume = "eac344" }), 1)
	FU.torch(F.sub(W / 2 - 1, 0, D - 3), 0, 26, 0)
	R.dress(root, base, W, D, H, "treasury", 13)
	return cam(F, W, H, D, 40, 6)
end

S.forge = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "stonebrick")
	-- forge: brick hearth with glowing coals, chimney hood
	F.b(8, 0, D - 30, 52, 18, 30, "bricks"); F.b(14, 18, D - 26, 40, 2, 20, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff8a30"); l.Range = 36; l.Brightness = 3; l.Parent = F.b(20, 19, D - 20, 28, 1, 10, "fire")
	F.b(12, 40, D - 30, 44, 8, 30, "bricks"); F.b(20, 48, D - 22, 28, H - 48, 22, "bricks")
	-- bellows
	F.b(60, 10, D - 22, 14, 6, 12, nil, hx("6a4a2a")); F.b(60, 16, D - 22, 14, 1, 12, "darkoak")
	-- anvil: top at 16 px on a log
	local A = F.sub(W / 2 + 4, 0, 50)
	A.b(0, 0, 0, 12, 8, 12, "log"); A.b(1, 8, 3, 10, 4, 6, "darkiron"); A.b(-4, 12, 2, 20, 4, 8, "darkiron"); A.b(16, 13, 4, 4, 2, 4, "darkiron")
	A.b(2, 16, 4, 8, 1, 3, nil, hx("ff8a3a"))
	stand(root, C, F, W / 2 + 10, 70, person({ shirt = "6a4a2a", sleeves = "e0b48f", trim = "3a2a1a", arms = "hammer", weapon = "warhammer", grip = 4, beard = "full", hair = "2a1a10", pants = "3a3a3a" }), 0)
	stand(root, C, F, 70, D - 40, P_.servant({ arms = "work", shirt = "8a7a5a" }), 2)
	-- quench barrel and weapon rack
	FU.barrel(F, W - 72, 52); F.b(W - 71, 15, 53, 12, 0.6, 12, nil, hx("3a5a7a"))
	F.b(W - 6, 0, D - 60, 6, 36, 50, "darkoak")
	for i = 0, 4 do C.weapon(root, F.at(W - 8, 4, D - 54 + i * 10) * CFrame.Angles(0, math.pi / 2, 0), ({ "sword", "axe", "longsword", "mace", "dagger" })[i + 1]) end
	FU.chest(F, W - 44, D - 16)
	FU.torch(F.sub(W - 40, 0, D - 3), 0, 30, 0)
	R.dress(root, base, W, D, H, "forge", 14)
	return cam(F, W, H, D, 44, 8)
end

S.ORDER = { "hall", "throne", "banquet", "chapel", "library", "council", "gallery", "kitchen", "dungeon", "tower", "salon", "bedroom", "treasury", "forge" }
return S
