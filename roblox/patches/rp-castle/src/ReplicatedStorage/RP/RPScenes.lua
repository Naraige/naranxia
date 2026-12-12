-- RPScenes: the 40 castle rooms, furnished to the character's scale (source: roblox/tools/RPScenes.lua). The painted people of the
-- renders are left out of the castle (players fill the rooms); C.build is called only for the armour on plinths.
local S = {}
local function hx(h) return Color3.fromHex(h) end
local BL = 16
local function person(t)
	return { armor = t.armor, head = t.head, plume = t.plume }
end
local PLATE = { pat = "plate", base = "a8b0ba", light = "dfe5ec", dark = "6f7781", extra = "3a3f46", gauntlet = true, sabaton = true }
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
	R.dress(root, base, W, D, H, "hall", 1)
end
S.throne = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 11, 6, "tile", "stonebrick")
	local cx = W / 2
	F.b(cx - 56, 0, D - 52, 112, 8, 52, "quartz")
	F.b(cx - 40, 8, D - 36, 80, 8, 36, "quartz")
	FU.rug(F, cx - 16, 0, 32, D - 52, "red", "yellow")
	F.b(cx - 16, 8, D - 52, 32, 0.6, 16, "red")
	local T = F.sub(cx - 10, 16, D - 22)
	T.b(0, 0, 0, 20, 6, 16, "gold"); T.b(1, 6, 1, 18, 1, 14, "red")
	T.b(-3, 0, 0, 3, 14, 16, "gold"); T.b(20, 0, 0, 3, 14, 16, "gold")
	T.b(0, 6, 14, 20, 34, 3, "gold"); T.b(3, 9, 13, 14, 26, 1, "red")
	T.b(2, 40, 14, 4, 4, 3, "gold"); T.b(14, 40, 14, 4, 4, 3, "gold"); T.b(8, 42, 14, 4, 6, 3, "gold")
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
	R.dress(root, base, W, D, H, "throne", 2)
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
	F.b(W / 2 - 28, 0, D - 12, 56, 40, 12, "bricks"); F.b(W / 2 - 18, 0, D - 13, 36, 24, 6, "black")
	local fire = F.b(W / 2 - 10, 0, D - 11, 20, 8, 4, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 30; l.Brightness = 2.2; l.Parent = fire
	FU.chandelier(F, tx + 30, H - 26, tz + 14, 12); FU.chandelier(F, tx + 82, H - 26, tz + 14, 12)
	R.banner(F, 20, 20, D - 4, hx("a3202a"), hx("d4af37"), "fess", 1.2); R.banner(F, W - 44, 20, D - 4, hx("a3202a"), hx("d4af37"), "fess", 1.2)
	R.dress(root, base, W, D, H, "banquet", 3)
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
		FU.bench(F.sub(18 + W / 2 - 34, 0, z + 10, 2), W / 2 - 34, "darkoak", true) -- the pews face the altar
		FU.bench(F.sub(W / 2 + 16 + W / 2 - 34, 0, z + 10, 2), W / 2 - 34, "darkoak", true)
	end
	R.dress(root, base, W, D, H, "chapel", 4)
end
S.library = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "spruce", "stonebrick")
	FU.shelf(F.sub(0, 0, D - BL), 5, 3); FU.shelf(F.sub(7 * BL, 0, D - BL), 5, 3)
	FU.shelf(F.sub(0, 0, 6 * BL, 1), 4, 3)
	F.b(5 * BL + 4, 0, D - 4, 2 * BL - 8, 3 * BL, 4, "darkoak")
	F.b(2 * BL, 0, D - BL - 3, 1.5, 3 * BL, 1.5, "oak"); F.b(2 * BL + 12, 0, D - BL - 3, 1.5, 3 * BL, 1.5, "oak")
	for i = 1, 11 do F.b(2 * BL, i * 4, D - BL - 3, 13.5, 1, 1.5, "oak") end
	FU.table(F.sub(W / 2 - 20, 0, 50), 40, 20, "darkoak", 15)
	F.b(W / 2 - 14, 15, 54, 12, 1, 9, "parchment"); F.b(W / 2 + 4, 15, 55, 8, 4, 6, "books")
	FU.candle(F, W / 2 + 14, 15, 62)
	FU.chair(F.sub(W / 2 + 6, 0, 72, 2), "darkoak", "blue")
	F.b(30, 0, 40, 6, 14, 6, "darkoak"); F.b(26, 14, 38, 14, 2, 10, "darkoak"); F.b(28, 16, 40, 10, 1, 7, "parchment")
	FU.rug(F, W / 2 - 34, 30, 68, 50, "red", "yellow")
	FU.chandelier(F, W / 2, H - 26, 56, 12)
	FU.torch(F.sub(5 * BL + 14, 0, D - 5), 0, 30, 0)
	R.dress(root, base, W, D, H, "library", 5)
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
	R.banner(F, W / 2 - 15, 12, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.5)
	FU.window(F, 20, 28, D - 1, 20, 36); FU.window(F, W - 40, 28, D - 1, 20, 36)
	FU.chandelier(F, W / 2, H - 26, tz + 14, 16)
	R.dress(root, base, W, D, H, "council", 6)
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
		C.build(root, F.at(x + 8, 6, D - 26), person({ armor = PLATE, head = "greathelm" }))
	end
	for i = 0, 3 do FU.torch(F.sub(30 + i * 64, 0, D - 3), 0, 30, 0) end
	R.dress(root, base, W, D, H, "gallery", 7)
