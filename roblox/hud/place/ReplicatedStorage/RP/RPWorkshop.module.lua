-- Compact snapshots of the workshop panels. Each rig uses its own limb frames.
local Attribution=require(script.Parent:WaitForChild("RPProvenance"))
local Grid=require(script.Parent:WaitForChild("RPWorkshopGrid"))
local Finish=require(script.Parent:WaitForChild("RPWorkshopFinish"))
local UV={cell=Grid.cell,seal=Grid.seal}
local surface=Grid.surface
local shape=require(script.Parent.RPForging)
local Run=game:GetService("RunService")
local editing=Run:IsStudio() and not Run:IsRunning()
local Encoding=game:GetService("EncodingService")
local H=game:GetService("HttpService")
local cache={}
local Livery=require(script.Parent:WaitForChild("RPLivery"))
local Flag=require(script.Parent:WaitForChild("RPLanceFlag"))
UV.faction=Livery.faction
local compiler
local function readSheet(key)
    if editing then
        if not compiler then
            local copy=game:GetService("ServerStorage").RPWorkshopBake:Clone()
            compiler=require(copy)
            copy:Destroy()
        end
        return compiler.preview(key)
    end
    local library=script.Parent:WaitForChild("RenderSheets")
    return library:WaitForChild(key).Value
end
-- The normal gameplay cache is shared. A server export can supply a private
-- snapshot so that a new model or attachment is visible on the next render,
-- without changing the colours or dimensions used by an equipped item.
local function pattern(key,snapshot)
    local patterns=if snapshot then snapshot.patterns else cache
    local t=patterns[key]
    if t then return t end
    local encoded=if snapshot then snapshot.read(key) else readSheet(key)
    local blob=Encoding:Base64Decode(buffer.fromstring(encoded))
    t=H:JSONDecode(buffer.tostring(Encoding:DecompressBuffer(blob,Enum.CompressionAlgorithm.Zstd)))
    for i,hex in t[2] do t[2][i]=Color3.fromHex(hex) end
    t.dyedFuller=t[5]
    t.projectile=t[4]==3
    for _,row in t[1] do
        row[5]=Color3.fromHex(row[5])
        for _,face in row[6] do
            if face[5] then face.embroidery=true end
            face[5]=nil
        end
        row.inlay=row[11] or nil
        local tip=row[12]
        row[11],row[12]=nil,nil
        if not t.projectile then shape(key,row) end
        if not row[8] then row[8]=nil end
        if tip then
            local tinted=table.clone(row)
            tinted[3],tinted[4],tinted.inlay=tip[1],tip[2],tip[3] or nil
            row.tipped=tinted
        end
    end
    patterns[key]=t
    return t
end
local function part(m,name,s,cf,col,bone)
 local p=Instance.new("Part")
 p.Name=name p.Anchored=true p.Massless=true
 p.CastShadow=false p.CanCollide=false p.CanQuery=false p.CanTouch=false
 p.Material=Enum.Material.SmoothPlastic p.Size=s p.CFrame=cf p.Color=col
 if bone and bone~="" then p:SetAttribute("Bone",bone) end
 p.Parent=m
 return p
end
function UV.panel(p,rows,colors,face)
 return surface(p,Grid.rows(face,rows),colors)
