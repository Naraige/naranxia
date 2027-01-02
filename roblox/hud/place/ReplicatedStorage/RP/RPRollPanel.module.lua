-- One roll clock per client, shared by the small HUD button and the tree.
local RP=script.Parent
local K=require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))
local Vector=require(RP.RPVector)
local Guide=require(RP.RPGuideArt)
local Items=require(RP.RPItems)
local Fusion=require(RP.RPFusion)
local Tree=require(RP.RPRollTree)
local Money=Tree.money
local Player=game:GetService("Players").LocalPlayer
local Run=game:GetService("RunService")
local hex=Color3.fromHex
local ivory,brass,muted=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1")
local UI=require(RP.RPRobloxUI)
local rose=UI.color.bad
local ink,page,leather=hex("121215"),hex("27292F"),hex("363841")
local gold=hex("F7F7F8")
local Showcase=require(RP.RPBagShowcase)
local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
local panel=Guide.panel
local function label(...)
    local text=Guide.text(...)
    text.Font=Enum.Font.Arcade
    return text
end

local X={}
local event=Instance.new("BindableEvent")
local snapshot,receipt
local function clock()
    return workspace:GetServerTimeNow()
end
local function crowns(n)
    return Money.short(n or 0)
end
local function timeLeft(data)
    local remain=math.max(0,(data.due or 0)-clock())
    local period=math.max(.01,data.period or Tree.delay(data.rolls))
    return remain,math.clamp(1-remain/period,0,1)
end
-- The last rolls of this session, newest first, sold ones included.
X.history={}
local historyTotal=-1
local function remember(total,result)
    if not result or not result.drop or total<=historyTotal then return end
    historyTotal=total
    table.insert(X.history,1,{id=result.drop.id,code=result.drop.code,sold=result.sold,chance=result.itemChance,total=total,at=os.clock()})
    for i=#X.history,25,-1 do X.history[i]=nil end
end
local function auto(s)
    return Tree.level(s,"auto")>0 and s.enabled
end
local function reason(data)
    local why=data.reason
    if why=="Paused" or why=="Manual" then return nil end
    return why
end
local function luckText(data)
    local n=string.format("%.3f",Tree.luckInfo(data).total):gsub("0+$",""):gsub("%.$","")
    return "×"..n.." Epic+"
end
function X.update(data,result)
    if not data or not data.rolls then return end
    local total=data.rolls.total
    remember(total,result)
    if snapshot and total<snapshot.rolls.total then return end
    local latest=data.latest
    if not snapshot or total~=snapshot.rolls.total or (receipt and (data.at or 0)>=(snapshot.at or 0)
        and (receipt.id~=(latest and latest.id) or receipt.code~=(latest and latest.code))) then
        receipt=nil
    end
    -- A balance reply can precede RollUpdate. Keep the receipt across
    -- same-roll refreshes, without replacing the newer bag or balance.
    local previous=receipt
    if result and result.drop and not receipt then
        if result.sold and Money.cmp(result.sold,0)>0 then
            receipt={text="Auto-sale +"..Money.short(result.sold).." cr"}
        elseif result.kept=="locked" then
            receipt={text="Stack locked"}
        elseif result.kept=="paused" then
            receipt={text="Sales paused"}
        end
        if receipt and latest then receipt.id,receipt.code=latest.id,latest.code end
    end
    if snapshot and total==snapshot.rolls.total and (data.at or 0)<(snapshot.at or 0) then
        if receipt~=previous then event:Fire(snapshot) end
        return
    end
    snapshot=data
    event:Fire(data,result)
end
function X.observe(callback)
    local link=event.Event:Connect(callback)
    if snapshot then callback(snapshot) end
    return link
