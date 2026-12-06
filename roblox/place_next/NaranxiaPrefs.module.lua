-- NaranxiaPrefs: the game's options (core/prefs.js pref, input/qol.js qpref, audio volumes, ui size) and key bindings (ui/settings.js KDEF / KB / kbAct),
-- kept per player on the server (DataStore NaranxiaPrefs, sent back as the player attribute "Prefs") like the game keeps them in localStorage.
-- Every script reads the same table: P.get(k), P.set(k, v), P.Changed:Connect(fn(k, v)), P.act(io) -> the action a key press stands for.
local P = {}
local Players = game:GetService("Players")
local HS = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local lp = Players.LocalPlayer
local Cmd = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia"):WaitForChild("Cmd")

-- the defaults of the game (settings.js rows)
P.DEF = {
	quests = true, ap = true, as = true, asi = 3, qi = false, pz = false, adp = false, dly = false,
	csp = 1, es = false, iz = false, bcam = true, kpan = 1,
	hba = false, rmd = true, utp = true, dst = true, osm = true, hrg = true, msgk = 1, fps = false, clk = false, rm = false,
	vM = 0.55, vS = 0.55, mbg = false, hvs = true, gfx = 1, ui = 1, glow = true, cb = false,
	keys = {}, seenIntro = false,
	assetN = 3296, -- the loading card: how many assets his last launch loaded (the total it shows from its first frame); 3296 is the count measured on 6 December 2026, for a first launch
	kh = "", -- KIDS: the first-time hints already shown (one letter each, NaranxiaKids)
}
local V = {}
local ch = Instance.new("BindableEvent")
P.Changed = ch.Event

function P.get(k)
	local v = V[k]
	if v == nil then return P.DEF[k] end
	return v
end
-- one write to the server 2 s after the last change (the server keeps one DataStore write per 7 s and player)
local dirty = false
local function flush()
	if not dirty then return end
	dirty = false
	local ok, s = pcall(HS.JSONEncode, HS, V)
	if ok and #s < 3800 then Cmd:FireServer("prefs", s) end
end
function P.set(k, v)
	if V[k] == v and type(v) ~= "table" then return end
	V[k] = v
	-- the options other scripts read as attributes (camera, sound, HUD)
	lp:SetAttribute("P_" .. k, type(v) ~= "table" and v or nil)
	ch:Fire(k, v)
	if not dirty then dirty = true task.delay(2, flush) end
end
-- what the server loaded for this player (once, at join)
local function load()
	local s = lp:GetAttribute("Prefs")
	if type(s) ~= "string" or s == "" then return end
	local ok, t = pcall(HS.JSONDecode, HS, s)
	if not ok or type(t) ~= "table" then return end
	for k, v in pairs(t) do
		if P.DEF[k] ~= nil and type(v) == type(P.DEF[k]) then V[k] = v lp:SetAttribute("P_" .. k, type(v) ~= "table" and v or nil) ch:Fire(k, v) end
	end
	P.loaded = true
end
for k, v in pairs(P.DEF) do if type(v) ~= "table" and lp:GetAttribute("P_" .. k) == nil then lp:SetAttribute("P_" .. k, v) end end
lp:GetAttributeChangedSignal("Prefs"):Connect(load)
load()
-- waits (at most t s) for the saved options to arrive
function P.ready(t)
	local t0 = os.clock()
	while not P.loaded and os.clock() - t0 < (t or 3) do task.wait(0.1) end
	return P.loaded
end