end
local pennant
-- Refit the panels once, after the final model scale is known. A resize reads
-- the original pattern again so that reducing a rack and enlarging it later
-- cannot discard any of the authored colours. Do not retain instances here.
local function syncPart(p,t,colorsForSuit,baseForSuit,repaint)
 local index=p:GetAttribute("WorkshopRow")
 local row=t and index and t[1][index]
 if repaint and row then
  p.Color=baseForSuit and (baseForSuit[row[8]] or baseForSuit[row[10]]) or row[5]
  if t.projectile and row[8] then
   -- Dyed tips are solid enamel. Restore their shaded panels when a rack
   -- returns to neutral, and remove only those panels on the next change.
   local live=baseForSuit and baseForSuit[row[8]] and row[8]
   local old=p:GetAttribute("FactionDetail")
   if old~=live then
    p:SetAttribute("FactionDetail",live)
    for _,g in p:GetChildren() do
     if g:IsA("SurfaceGui") and g.Name:sub(1,3)=="UV_" then g:Destroy() end
    end
    if not live then
     for _,f in row[6] do
      local first=f[4][1]
      if #f[4]>1 or (first and t[2][first[5]]~=p.Color) then surface(p,f,t[2]) end
     end
    end
   end
   if live then return end
  end
  if t.dyedFuller and row.inlay then
   -- Some weapons use both a full palette and a painted groove. Reset
   -- both when a stand changes to neutral, then redye from the master UV.
   p:SetAttribute("BladeInk",baseForSuit and baseForSuit.core)
   p:SetAttribute("FactionDetail",baseForSuit and "core")
  elseif baseForSuit and p:GetAttribute("BladeInk") then
   local dye=row.tipped and baseForSuit.field or baseForSuit.core
   if dye then p:SetAttribute("BladeInk",dye) end
  end
 end
 if row and row.tipped and p:GetAttribute("BladeInk") then row=row.tipped end
 local dye=p:GetAttribute("FactionDetail")
 local ink=row and row.inlay and p:GetAttribute("BladeInk")
 local fold=p:GetAttribute("PennantFold")
 local flag=fold and p.Parent:GetAttribute("Insignia")
 if flag and row then
  -- Always start from the original crest. Snapping a snapped fold a
  -- second time would change the symbol each time its size changes.
  local ink=p.Parent:GetAttribute("InsigniaInk")
  if ink then
   pennant(p.Parent,p,row,fold,flag,{p.Color,ink},false)
   return
  end
 end
 for _,gui in p:GetChildren() do
  if not gui:IsA("SurfaceGui") or gui.Name:sub(1,3)~="UV_" then continue end
  -- The star's end caps also carry two flat faces. Refresh their paint
  -- along with the physical part when a displayed faction changes.
  if repaint and row and row[9] and dye and baseForSuit then
   for _,cell in gui:GetChildren() do
    if cell:IsA("Frame") then cell.BackgroundColor3=p.Color end
   end
  end
  local side=gui.Face.Name
  local w,h=Grid.canvas(p.Size,side)
  if not repaint and gui.CanvasSize.X==w and gui.CanvasSize.Y==h then
   gui.PixelsPerStud=Grid.density
   continue
  end
  local source,colors
  if row and (not dye or ink) and not flag then
   for _,f in row[6] do
    if f[1]==side then source,colors=f,colorsForSuit or t[2] break end
   end
  end
  -- Inlays and pennants use the live faction colours, not the metal swatch.
  if not source then source,colors=Grid.read(gui) end
  local face=Grid.fit(source,p.Size)
  if ink then
   colors=table.clone(colors)
   colors.core=ink
   face=Livery.inlay(face,row.inlay,colors,p.Size)
  end
  Grid.draw(gui,face,colors)
 end
end

function UV.refresh(model,inherited,repaint)
 local key=model:GetAttribute("WorkshopUV")
 local t=key and pattern(key) or inherited
 -- Always resize from the original grid, using this model's own palette.
 local field=model:GetAttribute("ArmourField")
 local colors,body
 if field and key then
  colors,body=Livery.palette(t,{c1=field,c2=model:GetAttribute("ArmourTrim")})
 end
 for _,p in model:GetChildren() do
  if p:IsA("BasePart") then
   syncPart(p,t,colors,body,repaint)
  elseif p:IsA("Model") or p:IsA("Folder") then
   UV.refresh(p,t)
  end
 end
end

function UV.scale(model,factor)
 if math.abs(model:GetScale()-factor)<.000001 then return end
 model:ScaleTo(factor)
 UV.refresh(model)
end

-- ViewportFrames cannot draw SurfaceGuis. Use the same rectangles facing the preview camera.
local axes={Front=CFrame.identity,Back=CFrame.Angles(0,math.pi,0),Right=CFrame.Angles(0,-math.pi/2,0),Left=CFrame.Angles(0,math.pi/2,0),Top=CFrame.Angles(math.pi/2,0,0),Bottom=CFrame.Angles(-math.pi/2,0,0)}
local function preview(m,p,f,colors,allSides,panels)
 local a=axes[f[1]]
 -- A CPU thumbnail can project this panel directly once the whole kit has
 -- been posed. Culling here would drop the newly visible sides of the kit.
 if panels then
  table.insert(panels,{p,a,f,colors})
  return
 end
 f=Grid.fit(f,p.Size)
 local cf=p.CFrame*a
 if not allSides and cf.LookVector.Z>-.035 then return end
 local half=p.Size:Dot(a.LookVector:Abs())*.5
 local w=p.Size:Dot(a.RightVector:Abs())/f[2]
 local h=p.Size:Dot(a.UpVector:Abs())/f[3]
 for _,r in f[4] do
  local x=(f[2]*.5-r[1]-r[3]*.5)*w
  local y=(f[3]*.5-r[2]-r[4]*.5)*h
  part(m,"UV",Vector3.new(r[3]*w,r[4]*h,.002),cf*CFrame.new(x,y,-half-.001),colors[r[5]])
 end
end
UV.previewFace=preview
function UV.wingAnchor(side,high)
    return CFrame.new(side*.18,high and .48 or -.08,.377)
end
local function elbow(side,high)
    return CFrame.new(side*(high and .365 or .295),high and .48 or -.08,high and 1.425 or 1.265)
