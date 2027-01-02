-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Fusion in one look: pick an item on the left, turn the wheel for the amount,
-- press Fuse. Or fuse everything at once. The server checks every copy again.
local RP=script.Parent
local UIS=game:GetService("UserInputService")
local K=require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))
local Art=require(RP.RPGuideArt)
local Vector=require(RP.RPVector)
local Items=require(RP.RPItems)
local Fusion=require(RP.RPFusion)
local Showcase=require(RP.RPBagShowcase)
local UI=require(RP.RPRobloxUI)
local C=UI.color
local U,text=K.U2,Art.text
local hex=Color3.fromHex
local left=Enum.TextXAlignment.Left
local Panel={}
local active
local lastDone -- {id,count,at}: the last result, shown for a moment

local function tintOf(it) return hex(Items.tint[it.tier]) end
local function press(p,name,x,y,w,h,label,size,fn)
    local b=Instance.new("TextButton")
    b.Name=name b.Text="" b.BorderSizePixel=0
    b.Position,b.Size=U(x,y),U(w,h)
    b:SetAttribute("Illuminated",true)
    UI.round(b,8)
    b.Parent=p
    local tone=UI.states(b,C.raised,C.press)
    local l=text(b,label,3,0,w-6,h,size,C.text)
    l.Name="Label"
    b.Activated:Connect(function() if b.Parent then fn() end end)
    return b,l,tone
end
-- A ring that fills clockwise from the top: two halves, each cut by a turning
-- gradient.
local function gauge(parent,size,thick)
    local function circle(host,x,color,alpha)
        local f=Instance.new("Frame")
        f.Name="Ring"
        f.BackgroundTransparency=1
        f.Position,f.Size=U(x,0),U(size,size)
        f.Parent=host
        UI.round(f,UDim.new(.5,0))
        local s=UI.line(f,color,alpha,thick*2)
        return s
    end
    circle(parent,0,C.press,0)
    local cuts={}
    for i=1,2 do
        local half=Instance.new("Frame")
        half.Name=i==1 and "First" or "Second"
        half.BackgroundTransparency=1 half.ClipsDescendants=true
        half.Position,half.Size=U(i==1 and size/2 or 0,0),U(size/2,size)
        half.Parent=parent
        local s=circle(half,i==1 and -size/2 or 0,C.text,0)
        local cut=Instance.new("UIGradient")
        local key=NumberSequenceKeypoint.new
        cut.Transparency=NumberSequence.new({key(0,0),key(.499,0),key(.501,1),key(1,1)})
        cut.Parent=s
        cuts[i]={cut=cut,stroke=s}
    end
    return function(fraction,color)
        local turn=math.clamp(fraction,0,1)*360
        cuts[1].cut.Rotation=math.min(turn,180)
        cuts[2].cut.Rotation=math.max(turn,180)
        for _,c in cuts do c.stroke.Color=color end
    end
end

function Panel.update(profile)
    if active then return active.refresh(profile) end
    return false
end
function Panel.dismissReview()
    if not active or not active.armed then return false end
    active.disarm()
    return true
end
function Panel.capture()
    if active then return active.snapshot() end
end

