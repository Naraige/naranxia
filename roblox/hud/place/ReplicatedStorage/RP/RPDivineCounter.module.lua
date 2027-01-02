-- Opening the counter is free. Auto sends one normal, server-priced roll
-- at a time, and only while this particular counter is still on screen.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local I=require(RP.RPItems)
local Residents=require(RP.RPResidents)
local Art=require(RP.RPGuideArt)
local Money=require(script.Parent.RPRollTree).money
local V=require(RP.RPVector)
local Sprites=require(RP.RPItemSprites)
local guiService=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local rule=Residents.divineRoll
local here=Residents.list.divine[3].Position
local hex=Color3.fromHex
local ivory,gold,muted=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1")
local Counter={}

local function button(p,name,x,y,w,h,body,fill,ink)
    local b=Instance.new("TextButton")
    b.Name,b.Text=name,""
    b.Size,b.Position=K.U2(w,h),K.U2(x,y)
    b.BackgroundColor3,b.BorderSizePixel=fill,0
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,10)
    local label=Art.text(b,body,4,0,w-8,h,14,ink)
    label.Name="Label"
    b.Parent=p
    return b,label
end

-- A resize may replace the whole page while InvokeServer is waiting.
-- Keep the spending lock across mounts, but never start Auto on a new one.
local inFlight=false
local ready=0

local function winner(items)
    if type(items)=="table" then
        for _,ids in {I.seraphSet,I.zenithSet} do
            if table.find(items,ids[1]) then return I.byId[ids[1]].name end
        end
    end
    return nil
end

local function winMessage(result)
    -- Classify the original prize even when every piece was sold.
    local name=winner(result.items)
    if result.sold and Money.cmp(result.sold,0)>0 then
        local pieces=""
        if type(result.soldCount)=="number" and type(result.items)=="table" and #result.items>0 then
            pieces=result.soldCount.."/"..#result.items.." "
        end
        local reason=result.kept=="locked" and " · Stack locked"
            or result.kept=="paused" and " · Sales paused" or ""
        return (name or "Set").." · Sold "..pieces.."+"..Money.short(result.sold).." cr"..reason
    end
    if result.kept=="locked" then return (name or "Set").." kept · Stack locked" end
    if result.kept=="paused" then return (name or "Set").." kept · Sales paused" end
    return name and (name.." set won!") or "Set won!"
end

