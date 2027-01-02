local RP=script.Parent
local C=require(RP.RPCastle)
local Residents=require(RP.RPResidents)
local Tree=require(RP.RPRollTree)
local V=Vector3.new
local Tour={}
function Tour.stops(player)
 player=player or game:GetService("Players").LocalPlayer
 local stops={}
 local function add(base,offset,focus,heading,detail,picture)
  table.insert(stops,{eye=base*offset,at=base*focus,title=heading,text=detail,picture=picture})
 end
 local function stall(base,...)
  add(base,V(0,6,-17),V(0,4.2,0),...)
 end
 add(C.HALL,V(23,9,0),V(51,5,0),
 "Grand Hall","Follow the gold trail.","path")
 stall(Residents.list.daily[3],"Quests","Roll gear to earn crowns. Finish all 3 daily quests for ×2 Luck until 00:00 UTC.","pass")
 -- Look through the museum entrance from the central lane of Victory Walk.
 local walk=C.WINGS[1]
 local middle=walk.L*.5+(require(RP.RPCollectionWing).offset or 0)
 add(walk.cf,V(middle-24,33,walk.cd*.30)*C.P,V(middle+4,34,-walk.cd*.5-24)*C.P,
    "Roll","Free rolls above your weapons. Upgrades  ·  Auto Roll "..Tree.byId.auto.cost[1].." cr  ·  Fusion "..Tree.byId.fusion.cost[1].." cr","rolls")
 if Tree.canVisit(player,"merchant") then
    stall(C.MERCHANT,"Merchant","Sell gear here for crowns.","shop")
 end
 stall(C.BANK,"Bank","Store gear and crowns.","bank")
 if Tree.canVisit(player,"dawn") then
    stall(Residents.list.divine[3],"Dawn Envoy",Residents.divineRoll.priceText.."\n"..Residents.divineRoll.odds,"sunburst")
 end
 local w=C.size("throne")
 local center=C.at("throne",w/2,0,C.ARENA.depth)
 add(center,V(0,12,-16),V(0,4,62),
 "Faction","Join free  ·  Create for 400 crowns","faction")
 add(center,V(0,17,-57),V(0,0,0),
 "Throne","Hold the circle. The reigning faction gets ×2 Luck.","royalClock")
 -- Preserve the throne stops and end with the view back from the bridge.
 -- The tour can span midnight. Only the live clocks display remaining time.
 local at=RP:GetAttribute("NewYearAt")
 local detail="Leave the Grand Hall through King's Gate to explore the gardens and Crown Bridge."
 if type(at)=="number" and at>0 and require(RP.RPNewYear).at(workspace:GetServerTimeNow(),true,at).active then
    detail="Join the New Year festivities in the Royal Courtyard. Watch the countdown at the arch on Crown Bridge."
 end
 add(C.exterior.landmarks(C).vista,V(-10,14,2),V(2,36,151),"Royal Court",detail,"path")
 return stops