end
S.kitchen = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "bricks")
	F.b(8, 0, D - 16, 3 * BL, 3 * BL, 16, "bricks"); F.b(14, 0, D - 17, 36, 24, 6, "black")
	local fire = F.b(20, 0, D - 15, 24, 8, 6, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 32; l.Brightness = 2.4; l.Parent = fire
	F.b(28, 8, D - 26, 12, 10, 12, "darkiron"); F.b(29, 18, D - 25, 10, 1, 10, nil, hx("8a6a3a"))
	F.b(33, 18, D - 20, 1, 30, 1, nil, hx("2a2a2e"))
	F.b(4 * BL, 0, D - BL, BL, BL, BL, { "furnace", "cobble" }); F.b(5 * BL, 0, D - BL, BL, BL, BL, { "furnace", "cobble" })
	FU.table(F.sub(W / 2 - 24, 0, 54), 64, 18, "oak", 16)
	F.b(W / 2 - 8, 16, 58, 14, 1, 9, "spruce"); F.b(W / 2, 17, 60, 6, 3, 4, nil, hx("c88a5a")); F.b(W / 2 + 12, 16, 58, 6, 4, 6, nil, hx("d8a050"))
	F.b(W / 2 - 20, 16, 60, 8, 5, 8, "darkiron"); F.b(W / 2 + 24, 16, 57, 10, 3, 10, nil, hx("6a8a3a"))
	FU.barrel(F, W - 20, D - 18); FU.barrel(F, W - 36, D - 18); FU.barrel(F, W - 20, D - 34)
	F.b(W - 2 * BL, 0, D - 64, BL, 8, BL, "hay")
	for i = 0, 3 do F.b(70 + i * 12, H - 22, D - 30, 4, 10, 4, nil, hx("8a4a2a")); F.b(71.5 + i * 12, H - 12, D - 28.5, 1, 6, 1, nil, hx("c8b890")) end
	FU.torch(F.sub(W - 12, 0, D - 3), 0, 30, 0)
	R.dress(root, base, W, D, H, "kitchen", 8)
end
S.dungeon = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 8, 4, "deepslate", "darkbrick", "deepslate")
	local bz = D - 46
	for x = 0, W - 2, 6 do
		if not (x > 36 and x < 66) and not (x > W - 66 and x < W - 36) then F.b(x, 0, bz, 1.4, H, 1.4, "darkiron") end
	end
	F.b(0, H - 4, bz, W, 2, 2, "darkiron")
	for _, sg in ipairs({ { 0, 36 }, { 66, W - 66 }, { W - 36, W } }) do F.b(sg[1], 20, bz, sg[2] - sg[1], 1.4, 1.4, "darkiron") end
	F.b(W / 2 - 4, 0, bz, 8, H, 46, "darkbrick")
	F.b(38, 0, bz - 24, 2, 52, 24, "darkiron"); F.b(W - 64, 0, bz - 24, 2, 52, 24, "darkiron")
	F.b(6, 0, D - 26, 34, 2, 22, "hay"); F.b(W - 44, 0, D - 26, 34, 2, 22, "hay")
	FU.stool(F.sub(70, 0, D - 26))
	F.b(W - 30, 30, D - 3, 1, 14, 1, "darkiron"); F.b(W - 32, 28, D - 4, 5, 3, 3, "darkiron")
	FU.torch(F.sub(W / 2 - 1, 0, bz - 2), 0, 28, 0)
	FU.barrel(F, W - 22, 16)
	R.dress(root, base, W, D, H, "dungeon", 9)
end
S.tower = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 9, 9, 7, "cobble", "stonebrick")
	local n = 0
	for i = 0, 7 do F.b(i * BL, 8 * i, D - BL, BL, 8, BL, "cobble") n = i end
	for i = 0, 5 do F.b(W - BL, 8 * (n + 1 + i), D - 2 * BL - i * BL, BL, 8, BL, "cobble") end
	for _, x in ipairs({ 2 * BL, 5 * BL }) do F.b(x, 70, D - 1, 4, 22, 1, nil, hx("1a1816")) end
	F.b(-1, 30, 3 * BL, 1, 22, 4, nil, hx("1a1816"))
	F.b(BL, 0, 3 * BL, 4, 26, 36, "darkoak"); F.b(BL, 24, 3 * BL, 6, 2, 36, "darkoak")
	for i = 0, 3 do C.weapon(root, F.at(BL + 3, 2, 3 * BL + 6 + i * 9) * CFrame.Angles(0, math.pi / 2, 0), ({ "spear", "halberd", "spear", "staff" })[i + 1]) end
	R.banner(F, 3 * BL, 40, D - BL - 2, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.3)
	FU.torch(F.sub(W - BL - 2, 0, 3 * BL), 0, 30, 0)
	FU.chest(F, 2 * BL, 2 * BL)
	R.dress(root, base, W, D, H, "tower", 10)
end
S.salon = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "darkoak", "stonebrick")
	FU.rug(F, 20, 24, W - 40, D - 50, "red", "black")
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
	local function sofa(Fs) FU.bench(Fs, 40, "darkoak", true); Fs.b(1, 6, 1, 38, 2, 8, "blue"); Fs.b(-2, 0, 0, 2, 12, 10, "darkoak"); Fs.b(40, 0, 0, 2, 12, 10, "darkoak") end
	sofa(F.sub(36, 0, 44, 3)); sofa(F.sub(W - 36, 0, 84, 1))
	FU.table(F.sub(W / 2 - 14, 0, 50), 28, 22, "darkoak", 10)
	F.b(W / 2 - 6, 10, 56, 2, 4, 2, "gold"); F.b(W / 2 + 4, 10, 60, 2, 4, 2, "gold")
	R.dress(root, base, W, D, H, "salon", 11)
end
S.bedroom = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 5, "oak", "stonebrick")
	FU.rug(F, 20, 20, 90, 60, "red", "yellow")
	FU.bed(F.sub(W / 2 - 9, 0, D - 36), "blue")
	F.b(W / 2 - 26, 0, D - 16, 12, 12, 12, "spruce"); FU.candle(F, W / 2 - 21, 12, D - 11)
	F.b(W / 2 + 14, 0, D - 16, 12, 12, 12, "spruce"); FU.candle(F, W / 2 + 19, 12, D - 11)
	F.b(4, 0, D - 22, 28, 40, 18, "darkoak"); F.b(17.5, 2, D - 23, 1, 36, 1, nil, hx("2a1a10"))
	F.b(13, 18, D - 23.4, 2, 2, 0.6, nil, hx("c9a227")); F.b(21, 18, D - 23.4, 2, 2, 0.6, nil, hx("c9a227"))
	FU.chest(F, W / 2 - 7, D - 52)
	FU.window(F, W - 40, 26, D - 1, 22, 34)
	F.b(W - 46, 0, 32, 8, 8, 8, "barrel")
	R.dress(root, base, W, D, H, "bedroom", 12)