function Counter.mount(page,c,player,view,ask,close)
    local w,h=c.w,c.h
    local body=K.box(page,c.x,c.y,w,h)
    body.Name="DivineCounter"
    local tap=c.touch and math.clamp(math.ceil(44/c.pixels),34,55) or 32
    local row=math.clamp((h-tap)*.115,14,20)
    local shelf=h-tap-row*2-11
    local half=(w-6)*.5
    local split=math.floor(w*.45)
    V.draw(body,"coin",1,1,row-2,gold)
    local balance=Art.text(body,"",row+2,0,split-row-4,row,12,gold,Enum.TextXAlignment.Left)
    balance.Name="Balance"
    Art.text(body,rule.priceText,split,0,w-split,row,12.5,ivory,Enum.TextXAlignment.Right).Name="Price"

    -- One shared draw. Cards describe the two complete prizes, without
    -- selectable controls or independent purchase actions.
    local function preview(tile,id,x,y,width,height)
        local item=I.byId[id]
        local holder=Sprites.icon(tile,item,player,K.U2(x,y),K.U2(width,height),function(parent,edge)
            local side=edge/K.Z
            view(parent,0,0,side,side,item,"24",false)
        end)
        holder.Name="Preview_"..id
    end
    local function card(x,ids,tone,accent)
        local tile=Art.panel(body,x,row+2,half,shelf,tone,5)
        tile.Name="Set_"..ids[1]
        -- On a short landscape screen, keep the suit and odds together at
        -- the left. Stacked weapon rows leave both kit names readable.
        if shelf<78 and half>shelf*2 then
            local column=math.floor(half*.37)
            local heading=math.clamp(shelf*.21,11,15)
            local slot=(shelf-3)/(#ids-1)
            Art.text(tile,I.byId[ids[1]].name,1,1,column-2,heading,11.5,ivory).Name="SetName"
            Art.text(tile,rule.winText,1,1+heading,column-2,heading,11.5,accent).Name="WinOdds"
            preview(tile,ids[1],1,2+heading*2,column-2,shelf-4-heading*2)
            K.R(tile,column,3,.6,shelf-6,accent,.65)
            for i=2,#ids do
                local item=I.byId[ids[i]]
                local side=math.min(slot-2,(half-column)*.31)
                local y=1.5+(i-2)*slot
                preview(tile,item.id,column+2,y,side,slot)
                -- The card already names Zenith Knight. On short phones
                -- leave two full lines for the weapon and shared shield.
                local label=item.name
                if #ids==3 and half<210 then label=label:gsub("^Zenith ","") end
                label=label:gsub(" & ","\n& ")
                Art.text(tile,label,column+side+3,y,half-column-side-5,slot,12.5,ivory).Name="Name_"..item.id
            end
            return
        end
        local head=math.clamp(shelf*.17,14,21)
        local pill=math.clamp(half*.29,42,52)
        Art.text(tile,I.byId[ids[1]].name,5,0,half-pill-11,head,13,ivory,Enum.TextXAlignment.Left).Name="SetName"
        local badge=Art.panel(tile,half-pill-3,1,pill,head-2,hex("1C1D21"),4)
        Art.text(badge,rule.winText,1,0,pill-2,head-2,11.7,accent).Name="WinOdds"
        K.R(tile,4,head,half-8,.5,hex("D0D9FB"),.14)
        local line=math.clamp(shelf*.115,11,15)
        local captions=shelf-2-line*(#ids-1)
        local top=head+2
        local room=captions-top-1
        local span=half-6
        -- Tall phones have enough height for a large suit and a separate
        -- column of weapons. Short windows use the whole row side by side.
        if #ids==3 and room>span*.61 then
            local large=span*.56
            preview(tile,ids[1],3,top,large,room)
            for i=2,3 do
                preview(tile,ids[i],4+large,top+(i-2)*(room+1)*.5,span-large-1,(room-1)*.5)
            end
        else
            local stride=span/#ids
            for i,id in ids do
                preview(tile,id,3+(i-1)*stride,top,stride-1,room)
            end
        end
        for i=2,#ids do
            local item=I.byId[ids[i]]
            Art.text(tile,item.name,2,captions+(i-2)*line,half-4,line,11.3,ivory).Name="Name_"..item.id
        end
    end
    card(0,I.seraphSet,hex("27292F"),gold)
    card(half+6,I.zenithSet,hex("27292F"),gold)
    local y=row+shelf+3
    local oddsW=math.min(113,w*.36)
    Art.text(body,"Nothing "..rule.loseText,1,y,oddsW,row,11.5,muted,Enum.TextXAlignment.Left).Name="Odds"
    local status=Art.text(body,"",oddsW+4,y,w-oddsW-5,row,11.5,gold,Enum.TextXAlignment.Right)
    status.Name="Result"
    local track=Art.panel(body,0,h-tap-5,w,2,hex("363841"),1)
    local fill=Art.panel(track,0,0,w,2,gold,1)
    fill.Visible=false
    local roll,caption=button(body,"Roll",0,h-tap,half,tap,"Roll",hex("335FFF"),ivory)
    local toggle,autoCaption=button(body,"Auto",half+6,h-tap,half,tap,"Auto",hex("363841"),ivory)
    toggle.NextSelectionLeft,roll.NextSelectionRight=roll,toggle
    roll.NextSelectionUp,toggle.NextSelectionUp=page.Close,page.Close
    page.Close.NextSelectionDown=roll

    if input.PreferredInput==Enum.PreferredInput.Gamepad then guiService.SelectedObject=roll end
    local screen=page:FindFirstAncestorOfClass("ScreenGui")
    local character=player.Character
    local focused,auto=true,false
    -- Re-evaluate the exact balance only when it changes, not on each
    -- refresh of the countdown and progress bar.
    local funded=false
    local function setFunds(amount)
        funded=Money.cmp(amount,rule.cost)>=0
        balance.Text=Money.short(amount).." crowns"
    end
    setFunds(player:GetAttribute("Crowns") or 0)
    local count=0
    local message=""
    local outcome
    local function present()
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local human=character and character:FindFirstChildOfClass("Humanoid")
        return body.Parent and page.Parent and body.Visible and page.Visible and screen and screen.Enabled
            and page:IsDescendantOf(screen) and character==player.Character and human and human.Health>0
            and root and (root.Position-here).Magnitude<=rule.range and not character:GetAttribute("Downed")
            and not character:GetAttribute("Cuffed") and not character:GetAttribute("FallenAt")
            and not player:GetAttribute("Working") and not player:GetAttribute("Creating")
            and not player:GetAttribute("TourActive") and player:GetAttribute("MenuVisible")
    end
    local function remaining()
        return math.max(ready,player:GetAttribute("RollingUntil") or 0)-workspace:GetServerTimeNow()
    end
    local function paint()
        if not body.Parent then return end
        local left=remaining()
        local canRoll=funded and not inFlight and left<=0 and focused and not guiService.MenuIsOpen
        toggle.BackgroundColor3=auto and hex("C9353F") or hex("363841")
        autoCaption.Text=auto and "Stop" or "Auto"
        roll.BackgroundColor3=hex(canRoll and not auto and "335FFF" or "26335F")
        caption.Text=inFlight and "Rolling…" or left>0 and ("Roll  ·  "..math.ceil(left).."s") or "Roll"
        local feedback=message
        if not funded and outcome~="won" and outcome~="error" then
            feedback=outcome=="lost" and "No drop  ·  Not enough crowns" or "Not enough crowns"
        elseif outcome=="lost" then
            feedback="Roll "..count.."  ·  No drop"
        end
        status.Text=inFlight and "Rolling…" or feedback
        fill.Visible=left>0
        if left>0 then fill.Size=K.U2(w*math.clamp(1-left/rule.interval,0,1),2) end
    end
    local function submit()
        if inFlight or remaining()>0 or not focused or not present() or guiService.MenuIsOpen then return end
        if not funded then auto=false paint() return end
        inFlight=true
        paint()
        local ok,r=pcall(ask,"resident",{key="divine",cost=rule.cost})
        inFlight=false
        local amount=ok and type(r)=="table" and Money.parse(r.balance) or nil
        local valid=amount~=nil and r.ok and (r.roll=="won" or r.roll=="lost")
        if valid then ready=workspace:GetServerTimeNow()+rule.interval end
        if not body.Parent or not page.Parent then return end
        if amount~=nil then setFunds(amount) end
        if not valid then
            auto=false
            outcome="error"
            message=ok and type(r)=="table" and r.msg or "Try again later."
        else
            count+=1
            outcome=r.roll
            if outcome=="won" then
                auto=false
                message=winMessage(r)
            else
                if not funded then auto=false end
                message="No drop"
            end
        end
        paint()
    end
    roll.Activated:Connect(function()
        if not auto then submit() end
    end)
    toggle.Activated:Connect(function()
        if auto then
            auto=false
        elseif focused and not guiService.MenuIsOpen and present() and not inFlight and funded then
            auto=true
            submit()
        end
        paint()
    end)
    local function stop()
        auto=false
        paint()
    end
    local links={
        player:GetAttributeChangedSignal("Crowns"):Connect(function()
            setFunds(player:GetAttribute("Crowns") or 0)
            if not funded then auto=false end
            paint()
        end),
        input.WindowFocusReleased:Connect(function() focused=false stop() end),
        input.WindowFocused:Connect(function() focused=true paint() end),
        guiService.MenuOpened:Connect(stop),
    }
    body.Destroying:Once(function()
        auto=false
        for _,link in links do link:Disconnect() end
    end)
    paint()
    task.spawn(function()
        while page.Parent and body.Parent do
            if not present() then auto=false close() return end
            if not focused or guiService.MenuIsOpen or not funded then auto=false end
            if auto and not inFlight and remaining()<=0 then submit() end
            if not body.Parent then return end
            paint()
            task.wait(.1)
        end
    end)
end
return Counter
