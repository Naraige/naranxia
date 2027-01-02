-- The ground of each page. The world stays in sight behind a dark veil, as
-- behind the Roblox menu; the emotes float in a panel of their own.
local Book=require(script.Parent.RPGrimoire)
local Scene=require(script.Parent.RPMenuScene)
local UI=require(script.Parent.RPRobloxUI)
local Style={}
-- The quiet mark of an empty page.
function Style.seal(parent,id,cx,y,size)
    local seal=Instance.new("Frame")
    seal.Name="Seal_"..id
    seal.BackgroundTransparency=1
    seal.Position=UDim2.fromOffset((cx-size*.5)*2,y*2)
    seal.Size=UDim2.fromOffset(size*2,size*2)
    seal.Parent=parent
    local side=math.min(size*2,72)
    Book.draw(seal,id,size-side*.5,size-side*.5,side,UI.color.faint)
    return seal
end
function Style.page(bg,headingId)
    local gui=bg:FindFirstAncestorOfClass("ScreenGui")
    local layer=gui and gui.Parent and gui.Name=="RPMenu" and gui.Parent:FindFirstChild("RPMenuBackdrop")
    local fill=layer and layer:FindFirstChild("FullBleed")
    if fill then
        fill:ClearAllChildren()
        bg.BackgroundTransparency=1
    end
    if headingId=="emotes" then
        bg:SetAttribute("Illuminated",true)
        bg.BackgroundColor3=UI.color.page
        bg.BackgroundTransparency=.08
        UI.round(bg,12)
    else
        Scene.back(fill or bg,headingId,bg)
    end
    return UI.color.line
end
function Style.divider(f,x,y,w)
    if f.Name=="Page_home" then return end
    local line=UI.panel(f,"Keyline",x*2,y*2,w*2,1,nil,UI.color.line,.88)
    return line
end
-- A tile of the home page: one line icon, centred where the picture was.
function Style.card(b,id,x,y,size)
    Book.draw(b,id,x*2,y*2,size*2)
    return function() end
end
return table.freeze(Style)
