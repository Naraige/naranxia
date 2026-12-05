--!nocheck
-- NaranxiaLang: the game's languages (i18n/language.js L()) for the Roblox place. English is the source and the key:
-- exact phrases, then templates ("Wave {0}"), then pieces split on '  -  ', ' - ', ' | ' and three spaces, a key glued to a text ("Wall [6]"),
-- lowercased names; "Naraige" becomes the player's king. The table is roblox/data/i18n.json, fetched by the server into Naranxia.I18N.
-- M.watch() translates every TextLabel / TextButton under PlayerGui when its English text is set, like the game's i18nDom observer.
local Players = game:GetService("Players")
local HS = game:GetService("HttpService")
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local lp = Players.LocalPlayer

local M = {}
M.LANGS = { { "English", "gb" }, { "Français", "fr" }, { "Español", "es" }, { "Deutsch", "de" }, { "Italiano", "it" }, { "Português", "pt" },
	{ "Nederlands", "nl" }, { "Polski", "pl" }, { "Türkçe", "tr" } }
M.lang = 0 -- 0 = English, 1..8 = FR ES DE IT PT NL PL TR (the index into each translation row)
local changed = Instance.new("BindableEvent")
M.Changed = changed.Event

local TRX, LOW, TPL, TRT = {}, {}, {}, {} -- exact rows, lowercased exact keys, template rows by key, templates in match order
local cache, csize = {}, 0
local SEPS = { "  -  ", " - ", " | ", "   " }
local KING0 = "Naraige"

-- the player's king: the port names the King after the player (title "King <DisplayName>")
local function kingName() return lp and (lp:GetAttribute("KingName") or lp.DisplayName) or nil end

