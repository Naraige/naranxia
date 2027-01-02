local Http=game:GetService("HttpService")
local Daily=require(script.Parent:WaitForChild("RPDailyQuests"))
local Q={}
local DAY=86400
local function untilMidnight(now)
 return DAY-now%DAY
end
local keys=Daily.keys
local questCount=#keys
Q.rows=Daily.rows

local function rect(parent,x,y,w,h,hex,r)
 local b=Instance.new("Frame")
 b.Position=UDim2.fromOffset(x,y) b.Size=UDim2.fromOffset(w,h)
 b.BackgroundColor3=Color3.fromHex(hex) b.BorderSizePixel=0
 if r then Instance.new("UICorner",b).CornerRadius=UDim.new(0,r) end
 b.Parent=parent return b
end
local function fraction(row)
 return math.clamp(row.count/row.goal,0,1)
end
local Blocks=require(script.Parent.RPBlockUI)
local UI=require(script.Parent.RPRobloxUI)
local C=UI.color
local signs={weekly="award",daily="hudDie",weapons="hudSword",armour="hudPlate"}
local function makeRow(parent,id,open)
 local b=Instance.new("TextButton")
 b.Name=id b.Text="" b.AutoButtonColor=false
 b.BorderSizePixel=0
 Blocks.hud(b,nil,5)
 local icon=UI.icon(b,signs[id] or "hudDie",0,0,17)
 icon.AnchorPoint=Vector2.new(0,.5)
 icon.Position=UDim2.new(0,11,.5,-1)
 UI.hover(b,function(on) b.BackgroundColor3=on and C.raised or C.page end)
 b.Parent=parent
 local function label(name,x,w,col,right)
  local t=Instance.new("TextLabel")
  t.Name=name t.BackgroundTransparency=1 t.Position=UDim2.fromOffset(x,0) t.Size=UDim2.new(0,w,1,-4)
  t.TextColor3=col t.FontFace=right and UI.bold or UI.medium t.TextScaled=true
  t.TextXAlignment=right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
  t.Parent=b
  return t,Instance.new("UITextSizeConstraint",t)
 end
 local name,nameSize=label("Title",37,110,C.text,false)
 local progress,progressSize=label("Progress",149,64,C.soft,true)
 local trail=rect(b,11,0,202,2,"D0D9FB",1)
 trail.BackgroundTransparency=.8
 trail.Name="Track" trail.Position=UDim2.new(0,11,1,-5)
 local fill=rect(trail,0,0,0,2,"F7F7F8",1)
 fill.Name="Fill"
 if open then b.Activated:Connect(open) end
 return {button=b,title=name,titleSize=nameSize,progress=progress,progressSize=progressSize,fill=fill}
end

