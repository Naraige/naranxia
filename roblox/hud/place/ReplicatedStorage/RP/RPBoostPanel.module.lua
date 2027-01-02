-- © 2026 Naranxia • Naraige. The potion shelf, then every boost at work.
local RP=script.Parent
local K=require(game:GetService("ReplicatedStorage").NaranxiaUI)
local Guide=require(RP.RPGuideArt)
local Vector=require(RP.RPVector)
local Tree=require(RP.RPRollTree)
local Tracker=require(RP.RPQuestTracker)
local Potions=require(RP:WaitForChild("RPPotions"))
local UI=require(RP.RPRobloxUI)
local Http=game:GetService("HttpService")
local Panel={}
local hex=Color3.fromHex
local ivory,gold,muted,mint=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1"),hex("F7F7F8")
local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
local function number(n,digits)
    return (string.format("%."..digits.."f",n):gsub("0+$",""):gsub("%.$",""))
end
local function timeLeft(seconds)
    local n=math.max(0,math.ceil(seconds))
    if n>=3600 then return string.format("%d:%02d:%02d",math.floor(n/3600),math.floor(n/60)%60,n%60) end
    return string.format("%d:%02d",math.floor(n/60),n%60)
end

-- Keep the same order, eligibility and tints as the HUD. Rates come directly
-- from the server snapshot; the lines below explain them, never reapply them.
local sources=Tracker.icons
local upgrades={{"luck","Epic+"},{"quality","Rare"},{"relic","Legendary+"},{"ascend","Mythic+"},{"dawn","Divine"}}
function Panel.data(player,quests,now,likesUntil,state)
    local badges,timed=Tracker.badges(player,quests,now,likesUntil,state)
    local rows={}
    local function add(id,art,name,value,detail,color)
        table.insert(rows,{id=id,art=art,name=name,value=value,detail=detail,color=color})
    end
    for _,badge in badges do
        local id=badge[1]
        local art=sources[id]
        if not art or id=="TotalLuck" then continue end
        local tint=hex(badge[4])
        if id=="Likes" then
            add(id,art,"Likes","×2 Luck",timeLeft(likesUntil-now),tint)
        elseif id=="DailyLuck" then
            add(id,art,"Daily","×2 Luck",timeLeft(86400-now%86400),tint)
        elseif id=="CrownLuck" then
            add(id,art,"Crown","×2 Luck","Faction reign",tint)
        elseif id=="Event" then
            local key,ends=Tree.event(now)
            if key then add(id,Tracker.events[key][3],Tracker.events[key][1],Tracker.events[key][2],timeLeft(ends-now),tint) end
        end
    end
    local luck=Tree.luckInfo(state)
    if luck then
        local gear=state.gearLuck or 0
        if gear>0 then add("Gear","cuirass","Gear","+"..gear.."% Luck","Equipped",gold) end
        local sets=state.collectionLuck or 0
        if sets>0 then
            local count=state.completedCollections
            local name=count and (count..(count==1 and " set" or " sets")) or "Sets"
            add("Sets","setBook",name,"+"..number(sets,1).."% Luck","Permanent",mint)
        end
        for _,entry in upgrades do
            local id=entry[1]
            local rank=Tree.level(state.rolls,id)
            if rank>0 then
                local node=Tree.byId[id]
                add(id,node.icon,node.name,"+"..(node.step*rank).."% odds",entry[2],gold)
            end
        end
    end
    return rows,luck,timed
end

-- Compact cards put the icon beside the title. Larger cards have a crest
-- above it. Keep the summary fixed, even on an unusually short safe area.
local function grid(w,h,count)
    local gap=4
    local limit=math.clamp(math.floor((w+gap)/67),1,5)
    local cols=math.min(count,limit,w<355 and 3 or 4)
    while cols<math.min(count,limit) and math.ceil(count/cols)*(55+gap)>h+gap do
        cols+=1
    end
    local rows=math.ceil(count/cols)
    -- For example six effects fit in two balanced rows of three.
    cols=math.ceil(count/rows)
    local height=math.clamp(math.floor((h+gap)/rows)-gap,47,105)
    local content=(height+gap)*rows-gap
    local width=math.min(154,math.floor(((content>h and w-7 or w)+gap)/cols)-gap)
    return cols,width,height,gap,content