end
local function wingPlate(name,rest,size)
    local side=rest.X>=0 and 1 or -1
    local high=name:find("Grande",1,true)~=nil
    local pin=UV.wingAnchor(side,high)
    if name:find("Fixation",1,true) then
        return CFrame.new(pin.X,pin.Y,.362)*rest.Rotation,Vector3.new(.134,high and .46 or .49,.178)
    end
    -- The root feathers bend around the shoulder blades. Keep the
    -- original outer vane layout and an open channel for stowed gear.
    local length=high and .48 or .32
    local joint=elbow(side,high)
    local endX,endZ=math.abs(joint.X),joint.Z
    local sweep=high and .354 or .30
    local x=math.abs(rest.X)-.4
    local stretch=1
    local angle,dx,dz
    if x<length-.001 then
        angle=math.atan2(endZ-pin.Z,endX-.18)
        stretch=math.sqrt((endZ-pin.Z)^2+(endX-.18)^2)/length
        dx=.18+x*(endX-.18)/length
        dz=pin.Z+x*(endZ-pin.Z)/length
    else
        angle=sweep
        dx=endX+(x-length)*math.cos(angle)
        dz=endZ+(x-length)*math.sin(angle)
    end
    -- Give the upper and lower roots separate space throughout their
    -- opposing wingbeats. The collar and the outer feathers stay put.
    local y,h=rest.Y,size.Y
    if high and x<length-.001 then
        if h>.5 then y+=.044 h-=.088
        else y+=.088 end
    elseif high and x<length+.25 and h>1 then
        -- The inner step sits below the Dawnblade guard as the wings open.
        y-=.08 h-=.16
    elseif not high and x<1 and h>.56 and math.abs(y+.08)<.03 then
        local top=.09
        local base=y-h*.5
        h=top-base y=(top+base)*.5
    end
    local cf=CFrame.new(side*dx,y,dz)*CFrame.Angles(0,-side*angle,0)*rest.Rotation
    return cf,Vector3.new(size.X*stretch,h,x<length-.001 and .071 or .033)
end

function UV.foldWing(p,compact)
 if not p:IsA("BasePart") or not p.Name:find("aile",1,true) or p.Name:find("Fixation",1,true) then return end
 local side=math.sign(p.Position.X)
 local high=p.Name:find("Grande",1,true)~=nil
 local pin=UV.wingAnchor(side,high)
 local joint=elbow(side,high)
 local factor=compact and .235 or .475
 local folded=p.CFrame
 if p.Position.Z>joint.Z then
    folded=joint*CFrame.Angles(0,-side*(high and .63 or .56),-side*(high and .35 or .14))*joint:ToObjectSpace(folded)
 end
 p.CFrame=pin*CFrame.new((folded.Position-pin.Position)*factor)*folded.Rotation
 p.Size*=factor
 if p:FindFirstChildOfClass("SurfaceGui") then syncPart(p,pattern(p.Parent:GetAttribute("WorkshopUV") or "A13")) end
end
-- On a tile the wings open to both sides, clear of the shoulders.
function UV.openWing(p)
 if not p:IsA("BasePart") or not p.Name:find("aile",1,true) or p.Name:find("Fixation",1,true) then return end
 local side=math.sign(p.Position.X)
 local pin=CFrame.new(UV.wingAnchor(side,p.Name:find("Grande",1,true)~=nil).Position)
 local rel=CFrame.Angles(0,side*.4,0)*pin:ToObjectSpace(p.CFrame)
 p.CFrame=pin*CFrame.new(rel.Position*.475)*rel.Rotation
 p.Size*=.475
end
-- Repaint only explicit details. Many untouched parts share their original colour.
local function track(paints,key,body)
 if not paints or not body then return end
 if paints[key] then return paints[key] end
 local index={folds={},suits={}}
 for hex in body do index[hex]={} end

 paints[key]=index
 return index
end

pennant=function(m,p,r,fold,pat,dyes,icon,panels)
 if not icon then
  for _,face in p:GetChildren() do
   if face:IsA("SurfaceGui") and face.Name:sub(1,3)=="UV_" then face:Destroy() end
  end
 end
 p.Color=dyes[1]
 for _,f in r[6] do
  local paint=Flag.face(fold,f,pat,r[4][2])
  if paint then paint=Grid.fit(paint,p.Size,true) end
  if paint and #paint[4]>0 then
   if icon then preview(m,p,paint,dyes,false,panels) else surface(p,paint,dyes) end
  end
 end
end

local function setLivery(model,fc)
 local field,trim=Livery.colours(fc)
 model:SetAttribute("ArmourField",field)
 model:SetAttribute("ArmourTrim",trim)
end

