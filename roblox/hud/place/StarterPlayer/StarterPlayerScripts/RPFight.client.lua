-- Throne status, shield stance and replicated gestures.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local TCS = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Motion=require(RP:WaitForChild("RPMovement"))
local movement=Motion.bind(lp)
local fight = RP:WaitForChild("Fight")
local Weapons=require(RP:WaitForChild("RPWeapons"))
local FX=require(RP:WaitForChild("RPCombatFX"))
local timing=require(RP:WaitForChild("RPStrikeTiming"))
local Strike=require(RP:WaitForChild("RPStrikeMotion"))
local items=require(RP:WaitForChild("RPItems"))
local Finish=require(RP:WaitForChild("RPFinish"))
local Ballistics=require(RP:WaitForChild("RPBallistics"))
local Archery=require(RP:WaitForChild("RPArchery"))
local Holsters=require(RP:WaitForChild("RPHolsters"))
local function weaponModel(char)
	local gear=char and char:FindFirstChild("Gear")
	return gear and gear:GetAttribute("WeaponModel")
end
local mobileSession=false
local function deviceIcon(input,touch,keyboard,mouse)
	if touch and (not keyboard or not mouse) then mobileSession=true end
	if mobileSession then return "Touch" end
	if input==Enum.PreferredInput.Gamepad then return "Gamepad" end
	if touch and input==Enum.PreferredInput.Touch then return "Touch" end
	return "Desktop"
end
local function reportControls()
	local icon=deviceIcon(UIS.PreferredInput,UIS.TouchEnabled,UIS.KeyboardEnabled,UIS.MouseEnabled)
	if lp:GetAttribute("Controls")~=icon then fight:FireServer("controls",icon) end
end
local retryPending=false
local function controlsChanged()
	if retryPending then return end
	retryPending=true
	reportControls()
	-- Re-evaluate the latest state after the server's 400 ms cooldown.
	task.delay(.55,function()
		retryPending=false
		reportControls()
	end)
end
for _,key in {"TouchEnabled","KeyboardEnabled","MouseEnabled","PreferredInput"} do
	UIS:GetPropertyChangedSignal(key):Connect(controlsChanged)
end
lp:GetAttributeChangedSignal("Controls"):Connect(controlsChanged)
lp.CharacterAdded:Connect(controlsChanged)
task.defer(controlsChanged)
task.delay(3,reportControls)

local UI = require(RP:WaitForChild("RPRobloxUI"))
local GOLD, INK, PANEL, RED = UI.color.text, UI.color.text, UI.color.page, Color3.fromHex("c0392b")
-- A dark see-through panel with a hairline, like the rest of the HUD.
local function glass(o, r, line)
	o.BackgroundColor3=PANEL
	o.BackgroundTransparency=UI.glass
	o:SetAttribute("Illuminated",true)
	UI.round(o,r)
	if line~=false then UI.line(o) end
end
local gui = Instance.new("ScreenGui")
gui.Name = "RPFight"; gui.ResetOnSpawn = false; gui.DisplayOrder = 6; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
-- hidden while the character screen is open (RPCreator)
local function shown() gui.Enabled = lp:GetAttribute("Creating") ~= true end
lp:GetAttributeChangedSignal("Creating"):Connect(shown)
shown()
local scale = Instance.new("UIScale")
scale.Parent = gui
local function rescale()
 local cam=workspace.CurrentCamera
 if not cam then return end
 local v=cam.ViewportSize
 -- The view measures 1x1 until its first frame: wait for the real size.
 if math.min(v.X,v.Y)<50 then return end
 scale.Scale=math.min(math.max(.65,v.Y/720),v.X/374,v.Y/424)
end
local viewLink
local function watchView()
 if viewLink then viewLink:Disconnect() viewLink=nil end
 local cam=workspace.CurrentCamera
 if cam then viewLink=cam:GetPropertyChangedSignal("ViewportSize"):Connect(rescale) end
 rescale()
end
watchView()
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rescale)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(watchView)
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do (o :: any)[k] = v end
	o.Parent = parent
	return o
end
do
 local banner=new("TextLabel",{Name="CrownRespawn",Visible=false,AnchorPoint=Vector2.new(.5,1),Position=UDim2.fromScale(.5,.8),Size=UDim2.fromOffset(302,42),BackgroundColor3=Color3.fromHex("1C1D21"),BackgroundTransparency=.1,Font=Enum.Font.BuilderSansBold,TextColor3=Color3.fromHex("F7F7F8"),TextSize=18,BorderSizePixel=0},gui)
 glass(banner,12)
 local function countdown()
  local due=lp:GetAttribute("WarRespawnAt")
  banner.Visible=due~=nil
  while due and gui.Parent and lp:GetAttribute("WarRespawnAt")==due do
   local left=math.ceil(due-workspace:GetServerTimeNow())
   banner.Text=left>0 and ("Crown War   •   Respawn in "..left.."s") or "Respawning…"
   task.wait(.2)
  end
 end
 lp:GetAttributeChangedSignal("WarRespawnAt"):Connect(countdown)
 task.spawn(countdown)
end
task.spawn(function()
 local desk=require(RP:WaitForChild("RPCastle")).at("prison",68,16,53)
 local mount=new("Attachment",{Name="WarrantBook",CFrame=desk},workspace.Terrain)
 local prompt=new("ProximityPrompt",{ObjectText="Royal Prison",ActionText="Arrest warrants",MaxActivationDistance=7,RequiresLineOfSight=false,Enabled=false},mount)
 local MenuLayout=require(RP:WaitForChild("RPMenuLayout"))
 local panel=new("Frame",{Name="ArrestWarrants",Visible=false,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(350,394),BackgroundColor3=Color3.fromHex("27292F"),BorderSizePixel=0},gui)
 glass(panel,12)
 panel.BackgroundTransparency=.04
 local function button(parent,title,w,h)
  return new("TextButton",{Text=title,TextSize=16,Font=Enum.Font.BuilderSansBold,TextColor3=Color3.fromHex("F7F7F8"),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromHex("27292F"),BorderSizePixel=0},parent)
 end
 local header=button(panel,"Arrest warrants   •   5 min",300,46)
 header.Active=false
 header.BackgroundTransparency=1
 local close=button(panel,"×",48,46) close.Position=UDim2.fromOffset(302,0)
 close.BackgroundTransparency=1
 close.Activated:Connect(function() panel.Visible=false end)
 local list=new("ScrollingFrame",{Position=UDim2.fromOffset(10,55),Size=UDim2.fromOffset(330,328),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),ScrollBarThickness=5,BackgroundTransparency=1,BorderSizePixel=0},panel)
 local rows=new("UIListLayout",{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.Name},list)
 -- Only this window is laid out in physical pixels on small screens. Keep
 -- the shared combat scale and the original desktop dimensions unchanged.
 local fit=new("UIScale",{Scale=1},panel)
 local function caption(b,mobile)
  if mobile and not b:FindFirstChildOfClass("UITextSizeConstraint") then
   new("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=16},b)
  end
  b.TextScaled=mobile
  b.TextWrapped=mobile
 end
 local function arrange()
  if not panel.Parent or not panel.Visible then return end
  local s=gui.AbsoluteSize
  if math.min(s.X,s.Y)<100 then return end
  local mobile=MenuLayout.mobile(s.X,s.Y,UIS.PreferredInput==Enum.PreferredInput.Touch)
  local w,h,pad,head,cw,rowH,gap=350,394,10,46,48,42,5
  if mobile then
   w=math.floor(math.min(366,s.X*(s.X<s.Y and .86 or .72)))
   pad,head,cw,gap=7,40,42,4
   local room=math.floor(math.min(394,s.Y*.80))-head-2*pad
   local n=math.max(1,math.floor((room+gap)/(36+gap)))
   rowH=math.clamp(math.floor((room+gap)/n)-gap,36,44)
   local count=0
   for _,row in list:GetChildren() do if row:IsA("TextButton") then count+=1 end end
   h=head+2*pad+math.clamp(count,1,n)*(rowH+gap)-gap
  end
  fit.Scale=mobile and 1/math.max(.01,scale.Scale) or 1
  panel.ZIndex=mobile and 4 or 1
  panel.Size=UDim2.fromOffset(w,h)
  header.Size=UDim2.fromOffset(w-cw-2,head)
  close.Position=UDim2.fromOffset(w-cw,0)
  close.Size=UDim2.fromOffset(cw,head)
  caption(header,mobile)
  local y=mobile and head+pad or 55
  list.Position=UDim2.fromOffset(pad,y)
  list.Size=UDim2.fromOffset(w-2*pad,mobile and h-y-pad or 328)
  rows.Padding=UDim.new(0,gap)
  for _,row in list:GetChildren() do
   if row:IsA("TextButton") then
    row.Size=UDim2.fromOffset(w-2*pad-10,rowH)
    caption(row,mobile)
   end
  end
 end
 local function clearRows()
  for _,v in list:GetChildren() do if v:IsA("TextButton") then v:Destroy() end end
 end
 local function populate()
  clearRows()
  local count=0
  for _,t in Players:GetPlayers() do
   if t==lp or t:GetAttribute("RoyalCombat") or t:GetAttribute("JailUntil") then continue end
   count+=1
   local row=button(list,"",320,42) row.Name=t.Name
   local function refresh()
    local active=t:GetAttribute("WantedUntil")
    row.Text="@"..t.Name..(active and "    •    Revoke" or "    •    Issue")
    row.TextColor3=Color3.fromHex(active and "ff8079" or "F7F7F8")
   end
   refresh()
   local conn=t:GetAttributeChangedSignal("WantedUntil"):Connect(refresh)
   row.Destroying:Connect(function() conn:Disconnect() end)
   row.Activated:Connect(function() fight:FireServer("warrant",t.UserId) end)
  end
  if count==0 then button(list,"No eligible players",320,42).Active=false end
 end
 local links={
  gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange),
  scale:GetPropertyChangedSignal("Scale"):Connect(arrange),
  UIS:GetPropertyChangedSignal("PreferredInput"):Connect(arrange),
  panel:GetPropertyChangedSignal("Visible"):Connect(function()
   if not panel.Visible then clearRows() end
  end)
 }
 panel.Destroying:Once(function()
  for _,link in links do link:Disconnect() end
 end)
 prompt.Triggered:Connect(function() populate() panel.Visible=true arrange() end)
 while gui.Parent do
  local c=lp.Character
  local r=c and c:FindFirstChild("HumanoidRootPart")
  local ok=r and lp:GetAttribute("Crowned") and not c:GetAttribute("Downed") and (r.Position-desk.Position).Magnitude<=7.5
  if not ok then panel.Visible=false end
  prompt.Enabled=ok==true and not panel.Visible
  task.wait(.25)
 end
 mount:Destroy()
