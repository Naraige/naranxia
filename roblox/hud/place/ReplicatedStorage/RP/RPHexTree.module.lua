-- © 2026 Naranxia • Naraige. Original code and artwork. All rights reserved.
-- Auto Roll sits between the independent Fusion and Bag tracks.
-- Bounty I leads to the Merchant. The market leads to drinks and alchemy.
local RP=script.Parent
local K=require(game:GetService("ReplicatedStorage").NaranxiaUI)
local Art=require(RP.RPNodeArt)
local Vector=require(RP.RPVector)
local Guide=require(RP.RPGuideArt)
local Tree=require(RP.RPRollTree)
local Layout=require(RP.RPHexLayout)
local ratio=math.sqrt(3)*.5
local hex=Color3.fromHex
local ivory,brass,muted=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1")
local UI=require(RP.RPRobloxUI)
local C=UI.color
local branch={{1,4,7},{2,5,8},{3,6,9}}
local roman={"I","II","III"}
local Hex={}
-- A destination sharing the Merchant receipt, not another rank to buy.
Hex.auction=table.freeze({id="auction",name="Auction House",cost=Tree.byId.merchant.cost})
local art
-- The Studio gallery must persist after a save without temporary image objects.
if not game:GetService("RunService"):IsRunning() then art=false end
local function shape()
    local size=Vector2.new(128,112)
    local canvas=game:GetService("AssetService"):CreateEditableImage({Size=size})
    if not canvas then return false end
    local pixels=buffer.create(128*112*4)
    for y=0,111 do
        for x=0,127 do
            local x0,y0=(x+.5)/64-1,(y+.5)/56-1
            local u,v=math.abs(x0),math.abs(y0)
            local side=u+.5*v
            local edge=math.max(v,side)
            -- A flat plate. The colour says what the rank is waiting for.
            local base=255
            local alpha=math.clamp(math.round((1-edge)*12800),0,255)
            local j=(y*128+x)*4
            buffer.writeu32(pixels,j,base*65793+alpha*16777216)
        end
    end
    canvas:WritePixelsBuffer(Vector2.zero,size,pixels)
    return Content.fromObject(canvas)
end
local function plate(parent,diameter,z)
    if art==nil then
        local ok,result=pcall(shape)
        art=ok and result or false
    end
    if art then
        local o=Instance.new("ImageLabel")
        o.Name="Hexagon"
        o.AnchorPoint=Vector2.new(.5,.5)
        o.Position=UDim2.fromScale(.5,.5)
        o.Size=K.U2(diameter,diameter*ratio)
        o.BackgroundTransparency=1
        o.ZIndex=z
        o.ImageContent=art
        o.Parent=parent
        return function(color)
            o.Visible=color~=nil
            if color then o.ImageColor3=color end
        end
    end
    -- Three inscribed rectangles also form a regular hexagon on devices
    -- without an editable image budget.
    local parts={}
    for i,angle in {0,60,-60} do
        local f=K.R(parent,0,0,diameter*.5,diameter*ratio,ivory,1,z)
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromScale(.5,.5)
        f.Rotation=angle
        parts[i]=f
    end
    return function(color)
        for _,f in parts do
            f.Visible=color~=nil
            if color then f.BackgroundColor3=color end
        end
    end
end
local function tile(parent,name,x,y,d,activate)
    local h=d*ratio
    local b=Instance.new("TextButton")
    b.Name=name b.Text="" b.BackgroundTransparency=1
    b.Font=Enum.Font.Arcade
    b.AnchorPoint=Vector2.new(.5,.5)
    b.Position=K.U2(x,y)
    b.Size=K.U2(d,h)
    b.ZIndex=3 b.AutoButtonColor=false
    b.Parent=parent
    b.Activated:Connect(function(io) if b.Parent then activate(b,io) end end)
    local edge=plate(b,d+.9,1)
    local outline=plate(b,d-2.1,2)
    local face=plate(b,d-3.1,3)
    local tone,over=C.card,false
    local function fill(color)
        tone=color
        face(over and color:Lerp(ivory,.1) or color)
    end
    local title=Guide.text(b,"",d*.04,h*.562,d*.92,h*.274,math.min(10.2,d*.216),ivory)
    title.Name="Label" title.ZIndex=6
    title.Font=Enum.Font.Arcade
    local function focus()
        b.ZIndex=4
        over=true fill(tone)
    end
    local function blur()
        b.ZIndex=3
        over=false fill(tone)
    end
    b.MouseEnter:Connect(focus) b.MouseLeave:Connect(blur)
    b.SelectionGained:Connect(focus) b.SelectionLost:Connect(blur)
    return {b=b,x=x,y=y,w=d,h=h,fill=fill,outline=outline,edge=edge,title=title}
end
-- Use the same drink, heraldry and sun emblems as the tavern and the HUD.
local vectors={fusion=true,auto=true,bag=true,tonic=true,cider=true,founder=true,dawn=true}
local compactNames={auction="Auction",tonic="Tea",cider="Cider",dawn="Envoy"}
local function symbol(cell,id,dim)
    if cell.icon and cell.dim==dim then return end
    if cell.icon then cell.icon:Destroy() end
    if vectors[id] then
        local size=cell.w*(cell.split and not cell.single and .31 or .40)
        cell.icon=Vector.draw(cell.b,Tree.byId[id].icon,(cell.w-size)/2,cell.h*.33-size/2,size,dim and C.faint or ivory)
        cell.icon.ZIndex=5
    else
        cell.icon=Art.draw(cell.b,id,cell.w,cell.h*.65,math.floor(cell.w*(cell.split and not cell.single and .64 or .82)+.5),5,dim)
    end
    cell.dim=dim