function UV.repaint(paints,fc,coloursChanged)
 for key,index in paints do
  if coloursChanged==false and #index.folds==0 then continue end
  if #index.suits>0 then
   for _,model in index.suits do
    setLivery(model,fc)
    UV.refresh(model,nil,true)
   end
   continue
  end
  local _,body=Livery.palette(pattern(key),fc)
  if not body then continue end
  for channel,colour in body do
   for _,piece in index[channel] do
    if piece:GetAttribute("BladeInk") then
     piece:SetAttribute("BladeInk",colour)
     syncPart(piece,pattern(key),nil,nil,true)
    elseif piece:IsA("Frame") then piece.BackgroundColor3=colour else piece.Color=colour end
   end
  end
  if #index.folds>0 then
   local dyes={Livery.colours(fc)}
   local owner
   for _,panel in index.folds do
    local p,r,fold=table.unpack(panel)
    if owner~=p.Parent then
     owner=p.Parent
     owner:SetAttribute("InsigniaInk",dyes[2])
     owner:SetAttribute("Insignia",fc.pat or "pale")
    end
    pennant(p.Parent,p,r,fold,fc.pat,dyes,false)
   end
  end
 end
end

local flying={A13=true,A27=true,A28=true,A34=true}
function UV.render(key,cf,icon,hide,standing,fc,folded,paints,onlyBone,iconScale,snapshot)
 local m=Instance.new("Model") m.Name=key m.WorldPivot=CFrame.identity
 local t=pattern(key,snapshot)
 m:SetAttribute("WorkshopUV",key)
 local sheets=not editing and script.Parent:FindFirstChild("RenderSheets")
 Attribution.mark(m,"Equipment/"..key,sheets and sheets:FindFirstChild(key) or script)
 local colors,body=Livery.palette(t,fc)
 local targets=track(paints,key,body)
 local paintedSuit=colors~=t[2]
 if paintedSuit and not icon then
  setLivery(m,fc)
  if targets then table.insert(targets.suits,m) end
 end
 local lance=key=="Lance à bannière"
 local dyes
 if lance and body then
  dyes={Livery.colours(fc)}
  m:SetAttribute("Insignia",fc.pat or "pale")
  m:SetAttribute("InsigniaInk",dyes[2])
 end
 for row,r in t[1] do
  if snapshot and snapshot.step and row%24==0 then snapshot.step() end
  if (hide and r[2]=="Head") or (onlyBone and r[2]~=onlyBone) or (r[9] and not body) then continue end
  if r.tipped and body then r=r.tipped end
  local localCF=CFrame.new(table.unpack(r[4]))
  if standing and (r[2]=="Right Arm" or r[2]=="Left Arm") then
   local side=r[2]=="Right Arm" and 1 or -1
   localCF=CFrame.new(.96*side,0,0)*CFrame.Angles(0,0,-side*math.pi/2)*CFrame.new(-1.6*side,-.64,0)*localCF
  end
  local dye=body and r[8] and body[r[8]]
  local size=Vector3.new(table.unpack(r[3]))
        if flying[key] and r[2]=="Torso" and r[1]:find("aile",1,true) then
            localCF,size=wingPlate(r[1],localCF,size)
        end
  if not icon then
   if r.depth then size=Vector3.new(size.X,size.Y,r.depth) end
   if r.raise then
    -- Keep the inside face seated on the original shoulder or forearm.
    localCF+=localCF.LookVector*(r.raise*.5)
    size+=Vector3.new(0,0,r.raise)
   end
  end
  if icon and iconScale then
   size*=iconScale
   localCF=localCF.Rotation+localCF.Position*iconScale
  end
  local base=paintedSuit and body[r[10]]
  local p=part(m,r[1],size,cf*localCF,dye or base or r[5],r[2])
  if not icon then
    p:SetAttribute("WorkshopRow",row)
    if r.raise and not r.flush then p:SetAttribute("ForgedRim",true) end
    -- Only the exposed edges catch the light. The painted surfaces and
    -- the folded pennant keep their own materials.
    if r.plume then
        p.Material=Enum.Material.Fabric
    elseif r.depth or r.raise then
        local wood=key=="Wooden Sword" or key=="Bark Shield" or key=="Watch Buckler"
        p.Material=wood and Enum.Material.Wood or Enum.Material.Metal
        if not wood then p.Reflectance=.065 end
    end
    if key=="Dawn Lance" or key=="Zenith Standard" then
        local pleat=tonumber(r[1]:match("Bannière • pli (%d+)$") or "")
        if pleat then p:SetAttribute("PennantFold",pleat) p.Material=Enum.Material.Fabric end
    end
  end
  if dye then
   p:SetAttribute("FactionDetail",r[8])
   local record=targets and targets[r[8]]
   if record then table.insert(record,p) end
   -- Keep the inlay in the same rendering layer as the adjacent UVs.
   -- Otherwise SurfaceGui depth bias hides very thin parts at game distance.
   if not icon and (r[9] or r[8]=="core") then
    for _,face in {"Front","Back"} do
     UV.panel(p,{"1"},{dye},face)
     if record then table.insert(record,p["UV_"..face]:FindFirstChildOfClass("Frame")) end
    end
   end
   continue
  end
  if folded then if icon then UV.openWing(p) else UV.foldWing(p,false) end end
  if r[7] then p:SetAttribute("CapeUV",true) end
  local fold=lance and tonumber(r[1]:match("Bannière • pli (%d+)$") or "")
  if fold then
   p:SetAttribute("PennantFold",fold)
   p.Material=Enum.Material.Fabric
   if dyes then
    if targets then table.insert(targets.folds,{p,r,fold}) end
    pennant(m,p,r,fold,fc.pat,dyes,icon,snapshot and snapshot.panels)
    continue
   end
  end

  local inlay=body and r.inlay
  local swatches=colors
  if inlay then
   swatches=table.clone(colors)
   local channel=key=="Étoile du guet" and "field" or "core"
   swatches.core=body[channel]
   p:SetAttribute("BladeInk",body[channel])
   if channel=="core" then p:SetAttribute("FactionDetail",channel) end
   if targets then table.insert(targets[channel],p) end
  end
  for _,paint in r[6] do
   -- A flat face matching its part is already drawn by the part. Keep
   -- the painted detail and avoid a GUI or second mesh for solid colours.
   local only=paint[4][1]
   if not fold and not inlay and #paint[4]==1 and only[1]==0 and only[2]==0 and only[3]==paint[2]
    and only[4]==paint[3] and colors[only[5]]==p.Color then continue end
   local face=inlay and Livery.inlay(Grid.fit(paint,size),inlay,swatches,size) or paint
   if icon then preview(m,p,face,swatches,false,snapshot and snapshot.panels) else surface(p,flying[key] and Grid.fit(face,size) or face,swatches) end
  end
 end
 return m
