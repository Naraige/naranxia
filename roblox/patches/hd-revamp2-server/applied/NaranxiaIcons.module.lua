-- NaranxiaIcons: the game's own HUD icons (ui/icons.js), decoded from Naranxia.Icons into EditableImages
local M = {}
local AS = game:GetService("AssetService")
local NX = game:GetService("ReplicatedStorage"):WaitForChild("Naranxia")
local cache = {}
local function decode(s)
	local buf = buffer.create(32 * 32 * 4)
	local p, i = 0, 1
	while i <= #s do
		local c = s:sub(i, i)
		if c == "~" then
			p += 4 * tonumber(s:sub(i + 1, i + 2), 16); i += 3
		else
			local n = 1
			if c == "*" then n = tonumber(s:sub(i + 1, i + 2), 16); i += 3 end
			local v, a = tonumber(s:sub(i, i + 3), 16), tonumber(s:sub(i + 4, i + 4), 16)
			local r, g, b = (v // 1024) % 32, (v // 32) % 32, v % 32
			r, g, b, a = r * 255 // 31, g * 255 // 31, b * 255 // 31, a * 17
			for _ = 1, n do
				buffer.writeu8(buf, p, r); buffer.writeu8(buf, p + 1, g); buffer.writeu8(buf, p + 2, b); buffer.writeu8(buf, p + 3, a)
				p += 4
			end
			i += 5
		end
	end
	return buf
end
function M.content(name)
	if cache[name] ~= nil then return cache[name] or nil end
	local f = NX:WaitForChild("Icons", 60)
	local sv = f and f:WaitForChild(name, 5)
	if not sv then cache[name] = false return nil end
	local ok, img = pcall(function() return AS:CreateEditableImage({ Size = Vector2.new(32, 32) }) end)
	if not ok or not img then return nil end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(32, 32), decode(sv.Value))
	cache[name] = Content.fromObject(img)
	return cache[name]
end
function M.set(label, name)
	task.spawn(function() local c = M.content(name) if c and label.Parent then label.ImageContent = c end end)
end
function M.label(parent, name, pos, size)
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1; l.Position = pos; l.Size = size; l.ScaleType = Enum.ScaleType.Fit; l.Name = "Icon_" .. name
	l.Parent = parent
	M.set(l, name)
	return l
end
return M