-- Keep the pressed button and gamepad selection across ordinary roll updates.
-- A standalone preview can still call render once without supplying a cache.
function Q.render(parent,rows,pitch,open,previous)
 if not previous then parent:ClearAllChildren() end
 parent.Visible=#rows>0
 parent.Size=UDim2.fromOffset(224,#rows*pitch)
 local current={}
 for i,row in rows do
  local cell=previous and previous[row.id] or makeRow(parent,row.id,open)
  current[row.id]=cell
  cell.button.Position=UDim2.fromOffset(0,(i-1)*pitch)
  cell.button.Size=UDim2.fromOffset(224,pitch-3)
  cell.titleSize.MaxTextSize=pitch>=36 and 18 or 15
  cell.progressSize.MaxTextSize=pitch>=36 and 17 or 15
  cell.title.Text=row.name
  cell.progress.Text=row.count.." / "..row.goal
  cell.progress.TextColor3=row.done and C.good or C.soft
  cell.fill.BackgroundColor3=row.done and C.good or C.text
  cell.fill.Size=UDim2.fromScale(fraction(row),1)
 end
 if previous then
  for id,cell in previous do
   if not current[id] then cell.button:Destroy() end
  end
 end
 return current
end
local Landscape=require(script.Parent.RPLandscape)

-- The landscape shortcut has one proportional gauge per slot. Green is
-- reserved for finished tasks even when a short gauge rounds up to full.
local function phoneQuests(frame,phone,open)
 local w,h=phone.TrackedQuests.w,phone.side
 local caption=w>=126 and "Quests  " or ""
 frame.Size=UDim2.fromOffset(w,h)
 local b=Instance.new("TextButton")
 b.Name="DailyProgress" b.Text="" b.Size=UDim2.fromScale(1,1)
 b.BorderSizePixel=0 b.AutoButtonColor=false b.Parent=frame
 Blocks.hud(b,nil,6)
 b.Activated:Connect(open)
 local glyph=math.round(h*.5)
 UI.icon(b,"hudDie",8,math.round((h-glyph)*.5)-2,glyph)
 local text=Instance.new("TextLabel")
 text.BackgroundTransparency=1 text.TextScaled=true
 text.FontFace=UI.bold text.Position=UDim2.fromOffset(glyph+12,0)
 text.Size=UDim2.fromOffset(math.max(1,w-glyph-18),h-5)
 text.TextColor3=C.text text.Parent=b
 Instance.new("UITextSizeConstraint",text).MaxTextSize=16
 local gap=2
 local segment=math.max(1,math.floor((w-16-(questCount-1)*gap)/questCount))
 local offset=(w-questCount*segment-(questCount-1)*gap)*.5
 local fills={}
 for i,id in keys do
    local trail=rect(b,offset+(i-1)*(segment+gap),h-7,segment,2,"D0D9FB",1)
    trail.BackgroundTransparency=.8
    trail.Name=id
    fills[id]=rect(trail,0,0,0,2,"F7F7F8",1)
    fills[id].Name="Fill"
 end
 return function(rows,done)
    text.Text=caption..done.."/"..questCount
    text.TextColor3=done==questCount and C.good or C.text
    local known=done+#rows==questCount
    for _,fill in fills do
     fill.Size=UDim2.fromScale(known and 1 or 0,1)
     fill.BackgroundColor3=C.good
    end
    for _,row in rows do
     local fill=fills[row.id]
     local ratio=fraction(row)
     fill.BackgroundColor3=C.text
     fill.Size=UDim2.fromScale(ratio>0 and math.max(1/segment,ratio) or 0,1)
    end
 end
end

-- The die owns the upgrade shortcut. Leave the optional sixth argument for older callers.
function Q.mount(layer,player,touch,height,open,_openRolls,phone)
 local vitals=layer.Vitals
 local room=layer:FindFirstChild("Location")
 local frame=Instance.new("Frame")
 frame.BackgroundTransparency=1 frame.Name="TrackedQuests" frame.Parent=layer
 local compact=phone and phoneQuests(frame,phone,open)
 local buttons={layer.Menu,layer.Gestures.Emotes}
 if touch and layer:FindFirstChild("Sprint") then table.insert(buttons,layer.Sprint) end
 local origin={}
 for _,b in buttons do origin[b]=b.Position end
 local timer,cells
 local function update()
  if timer then task.cancel(timer) timer=nil end
  local now=workspace:GetServerTimeNow()
  local data=Http:JSONDecode(player:GetAttribute("QuestProgress") or "{}")
  local ready=not player:GetAttribute("RoyalFocus") and type(data.day)=="number" and data.day<=math.floor(now/DAY)
  local rows=ready and Q.rows(data,now) or {}
  local done=ready and Daily.completed(data,now) or 0
  if compact then
   for i=#rows,1,-1 do if rows[i].id=="weekly" then table.remove(rows,i) end end
   frame:SetAttribute("HasQuests",ready and #rows>0 or false)
   frame.Visible=ready and #rows>0 and not player:GetAttribute("EmotesOpen") and not layer:GetAttribute("ShortcutsHidden")
   compact(rows,done)
   if type(data.day)=="number" then
    timer=task.delay(untilMidnight(now),function() timer=nil if layer.Parent then update() end end)
   end
   return
  end
  local top=vitals.Position.Y.Offset+62
  local pitch=touch and 38 or 30
  -- A narrow portrait screen can place Location between Vitals and the
  -- shortcuts. Clear the complete stack of visible quests in HUD units.
  if touch and #rows>0 and room and room.Visible then
   local x,y=room.Position.X.Offset,room.Position.Y.Offset
   local left=vitals.Position.X.Offset
   local bottom=y+room.Size.Y.Offset
   if x<left+224 and x+room.Size.X.Offset>left and y<top+pitch*#rows and bottom>top then
    top=bottom+6
   end
  end
  if top+pitch*#rows>height-76 then pitch=28 end
  frame.Position=UDim2.fromOffset(vitals.Position.X.Offset,top)
  cells=Q.render(frame,rows,pitch,open,cells)
  local bottom=top+#rows*pitch+4
  local shift=#rows>0 and math.max(0,bottom-origin[layer.Menu].Y.Offset) or 0
  local camera=touch and workspace.CurrentCamera
  local beside=camera and camera.ViewportSize.X>=camera.ViewportSize.Y*1.35 and origin[layer.Menu].Y.Offset+shift+62>height-160
  for _,b in buttons do
   local p=origin[b]
   if shift>0 and (beside or not touch and origin[buttons[2]].Y.Offset+shift+60>height-32) then
    b.Position=p+UDim2.fromOffset(236,0)
   else b.Position=p+UDim2.fromOffset(0,shift) end
  end
  if type(data.day)=="number" then
   timer=task.delay(untilMidnight(now),function() timer=nil if layer.Parent then update() end end)
  end
 end
 local changed=player:GetAttributeChangedSignal("QuestProgress"):Connect(update)
 local focus=player:GetAttributeChangedSignal("RoyalFocus"):Connect(update)
 local moved=vitals:GetPropertyChangedSignal("Position"):Connect(update)
 local emotes=compact and player:GetAttributeChangedSignal("EmotesOpen"):Connect(update)
 local folding=compact and layer:GetAttributeChangedSignal("ShortcutsHidden"):Connect(update)
 layer.Destroying:Once(function()
  changed:Disconnect() moved:Disconnect() focus:Disconnect()
  if emotes then emotes:Disconnect() end
  if folding then folding:Disconnect() end
  if timer then task.cancel(timer) timer=nil end
 end)
 update()
end
local Items=require(script.Parent.RPItems)
local Tree=require(script.Parent.RPRollTree)
local function countdown(n)
    n=math.ceil(n)
    return string.format("%d:%02d",math.floor(n/60),n%60)
end
local events={
    luck={"Lucky Stars","×2 Luck","clover"},gold={"Golden Hour","×2 crowns","coin"},speed={"Swift Winds","Rolls 30% faster","speed"},
    divine={"Divine Light","×2 Divine odds","sunburst"},rain={"Potion Rain","Bottles in the castle","alchemy"},
}
Q.events=events
local function named(id) return id:sub(1,1):upper()..id:sub(2) end
function Q.effects(player,data,now,likesUntil,state)
    local mult,n=Items.rollLuck(data,now,likesUntil)
    local daily=n==questCount
    local effects={}
    -- left is the time that stays, written under the icon.
    local function add(name,title,detail,colour,left)
        table.insert(effects,{name,title,detail,colour,left=left})
    end
    if mult>1 then
        local source=daily and "Daily" or ""
        if (likesUntil or 0)>now then source=daily and "Likes + Daily" or "Likes" end
        add("Luck","×"..mult.." Luck",source,"FFCF75")
        if (likesUntil or 0)>now then add("Likes","Likes",countdown(likesUntil-now),"F9B8CB",likesUntil-now) end
    end
    local crowned=player:GetAttribute("CrownLuck")==true
    if crowned then add("CrownLuck","×2 Luck","Crowned faction","FFDA83") end
    local key,ends=Tree.event(now)
    if key then add("Event",events[key][1].."  ·  "..events[key][2],"Event  ·  "..countdown(ends-now),"FFD54A",ends-now) end
    for _,drink in require(script.Parent.RPPotions).list do
        local left=(player:GetAttribute(drink.untilKey) or 0)-now
        if left>0 then
            add(named(drink.id),drink.name,string.format(drink.effect,Tree.strength(state and state.rolls,drink.id)).."  ·  "..countdown(left),
                Color3.fromHex(drink.colour):Lerp(Color3.new(1,1,1),.35):ToHex(),left)
        end
    end
    return effects,daily,crowned
end

-- Each source has one icon. Text is displayed only while inspecting it.
local icons=table.freeze({TotalLuck="hudLeaf",CrownLuck="hudCrown",DailyLuck="daily",Likes="hudLikes",Event="star",Tonic="spicedTea",Cider="appleCider",
    Haste="rapid",Twin="replay",Sage="season",Starlight="star",Potions="alchemy"})
local function short(left)
    left=math.ceil(left)
    return left>=3600 and math.floor(left/3600).."h" or left>=60 and math.floor(left/60).."m" or left.."s"
end
-- Bottles the player still has to drink.
local function bottles(player)
    local ok,shelf=pcall(Http.JSONDecode,Http,player:GetAttribute("PotionShelf") or "{}")
    local n=0
    if ok and type(shelf)=="table" then for _,v in shelf do if type(v)=="number" then n+=v end end end
    return n
end
Q.icons=icons
local function num(value,places)
    return string.format("%."..places.."f",value):gsub("0+$",""):gsub("%.$","")
end
function Q.badges(player,data,now,likesUntil,state)
    local list,daily=Q.effects(player,data,now,likesUntil,state)
    local timed=false
    if list[1] and list[1][1]=="Luck" then table.remove(list,1) end
    for _,v in list do
        if v[1]=="Likes" then v[2]="Likes  ·  ×2 Luck"
        elseif v[1]=="CrownLuck" then v[2]="Crown  ·  ×2 Luck" end
        if v[1]~="CrownLuck" then timed=true end
    end
    if daily then
        local left=math.ceil(untilMidnight(now))
        local remaining=left>=3600 and string.format("%dh %02dm",math.floor(left/3600),math.floor(left/60)%60) or countdown(left)
        local badge={"DailyLuck","Daily  ·  ×2 Luck",questCount.."/"..questCount.." quests  ·  "..remaining,"9AF6B5"}
        badge.narrow={[2]="Daily ×2 Luck",[3]=questCount.."/"..questCount.." · "..remaining}
        table.insert(list,badge)
        timed=true
    end
    local luck=Tree.luckInfo(state)
    local total={"TotalLuck","Total Luck","Loading rolls…","98F6A7"}
    if luck then
        local value="×"..num(luck.total,3)
        -- The HUD says one thing: the total. Its page has all the details.
        total.brief={"Total Luck",value}
        local epic,relic=num(luck.epic*100,3).."%",num(luck.relic*100,5).."%"
        local gear,boost="Gear +"..(state.gearLuck or 0).."%","×"..num(luck.boost,3)
        total[2]="Total Luck  ·  "..value
        total[3]="Epic+  "..epic.."    ·    Relic  "..relic
        total[5]=gear.." · "..boost.." before upgrades"
        total[6]="Epic+ vs base  ·  Upgrades included"
        -- The server has already included collection luck in state.luck.
        -- Even the single-line phone layout keeps the bonus next to the total.
        if type(state.collectionLuck)=="number" then
            local sets="Sets +"..num(state.collectionLuck,1).."%"
            local n=state.completedCollections
            local count=n and (n..(n==1 and " set" or " sets").." · ") or ""
            total[2]="Total Luck "..value.." · "..sets
            total[6]=count.."Epic+ vs base incl. upgrades"
            total.narrow={
                [2]="Epic+ "..value.." · "..sets,
                [3]="Epic+ "..epic.." · Relic "..relic,
                [5]=gear.." · Base "..boost,
                [6]=count.."Upgrades incl.",
            }
        end
    end
    table.insert(list,1,total)
    local waiting=bottles(player)
    if waiting>0 then
        table.insert(list,2,{"Potions","Potions  ·  "..waiting.." to drink","Click to open your potions","F7F7F8",badge="×"..waiting})
    end
    return list,timed
end

-- Bounds are expressed in the unscaled coordinates of the Effects layer.
-- The touch tray follows the left shortcuts. Desktop keeps the lower right.
local function arrange(width,height,scale,touch,count,occupied,top)
    local function px(n) return math.ceil(n/scale) end
    local gap=px(4)
    local pad=px(touch and 8 or 14)
    local phone=Landscape.active(width*scale,height*scale,touch)
    local edge,base=width-pad,height-pad
    table.sort(occupied,function(a,b) return a.y>b.y end)
    if touch then
        -- Try the closest space next to the left-hand shortcuts, keeping
        -- chat, weapons and movement clear even during temporary buffs.
        local best,cost
        for _,n in {42,38,34,30,26,22} do
            local side=px(n)
            local pitch=side+gap
            for cols=1,math.min(4,count) do
                local span=cols*pitch-gap
                local h=math.ceil(count/cols)*pitch-gap
                local r=Landscape.fit(width,height,top,occupied,span,h,pad,top+px(168),pad)
                if not r then continue end
                local value=((r.x-pad)*1.8+math.abs(r.y-top-px(168)))*scale+(42-n)*8+6*math.abs(cols-math.min(3,count))
                if not cost or value<cost then
                    cost=value
                    best={cols=cols,w=side,pitch=pitch,gap=gap,span=span,h=h,right=r.x+span,bottom=r.y+h}
                end
            end
        end
        if best then return best end
    end
    local best,chosen=-math.huge
    local function try(cols,side,shift)
        local pitch=side+gap
        local span=pitch*cols-gap
        local h=pitch*math.ceil(count/cols)-gap
        local right=edge-shift
        local x=right-span
        if x<width*(phone and .55 or .48) then return end
        local bottom=base
        for _,o in occupied do
            if o.right>x and o.x<right and o.y<bottom and o.bottom>bottom-h then bottom=o.y end
        end
        if bottom-h<top then return end
        local score=(bottom-base)*scale-shift*scale*.9+side*scale*3
        if touch then
            score-=math.abs(cols-math.min(3,count))*5
            if height*scale<495 and x*scale<width*scale*.67 then score-=200 end
        else
            score-=math.abs(cols-count)*10
        end
        if score<=best then return end
        best=score
        chosen={cols=cols,w=side,pitch=pitch,gap=gap,span=span,h=h,right=right,bottom=bottom}
    end
    for _,desired in (phone and {42,39,36,33,30,27} or touch and {42,36,31} or {37,33,28}) do
        for cols=1,count do try(cols,px(desired),0) end
    end
    if not chosen then
        for _,o in occupied do
            local shift=edge-o.x
            if shift>0 and shift<width*.3 then
                for cols=1,count do try(cols,px(30),shift) end
            end
        end
    end
    if chosen then return chosen end
    if phone then
        for _,pixels in {36,32,28,25,22,20,18,16} do
            local gap=pixels<=18 and px(2) or gap
            local side=px(pixels)
            local pitch=side+gap
            for cols=1,count do
                local span=cols*pitch-gap
                local h=math.ceil(count/cols)*pitch-gap
                local r=Landscape.fit(width,height,top,occupied,span,h,edge-span,base-h,pad)
                if r then
                    return {cols=cols,w=side,pitch=pitch,gap=gap,span=span,h=h,right=r.x+span,bottom=r.y+h}
                end
            end
        end
    end
    local cols=math.min(3,count)
    local rows=math.ceil(count/cols)
    local side=math.max(6,math.min(px(28),math.floor((edge-4)/cols)-gap,math.floor((base-top)/rows)-gap))
    local pitch=side+gap
    return {cols=cols,w=side,pitch=pitch,gap=gap,span=cols*pitch-gap,h=rows*pitch-gap,right=edge,bottom=base}
end

function Q.mountEffects(layer,player,width,height,touch,scale,phone,openBoosts,restoreLuck)
    local root=Instance.new("Frame")
    root.Name="RollEffects"
    root.BackgroundTransparency=1
    root.AnchorPoint=Vector2.one
    root.Parent=layer
    -- One plate for all of them, like the other groups of buttons.
    local plate=UI.panel(root,"Plate",-4,-4,0,0,12)
    plate.Size=UDim2.new(1,8,1,8)
    plate.ZIndex=0
    local cells,links,observed={},{},{}
    local ui=player:FindFirstChildOfClass("PlayerGui")
    local gs=game:GetService("GuiService")
    local timer,queued
    local UIS=game:GetService("UserInputService")
    local state,activeId,layoutNow
    local controls={}
    local function px(n) return math.ceil(n/scale) end
    local tip=rect(layer,0,0,1,1,"121215",px(10))
    tip.Name="BonusTooltip"
    tip.BackgroundTransparency=.04
    tip:SetAttribute("Illuminated",true)
    tip.Visible=false tip.ZIndex=30 tip.Active=false
    UI.line(tip)
    -- The badge under the mouse lights up. The gamepad also gets a white line.
    local function mark(cell,on)
        cell.button.BackgroundTransparency=on and .88 or 1
        cell.edge.Transparency=on and UIS.PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
    end
    local labels={}
    for i=1,4 do
        local t=Instance.new("TextLabel")
        t.Name=({"Value","Details","Buffs","Reference"})[i]
        t.BackgroundTransparency=1
        t.TextXAlignment=Enum.TextXAlignment.Left
        t.TextColor3=(i==1 or i==2) and C.text or C.soft
        t.FontFace=i==1 and UI.bold or UI.medium
        t.TextScaled=true
        t.ZIndex=31
        local cap=Instance.new("UITextSizeConstraint")
        cap.MaxTextSize=px(i==1 and 16 or i==4 and 12 or 14)
        cap.Parent=t
        t.Parent=tip
        labels[i]=t
    end
    local function hide(id)
        if id and id~=activeId then return end
        local cell=activeId and cells[activeId]
        if cell then mark(cell,false) end
        activeId=nil
        Landscape.borrowTitle(tip,nil)
        tip.Visible=false
    end
    local function inspect(id)
        local cell,layout=cells[id],layoutNow
        if not cell or not cell.button.Visible or not layout then hide() return end
        if activeId~=id then hide() end
        activeId=id
        mark(cell,true)
        local info=cell.info
        local brief=info.brief
        local count=brief and 1 or info[6] and 4 or 2
        local most=brief and 196 or 210
        local row=brief and 24 or 20
        local w=math.min(width-px(16),px(count==4 and 264 or most))
        local h=px(18)+count*px(row)
        local right=layout.right
        local y=layout.bottom-layout.h-h-px(7)
        local top=math.ceil((math.max(gs.TopbarInset.Max.Y,gs:GetGuiInset().Y)+4)/scale)
        -- Fit the temporary tooltip around controls without changing the
        -- permanent layout or feeding its position back into Roll.
        local avoid=table.clone(layout.obstacles)
        local bar=ui and ui:FindFirstChild("RPHud")
        bar=bar and bar:FindFirstChild("RollActions",true)
        if bar and bar.Visible then
            local pos=(bar.AbsolutePosition-layer.AbsolutePosition)/scale
            local size=bar.AbsoluteSize/scale
            table.insert(avoid,{x=pos.X-px(4),y=pos.Y-px(4),right=pos.X+size.X+px(4),bottom=pos.Y+size.Y+px(4)})
        end
        table.insert(avoid,{x=layout.right-layout.span-px(5),right=layout.right,
            y=layout.bottom-layout.h-px(6),bottom=layout.bottom+px(5)})
        local line,inner,columns=px(row),px(9),1
        labels[1].UITextSizeConstraint.MaxTextSize=px(brief and 18 or 16)
        local useTitle=false
        if phone then
            top=math.max(top,px(phone.top+4))
            local slot
            -- Shift away from the active icon first. Reduce spacing, then
            -- flow the same four details into two columns on short phones.
            for _,style in {{264,20,9,1},{225,18,6,1},{201,16,5,1},{306,17,5,2},{244,16,4,2},{206,15,3,2},{176,15,3,2},{150,14,2,2}} do
                columns=count==4 and style[4] or 1
                w=px(count==4 and style[1] or math.min(most,style[1]))
                line,inner=px(style[2]),px(style[3])
                h=inner*2+line*math.ceil(count/columns)
                slot=Landscape.fit(width,height,top,avoid,w,h,layout.right-w,layout.bottom-layout.h-h-px(7),px(5))
                if slot then break end
            end
            if slot then
                right,y=slot.x+w,slot.y
            else
                local room=phone.Location
                if controls.Location and controls.Location.Visible and room.w>=54 and (controls.Location.RoomName.Visible or tip.Visible) then
                    useTitle=true
                    if room.w<154 then
                        columns,count=1,math.min(count,2)
                        h=px(34)
                        line=math.floor((h-2*inner)/2)
                    end
                    w=math.floor(math.min(305,room.w)/scale)
                    right=math.floor((room.x+room.w*.5)/scale+w*.5)
                    y=math.max(0,math.floor((phone.top/scale-h)*.5))
                else
                    -- The header may itself hold relocated controls.
                    local near=table.clone(avoid)
                    table.insert(near,{x=0,right=px(room.x),y=0,bottom=top})
                    for _,style in {{166,30,2},{200,23,1},{156,21,1},{112,20,1},{104,16,1},{82,15,1}} do
                        w,h=px(style[1]),math.floor(style[2]/scale)
                        slot=Landscape.fit(width,height,px(2),near,w,h,width*.5-w*.5,top,px(2))
                        if slot then
                            right,y=slot.x+w,slot.y
                            columns,count=1,math.min(count,style[3])
                            inner=px(1)
                            line=math.floor((h-2*inner)/count)
                            break
                        end
                    end
                    if not slot then hide() return end
                end
            end
        else
            table.sort(avoid,function(a,b) return a.y>b.y end)
            local best=-math.huge
            local function place(edge)
                if edge-w<px(6) then return end
                local bottom=layout.bottom
                for _,o in avoid do
                    if edge-w<o.right and edge>o.x and bottom>o.y and bottom-h<o.bottom then bottom=o.y end
                end
                local cost=bottom-(layout.right-edge)*.52
                if bottom-h>=top and cost>best then
                    best=cost right=edge y=bottom-h
                end
            end
            place(layout.right)
            for _,o in avoid do if o.x<layout.right then place(o.x) end end
            y=math.clamp(y,top,math.max(top,height-h-px(5)))
        end
        Landscape.borrowTitle(tip,useTitle and {room=controls.Location} or nil)
        tip.Position=UDim2.fromOffset(math.max(px(6),right-w),y)
        tip.Size=UDim2.fromOffset(w,h)
        for i,k in {2,3,5,6} do
            local t=labels[i]
            t.Visible=i<=count
            local cellW=math.floor(w/columns)
            local gutter=phone and math.min(inner+px(2),px(10)) or px(12)
            local usable=math.max(1,cellW-gutter*2)
            t.RichText=brief~=nil
            t.Text=brief and ('<font color="#BABBC1">%s</font>   %s'):format(brief[1],brief[2])
                or info.narrow and usable<px(205) and info.narrow[k] or info[k] or ""
            t.Position=UDim2.fromOffset(gutter+((i-1)%columns)*cellW,inner+math.floor((i-1)/columns)*line)
            t.Size=UDim2.fromOffset(usable,line)
        end
        tip.Visible=true
    end
    local function row(id)
        local b=Instance.new("TextButton")
        b.Name=id
        b.Text="" b.BorderSizePixel=0 b.Selectable=true
        b.AutoButtonColor=false
        b.BackgroundColor3=C.line
        b.BackgroundTransparency=1
        UI.round(b,10)
        local edge=UI.line(b,C.text,1,2)
        b.Parent=root
        b.MouseEnter:Connect(function() if not touch then inspect(id) end end)
        b.MouseLeave:Connect(function() if not touch then hide(id) end end)
        b.SelectionGained:Connect(function() inspect(id) end)
        b.SelectionLost:Connect(function() hide(id) end)
        b.Activated:Connect(function(input)
            if (id=="TotalLuck" or id=="Potions") and openBoosts then
                hide()
                openBoosts()
                return
            end
            if touch or (input and input.UserInputType==Enum.UserInputType.Touch) then
                if activeId==id then hide() else inspect(id) end
            else inspect(id) end
        end)
        if id=="TotalLuck" then
            local hud=ui and ui:FindFirstChild("RPHud")
            local actions=hud and hud:FindFirstChild("RollActions",true)
            local roll=actions and actions:FindFirstChild("Roll")
            if roll then
                roll.NextSelectionRight=b
                b.NextSelectionLeft=roll
            end
            if restoreLuck then task.defer(restoreLuck,b) end
        end
        local cell={button=b,edge=edge}
        cells[id]=cell
        return cell
    end
    table.insert(links,UIS.InputBegan:Connect(function(io)
        if not activeId then return end
        if io.KeyCode==Enum.KeyCode.ButtonB then hide() return end
        if io.UserInputType~=Enum.UserInputType.Touch and io.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        local offset=gs:GetGuiInset()
        local a=root.AbsolutePosition+offset
        local b=a+root.AbsoluteSize
        local tap=io.Position
        if tap.X<a.X or tap.X>b.X or tap.Y<a.Y or tap.Y>b.Y then hide() end
    end))
    local screen=layer:FindFirstAncestorWhichIsA("ScreenGui")
    if screen then table.insert(links,screen:GetPropertyChangedSignal("Enabled"):Connect(function() hide() end)) end
    local function render(list,layout)
        local moved=not layoutNow or layoutNow.right~=layout.right or layoutNow.bottom~=layout.bottom
            or layoutNow.h~=layout.h or layoutNow.span~=layout.span
        layoutNow=layout
        local w,pitch=layout.w,layout.pitch
        root.Position=UDim2.fromOffset(layout.right,layout.bottom)
        root.Size=UDim2.fromOffset(layout.span,layout.h)
        if phone and moved then player:SetAttribute("HudRevision",(player:GetAttribute("HudRevision") or 0)+1) end
        local showing={}
        for i,v in list do
            local id=v[1]
            local cell=cells[id] or row(id)
            local b=cell.button
            showing[id]=true
            cell.info=v
            local x=layout.span-w-((i-1)%layout.cols)*pitch
            local y=layout.h-w-math.floor((i-1)/layout.cols)*pitch
            b.Position=UDim2.fromOffset(x,y)
            b.Size=UDim2.fromOffset(w,w)
            b.Visible=true
            if cell.width~=w then
                if cell.icon then cell.icon:Destroy() end
                cell.width=w
                local noted=v.left or v.badge
                local d=math.round(w*(noted and .5 or .6))
                cell.icon=UI.icon(b,icons[id],math.round((w-d)*.5),noted and math.round(w*.06) or math.round((w-d)*.5),d,nil,true)
                cell.icon.ImageColor3=Color3.fromHex(v[4])
                if cell.note then cell.note:Destroy() cell.note=nil end
                if noted then
                    local t=Instance.new("TextLabel")
                    t.Name="Left"
                    t.BackgroundTransparency=1
                    t.Position=UDim2.fromScale(0,.6)
                    t.Size=UDim2.fromScale(1,.36)
                    t.FontFace=UI.bold
                    t.TextScaled=true
                    t.TextColor3=C.text
                    t.Active=false
                    t.Parent=b
                    cell.note=t
                end
            end
            if cell.note then cell.note.Text=v.badge or short(v.left) end
        end
        for id,cell in cells do if not showing[id] then cell.button.Visible=false end end
        if activeId then inspect(activeId) end
    end
    local function layout(count)
        local origin=layer.AbsolutePosition
        local blocks={}
        local pad=math.ceil((phone and phone.h<=270 and 3 or 4)/scale)
        local function block(x,y,w,h)
            table.insert(blocks,{x=math.floor(x)-pad,y=math.floor(y)-pad,
                right=math.ceil(x+w)+pad,bottom=math.ceil(y+h)+pad})
        end
        local hasJump,hasFight=false,false
        for key,o in controls do
            if not o.Parent or not o.Visible or o.AbsoluteSize.X<=0 or o.AbsoluteSize.Y<=0 then continue end
            if o.Parent:IsA("GuiObject") and not o.Parent.Visible then continue end
            local at=(o.AbsolutePosition-origin)/scale
            local size=o.AbsoluteSize/scale
            block(at.X,at.Y,size.X,size.Y)
            if key=="JumpButton" then hasJump=true elseif key=="Fight" then hasFight=true end
        end
        if touch then
            local camera=workspace.CurrentCamera
            local screen=camera and camera.ViewportSize or Vector2.new(width*scale,height*scale)
            if not hasJump then
                local space=math.min(screen.X,screen.Y)>500 and 222 or 104
                block(width-space/scale,height-space/scale,space/scale,space/scale)
            end
            if not phone then
                block(0,height-px(120),px(120),px(120))
                local vitals=controls.Vitals
                local group=vitals and vitals.Parent
                if group then
                    local right=group:GetAttribute("ChatRight") or 0
                    local bottom=group:GetAttribute("ChatBottom") or 0
                    if right>0 and bottom>0 then block(0,0,right/scale,bottom/scale) end
                end
            end
            -- Match RPFight while the actual control frame is still loading.
            if not hasFight and player.Character and player.Character:GetAttribute("Drawn") then
                local unit=math.min(math.max(.65,screen.Y/720),screen.X/374,screen.Y/424)
                local narrow=screen.X<520
                local right=narrow and 15 or math.clamp(screen.X*.18,124,186)
                local bottom=narrow and 174 or 54
                local w=math.clamp(screen.X*.115,74,112)
                local h=2*math.clamp(54*unit,46,74)+7
                if phone then
                    local box=phone.combat
                    w,h,right,bottom=box.w,box.h,box.right,box.bottom
                end
                block(width-(right+w)/scale,height-(bottom+h)/scale,w/scale,h/scale)
            end
        end
        local top=math.ceil((math.max(gs.TopbarInset.Max.Y,gs:GetGuiInset().Y)+4)/scale)
        if phone then
            top=math.max(top,px(phone.top+4))
            -- Reserve the centre for weapon slots and throne messages.
            -- It is reserved before RollActions observes this tray.
            if phone.chat then
                local c=phone.chat
                block(0,0,c.right/scale,c.bottom/scale)
            end
            block(0,height-px(113),px(112),px(113))
            local span=math.min(phone.roll,phone.w-220)+10
            local reserve=phone.hands+phone.rollHeight+phone.pad+math.ceil(scale*8)
            block((width-span/scale)*.5,height-px(reserve),span/scale,px(reserve))
        end
        local placement=arrange(width,height,scale,touch,count,blocks,top)
        placement.obstacles=blocks
        return placement
    end
    local function refresh()
        if timer then task.cancel(timer) timer=nil end
        if not root.Parent then return end
        local now=workspace:GetServerTimeNow()
        local data=Http:JSONDecode(player:GetAttribute("QuestProgress") or "{}")
        local effects,timed=Q.badges(player,data,now,script.Parent:GetAttribute("LikeLuckUntil"),state)
        local count=#effects
        root.Visible=count>0
        if count==0 then return end
        render(effects,layout(count))
        -- Align to server seconds so a timed buff cannot postpone the daily reset.
        local delay=timed and 1-now%1 or data.day and untilMidnight(now)
        if delay then timer=task.delay(delay,function() timer=nil refresh() end) end
    end
    local function queue()
        if queued then return end
        queued=true
        task.defer(function()
            queued=false
            if root.Parent then refresh() end
        end)
    end
    local function bind(signal,fn)
        table.insert(links,signal:Connect(fn))
    end
    local function observe(name,o)
        if not o or observed[o] then return end
        observed[o]=true
        controls[name]=o
        for _,property in {"AbsolutePosition","AbsoluteSize","Visible"} do
            bind(o:GetPropertyChangedSignal(property),queue)
        end
        bind(o.Destroying,queue)
        queue()
    end
    local function attach(screen)
        if not screen or observed[screen] then return end
        if screen.Name=="TouchGui" then
            observed[screen]=true
            observe("JumpButton",screen:FindFirstChild("JumpButton",true))
            bind(screen.DescendantAdded,function(o)
                if o.Name=="JumpButton" then observe("JumpButton",o) end
            end)
        elseif screen.Name=="RPFight" then
            observed[screen]=true
            local function buttonPanel(o)
                if o:IsA("Frame") and o.AnchorPoint==Vector2.one then observe("Fight",o) end
            end
            for _,o in screen:GetChildren() do buttonPanel(o) end
            bind(screen.ChildAdded,buttonPanel)
        end
    end
    -- RollActions already observes RollEffects. Keep this dependency in
    -- one direction so the two rows cannot repeatedly move each other.
    local hud=ui and ui:FindFirstChild("RPHud")
    local vitals=hud and hud:FindFirstChild("Vitals",true)
    local owner=vitals and vitals.Parent
    if owner then
        if touch then observe("RollActions",owner:FindFirstChild("RollActions")) end
        local crown=owner:FindFirstChild("CrownClock")
        if crown then observe("SkyCompass",crown:FindFirstChild("SkyCompass")) end
        for _,key in {"Location","CrownClock","HelmetToggle","ArmourVisibility","QuickHands","Menu","Sprint","TrackedQuests","Vitals","FoldShortcuts","PlayerList"} do
            observe(key,owner:FindFirstChild(key))
        end
        local dock=owner:FindFirstChild("Gestures")
        if dock then
            observe("Emotes",dock:FindFirstChild("Emotes"))
            bind(dock:GetPropertyChangedSignal("Visible"),queue)
        end
    end
    if touch and ui then
        attach(ui:FindFirstChild("TouchGui"))
        attach(ui:FindFirstChild("RPFight"))
        bind(ui.ChildAdded,attach)
    end
    for _,key in {"QuestProgress","PotionShelf","TonicUntil","CiderUntil","HasteUntil","TwinUntil","SageUntil","StarlightUntil","CrownLuck"} do
        bind(player:GetAttributeChangedSignal(key),refresh)
    end
    if player.Character then bind(player.Character:GetAttributeChangedSignal("Drawn"),queue) end
    bind(script.Parent:GetAttributeChangedSignal("LikeLuckUntil"),refresh)
    bind(script.Parent:GetAttributeChangedSignal("HourEvent"),refresh)
    table.insert(links,require(script.Parent.RPRollPanel).observe(function(data)
        state=data
        queue()
    end))
    layer.Destroying:Once(function()
        for _,connection in links do connection:Disconnect() end
        if timer then task.cancel(timer) timer=nil end
    end)
    queue()
end
return Q
