-- Stub Roblox for running NaranxiaNet + NaranxiaUnitNet under plain Lua (lupa). Test only.
CLOCK = 100
os.clock = function() return CLOCK end
WARNS = {}
warn = function(...) local t = {} for i, v in ipairs({ ... }) do t[i] = tostring(v) end WARNS[#WARNS + 1] = table.concat(t, " ") end
local function signal()
	local s = { list = {} }
	function s:Connect(f) self.list[#self.list + 1] = f return { Disconnect = function() end } end
	function s:Fire(...) for _, f in ipairs(self.list) do f(...) end end
	return s
end
SIGNAL = signal
-- buffer
buffer = {}
function buffer.create(n) local b = { __buf = true, n = n } for i = 0, n - 1 do b[i] = 0 end return b end
function buffer.len(b) return b.n end
local function chk(b, o, k) if o < 0 or o + k > b.n or o ~= math.floor(o) then error("buffer access out of bounds " .. tostring(o) .. "+" .. k .. "/" .. b.n, 3) end end
function buffer.writeu8(b, o, v) chk(b, o, 1) v = math.floor(v) if v < 0 or v > 255 then error("u8 range " .. v, 2) end b[o] = v end
function buffer.readu8(b, o) chk(b, o, 1) return b[o] end
function buffer.writeu16(b, o, v) chk(b, o, 2) v = math.floor(v) if v < 0 or v > 65535 then error("u16 range " .. v, 2) end b[o] = v % 256 b[o + 1] = v // 256 end
function buffer.readu16(b, o) chk(b, o, 2) return b[o] + b[o + 1] * 256 end
function buffer.writei16(b, o, v) chk(b, o, 2) v = math.floor(v) if v < -32768 or v > 32767 then error("i16 range " .. v, 2) end if v < 0 then v = v + 65536 end b[o] = v % 256 b[o + 1] = v // 256 end
function buffer.readi16(b, o) local v = buffer.readu16(b, o) if v >= 32768 then v = v - 65536 end return v end
function buffer.copy(d, dof, s, sof, n) chk(d, dof, n) chk(s, sof, n) for i = 0, n - 1 do d[dof + i] = s[sof + i] end end
typeof = function(v) if type(v) == "table" then if v.__buf then return "buffer" end return v.__type or "table" end return type(v) end
-- Vector3 / CFrame (yaw only)
local V = {}
V.__index = function(t, k) if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) end return nil end
V.__add = function(a, b) return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b) if type(b) == "number" then return Vector3.new(a.X * b, a.Y * b, a.Z * b) end return Vector3.new(a * b.X, a * b.Y, a * b.Z) end
Vector3 = { new = function(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0, __type = "Vector3" }, V) end }
local C = {}
local function cf(x, y, z, yaw) return setmetatable({ X = x, Y = y, Z = z, yaw = yaw or 0, __type = "CFrame" }, C) end
C.__index = function(t, k)
	if k == "Position" then return Vector3.new(t.X, t.Y, t.Z) end
	if k == "Inverse" then return function(s) local c, sn = math.cos(-s.yaw), math.sin(-s.yaw) return cf(-(s.X * c + s.Z * sn), -s.Y, -(-s.X * sn + s.Z * c), -s.yaw) end end
	if k == "ToOrientation" then return function(s) return 0, s.yaw, 0 end end
	return nil
end
C.__mul = function(a, b)
	-- yaw rotation about Y: a point (x, z) -> (x cos + z sin, -x sin + z cos)
	local c, s = math.cos(a.yaw), math.sin(a.yaw)
	return cf(a.X + b.X * c + b.Z * s, a.Y + b.Y, a.Z - b.X * s + b.Z * c, a.yaw + (b.yaw or 0))
end
C.__add = function(a, v) return cf(a.X + v.X, a.Y + v.Y, a.Z + v.Z, a.yaw) end
CFrame = { new = function(x, y, z) return cf(x or 0, y or 0, z or 0, 0) end, Angles = function(_, y, _) return cf(0, 0, 0, y) end,
	lookAt = function(a, b) return cf(a.X, a.Y, a.Z, 0) end }