end)
local function label(parent, text, x, y, w, h, size, col, align)
	return new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size,
		Font = Enum.Font.GothamBold, TextColor3 = col, TextXAlignment = align or Enum.TextXAlignment.Left }, parent)
end

local castle=require(RP:WaitForChild("RPCastle"))
local function attackDelay(c,sand)
	local untilTime=c:GetAttribute("ProtectUntil") or 0
	if sand then untilTime=math.max(untilTime,c:GetAttribute("SandRecovery") or 0) end
	return untilTime-workspace:GetServerTimeNow()
end
local function onSand()
	local root=lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	return root~=nil and castle.freePvP(root.Position)
end
do
	local flag=label(gui,"FREE PVP",0,0,114,24,13,Color3.fromHex("F7F7F8"),Enum.TextXAlignment.Center)
	flag.Name="FreePvP" flag.AnchorPoint=Vector2.new(.5,1) flag.Position=UDim2.new(.5,0,1,-56)
	flag.BackgroundColor3=Color3.fromHex("C9353F") flag.BackgroundTransparency=.08 flag.Visible=false
	UI.round(flag,UDim.new(.5,0))
	task.spawn(function()
		while gui.Parent do
			local c=lp.Character
			local delayLeft=c and attackDelay(c,true) or 0
			flag.Text=delayLeft>0 and ("Ready in "..math.ceil(delayLeft).."s") or "FREE PVP"
			flag.Visible=onSand() and not c:GetAttribute("Downed") and not c:GetAttribute("FallenAt") and not lp:GetAttribute("EmotesOpen")
				and not c:GetAttribute("Finishing") and not lp:GetAttribute("MenuVisible") and not lp:GetAttribute("Creating")
			task.wait(.12)
		end
	end)
end

local timer=label(gui,"",0,0,320,32,15,GOLD,Enum.TextXAlignment.Center)
timer.AnchorPoint=Vector2.new(.5,0)
timer.Position=UDim2.new(.5,0,.78,0)
glass(timer,10)
timer.Visible=false
local suspect,locked,prompt
local function makePrompt()
prompt=Instance.new("ProximityPrompt")
prompt.Name="RoyalHandcuffs"
prompt.ActionText="Handcuff & escort"
prompt.KeyboardKeyCode=Enum.KeyCode.G
prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
prompt.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
prompt.HoldDuration=1.6
prompt.MaxActivationDistance=7
prompt.RequiresLineOfSight=false -- Server checks CastleSight between both roots.
prompt.UIOffset=Vector2.new(0,78)
prompt.PromptButtonHoldBegan:Connect(function()
	locked=suspect
	if locked then fight:FireServer("cuffBegin",locked.UserId) end
end)
prompt.PromptButtonHoldEnded:Connect(function() locked=nil end)
prompt.Triggered:Connect(function()
	if suspect then fight:FireServer("cuffEnd",suspect.UserId) end
	locked=nil
end)
prompt.Destroying:Connect(function() prompt=nil locked=nil suspect=nil end)
end
local function incapacitated(char)
	return char:GetAttribute("Cuffed") or char:GetAttribute("Downed")
end
local function refreshCuffs()
	if not prompt then makePrompt() end
	local now=workspace:GetServerTimeNow()
	local remaining=math.ceil((lp:GetAttribute("JailUntil") or 0)-now)
	local delayLeft=math.ceil((lp:GetAttribute("CuffReady") or 0)-now)
 local escort=lp:GetAttribute("Escorting")
 local prisoner=lp:GetAttribute("EscortedBy")
 timer.Visible=escort~=nil or prisoner~=nil or remaining>0 or (delayLeft>0 and lp:GetAttribute("RoyalCombat")==true)
 if timer.Visible then
  timer.Text=escort and "Escort to a Royal Prison cell gate"
    or prisoner and "Handcuffed  •  Under escort"
    or remaining>0 and ("Royal Prison  •  Release in "..remaining.." s")
    or ("Cuffs ready in "..delayLeft.." s")
 end

	local char=lp.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local selected,anchor
	local best=7.01
 -- No arrests during the Crown War, only executions.
 if root and not string.find(RP:GetAttribute("Throne") or "",'"open":true',1,true) and not incapacitated(char) and lp:GetAttribute("Room")~="Colosseum" and lp:GetAttribute("RoyalCombat") and not timer.Visible and not char:GetAttribute("AtStation") then
		for _,p in Players:GetPlayers() do
			if p==lp or (locked and locked~=p) or p:GetAttribute("FactionId")==lp:GetAttribute("FactionId") or (p:GetAttribute("CuffSafe") or 0)>now or p:GetAttribute("JailUntil") then continue end
   if (p:GetAttribute("WantedUntil") or 0)<=now and (p:GetAttribute("Aggro_"..lp.UserId) or 0)<=now then continue end
   local c=p.Character
   if (lp:GetAttribute("ArenaCombat") or p:GetAttribute("ArenaCombat")) and not (c and c:GetAttribute("Downed") and (p:GetAttribute("Aggro_"..lp.UserId) or 0)>now) then continue end
			local r=c and c:FindFirstChild("HumanoidRootPart")
			local h=c and c:FindFirstChildOfClass("Humanoid")
   if not r or not h or h.Health<=0 or h.Sit or c:GetAttribute("Cuffed") or p:GetAttribute("Escorting") or c:GetAttribute("AtStation") or c:FindFirstChildOfClass("ForceField") then continue end
			local distance=(r.Position-root.Position).Magnitude
			if distance<best then selected,anchor,best=p,r,distance end
		end
	end
    -- Keep X available for revival when a guard can also arrest the target.
    local down=anchor and anchor.Parent:GetAttribute("Downed")
    local key=down and Enum.KeyCode.ButtonL1 or Enum.KeyCode.ButtonX
    if prompt.GamepadKeyCode~=key then
        locked=nil
        prompt.GamepadKeyCode=key
    end
	if selected~=suspect or prompt.Parent~=anchor then
		locked=nil suspect=selected
		prompt.ObjectText=selected and (selected.DisplayName) or ""
		prompt.Parent=anchor
		prompt.Enabled=anchor~=nil
	end
end
task.spawn(function() while gui.Parent do refreshCuffs() task.wait(.18) end end)
require(RP:WaitForChild("RPChains")).start()
do
 local tags=game:GetService("CollectionService")
 local tween=game:GetService("TweenService")
 local open={false,false,false,false}
 task.spawn(function()
  while gui.Parent do
   -- Do not consume the first open state before the tagged gates have arrived.
   if not lp:GetAttribute("CastleReady") then task.wait(.12) continue end
   local now=workspace:GetServerTimeNow()
   for i=1,4 do
    local raised=(RP:GetAttribute("CellOpen"..i) or 0)>now
    if raised~=open[i] then
     open[i]=raised
     for _,p in tags:GetTagged("RoyalCellGate") do
      if p:GetAttribute("CellGate")==i and p:IsDescendantOf(workspace) then
       local base=p:GetAttribute("ClosedGate") or p.CFrame
       p:SetAttribute("ClosedGate",base)
       tween:Create(p,TweenInfo.new(.32),{CFrame=raised and base+castle.CELL_LIFT or base}):Play()
      end
     end
    end
   end
   task.wait(.12)
  end
 end)
