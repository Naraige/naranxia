-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- All measurements here are in device-safe screen pixels. The art kit uses
-- a separate scale, so translate only once at the edge of each component.
local L={}

function L.active(w,h,touch)
    return touch and w>h and (h<=560 or w>=h*1.65)
end

-- Keep the two actions just inside the jump button. Small landscape phones
-- have very little room ABOVE jump, even if they are less than 520px wide.
function L.combat(w,h,jump)
    local tight=w<530 or h<250
    local bw=math.clamp(math.round(w*.112),tight and 58 or 68,98)
    local bh=math.clamp(math.floor((h-24)/4),36,46)
    local gap=6
    local right=math.clamp(math.round(w*.15),tight and 104 or 110,140)
    local bottom=math.clamp(math.round(h*.09),12,38)
    local reserve=jump or (h>=450 and 212 or 103)
    right=math.max(right,math.min(reserve+6,math.max(right,w*.5-bw-65)))
    if w<418 then
        right,bottom=6,104
        bw=math.min(bw,math.max(44,w-286))
        bh=math.clamp(math.floor((h-bottom-gap-4)/2),30,37)
    end
    return {x=w-right-bw,y=h-bottom-2*bh-gap,w=bw,h=2*bh+gap,
        button=bh,gap=gap,right=right,bottom=bottom}
end

-- A header lives in the free portion of the Roblox top bar. Only the title
-- and clock can use that strip, so the first row always clears the chat button.
function L.measure(w,h,top,first,last,zoom)
    local pad=w<530 and 6 or 8
    local gap=math.clamp(math.floor(w/116),4,6)
    local available=h-top
    local factor=math.clamp(1+((zoom or 1)-1)*.4,.9,1.2)
    local preferred=math.clamp(math.round(h*.118*factor),40,52)
    local rows=available>=244 and 3 or available>=202 and 2 or 1
    local side=math.min(preferred,math.floor((available-114-pad-(rows-1)*gap)/rows))
    if rows==1 then
        side=math.min(preferred,math.floor((w-2*pad-9*gap)/11))
    end
    side=math.max(24,side)
    local width=4*side
    local y=top+pad
    local clockW=math.min(108,math.max(88,math.floor(w*.145)))
    local right=math.min(last or w,w)-pad
    local left=math.max(first or 0,0)+gap
    local clockH=math.min(44,math.max(34,math.floor(top-8)))
    local compass=math.ceil(clockW*.41)
    local inline=top>=38 and right-left>=clockW+compass+gap
    local cx=inline and right-clockW or w-pad-clockW
    local cy=inline and math.floor((top-clockH)*.5) or y
    local maxTitle=inline and cx-compass-gap or right
    local titleW=math.max(0,math.min(310,maxTitle-left))
    local tx=math.clamp(math.round((w-titleW)*.5),left,math.max(left,maxTitle-titleW))
    local ty=math.max(0,math.floor((top-40)*.5))
    local armourY=inline and y or cy+clockH+gap
    local quickY=y+(rows-1)*(side+gap)
    local quickX=rows==1 and pad+width+3*gap+2*side or pad
    local stride=rows==1 and side+gap or math.floor((width-side)*.5)
    -- A single quest button spans the entire free band. Keep the same
    -- left-hand controls and combat clearance on short devices.
    local infoW=rows==3 and width or 2*side+gap
    local infoX=rows==3 and pad or pad+width+gap
    local infoY=rows==3 and y+side+gap or y
    local combat=L.combat(w,h-top,h>500 and 212 or 103)
    combat.y+=top
    local hands=math.clamp(math.round(math.min(h*.147*factor,(w*.5-174)*.92)),40,61)
    local handsCenter=math.min(w*.5,combat.x-gap-hands-6)
    local plan={
        w=w,h=h,top=top,pad=pad,gap=gap,side=side,rows=rows,
        hands=hands,handsCenter=handsCenter,
        roll=math.clamp(math.round(w*.325*factor),146,249),
        rollHeight=math.clamp(math.floor(available*.165),40,48),
        combat=combat,
        Vitals={x=pad,y=y,w=width,h=side},
        Location={x=tx,y=ty,w=titleW,h=math.min(40,top-4)},
        CrownClock={x=cx,y=cy,w=clockW,h=clockH},
        TrackedQuests={x=infoX,y=infoY,w=infoW,h=side},
        Sprint={x=quickX,y=quickY,w=side,h=side},
        Menu={x=quickX+stride,y=quickY,w=side,h=side},
        Emotes={x=quickX+2*stride,y=quickY,w=side,h=side},
        ArmourVisibility={x=w-pad-side*2-gap,y=armourY,w=side,h=side},
        HelmetToggle={x=w-pad-side,y=armourY,w=side,h=side},
    }
    return plan