end
S.treasury = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 4, "tile", "stonebrick", "stonebrick")
	for _, q in ipairs({ { 4, D - 34, 3 }, { W - 52, D - 34, 3 }, { 4, D - 70, 2 } }) do
		for s = 0, q[3] - 1 do F.b(q[1] + s * 4, s * 8, q[2] + s * 3, 48 - s * 8, 8, 30 - s * 6, "gold") end
	end
	FU.chest(F, 54, D - 16, true); FU.chest(F, 72, D - 16, true); FU.chest(F, W - 70, 40, true)
	F.b(W / 2 - 8, 0, D - 50, 16, 20, 16, "quartz"); F.b(W / 2 - 10, 20, D - 52, 20, 2, 20, "red")
	for i = 0, 3 do F.b(W / 2 - 4 + (i % 2) * 6, 22, D - 46 + math.floor(i / 2) * 6, 2, 5, 2, "gold") end
	F.b(W / 2 - 5, 22, D - 47, 10, 2, 10, "gold")
	FU.table(F.sub(W / 2 - 18, 0, 30), 36, 16, "darkoak", 15)
	F.b(W / 2 - 10, 15, 34, 6, 3, 6, "gold"); F.b(W / 2 + 2, 15, 33, 10, 1, 8, "parchment")
	FU.chair(F.sub(W / 2 + 6, 0, 48, 2), "darkoak", "red")
	FU.torch(F.sub(W / 2 - 1, 0, D - 3), 0, 26, 0)
	R.dress(root, base, W, D, H, "treasury", 13)
end
S.forge = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "stonebrick")
	F.b(8, 0, D - 30, 52, 18, 30, "bricks"); F.b(14, 18, D - 26, 40, 2, 20, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff8a30"); l.Range = 36; l.Brightness = 3; l.Parent = F.b(20, 19, D - 20, 28, 1, 10, "fire")
	F.b(12, 40, D - 30, 44, 8, 30, "bricks"); F.b(20, 48, D - 22, 28, H - 48, 22, "bricks")
	F.b(60, 10, D - 22, 14, 6, 12, nil, hx("6a4a2a")); F.b(60, 16, D - 22, 14, 1, 12, "darkoak")
	local A = F.sub(W / 2 + 4, 0, 50)
	A.b(0, 0, 0, 12, 8, 12, "log"); A.b(1, 8, 3, 10, 4, 6, "darkiron"); A.b(-4, 12, 2, 20, 4, 8, "darkiron"); A.b(16, 13, 4, 4, 2, 4, "darkiron")
	A.b(2, 16, 4, 8, 1, 3, nil, hx("ff8a3a"))
	FU.barrel(F, W - 72, 52); F.b(W - 71, 15, 53, 12, 0.6, 12, nil, hx("3a5a7a"))
	F.b(W - 6, 0, D - 60, 6, 36, 50, "darkoak")
	for i = 0, 4 do C.weapon(root, F.at(W - 8, 4, D - 54 + i * 10) * CFrame.Angles(0, math.pi / 2, 0), ({ "sword", "axe", "longsword", "mace", "dagger" })[i + 1]) end
	FU.chest(F, W - 44, D - 16)
	FU.torch(F.sub(W - 40, 0, D - 3), 0, 30, 0)
	R.dress(root, base, W, D, H, "forge", 14)
end
local function hearth(F, x, z, w, mat, range)
	F.b(x, 0, z, w, 36, 12, mat or "bricks"); F.b(x + 8, 0, z - 1, w - 16, 22, 6, "black")
	local fire = F.b(x + w / 2 - 9, 0, z + 1, 18, 7, 4, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = range or 32; l.Brightness = 2.2; l.Parent = fire
end
local function mug(F, x, y, z) F.b(x, y, z, 3, 4, 3, "darkoak"); F.b(x + 0.5, y + 3.6, z + 0.5, 2, 0.6, 2, nil, hx("e8d8a8")) end
local function plinth(root, C, F, x, z, armor, head, plume)
	F.b(x - 8, 0, z - 8, 16, 6, 16, "quartz")
	C.build(root, F.at(x, 6, z), person({ armor = armor, head = head, plume = plume }))
end
local IRON = { pat = "plate", base = "8b929c", light = "b8c0c8", dark = "5d636c", extra = "3a3f46", gauntlet = true, sabaton = true }
local GOLD = { pat = "plate", base = "d4af37", light = "f0d878", dark = "9a7a20", extra = "a3202a", gauntlet = true, sabaton = true }
local BRIG = { pat = "brig", base = "8a2a2a", light = "a83a3a", dark = "5a1a1a", extra = "eac344" }
local STONE = { pat = "plate", base = "9a958c", light = "b8b3a8", dark = "6e6a62", extra = "6e6a62", gauntlet = true, sabaton = true }
S.tavern = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "oak", "stonebrick")
	FU.table(F.sub(26, 0, D - 34), 60, 14, "darkoak", 16)
	F.b(26, 16, D - 34, 60, 1, 14, "spruce")
	mug(F, 34, 17, D - 30); mug(F, 52, 17, D - 28); mug(F, 72, 17, D - 31)
	FU.barrel(F, 102, D - 16); FU.barrel(F, 118, D - 16); F.b(106, 16, D - 15, 14, 16, 14, { "barrel", "barreltop" })
	hearth(F, W - 64, D - 12, 52)
	FU.table(F.sub(52, 0, 40), 26, 24, "spruce", 15); mug(F, 58, 15, 48); mug(F, 70, 15, 52)
	FU.stool(F.sub(34, 0, 46)); FU.stool(F.sub(82, 0, 46))
	FU.table(F.sub(126, 0, 54), 26, 24, "spruce", 15); mug(F, 134, 15, 62)
	FU.stool(F.sub(108, 0, 60))
	FU.chandelier(F, W / 2, H - 26, 58, 12)
	R.dress(root, base, W, D, H, "tavern", 15)
end
S.market = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 10, 5, "cobble", "stonebrick")
	local goods = { { "c83a2a", "e8a030", "6a9a3a" }, { "e8e2cc", "2c4aa0", "a3232d" }, { "d4af37", "9a958c", "6a2c8a" } }
	for i, x in ipairs({ 24, 96, 168 }) do
		local z = D - 54
		FU.table(F.sub(x, 0, z), 34, 14, "spruce", 16)
		for _, q in ipairs({ { 0, 0 }, { 32, 0 }, { 0, 12 }, { 32, 12 } }) do F.b(x + q[1], 16, z + q[2], 2, 20, 2, "darkoak") end
		for s = 0, 5 do F.b(x - 2 + s * 6.33, 36, z - 3, 6.33, 2, 20, (s % 2 == 0) and ({ "red", "blue", "green" })[i] or "white") end
		for g = 0, 2 do F.b(x + 3 + g * 10, 16, z + 3, 8, 4, 8, nil, hx(goods[i][g + 1])) end
	end
	local cx0, cz0 = 30, 34
	F.b(cx0, 8, cz0, 40, 3, 22, "spruce"); F.b(cx0, 11, cz0, 40, 6, 2, "spruce"); F.b(cx0, 11, cz0 + 20, 40, 6, 2, "spruce"); F.b(cx0 + 38, 11, cz0, 2, 6, 22, "spruce")
	for _, z in ipairs({ cz0 - 2, cz0 + 22 }) do F.b(cx0 + 12, 0, z, 12, 12, 2, "darkoak"); F.b(cx0 + 17, 5, z - 0.4, 2, 2, 2.8, "darkiron") end
	F.b(cx0 - 14, 9, cz0 + 9, 14, 2, 2, "darkoak")
	F.b(cx0 + 4, 11, cz0 + 3, 14, 12, 14, "crate"); F.b(cx0 + 20, 11, cz0 + 4, 12, 8, 12, nil, hx("c83a2a")); F.b(cx0 + 22, 19, cz0 + 6, 8, 3, 8, nil, hx("e8a030"))
	FU.chandelier(F, W / 2, H - 26, 60, 14)
	R.dress(root, base, W, D, H, "market", 16)