end

-- Bottom centre, above transient notifications.
local gauges = new("Frame", { Name="ThroneStatus", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -56), Size = UDim2.fromOffset(300, 0),
 BorderSizePixel=0, Visible=false },gui)
glass(gauges,10)
UI.icon(gauges,"hudCrown",10,5,16,INK,true)
local heading=label(gauges,"",32,0,106,26,14,INK)
local counts=label(gauges,"",143,0,77,26,12,GOLD,Enum.TextXAlignment.Right)
local tracks={}
for i=1,4 do
 local line=new("Frame",{Position=UDim2.fromOffset(10,25+(i-1)*17),Size=UDim2.fromOffset(210,16),BackgroundTransparency=1},gauges)
 local tag=label(line,"",0,0,45,16,12,INK)
 local bar=new("Frame",{Position=UDim2.fromOffset(46,6),Size=UDim2.fromOffset(116,4),BackgroundColor3=UI.color.line,BackgroundTransparency=.8,BorderSizePixel=0},line)
 UI.round(bar,2)
 local fill=UI.round(new("Frame",{BorderSizePixel=0},bar),2)
 local value=label(line,"",164,0,46,16,12,INK,Enum.TextXAlignment.Right)
 tracks[i]={line,tag,fill,value}
end
local function drawGauges()
 local ok,t=pcall(HttpService.JSONDecode,HttpService,RP:GetAttribute("Throne") or "")
 if not ok or type(t)~="table" or not t.open or lp:GetAttribute("MenuVisible") or
    (not lp:GetAttribute("ArenaCombat") and not lp:GetAttribute("ThroneGuide") and lp:GetAttribute("RoyalFocus")) then gauges.Visible=false return end
 local rows=t.g or {}
 local n=math.min(4,#rows)
 local idle=(t.top or 0)==0
 local tied=t.control=="Contested"
 heading.Text=idle and "Neutral" or tied and "Tie · Paused" or t.control or "Throne"
 heading.TextColor3=tied and GOLD or INK
 counts.Visible=not idle
 counts.Text=string.format("%d vs %d",t.top or 0,t.runner or 0)
 for i,v in tracks do
  v[1].Visible=i<=n
  if i<=n then
   local r=rows[i]
   v[2].Text=r.tag
   v[3].Size=UDim2.fromScale(math.clamp(r.percent/100,0,1),1)
   v[3].BackgroundColor3=Color3.fromHex(r.c1)
   v[4].Text=tostring(r.points or 0)..(r.points==1 and " pt" or " pts")
  end
 end
 gauges.Size=UDim2.fromOffset(idle and n==0 and 94 or 230,n==0 and 26 or 30+n*17)
 gauges.Visible=true
end
RP:GetAttributeChangedSignal("Throne"):Connect(drawGauges)
for _,key in {"MenuVisible","ThroneGuide","ArenaCombat","RoyalFocus"} do lp:GetAttributeChangedSignal(key):Connect(drawGauges) end
local Landscape=require(RP:WaitForChild("RPLandscape"))
local flag=gui:FindFirstChild("FreePvP")
local respawn=gui:FindFirstChild("CrownRespawn")
timer.Name="CombatTimer"
Instance.new("UITextSizeConstraint",timer).MaxTextSize=16
local function layoutStatus()
 local camera=workspace.CurrentCamera
 local screen=camera and camera.ViewportSize or gui.AbsoluteSize
 if Landscape.active(screen.X,screen.Y,UIS.PreferredInput==Enum.PreferredInput.Touch) then
    local textWidth=gui.AbsoluteSize.X<550 and 188 or 276
    timer.TextScaled=true
    timer.Size=UDim2.fromOffset(textWidth,32)
    local top=Landscape.status(gui,lp,scale.Scale,{respawn,flag,timer,gauges})
    if lp:GetAttribute("CombatInset")~=top then lp:SetAttribute("CombatInset",top) end
    return
 end
 timer.TextScaled=false
 timer.Size=UDim2.fromOffset(320,32)
 for _,f in {respawn,flag,timer,gauges} do
    Landscape.borrowTitle(f,nil)
    local fit=f:FindFirstChild("StatusFit")
    if fit then fit:Destroy() end
 end
 local offset=math.max(52,math.ceil(gui.AbsoluteSize.Y*.096/scale.Scale),math.ceil((math.max(lp:GetAttribute("RoyalInset") or 0,lp:GetAttribute("HandsInset") or 0)+8)/scale.Scale))
 local initial=offset
 local actions=gui:FindFirstChild("FightActions")
 local function stack(frame)
  frame.AnchorPoint=Vector2.new(.5,1)
  -- On a narrow phone the thumb buttons share this row: step aside for them.
  local shift=0
  if actions and actions.Visible and frame.Visible then
   local unit,view=scale.Scale,gui.AbsoluteSize
   local at=actions.AbsolutePosition-gui.AbsolutePosition
   local low=view.Y-offset*unit
   local high=low-frame.Size.Y.Offset*unit
   if high<at.Y+actions.AbsoluteSize.Y and low>at.Y then
    local half=frame.Size.X.Offset*unit*.5
    shift=math.min(0,at.X-8-half-view.X*.5)
    shift=math.max(shift,math.min(0,half+6-view.X*.5))/unit
   end
  end
  frame.Position=UDim2.new(.5,shift,1,-offset)
  if frame.Visible then offset+=frame.Size.Y.Offset+4 end
 end
 if respawn then stack(respawn) end
 if flag then stack(flag) end
 stack(timer)
 stack(gauges)
 local top=offset>initial and math.ceil(offset*scale.Scale) or nil
 if lp:GetAttribute("CombatInset")~=top then lp:SetAttribute("CombatInset",top) end
end
for _,frame in {gauges,timer,flag,respawn} do
 frame:GetPropertyChangedSignal("Visible"):Connect(layoutStatus)
 frame:GetPropertyChangedSignal("Size"):Connect(layoutStatus)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutStatus)
lp:GetAttributeChangedSignal("RoyalInset"):Connect(layoutStatus)
lp:GetAttributeChangedSignal("HandsInset"):Connect(layoutStatus)
lp:GetAttributeChangedSignal("HudRevision"):Connect(layoutStatus)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(layoutStatus)
scale:GetPropertyChangedSignal("Scale"):Connect(layoutStatus)
drawGauges()
layoutStatus()

-- RPHud displays current health in and out of combat.

-- ===== striking and the shield =====
local blocking=false
local nextAttack,bufferId=0,0
local aimControl
local function drawn() local c = lp.Character return c and c:GetAttribute("Drawn") == true end

local function canBlock()
	local char=lp.Character
	local gear=char and char:FindFirstChild("Gear")
	return gear and gear:GetAttribute("HasShield")==true
end
local gs=game:GetService("GuiService")
local released, unfocused=false,false
local guardOwner, guardGear, guardModel
local function occupied(c)
    return math.max(c:GetAttribute("HoldUntil") or 0,c:GetAttribute("AssistUntil") or 0)>workspace:GetServerTimeNow()
end
local function combatReady()
	local c=lp.Character
	local hum=c and c:FindFirstChildOfClass("Humanoid")
	return hum~=nil and hum.Health>0 and not hum.Sit and not hum.PlatformStand and drawn()
		and hum.RootPart~=nil and not hum.RootPart.Anchored and not movement.seating
		and not (incapacitated(c) or occupied(c) or c:GetAttribute("Finishing") or c:GetAttribute("AtStation") or lp:GetAttribute("TourActive"))
		and not (lp:GetAttribute("EscortedBy") or lp:GetAttribute("Escorting") or lp:GetAttribute("JailUntil"))
		and not (released or unfocused or gs.MenuIsOpen or UIS:GetFocusedTextBox())
		and not (lp:GetAttribute("MenuVisible") or lp:GetAttribute("EmotesOpen") or lp:GetAttribute("Working") or lp:GetAttribute("Creating"))
end
local function canStrike()
	local c=lp.Character
	local model=weaponModel(c)
	if blocking or not model or model=="standard" or c:FindFirstChildOfClass("ForceField") then return false end
	local sand=onSand()
	return attackDelay(c,sand)<=0 and (sand or (lp:GetAttribute("Room")~="Colosseum"
		and (lp:GetAttribute("RoyalCombat")==true or lp:GetAttribute("ArenaCombat")==true)))
end
local function block(on,owner)
	if blocking==on then return end
	if on and (not combatReady() or not canBlock()) then return end
	if not on and owner and owner~=guardOwner then return end
	guardOwner=on and owner or nil
	guardGear=on and lp.Character:FindFirstChild("Gear") or nil
	guardModel=on and weaponModel(lp.Character) or nil
	blocking=on
	if on then bufferId+=1 end
	movement:set("guard",lp.Character,on)
	fight:FireServer("block",on)
end
local function cancelGuard()
	if aimControl then aimControl:cancel() end
	bufferId+=1
	block(false)
