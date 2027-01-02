-- Small shared controls for the collection book, season and forge.
-- Positions use NaranxiaUI design units. The safe area is owned by RPMenu.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Guide=require(RP.RPGuideArt)
local Items=require(RP.RPItems)
local UI=require(RP.RPRobloxUI)
local hex=Color3.fromHex
local A={U=K.U2,box=K.box,text=Guide.text,art=require(RP.RPVector).draw,
    gold=hex("F7F7F8"),white=hex("F7F7F8"),faint=hex("BABBC1"),mint=UI.color.ok,main=UI.color.main,
    dark=hex("121215"),wine=hex("27292F"),red=UI.color.bad,ink=hex("F7F7F8"),
    violet=hex("27292F"),panel=hex("1C1D21"),green=UI.color.main,
    left=Enum.TextXAlignment.Left,right=Enum.TextXAlignment.Right}

function A.rarity(it)
    return it.tier==1 and A.white or hex(Items.tint[it.tier])
end
function A.short(label)
    return label:match("^(.-)%s+&%s+") or label
end
function A.wash(gui,from,to,angle)
    local grad=Instance.new("UIGradient")
    grad.Color=ColorSequence.new(from,to)
    grad.Rotation=angle or 90
    grad.Parent=gui
    return grad
end
function A.frame(p,name,x,y,w,h,tone)
    local f=K.box(p,x,y,w,h)
    f.Name=name
    if tone then
        f.BackgroundColor3=tone
        f.BackgroundTransparency=0
        f:SetAttribute("Illuminated",true)
    end
    f.BorderSizePixel=0
    return f
end
function A.button(p,name,x,y,w,h,tone,fn)
    local b=Instance.new("TextButton")
    b.Name=name b.Text="" b.BorderSizePixel=0
    b.AutoButtonColor=true
    b.Position,b.Size=K.U2(x,y),K.U2(w,h)
    if tone then b.BackgroundColor3=tone else b.BackgroundTransparency=1 end
    b:SetAttribute("Illuminated",true)
    b.Parent=p
    b.Activated:Connect(function()
        if b.Parent and b.Interactable then fn(b) end
    end)
    return b
end
function A.scroll(p,name,x,y,w,h,body)
    local f=Instance.new("ScrollingFrame")
    f.Name=name f.BackgroundTransparency=1 f.BorderSizePixel=0
    f.Position,f.Size=K.U2(x,y),K.U2(w,h)
    f.ScrollingDirection=Enum.ScrollingDirection.Y
    f.CanvasSize=K.U2(0,body)
    f.ScrollBarThickness=4 f.ScrollBarImageColor3=A.gold
    f.Parent=p
    return f
end
function A.go(f,y,pixels)
    local scale=f.AbsoluteSize.Y/math.max(1,f.Size.Y.Offset/2)
    if scale<=0 then scale=pixels or 1 end
    local bound=math.max(0,(f.CanvasSize.Y.Offset-f.Size.Y.Offset)/2)
    f.CanvasPosition=Vector2.new(0,math.round(math.clamp(y,0,bound)*scale))
end
function A.seal(p,name,x,y,w,h,body,tone,fn)
    local b=A.button(p,name,x,y,w,h,tone,fn)
    local t=A.text(b,body,4,0,w-8,h,12,A.white)
    t.Name="Caption"
    return b,t
end
return table.freeze(A)