end
S.armoury = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "cobble", "stonebrick")
	plinth(root, C, F, 30, D - 22, IRON, "kettle")
	plinth(root, C, F, 62, D - 22, BRIG, "helm")
	plinth(root, C, F, W - 62, D - 22, PLATE, "greathelm", "c8263a")
	plinth(root, C, F, W - 30, D - 22, GOLD, "crowned")
	FU.table(F.sub(W / 2 - 24, 0, 52), 48, 18, "darkoak", 16)
	F.b(W / 2 - 18, 16, 56, 10, 2, 8, "iron"); F.b(W / 2 - 4, 16, 55, 8, 1, 10, "iron"); F.b(W / 2 + 8, 16, 57, 10, 3, 6, "darkiron")
	FU.torch(F.sub(W / 2 - 1, 0, D - 3), 0, 30, 0)
	R.dress(root, base, W, D, H, "armoury", 17)
end
S.training = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 14, 10, 6, "spruce", "stonebrick")
	F.b(W / 2 - 44, 0, 28, 88, 1, 74, "darkoak"); F.b(W / 2 - 42, 0.1, 30, 84, 1, 70, "hay")
	for _, x in ipairs({ 44, W - 52 }) do
		F.b(x, 0, D - 40, 4, 30, 4, "log"); F.b(x - 6, 16, D - 43, 16, 16, 10, "hay"); F.b(x - 3, 32, D - 41, 10, 8, 8, "hay"); F.b(x - 12, 26, D - 40, 28, 3, 3, "log")
	end
	local tx = W / 2 - 12
	F.b(tx, 28, D - 3, 24, 24, 2, "white"); F.b(tx + 3, 31, D - 3.6, 18, 18, 1, "red"); F.b(tx + 7, 35, D - 4.2, 10, 10, 1, "white"); F.b(tx + 10, 38, D - 4.8, 4, 4, 1, "yellow")
	FU.bench(F.sub(18, 0, 22, 3), 44, "darkoak", true)
	FU.torch(F.sub(40, 0, D - 3), 0, 34, 0); FU.torch(F.sub(W - 42, 0, D - 3), 0, 34, 0)
	R.dress(root, base, W, D, H, "training", 18)
end
S.infirmary = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "oak", "stonebrick")
	for i, x in ipairs({ 14, 60, 106, 152 }) do
		FU.bed(F.sub(x, 0, D - 36), "white")
		if i < 4 then F.b(x + 22, 0, D - 14, 12, 12, 12, "spruce"); FU.candle(F, x + 27, 12, D - 9) end
	end
	FU.table(F.sub(W / 2 - 18, 0, 40), 36, 16, "oak", 15)
	F.b(W / 2 - 12, 15, 44, 6, 3, 6, "porcelain"); F.b(W / 2, 15, 45, 6, 3, 6, "porcelain"); F.b(W / 2 + 10, 15, 44, 4, 6, 4, "leaves")
	FU.stool(F.sub(W - 46, 0, 40))
	FU.window(F, W / 2 - 10, 30, D - 1, 20, 34)
	R.dress(root, base, W, D, H, "infirmary", 19)
end
S.baths = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 10, 5, "tile", "stonebrick")
	local px, pz, pw, pd = W / 2 - 52, 46, 104, 60
	F.b(px, 0, pz, pw, 4, 4, "stonebrick"); F.b(px, 0, pz + pd - 4, pw, 4, 4, "stonebrick"); F.b(px, 0, pz, 4, 4, pd, "stonebrick"); F.b(px + pw - 4, 0, pz, 4, 4, pd, "stonebrick")
	F.b(px + 4, 0, pz + 4, pw - 8, 2.5, pd - 8, nil, hx("1f4f7a")); F.b(px + 8, 2.5, pz + 8, pw - 16, 0.4, pd - 16, nil, hx("2f6a9a"))
	for i = 0, 3 do F.b(px + 14 + i * 22, 2.9, pz + 12 + (i % 2) * 18, 10, 0.2, 2, nil, hx("5a90c0")) end
	FU.bench(F.sub(10, 0, D - 16), 40, "spruce", false); FU.bench(F.sub(W - 50, 0, D - 16), 40, "spruce", false)
	FU.chandelier(F, W / 2, H - 26, pz + pd / 2, 14)
	R.banner(F, W / 2 - 12, 24, D - 4, hx("2a8a9a"), hx("e8e2cc"), "stripes", 1.3)
	R.dress(root, base, W, D, H, "baths", 20)
end
S.carpentry = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "spruce", "stonebrick")
	FU.table(F.sub(W / 2 - 30, 0, 52), 60, 18, "oak", 16)
	F.b(W / 2 - 24, 16, 55, 30, 2, 12, "oak"); F.b(W / 2 + 12, 16, 56, 8, 6, 8, "crate")
	for _, x in ipairs({ 24, 56 }) do F.b(x, 0, 34, 3, 14, 3, "oak"); F.b(x, 0, 46, 3, 14, 3, "oak"); F.b(x, 14, 34, 3, 2, 15, "oak") end
	F.b(20, 16, 38, 44, 2, 8, "oak")
	for s = 0, 3 do F.b(W - 60, s * 3, D - 18, 48, 3, 14, (s % 2 == 0) and "oak" or "spruce") end
	for s = 0, 2 do F.b(14, s * 7, D - 22 + s, 36, 7, 7, { "log", "logtop" }) end
	FU.torch(F.sub(W / 2, 0, D - 3), 0, 30, 0)
	R.dress(root, base, W, D, H, "carpentry", 21)