end
-- The chosen rank stands in a white outline, a little away from its face.
local function palette(cell,inside,chosen,dim)
    cell.edge(chosen and ivory or nil)
    cell.outline(chosen and C.page or nil)
    cell.fill(inside)
    cell.title.TextColor3=dim and C.faint or ivory
end
function Hex.size(width,available,min)
    local narrow=width<math.max(345,10*min+5)
    local span=narrow and 5.5 or 10
    local tall=(narrow and 8 or 5)*ratio
    local d=math.min((width-6)/span,math.max(min,math.min(57,(available-5)/tall)))
    return narrow,d,math.max(available,math.ceil(d*tall+5))
end
function Hex.draw(parent,w,h,rows,d,callbacks)
    local cells={}
    local points=Layout.points(rows)
    local actions={}
    -- Keep the artwork and ranks distinct when the combined title would
    -- shrink to a few pixels. The full name remains in the selected offer.
    local split=callbacks.pixels and d*callbacks.pixels<76
    local function dispatch(button,input)
        local key=button.Name
        if input and (input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch) then
            local center=button.AbsolutePosition+button.AbsoluteSize*.5
            local offset=game:GetService("GuiService"):GetGuiInset()
            local dx,dy=input.Position.X-center.X,input.Position.Y-center.Y
            -- Respect both Core UI and device-safe insets.
            if math.abs(dx)>button.AbsoluteSize.X*.5+1 then dx-=offset.X end
            if math.abs(dy)>button.AbsoluteSize.Y*.5+1 then dy-=offset.Y end
            local span=math.max(1,button.AbsoluteSize.X)
            local pos=points[key]
            key=Layout.hit(points,pos.x+dx/span,pos.y+dy/span)
        end
        if key and actions[key] then actions[key]() end
    end
    local function place(name,action)
        local at=points[name]
        actions[name]=action
        return tile(parent,name,w*.5+at.x*d,h*.5+at.y*d,d,dispatch)
    end
    local core=place("AutoRoll",callbacks.toggle)
    core.title.Text=split and "Auto" or "Auto Roll"
    symbol(core,"auto",false)
    local function line(node)
        for rank=1,#node.cost do
            local key="Node_"..node.id..(rank==1 and "" or "_"..rank)
            local cell=place(key,function() callbacks.select(node,rank) end)
            cell.node,cell.rank=node,rank
            cell.single=#node.cost==1
            local title=cell.single and node.name or node.name.." "..roman[rank]
            cell.b:SetAttribute("UpgradeName",title)
            cell.split=split
            if split and not cell.single then
                local rankText=Guide.text(cell.b,roman[rank],d*.14,cell.h*.2,d*.20,cell.h*.26,11,ivory)
                rankText.Name="Rank"
                rankText.Font=Enum.Font.Arcade
                rankText.ZIndex=6
            end
            cell.title.Text=compactNames[node.id] or (split and node.name or title)
            cell.title.Size=K.U2(d*.79,cell.h*(split and .29 or .26))
            cell.title.Position=K.U2(d*.105,cell.h*.55)
            cell.title.UITextSizeConstraint.MaxTextSize=math.ceil(d*.43)
            table.insert(cells,cell)
        end
    end
    line(Tree.byId.fusion)
    line(Tree.byId.bag)
    for _,track in branch do
        for step=1,3 do line(Tree.nodes[track[step]]) end
    end
    -- Single purchases have no superfluous rank labels. The offer shows
    -- their full names even when the small tile only says Tea or Cider.
    for _,id in {"merchant","dawn","founder","tonic","cider","potion","alchemy"} do line(Tree.byId[id]) end
    line(Hex.auction)
    -- Blue: this rank can be bought now. Dark blue: it is next, but it costs
    -- more than the purse holds. Grey: owned. Black: something comes before it.
    return function(s,skill,level,balance)
        local function offer(node)
            local cost,lock=Tree.offer(s,node)
            return cost and not lock and Tree.money.cmp(balance or 0,cost)>=0,lock
        end
        local hasAuto=Tree.level(s,"auto")>0
        local live=hasAuto and s.enabled
        core.title.Text=not hasAuto and (split and "Auto" or "Auto Roll") or live and "Pause" or (split and "Start" or "Start auto")
        palette(core,hasAuto and (live and C.main or C.press) or offer(Tree.byId.auto) and C.main or C.dim,skill.id=="auto",false)
        for _,cell in cells do
            local node,rank=cell.node,cell.rank
            local access=node==Hex.auction and Tree.byId.merchant or node
            local n=Tree.level(s,access.id)
            local owned=rank<=n
            local nextRank=rank==n+1
            local can,lock=offer(access)
            local dim=not owned and (not nextRank or lock~=nil)
            local active=node==skill and rank==level
            palette(cell,owned and C.raised or dim and C.card or can and C.main or C.dim,active,dim)
            symbol(cell,node.id,dim)
            if owned and not cell.check then
                local check=Guide.text(cell.b,"✓",cell.w*.65,cell.h*(split and .18 or .09),cell.w*(split and .2 or .24),cell.h*.28,9,ivory)
                check.Font=Enum.Font.Arcade
                check.TextColor3=C.ok
                check.ZIndex=7 check.Name="Owned"
                cell.check=check
            end
            if cell.check then cell.check.Visible=owned end
        end
    end
end
return table.freeze(Hex)