end
local function card(parent,x,y,w,h,row)
    local box=Guide.panel(parent,x,y,w,h,hex("27292F"),6)
    box.Name=row.id
    local title,amount,detail
    if h>=67 then
        local d=math.min(20,math.floor(h*.26))
        Vector.draw(box,row.art,(w-d)/2,9,d,ivory)
        local top=12+d
        local line=(h-top-5)/3
        title=Guide.text(box,row.name,2,top,w-4,line,12.5,ivory)
        amount=Guide.text(box,row.value,2,top+line,w-4,line,13,ivory)
        detail=Guide.text(box,row.detail,2,top+2*line,w-4,line,11.8,muted)
    else
        local line=(h-4)/3
        local d=math.floor(line)
        Vector.draw(box,row.art,3,2,d,ivory)
        title=Guide.text(box,row.name,d+4,2,w-d-7,line,12,ivory)
        amount=Guide.text(box,row.value,2,2+line,w-4,line,13,ivory)
        detail=Guide.text(box,row.detail,2,2+2*line,w-4,line,11.5,muted)
    end
    title.Name="Title" amount.Name="Value" detail.Name="Detail"
    return {title=title,amount=amount,detail=detail}
end

-- Use the same ordering as the inventory ledger when a profile refresh
-- and a roll notification cross. A newer roll outranks a newer timestamp.
local function latest(state,snapshot)
    if not snapshot or not snapshot.rolls then return state end
    if not state or not state.rolls then return snapshot end
    local a,b=state.rolls.total or 0,snapshot.rolls.total or 0
    if b>a or (a==b and (snapshot.at or 0)>(state.at or 0)) then return snapshot end
    return state
end