end
S.tailorshop = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "oak", "stonebrick")
	local lx = 16
	F.b(lx, 0, D - 22, 3, 34, 3, "darkoak"); F.b(lx + 33, 0, D - 22, 3, 34, 3, "darkoak"); F.b(lx, 32, D - 22, 36, 3, 3, "darkoak"); F.b(lx, 12, D - 26, 36, 2, 8, "darkoak")
	F.b(lx + 3, 14, D - 21.5, 30, 18, 1, "red")
	FU.stool(F.sub(lx + 12, 0, D - 40))
	for i, col in ipairs({ "a3232d", "2c4aa0", "d8a92a" }) do FU.barrel(F, W - 70 + (i - 1) * 18, D - 18); F.b(W - 69 + (i - 1) * 18, 15.6, D - 17, 12, 0.6, 12, nil, hx(col)) end
	FU.table(F.sub(W / 2 - 22, 0, 46), 44, 18, "oak", 15)
	for i, m in ipairs({ "blue", "green", "purple", "yellow" }) do F.b(W / 2 - 18 + (i - 1) * 10, 15, 49, 8, 5, 12, m) end
	F.b(W - 30, 0, 34, 3, 30, 3, "darkoak"); F.b(W - 30, 0, 60, 3, 30, 3, "darkoak"); F.b(W - 30, 28, 34, 3, 2, 29, "darkoak")
	for i, m in ipairs({ "red", "blue", "white", "green", "purple" }) do F.b(W - 31, 6, 36 + (i - 1) * 5, 5, 22, 4, m) end
	R.dress(root, base, W, D, H, "tailorshop", 22)
end
S.scriptorium = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "spruce", "stonebrick")
	FU.shelf(F.sub(0, 0, D - BL), 4, 3); FU.shelf(F.sub(8 * BL, 0, D - BL), 4, 3)
	FU.window(F, 4 * BL + 12, 26, D - 1, 40, 40)
	for i, x in ipairs({ 14, W / 2 - 12, W - 38 }) do
		FU.table(F.sub(x, 0, 64), 24, 14, "darkoak", 15)
		F.b(x + 2, 15, 66, 20, 2, 10, "darkoak"); F.b(x + 4, 17, 67, 14, 0.6, 8, "parchment")
		FU.candle(F, x + 20, 15, 74, i == 2)
		FU.stool(F.sub(x + 6, 0, 82))
	end
	FU.table(F.sub(W / 2 - 30, 0, 24), 60, 22, "darkoak", 15)
	F.b(W / 2 - 26, 15, 26, 52, 0.6, 18, "parchment")
	for i, col in ipairs({ "2a4aa8", "a3202a", "2f7a3a", "d8a92a" }) do F.b(W / 2 - 20 + i * 10, 15.6, 30 + (i % 2) * 6, 2, 4, 2, nil, hx(col)) end
	R.dress(root, base, W, D, H, "scriptorium", 23)
end
S.alchemy = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 11, 9, 5, "cobble", "darkbrick")
	FU.shelf(F.sub(0, 0, D - BL), 3, 2)
	for i = 0, 5 do F.b(4 + i * 7, 2 * BL + 1, D - 12, 4, 6, 4, "glass") end
	F.b(W - 60, 0, D - 34, 30, 4, 24, "cobble")
	local fire = F.b(W - 54, 4, D - 28, 18, 3, 12, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("7aff7a"); l.Range = 24; l.Brightness = 1.2; l.Parent = fire
	F.b(W - 56, 7, D - 32, 22, 14, 20, "darkiron"); F.b(W - 53, 21, D - 29, 16, 0.6, 14, nil, hx("5ad06a"))
	FU.table(F.sub(W / 2 - 28, 0, 48), 56, 18, "darkoak", 16)
	for i, col in ipairs({ "c83a3a", "3a7ac8", "5ad06a", "d8a92a", "9a4ac8" }) do
		F.b(W / 2 - 22 + (i - 1) * 10, 16, 54, 6, 6, 6, nil, hx(col)); F.b(W / 2 - 20.5 + (i - 1) * 10, 22, 55.5, 3, 4, 3, "glass")
	end
	FU.candle(F, W / 2 + 26, 16, 52)
	R.dress(root, base, W, D, H, "alchemy", 24)
end
S.jeweler = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 4, "darkoak", "stonebrick")
	FU.table(F.sub(W / 2 - 24, 0, 50), 48, 16, "darkoak", 15)
	F.b(W / 2 - 6, 15, 54, 12, 3, 8, "gold")
	for i, col in ipairs({ "c8263a", "2f62c8", "2fa45a", "8fd0ff", "9a4ac8" }) do F.b(W / 2 - 20 + (i - 1) * 4, 15, 56, 2, 2, 2, nil, hx(col)) end
	FU.candle(F, W / 2 + 16, 15, 54)
	FU.chair(F.sub(W / 2 + 6, 0, 68, 2), "darkoak", "purple")
	for _, x in ipairs({ 12, W - 44 }) do
		F.b(x, 0, D - 22, 32, 14, 16, "oak"); F.b(x + 2, 14, D - 20, 28, 1, 12, "red")
		F.b(x + 6, 15, D - 18, 6, 2, 6, "gold"); F.b(x + 18, 15, D - 17, 4, 3, 4, nil, hx("2f62c8"))
		F.b(x, 15, D - 22, 32, 10, 1, "glass"); F.b(x, 15, D - 7, 32, 10, 1, "glass"); F.b(x, 25, D - 22, 32, 1, 16, "glass")
	end
	R.dress(root, base, W, D, H, "jeweler", 25)
end
S.music = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "oak", "stonebrick")
	FU.rug(F, W / 2 - 40, 50, 80, 60, "purple", "yellow")
	local hx0 = W / 2 - 30
	F.b(hx0, 0, D - 46, 6, 3, 6, "gold"); F.b(hx0 + 1, 3, D - 45, 3, 36, 3, "gold"); F.b(hx0 + 1, 36, D - 45, 22, 3, 3, "gold"); F.b(hx0 + 20, 12, D - 45, 3, 26, 3, "gold")
	for s = 0, 5 do F.b(hx0 + 5 + s * 2.6, 6 + s * 1.6, D - 44, 0.4, 30 - s * 3, 0.4, nil, hx("efe6cc")) end
	FU.stool(F.sub(W / 2 + 14, 0, D - 46))
	F.b(W / 2 + 22, 10, D - 46, 8, 10, 2, "oak"); F.b(W / 2 + 25, 20, D - 46, 2, 10, 1.4, "darkoak")
	FU.bench(F.sub(82, 0, 34, 2), 52, "darkoak", true); FU.bench(F.sub(W - 30, 0, 34, 2), 52, "darkoak", true) -- the audience faces the players
	FU.chandelier(F, W / 2, H - 26, 72, 14)
	R.dress(root, base, W, D, H, "music", 26)