end
local function button(p,name,x,y,w,h,fn)
    local b=Instance.new("TextButton")
    b.Name=name b.Text="" b.AutoButtonColor=true
    b.Size=K.U2(w,h) b.Position=K.U2(x,y)
    b.Font=Enum.Font.Arcade
    b.BorderSizePixel=0 b.BackgroundColor3=leather
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,9)
    b.Parent=p
    b.Activated:Connect(function()
        if b.Parent then fn() end
    end)
    return b
end
local function bind(root,f)
    local elapsed=.2
    local loop=Run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<.085 then return end
        elapsed=0
        if root.Parent and root.Visible and snapshot then f(snapshot) end
    end)
    root.Destroying:Once(function() loop:Disconnect() end)
end

-- Keep this distance equal to the AuctionPrompt radius. The server
-- independently checks both the saved Merchant rank and the counter.
function X.auctionAction(state,player)
    if Tree.level(state,"merchant")==0 then return "merchant","Merchant" end
    local body=player and player.Character
    local root=body and body:FindFirstChild("HumanoidRootPart")
    if root and (root.Position-require(RP.RPRoyalQuest).targets.auction).Magnitude<=5 then
        return "open","Open auction"
    end
    if player and player:GetAttribute("AuctionGuide") then return "stop","Stop route" end
    return "guide","Show route"
end

