-- © 2026 Naranxia • Naraige. Equipment index and future roll preferences.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Art=require(RP.RPGuideArt)
local Items=require(RP.RPItems)
local Rules=require(RP.RPAutoSell)
local A=require(RP.RPAlbumUI)
local book=Items.collectionBook
local hex=Color3.fromHex
local ivory,gold,muted=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1")
local UI=require(RP.RPRobloxUI)
local mint,rose=UI.color.ok,UI.color.bad
local surface,hover=hex("363841"),hex("4A4C55")
local Index={}
Index.__index=Index
local catalogue={}
for _,it in Items.LIST do
    if it.uv then table.insert(catalogue,it) end
end

local function prefs(self)
    local profile=self.read()
    return profile.settings and profile.settings.autoSell
end

function Index.new(send,read,notify)
    return setmetatable({send=send,read=read,notify=notify,queue={}},Index)
end
function Index:refresh()
    if self.render then self.render() end
    if self.repaintBag then self.repaintBag() end
end

function Index:pending(it)
    for _,cmd in self.queue do
        if cmd.kind=="paused" or (cmd.id and cmd.id==it.id) or cmd.tier==it.tier
            or (not it.id and cmd.id and Items.byId[cmd.id].tier==it.tier) then return true end
    end
    return false
end
function Index:rules()
    local rules=Rules.normalize(prefs(self))
    for _,cmd in self.queue do rules=Rules.change(rules,cmd) end
    return rules
end

