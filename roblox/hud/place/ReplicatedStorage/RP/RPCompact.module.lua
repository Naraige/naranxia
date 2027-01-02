-- The pieces of the HUD, in the manner of the default Roblox menu: the player
-- card, the name of the place, the throne clock and the side buttons.
local H={}
local Vector=require(script.Parent.RPVector)
local UI=require(script.Parent.RPRobloxUI)
local Money=require(script.Parent.RPRollTree).money
local Tween=game:GetService("TweenService")
local UIS=game:GetService("UserInputService")
local C=UI.color
local player=game:GetService("Players").LocalPlayer
local function calm() return player and player:GetAttribute("P_rm")==true end
function H.glyph(K,p,id,x,y,u,color)
    return Vector.draw(p,id,x,y,7*u,color or C.text)
end
local function bindFocus(b,paint)
    local hovered,selected=false,false
    UI.hover(b,function(on) hovered=on paint(on or selected) end)
    b.SelectionGained:Connect(function() selected=true paint(true) end)
    b.SelectionLost:Connect(function() selected=false paint(hovered) end)
end
local function hit(K,p,name,x,y,w,h,fn)
    local b=Instance.new("TextButton")
    b.Name=name
    b.Text=""
    b.BackgroundTransparency=1
    b.AutoButtonColor=false
    b.Position=K.U2(x,y)
    b.Size=K.U2(w,h)
    b.Parent=p
    b.Activated:Connect(fn)
    return b