end

-- Find the nearest clear rectangle without moving any of the obstacles.
-- All callers work in a single coordinate space (pixels or their own layer).
function L.fit(w,h,top,blocks,rw,rh,x,y,pad)
    if w<rw+2*pad or h<top+rh+pad then return end
    local best,cost
    local function row(at)
        if at<top or at+rh>h-pad then return end
        local function candidate(left)
            if left<pad or left+rw>w-pad then return end
            local d=math.abs(at-y)+math.abs(left-x)
            if cost and cost<=d then return end
            for _,b in blocks do
                if left<b.right and left+rw>b.x and at<b.bottom and at+rh>b.y then return end
            end
            best,cost={x=left,y=at,w=rw,h=rh},d
        end
        candidate(math.clamp(x,pad,w-pad-rw))
        candidate(pad)
        candidate(w-pad-rw)
        for _,b in blocks do
            if at<b.bottom and at+rh>b.y then
                candidate(b.right)
                candidate(b.x-rw)
            end
        end
    end
    row(math.clamp(y,top,h-pad-rh))
    if cost==0 then return best end
    row(top)
    row(h-pad-rh)
    for _,b in blocks do
        row(b.y-rh)
        row(b.bottom)
    end
    return best
end

-- Device-safe pixels. The two status strips keep their native aspect
-- ratios. Closing the shortcuts releases every slot except health and fold.
function L.shortcuts(plan,chatRight,chatBottom,barTop,royal,folded,helm,suit,sprint,noQuests)
    local w,h,gap,pad=plan.w,plan.h,plan.gap,plan.pad
    local top=plan.top+pad
    local clock,combat=plan.CrownClock,plan.combat
    local keys={}
    if not folded then
        if sprint then table.insert(keys,"Sprint") end
        table.insert(keys,"Menu")
        table.insert(keys,"RollActions")
        table.insert(keys,"Emotes")
        if helm then table.insert(keys,"HelmetToggle") end
        if suit then table.insert(keys,"ArmourVisibility") end
    end
    local hasQuest=not folded and not royal and not noQuests
    local compact=h<345
    local preferred=math.clamp(plan.side,40,52)
    local right=math.ceil(chatRight or 0)
    local bottom=math.ceil(chatBottom or 0)
    local line=barTop and barTop>0 and math.floor(barTop) or math.max(top,bottom-38)
    local function pack(side,limit,inputOnly,minimal,paired)
        local blocks,areas={},{}
        local space=side<36 and 3 or gap
        local stride=side+space
        local function avoid(x,y,x2,y2)
            table.insert(blocks,{x=x-space,y=y-space,right=x2+space,bottom=y2+space})
        end
        avoid(0,h-113,112,h)
        avoid(combat.x,combat.y,w,h)
        local jump=h>500 and 212 or 103
        avoid(w-jump,h-jump,w,h)
        local cx=plan.handsCenter
        avoid(cx-plan.hands-8,h-plan.hands-pad-4,cx+plan.hands+8,h)
        if royal then
            -- Leave the guide a clear band above the weapon slots.
            local tall=h>w and h>450
            local base=tall and math.clamp(h*.18,106,144) or plan.hands+pad+10
            local high=tall and (w<348 and 108 or 62) or 42
            avoid(0,h-base-high-5,w,h)
        end
        if clock.y+clock.h+space>top then
            avoid(clock.x-math.ceil(clock.w*.41)-gap,clock.y,w,clock.y+clock.h)
        end
        if right>0 and bottom>top then
            avoid(0,inputOnly and line or plan.top,right,bottom)
        end
        local function place(id,width,height,x,y)
            local r=L.fit(limit,h,top,blocks,width,height,x,y,pad)
            if not r then return false end
            areas[id]=r
            avoid(r.x,r.y,r.x+r.w,r.y+r.h)
            return true
        end
        local bar=math.floor(side*.9)
        if not place("Vitals",bar*4,bar,pad,top) then return end
        local vitals=areas.Vitals
        local x,y=vitals.x,vitals.y
        if not place("FoldShortcuts",side,side,x+vitals.w+space,y) then return end
        if folded or minimal then return areas end
        local nextRow=y+stride
        if hasQuest then
            local width=math.floor(bar*plan.TrackedQuests.w/plan.side)
            if not place("TrackedQuests",width,bar,x,nextRow) then return end
            nextRow+=stride
        end
        -- Place the mask under the fold handle, leaving one full row for
        -- sprint, the menu, the die and the look of the armour.
        local mask=paired and hasQuest and place("Emotes",side,side,x+vitals.w+space,nextRow-stride)
        local columns=paired and 4 or compact and 4 or 3
        local n=0
        for _,id in keys do
            if id=="Emotes" and mask then continue end
            if not place(id,side,side,x+(n%columns)*stride,nextRow+math.floor(n/columns)*stride) then return end
            n+=1
        end
        return areas
    end
    local band=math.min(w,2*pad+5*(preferred+gap))
    local normal=pack(preferred,band,false,false,true) or pack(preferred,band,false)
    if normal then return normal,false end
    -- A short landscape screen needs a tighter grid above the thumbstick.
    if compact then
        local limit=math.min(w,math.max(band,math.floor(w*.51)))
        for _,side in {preferred,36,32} do
            local left=pack(side,limit,false)
            if left then return left,false end
        end
    end
    -- Chat can fill the entire left column. Widen the band before reducing
    -- hit targets. Borrow passive history only if even compact slots fail.
    for _,inputOnly in {false,true} do
        if inputOnly and (right<=0 or bottom<=top) then break end
        for _,side in {preferred,40,36,32,28,24} do
            local result=pack(side,w,inputOnly)
            if result then return result,false end
        end
    end
    -- Preserve the handle in unusually short split-screen windows. Only
    -- the two persistent controls survive until the viewport opens up.
    for _,side in {32,24,18} do
        local minimal=pack(side,w,true,true)
        if minimal then return minimal,false end
    end
    local tiny=math.max(1,math.min(24,math.floor((w-2*pad-gap)/5),h-top-pad))
    return {
        Vitals={x=pad,y=top,w=4*tiny,h=tiny},
        FoldShortcuts={x=pad+4*tiny+gap,y=top,w=tiny,h=tiny},
    },false
