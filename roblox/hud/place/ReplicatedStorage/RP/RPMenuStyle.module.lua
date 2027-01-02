-- One local theme for the game's own panels and HUD. Platform UI and
-- other players' chat never enter this tree.
local Blocks=require(script.Parent.RPBlockUI)
local UI=require(script.Parent.RPRobloxUI)
local Style={}
-- Neutral control surfaces only. Never tint portraits, banner pixels,
-- inventory artwork, item rarity, or the status of an action.
local colors={}
local function group(to,values)
    for _,from in values do colors[from:lower()]=Color3.fromHex(to) end
end
group("121215",{"161022","1B172B","1F1A30","181222","1D172B","171322","1F182A","201B30","1C182D","1C1529","181614","221D18","1D1917","171321","211A31","171125","211A30","201C19","1D182A"})
group("1C1D21",{"31294A","2E2541","2C2340","2B2240","39294C","2D2441","302643","362C4B","332B46","2A203D","281F38","2C243D","2B233C","28231F","2C251F","2D251E","211D1B","211D19","231D19","241D18","302843","2C2441","241D31","261F34","211B30"})
group("27292F",{"41335A","443656","35294F","3A2D53","362A4D","312844","372D50","35264A","302922","302821","322C26","332B23","2F271E","221C18","2C251E","382D48","372B4C","302644","342A49","352B46"})
group("363841",{"3E3024","473A2C","433458","433255"})
local function surface(o)
    if o:GetAttribute("Illuminated") or o.BackgroundTransparency>.4 or o.Rotation~=0 then return end
    local size=o.Size
    if (size.X.Scale==0 and size.X.Offset<28) or (size.Y.Scale==0 and size.Y.Offset<22) then return end
    local paint=colors[o.BackgroundColor3:ToHex()]
    if paint then o.BackgroundColor3=paint end
end
-- One family everywhere: Builder Sans, the type of the Roblox menu. The old
-- pixel type was wide and low, so its sizes come down a little.
local family=UI.bold.Family
local heavy={[Enum.FontWeight.SemiBold]=true,[Enum.FontWeight.Bold]=true,[Enum.FontWeight.ExtraBold]=true,[Enum.FontWeight.Heavy]=true}
local function modern(o)
    local face=o.FontFace
    if face.Family==family or face.Family==UI.iconFamily then return end
    local font=o.Font
    if font==Enum.Font.Code or font==Enum.Font.RobotoMono then return end
    local pixels=font==Enum.Font.Arcade
    o.FontFace=(pixels or font==Enum.Font.Antique or heavy[face.Weight]) and UI.bold or UI.medium
    if not pixels then return end
    local limit=o:FindFirstChildOfClass("UITextSizeConstraint")
    if limit then
        local max=math.max(9,math.round(limit.MaxTextSize*.84))
        limit.MinTextSize=math.min(limit.MinTextSize,max)
        limit.MaxTextSize=max
    elseif not o.TextScaled then
        o.TextSize=math.max(9,math.round(o.TextSize*.84))
    end
end
function Style.apply(root)
    if root:GetAttribute("PixelMenu") then return end
    root:SetAttribute("PixelMenu",true)
    local menu=root.Name=="RPMenu" or root.Name=="MenuValidation" or root.Name=="TradeInvitation"
    local pending={}
    local queued=false
    local function flush()
        queued=false
        for item in pending do
            if not item.Parent or not item:IsDescendantOf(root) then continue end
            if item:IsA("TextLabel") or item:IsA("TextBox") or item:IsA("TextButton") then
                modern(item)
            end
            if menu then surface(item) end
            Blocks.frame(item,menu)
        end
        table.clear(pending)
    end
    local function add(o)
        -- Batch controls after construction. A border and its label can
        -- arrive together, and may already have been replaced by a reflow.
        if o:IsA("UIStroke") or o:IsA("UICorner") then
            if o.Name=="BlockEdge" then return end
            o=o.Parent
            if not o or not o:IsA("GuiObject") then return end
        elseif not (o:IsA("TextLabel") or o:IsA("TextBox") or o:IsA("GuiButton") or (menu and o:IsA("Frame") and o.BackgroundTransparency<.4)) then
            return
        end
        pending[o]=true
        if not queued then queued=true task.defer(flush) end
    end
    root.DescendantAdded:Connect(add)
    for _,obj in root:GetDescendants() do add(obj) end
end

-- Extend only the opaque background past the safe rectangle. All controls
-- stay inside the CoreUISafeInsets area on phones, tablets, PC and TVs.
function Style.backdrop(gui)
    local layer=Instance.new("ScreenGui")
    layer.Name=gui.Name.."Backdrop"
    layer.ResetOnSpawn=gui.ResetOnSpawn
    layer.DisplayOrder=gui.DisplayOrder-1
    layer.Enabled=gui.Enabled
    layer.ScreenInsets=Enum.ScreenInsets.None
    layer.ClipToDeviceSafeArea=false
    local fill=Instance.new("Frame")
    fill.Name="FullBleed"
    fill.Size=UDim2.fromScale(1,1)
    fill.BorderSizePixel=0
    fill.BackgroundColor3=UI.color.page
    fill.Active=true
    fill.Parent=layer
    layer.Parent=gui.Parent
    gui:GetPropertyChangedSignal("Parent"):Connect(function() layer.Parent=gui.Parent end)
    gui:GetPropertyChangedSignal("Enabled"):Connect(function() layer.Enabled=gui.Enabled end)
    gui.Destroying:Once(function() layer:Destroy() end)
    return fill
end
return table.freeze(Style)