end
function UV.armour(it,hide,base,standing,icon,fc,paints)
 local m=UV.render(it.pattern,CFrame.identity,icon,hide,standing,fc,nil,paints)
 if base then
  local legacy=require(script.Parent.RPChar)
  local move=CFrame.new(0,1.6,0)*base.Head.CFrame:Inverse()
  for _,p in base:GetChildren() do
   if p:IsA("BasePart") and (p.Name=="Head" or p:GetAttribute("Bone")=="Head" or legacy.HEAD[p.Name]) then
    p.CFrame=move*p.CFrame p:SetAttribute("Bone","Head") p.Parent=m
   end
  end
  base:Destroy()
 end
 m.PrimaryPart=m.Torso
 m:SetAttribute("MorphUV",it.number)
 m:SetAttribute("Angel",it.angel==true)
 return m
end
function UV.weapon(it,side,grip,fc,paints)
 local rot=it.reverse and CFrame.Angles(0,0,math.pi) or CFrame.identity
 local cf=CFrame.new(0,grip*Grid.cell,0)*rot*CFrame.new(-(it.x or 0)*Grid.cell,it.handle*Grid.cell,-(it.z or 0)*Grid.cell)
 local m=UV.render(side==-1 and it.second or it.pattern,cf,false,nil,nil,fc,nil,paints)
 m.Name=it.model
 return m
