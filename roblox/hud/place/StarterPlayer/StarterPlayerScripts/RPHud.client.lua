-- Book = one home screen. A shortcut opens only its named page.
-- The merchant, bank and community activities are local to their counters.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TCS = game:GetService("TextChatService")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local SG = game:GetService("StarterGui")
local lp = Players.LocalPlayer
local K = require(RS:WaitForChild("NaranxiaUI"))
local RP = RS:WaitForChild("RP")
local RollPanel=require(RP:WaitForChild("RPRollPanel"))
local BagGrid=require(RP:WaitForChild("RPBagGrid"))
local RollTree=require(RP:WaitForChild("RPRollTree"))
local Actions=require(RP:WaitForChild("RPRollActions"))
local CASTLE = require(RP:WaitForChild("RPCastle"))
local ITEMS = require(RP:WaitForChild("RPItems"))
local Looks = require(RP:WaitForChild("RPLooks"))
local RPChar = require(RP:WaitForChild("RPChar"))
local W3 = require(RP:WaitForChild("RPWeapons"))
local ROOMS = require(RP:WaitForChild("RPRooms"))
local call = RP:WaitForChild("Call")
local KC = K.KC
local hex = K.hex
local UH = 360

for _, t in ipairs({ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health }) do pcall(function() SG:SetCoreGuiEnabled(t, false) end
) end

local receipts
do
    -- Inventory still works if the optional exhibit module fails to load.
    local ok,hall=pcall(require,RP:WaitForChild("RPCollectionHall",10))
    if not ok then warn("Collection labels unavailable",hall) end
    receipts=require(RP:WaitForChild("RPRollInventory")).new(ok and hall.sync or nil)
end
local profile = { crowns=0, settings={}, inv={}, gear={} }
-- RPServer shares one 250 ms budget across these three reads.
-- Measure from departure so network time counts toward the interval.
local nextRead=0
local function readReady(valid)
    while not valid or valid() do
        local remaining=nextRead-os.clock()
        if remaining<=0 then return true end
        task.wait(remaining)
    end
    return false
end
local function ask(action, arg)
    local reading=action=="profile" or action=="factions" or action=="lookSlots"
    if reading then nextRead=os.clock()+.28 end
	local ok, r = pcall(call.InvokeServer, call, action, arg)
    if ok and type(r)=="table" then
        if reading and r.msg=="Slow down." then
            -- Other local scripts can consume the same server read slot.
            nextRead=math.max(nextRead,os.clock()+.31)
        end
        if r.rollState then
            if action=="rollControl" then receipts:update(profile,r.rollState) end
            Actions.update(r.rollState)
            RollPanel.update(r.rollState)
        end
        return r
    end
	return { ok = false, msg = "The castle did not answer. Try again." }
end

local function refreshProfile(valid)
    if not readReady(valid) then return end
    local r=ask("profile")
    if r.ok then profile=receipts:full(profile,r) end
    return profile
end

-- ===== the screen =====
local gui = Instance.new("ScreenGui")
gui.Name = "RPHud"; gui.ResetOnSpawn = false; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; gui.DisplayOrder = 5
gui.ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets
gui.Parent = lp:WaitForChild("PlayerGui")
-- Keep status effects visible alongside the castle controls.
local effectGui=Instance.new("ScreenGui")
effectGui.Name="RPRollEffects"
effectGui.ResetOnSpawn=false
effectGui.ScreenInsets=gui.ScreenInsets
effectGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
effectGui.DisplayOrder=7
effectGui.Parent=gui.Parent
local root = K.root(gui)
local Landscape=require(RP:WaitForChild("RPLandscape"))
-- nothing of the HUD while the character is being created (RPCreator)
local navigation={generation=0,fromHome=false}
local restore=K.box(root,7,41,68,24)
restore.Name="HudRestore"
K.bevelBtn(restore,1,1,66,21,"Show HUD","dark",function()
    navigation.choose("hud",true)
end)
local function vis()
	gui.Enabled=lp:GetAttribute("Creating")~=true and lp:GetAttribute("MenuVisible")~=true
	local hidden=lp:GetAttribute("P_hud")==false
	restore.Visible=hidden
    effectGui.Enabled=not hidden and not lp:GetAttribute("Creating") and not lp:GetAttribute("MenuVisible") and not lp:GetAttribute("TourActive") and not lp:GetAttribute("EmotesOpen")
	for _,v in root:GetChildren() do if v~=restore and v:IsA("GuiObject") then v.Visible=not hidden end end
end
lp:GetAttributeChangedSignal("P_hud"):Connect(vis)
root.ChildAdded:Connect(function(v) if v:IsA("GuiObject") and v~=restore and lp:GetAttribute("P_hud")==false then v.Visible=false end end)
lp:GetAttributeChangedSignal("Creating"):Connect(vis)
lp:GetAttributeChangedSignal("MenuVisible"):Connect(vis)
lp:GetAttributeChangedSignal("TourActive"):Connect(vis)
lp:GetAttributeChangedSignal("EmotesOpen"):Connect(vis)
vis()
local layer

local openMenu -- set below
local Shell = require(RP:WaitForChild("RPMenuShell"))
local Quest = require(RP:WaitForChild("RPRoyalQuest"))
local copy = require(RP:WaitForChild("RPLocale"))
local Guide = require(RP:WaitForChild("RPGuideArt"))
local MENUS = {
    {id="faction",label="Faction",key="F"},
    {id="fusion",label="Fusion",icon="fusion",tint="AAD6FF"},
    {id="bag",label="Bag",key="B"},
    {id="codex",label="Collections",icon="codex",key="C",tint="92DBBC"},
    {id="character",label="Looks",icon="visor"},
    {id="boosts",label="Potions",icon="alchemy"},
    {id="trade",label="Trade",tint="A2D8CE"},
    {id="season",label="Season",icon="award"},
    {id="settings",label="Settings",tint="BED3EA"},
}
local TITLES = {
    home="Naranxia", emotes="Emotes", auction="Auction House", bank="Bank", shop="Merchant",
    community="Rewards",
    -- Opened directly by the tracked objectives and the castle register.
    pass="Quests", boosts="Potions", ranking="Ranks",
}
for _, entry in MENUS do TITLES[entry.id]=entry.label end
TITLES.rolls="Upgrades"
TITLES.codex="Collections"
TITLES.season="Season Pass"
TITLES.throne="Throne"
local Compact=require(RP:WaitForChild("RPCompact"))
local UI=require(RP:WaitForChild("RPRobloxUI"))
local clockLabel
local function refreshClock()
 local live,left=Quest.clock()
	if clockLabel and clockLabel.Parent then
  local seconds=math.ceil(left)
  clockLabel.Text=string.format("%02d:%02d",math.floor(seconds/60),seconds%60)
  local phase=live and "Battle" or "Next"
  local color=live and UI.color.good or KC.txt
  if clockLabel.TextColor3~=color or clockLabel.Parent.Phase.Text~=phase then
      clockLabel.Parent.Phase.Text=phase
      clockLabel.TextColor3=color
  end
	end
	return live,left
end

local function gestures(parent,top)
    local dock=K.box(parent,0,0,0,0)
    dock.Name="Gestures"
    dock.ZIndex=12
    local mobile=UIS.PreferredInput==Enum.PreferredInput.Touch
    Compact.button(K,dock,"face","Emotes",mobile and 102 or 8,top,"Emotes",function()
        openMenu("emotes")
    end)
    return dock
end
local weaponButton
local function equipped()
 local ok,g=pcall(HttpService.JSONDecode,HttpService,lp:GetAttribute("Gear") or "{}")
 return ok and type(g)=="table" and g or {}
end
local function toggleWeapon()
	local c=lp.Character
	local h=c and c:FindFirstChildOfClass("Humanoid")
	if not h or h.Health<=0 or h.Sit or h.PlatformStand or c:GetAttribute("Downed") or c:GetAttribute("Cuffed") or c:GetAttribute("Finishing") then return end
	if lp:GetAttribute("Escorting") or lp:GetAttribute("EscortedBy") or lp:GetAttribute("JailUntil") then return end
	if not lp:GetAttribute("Creating") and not UIS:GetFocusedTextBox() and not game:GetService("GuiService").MenuIsOpen then
  if ITEMS.active({gear=equipped(),activeHand=lp:GetAttribute("ActiveHand")}) then RP.Fight:FireServer("draw") end
	end
end
local touchFolded=false
local dock
local function showGestures()
    local hidden=layer and layer:GetAttribute("ShortcutsHidden")
	local c=lp.Character
	local out=c and c:GetAttribute("Drawn")
	local fallen=c and (c:GetAttribute("Downed") or c:GetAttribute("FallenAt"))
	local locked=fallen or (c and (c:GetAttribute("Cuffed") or c:GetAttribute("Finishing")))
	local available=not locked
	if dock then
		dock.Visible=available and not out and not hidden
        if not dock.Visible and lp:GetAttribute("EmotesOpen") and navigation.dismissEmotes then navigation.dismissEmotes() end
	end
    local open=lp:GetAttribute("EmotesOpen")
	local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
    if weaponButton then weaponButton.Visible=available and weaponButton:GetAttribute("Equipped")==true and not open end
	if not layer then return end
    local rolls=layer:FindFirstChild("RollActions")
    if rolls then rolls.Visible=available and not open and not hidden end
	local notice=layer:FindFirstChild("Notification")
	if notice then notice.Visible=not open and not fallen end
    if touch then
        local fold=layer:FindFirstChild("FoldShortcuts")
        if fold then fold.Visible=not open end
        local vitals=layer:FindFirstChild("Vitals")
        if vitals then vitals.Visible=not open end
    end
	if touch then
		for _,name in {"HelmetToggle","ArmourVisibility"} do
			local b=layer:FindFirstChild(name)
			if b then b.Visible=available and not out and not open and not hidden end
		end
		local sprint=layer:FindFirstChild("Sprint")
		if sprint then sprint.Visible=available and not open and not hidden end
		local menu=layer:FindFirstChild("Menu")
		if menu then menu.Visible=not open and not hidden end
	end
end
lp:GetAttributeChangedSignal("EmotesOpen"):Connect(showGestures)
local function monitor(char)
	for _,state in {"Drawn","Downed","FallenAt","Finishing","Cuffed"} do
		char:GetAttributeChangedSignal(state):Connect(showGestures)
	end
	showGestures()
end
lp.CharacterAdded:Connect(monitor)
if lp.Character then monitor(lp.Character) end
local crierText,refreshNotice
local itemView,iconView

local busy=false
local function visibility(key)
	if busy then return false end
	busy=true
	local value=lp:GetAttribute(key)~=true
	local result=ask("setting",{k=key,v=value})
	if result.ok then
		profile.settings=profile.settings or {}
		profile.settings[key]=value
		lp:SetAttribute(key,value)
	end
	busy=false
	return result.ok
end local crier
-- The armour has three looks: complete, without its helmet, and hidden. One
-- button (and one key) goes round them.
local function armourLook()
 local suit=ITEMS.byId[equipped().armour or ""]
 if not suit then return nil end
 if lp:GetAttribute("HideArmour") then return nil,"cuirass","off","Show armour" end
 if not suit.helm then return "HideArmour","cuirass",true,"Hide armour" end
 if lp:GetAttribute("HideHelmet") then return "HideArmour","helmet","off","Hide armour" end
 return "HideHelmet","cuirass",true,"Hide helmet"
end
local function nextLook()
 local key,icon=armourLook()
 if not icon or busy or lp:GetAttribute("Creating") then return false end
 if key then return visibility(key) end
 -- Back to everything. The helmet returns first, while nothing shows.
 if lp:GetAttribute("HideHelmet") then
  if not visibility("HideHelmet") then return false end
  task.wait(.07)
 end
 return visibility("HideArmour")
end
local function eye(parent,x,y,s,callback)
	local b=Instance.new("TextButton")
	b.Name="ArmourVisibility"
	b.Text="" b.ZIndex=10
	b.BackgroundColor3=UI.color.page b.BackgroundTransparency=.1
	b:SetAttribute("Illuminated",true)
	UI.round(b,8)
	b.Position=K.U2(x,y) b.Size=K.U2(s,s) b.Parent=parent
	UI.hover(b,function(on) b.BackgroundColor3=on and UI.color.press or UI.color.page end)
	local _,id,state=armourLook()
	local side=math.round(s*1.3)
	UI.icon(b,id or "cuirass",math.round(s-side*.5),math.round(s-side*.5),side,nil,state).ZIndex=11
	b.Activated:Connect(callback)
end
local sprintButton,refreshChat
local restoreLuck=false
-- Day and night beside the throne clock, driven by in-game time alone: the sun
-- or the moon, in a ring that fills from dawn to dusk and from dusk to dawn.
local function mountCompass(owner)
    local clock=owner.CrownClock
    local dial=UI.panel(clock,"SkyCompass",-48,0,42,42,UDim.new(.5,0))
    local function circle(parent,name)
        local f=Instance.new("Frame")
        f.Name=name
        f.BackgroundTransparency=1
        f.Parent=parent
        UI.round(f,UDim.new(.5,0))
        return f
    end
    local track=circle(dial,"Track")
    track.Position=UDim2.fromOffset(3,3)
    track.Size=UDim2.fromOffset(36,36)
    UI.line(track,UI.color.line,.82,2)
    -- Each half shows its part of one ring, cut by a turning gradient.
    local halves={}
    for i=1,2 do
        local half=Instance.new("Frame")
        half.Name=i==1 and "First" or "Second"
        half.BackgroundTransparency=1
        half.ClipsDescendants=true
        half.Position=UDim2.fromOffset(i==1 and 21 or 3,3)
        half.Size=UDim2.fromOffset(18,36)
        half.Parent=dial
        local ring=circle(half,"Ring")
        ring.Position=UDim2.fromOffset(i==1 and -18 or 0,0)
        ring.Size=UDim2.fromOffset(36,36)
        local cut=Instance.new("UIGradient")
        local key=NumberSequenceKeypoint.new
        cut.Transparency=NumberSequence.new({key(0,0),key(.499,0),key(.501,1),key(1,1)})
        cut.Parent=UI.line(ring,UI.color.text,0,2)
        halves[i]=cut
    end
    local sun=UI.icon(dial,"sun",11,11,20,UI.color.text,true)
    sun.Name="Sun"
    local moon=UI.icon(dial,"moon",11,11,20,UI.color.text,true)
    moon.Name="Moon"
    local minute
    local function paint()
        local hour=Lighting.ClockTime
        local tick=math.floor(hour*12)
        if minute==tick then return end
        minute=tick
        local night=hour<6 or hour>=18
        local turn=((hour+6)%12)/12*360
        halves[1].Rotation=math.min(turn,180)
        halves[2].Rotation=math.max(turn,180)
        sun.Visible=not night
        moon.Visible=night
    end
    paint()
    local update=Lighting:GetPropertyChangedSignal("ClockTime"):Connect(paint)
    dial.Destroying:Once(function() update:Disconnect() end)
end

