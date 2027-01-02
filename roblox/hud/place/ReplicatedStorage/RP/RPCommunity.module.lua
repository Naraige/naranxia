local S={}
S.base=CFrame.new(2.8,44,-17.92)*CFrame.Angles(0,-math.pi/2,0)
S.target=S.base*CFrame.new(0,2.8,-1.7)
S.creators={{102750823,"Naraige"},{1586792914,"parachini57"}}
local function figure(parent,id,base,scale)
 local source=script.Parent:WaitForChild("CommunityFigures"):WaitForChild(tostring(id))
 local m=source:Clone()
 -- A blank legacy torso decal from the default R6 rig masks no artwork.
 local torso=m:FindFirstChild("Torso")
 local badge=torso and torso:FindFirstChild("roblox")
 if badge and badge:IsA("Decal") and badge.TextureContent==Content.none then badge:Destroy() end
 local coat=m:FindFirstChild("Accessory (garp)")
 if coat then coat:Destroy() end
 local size=m:GetExtentsSize()
 m:ScaleTo(m:GetScale()*(scale or 1)*math.min(2.7/size.X,3.04/size.Y,1.98/size.Z))
 local center,b=m:GetBoundingBox()
 m:PivotTo(base*CFrame.new(0,b.Y/2,0)*center:ToObjectSpace(m:GetPivot()))
 m.Name="Mini_"..id m.Parent=parent
 return m