function Panel.draw(p,c,profile,itemView,ask,go,receive,saved)
    local w,h=c.w,c.h
    local pixels=math.max(.5,c.pixels or 1)
    local touch=c.mobile or c.touch
    local tap=touch and math.clamp(math.ceil(40/pixels),22,44) or 26
    local root=K.box(p,c.x,c.y,w,h)
    root.Name="FusionPanel"
    local view={armed=false}
    active=view
    root.Destroying:Once(function() if active==view then active=nil end end)
    local state={id=saved and saved.id,to=saved and saved.to,amount=saved and saved.amount or 1,y=saved and saved.y or 0}
    local busy,dragging,stale=false,false,nil
    local render
    function view.snapshot()
        return {id=state.id,to=state.to,amount=state.amount,y=state.y}
    end
    function view.refresh(fresh)
        if not root.Parent then return false end
        if dragging or busy then stale=fresh return true end
        profile=fresh
        render()
        return true
    end
    function view.disarm()
        view.armed=false
        render()
    end
    local function send(op,payload,done)
        if busy then return end
        busy=true
        local ok,reply=pcall(ask,op,payload)
        busy=false
        if ok and type(reply)=="table" and reply.ok then
            lastDone=done
            lastDone.at=os.clock()
            receive(reply)
            return
        end
        -- Never send the same order twice: read the bag again instead.
        view.armed=false
        local message=ok and type(reply)=="table" and reply.msg or "Try again."
        local got,fresh=pcall(ask,"profile")
        if got and type(fresh)=="table" and fresh.ok then profile=fresh end
        if root.Parent then render(message) end
    end
    local function fuse(recipe,amount)
        local codes=table.move(recipe.codes,1,recipe.need*amount,1,{})
        local rolls=profile.rolls or profile.rollState.rolls
        send("fuse",{id=recipe.id,to=recipe.to,serial=Fusion.revision(rolls),codes=codes},{id=recipe.to,count=amount})
    end
    local function empty(title,info,action)
        local y=h*.5-44
        Vector.draw(root,"fusion",w*.5-14,y,28,C.soft)
        text(root,title,0,y+32,w,20,15,C.text)
        local t=text(root,info,w*.5-math.min(170,w*.5-6),y+53,math.min(340,w-12),28,11,C.soft)
        t.TextWrapped=true
        local b,_,tone=press(root,"FusionUpgrades",w*.5-65,y+86,130,tap,action,12,function() go("rolls") end)
        tone(C.main,C.over)
    end
    render=function(message)
        root:ClearAllChildren()
        local rolls=profile.rolls or (profile.rollState and profile.rollState.rolls)
        if not rolls then text(root,"Loading…",0,h*.5-10,w,20,13,C.soft) return end
        if not Fusion.cost(profile) then
            empty("Unlock Fusion","Combine copies of an item into the next rarity.","Open Upgrades")
            return
        end
        local recipes={}
        for _,r in Fusion.list(profile) do
            if r.to==Items.byId[r.id].evolvesTo or r.id==state.id then table.insert(recipes,r) end
        end
        local function possible(r) return math.floor(math.min(#r.codes,Fusion.maxCopies)/r.need) end
        table.sort(recipes,function(a,b)
            local x,y=possible(a)>0,possible(b)>0
            if x~=y then return x end
            local ta,tb=Items.byId[a.id].tier,Items.byId[b.id].tier
            if ta~=tb then return ta<tb end
            return a.id<b.id
        end)
        if #recipes==0 then
            empty("Nothing to fuse yet","Roll more items. Equipped, favourite and locked items are never used.","Open Upgrades")
            return
        end
        -- Two outputs of one item share its tile; the other is one press away.
        local grid,seen={},{}
        local current,other
        for _,r in recipes do
            if r.id==state.id then
                if r.to==state.to then current=r elseif not state.to and not current then current=r else other=r end
            end
            if not seen[r.id] then seen[r.id]=true table.insert(grid,r) end
        end
        if not current then
            for _,r in recipes do if r.id==state.id then current=r break end end
        end
        if other==current then other=nil end
        current=current or grid[1]
        if current.id~=state.id then other=nil end
        state.id,state.to=current.id,current.to
        if other==nil then for _,r in recipes do if r.id==current.id and r.to~=current.to then other=r end end end

        -- ===== left: what can be fused =====
        -- A tall screen puts the wheel under the list, where the thumb is.
        local stacked=w<330 or h>w*1.05
        local listW=stacked and w or math.floor(w*.5)
        local listH=stacked and math.floor(h*.42) or h
        local cols=math.max(3,math.floor((listW-6+4)/(touch and math.max(46,tap+4) or 48)))
        local size=(listW-7+4)/cols-4
        local sf=Instance.new("ScrollingFrame")
        sf.Name="FusionRecipes"
        sf.BackgroundTransparency=1 sf.BorderSizePixel=0
        sf.Position,sf.Size=U(0,0),U(listW,listH)
        sf.ScrollingDirection=Enum.ScrollingDirection.Y
        sf.ScrollBarThickness=4 sf.ScrollBarImageColor3=C.soft
        sf.ElasticBehavior=Enum.ElasticBehavior.Never
        sf.CanvasSize=U(0,math.ceil(#grid/cols)*(size+4))
        sf.Parent=root
        sf.CanvasPosition=Vector2.new(0,state.y)
        sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function() if sf.Parent then state.y=sf.CanvasPosition.Y end end)
        for i,r in grid do
            local it=Items.byId[r.id]
            local n=possible(r)
            local cell=K.box(sf,(i-1)%cols*(size+4),math.floor((i-1)/cols)*(size+4),size,size)
            cell.Name="Recipe_"..r.id
            local lit=Showcase.tile(cell,size,size,r.id==state.id,tintOf(it))
            local room=it.kind=="armour" and .98 or .84
            itemView(cell,size*(1-room)*.5,it.kind=="armour" and -size*.04 or size*.05,size*room,size*room,it,r.codes[1] or tostring(3*it.tier))
            if n==0 then
                local veil=UI.round(K.R(cell,0,0,size,size,C.page,.6),8)
                veil.ZIndex=4
            end
            local tag=UI.round(K.R(cell,2,size-13,size-4,11,C.page,.82),5)
            tag.ZIndex=5
            local t=text(tag,#r.codes.." / "..r.need,1,0,size-6,11,9.5,n>0 and C.ok or C.soft)
            t.ZIndex=6
            local hit=Instance.new("TextButton")
            hit.Name="Pick_"..r.id hit.Text="" hit.BackgroundTransparency=1 hit.Size=UDim2.fromScale(1,1) hit.ZIndex=7
            hit.Parent=cell
            UI.hover(hit,lit)
            hit.SelectionGained:Connect(function() lit(true) end) hit.SelectionLost:Connect(function() lit(false) end)
            hit.Activated:Connect(function()
                if busy then return end
                if state.id~=r.id then state.id,state.to,state.amount=r.id,nil,1 end
                view.armed=false
                render()
            end)
        end

        -- ===== right: the wheel =====
        local x0=stacked and 0 or listW+8
        local y0=stacked and listH+6 or 0
        local pw,ph=w-x0,h-y0
        local pane=K.box(root,x0,y0,pw,ph)
        pane.Name="FusionWheel"
        local from,to=Items.byId[current.id],Items.byId[current.to]
        local tint=tintOf(to)
        local maximum=possible(current)
        local amount=math.clamp(state.amount,1,math.max(1,maximum))
        local foot=tap+4
        local words=34
        local D=math.floor(math.min(pw-2*(tap+8),ph-foot-words-4,210))
        local cx=pw*.5
        local wheel=Instance.new("TextButton")
        wheel.Name="Wheel" wheel.Text="" wheel.AutoButtonColor=false wheel.BackgroundTransparency=1
        wheel.Selectable=false
        wheel.Position,wheel.Size=U(cx-D*.5,2),U(D,D)
        wheel.Parent=pane
        local thick=math.clamp(D*.07,5,10)
        local setRing=gauge(wheel,D,thick)
        local inner=D*.56
        local stage=K.box(wheel,(D-inner)*.5,(D-inner)*.5-D*.05,inner,inner)
        local wideStage=to.kind=="armour" and inner*1.2 or inner
        itemView(stage,(inner-wideStage)*.5,(inner-wideStage)*.5,wideStage,wideStage,to,tostring(3*to.tier))
        local number=text(wheel,"",D*.5-D*.28,D*.73,D*.56,D*.17,math.clamp(D*.13,13,24),C.text)
        number.Name="Amount"
        number.ZIndex=4
        local knob=UI.round(K.R(wheel,0,0,thick*2.1,thick*2.1,C.text),UDim.new(.5,0))
        knob.Name="Knob" knob.AnchorPoint=Vector2.new(.5,.5) knob.ZIndex=5
        UI.line(knob,C.page,0,3)
        local sum=text(pane,"",0,D+5,pw,16,13,C.text)
        sum.Name="Cost"
        local info=text(pane,"",0,D+21,pw,13,10.5,C.soft)
        info.Name="Note"
        local by=ph-foot
        local half=(pw-5)*.55
        local action,actionText,actionTone=press(pane,"Fuse",0,by,half,foot,"",13.5,function()
            if maximum<1 or busy then return end
            actionText=nil
            fuse(current,amount)
        end)
        local plan,inputs,outputs=Fusion.plan(profile)
        local _,allText,allTone=press(pane,"FuseAll",half+5,by,pw-half-5,foot,"",13,function()
            if not plan or busy then return end
            if not view.armed then
                view.armed=true
                render()
                task.delay(4,function() if view.armed and root.Parent and not busy then view.disarm() end end)
                return
            end
            send("fuseAll",plan,{count=outputs})
        end)
        allText.Text=not plan and "Fuse all" or view.armed and "Confirm ×"..outputs or "Fuse all ×"..outputs
        allText.TextColor3=plan and C.text or C.faint
        allTone(view.armed and C.stop or plan and C.raised or C.card,view.armed and C.alert or C.press)
        local function paint()
            local turn=maximum>0 and amount/maximum or 0
            setRing(turn,tint)
            local a=turn*2*math.pi
            local reach=.5-thick/D*.5
            knob.Position=UDim2.fromScale(.5+math.sin(a)*reach,.5-math.cos(a)*reach)
            knob.Visible=maximum>0
            number.Text=maximum>0 and "×"..amount or "0"
            sum.Text=(current.need*math.max(1,amount)).."× "..Items.quality[from.tier].."  →  "..math.max(1,amount).."× "..Items.quality[to.tier]
            info.Text=message or maximum>0 and to.name or "Needs "..(current.need-#current.codes).." more "..from.name
            info.TextColor3=message and C.bad or C.soft
            if actionText then
                actionText.Text=maximum>0 and "Fuse ×"..amount or "Not enough"
                actionText.TextColor3=maximum>0 and C.text or C.faint
            end
        end
        actionTone(maximum>0 and C.main or C.raised,maximum>0 and C.over or C.raised)
        local function set(v)
            v=math.clamp(v,1,math.max(1,maximum))
            if v==amount then return end
            amount=v state.amount=v
            message=nil
            paint()
        end
        local side=tap
        press(pane,"Less",cx-D*.5-side-7,D*.5-side*.5,side,side,"−",17,function() set(amount-1) end)
        press(pane,"More",cx+D*.5+7,D*.5-side*.5,side,side,"+",17,function() set(amount+1) end)
        if other and not busy then
            local it=Items.byId[other.to]
            press(pane,"OtherResult",pw-math.min(92,pw*.34),0,math.min(92,pw*.34),18,"Other result",9.5,function()
                state.to=other.to
                render()
            end).ZIndex=6
        end
        if lastDone and os.clock()-lastDone.at<3 then
            local it=lastDone.id and Items.byId[lastDone.id]
            info.Text=it and "Fused  ·  "..lastDone.count.."× "..it.name or "Fused  ·  "..lastDone.count.." new items"
            info.TextColor3=C.ok
            local mark=lastDone
            paint()
            info.Text=it and "Fused  ·  "..lastDone.count.."× "..it.name or "Fused  ·  "..lastDone.count.." new items"
            info.TextColor3=C.ok
            task.delay(3,function() if info.Parent and lastDone==mark then lastDone=nil paint() end end)
        else paint() end

        -- Turn with a finger or the mouse, anywhere on the wheel.
        local grip
        local function follow(input)
            local middle=wheel.AbsolutePosition+wheel.AbsoluteSize*.5
            local dx,dy=input.Position.X-middle.X,input.Position.Y-middle.Y
            if dx*dx+dy*dy<(wheel.AbsoluteSize.X*.08)^2 then return end
            local a=math.atan2(dx,-dy)%(2*math.pi)
            local v=math.round(a/(2*math.pi)*maximum)
            -- No jump from the end of the turn to its start.
            if maximum>2 and math.abs(v-amount)>maximum*.6 then v=v<amount and maximum or 1 end
            set(v)
        end
        wheel.InputBegan:Connect(function(input)
            local kind=input.UserInputType
            if maximum<1 or busy or (kind~=Enum.UserInputType.MouseButton1 and kind~=Enum.UserInputType.Touch) then return end
            grip=input dragging=true
            follow(input)
        end)
        wheel.InputChanged:Connect(function(input)
            if input.UserInputType==Enum.UserInputType.MouseWheel then set(amount+(input.Position.Z>0 and 1 or -1)) end
        end)
        local moved=UIS.InputChanged:Connect(function(input)
            if not grip then return end
            if input==grip or (grip.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then follow(input) end
        end)
        local ended=UIS.InputEnded:Connect(function(input)
            if not grip or input.UserInputType~=grip.UserInputType then return end
            grip=nil dragging=false
            if stale then profile=stale stale=nil render() end
        end)
        wheel.Destroying:Once(function() moved:Disconnect() ended:Disconnect() if grip then dragging=false end end)
    end
    render()
end
return Panel