-- Desktop roster. The native list remains available on touch and gamepad.
do
    local gs=game:GetService("GuiService")
    local core=Enum.CoreGuiType.PlayerList
    local owned,collapsed=false,true
    local desktop
    local function sync()
        local cover=lp:GetAttribute("Creating") or lp:GetAttribute("MenuVisible")
        if cover or desktop then
            if not owned then
                local ok,on=pcall(SG.GetCoreGuiEnabled,SG,core)
                if ok and on then owned=pcall(SG.SetCoreGuiEnabled,SG,core,false) end
            end
        elseif owned and pcall(SG.SetCoreGuiEnabled,SG,core,true) then
            owned=false
        end
        if desktop then
            desktop.Visible=owned and not cover and not lp:GetAttribute("TourActive") and not lp:GetAttribute("EmotesOpen")
        end
    end
    local hooks={}
    for _,key in {"Creating","MenuVisible","TourActive","EmotesOpen"} do
        table.insert(hooks,lp:GetAttributeChangedSignal(key):Connect(sync))
    end
    gui.Destroying:Once(function()
        for _,c in hooks do c:Disconnect() end
        if owned then pcall(SG.SetCoreGuiEnabled,SG,core,true) end
    end)
    sync()

    function navigation.playerList(layer,scale,UW,UH,touch,pad)
        desktop=nil
        if touch or pad then sync() return end
        local w,h=math.floor(2*UW*scale),math.floor(2*UH*scale)
        local width=math.min(228,math.floor(w*.32))
        local top=math.max(44,gs.TopbarInset.Max.Y,gs:GetGuiInset().Y)+6
        -- These controls use doubled art coordinates, including the clock hitbox.
        for _,id in {"CrownClock","HelmetToggle","ArmourVisibility","Location"} do
            local o=layer:FindFirstChild(id)
            if o and o.Position.X.Offset*scale+o.Size.X.Offset*scale>w-width-14 then
                local extra=id=="CrownClock" and 8 or id=="Location" and 0 or 4
                top=math.max(top,(o.Position.Y.Offset+o.Size.Y.Offset+extra)*scale+8)
            end
        end
        if w<960 then top=math.max(top,math.max(44,gs.TopbarInset.Max.Y,gs:GetGuiInset().Y)+108) end
        top=math.ceil(top)
        local maxHeight=math.min(312,h-top-124)
        if maxHeight<66 or width<160 then sync() return end
        local cream=UI.color.text
        -- Folded, the list is one more button of the right-hand column.
        local side=math.round(56*scale)
        local box=UI.panel(layer,"PlayerList",0,0,side,side,12)
        box.Visible=false
        box.AnchorPoint=Vector2.new(1,0)
        box.Position=UDim2.fromOffset(2*UW-10,math.round(top/scale))
        Instance.new("UIScale",box).Scale=1/scale
        desktop=box

        local function text(parent,kind,name,x,y,dx,height,fontSize,color)
            local o=Instance.new(kind)
            o.Name=name
            o.AutoLocalize=false
            o.BackgroundTransparency=1
            o.BorderSizePixel=0
            o.Position=UDim2.fromOffset(x,y)
            o.Size=UDim2.new(1,-dx,0,height)
            o.FontFace=UI.bold
            o.TextSize=fontSize
            o.TextColor3=color
            o.TextXAlignment=Enum.TextXAlignment.Left
            o.TextTruncate=Enum.TextTruncate.AtEnd
            o.Text=""
            o.Parent=parent
            return o
        end
        local title=text(box,"TextButton","TogglePlayers",0,0,0,38,16,cream)
        title.Selectable=false
        title.AutoButtonColor=false
        local glow=UI.panel(box,"Hover",4,4,side-8,side-8,10,UI.color.line,1)
        glow.ZIndex=0
        local small=math.round(24*scale)
        local people=UI.icon(title,"people",0,0,small)
        people.AnchorPoint=Vector2.new(.5,.5)
        local hint=UI.panel(title,"Shortcut",0,0,36,20,4,UI.color.page,1)
        hint.AnchorPoint=Vector2.new(1,.5)
        hint.Position=UDim2.new(1,-9,.5,0)
        UI.line(hint,UI.color.text,.4,1)
        UI.label(hint,"Key","Tab",0,0,36,20,13,UI.color.soft,true,Enum.TextXAlignment.Center)
        local tip
        UI.hover(title,function(on)
            glow.BackgroundTransparency=on and .88 or 1
            if on and not tip then tip=UI.tip(title,"Players","left") end
            if tip then tip.Visible=on and collapsed end
        end)
        local list=Instance.new("ScrollingFrame")
        list.Name="Roster"
        list.BackgroundTransparency=1
        list.BorderSizePixel=0
        list.Position=UDim2.fromOffset(6,40)
        list.ScrollBarThickness=4
        list.ScrollBarImageColor3=cream
        list.ScrollingDirection=Enum.ScrollingDirection.Y
        list.Parent=box
        local entries,headers={},{}
        local count,contentHeight=0,0
        local function fit()
            local visible=math.min(maxHeight,contentHeight)
            box.Size=UDim2.fromOffset(collapsed and side or width,collapsed and side or 46+visible)
            title.Size=UDim2.new(1,0,0,collapsed and side or 38)
            title.Text=collapsed and "" or "           Players  ·  "..count
            people.Position=collapsed and UDim2.fromScale(.5,.5) or UDim2.new(0,24,.5,0)
            people.Size=UDim2.fromOffset(collapsed and small or 20,collapsed and small or 20)
            glow.Visible=collapsed
            if tip then tip.Visible=false end
            hint.Visible=not collapsed
            list.Visible=not collapsed
            list.Size=UDim2.new(1,-9,0,visible)
            list.CanvasSize=UDim2.fromOffset(0,contentHeight)
            if list.CanvasPosition.Y>contentHeight-visible then
                list.CanvasPosition=Vector2.new(0,contentHeight-visible)
            end
        end

        local function heading(g,y)
            local header=headers[g.id]
            if not header then
                local root=Instance.new("Frame")
                root.Name="Faction_"..(g.id~="" and g.id or "None")
                root.Size=UDim2.new(1,-6,0,28)
                root.BackgroundTransparency=1
                root.Parent=list
                local left=g.id~="" and 27 or 7
                local label=text(root,"TextLabel","FactionName",left,0,left+30,28,14,UI.color.soft)
                local total=text(root,"TextLabel","Online",0,0,6,28,13,UI.color.soft)
                total.TextXAlignment=Enum.TextXAlignment.Right
                total.Size=UDim2.fromOffset(24,28)
                total.Position=UDim2.new(1,-30,0,0)
                header={root=root,label=label,total=total}
                headers[g.id]=header
            end
            header.root.Position=UDim2.fromOffset(0,y)
            header.total.Text=tostring(#g.members)
            local caption=g.name or g.tag or "Faction"
            if g.tag and g.tag:lower()~=caption:lower() then caption="["..g.tag.."]  "..caption end
            header.label.Text=g.id=="" and "No faction" or caption
            if g.id~="" and header.colours~=g.colours then
                if header.flag then header.flag:Destroy() end
                header.colours=g.colours
                local ok,style=pcall(HttpService.JSONDecode,HttpService,g.colours)
                if not ok or type(style)~="table" then style={} end
                header.flag=require(RP.RPBoards).banner(header.root,style,UDim2.fromOffset(6,4),UDim2.fromOffset(14,20))
            end
        end

        local dirty,queued=true,false
        local function render()
            if desktop~=box or not box.Parent then return end
            dirty=false
            local byId,ordered={},{}
            count=0
            for p,entry in entries do
                -- Only persistent membership defines a faction. A temporary
                -- ally or a player with a partially replicated tag stays neutral.
                local id=p:GetAttribute("FactionId") or ""
                local g=byId[id]
                if not g then
                    g={id=id,members={},colours=""}
                    byId[id]=g
                    table.insert(ordered,g)
                end
                if id~="" then
                    local name,tag=p:GetAttribute("Faction"),p:GetAttribute("FactionTag")
                    local colours=p:GetAttribute("FactionColours")
                    if name and name~="" then g.name=name end
                    if tag and tag~="" then g.tag=tag end
                    if colours and colours~="" then g.colours=colours end
                end
                entry.leader=id~="" and p:GetAttribute("FactionLeader")==true
                entry.officer=id~="" and not entry.leader and p:GetAttribute("FactionOfficer")==true
                if p==lp then g.mine=true end
                table.insert(g.members,p)
                count+=1
            end
            for id,header in headers do
                if not byId[id] then header.root:Destroy() headers[id]=nil end
            end
            for _,g in ordered do
                g.priority=g.id=="" and 3 or g.mine and 1 or 2
                g.sortName=(g.name or g.tag or g.id):lower()
            end
            table.sort(ordered,function(a,b)
                if a.priority~=b.priority then return a.priority<b.priority end
                if a.sortName~=b.sortName then return a.sortName<b.sortName end
                return a.id<b.id
            end)
            local y=0
            for _,g in ordered do
                heading(g,y)
                y+=28
                table.sort(g.members,function(a,b)
                    local ea,eb=entries[a],entries[b]
                    if ea.leader~=eb.leader then return ea.leader end
                    if ea.officer~=eb.officer then return ea.officer end
                    if ea.key~=eb.key then return ea.key<eb.key end
                    return a.UserId<b.UserId
                end)
                for _,p in g.members do
                    local e=entries[p]
                    e.row.Position=UDim2.fromOffset(0,y)
                    e.badge.Visible=e.leader or e.officer
                    e.badge.Text=e.officer and "Officer" or "Leader"
                    e.name.Size=UDim2.new(1,e.badge.Visible and -68 or -14,0,17)
                    y+=38
                end
            end
            contentHeight=y
            fit()
        end
        local function invalidate()
            dirty=true
            if collapsed or queued then return end
            queued=true
            task.defer(function()
                queued=false
                if dirty and not collapsed then render() end
            end)
        end
        local function toggle()
            if desktop~=box or not box.Visible or not layer.Visible or not gui.Enabled
                or gs.MenuIsOpen or UIS:GetFocusedTextBox() then return end
            collapsed=not collapsed
            if not collapsed and dirty then render() else fit() end
        end
        title.Activated:Connect(toggle)
        local context=Instance.new("InputContext")
        context.Name="RosterKeys"
        context.Sink=false
        context.Parent=box
        local action=Instance.new("InputAction")
        action.Type=Enum.InputActionType.Bool
        action.Name="ToggleRoster"
        action.Parent=context
        local binding=Instance.new("InputBinding")
        binding.KeyCode=Enum.KeyCode.Tab
        binding.Parent=action
        action.Pressed:Connect(toggle)

        local function add(p)
            if entries[p] or p.Parent~=Players then return end
            local row=text(list,"TextButton","User_"..p.UserId,0,0,6,36,13,cream)
            row.Selectable=false
            row.BackgroundColor3=p==lp and UI.color.press or UI.color.raised
            row.BackgroundTransparency=.15
            row:SetAttribute("Illuminated",true)
            UI.round(row,8)
            local name=text(row,"TextLabel","Display",9,2,14,17,15,cream)
            name.Text=p.DisplayName
            local badge=text(row,"TextLabel","Leader",0,2,9,17,12,UI.color.soft)
            badge.Text="Leader"
            badge.TextXAlignment=Enum.TextXAlignment.Right
            badge.Visible=false
            local note=text(row,"TextLabel","Details",9,17,14,17,13,UI.color.soft)
            note.FontFace=UI.medium
            local links={}
            entries[p]={row=row,links=links,key=p.DisplayName:lower(),name=name,badge=badge}
            local stat
            local function refresh()
                local rank=p:GetAttribute("Renown") or 0
                local info=stat and (stat.Name.." "..tostring(stat.Value)) or rank>0 and ("Lv. "..rank) or ""
                note.Text="@"..p.Name..(info~="" and "  ·  "..info or "")
            end
            table.insert(links,p:GetAttributeChangedSignal("Renown"):Connect(refresh))
            for _,key in {"FactionId","Faction","FactionTag","FactionColours","FactionLeader","FactionOfficer"} do
                table.insert(links,p:GetAttributeChangedSignal(key):Connect(invalidate))
            end
            -- A replicated stat folder can arrive after PlayerAdded.
            local function bindStat()
                local stats=p:FindFirstChild("leaderstats")
                stat=stats and (stats:FindFirstChildWhichIsA("IntValue") or stats:FindFirstChildWhichIsA("NumberValue"))
                if links.stat then links.stat:Disconnect() links.stat=nil end
                if stat then links.stat=stat.Changed:Connect(refresh) end
                refresh()
            end
            local function childChanged(o)
                if o.Name~="leaderstats" then return end
                if links.new then links.new:Disconnect() links.new=nil end
                if links.old then links.old:Disconnect() links.old=nil end
                if o.Parent==p then
                    links.new=o.ChildAdded:Connect(bindStat)
                    links.old=o.ChildRemoved:Connect(bindStat)
                end
                bindStat()
            end
            table.insert(links,p.ChildAdded:Connect(childChanged))
            table.insert(links,p.ChildRemoved:Connect(childChanged))
            local stats=p:FindFirstChild("leaderstats")
            if stats then childChanged(stats) end
            row.Activated:Connect(function()
                if p.Parent==Players and p.UserId>0 then pcall(gs.InspectPlayerFromUserId,gs,p.UserId) end
            end)
            refresh()
        end
        local function remove(p)
            local entry=entries[p]
            if not entry then return end
            for _,link in entry.links do link:Disconnect() end
            entries[p]=nil
            entry.row:Destroy()
        end
        local joined=Players.PlayerAdded:Connect(function(p) add(p) invalidate() end)
        local left=Players.PlayerRemoving:Connect(function(p) remove(p) invalidate() end)
        box.Destroying:Once(function()
            joined:Disconnect()
            left:Disconnect()
            for _,entry in entries do
                for _,link in entry.links do link:Disconnect() end
            end
            if desktop==box then
                desktop=nil
                task.defer(function() if gui.Parent and not desktop then sync() end end)
            end
        end)
        for _,p in Players:GetPlayers() do add(p) end
        if collapsed then fit() else render() end
        sync()
    end
end

local function draw()
 refreshChat=nil

 local gs=game:GetService("GuiService")
 local focused=gs.SelectedObject
 -- The controls can be rebuilt twice before the deferred effects row exists.
 if UIS.PreferredInput~=Enum.PreferredInput.Gamepad then restoreLuck=false
 elseif focused then restoreLuck=focused.Name=="TotalLuck" and focused:IsDescendantOf(effectGui) end
	if layer then layer:Destroy() end
	layer = K.box(root, 0, 0, 0, 0)
    layer.Name="HUDControls"
	local dims=gui.AbsoluteSize
	if dims.X<1 or dims.Y<1 then return end
	local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
 local scale=touch and math.min(math.clamp(root.UIScale.Scale*1.45,.82,1.22),dims.X/492,dims.Y/400) or math.min(root.UIScale.Scale,dims.X/540,dims.Y/580)
	local adjust=Instance.new("UIScale",layer)
	adjust.Scale=scale/math.max(.001,root.UIScale.Scale)
	local UW,UH=math.floor(dims.X/scale*.5),math.floor(dims.Y/scale*.5)
	local compact=UW<490 or UH<322 or touch
	local narrow=UW<410

	local ok,gear=pcall(HttpService.JSONDecode,HttpService,lp:GetAttribute("Gear") or "{}")
	if not ok or type(gear)~="table" then gear={} end
	local function go(id)



		openMenu(id)
	end
 local update,balance
 local gs=game:GetService("GuiService")
 local free=gs.TopbarInset
 local safeY=math.ceil(math.max(free.Max.Y,gs:GetGuiInset().Y))
 local inset=math.ceil(safeY/(scale*2))
 local phone,touchPlan
 if touch then
    safeY=math.max(safeY,44)
    local ready=free.Max.X>free.Min.X and free.Max.Y>0
    touchPlan=Landscape.measure(dims.X,dims.Y,safeY,ready and free.Min.X or 178,
        ready and free.Max.X or dims.X,lp:GetAttribute("P_ui"))
    if Landscape.active(dims.X,dims.Y,true) then
        layer:SetAttribute("Landscape",true)
        phone=touchPlan
    end
 end
 if touch then
    Landscape.place(restore,{x=8,y=safeY+8,w=124},root.UIScale.Scale)
 else
    local fit=restore:FindFirstChild("PhoneFit")
    if fit then fit:Destroy() end
    restore.Position=K.U2(7,41)
 end
 clockLabel,update,balance=Compact.summary(K,layer,UW,{
  look=lp:GetAttribute("Look"),coins=lp:GetAttribute("Crowns"),
  safeTop=inset,safeLeft=math.ceil(free.Min.X/(scale*2))+2,safeRight=math.max(0,math.ceil((dims.X-free.Max.X)/(scale*2)))+2,
  phone=touchPlan,scale=scale,room=lp:GetAttribute("Room") or "Grand Hall"
	},go) do
  local bar=layer:FindFirstChild("Vitals")
  local input=TCS:FindFirstChildOfClass("ChatInputBarConfiguration")
  if bar and input and not touch then
   local holder=layer
   local base=bar.Position
   local function placeVitals()
    if not holder.Parent then return end
    local pos,size=input.AbsolutePosition,input.AbsoluteSize
    local y=base.Y.Offset
    if input.Enabled then
     local origin=holder.AbsolutePosition
     local x=origin.X+base.X.Offset*scale
     if size.Y<=0 then
      y+=math.ceil(40/scale)
     elseif pos.X<x+224*scale and pos.X+size.X>x then
      y=math.max(y,math.ceil((pos.Y+size.Y+8-origin.Y)/scale))
     end
     local room=holder:FindFirstChild("Location")
     if room and room.Position.X.Offset<base.X.Offset+224 and y<room.Position.Y.Offset+56 and y+56>room.Position.Y.Offset then
      y=room.Position.Y.Offset+62
     end
    end
    bar.Position=UDim2.fromOffset(base.X.Offset,math.min(y,2*UH-64))
   end
   local links={}
   for _,prop in {"AbsolutePosition","AbsoluteSize","Enabled"} do
    table.insert(links,input:GetPropertyChangedSignal(prop):Connect(placeVitals))
   end
   holder.Destroying:Once(function() for _,link in links do link:Disconnect() end end)
   placeVitals()
  end
 end
 local wallet=lp:GetAttributeChangedSignal("Crowns"):Connect(function() balance(lp:GetAttribute("Crowns")) end)
 layer.Destroying:Once(function() wallet:Disconnect() end)
	local hum=lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		local function health() update(hum.Health,hum.MaxHealth) end
		local a=hum.HealthChanged:Connect(health)
		local b=hum:GetPropertyChangedSignal("MaxHealth"):Connect(health)
		layer.Destroying:Once(function() a:Disconnect() b:Disconnect() end)
		health()
	else update(0,100) end
	refreshClock()
	local mx=touch and UW-30 or UW-31
 local mid=math.floor(UH/2) local touchY=math.max(inset+68,math.floor(UH*.42)-12,layer.Vitals.Position.Y.Offset/2+32)
 local menuButton=Compact.button(K,layer,"menu","Menu",touch and 38 or 8,touch and touchY or mid-27,"Menu",function() go("home") end)
 if UIS.PreferredInput==Enum.PreferredInput.Gamepad then
    -- Use the connected pad's left-stick glyph and retain a short fallback.
    local hint=UI.panel(menuButton,"OpenMenuHint",58,8,32,32,8)
    local glyph=UIS:GetImageForKeyCode(Enum.KeyCode.ButtonL3)
    if glyph~="" then
        local image=Instance.new("ImageLabel")
        image.BackgroundTransparency=1
        image.Size=UDim2.fromScale(1,1)
        image.Image=glyph
        image.Parent=hint
    else
        K.px(hint,"L3",9,9,10,KC.gold,{al="center",max=17})
    end
 end
 if touch and sprintButton then sprintButton(layer,8,touchY*2-4,56) end

 local start=touch and touchY or mid-1
	weaponButton=nil
	local suit=ITEMS.byId[gear.armour or ""]
 local nextY=62
 local pad=UIS.PreferredInput==Enum.PreferredInput.Gamepad
 local function shortcut(parent,x,y,key)
  if touch then return end
  local tag=UI.key(parent,key,x*2-34,y*2+13,22)
  tag.Name="ActionHint"
  tag.BackgroundTransparency=UI.glass
 end
 if iconView then
    weaponButton=require(RP.RPQuickHands).mount(layer,gear,UW,UH,scale,touch,pad,iconView,phone)
 end
    Actions.mount(layer,gear,UW,UH,scale,touch,pad,function(pause,reason,auto)
        if reason=="Create character" then go("character") return end
        local r=ask("rollControl",(pause or auto) and {op="enable",enabled=auto==true} or {op="roll"})
        if not r.ok or pause or auto then crier(r.msg or "Try again shortly.",3) end
    end,function() go("rolls") end,itemView,phone)
 local worn
 if suit then
  local _,icon,state,tip=armourLook()
  shortcut(layer,mx,nextY,pad and "↑" or "H")
  worn=Compact.button(K,layer,icon or "cuirass","ArmourVisibility",mx,touch and touchY or nextY,tip or "Armour",nextLook,state)
  worn:SetAttribute("TipGap",44)
 end
 dock=gestures(layer,start)
 if not touch then
  Compact.dock(layer,"LeftDock",{menuButton,dock.Emotes})
  if worn then Compact.dock(layer,"RightDock",{worn}) end
 end
	local tracker=require(RP:WaitForChild("RPQuestTracker"))
    tracker.mount(layer,lp,touch,UH*2,function() go("pass") end,nil,touchPlan)
    if touchPlan then
        local group=layer
        local fold=Instance.new("TextButton")
        fold.Name="FoldShortcuts"
        fold.Text=""
        fold.BorderSizePixel=0
        fold.Size=UDim2.fromOffset(56,56)
        fold.Selectable=false
        fold.Parent=group
        require(RP.RPBlockUI).hud(fold,nil,7)
        local arrow=UI.icon(fold,"previous",16,16,24)
        local buttons={Vitals=group.Vitals,TrackedQuests=group.TrackedQuests,
            Sprint=group:FindFirstChild("Sprint"),Menu=group.Menu,Emotes=dock.Emotes,
            FoldShortcuts=fold,RollActions=group.RollActions,
            ArmourVisibility=group:FindFirstChild("ArmourVisibility")}
        Landscape.place(group.CrownClock,touchPlan.CrownClock,scale)
        local input=TCS:FindFirstChildOfClass("ChatInputBarConfiguration")
        local window=TCS:FindFirstChildOfClass("ChatWindowConfiguration")
        local lastChat,lastAt,lastLine,lastFocus,lastFold,lastQuests
        local function reflow()
            if not group.Parent then return end
            local at=Vector2.zero
            local line=0
            local ok,active=pcall(function() return SG:GetCore("ChatActive") end)
            lastChat=ok and active
            if not ok or active~=false then
                if window and window.Enabled and window.AbsoluteSize.Y>0 then
                    at=window.AbsolutePosition+window.AbsoluteSize-group.AbsolutePosition
                end
                if input and input.Enabled and input.AbsoluteSize.Y>0 then
                    local origin=input.AbsolutePosition-group.AbsolutePosition
                    line=origin.Y
                    at=at:Max(origin+input.AbsoluteSize)
                end
            end
            local royal=lp:GetAttribute("RoyalFocus")
            local quests=buttons.TrackedQuests:GetAttribute("HasQuests")
            if at==lastAt and line==lastLine and royal==lastFocus and touchFolded==lastFold and lastQuests==quests then return end
            lastAt,lastLine,lastFocus,lastFold,lastQuests=at,line,royal,touchFolded,quests
            local areas=Landscape.shortcuts(touchPlan,at.X,at.Y,line,royal,touchFolded,
                buttons.HelmetToggle,buttons.ArmourVisibility,buttons.Sprint,not quests)
            touchPlan.chat=at.X>0 and {x=0,y=line,right=at.X,bottom=at.Y} or nil
            group:SetAttribute("ChatBottom",at.Y)
            group:SetAttribute("ChatRight",at.X)
            group:SetAttribute("ChatLine",line)
            for key,rect in areas do
                local b=buttons[key]
                if key=="RollActions" and b then
                    local side=b.Size.Y.Offset
                    b.Size=UDim2.fromOffset(math.round(side*rect.w/rect.h),side)
                end
                Landscape.place(b,rect,scale)
            end
            group:SetAttribute("ShortcutsHidden",not areas.Menu)
            arrow.Rotation=areas.Menu and 0 or 180
            showGestures()
            lp:SetAttribute("HudRevision",(lp:GetAttribute("HudRevision") or 0)+1)
        end
        fold.Activated:Connect(function()
            if group~=layer then return end
            touchFolded=not group:GetAttribute("ShortcutsHidden")
            lastFold=nil
            reflow()
        end)
        buttons.TrackedQuests:GetAttributeChangedSignal("HasQuests"):Connect(reflow)
        local focus=lp:GetAttributeChangedSignal("RoyalFocus"):Connect(reflow)
        group.Destroying:Once(function() focus:Disconnect() end)
        if input or window then
            local links={}
            for _,source in {input,window} do
                for _,key in {"AbsolutePosition","AbsoluteSize","Enabled"} do
                    table.insert(links,source:GetPropertyChangedSignal(key):Connect(reflow))
                end
            end
            refreshChat=function()
                local ok,active=pcall(function() return SG:GetCore("ChatActive") end)
                if ok and active~=lastChat then reflow() end
            end
            group.Destroying:Once(function() for _,link in links do link:Disconnect() end end)
        end
        reflow()
    end
    local tray=Instance.new("Frame")
    tray.BackgroundTransparency=1
    tray.Name="Effects"
    tray.Size=UDim2.fromOffset(UW*2,UH*2)
    Instance.new("UIScale",tray).Scale=scale
    tray.Parent=effectGui
    mountCompass(layer)
    layer.Destroying:Once(function() tray:Destroy() end)
    local owner=layer
    if touch then
        local function syncTray() tray.Visible=not owner:GetAttribute("ShortcutsHidden") end
        owner:GetAttributeChangedSignal("ShortcutsHidden"):Connect(syncTray)
        syncTray()
    end
    navigation.playerList(layer,scale,UW,UH,touch,pad)
    tracker.mountEffects(tray,lp,UW*2,UH*2,touch,scale,phone,function()
        if not lp:GetAttribute("MenuVisible") and not lp:GetAttribute("EmotesOpen") then go("boosts") end
    end,restoreLuck and function(button)
        if layer~=owner or not button.Parent then return end
        restoreLuck=false
        if button.Visible and not gs.SelectedObject and UIS.PreferredInput==Enum.PreferredInput.Gamepad
            and not lp:GetAttribute("MenuVisible") and lp:GetAttribute("P_hud")~=false
            and not lp:GetAttribute("Creating") and not lp:GetAttribute("EmotesOpen") and not lp:GetAttribute("TourActive") then
            gs.SelectedObject=button
        end
    end or nil)
	showGestures()

 local tip=K.box(layer,0,0,UW,UH)
 tip.Name="Notification"

 refreshNotice=function()
  tip:ClearAllChildren()
  if crierText then
   local y=UH-22-math.max(lp:GetAttribute("HandsInset") or 0,lp:GetAttribute("RoyalInset") or 0,lp:GetAttribute("CombatInset") or 0)/(scale*2)
   if phone then
       local h=math.ceil(36*scale)
       local r=Landscape.panel(gui,lp.PlayerGui,{{310,h},{260,h},{218,h},{177,h},{138,h}},phone.top+4,math.max(phone.top+4,y*scale*2))
       if r then
           tip.Position=UDim2.fromOffset(math.round(r.x/scale),math.round(r.y/scale))
           K.tipBanner(tip,r.w/(2*scale),0,1,crierText)
           return
       end
       tip.Position=UDim2.fromOffset(0,0)
   end
   K.tipBanner(tip,UW,y,touch and 54 or 20,crierText) end
 end

	showGestures()
 refreshNotice()
end
local crierId = 0
crier=function(text, secs)
	crierId += 1
	local my = crierId
	crierText = copy.message(text)
 if refreshNotice then refreshNotice() end
 task.delay(secs or 6,function() if crierId==my then crierText=nil if refreshNotice then refreshNotice() end end end)
end
for _,key in {"RoyalInset","CombatInset","HandsInset","HudRevision"} do
 lp:GetAttributeChangedSignal(key):Connect(function() if refreshNotice and crierText then refreshNotice() end end)
end
-- A rotation can change the inset, preferred input and scale together.
-- Finish one rebuild before applying another size, even on first require.
local redrawQueued,redrawing=false,false
local function requestDraw()
    if redrawQueued then return end
    redrawQueued=true
    if redrawing then return end
    task.defer(function()
        redrawing=true
        repeat
            redrawQueued=false
            local ok,err=pcall(draw)
            if not ok then warn("[RPHud] Layout",err) break end
        until not redrawQueued
        redrawing,redrawQueued=false,false
    end)
end
root:GetAttributeChangedSignal("UW"):Connect(requestDraw)
root.UIScale:GetPropertyChangedSignal("Scale"):Connect(requestDraw)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(requestDraw)
game:GetService("GuiService"):GetPropertyChangedSignal("TopbarInset"):Connect(requestDraw)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(requestDraw)
for _,a in {"Look","Gear","Skin","FactionColours","HideHelmet","HideArmour"} do lp:GetAttributeChangedSignal(a):Connect(requestDraw) end
-- RPCompact reserves a fixed, scaled title box even if another overlay
-- borrows it. A room crossing changes only its caption.
lp:GetAttributeChangedSignal("Room"):Connect(function()
    local location=layer and layer:FindFirstChild("Location")
    local label=location and location:FindFirstChild("RoomName")
    if label then label.Text=lp:GetAttribute("Room") or "Grand Hall" else requestDraw() end
end)

-- the clock: the throne hour is the first 10 minutes of every hour (decision 2), on the server's clock
local wasOpen
task.spawn(function()
	while true do
		local open,left=refreshClock()
        if refreshChat then refreshChat() end
		if wasOpen ~= nil and open ~= wasOpen then
   if open then crier("Throne battle! Tap the crown.",8) end
		end
  if not open and math.floor(left)==300 then crier("Throne battle in 5 min.",8) end
		wasOpen = open

		task.wait(1)
	end
end)

-- ===== settings (kept in the profile) =====
local menuBindings={}
local function applySetting(k,v)
	if k=="rm" or k=="hud" or k=="allies" or k=="hideRolls" then lp:SetAttribute("P_"..k,v)
    elseif k=="bagKey" then
        local id="bag"
        lp:SetAttribute("P_bagKey",v)
        for _,e in MENUS do if e.id==id then e.key=v end end
        local binding=menuBindings[id]
        if binding then binding.KeyCode=Enum.KeyCode[v] end
	end
	if k == "ui" then lp:SetAttribute("P_ui", v)
	elseif k == "bubble" then local b = TCS:FindFirstChildOfClass("BubbleChatConfiguration") if b then b.TextSize = v end
	elseif k=="particles" then lp:SetAttribute("P_particles",v)
	elseif k=="glare" then
		lp:SetAttribute("P_glare",v)
		for _,e in Lighting:GetChildren() do
			if e:IsA("BloomEffect") or e:IsA("SunRaysEffect") then e.Enabled=v end
		end
	elseif k == "music" or k == "ambience" then lp:SetAttribute("P_" .. k, v) -- RPAmbience sets its sound groups from these
	end
end
local DEFAULTS = { rm=false,hud=true,hideRolls=false,allies=true,bagKey="B",ui = 1, bubble = 16, particles = true, glare = true, music = 1, ambience = 1 }
local function setting(k) local v = profile.settings and profile.settings[k] if v == nil then return DEFAULTS[k] end return v end

-- ===== menus =====
local mgui = Instance.new("ScreenGui")
mgui.Name = "RPMenu"; mgui.ResetOnSpawn = false; mgui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; mgui.DisplayOrder = 20
mgui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
mgui.Parent = lp.PlayerGui
mgui:SetAttribute("FullMenu",true)
local mroot = K.root(mgui)
do
    local style=require(RP:WaitForChild("RPMenuStyle"))
    style.apply(mgui)
    navigation.menuFill=style.backdrop(mgui)
    navigation.menuFill.Visible=false
end
local current, status = nil, ""
-- Keep B available to combat outside the menu, including while respawning.
navigation.backContext=Instance.new("InputContext")
navigation.backContext.Name="PageNavigation"
navigation.backContext.Enabled=false
navigation.backContext.Priority=1100
navigation.backContext.Sink=true
navigation.backContext.Parent=mgui
local input=Instance.new("InputContext")
input.Name="GearControls"
input.Parent=gui
sprintButton=require(RP:WaitForChild("RPSprint")).mount(lp,input,UIS)
local action=Instance.new("InputAction")
action.Name="ToggleWeapon"
action.Type=Enum.InputActionType.Bool
action.Parent=input
local binding=Instance.new("InputBinding")
binding.KeyCode=Enum.KeyCode.R
local padDraw=Instance.new("InputBinding")
padDraw.KeyCode=Enum.KeyCode.ButtonY padDraw.Parent=action
binding.Parent=action
action.Pressed:Connect(function() if not current and not lp:GetAttribute("TourActive") then toggleWeapon() end end)
lp.CharacterAdded:Connect(requestDraw)

local function clearPage()
    navigation.settingsEntry=nil
    navigation.refreshSeason=nil
    mroot.Position=UDim2.fromOffset(0,0)
    for _,obj in mroot:GetChildren() do if not obj:IsA("UIScale") then obj:Destroy() end end
end
local function closeMenu()
    local returnToClover=current=="boosts" and UIS.PreferredInput==Enum.PreferredInput.Gamepad
    navigation.generation+=1
    navigation.fromHome=false
    navigation.homeTile=nil
    navigation.backContext.Enabled=false
    local gs=game:GetService("GuiService")
    if gs.SelectedObject and gs.SelectedObject:IsDescendantOf(mroot) then gs.SelectedObject=nil end
    current,status=nil,""
    navigation.menuFill.Visible=false
    lp:SetAttribute("EmotesOpen",false)
    lp:SetAttribute("MenuVisible",nil)
    clearPage()
    if returnToClover then
        task.defer(function()
            local clover=effectGui:FindFirstChild("TotalLuck",true)
            if not current and effectGui.Enabled and clover and clover.Visible and clover:IsA("GuiButton") then
                game:GetService("GuiService").SelectedObject=clover
            end
        end)
    end
end
-- Never carry a counter dialog across a respawn. A downed player also
-- needs immediate access to the revive countdown and Give up button.
do
    local function counterOpen()
        return current=="auction" or current=="shop" or current=="bank" or current=="community"
    end
    local function watchCharacter(body)
        local function check()
            if lp.Character~=body or not current then return end
            if body:GetAttribute("Downed") or (counterOpen() and (body:GetAttribute("Cuffed") or body:GetAttribute("FallenAt"))) then closeMenu() end
        end
        for _,name in {"Downed","Cuffed","FallenAt"} do body:GetAttributeChangedSignal(name):Connect(check) end
        local hum=body:FindFirstChildOfClass("Humanoid") or body:WaitForChild("Humanoid",10)
        if hum and lp.Character==body then
            hum.Died:Once(function() if lp.Character==body and current then closeMenu() end end)
        end
    end
    lp.CharacterRemoving:Connect(function() if current then closeMenu() end end)
    lp.CharacterAdded:Connect(watchCharacter)
    if lp.Character then task.defer(watchCharacter,lp.Character) end
end
local scrollPositions={}
local function backMenu()
    if current=="fusion" and require(RP.RPFusionPanel).dismissReview() then return end
    if current=="auction" and scrollPositions.auction and scrollPositions.auction.back then scrollPositions.auction.back() return end
    if current=="bag" and navigation.index and navigation.index.bagPrompt then navigation.index.bagPrompt() return end

    if current=="bag" and scrollPositions.skin then scrollPositions.skin=nil openMenu("bag",true) return end
    if current=="bag" and navigation.dismissBag and navigation.dismissBag() then return end
    if current and navigation.fromHome then openMenu("home") else closeMenu() end
end

-- a scrolling list inside the content box; rows are laid in its own design units
local function list(p, c, rows)
	local sf = Instance.new("ScrollingFrame")
	sf.Position = K.U2(c.x, c.y); sf.Size = K.U2(c.w + 6, c.h)
	sf.BackgroundTransparency = 1; sf.BorderSizePixel = 0; sf.ScrollBarThickness = 6; sf.ScrollBarImageColor3 = KC.gold
	sf.CanvasSize = K.U2(0, rows); sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.Parent = p
	return sf
end

local BUILD = {}
navigation.dismissEmotes=function()
    if current=="emotes" then closeMenu() end
end
function BUILD.emotes(p,c)
    local view=K.box(p,c.x,c.y,c.w,c.h)
    view.Name="EmotePanel"
    local tiles={}
    local function choose(id)
        if current~="emotes" or not view.Parent then return end
        closeMenu()
        RP.Fight:FireServer("emote",id)
    end
    local cols=(c.portrait and c.h>c.w*.87) and 2 or 5
    local gap=c.h<144 and 3 or 5
    local bottom=math.max(c.mobile and math.ceil(38/c.pixels) or 25,22)
    local minimum=math.max(41,c.mobile and math.ceil(45/c.pixels) or 0)
    local th=math.max(minimum,(c.h-bottom)/(10/cols)-gap)
    local area=th*(10/cols)+gap*(10/cols-1)
    local host=view
    local available=c.w
    if area>c.h-bottom-gap+.5 then
        host=require(RP.RPAlbumUI).scroll(view,"EmoteChoices",0,0,c.w,math.max(25,c.h-bottom-gap),area)
        available-=5
    end
    local tw=(available+gap)/cols-gap
    for i,v in ipairs({{"Kneel","kneel"},{"Salute","salute"},{"At ease","ease"},{"Pledge","pledge"},{"Bow","bow"},{"Wave","wave"},{"Cheer","cheer"},{"Laugh","laugh"},{"Point","point"},{"Dance","dance"}}) do
        local b=Instance.new("TextButton")
        b.Name="Pose_"..v[2] b.Text="" b.BorderSizePixel=0
        b:SetAttribute("Illuminated",true)
        UI.round(b,8)
        UI.states(b,UI.color.raised,UI.color.press)
        b.Position=K.U2((i-1)%cols*(tw+gap),math.floor((i-1)/cols)*(th+gap))
        b.Size=K.U2(tw,th) b.Parent=host
        local cap=math.clamp(th*.26,15,23)
        K.px(b,v[1],tw*.5,th-cap*.5,math.min(cap*.61,12),KC.txt,{al="center",max=tw-4})
        table.insert(tiles,{button=b,id=v[2],width=tw,height=th-cap})
        b.Activated:Connect(function() choose(v[2]) end)
    end
    require(RP.RPAvatarPreview).attach(view,tiles,lp:GetAttribute("Look"))
    K.bevelBtn(view,0,c.h-bottom,c.w,bottom,"Stop","dark",function() choose("stop") end)
end
local selected,confirm,page,deal=nil,nil,1,nil
local filter="all"
local previews,order={},{}
local Workshop=require(RP:WaitForChild("RPWorkshop"))
local Sprites=require(RP:WaitForChild("RPItemSprites"))
local Assembly=require(RP:WaitForChild("RPAssembly"))
-- All compact equipment slots use the bag projection, including the hotbar.
-- Keep the model renderer for the paper doll and as a display fallback.
iconView=function(parent,x,y,w,h,it,code)
    if not it.uv then return itemView(parent,x,y,w,h,it,code,false) end
    return Sprites.icon(parent,it,lp,K.U2(x,y),K.U2(w,h),function(holder,edge)
        local side=edge/K.Z
        itemView(holder,0,0,side,side,it,code,false)
    end)
end
itemView=function(parent,x,y,w,h,it,code,large,blank)

	local key=(large and "detail:" or "tile:")..it.id.."|"..(blank and "workshop" or lp:GetAttribute("FactionColours") or "")
	local cached=previews[key]
	if cached then local old=table.find(order,key) if old then table.remove(order,old) table.insert(order,key) end end
	local vp=Instance.new("ViewportFrame")
	vp.Active=false vp.Name=it.id
	vp.Size=K.U2(w,h)
	vp.Position=K.U2(x,y)
	vp.BackgroundTransparency=1
	vp.Ambient=hex("b2b6c3")
	vp.LightDirection=Vector3.new(-.56,-.88,.8)
	vp.LightColor=hex("ffe9c9")
	vp.Parent=parent
	local figure=cached and cached:Clone() or Instance.new("Model")
	figure.Parent=vp
	if not cached then
	local ok,fc=pcall(HttpService.JSONDecode,HttpService,lp:GetAttribute("FactionColours") or "")
	if not ok or type(fc)~="table" or not fc.c1 then fc=nil end

	if it.uv then
  local model=Workshop.icon(it,not blank and fc or nil)
  model.Parent=figure
 elseif it.kind=="weapon" then
		local m=W3.weapon(figure,CFrame.identity,it.model,fc or false,it.id)
		m.WorldPivot=CFrame.identity
		W3.awaken(m,it.model,it.id,false)

	elseif it.kind=="shield" then
		local shield=W3.shield(figure,CFrame.new(),it.id=="seraphShield" and "seraphShield" or it.id=="romanScutum" and "scutum" or "heater",hex(fc and fc.c1 or "294596"),hex(fc and fc.c2 or "e3af46"),fc and fc.pat or "chevron")

	else
		if it.luck~=nil and it.extra then
			local function gem(x,y,w,h,z,col)
				local p=Instance.new("Part")
				p.Anchored=true p.Size=Vector3.new(w,h,.18) p.Color=hex(col) p.CFrame=CFrame.new(x,y,z) p.Parent=figure
			end
			local wide=it.kind=="neck" and .85 or .62
			for i=0,15 do
				local t=i*math.pi/8
				gem(math.cos(t)*wide,math.sin(t)*.67,.33,.31,0,"e9b64a")
			end
			local y=it.kind=="ring" and .66 or -.65
			gem(0,y,.65,.6,-.13,"744129")
			gem(0,y,.5,.5,-.25,it.kind=="ring" and "bd3040" or it.kind=="neck" and "ffae39" or "D6AD65")
			gem(.09,y+.09,.15,.15,-.36,"fff3bc")
		else
		local options={armour=it,fc=fc}
  if it.extra then options.armour=nil options[it.kind]=it.id end
		local spec=Looks.toChar(Looks.default(),options)
  if it.kind~="shirt" then spec.itemOnly=it.kind end
		RPChar.keepDecals(true)
		local m=RPChar.build(figure,CFrame.new(),spec)
  RPChar.keepDecals(false)
  if it.kind=="shirt" then
   for _,part in m:GetChildren() do
    if part:GetAttribute("Bone")=="Head" and part.Name~="Hood" then part:Destroy() end
   end
  end
		-- No secondary overlay on crafted armour.
		end
	end
	for _,v in figure:GetDescendants() do
		if v:IsA("Decal") then v.Transparency=0 elseif v:IsA("SurfaceGui") then v.Enabled=false end
	end
    local box,span
    local tilt=not large or blank and w>h*1.13
    if it.uv then
        box,span=Workshop.poseIcon(figure,it,tilt)
    else
        box,span=Workshop.previewBounds(figure)
        if tilt and (it.kind=="weapon" or it.kind=="ranged") and span.Y>span.X*1.72 then
            local pivot=box*CFrame.Angles(0,0,math.rad(32))*box:Inverse()
            figure:PivotTo(pivot*figure:GetPivot())
            box,span=Workshop.previewBounds(figure)
        end
    end
    figure:SetAttribute("PreviewCenter",box.Position)
    figure:SetAttribute("PreviewSpan",span)
 if #order>=16 then
		local oldest=table.remove(order,1)
		previews[oldest]:Destroy()
		previews[oldest]=nil
	end
	table.insert(order,key)
	previews[key]=figure:Clone()
    if it.uv then Assembly.display(previews[key],"icon|"..key,true) end
	end
    if it.uv then Assembly.display(figure,"icon|"..key) end
	local center,size=figure:GetAttribute("PreviewCenter"),figure:GetAttribute("PreviewSpan")
	local cam=Instance.new("Camera")
	cam.FieldOfView=30
	cam.Parent=vp
	vp.CurrentCamera=cam
	local dist=math.max(size.Y,size.X*h/w)*2.06+size.Z*.5
	cam.CFrame=CFrame.lookAt(center+Vector3.new(0,0,it.kind=="back" and dist or -dist),center)
end
requestDraw()
local Art=require(RP.RPJournalArt)
local function title(p,text,x,y,w,color)
	K.T(p,text,x+w/2,y,.79,color or KC.txt,{al="center",w=w,fit=true})
end
local function stats(code)
	return ITEMS.stats(code) or {tier=1,name="Common",color="ffffff",luck=0,gold=0}
end
local sending=false

local function request(id,action,arg)
 if sending or current~=id then return end
 local generation=navigation.generation
 sending=true
 local r=ask(action,arg)
 sending=false
 if (r.ok or r.reviewSale or r.bankReview) and r.crowns~=nil then profile=receipts:full(profile,r) end
 if current~=id or generation~=navigation.generation then return end

 if r.bankReview then scrollPositions.transfer=nil end
 if r.ok then
    if id=="bank" then scrollPositions.transfer=nil end
    if id=="shop" then scrollPositions.picked=nil scrollPositions.quantity=nil end
 end
 status=r.msg or (r.ok and "" or "Try again in a moment.")
 confirm=nil
 openMenu(id,true)
end
function BUILD.auction(p,c)
    local s=scrollPositions.auction
    if not s then s={} scrollPositions.auction=s end
    local generation=navigation.generation
    local function active()
        return current=="auction" and navigation.generation==generation and scrollPositions.auction==s
    end
    local function paint(message)
        if not active() then return end
        status=message or ""
        openMenu("auction",true)
    end
    local function send(a)
        if not active() or s.busy then return end
        local read=a.op=="browse" or a.op=="mine"
        s.busy=true
        s.writing=not read
        paint()
        task.defer(function()
            if read and not active() then return end
            local r=ask("auction",a)
            if r.rollState and r.inv then profile=receipts:full(profile,r) end
            if not active() then return end
            s.busy=false
            s.error=nil
            if read then
                if r.ok and r.auction then
                    s.data=r.auction
                    s.tab,s.page,s.kind,s.older=a.op,1,nil,a.key~=nil
                elseif not s.tab then
                    s.tab=a.op
                    s.error=r.msg or "Listings unavailable."
                end
                local notice=s.receipt or r.msg
                s.receipt=nil
                paint(notice)
            else
                if r.ok then
                    s.selected,s.input,s.review,s.data,s.page,s.kind=nil,nil,nil,nil,1,nil
                    s.tab=a.op=="buy" and "browse" or "mine"
                    s.receipt=r.msg
                    task.wait(.30)
                    send({op=s.tab})
                else
                    s.selected,s.input,s.review=nil,nil,nil
                    paint(r.msg)
                end
            end
        end)
    end
    if not s.tab and not s.busy then
        task.defer(function() if active() and not s.tab then send({op="browse"}) end end)
    end
    require(RP.RPAuctionPanel).mount(p,c,profile,s,iconView,send,paint)
end
for _,id in {"shop","bank"} do
    BUILD[id]=function(p,c)
        local pixels=2*mroot:FindFirstChildOfClass("UIScale").Scale
        local view=iconView
        local paint=require(RP.RPCounters)[id](p,c,profile,scrollPositions,pixels,view,request,function()
            if p.Parent and current==id and not sending then openMenu(id,true) end
        end)
        if id~="bank" then return end
        -- One read per due date, with one retry for a failed or premature
        -- snapshot. Preserve the budget across roll updates and resizes.
        local watch=scrollPositions.bankInterest
        if not watch then
            local generation=navigation.generation
            watch={attempts=0}
            scrollPositions.bankInterest=watch
            local function mature()
                watch.timer=nil
                if current~="bank" or generation~=navigation.generation or not watch.paint then return end
                if sending then watch.timer=task.delay(1.5,mature) return end
                watch.busy=true
                watch.attempts+=1
                local r=ask("profile")
                watch.busy=false
                if current~="bank" or generation~=navigation.generation or not watch.paint then return end
                if not sending and r.ok and r.bank then profile=receipts:full(profile,r) end
                watch.sync()
            end
            function watch.sync()
                local due=profile.bank and profile.bank.nextInterest
                if due~=watch.due then
                    if watch.timer then task.cancel(watch.timer) watch.timer=nil end
                    watch.due,watch.attempts=due,0
                end
                if not watch.paint then return end
                watch.paint(profile,watch.attempts>=2 and not watch.busy)
                if not due or watch.timer or watch.busy or watch.attempts>=2 then return end
                local delay=watch.attempts==0 and 1.25 or 6
                watch.timer=task.delay(math.max(delay,due-workspace:GetServerTimeNow()+.5),mature)
            end
        end
        watch.paint=paint
        watch.sync()
        p.Destroying:Once(function()
            if watch.paint~=paint then return end
            watch.paint=nil
            -- A synchronous remount reuses the pending deadline.
            task.defer(function()
                if not watch.paint and watch.timer then task.cancel(watch.timer) watch.timer=nil end
            end)
        end)
    end
end
local function rewardText(luck,gold)
    local parts={}
    if luck and luck>0 then table.insert(parts,"+"..luck.."% Luck") end
    if gold and gold>0 then table.insert(parts,"+"..gold.." crowns") end
    return table.concat(parts,"   ")
end
local function bagTitle(state)
    if not state or not state.size then return "Bag" end
    return "Bag   "..state.size.."/"..(state.capacity or RollTree.capacity(state.rolls))
end
function navigation.dismissBag()
    if not selected then return false end
    if not sending then
        selected,confirm=nil,nil
        openMenu("bag",true)
    end
    return true
end
local function inventory(p,c,id)
    local src=profile
    local scrollKey=id..filter
	local function reset()
        scrollPositions[scrollKey]=0
		page,selected,confirm=1,nil,nil

		openMenu(id,true)
	end
    local tactile=c.touch
    local pixels=2*mroot:FindFirstChildOfClass("UIScale").Scale
    local rowH=tactile and math.clamp(math.ceil(42/pixels)-2,22,48) or 18
    local function btn(x,y,w,txt,fn,on)
        return K.bevelBtn(p,x,y,w,rowH,txt,on and "gold" or "dark",fn,{sc=tactile and math.min(1,24/rowH) or .75})
    end
	if id=="trade" then
		local d=deal
		local function btn(x,y,w,txt,fn,on)
			K.bevelBtn(p,x,y,w,rowH,txt,on and "go" or "dark",fn,{sc=tactile and math.min(1,24/rowH) or .75})
		end
		if not d then
			local others={}
			local function nameOrder(a,b) return a.Name:lower()<b.Name:lower() end

			local fieldH=tactile and rowH or 22
            local step=tactile and math.max(38,rowH+8) or 28
            local query=Instance.new("TextBox")
			query.Name="PlayerSearch" query.Position=K.U2(c.x,c.y) query.Size=K.U2(c.w-4,fieldH)
			query.Text=scrollPositions.playerSearch or "" query.PlaceholderText="Name or @username"
			query.TextColor3=KC.txt query.PlaceholderColor3=UI.color.faint
			query.TextXAlignment=Enum.TextXAlignment.Left
			Instance.new("UIPadding",query).PaddingLeft=UDim.new(0,12)
			query.BackgroundColor3=hex("121215") query.BorderSizePixel=0
			query.TextSize,query.FontFace=K.fontPx(tactile and 1.24 or .9)
			query.ClearTextOnFocus=false query.Parent=p
			local sf=list(p,{x=c.x,y=c.y+fieldH+4,w=c.w-6,h=c.h-fieldH-4},0)
			local matches={}
			local pool={}
            local firstShown
			local function paint()
    local rowHeight=math.max(1,sf.AbsoluteCanvasSize.Y/math.max(1,#matches))
				local first=math.max(1,math.floor(sf.CanvasPosition.Y/rowHeight))
                if firstShown==first then return end
                firstShown=first
				for i=1,math.ceil(c.h/step)+3 do
					local index=first+i-1
					local u=matches[index]
					local cell=pool[i]
					if not cell and u then
						local f=K.box(sf,0,0,c.w-9,step-2)
						K.R(f,0,0,c.w-9,step-2,hex("1C1D21"))
						local icon=Instance.new("ImageLabel",f)
						icon.Position=K.U2(2,(step-24)/2) icon.Size=K.U2(22,22)
						icon.BackgroundColor3=hex("27292F") icon.BorderSizePixel=0
						cell={frame=f,icon=icon,label=K.T(f,"",30,step*.5-12,tactile and 1.12 or .9,KC.txt,{w=c.w-128,fit=true}),handle=K.T(f,"",30,step*.5+1,tactile and 1 or .77,hex("F7F7F8"),{w=c.w-128,fit=true})}
						K.bevelBtn(f,c.w-94,3,80,step-9,"Invite","go",function()
							if cell.player then request(id,"trade",{op="invite",target=cell.player.UserId}) end
						end)
						pool[i]=cell
					end
					if cell then
						cell.frame.Visible=u~=nil
						cell.player=u
						if u then
							cell.frame.Position=K.U2(0,(index-1)*step)
							cell.label.Text=u.DisplayName or u.Name
							cell.handle.Text="@"..u.Name
							cell.icon.Image="rbxthumb://type=AvatarHeadShot&id="..u.UserId.."&w=150&h=150"
						end
					end
				end
			end
			local empty=Guide.text(sf,"",0,math.max(20,c.h*.37),c.w-12,20,12,KC.dim)
			local tradeIcon=require(RP.RPBookStyle).seal(sf,"trade",c.w*.5,math.max(1,c.h*.37-34),26)
			local function search(keepScroll)
                firstShown=nil
				scrollPositions.playerSearch=query.Text
                local term=query.Text:lower():gsub("^%s*@?",""):gsub("%s+$","")
				table.clear(matches)
				for _,u in others do
					if u.Name:lower():find(term,1,true) or (u.DisplayName or ""):lower():find(term,1,true) then table.insert(matches,u) end
				end
                empty.Text=#others==0 and "No other players" or "No matches"
				empty.Visible=#matches==0
				tradeIcon.Visible=empty.Visible
				sf.CanvasSize=K.U2(0,#matches==0 and c.h-fieldH-4 or #matches*step)
				if keepScroll~=true then sf.CanvasPosition=Vector2.zero end
				paint()
			end
			query:GetPropertyChangedSignal("Text"):Connect(search)
			sf:GetPropertyChangedSignal("CanvasPosition"):Connect(paint) sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(paint)
			local function refreshPlayers(leaving)
				table.clear(others)
				for _,u in Players:GetPlayers() do
					if u~=lp and u~=leaving then table.insert(others,u) end
				end
				table.sort(others,nameOrder)
				search(true)
			end
			if Players.PlayerAdded and Players.PlayerRemoving then
				local joined=Players.PlayerAdded:Connect(function() refreshPlayers() end)
				local left=Players.PlayerRemoving:Connect(refreshPlayers)
				sf.Destroying:Once(function() joined:Disconnect() left:Disconnect() end)
			end
			refreshPlayers()
			return
		end
		local function send(op,item,index)
			if deal~=d or not p.Parent or (d.locked and (op=="add" or op=="remove")) then return end
			request(id,"trade",{op=op,key=d.key,rev=d.rev,id=item and item.id,code=item and item.code,index=index})
		end
		if not d.accepted then
			local mid=c.y+c.h*.4
			Guide.text(p,d.first and "Waiting for @"..d.other or "@"..d.other.." wants to trade with you",c.x,mid-29,c.w,23,12.5,KC.gold)
			if not d.first then btn(c.x+c.w/2-96,mid,94,"Accept",function() send("accept") end,true) end
			btn(c.x+c.w/2+(d.first and -47 or 2),mid,94,d.first and "Cancel" or "Decline",function() send("cancel") end)
			return
		end
		local own={}
		for _,a in ipairs(d.mine) do local k=a.id..":"..a.code own[k]=(own[k] or 0)+1 end
		local available={}
		for _,it in ITEMS.LIST do
			if not profile.inv or not profile.inv[it.id] then continue end
			for code,n in (profile.stacks or {})[it.id] or {base=1} do
				local key=it.id..":"..code
				local worn=(profile.gear or {})[it.slot or it.kind]==it.id and ((profile.worn or {})[it.slot or it.kind] or "base")==code
				local left=n-(own[key] or 0)-(worn and 1 or 0)
				if left>0 and ITEMS.free(profile,{id=it.id,code=code}) then
					table.insert(available,{id=it.id,code=code,n=left,tier=stats(code).tier})
				end
			end
		end
		table.sort(available,function(a,b)
			if a.tier~=b.tier then return a.tier>b.tier end
			if a.id~=b.id then return a.id<b.id end
			return a.code<b.code
		end)
        local gift=#d.mine>0 and #d.theirs==0
        local text=d.ready and "Undo confirmation" or d.locked and (gift and (confirm==d.rev and "Gift anyway" or "Confirm gift") or "Confirm exchange") or "Lock offer"
        local function confirmDeal()
            if sending or deal~=d or not p.Parent then return end
            if d.locked and gift and not d.ready and confirm~=d.rev then
                confirm=d.rev status="" scrollPositions.notice=nil
                openMenu(id,true)
                return
            end
            send("confirm")
        end
        if tactile then
            require(RP.RPTradeTouch)(p,c,d,available,scrollPositions,iconView,send,
                function() openMenu(id,true) end,confirmDeal,text,not d.ready and not gift)
            return
        end
		local half=(c.w-4)/2
  local pitch=math.clamp(math.floor((c.h-94)/4),21,31)
		local function tile(parent,x,y,w,h,a,press)
			local it=ITEMS.byId[a.id]
			local s=stats(a.code)
			local col=hex(s.color)
			K.R(parent,x,y,w,h,hex(parent==p and (press and "1C1D21" or "1C1D21") or "1C1D21"))
			K.R(parent,x,y,1.5,h,col)
			iconView(parent,x+2,y+1,h-2,h-2,it,a.code)
			title(parent,ITEMS.collections.title(it,s.tier)..((a.n or 1)>1 and " x"..a.n or ""),x+h,y+1,w-h-2,KC.txt)
			if h>=26 then title(parent,s.name,x+h,y+9,w-h-2,col) end
			local luck,gold=ITEMS.contribution(it,a.code)
			title(parent,(h<26 and s.name.."  " or "").."+"..luck.."% Luck  +"..gold.." cr",x+h,y+h-9,w-h-2,h<26 and col or KC.dim)
			if press then
				local hit=Instance.new("TextButton")
				hit.BackgroundTransparency=1 hit.Text="" hit.Position=K.U2(x,y) hit.Size=K.U2(w,h) hit.ZIndex=6 hit.Parent=parent
				hit.Activated:Connect(press)
			end
		end
		for i,offer in ipairs({d.mine,d.theirs}) do
			local x=c.x+(i-1)*(half+4)
			local ready=if i==1 then d.ready else d.otherReady
			local accent=i==1 and KC.gold or KC.sec
			local badge=math.min(59,half*.38)
			local value=0 for _,a in offer do value+=ITEMS.quote(a.id,a.code) end
			title(p,(i==1 and "You" or "@"..d.other).."  ~"..value.." cr",x+2,c.y+3,half-badge-4,accent)
			title(p,#offer.."/8"..(ready and "  Ready" or "  Open"),x+half-badge,c.y+3,badge,ready and UI.color.ok or KC.sec)
			local w=(half-2)/2
			for j=1,8 do
				local a=offer[j]
				local xx=x+(j-1)%2*(w+2)
				local y=c.y+17+math.floor((j-1)/2)*pitch
				if a then tile(p,xx,y,w,pitch-2,a,not d.locked and i==1 and function() send("remove",nil,j) end or nil)
				else K.R(p,xx,y,w,pitch-2,hex(i==1 and "1C1D21" or "1C1D21")) end
			end
		end
		local y=c.y+18+pitch*4
		title(p,d.locked and "Locked   /   Check both offers before confirming" or #available==0 and "No spare items • Unequip items to offer them" or "Your bag   •   Tap to add   /   Tap your offer to remove",c.x,y,c.w,KC.gold)
  local cols=c.w<420 and 2 or 3
  local total=math.ceil(#available/cols)*31
  local height=c.y+c.h-y-37
  local sf=list(p,{x=c.x,y=y+13,w=c.w-6,h=height},total)
  local function unit()
   local measured=sf.AbsoluteCanvasSize.Y/math.max(1,height,total)
   return measured>0 and measured or 2
  end
		sf.Name="TradeBag"
  local width=(c.w-8)/cols
		local key="trade"..d.key
        local drawn={}
        local from,to=1,0
        local function paint()
            local yScroll=sf.CanvasPosition.Y
            scrollPositions[key]=yScroll
            local pos=yScroll/unit()
            -- Same inclusive bounds as the tile test, in rows. A partial
            -- final row has fewer items and the last index stops there.
            local first=math.max(0,math.ceil((pos-40)/31))*cols+1
            local last=math.min(#available,(math.floor((pos+c.y+c.h-y)/31)+1)*cols)
            if first==from and last==to then return end
            for i=from,to do
                if (i<first or i>last) and drawn[i] then
                    drawn[i]:Destroy()
                    drawn[i]=nil
                end
            end
            from,to=first,last
            for i=first,last do
                if drawn[i] then continue end
                local a=available[i]
                local top=math.floor((i-1)/cols)*31
                local frame=K.box(sf,(i-1)%cols*width,top,width-2,29)
                drawn[i]=frame
                tile(frame,0,0,width-2,29,a,function() scrollPositions[key]=sf.CanvasPosition.Y send("add",a) end)
            end
        end
  sf.CanvasPosition=Vector2.new(0,math.clamp(scrollPositions[key] or 0,0,math.max(0,total-height)*unit()))
  sf:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(paint) sf:GetPropertyChangedSignal("CanvasPosition"):Connect(paint) paint()
        btn(c.x,c.y+c.h-20,d.locked and half/2-2 or half,"Cancel",function() send("cancel") end)
        if d.locked then btn(c.x+half/2,c.y+c.h-20,half/2,"Unlock",function() send("unlock") end) end
        btn(c.x+half+4,c.y+c.h-20,half,text,confirmDeal,not d.ready and not gift)
		return
	end
	local y=c.y
    local sales=require(RP.RPBulkSale)
    local function saleBadge(parent,w,h,item,code,worn,stackLocked)
        local locked=stackLocked or sales.locked(profile,item.id,code)
        parent:SetAttribute("SaleLocked",locked)
        if not locked then return false,0 end
        local side=math.min(h*.40,math.max(10,math.ceil(14/pixels)))
        local x=worn and item.kind=="armour" and not tactile and 1 or w-side-1
        local badge=K.R(parent,x,worn and 1 or h-side-1,side,side,hex("1C1D21"))
        badge.Name="SaleLock"
        badge.ZIndex=3 badge.Active=false badge.Selectable=false
        Art.round(badge,2.4)
        local glyph=require(RP.RPVector).draw(badge,"padlock",.5,.5,side-1,KC.gold)
        glyph.ZIndex=4 glyph.Active=false glyph.Selectable=false
        return true,side
    end
    local low=tactile and c.h<236 and c.w>=370
    local exhibit=require(RP.RPBagShowcase)
    local wide=exhibit.layout(p,c,pixels,rowH,src,lp)
    if wide then low=false end
    if not wide and not low then
  local luck,gold=ITEMS.bonus(profile) local tabWidth=math.min(96,c.w*.30)
        if c.w<370 then
            local purse=Guide.money(p,c.x,y,tabWidth,18,profile.crowns)
            if purse then purse.Name="Crowns" end
        else title(p,"Equipment",c.x,y+4,tabWidth,KC.gold) end
        local total=rewardText(luck,gold)
        if total~="" then
            if tactile then
                Guide.text(p,total,c.x+tabWidth+4,y,c.w-tabWidth-6,18,12.4,KC.sec,Enum.TextXAlignment.Right)
            else
                title(p,"Gear bonus   ·   "..total,c.x+tabWidth+6,y+4,c.w-tabWidth-8,KC.dim)
            end
        end
		y+=22
    end
	local left=c.x
    local compact=c.w<370
    do
		local pane=compact and c.w or low and math.max(3*rowH+15,math.floor(c.w*.337)) or math.floor(c.w*.343)
		local ph=compact and math.clamp(c.h*.17,math.max(43,rowH+8),59) or c.y+c.h-y-1
        if wide then pane=wide.hero else
		K.kitCard(p,c.x,y,pane,ph)
		K.R(p,c.x+2,y+2,pane-4,1,KC.gold)
		if not compact then
            local title=lp.DisplayName
            if low then
                local bonus=rewardText(ITEMS.bonus(profile))
                if bonus~="" then title=bonus end
            end
            K.px(p,title,c.x+pane/2,y+10,9,KC.gold,{al="center",max=pane-12})
        end
        end
		local equipment=ITEMS.SLOTS
  local labels=not tactile and UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse and {"Armour","1  Melee","2  Ranged"} or {"Armour","Melee","Ranged"}
  local pitch=compact and (pane*.79-5)/3 or low and (pane-6)/3 or (ph-39)/3
  local size=compact and math.min(ph-7,pitch-4) or low and math.min(pitch-3,rowH+8) or math.min(pitch-4,pane*.255)
        if wide then
            equipment={"weapon","armour","ranged"}
            labels={"Melee","Armour","Ranged"}
            size=wide.side
        end
  local armour
		for i,slot in equipment do
			local worn=ITEMS.byId[(src.gear or {})[slot]]
			local code=(src.worn or {})[slot] or "base"
			local hidden=slot=="armour" and lp:GetAttribute("HideArmour")
			if slot=="armour" and not hidden then armour=worn and ITEMS.byId[(src.skins or {}).armour or ""] or worn end
			local x=compact and (c.x+pane*.21+(i-1)*pitch+(pitch-size)*.5) or low and (c.x+3+(i-1)*pitch+(pitch-size)/2) or c.x+5
   local top=compact and (y+(ph-size)*.5) or low and (y+ph-size-21) or y+20+(i-1)*pitch+(pitch-size)*.5
            if wide then
                x=c.x+3+(i-1)*((pane-6-size)/2)
                top=y+wide.top
            end
   local active=worn and src.activeHand==slot
			local tint=worn and hex(ITEMS.tint[worn.tier]) or hex("27292F")
			local cell=K.box(p,x,top,size,size)
            local focusSlot=exhibit.tile(cell,size,size,active,worn and tint or nil,false)

			if worn then
				iconView(cell,1,1,size-2,size-(tactile and 15 or 12),worn,code)
    saleBadge(cell,size,size,worn,code,true)
    local label=labels[i]..(active and " *" or "")
    if tactile then
        Guide.text(cell,label,1,size-15,size-2,14,10.2,active and KC.gold or KC.sec)
    else
        K.T(cell,label,size/2,size-10,.69,active and KC.gold or KC.sec,{w=size-2,fit=true,al="center"})
    end
			else
				local symbol=slot=="ranged" and "bow" or slot=="weapon" and "drawSword" or "cuirass"
				local band=tactile and 14 or 9
                local iconSize=math.max(8,math.min(size*.68,size-(tactile and 18 or 14)))
                require(RP.RPVector).draw(cell,symbol,(size-iconSize)/2,(size-band-iconSize)/2,iconSize,hex("BABBC1"))
				if tactile then Guide.text(cell,labels[i],1,size-14,size-2,14,10.2,KC.sec)
                else K.T(cell,labels[i],size/2,size-10,.69,KC.sec,{w=size-2,fit=true,al="center"}) end
			end
			local hit=Instance.new("TextButton")
			hit.Name=slot hit.Text="" hit.BackgroundTransparency=1 hit.Size=UDim2.fromScale(1,1) hit.ZIndex=5 hit.Parent=cell

            hit.MouseEnter:Connect(function() focusSlot(true) end)
            hit.MouseLeave:Connect(function() focusSlot(false) end)
            hit.SelectionGained:Connect(function() focusSlot(true) end)
            hit.SelectionLost:Connect(function() focusSlot(false) end)
            if worn and not compact and not tactile then
				local tip
				local function hide() if tip then tip:Destroy() tip=nil end end
				local function show()
					hide()
					local luck,gold=ITEMS.contribution(worn,code)
					tip=K.R(p,c.x+3,y+1,pane-6,17,hex("121215"))
					tip.ZIndex=12 tip.Name="WornTip" tip.Active=false
                    local bonus=rewardText(luck,gold)
                    local info=worn.name..(bonus~="" and "   /   "..bonus or "")
     if slot~="armour" then info=worn.name..(active and "  /  Active" or "  /  Select to use") end
     K.T(tip,info,3,4,.8,KC.gold,{w=pane-12,fit=true})
				end
				hit.MouseEnter:Connect(show) hit.MouseLeave:Connect(hide)
				hit.SelectionGained:Connect(show) hit.SelectionLost:Connect(hide)
			end
			hit.Activated:Connect(function()
				if worn and slot~="armour" and not active then
     local r=ask("selectHand",slot)
     if r and r.ok then profile=receipts:full(profile,r) status=worn.name.." selected" else status="Cannot switch weapons right now." end
    end

    scrollPositions.onlyFav=nil scrollPositions.query=""
    filter="all"
    scrollPositions.section=slot
				selected=worn and worn.id..":"..code or nil confirm=nil
				openMenu(id,true)
			end)
			if slot=="armour" and worn and not tactile then
				local s=math.min(18,size*.49)
				eye(cell,size-s,0,s,function()
					local success=nextLook()
     status=success and "" or "Try again."
					if current==id then openMenu(id,true) end
				end)
			end
		end
        if not (wide and wide.avatar) then
		local vp=Instance.new("ViewportFrame")
		vp.Name="CharacterPortrait"
		local vw,vh=compact and (pane*.21-4) or (pane-2*size-14),compact and ph-7 or ph-52
		vp.Position=compact and K.U2(c.x+3,y+4) or K.U2(c.x+size+7,y+24)
        if low then
            vw,vh=pane-8,math.max(16,ph-size-48)
            vp.Position=K.U2(c.x+4,y+21)
        end
        if wide then
            vw,vh=pane-4,wide.vh
            vp.Position=K.U2(c.x+2,y+wide.top+size+2)
        end
		vp.Size=K.U2(vw,vh)
		vp.BackgroundTransparency=1 vp.Ambient=hex("c8c0bb") vp.LightDirection=Vector3.new(.45,-1,.6) vp.Parent=p
		local ok,fc=pcall(HttpService.JSONDecode,HttpService,lp:GetAttribute("FactionColours") or "")
  local opts={shirt=src.gear.shirt,armour=armour,fc=ok and fc or nil,back=src.gear.back,tabard=src.gear.tabard,hideHelmet=lp:GetAttribute("HideHelmet")}
		RPChar.keepDecals(true)
		local model
  if armour and armour.uv then
   local base=opts.hideHelmet and RPChar.build(nil,CFrame.identity,Looks.toChar(profile.look or Looks.default(),{})) or nil
   model=require(RP.RPWorkshop).armour(armour,opts.hideHelmet,base,true,true,opts.fc)
   model.Parent=vp
  else
   model=RPChar.build(vp,CFrame.identity,Looks.toChar(profile.look or Looks.default(),opts))
  end
		RPChar.keepDecals(false)
		for _,v in model:GetDescendants() do
			if v:IsA("Decal") then v.Transparency=0 elseif v:IsA("SurfaceGui") then v.Enabled=false end
		end
		local center,extent=Workshop.previewBounds(model)
		local cam=Instance.new("Camera",vp) cam.FieldOfView=31 vp.CurrentCamera=cam
		local dist=math.max(extent.Y,extent.X*vh/math.max(1,vw))*1.96+extent.Z*.5
		cam.CFrame=CFrame.lookAt(center.Position+Vector3.new(0,0,-1)*dist,center.Position)
        end
        if wide then left=wide.left
        elseif compact then
            y+=ph+5
        else
            if tactile then
                local purse=Guide.text(p,RollTree.money.short(profile.crowns).." cr",c.x+3,y+ph-19,pane-6,17,11.8,KC.gold)
                purse.Name="Crowns" purse:SetAttribute("Suffix"," cr")
            else title(p,RollTree.money.short(profile.crowns).." crowns",c.x+3,y+ph-16,pane-6,KC.gold) end
            left+=pane+6
        end
	end

    local q=scrollPositions.query or ""
    local rows=BagGrid.stacks(src,filter,q,scrollPositions.onlyFav)
    scrollPositions.bagChanged=nil
    scrollPositions.bagSync=nil
    local width=c.x+c.w-left
    local dx,dw=left,width
    if wide then width,dx,dw=wide.width,wide.dx,wide.dw end
    -- In a shallow landscape window the selected card replaces the search
    -- row. Tapping the selection or its close button returns to the search.
    -- The stable key is the physical copy, never the stack's changing index.
    local chosen,picked,copyIndex
    if selected then
        for _,row in rows do
            for index,copy in row.copies do
                if copy.key==selected then
                    chosen,picked,copyIndex=row,copy,index
                    break
                end
            end
            if chosen then break end
        end
        if not chosen then selected=nil end
    end
    local multiple=chosen and #chosen.copies>1
    local detailH=multiple and math.max(40,rowH+2) or math.max(31,rowH)
    if not wide and c.landscape and chosen and (c.y+c.h-y-rowH-detailH-13)*pixels<35 then
        -- Share a very short screen between the tile, details and actions.
        -- Bevel buttons include three extra units around the painted label.
        local share=math.max(36,math.floor((c.y+c.h-y-10)/3))
        rowH=math.min(rowH,share-3)
        detailH=math.min(detailH,share)
    end
    local hideSearch=not wide and tactile and chosen and c.y+c.h-y < rowH*2+detailH+15+math.ceil(50/pixels)
    if not hideSearch then
		local search=Instance.new("TextBox")
        local typeX=left+width+4
        search.Name="ItemSearch" search.Position=K.U2(left,y) search.Size=K.U2(typeX-left-4,rowH)
		search.Text=q search.PlaceholderText="Search" search.ClearTextOnFocus=false
		search.TextColor3=KC.txt search.PlaceholderColor3=KC.dim search.BackgroundColor3=hex("1C1D21") search.BorderSizePixel=0
		search.TextSize,search.FontFace=K.fontPx(tactile and 1.28 or .92) search.Parent=p
        if wide then
            search.BackgroundColor3=hex("121215")
            search.BackgroundTransparency=.24
            search.PlaceholderText="Search the bag"
            search.PlaceholderColor3=hex("BABBC1")
            search.TextColor3=hex("F7F7F8")
            local pad=Instance.new("UIPadding")
            pad.PaddingLeft=UDim.new(0,8) pad.PaddingRight=UDim.new(0,8) pad.Parent=search
        end
		search:GetPropertyChangedSignal("Text"):Connect(function()
            -- Keep the draft across a viewport rebuild. Apply filters on submit.
            if current==id and search.Parent then scrollPositions.query=search.Text end
        end)
        -- FocusLost may precede the release of a filter button. Leave
        -- the old controls mounted until Activated has dispatched the tap.
        local function finishSearch()
            if current~=id or not search:IsDescendantOf(mroot) or search:IsFocused() or scrollPositions.bagPress then return end
            if q~=search.Text then reset()
            elseif scrollPositions.bagChanged and not sending and not confirm then openMenu(id,true) end
        end
        search.FocusLost:Connect(function() task.defer(finishSearch) end)

    end
    -- Category changes never switch weapons or unequip a worn copy.
    local bottom=c.y+c.h-rowH-2
    local listY=hideSearch and y or y+rowH+4
    local height=math.max(18,c.y+c.h-listY-4-(not wide and selected and rowH+detailH+7 or 0))
    local cols,pitch,bh=BagGrid.dimensions(width,pixels,tactile)
    local stride=bh+2
    if wide then
        local usable=width-5
        cols=math.clamp(math.round(usable/(height*.265)),3,5)
        -- Keep a readable silhouette on landscape phones, including when
        -- a controller or a keyboard makes touch the secondary input.
        local maxCols=math.clamp(math.floor(usable*pixels/59),2,5)
        cols=math.min(cols,maxCols)
        pitch=usable/cols
        stride=pitch
        bh=pitch-4
    elseif compact and not c.landscape then
        -- The portrait grid has the entire row. Four legible tiles are
        -- preferable to shrinking them to the smallest tap target.
        local usable=math.max(1,width-6)
        local wanted=math.clamp(math.floor(usable*pixels/82),3,5)
        cols=math.min(cols,wanted)
        pitch=usable/cols
        stride=math.min(pitch,math.max(stride,height-2))
        bh=stride-2
    elseif c.landscape then
        stride=BagGrid.fitRows(height,stride,pixels)
        bh=stride-2
    end
	local list=Instance.new("ScrollingFrame")
	list.Name="ItemCategories"
	list.BackgroundTransparency=1 list.BorderSizePixel=0
	list.Position=K.U2(left,listY) list.Size=K.U2(width,height)
	list.ScrollBarThickness=6 list.ScrollBarImageColor3=KC.gold
	list.ScrollingDirection=Enum.ScrollingDirection.Y
	list.CanvasSize=UDim2.new()
	list.Parent=p
    -- Everything on one page: armour, then weapons, then ranged weapons.
    local slots={}
    local offset=0
    local sections={}
    local decor={}
    local headH=math.max(wide and 17 or 15,tactile and 17 or 0)
    local function arrange()
    slots,offset,sections={},0,{}
    for _,obj in decor do obj:Destroy() end
    table.clear(decor)
    for _,group in {{"armour","Armour","cuirass"},{"weapon","Weapons","drawSword"},{"ranged","Ranged","bow"}} do
        local first,total=#slots,0
        local top=offset
        for _,row in rows do
            if row.it.kind~=group[1] then continue end
            local n=#slots-first
            table.insert(slots,{row=row,x=n%cols*pitch,y=top+headH+math.floor(n/cols)*stride})
            total+=row.count
        end
        local n=#slots-first
        if n==0 and (q~="" or #rows==0) then continue end
        sections[group[1]]=top
        local head=K.box(list,0,top,width-7,headH)
        head.Name="Section_"..group[1]
        table.insert(decor,head)
        require(RP.RPVector).draw(head,group[3],1,(headH-10)*.5,10,KC.gold)
        Guide.text(head,group[2],15,0,width*.6,headH,12,KC.txt,Enum.TextXAlignment.Left).Name="Title"
        Guide.text(head,total==0 and "None yet" or total==1 and "1 item" or total.." items",width*.6,0,width*.4-9,headH,10.5,KC.dim,Enum.TextXAlignment.Right).Name="Total"
        offset=top+headH+math.ceil(n/cols)*stride+(n>0 and 5 or 2)
        if n>0 and n%cols~=0 then
            for i=n%cols,cols-1 do
                local w=pitch-(wide and 4 or 2)
                local empty=K.box(list,i*pitch,slots[#slots].y,w,bh)
                empty.Name="EmptySlot"
                table.insert(decor,empty)
                exhibit.tile(empty,w,bh,false,nil,true)
            end
        end
    end
    end
    arrange()
    -- What a tile shows. A tile with the same mark is never drawn again.
    local function mark(row)
        return table.concat({row.key,row.primary.key,row.count,tostring(row.locked),tostring(row.on),tostring(row.favorite)},"|")
    end
    if wide then
        list.ScrollBarThickness=math.max(3,math.round(2*pixels))
        list.ScrollBarImageColor3=hex("BABBC1")
        if not chosen and rows[1] then exhibit.detail(wide,rows[1].primary,iconView,0) end
    end
	list.Active=true
	list.ElasticBehavior=Enum.ElasticBehavior.Never
	list.CanvasSize=K.U2(0,offset)
	local function unit() return math.max(.01,list.AbsoluteCanvasSize.Y/math.max(height,offset)) end
    local firstDrawn,lastDrawn=1,0
	local function paint(force)
        local topY=list.CanvasPosition.Y/unit()
        local first,last=1,0
        for i,slot in slots do
            if slot.y+stride<topY-stride then first=i+1 elseif slot.y<=topY+height+stride then last=i else break end
        end
        if not force and first==firstDrawn and last==lastDrawn then return end
        for i=firstDrawn,lastDrawn do
            if i>=first and i<=last then continue end
            local old=slots[i]
            if old and old.frame then old.frame:Destroy() old.frame=nil end
        end
        firstDrawn,lastDrawn=first,last
        for i=first,last do
            local slot=slots[i]
            local row,x,top=slot.row,slot.x,slot.y
            if not slot.frame then
                local w=pitch-(wide and 4 or 2)
				local frame=K.box(list,x,top,w,bh)
				slot.frame=frame
                slot.mark=mark(row)
                frame:SetAttribute("ItemKey",row.key)
                frame:SetAttribute("CopyCount",row.count)
                local copy=row==chosen and picked or row.primary
                frame:SetAttribute("Tier",row.s.tier)
                frame.LayoutOrder=i
                local col=hex(row.s.color)
                local divine=row.s.tier==8
                local glow=exhibit.tile(frame,w,bh,row==chosen,col)




                -- The frame of a suit already keeps room for plumes and wings.
                local side=math.min(w,bh)*(row.it.kind=="armour" and .99 or wide and .83 or .88)
                local iconX,iconY=(w-side)*.5,(bh-side)*.5
                iconView(frame,iconX,iconY,side,side,row.it,copy.code)
                if row==chosen then frame.Name="SelectedItem" end
                -- Lock and auto-sell are shared by every copy of this model.
                -- Equipped and favourite markers still refer to real copies.
                local locked,lockSide=saleBadge(frame,w,bh,row.it,copy.code,false,row.locked)
                if row.count>1 then
                    local label="×"..row.count
                    local badgeW=math.min(w-2-(locked and lockSide+1 or 0),8+5*#tostring(row.count))
                    local badgeH=math.min(bh*.43,math.max(10,math.ceil(14/pixels)))
                    local badge=K.R(frame,1,bh-badgeH-1,badgeW,badgeH,hex("1C1D21"))
                    badge.Name="StackCount" badge.ZIndex=3 badge.Active=false badge.Selectable=false
                    Art.round(badge,2)
                    local number=Guide.text(badge,label,0,0,badgeW,badgeH,9.3,KC.gold)
                    number.ZIndex=4
                end
                if row.on then
                    local disc=math.max(8,13/pixels)
                    UI.round(K.R(frame,2.5,2.5,disc,disc,UI.color.main),UDim.new(.5,0))
                    require(RP.RPVector).draw(frame,"check",2.5+disc*.175,2.5+disc*.175,disc*.65,KC.gold)
                end
                if row.favorite or divine then
                    local sign=math.max(7.5,12/pixels)
                    require(RP.RPVector).draw(frame,row.favorite and "star" or "crown",w-sign-3,2.8,sign,KC.gold)
                end
				local hit=Instance.new("TextButton")
				hit.Name=row.it.name hit.Text="" hit.BackgroundTransparency=1 hit.Size=UDim2.fromScale(1,1) hit.ZIndex=5 hit.Parent=frame
                hit:SetAttribute("ItemKey",row.key)
                hit:SetAttribute("CopyCount",row.count)
				local tip
                local function hide()
                    if tip then tip:Destroy() tip=nil end
                    if not hit.Parent then return end
                    glow(false)
                end
				local function show()

                    hide()
                    glow(true)
                    if wide then
                        if not chosen and wide.panel.Parent and wide.panel:GetAttribute("Preview")~=row.it.id then
                            exhibit.detail(wide,row.primary,iconView,0)
                        end
                        return
                    end
                    local preview=row==chosen and picked or row.primary
                    local luck,gold=ITEMS.contribution(row.it,preview.code)
 tip=K.R(p,left,math.max(c.y,y-12),width-4,32,hex("121215"))
					tip.Name="ItemTip" tip.ZIndex=12 tip.Active=false local tween=Instance.new("UIScale",tip) if not lp:GetAttribute("P_rm") then tween.Scale=.96 game:GetService("TweenService"):Create(tween,TweenInfo.new(.1,Enum.EasingStyle.Quad),{Scale=1}):Play() end
                    local count=row.count>1 and " ×"..row.count or ""
                    local lockInfo=locked and (row.count>1 and "   Includes locked" or "   Locked") or ""
                    K.T(tip,row.it.name..count.."   /   "..row.s.name..lockInfo,5,3,.83,KC.gold,{w=width-14,fit=true})
                    local bonus=row~=chosen and rewardText(luck,gold) or ""
                    local detail=(bonus~="" and bonus.."    /    " or "")..(row.it.text or row.it.kind)
                    K.T(tip,detail,5,17,.78,KC.txt,{w=width-14,fit=true})
				end
                if not tactile then hit.MouseEnter:Connect(show) hit.MouseLeave:Connect(hide) end
				hit.SelectionGained:Connect(show) hit.SelectionLost:Connect(hide)
				hit.Destroying:Connect(hide)
                hit.Activated:Connect(function()
                    if sending or current~=id or not hit:IsDescendantOf(mroot) then return end
                    scrollPositions[scrollKey]=list.CanvasPosition.Y
                    if row==chosen then selected=nil else selected=row.primary.key end
                    confirm=nil openMenu(id,true)
                end)
			end
		end
	end
	list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(paint)
    local restored=math.clamp(scrollPositions[scrollKey] or 0,0,math.max(0,offset-height)*unit())
    if chosen then
        local y0=(scrollPositions[scrollKey] or 0)/unit()
        for _,slot in slots do
            if slot.row~=chosen then continue end
            if slot.y<y0 then restored=slot.y*unit()
            elseif slot.y+bh>y0+height then restored=math.max(0,slot.y+bh-height)*unit() end
            break
        end
    end
    if scrollPositions.section then
        restored=math.min((sections[scrollPositions.section] or 0),math.max(0,offset-height))*unit()
        scrollPositions.section=nil
    end
    list.CanvasPosition=Vector2.new(0,restored)
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		scrollPositions[scrollKey]=list.CanvasPosition.Y
		paint()
	end)
	paint()
    -- A roll only changes the tiles it touches: the page, the character, the
    -- item on show and the place in the list all stay. False asks for a redraw.
    if id=="bag" then
        scrollPositions.bagSync=function()
            if not list:IsDescendantOf(mroot) then return false end
            local fresh=BagGrid.stacks(profile,filter,q,scrollPositions.onlyFav)
            if #slots==0 or #fresh==0 then return false end
            if chosen then
                local at
                for i,row in fresh do if row.key==chosen.key then at=i break end end
                local row=at and fresh[at]
                if not row or #row.copies~=#chosen.copies or row.on~=chosen.on
                    or row.locked~=chosen.locked or row.favorite~=chosen.favorite then return false end
                for i,copy in row.copies do
                    if copy.key~=chosen.copies[i].key then return false end
                end
                chosen.count=row.count
                fresh[at]=chosen
            end
            local u=unit()
            local seen=list.CanvasPosition.Y/u
            local kept,anchor={},nil
            for _,slot in slots do
                if not slot.frame then continue end
                kept[slot.row.key]=slot
                if not anchor and slot.y+bh>seen then anchor=slot end
            end
            rows=fresh
            arrange()
            local shift=0
            for i,slot in slots do
                local old=kept[slot.row.key]
                if not old then continue end
                if old==anchor and seen>1 then shift=slot.y-old.y end
                if old.mark==mark(slot.row) then
                    slot.frame,slot.mark=old.frame,old.mark
                    slot.frame.Position=K.U2(slot.x,slot.y)
                    slot.frame.LayoutOrder=i
                    kept[slot.row.key]=nil
                end
            end
            for _,old in kept do old.frame:Destroy() end
            firstDrawn,lastDrawn=1,#slots
            list.CanvasSize=K.U2(0,offset)
            if shift~=0 then list.CanvasPosition+=Vector2.new(0,shift*u) end
            paint(true)
            local purse=p:FindFirstChild("Crowns",true)
            if purse and purse:IsA("TextLabel") then
                purse.Text=RollTree.money.short(profile.crowns or 0)..(purse:GetAttribute("Suffix") or "")
            end
            return true
        end
    end

  if #slots>0 and not chosen then return end
    if wide and not chosen then
        exhibit.empty(wide,q,q~="" or scrollPositions.onlyFav or filter~="all",function()
            filter="all" scrollPositions.query="" scrollPositions.onlyFav=nil reset()
        end)
        return
    end
  if #slots==0 then list.Visible=false y=listY end

	if not chosen then
		if (q~="" or scrollPositions.onlyFav) then btn(dx+4,y+12,dw-8,"Clear filters",function() filter="all" scrollPositions.query="" scrollPositions.onlyFav=nil reset() end,true) return end
        local empty=filter~="all" and "No matches" or "Empty bag"
        if filter=="all" then
            local mid=math.clamp((y+c.y+c.h)*.5-34,y+2,math.max(y+2,c.y+c.h-66))
            require(RP.RPBookStyle).seal(p,"bag",dx+dw*.5,mid,26)
            Guide.text(p,empty,dx+5,mid+28,dw-10,20,13,KC.txt)
            Guide.text(p,"Roll to get your first item",dx+6,mid+48,dw-12,17,11.5,KC.dim)
        else title(p,empty,dx,y+12,dw) end
        if filter~="all" then btn(dx+4,y+32,dw-8,"Clear filter",function() filter="all" reset() end,true) end
		return
	end
    local card=K.box(p,dx,bottom-detailH-4,dw,detailH)
    card.Name="CopySelector"
    card:SetAttribute("ItemKey",chosen.key)
    card:SetAttribute("CopyCount",chosen.count)
    local plate=K.R(card,0,0,dw,detailH,UI.color.card)
    plate:SetAttribute("Illuminated",true)
    UI.round(plate,8)
    UI.round(K.R(card,2,5,1,detailH-10,hex(chosen.s.color)),2)
    local room=dw
    if hideSearch then
        room-=rowH+3
        local x=K.bevelBtn(card,room+3,1,rowH,detailH-3,"×","dark",function()
            if sending or current~=id or not card:IsDescendantOf(mroot) then return end
            selected,confirm=nil,nil
            openMenu(id,true)
        end)
        x.Name="ClearSelection"
    end
    local arrowW=multiple and math.max(tactile and math.ceil(40/pixels) or 22,rowH) or 0
    local inset=multiple and arrowW+5 or 6
    local innerW=room-2*inset
    local info=K.box(card,inset,0,innerW,detailH)
    local actions=K.box(p,dx,bottom,dw,rowH)
    actions.Name="CopyActions"
    -- Only refresh the copy details and its actions when paging. Keep the
    -- character, scroller and focused gamepad arrow alive between presses.
    local function showCopy()
        local a=picked
        if wide then exhibit.detail(wide,a,iconView,rowH+detailH+8) end
        local slot=a.it.slot or a.it.kind
        local luck,gold=ITEMS.contribution(a.it,a.code)
        local bonus=rewardText(luck,gold)
        local kind=a.it.reach and (a.it.reach.." studs") or ({armour="Armour",weapon="Melee",ranged="Ranged"})[a.it.kind] or ""
        card:SetAttribute("SelectedKey",a.key)
        card:SetAttribute("CopyIndex",copyIndex)
        card:SetAttribute("SaleLocked",a.locked)
        card:SetAttribute("Favorite",a.favorite)
        card:SetAttribute("Equipped",a.on)
        info:ClearAllChildren()
        actions:ClearAllChildren()
        if multiple then
            local line=detailH/3
            local endX=innerW
            local function mark(glyph,color)
                endX-=line
                require(RP.RPVector).draw(info,glyph,endX,1,line-2,color)
            end
            -- Very narrow landscape already shows these three states on
            -- the action buttons. Keep the whole title line for long names.
            local narrow=innerW*pixels<144
            if not narrow then
                if a.locked then mark("padlock",KC.gold) end
                if a.favorite then mark("star",KC.gold) end
                if a.on then mark("check",UI.color.ok) end
            end
            Guide.text(info,a.it.name,0,0,endX,line,12.2,KC.txt)
            local number=(narrow and "" or "Copy ")..copyIndex.."/"..#chosen.copies.." · "..a.s.name
            Guide.text(info,number,0,line,innerW,line,11.3,KC.gold).Name="CopyNumber"
            local short=bonus:gsub("%s+"," "):gsub(" crowns"," cr")
            local stats=kind..(short~="" and " · "..short or "")
            if narrow and short~="" then
                stats=a.it.reach and a.it.reach.." · "..short or short
            end
            Guide.text(info,stats,0,2*line,innerW,line,11.3,KC.sec)
        else
            local state=a.on and "Equipped" or "In bag"
            if a.locked then state=a.on and "Equipped · Stack locked" or "Stack locked" end
            local detail=state.." · "..kind..(bonus~="" and " · "..bonus or "")
            local line=detailH/2
            Guide.text(info,a.it.name,0,0,innerW*.65-2,line,12,KC.txt,Enum.TextXAlignment.Left)
            Guide.text(info,a.s.name,innerW*.65,0,innerW*.35,line,11,KC.gold,Enum.TextXAlignment.Right)
            Guide.text(info,detail:gsub(" crowns"," cr"),0,line,innerW,line,11.3,KC.sec,Enum.TextXAlignment.Left)
        end
        local function action(name,x,w,label,fn,on)
            local button=K.bevelBtn(actions,x,0,w,rowH,label,name=="EquipCopy" and not a.on and "go" or on and "gold" or "dark",function()
                if sending or current~=id or picked~=a or selected~=a.key or not card:IsDescendantOf(mroot)
                    or (navigation.index and navigation.index.bagPrompt) then return end
                fn()
            end,{sc=tactile and math.min(1,24/rowH) or .75})
            button.Name=name
            button:SetAttribute("ItemKey",a.key)
            return button
        end
        local armourToggle=tactile and a.it.kind=="armour" and a.on
        local hasToggle=a.it.slot or armourToggle
        local canSell=require(RP.RPAutoSell).valid({kind="item",id=a.it.id,on=true})
        local square=math.clamp(math.max(rowH,tactile and math.ceil(40/pixels) or 23),18,math.max(18,math.floor(dw*.19)))
        local favW=square
        local lockW=dw>310 and math.floor(dw*.24) or square
        local sellW=canSell and math.floor(dw*(hasToggle and .25 or .30)) or 0
        local rest=dw-favW-3
        local equipW=rest-lockW-3-(canSell and sellW+3 or 0)
        local function emblem(b,glyph,on)
            local side=math.floor(math.min(square,rowH)*.72)
            require(RP.RPVector).draw(b,glyph,1+(square-side)*.5,1+(rowH-side)*.5,side,on and hex("1C1D21") or KC.gold)
        end
        local fav=action("FavoriteCopy",dw-favW,favW,"",function()
            request(id,"favorite",{id=a.it.id,code=a.code,on=not a.favorite})
        end,a.favorite)
        emblem(fav,"star",a.favorite)
        local lock=action("LockCopy",rest-lockW,lockW,lockW==square and "" or (a.locked and "Unlock stack" or "Lock stack"),function()
            request(id,"saleLock",{id=a.it.id,code=a.code,locked=not a.locked})
        end,a.locked)
        lock:SetAttribute("StackId",a.it.id)
        lock:SetAttribute("Locked",a.locked)
        if lockW==square then emblem(lock,"padlock",a.locked) end
        if canSell then
            local function usable()
                return not sending and current==id and picked==a and selected==a.key and card:IsDescendantOf(mroot)
            end
            navigation.getIndex():bagButton(p,c,actions,a.it,equipW+3,sellW,rowH,usable,function()
                if usable() and scrollPositions.bagChanged then openMenu(id,true) end
            end)
        end
        local equipSpan=hasToggle and equipW*.55 or equipW
        -- What is worn can take the look of another piece.
        local lookW=a.on and id=="bag" and equipSpan*.48 or 0
        action("EquipCopy",0,equipSpan-lookW-(lookW>0 and 3 or 0),a.on and "Remove" or "Equip",function()
            request(id,"equip",{id=a.it.id,code=a.code})
        end,true)
        if lookW>0 then
            action("ChangeLook",equipSpan-lookW,lookW,"Look",function()
                scrollPositions.skin=slot
                openMenu(id,true)
            end,false)
        end
        if armourToggle then
            local hidden=lp:GetAttribute("HideArmour")
            action("ArmourVisibility",equipW*.55+3,equipW*.45-3,hidden and "Show" or "Hide",function()
                if not visibility("HideArmour") and current==id then status="Try again." openMenu(id,true) end
            end,hidden)
        elseif a.it.slot then
            local hidden=(profile.hiddenSlots or {})[slot]
            action("SlotVisibility",equipW*.55+3,equipW*.45-3,hidden and "Show" or "Hide",function()
                local r=ask("visibility",slot)
                if r.ok then profile=receipts:full(profile,r) end
                if current==id then openMenu(id,true) end
            end,hidden)
        end
    end
    if multiple then
        local function arrow(name,x,step)
            local button=K.bevelBtn(card,x,1,arrowW,detailH-3,"","dark",function()
                if sending or current~=id or not card:IsDescendantOf(mroot) then return end
                copyIndex=(copyIndex-1+step)%#chosen.copies+1
                picked=chosen.copies[copyIndex]
                selected,confirm=picked.key,nil
                showCopy()
            end)
            button.Name=name
            button:SetAttribute("ItemKey",chosen.key)
            local side=math.min(arrowW-4,20)
            local icon=require(RP.RPVector).draw(button,"forward",(arrowW-side)/2+1,(detailH-side)/2,side,KC.gold)
            if step<0 then icon.Rotation=180 end
            return button
        end
        local previous=arrow("PreviousCopy",3,-1)
        local nextCopy=arrow("NextCopy",room-arrowW,1)
        previous.NextSelectionRight=nextCopy
        nextCopy.NextSelectionLeft=previous
    end
    showCopy()
end
for _,id in {"bag","trade"} do BUILD[id]=function(p,c)
    if id=="bag" and scrollPositions.skin then
        scrollPositions.bagSync=function() return true end
        require(RP.RPLookPanel).mount(p,c,lp,{
            profile=function() return profile end,
            slot=scrollPositions.skin,
            back=function() scrollPositions.skin=nil openMenu("bag",true) end,
            icon=iconView,
            select=function(slot) scrollPositions.skin=slot openMenu("bag",true) end,
            apply=function(slot,look)
                local r=ask("skin",{slot=slot,id=look})
                if r.ok and r.crowns~=nil then profile=receipts:full(profile,r) end
                return r.ok,r.msg
            end,
        })
        return
    end
    inventory(p,c,id)
end end
local invite
RP:WaitForChild("Exchange").OnClientEvent:Connect(function(state,msg)
 local old=deal
 deal=state or nil
 if current=="trade" then
    confirm=nil status=""
    if not deal or not old or old.key~=deal.key then scrollPositions.notice=nil end
 end
 if invite then invite:Destroy() invite=nil end
	if msg then
		crier(msg,6)
  if current=="trade" then
   status=msg
   openMenu("trade",true)
  elseif current=="home" then openMenu("home",true) end
  local opened,generation=current,navigation.generation
  if opened=="trade" or opened=="bag" or opened=="codex" then
      task.defer(function()
          local function valid()
              return current==opened and navigation.generation==generation
          end
          if not refreshProfile(valid) or not valid() then return end
          if opened=="codex" and navigation.index then navigation.index:refresh()
          elseif opened=="bag" and (UIS:GetFocusedTextBox() or scrollPositions.bagPress or (navigation.index and navigation.index.bagPrompt)) then
              scrollPositions.bagChanged=true
          elseif opened=="trade" or opened=="bag" then openMenu(opened,true) end
      end)
  end
		return
	end
	local d=deal
	if not d then return end
 if not d.accepted and not d.first and current~="trade" then
  local gui=Instance.new("ScreenGui")
  gui.Name="TradeInvitation" gui.DisplayOrder=45 gui.ResetOnSpawn=false
  gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
  gui.Parent=lp:WaitForChild("PlayerGui") invite=gui
  require(RP.RPMenuStyle).apply(gui)
  local function available()
   gui.Enabled=not (lp:GetAttribute("MenuVisible") or lp:GetAttribute("Creating") or lp:GetAttribute("TourActive") or lp:GetAttribute("EmotesOpen"))
  end
  for _,key in {"MenuVisible","Creating","TourActive","EmotesOpen"} do
   local link=lp:GetAttributeChangedSignal(key):Connect(available)
   gui.Destroying:Once(function() link:Disconnect() end)
  end
  available()
  if current=="home" then openMenu("home",true) end
  -- This is a compact invitation over the world, not a second menu page.
  local popup=Instance.new("Frame")
  popup.Name="TradePrompt"
  popup.AnchorPoint=Vector2.new(.5,0)
  popup.Position=UDim2.fromScale(.5,.12)
  popup.Size=UDim2.new(.82,0,0,87)
  popup.BackgroundColor3=hex("1C1D21")
  popup.BorderSizePixel=0
  Instance.new("UISizeConstraint",popup).MaxSize=Vector2.new(378,87)
  Instance.new("UICorner",popup).CornerRadius=UDim.new(0,9)
  Instance.new("UIStroke",popup).Color=KC.goldD
  popup.Parent=gui
  local prompt=Guide.text(popup,"@"..d.other.." wants to trade",0,0,1,1,8.5,KC.gold)
  prompt.Position=UDim2.fromOffset(8,3) prompt.Size=UDim2.new(1,-16,0,30)
  for i,op in {"accept","cancel"} do
    local b=Instance.new("TextButton")
    b.Position=UDim2.new((i-1)/2,i==1 and 7 or 3,1,-50)
    b.Size=UDim2.new(.5,-10,0,43)
    b.Name=i==1 and "Accept" or "Decline" b.Text=b.Name
    b.BackgroundColor3=i==1 and UI.color.main or hex("363841")
    b.TextColor3=KC.txt
    b.Font=Enum.Font.BuilderSansBold b.TextSize=16
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,7)
    b.Activated:Connect(function()
        if not gui.Parent or invite~=gui or deal~=d then return end
        local r=ask("trade",{op=op,key=d.key})
        if not r.ok then crier(r.msg or "Please try again.",4) end
    end)
    b.Parent=popup
  end
  local review=Instance.new("TextButton")
  review.Name="ReviewTrade"
  review.Text="Trade"
  review.Font=Enum.Font.BuilderSansBold review.TextSize=13
  review.BackgroundColor3=UI.color.main review.TextColor3=KC.txt
  review.Size=UDim2.fromScale(1,1) review.Visible=false
  Instance.new("UICorner",review).CornerRadius=UDim.new(0,7)
  review.Activated:Connect(function()
      if invite==gui and deal==d then openMenu("trade") end
  end)
  review.Parent=popup
  Landscape.follow(gui,popup,lp,function()
    local camera=workspace.CurrentCamera
    local screen=camera and camera.ViewportSize or gui.AbsoluteSize
    local phone=Landscape.active(screen.X,screen.Y,UIS.PreferredInput==Enum.PreferredInput.Touch)
    local r=phone and Landscape.panel(gui,lp.PlayerGui,{{338,87},{272,87},{232,87},{194,87},{216,47},{192,45},{166,42},{156,39}},5,12,{DropSlot=true})
    if phone and not r then r=Landscape.headerSlot(gui,lp.PlayerGui,popup) end
    if phone and not r then
        r=Landscape.panel(gui,lp.PlayerGui,{{108,44},{74,42},{51,40},{42,36}},4,10,{DropSlot=true,ChatMessages=true})
    end
    Landscape.borrowTitle(popup,r)
    if phone then
        local w=r and r.w or math.min(gui.AbsoluteSize.X-12,178)
        popup.Size=UDim2.fromOffset(w,r and r.h or 44)
        popup.Position=UDim2.fromOffset(r and r.x+w*.5 or gui.AbsoluteSize.X*.5,r and r.y or 5)
    else
        popup.Position=UDim2.fromScale(.5,.12)
        popup.Size=UDim2.new(.82,0,0,87)
    end
    local small=phone and popup.Size.Y.Offset<80
    review.Visible=phone and popup.Size.X.Offset<140
    prompt.Visible=not review.Visible
    prompt.Text=small and ("Trade\n@"..d.other) or ("@"..d.other.." wants to trade")
    prompt.Position=UDim2.fromOffset(6,small and 1 or 3)
    prompt.Size=small and UDim2.new(1,-104,1,-2) or UDim2.new(1,-12,0,30)
    for i,b in {popup.Accept,popup.Decline} do
        b.Visible=not review.Visible
        b.Position=small and UDim2.new(1,i==1 and -96 or -48,0,3) or UDim2.new((i-1)/2,i==1 and 7 or 3,1,-50)
        b.Size=small and UDim2.new(0,44,1,-6) or UDim2.new(.5,-10,0,43)
        b.Text=small and (i==1 and "✓" or "✕") or b.Name
        b.TextSize=small and 20 or 16
    end
  end)
		return
	end
    local justOpened=d.accepted and (not old or not old.accepted)
    local alreadyOpen=current=="trade"
    if alreadyOpen then
        openMenu("trade",true)
    elseif justOpened and not current and not d.first then
        -- Only an explicit Accept in the world can open this page.
        openMenu("trade")
        -- Trade messages never replace another page.
        crier("Trade ready!",4)
    end
    if current=="home" then openMenu("home",true) end
    -- Opening the page from the world already requests a fresh inventory.
    if justOpened and alreadyOpen then
        local generation=navigation.generation
        task.defer(function()
            local function valid()
                return generation==navigation.generation and current=="trade" and deal and deal.key==d.key
            end
            if refreshProfile(valid) and valid() then openMenu("trade",true) end
        end)
    end
end)

-- Faction membership and permissions come from RPFactions. Officers may
-- invite free players. Only leaders manage ranks, removals and identity.
local fdata = nil
local draft = { name = "", tag = "", c1 = "2a4aa8", c2 = "e2b43c", pat = "chevron" }
local pendingKick, pendingLeave = nil, false
local function board()
    local generation=navigation.generation
    local function valid()
        return current=="faction" and generation==navigation.generation
    end
    if not readReady(valid) then return end
    local reply=ask("factions")
    if reply.msg=="Slow down." and readReady(valid) then return ask("factions") end
    return reply
end
local function field(p, x, y, w, h, text, hint, max, onChange)
	local tb = Instance.new("TextBox")
    tb.Name=hint=="Tag" and "FactionTag" or "FactionName"
	tb.Position = K.U2(x, y); tb.Size = K.U2(w, h)
	tb.BackgroundColor3 = hex("121215"); tb.BorderSizePixel = 0
	tb.Text = text; tb.PlaceholderText = hint; tb.ClearTextOnFocus = false
	tb.TextColor3 = KC.txt; tb.PlaceholderColor3 = KC.dim
    tb.Font=Enum.Font.Arcade
    tb.TextSize=math.round(math.min(h*.96,28))
    tb.TextTruncate=Enum.TextTruncate.AtEnd
	tb.TextXAlignment = Enum.TextXAlignment.Left
	local pad = Instance.new("UIPadding"); pad.PaddingLeft = UDim.new(0, 6); pad.Parent = tb
	local st = Instance.new("UIStroke"); st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border; st.Color = UI.color.line; st.Transparency = UI.hair; st.Thickness = 1; st.Parent = tb
	tb:GetPropertyChangedSignal("Text"):Connect(function()
        if #tb.Text>max then
            local limit=utf8.offset(tb.Text,0,max+1)
            tb.Text=tb.Text:sub(1,(limit or max+1)-1)
        end
		onChange(tb.Text)
	end)
	tb.Parent = p
	return tb
end
local function factionPreview(p,x,y,w,h,c1,c2,pat)
    local ok,gear=pcall(HttpService.JSONDecode,HttpService,lp:GetAttribute("Gear") or "{}")
    local arm=ok and type(gear)=="table" and ITEMS.byId[gear.armour or ""]
    if not (arm and arm.uv and arm.kind=="armour") then arm=ITEMS.byId.drakeFurnace end
    local dyes={c1=c1,c2=c2,pat=pat}
    return Sprites.swatch(p,arm,dyes,K.U2(x,y),K.U2(w,h))
end

local bannerEdit
function BUILD.faction(p,c)
    navigation.factionEntry=nil
    local tap=c.mobile and math.clamp(math.ceil(41/c.pixels)-2,27,46) or 25
    local purchaseLabel
    local function editDraft()
        if confirm~="found" then return end
        confirm=nil
        if purchaseLabel then purchaseLabel.Text="Create  /  "..fdata.cost.." crowns" end
    end
    if not fdata then
        K.para(p,"Reading banners…",c.x,c.y+4,c.w,16,1,KC.dim)
        return
    end
    if not fdata.ok then
        K.para(p,fdata.msg or "Could not load factions. Try again shortly.",c.x,c.y+2,c.w,16,.91,KC.dim)
        K.bevelBtn(p,c.x,c.y+46,c.w,math.max(26,tap),"Retry","dark",function()
            local generation=navigation.generation
            local r=board()
            if generation==navigation.generation then fdata=r openMenu("faction",true) end
        end)
        return
    end
    local mine = fdata.mine
    local support=not mine and require(RP.RPRoyalClient).read("ThroneSupport",lp) or {}
    local sf=K.box(p,c.x,c.y,c.w,c.h)
    sf.Name="FactionList"
    local function draw()
        if sf.Parent then openMenu("faction",true) end
    end
    local roleChanged=lp:GetAttributeChangedSignal("ThroneSupport"):Connect(function()
        if not sending and not mine and sf.Parent then
            status=""
            draw()
        end
    end)
    -- Refresh open faction details when someone else takes the throne,
    -- changes the leader or removes this player from a faction.
    local queued=false
    local function membershipChanged()
        if queued or sending or not sf.Parent then return end
        queued=true
        local generation=navigation.generation
        task.delay(.15,function()
            if not sf.Parent or generation~=navigation.generation then return end
            local focused=UIS:GetFocusedTextBox()
            if focused and focused:IsDescendantOf(sf) then
                queued=false
                focused.FocusLost:Once(membershipChanged)
                return
            end
            local reply=board()
            queued=false
            if generation~=navigation.generation or not sf.Parent or current~="faction" or sending then return end
            if not reply or not reply.ok then return end
            local moved=(mine and mine.id or false)~=(reply.mine and reply.mine.id or false)
            if moved then table.clear(scrollPositions) confirm=nil end
            if bannerEdit and mine and reply.mine and bannerEdit.c1==mine.c1 and bannerEdit.c2==mine.c2
                and bannerEdit.pat==mine.pat then bannerEdit=nil end
            if moved or not lp:GetAttribute("FactionLeader") then
                bannerEdit,pendingKick,pendingLeave=nil,nil,false
                scrollPositions.rename,scrollPositions.retag=nil,nil
            end
            fdata=reply
            draw()
        end)
    end
    local links={roleChanged,
        lp:GetAttributeChangedSignal("Invited"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionAsks"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("Faction"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionTag"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionId"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionLeader"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionOfficer"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionTitle"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionColours"):Connect(membershipChanged),
        RP:GetAttributeChangedSignal("Reign"):Connect(membershipChanged)}
    -- Only subscribe while this page is visible. Coalesce arrivals, departures
    -- and invitations rather than polling the server or losing edited drafts.
    local function observe(other)
        if other==lp then return end
        for _,attr in {"FactionId","FactionLeader","FactionOfficer"} do
            links[#links+1]=other:GetAttributeChangedSignal(attr):Connect(membershipChanged)
        end
    end
    for _,other in Players:GetPlayers() do observe(other) end
    links[#links+1]=Players.PlayerAdded:Connect(function(other)
        observe(other)
        membershipChanged()
    end)
    links[#links+1]=Players.PlayerRemoving:Connect(function() task.defer(membershipChanged) end)
    if not mine then
        links[#links+1]=lp:GetAttributeChangedSignal("Crowns"):Connect(function()
            local balance=lp:GetAttribute("Crowns")
            if not balance or sending or not sf.Parent then return end
            local cost=fdata.cost
            local before=RollTree.money.cmp(fdata.crowns or 0,cost)
            fdata.crowns=balance
            if before<0 or RollTree.money.cmp(balance,cost)<0 then
                editDraft()
                draw()
            end
        end)
    end
    sf.Destroying:Once(function() for _,link in links do link:Disconnect() end end)
    local function action(op,value)
        if sending or not sf.Parent then return end
        local generation=navigation.generation
        sending=true
        local reply=ask(op,value)
        local data=reply.board or (reply.ok and board())
        sending=false
        if generation~=navigation.generation then return end
        status=reply.msg or ""
        if reply.ok then
            local done={found="Faction created.",accept="You joined this faction.",
                invite="Invitation sent.",kick="Member removed.",
                officer=op=="officer" and (value.enabled and "Officer appointed." or "Officer demoted.") or nil,
                leaveFaction="You left your faction.",banner="Banner saved.",
                renameFaction="Name saved.",changeFactionTag="Tag saved."}
            status=done[op] or status
            if op=="renameFaction" then scrollPositions.rename=nil end
            if op=="changeFactionTag" then scrollPositions.retag=nil end
            pendingKick,pendingLeave=nil,false
            if op=="banner" then bannerEdit=nil end
            if op=="accept" or op=="found" or op=="leaveFaction" or reply.joined then
                table.clear(scrollPositions)
                bannerEdit,confirm=nil,nil
            end
        end
        if data then fdata=data end
        openMenu("faction",true)
    end
    if mine and mine.leader and (not bannerEdit or bannerEdit.id~=mine.id) then
        bannerEdit={id=mine.id,c1=mine.c1,c2=mine.c2,pat=mine.pat}
    end
    local function kick(uid)
        if sending or not sf.Parent then return end
        if pendingKick~=uid then
            pendingKick,pendingLeave=uid,false
            draw()
            return
        end
        pendingKick=nil
        action("kick",uid)
    end
    local function leave()
        if sending or not sf.Parent then return end
        if not pendingLeave then
            pendingLeave,pendingKick=true,nil
            draw()
            return
        end
        pendingLeave=false
        action("leaveFaction")
    end
    local function unlock()
        if current=="faction" and sf:IsDescendantOf(mroot) and not sending then
            openMenu("rolls",false,"FounderLink")
        end
    end
    local function buy()
        if sending or not sf.Parent then return end
        if confirm~="found" then confirm="found" draw() return end
        confirm=nil
        action("found",draft)
    end
    local founder=not mine and RollTree.level(profile.rollState and profile.rollState.rolls,"founder")>0
    local affordable=founder and RollTree.money.cmp(fdata.crowns or 0,fdata.cost)>=0
    local cost=(confirm=="found" and "Confirm purchase" or "Create").."  /  "..fdata.cost.." crowns"
    if founder and not affordable then
        cost=(fdata.cost-(tonumber(fdata.crowns) or 0)).." more crowns needed"
    end
    navigation.factionEntry=require(RP.RPFactionPage).draw(sf,c,{
        data=fdata,support=support,positions=scrollPositions,send=action,
        design=mine and bannerEdit or draft,changed=editDraft,preview=factionPreview,field=field,
        kick=kick,leave=leave,kickUid=pendingKick,leaving=pendingLeave,redraw=draw,
        reset=function() if not sending then bannerEdit=nil draw() end end,
        founder=founder,unlock=unlock,buy=affordable and buy or nil,cost=cost,
        costLabel=function(label) purchaseLabel=label end,
    })
end
local Daily=require(RP:WaitForChild("RPDailyQuests"))
local function contractRow(sf,y,w,height)
    local entry=Guide.panel(sf,0,y,w,height)
    local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
    local h=(height-6)/2
    local name=Guide.text(entry,"",31,1,w-150,h,12,KC.txt,left)
    local detail=Guide.text(entry,"",31,h,w-96,h,9.7,KC.sec,left)
    local count=Guide.text(entry,"",w-116,1,55,h,11.8,KC.txt,right)
    local award=Guide.text(entry,"",w-55,1,32,height-8,12,KC.gold,right)
    K.icon(entry,"coin",w-19,(height-16)*.5,11)
    name.Name,detail.Name,count.Name,award.Name="Task","Detail","Amount","Award"
    local track=Guide.panel(entry,31,height-5,w-92,1.5,hex("363841"),1)
    local fill=Guide.panel(track,0,0,1,1.5,KC.gold,1)
    track.Name,fill.Name="Track","Fill"
    local picture,art
    local illustrations={daily="rolls",weapons="drawSword",armour="cuirass",pairs="trade",distinct="bag",rolls="award",rare="award"}
    entry.Visible=false
    return function(r)
        entry.Visible=r~=nil
        if not r then return end
        entry.Name="Quest_"..r.id
        if r.id=="weekly" then entry.BackgroundColor3=UI.color.dim end
        local tint=r.done and UI.color.ok or KC.gold
        local icon=r.done and "stamp" or illustrations[r.kind]
        if icon~=art then
            if picture then picture:Destroy() end
            picture=K.icon(entry,icon,9,(height-14)*.5,14)
            art=icon
        end
        name.Text=r.name
        detail.Text=r.done and "Completed" or r.detail
        detail.TextColor3=r.done and tint or KC.sec
        count.Text=r.count.." / "..r.goal
        count.TextColor3=r.done and tint or KC.txt
        award.Text="+"..r.award
        fill.BackgroundColor3=tint
        fill.Size=UDim2.fromScale(r.count/r.goal,1)
    end
end
local pendingContracts=false
local function updateContracts()
    if pendingContracts or (current~="pass" and current~="season") then return end
    pendingContracts=true
    local opened,generation=current,navigation.generation
    task.defer(function()
        local function valid()
            return current==opened and generation==navigation.generation
        end
        pendingContracts=false
        if not refreshProfile(valid) or not valid() then return end
        if opened=="pass" and navigation.refreshPass then navigation.refreshPass()
        elseif opened=="season" and navigation.refreshSeason then navigation.refreshSeason(profile,true) end
	end)
end
lp:GetAttributeChangedSignal("Today"):Connect(updateContracts)
for _,attribute in {"QuestProgress","QuestOwed"} do
    lp:GetAttributeChangedSignal(attribute):Connect(function()
        if current=="pass" and navigation.refreshPass then navigation.refreshPass() end
    end)
end
lp:GetAttributeChangedSignal("FactionColours"):Connect(function()
    if current=="bag" or current=="codex" then openMenu(current,true) end
end)
function navigation.getIndex()
    -- Keep the request queue across a resize or an immediate close.
    if not navigation.index then
        navigation.index=require(RP.RPEncyclopedia).new(ask,function() return profile end,function(message)
            if not current then crier(message,5) return end
            if current=="codex" then return end
            local page=mroot:FindFirstChild("Page_"..current,true)
            local heading=page and page:FindFirstChild("Title")
            if not heading or heading.Text==message then return end
            local original=heading.Text
            heading.Text=message
            task.delay(5,function()
                if heading.Parent and heading.Text==message then heading.Text=original end
            end)
        end)
    end
    return navigation.index
end
function BUILD.codex(p,c)
    navigation.getIndex():draw(p,c,scrollPositions,iconView)
end
function BUILD.rolls(p,c)
    RollPanel.draw(p,c,profile,ask,iconView,scrollPositions,function() openMenu("fusion") end,function(action)
        if current~="rolls" or not RollTree.canVisit(lp,"merchant") then return end
        closeMenu()
        lp:SetAttribute("AuctionGuide",action=="guide" and true or nil)
        if action=="open" then openMenu("auction") end
    end)
end
function BUILD.fusion(p,c)
    local saved=navigation.fusion
    local generation=navigation.generation
    navigation.fusion=nil
    require(RP.RPFusionPanel).draw(p,c,profile,iconView,function(op,payload)
        local r=ask(op,payload)
        if op=="profile" and r.ok and current=="fusion" and generation==navigation.generation then
            profile=receipts:full(profile,r)
            RollPanel.update(profile.rollState)
            return profile
        end
        return r
    end,function(id) openMenu(id) end,function(r)
        profile=receipts:full(profile,r)
        RollPanel.update(r.rollState)
        if current=="fusion" then
            status="" -- the wheel shows the result itself
            openMenu("fusion",true)
        end
    end,saved)
end
RP:WaitForChild("RollUpdate").OnClientEvent:Connect(function(state,result)
    local accepted,gained,sold=receipts:update(profile,state,result)
    local drop=result and result.drop
    if drop and drop.tier>=6 and setting("hideRolls")~=true then
        require(RP.RPRareGlow).show(lp,ITEMS.byId[drop.id])
    end
    if result and result.potion then crier("Found a potion  ·  "..RollTree.drinks[result.potion].name,4) end
    if result and result.gifts then task.delay(3,crier,"Potions  ·  "..result.gifts,6) end
    local latest=profile.latest
    -- A full bag reply can overtake a grant, a sale or a bank deposit.
    -- Reveal a covered copy only if it is still the actual latest reward.
    local present=drop and latest and latest.id==drop.id and latest.code==drop.code
        and profile.stacks and profile.stacks[drop.id] and profile.stacks[drop.id][drop.code]
    local display=(sold or gained or (present and not result.sold)) and result or nil
    RollPanel.update(state,display)
    Actions.update(state,display)
    local reviewing=current=="bag" and navigation.index and navigation.index.bagPrompt
    if current=="bag" and (gained or sold) and (reviewing or UIS:GetFocusedTextBox() or scrollPositions.bagPress) then
        scrollPositions.bagChanged=true
    end
    if current=="bag" and accepted then
        local view=mroot:FindFirstChild("Page_bag",true)
        if view and view:FindFirstChild("Title") then view.Title.Text=bagTitle(state) end
    end
    if current=="codex" and navigation.index and (drop or accepted) then navigation.index:refresh() end
    if current=="pass" and accepted and navigation.refreshPass then navigation.refreshPass() end
    if current=="season" and accepted and navigation.refreshSeason then navigation.refreshSeason(profile) end
    if current=="bank" and accepted and not sending and scrollPositions.bankInterest then
        scrollPositions.bankInterest.sync()
    end
    if not gained and not sold then return end
    state=profile.rollState or state
    if current=="fusion" and gained then require(RP.RPFusionPanel).update(profile) end
    -- Never add new drops to a sale that is already being reviewed.
    if current=="shop" and not sending then
        if scrollPositions.saleReview then scrollPositions.saleChanged=true else openMenu(current,true) end
        return
    end
    if ((current=="bag" or current=="bank") and not reviewing and not sending
        and not UIS:GetFocusedTextBox() and not scrollPositions.bagPress and not confirm) then
        if current~="bag" or not scrollPositions.bagSync or not scrollPositions.bagSync() then openMenu(current,true) end
    elseif not current and not lp:GetAttribute("RoyalFocus") then
        local book=ITEMS.collectionBook
        local set=result.newCollection and book.byId[result.newCollection]
        local perk=set and (set.name.." +"..book.points.."% Luck")
        if result.completed>0 then
            local paid=result.questGold or 0
            local pending=result.questPending or 0
            local caption=result.completed>1 and (result.completed.." quests") or "Quest"
            local prize=paid>0 and ("+"..paid.." crowns") or ""
            if pending>0 then
                prize..=(paid>0 and "  ·  " or "")..pending.." pending"
            end
            local extra=Daily.completed(state.contracts,workspace:GetServerTimeNow())==#Daily.keys and "  ·  ×2 Luck" or ""
            if state.reason=="Bag full" then extra="  ·  Bag full"..extra end
            crier(caption.."  "..prize..extra..(perk and ("  ·  "..perk) or ""),6)
        elseif state.reason=="Bag full" then
            crier(perk and ("Bag full  ·  "..perk) or "Bag full. Upgrade your bag, fuse, store or sell items.",6)
        elseif set then
            crier(set.name.." complete  ·  +"..book.points.."% permanent Luck",5)
        end
    end
end)
function BUILD.boosts(p,c)
    require(RP.RPBoostPanel).mount(p,c,lp,function() return profile.rollState end,function(key)
        local r=ask("drink",key)
        return r.ok,r.msg
    end)
end
function BUILD.pass(p,c)
    local w=c.w-6
    local sf=list(p,{x=c.x,y=c.y,w=w,h=c.h},c.h)
    sf.Name="DailyTasks"
    local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
    local count=#Daily.keys
    local lines=count+1 -- the weekly quest closes the list
    -- Keep all the goals and the luck condition above the fold, including
    -- on short landscape screens. Only the login summary may need a scroll.
    local compact=c.h<158
    local banner=compact and 28 or 34
    local pitch=math.clamp(math.floor((c.h-banner-4)/lines),34,43)
    local perk=Guide.panel(sf,0,0,w,banner,hex("1C1D21"))
    K.icon(perk,"clover",10,(banner-15)*.5,15)
    local bonus=Guide.text(perk,"Daily Luck",34,0,w-139,banner*.55,12.5,KC.gold,left)
    local reset=Guide.text(perk,"",w-105,0,98,banner*.55,10.7,KC.txt,right)
    local status=Guide.text(perk,"Loading quests…",34,banner*.5,w-41,banner*.46,9.8,KC.txt,left)
    bonus.Name,reset.Name,status.Name="DailyLuck","Reset","Summary"
    local y=banner+4
    local render={}
    for i=1,lines do
        render[i]=contractRow(sf,y,w,pitch-3)
        y+=pitch
    end
    local note=Guide.text(sf,"",1,y+1,w-2,16,10.3,KC.sec)
    note.Name="Notes"
    y+=21
    local width=(w-8)/3
    local streak
    for i,row in {{"coin","Login","+25"},{"rolls","First roll","×3 base"},{"daily","Streak",""}} do
        local b=Guide.panel(sf,(i-1)*(width+4),y,width,40)
        Guide.text(b,row[2],4,1,width-8,15,10.5,KC.txt)
        K.icon(b,row[1],width/2-22,20.5,12)
        local amount=Guide.text(b,row[3],width/2-5,17,width/2+3,19,11.5,KC.gold,left)
        if i==3 then streak=amount end
    end
    sf.CanvasSize=K.U2(0,y+42)
    sf.CanvasPosition=Vector2.new(0,scrollPositions.pass or 0)
    sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function() scrollPositions.pass=sf.CanvasPosition.Y end)

    -- Roll updates and quest attributes can arrive in either order. The
    -- replicated quest ledger is authoritative and survives a covered receipt.
    local lastEncoded,lastDay,lastOwed,lastStreak
    local function refresh()
        if not sf.Parent then return end
        local now=workspace:GetServerTimeNow()
        local encoded=lp:GetAttribute("QuestProgress")
        local owed=lp:GetAttribute("QuestOwed") or 0
        local day=math.floor(now/86400)
        -- Without the replicated ledger the fallback table may mutate
        -- in place, so only skip identical authoritative snapshots.
        if encoded and encoded==lastEncoded and day==lastDay and owed==lastOwed and profile.streak==lastStreak then return end
        lastEncoded,lastDay,lastOwed,lastStreak=encoded,day,owed,profile.streak
        local d=encoded and HttpService:JSONDecode(encoded) or profile.contracts
        local rows=Daily.rows(d,now,true)
        local done=Daily.completed(d,now)
        local ready=done==count
        local total,earned=0,0
        for i,paint in render do
            local row=rows[i]
            paint(row)
            if row then
                total+=row.award
                if row.done then earned+=row.award end
            end
        end
        bonus.TextColor3=ready and UI.color.ok or KC.gold
        bonus.Text=ready and "×2 Luck active" or ("×2 Luck  ·  "..done.." / "..count.." quests")
        status.Text=#rows==0 and "Loading quests…" or
            ("Epic+ rolls  ·  "..earned.." / "..total.." crowns earned")
        note.Text=owed>0 and (owed.." crowns pending") or
            "All 3 daily: +2 potions  ·  Weekly: +"..Daily.weeklyPotions.." potions"
        note.TextColor3=owed>0 and KC.gold or KC.sec
        streak.Text=(profile.streak or 0).." d"
    end
    -- The open panel changes over at midnight even when a trade delays
    -- replication. Only the server settles rewards and writes the ledger.
    local timer,paintedDay
    local function tick()
        timer=nil
        if not sf.Parent then return end
        local now=workspace:GetServerTimeNow()
        local day=math.floor(now/86400)
        if paintedDay~=day then
            paintedDay=day
            refresh()
        end
        local left=math.ceil((day+1)*86400-now)
        reset.Text=string.format("Reset  %02d:%02d:%02d",math.floor(left/3600),math.floor(left/60)%60,left%60)
        timer=task.delay(math.max(.05,1-now%1),tick)
    end
    navigation.refreshPass=refresh
    sf.Destroying:Once(function()
        if timer then task.cancel(timer) timer=nil end
        if navigation.refreshPass==refresh then navigation.refreshPass=nil end
    end)
    tick()
end

function BUILD.season(p,c)
    navigation.refreshSeason=require(RP.RPSeasonPanel).draw(p,c,profile,iconView,function(payload)
        local r=ask("seasonClaim",payload)
        if r.ok then
            profile=receipts:full(profile,r)
            RollPanel.update(profile.rollState)
            if r.reward and r.reward.divine then require(RP.RPRareGlow).show(lp,ITEMS.byId[r.reward.divine]) end
            if current~="season" and r.msg then crier(r.msg,4) end
        else
            refreshProfile(function() return current=="season" end)
        end
        return r,profile
    end)
end
function BUILD.throne(p,c)
 require(RP.RPRoyalClient).throne(p,c,closeMenu)
end
local rankTab=1
function BUILD.ranking(p,c)
	require(RP:WaitForChild("RPLeaderboardUI"))(K,RP,lp,p,c,rankTab,function(tab)
		rankTab=tab
		openMenu("ranking",true)
	end)
end
function BUILD.community(p,c)
 require(RP.RPCommunity).draw(p,c,K,profile,ask)
end
function navigation.choose(key,v,redrawSettings)
    -- Coalesce rapid taps on the same row. Only one request goes out at
    -- a time, even while the menu is being rebuilt for a different scale.
    local queue=navigation.preferences
    if not queue then queue={} navigation.preferences=queue end
    local entry=queue[key]
    if not entry then
        entry={saved=setting(key)}
        queue[key]=entry
    end
    entry.wanted=v
    profile.settings=profile.settings or {}
    profile.settings[key]=v
    applySetting(key,v)
    if redrawSettings then openMenu("settings",true) end
    if navigation.writing then return end
    navigation.writing=true
    task.defer(function()
        while next(queue) do
            local id,request=next(queue)
            local sent=request.wanted
            local failed=false
            if request.saved~=sent then
                local reply=ask("setting",{k=id,v=sent})
                if not reply.ok and reply.msg=="Slow down." and sent==request.wanted then
                    task.wait(.09)
                    if sent==request.wanted then reply=ask("setting",{k=id,v=sent}) end
                end
                if reply.ok then request.saved=sent
                elseif sent==request.wanted then failed=true end
            end
            if request.saved==request.wanted or failed then
                queue[id]=nil
                profile.settings=profile.settings or {}
                profile.settings[id]=request.saved
                applySetting(id,request.saved)
                if failed then
                    local msg=id=="hideRolls" and "Could not save Hide rolls. Try again." or "Could not save setting. Try again."
                    if current=="settings" then status=msg openMenu("settings",true)
                    elseif not current then crier(msg,4) end
                end
            end
            if next(queue) then task.wait(.065) end
        end
        navigation.writing=nil
    end)
end
function BUILD.settings(p, c)
    local w=c.w-6
    local sf=list(p,{x=c.x,y=c.y,w=w,h=c.h},400)
    sf.Name="Preferences"
    local touch=c.touch
    local h=touch and math.clamp(math.ceil(44/c.pixels),30,56) or (c.gamepad and 29 or 25)
    local previousRow,activeRow={},{}
    local function joinRows()
        for i,b in activeRow do
            b.NextSelectionLeft=activeRow[i-1] or b
            b.NextSelectionRight=activeRow[i+1] or b
            b.NextSelectionUp=previousRow[math.min(i,#previousRow)] or p:FindFirstChild("Back") or p.Close
        end
        for i,b in previousRow do b.NextSelectionDown=activeRow[math.min(i,#activeRow)] end
        previousRow,activeRow=activeRow,{}
    end
    local y=0
    local function choose(key,v) navigation.choose(key,v,true) end
    local function option(row,name,x,width,fn)
        local b=Instance.new("TextButton")
        b.Name,b.Text=name,""
        b:SetAttribute("ItemKey",row.Name)
        table.insert(activeRow,b)
        b.Position,b.Size=K.U2(x,0),K.U2(width,h)
        b.BackgroundTransparency=1
        b.Activated:Connect(function() if sf.Parent then fn() end end)
        b.Parent=row
        return b
    end
    local function row(name,key,values,style)
        local base=Guide.panel(sf,0,y,w,h)
        base.Name=key
        local chosen=setting(key)
        local pending=navigation.preferences and navigation.preferences[key]
        if pending then chosen=pending.wanted end
        local count=values and #values or 1
        local width=math.min(touch and math.max(51,math.ceil(44/c.pixels)) or 43,(w-90)/count)
        local first=w-width*count-3
        Guide.text(base,name,8,1,first-10,h-2,touch and 12.5 or 11.4,KC.txt,Enum.TextXAlignment.Left)
        if not values then
            local b=option(base,"Toggle",0,w,function() choose(key,not chosen) end)
            b:SetAttribute("Checked",chosen)
            local track=Guide.panel(b,w-37,(h-15)/2,29,15,chosen and UI.color.main or hex("4A4C55"),7.5)
            local knob=Guide.panel(track,chosen and 16 or 2,2,11,11,KC.txt,5.5)
            knob.Name="Knob"
            for _,part in {track,knob} do part:SetAttribute("Illuminated",true) end
        else
            for i,v in values do
                local b=option(base,"Option_"..i,first+(i-1)*width,width,function() choose(key,v) end)
                local active=v==chosen
                b:SetAttribute("Checked",active)
                if key=="ui" and active then navigation.settingsEntry=b end
                local center=width*.5
                local color=active and hex("1C1D21") or KC.txt
                Guide.panel(b,1,2,width-2,h-4,active and KC.gold or hex("1C1D21"),4)
                if style=="size" then
                    Guide.text(b,"A",1,1,width-2,h-2,7+2.6*i,color)
                elseif style=="volume" then
                    if v==0 then
                        Guide.text(b,"×",1,0,width-2,h,17,color)
                    else
                        for j=1,3 do
                            local bar=K.R(b,center-8+(j-1)*6,h/2+6-j*4,4,j*4,color)
                            if j>1 and v<1 then bar.BackgroundTransparency=.8 end
                        end
                    end
                else
                    Guide.text(b,v,1,1,width-2,h-2,11.4,color)
                end
            end
        end
        joinRows()
        y+=h+3
    end
    if profile.saving==false then
        Guide.text(sf,"Session only",0,y,w,16,10.3,KC.gold)
        y+=19
    end
    row("UI size","ui",{.8,1,1.25},"size")
    row("Chat size","bubble",{14,16,20},"size")
    y+=4
    row("Music","music",{0,.5,1},"volume")
    row("Ambience","ambience",{0,.5,1},"volume")
    y+=4
    row("Particles","particles")
    row("Glare","glare")
    row("Show HUD","hud")
    row("Hide rolls","hideRolls")
    row("Highlight allies","allies")
    row("Reduce motion","rm")
    if UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse then
        y+=4
        row("Bag key","bagKey",{"B","K","V"})
    end
    y+=5
    local rights=Guide.panel(sf,0,y,w,42,hex("27292F"))
    Guide.text(rights,"© 2026 Naranxia • Naraige  |  All rights reserved",6,3,w-12,18,10.2,KC.gold)
    Guide.text(rights,"Original designs, artwork and code. Third-party rights reserved.",5,21,w-10,15,9.3,KC.sec)
    sf.CanvasSize=K.U2(0,y+46)
    sf.CanvasPosition=Vector2.new(0,scrollPositions.settings or 0)
    sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function() scrollPositions.settings=sf.CanvasPosition.Y end)
end

-- CoreUISafeInsets already reserves the Roblox bar, notches and home indicator.
local GuiService = game:GetService("GuiService")
do
    -- Share one high-contrast frame without changing the engine's selection
    -- image for core menus, trade invitations or the character creator.
    local ring=Instance.new("Frame")
    ring.Name="MenuSelection"
    ring.Size=UDim2.fromScale(1,1)
    ring.BorderSizePixel=0
    ring.BackgroundTransparency=1
    Instance.new("UICorner",ring).CornerRadius=UDim.new(0,8)
    local edge=Instance.new("UIStroke")
    edge.Color=hex("F7F7F8")
    edge.Thickness=2.5
    edge.Parent=ring
    local shadow=Instance.new("Frame")
    shadow.Position=UDim2.fromOffset(1,1)
    shadow.Size=UDim2.new(1,-2,1,-2)
    shadow.BackgroundTransparency=1
    shadow.BorderSizePixel=0
    Instance.new("UICorner",shadow).CornerRadius=UDim.new(0,7)
    local keyline=Instance.new("UIStroke")
    keyline.Color=hex("1C1D21")
    keyline.Thickness=1
    keyline.Parent=shadow
    shadow.Parent=ring
    mroot.DescendantAdded:Connect(function(o)
        if (o:IsA("GuiButton") or o:IsA("TextBox")) and not o.SelectionImageObject then
            o.SelectionImageObject=ring
        end
    end)
end
function navigation.available(button,pageRoot)
    if not button or not button:IsDescendantOf(pageRoot) or not button:IsA("GuiObject")
        or not button.Selectable or not button.Active then return false end
    local at=button
    while at and at~=pageRoot do
        if at:IsA("GuiObject") and (not at.Visible or not at.Interactable) then return false end
        at=at.Parent
    end
    return true
end
lp:GetAttributeChangedSignal("HideArmour"):Connect(function()
	if current=="bag" then openMenu("bag",true) end
end)
-- Execute uses F and gamepad B. Do not let a menu shortcut or a quick
-- back press use the same input as the nearby combat prompt.
local executions={}
local function releasePrompt(prompt)
    local link=executions[prompt]
    if link then executions[prompt]=nil link:Disconnect() end
end
local promptService=game:GetService("ProximityPromptService")
promptService.PromptShown:Connect(function(prompt)
    if prompt.Name~="Execute" or prompt.KeyboardKeyCode~=Enum.KeyCode.F then return end
    if current then prompt.Enabled=false return end
    if prompt.Parent and prompt.Enabled and not executions[prompt] then
        executions[prompt]=prompt.Destroying:Once(function() executions[prompt]=nil end)
    end
end)
promptService.PromptHidden:Connect(releasePrompt)
local function suspendExecutions()
    -- RPFight alone decides when combat can resume.
    for prompt in executions do
        if prompt.Parent then prompt.Enabled=false end
        releasePrompt(prompt)
    end
end
openMenu = function(id, keep, source, initialFilter)
    if (id=="shop" or id=="auction") and not RollTree.canVisit(lp,"merchant") then return end
    local body=lp.Character
    local hum=body and body:FindFirstChildOfClass("Humanoid")
    if body and (body:GetAttribute("Downed") or (hum and hum.Health<=0)) then return end
    if (id=="auction" or id=="shop" or id=="bank" or id=="community") and body and body:GetAttribute("Cuffed") then return end
    if not TITLES[id] or lp:GetAttribute("TourActive") or lp:GetAttribute("Creating") then return end
    -- Async responses may repaint their own page. They can never navigate.
    if keep and current~=id then return end

    local switching=(current=="rolls" and id=="fusion") or (current=="fusion" and id=="rolls")
        or (source=="FounderLink" and current=="faction" and id=="rolls")
    if not keep and current and current~="home" and id~=current and id~="home" and not switching then return end
    if id=="character" then closeMenu() lp:SetAttribute("EditCharacter",true) return end
    if current==id and not keep then closeMenu() return end
    if not keep then
        navigation.generation+=1
        if current=="home" and id~="home" then navigation.homeTile="Open_"..id end
        navigation.fromHome=(switching and navigation.fromHome) or (current=="home" and id~="home")

        selected,confirm,page,filter=nil,nil,1,initialFilter or "all"
        table.clear(scrollPositions)
        bannerEdit,pendingKick,pendingLeave=nil,nil,false
        status=""
        local generation=navigation.generation
        if id=="faction" then fdata=nil end
        local profilePage=id=="bag" or id=="codex" or id=="trade" or id=="bank" or id=="shop" or id=="rolls" or id=="fusion"
            or id=="pass" or id=="season" or id=="community" or id=="settings"
        if profilePage or id=="faction" then
            task.defer(function()
                local lastMessage
                local function active()
                    return generation==navigation.generation
                end
                for attempt=1,3 do
                    if not readReady(active) then return end
                    local reply=ask(id=="faction" and "factions" or "profile")
                    if generation~=navigation.generation then return end
                    if reply.ok then
                        if id=="faction" then fdata=reply else
                            profile=receipts:full(profile,reply)
                            if not (navigation.preferences and navigation.preferences.hideRolls) then
                                applySetting("hideRolls",setting("hideRolls"))
                            end
                        end
                        if id=="pass" and navigation.refreshPass then
                            navigation.refreshPass()
                            return
                        end
                        if id=="season" and navigation.refreshSeason then
                            navigation.refreshSeason(profile,true)
                            return
                        end
                        if id=="codex" and navigation.index then
                            navigation.index.error=nil
                            navigation.index:refresh()
                            return
                        end
                        if id=="fusion" then
                            require(RP.RPFusionPanel).update(profile)
                            return
                        end
                        -- A delayed initial bag refresh must not cancel an active review.
                        if id=="shop" and scrollPositions.saleReview then
                            scrollPositions.saleChanged=true
                            return
                        end
                        -- An opening reply can also arrive while a bank amount is being typed.
                        if id=="bank" and scrollPositions.bankInterest and (sending or UIS:GetFocusedTextBox()) then
                            if not sending then scrollPositions.bankInterest.sync() end
                            return
                        end
                        -- Refresh once editing ends, even if the query itself stayed the same.
                        if id=="faction" or not UIS:GetFocusedTextBox() and not (id=="bag" and (scrollPositions.bagPress or (navigation.index and navigation.index.bagPrompt))) then openMenu(id,true)
                        elseif id=="bag" then scrollPositions.bagChanged=true end
                        return
                    end
                    lastMessage=reply.msg
                    if reply.msg~="Slow down." and reply.msg~="Your profile is still loading." and reply.msg~="Faction records are loading. Try again shortly." then break end
                    if attempt<3 and reply.msg~="Slow down." then task.wait(.31) end
                end
                if generation==navigation.generation and id=="codex" and navigation.index then
                    navigation.index.error="Could not update collections. Reopen to retry."
                    navigation.index:refresh()
                elseif generation==navigation.generation and id=="faction" then
                    fdata={ok=false,msg=lastMessage}
                    openMenu(id,true)
                end
            end)
        end
    end
    navigation.fusion=keep and id=="fusion" and require(RP.RPFusionPanel).capture() or nil
    local selectedButton=GuiService.SelectedObject
    local focus=keep and selectedButton and selectedButton:IsDescendantOf(mroot) and
        {name=selectedButton.Name,key=selectedButton:GetAttribute("ItemKey"),
            bankSide=selectedButton:GetAttribute("BankSide")} or nil
    current=id
    navigation.menuFill.Visible=id~="emotes"
    lp:SetAttribute("EmotesOpen",id=="emotes")
    navigation.backContext.Enabled=not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox()
    lp:SetAttribute("MenuVisible",true)
    suspendExecutions()
    clearPage()
    local UW,UH=K.UW(mroot),mroot:GetAttribute("MenuHeight") or 360
    local holder=K.box(mroot,0,0,UW,UH)
    local c,f=Shell.mount(holder,UW,UH,id,TITLES[id],navigation.fromHome,backMenu,closeMenu)
    if id=="bag" then f.Title.Text=bagTitle(profile.rollState) end
    if id=="home" then
        Shell.home(f,c,MENUS,openMenu,deal~=nil,closeMenu)
    else
        -- A gift warning stays visible for as long as that revision is armed.
        -- Keep a receipt until its deadline even when a refresh remounts the page.
        local feedback=status~="" and copy.message(status)
        local warning
        if id=="trade" and deal and deal.accepted and deal.locked then
            warning=confirm~=nil and confirm==deal.rev and "You receive nothing. Confirm again to gift."
                or "Check both offers before confirming."
        end
        if c.mobile or id=="faction" or id=="shop" or id=="bank" or id=="auction" then
            local now=os.clock()
            if feedback then
                scrollPositions.notice={text=feedback,untilTime=now+3.2}
                status=""
            end
            local receipt=scrollPositions.notice
            local timed=receipt and receipt.untilTime>now
            local heading=f.Title
            local old=heading.Text
            local message=timed and receipt.text or warning
            if message then
                -- TextScaled also enables wrapping. Turning wrapping off
                -- after a receipt would shrink the title to its base font.
                heading.Text=message
                if timed then task.delay(receipt.untilTime-now,function()
                    if heading.Parent and scrollPositions.notice==receipt then
                        scrollPositions.notice=nil
                        heading.Text=warning or old
                    end
                end) end
            end
        elseif feedback or warning then
            K.T(f,feedback or warning,c.x,c.y+2,.92,feedback and hex("F7F7F8") or hex("BABBC1"),{w=c.w,fit=true,trunc=true})
            c.y+=17 c.h-=17
        end
        BUILD[id](f,c)
    end
    if UIS.PreferredInput==Enum.PreferredInput.Gamepad then
        local target
        if id=="home" and not keep and navigation.homeTile then
            target=f:FindFirstChild(navigation.homeTile,true)
            navigation.homeTile=nil
        elseif focus and id~="fusion" then
            if id=="shop" and (focus.name=="ConfirmSellAll" or focus.name=="CancelSellAll") then
                focus.name="SellAll"
            elseif id=="shop" and (focus.name=="ConfirmSellSelected" or focus.name=="CancelSellSelected") then
                focus.name="SellSelected"
            end
            for _,button in f:GetDescendants() do
                if button.Name==focus.name and (button:IsA("GuiButton") or button:IsA("TextBox"))
                    and button:GetAttribute("ItemKey")==focus.key
                    and (id~="bank" or button:GetAttribute("BankSide")==focus.bankSide)
                    and navigation.available(button,f) then
                    -- Ambiguous anonymous rows must never steal the focus.
                    if target then target=nil break end
                    target=button
                end
            end
        end
        if not navigation.available(target,f) then
            target=GuiService.SelectedObject
            if not navigation.available(target,f) then
                target=if id=="settings" then navigation.settingsEntry
                    elseif id=="home" then f:FindFirstChild("Open_"..MENUS[1].id,true)
                    elseif id=="bag" then f:FindFirstChild("BagType",true)
                    elseif id=="faction" then navigation.factionEntry
                    elseif id=="emotes" then f:FindFirstChild("Pose_kneel",true)
                    elseif id=="auction" then f:FindFirstChild("ListingPrice",true) or f:FindFirstChild("AuctionBack",true) or f:FindFirstChild("Tab_browse",true)
                    elseif id=="bank" then f:FindFirstChild("DepositAmount",true)
                    elseif id=="trade" then f:FindFirstChild("PlayerSearch",true)
                    else nil
            end
        end
        if not navigation.available(target,f) then target=f:FindFirstChild("Back") or f:FindFirstChild("Close") end
        if target and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox() then
            GuiService.SelectedObject=target
        end
    elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(f) then
        GuiService.SelectedObject=nil
    end
    if not keep then K.slideIn(f) end
end

-- Lift only this menu while its field is behind the on-screen keyboard.
-- Do not rebuild controls during typing or move the HUD for Roblox chat.
do
    local queued=false
    local function fitKeyboard()
        queued=false
        local box=UIS:GetFocusedTextBox()
        local keyboard=UIS.OnScreenKeyboardPosition
        local extent=UIS.OnScreenKeyboardSize
        local lift=0
        if current and box and box:IsDescendantOf(mroot) and UIS.OnScreenKeyboardVisible
            and extent.Y>0 and extent.X>0 and mgui.AbsoluteSize.Y>0 then
            local x=box.AbsolutePosition.X
            if x+box.AbsoluteSize.X>keyboard.X and x<keyboard.X+extent.X then
                local top=mgui.AbsolutePosition.Y
                local offset=box.AbsolutePosition.Y-mroot.AbsolutePosition.Y
                local bottom=top+offset+box.AbsoluteSize.Y
                local limit=keyboard.Y>0 and keyboard.Y or top+mgui.AbsoluteSize.Y-extent.Y
                lift=math.clamp(bottom-limit+10,0,math.max(0,offset-6))
            end
        end
        mroot.Position=UDim2.fromScale(0,-lift/math.max(1,mgui.AbsoluteSize.Y))
    end
    local function queue()
        if queued then return end
        queued=true
        task.defer(fitKeyboard)
    end
    for _,key in {"OnScreenKeyboardVisible","OnScreenKeyboardPosition","OnScreenKeyboardSize"} do
        UIS:GetPropertyChangedSignal(key):Connect(queue)
    end
    UIS.TextBoxFocused:Connect(queue)
    UIS.TextBoxFocusReleased:Connect(function() task.delay(.1,queue) end)
end
local resizeSerial=0
local function resizeMenu()
	resizeSerial+=1
	local stamp=resizeSerial
	task.delay(.12,function()
        if stamp~=resizeSerial or not current then return end
        -- A viewport change replaces every control. Only resume a field the
        -- player is still editing when this resize actually starts.
        local box=UIS:GetFocusedTextBox()
        local key,cursor,selection
        if box and box:IsDescendantOf(mroot) then
            key,cursor,selection=box.Name,box.CursorPosition,box.SelectionStart
        end
        local id,generation=current,navigation.generation

        openMenu(id,true)
        if not key then return end
        local nextBox=mroot:FindFirstChild(key,true)
        if not nextBox or nextBox==box or not nextBox:IsA("TextBox") then return end
        task.defer(function()
            if stamp~=resizeSerial or current~=id or navigation.generation~=generation or GuiService.MenuIsOpen
                or UIS:GetFocusedTextBox() or not nextBox:IsDescendantOf(mroot) or not nextBox.TextEditable then return end
            nextBox:CaptureFocus()
            if nextBox:IsFocused() then
                if cursor>0 then nextBox.CursorPosition=math.min(cursor,#nextBox.Text+1) end
                if selection>0 then nextBox.SelectionStart=math.min(selection,#nextBox.Text+1) end
            end
        end)
	end)
end
mroot:GetAttributeChangedSignal("UW"):Connect(resizeMenu)
mroot:GetAttributeChangedSignal("MenuHeight"):Connect(resizeMenu)
mroot:GetAttributeChangedSignal("CompactMenu"):Connect(resizeMenu)
mroot.UIScale:GetPropertyChangedSignal("Scale"):Connect(resizeMenu)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(resizeMenu)
mgui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resizeMenu)
local rounds={}
local function practice(p)
	local pad=p.Parent
	local state=rounds[p]
	if state then
		if state.done then return end
		state.done=true
		local hit=state.go
		p.ActionText=hit and ("%d ms"):format(math.round((os.clock()-hit)*1000)) or "Too soon"
		pad.Color=hit and Color3.fromRGB(247,195,66) or Color3.fromRGB(155,52,43)
		task.delay(1.6,state.reset)
		return
	end
	state={colour=pad.Color,title=p.ActionText}
	rounds[p]=state
	function state.reset()
		if rounds[p]~=state then return end
		rounds[p]=nil
		if p.Parent then p.ActionText=state.title pad.Color=state.colour end
	end
	p.ActionText="Wait for green"
	task.delay(1+math.random()*1.8,function()
		if state.done then return end
		if not p.Parent then state.reset() return end
		state.go=os.clock()
		pad.Color=Color3.fromRGB(61,235,104)
		p.ActionText="Strike!"
		task.delay(3,function() if not state.done then state.reset() end end)
	end)
end
task.defer(function()
	local residents=require(RP.RPResidents).build(workspace) require(RP.RPResidentMotion).start(residents)
    local function loginNotice()
        local value=lp:GetAttribute("LoginReward")
        local quests=lp:GetAttribute("QuestAtLogin") or 0
        local login=tonumber(value) or 0
        if login+quests>0 then crier((quests>0 and "Quests" or "Daily").."  +"..(login+quests).." crowns",6) end
    end
    if lp:GetAttribute("QuestProgress")~=nil then loginNotice()
    else lp:GetAttributeChangedSignal("QuestProgress"):Once(loginNotice) end
end)
task.spawn(function() require(RP:WaitForChild("RPTyping")).start(lp,RP:WaitForChild("Typing")) end)
task.spawn(function() require(RP:WaitForChild("RPCeremony")).start(lp,crier) end)
-- Presentation stays independent of the stationary server pickup.
task.spawn(function()
    local folder=workspace:WaitForChild("CastleServer"):WaitForChild("WildPotions")
    require(RP:WaitForChild("RPPotionEffects")).bind(lp,folder,RollTree)
end)
promptService.PromptTriggered:Connect(function(prompt, who)
 if who~=lp or current or not prompt.Parent or lp:GetAttribute("TourActive") or lp:GetAttribute("Creating") then return end
	local resident=prompt:GetAttribute("Resident")
	if resident then
        if not require(RP.RPResidents).list[resident] then return end
        local r=ask("resident",{key=resident})
		updateContracts()
		crier(r.msg or "Try again.",8)
		return
	end
	local action=prompt:GetAttribute("RoomAction")
	if action=="practice" then practice(prompt) return end
    if action=="ranking" then
        local tab=prompt:GetAttribute("RankTab")
        if tab then rankTab=tab end
    end
	if action and TITLES[action] then openMenu(action) return end
	if prompt.Parent:GetAttribute("Merchant") then
		lp:SetAttribute("TryOn",nil)
		openMenu("shop")
	end
end)
-- crowns for time in the castle: the crier says so
RP:GetAttributeChangedSignal("Crier"):Connect(function()
	local t = tostring(RP:GetAttribute("Crier") or ""):match("^(.*)|[%d%.]+$")
	if t and t ~= "" then crier(t, 8) end
end)
lp:GetAttributeChangedSignal("Invited"):Connect(function()
	local n = tostring(lp:GetAttribute("Invited") or ""):match("^(.*)|[%d%.]+$")
	if n then crier("Invite · "..n.." · Reply in Faction.",10) end
end)
lp:GetAttributeChangedSignal("FactionAsk"):Connect(function()
	local n = tostring(lp:GetAttribute("FactionAsk") or ""):match("^(.*)|[%d%.]+$")
	if n then crier(n.." asks to join · Answer in Faction.",10) end
end)
lp:GetAttributeChangedSignal("Income"):Connect(function()
	local v = tostring(lp:GetAttribute("Income") or ""):match("^(%d+)@")
	if v then crier("+"..v.." crowns",5) end
end)
do
    local pages=Instance.new("InputContext")
    pages.Name="MenuShortcuts"
    pages.Parent=mgui
    local function blocked()
        return GuiService.MenuIsOpen or UIS:GetFocusedTextBox() or lp:GetAttribute("Creating")
            or lp:GetAttribute("TourActive")
    end
    local function bind(context,name,code,run)
        local act=Instance.new("InputAction")
        act.Name=name
        act.Type=Enum.InputActionType.Bool
        local key=Instance.new("InputBinding")
        key.KeyCode=code
        key.Parent=act
        act.Pressed:Connect(run)
        act.Parent=context
    end
    bind(pages,"OpenMenu",Enum.KeyCode.ButtonL3,function()
        if blocked() then return end

        if current then closeMenu()
        elseif not lp:GetAttribute("MenuVisible") and not lp:GetAttribute("EmotesOpen") then openMenu("home") end
    end)
    bind(navigation.backContext,"Back",Enum.KeyCode.ButtonB,function()
        if current and not blocked() then backMenu() end
    end)
    local function syncBack()
        navigation.backContext.Enabled=current~=nil and not blocked()
    end
    GuiService.MenuOpened:Connect(syncBack)
    GuiService.MenuClosed:Connect(syncBack)
    UIS.TextBoxFocused:Connect(syncBack)
    UIS.TextBoxFocusReleased:Connect(function() task.defer(syncBack) end)
    local shortcuts=table.clone(MENUS)
    table.insert(shortcuts,{id="boosts",key="L"})
    table.insert(shortcuts,{id="rolls",key="J"})
    for _,entry in shortcuts do
        if entry.key then
            local id=entry.id
            local shortcut=Instance.new("InputAction")
            shortcut.Name="Toggle_"..id
            shortcut.Type=Enum.InputActionType.Bool
            shortcut.Parent=pages
            local key=Instance.new("InputBinding")
            key.KeyCode=Enum.KeyCode[entry.key] key.Parent=shortcut
            menuBindings[id]=key
            shortcut.Pressed:Connect(function()
                if blocked() or (current and current~=id and current~="home") then return end
                if id=="faction" and next(executions) then return end
                if id=="boosts" and lp:GetAttribute("EmotesOpen") then return end
                openMenu(id)
            end)
        end
    end
    UIS.InputBegan:Connect(function(io,done)
        if done or blocked() then return end
        local navigating=io.KeyCode==Enum.KeyCode.DPadUp and game:GetService("GuiService").SelectedObject~=nil
        if not current and not navigating and (io.KeyCode==Enum.KeyCode.H or io.KeyCode==Enum.KeyCode.DPadUp) then nextLook()
        elseif current and io.KeyCode==Enum.KeyCode.Backspace then backMenu() end
    end)
end

RP:GetAttributeChangedSignal("LikeLuckUntil"):Connect(function()
 local untilAt=RP:GetAttribute("LikeLuckUntil") or 0
 if untilAt>os.time() then crier(require(RP.RPCommunity).progress(),7) end
end)

task.spawn(function()
 local remote=RP:WaitForChild("IdleReturn",30)
 if remote then require(RP:WaitForChild("RPIdleClient")).start(lp,remote,crier) end
end)
-- first contact: load the profile, apply its settings, greet
task.spawn(function()
    -- Server publication wakes the first read even if a loading notice is
    -- already showing. Stop the reminder once the wallet is available.
    if lp:GetAttribute("Crowns")==nil then
        local reminder
        local function notify()
            reminder=nil
            if lp:GetAttribute("Crowns")~=nil or not lp:GetAttribute("ProfileWaiting") then return end
            crier("Loading your profile… Retrying.",5)
            reminder=task.delay(4,notify)
        end
        local waiting=lp:GetAttributeChangedSignal("ProfileWaiting"):Connect(function()
            if not reminder then notify() end
        end)
        notify()
        while lp:GetAttribute("Crowns")==nil do lp:GetAttributeChangedSignal("Crowns"):Wait() end
        waiting:Disconnect()
        if reminder then task.cancel(reminder) end
    end
    for attempt=1,3 do
        if profile.ok then break end
        refreshProfile(function() return not profile.ok end)
        if profile.ok or attempt==3 then break end
        task.wait(.31)
    end
    for k in DEFAULTS do
        local pending=navigation.preferences and navigation.preferences[k]
        if pending then applySetting(k,pending.wanted) else applySetting(k,setting(k)) end
    end
end)