end
-- plain: the bar of the menu. The stand in the hall keeps its gold frame.
local function meter(holder,plain)
 local rp=script.Parent
 local function frame(parent,x,y,w,h,col)
  local f=Instance.new("Frame")
  f.BackgroundColor3=Color3.fromHex(col) f.BorderSizePixel=0
  f.Position=UDim2.fromScale(x,y) f.Size=UDim2.fromScale(w,h)
  Instance.new("UICorner",f).CornerRadius=UDim.new(.15,0)
  f.Parent=parent return f
 end
 local ring=frame(holder,.02,.08,.96,.84,plain and "27292F" or "D3AA5B")
 local track=frame(ring,.006,.04,.988,.92,plain and "27292F" or "292229")
 local fill=frame(track,0,0,0,1,plain and "335FFF" or "257553")
 fill.Name="LikeProgress"
 local text=Instance.new("TextLabel",track)
 text.Size=UDim2.fromScale(.96,plain and .46 or .67) text.Position=UDim2.fromScale(.02,plain and .27 or .165)
 text.Font=Enum.Font.Arcade text.TextScaled=true text.BackgroundTransparency=1
 text.TextColor3=Color3.fromHex(plain and "F7F7F8" or "FFF5D9") text.TextStrokeTransparency=plain and 1 or .35
 local function refresh()
  local count=rp:GetAttribute("PublicLikes")
  local goal=rp:GetAttribute("NextLikeGoal") or 50
  local known=count~=nil
  local ratio=known and math.clamp((count-goal+50)/50,0,1) or 0
  fill.Size=UDim2.fromScale(ratio,1) fill.Visible=ratio>0
  local seconds=(rp:GetAttribute("LikeLuckUntil") or 0)-os.time()
  local bonus=seconds>0 and string.format("×2  %d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60) or "×2  1h"
  text.Text=(known and tostring(count) or "—").." / "..goal.." likes   •   "..bonus
 end
 refresh()
 if game:GetService("RunService"):IsClient() then
  task.spawn(function() while ring.Parent do task.wait(2) if ring.Parent then refresh() end end end)
 end
end
function S.build(parent,delta)
 local cf=(delta or CFrame.identity)*S.base
 local m=Instance.new("Model")
 m.Name="CommunityStand"
 local wood,gold,blue="583829","D4A553","213B72"
 local function block(x,y,z,w,h,d,c)
  local p=Instance.new("Part")
  p.Anchored=true p.CanTouch=false p.CanCollide=false p.CanQuery=false
  p.Size=Vector3.new(w,h,d) p.CFrame=cf*CFrame.new(x,y,z)
  p.Material=Enum.Material.SmoothPlastic p.Color=Color3.fromHex(c)
  p.Parent=m return p
 end
 local function face(p,txt)
  local u=Instance.new("SurfaceGui",p)
  u.CanvasSize=Vector2.new(860,112) u.MaxDistance=0 u.LightInfluence=0
  local t=Instance.new("TextLabel",u)
  t.Size=UDim2.fromScale(.94,.82) t.Position=UDim2.fromScale(.03,.09)
  t.BackgroundTransparency=1 t.TextColor3=Color3.fromHex("FFE2A0")
  t.Font=Enum.Font.Arcade t.TextScaled=true t.Text=txt
 end

 block(0,.15,0,9,.3,4,"34252A")
 block(0,1.25,0,8,1.9,3,wood)
 block(0,2.3,0,8.7,.2,3.55,gold)
 block(0,2.54,0,8.9,.28,3.7,"392421")
 block(0,4.55,1,7.9,3.74,.5,blue)
 for _,s in {-1,1} do
  block(s*3.92,4.65,.9,.42,4,.9,wood)
  block(s*3.92,6.51,.9,.62,.22,1,gold)
  block(s*3.6,1.24,-1.57,.22,1.86,.14,gold)
 end
 -- Chests share a flat lid height so the seated figure and stacked cases
 -- keep their original supports. The clasp faces the visitor at local -Z.
 local function coffer(x,y,z,w,h,d,tone)
  local model=Instance.new("Model")
  model.Name="RoyalCoffer"
  model.Parent=m
  local function piece(dx,dy,dz,a,b,c,tint)
   local p=block(x+dx,y+dy,z+dz,a,b,c,tint)
   if tint==gold then
    p.Name="CofferTrim" p.Material=Enum.Material.Metal
   elseif tint==tone then
    p.Name="CofferBody" p.Material=Enum.Material.Wood
   else
    p.Name="CofferJewel"
   end
   p.Parent=model
   return p
  end
  local rim=math.min(w*.085,.066)
  piece(0,h*.05,0,w,h*.10,d,gold)
  piece(0,h*.35,0,w-rim*2,h*.50,d-.046,tone)
  for _,side in {-1,1} do
   piece(side*(w-rim)*.5,h*.35,0,rim,h*.50,d-.014,gold)
  end
  piece(0,h*.65,0,w+.01,h*.10,d+.01,gold)
  piece(0,h*.80,0,w-.018,h*.20,d-.032,tone)
  piece(0,h*.95,0,w-.105,h*.10,d-.14,tone)
  local turn=CFrame.Angles(0,0,math.pi/4)
  local clasp=piece(0,h*.56,-d*.5-.028,h*.29,h*.29,.046,gold)
  clasp.CFrame*=turn
  local gem=piece(0,h*.56,-d*.5-.063,h*.14,h*.14,.024,"86DFED")
  gem.CFrame*=turn
  model.WorldPivot=cf*CFrame.new(x,y+h/2,z)
  return model
 end
 block(0,2.77,-.54,7.24,.18,2.37,gold)
 block(0,3.05,-.54,7.14,.38,2.32,wood)
 block(0,3.05,-1.75,.12,.12,.1,gold).CFrame*=CFrame.Angles(0,0,math.pi/4)
 local actors={}
 local function control(model,part,offset,children)
  local base=part.CFrame*offset
  local parts={[part]=base:ToObjectSpace(part.CFrame)}
  for _,p in children or {} do parts[p]=base:ToObjectSpace(p.CFrame) end
  for _,w in model:GetDescendants() do
   if w:IsA("Weld") and parts[w.Part1] and w.Part0 then
    parts[w.Part0]=base:ToObjectSpace(w.Part0.CFrame)
   end
  end
  return function(parentMotion,angles)
   local target=parentMotion*base*angles
   for p,relative in parts do p.CFrame=target*relative end
   return target*base:Inverse()
  end
 end
 for i,v in S.creators do
  local x=i==1 and 1.68 or -1.68
  face(block(x,3.05,-1.73,2.98,.37,.075,"26212B"),"@"..v[2])

  local scale=.76
  local mini=figure(m,v[1],cf*CFrame.new(x,3.24,i==1 and -.18 or -.54),scale)
  for _,joint in mini:GetDescendants() do
   if joint:IsA("Motor6D") then joint:Destroy() end
  end
  if i==1 then
   local torso=mini.Torso
   local hip=torso.CFrame*CFrame.new(0,-torso.Size.Y/2,0)
   for _,side in {"Left","Right"} do
    local leg=mini[side.." Leg"]
    leg.CFrame=hip*CFrame.new(side=="Left" and -leg.Size.X/2 or leg.Size.X/2,0,-leg.Size.Y/2)*CFrame.Angles(math.pi/2,0,0)
    local arm=mini[side.." Arm"]
    arm.CFrame*=CFrame.new(0,.27,0)*CFrame.Angles(.30,0,0)*CFrame.new(0,-.27,0)
   end
   local seat=cf*CFrame.new(x,4.125+mini["Left Leg"].Size.Z/2,-.33)*CFrame.Angles(0,.27,0)
   mini:PivotTo(seat*hip:ToObjectSpace(mini:GetPivot()))
   coffer(x+.38,3.246,-.50,.69,.414,1.23,"253C6B")
   coffer(x-.38,3.246,-.50,.69,.414,1.23,"253C6B")
   coffer(x,3.672,-.47,1.28,.447,1.06,"493273")
   coffer(x+1.14,3.246,-1.23,.54,.51,.62,"30548C")
   coffer(x-1.14,3.246,-1.22,.58,.36,.60,"30548C")
   local body=control(mini,torso,CFrame.new(0,-torso.Size.Y/2,0))
   local head=control(mini,mini.Head,CFrame.new(0,-.17,0))
   local wave=control(mini,mini["Right Arm"],CFrame.new(-.145,.24,0))
   local other=control(mini,mini["Left Arm"],CFrame.new(0,.27,0))
   actors[1]=function(t)
    local f=math.max(0,math.sin(t*math.pi/4))^2
    local motion=body(CFrame.identity,CFrame.Angles(.036*math.sin(2*t),.05*f,-.035*f))
    head(motion,CFrame.Angles(-.08+.055*math.sin(t*2.7),.32-.55*f,.07*math.sin(t*1.6)))
    wave(motion,CFrame.Angles(.14+.34*f,0,.1+f*(2.27+.29*math.sin(t*8))))
    other(motion,CFrame.Angles(.14+.12*math.sin(t*2),0,-.09))
   end

  else
   mini:PivotTo(mini:GetPivot()*CFrame.Angles(0,-.32,0))
   coffer(-3.05,3.246,-.57,.82,.53,.85,"253C6B")
   coffer(-3.05,3.788,-.56,.60,.42,.64,"493273")
   local pivot=mini.HumanoidRootPart.CFrame*CFrame.new(.84*scale,.44*scale,0)
   local lift=pivot*CFrame.Angles(.35,0,.68)*pivot:Inverse()
   local elbow=pivot*CFrame.new(0,-.45*scale,0)
   local bend=elbow*CFrame.Angles(.12,0,.86)*elbow:Inverse()
   mini.RightUpperArm.CFrame=lift*mini.RightUpperArm.CFrame
   for _,p in {mini.RightLowerArm,mini.RightHand} do p.CFrame=lift*bend*p.CFrame end
   local hand=cf:PointToObjectSpace(mini.RightHand.Position)
   local prize=coffer(hand.X,hand.Y+.41,hand.Z,.56,.50,.56,"30548C")
   prize.Name="FloatingCoffer"
   local rest=prize:GetPivot()
   local torso=control(mini,mini.UpperTorso,CFrame.new(0,-.32,0))
   local head=control(mini,mini.Head,CFrame.new(0,-.22,0))
   local arm=control(mini,mini.RightUpperArm,mini.RightUpperArm.CFrame:ToObjectSpace(pivot),{mini.RightLowerArm,mini.RightHand})
   local free=control(mini,mini.LeftUpperArm,CFrame.new(0,.19,0),{mini.LeftLowerArm,mini.LeftHand})
   actors[2]=function(t)
    local offer=.5+.5*math.cos(t*math.pi/2)
    local motion=torso(CFrame.identity,CFrame.Angles(.035*math.sin(t*2),-.07*offer,.025*math.cos(t*1.57)))
    head(motion,CFrame.Angles(-.14+.15*offer,-.18-.24*offer,.06*math.sin(t*1.57)))
    free(motion,CFrame.Angles(.12*math.sin(t*1.57),0,-.09))
    local raised=arm(motion,CFrame.Angles(0,0,.27*offer-.11))
    local palm=raised:PointToWorldSpace(cf:PointToWorldSpace(hand))
    prize:PivotTo(CFrame.new(palm)*rest.Rotation*CFrame.new(0,.705+.08*math.sin(t*math.pi),0)*CFrame.Angles(0,t*math.pi*.5,.06*math.sin(t*math.pi)))
   end
  end
 end
 local function animate(t)
  actors[1](t)
  actors[2](t)
 end
 animate(2.1)
 local run=game:GetService("RunService")
 if run:IsRunning() and run:IsClient() then
  local connection
  local mounted=false
  connection=run.RenderStepped:Connect(function()
   if not m.Parent then connection:Disconnect() return end
   if not mounted then
    mounted=m:IsDescendantOf(workspace)
    if not mounted then return end
   end
   animate(workspace:GetServerTimeNow()% (8*3600))
  end)
 end

 block(0,7.03,.86,8.8,1.14,1.12,wood)
 face(block(0,7.03,.26,8.35,.95,.1,"302329"),"Community Rewards")
 block(0,7.69,.86,9,.18,1.3,gold)

 local sign=block(0,1.24,-1.62,6.83,1.65,.16,"241B19")
 local plate=block(0,1.69,-1.717,6.5,.61,.045,"241B19")
 face(plate,"")
 local label=plate.SurfaceGui.TextLabel
 plate.SurfaceGui.CanvasSize=Vector2.new(860,82)
 label.Font=Enum.Font.Arcade
 block(0,.965,-1.74,6.55,.77,.13,gold)
 block(0,.965,-1.82,6.39,.61,.06,"182022")
 local width=6.28
 local fill=block(0,.965,-1.86,width,.5,.04,"32C784")
 fill.Name="LikeProgress"
 for i=1,9 do
  block(width*(.5-i/10),.965,-1.9,i==5 and .052 or .028,.54,.035,"B39051")
 end
 local rp=script.Parent
 local function update()
  local n=rp:GetAttribute("PublicLikes")
  local goal=rp:GetAttribute("NextLikeGoal") or 50
  local known=n~=nil
  local ratio=known and math.clamp((n-goal+50)/50,0,1) or 0
  local length=math.max(.01,width*ratio)
  fill.Size=Vector3.new(length,.5,.04)
  fill.CFrame=cf*CFrame.new((width-length)/2,.965,-1.86)
  fill.Transparency=ratio>0 and 0 or 1
  local left=(rp:GetAttribute("LikeLuckUntil") or 0)-os.time()
  label.Text=(known and tostring(n) or "—").." / "..goal.." LIKES     ×2 LUCK  "..(left>0 and string.format("%02d:%02d",math.floor(left/60),left%60) or "1h")
 end
 update()
 if game:GetService("RunService"):IsRunning() then
  task.spawn(function()
   while fill.Parent do task.wait(1) if fill.Parent then update() end end
  end)
 end

 m.Parent=parent return m
end
S.rewards={game=500,naraige=500,hussard=500}
function S.progress()
 local rp=script.Parent
 local count=rp:GetAttribute("PublicLikes")
 local goal=rp:GetAttribute("NextLikeGoal") or 50
 local seconds=(rp:GetAttribute("LikeLuckUntil") or 0)-os.time()
 local prefix="×2 Luck"
 local progress=count and (count.." / "..goal.." likes") or "50 likes"
 if seconds>0 then
  return string.format("%s   %dh %02dmin   •   %s",prefix,math.floor(seconds/3600),math.floor(seconds%3600/60),progress)
 end
 return progress.."   •   "..prefix.."   •   1h"
end
function S.draw(p,c,K,profile,ask)
 local rows={
  {"game","Naranxia","Follow, favorite & like on Roblox."},
  {"naraige","@Naraige","Follow on Roblox."},
  {"hussard","Hussard  ·  @parachini57","Follow on Roblox."}
 }
 local w=c.w-5 local height=math.clamp(math.floor((c.h-32)/3),58,78)
 local f=Instance.new("ScrollingFrame",p)
 f.BackgroundTransparency=1 f.BorderSizePixel=0 f.ScrollBarThickness=4
 f.ScrollingDirection=Enum.ScrollingDirection.Y f.Name="RewardList" f.Active=true
 f.Position=K.U2(c.x,c.y) f.Size=K.U2(c.w,c.h) f.CanvasSize=K.U2(0,66+height*3)
 local bar=Instance.new("Frame",f) bar.BackgroundTransparency=1 bar.Size=K.U2(w,33)
 meter(bar,true)

 local flags=(profile.settings or {}).communityBonuses or {}
 local art=require(script.Parent.RPGuideArt)
 local note=art.text(f,"Self-reported · Once per account",3,35,w-6,19,11,K.KC.dim,Enum.TextXAlignment.Left)
 local waiting=false
 for i,row in rows do
  local y=60+(i-1)*height
  local key=row[1] local value=S.rewards[key]
  K.kitCard(f,0,y,w,height-4)
  local x=w>360 and 56 or 44
  if x>8 then
   if i==1 then require(script.Parent.RPVector).draw(f,"crown",18,y+(height-24)/2,20)
   else
    local pic=Instance.new("ViewportFrame",f) pic.BackgroundTransparency=1
    pic.Position=K.U2(1,y+4) pic.Size=K.U2(x-3,height-12)
    pic.Ambient=Color3.fromRGB(209,204,194) pic.LightDirection=Vector3.new(.45,-1,.6)
    local world=Instance.new("WorldModel",pic)
    local m=figure(world,S.creators[i-1][1],CFrame.identity)
    local center,size=m:GetBoundingBox()
    local cam=Instance.new("Camera",pic) cam.FieldOfView=32
    local dist=math.max(size.Y,size.X*(height-12)/(x-3))*1.89+size.Z/2
    cam.CFrame=CFrame.lookAt(center.Position-Vector3.zAxis*dist,center.Position)
    pic.CurrentCamera=cam

   end
  end
  local top=c.mobile and 3 or math.max(3,math.floor((height-4)/2-18))
  art.text(f,row[2],x,y+top,w-x-110,18,11.8,K.KC.gold,Enum.TextXAlignment.Left)
  K.para(f,row[3],x,y+top+20,w-x-110,height-26-top,c.mobile and 1.04 or .78,K.KC.dim)
  local function render()
   if flags[key] then
    art.text(f,"Claimed",w-101,y+height/2-11,94,18,11,K.KC.dim)
    return
   end
   local b
   local tap=c.mobile and math.clamp(math.ceil(40/c.pixels)-2,27,height-10) or 28
   b=K.bevelBtn(f,w-102,y+(height-tap-4)/2,95,tap,("Confirm +")..value,"gold",function()
    if waiting then return end
    waiting=true local result=ask("community",key) waiting=false
    if not f.Parent then return end
    if result.claimed then flags[key]=true b:Destroy() render() end
    if result.ok then
     profile.crowns=result.crowns
     note.Text="+"..result.amount..(" crowns")
    else note.Text=result.msg or "Try again." end
   end,{sc=.8})
  end
  render()
 end
end
return S