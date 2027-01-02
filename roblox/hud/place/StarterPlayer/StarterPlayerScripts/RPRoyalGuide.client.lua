-- The optional throne guide appears only after a player chooses to follow it.
local Players=game:GetService("Players")
local RP=game:GetService("ReplicatedStorage"):WaitForChild("RP")
local input=game:GetService("UserInputService")

local GuiService=game:GetService("GuiService")
local pl=Players.LocalPlayer
local Q=require(RP:WaitForChild("RPRoyalQuest"))
local Royal=require(RP:WaitForChild("RPRoyalClient"))
local MenuLayout=require(RP:WaitForChild("RPMenuLayout"))
local Landscape=require(RP:WaitForChild("RPLandscape"))
local icon=require(RP:WaitForChild("RPVector")).draw
local hex=Color3.fromHex
local ivory,gold=hex("F7F7F8"),hex("F7F7F8")
while pl.Parent and not pl:GetAttribute("CastleReady") do task.wait(.25) end
if not pl.Parent then return end
local screen=Instance.new("ScreenGui")
screen.Name="RoyalGuide"
screen.DisplayOrder=8
screen.ResetOnSpawn=false
screen.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
screen.Parent=pl:WaitForChild("PlayerGui")
local trail=require(RP.RPRoyalPath).new(screen,pl)

local function rect(p,name,x,y,w,h,color,r)
    local f=Instance.new("Frame")
    f.Name=name
    f.Size,f.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
    f.BackgroundColor3=color
    f.BorderSizePixel=0
    if r then Instance.new("UICorner",f).CornerRadius=UDim.new(0,r) end
    f.Parent=p
    return f
end
local function edge(p,color,alpha)
    local l=Instance.new("UIStroke")
    l.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    l.Color,l.Transparency=color,alpha or 0
    l.Parent=p
end
local function label(p,name,x,y,w,h,body,color,size,center)
    local l=Instance.new("TextLabel")
    l.Name=name
    l.Size,l.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
    l.Font=Enum.Font.BuilderSansBold
    l.BackgroundTransparency=1
    l.TextScaled=true
    l.Text, l.TextColor3=body,color
    l.TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    local max=Instance.new("UITextSizeConstraint")
    max.MaxTextSize=size max.MinTextSize=9 max.Parent=l
    l.Parent=p
    return l
end
local function button(p,name,x,y,w,h,body,art,primary,fn)
    local b=Instance.new("TextButton")
    b.Name,b.Text=name,""
    b.Size,b.Position=UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)
    b.BackgroundColor3=hex(primary and "335FFF" or "27292F")
    b.BorderSizePixel=0
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
    edge(b,hex("D0D9FB"),primary and 1 or .85)
    local space=art and (w>=95 and 29 or 0) or 0
    if space>0 then icon(b,art,3,(h-23)/4,11.5,gold) end
    if body~="" then label(b,"Caption",space+4,2,w-space-8,h-4,body,ivory,17,true) end
    b.Activated:Connect(function() if b.Parent and screen.Enabled then fn() end end)
    b.Parent=p
    return b
end
local siege=Royal.read("Throne")
local previous,collapsed=nil,false
local activeBattle=false
local endMessage
local dirty=true
local function redraw() dirty=true end
local armed=false
-- Keep the user's fold preference separate from the temporary combat layout.
-- The bar stays above the hands and to the left of the attack/shield column.
local function compactBand(folded)
    local dims=screen.AbsoluteSize
    local touch=input.PreferredInput==Enum.PreferredInput.Touch
    if not MenuLayout.mobile(dims.X,dims.Y,touch) or math.min(dims.X,dims.Y)<180 then return end
    if not armed and dims.Y>450 and dims.X>=360 then return end
    local hands=pl:GetAttribute("HandsInset") or 0
    local bottom=math.max(hands+6,10)
    if Landscape.active(dims.X,dims.Y,touch) then
        local top=math.ceil(math.max(GuiService.TopbarInset.Max.Y,GuiService:GetGuiInset().Y,44))+4
        local sizes=folded and {{112,42},{96,42}} or {{264,42},{210,42},{176,42},{144,42},{112,42},{96,42}}
        local slot=Landscape.panel(screen,screen.Parent,sizes,top,dims.Y-bottom-42,
            {DropSlot=true,TradePrompt=true,ThroneStatus=true,CombatTimer=true,FreePvP=true,BonusTooltip=true})
        if slot then
            return {x=slot.x,w=slot.w,h=slot.h,bottom=dims.Y-slot.y-slot.h,inset=dims.Y-slot.y}
        end
    end
    local left,right=8,dims.X-8
    if armed and touch then
        local camera=workspace.CurrentCamera
        local width=camera and camera.ViewportSize.X or dims.X
        local margin=width<520 and 15 or math.clamp(width*.18,124,186)
        right=math.floor(dims.X-margin-math.clamp(width*.115,74,112)-8)
        left=math.min(math.floor(dims.X*.2),90,right-146)
    end
    local h=42
    local inset=bottom+h
    local fight=screen.Parent:FindFirstChild("RPFight")
    if fight and fight:IsA("ScreenGui") and dims.X>=440 and not endMessage then
        local scale=fight:FindFirstChildOfClass("UIScale")
        local unit=scale and scale.Scale or 1
        -- A low landscape viewport may not fit the four throne gauges above
        -- the guide. In this case leave the centre clear and share their row.
        if inset+math.ceil(102*unit)+8>fight.AbsoluteSize.Y then
            right=math.min(right,math.floor(dims.X*.5-160*unit-8))
            left=8
            inset=math.max(1,hands)
        end
    end
    left=math.max(8,left)
    local width=math.min(folded and 112 or 264,right-left)
    if width<96 then return end
    local x=math.clamp(math.floor((dims.X-width)*.5),left,right-width)
    return {x=x,w=width,h=h,bottom=bottom,inset=inset}