end
for _,flag in {"Working","Creating","MenuVisible","EmotesOpen","TourActive","Escorting","EscortedBy","JailUntil"} do
	lp:GetAttributeChangedSignal(flag):Connect(function() if lp:GetAttribute(flag) then cancelGuard() end end)
end
for _,flag in {"Gear","ActiveHand"} do lp:GetAttributeChangedSignal(flag):Connect(cancelGuard) end
-- Physical number keys (including AZERTY) and the keypad. Let chat, text
-- fields, menus and other focused input keep their own keys.
local function quickHand(slot,fromTile)
	local char=lp.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health<=0 or hum.Sit or hum.PlatformStand or movement.seating or not hum.RootPart or hum.RootPart.Anchored
		or incapacitated(char) or char:GetAttribute("AtStation") or occupied(char)
		or unfocused or gs.MenuIsOpen or UIS:GetFocusedTextBox() or lp:GetAttribute("TourActive")
		or lp:GetAttribute("EscortedBy") or lp:GetAttribute("Escorting") or lp:GetAttribute("JailUntil")
		or lp:GetAttribute("MenuVisible") or lp:GetAttribute("EmotesOpen") or lp:GetAttribute("Working") or lp:GetAttribute("Creating") then return end
	local ok,gear=pcall(HttpService.JSONDecode,HttpService,lp:GetAttribute("Gear") or "{}")
	local it=ok and type(gear)=="table" and items.byId[gear[slot] or ""]
	if not it or not it.uv or it.kind~=slot then return end
    local same=lp:GetAttribute("ActiveHand")==slot
    if not same or fromTile then
        cancelGuard()
        if aimControl then aimControl:cancel() end
    end
    if fromTile and same and char:GetAttribute("Drawn") then
        fight:FireServer("draw")
    else
        fight:FireServer("quickHand",slot)
    end
end
UIS.InputBegan:Connect(function(io,gp)
	if gp then return end
    if io.UserInputType==Enum.UserInputType.MouseButton2 then block(true,"mouse") end
end)
UIS.InputEnded:Connect(function(io)
	if io.UserInputType==Enum.UserInputType.MouseButton2 then block(false,"mouse")
	elseif io.UserInputType==Enum.UserInputType.Touch then block(false,io) end
end)
UIS.GamepadDisconnected:Connect(function() block(false,"pad") end)
UIS.TextBoxFocused:Connect(cancelGuard)
gs.MenuOpened:Connect(cancelGuard)
lp.CharacterRemoving:Connect(cancelGuard)

-- on a touch screen: two buttons while the weapon is drawn
local touch = new("Frame", { Name="FightActions", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -140), Size = UDim2.fromOffset(110, 120), BackgroundTransparency = 1, Visible = false }, gui)
local function tbtn(text, y)
	local b = new("TextButton", { Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(110, 54), Text = text,
		TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = GOLD, AutoButtonColor = true, BorderSizePixel = 0 }, touch)
	glass(b,12)
	return b
end
local attackButton=tbtn("Attack",0)
local sb = tbtn("Shield", 64)
local jumpButton
local function touchLayout()
    local camera=workspace.CurrentCamera
    if not camera then return end
    local screen=camera.ViewportSize
	local unit=scale.Scale
	local h=math.clamp(54*unit,46,74)/unit
	local width=math.clamp(screen.X*.115,74,112)/unit
	local gap=7/unit
    local narrow=screen.X<520
    local right=narrow and 15 or math.clamp(screen.X*.18,124,186)
    local bottom=narrow and 174 or 54
    if Landscape.active(screen.X,screen.Y,UIS.PreferredInput==Enum.PreferredInput.Touch) then
        local reserve=screen.Y>500 and 212 or 103
        if jumpButton and jumpButton.Visible and jumpButton.AbsoluteSize.X>0 then
            local x=jumpButton.AbsolutePosition.X-gui.AbsolutePosition.X
            if x>gui.AbsoluteSize.X*.5 then reserve=math.ceil(gui.AbsoluteSize.X-x) end
        end
        local box=Landscape.combat(gui.AbsoluteSize.X,gui.AbsoluteSize.Y,reserve)
        h,width,gap=box.button/unit,box.w/unit,box.gap/unit
        right,bottom=box.right,box.bottom
    end
    touch.Size=UDim2.fromOffset(width,h*2+gap)
    touch.Position=UDim2.new(1,-right/unit,1,-bottom/unit)
	for _,b in {attackButton,sb} do
		b.Size=UDim2.fromOffset(width,h)
		b.TextSize=math.clamp(18*unit,15,22)/unit
	end
	sb.Position=UDim2.fromOffset(0,h+gap)
end
touchLayout()
do
    local holder=gui.Parent
    local jumpLinks={}
    local function watchJump(obj)
        if obj.Name~="JumpButton" or not obj:IsA("GuiObject") then return end
        if not obj:FindFirstAncestor("TouchGui") or jumpButton==obj then return end
        for _,link in jumpLinks do link:Disconnect() end
        table.clear(jumpLinks)
        jumpButton=obj
        for _,key in {"AbsolutePosition","AbsoluteSize","Visible"} do
            table.insert(jumpLinks,obj:GetPropertyChangedSignal(key):Connect(touchLayout))
        end
        table.insert(jumpLinks,obj.Destroying:Connect(function()
            if jumpButton==obj then jumpButton=nil touchLayout() end
        end))
        touchLayout()
    end
    local function attach(screen)
        if screen.Name~="TouchGui" then return end
        screen.DescendantAdded:Connect(watchJump)
        local jump=screen:FindFirstChild("JumpButton",true)
        if jump then watchJump(jump) end
    end
    local current=holder:FindFirstChild("TouchGui")
    if current then attach(current) end
    holder.ChildAdded:Connect(attach)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(touchLayout)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(touchLayout)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(touchLayout)
scale:GetPropertyChangedSignal("Scale"):Connect(touchLayout)
for _,key in {"Visible","AbsolutePosition","AbsoluteSize"} do touch:GetPropertyChangedSignal(key):Connect(layoutStatus) end
touch:GetPropertyChangedSignal("Visible"):Connect(layoutStatus)
touch:GetPropertyChangedSignal("Position"):Connect(layoutStatus)
sb.InputBegan:Connect(function(io)
	if io.UserInputType==Enum.UserInputType.Touch then block(true,io) end
end)

task.spawn(function()
	while true do
		local on=combatReady()
		if blocking and (not on or not canBlock() or guardGear~=lp.Character:FindFirstChild("Gear")
			or guardModel~=weaponModel(lp.Character)) then cancelGuard() end
		touch.Visible=on and UIS.PreferredInput==Enum.PreferredInput.Touch
		if touch.Visible then
			sb.Visible=canBlock()==true
			sb.BackgroundColor3=blocking and GOLD or PANEL
			sb.TextColor3=blocking and PANEL or GOLD
			attackButton.Visible=canStrike()
		end
		task.wait(0.1)
	end
end)

local function onHit(char)
	FX.impact(char,"hit")
	local hl=new("Highlight",{FillColor=RED,FillTransparency=.52,OutlineTransparency=1,DepthMode=Enum.HighlightDepthMode.Occluded},char)
	TweenService:Create(hl,TweenInfo.new(.21,Enum.EasingStyle.Quad),{FillTransparency=1}):Play()
	game:GetService("Debris"):AddItem(hl,.24)
end

-- ===== emotes =====
-- Shared R6 choreography, sampled from the server clock.
local rigStates={}
local A,N=CFrame.Angles,CFrame.new
local sin,cos=math.sin,math.cos
local choreography=require(game.ReplicatedStorage.RP:WaitForChild("RPEmotePose"))

local function hookChar(char)
	if char==lp.Character then
		-- An arena closure can lower the shield without sheathing the weapon.
		char:GetAttributeChangedSignal("Blocking"):Connect(function()
			if char==lp.Character and blocking and not char:GetAttribute("Blocking") then block(false) end
		end)
		for _,flag in {"Drawn","AtStation","Downed","Cuffed","Finishing"} do
			char:GetAttributeChangedSignal(flag):Connect(function()
				if char==lp.Character then cancelGuard() end
			end)
		end
	end
	FX.watch(char,weaponModel)
	char:GetAttributeChangedSignal("Hit"):Connect(function() onHit(char) end)
	local plr=Players:GetPlayerFromCharacter(char)
 rigStates[char]={mix={},weight=0,owner=plr,seed=plr and plr.UserId%31 or 0}
end
local run=game:GetService("RunService")

local context=Instance.new("InputContext")
context.Name="CombatCamera"
context.Parent=gui
require(RP:WaitForChild("RPQuickHands")).bind(context,quickHand)
local free=Instance.new("InputAction")
free.Name="ReleaseCursor"
free.Type=Enum.InputActionType.Bool
free.Parent=context
local alt=Instance.new("InputBinding")
alt.KeyCode=Enum.KeyCode.LeftAlt
alt.Parent=free