end

-- Keep related shortcuts together. With an open chat on a short screen the
-- noninteractive location title can lend its slot to the controls temporarily.
function L.left(plan,right,bottom,barTop)
    barTop=barTop or bottom-36
    local gap=plan.gap
    local order={"Vitals","TrackedQuests","Sprint","Menu","Emotes"}
    local fixed={}
    for _,key in order do fixed[key]=plan[key] end
    if right<=plan.pad or bottom<=plan.Vitals.y then return fixed end
    local w,h=plan.w,plan.h
    local lead=math.ceil(right+gap)
    local after=math.ceil(bottom+gap)
    local space=plan.ArmourVisibility.x-gap
    if plan.rows==3 and lead+plan.Vitals.w<=space and after+plan.side<=h-113 then
        local aligned={}
        for _,id in order do
            local r=table.clone(plan[id])
            if r.y==plan.Menu.y then
                r.y=math.max(after,r.y)
            elseif r.y<after then r.x+=lead-plan.pad end
            aligned[id]=r
        end
        return aligned
    end
    local function pack(withTitle,shrink,inputOnly)
        local blocks={}
        local function reserve(x,y,r,b,space)
            table.insert(blocks,{x=x-space,y=y-space,right=r+space,bottom=b+space})
        end
        local result={}
        local header=plan.Location
        if not withTitle then
            reserve(0,0,header.x,plan.top,0)
            reserve(header.x+header.w,0,w,plan.top,0)
        end
        local visor=plan.ArmourVisibility
        reserve(visor.x,visor.y,w,visor.y+visor.h,gap)
        reserve(0,inputOnly and barTop or plan.top,right,bottom,gap)
        reserve(0,h-111,110,h,3)
        reserve(plan.combat.x,plan.combat.y,w,h,4)
        reserve((w-plan.roll)*.5,h-plan.hands-plan.rollHeight-17,(w+plan.roll)*.5,h,4)
        local top=withTitle and plan.top+gap or 4
        for _,group in {{"Vitals"},{"TrackedQuests"},{"Sprint","Menu","Emotes"}} do
            local first=plan[group[1]]
            local scaled=math.round(first.h*shrink)
            local bw=math.floor(first.w*scaled/first.h)
            local span=(bw+gap)*#group-gap
            local area=L.fit(w,h,top,blocks,span,scaled,first.x,first.y,4)
            if not area then return end
            reserve(area.x,area.y,area.x+span,area.y+scaled,gap)
            for i,key in group do
                result[key]={x=area.x+(i-1)*(bw+gap),y=area.y,w=bw,h=scaled}
            end
        end
        return result
    end
    local normal=pack(true,1,false)
    if normal then return normal end
    for _,ratio in {1,.93,.84,.76} do
        local small=pack(false,ratio,false)
        if small then return small,true end
    end
    return pack(false,.8,true) or fixed,true