-- a template key becomes a Lua pattern: fixed text escaped, {n} lazy captures ("(.-)"), 0 to 3 letters after peasant / villager / sapling
local function compile(k)
	local pat, ids, seen, pos = "^", {}, {}, 1
	while true do
		local a, b, d = k:find("{(%d)}", pos)
		if not a then break end
		local lit = k:sub(pos, a - 1)
		pat ..= lit:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
		local before = k:sub(1, a - 1)
		local short = before:match("peasant$") or before:match("villager$") or before:match("sapling$")
		pat ..= short and "(%S?%S?%S?)" or "(.-)"
		d = tonumber(d)
		if seen[d] then return nil end
		seen[d] = true
		ids[#ids + 1] = d
		pos = b + 1
	end
	return pat .. k:sub(pos):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0") .. "$", ids
end

-- the table from the server (JSON split over StringValues 1..N under Naranxia.I18N)
function M.load(json)
	local ok, d = pcall(function() return HS:JSONDecode(json) end)
	if not ok or type(d) ~= "table" then warn("NaranxiaLang: table unreadable") return false end
	if d.langs then M.LANGS = d.langs end
	table.clear(TRX); table.clear(LOW); table.clear(TPL); table.clear(TRT)
	for k, row in pairs(d.k or {}) do
		TRX[k] = row
		local lk = k:lower()
		if not LOW[lk] or k < LOW[lk].k then LOW[lk] = { k = k, row = row } end
	end
	for _, t in ipairs(d.t or {}) do
		TPL[t[1]] = t[2]
		local re, ids = compile(t[1])
		if re then TRT[#TRT + 1] = { re = re, ids = ids, v = t[2] } end
	end
	table.clear(cache); csize = 0
	M.ready = true
	return true
end

-- first letter in lower case (ASCII and the Latin-1 capitals of the tables)
local function lowerFirst(s)
	local c = s:byte(1)
	if not c then return s end
	if c >= 65 and c <= 90 then return string.char(c + 32) .. s:sub(2) end
	local c2 = s:byte(2)
	if c == 0xC3 and c2 and c2 >= 0x80 and c2 <= 0x9E and c2 ~= 0x97 then return string.char(0xC3, c2 + 32) .. s:sub(3) end
	return s
end

local L
-- the game's tr0(): one English text to the current language, or unchanged
local function tr0(s, li)
	local e = TRX[s]
	if e and e[li] ~= "" then return e[li] end
	local a, m, b = s:match("^(%s*)(.-)(%s*)$")
	if m ~= s and m ~= "" then
		e = TRX[m]
		if e and e[li] ~= "" then return a .. e[li] .. b end
	end
	-- templates: the captured values keep numbers as they are and translate words
	for _, t in ipairs(TRT) do
		local v = t.v[li]
		if v ~= "" then
			local caps = { s:match(t.re) }
			if caps[1] ~= nil then
				return (v:gsub("{(%d)}", function(d)
					local i = table.find(t.ids, tonumber(d))
					local x = i and caps[i]
					if x == nil then return "" end
					return x:match("^[%d%.,%%%+%- ]*$") and x or L(x)
				end))
			end
		end
	end
	-- pieces around the separators the game draws texts with
	for _, sep in ipairs(SEPS) do
		local at = s:find(sep, 1, true)
		if at and at > 1 then
			local P = s:split(sep)
			local any = false
			for i, p in ipairs(P) do
				local r = L(p)
				if r ~= p then any = true end
				P[i] = r
			end
			if any then return table.concat(P, sep) end
		end
	end
	-- a key binding glued to a text ("Wooden wall [6]"): translate the text, keep the key
	local h1, h2 = s:match("^(.-)( %[[^%]]+%])$")
	if h1 and h1 ~= "" and #h2 <= 6 then
		local r = L(h1)
		if r ~= h1 then return r .. h2 end
	end
	-- names lowercased inside sentences: the capitalised entry, lowercased except in German
	if s:match("^%l") then
		e = TRX[s:sub(1, 1):upper() .. s:sub(2)]
		if e and e[li] ~= "" then return li == 3 and e[li] or lowerFirst(e[li]) end
	end
	-- Roblox texts glue a bullet or a symbol in front ("- ", a lock) or differ in case only: the game's text under it
	local pre, rest = s:match("^([^%w%s\128-\255]+%s*)(%a.*)$")
	if not pre then pre, rest = s:match("^(\226[\128-\191][\128-\191]%s*)(%a.*)$") end
	if not pre then pre, rest = s:match("^(\240[\128-\191][\128-\191][\128-\191]%s*)(%a.*)$") end
	if pre then
		local r = L(rest)
		if r ~= rest then return pre .. r end
	end
	local lo = LOW[m:lower()]
	if lo and lo.row[li] ~= "" then return a .. lo.row[li] .. b end
	return s
end

-- L(): cached per text; the king's name goes in last, in every language (not in the credits' "Made by")
local function crown(s, r)
	local k = kingName()
	if k and k ~= KING0 and r:find(KING0, 1, true) and s:sub(1, 7) ~= "Made by" then r = r:gsub(KING0, (k:gsub("%%", "%%%%"))) end
	return r
end
function L(s)
	if type(s) ~= "string" or s == "" then return s end
	local r = cache[s]
	if r then return r end
	r = crown(s, M.lang > 0 and tr0(s, M.lang) or s)
	if csize > 4000 then table.clear(cache); csize = 0 end
	cache[s] = r; csize += 1
	return r
end
M.L = L

-- T(key, ...): a key with {0} {1} filled in English then translated (the server sends keys and values; the game does the same with L)
function M.T(key, ...)
	if select("#", ...) == 0 then return L(key) end
	local args = { ... }
	return L((tostring(key):gsub("{(%d)}", function(d) local v = args[tonumber(d) + 1]; return v == nil and "" or tostring(v) end)))
end
-- the English text with its values, untranslated (what a label is given; the watcher translates it)
function M.fill(key, ...)
	local args = { ... }
	return (tostring(key):gsub("{(%d)}", function(d) local v = args[tonumber(d) + 1]; return v == nil and "" or tostring(v) end))
end

-- a label's whole text: rich text tags and line breaks are kept, the text between them translated piece by piece
local function text(t, rich)
	if t == "" or not t:find("%a") then return t end
	if not (t:find("\n", 1, true) or (rich and t:find("<", 1, true))) then return L(t) end
	local out, pos, n = {}, 1, #t
	while pos <= n do
		local c = t:sub(pos, pos)
		if c == "\n" then
			out[#out + 1] = c; pos += 1
		elseif rich and c == "<" then
			local e = t:find(">", pos, true) or n
			out[#out + 1] = t:sub(pos, e); pos = e + 1
		else
			local e = t:find(rich and "[<\n]" or "\n", pos) or (n + 1)
			out[#out + 1] = L(t:sub(pos, e - 1)); pos = e
		end
	end
	return table.concat(out)
end
M.text = text

function M.name() return M.LANGS[M.lang + 1][1] end
function M.flag() return M.LANGS[M.lang + 1][2] end

-- the watcher: English source and shown text per label; a label marked NoL (language names, typed text) is left alone
local SRC, OUT, HOOK = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local function apply(o)
	local t = o.Text
	if t == OUT[o] or o:GetAttribute("NoL") then return end
	SRC[o] = t
	local r = text(t, o.RichText)
	OUT[o] = r
	if r ~= t then o.Text = r end
end
local function hook(o)
	if HOOK[o] or not (o:IsA("TextLabel") or o:IsA("TextButton")) then return end
	HOOK[o] = true
	apply(o)
	o:GetPropertyChangedSignal("Text"):Connect(function() apply(o) end)
end
-- the English text a label was given (scripts that look for a button by its text)
function M.src(o) return SRC[o] or o.Text end
function M.watch(root)
	for _, d in ipairs(root:GetDescendants()) do hook(d) end
	root.DescendantAdded:Connect(hook)
end
-- every watched label again, in the language now chosen
local function refresh()
	table.clear(cache); csize = 0
	for o in pairs(HOOK) do
		local s = SRC[o]
		if s and o.Parent and not o:GetAttribute("NoL") then
			local r = text(s, o.RichText)
			OUT[o] = r
			if o.Text ~= r then o.Text = r end
		end
	end
	changed:Fire(M.lang)
end

-- the choice: a player attribute (the server keeps it in a DataStore and sets it back on the next visit)
function M.set(i, quiet)
	i = 0 -- English only
	i = math.clamp(math.floor(tonumber(i) or 0), 0, #M.LANGS - 1)
	if i == M.lang and quiet then return end
	M.lang = i
	lp:SetAttribute("Lang", i)
	if not quiet then pcall(function() NX:WaitForChild("Cmd"):FireServer("lang", i) end) end
	refresh()
end

-- start once per client: the table from Naranxia.I18N, the saved choice, else the Roblox locale (game: the browser language)
function M.start()
	do return end -- English only: nothing to translate or watch
	if M.started then return end
	M.started = true
	task.spawn(function()
		local f = NX:WaitForChild("I18N", 120)
		if not f then warn("NaranxiaLang: no table, English only") return end
		local parts = {}
		for i = 1, f:GetAttribute("N") or 0 do parts[i] = f:WaitForChild(tostring(i)).Value end
		if M.load(table.concat(parts)) then refresh() end
	end)
	M.watch(lp:WaitForChild("PlayerGui"))
	-- the saved choice arrives from the server's DataStore (LangLoaded); a first visit takes the Roblox locale
	task.spawn(function()
		local saved = lp:GetAttribute("Lang")
		local t0 = os.clock()
		while saved == nil and lp:GetAttribute("LangLoaded") == nil and os.clock() - t0 < 8 do task.wait(0.1) saved = lp:GetAttribute("Lang") end
		if saved == nil then
			local code = string.lower(string.sub(lp.LocaleId or "en", 1, 2))
			for i, l in ipairs(M.LANGS) do if l[2] == code then saved = i - 1 break end end
		end
		M.set(saved or 0, true)
		lp:GetAttributeChangedSignal("Lang"):Connect(function() local v = lp:GetAttribute("Lang") if v ~= nil and v ~= M.lang then M.set(v, true) end end)
	end)
end

return M
