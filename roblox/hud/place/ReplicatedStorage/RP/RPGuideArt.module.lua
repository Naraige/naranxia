-- Shared picture sequences for the throne, daily quests, rolls and field guide.
-- Coordinates are in the same design units as NaranxiaUI.
local K=require(game.ReplicatedStorage.NaranxiaUI)
local V=require(script.Parent.RPVector)
local Money=require(script.Parent.RPRollTree).money
local hex=Color3.fromHex
local A={}
local ink=hex("1C1D21")
local gold,ivory=hex("F7F7F8"),hex("F7F7F8")
function A.panel(p,x,y,w,h,tone,radius)
    local f=K.R(p,x,y,w,h,tone or hex("27292F"))
    Instance.new("UICorner",f).CornerRadius=UDim.new(0,(radius or 5)*2)
    return f
end
function A.text(p,body,x,y,w,h,sz,tone,align)
    local t=Instance.new("TextLabel")
    t.Text=body
    t.BackgroundTransparency=1
    t.Position,t.Size=K.U2(x,y),K.U2(w,h)
    t.Font=Enum.Font.BuilderSansBold
    t.TextScaled=true
    t.TextXAlignment=align or Enum.TextXAlignment.Center
    t.TextColor3=tone or ivory
    local max=Instance.new("UITextSizeConstraint")
    max.MaxTextSize=math.max(10,math.round(sz*2))
    max.MinTextSize=8
    max.Parent=t
    t.Parent=p
    return t
end
function A.flow(p,x,y,w,h,steps)
    local count=#steps
    local width=w/count
    local sub=false
    for _,step in steps do if step[3] then sub=true end end
    local cap=sub and 30 or 17
    local size=math.min(h-cap-7,width*.53,46)
    local cy=(h-cap)*.5
    local pictures=A.panel(p,x,y,w,h,hex("27292F"))
    pictures.Name="Steps"
    for i,step in steps do
        local center=(i-.5)*width
        local pic=V.draw(pictures,step[1],center-size/2,cy-size/2,size,gold)
        pic.Name="Step_"..i
        if i<count then
            V.draw(pictures,"forward",width*i-7,cy-7,14,hex("BABBC1"))
        end
        A.text(pictures,step[2],center-width*.47,h-cap-2,width*.94,15,11.8)
        if step[3] then A.text(pictures,step[3],center-width*.47,h-17,width*.94,14,10.1,gold) end
    end
    return pictures
end
function A.rule(p,x,y,w,art,title,value,tall)
    local h=tall or 28
    local row=A.panel(p,x,y,w,h)
    local size=math.min(21,h-6)
    V.draw(row,art,5,(h-size)/2,size,gold)
    local left=size+11
    local half=(w-left-6)*.5
    A.text(row,title,left,1,half-1,h-2,11.2,ivory,Enum.TextXAlignment.Left)
    A.text(row,value,left+half,1,half,h-2,11.2,gold,Enum.TextXAlignment.Right)
    return y+h+4
end
function A.money(p,x,y,w,h,amount)
    local d=math.min(16,h-1)
    V.draw(p,"coin",x,y+(h-d)/2,d,gold)
    -- Reward captions may already carry a leading plus sign.
    local value=Money.parse(amount)
    local text=value~=nil and Money.short(value) or tostring(amount)
    return A.text(p,text,x+d+3,y,w-d-3,h,11.7,gold,Enum.TextXAlignment.Left)
end
function A.key(p,x,y,w,h,key)
    local box=A.panel(p,x,y,w,h,ink,3)
    local edge=Instance.new("UIStroke")
    edge.Color=hex("4A4C55")
    edge.Parent=box
    A.text(box,key,2,0,w-4,h,10.4,gold)
    return box
end
return A