end

function L.place(b,r,scale)
    if not b then return end
    local fit=b:FindFirstChild("PhoneFit")
    if not fit then
        fit=Instance.new("UIScale")
        fit.Name="PhoneFit"
        fit.Parent=b
    end
    fit.Scale=r.w/(math.max(1,b.Size.X.Offset)*scale)
    b.Position=UDim2.fromOffset(math.round(r.x/scale),math.round(r.y/scale))
end

-- Transient windows use the actual screen rectangles, even if they belong
-- to a ScreenGui with a different inset or a nested UIScale.
function L.obstacles(screen,ui,skip)
    local blocks={}
    local origin=screen.AbsolutePosition
    local size=screen.AbsoluteSize
    local hud=ui:FindFirstChild("RPHud")
    local root=hud and hud:FindFirstChild("UIRoot")
    local group=root and root:FindFirstChild("HUDControls")
    local function add(o)
        if not o or (skip and skip[o.Name]) then return end
        local p=o
        while p and p~=ui do
            if (p:IsA("GuiObject") and not p.Visible) or (p:IsA("ScreenGui") and not p.Enabled) then return end
            p=p.Parent
        end
        local pos=o.AbsolutePosition-origin
        local box=o.AbsoluteSize
        if box.X<1 or box.Y<1 then return end
        table.insert(blocks,{x=math.floor(pos.X)-4,y=math.floor(pos.Y)-4,
            right=math.ceil(pos.X+box.X)+4,bottom=math.ceil(pos.Y+box.Y)+4})
    end
    if root then add(root:FindFirstChild("HudRestore")) end
    if group and group.Visible then
        for _,id in {"Vitals","TrackedQuests","Menu","Sprint","ArmourVisibility",
                "HelmetToggle","QuickHands","RollActions","Location","CrownClock","PlayerList","FoldShortcuts"} do add(group:FindFirstChild(id)) end
        local clock=group:FindFirstChild("CrownClock")
        if clock then add(clock:FindFirstChild("SkyCompass")) end
        local actions=group:FindFirstChild("RollActions")
        if actions then add(actions:FindFirstChild("RollResult")) end
        local dock=group:FindFirstChild("Gestures")
        if dock then add(dock:FindFirstChild("Emotes")) end
        local bottom=group:GetAttribute("ChatBottom") or 0
        if bottom>0 then
            local at=group.AbsolutePosition-origin
            local y=skip and skip.ChatMessages and at.Y+(group:GetAttribute("ChatLine") or 0)-3 or 0
            table.insert(blocks,{x=0,y=y,right=at.X+(group:GetAttribute("ChatRight") or 0)+4,bottom=at.Y+bottom+4})
        end
    end
    for _,pair in {{"RPRollEffects",{"RollEffects","BonusTooltip"}},{"RPFight",{"FightActions","ThroneStatus","FreePvP","CombatTimer","GiveUp","CrownRespawn"}},
            {"RoyalGuide",{"ThroneHint","Unfold"}},{"TradeInvitation",{"TradePrompt"}},{"RelicAnnouncements",{"DropSlot"}}} do
        local owner=ui:FindFirstChild(pair[1])
        if owner and (owner~=screen or owner.Name=="RPFight" or (skip and skip.IncludeGuide)) then
            for _,key in pair[2] do
                if owner~=screen or key=="FightActions" or key=="GiveUp" or (skip and skip.IncludeGuide) then add(owner:FindFirstChild(key,true)) end
            end
        end
    end
    local touch=ui:FindFirstChild("TouchGui")
    local jump=touch and touch:FindFirstChild("JumpButton",true)
    if jump then add(jump) else table.insert(blocks,{x=size.X-108,y=size.Y-108,right=size.X,bottom=size.Y}) end
    table.insert(blocks,{x=0,y=size.Y-113,right=112,bottom=size.Y})
    return blocks