Color3 = { fromRGB = function(r, g, b) return { r, g, b } end, new = function(r, g, b) return { r, g, b } end }
Enum = setmetatable({}, { __index = function(t, k) return setmetatable({}, { __index = function(_, k2) return k .. "." .. k2 end }) end })
DELAYED = {}
task = { spawn = function(f, ...) f(...) end, defer = function(f, ...) f(...) end, delay = function(t, f, ...) DELAYED[#DELAYED + 1] = { f, ... } end, wait = function() end }
-- instances
ATTRW = 0
function inst(class, name)
	local o = { ClassName = class, Name = name or class, attrs = {}, kids = {}, sig = {} }
	function o:SetAttribute(k, v)
		ATTRW = ATTRW + 1
		if self.attrs[k] == v then return end
		self.attrs[k] = v
		if self.sig[k] then self.sig[k]:Fire() end
	end
	function o:GetAttribute(k) return self.attrs[k] end
	function o:GetAttributeChangedSignal(k) self.sig[k] = self.sig[k] or signal() return self.sig[k] end
	function o:IsA(c) return c == self.ClassName or (c == "BasePart" and self.ClassName == "Part") end
	function o:FindFirstChild(n) for _, k in ipairs(self.kids) do if k.Name == n then return k end end return nil end
	function o:WaitForChild(n) return self:FindFirstChild(n) end
	function o:GetChildren() local t = {} for i, k in ipairs(self.kids) do t[i] = k end return t end
	function o:Destroy() setParent(self, nil) self.dead = true end
	function o:GetPivot() local pp = self.PrimaryPart return pp.CFrame * pp.PivotOffset end
	function o:PivotTo(c) local pp = self.PrimaryPart pp.CFrame = c * pp.PivotOffset:Inverse() end
	o.ChildAdded, o.ChildRemoved = signal(), signal()
	if class == "RemoteEvent" or class == "UnreliableRemoteEvent" then
		o.OnServerEvent, o.OnClientEvent = signal(), signal()
		o.sent = 0
		function o:FireClient(plr, ...) self.sent = self.sent + 1 if DROP and class == "UnreliableRemoteEvent" and math.random() < DROP then return end self.OnClientEvent:Fire(...) end
		function o:FireServer(...) self.OnServerEvent:Fire(LOCALPLR, ...) end
	end
	if class == "BindableEvent" then o.Event = signal() function o:Fire(...) self.Event:Fire(...) end end
	return o
end
function setParent(o, p)
	local old = rawget(o, "_p")
	if old then for i, k in ipairs(old.kids) do if k == o then table.remove(old.kids, i) break end end old.ChildRemoved:Fire(o) end
	rawset(o, "_p", p)
	if p then p.kids[#p.kids + 1] = o p.ChildAdded:Fire(o) end
end
local IM = { __index = function(t, k) if k == "Parent" then return rawget(t, "_p") end return nil end,
	__newindex = function(t, k, v) if k == "Parent" then setParent(t, v) else rawset(t, k, v) end end }
local rawInst = inst
function inst(class, name) return setmetatable(rawInst(class, name), IM) end
Instance = { new = function(c) return inst(c) end }
workspace = inst("Workspace")
workspace.CurrentCamera = { CFrame = CFrame.new(0, 50, 0) }
MOVES = 0
function workspace:BulkMoveTo(parts, cfs) for i, p in ipairs(parts) do p.CFrame = cfs[i] MOVES = MOVES + 1 end end
GAME = inst("Folder", "Game") GAME.Parent = workspace
UNITS = inst("Folder", "Units") UNITS.Parent = GAME
RSS = inst("ReplicatedStorage")
NXF = inst("Folder", "Naranxia") NXF.Parent = RSS
FXR = inst("RemoteEvent", "Fx") FXR.Parent = NXF
LOCALPLR = inst("Player", "P1")
LOCALPLR.UserId = 7
FOCUS = inst("Part", "Focus") FOCUS.Position = Vector3.new(0, 0, 0) FOCUS.Parent = workspace
LOCALPLR.ReplicationFocus = FOCUS
local PLAYERS = { LocalPlayer = LOCALPLR, PlayerAdded = signal(), PlayerRemoving = signal() }
function PLAYERS:GetPlayers() return { LOCALPLR } end
function PLAYERS:GetPlayerByUserId(id) if id == LOCALPLR.UserId then return LOCALPLR end return nil end
RUN = { Heartbeat = signal(), RenderStepped = signal() }
function RUN:IsStudio() return true end
local STATS = { DataSendKbps = 0, InstanceCount = 0 }
function STATS:GetTotalMemoryUsageMb() return 0 end
game = {}
function game:GetService(n) return ({ Players = PLAYERS, RunService = RUN, ReplicatedStorage = RSS, Stats = STATS })[n] end
-- a unit model as NaranxiaServer makes it: one box, the pivot at the feet
function unitModel(id, team, x, y, z)
	local m = inst("Model", "u" .. id)
	local pp = inst("Part", "Body")
	pp.PivotOffset = CFrame.new(0, -3, 0)
	pp.CFrame = CFrame.new(x, y + 3, z)
	pp.Parent = m
	m.PrimaryPart = pp
	m:SetAttribute("Id", id) m:SetAttribute("Team", team) m:SetAttribute("Type", "zombie") m:SetAttribute("MaxHP", 100) m:SetAttribute("HP", 100)
	return m
end
