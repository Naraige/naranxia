-- Shared materials of the menus and the HUD, in the manner of the default
-- Roblox menu: flat dark surfaces, round corners, hairlines, no texture.
local UI=require(script.Parent.RPRobloxUI)
local B={}
-- Timber and slate belonged to the block look. Callers may still ask.
function B.tile() return nil end
function B.title() end
function B.rim(obj,kind)
    -- Only fields and item slots keep an outline. Buttons and panels have none.
    if kind~="Inset" or obj:FindFirstChild("BlockEdge") then return end
    local edge=UI.line(obj)
    edge.Name="BlockEdge"
    edge.ZIndex=3
end
function B.frame(obj,menu)
    if obj.Rotation~=0 or obj:IsA("ScrollingFrame") or obj:IsA("ViewportFrame") then return end
    local corner=obj:FindFirstChildOfClass("UICorner")
    local edge=obj:FindFirstChildOfClass("UIStroke")
    if corner and (corner.CornerRadius.Scale>=.48 or obj:GetAttribute("Illuminated")) then return end
    if edge and (obj:IsA("Frame") or edge.ApplyStrokeMode==Enum.ApplyStrokeMode.Border) then
        edge.LineJoinMode=Enum.LineJoinMode.Round
    end
    -- Do not decorate transparent hit targets, bars, glyph strokes or decals.
    if obj.BackgroundTransparency>.4 or obj:IsA("ImageLabel") then return end
    local field=obj:IsA("TextBox")
    local btn=obj:IsA("GuiButton")
    if not field and not btn and not corner and not edge and not obj:GetAttribute("Illuminated") then return end
    local size=obj.Size
    local w=size.X.Scale>0 and 999 or size.X.Offset
    local h=size.Y.Scale>0 and 999 or size.Y.Offset
    if w<14 or h<10 then return end
    if not corner then
        corner=Instance.new("UICorner")
        corner.Parent=obj
    end
    local side=math.min(w,h)
    corner.CornerRadius=UDim.new(0,side>=44 and 8 or side>=26 and 6 or 4)
    if w<32 or h<26 or obj:GetAttribute("Illuminated") then return end
    local slot=obj.Parent and obj.Parent:GetAttribute("ItemKey")
    if field or slot then B.rim(obj,"Inset") end
end
-- A panel over the game. The returned line is for the states of its owner.
function B.hud(obj,accent,radius)
    obj:SetAttribute("Illuminated",true)
    obj.BackgroundColor3=UI.color.page
    obj.BackgroundTransparency=UI.glass
    UI.round(obj,radius and radius>=6 and 10 or 8)
    local rim=obj:FindFirstChildOfClass("UIStroke") or UI.line(obj)
    rim.LineJoinMode=Enum.LineJoinMode.Round
    rim.ZIndex=3
    return rim
end
return table.freeze(B)