end

-- Use the passive room label as a last resort on exceptionally short phones.
-- A title slot will not be borrowed twice when chat has taken the space.
local titles=setmetatable({},{__mode="k"})
function L.headerSlot(screen,ui,owner)
    local hud=ui:FindFirstChild("RPHud")
    local room=hud and hud:FindFirstChild("Location",true)
    if room and room.Visible and room.AbsoluteSize.X>=140 then
        for control,value in titles do
            if value==room and control~=owner and control.Parent then return end
        end
        local pos=room.AbsolutePosition-screen.AbsolutePosition
        local size=room.AbsoluteSize
        local height=math.min(42,math.floor(size.Y))
        local width=math.min(math.floor(size.X),math.floor(height*5.8))
        return {x=math.ceil(pos.X+(size.X-width)*.5),y=math.floor(pos.Y),w=width,h=height,room=room}
    end
end

function L.borrowTitle(owner,slot)
    local room=slot and slot.room or nil
    local previous=titles[owner]
    if previous==room then return end
    titles[owner]=room
    if previous and previous.Parent then
        local busy=false
        for _,value in titles do if value==previous then busy=true break end end
        previous.RoomName.Visible=not busy
    end
    if room then room.RoomName.Visible=false end
end

function L.panel(screen,ui,sizes,top,at,skip)
    local s=screen.AbsoluteSize
    local blocks=L.obstacles(screen,ui,skip)
    for _,size in sizes do
        local w,h=size[1],size[2]
        local slot=L.fit(s.X,s.Y,top,blocks,w,h,math.floor((s.X-w)*.5),at,5)
        if slot then return slot end
    end
end

