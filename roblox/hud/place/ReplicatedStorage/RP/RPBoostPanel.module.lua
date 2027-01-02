-- © 2026 Naranxia • Naraige. Read-only details for the HUD clover.
local RP=script.Parent
local K=require(game:GetService("ReplicatedStorage").NaranxiaUI)
local Guide=require(RP.RPGuideArt)
local Vector=require(RP.RPVector)
local Tree=require(RP.RPRollTree)
local Tracker=require(RP.RPQuestTracker)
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
local upgrades={{"luck","Epic+"},{"quality","Rare"},{"relic","Legendary+"}}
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
        else
            local tea=id=="Tonic"
            local drink=Tree.drinks[tea and "tonic" or "cider"]
            local expires=player:GetAttribute(drink.untilKey) or now
            local value="+"..drink.percent..(tea and "% Luck" or "% base cr")
            add(id,art,drink.name,value,timeLeft(expires-now),tint)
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
                add(id,id=="relic" and "sunburst" or node.icon,node.name,"+"..(node.step*rank).."% odds",entry[2],gold)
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

function Panel.mount(p,c,lp,getState)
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
        body:ClearAllChildren()
        table.clear(cells) table.clear(order)
        local n=#rows
        local cols,cw,ch,gap,content=grid(w,room,math.max(1,n))
        local scroll=n>0 and content>room
        body.CanvasSize=K.U2(0,scroll and content or room)
        body.ScrollingEnabled=scroll body.Selectable=scroll
        if p:FindFirstChild("Close") then
            p.Close.NextSelectionDown=scroll and body or nil
            body.NextSelectionUp=p.Close
        end
        if n==0 then
            if luck then
                local y=math.floor((room-42)/2)
                Guide.text(body,"No active boosts",0,y,w,21,15,gold)
                Guide.text(body,"Complete daily quests for ×2 Luck.",0,y+22,w,19,12,ivory)
            end
            return
        end
        local top=math.max(0,math.floor((room-content)/3))
        for i,row in rows do
            local r=math.floor((i-1)/cols)
            local length=math.min(n-r*cols,cols)
            local start=math.floor((w-(scroll and 7 or 0)-(cw+gap)*length+gap)/2)
            cells[i]=card(body,start+(i-1)%cols*(cw+gap),top+r*(ch+gap),cw,ch,row)
            order[i]=row.id
        end
    end

    local alive,queued,loading=true,false,true
    local links={}
    local timer,snapshot
    local function refresh()
        if not alive or not root.Parent then return end
        if timer then task.cancel(timer) timer=nil end
        local state=latest(getState and getState(),snapshot)
        local now=workspace:GetServerTimeNow()
        local raw=lp:GetAttribute("QuestProgress")
        local quests=raw and Http:JSONDecode(raw) or state and state.contracts
        local rows,luck,timed=Panel.data(lp,quests,now,RP:GetAttribute("LikeLuckUntil"),state)
        paint(rows,luck)
        if timed then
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
    for _,key in {"QuestProgress","TonicUntil","CiderUntil","CrownLuck"} do
        table.insert(links,lp:GetAttributeChangedSignal(key):Connect(schedule))
    end
    table.insert(links,RP:GetAttributeChangedSignal("LikeLuckUntil"):Connect(schedule))
    table.insert(links,RollPanel.observe(function(state) snapshot=state schedule() end))
    loading=false
    refresh()
    return root
end
return Panel
