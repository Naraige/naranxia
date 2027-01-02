-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Shared HUD controls for manual rolls and the upgrade tree. Only the server
-- owns the due time. Changing the HUD never starts a roll or resets its timer.
local RP=script.Parent
local K=require(game:GetService("ReplicatedStorage").NaranxiaUI)
local Guide=require(RP.RPGuideArt)
local Glyphs=require(RP.RPRollGlyphs)
local Tree=require(RP.RPRollTree)
local Money=Tree.money
local Reveal=require(RP.RPRollReveal)
local Run=game:GetService("RunService")
local Gui=game:GetService("GuiService")
local player=game:GetService("Players").LocalPlayer
local Actions={}
local UI=require(RP.RPRobloxUI)
local C=UI.color
local UIS=game:GetService("UserInputService")
local Items=require(RP.RPItems)
local snapshot,active,preview,lastResult
-- The rarity of the last drop, and when it fell. They outlive a new HUD.
local dropTier,droppedAt
-- The HUD can be rebuilt while a server request is still in flight.
local pending=false
local focused

-- Only the server knows the actual pool and luck at the time of the draw.
-- A later snapshot may already include a new buff or a different pool.
local function chanceText(chance)
    if type(chance)~="number" or not (chance>0 and chance<=1) then return nil end
    local denominator=math.round(1/chance)
    if denominator<math.huge then
        local groups=tostring(denominator):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
        return "≈1/"..groups
    end
end

local function syncVisuals()
    local hidden=player and player:GetAttribute("P_hideRolls")==true
    if hidden and preview then
        -- A protected drop still has a receipt. Its image must not
        -- reappear when the preference is turned off mid-receipt.
        if preview.receipt then
            preview.receiptOnly=true
        else
            preview=nil
        end
    end
    return hidden
end

function Actions.update(data,result)
    if not data or not data.rolls then return end
    local total=data.rolls.total or 0
    if snapshot and total<(snapshot.rolls.total or 0) then return end
    -- The request and its RollUpdate may arrive in either order. Never
    -- replay a stored gain on a state refresh.
    local previous=snapshot
    if not snapshot or total>(snapshot.rolls.total or 0) or (data.at or 0)>=(snapshot.at or 0) then
        snapshot=data
        if active then active.updateBadge() end
    end
    if snapshot.due and (not previous or not previous.due) then preview=nil end
    if result and result.drop and total~=lastResult then
        -- The die never covers itself with the item. A Mythic or better lights
        -- the edges of the whole screen instead (RPRareGlow).
        lastResult=total
        dropTier,droppedAt=result.drop.tier,os.clock()
    end
    syncVisuals()
    if active then active.refresh() end
end

-- A plain button. Its owner paints it and reads the attribute "Lit" (mouse or
-- gamepad on it). The white outline belongs to the gamepad.
local function plain(parent,name,w,h,radius)
    local button=Instance.new("TextButton")
    button.Name=name
    button.Text=""
    button.Size=K.U2(w,h)
    button.BorderSizePixel=0
    button.BackgroundColor3=C.page
    button.BackgroundTransparency=UI.glass
    button.AutoButtonColor=false
    button.Selectable=true
    button:SetAttribute("Illuminated",true)
    UI.round(button,radius)
    local ring=UI.line(button,C.text,1,2)
    ring.ZIndex=5
    local hovered,selected=false,false
    local function highlight()
        button:SetAttribute("Lit",hovered or selected)
        ring.Transparency=selected and UIS.PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
    end
    UI.hover(button,function(on) hovered=on highlight() end)
    button.SelectionGained:Connect(function() selected=true highlight() end)
    button.SelectionLost:Connect(function() selected=false highlight() end)
    button.Parent=parent
    return button
end

local function canUpgrade()
    if not snapshot or not snapshot.rolls then return false end
    local balance=(player and player:GetAttribute("Crowns")) or snapshot.balance or 0
    for _,node in Tree.nodes do
        local cost,lock=Tree.offer(snapshot.rolls,node)
        if cost and not lock and Money.cmp(balance,cost)>=0 then return true end
    end
    return false
