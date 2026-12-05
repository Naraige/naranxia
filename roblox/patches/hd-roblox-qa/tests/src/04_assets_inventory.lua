-- 04_assets_inventory (hd-roblox-qa): which of the game's models, sounds and data reached the place. Play mode (after the server loaded), command bar.
-- needs: units builds
-- Lists: unit templates (ReplicatedStorage.Naranxia.UnitTpl), building models (one built from each Config type), music ids, block textures, skins.
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local CFG = require(NX:WaitForChild("Config"))
local out, ok, bad = {}, 0, 0
local function chk(what, cond, hint)
	if cond then ok += 1 else bad += 1 out[#out + 1] = "MISSING  " .. what .. (hint and ("   " .. hint) or "") end
end
-- every unit of the game has its exported mesh template (server UNITMESH)
local tpl = NX:FindFirstChild("UnitTpl")
for t in pairs(E.units) do chk("unit mesh " .. t, tpl and tpl:FindFirstChild(t) ~= nil) end
-- every building of the game exists in Config, and has a block model key (models.json) rather than the old box model
for t, e in pairs(E.builds) do
	local d = CFG.BUILD and CFG.BUILD[t]
	chk("building " .. t .. " in Config", d ~= nil, e.name)
	if d then chk("building " .. t .. " block model", d.model ~= nil or d.variants ~= nil, "falls back to NaranxiaModels boxes") end
end
-- the game's seven music themes have a Roblox id
for _, th in ipairs({ "menu", "calm", "night", "battle", "boss", "triumph", "defeat" }) do
	local v = NX:GetAttribute("Mus_" .. th)
	chk("music " .. th, v ~= nil and v ~= 0 and v ~= "", "NX attribute Mus_" .. th)
end
-- data fetched by the server
chk("block textures (BlockTex)", NX:FindFirstChild("BlockTex") ~= nil)
chk("unit skins (UnitSkins)", NX:FindFirstChild("UnitSkins") ~= nil)
print(string.format("[04_assets_inventory] present %d   missing %d", ok, bad))
table.sort(out)
for _, s in ipairs(out) do print(s) end
