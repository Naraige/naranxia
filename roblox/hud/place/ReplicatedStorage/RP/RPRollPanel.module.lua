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
local Hex=require(RP:WaitForChild("RPHexTree"))
local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
local panel=Guide.panel
local function label(...)
    local text=Guide.text(...)
    text.Font=Enum.Font.Arcade
    return text
end

-- The last roll above and the offer below are two plain cards.
local function plate(p)
    p.BackgroundColor3=UI.color.card
    p:SetAttribute("Illuminated",true)
    UI.round(p,8)
end
local function emptyRoll(inner,header)
    local art=RP:FindFirstChild("RPGrimoire")
    if art then
        -- The atlas takes literal pixels. K.U2 uses twice the design units.
        local ok,book=pcall(function()
            return require(art).draw(inner,"rolls",4,4,2*(header-13)-8)
        end)
        if ok and book then return end
    end
    Vector.draw(inner,"rolls",6,6,header-25,brass)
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
local function outline(b,colour)
    local border=Instance.new("UIStroke")
    border.Color=colour border.Thickness=1.5
    border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    border.Parent=b
    return border
end
local function track(p,x,y,w,h,tint)
    local bar=panel(p,x,y,w,h,hex("363841"),2)
    return panel(bar,0,0,w,h,tint,2)
end
local function amount(bar,value)
    bar.Size=UDim2.fromScale(math.clamp(value,0,1),1)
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

