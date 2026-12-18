-- RPMenuSnap: records the menus of a playtest so the Menus baseplate of the showcase (RPShowcase "menus") can show them.
-- Not part of the game. In a playtest:
--   1. run SERVER in the Server command bar (a RemoteEvent and a listener that keeps each menu in the DataStore "RPShowcase", key "menus");
--   2. run CLIENT in the Client command bar: it defines _G.RPSnap(id) and records the HUD as "hud";
--   3. open each menu with its key (C I F J M P L) and run _G.RPSnap("<id>") (character, bag, faction, job, map, pass, ranking);
--      the Character screen lives in RPCreator, so for it run _G.RPSnap("character", "RPCreator");
--   4. stop the playtest and run require(<RPShowcase>)("menus") in Edit.
-- Each menu is a list of node trees {c = ClassName, p = {property = value}, k = {children}}; only visible objects and
-- properties that differ from a new instance are kept. Values that are JSON arrays lose their tag: RPShowcase reads them by
-- the property's own type.

local SERVER = [[
local RS = game.ReplicatedStorage
local ev = RS:FindFirstChild("RPMenuSnapEv") or Instance.new("RemoteEvent")
ev.Name = "RPMenuSnapEv"; ev.Parent = RS
local HS = game:GetService("HttpService")
local store = game:GetService("DataStoreService"):GetDataStore("RPShowcase")
_G.RPMenuSnapLog = {}
ev.OnServerEvent:Connect(function(p, id, w, h, json)
	local ok, err = pcall(function()
		store:UpdateAsync("menus", function(old)
			if type(old) == "string" then old = HS:JSONDecode(old) end
			old = type(old) == "table" and old or {}
			old.w, old.h = w, h
			old.menus = old.menus or {}
			old.menus[id] = HS:JSONDecode(json)
			return HS:JSONEncode(old)
		end)
	end)
	table.insert(_G.RPMenuSnapLog, id .. " " .. #json .. " " .. tostring(ok) .. " " .. tostring(err))
end)
]]

local CLIENT = [[
local HS = game:GetService("HttpService")
local COMMON = { "Position", "Size", "AnchorPoint", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "Rotation", "ZIndex", "LayoutOrder", "ClipsDescendants", "AutomaticSize" }
local BY = {
	TextLabel = { "Text", "TextColor3", "TextSize", "TextScaled", "TextTransparency", "TextXAlignment", "TextYAlignment", "FontFace", "TextWrapped", "RichText", "TextStrokeTransparency", "TextStrokeColor3", "LineHeight", "TextTruncate" },
	ImageLabel = { "Image", "ImageColor3", "ImageTransparency", "ScaleType", "ImageRectOffset", "ImageRectSize", "ResampleMode", "SliceScale" },
	ScrollingFrame = { "CanvasSize", "ScrollBarThickness", "CanvasPosition" },
	UICorner = { "CornerRadius" },
	UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode", "LineJoinMode" },
	UIGradient = { "Color", "Transparency", "Rotation", "Offset" },
	UIListLayout = { "FillDirection", "Padding", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "Wraps", "HorizontalFlex", "VerticalFlex" },
	UIGridLayout = { "CellSize", "CellPadding", "FillDirection", "SortOrder", "HorizontalAlignment", "VerticalAlignment", "FillDirectionMaxCells", "StartCorner" },
	UIPadding = { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" },
	UIAspectRatioConstraint = { "AspectRatio", "AspectType", "DominantAxis" },
	UISizeConstraint = { "MinSize", "MaxSize" },
	UITextSizeConstraint = { "MaxTextSize", "MinTextSize" },
	UIScale = { "Scale" },
	UIFlexItem = { "FlexMode", "GrowRatio", "ShrinkRatio" },
}
BY.TextButton = BY.TextLabel; BY.TextBox = BY.TextLabel; BY.ImageButton = BY.ImageLabel
local function enc(v)
	local t = typeof(v)
	if t == "UDim2" then return { t = "U2", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
	elseif t == "Color3" then return { t = "C3", v.R, v.G, v.B }
	elseif t == "Vector2" then return { t = "V2", v.X, v.Y }
	elseif t == "UDim" then return { t = "UD", v.Scale, v.Offset }
	elseif t == "EnumItem" then return { t = "E", tostring(v.EnumType), v.Name }
	elseif t == "Font" then return { t = "F", v.Family, v.Weight.Name, v.Style.Name }
	elseif t == "ColorSequence" then local k = {} for _, p in ipairs(v.Keypoints) do k[#k+1] = { p.Time, p.Value.R, p.Value.G, p.Value.B } end return { t = "CS", k = k }
	elseif t == "NumberSequence" then local k = {} for _, p in ipairs(v.Keypoints) do k[#k+1] = { p.Time, p.Value } end return { t = "NS", k = k }
	elseif t == "string" or t == "number" or t == "boolean" then return v end
	return nil
end
local DEF = {}
local function ser(o)
	local cls = o.ClassName
	local list = BY[cls]
	local isG = o:IsA("GuiObject")
	if not isG and not list then return nil end
	if isG and not o.Visible then return nil end
	if o:IsA("ViewportFrame") or o:IsA("VideoFrame") then cls = "Frame" end
	local d = DEF[cls]
	if not d then d = Instance.new(cls); DEF[cls] = d end
	local p = {}
	local function add(k)
		local ok, v = pcall(function() return o[k] end)
		if ok then
			local ok2, dv = pcall(function() return d[k] end)
			if not (ok2 and dv == v) then p[k] = enc(v) end
		end
	end
	if isG then for _, k in ipairs(COMMON) do add(k) end end
	for _, k in ipairs(list or {}) do add(k) end
	local node = { c = cls, p = p }
	local k = {}
	for _, ch in ipairs(o:GetChildren()) do local n = ser(ch) if n then k[#k+1] = n end end
	if #k > 0 then node.k = k end
	return node
end
_G.RPSnap = function(id, only)
	local pg = game.Players.LocalPlayer.PlayerGui
	local roots = {}
	for _, n in ipairs(only and { only } or { "RPHud", "RPMenu", "RPFight", "RPWork" }) do
		local g = pg:FindFirstChild(n)
		if g and g.Enabled then
			-- a ScreenGui that keeps Roblox's top bar starts below it: its widgets go into a frame shifted by the inset
			local into = roots
			if not g.IgnoreGuiInset then
				local ins = game:GetService("GuiService"):GetGuiInset().Y
				local w = { c = "Frame", p = { BackgroundTransparency = 1, Position = enc(UDim2.new(0, 0, 0, ins)), Size = enc(UDim2.new(1, 0, 1, -ins)) }, k = {} }
				roots[#roots+1] = w
				into = w.k
			end
			for _, ch in ipairs(g:GetChildren()) do local s = not ch:IsA("UIScale") and ser(ch) if s then into[#into+1] = s end end -- a UIScale straight under a ScreenGui scales nothing in game
		end
	end
	local json = HS:JSONEncode(roots)
	local vs = workspace.CurrentCamera.ViewportSize
	game.ReplicatedStorage:WaitForChild("RPMenuSnapEv"):FireServer(id, math.floor(vs.X), math.floor(vs.Y), json)
	return id .. " " .. #json
end
return _G.RPSnap("hud")
]]

return { SERVER = SERVER, CLIENT = CLIENT }
