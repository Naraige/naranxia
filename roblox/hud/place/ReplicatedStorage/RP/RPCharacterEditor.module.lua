-- Character. One window, one draft, one scrolling list and one private camera.
local RP=script.Parent
local UI=require(RP:WaitForChild("RPCreatorUI"))
local MenuLayout=require(RP:WaitForChild("RPMenuLayout"))
local Fields=require(RP:WaitForChild("RPCreatorFields"))
local Portrait=require(RP:WaitForChild("RPPortrait"))
local Looks=require(RP:WaitForChild("RPLooks"))
local Wardrobe=require(RP:WaitForChild("RPWardrobe"))
local Draft=require(RP:WaitForChild("RPLookDraft"))
local GS=game:GetService("GuiService")
local Input=game:GetService("UserInputService")
local P=UI.colors
local frame,button,label=UI.frame,UI.button,UI.text
local F=Enum.Font
local Editor={}
local focus={Hair=true,Marks=true,Face=true}
local bodyFields={sex=true,skin=true,outfit=true,shirt=true,trim=true,leather=true,stitch=true,hoodDown=true}
local full=UDim2.fromScale(1,1)
local function valid(result)
 return type(result)=="table" and result.ok==true
end
function Editor.mount(host,params)
 local draft=Draft.new(params.profile)
 local rng=Random.new()
 local a={section="Start",near=false,compare=false,equipped=false,busy=false,closed=false}
 local status=""
 local warning=false
 local win,page,sf,preview,dim,header,footer
 local gear,gearKey=params.wearing()
 local notice,toast
 local nav,states={},{}
 local layout,showPage,resize,dispose
 local stamp=0
 local pending=false
 local screen=Instance.new("TextButton")
 screen.Name="Backdrop"
 screen.Size=full
 screen.Text="" screen.AutoButtonColor=false screen.BorderSizePixel=0
 screen.BackgroundColor3=P.background
 screen.Modal=true screen.Selectable=false screen.Active=true
 screen.Parent=host
 local function message(text,err)
  status=text or ""
  warning=err==true
  stamp+=1
  local current=stamp
  if status~="" and not a.busy and not a.confirm then
   task.delay(warning and 6 or 3,function()
    if current==stamp and not a.closed then
     status=""
     if notice then notice.Text="" toast.Visible=false end
    end
   end)
  end
 end
 local function leaveCompare()
  a.confirm=nil
  a.compare=false
  message("")
 end
 local function render()
  if not preview or a.closed then return end
  local data=a.compare and draft.original or draft.look
  local opts=a.equipped and gear or {fc=gear.fc}
  local key=(a.equipped and "gear:" or "base:")..gearKey
  -- A hood can hide the chosen style. Lift it in a close-up only.
  if a.near and not a.equipped and data.outfit=="traveller" and not data.hoodDown then
   data=table.clone(data) data.hoodDown=true
   key..=":portrait"
  end
  local ok,err=pcall(preview.show,preview,data,opts,key,a.near)
  if not ok then
   warn("Character preview",err)
   message("Preview unavailable. Choose another style.",true)
   if a.equipped then
    a.equipped=false
    pcall(preview.show,preview,data,{},"recovery",a.near)
   end
  end
 end
 local function showState()
  if not win or a.closed then return end
  for k,set in nav do set(a.section==k,false) end
  for _,fn in states do fn() end
  toast.Visible=status~=""
  notice.Text=status
  notice.TextColor3=warning and P.rust or P.bright
 end
 local function activeSection(id,move)
  if a.closed or not page then return end
  local changed=id~=a.section
  a.section=id
  if move or changed then
   a.near=not not focus[id]
   if a.confirm then a.confirm=nil message("") end
   if a.equipped and focus[id] then a.equipped=false end
   if (id=="Face" or id=="Marks") and math.abs(preview.angle)>1 then preview.angle=0 end
   if move then page:scroll(page.heads[id]) end
   render()
   if page then page:paint() end
   showState()
  end
  if page then page:updateTiles() end
 end
 function a.jump(id)
  if not page or not page.heads[id] or a.closed or a.busy then return end
  activeSection(id,true)
 end
 local function refresh()
  if not page or a.closed then return end
  if page.shape~=Fields.shape(draft.look) then
   local delta=page:offset()-page.heads[a.section]
   local id=a.section
   page:reflow()
   page:scroll(page.heads[id]+math.max(0,delta))
  end
  page:paint()
  page:updateTiles()
  render()
  showState()
 end
 local function changed()
  leaveCompare()
  a.equipped=false
  refresh()
 end
 function a.edit(key,value)
  if a.closed or a.busy then return end
  draft:set(key,value)
  a.near=not bodyFields[key]
  if a.near and key~="hairStyle" and key~="hair" and key~="streak" and math.abs(preview.angle)>1 then preview.angle=0 end
  changed()
 end
 function a.dyes(index)
  if a.closed or a.busy then return end
  draft:dyes(index)
  a.near=false
  changed()
 end
 function a.preset(i)
  if a.closed or a.busy or not Looks.PRESETS[i] then return end
  draft:replace(Looks.PRESETS[i].look)
  a.near=false
  changed()
 end
 function a.seek(n)
  if not a.closed and not a.busy and draft:seek(n) then changed() end
 end
 function a.shuffle()
  if a.closed or a.busy then return end
  draft:shuffle(rng) a.near=false
  changed()
 end
 function a.reset()
  if a.closed or a.busy then return end
  draft:replace(draft.original)
  a.near=false
  changed()
 end
 function a.load(i)
  if a.closed or a.busy or not draft.slots[i] then return end
  draft:replace(draft.slots[i]) a.near=false
  changed()
  message("Trying look "..i) showState()
 end
 local function request(operation,data)
  a.busy=true
  a.confirm=nil
  message("Saving…") page:paint() showState()
  local ok,result=pcall(params.request,operation,data)
  a.busy=false
  if a.closed then return end
  if not ok or type(result)~="table" then
   result={ok=false,msg="The castle did not answer. Try again."}
  end
  if not valid(result) then
   message(result.msg or "Save failed. Try again.",true)
   page:paint() showState()
   return
  end
  return result
 end
 function a.store(i)
  if a.closed or a.busy or type(i)~="number" or i<1 or i>3 or i%1~=0 then return end
  if a.compare then a.before() return end
  if draft.slots[i] and a.confirm~=i then
   a.confirm=i message("Replace look "..i.."? Press Confirm.")
   refresh()
   return
  end
  local data=table.clone(draft.look)
  local result=request("saveLookSlot",{slot=i,look=data})
  if not result then return end
  local stored=type(result.slots)=="table" and result.slots[tostring(i)]
  draft:store(i,stored or data)
  message("Look "..i.." saved")
  refresh()
 end
 function a.close(force)
  if a.closed or (a.busy and force~=true) then return end
  a.closed=true
  if dispose then dispose() end
  screen:Destroy()
  params.finish()
 end
 function a.apply()
  if a.closed or a.busy then return end
  if a.compare then a.compare=false render() showState() return end
  local result=request(params.profile.look and "editCharacter" or "createCharacter",{look=table.clone(draft.look)})
  if result then a.close() end
 end
 function a.clothing()
  return gear.fc,gearKey,not not (gear.armour or gear.shirt or gear.seraph or gear.ranger)
 end
 function a.worn()
  if a.closed then return end
  gear,gearKey=params.wearing()
  if not Wardrobe.hasGear(gear) then a.equipped=false end
  if page then page:paint() page:updateTiles() end
  render() showState()
 end
 function a.before()
  if a.closed or a.busy then return end
  a.compare=not a.compare
  a.confirm=nil message("")
  refresh()
 end
 function a.gear()
  if a.closed or a.busy or not Wardrobe.hasGear(gear) then return end
  a.equipped=not a.equipped a.near=false
  render() showState()
 end
 function a.zoom()
  if a.closed then return end
  a.near=not a.near
  if a.near and not a.equipped then preview.angle=0 end
  render() showState()
 end
 function a.rotate(delta)
  if not a.closed and preview then preview:turn(delta) end
 end
 local function bind(fn) table.insert(states,fn) end
 local function topBar(z)
  local w,h=z.w,z.header
  local compact=z.compact
  header=frame(win,"Header",0,0,w,h,P.top)
  UI.band(header,w,h,true)
  local dieOnly=z.mobile and w<338
  local cx=dieOnly and 20 or compact and 24 or 36
  UI.emblem(header,cx,h*.5-1,dieOnly and 32 or compact and 38 or 52)
  local bH=z.mobile and math.max(36,z.tap+1) or compact and 34 or 39
  local last=w-z.margin-3
  local top=(h-bH)*.5-1
  local iconOnly=w<560
  local shuffleW=dieOnly and bH or iconOnly and 84 or compact and 110 or 126
  local shuffle,sOn,sText=button(header,"Shuffle",dieOnly and "" or "Shuffle",last-shuffleW,top,shuffleW,bH,a.shuffle,"tile",compact and 14 or 16)
  if dieOnly then
   UI.glyph(shuffle,"die",shuffleW/2,bH/2,2,P.gold)
  else
   UI.glyph(shuffle,"die",iconOnly and 14 or 22,bH/2,iconOnly and 1.3 or 1.7,P.gold)
   UI.set(sText,iconOnly and 22 or 33,0,shuffleW-(iconOnly and 26 or 42),bH)
  end
  last-=shuffleW+(compact and 5 or 9)
  local undoWidth=iconOnly and bH or compact and 69 or 82
  for i,name in {"Redo","Undo"} do
   local delta=i==1 and 1 or -1
   local b,toggle,txt=button(header,name,iconOnly and "" or name,last-undoWidth,top,undoWidth,bH,function() a.seek(delta) end,"quiet",compact and 14 or 15)
   local glyph=UI.glyph(b,"back",iconOnly and undoWidth/2 or 14,bH/2,1.58,P.soft,i==1)
   if not iconOnly then UI.set(txt,24,0,undoWidth-24,bH) end
   bind(function()
    local disabled=a.busy or not draft.history[draft.index+delta]
    toggle(false,disabled)
    for _,part in glyph:GetChildren() do
     if part:IsA("ImageLabel") then part.ImageTransparency=disabled and .64 or 0
     else part.BackgroundTransparency=disabled and .64 or 0 end
    end
   end)
   last-=undoWidth+(compact and 5 or 8)
  end
  local x=dieOnly and 37 or compact and 46 or 67
  local start=compact and 134 or 184
  local titleEnd=w>720 and start-8 or last-2
  local title=label(header,"Title","Looks",x,0,math.min(128,titleEnd-x),h,compact and 22 or 30,P.bright,F.Arcade)
  UI.fit(title,compact and 22 or 30,15)
  if w>720 then
   UI.divider(header,start,h)
   label(header,"Player",params.displayName or "",start+14,0,last-start-32,h-1,compact and 14 or 16,P.soft)
  end
  bind(function() sOn(false,a.busy) end)
 end
 local function bottomBar(z)
  local w,h=z.w,z.footer
  footer=frame(win,"Footer",0,z.h-h,w,h,P.top)
  UI.band(footer,w,h,false)
  local bw=math.min(z.compact and 144 or 181,w*.36)
  local cw=math.min(z.compact and 100 or 124,w*.255)
  local x=w-z.margin-bw-3
  local bh=z.compact and math.max(39,z.tap+1) or 46
  local y=(h-bh)*.5
  local apply,toggle,txt=button(footer,"Apply","Apply look",x,y,bw,bh,a.apply,"primary",z.compact and 16 or 18)
  local cancel,dis=button(footer,"Cancel","Cancel",x-cw-9,y,cw,bh,function() a.close() end,"tile",z.compact and 15 or 16)
  local resetW=math.min(x-cw-2*z.margin-19,z.compact and 81 or 104)
  local reset,lock=button(footer,"Reset","Revert",z.margin,y,resetW,bh,a.reset,"quiet",z.compact and 15 or 16)
  local info
  if w>723 then
   local left=z.margin+resetW+16
   UI.divider(footer,left-8,h)
   info=label(footer,"Hint","",left+7,0,x-cw-left-30,h,14,P.soft)
  end
  local noticeW=math.min(480,z.stageW-16)
  -- Feedback sits inside the preview and never covers a choice or action.
  local noticeTop=z.stageH>340 and z.top+z.stageH-107 or z.top+z.stageH*.56
  if z.mobile then noticeTop=z.top+(z.stageH-41)*.5 end
  toast=frame(win,"Feedback",z.margin+(z.stageW-noticeW)*.5,noticeTop,noticeW,41,P.deep,7)
  toast.ZIndex=10
  UI.stroke(toast,P.edge,1)
  notice=label(toast,"Status","",8,0,noticeW-16,41,15,P.bright,F.Arcade,Enum.TextXAlignment.Center)
  notice.TextTruncate=Enum.TextTruncate.None notice.TextWrapped=true UI.fit(notice,15,11)
  bind(function()
   toggle(false,a.busy) dis(false,a.busy) lock(false,a.busy or not draft:changed())
   txt.Text=a.busy and "Saving…" or a.compare and "Back to edits" or "Apply look"
   if info then
    info.Text=a.compare and "Showing the original look" or a.equipped and "Preview with current gear" or
     draft:changed() and "Changes ready to apply" or "Drag the preview to turn"
   end
  end)
 end
 local function stage(z,angle)
  local width,height=z.stageW,z.stageH
  local holder=frame(win,"Mirror",z.margin,z.top,width,height)
  holder.ClipsDescendants=true
  local barH=z.mobile and math.max(36,z.tap+1) or z.compact and 32 or 36
  local top=barH>36 and 4 or math.max(6,math.min(13,height*.034))
  -- On narrow mirrors the camera stops above the controls. Wider mirrors
  -- keep the full height and place both groups out by the corners.
  local strip=z.mobile and width<232
  if strip then top=math.min(top,6) end
  local viewH=strip and height-46 or height
  local view=strip and frame(holder,"View",0,0,width,viewH) or holder
  preview=Portrait.new(view)
  local scene=view:FindFirstChild("CharacterPreview")
  if scene then
   scene.Ambient=Color3.fromHex("AEBADA")
   scene.LightColor=Color3.fromHex("F7F7F8")
   scene.LightDirection=Vector3.new(.58,-.54,.8)
  end
  preview.angle=angle
  local bw=math.min((width-20)*.5,z.compact and 86 or 104)
  if z.mobile then bw=math.min(70,math.floor((width-2*top-60)*.5)) end
  local compare,on,cText=button(holder,"Compare","Before",top,top,bw,barH,a.before,"glass",z.compact and 13 or 15)
  local eq,gOn,gText=button(holder,"Equipped","Gear",width-top-bw,top,bw,barH,a.gear,"glass",z.compact and 13 or 15)
  compare.ZIndex=3 eq.ZIndex=3
  local compact=height<338
  local bw0=compact and 35 or 44
  local centerW=compact and 78 or 110
  local sideY=compact and (height-barH)*.5 or height-barH-top
  local lx=compact and top or (width-centerW)*.5-bw0-6
  local modeX=(width-centerW)*.5
  local rx=width-lx-bw0
  if z.mobile then
   bw0=barH
   centerW=strip and 64 or 70
   sideY=height-barH-top
   modeX=strip and (width-centerW)*.5 or top
   rx=width-top-bw0
   lx=strip and top or rx-bw0-6
  end
  for i,id in {"TurnLeft","TurnRight"} do
   local dir=i==1 and -1 or 1
   local b=button(holder,id,"",i==1 and lx or rx,sideY,bw0,barH,function() a.rotate(dir*.6) end,"glass")
   UI.glyph(b,"left",bw0*.5,barH*.5,1.7,P.bright,i==2)
   b.ZIndex=3
  end
  local mode,faceOn,faceText=button(holder,"Framing","Face",modeX,height-barH-top,centerW,barH,a.zoom,"glass",z.compact and 13 or 15)
  mode.ZIndex=3
  bind(function()
   compare.Visible=draft:changed()
   cText.Text=a.compare and "After" or "Before"
   on(a.compare,a.busy)
   eq.Visible=Wardrobe.hasGear(gear)
   gText.Text=a.equipped and "No gear" or z.mobile and bw<62 and "Gear" or "With gear"
   gOn(a.equipped,a.busy)
   faceText.Text=a.near and "Full body" or "Face"
   faceOn(a.near,false)
  end)
 end
 -- Width changes can move options into a different row. Restore a fraction
 -- of the active section rather than a stale pixel offset past its end.
 local function sectionSpan(section)
  local head=page.heads[section]
  local edge=page.height
  for _,at in page.heads do if at>head then edge=math.min(edge,at) end end
  return math.max(1,edge-head-12)
 end
 showPage=function(section,fraction)
  if page then page:destroy() end
  page=Fields.build(sf,draft,a,dim.width,dim.height-dim.navH-dim.navGap,dim.mobile,dim.tap)
  page:paint()
  local this=page
  local to=page.heads[section]+fraction*sectionSpan(section)
  page:scroll(to)
  task.defer(function()
   if a.closed or page~=this then return end
   if to>0 then page:scroll(to) end
   page:updateTiles()
  end)
 end
 local function choices(z,section,fraction)
  local x,y,w=z.right,z.rightTop,z.width
  local n=#Fields.sections
  local interval=w/n
  local first
  local inset=z.mobile and 1 or 2
  local navHeight=z.mobile and math.max(z.navH-3,z.tap) or z.navH-5
  local navTop=y+math.floor((z.navH-navHeight)*.5)
  for i,row in Fields.sections do
   local id=row[1]
   local b,toggle=button(win,"Section_"..id,row[2],x+interval*(i-1)+inset,navTop,interval-2*inset,navHeight,function() a.jump(id) end,"nav",z.compact and 14 or 16)
   if not first or id==section then first=b end
   nav[id]=toggle
  end
  local rule=frame(win,"NavigationRule",x,y+z.navH+2,w,1,P.lowGold)
  UI.shade(rule,Color3.new(1,1,1),P.edge).Rotation=0
  sf=Instance.new("ScrollingFrame")
  sf.Name="Options" sf.ScrollingDirection=Enum.ScrollingDirection.Y
  sf.BackgroundTransparency=1 sf.BorderSizePixel=0
  sf.ElasticBehavior=Enum.ElasticBehavior.Never
  sf.ScrollBarThickness=z.compact and 3 or 5 sf.ScrollBarImageColor3=P.faint
  sf.Selectable=false sf.Active=true
  UI.set(sf,x,y+z.navH+z.navGap,w,z.height-z.navH-z.navGap)
  sf.Parent=win
  showPage(section,fraction)
  local scroller=sf
  scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
   if sf~=scroller or not page or a.closed or not scroller.Parent then return end
   activeSection(page:section(),false)
  end)
  if Input.PreferredInput==Enum.PreferredInput.Gamepad and params.gamepad then
   GS.SelectedObject=first
  end
 end
 local prior=GS.SelectedObject
 local watches={}
 local function clear()
  if page then page:destroy() page=nil end
  if win then win:Destroy() win=nil end
  states={} nav={}
 end
 dispose=function()
  for _,c in watches do c:Disconnect() end
  if params.gamepad and GS.SelectedObject and GS.SelectedObject:IsDescendantOf(screen) then
   GS.SelectedObject=prior and prior.Parent and prior.Visible and prior or nil
  end
  clear()
 end
 local last
 layout=function()
  if a.closed then return end
  local s=host.AbsoluteSize
  if math.min(s.X,s.Y)<100 then return end
  local zoom=params.scale and params.scale() or 1
  local preferred=Input.PreferredInput
  local mobile=MenuLayout.mobile(s.X,s.Y,preferred==Enum.PreferredInput.Touch)
  local key=string.format("%dx%d@%0.2f/%s",s.X,s.Y,zoom,tostring(mobile))
  if key==last then
   if preferred==Enum.PreferredInput.Gamepad and params.gamepad and win and
    (not GS.SelectedObject or not GS.SelectedObject:IsDescendantOf(win)) then
    GS.SelectedObject=win:FindFirstChild("Section_"..a.section)
   end
   return
  end
  last=key
  local section=a.section
  local fraction=page and math.clamp((page:offset()-page.heads[section])/sectionSpan(section),0,1) or 0
  local angle=preview and preview.angle or -.21
  clear()
  dim=UI.layout(s.X,s.Y,zoom,mobile)
  -- Take extra hit area from existing padding on short landscape phones.
  dim.tap=mobile and not dim.tall and math.clamp(math.ceil(34/dim.size),34,39) or 0
  local z=dim
  win=frame(screen,"Editor",0,0,z.w,z.h,P.background)
  win.AnchorPoint=Vector2.one*.5
  win.Position=UDim2.fromScale(.5,.5)
  win.SelectionGroup=true
  local scale=Instance.new("UIScale") scale.Scale=z.size scale.Parent=win

  UI.wardrobe(win,z)
  topBar(z)
  stage(z,angle)
  choices(z,section,fraction)
  bottomBar(z)
  render()
  showState()
 end
 resize=function()
  if pending or a.closed then return end
  pending=true
  task.defer(function()
   pending=false
   local ok,err=pcall(layout)
   if not ok then warn("Editor layout",err) a.close(true) end
  end)
 end
 a.resize=resize
 table.insert(watches,host:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
 table.insert(watches,Input:GetPropertyChangedSignal("PreferredInput"):Connect(resize))
 table.insert(watches,host.Destroying:Connect(function() a.close(true) end))
 local ok,err=pcall(layout)
 if not ok then dispose() screen:Destroy() error(err) end
 return a
end
return table.freeze(Editor)