-- One card per potion: the bottle, what it does, how many are left, and a
-- button. While it works its border takes its colour and the time runs.
local function shelf(parent,w,lp,getRolls,drink)
    local every,everyWord,everyTone,waiting
    local cols=w>=430 and 6 or 3
    local gap=5
    local cw=(w+gap)/cols-gap
    local ch=cols==6 and 104 or 112
    local rows=math.ceil(#Potions.list/cols)
    local height=rows*(ch+gap)
    local box=K.box(parent,0,0,w,height)
    box.Name="PotionShelf"
    local cells={}
    local busy=false
    for i,potion in Potions.list do
        local tone=hex(potion.colour)
        local cell=Guide.panel(box,(i-1)%cols*(cw+gap),math.floor((i-1)/cols)*(ch+gap),cw,ch,hex("1C1D21"),6)
        cell.Name="Potion_"..potion.id
        cell:SetAttribute("Illuminated",true)
        local rim=UI.line(cell,tone,.55,1)
        local bottle
        local count=Guide.text(cell,"",cw-29,4,25,15,13,ivory,right)
        count.Name="Count"
        local clock=Guide.text(cell,"",4,4,cw*.5,13,10.5,tone:Lerp(ivory,.45),left)
        clock.Name="Clock"
        Guide.text(cell,potion.name,3,39,cw-6,14,12,ivory).Name="Title"
        local effect=Guide.text(cell,"",3,53,cw-6,ch-80,10.2,muted)
        effect.Name="Effect" effect.TextWrapped=true
        local b=Instance.new("TextButton")
        b.Name="Drink_"..potion.id b.Text="" b.BorderSizePixel=0
        b.Position,b.Size=K.U2(5,ch-25),K.U2(cw-10,20)
        b:SetAttribute("Illuminated",true)
        UI.round(b,8)
        b.Parent=cell
        local tone2=UI.states(b,UI.color.main,UI.color.over)
        local word=Guide.text(b,"Drink",2,0,cw-14,20,11.5,ivory)
        b.Activated:Connect(function()
            if busy or not b.Parent or (cells[potion.id].have or 0)<1 or not drink then return end
            busy=true
            word.Text="…"
            local ok,msg=drink(potion.id)
            busy=false
            if not b.Parent then return end
            word.Text=ok and "Drink" or (msg or "Try again")
        end)
        cells[potion.id]={potion=potion,have=nil,paint=function(have,left,rolls)
            local self=cells[potion.id]
            local active=left>0
            clock.Text=active and timeLeft(left) or ""
            effect.Text=string.format(potion.effect,Tree.strength(rolls,potion.id))
            if self.have==have and self.active==active then return end
            self.have,self.active=have,active
            if bottle then bottle:Destroy() end
            bottle=Potions.draw(cell,potion.id,UDim2.fromOffset((cw/2-13)*2,10),UDim2.fromOffset(52,62),have<1 and not active)
            count.Text="×"..have
            count.TextColor3=have>0 and ivory or hex("868891")
            rim.Transparency=active and 0 or have>0 and .5 or .85
            rim.Thickness=active and 2 or 1
            word.Text=have>0 and (active and "Add time" or "Drink") or "None"
            word.TextColor3=have>0 and ivory or hex("868891")
            tone2(have>0 and UI.color.main or UI.color.raised,have>0 and UI.color.over or UI.color.raised)
        end}
    end
    -- One click for the whole shelf.
    local aw=108
    every=Instance.new("TextButton")
    every.Name="DrinkAll" every.Text="" every.BorderSizePixel=0
    every.Position,every.Size=K.U2(w-aw-1,height),K.U2(aw,20)
    every:SetAttribute("Illuminated",true)
    UI.round(every,8)
    every.Parent=parent
    everyTone=UI.states(every,UI.color.main,UI.color.over)
    everyWord=Guide.text(every,"Drink all",2,0,aw-4,20,11.5,ivory)
    local told
    every.Activated:Connect(function()
        if busy or not every.Parent or (waiting or 0)<1 or not drink then return end
        busy=true
        everyWord.Text="…"
        local ok,msg=drink("all")
        busy=false
        if not every.Parent then return end
        waiting=nil
        told=os.clock()
        local mine=told
        local note=parent:FindFirstChild("Sources")
        if note and msg then
            note.Text=msg note.TextColor3=ok and mint or ivory
            task.delay(4,function()
                if told==mine and note.Parent then note.Text=note:GetAttribute("Plain") note.TextColor3=muted end
            end)
        end
        local raw=lp:GetAttribute("PotionShelf")
        local n=0
        for _,v in raw and Http:JSONDecode(raw) or {} do n+=v end
        everyWord.Text=n>0 and "Drink all  ×"..n or "Drink all"
    end)
    return height,function(now)
        local raw=lp:GetAttribute("PotionShelf")
        local owned=raw and Http:JSONDecode(raw) or {}
        local rolls=getRolls()
        local running=false
        local sum=0
        for _,n in owned do sum+=n end
        if sum~=waiting and not busy then
            waiting=sum
            everyWord.Text=sum>0 and "Drink all  ×"..sum or "Drink all"
            everyWord.TextColor3=sum>0 and ivory or hex("868891")
            everyTone(sum>0 and UI.color.main or UI.color.raised,sum>0 and UI.color.over or UI.color.raised)
        end
        for id,cell in cells do
            local left=(lp:GetAttribute(cell.potion.untilKey) or 0)-now
            if left>0 then running=true end
            cell.paint(owned[id] or 0,left,rolls)
        end
        return running
    end
end

function Panel.mount(p,c,lp,getState,drink)
    local RollPanel=require(RP.RPRollPanel)
    local root=Instance.new("Frame")
    root.Name="BoostDetails" root.BackgroundTransparency=1
    root.Position=K.U2(c.x,c.y) root.Size=K.U2(c.w,c.h) root.Parent=p
    local w=c.w
    local head=math.clamp(math.floor(c.h*.20),32,46)
    local summary=Guide.panel(root,0,0,w,head,hex("1C1D21"),6)
    summary.Name="TotalLuck"
    local s=math.floor(head*.5)
    local d=s+8
    Vector.draw(summary,"clover",9,(head-s)*.5,s,mint)
    local split=math.floor(w*.56)
    local line=(head-4)/2
    local total=Guide.text(summary,"",d+10,2,split-d-12,line,16,mint,left)
    total.Name="Total"
    local note=Guide.text(summary,"Epic+ vs base",d+10,2+line,split-d-12,line,11.5,ivory,left)
    note.Name="Reference"
    local epic=Guide.text(summary,"",split,2,w-split-7,line,13,ivory,right)
    local relic=Guide.text(summary,"",split,2+line,w-split-7,line,13,gold,right)
    epic.Name="Epic" relic.Name="Relic"
    local room=c.h-head-4
    local body=Instance.new("ScrollingFrame")
    body.Name="Sources" body.BackgroundTransparency=1 body.BorderSizePixel=0
    body.Position=K.U2(0,head+4) body.Size=K.U2(w,room)
    body.ScrollingDirection=Enum.ScrollingDirection.Y
    body.ScrollBarThickness=4 body.ScrollBarImageColor3=gold
    body.CanvasSize=K.U2(0,room) body.Parent=root
    local holder=K.box(body,0,0,w,room)
    holder.Name="Boosts"
    local snapshot
    local potionsH,paintShelf=shelf(body,w-7,lp,function()
        local state=latest(getState and getState(),snapshot)
        return state and state.rolls
    end,drink)
    local source=Guide.text(body,"Found in rolls, around the castle, in quests and events.",1,potionsH+3,w-126,14,10,muted,left)
    source.Name="Sources"
    source:SetAttribute("Plain",source.Text)
    potionsH+=26

    local cells,order={},{}
    local emptyState
    local function paint(rows,luck)
        total.Text=luck and ("Total Luck ×"..number(luck.total,3)) or "Loading rolls…"
        note.Visible=luck~=nil
        epic.Text=luck and ("Epic+   "..number(luck.epic*100,3).."%") or ""
        relic.Text=luck and ("Relic   "..number(luck.relic*100,5).."%") or ""
        local empty=#rows==0 and (luck and "empty" or "loading") or nil
        if empty and empty==emptyState then return end
        emptyState=empty
        local same=#order==#rows and #rows>0
        if same then
            for i,row in rows do
                if order[i]~=row.id then same=false break end
            end
        end
        if same then
            for i,row in rows do
                local cell=cells[i]
                cell.title.Text=row.name cell.amount.Text=row.value cell.detail.Text=row.detail
            end
            return
        end
        holder:ClearAllChildren()
        table.clear(cells) table.clear(order)
        local n=#rows
        local cols,cw,ch,gap,content=grid(w-7,60,math.max(1,n))
        local total=potionsH+(n>0 and content or 44)
        local scroll=total>room
        holder.Position,holder.Size=K.U2(0,potionsH),K.U2(w-7,total-potionsH)
        body.CanvasSize=K.U2(0,math.max(room,total))
        body.ScrollingEnabled=scroll body.Selectable=scroll
        if p:FindFirstChild("Close") then
            p.Close.NextSelectionDown=scroll and body or nil
            body.NextSelectionUp=p.Close
        end
        if n==0 then
            if luck then
                Guide.text(holder,"No other boost",0,2,w-7,18,13,gold)
                Guide.text(holder,"Complete daily quests for ×2 Luck.",0,20,w-7,16,11,ivory)
            end
            return
        end
        local top=0
        for i,row in rows do
            local r=math.floor((i-1)/cols)
            local length=math.min(n-r*cols,cols)
            local start=math.floor((w-7-(cw+gap)*length+gap)/2)
            cells[i]=card(holder,start+(i-1)%cols*(cw+gap),top+r*(ch+gap),cw,ch,row)
            order[i]=row.id
        end
    end

    local alive,queued,loading=true,false,true
    local links={}
    local timer
    local function refresh()
        if not alive or not root.Parent then return end
        if timer then task.cancel(timer) timer=nil end
        local state=latest(getState and getState(),snapshot)
        local now=workspace:GetServerTimeNow()
        local raw=lp:GetAttribute("QuestProgress")
        local quests=raw and Http:JSONDecode(raw) or state and state.contracts
        local rows,luck,timed=Panel.data(lp,quests,now,RP:GetAttribute("LikeLuckUntil"),state)
        paint(rows,luck)
        if paintShelf(now) or timed then
            timer=task.delay(1,function() timer=nil refresh() end)
        end
    end
    local function schedule()
        if queued or not alive or loading then return end
        queued=true
        task.defer(function() queued=false refresh() end)
    end
    root.Destroying:Once(function()
        alive=false
        if timer then task.cancel(timer) timer=nil end
        for _,link in links do link:Disconnect() end
    end)
    for _,key in {"QuestProgress","PotionShelf","TonicUntil","CiderUntil","HasteUntil","TwinUntil","SageUntil","StarlightUntil","CrownLuck"} do
        table.insert(links,lp:GetAttributeChangedSignal(key):Connect(schedule))
    end
    table.insert(links,RP:GetAttributeChangedSignal("LikeLuckUntil"):Connect(schedule))
    table.insert(links,RP:GetAttributeChangedSignal("HourEvent"):Connect(schedule))
    table.insert(links,RollPanel.observe(function(state) snapshot=state schedule() end))
    loading=false
    refresh()
    return root
end
return Panel