end
local function present(art,line,action)
    local band=compactBand(false)
    local function hide() collapsed=true redraw() end
    if band then
        local w,h=band.w,band.h
        local bar=rect(screen,"ThroneHint",0,0,w,h,hex("121215"),10)
        bar.BackgroundTransparency=.14
        bar.AnchorPoint=Vector2.new(0,1)
        bar.Position=UDim2.new(0,band.x,1,-band.bottom)
        edge(bar,hex("D0D9FB"),.85)
        local wide=w>=210
        local mini=w<144
        local aw=mini and w-43 or wide and 76 or 48
        local ax=w-40-aw
        local start=wide and 36 or 6
        if wide then icon(bar,art,3,4,13,gold) end
        if not mini then
            local msg=label(bar,"Instruction",start,2,ax-start-3,h-4,line,ivory,15,false)
            msg.TextWrapped=true
        end
        local caption=action[1]=="Mission" and aw<72 and "Stop" or action[2]
        local b=button(bar,action[1],ax,3,aw,h-6,caption,nil,true,action[3])
        local minus=button(bar,"Fold",w-37,0,37,h,"",nil,false,hide)
        icon(minus,"fold",4,5.5,10,gold)
        minus.BackgroundTransparency=1
        minus.UIStroke.Transparency=1
        if input.PreferredInput==Enum.PreferredInput.Gamepad and GuiService.SelectedObject==nil then GuiService.SelectedObject=b end
        return band.inset
    end
    local dims=screen.AbsoluteSize
    local touch=input.PreferredInput==Enum.PreferredInput.Touch
    local portrait=dims.X<dims.Y
    local room=math.max(246,math.min(dims.X-18,math.max(292,dims.X-(touch and not portrait and 248 or 0))))
    local width=math.min(room,394)
    local bottom=math.max((pl:GetAttribute("HandsInset") or 0)+6,touch and portrait and math.clamp(dims.Y*.18,106,144) or 10)
    local stacked=width<330
    local h=stacked and 108 or 62
    local offset=math.round(h+bottom)
    local bar=rect(screen,"ThroneHint",0,0,width,h,hex("121215"),12)
    bar.BackgroundTransparency=.14
    bar.AnchorPoint=Vector2.new(.5,1)
    bar.Position=UDim2.new(.5,0,1,-bottom)
    edge(bar,hex("D0D9FB"),.85)
    local cy=stacked and 28 or 31
    local aw=stacked and width-16 or 114
    local right=width-45-(stacked and 0 or aw+6)
    local badge=rect(bar,"Crest",8,cy-20,40,40,hex("27292F"),8)
    icon(badge,art,1.8,1.8,16.4,gold)
    label(bar,"Instruction",57,cy-18,math.max(1,right-61),36,line,ivory,18,false)
    local minus=button(bar,"Fold",width-42,cy-22,42,44,"",nil,false,hide)
    icon(minus,"fold",5,6,10,gold)
    minus.BackgroundTransparency=1
    minus.UIStroke.Transparency=1
    local b=button(bar,action[1],stacked and 8 or right,stacked and 56 or cy-23,aw,46,action[2],nil,true,action[3])
    if input.PreferredInput==Enum.PreferredInput.Gamepad and GuiService.SelectedObject==nil then GuiService.SelectedObject=b end
    return offset
end