end
local names={bag="Bag",rolls="Rolls",pass="Quests",ranking="Ranks"}
function H.quick(K,parent,UW,menus,touch,go)
    local old=parent:FindFirstChild("MenuGrid")
    if old then old:Destroy() end
    local entries,seen={},{}
    for _,v in menus do
        if not seen[v.id] then seen[v.id]=true table.insert(entries,v) end
    end
    local single=UW>=440 and UW<614
    local width,height=single and 122 or 218,12+math.ceil(#entries/(single and 1 or 2))*28
    local grid=K.box(parent,UW-width-36,UW<440 and 53 or 6,width,height)
    grid.Name="MenuGrid"
    grid.ZIndex=10
    UI.panel(grid,"Plate",0,0,width*2,height*2,12,C.page,.04)
    for i,v in entries do
        local x=single and 11 or 7+(i-1)%2*104
        local y=single and 7+(i-1)*28 or 7+math.floor((i-1)/2)*28
        local b=hit(K,grid,"Quick_"..v.id,x,y,100,25,function() go(v.id) end)
        local bg=UI.panel(b,"Hover",0,0,200,50,8,C.line,1)
        UI.icon(b,v.id,10,13,24,C.text)
        local key=not touch and v.key
        UI.label(b,"Caption",names[v.id] or v.label,46,0,key and 118 or 146,50,17,C.text,false)
        if key then UI.key(b,key,168,14,22) end
        bindFocus(b,function(on) bg.BackgroundTransparency=on and .88 or 1 end)
    end
    return grid
end

-- ===== side buttons =====
local icons={menu="hudMenu",face="hudSmile",blade="hudSword",helmet="hudHelm",cuirass="hudPlate"}
-- state: nil for a plain icon, true for a full one (it shows) and "off" for
-- one that is struck through (it is hidden).
function H.button(K,p,id,name,x,y,label,fn,state)
    local b=hit(K,p,name,x,y,24,24,fn)
    local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
    if touch then
        b.Position=K.U2(x-2,y-2)
        b.Size=K.U2(28,28)
        local pad=Instance.new("UIPadding")
        pad.PaddingLeft=UDim.new(0,4)
        pad.PaddingTop=UDim.new(0,4)
        pad.Parent=b
        -- No common plate on a touch screen: each button brings its own.
        UI.panel(b,"Plate",-4,-4,56,56,12)
    end
    local glow=UI.panel(b,"Hover",0,0,48,48,10,C.line,1)
    local ring=UI.line(glow,C.text,1,2)
    ring.Name="StateBorder"
    local art=UI.icon(b,icons[id] or id,12,12,24,C.text,state)
    art.ZIndex=2
    if state=="off" then art.ImageTransparency=.3 end
    local tip
    local caption=label~="" and label or name
    bindFocus(b,function(v)
        glow.BackgroundTransparency=v and .88 or 1
        ring.Transparency=v and UIS.PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
        if touch then return end
        if v and not tip then
            tip=UI.tip(b,caption,x>60 and "left" or "right")
            -- A key beside the button keeps its place.
            local gap=b:GetAttribute("TipGap")
            if gap then tip.Position=UDim2.new(0,-gap,.5,0) end
        end
        if tip then tip.Visible=v end
    end)
    b.MouseButton1Down:Connect(function() glow.BackgroundTransparency=.78 end)
    b.MouseButton1Up:Connect(function() glow.BackgroundTransparency=.88 end)
    return b
end
-- One plate under neighbouring buttons. It follows them when the quests push
-- them down, and shrinks when one of them leaves.
function H.dock(layer,name,buttons)
    local plate=UI.panel(layer,name,0,0,0,0,12)
    plate.ZIndex=0
    plate.Active=false
    local function shown(b)
        local p=b
        while p and p~=layer do
            if p:IsA("GuiObject") and not p.Visible then return false end
            p=p.Parent
        end
        return p==layer
    end
    local function fit()
        if not plate.Parent then return end
        local x0,y0,x1,y1
        for _,b in buttons do
            if not shown(b) then continue end
            local at,size=b.Position,b.Size
            x0=math.min(x0 or math.huge,at.X.Offset) y0=math.min(y0 or math.huge,at.Y.Offset)
            x1=math.max(x1 or -math.huge,at.X.Offset+size.X.Offset) y1=math.max(y1 or -math.huge,at.Y.Offset+size.Y.Offset)
        end
        plate.Visible=x0~=nil
        if not x0 then return end
        plate.Position=UDim2.fromOffset(x0-4,y0-4)
        plate.Size=UDim2.fromOffset(x1-x0+8,y1-y0+8)
    end
    for _,b in buttons do
        for _,key in {"Position","Visible"} do b:GetPropertyChangedSignal(key):Connect(fit) end
        if b.Parent~=layer then b.Parent:GetPropertyChangedSignal("Visible"):Connect(fit) end
    end
    fit()
    return plate
end

-- ===== the name of the place =====
-- It shows for five seconds and leaves. A rebuilt HUD does not show it again.
local place,since="",0
local STAY=5
local function location(K,p,d,x,y,w,h,area)
    local room=K.box(p,x,y,w,h)
    room.Name="Location"
    if area then
        room.Position=UDim2.fromOffset(math.round(area.x/d.scale),math.round(area.y/d.scale))
        room.Size=UDim2.fromOffset(math.floor(area.w/d.scale),math.floor(math.max(0,area.h)/d.scale))
        room.Visible=area.w>=54 and area.h>=18
    end
    local width,height=room.Size.X.Offset,area and math.min(44,room.Size.Y.Offset) or 42
    local top=area and math.floor((room.Size.Y.Offset-height)*.5) or 3
    local plate=UI.panel(room,"Plate",0,top,height,height,UDim.new(.5,0))
    plate.AnchorPoint=Vector2.new(.5,0)
    plate.Position=UDim2.new(.5,0,0,top)
    local side=math.round(height*.45)
    local pin=UI.icon(plate,"pin",math.round(height*.34),(height-side)*.5,side,C.text)
    local lead=math.round(height*.34)+side+7
    local title=UI.label(room,"RoomName",d.room or "Grand Hall",0,top,width-lead-16,height,math.round(height*.47),C.text,true,Enum.TextXAlignment.Center)
    title.AnchorPoint=Vector2.new(.5,0)
    title.Position=UDim2.new(.5,math.round((lead-16)*.5),0,top)
    title.ZIndex=2
    local function fit()
        local b=title.TextBounds.X
        if b>0 then plate.Size=UDim2.fromOffset(math.ceil(b)+lead+17,height) end
    end
    title:GetPropertyChangedSignal("TextBounds"):Connect(fit)
    fit()
    -- Tooltips can borrow this spot: the plate follows the title.
    title:GetPropertyChangedSignal("Visible"):Connect(function() plate.Visible=title.Visible end)
    local turn=0
    local function fade(out,quick)
        local info=TweenInfo.new((quick or calm()) and 0 or .3)
        Tween:Create(plate,info,{BackgroundTransparency=out and 1 or UI.glass}):Play()
        Tween:Create(pin,info,{ImageTransparency=out and 1 or 0}):Play()
        Tween:Create(title,info,{TextTransparency=out and 1 or 0}):Play()
    end
    local function show(quick)
        turn+=1
        local me=turn
        if title.Text~=place then place,since=title.Text,os.clock() end
        local left=STAY-(os.clock()-since)
        if left<=0 then fade(true,true) return end
        fade(false,quick)
        task.delay(left,function() if turn==me and room.Parent then fade(true) end end)
    end
    title:GetPropertyChangedSignal("Text"):Connect(function() show() end)
    show(true)
    return room
end

function H.summary(K,p,UW,d,go)
    local top=d.safeTop or 0
    local left=d.safeLeft or 0
    local right=UW-(d.safeRight or 0)
    local width=64
    local tx=math.min(UW-width-5,right-width-2)
    local ty=3
    local compassWidth=24
    if tx-compassWidth<left or tx-compassWidth<UW*.5+22 then tx=UW-width-5 ty=top+3 end
    local roomWidth=math.min(230,UW-12,UW-2*left-8,2*math.min(tx-compassWidth,right)-UW-8)
    local roomY=3
    local barY=top+4
    if roomWidth<104 then
        roomWidth=math.min(230,UW-12)
        -- Keep vitals above the side menu even if both top corners are occupied.
        tx=UW-width-5
        ty=barY
        roomY=barY+30
    elseif roomWidth>UW-240 then barY=math.max(33,barY) end

    -- The player card: 224 by 56 of the HUD's own pixels.
    local bar=K.box(p,6,barY,112,28)
    bar.Name="Vitals"
    local back=UI.panel(bar,"Plate",0,0,224,56,12)
    local portrait=UI.panel(bar,"Portrait",8,8,40,40,8,C.raised,0)
    portrait.ClipsDescendants=true
    require(script.Parent.RPAvatarPreview).head(portrait,d.look)
    local view=portrait:FindFirstChild("CharacterPreview")
    if view then
        view.AnchorPoint=Vector2.new(.5,.5)
        view.Position=UDim2.fromScale(.5,.5)
        view.Size=UDim2.fromOffset(50,50)
        UI.round(view,10)
    end
    UI.icon(bar,"heart",58,10,16,C.text,true)
    local track=UI.panel(bar,"HealthTrack",80,14,96,8,UDim.new(.5,0),C.line,.8)
    local fill=UI.panel(track,"Fill",0,0,0,8,UDim.new(.5,0),C.good,0)
    fill.Size=UDim2.fromScale(1,1)
    local hp=UI.label(bar,"Health","",180,7,36,22,16,C.text,true,Enum.TextXAlignment.Right)
    UI.icon(bar,"coin",57,30,18,C.text)
    local coins=UI.label(bar,"Balance","",80,28,136,22,18,C.text,true)
    local function balance(n)
        coins.Text=Money.short(n or 0)
    end
    balance(d.coins)
    local open=hit(K,bar,"InventoryStatus",0,0,112,28,function() go("bag") end)
    bindFocus(open,function(on) back.BackgroundColor3=on and C.raised or C.page end)

    local area=d.phone and d.phone.Location
    if area then roomWidth=math.max(1,area.w/(2*d.scale)) end
    location(K,p,d,(UW-roomWidth)/2,roomY,roomWidth,28,area)

    -- The throne clock: crown, state, time.
    local clock=K.box(p,tx,ty,width,21)
    clock.Name="CrownClock"
    local face=UI.panel(clock,"Plate",0,0,width*2,42,UDim.new(.5,0))
    local cell=d.phone and d.phone.CrownClock
    local tight=cell~=nil and cell.w<width*1.8
    UI.icon(clock,"hudCrown",tight and 9 or 13,11,19,C.text,true)
    UI.label(clock,"Phase","Next",tight and 30 or 38,0,38,42,14,C.soft,false)
    local timer=UI.label(clock,"Time","00:00",70,0,width*2-(tight and 79 or 83),42,18,C.text,true,Enum.TextXAlignment.Right)
    local throne=hit(K,clock,"Throne",0,0,width,25,function() go("throne") end)
    bindFocus(throne,function(on) face.BackgroundColor3=on and C.raised or C.page end)

    local shown
    return timer,function(v,max)
        local q=math.clamp(v/math.max(1,max),0,1)
        local goal={Size=UDim2.fromScale(q,1),BackgroundColor3=UI.health(q)}
        if shown and not calm() then Tween:Create(fill,TweenInfo.new(.25,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal):Play()
        else fill.Size,fill.BackgroundColor3=goal.Size,goal.BackgroundColor3 end
        shown=true
        hp.Text=tostring(math.ceil(v))
    end,balance
end
return H