-- Replay the remaining explicit commands on each authoritative reply.
-- Do not send one full profile (or prices, inventory or counts) per tap.
function Index:submit(cmd)
    if not Rules.valid(cmd) or not prefs(self) then return end
    local protect=cmd.kind=="paused" and cmd.on
    if protect then
        -- A pause should only wait for the in-flight request.
        for i=#self.queue,2,-1 do
            if self.queue[i].kind==cmd.kind then table.remove(self.queue,i) end
        end
        table.insert(self.queue,math.min(2,#self.queue+1),cmd)
    elseif cmd.kind~="paused" and not cmd.on then
        -- A KEEP must not wait behind unrelated new sales. A whole-tier
        -- choice supersedes pending exceptions. A single-item exception
        -- still has to follow its last pending tier rule.
        local tier=cmd.tier or Items.byId[cmd.id].tier
        local pos=2
        for i=#self.queue,2,-1 do
            local earlier=self.queue[i]
            if (cmd.id and earlier.id==cmd.id) or (cmd.tier and (earlier.tier==tier
                or (earlier.id and Items.byId[earlier.id].tier==tier))) then
                table.remove(self.queue,i)
            end
        end
        for i=2,#self.queue do
            local earlier=self.queue[i]
            if (earlier.kind=="paused" and earlier.on) or earlier.tier==tier or not earlier.on then pos=i+1 end
        end
        table.insert(self.queue,math.min(pos,#self.queue+1),cmd)
    elseif #self.queue>=#catalogue+10 then
        self.saturated=true
        self:refresh()
        return
    else
        table.insert(self.queue,cmd)
    end
    self.error=nil
    self:refresh()
    if self.busy then return end
    self.busy=true
    task.spawn(function()
        while self.queue[1] do
            local request=self.queue[1]
            local response
            for attempt=1,3 do
                local waitFor=(self.nextAt or 0)-os.clock()
                if waitFor>0 then task.wait(waitFor) end
                self.nextAt=os.clock()+.10
                response=self.send("autoSell",request)
                if response.ok or (response.msg~="Slow down." and response.msg~="Please wait for your previous action."
                    and response.msg~="Completing trade...") then break end
                task.wait(.25*attempt)
            end
            if response.ok and type(response.autoSell)=="table" then
                local current=self.read()
                current.settings=current.settings or {}
                local rule=Rules.normalize(response.autoSell)
                if not prefs(self) or rule.rev>=prefs(self).rev then current.settings.autoSell=rule end
                table.remove(self.queue,1)
            else
                -- Drop pending opt-ins after a failure, never an explicit pause
                -- or a request to protect an item. Show the authoritative state.
                table.remove(self.queue,1)
                for i=#self.queue,1,-1 do
                    local later=self.queue[i]
                    local safe=if later.kind=="paused" then later.on else not later.on
                    if not safe then table.remove(self.queue,i) end
                end
                local keeping=if request.kind=="paused" then request.on else not request.on
                self.error=keeping and "Protection not confirmed. Check auto-sell before rolling."
                    or "Auto-sell changes failed. Check your rules."
                if self.notify then self.notify(self.error) end
            end
            self.saturated=false
            self:refresh()
        end
        self.busy=false
    end)
end

local function button(parent,name,x,y,w,h,body,fn)
    local b=Instance.new("TextButton")
    b.Name=name b.Position=K.U2(x,y) b.Size=K.U2(w,h)
    b.BorderSizePixel=0 b.BackgroundColor3=surface b.AutoButtonColor=false
    b.Text="" b.ClipsDescendants=false b.Selectable=true
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    local line=Instance.new("UIStroke")
    line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    line.Color=UI.color.line line.Transparency=1 line.Parent=b
    b.Parent=parent
    local label=body and Art.text(b,body,2,1,w-4,h-2,11.8,ivory) or nil
    if label then label.Name="Label" end
    local resting=surface
    local function over()
        if resting==surface then b.BackgroundColor3=hover end
        line.Transparency=game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
    end
    local function leave()
        b.BackgroundColor3=resting
        line.Transparency=1
    end
    b.MouseEnter:Connect(over) b.MouseLeave:Connect(leave)
    b.SelectionGained:Connect(over) b.SelectionLost:Connect(leave)
    local function click()
        if b.Parent and b.Active and b.Visible then fn(b) end
    end
    b.Activated:Connect(click)
    local function tint(fill,edge,colour)
        resting=fill
        b.BackgroundColor3=fill
        if label then label.TextColor3=colour or ivory end
    end
    return b,label,tint
end


-- Bag and collection controls share the same ordered queue.
function Index:bagButton(page,c,parent,it,x,w,h,usable,closed)
    if not Rules.valid({kind="item",id=it.id,on=true}) then return end
    local function selectRule()
        if not usable() or not prefs(self) then return end
        local on=not Rules.selected(self:rules(),it.id)
        if on and Items.saleLocked(self.read(),it.id) then
            if self.notify then self.notify("Unlock this stack before enabling auto-sell.") end
            return
        end
        self:submit({kind="item",id=it.id,on=on})
    end
    local b,label,tint=button(parent,"AutoSellStack",x,0,w,h,"",selectRule)
    b:SetAttribute("ItemKey",it.id)
    local function paint()
        if not b.Parent then return end
        local rules=self:rules()
        local picked=Rules.selected(rules,it.id)
        local locked=Items.saleLocked(self.read(),it.id)
        local pending=self:pending(it)
        local selling=picked and not (locked or rules.paused or pending)
        b:SetAttribute("AutoSell",picked)
        b:SetAttribute("SaleLocked",locked)
        b:SetAttribute("Selling",selling)
        b:SetAttribute("Pending",pending)
        label.Text=pending and "Saving…" or locked and (picked and "Sell locked" or "Locked")
            or picked and (rules.paused and "Paused" or "Auto SELL") or "Auto KEEP"
        tint(selling and hex("4A4C55") or surface,selling and gold or muted,picked and gold or ivory)
    end
    self.repaintBag=paint
    b.Destroying:Once(function() if self.repaintBag==paint then self.repaintBag=nil end end)
    paint()
    return b
end


-- Place whole families in the shortest column. A long lineage wraps inside
-- its own panel. Every model has its own independent and reachable button.
function Index.layout(c)
    local unit=math.max(c.pixels or 1,.5)
    local top=c.mobile and math.clamp(math.ceil(38/unit),27,47) or 25
    local gap=5
    local w=c.w-7
    local target=math.max(49,math.ceil(46/unit))
    local lanes=math.clamp(math.floor((w+gap)/math.max(215,4*target)),1,3)
    local width=(w+gap)/lanes-gap
    local cols=math.clamp(math.floor((width-6)/(target+3)),2,6)
    local side=math.floor((width-10-3*(cols-1))/cols)
    local pitch=side+3
    local heights=table.create(lanes,0)
    local groups={}
    for i,row in book.list do
        local lane=1
        for j=2,lanes do if heights[j]<heights[lane] then lane=j end end
        local rows=math.ceil(#row.members/cols)
        local h=25+rows*pitch
        groups[i]={row=row,x=(lane-1)*(width+gap),y=heights[lane],h=h,w=width}
        heights[lane]+=h+gap
    end
    return {top=top+gap,room=c.h-top-gap,groups=groups,cols=cols,lanes=lanes,
        side=side,pitch=pitch,canvas=math.max(table.unpack(heights))-gap}
end

-- What is sold on its own: the picture goes dark under a small red cross.
local function redCross(b,side)
    local mark=A.frame(b,"AutoSellCross",1,1,side-2,side-2,A.dark)
    mark.ZIndex=6
    mark.BackgroundTransparency=.38
    local size=math.min(18,side*.4)
    local sign=A.art(mark,"close",(side-2-size)*.5,(side-2-size)*.5,size,UI.color.alert)
    sign.Name="Sign"
    sign.ZIndex=7
    return mark
end

function Index:draw(page,c,state,view)
    local root=A.frame(page,"Collection",c.x,c.y,c.w,c.h)
    local size=Index.layout(c)
    local side=size.side
    local opts=state.codex or {}
    state.codex=opts
    local header=page:FindFirstChild("Title")
    local h=size.top-5
    local w=math.min(c.w*.29,103)
    local note=A.text(root,"",3,0,c.w-w-10,h,10.8,muted,A.left)
    note.Name="CollectionHint"
    local pause,pauseText=A.seal(root,"ToggleAutoSell",c.w-w,0,w,h,"",surface,function()
        if prefs(self) then self:submit({kind="paused",on=not self:rules().paused}) end
    end)
    local sf=A.scroll(root,"EquipmentGrid",0,size.top,c.w,size.room,size.canvas)
    local cards,groups={},{}
    local hoverId
    local function describe(rules)
        local it=Items.byId[hoverId]
        note.TextColor3=muted
        if self.error then
            note.Text=self.error note.TextColor3=rose
        elseif self.saturated then note.Text="Saving…"
        elseif not prefs(self) then note.Text="Loading…"
        elseif it then
            local locked=Items.protectedReward(it.id) or Items.saleLocked(self.read(),it.id)
            local selling=Rules.selected(rules,it.id)
            local mode=locked and "Locked" or selling and (rules.paused and "Paused" or "Auto-sell") or "Keep"
            note.Text=it.name.."  ·  "..mode
            note.TextColor3=locked and gold or selling and A.red or ivory
        elseif rules.paused then note.Text="Auto-sell paused" note.TextColor3=gold
        else note.Text="Tap gear to auto-sell future drops" end
    end
    local function choose(it)
        if not prefs(self) then return end
        local rules=self:rules()
        local on=not Rules.selected(rules,it.id)
        hoverId=it.id
        if Items.protectedReward(it.id) or (on and Items.saleLocked(self.read(),it.id)) then
            describe(rules)
            return
        end
        self:submit({kind="item",id=it.id,on=on})
    end
    for _,group in size.groups do
        local row=group.row
        local holder=A.frame(sf,"Set_"..row.id,group.x,group.y,group.w,group.h,A.panel)
        local caption=A.text(holder,row.name,7,0,group.w-80,21,11.6,ivory,A.left)
        local counter=A.text(holder,"",group.w-75,0,68,21,10,mint,A.right)
        local rule=A.frame(holder,"Progress",5,group.h-2,group.w-10,1,mint)
        groups[row.id]={card=holder,counter=counter,caption=caption,rule=rule,width=group.w-10}
        for j,id in row.members do
            local it=Items.byId[id]
            local x=5+(j-1)%size.cols*size.pitch
            local y=21+math.floor((j-1)/size.cols)*size.pitch
            local b=A.button(holder,"Gear_"..id,x,y,side,side,A.dark,function() choose(it) end)
            b:SetAttribute("ItemKey",id)
            local function enter() hoverId=id describe(self:rules()) end
            local function leave()
                if hoverId==id then hoverId=nil describe(self:rules()) end
            end
            b.MouseEnter:Connect(enter) b.MouseLeave:Connect(leave)
            b.SelectionGained:Connect(enter) b.SelectionLost:Connect(leave)
            local trim=A.frame(b,"Rarity",3,side-3.5,side-6,1.9,A.rarity(it))
            trim.ZIndex=3
            local art=A.frame(b,"Picture",0,0,side,side)
            local lock=A.frame(b,"Protected",side-15,1,14,14)
            lock.ZIndex=5
            local mark=A.text(b,"✓",1,0,13,13,11,mint)
            mark.Name="Found" mark.ZIndex=5
            local missing=A.frame(b,"Undiscovered",1,1,side-2,side-2,A.dark)
            missing.ZIndex=4 missing.BackgroundTransparency=.52
            local cross=redCross(b,side)
            cards[id]={it=it,button=b,picture=art,lock=lock,check=mark,veil=missing,cross=cross,top=group.y+y}
        end
    end
    local function visibleIcons()
        if not sf.Parent then return end
        local scale=sf.AbsoluteSize.Y/math.max(1,size.room)
        if scale<=0 then scale=c.pixels or 1 end
        local y=sf.CanvasPosition.Y/scale
        for _,card in cards do
            if card.loaded or card.top+side<y-side or card.top>y+size.room+side then continue end
            card.loaded=true
            view(card.picture,2,1,side-4,side-5,card.it,tostring(card.it.tier*3))
        end
    end
    local function render()
        if not root.Parent then return end
        local p=self.read()
        local rules=self:rules()
        local known=p.settings and p.settings.knownGear or {}
        local points,count=book.bonus(known)
        if header then header.Text="Collections  ·  "..count.."/"..#book.list.."  ·  +"..points.."% Luck" end
        pause.BackgroundColor3=rules.paused and hex("4A4C55") or A.violet
        pauseText.Text=rules.paused and "Resume" or "Pause sales"
        pauseText.TextColor3=rules.paused and gold or muted
        describe(rules)
        for _,row in book.list do
            local g=groups[row.id]
            local n=book.progress(known,row)
            local done=n==#row.members
            g.counter.Text=n.."/"..#row.members..(done and " ✓" or "")
            g.counter.TextColor3=done and mint or gold
            g.rule.Size=K.U2(g.width*n/#row.members,1)
            g.rule.BackgroundColor3=done and mint or gold
        end
        for id,card in cards do
            local b=card.button
            local locked=Items.protectedReward(id) or Items.saleLocked(p,id)
            local sell=Rules.selected(rules,id)
            local found=known[id]==true
            local pending=self:pending(card.it)
            b:SetAttribute("Found",found)
            b:SetAttribute("AutoSell",sell)
            b:SetAttribute("SaleLocked",locked)
            b:SetAttribute("Pending",pending)
            if locked and not card.lock:FindFirstChildWhichIsA("GuiObject") then
                A.art(card.lock,"padlock",0,0,14,gold)
            end
            card.lock.Visible=locked
            card.cross.Visible=sell
            card.veil.Visible=not found
            card.check.Visible=found
            b.BackgroundColor3=found and A.violet or A.dark
            card.cross.Sign.ImageTransparency=(locked or rules.paused) and .6 or pending and .35 or 0
        end
        visibleIcons()
    end
    self.render=render
    root.Destroying:Once(function() if self.render==render then self.render=nil end end)
    local function bound() return math.max(0,sf.AbsoluteCanvasSize.Y-sf.AbsoluteSize.Y) end
    local started=false
    sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        if started and bound()>0 then opts.fraction=math.clamp(sf.CanvasPosition.Y/bound(),0,1) end
        visibleIcons()
    end)
    sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(visibleIcons)
    render()
    task.defer(function()
        if not sf.Parent then return end
        sf.CanvasPosition=Vector2.new(0,(opts.fraction or 0)*bound())
        started=true
        visibleIcons()
    end)
end
return Index
