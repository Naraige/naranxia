-- Stub Roblox services for running NaranxiaCatalog / NaranxiaProfile / NaranxiaHeroKit under plain Lua (lupa). Test only.
CLOCK = 1000
local realClock = os.clock
os.clock = function() return CLOCK end
WARNS = {}
warn = function(...) WARNS[#WARNS + 1] = table.concat({ ... }, " ") end
local function inst(class)
	local o = { ClassName = class, attrs = {}, writes = 0, kids = {} }
	function o:SetAttribute(k, v) self.attrs[k] = v; self.writes = self.writes + 1 end
	function o:GetAttribute(k) return self.attrs[k] end
	function o:Destroy() self.Parent = nil; self.dead = true end
	function o:FindFirstChild(n) return self.kids[n] end
	function o:WaitForChild(n) return self.kids[n] or { __mod = n } end
	return o
end
Instance = { new = inst }
Vector3 = { new = function(x, y, z) return { X = x, Y = y, Z = z } end }
CFrame = { new = function(x, y, z) return { X = x, Y = y, Z = z } end }
Color3 = { fromRGB = function(r, g, b) return { r, g, b } end, new = function(r, g, b) return { r, g, b } end }
Enum = setmetatable({}, { __index = function(t, k) return setmetatable({}, { __index = function(_, k2) return k .. "." .. k2 end }) end })
DELAYED = {}
-- threads: task.spawn runs a coroutine until its first task.wait; pump() resumes every waiting thread once
PARKED = {}
local function go(co, ...)
	local ok, e = coroutine.resume(co, ...)
	if not ok then error(e, 0) end
	if coroutine.status(co) ~= "dead" then PARKED[#PARKED + 1] = co end
end
task = {
	spawn = function(f, ...) go(coroutine.create(f), ...) end,
	wait = function() if coroutine.isyieldable() then coroutine.yield() end end,
	delay = function(t, f, ...) DELAYED[#DELAYED + 1] = { f, ... } end,
}
function pump(n)
	for _ = 1, n or 1 do
		local L = PARKED; PARKED = {}
		for _, co in ipairs(L) do go(co) end
	end
end
function runDelayed() local L = DELAYED; DELAYED = {}; for _, d in ipairs(L) do d[1](d[2], d[3]) end end
-- a small JSON encoder (objects with string keys, arrays, numbers, strings, booleans)
local function enc(v)
	local t = type(v)
	if t == "table" then
		local n = #v
		local cnt = 0
		for _ in pairs(v) do cnt = cnt + 1 end
		if cnt == n then
			local o = {}
			for i = 1, n do o[i] = enc(v[i]) end
			return "[" .. table.concat(o, ",") .. "]"
		end
		local keys = {}
		for k in pairs(v) do
			if type(k) ~= "string" then error("JSON: non-string key " .. tostring(k)) end
			keys[#keys + 1] = k
		end
		table.sort(keys)
		local o = {}
		for i, k in ipairs(keys) do o[i] = string.format("%q", k) .. ":" .. enc(v[k]) end
		return "{" .. table.concat(o, ",") .. "}"
	elseif t == "string" then return string.format("%q", v)
	elseif t == "number" then if v == math.floor(v) then return string.format("%d", v) end return tostring(v)
	else return tostring(v) end
end
JSON = enc
STORE = {}
STORE_FAIL = false
STUDIO = false
PASSES = {}
PLAYERS = {}
local services = {
	Players = { PlayerAdded = { Connect = function(_, f) ADDED = f end }, PlayerRemoving = { Connect = function(_, f) REMOVING = f end }, GetPlayers = function() return PLAYERS end },
	RunService = { IsStudio = function() return STUDIO end },
	HttpService = { JSONEncode = function(_, v) return enc(v) end },
	ReplicatedStorage = { WaitForChild = function(_, n) return { __mod = n } end },
	ServerScriptService = { WaitForChild = function(_, n) return { __mod = n } end },
	DataStoreService = { GetDataStore = function(_, name)
		return {
			GetAsync = function(_, k) if STORE_FAIL then error("502: API Services rejected request") end return STORE[k] end,
			SetAsync = function(_, k, v) if STORE_FAIL then error("502") end STORE[k] = enc(v); STORE_RAW = v end,
		}
	end },
	MarketplaceService = { UserOwnsGamePassAsync = function(_, uid, id) return PASSES[id] == true end, PromptGamePassPurchaseFinished = { Connect = function() end } },
}
game = { GetService = function(_, n) return services[n] end, BindToClose = function(_, f) CLOSE = f end }
workspace = inst("Workspace")
workspace.GetServerTimeNow = function() return CLOCK + 5000 end
local MODS = {}
local DIR = ...
function require(m)
	local n = m.__mod
	if MODS[n] == nil then MODS[n] = assert(loadfile(DIR .. n .. ".module.lua"))() end
	return MODS[n]
end
function newPlayer(id, name)
	local p = inst("Player")
	p.UserId, p.Name, p.DisplayName, p.Parent = id, name, name, true
	PLAYERS[#PLAYERS + 1] = p
	return p
end
table.find = table.find or function(t, v) for i = 1, #t do if t[i] == v then return i end end return nil end