local guardAction=Instance.new("InputAction")
guardAction.Name="Guard" guardAction.Type=Enum.InputActionType.Bool guardAction.Parent=context
local guardKey=Instance.new("InputBinding")
guardKey.KeyCode=Enum.KeyCode.ButtonL2 guardKey.Parent=guardAction
guardAction.Pressed:Connect(function() block(true,"pad") end)
guardAction.Released:Connect(function() block(false,"pad") end)
local attack=Instance.new("InputAction")
attack.Name="RoyalStrike"
attack.Type=Enum.InputActionType.Bool
attack.Parent=context
for _,key in {Enum.KeyCode.MouseLeftButton,Enum.KeyCode.ButtonR2} do
	local binding=Instance.new("InputBinding")
	binding.KeyCode=key binding.Parent=attack
end
lp.CharacterRemoving:Connect(function()
	released=false
	nextAttack=0
end)
local Aim=require(RP:WaitForChild("RPAim"))
aimControl=Aim.mount(lp,gui,fight,attackButton,combatReady,canStrike)
local function strike(buffered,aimPoint)
	if not combatReady() or not canStrike() then return end
	local char=lp.Character
	local model=weaponModel(char)
	local now=workspace:GetServerTimeNow()
	local gear=char:FindFirstChild("Gear")
	local item=gear and items.byId[gear:GetAttribute("WeaponId") or ""]
	if not item or item.model~=model then return end
	local remaining=math.max(nextAttack,char:GetAttribute("NextStrikeAt") or 0)-now
	if remaining>0 then
		if not item.ranged and buffered~=true and remaining<=timing.buffer then
			bufferId+=1
			local ticket=bufferId
			task.delay(remaining+.002,function()
				if ticket==bufferId and lp.Character==char and char:FindFirstChild("Gear")==gear
                    and gear:GetAttribute("WeaponId")==item.id then strike(true) end
			end)
		end
		return
	end
	if item.ranged then
		local cfg=Ballistics.config(model)
		if not cfg or (cfg.hold>0 and not aimPoint) then return end
		aimPoint=aimPoint or aimControl:point()
		if not aimPoint then return end
	end
	bufferId+=1
	local arena=not onSand() and lp:GetAttribute("ArenaCombat")
	nextAttack=now+timing.stats(item,arena,items).every
	char:SetAttribute("LocalStrikeTime",now)
    char:SetAttribute("LocalStrikeReady",nextAttack)
    FX.predict(char,model,now)
    fight:FireServer("strike",aimPoint,now)
	return true
end
local function press(source)
	if not combatReady() or not canStrike() then return end
	if not aimControl:begin(source,nextAttack) then strike(false) end
end
local function release(source)
	local point=aimControl:release(source)
	if point and not strike(false,point) then fight:FireServer("drawString",false) end
end
attack.Pressed:Connect(function() press(attack) end)
attack.Released:Connect(function() release(attack) end)
attackButton.InputBegan:Connect(function(io)
	if io.UserInputType==Enum.UserInputType.Touch then press(io) end
end)
UIS.InputEnded:Connect(function(io)
	if io.UserInputType==Enum.UserInputType.Touch then release(io) end
end)
UIS.GamepadDisconnected:Connect(function() aimControl:cancel() end)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(cancelGuard)

free.Pressed:Connect(function() released=true cancelGuard() end)
free.Released:Connect(function() released=false end)
UIS.WindowFocusReleased:Connect(function()
 unfocused=true released=false cancelGuard()
 fight:FireServer("focusAway",true)
end)
UIS.WindowFocused:Connect(function()
 unfocused=false
 fight:FireServer("focusAway",false)
end)

local tracked,offset,locked
local function releaseCamera(dt)
	if locked then UIS.MouseBehavior=Enum.MouseBehavior.Default locked=false end
	if tracked and tracked.Parent then
		movement:set("aim",tracked.Parent,false)
		if dt and (tracked.CameraOffset-offset).Magnitude>.006 then
			tracked.CameraOffset=tracked.CameraOffset:Lerp(offset,1-math.exp(-20*dt))
			return
		end
		tracked.CameraOffset=offset
	end
	tracked=nil
end
aimControl.releaseView=function()
	run:UnbindFromRenderStep("NaranxiaCombatView")
	releaseCamera()
end
lp.CharacterRemoving:Connect(function() releaseCamera() end)
run:BindToRenderStep("NaranxiaCombatView",Enum.RenderPriority.Camera.Value+1,function(dt)
	local cam=workspace.CurrentCamera
	local char=lp.Character
	local hum=char and char:FindFirstChildOfClass("Humanoid")
	local root=char and char:FindFirstChild("HumanoidRootPart")
	if not cam or not root or root.Anchored or not hum or hum.Health<=0 or hum.Sit or hum.PlatformStand or movement.seating
		or incapacitated(char) or char:GetAttribute("AtStation")
		or lp:GetAttribute("Working") or lp:GetAttribute("Creating") or lp:GetAttribute("Escorting") or lp:GetAttribute("TourActive")
		or cam.CameraType~=Enum.CameraType.Custom or cam.CameraSubject~=hum then
		releaseCamera()
		return
	end
	if not char:GetAttribute("Drawn") then
		if tracked then releaseCamera(tracked==hum and dt or nil) end
		return
	end
	if tracked~=hum then
		releaseCamera()
		tracked,offset=hum,hum.CameraOffset
	end
	local ui=gs.MenuIsOpen or lp:GetAttribute("MenuVisible") or UIS:GetFocusedTextBox() or released or unfocused or lp:GetAttribute("EmotesOpen")
	movement:set("aim",char,not ui)
	local mouse=UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
	if mouse and not ui then
		UIS.MouseBehavior=Enum.MouseBehavior.LockCenter
		locked=true
	elseif locked then
		UIS.MouseBehavior=Enum.MouseBehavior.Default
		locked=false
	end
	local zoom=(cam.Focus.Position-cam.CFrame.Position).Magnitude
	local shift=math.clamp((zoom-1)/3,0,1)
	local side=aimControl.dot.Visible and Vector3.new(1.85,.32,0) or Vector3.new(1.35,.24,0)
	hum.CameraOffset=hum.CameraOffset:Lerp(offset+side*shift,1-math.exp(-12*dt))
	if ui then return end
	local look=cam.CFrame.LookVector
	local flat=Vector3.new(look.X,0,look.Z)
	if flat.Magnitude>.01 then
		local aim=CFrame.lookAt(root.Position,root.Position+flat)
		if root.CFrame.LookVector:Dot(aim.LookVector)<.999999 then
			root.CFrame=root.CFrame:Lerp(aim,1-math.exp(-24*dt))
		end
	end
end)
local function gaze(char,root,s,dt,now)
	local goal=char:GetAttribute("Gaze") or Vector2.zero
	if char==lp.Character then
		local cam=workspace.CurrentCamera
		goal=Vector2.zero
		if cam and cam.CameraType==Enum.CameraType.Custom and not lp:GetAttribute("Creating") then
			local look=Aim.direction(char,now) or cam.CFrame.LookVector
			local v=root.CFrame:VectorToObjectSpace(look)
			local yaw=math.atan2(-v.X,-v.Z)
			local fade=math.clamp((math.pi-math.abs(yaw))/.9,0,1)
			goal=Vector2.new(math.clamp(yaw,-.98,.98)*fade,math.clamp(math.asin(math.clamp(v.Y,-1,1)),-.5,.57))
		end
		if now>=(s.nextGaze or 0) and (goal-(s.sent or Vector2.zero)).Magnitude>.035 then
			s.nextGaze=now+(char:GetAttribute("Drawn") and .14 or .21)
   goal=Vector2.new(math.round(goal.X*48)/48,math.round(goal.Y*48)/48)
   s.sent=goal
			fight:FireServer("look",goal)
		end
	end
	s.gaze=(s.gaze or Vector2.zero):Lerp(goal,1-math.exp(-dt*9))
