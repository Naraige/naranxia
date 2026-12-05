-- a small stand-in for the Roblox API: enough to run the kit and the client screens under plain Lua and catch runtime errors
local EVENTS = { MouseEnter = 1, MouseLeave = 1, MouseButton1Click = 1, InputBegan = 1, InputEnded = 1, InputChanged = 1, RenderStepped = 1, OnClientEvent = 1,
	AttributeChanged = 1, ChildAdded = 1, DescendantAdded = 1, AncestryChanged = 1, Changed = 1 }
FIRED = { MouseEnter = {}, MouseLeave = {}, MouseButton1Click = {}, RenderStepped = {}, InputBegan = {}, OnClientEvent = {} }
COUNT = { inst = 0, text = {} }
local function signal(name)
	local s = { cbs = {} }
	function s:Connect(f) self.cbs[#self.cbs + 1] = f if FIRED[name] then table.insert(FIRED[name], f) end return { Disconnect = function() end } end
	function s:Fire(...) for _, f in ipairs(self.cbs) do f(...) end end
	return s
end
local V2 = {}
V2.__index = V2
V2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
Vector2 = { new = function(x, y) return setmetatable({ X = x or 0, Y = y or 0, Magnitude = 0 }, V2) end }
Vector2.zero = Vector2.new(0, 0)
Vector3 = { new = function(x, y, z) return { X = x or 0, Y = y or 0, Z = z or 0 } end }
local C3 = {}
C3.__index = C3
function C3:Lerp(o, k) return self end
Color3 = { new = function() return setmetatable({ c3 = true }, C3) end }
Color3.fromRGB = Color3.new
Color3.fromHSV = Color3.new
Color3.fromHex = function(s) assert(type(s) == "string" and #s:gsub("#", "") == 6 and s:match("^#?%x+$"), "bad hex " .. tostring(s)) return Color3.new() end
UDim = { new = function(s, o) return { Scale = s, Offset = o } end }
UDim2 = { new = function(a, b, c, d) return { X = { Scale = a or 0, Offset = b or 0 }, Y = { Scale = c or 0, Offset = d or 0 } } end }
UDim2.fromOffset = function(x, y) assert(type(x) == "number" and type(y) == "number" and x == x and y == y, "fromOffset") return UDim2.new(0, x, 0, y) end
UDim2.fromScale = function(x, y) assert(type(x) == "number" and type(y) == "number", "fromScale") return UDim2.new(x, 0, y, 0) end
local any
any = setmetatable({}, { __index = function(t, k) local v = setmetatable({ name = k }, getmetatable(t)) rawset(t, k, v) return v end, __call = function() return {} end })
Enum = any
Font = { new = function(f) return { Family = f } end }
ColorSequence = { new = function() return {} end }
NumberSequence = { new = function() return {} end }
ColorSequenceKeypoint = { new = function() return {} end }
NumberSequenceKeypoint = { new = function() return {} end }
NumberRange = { new = function() return {} end }
CFrame = { new = function() return {} end }
RaycastParams = { new = function() return {} end }
Content = { fromObject = function() return {} end }
function typeof(v) if type(v) == "table" and v.c3 then return "Color3" end return type(v) end
warn = function(...) if not WARNED then print("WARN", ...) end WARNED = true end
math.atan2 = function(y, x) return math.atan(y, x) end
math.round = function(x) assert(type(x) == "number" and x == x, "round of " .. tostring(x)) return math.floor(x + 0.5) end
math.clamp = function(x, a, b) assert(type(x) == "number" and x == x, "clamp of " .. tostring(x)) return math.max(a, math.min(b, x)) end
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
string.split = function(s, sep) local o = {} for p in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do o[#o + 1] = p end return o end

local DEF = { AbsoluteSize = function() return Vector2.new(SCREEN[1], SCREEN[2]) end, TextBounds = function() return Vector2.new(40, 10) end,
	AbsoluteCanvasSize = function() return Vector2.new(2000, 400) end, CanvasPosition = function() return Vector2.new(0, 0) end, Text = function() return "" end,
	Visible = function() return true end, Position = function() return UDim2.new(0, 0, 0, 0) end, Size = function() return UDim2.new(0, 0, 0, 0) end }
local I = {}
local function inst(cls, name)
	COUNT.inst = COUNT.inst + 1
	local o = { ClassName = cls, Name = name or cls, _attr = {}, _sig = {}, _kids = {}, _props = {} }
	return setmetatable(o, I)
end
INST = inst
I.__index = function(o, k)
	local m = I[k]
	if m then return m end
	if EVENTS[k] then local s = rawget(o, "_sig")[k] if not s then s = signal(k) o._sig[k] = s end return s end
	local p = rawget(o, "_props")[k]
	if p ~= nil then return p end
	if DEF[k] then return DEF[k]() end
	for _, c in ipairs(rawget(o, "_kids")) do if c.Name == k then return c end end
	return nil
end
I.__newindex = function(o, k, v)
	if k == "Parent" then
		local old = o._props.Parent
		if old then for i, c in ipairs(old._kids) do if c == o then table.remove(old._kids, i) break end end end
		o._props.Parent = v
		if v then assert(getmetatable(v) == I, "Parent is not an instance") table.insert(v._kids, o) end
		return
	end
	if k == "Text" then assert(type(v) == "string", "Text must be a string, got " .. type(v)) COUNT.text[#COUNT.text + 1] = v end
	if k == "Position" or k == "Size" then assert(type(v) == "table" and v.X and v.Y, k .. " must be a UDim2") end
	if k == "TextColor3" or k == "BackgroundColor3" or k == "Color" and o.ClassName == "UIStroke" then assert(type(v) == "table" and v.c3, k .. " must be a Color3 on " .. o.ClassName) end
	if k == "TextSize" or k == "BackgroundTransparency" or k == "Rotation" or k == "ZIndex" then assert(type(v) == "number" and v == v, k .. " must be a number") end
	o._props[k] = v
	local s = o._sig["P:" .. k]
	if s then s:Fire() end
end
function I:GetAttribute(k) return self._attr[k] end
function I:SetAttribute(k, v) if self._attr[k] == v then return end self._attr[k] = v local s = self._sig["A:" .. k] if s then s:Fire() end end
function I:GetAttributeChangedSignal(k) local s = self._sig["A:" .. k] if not s then s = signal() self._sig["A:" .. k] = s end return s end
function I:GetPropertyChangedSignal(k) local s = self._sig["P:" .. k] if not s then s = signal() self._sig["P:" .. k] = s end return s end
function I:GetChildren() local t = {} for i, c in ipairs(self._kids) do t[i] = c end return t end
function I:GetDescendants() local t = {} local function w(o) for _, c in ipairs(o._kids) do t[#t + 1] = c w(c) end end w(self) return t end
function I:FindFirstChild(n) for _, c in ipairs(self._kids) do if c.Name == n then return c end end return nil end
function I:FindFirstChildOfClass(n) for _, c in ipairs(self._kids) do if c.ClassName == n then return c end end return nil end
function I:WaitForChild(n) local c = self:FindFirstChild(n) if not c then c = inst("Folder", n) c.Parent = self end return c end
function I:IsA(c) return self.ClassName == c or (c == "BasePart" and self.ClassName == "Part") or (c == "GuiObject") end
function I:IsDescendantOf() return true end
function I:ClearAllChildren() for _, c in ipairs(self:GetChildren()) do c.Parent = nil end end
function I:Destroy() self:ClearAllChildren() self.Parent = nil end
function I:Clone() return inst(self.ClassName, self.Name) end
function I:GetPivot() return { Position = Vector3.new(HEROPOS[1], HEROPOS[2], HEROPOS[3]) } end
function I:FireServer(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring((select(i, ...))) end SENT[#SENT + 1] = table.concat(t, " ") end
function I:GetServerTimeNow() return NOW end
function I:IsStudio() return false end
function I:GetFocusedTextBox() return nil end
function I:IsKeyDown() return false end
function I:GetMouseLocation() return Vector2.new(0, 0) end
function I:GetTextSize() return Vector2.new(60, 12) end
function I:PromptGamePassPurchase() SENT[#SENT + 1] = "PROMPT" end
function I:JSONDecode(raw) local v = JSONS[raw] if v == nil then error("bad json") end return v end
function I:GetPlayers() return {} end
function I:Emit() end
function I:BulkMoveTo() end
function I:Raycast() return nil end

Instance = { new = function(cls) return inst(cls) end }
SERVICES = {}
game = inst("DataModel", "game")
function I:GetService(n)
	if not SERVICES[n] then SERVICES[n] = inst(n, n) end
	return SERVICES[n]
end
workspace = game:GetService("Workspace")
game._props.ReplicatedStorage = game:GetService("ReplicatedStorage")
local lp = inst("Player", "Player")
game:GetService("Players")._props.LocalPlayer = lp
inst("PlayerGui", "PlayerGui").Parent = lp
MODULES = {}
function require(o) local m = MODULES[o.Name] if m == nil then error("no module " .. tostring(o.Name)) end return m end
DEFER, DELAY = {}, {}
task = {
	spawn = function(f, ...) local co = coroutine.create(f) local ok, e = coroutine.resume(co, ...) if not ok then error(debug.traceback(co, e), 0) end end,
	defer = function(f, ...) local a = { ... } DEFER[#DEFER + 1] = function() f(table.unpack(a)) end end,
	delay = function(t, f, ...) local a = { ... } DELAY[#DELAY + 1] = function() f(table.unpack(a)) end end,
	wait = function() if coroutine.isyieldable() then WAITERS[#WAITERS + 1] = coroutine.running() coroutine.yield() else error("task.wait on the main thread") end end,
}
WAITERS = {}
-- every waiting thread takes one more turn
function TICK()
	local list = WAITERS
	WAITERS = {}
	for _, co in ipairs(list) do local ok, e = coroutine.resume(co) if not ok then error(debug.traceback(co, e), 0) end end
end
function FLUSH() while #DEFER > 0 do local f = table.remove(DEFER, 1) f() end end