-- ===== keys (ui/settings.js KDEF, ACTL) =====
-- Roblox keeps Esc (its own menu), "/" (chat), F9 (developer console) and F11 (full screen): the game's Esc is Backspace here,
-- cannon "/" moves to F5 and forester hut F9 to F12. Actions the port does not have (move castle, rally points, ramp, wood / stone tier,
-- the King speaks aloud) are left out of the list.
P.KDEF = {
	cry = "<", charge = ">", heal = "[", iron = "]", arms = "`", rmp = "!", follow = "f1", hold = "f2", cannon = "f5",
	peasant = "1", knight = "2", spearman = "f4", archer = "3", bannerman = "4", captain = "5",
	wall = "6", gate = "7", tower = "8", path = "9", ballista = "b", trebuchet = "t", raise = "y", dig = "u",
	army = "q", idle = ".", form = "v", rotate = "r", sound = "o", wave = "n", home = "h", map = "m", upgrade = "g",
	barracks = "c", farm = "j", peas = "e", storage = "k", house = "0", academy = ";", market = ":", forester = "f12", guild = "f3",
	torch = "f6", demolish = "p", pause = " ", speed = "f", up = "w", down = "s", left = "a", right = "d", rotL = "z", rotR = "x", view = "*",
}
-- hd-quality4: the actions of the heroes' game, in the order of the settings' list (KDEF above keeps every old default: a saved binding
-- of an action that is gone is simply never read)
P.KORD = { "up", "down", "left", "right", "rotL", "rotR", "map", "sound" }
P.ACTL = {
	up = "Walk forward", down = "Walk back", left = "Walk left", right = "Walk right", rotL = "Turn the view left", rotR = "Turn the view right",
	map = "World map", sound = "Mute sound",
}
local KC = Enum.KeyCode
-- a key code by name (nil when this Roblox build has no such key)
local function kc(n) local ok, v = pcall(function() return KC[n] end) return ok and v or nil end
-- a key string -> the Roblox key presses that type it: { KeyCode, shift }
local PUNCT = {
	["<"] = { { kc("LessThan"), nil }, { kc("Comma"), true } }, [">"] = { { kc("GreaterThan"), nil }, { kc("Period"), true } },
	["["] = { { kc("LeftBracket"), false } }, ["]"] = { { kc("RightBracket"), false } }, ["`"] = { { kc("Backquote"), false } },
	["!"] = { { kc("Exclaim"), nil }, { kc("One"), true } }, ["."] = { { kc("Period"), false }, { kc("KeypadPeriod"), false } }, [","] = { { kc("Comma"), false } },
	[";"] = { { kc("Semicolon"), false } }, [":"] = { { kc("Colon"), nil }, { kc("Semicolon"), true } }, ["="] = { { kc("Equals"), false } },
	["*"] = { { kc("Asterisk"), nil }, { kc("KeypadMultiply"), nil }, { kc("Eight"), true } }, [" "] = { { kc("Space"), nil } },
	["-"] = { { kc("Minus"), false } }, ["'"] = { { kc("Quote"), false } }, ["\\"] = { { kc("BackSlash"), false } },
}
local DIG = { [0] = "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
-- memoised per key string: the camera asks every frame
local CMEMO = {}
local function combos0(k)
	if PUNCT[k] then return PUNCT[k] end
	if #k == 1 and k:match("%a") then return { { kc(k:upper()), false } } end
	if #k == 1 and k:match("%d") then local d = tonumber(k) return { { kc(DIG[d]), false }, { kc("Keypad" .. DIG[d]), false } } end
	local f = k:match("^f(%d+)$")
	if f then return { { kc("F" .. f), nil } } end
	return {}
end
local function combos(k)
	local c = CMEMO[k]
	if not c then c = combos0(k) CMEMO[k] = c end
	return c
end
P.combos = combos
function P.key(a)
	local kb = P.get("keys")
	return (kb and kb[a]) or P.KDEF[a]
end
-- the label of a key (settings.js kdisp)
function P.disp(a)
	local k = type(a) == "string" and P.KDEF[a] and P.key(a) or a
	if k == " " then return "Space" end
	if #k == 1 then return k:upper() end
	return k:sub(1, 1):upper() .. k:sub(2)
end
-- the action a key press stands for (settings.js kbAct); ctrl / alt presses are never actions
local CACHE, CKEY = {}, nil
function P.act(io)
	if UIS:IsKeyDown(KC.LeftControl) or UIS:IsKeyDown(KC.RightControl) or UIS:IsKeyDown(KC.LeftAlt) then return nil end
	local kb = P.get("keys")
	if CKEY ~= kb then
		CKEY = kb
		table.clear(CACHE)
		for _, a in ipairs(P.KORD) do
			for _, c in ipairs(combos(P.key(a))) do
				if c[1] then table.insert(CACHE, { c[1], c[2], a }) end
			end
		end
	end
	local sh = UIS:IsKeyDown(KC.LeftShift) or UIS:IsKeyDown(KC.RightShift)
	for _, e in ipairs(CACHE) do
		if e[1] == io.KeyCode and (e[2] == nil or e[2] == sh) then return e[3] end
	end
	return nil
end
-- the key string a press gives, for rebinding (nil for keys that cannot be bound)
local RES = { [KC.Escape] = true, [KC.Slash] = true, [KC.F9] = true, [KC.F11] = true, [KC.Backspace] = true, [KC.Tab] = true, [KC.Return] = true }
function P.keyOf(io)
	local k = io.KeyCode
	if RES[k] then return nil end
	local sh = UIS:IsKeyDown(KC.LeftShift) or UIS:IsKeyDown(KC.RightShift)
	for s, list in pairs(PUNCT) do
		for _, c in ipairs(list) do if c[1] == k and (c[2] == nil or c[2] == sh) then return s end end
	end
	local n = k.Name
	if #n == 1 then return n:lower() end
	for d = 0, 9 do if n == DIG[d] or n == "Keypad" .. DIG[d] then return tostring(d) end end
	local f = n:match("^F(%d+)$")
	if f then return "f" .. f end
	return nil
end
-- a new key for an action: the action that had it takes the old key (settings.js rebind)
function P.bind(a, k)
	local kb = table.clone(P.get("keys") or {})
	local old = P.key(a)
	for _, b in ipairs(P.KORD) do if b ~= a and P.key(b) == k then kb[b] = old end end
	kb[a] = k
	for b, v in pairs(kb) do if P.KDEF[b] == v then kb[b] = nil end end
	P.set("keys", kb)
end
function P.resetKeys() P.set("keys", {}) end
-- a text box has the keys
function P.typing() return UIS:GetFocusedTextBox() ~= nil end
return P