end
run.PreAnimation:Connect(function()
	for _,s in pairs(rigStates) do
		if s.base then
			for m,v in pairs(s.base) do if m.Parent then m.Transform=v end end
			table.clear(s.base)
		end
	end
end)
local Seraphin=require(RP:WaitForChild("RPSeraphin"))
local jointNames={"RootJoint","Neck","Right Shoulder","Left Shoulder","Right Hip","Left Hip"}
Motion.onPose("body",function(dt)
	local travelBlend=1-math.exp(-18*dt)
	local reduced=lp:GetAttribute("P_rm")==true
	local now=workspace:GetServerTimeNow()
	for char,s in pairs(rigStates) do
		local root=char:FindFirstChild("HumanoidRootPart")
        local angel=Seraphin.worn(s.owner,char)
  local h=char:FindFirstChildOfClass("Humanoid")
		local torso=char:FindFirstChild("Torso")
		local death=char:GetAttribute("FallenAt")
		if not root or not torso or not h or (h.Health<=0 and not (death or s.kneeling)) or char:GetAttribute("AtStation") then
			s.weight,s.seated,s.motion,s.prone=0,0,nil,0
			table.clear(s.mix)
			continue
		end
		if death or h.Health<=0 then
			s.died=s.died or death or now
			local pose=Finish.rest(s.kneeling,now-s.died)
			s.base=s.base or {}
			for joint,offset in pose do
				local m=(joint=="RootJoint" and root or torso):FindFirstChild(joint)
				if m then
					s.base[m]=m.Transform
					local rot=m.C0.Rotation
					m.Transform=rot:Inverse()*offset*rot
				end
			end
			continue
		end
		local state=h:GetState()
		local rising=char==lp.Character and movement.rising
		local seated=not rising and (h.Sit or (char~=lp.Character and state==Enum.HumanoidStateType.Seated))
		-- The default Animate tracks fade after standing and landing. Use a neutral
		-- base until the old pose is gone so it cannot pull the knees back up.
		if seated or rising then s.standing=.24
		elseif s.standing then s.standing=math.max(0,s.standing-dt) end
		s.seated=math.clamp((s.seated or 0)+(seated and dt/.58 or -dt/.32),0,1)
		
		gaze(char,root,s,dt,now)
		local token=char:GetAttribute("Emote")
		if token~=s.token then
   s.token=token
   s.emote,s.stamp=string.match(token or "","^(%a+)@([%d%.]+)")
  end
  local id,stamp=s.emote,s.stamp
		local vel=root.AssemblyLinearVelocity
		local speed=Vector3.new(vel.X,0,vel.Z).Magnitude
		local moving=speed>.45 or math.abs(vel.Y)>3
		if (id=="kneel" or id=="bow") and (speed>2 or math.abs(vel.Y)>3) then id=nil end
		local mobile=moving and id and id~="kneel" and id~="bow"
		s.travel=(s.travel or 0)+((mobile and 1 or 0)-(s.travel or 0))*travelBlend
		if s.lastEmote~=id then s.lastEmote=id s.transition=0 end
  s.transition=math.min(1,(s.transition or 0)+dt/.32)
  local tau=id=="kneel" and 4.8 or (id and 8 or 6.8)
		s.weight+=((id and 1 or 0)-s.weight)*(1-math.exp(-dt*tau))
		if id then
			local target=choreography(id,math.max(0,now-(tonumber(stamp) or now)),reduced)
			for k,v in pairs(target) do
				s.mix[k]=s.mix[k] and s.mix[k]:Lerp(v,1-math.exp(-dt*(6+15*s.transition))) or v
			end
		elseif s.weight<.002 then s.weight=0 table.clear(s.mix) end
		local stride=math.clamp(speed/20,0,1)
		local gear=char:FindFirstChild("Gear")
		local load=gear and gear:GetAttribute("Load") or 0
		local direction=root.CFrame:VectorToObjectSpace(vel)
		local locomotion=not (seated or rising or state==Enum.HumanoidStateType.Seated or h.PlatformStand or root.Anchored or char:GetAttribute("Downed")
			or state==Enum.HumanoidStateType.Climbing or state==Enum.HumanoidStateType.Swimming)
		local jumping=state==Enum.HumanoidStateType.Jumping
		local grounded=h.FloorMaterial~=Enum.Material.Air and not jumping
		s.motion=s.motion or {}
		local cycle=s.motion
        local help=char:GetAttribute("AssistUntil") or 0
        local hover=angel and locomotion and id~="kneel" and id~="bow" and help<=now
            and not char:GetAttribute("Working") and not char:GetAttribute("Finishing")
            and not (s.owner and s.owner:GetAttribute("Working"))
		local gait,forward,lateral,land=Motion.gait(cycle,dt,locomotion and direction or Vector3.zero,
			grounded or not locomotion,jumping,load,reduced,char,hover)
		local air=locomotion and cycle.flight*math.clamp(vel.Y/46,-1,1) or 0
		if not locomotion or hover then
            table.clear(gait)
            if not locomotion then cycle.landing=0 end
            land=0
        end
		local neutral=math.clamp(math.max(s.standing or 0,.24-cycle.contact)/.10,0,1)
		local calm=not moving and not seated and grounded and locomotion and 1-s.weight or 0
        s.idle=(s.idle or calm)+(calm-(s.idle or calm))*(1-math.exp(-dt*11))
        local idle=s.idle*(reduced and .24 or 1)
        local side=math.clamp(direction.X/22,-1,1)
        local offsets,breath,clock=Motion.bodyPose(now,s.seed,idle,stride,air,side,char:GetAttribute("Drawn"))
		local able=not incapacitated(char)
  local armed=able and char:GetAttribute("Drawn")
		local finishing=armed and Finish.at(char,now)
        local seraphPose
        if hover then
            s.seraphState=s.seraphState or {}
            seraphPose=Seraphin.pose(s.seraphState,dt,now,speed,forward,lateral,Motion.stride(char),reduced,armed)
            for name,offset in seraphPose do offsets[name]=offset end
        else
            s.seraphState=nil
        end
		local elapsed=armed and not finishing and FX.elapsed(char,now)
		if elapsed and gear and gear:GetAttribute("Ranged") then
			local kind=weaponModel(char)
			local q=Archery.tension(char,kind,now,elapsed)
			if q>0 then
				local twist=A(-.04*q,(kind=="bow" and -.29 or -.09)*q,.03*q)
				offsets.RootJoint*=twist
				if gait.RootJoint then gait.RootJoint*=twist end
			end
		end
  -- Brace the upper body while the arms leave the running pose.
  -- Keep the foot cycle and release the lean as the travelling grip returns.
  if elapsed and elapsed>=0 and elapsed<1.10 and not hover and not (gear and gear:GetAttribute("Ranged")) then
    local u=math.clamp(math.min(elapsed/.083,(1.1-elapsed)/.23),0,1)
    local brace=u*u*(3-2*u)*.94
    offsets.RootJoint=offsets.RootJoint:Lerp(CFrame.identity,brace)
    if gait.RootJoint then gait.RootJoint=gait.RootJoint:Lerp(CFrame.identity,brace) end
  end
  local model=elapsed and elapsed>=0 and elapsed<.82 and weaponModel(char)
  local strikeRoot,alignment
  if model and model~="standard" then
    local ranged=gear and gear:GetAttribute("Ranged")
    local wind,push,follow=Weapons.stroke(model,elapsed)
    local lunge,counter,weight
    if ranged then
        lunge=N(0,0,-.08*wind+.06*push)*A(.05*push,-.14*wind+.06*push,0)
        counter=A(.14*push,-.22*push+.15*wind,0)
    else
        local hand=FX.stage(char)==2 and -1 or 1
        lunge,counter,weight,push=Strike.body(model,FX.style(char),hand,elapsed)
        local deflected=FX.deflection(char,now)
        if deflected>0 then lunge=N(0,0,.115*deflected)*A(.084*deflected,0,0)*lunge end
        strikeRoot=lunge
        alignment=weight
    end
    offsets.RootJoint=lunge*offsets.RootJoint
    if gait.RootJoint then gait.RootJoint=lunge*gait.RootJoint end
    offsets.Neck=counter*offsets.Neck
    offsets["Right Hip"]=A(-.18*push,0,0)*(offsets["Right Hip"] or CFrame.identity)
    offsets["Left Hip"]=A(.23*push,0,0)*(offsets["Left Hip"] or CFrame.identity)
    for _,joint in {"Right Hip","Left Hip","Neck"} do
        if gait[joint] then gait[joint]=offsets[joint]*gait[joint] end
    end
  end
		if s.helmet then
   local t=(os.clock()-s.helmet)/.72
   if t>=1 or not able or armed or seated or id then s.helmet=nil
   else
    local reach=sin(t*math.pi)^2
    offsets["Right Shoulder"]=A(2.42*reach,-.42*reach,.26*reach)
    offsets.Neck=A(.22*reach,0,-.09*reach)*offsets.Neck
    gait["Right Shoulder"]=nil
   end
  end
  local recoil=FX.reaction(char,now)
		if recoil~=0 and not seated and able then
			local direction=char:GetAttribute("HitSide") or 1
            local flinch=N(.064*direction*recoil,0,.22*recoil)
   offsets.Neck=A(-.16*recoil,0,.09*recoil)*offsets.Neck
   if gait.Neck then gait.Neck=A(-.16*recoil,0,.09*recoil)*gait.Neck end
   flinch=flinch*A(.26*recoil,-.2*recoil*direction,.106*recoil*direction)
			offsets.RootJoint=flinch*offsets.RootJoint
			if gait.RootJoint then gait.RootJoint=flinch*gait.RootJoint end
		end
		local seatPose
		if s.seated>0 then
			local bend=sin(s.seated*math.pi)
			local breath=(reduced and .004 or .015)*sin(now*1.88+s.seed)
			seatPose={
				RootJoint=N(0,-.04*bend,-bend*.122)*A(-.059-bend*.325+breath,.019*sin(clock*.5),0),
				Neck=A(.06+bend*.192-breath,-.014*sin(clock*.5),0),
				["Right Hip"]=A(1.54,-.055,.055),
				["Left Hip"]=A(1.54,.055,-.055),
				["Right Shoulder"]=A(.62+bend*.28,.12,-.07),
				["Left Shoulder"]=A(.62+bend*.28,-.12,.07),
			}
		end
		if seatPose and s.owner and s.owner:GetAttribute("Crowned") then
   seatPose.RootJoint*=A(.09,0,0)
   seatPose["Right Shoulder"]=A(.725+.013*sin(clock),.047,-.29)
   seatPose["Left Shoulder"]=A(.725+.012*sin(clock-.44),-.047,.29)
  end
	  local helping=help>now and not seated and not armed and able and speed<3
        local aid=helping and math.clamp((help-now)*4,0,1) or 0
        s.aid=(s.aid or 0)+(aid-(s.aid or 0))*(1-math.exp(-dt*17))
        if s.aid>.002 and not seated and not armed and able then
            local reach=s.aid
   offsets.RootJoint=N(0,-.32*reach,0)*A(-.42*reach,0,0)
   offsets["Right Shoulder"]=A((1+.056*sin(clock*2))*reach,-.13*reach,-.08*reach)
   offsets["Left Shoulder"]=A((.96-.043*sin(clock*2))*reach,.13*reach,.08*reach)
   offsets["Right Hip"]=A(.78*reach,0,0)
   offsets["Left Hip"]=A(-.41*reach,0,0)
  end
  if char:GetAttribute("Cuffed") then
   gait["Right Shoulder"]=nil gait["Left Shoulder"]=nil
			offsets["Right Shoulder"]=A(1.04,.47,-.22)
			offsets["Left Shoulder"]=A(1.04,-.47,.22)
		end
  -- The guard keeps the chain in the right hand.
  if able and not armed and not seated and aid<.01 then
   local holder=Players:GetPlayerFromCharacter(char)
   if holder and holder:GetAttribute("Escorting") then
    gait["Right Shoulder"]=nil
    -- Back towards a prisoner who follows, forward when he walks ahead.
    local held=Players:GetPlayerByUserId(holder:GetAttribute("Escorting"))
    local body,root=held and held.Character,char:FindFirstChild("HumanoidRootPart")
    local mark=body and body:FindFirstChild("HumanoidRootPart")
    local way=mark and root and root.CFrame:PointToObjectSpace(mark.Position)
    local ahead=way and -way.Z/math.max(1,way.Magnitude) or -1
    s.leash=(s.leash or ahead)+(ahead-(s.leash or ahead))*(1-math.exp(-dt*8))
    offsets["Right Shoulder"]=A(.15+.55*s.leash+.02*sin(clock),0,.16)
   end
  end

  local prone=char:GetAttribute("Downed")~=nil
  s.prone=(s.prone or 0)+((prone and 1 or 0)-(s.prone or 0))*(1-math.exp(-dt*12))
  if s.prone>.003 then
			seatPose=nil
			table.clear(gait)
			table.clear(s.mix)
			s.weight=0
			armed=false
			local crawl=Finish.kneel(s,dt,now,speed,char,-direction.Z/math.max(.3,speed),direction.X/math.max(.3,speed),reduced)
			s.kneeling=crawl
   for k,v in crawl do offsets[k]=CFrame.identity:Lerp(v,s.prone) end
  else s.kneeling=nil end

        local slung=gear and gear:GetAttribute("HasShield") and not armed and able and locomotion
            and s.prone<=.003 and s.aid<=.002 and not seated and not seatPose and not char:GetAttribute("Cuffed")
            and not char:GetAttribute("AtStation") and not char:GetAttribute("Working")
            and not (s.owner and s.owner:GetAttribute("Working")) and help<=now
        if slung then
            offsets["Left Shoulder"]=Weapons.slungShield(gear:GetAttribute("WeaponId"),Motion.stride(char),breath)
        end
        if hover and gear and not armed and able and not id and not s.helmet then
            Seraphin.stowed(gear:GetAttribute("WeaponId"),offsets,breath)
        end
        -- Let the torso help a helmet turn past a stowed blade or shaft.
        -- This is a local pose only. Camera direction and aiming stay unchanged.
        local back=gear and gear:GetAttribute("BackArmour")
        local resting=back and able and not armed and locomotion and not seatPose
            and not prone and not id
        local blend=s.backBlend or 0
        blend+=((resting and 1 or 0)-blend)*(1-math.exp(-dt*13))
        s.backBlend=back and blend or 0
        local backNeck,backYaw
        if back and blend>.001 and not (elapsed or finishing or prone) then
            backNeck,backYaw=Holsters.backLook(back,s.gaze)
        end
  s.base=s.base or {}
        local floorPose=CFrame.identity
        local stance=locomotion and grounded and not seatPose and not seraphPose and not prone and not finishing and (1-s.prone)*(1-cycle.flight) or 0
        if stance>.001 then
            offsets["Right Hip"]=offsets["Right Hip"] or CFrame.identity
            offsets["Left Hip"]=offsets["Left Hip"] or CFrame.identity
        end
        for _,k in jointNames do
			local airborne=locomotion and not hover and able and not seatPose and cycle.air[k]
			local hands=armed and (k=="Right Shoulder" or k=="Left Shoulder")
            if not (hands or seraphPose or seatPose or offsets[k] or s.mix[k] or gait[k] or airborne or neutral>0 or finishing) then continue end
   local m=(k=="RootJoint" and root or torso):FindFirstChild(k)
   if not m then continue end
   local rot=m.C0.Rotation
			s.base[m]=m.Transform
            if hands then continue end
			local pose=m.Transform
			if prone or hover or neutral>=1 then pose=CFrame.identity
			elseif neutral>0 then pose=pose:Lerp(CFrame.identity,neutral) end
			local base=rot*pose
			if airborne then base=base:Lerp(airborne*rot,cycle.flight) end
			local target=(offsets[k] or CFrame.identity)*base
			if gait[k] then target=target:Lerp(gait[k]*rot,cycle.walk) end
			if land>.001 and able and not seatPose then
				if k=="RootJoint" then target=N(0,-.17*land,0)*A(-.11*land,0,0)*target
				elseif k=="Neck" then target=A(.075*land,0,0)*target
				elseif k=="Right Hip" or k=="Left Hip" then target=A(.12*land,0,0)*target end
			end
            if slung and k=="Left Shoulder" then target=offsets[k]*rot end
   if s.mix[k] then
    local lower=k=="RootJoint" or k=="Right Hip" or k=="Left Hip"
				local weight=lower and (hover and 0 or s.weight*(1-s.travel)) or s.weight
				target=target:Lerp(s.mix[k]*rot,weight)
                if k=="RootJoint" and s.mix[k].Y<-.39 and stance>.5 then
                    target=Motion.kneeling(target*rot:Inverse(),s.mix["Right Hip"],weight)*rot
                end
			end
			if seatPose then
				local t=s.seated
				local basePose=(seated or rising) and rot or target
				target=basePose:Lerp(seatPose[k]*rot,t*t*(3-2*t))
			end
			if k=="Neck" then
				local g=s.gaze*(1-.65*s.weight)
				local ordinary=A(0,g.X*.84,0)*A(g.Y*.92,0,-.09*g.X)*target
                if backNeck then
                    target=ordinary:Lerp(backNeck*target:Lerp(rot,Holsters.neckDamping),blend)
                else target=ordinary end
			elseif k=="RootJoint" then
				local turn=s.gaze.X*.16
                if backYaw then turn+=backYaw*blend*(.65-.18*cycle.walk) end
                target=A(0,turn*(1-s.weight),0)*target
   if strikeRoot and not hover and not prone and not seatPose and recoil==0 then target=target:Lerp(strikeRoot*rot,alignment) end
  end
			if finishing and finishing.pose[k] then
				target=target:Lerp(finishing.pose[k]*rot,finishing.mix)
			end
			if k=="RootJoint" then
                floorPose=target*rot:Inverse()
            elseif stance>.001 and (k=="Right Hip" or k=="Left Hip") then
                target=Motion.support(floorPose,k=="Right Hip" and 1 or -1,target*rot:Inverse(),stance)*rot
            end
            m.Transform=rot:Inverse()*target
		end
	end
end)
do
	local hit=new("TextLabel",{Name="HitFeedback",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,.5,-33),
		Size=UDim2.fromOffset(150,24),BackgroundTransparency=1,Font=Enum.Font.GothamBold,
		TextSize=17,TextStrokeTransparency=.12,Visible=false},gui)
	local colors={DOWNED=Color3.fromHex("ff8274"),EXECUTED=Color3.fromHex("ff3b3b"),PARRY=Color3.fromHex("77edce"),PARRIED=Color3.fromHex("F7F7F8"),["TOO FAR"]=Color3.fromHex("BABBC1")}
	local marks={}
	for _,x in {-1,1} do
		for _,y in {-1,1} do
			local bar=new("Frame",{Name="HitTick",AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(8,2),
				Rotation=45*x*y,Visible=false,BorderSizePixel=0},gui)
			table.insert(marks,{bar=bar,start=UDim2.new(.5,6*x,.5,6*y),
				fade=TweenService:Create(bar,TweenInfo.new(.24,Enum.EasingStyle.Quad),{
					Position=UDim2.new(.5,12*x,.5,12*y),BackgroundTransparency=1})})
		end
	end
	local serial=0
	fight.OnClientEvent:Connect(function(what,txt,blocked)
        if what=="cancelStrike" then
            local c=lp.Character
            if c and type(txt)=="number" and math.abs((c:GetAttribute("LocalStrikeTime") or 0)-txt)<.001 then
                bufferId+=1
                FX.cancelStrike(c,txt)
                nextAttack=c:GetAttribute("NextStrikeAt") or 0
                c:SetAttribute("LocalStrikeReady",nil)
                c:SetAttribute("LocalStrikeTime",nil)
            end
            return
        end
		if what=="embed" then
			local obj=Ballistics.embed(txt)
			if obj then FX.embed(obj,txt) end
			return
		end
		if what~="feedback" or type(txt)~="string" then return end
		if txt~="PARRY" and weaponModel(lp.Character)=="standard" then return end
		serial+=1
		local ticket=serial
		hit.Text=txt:sub(1,1)=="+" and ("-"..txt:sub(2)) or txt
		hit.TextColor3=blocked and Color3.fromHex("b5d8ea") or colors[txt] or GOLD
		hit.Visible=true
		for _,mark in marks do
			mark.fade:Cancel()
			-- No hit marks for a swing that touched nobody.
			if txt=="TOO FAR" then mark.bar.Visible=false continue end
			mark.bar.Position=mark.start
			mark.bar.BackgroundColor3=hit.TextColor3
			mark.bar.BackgroundTransparency=0
			mark.bar.Visible=true
			if lp:GetAttribute("P_rm")==true then
                mark.bar.Visible=false
            else
                mark.fade:Play()
            end
		end
		task.delay(.55,function() if serial==ticket then hit.Visible=false end end)
	end)
	local give=new("TextButton",{Name="GiveUp",AnchorPoint=Vector2.new(.5,1),Font=Enum.Font.GothamBold,
		TextColor3=INK,BackgroundColor3=PANEL,BackgroundTransparency=.05,BorderSizePixel=0,Visible=false},gui)
	glass(give,10)
	local function layoutDown()
		local unit=math.max(.01,scale.Scale)
		local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
		local width=math.min(math.max(240,264*unit),math.max(1,gui.AbsoluteSize.X-28))
        local camera=workspace.CurrentCamera
        if camera and Landscape.active(camera.ViewportSize.X,camera.ViewportSize.Y,touch) then
            width=math.min(width,math.max(96,gui.AbsoluteSize.X-228))
        end
		give.Size=UDim2.fromOffset(width/unit,math.max(touch and 44 or 38,42*unit)/unit)
		give.Position=UDim2.new(.5,0,1,-(touch and 13 or 36)/unit)
        give.TextWrapped=width<206
		give.TextSize=math.max(14,16*unit)/unit
	end
	layoutDown()
    give:GetPropertyChangedSignal("Visible"):Connect(layoutStatus)
    give:GetPropertyChangedSignal("Size"):Connect(layoutStatus)
	scale:GetPropertyChangedSignal("Scale"):Connect(layoutDown)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutDown)
	UIS:GetPropertyChangedSignal("PreferredInput"):Connect(layoutDown)
	local function giveUp()
		local c=lp.Character
		if not give.Visible or not c or workspace:GetServerTimeNow()<(c:GetAttribute("GiveUpAt") or 0) then return end
		fight:FireServer("giveUp")
	end
	-- The Respawn of the Roblox menu is no way out of a fight: it is off while
	-- the player is down, cuffed, being finished or in the throne battle.
	task.spawn(function()
		local allowed
		while gui.Parent do
			local c=lp.Character
			local free=not (c and (c:GetAttribute("Downed") or c:GetAttribute("Cuffed") or c:GetAttribute("Finishing") or c:GetAttribute("BeingFinished")))
				and not lp:GetAttribute("ArenaCombat") and not lp:GetAttribute("JailUntil") and not lp:GetAttribute("EscortedBy")
			if free~=allowed and pcall(function() game:GetService("StarterGui"):SetCore("ResetButtonCallback",free) end) then allowed=free end
			task.wait(.15)
		end
	end)
	give.Activated:Connect(giveUp)
	UIS.InputBegan:Connect(function(input)
		if UIS:GetFocusedTextBox() then return end
		if input.KeyCode==Enum.KeyCode.G or input.KeyCode==Enum.KeyCode.ButtonB then giveUp() end
	end)
    -- Only the attacker has this local second button. It shares the exact
    -- lifetime of the server's revival prompt and never turns E into a kill.
    local function execution(pr,root)
        local action=Instance.new("ProximityPrompt")
        action.Name="Execute"
        action.Enabled=false
        action.ActionText="Execute"
        action.ObjectText=pr.ObjectText
        action.KeyboardKeyCode=Enum.KeyCode.F
        action.GamepadKeyCode=Enum.KeyCode.ButtonB
        action.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
        action.HoldDuration=0
        action.MaxActivationDistance=pr.MaxActivationDistance
        action.RequiresLineOfSight=false
        action.UIOffset=Vector2.new(0,-78)
        action.Triggered:Connect(function()
            if action.Enabled and pr.Parent==root and combatReady() and canStrike() then
                fight:FireServer("execute",pr)
            end
        end)
        pr.Destroying:Once(function() action:Destroy() end)
        action.Parent=root
        return action
    end
	task.spawn(function()
		while gui.Parent do
			local c=lp.Character
			local deadline=c and c:GetAttribute("Downed")
			give.Visible=deadline~=nil and not c:GetAttribute("BeingFinished") and not lp:GetAttribute("MenuVisible")
			if deadline then
				local seconds=math.max(0,math.ceil(deadline-workspace:GetServerTimeNow()))
				local early=math.ceil((c:GetAttribute("GiveUpAt") or 0)-workspace:GetServerTimeNow())
				local key=UIS.PreferredInput==Enum.PreferredInput.KeyboardAndMouse and " [G]" or UIS.PreferredInput==Enum.PreferredInput.Gamepad and " [B]" or ""
				give.Text=(early>0 and "Give up in "..early.."s" or "Give up"..key)..(give.TextWrapped and "\n" or "   |   ")..seconds.."s to revive"
				give.TextTransparency=early>0 and .45 or 0
			end
			for body in rigStates do
				if not body:GetAttribute("Downed") then continue end
				local root=body:FindFirstChild("HumanoidRootPart")
				local pr=root and root:FindFirstChild("Revive")
				if not pr then continue end
				local attacker=body:GetAttribute("DownedBy")==lp.UserId
                local action=root:FindFirstChild("Execute")
                if attacker and not action then action=execution(pr,root) end
				local hum=c and c:FindFirstChildOfClass("Humanoid")
				local allowed=body~=c and not body:GetAttribute("BeingFinished") and hum and hum.Health>0 and hum.RootPart and not hum.RootPart.Anchored and not hum.Sit and not hum.PlatformStand
					and not incapacitated(c) and not c:GetAttribute("Finishing") and not c:GetAttribute("AtStation")
					and not lp:GetAttribute("JailUntil") and not lp:GetAttribute("EscortedBy") and not lp:GetAttribute("Escorting")
					and not lp:GetAttribute("MenuVisible") and not lp:GetAttribute("TourActive")
					and not c:GetAttribute("Blocking") and not blocking and onSand()==castle.freePvP(root.Position)
                    and not lp:GetAttribute("Creating") and not lp:GetAttribute("Working")
                    and not lp:GetAttribute("EmotesOpen") and not gs.MenuIsOpen and not UIS:GetFocusedTextBox()
                pr.Enabled=allowed==true
                if action then
                    action.Enabled=allowed==true and attacker and combatReady() and canStrike()
                        and math.abs(root.Position.Y-hum.RootPart.Position.Y)<=2.2
                end
			end
            task.wait(.095)
        end
    end)
end
local function hookPlayer(plr)
 plr:GetAttributeChangedSignal("HideHelmet"):Connect(function()
  local s=plr.Character and rigStates[plr.Character]
  if s then s.helmet=os.clock() end
 end)
	if plr.Character then hookChar(plr.Character) end
	plr.CharacterAdded:Connect(hookChar)
	plr.CharacterRemoving:Connect(function(char) rigStates[char] = nil end)
end
for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
Players.PlayerAdded:Connect(hookPlayer)

-- the chat commands, on this client only
local cmds = TCS:WaitForChild("TextChatCommands", 10)
if cmds then
	for _, name in ipairs({ "wave", "point", "cheer", "laugh", "bow", "kneel", "salute", "ease", "dance", "pledge", "stop" }) do
		local c = Instance.new("TextChatCommand")
		c.Name = "RPEmote_" .. name
		c.PrimaryAlias = "/" .. name
		c.Triggered:Connect(function(src)
			if src and src.UserId ~= lp.UserId then return end
			fight:FireServer("emote", name)
		end)
		c.Parent = cmds
	end
end