end
local active=false
function Tour.start(player,done)
 local cam=workspace.CurrentCamera
 local char=player.Character
 local hum=char and char:FindFirstChildOfClass("Humanoid")
 local function blocked()
  return not hum or hum.Health<=0 or player.Character~=char or char:GetAttribute("Cuffed") or char:GetAttribute("Downed") or player:GetAttribute("Creating") or player:GetAttribute("Working") or player:GetAttribute("EmotesOpen")
 end
 if active or blocked() or hum.MoveDirection.Magnitude>.1 or not cam or not player:GetAttribute("CastleReady") or cam.CameraType==Enum.CameraType.Scriptable or player:GetAttribute("MenuVisible") then return false end
 local stops=Tour.stops(player)
 local old={cam.CameraType,cam.CFrame,cam.Focus,cam.FieldOfView}
 local pg=player.PlayerGui
 local screen=Instance.new("ScreenGui")
 screen.Name="CastleTour" screen.ResetOnSpawn=false screen.DisplayOrder=60
 screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
 screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 local panel=Instance.new("Frame",screen)
 panel.AnchorPoint=Vector2.new(.5,1) panel.Position=UDim2.new(.5,0,1,-10)
 panel.Size=UDim2.new(.86,0,0,132)
 Instance.new("UISizeConstraint",panel).MaxSize=Vector2.new(484,132)
 panel.BackgroundColor3=Color3.fromHex("121215") panel.BackgroundTransparency=.08 panel.BorderSizePixel=0
 Instance.new("UICorner",panel).CornerRadius=UDim.new(0,12)
 local rim=Instance.new("UIStroke",panel)
 rim.Color=Color3.fromHex("D0D9FB") rim.Transparency=.85
 local function text(x,y,w,h,size,color)
  local t=Instance.new("TextLabel",panel)
  t.Position=UDim2.fromOffset(x,y) t.Size=UDim2.new(1,-w,0,h)
  t.Font=Enum.Font.BuilderSansMedium t.BackgroundTransparency=1
  t.TextScaled=true t.TextWrapped=true t.TextXAlignment=Enum.TextXAlignment.Left
  t.TextColor3=Color3.fromHex(color) Instance.new("UITextSizeConstraint",t).MaxTextSize=size
  return t
 end
 local title=text(66,6,135,25,20,"F7F7F8") title.Font=Enum.Font.BuilderSansBold
 local body=text(66,32,76,39,16,"BABBC1")
 local vector=require(RP.RPVector)
 local picture
 local ruler=Instance.new("Frame",panel)
 ruler.BackgroundColor3=Color3.fromHex("F7F7F8")
 ruler.BorderSizePixel=0 ruler.Position=UDim2.fromOffset(8,74)
 local counter=text(0,6,0,26,14,"BABBC1") counter.Size=UDim2.fromOffset(60,26) counter.Position=UDim2.new(1,-64,0,6) counter.TextXAlignment=Enum.TextXAlignment.Center
 local function button(i,caption)
  local b=Instance.new("TextButton",panel)
  b.Position=UDim2.new((i-1)/3,7,1,-51) b.Size=UDim2.new(1/3,-14,0,44)
  b.Text=caption b.Font=Enum.Font.BuilderSansBold b.TextSize=16
  b.BackgroundColor3=Color3.fromHex(i==3 and "335FFF" or "27292F")
  b.TextColor3=Color3.fromHex("F7F7F8")
  Instance.new("UICorner",b).CornerRadius=UDim.new(0,8)
  return b
 end
 local skip=button(1,"Skip") skip.Name="Skip"
 local prev=button(2,"") prev.Name="Back"
 local nextBtn=button(3,"") nextBtn.Name="Next"
 local back=vector.draw(prev,"returnArrow",0,0,13,Color3.fromHex("F7F7F8"))
 back.AnchorPoint=Vector2.new(.5,.5) back.Position=UDim2.fromScale(.5,.5)
 local nextArrow=vector.draw(nextBtn,"returnArrow",0,0,13,Color3.fromHex("F7F7F8"))
 nextArrow.AnchorPoint=Vector2.new(.5,.5) nextArrow.Position=UDim2.fromScale(.5,.5) nextArrow.Rotation=180
 local index=1
 local function show()
  local s=stops[index]
  local tiny=screen.AbsoluteSize.X<424
  local low=screen.AbsoluteSize.Y<340
  local height=low and 113 or 132
  panel.Size=UDim2.new(.86,0,0,height)
  title.Position=UDim2.fromOffset(tiny and 10 or 66,4)
  title.Size=UDim2.new(1,tiny and -80 or -135,0,low and 20 or 25)
  body.Position=UDim2.fromOffset(tiny and 10 or 66,low and 24 or 30)
  body.Size=UDim2.new(1,tiny and -20 or -76,0,low and 29 or 41)
  ruler.Position=UDim2.new(0,8,1,-58)
  title.Text=s.title body.Text=s.text counter.Text=index.." / "..#stops
  if picture then picture:Destroy() end
  picture=vector.draw(panel,s.picture,6,7,23,Color3.fromHex("F7F7F8"))
  picture.Visible=not tiny
  ruler.Size=UDim2.new(index/#stops,-16*index/#stops,0,2)
  prev.Visible=index>1
  skip.Visible=index<#stops
  -- Two choices on the first and last stops. Keep Next on the right.
  local count=(index==1 or index==#stops) and 2 or 3
  for i,b in {skip,prev,nextBtn} do
   if b.Visible then
    local col=b==nextBtn and count-1 or b==skip and 0 or count-2
    b.Position=UDim2.new(col/count,7,1,-51)
    b.Size=UDim2.new(1/count,-14,0,44)
   end
  end
  nextArrow.Visible=index<#stops
  nextBtn.Text=index==#stops and "Done" or ""
  local view=CFrame.lookAt(s.eye,s.at)
  local tilt=math.clamp(68/math.max(cam.ViewportSize.Y,300),.07,.23)
  cam.CFrame=view*CFrame.Angles(-tilt,0,0) cam.Focus=CFrame.new(s.at)
  cam.FieldOfView=cam.ViewportSize.X<cam.ViewportSize.Y and 85 or 70
 end
 local links={}
 local hidden={}
 local prompts=game:GetService("ProximityPromptService")
 local enabled=prompts.Enabled
 local ended=false
 local function finish(ack)
  if ended then return end
  ended=true active=false
  for _,c in links do c:Disconnect() end
  if cam==workspace.CurrentCamera and cam.CameraType==Enum.CameraType.Scriptable then
   cam.CFrame=old[2] cam.Focus=old[3] cam.FieldOfView=old[4] cam.CameraType=old[1]
  end
  for g,v in hidden do if g.Parent then g.Enabled=v end end
  prompts.Enabled=enabled
  player:SetAttribute("TourActive",nil) player:SetAttribute("MenuVisible",nil)
  screen:Destroy()
  if ack and done then task.spawn(done) end
 end
 local function on(signal,fn) table.insert(links,signal:Connect(fn)) end
 skip.Activated:Connect(function() finish(true) end)
 prev.Activated:Connect(function() index=math.max(1,index-1) show() end)
 nextBtn.Activated:Connect(function() if index==#stops then finish(true) else index+=1 show() end end)
 local gs=game:GetService("GuiService")
 local previous=gs.SelectedObject
 if game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad then
  screen:GetPropertyChangedSignal("Parent"):Once(function() if screen.Parent then gs.SelectedObject=nextBtn end end)
  screen.Destroying:Once(function() if previous and previous.Parent then gs.SelectedObject=previous end end)
 end
 local health=hum.Health
 on(hum.HealthChanged,function(h) if h<health then finish(false) end health=h end)
 on(player.CharacterRemoving,function() finish(false) end)
 on(workspace:GetPropertyChangedSignal("CurrentCamera"),function() finish(false) end)
 on(cam:GetPropertyChangedSignal("ViewportSize"),show)
 for _,key in {"Downed","Cuffed"} do on(char:GetAttributeChangedSignal(key),function() if blocked() then finish(false) end end) end
 for _,key in {"Working","Creating"} do on(player:GetAttributeChangedSignal(key),function() if blocked() then finish(false) end end) end
 on(hum:GetPropertyChangedSignal("MoveDirection"),function() if hum.MoveDirection.Magnitude>.1 then finish(false) end end)
 active=true
 player:SetAttribute("TourActive",true) player:SetAttribute("MenuVisible",true)
 for _,name in {"RPHud","RPFight"} do local g=pg:FindFirstChild(name) if g then hidden[g]=g.Enabled g.Enabled=false end end
 prompts.Enabled=false cam.CameraType=Enum.CameraType.Scriptable
 screen.Parent=pg show()
 task.delay(180,function() finish(false) end)
 return true
end
return Tour
