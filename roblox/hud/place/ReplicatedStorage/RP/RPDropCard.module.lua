local Players=game:GetService("Players")
local RP=script.Parent
local Items=require(RP.RPItems)
local Sprites=require(RP.RPItemSprites)
local function preview(frame,it,uid)
 local m=Instance.new("Model",frame)
 local w=require(RP.RPWeapons)
 if it.uv then
  local uv=require(RP.RPWorkshop)
  local model=uv.icon(it,uv.faction(uid and Players:GetPlayerByUserId(uid)))
  model.Parent=m
  require(RP.RPAssembly).display(model,nil,true)
 elseif it.kind=="weapon" then
  w.weapon(m,CFrame.identity,it.model,nil,it.id)
 elseif it.kind=="shield" then
  w.shield(m,CFrame.identity,it.id=="seraphShield" and "seraphShield" or it.id=="romanScutum" and "scutum" or "heater",Color3.fromHex("294596"),Color3.fromHex("e3af46"),"chevron")
 else
  local l=require(RP.RPLooks)
  local spec=l.toChar(l.default(),it.kind=="back" and {back=it.id} or {armour=it})
  spec.itemOnly=it.kind
  require(RP.RPChar).build(m,CFrame.identity,spec)
 end
 local cf,size=m:GetBoundingBox()
 local cam=Instance.new("Camera",frame)
 cam.FieldOfView=30
 cam.CFrame=CFrame.lookAt(cf.Position+Vector3.zAxis*(it.kind=="back" and 1 or -1)*(math.max(size.X,size.Y)*2.12+size.Z*.5),cf.Position)
 frame.CurrentCamera=cam
end
return function(board,owner,it,code,userId,count,fullSet)
 local divine=it.tier>=8
 local pieces=fullSet and divine and Items.divineSets[it.id] or nil
 local span=pieces and 79 or 50
 local tint=Color3.fromHex(it.tier==9 and "EDEDF4" or divine and "ECF7FF" or "EDC77D")
 board.Size=UDim2.new(pieces and .94 or .88,0,0,58)
 board.BackgroundColor3=Color3.fromHex("121215")
 board.BackgroundTransparency=.05 board.BorderSizePixel=0
 if Items.fill[it.tier] then board.BackgroundColor3=Color3.fromHex(Items.fill[it.tier]) board.BackgroundTransparency=0 end
 Instance.new("UISizeConstraint",board).MaxSize=Vector2.new(390,58)
 Instance.new("UICorner",board).CornerRadius=UDim.new(0,12)
 local edge=Instance.new("UIStroke",board) edge.Color=tint edge.Transparency=.33
 local function label(s,y,max,color)
  local l=Instance.new("TextLabel",board)
  l.Position=UDim2.fromOffset(60,y) l.Size=UDim2.new(1,-71-span,0,22)
  l.Font=Enum.Font.BuilderSansBold l.TextScaled=true l.BackgroundTransparency=1
  l.Text=s l.TextColor3=color
  Instance.new("UITextSizeConstraint",l).MaxTextSize=max
 end
 label("@"..owner.."  ·  "..Items.quality[it.tier]:upper(),6,14,tint)
 local amount=type(count)=="number" and count>1 and count%1==0 and count or 1
 board:SetAttribute("CopyCount",amount)
 local title=pieces and (it.name.." set · "..#pieces.." items") or ((amount>1 and ("×"..amount.."  ") or "")..it.name)
 board:SetAttribute("SetSize",pieces and #pieces or 0)
 label(title,29,17,Color3.fromHex("F7F7F8"))
 local face=Instance.new("ImageLabel",board)
 face.Size=UDim2.fromOffset(44,44) face.Position=UDim2.fromOffset(7,7)
 face.BackgroundColor3=Color3.fromHex("27292F")
 Instance.new("UICorner",face).CornerRadius=UDim.new(1,0)
 if userId then
  face.Image="rbxthumb://type=AvatarHeadShot&id="..userId.."&w=150&h=150"
 end
 local player=userId and Players:GetPlayerByUserId(userId)
 local function show(item,x,y,side)
    Sprites.icon(board,item,player,UDim2.new(1,-span-5+x,0,y),UDim2.fromOffset(side,side),function(holder)
        local vp=Instance.new("ViewportFrame",holder)
        vp.Size=UDim2.fromScale(1,1)
        vp.BackgroundTransparency=1 vp.Ambient=Color3.fromHex("ded8d2")
        vp.LightDirection=Vector3.new(.45,-1,.6)
        local ok,err=pcall(preview,vp,item,userId)
        if not ok then warn("Drop preview",err) end
    end)
 end
 if pieces and #pieces==3 then
    show(it,0,4,50)
    show(Items.byId[pieces[2]],51,2,27)
    show(Items.byId[pieces[3]],51,29,27)
 elseif pieces then
    show(it,0,10,39)
    show(Items.byId[pieces[2]],40,10,39)
 else
    show(it,0,4,50)
 end
end