end
-- The quiver icon, the nocked shaft and a flying or lodged shot use the
-- same longitudinal artwork. The equipment has +Z pointing to the nock.
local shaftFaces
function UV.shaft(p,fc)
 if p:FindFirstChild("UV_Top") then return end
 local t=pattern("Flèche impériale")
 if not shaftFaces then
  local strip=t[1][1][6][1]
  local w,h=strip[2],strip[3]
  shaftFaces={}
  for _,side in {"Top","Bottom","Right","Left"} do
   local vertical=side=="Top" or side=="Bottom"
   local reverse=side=="Left" or side=="Bottom"
   local runs={}
   for _,q in strip[4] do
    local x=reverse and h-q[2]-q[4] or q[2]
    runs[#runs+1]=vertical and {0,x,w,q[4],q[5]} or {x,0,q[4],w,q[5]}
   end
   shaftFaces[#shaftFaces+1]={side,vertical and w or h,vertical and h or w,runs}
  end
 end
 local colors=Livery.palette(t,fc)
 for _,f in shaftFaces do surface(p,f,colors) end
end
-- The complete kit is shared by the bag, drop card and finished work.
-- Reorient the banner before baking front-facing texels for the viewport.
-- Return the visible bounds in the camera axes. GetBoundingBox may give a
-- long polearm a rotated box whose Z axis points up, clipping its preview.
function UV.previewBounds(model)
    local low,high
    for _,p in model:GetDescendants() do
        if not p:IsA("BasePart") or p.Transparency>=1 then continue end
        local cf,size=p.CFrame,p.Size
        local half=(cf.RightVector:Abs()*size.X+cf.UpVector:Abs()*size.Y+cf.LookVector:Abs()*size.Z)*.5
        local a,b=cf.Position-half,cf.Position+half
        low=low and low:Min(a) or a
        high=high and high:Max(b) or b
    end
    if not low then return CFrame.identity,Vector3.one end
    return CFrame.new((low+high)*.5),high-low
end

-- Read the native dimensions once so the secondary piece is painted at
-- its actual tile size. Scaling the little coloured parts would shrink the grain.
local spans={}
local function sourceSpan(key,snapshot)
 local sizes=if snapshot then snapshot.spans else spans
 if sizes[key] then return sizes[key] end
 local low,high
 for _,row in pattern(key,snapshot)[1] do
  if row[9] then continue end
  local cf=CFrame.new(table.unpack(row[4]))
  local s=Vector3.new(table.unpack(row[3]))
  local half=(cf.RightVector:Abs()*s.X+cf.UpVector:Abs()*s.Y+cf.LookVector:Abs()*s.Z)*.5
  local a,b=cf.Position-half,cf.Position+half
  low=low and low:Min(a) or a
  high=high and high:Max(b) or b
 end
 sizes[key]=high-low
 return sizes[key]
end
local function upright(it)
 return it.id=="uvLance" and CFrame.Angles(0,-1.055,0)
  or it.reverse and CFrame.Angles(0,0,math.pi) or CFrame.identity
end
-- Workshop blanks show the untinted pattern on every screen. Keep the
-- painted panels at native resolution even on a small anvil or display.
function UV.blank(it)
 if it.kind=="armour" then return UV.armour(it,false,nil,true,false,nil) end
 return UV.render(it.pattern,upright(it),false,false,false,nil)
end
function UV.kit(it,fc,icon,keepArtwork,snapshot)
 local armour=it.kind=="armour"
 local m=UV.render(it.pattern,upright(it),icon,false,armour,fc,armour and it.angel==true,nil,nil,nil,snapshot)
 local extra=it.second or it.guard or it.quiver or it.book
 if not extra then return m end
 local function boundsOf(model)
  if icon or keepArtwork then return UV.previewBounds(model) end
  return model:GetBoundingBox()
 end
 local center,size=boundsOf(m)
 local scale=1
 if not it.paired then
  local bounds=sourceSpan(extra,snapshot)
  -- Keep the shield recognizable beside a short blade in small tiles.
  local h=it.guard and .88 or it.quiver and .57 or .69
  local width=it.guard and .74 or .59
  scale=math.min(1,size.Y*h/bounds.Y,size.Y*width/bounds.X)
 end
 local other=UV.render(extra,CFrame.identity,icon,false,false,fc,nil,nil,nil,scale,snapshot)
 if not icon then
  if keepArtwork then other:ScaleTo(scale) else UV.scale(other,scale) end
 end
 local box,bounds=boundsOf(other)
 local x=center.X-size.X*.5-bounds.X*.5-Grid.cell
 local y=center.Y-(size.Y-bounds.Y)*(it.paired and 0 or .24)
 other:PivotTo(CFrame.new(Vector3.new(x,y,center.Z)-box.Position))
 other.Parent=m
 if it.arrow and icon then
  -- Show the same coloured point as the nocked arrow, even in the small hand tile.
  local arrow=UV.render(it.arrow,CFrame.identity,true,false,false,fc,nil,nil,nil,nil,snapshot)
  local base,span=boundsOf(arrow)
  local beside=Vector3.new(center.X+(size.X+span.X)*.5+.13,center.Y+(size.Y-span.Y)*.13,center.Z)
  arrow:PivotTo(CFrame.new(beside-base.Position))
  arrow.Parent=m
 end
 return m
end
-- Read-only view over the live sheet cache, or over an exporter's isolated
-- copy. Actual equipment and 3D previews continue to use their own paths.
function UV.projectKit(it,fc,read,step)
 local panels={}
 local snapshot={patterns=read and {} or cache,spans=read and {} or spans,
    read=read or readSheet,step=step,panels=panels}
 return UV.kit(it,fc,true,nil,snapshot),panels
end
function UV.icon(it,fc,snapshot)
 return UV.kit(it,fc,true,nil,snapshot)
end
-- Pose only display copies. A slight turn exposes the thickness of the armour
-- while the smaller angle on kits keeps shields and books clear of the blade.
function UV.poseIcon(model,it,tilt)
 local suit=it.kind=="armour"
 local kit=it.second or it.guard or it.quiver or it.book
 local pitch=math.rad(suit and -6 or -12)
 local yaw=math.rad(suit and (it.angel and 0 or 22) or kit and 14 or 17)
 local turn=CFrame.Angles(pitch,0,0)*CFrame.Angles(0,yaw,0)
 if tilt and (it.kind=="weapon" or it.kind=="ranged") then
  local _,size=UV.previewBounds(model)
  if size.Y>size.X*1.72 then turn=CFrame.Angles(0,0,math.rad(35))*turn end
 end
 model:PivotTo(turn*model:GetPivot())
 local box,size=UV.previewBounds(model)
 -- Every suit is drawn at one scale, its body on the middle of the tile and
 -- as much room above as below. Winged suits face forward to show both wings.
 if suit then return CFrame.new(0,box.Y,box.Z),Vector3.new(6.95,6.95,size.Z) end
 return box,size
end
function UV.mannequin(it,cf,fc)
 local model=UV.armour(it,false,nil,true,false,fc)
 if it.angel then for _,p in model:GetChildren() do UV.foldWing(p,true) end end
 local box,size=model:GetBoundingBox()
 model:PivotTo(cf*CFrame.new(0,size.Y*.5,0)*box:ToObjectSpace(model:GetPivot()))
 return model
end
-- Each local rig supplies the same fold angle to its own shoulder straps.
-- The outfit renderer owns the rig and can replace it while the gear stays on.
local mantles=setmetatable({},{__mode="kv"})
function UV.mantleAngle(torso)
 local rig=mantles[torso]
 if rig and rig.links[1].joint.Parent then return rig.angle end
 return 0
end

-- Rotate all panels of the same drape about a common line along the back.
-- A support plane behind both animated boots supplies a hard lower bound.
function UV.drape(char,links)
 local top,back,slope=-math.huge,math.huge,math.huge
 local middle
 for _,link in links do
  if link.part.Name=="Order mantle" and link.part.Parent:GetAttribute("WorkshopUV")=="A16" then middle=link end
  local cf=link.rest
  local edge=cf.Position+cf.YVector*(link.part.Size.Y*.5)
  top=math.max(top,edge.Y+math.abs(cf.XVector.Y)*link.part.Size.X*.5)
  back=math.min(back,edge.Z-math.abs(cf.XVector.Z)*link.part.Size.X*.5)
  slope=math.min(slope,math.atan2(-cf.YVector.Z,cf.YVector.Y))
 end
 local pin=CFrame.new(0,top,back)
 local hem
 if middle then
  -- Side folds begin lower down. Anchor at the centre of the collar,
  -- keeping its clasps on the backplate when the wearer turns.
  local half=middle.part.Size.Y*.5
  pin=CFrame.new(middle.rest*Vector3.new(0,half,0))
  local fold=pin:PointToObjectSpace(middle.rest*Vector3.new(0,-half,0))
  hem={hinge=CFrame.new(fold),angle=0,drag=0}
 end
 for _,link in links do
  link.offset=pin:ToObjectSpace(link.rest)
  if hem and link.part.Name=="Mantle hem" then
   link.below=hem.hinge:ToObjectSpace(link.offset)
  end
 end
 local rig={pin=pin,links=links,slope=math.max(0,slope-.01),angle=0,hem=hem,torso=char.Torso,legs={char["Right Leg"],char["Left Leg"]}}
 mantles[rig.torso]=rig
 return rig
end
function UV.stepDrape(rig,dt)
 local pin=rig.pin
 local frame=rig.torso.CFrame*pin
 local limit=0
 for _,leg in rig.legs do
  local rel=frame:ToObjectSpace(leg.CFrame)
  local function corner(y,z)
   local a=rel.Position+rel.YVector*y+rel.ZVector*z
   local x=rel.XVector*.42
   for side=-1,1,2 do
    local rise=a.Z+side*x.Z+.055
    if rise>0 then limit=math.max(limit,math.atan2(rise,-a.Y-side*x.Y)) end
   end
  end
  -- Include the boot sole and both edges of the greave, even on a reversed stride.
  local upper=pin.Y<0 and -.12 or .96
  corner(-.96,.34) corner(-.96,-.50)
  corner(upper,.34) corner(upper,-.50)
 end
 local required=math.max(0,limit-rig.slope)
 local angle=math.max(required,rig.angle*math.exp(-dt*7))
 local hem=rig.hem
 local bent=false
 if hem then
  local speed=rig.torso.AssemblyLinearVelocity
  local localSpeed=rig.torso.CFrame:VectorToObjectSpace(Vector3.new(speed.X,0,speed.Z))
  local drag=math.clamp((-localSpeed.Z+math.abs(localSpeed.X)*.36)/24,0,1)
  hem.drag+=(drag-hem.drag)*(1-math.exp(-dt*6))
  if math.abs(drag-hem.drag)<.0001 then hem.drag=drag end
  angle=math.max(angle,.235*hem.drag*hem.drag)
  -- A delayed response at the hem keeps weight in the cloth as the
  -- top catches the boots. Neither section is allowed to fold inward.
  local aim=math.clamp(.12*hem.drag+.2*angle,0,.204)
  local curl=hem.angle+(aim-hem.angle)*(1-math.exp(-dt*4.3))
  if math.abs(aim-curl)<.0001 then curl=aim end
  if curl<.0002 then curl=0 end
  bent=curl~=hem.angle
  hem.angle=curl
 end
 if angle<.0002 then angle=0 end
 if angle==rig.angle and not bent then return end
 rig.angle=angle
 local moved=pin*CFrame.Angles(-angle,0,0)
 local tail=hem and moved*hem.hinge*CFrame.Angles(-hem.angle,0,0)
 for _,link in rig.links do
  link.joint.C0=link.below and tail*link.below or moved*link.offset
 end
end
-- Edge, leather, fold, oxidised metal and pin from each workshop set.
-- These are the armour and weapon swatches used on its original UV panels.
local trims={
 uvOathblade="291c21 4a2d28 71432f 858b95 e9b65c",
 uvFalchion="382129 54302a 744030 975638 bb7846", -- A8
 uvHalberd="1f1a2a 452a24 523128 606377 8b92a2", -- A2
 romanGladius="211c28 382129 54302a 855033 c78741", -- A9
 romanHasta="211c28 382129 54302a 855033 c78741", -- A9
 uvAxe="3e2e2f 5a2926 6d3b33 865644 ad7556", -- A6
 uvArbalest="3e2e2f 5a2926 6d3b33 865644 ad7556", -- A6
 uvLance="201b1c 3c2726 4b3129 585965 8f969d", -- A4
 uvAzure="161315 28203a 373048 737d91 ac844c", -- A3
 uvCrimsonSword="1e191a 391f1c 4c2f25 575764 939ca2", -- A5
 uvMidnight="171624 252738 393c52 545973 9ea9b7", -- A11
 uvStar="171624 252738 393c52 545973 9ea9b7", -- A11
 uvBow="2c2023 38282c 574645 986242 bd824d", -- A7
 uvSaber="2c2023 38282c 574645 986242 bd824d", -- A7
 uvGlaive="211c28 102f35 155044 845039 c58a41", -- A10
 uvStaff="211c28 34203e 562e69 855033 c78741", -- A12
 uvDrake="1d1120 342336 45324a 85513c ad7049", -- A14
 uvOracle="091327 10213a 19374d 764127 b57535", -- A15
 seraphSpear="4b2e26 794126 93542c d38638 f2bf58", -- A13
}
local bindings={}
for id,row in trims do
 local palette={}
 for i,hex in string.split(row," ") do palette[i]=Finish.ink(hex) end
 bindings[id]=table.freeze(palette)
end
function UV.binding(it)
 return bindings[it.prototype or it.id] or bindings.uvHalberd
end
function UV.fitting(parent,it,name,base,fit)
 local colors=UV.binding(it)
 local w,h,d=Grid.cells(fit.X),Grid.cells(fit.Y),Grid.cells(fit.Z)
 local function fold(frame,width,edge)
  local p=part(parent,name,Vector3.new(edge and fit.Z or fit.X,fit.Y,.001),frame,colors[1])
  local front,back={},{}
  for y=1,h do
   local row={}
   for x=1,width do
    local rim=x==1 or x==width
    local mid=math.ceil(width/2)
    local c
    if h==1 then c=(not edge and width>=3 and x==mid) and 5 or rim and 1 or 3
    elseif y==h then c=1
    elseif y==1 then c=rim and 1 or 3
    elseif rim then c=x==1 and 2 or 1
    elseif edge then c=2
    elseif y==2 and x==mid then c=5
    elseif h>6 and (y==3 or y==h-1) then c=4
    elseif h>6 and x==2 and y%3==0 then c=3
    elseif h>6 and x==width-1 then c=1
    else c=2 end
    row[x]=tostring(c)
   end
   front[y]=table.concat(row)
   back[y]=string.reverse(front[y])
  end
  UV.panel(p,front,colors,"Front")
  UV.panel(p,back,colors,"Back")
 end
 for side=-1,1,2 do
  fold(base*CFrame.new(0,0,side*fit.Z*.5),w,false)
  fold(base*CFrame.new(side*fit.X*.5,0,0)*CFrame.Angles(0,math.pi/2,0),d,true)
 end
end
return UV