local roman={"I","II","III","IV","V"}
local function rankName(node,rank)
    return node.name..(#node.cost==1 and "" or " "..roman[math.clamp(rank,1,#node.cost)])
end
-- What the next rank brings, with the numbers of this player.
local function benefit(node,rank,s)
    local nextRank=math.min(rank+1,#node.cost)
    if node.id=="fusion" then
        return Fusion.required(nextRank).." copies  ·  Relic "..Fusion.required(nextRank,7).."  ·  Divine "..Fusion.required(nextRank,8)
    elseif node.id=="bag" then
        return Tree.slots(rank).." → "..Tree.slots(nextRank).." slots"
    elseif node.seconds then
        local now=Tree.delay(s)
        return node.effect.."  ·  "..string.format("%.2fs",now).." now"
    elseif node.step and rank>0 and rank<#node.cost then
        return node.effect.."  ·  "..(rank*node.step).." → "..(nextRank*node.step)
    end
    return node.effect
end
-- The cheapest upgrade that can still be bought: the page points at it.
local function suggestion(s)
    local best,price
    for _,node in Tree.nodes do
        local cost,lock=Tree.offer(s,node)
        if cost and not lock and (not price or cost<price) then best,price=node,cost end
    end
    return best
end
local laneIcons={Speed="speed",Luck="clover",Crowns="coin",Forge="fusion",Potions="alchemy",Court="crown"}

function X.draw(p,c,profile,ask,itemView,localState,openFusion,visitAuction)
    localState=localState or {}
    X.update(profile.rollState)
    local data=snapshot
    if not data then
        label(p,"Loading rolls…",c.x,c.y,c.w,44,13,brass)
        return
    end
    local pixels=math.max(.5,c.pixels or 1)
    local touch=c.mobile or c.touch
    local root=K.box(p,c.x,c.y,c.w,c.h)
    root.Name="UpgradesPage"
    local w,h=c.w,c.h
    local wide=w>=400
    local gap=6
    local tap=touch and math.clamp(math.ceil(38/pixels),20,40) or 20
    local function card(parent,name,x,y,cw,ch)
        local f=panel(parent,x,y,cw,ch,UI.color.card,4)
        f.Name=name
        f:SetAttribute("Illuminated",true)
        UI.round(f,10)
        return f
    end
    local function press(parent,name,x,y,bw,bh,text,size,fn)
        local b=Instance.new("TextButton")
        b.Name=name b.Text="" b.BorderSizePixel=0
        b.Position,b.Size=K.U2(x,y),K.U2(bw,bh)
        b:SetAttribute("Illuminated",true)
        UI.round(b,8)
        b.Parent=parent
        local tone=UI.states(b,UI.color.raised,UI.color.press)
        local l=label(b,text,3,0,bw-6,bh,size or 11,ivory)
        b.Activated:Connect(function() if b.Parent then fn() end end)
        return b,l,tone
    end

    -- ===== the roll itself =====
    local stageW=wide and math.clamp(math.floor(w*.29),122,168) or w
    local stageH=wide and h or math.clamp(math.floor(h*.34),92,112)
    local stage=card(root,"RecentRoll",0,0,stageW,stageH)
    local buttons=tap
    local strip=wide and math.clamp(math.floor((stageW-10)/5)-3,16,30) or 20
    local twoRows=wide and h>=232
    local stripH=wide and (strip+3)*(twoRows and 2 or 1) or strip
    local side,nameY,textX,textW,align
    if wide then
        side=math.max(34,math.min(stageW-12,h-stripH-buttons-(h<190 and 44 or 76)))
        textX,textW,align=5,stageW-10,Enum.TextXAlignment.Center
        nameY=side+8
    else
        side=stageH-strip-16
        textX,textW,align=side+12,stageW-side-17,left
        nameY=5
    end
    local frame=K.box(stage,wide and (stageW-side)*.5 or 5,5,side,side)
    frame.Name="RolledItem"
    local kicker=label(stage,"",textX,nameY,textW,12,10.5,muted,align)
    local title=label(stage,"",textX,nameY+12,textW,15,13.5,ivory,align)
    local line=label(stage,"",textX,nameY+27,textW,12,10.2,muted,align)
    local odds=wide and h>=190 and label(stage,"",textX,nameY+41,textW,11,9.6,muted,align) or nil
    kicker.Name,title.Name,line.Name="Rarity","ItemName","RollDetails"
    local barY=wide and nameY+(odds and 55 or 40) or nameY+41
    local track=UI.round(K.R(stage,textX,barY,textW,2,hex("363841")),2)
    local fill=UI.round(K.R(track,0,0,0,2,UI.color.text),2)
    fill.Name="RollProgress"
    local bx=wide and 5 or textX
    local bw=(wide and stageW-10 or textW)
    local buttonY=wide and stageH-buttons-5 or math.max(barY+5,stageH-strip-buttons-12)
    if not wide then buttonY=barY+5 end
    local toggle,toggleText,toggleTone=press(stage,"AutoRoll",bx,buttonY,(bw-4)*.5,wide and buttons or math.min(buttons,stageH-strip-10-buttonY),"Roll",11.5,function() localState.toggleRoll() end)
    press(stage,"OpenFusion",bx+(bw+4)*.5,buttonY,(bw-4)*.5,wide and buttons or math.min(buttons,stageH-strip-10-buttonY),"Fusion",11.5,function() if openFusion then openFusion() end end)
    local stripY=wide and stageH-buttons-stripH-8 or stageH-strip-5
    local history=K.box(stage,5,stripY,stageW-10,stripH)
    history.Name="LastRolls"
    local columns=math.floor((stageW-10+3)/(strip+3))

    -- ===== the lanes =====
    local tx=wide and stageW+gap or 0
    local tw=w-tx
    local ty=wide and 0 or stageH+gap
    local offerH=touch and math.max(38,tap+8) or 38
    local areaH=h-ty-offerH-gap
    local labelW=wide and tw>=360 and 62 or 0
    local headH=labelW>0 and 0 or 13
    local most=0
    local lanes={}
    for _,name in Tree.lanes do
        local list={}
        for _,node in Tree.nodes do if node.lane==name then table.insert(list,node) end end
        most=math.max(most,#list)
        table.insert(lanes,{name=name,nodes=list})
    end
    local rowMin=touch and math.max(34,tap+2) or 33
    local rowH=math.clamp(math.floor((areaH+4)/#lanes)-4-headH,rowMin,headH>0 and 52 or 48)
    local total=#lanes*(rowH+headH+4)-4
    local sf=Instance.new("ScrollingFrame")
    sf.Name="RollTree"
    sf.BackgroundTransparency=1 sf.BorderSizePixel=0
    sf.Position,sf.Size=K.U2(tx,ty),K.U2(tw,areaH)
    sf.ScrollingDirection=Enum.ScrollingDirection.Y
    sf.ScrollBarThickness=4 sf.ScrollBarImageColor3=muted
    sf.ElasticBehavior=Enum.ElasticBehavior.Never
    sf.CanvasSize=K.U2(0,total>areaH and total or 0)
    sf.Parent=root
    local usable=tw-(total>areaH and 7 or 1)
    local link=labelW>0 and 10 or 6
    local nodeW=math.floor((usable-labelW+link)/most)-link
    local selected=Tree.byId[localState.node] or suggestion(data.rolls) or Tree.byId.auto
    local render
    local cells={}
    for i,lane in lanes do
        local y=(i-1)*(rowH+headH+4)
        local head=K.box(sf,0,y,labelW>0 and labelW or usable,labelW>0 and rowH or headH)
        head.Name="Lane_"..lane.name
        Vector.draw(head,laneIcons[lane.name],2,((labelW>0 and rowH or headH)-11)*.5,11,ivory)
        label(head,lane.name,16,0,(labelW>0 and labelW-18 or 90),labelW>0 and rowH or headH,11.5,ivory,left)
        for k,node in lane.nodes do
            local x=labelW+(k-1)*(nodeW+link)
            local joint
            if k>1 and node.parent==lane.nodes[k-1].id then
                joint=K.R(sf,x-link,y+headH+rowH*.5-.75,link,1.5,hex("363841"))
                joint.Name="Path"
            end
            local b=Instance.new("TextButton")
            b.Name="Node_"..node.id b.Text="" b.BorderSizePixel=0
            b.Position,b.Size=K.U2(x,y+headH),K.U2(nodeW,rowH)
            b:SetAttribute("Illuminated",true) b:SetAttribute("UpgradeName",node.name)
            UI.round(b,8)
            b.Parent=sf
            local tone=UI.states(b,UI.color.card,UI.color.raised)
            local rim=UI.line(b,UI.color.line,.9,1)
            local tight=nodeW<74
            local s0=tight and math.min(13,rowH*.38) or math.min(16,rowH-16)
            local name,icon
            local n=#node.cost
            local pipW=math.min(tight and 6 or 9,(nodeW-8)/n-2)
            local function glyph(color)
                if icon and icon.ImageColor3==color then return end
                if icon then icon:Destroy() end
                icon=Vector.draw(b,node.icon,tight and (nodeW-s0)*.5 or 5,tight and 3 or (rowH-8-s0)*.5+1,s0,color)
            end
            name=label(b,node.name,tight and 2 or s0+9,tight and s0+4 or 2,tight and nodeW-4 or nodeW-s0-12,tight and rowH-s0-11 or rowH-10,tight and 9.2 or 11,ivory,not tight and left or nil)
            local pips={}
            local start=tight and (nodeW-n*(pipW+2)+2)*.5 or 5
            for r=1,n do pips[r]=UI.round(K.R(b,start+(r-1)*(pipW+2),rowH-6,pipW,2,hex("363841")),2) pips[r].Name="Rank_"..r end
            local cell={node=node,button=b}
            b.Activated:Connect(function()
                if not b.Parent then return end
                selected=node localState.node=node.id
                localState.notice=nil
                render()
            end)
            function cell.paint(s,balance,hint)
                local rank=Tree.level(s,node.id)
                local cost,lock=Tree.offer(s,node)
                local done=not cost
                local can=cost and not lock and Money.cmp(balance,cost)>=0
                local closed=lock~=nil and rank==0
                tone(can and UI.color.dim or done and UI.color.raised or UI.color.card,can and UI.color.main or UI.color.press)
                local active=node==selected
                rim.Color=active and ivory or can and UI.color.over or UI.color.line
                rim.Transparency=active and 0 or can and .25 or .9
                rim.Thickness=active and 2 or 1
                glyph(closed and UI.color.faint or ivory)
                name.TextColor3=closed and UI.color.faint or ivory
                for r,pip in pips do pip.BackgroundColor3=r<=rank and (done and UI.color.ok or ivory) or hex("3E4049") end
                if joint then joint.BackgroundColor3=closed and hex("363841") or ivory end
                local tag=b:FindFirstChild("Next")
                if node==hint and not done and not tag then
                    tag=UI.round(K.R(b,nodeW-9,3,6,6,UI.color.ok),UDim.new(.5,0))
                    tag.Name="Next"
                elseif node~=hint and tag then tag:Destroy() end
            end
            table.insert(cells,cell)
        end
    end
    if localState.treeY then sf.CanvasPosition=Vector2.new(0,localState.treeY) end
    sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function() if sf.Parent then localState.treeY=sf.CanvasPosition.Y end end)

    -- ===== the offer =====
    local offer=card(root,"Offer",tx,h-offerH,tw,offerH)
    local buyW=math.clamp(math.floor(tw*.32),84,150)
    local pick=label(offer,"",8,3,tw-buyW-18,(offerH-6)*.52,13,ivory,left)
    local detail=label(offer,"",8,3+(offerH-6)*.52,tw-buyW-18,(offerH-6)*.48,10.8,muted,left)
    pick.Name,detail.Name="UpgradeName","Effect"
    local locked=false
    local function request(payload)
        if locked then return end
        locked=true
        local reply=ask("rollControl",payload) or {msg="Try again."}
        locked=false
        if reply.rollState then X.update(reply.rollState) data=snapshot end
        if not root.Parent then return end
        localState.notice=not reply.ok and {reply.msg or "Try again.",clock()+2.5} or nil
        render()
        return reply.ok
    end
    localState.toggleRoll=function()
        local s=data.rolls
        if Tree.level(s,"auto")>0 then request({op="enable",enabled=not s.enabled})
        else request({op="roll"}) end
    end
    local buy,caption,buyTone=press(offer,"PurchaseUpgrade",tw-buyW-5,5,buyW,offerH-10,"",12.5,function()
        local s=data.rolls
        local cost,lock=Tree.offer(s,selected)
        if selected.id=="merchant" and not cost then
            if visitAuction then visitAuction((X.auctionAction(s,Player))) end
            return
        end
        if not cost or lock then return end
        if Money.cmp(data.balance or 0,cost)<0 then
            localState.notice={"Need "..crowns(Money.sub(cost,data.balance or 0)).." more crowns",clock()+2.5}
            render()
            return
        end
        request({op="buy",id=selected.id,price=cost,rank=Tree.level(s,selected.id)})
    end)
    local shownRoll,shownStrip
    local function paintRoll()
        local last=X.history[1]
        local latest=data.latest
        local record=last or (latest and {id=latest.id,code=latest.code,total=0})
        local item=record and Items.byId[record.id]
        local key=item and item.id.."/"..tostring(record.total) or "empty"
        if key~=shownRoll then
            local first=shownRoll==nil
            shownRoll=key
            frame:ClearAllChildren()
            local color=item and hex(Items.tint[item.tier]) or nil
            Showcase.tile(frame,side,side,false,color,item==nil)
            if item then
                itemView(frame,side*.06,side*.06,side*.88,side*.88,item,record.code,false,true)
                if not first and Player and not Player:GetAttribute("P_rm") then
                    local pop=Instance.new("UIScale",frame)
                    pop.Scale=.9
                    game:GetService("TweenService"):Create(pop,TweenInfo.new(.22,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
                end
            else Vector.draw(frame,"rolls",side*.3,side*.3,side*.4,muted) end
            kicker.Text=item and Items.quality[item.tier] or "Ready"
            kicker.TextColor3=color or muted
            title.Text=item and item.name or "Roll your first item"
        end
        local stamp=last and last.total or 0
        if stamp~=shownStrip then
            shownStrip=stamp
            history:ClearAllChildren()
            for i=2,math.min(#X.history,columns*(twoRows and 2 or 1)+1) do
                local row=X.history[i]
                local it=Items.byId[row.id]
                local n=i-2
                local cell=K.box(history,n%columns*(strip+3),math.floor(n/columns)*(strip+3),strip,strip)
                cell.Name="Roll_"..row.total
                Showcase.tile(cell,strip,strip,false,hex(Items.tint[it.tier]))
                itemView(cell,1,1,strip-2,strip-2,it,row.code,false,true)
                if row.sold and row.sold~=0 then
                    local veil=UI.round(K.R(cell,0,0,strip,strip,UI.color.page,.45),8)
                    veil.Name="Sold" veil.ZIndex=4
                end
            end
        end
    end
    local function showTime()
        local note=localState.notice
        if note and clock()>=note[2] then localState.notice=nil render() end
        local _,pct=timeLeft(data)
        fill.Size=UDim2.fromScale(data.due and pct or 0,1)
    end
    render=function()
        local s=data.rolls
        local balance=data.balance or 0
        paintRoll()
        local last=X.history[1]
        local why=reason(data)
        line.Text=why=="Bag full" and "Bag full  ·  sell, fuse or upgrade" or why
            or last and last.sold and last.sold~=0 and "Sold  +"..crowns(last.sold).." crowns"
            or last and last.chance and last.chance>0 and "1 in "..Money.format(math.round(1/last.chance))
            or "+"..crowns(Tree.nextIncome(data)).." crowns per roll"
        line.TextColor3=why and rose or muted
        if odds then
            local info=Tree.luckInfo(data)
            odds.Text=string.format("Relic 1 in %s  ·  Divine 1 in %s",Money.format(math.round(1/info.relic)),Money.format(math.round(1/info.divine)))
        end
        local owned=Tree.level(s,"auto")>0
        toggleText.Text=owned and (s.enabled and "Pause" or "Start auto") or "Roll"
        toggleTone(owned and s.enabled and UI.color.raised or UI.color.main,owned and s.enabled and UI.color.press or UI.color.over)
        local hint=suggestion(s)
        for _,cell in cells do cell.paint(s,balance,hint) end
        local rank=Tree.level(s,selected.id)
        local cost,lock=Tree.offer(s,selected)
        pick.Text=rankName(selected,cost and rank+1 or rank)..(#selected.cost>1 and "   "..rank.." / "..#selected.cost or "")
        detail.Text=localState.notice and localState.notice[1] or lock and "Needs "..lock.."  ·  "..selected.effect or benefit(selected,rank,s)
        detail.TextColor3=(localState.notice or lock) and rose or muted
        local can=cost and not lock and Money.cmp(balance,cost)>=0
        if selected.id=="merchant" and not cost then
            local _,text=X.auctionAction(s,Player)
            caption.Text=text
            buyTone(UI.color.main,UI.color.over)
            caption.TextColor3=ivory
        else
            caption.Text=not cost and "Max rank" or lock and "Locked" or "Buy  ·  "..crowns(cost)
            buyTone(can and UI.color.main or UI.color.raised,can and UI.color.over or UI.color.press)
            caption.TextColor3=can and ivory or UI.color.faint
        end
    end
    if not Player then render() showTime() return end
    local sync=event.Event:Connect(function(nextState)
        if not root.Parent then return end
        data=nextState render() showTime()
    end)
    local wallet=Player:GetAttributeChangedSignal("Crowns"):Connect(function()
        if root.Parent then data.balance=Player:GetAttribute("Crowns") or data.balance render() end
    end)
    root.Destroying:Once(function() sync:Disconnect() wallet:Disconnect() end)
    render() showTime()
    bind(root,showTime)
end
return X