end
S.ballroom = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 16, 11, 6, "checker", "stonebrick")
	for _, x in ipairs({ 2 * BL, W - 2 * BL - 20 }) do for _, z in ipairs({ 2 * BL, 7 * BL }) do FU.pillar(F, x, z, H) end end
	F.b(W / 2 - 40, 0, D - 34, 80, 6, 34, "darkoak")
	FU.stool(F.sub(W / 2 - 22, 6, D - 24))
	for _, x in ipairs({ W / 2 - 64, W / 2, W / 2 + 64 }) do FU.chandelier(F, x, H - 28, 72, 14) end
	R.banner(F, 24, 30, D - 4, hx("6a2c8a"), hx("d4af37"), "bordure", 1.4); R.banner(F, W - 50, 30, D - 4, hx("6a2c8a"), hx("d4af37"), "bordure", 1.4)
	R.dress(root, base, W, D, H, "ballroom", 27)
end
S.royal = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 10, 5, "darkoak", "stonebrick")
	FU.rug(F, 24, 24, W - 48, D - 50, "purple", "yellow")
	local bx = W / 2 - 12
	F.b(bx, 0, D - 42, 24, 3, 38, "darkoak"); F.b(bx + 1, 3, D - 41, 22, 6, 36, "white"); F.b(bx + 1, 9, D - 41, 22, 1, 24, "red"); F.b(bx + 2, 9, D - 14, 20, 3, 8, "white")
	for _, q in ipairs({ { 0, 0 }, { 22, 0 }, { 0, 36 }, { 22, 36 } }) do F.b(bx + q[1], 0, D - 42 + q[2], 2, 50, 2, "gold") end
	F.b(bx - 1, 50, D - 43, 26, 3, 40, "red"); F.b(bx - 1, 30, D - 6, 26, 20, 2, "red")
	FU.table(F.sub(20, 0, 50), 34, 16, "darkoak", 15); F.b(26, 15, 54, 12, 0.6, 8, "parchment"); FU.candle(F, 46, 15, 56)
	FU.highchair(F.sub(18, 0, 56), "darkoak", "purple")
	F.b(W - 36, 0, D - 24, 28, 40, 18, "darkoak"); F.b(W - 22.5, 2, D - 25, 1, 36, 1, nil, hx("2a1a10"))
	FU.window(F, 20, 28, D - 1, 20, 36)
	R.dress(root, base, W, D, H, "royal", 28)
end
S.wintergarden = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 10, 6, "tile", "stonebrick")
	for _, x in ipairs({ 24, W - 54 }) do FU.window(F, x, 24, D - 1, 30, 52) end
	R.banner(F, W / 2 - 12, 24, D - 4, hx("2f7a3a"), hx("e8e2cc"), "pale", 1.4)
	local fx, fz = W / 2, 70
	F.b(fx - 24, 0, fz - 24, 48, 6, 48, "quartz"); F.b(fx - 20, 1, fz - 20, 40, 5.4, 40, nil, hx("4a8ac0"))
	F.b(fx - 3, 6, fz - 3, 6, 18, 6, "quartz"); F.b(fx - 8, 24, fz - 8, 16, 3, 16, "quartz"); F.b(fx - 6, 26.4, fz - 6, 12, 0.6, 12, nil, hx("7ab4e0"))
	for _, x in ipairs({ 8, W - 40 }) do F.b(x, 0, 30, 32, 6, 14, "stonebrick"); F.b(x + 1, 6, 31, 30, 10, 12, "leaves") end
	FU.bench(F.sub(20, 0, D - 34), 40, "darkoak", true)
	R.dress(root, base, W, D, H, "wintergarden", 29)
end
S.crypt = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 4, "deepslate", "darkbrick", "deepslate")
	for _, x in ipairs({ 36, W - 64 }) do
		F.b(x, 0, D - 58, 28, 14, 42, "stonebrick"); F.b(x - 2, 14, D - 60, 32, 2, 46, "quartz")
		for k = 0, 2 do F.b(x + 4 + k * 8, 4, D - 58.6, 4, 6, 0.6, "darkbrick") end
		C.build(root, F.at(x + 14, 18.5, D - 54) * CFrame.Angles(math.pi / 2, 0, 0), person({ armor = STONE, head = "greathelm" }))
		F.b(x + 6, 16, D - 22, 4, 10, 4, "darkiron"); FU.candle(F, x + 7.3, 26, D - 20.7)
		F.b(x + 18, 16, D - 22, 4, 10, 4, "darkiron"); FU.candle(F, x + 19.3, 26, D - 20.7)
	end
	for _, x in ipairs({ W / 2 - 30, W / 2 + 10 }) do FU.pillar(F, x, D - 26, H) end
	FU.torch(F.sub(W / 2 - 1, 0, D - 3), 0, 26, 0)
	R.dress(root, base, W, D, H, "crypt", 30)
end
S.cellar = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 4, "cobble", "stonebrick")
	for i = 0, 5 do
		local x = 10 + i * 19
		F.b(x - 1, 0, D - 18, 16, 2, 16, "darkoak"); F.b(x, 2, D - 17, 14, 15, 14, { "barrel", "barreltop" })
		F.b(x - 1, 17, D - 18, 16, 2, 16, "darkoak"); F.b(x, 19, D - 17, 14, 15, 14, { "barrel", "barreltop" })
		F.b(x + 6, 8, D - 17.6, 2, 2, 0.6, "darkiron")
	end
	F.b(W - 52, 0, 44, 36, 26, 36, { "barrel", "barreltop" }); F.b(W - 48, 26, 48, 28, 1, 28, nil, hx("c89a4a"))
	F.b(W - 60, 0, 52, 8, 12, 20, "darkoak")
	FU.table(F.sub(30, 0, 40), 30, 16, "oak", 15); mug(F, 36, 15, 44); mug(F, 46, 15, 46)
	FU.torch(F.sub(W / 2, 0, D - 19), 0, 24, 0)
	R.dress(root, base, W, D, H, "cellar", 31)