end
local function clock()
    return workspace:GetServerTimeNow()
end
local function visible(o)
    if not o.Parent or o.AbsoluteSize.X<=0 or o.AbsoluteSize.Y<=0 then return false end
    while o do
        if o:IsA("GuiObject") and not o.Visible then return false end
        if o:IsA("ScreenGui") then return o.Enabled end
        o=o.Parent
    end
    return true
end
local function state()
    local d=snapshot
    if not d then return false,"…",nil end
    if d.reason=="Create character" then return true,"Create",nil end
    local auto=d.rolls.enabled==true
    local remaining=math.max(0,(d.due or 0)-clock())
    if auto then return true,"Pause",d.due and remaining or nil end
    if d.reason=="Bag full" or (d.size and d.size >= (d.capacity or Tree.capacity(d.rolls))) then
        return false,"Bag full",nil
    end
    if d.due and remaining>0 then return false,"Rolling",remaining end
    if d.reason=="Trading" then return false,"Trading",nil end
    if d.reason=="Loading faction" or d.reason=="Saving unavailable" or d.reason=="Leaving" then
        return false,"Wait",nil
    end
    return true,"Roll",nil
end

function Actions.mount(layer,gear,UW,UH,scale,touch,pad,rollClick,openUpgrades,itemView,phone)
    local hands=layer:FindFirstChild("QuickHands")
    -- One square for everything. The die rolls. The arrow on its right corner
    -- opens the upgrades; the sign on its left corner starts and stops the
    -- automatic rolls, and turns white while they are on.
    local h=touch and 36 or pad and 32 or 30
    local w,gap,bottom=h,5,6
    local CORNER=.42
    local x=(UW-w)*.5
    local bar=K.box(layer,touch and 0 or x,touch and 0 or UH-bottom-h,w,h)
    bar.Name="RollActions"
    bar.ClipsDescendants=false
    local roll=plain(bar,"Roll",h,h,12)
    local function corner(name)
        local b=plain(bar,name,h*CORNER,h*CORNER,UDim.new(.5,0))
        b.Active=true
        b.AnchorPoint=Vector2.new(.5,.5)
        b.BackgroundTransparency=0
        b.ZIndex=6
        UI.line(b)
        return b
    end
    local tree=corner("Upgrades")
    local again=corner("AutoRoll")
    again.Visible=false
    local resultBox=K.box(bar,0,0,w,h)
    resultBox.Name="RollResult"
    resultBox.Visible=false
    resultBox.Active=false
    resultBox.Selectable=false
    resultBox.BackgroundColor3=C.page
    resultBox.BackgroundTransparency=.06
    resultBox.ZIndex=4
    resultBox:SetAttribute("Illuminated",true)
    UI.round(resultBox,10)
    local resultEdge=Instance.new("UIStroke",resultBox)
    resultEdge.Thickness=1.5
    local slot=Instance.new("Frame")
    slot.Name="RollPreview"
    slot.Active=false
    slot.Selectable=false
    slot.Visible=false
    slot.BackgroundTransparency=1
    slot.Parent=resultBox
    local screen=layer:FindFirstAncestorWhichIsA("ScreenGui")
    local shown,won,captionPreview,action
    local generation=0
    local function icon(host,key)
        local holder=K.box(host,0,0,h,h)
        holder.Name=key
        holder.Active=false
        holder.Selectable=false
        holder.ZIndex=2
        return holder
    end
    local tile=icon(roll,"RollDie")
    tile.AnchorPoint=Vector2.new(.5,.5)
    tile.Position=UDim2.fromScale(.5,.48)
    tile.Size=UDim2.fromScale(.58,.58)
    local die=Glyphs.die(tile)
    -- A thin line at the foot of the die fills while a roll is on its way.
    local gauge=UI.panel(roll,"Gauge",0,0,0,3,UDim.new(.5,0),C.text,.75)
    gauge.AnchorPoint=Vector2.new(.5,1)
    gauge.Position=UDim2.new(.5,0,1,-6)
    gauge.Size=UDim2.new(.46,0,0,3)
    gauge.ZIndex=3
    gauge.Visible=false
    local charge=UI.panel(gauge,"Fill",0,0,0,3,UDim.new(.5,0),C.text,0)
    charge.ZIndex=3
    -- The case of the die wears the colour of the last drop: the line itself,
    -- and a dark one inside that keeps it apart from the blue button.
    local seam=UI.line(roll,C.page,1,1.5)
    seam.Name="DropSeam"
    local edge=UI.line(roll,C.text,1,3)
    edge.Name="DropEdge"
    edge.BorderStrokePosition=Enum.BorderStrokePosition.Outer
    local mood
    local function dress(ready,label,progress,lit)
        local key=label.."/"..tostring(ready).."/"..tostring(lit)
        if mood~=key then
            mood=key
            local rolling=label=="Rolling" or label=="…"
            roll.BackgroundColor3=ready and (lit and C.over or C.main) or rolling and C.dim or C.raised
            roll.BackgroundTransparency=(ready or rolling) and 0 or .06
            die:tint(ready and C.text or rolling and C.soft or label=="Bag full" and C.bad or C.faint)
        end
        gauge.Visible=progress~=nil
        if progress then charge.Size=UDim2.fromScale(progress,1) end
    end
    local function sign(b,draw)
        local host=icon(b,"Sign")
        host.ZIndex=7
        host.AnchorPoint=Vector2.new(.5,.5)
        host.Position=UDim2.fromScale(.5,.5)
        host.Size=UDim2.fromScale(.62,.62)
        local face=draw(host)
        face.ZIndex=7
        return face
    end
    sign(tree,Glyphs.upgrades)
    local arrows=sign(again,Glyphs.auto)
    -- What a click does, for the mouse only. The die alone needs no word.
    local function explain(b,side,text)
        local tip
        local function show()
            local caption=b:GetAttribute("Lit") and b.Visible and text() or nil
            if not caption then if tip then tip.Visible=false end return end
            if not tip then tip=UI.tip(b,caption,side) end
            tip.Caption.Text=caption
            tip.Visible=true
        end
        if not touch then b:GetAttributeChangedSignal("Lit"):Connect(show) end
        return show
    end
    local words={Pause="Stop auto",["Bag full"]="Bag full",Create="Create your character",Trading="Trading",Wait="Wait"}
    local explainDie=explain(roll,"left",function() return words[action] end)
    explain(tree,"right",function() return "Upgrades" end)
    local running=false
    local explainAuto=explain(again,"left",function() return running and "Stop auto" or "Start auto" end)
    local function corners()
        tree.BackgroundColor3=tree:GetAttribute("Lit") and C.press or C.page
        local lit=again:GetAttribute("Lit")==true
        again.BackgroundColor3=running and (lit and C.soft or C.text) or lit and C.press or C.page
        arrows.ImageColor3=running and C.page or C.text
    end
    for _,b in {tree,again} do b:GetAttributeChangedSignal("Lit"):Connect(corners) end
    local badge=Instance.new("TextLabel")
    badge.Name="UpgradeAvailable"
    badge.Text=""
    badge.BorderSizePixel=0
    badge.BackgroundColor3=C.alert
    badge.Size=UDim2.fromScale(.36,.36)
    badge.AnchorPoint=Vector2.new(.5,.5)
    badge.Position=UDim2.fromScale(.88,.12)
    badge.ZIndex=8
    badge.Active=false
    badge.Selectable=false
    badge.Visible=false
    Instance.new("UICorner",badge).CornerRadius=UDim.new(.5,0)
    local ring=Instance.new("UIStroke")
    ring.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    ring.Color=C.page
    ring.Thickness=2
    ring.Parent=badge
    badge.Parent=tree
    local receipt=Guide.text(resultBox,"",1,0,w-2,1,9.6,C.text)
    receipt.Name="RollReceipt"
    receipt.Visible=false
    roll.Size=UDim2.fromScale(1,1)
    roll.NextSelectionUp=tree
    roll.NextSelectionLeft=again
    tree.NextSelectionDown=roll
    tree.NextSelectionLeft=roll
    again.NextSelectionDown=roll
    again.NextSelectionRight=roll
    local first=hands and hands:FindFirstChild("SelectMelee",true)
    local second=hands and hands:FindFirstChild("SelectRanged",true)
    if hands then
        roll.NextSelectionDown=first or second
        if first then first.NextSelectionUp=roll end
        if second then second.NextSelectionUp=roll end
    end
    local links={}
    local current={}
    function current.updateBadge()
        badge.Visible=canUpgrade()
    end
    active=current
    current.updateBadge()
    if player then
        table.insert(links,player:GetAttributeChangedSignal("Crowns"):Connect(current.updateBadge))
    end
    if pad then
        -- Destruction can clear SelectedObject before the replacement exists.
        -- Save names only, and never move focus away from an open menu.
        local buttons={Roll=roll,Upgrades=tree,SelectMelee=first,SelectRanged=second}
        local restore=buttons[focused]
        local function remember()
            if active~=current or not bar.Parent or not layer.Parent then return end
            local selected=Gui.SelectedObject
            focused=selected and buttons[selected.Name]==selected and selected.Name or nil
        end
        table.insert(links,Gui:GetPropertyChangedSignal("SelectedObject"):Connect(function()
            if Gui.SelectedObject then remember() else task.defer(remember) end
        end))
        task.defer(function()
            if active~=current or not bar.Parent or not layer.Parent then return end
            if restore and not Gui.SelectedObject and not Gui.MenuIsOpen and visible(restore) and restore.Selectable then
                Gui.SelectedObject=restore
            end
            remember()
        end)
    else
        focused=nil
    end
    local function inset(value)
        if touch then return end -- QuickHands owns the lower inset on touch.
        if player and player:GetAttribute("HandsInset")~=value then player:SetAttribute("HandsInset",value) end
    end
    local blockers={}
    local rowHeight=h
    local function fit(y0)
        local unit=2*scale
        local margin=phone and math.ceil((phone.w<418 and 110 or 116)/unit) or touch and math.ceil(89/unit) or 4
        local left,right=margin,UW-margin
        local origin=layer.AbsolutePosition
        for o in blockers do
            if not visible(o) then continue end
            local a=(o.AbsolutePosition-origin)/unit
            local b=a+o.AbsoluteSize/unit
            if b.Y<=y0-1 or a.Y>=y0+rowHeight+3 then continue end
            if o.Name=="Location" then return end
            if a.X+b.X<=UW then
                left=math.max(left,math.ceil(b.X)+3)
            else
                right=math.min(right,math.floor(a.X)-3)
            end
        end
        local width=rowHeight
        if right-left<width then return end
        return math.clamp((UW-width)*.5,left,right-width),width
    end
    local function reserve()
        if touch then return end
        local top=hands and hands.Parent and hands.Visible and hands.Position.Y.Offset/2
        if bar.Visible then
            local above=resultBox.Visible and math.min(0,resultBox.Position.Y.Offset/2) or 0
            top=bar.Position.Y.Offset/2+math.min(above,-math.ceil(rowHeight*CORNER*.4))
        end
        inset(top and math.ceil((UH-top+4)*scale*2) or 0)
    end
    local function captions()
        captionPreview=preview
        local note=preview and preview.receipt
        if not note and won and slot.Visible and preview and not preview.receiptOnly
            and not slot:FindFirstChild("RolledItem") then note=preview.odds end
        local picture=slot.Visible
        resultBox.Visible=picture or note~=nil
        if not resultBox.Visible then reserve() return end
        -- The touch square has its own UIScale. Receipts are children of
        -- that square, so the viewport and each blocker need the same unit.
        local fit=touch and bar:FindFirstChild("PhoneFit")
        local ratio=fit and fit.Scale or 1
        local unit=2*scale*ratio
        local width=bar.Size.X.Offset*.5
        local details=note and math.clamp(math.ceil(76/unit),32,70) or 0
        local iconWidth=picture and rowHeight or 0
        local maxX,maxY=UW/ratio,UH/ratio
        local rw=math.min(maxX-8,iconWidth+details)
        local rh=picture and rowHeight or math.min(rowHeight,math.ceil(26/unit))
        -- The signs on the corners reach a little over the square.
        local over=math.ceil(rowHeight*CORNER*.4)
        local gap=gap+over
        local rx=(width-rw)*.5
        local ry=-rh-4-over
        local pos=bar.Position
        local bx,by=pos.X.Offset/2,pos.Y.Offset/2
        if touch then
            local relative=(bar.AbsolutePosition-layer.AbsolutePosition)/unit
            bx,by=relative.X,relative.Y
        end
        -- Leave both touch corners and the quest notification band clear.
        -- Keep the actual reward beside the die when space permits.
        local function clear(x,y)
            local left,top=bx+x,by+y
            if left<2 or left+rw>maxX-2 or top<2 or top+rh>maxY then return false end
            if x<width+2 and x+rw> -2 and y<rowHeight+2 and y+rh> -2 then return false end
            if touch and top+rh>maxY-115/unit and (left<114/unit or left+rw>maxX-110/unit) then return false end
            for other in blockers do
                if not visible(other) then continue end
                local a=(other.AbsolutePosition-layer.AbsolutePosition)/unit
                local b=a+other.AbsoluteSize/unit
                if a.X<left+rw+1 and b.X>left-1 and a.Y<top+rh+1 and b.Y>top-1 then return false end
            end
            return true
        end
        local y=(rowHeight-rh)*.5
        if clear(width+gap,y) then
            rx,ry=width+gap,y
        elseif not clear(rx,ry) then
            local higher=math.min(ry,maxY-by-rh-math.ceil(117/unit))
            local middle=(maxX-rw)*.5-bx
            if clear(middle,higher) then rx,ry=middle,higher
            elseif clear(width+gap,ry) then rx,ry=width+gap,ry
            elseif clear(-rw-gap,y) then rx,ry=-rw-gap,y
            elseif clear(width-rw,ry) then rx=width-rw
            elseif clear(0,ry) then rx=0
            elseif touch and clear(width+gap,rowHeight+gap) then rx,ry=width+gap,rowHeight+gap
            else
                -- An open chat may leave only the strip between the sticks.
                local pad=touch and math.ceil(114/unit) or 2
                local room=math.max(1,maxX-2*pad)
                rw=math.min(rw,room)
                iconWidth=math.min(iconWidth,note and math.floor(rw*.38) or rw)
                rx=(maxX-rw)*.5-bx
                if not clear(rx,ry) then
                    if clear(rx,higher) then ry=higher
                    elseif touch then
                        -- Search the central strip before giving up a crowded
                        -- receipt. Never cover the die or another button.
                        local found=false
                        for top=2,maxY-rh-2,4 do
                            if clear(rx,top-by) then ry=top-by found=true break end
                        end
                        if not found then resultBox.Visible=false return end
                    end
                end
            end
        end
        resultBox.Size=K.U2(rw,rh)
        resultBox.Position=K.U2(rx,ry)
        -- The black rarity opens a black box.
        local black=won and preview and preview.item and Items.fill[preview.item.tier]
        resultBox.BackgroundColor3=black and Color3.fromHex(black) or C.page
        resultEdge.Color=won and preview and preview.tint or C.line
        resultEdge.Transparency=won and preview and preview.tint and 0 or UI.hair
        local size=math.max(1,iconWidth-4)
        slot.Size=K.U2(size,size)
        slot.Position=K.U2(2,(rh-size)*.5)
        receipt.Visible=note~=nil
        receipt.Text=note or ""
        receipt.Position=K.U2(iconWidth+1,1)
        receipt.Size=K.U2(math.max(1,rw-iconWidth-3),math.max(1,rh-2))
        reserve()
    end
    local function arrange()
        local width=bar.Size.X.Offset*.5
        local x=(width-rowHeight)*.5
        roll.Position=K.U2(x,0)
        roll.Size=K.U2(rowHeight,rowHeight)
        local side=rowHeight*(touch and CORNER+.06 or CORNER)
        for _,b in {tree,again} do b.Size=K.U2(side,side) end
        tree.Position=K.U2(x+rowHeight*.95,rowHeight*.05)
        again.Position=K.U2(x+rowHeight*.05,rowHeight*.05)
    end
    if touch then
        table.insert(links,bar:GetPropertyChangedSignal("Size"):Connect(arrange))
        arrange()
    end
    local function place()
        if active~=current or not bar.Parent then return end
        if touch then captions() return end
        local top=hands and hands.Parent and hands.Visible and hands.Position.Y.Offset/2
        local baseline=top and top-4 or UH-bottom
        local y0=baseline-h
        rowHeight=h
        local bx,width=fit(y0)
        if not bx then
            -- A tall Roblox topbar plus chat can shift the quest buttons
            -- beside the tracker. Use the gap above the weapon slots.
            rowHeight=math.min(h,math.ceil(36/(2*scale)))
            local compactY=baseline+2-rowHeight
            bx,width=fit(compactY)
            if bx then
                y0=compactY
            else
                -- A short landscape HUD can have room just above Menu and
                -- Emotes, even when that row starts in the upper third.
                local firstY=UH*.33
                local best=-math.huge
                for o in blockers do
                    if not visible(o) then continue end
                    local higher=math.floor((o.AbsolutePosition.Y-layer.AbsolutePosition.Y)/(2*scale))-rowHeight-3
                    if higher>=baseline-h or higher<firstY or higher<=best then continue end
                    local px,pw=fit(higher)
                    if px then bx,width,y0,best=px,pw,higher,higher end
                end
                if not bx then rowHeight=h end
            end
        end
        bx,width=bx or x,width or w
        bar.Position=K.U2(bx,y0)
        bar.Size=K.U2(width,rowHeight)
        arrange()
        captions()
    end
    -- Rebuild subscriptions only when controls are added, removed or replaced.
    -- Movement and visibility changes only queue one positioning pass.
    local layoutLinks={}
    local function clearLayout()
        for _,connection in layoutLinks do connection:Disconnect() end
        table.clear(layoutLinks)
        table.clear(blockers)
    end
    local scheduled,dirty=false,false
    local observeLayout
    local function queue()
        if scheduled or active~=current then return end
        scheduled=true
        task.defer(function()
            scheduled=false
            if active~=current or not bar.Parent then return end
            if dirty then
                dirty=false
                clearLayout()
                observeLayout()
            end
            place()
        end)
    end
    local function rescan()
        dirty=true
        queue()
    end
    local function watch(signal,fn)
        table.insert(layoutLinks,signal:Connect(fn))
    end
    local function follow(parent,name)
        if not parent then return end
        local function changed(o)
            if o.Name==name then rescan() end
        end
        watch(parent.DescendantAdded,changed)
        watch(parent.DescendantRemoving,changed)
        return parent:FindFirstChild(name,true)
    end
    observeLayout=function()
        local tracked={}
        local function observe(obj)
            if not obj or not obj:IsA("GuiObject") or blockers[obj] then return end
            blockers[obj]=true
            watch(obj:GetPropertyChangedSignal("AbsolutePosition"),queue)
            watch(obj:GetPropertyChangedSignal("AbsoluteSize"),queue)
            local ancestor=obj
            while ancestor and not tracked[ancestor] do
                tracked[ancestor]=true
                if ancestor:IsA("ScreenGui") then
                    watch(ancestor:GetPropertyChangedSignal("Enabled"),queue)
                    break
                elseif ancestor:IsA("GuiObject") then
                    watch(ancestor:GetPropertyChangedSignal("Visible"),queue)
                end
                ancestor=ancestor.Parent
            end
        end
        local clock=layer:FindFirstChild("CrownClock")
        if clock then observe(clock:FindFirstChild("SkyCompass")) end
        for _,name in {"Location","CrownClock","Vitals","TrackedQuests","Menu","Sprint","HelmetToggle","ArmourVisibility","FoldShortcuts","PlayerList"} do
            observe(layer:FindFirstChild(name))
        end
        local dock=layer:FindFirstChild("Gestures")
        if dock then observe(dock:FindFirstChild("Emotes")) end
        local ui=player and player:FindFirstChildOfClass("PlayerGui")
        if not ui then return end
        local function changed(o)
            if o.Name=="RPRollEffects" or (touch and (o.Name=="RPFight" or o.Name=="TouchGui")) then rescan() end
        end
        watch(ui.ChildAdded,changed)
        watch(ui.ChildRemoved,changed)
        observe(follow(ui:FindFirstChild("RPRollEffects"),"RollEffects"))
        if not touch then return end
        observe(hands)
        watch(bar:GetPropertyChangedSignal("AbsolutePosition"),queue)
        watch(bar:GetPropertyChangedSignal("AbsoluteSize"),queue)
        observe(follow(ui:FindFirstChild("TouchGui"),"JumpButton"))
        local fight=ui:FindFirstChild("RPFight")
        if fight then
            local function changedPanel(o)
                if o:IsA("Frame") then rescan() end
            end
            watch(fight.ChildAdded,changedPanel)
            watch(fight.ChildRemoved,changedPanel)
            for _,control in fight:GetChildren() do
                if control:IsA("Frame") then
                    watch(control:GetPropertyChangedSignal("AnchorPoint"),rescan)
                    if control.AnchorPoint==Vector2.one then observe(control) end
                end
            end
        end
    end
    if UW<410 or touch then
        rescan()
        -- RPHud creates several of these children after the roll buttons.
        table.insert(links,layer.ChildAdded:Connect(rescan))
        table.insert(links,layer.ChildRemoved:Connect(rescan))
    end
    local function refresh()
        if active~=current or not bar.Parent or not bar.Visible then return end
        if screen and not screen.Enabled then return end
        local now=os.clock()
        if preview and not preview.started then preview.started=now end
        local item,awarded=Reveal.at(preview,preview and (now-preview.started) or 0)
        if not item then
            preview=nil
        elseif preview.receiptOnly then
            item,awarded=nil,nil
        end
        local changed=item~=shown or awarded~=won
        if changed then
            generation+=1
            local epoch,plan=generation,preview
            shown,won=item,awarded
            local ready=Reveal.render(slot,item,won,preview and preview.code,itemView)
            if generation~=epoch or preview~=plan or active~=current or not bar.Parent then return end
            if item and not ready then shown,won=nil,nil end
        end
        local ready,label,remaining=state()
        if pending then ready=false label="…" end
        if action~=label or changed or captionPreview~=preview then
            action=label
            captions()
            explainDie()
        end
        local period=snapshot and snapshot.period
        local progress=remaining and period and period>0 and math.clamp(1-remaining/period,0,1) or nil
        local automatic=snapshot and snapshot.rolls.enabled==true
        die:update(label=="Bag full")
        dress(ready,label,progress,roll:GetAttribute("Lit")==true)
        again.Visible=snapshot~=nil and label~="Create" and Tree.level(snapshot.rolls,"auto")>0
        if running~=automatic then
            running=automatic
            corners()
            explainAuto()
        end
    end
    local function visualsChanged()
        if active~=current or not bar.Parent then return end
        if syncVisuals() then
            -- Settings can hide the entire HUD. Invalidate pending renders
            -- even when refresh() would bail out before touching the slot.
            generation+=1
            shown,won=nil,nil
            Reveal.render(slot,nil)
            captions()
        end
        refresh()
    end
    -- At the end of a roll the die shakes through its faces, then lands on one
    -- with the drop. At rest it does not move.
    local resting,painted,turned,landed=true,nil,0,droppedAt
    local function animate()
        if active~=current or not bar.Parent or not bar.Visible or (screen and not screen.Enabled) then return end
        local hidden=player and player:GetAttribute("P_hideRolls")==true
        local still=player and player:GetAttribute("P_rm")==true
        local tier=dropTier or (snapshot and snapshot.latest and Items.byId[snapshot.latest.id] and Items.byId[snapshot.latest.id].tier)
        local look=hidden and 0 or tier or 0
        if painted~=look then
            painted=look
            edge.Transparency=look==0 and 1 or 0
            seam.Transparency=look==0 and 1 or 0
            if look>0 then edge.Color=Color3.fromHex(Items.tint[look]) end
        end
        local now=os.clock()
        if droppedAt and droppedAt~=landed then
            landed=droppedAt
            die:face((die.shown+math.random(0,4))%6+1)
        end
        local since=landed and now-landed or math.huge
        if since<.32 then
            local u=since/.32
            local back=(1-u)^2
            edge.Thickness=3+2.5*back
            if not still then die:pose(-40*back,1+.26*math.sin(math.pi*u)) end
            resting=false
            return
        end
        local due=snapshot and snapshot.due
        local period=snapshot and snapshot.period or 3
        local window=math.min(.8,period*.35)
        local left=due and due-clock() or nil
        if left and left<window and left>-.5 and not hidden then
            if now-turned>.085 then
                turned=now
                die:face((die.shown+math.random(0,4))%6+1)
            end
            if not still then
                local u=1-math.clamp(left/window,0,1)
                die:pose(math.sin(now*34)*(5+11*u),1+.07*math.sin(now*26)*u)
            end
            resting=false
        elseif not resting then
            resting=true
            edge.Thickness=3
            die:pose(0,1)
        end
    end
    current.refresh=refresh
    table.insert(links,roll:GetAttributeChangedSignal("Lit"):Connect(refresh))
    if player then
        for _,name in {"P_hideRolls","P_rm"} do
            table.insert(links,player:GetAttributeChangedSignal(name):Connect(visualsChanged))
        end
    end
    if screen then table.insert(links,screen:GetPropertyChangedSignal("Enabled"):Connect(refresh)) end
    roll.Activated:Connect(function()
        if active~=current or not bar.Parent or not bar.Visible or (screen and not screen.Enabled) then return end
        if pending or not state() then return end
        local pause=snapshot.rolls.enabled==true
        pending=true
        refresh()
        local ok,reason=pcall(rollClick,pause,snapshot.reason)
        pending=false
        if active then active.refresh() end
        if not ok then warn("[RollActions] Roll unavailable",reason) end
    end)
    again.Activated:Connect(function()
        if active~=current or pending or not bar.Visible or (screen and not screen.Enabled) then return end
        pending=true
        refresh()
        local on=snapshot.rolls.enabled==true
        local ok,why=pcall(rollClick,on,nil,not on)
        pending=false
        if active then active.refresh() end
        if not ok then warn("[RollActions] Auto unavailable",why) end
    end)
    tree.Activated:Connect(function()
        if active==current and bar.Parent and bar.Visible and (not screen or screen.Enabled) then openUpgrades() end
    end)
    if hands then
        -- QuickHands writes its own base inset when it appears or disappears.
        -- Reserve both rows after its visibility callback has finished.
        table.insert(links,hands:GetPropertyChangedSignal("Visible"):Connect(function() task.defer(place) end))
        table.insert(links,hands:GetPropertyChangedSignal("Position"):Connect(place))
        table.insert(links,hands.Destroying:Connect(function() task.defer(place) end))
    end
    bar:GetPropertyChangedSignal("Visible"):Connect(function() place() refresh() end)
    local elapsed=0
    table.insert(links,Run.Heartbeat:Connect(function(dt)
        animate()
        elapsed+=dt
        local due=snapshot and snapshot.due
        if elapsed<(due and 1/30 or .085) and not (due and action=="Rolling" and clock()>=due) then return end
        elapsed=0
        if preview or shown or (snapshot and snapshot.due) then refresh() end
    end))
    bar.Destroying:Once(function()
        clearLayout()
        for _,connection in links do connection:Disconnect() end
        if active==current then
            active=nil
            local top=hands and hands.Parent and hands.Visible and hands.Position.Y.Offset/2
            inset(top and math.ceil((UH-top+4)*scale*2) or 0)
        end
    end)
    place()
    visualsChanged()
    return bar
end

return table.freeze(Actions)