local function render(stage)
    for _,key in {"ThroneHint","Unfold"} do
        local old=screen:FindFirstChild(key)
        if old then old:Destroy() end
    end
    screen:SetAttribute("Step",stage)
    local inset=0
    local destination

    local function resume()
        pl:SetAttribute("ThroneGuide",nil)
        endMessage=nil
        redraw()
    end
    if stage=="folded" or stage=="auction" then
        local auction=stage=="auction"
        if auction then destination="auction" end
        local band=compactBand(true)
        local open=button(screen,"Unfold",0,0,band and band.w or 112,band and band.h or 44,
            auction and "Stop route" or "Throne",not auction and "royalClock",false,function()
            if auction then pl:SetAttribute("AuctionGuide",nil) return end
            collapsed=false
            redraw()
        end)
        if band then
            open.AnchorPoint=Vector2.new(0,1)
            open.Position=UDim2.new(0,band.x,1,-band.bottom)
            inset=band.inset
        else
            open.AnchorPoint=Vector2.new(.5,1)
            inset=53+(pl:GetAttribute("HandsInset") or 0)
            open.Position=UDim2.new(.5,0,1,44-inset)
        end

    elseif stage=="battle" then
        local support=Royal.read("ThroneSupport",pl)
        local team=pl:GetAttribute("FactionTag") or support.tag or ""
        local hold=pl:GetAttribute("ThroneHolding")
        if not hold then destination="throne" end
        local msg="Hold the circle"
        if hold then
            if siege.holder==Royal.side() then msg=team.."   +1 pt / sec"
            elseif siege.control=="Contested" then msg="Tie  ·  Hold!"
            else msg="Need allies!" end
        end
        inset=present("ringHold",msg,{"Mission","Stop guide",resume})
    elseif stage=="result" then
        inset=present("royalClock",endMessage,{"Resume","OK",resume})
    end
    local expanded=inset~=0 and stage~="folded" and stage~="auction"
    if pl:GetAttribute("RoyalFocus")~=expanded then pl:SetAttribute("RoyalFocus",expanded) end
    if pl:GetAttribute("RoyalInset")~=inset then pl:SetAttribute("RoyalInset",inset) end
    trail(destination,destination=="auction" and "Auction House" or "Throne")
end
-- A local detour borrows the trail, leaving the throne mission and fold preference intact.
local auctionUntil=0
local function auctionChanged()
    auctionUntil=pl:GetAttribute("AuctionGuide")==true and os.clock()+180 or 0
    redraw()
end
auctionChanged()
local function stageNow()
    if auctionUntil>0 then
        local ch=pl.Character
        local root=ch and ch:FindFirstChild("HumanoidRootPart")
        if os.clock()>=auctionUntil or (root and (root.Position-Q.targets.auction).Magnitude<=5) then
            auctionUntil=0
            pl:SetAttribute("AuctionGuide",nil)
        end
    end
    if auctionUntil==0 and not pl:GetAttribute("ThroneGuide") and not endMessage then return "hidden" end
    local ch=pl.Character
    local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    if not root or not h or h.Health<=0 or h.Sit or h.PlatformStand or ch:GetAttribute("Downed") or ch:GetAttribute("Cuffed")
        or ch:GetAttribute("Finishing") or ch:GetAttribute("AtStation") or pl:GetAttribute("P_hud")==false
        or pl:GetAttribute("Creating") or pl:GetAttribute("Working") or pl:GetAttribute("MenuVisible") or pl:GetAttribute("TourActive")
        or pl:GetAttribute("EmotesOpen") or pl:GetAttribute("JailUntil") or pl:GetAttribute("Escorting") or pl:GetAttribute("EscortedBy")
        or GuiService.MenuIsOpen then return "hidden" end
    local combat=input.PreferredInput==Enum.PreferredInput.Touch and ch:GetAttribute("Drawn")==true
    if combat~=armed then armed=combat redraw() end
    local guiding=pl:GetAttribute("ThroneGuide") and siege.open and Royal.side()
    local fighting=ch:GetAttribute("Drawn") or pl:GetAttribute("ArenaCombat")
    if auctionUntil>0 and not fighting and not ch:GetAttribute("Blocking") and not pl:GetAttribute("ThroneHolding") then
        return "auction"
    end
    if not guiding and (fighting or auctionUntil>0) then return "hidden" end
    if collapsed and (guiding or endMessage) then return "folded" end
    if guiding then activeBattle=guiding return "battle" end
    if endMessage then return "result" end
    return "hidden"
end
local links={}
local function watch(owner,key,callback)
    table.insert(links,owner:GetAttributeChangedSignal(key):Connect(callback))
end
watch(RP,"Throne",function()
    local before=siege
    siege=Royal.read("Throne")
    if before.open and not siege.open then
        if activeBattle or pl:GetAttribute("ThroneGuide") then
            endMessage=Q.result(siege,activeBattle or Royal.side())
            collapsed=false
        end
        activeBattle=false
        pl:SetAttribute("ThroneGuide",nil)
    end
    if before.holder~=siege.holder or before.control~=siege.control or before.open~=siege.open then redraw() end
end)
watch(pl,"AuctionGuide",auctionChanged)
watch(pl,"ThroneGuide",function()
    if pl:GetAttribute("ThroneGuide") then
        if auctionUntil>0 then pl:SetAttribute("AuctionGuide",nil) end
        activeBattle=Royal.side()
        collapsed=false
        endMessage=nil
    else activeBattle=false end
    redraw()
end)
for _,key in {"HandsInset","HudRevision","Crowned","FactionLeader","FactionId","ThroneSupport","ThroneHolding","P_rm"} do watch(pl,key,redraw) end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(redraw)
if workspace.CurrentCamera then
    table.insert(links,workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(redraw))
end
table.insert(links,input:GetPropertyChangedSignal("PreferredInput"):Connect(redraw))
while screen.Parent and pl.Parent do
    local stage=stageNow()
    if dirty or previous~=stage then
        previous, dirty=stage, false
        render(stage)
    end
    task.wait(.095)
end
for _,link in links do link:Disconnect() end