end
S.bakery = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 10, 8, 4, "cobble", "stonebrick")
	local ox = 14
	F.b(ox, 0, D - 40, 48, 12, 38, "bricks"); F.b(ox + 4, 12, D - 36, 40, 10, 32, "bricks"); F.b(ox + 10, 22, D - 30, 28, 8, 22, "bricks")
	F.b(ox + 16, 4, D - 41, 16, 10, 2, "black")
	local fire = F.b(ox + 18, 4, D - 40, 12, 5, 4, "fire")
	local l = Instance.new("PointLight"); l.Color = hx("ff9a40"); l.Range = 28; l.Brightness = 2.2; l.Parent = fire
	FU.table(F.sub(W / 2 - 6, 0, 46), 48, 18, "oak", 16)
	for i = 0, 4 do F.b(W / 2 - 2 + i * 9, 16, 50 + (i % 2) * 4, 7, 3, 5, nil, hx("c8883a")) end
	F.b(W / 2 + 30, 16, 50, 8, 1, 10, nil, hx("efe6cc"))
	for s = 0, 2 do F.b(W - 28, 0, D - 20 + s * 2, 12, 9, 11, "sack") end
	R.dress(root, base, W, D, H, "bakery", 32)
end
S.antechamber = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 7, 5, "tile", "stonebrick")
	FU.rug(F, W / 2 - 16, 0, 32, D, "red", "yellow")
	FU.door(F, W / 2 - 16, D - 2)
	FU.bench(F.sub(18, 0, 30, 3), 44, "darkoak", true)
	FU.table(F.sub(W - 52, 0, 34), 30, 16, "darkoak", 15); F.b(W - 46, 15, 38, 12, 1, 8, "parchment"); FU.candle(F, W - 28, 15, 40)
	FU.chair(F.sub(W - 40, 0, 52, 2), "darkoak", "red")
	R.banner(F, 14, 26, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.3); R.banner(F, W - 40, 26, D - 4, hx("2a4aa8"), hx("e8e2cc"), "chevron", 1.3)
	R.dress(root, base, W, D, H, "antechamber", 33)
end
S.trophies = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 5, "darkoak", "stonebrick")
	FU.rug(F, W / 2 - 20, 20, 40, D - 40, "red", "yellow")
	plinth(root, C, F, W / 2, D - 24, GOLD, "winged")
	for i, x in ipairs({ 30, 70, W - 70, W - 30 }) do
		F.b(x - 6, 0, D - 50, 12, 18, 12, "quartz"); F.b(x - 7, 18, D - 51, 14, 1, 14, "red")
		if i == 1 or i == 4 then F.b(x - 3, 19, D - 47, 6, 3, 6, "gold"); F.b(x - 2, 22, D - 46, 4, 5, 4, "gold"); F.b(x - 3, 27, D - 47, 6, 1, 6, "gold")
		else C.weapon(root, F.at(x, 19, D - 44) * CFrame.Angles(0, 0, (i == 2) and 0.35 or -0.35), "longsword") end
	end
	local pats = { "pale", "chevron", "bend", "chequy" }
	local cols = { { "2a4aa8", "e8e2cc" }, { "a3202a", "2a2830" }, { "2f7a3a", "eac344" }, { "6a2c8a", "e8e2cc" } }
	for i = 0, 3 do R.banner(F, 8 + i * 22 + ((i >= 2) and 100 or 0), 30, D - 4, hx(cols[i + 1][1]), hx(cols[i + 1][2]), pats[i + 1], 1.1) end
	FU.chandelier(F, W / 2, H - 26, 60, 14)
	R.dress(root, base, W, D, H, "trophies", 34)
end
local function towerStair(F, W, D)
	local n = 0
	for i = 0, 7 do F.b(i * BL, 8 * i, D - BL, BL, 8, BL, "cobble") n = i end
	for i = 0, 5 do F.b(W - BL, 8 * (n + 1 + i), D - 2 * BL - i * BL, BL, 8, BL, "cobble") end
end
local function glow(part, col, range, br)
	local l = Instance.new("PointLight"); l.Color = hx(col); l.Range = range or 20; l.Brightness = br or 1.6; l.Parent = part
end
S.magetower = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 9, 9, 7, "deepslate", "stonebrick")
	towerStair(F, W, D)
	F.b(W / 2 - 30, 0, 30, 60, 0.6, 60, "purple")
	for _, q in ipairs({ { -22, -22 }, { 22, -22 }, { -22, 22 }, { 22, 22 }, { 0, -26 }, { 0, 26 }, { -26, 0 }, { 26, 0 } }) do F.b(W / 2 + q[1] - 1.5, 0.6, 60 + q[2] - 1.5, 3, 0.3, 3, "gold") end
	F.b(W / 2 - 6, 0, 54, 12, 14, 12, "quartz"); F.b(W / 2 - 8, 14, 52, 16, 2, 16, "quartz")
	local orb = F.b(W / 2 - 4, 16, 56, 8, 8, 8, nil, hx("7ad0ff")); orb.Name = "Flame"; glow(orb, "7ad0ff", 30, 2)
	for i, q in ipairs({ { -30, 40, 42 }, { 28, 46, 50 }, { -18, 52, 80 }, { 20, 44, 84 } }) do FU.candle(F, W / 2 + q[1], q[2], q[3], i % 2 == 0) end
	FU.shelf(F.sub(2 * BL, 0, D - BL), 3, 2)
	FU.stool(F.sub(18, 0, 28)); F.b(32, 0, 26, 14, 15, 14, "darkoak"); F.b(34, 15, 28, 10, 1, 8, "parchment")
	R.dress(root, base, W, D, H, "magetower", 35)
end
S.archives = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 9, 9, 7, "spruce", "stonebrick")
	towerStair(F, W, D)
	for j = 0, 3 do for k = 0, 4 do
			F.b(0, 4 + j * 12, 30 + k * 16, 12, 2, 14, "darkoak")
			for r = 0, 2 do F.b(2 + r * 3.4, 6 + j * 12, 32 + k * 16, 3, 3, 10, "parchment") end
	end end
	F.b(0, 0, 28, 12, 52, 2, "darkoak"); F.b(0, 0, 108, 12, 52, 2, "darkoak")
	F.b(14, 0, 60, 2, 40, 2, "oak"); F.b(14, 0, 72, 2, 40, 2, "oak")
	for y = 4, 36, 6 do F.b(14, y, 60, 2, 1.4, 14, "oak") end
	FU.table(F.sub(W / 2 + 4, 0, 34), 30, 16, "darkoak", 15); F.b(W / 2 + 10, 15, 38, 14, 1.4, 8, "books"); FU.candle(F, W / 2 + 28, 15, 40)
	FU.chair(F.sub(W / 2 + 13, 0, 52, 2), "darkoak", "red")
	FU.torch(F.sub(W / 2, 0, D - BL - 1), 0, 26, 0)
	R.dress(root, base, W, D, H, "archives", 36)