-- The centre stack follows the actual guide, not its assumed height.
-- Rows can share a horizontal band with the guide on very short phones.
function L.status(screen,player,unit,rows)
    local size=screen.AbsoluteSize
    local obstacles=L.obstacles(screen,player.PlayerGui,{DropSlot=true,TradePrompt=true,BonusTooltip=true})
    local inset=math.max(player:GetAttribute("HandsInset") or 0,player:GetAttribute("RoyalInset") or 0)
    local top=nil
    local focus=player:GetAttribute("RoyalFocus") and size.X>=515
    for _,frame in rows do
        if not frame then continue end
        if not frame.Visible then L.borrowTitle(frame,nil) continue end
        local fit=frame:FindFirstChild("StatusFit")
        local baseline=size.Y-inset-6
        local rect,ratio
        for _,k in {1,.91,.8,.69} do
            local w=math.ceil(frame.Size.X.Offset*unit*k)
            local h=math.ceil(frame.Size.Y.Offset*unit*k)
            local side=frame.Name=="ThroneStatus" and focus
            rect=L.fit(size.X,size.Y,4,obstacles,w,h,side and 9 or (size.X-w)*.5,side and 54 or baseline-h,4)
            if rect then ratio=k break end
        end
        local title
        if not rect then
            title=L.headerSlot(screen,player.PlayerGui,frame)
            if title then
                ratio=math.min(1,title.w/(frame.Size.X.Offset*unit),title.h/(frame.Size.Y.Offset*unit))
                local w=math.floor(frame.Size.X.Offset*unit*ratio)
                local h=math.floor(frame.Size.Y.Offset*unit*ratio)
                rect={x=title.x+(title.w-w)*.5,y=title.y+(title.h-h)*.5,w=w,h=h}
            end
        end
        L.borrowTitle(frame,title)
        if not rect then
            local w=math.ceil(frame.Size.X.Offset*unit*.69)
            local h=math.ceil(frame.Size.Y.Offset*unit*.69)
            rect={x=(size.X-w)*.5,y=math.max(4,baseline-h),w=w,h=h} ratio=.69
        end
        if not fit then fit=Instance.new("UIScale") fit.Name="StatusFit" fit.Parent=frame end
        fit.Scale=ratio
        frame.AnchorPoint=Vector2.new(.5,1)
        frame.Position=UDim2.fromOffset((rect.x+rect.w*.5)/unit,(rect.y+rect.h)/unit)
        if not title then
            inset=math.max(inset,size.Y-rect.y)
            top=math.ceil(inset)
        end
        table.insert(obstacles,{x=rect.x-4,y=rect.y-4,right=rect.x+rect.w+4,bottom=rect.y+rect.h+4})
    end
    return top
end

-- Keep the direction arrow inside the same rectangle as the marker.
function L.marker(screen,x,y,top)
    local size=screen.AbsoluteSize
    local obstacles=L.obstacles(screen,screen.Parent,{IncludeGuide=true})
    for _,width in {138,38} do
        local w,h=width+38,54
        local slot=L.fit(size.X,size.Y,top,obstacles,w,h,x-w*.5,y-18,3)
        if slot then return Vector2.new(math.round(slot.x+w*.5),math.round(slot.y+18)),width end
    end
end

-- Short-lived overlays follow the safe area and the current HUD generation.
-- A rebuild can fire several size and inset changes in the same frame.
function L.follow(screen,owner,player,render)
    local pending=false
    local function queue()
        if pending then return end
        pending=true
        task.defer(function()
            pending=false
            if owner.Parent and screen.Parent then render() end
        end)
    end
    local signals={}
    local function watch(signal)
        table.insert(signals,signal:Connect(queue))
    end
    watch(screen:GetPropertyChangedSignal("AbsoluteSize"))
    watch(game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"))
    for _,key in {"HandsInset","RoyalInset","CombatInset","HudRevision"} do
        watch(player:GetAttributeChangedSignal(key))
    end
    owner.Destroying:Once(function()
        L.borrowTitle(owner,nil)
        for _,link in signals do link:Disconnect() end
        table.clear(signals)
    end)
    render()
end

return table.freeze(L)