function X.draw(p,c,profile,ask,itemView,localState,openFusion,visitAuction)
    localState=localState or {}
    X.update(profile.rollState)
    local data=snapshot
    if not data then
        label(p,"Loading rolls…",c.x,c.y,c.w,44,13,brass)
        return
    end
    local mobile=c.mobile or c.touch
    local pixels=math.max(.5,c.pixels or 1)
    local compact=c.h<276
    local tap=mobile and math.clamp(math.ceil(40/pixels),26,46) or compact and 22 or 26
    local header=mobile and math.max(54,tap+24) or compact and 49 or 54
    local bottomH=mobile and math.max(48,tap+8) or compact and 42 or 48
    -- Size the entire tree together before allowing vertical scrolling. The
    -- recent roll can scroll out of the way, but the offer stays reachable.
    local min=mobile and math.clamp(math.ceil(40/(pixels*.866)),32,56) or 31
    local _,_,needed=Hex.size(c.w-8,0,min)
    local pin=mobile and c.h>=header+bottomH+needed+8 and header+3 or 0
    local body=c.h-pin
    local treeY=pin>0 and 0 or header+3
    local flow=mobile and pin==0 and body>=bottomH+tap+6
    local free=body-(flow and 0 or treeY)-bottomH-5
    local rows,diameter,treeH=Hex.size(c.w-8,free,min)
    local bottom=treeY+treeH+3
    local height=bottom+bottomH
    local sticky=(mobile and body>=bottomH+tap+6) or (height+2>body and body>=bottomH+82)
    local short=mobile and pin==0 and sticky
    local areaH=sticky and body-bottomH-3 or body
    local canvasH=sticky and bottom or height+2
    local sf=Instance.new("ScrollingFrame")
    sf.BackgroundTransparency=1 sf.BorderSizePixel=0
    sf.Name="RollTree"
    sf.Position=K.U2(c.x,c.y+pin) sf.Size=K.U2(c.w,areaH)
    sf.ScrollBarThickness=4 sf.ScrollBarImageColor3=brass
    sf.ScrollingDirection=Enum.ScrollingDirection.Y
    sf.CanvasSize=K.U2(0,canvasH) sf.Parent=p
    local w=c.w-((mobile or canvasH>areaH) and 7 or 2)
    if mobile then sf.ElasticBehavior=Enum.ElasticBehavior.Never end
    local selected=localState.node=="auction" and Hex.auction or Tree.byId[localState.node] or Tree.byId.auto
    local level=math.min(#selected.cost,Tree.level(data.rolls,selected.id)+1)
    if localState.nodeRank then level=math.clamp(localState.nodeRank,1,#selected.cost) end
    local locked=false
    local render
    local notice,untilTime
    local function choose(node,rank)
        selected=node level=rank localState.node=node.id
        notice=nil untilTime=nil
        render()
    end
    local function request(payload)
        if locked then return end
        locked=true
        local node,rank=selected,level
        local reply=ask("rollControl",payload) or {msg="Unable to update."}
        locked=false
        if reply.rollState then
            -- The HUD merges receipts and balances before passing us this reply.
            X.update(reply.rollState)
            data=snapshot
        end
        if not sf.Parent then return end
        -- A reply still updates the wallet and ranks when the player has
        -- moved on. Keep the active offer and its instructions in that case.
        local here=selected==node and level==rank
        if here then notice=reply.msg untilTime=clock()+2.1 end
        render()
        return here
    end
    local foot=panel(sticky and p or sf,sticky and c.x+1 or 1,sticky and c.y+c.h-bottomH or bottom,w-1,bottomH,page)
    foot.Name="Offer"
    plate(foot)
    local top=panel(pin>0 and p or sf,pin>0 and c.x+1 or 1,pin>0 and c.y+1 or 1,w-1,header-2,page)
    top.Name="RecentRoll"
    plate(top)
    local picture=panel(top,5,5,header-13,header-13,ink)
    local edge=outline(picture,gold)
    local infoX=header-2
    local slim=short and w<355
    local function shortage(cost)
        local missing=crowns(Money.sub(cost,data.balance or 0))
        return slim and (missing.." cr short") or ("Need "..missing.." more crowns")
    end
    local sw=slim and 51 or math.floor(math.clamp(w*.20,54,short and 67 or 94))
    local summaryWidth=math.floor((w-infoX-sw-13)*.47)
    local span=w-infoX-sw-summaryWidth-13
    local bodyH=header-11
    local stacked=mobile and span*pixels<124
    local split1,split2=stacked and .25 or .29,stacked and .59 or .71
    local kicker=label(top,"",infoX,2,span,bodyH*split1,9.2,brass,left)
    local name=label(top,"",infoX,2+bodyH*split1,span,bodyH*(split2-split1),13.4,ivory,left)
    local below=label(top,"",infoX,2+bodyH*split2,span,bodyH*(1-split2),9.2,muted,left)
    if stacked then below.TextWrapped=true end
    local start=button(short and foot or top,"OpenFusion",short and 4 or w-sw-7,short and (bottomH-tap)*.5 or 5,sw,tap,function()
        if locked then return end
        if openFusion then openFusion() else choose(Tree.byId.fusion,1) end
    end)
    start.BackgroundColor3=hex("363841")
    label(start,"Fusion",3,0,sw-6,tap,11.3,ivory)
    local timer=label(top,"",w-sw-7,short and 2 or 5+tap,sw,short and header-11 or math.max(1,header-tap-13),mobile and 10 or 9.2,ivory)
    if short then timer.TextWrapped=true end
    local progress=track(top,infoX,header-7,w-infoX-8,1.5,ivory)
    local sx=infoX+span+3
    local money=label(top,"",sx,2,summaryWidth-7,bodyH*.36,11.7,ivory,right)
    local status=label(top,"",sx,2+bodyH*.36,summaryWidth-7,bodyH*.34,10.3,brass,right)
    local counters=label(top,"",sx,2+bodyH*.70,summaryWidth-7,bodyH*.30,9.2,muted,right)
    local grid=K.box(sf,1,treeY,w-1,treeH)
    grid.Name="Branches"
    local buy
    local function focusButton(target)
        if target and target.Parent and game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad then
            game:GetService("GuiService").SelectedObject=target
        end
    end
    local refreshTree=Hex.draw(grid,w-1,treeH,rows,diameter,{
        select=choose,
        pixels=mobile and pixels or nil,
        toggle=function()
            if locked then return end
            choose(Tree.byId.auto,1)
            if Tree.level(data.rolls,"auto")>0 then
                request({op="enable",enabled=not data.rolls.enabled})
            end
        end,
    })
    local actionWidth=slim and 88 or mobile and math.clamp(math.floor(w*.33),87,139) or math.floor(w*.33)
    local function centerSelection()
        if not mobile or canvasH<=areaH then return end
        local key=selected.id=="auto" and "AutoRoll" or "Node_"..selected.id..(level==1 and "" or "_"..level)
        local tile=grid:FindFirstChild(key)
        if tile then
            -- U2 offsets are double design units. CanvasPosition uses the
            -- physical pixel scale of this viewport after the parent UIScale.
            local center=(grid.Position.Y.Offset+tile.Position.Y.Offset)*.5
            local scale=sf.AbsoluteSize.Y>0 and sf.AbsoluteSize.Y/areaH or pixels
            local y=short and treeH<=areaH and (canvasH-areaH) or math.clamp(center-areaH*.5,0,canvasH-areaH)
            sf.CanvasPosition=Vector2.new(0,math.round(y*scale))
        end
    end
    buy=button(foot,"PurchaseUpgrade",w-actionWidth-6,(bottomH-tap-4)*.5,actionWidth,tap+4,function()
        if locked then return end
        if selected==Hex.auction then
            local action=X.auctionAction(data.rolls,Player)
            if action=="merchant" then
                choose(Tree.byId.merchant,1)
                centerSelection()
                focusButton(grid:FindFirstChild("Node_merchant"))
            elseif visitAuction then
                visitAuction(action)
            end
            return
        end
        local cost,lock=Tree.offer(data.rolls,selected)
        local current=Tree.level(data.rolls,selected.id)
        if selected.id=="auto" and current>0 then
            request({op="enable",enabled=not data.rolls.enabled})
            return
        end
        if level<=current and cost then level=current+1 render() centerSelection() return end
        if not cost or lock or level~=current+1 then return end
        if Money.cmp(data.balance or 0,cost)<0 then
            notice=shortage(cost) untilTime=clock()+2.15 render() return
        end
        local here=request({op="buy",id=selected.id,price=cost,rank=current})
        if here and Tree.level(data.rolls,selected.id)>current then
            level=math.min(current+2,#selected.cost) render() centerSelection()
        end
    end)
    local caption=label(buy,"",3,0,actionWidth-6,tap+4,11.4,ivory)
    -- A false TextWrapped also disables TextScaled on desktop.
    caption.Name="ActionLabel"
    local fx=short and sw+10 or 8
    local fw=w-actionWidth-12-fx
    local textH=bottomH-4
    local pick=label(foot,"",fx,2,fw,textH*.36,11.2,ivory,left)
    local effect=label(foot,"",fx,2+textH*.36,fw,textH*.33,9.8,brass,left)
    local hint=label(foot,"",fx,2+textH*.69,fw,textH*.31,9.2,muted,left)
    local prev
    local function showTime()
        if selected==Hex.auction then
            local _,text=X.auctionAction(data.rolls,Player)
            if caption.Text~=text then caption.Text=text end
        end
        if untilTime and clock()>=untilTime then notice=nil untilTime=nil render() end
        local remain,pct=timeLeft(data)
        local mode=auto(data.rolls) and "Auto" or data.due and "Rolling" or "Manual"
        timer.Text=reason(data) or mode.." · "..(data.due and (remain>0 and math.ceil(remain).."s" or "…") or "Ready")
        amount(progress,data.due and pct or 0)
    end
    render=function()
        local s=data.rolls
        localState.nodeRank=level
        -- A sold roll never replaces latest, even if its temporary grade
        -- happened to match the copy that was previously kept.
        local detail=data.latest
        local item=detail and Items.byId[detail.id]
        local st=item and {color=Items.tint[item.tier]}
        local full=data.reason=="Bag full"
        edge.Color=st and hex(st.color) or brass
        if prev~=(item and item.id or "empty") then
            local old=picture:FindFirstChild("Content")
            if old then old:Destroy() end
            local inner=K.box(picture,0,0,header-13,header-13)
            inner.Name="Content"
            if item then itemView(inner,1,1,header-15,header-15,item,detail.code,false,true)
            else emptyRoll(inner,header) end
            prev=item and item.id or "empty"
        end
        kicker.TextColor3=st and hex(st.color) or brass
        kicker.Text=(item and Items.quality[item.tier] or "Bag").."  ·  "..data.size.."/"..(data.capacity or Tree.capacity(s))
        name.Text=item and (stacked and item.name:match("^(.-)%s+&%s+") or item.name) or (auto(s) and "Auto roll" or "Manual roll")
        local separator=stacked and "\n" or "  ·  "
        below.Text=full and (Tree.level(s,"bag")<3 and "Bag full"..separator.."Upgrade Bag" or "Fuse, store or sell items")
            or s.total..(s.total==1 and " roll" or " rolls")..separator..luckText(data)
        below.TextColor3=full and rose or muted
        status.Text=Tree.count(s).."/"..Tree.maxRanks.." ranks"
        local payout=Tree.nextIncome(data)
        counters.Text=notice or (receipt and receipt.text)
            or ("+"..Money.short(payout).." cr  ·  "..(s.fused or 0).." fused")
        money.Text=crowns(data.balance).." crowns"
        refreshTree(s,selected,level,data.balance or 0)
        if selected==Hex.auction then
            local action,text=X.auctionAction(s,Player)
            local owned=action~="merchant"
            pick.Text=owned and "Auction House  ·  Unlocked" or "Auction House"
            effect.Text=owned and "Buy and list equipment" or "Included with Merchant"
            hint.Text=owned and "Grand Hall  ·  Auction counter" or "Requires Merchant"
            caption.Text=text
            caption.TextColor3=ivory
            buy.BackgroundColor3=UI.color.main
            return
        end
        local cost,lock=Tree.offer(s,selected)
        local rank=Tree.level(s,selected.id)
        local owned=level<=rank
        local skip=level>rank+1
        local ready=not skip and not owned and cost and not lock and Money.cmp(data.balance or 0,cost)>=0
        local total=#selected.cost
        pick.Text=selected.name..(total==1 and "" or " "..({"I","II","III"})[level]).."  ·  "..rank.."/"..total..(mobile and "" or " owned")
        effect.Text=selected.effect
        if selected.id=="luck" or selected.id=="quality" or selected.id=="relic" then
            effect.Text=slim and selected.effect:gsub(" odds$","").." / rank" or selected.effect.." per rank"
        elseif selected.id=="fusion" then
            effect.Text=Fusion.required(level).." copies  ·  Relic "..Fusion.required(level,7).."  ·  Divine "..Fusion.required(level,8)
        elseif selected.id=="bag" then
            local from,to=Tree.slots(level-1),Tree.slots(level)
            effect.Text=from.." → "..to.." slots  ·  +"..(to-from)
        elseif selected.id=="tempo" or selected.id=="rapid" or selected.id=="swift" then
            effect.Text=selected.effect.."   ·   "..string.format("%.2fs",Tree.delay(s)).." now"
        elseif selected.id=="alchemy" then
            local prior=(level-1)*selected.step
            effect.Text=(slim and "Duration " or "Potion duration ").."+"..prior.."% → +"..(prior+selected.step).."%"
        elseif selected.id=="auto" and owned then
            hint.Text=(short and notice) or (s.enabled and "Auto roll is running." or "Auto roll is off.")
            caption.Text=s.enabled and "Pause" or "Start auto"
            caption.TextColor3=ivory
            buy.BackgroundColor3=s.enabled and leather or UI.color.main
            return
        end
        if owned then
            hint.Text=total==1 and "Unlocked." or cost and (slim and "Choose the next rank." or "Choose the next rank to upgrade.") or "Fully upgraded."
        elseif skip then
            hint.Text="Needs "..selected.name.." "..({"I","II"})[level-1].."  ·  "..crowns(selected.cost[level]).." cr"
        elseif lock then
            hint.Text="Needs "..tostring(lock).."  ·  "..crowns(selected.cost[level]).." cr"
        else
            hint.Text=Money.cmp(data.balance or 0,cost)<0 and shortage(cost)
                or (selected.id=="auto" and "Buy once. Start and pause freely." or total==1 and "Permanent unlock." or "Buy this rank with crowns.")
        end
        if short and ready then hint.Text=slim and (crowns(data.balance).." cr available") or (money.Text.." available") end
        if short and notice then hint.Text=notice end
        caption.Text=owned and (total==1 and "Unlocked" or cost and "Next rank" or "Max rank") or (skip or lock) and "Locked"
            or ((mobile and (actionWidth-6)*pixels<130) and "Buy\n" or "Buy · ")..crowns(cost).." cr"
        buy.BackgroundColor3=ready and UI.color.main or leather
        caption.TextColor3=(ready or owned and cost) and ivory or not (owned or skip or lock) and rose or muted
    end
    if not Player then
        render() showTime() centerSelection()
        return
    end
    local sync=event.Event:Connect(function(nextState)
        if not sf.Parent then return end
        data=nextState render() showTime()
    end)
    local wallet=Player:GetAttributeChangedSignal("Crowns"):Connect(function()
        if sf.Parent then data.balance=Player:GetAttribute("Crowns") or data.balance render() end
    end)
    sf.Destroying:Once(function() sync:Disconnect() wallet:Disconnect() end)
    render() showTime() centerSelection()
    bind(sf,showTime)
end
return X