end
S.bannertower = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 9, 9, 7, "cobble", "stonebrick")
	towerStair(F, W, D)
	local cols = { { "2a4aa8", "e8e2cc", "chevron" }, { "a3202a", "2a2830", "bend" }, { "2f7a3a", "eac344", "pale" }, { "6a2c8a", "e8e2cc", "chequy" } }
	for i, c in ipairs(cols) do R.banner(F, 6 + (i - 1) * 24, 18, D - BL - 3, hx(c[1]), hx(c[2]), c[3], 1.0) end
	R.banner(F, W / 2 - 14, 76, D - 4, hx("d4af37"), hx("a3202a"), "cross", 1.5)
	F.b(16, 0, 40, 30, 4, 8, "darkoak")
	for i = 0, 2 do F.b(20 + i * 10, 0, 43, 2, 48, 2, "darkoak"); F.b(16 + i * 10, 46, 43, 10, 1.4, 1.4, "gold") end
	R.banner(F.sub(0, 0, 0), 18, 26, 42, hx("2a4aa8"), hx("e8e2cc"), "fess", 0.6)
	F.b(W - 52, 0, 34, 3, 30, 3, "darkoak"); F.b(W - 22, 0, 34, 3, 30, 3, "darkoak"); F.b(W - 52, 28, 34, 33, 3, 3, "darkoak"); F.b(W - 52, 6, 34, 33, 2, 3, "darkoak")
	F.b(W - 49, 8, 35, 27, 20, 1, "white"); F.b(W - 49, 8, 34.6, 27, 8, 1, "red")
	FU.torch(F.sub(W - BL - 2, 0, 3 * BL), 0, 30, 0)
	R.dress(root, base, W, D, H, "bannertower", 37)
end
S.cistern = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 9, 4, "cobble", "stonebrick", "stonebrick")
	local wx = 40
	F.b(wx, -BL + 2, 36, W - wx, BL - 1.2, D - 36, nil, hx("16384f")).Name = "Water"; F.b(wx + 2, 0.4, 38, W - wx - 4, 0.4, D - 40, nil, hx("1f4a68"))
	F.b(wx, 0, 34, W - wx, 2, 2, "stonebrick"); F.b(wx - 2, 0, 34, 2, 2, D - 34, "stonebrick")
	for _, x in ipairs({ wx + 28, wx + 72, wx + 116 }) do for _, z in ipairs({ 62, 104 }) do F.b(x, -BL + 2, z, 10, H + BL - 2, 10, "stonebrick"); F.b(x - 2, H - 16, z - 2, 14, 4, 14, "cobble") end end
	for i = 0, 5 do F.b(wx + 10 + i * 24, 0.8, 50 + (i % 3) * 22, 6, 0.2, 1, nil, hx("4a7a9a")) end
	F.b(wx, 0, 70, 40, 2, 16, "spruce"); for _, x in ipairs({ wx + 4, wx + 34 }) do F.b(x, -BL + 2, 72, 2, BL, 2, "spruce") end
	F.b(wx + 30, 2, 74, 3, 24, 3, "spruce"); F.b(wx + 30, 24, 74, 14, 2, 3, "spruce"); F.b(wx + 42, 8, 75, 0.6, 16, 0.6, nil, hx("8a7050"))
	F.b(wx + 39, 2, 72.5, 6, 6, 6, "barrel")
	local lan = F.b(wx + 4, 2, 66, 3, 4, 3, nil, hx("ffc04a")); lan.Name = "Flame"; glow(lan, "ffb060", 26, 1.8)
	FU.torch(F.sub(14, 0, D - 3), 0, 26, 0)
	R.dress(root, base, W, D, H, "cistern", 38)
end
S.secret = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 12, 6, 4, "cobble", "darkbrick", "darkbrick")
	for i = 0, 1 do for j = 0, 2 do F.b(20 + i * BL, j * BL, D - 18, BL, BL, BL, { "books", "oak" }) end end
	F.b(52, 0, D - 2, 30, 48, 2, nil, hx("0c0b0d"))
	for i = 0, 2 do F.b(40 + i * 2, 0, D - 16 - i * 10, BL, BL * 3, 2, { "books", "oak" }) end
	F.b(W - 70, 4, D - 4, 36, 44, 1.4, "red"); F.b(W - 70, 4, D - 5, 14, 44, 1.6, "red"); F.b(W - 72, 46, D - 5, 40, 3, 3, "darkoak")
	F.b(W - 58, 0, D - 2, 20, 36, 2, nil, hx("0c0b0d"))
	for i = 0, 3 do F.b(W - 58, -2 - i * 2, D - 4 - i * 6, 20, 2, 6, "cobble") end
	for _, q in ipairs({ { 2, H - 14, D - 8 }, { W - 14, H - 14, D - 8 } }) do F.b(q[1], q[2], q[3], 12, 0.4, 6, nil, hx("e8e6e0")); F.b(q[1] + 4, q[2] - 6, q[3] + 2, 0.4, 6, 0.4, nil, hx("e8e6e0")) end
	FU.chest(F, 8, 30)
	FU.torch(F.sub(14, 0, D - 3), 0, 24, 0)
	R.dress(root, base, W, D, H, "secret", 39)
end
S.corridor = function(root, base, C, R)
	local FU = R.FUR
	local F, W, D, H = R.shell(root, base, 16, 6, 5, "oak", "stonebrick")
	FU.rug(F, 8, 30, W - 16, 30, "blue", "yellow")
	local cols = { { "2a4aa8", "e8e2cc", "chevron" }, { "a3202a", "2a2830", "bend" }, { "2f7a3a", "eac344", "pale" } }
	for i, x in ipairs({ 30, W / 2 - 16, W - 62 }) do
		FU.door(F, x, D - 2)
		local c = cols[i]
		if R.W3 then R.W3.shield(F.root, F.at(x + 16, 52, D - 4), "mc", hx(c[1]), hx(c[2]), c[3]) end
		F.b(x + 10, 46, D - 3, 12, 4, 1, "darkoak"); F.b(x + 11, 47, D - 3.4, 10, 2, 0.4, "parchment")
		FU.torch(F.sub(x + 38, 0, D - 3), 0, 26, 0)
	end
	F.b(W - 52, 13, 34, 10, 2, 8, "white")
	R.dress(root, base, W, D, H, "corridor", 40)
end
return S
