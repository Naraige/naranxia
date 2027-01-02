-- One scrolling document. The navigation buttons point to offsets in this list.
local RP=script.Parent
local UI=require(RP:WaitForChild("RPCreatorUI"))
local L=require(RP:WaitForChild("RPLooks"))
local Portrait=require(RP:WaitForChild("RPPortrait"))
local stitches=require(RP:WaitForChild("RPChar")).EMBROIDERY
local P=UI.colors
local F=Enum.Font
local right=Enum.TextXAlignment.Right
local frame,button,label=UI.frame,UI.button,UI.text
local Fields={}
Fields.sections={{"Start","Looks"},{"Hair","Hair"},{"Face","Face"},{"Marks","Marks"},{"Outfit","Outfit"},{"Saved","Saved"}}
local skin=table.clone(L.SKIN)
table.sort(skin,function(a,b) return tonumber(a,16)>tonumber(b,16) end)
local hairstyles={"comet","ringlets","doublebun","undercut"}
local views={braid=2.69,ponytail=-2.18,bun=2.21,knot=.67,hawk=.8,cascade=2.5,comet=-.64,sidebraid=.4,twins=.09,tonsure=2.75}
local function priority(rows)
 local out={}
 for _,id in hairstyles do for _,row in rows do if row[1]==id then table.insert(out,row) end end end
 for _,row in rows do if not table.find(hairstyles,row[1]) then table.insert(out,row) end end
 return out
end
local function shape(look)
 return table.concat({look.sex,tostring(look.otherEye~=nil),tostring(look.beard~="none"),
  tostring(look.outfit=="traveller"),tostring(look.hairStyle=="bald")},"/")
end
Fields.shape=shape
function Fields.build(sf,draft,a,width,windowHeight,mobile,minTap)
 local tap=minTap or 0
 local compact=width<480
 local tiny=width<377
 local y=0
 local left=compact and 4 or 9
 local w=width-2*left-8
 local gap=(compact and 6 or 8)-math.max(0,tap-37)
 local chipH=math.max(compact and 37 or 39,tap)
 local mergedFace=tap>32 and windowHeight<114
 local short=mobile and windowHeight<142
 local titleSize=short and 16 or compact and 19 or 22
 local titleH=short and 24 or 32
 local sectionH=short and 28 or 40
 local function columns(count,minWidth)
  if not mobile then return count end
  return math.clamp(math.floor((w+gap)/(minWidth+gap)),1,count)
 end
 local function cardHeight(h)
  return mobile and math.min(h,windowHeight-sectionH-4) or h
 end
 local page={heads={},tiles={},bindings={},ranges={},height=0,stale=false,shape=shape(draft.look)}
 local canvas=frame(sf,"Choices",0,0,width-6,1)
 page.canvas=canvas
 local block
 local function optional(id,test,fn)
  local base,top=canvas,y
  local root=frame(base,id,0,y,width-6,1)
  block=root
  canvas=root y=0
  fn()
  root.Size=UDim2.fromOffset(width-6,y)
  table.insert(page.ranges,{root=root,top=top,height=y,show=test})
  y+=top
  canvas=base block=nil
 end
 local function bind(fn) table.insert(page.bindings,fn) end
 local function choose(key,value)
  a.edit(key,value)
 end
 local function section(id,txt,hint)
  if y>0 then
   y+=6
   frame(canvas,"Rule",left,y,w,1,P.rule)
   y+=13
  end
  page.heads[id]=y
  -- A single heading keeps the eye controls and first swatch row together.
  if id=="Face" and mergedFace then return end
  label(canvas,id.."Title",txt,left,y,w,titleH,titleSize,P.ink,F.BuilderSansBold)
  local note
  if hint and (w>465 or #hint<=13) then
   note=label(canvas,id.."Hint",hint,left+math.floor(w*.47),y+1,w*.53,titleH-2,compact and 12 or 14,P.faint,F.BuilderSansMedium,right)
  end
  y+=sectionH
  return note
 end
 local function legend(txt,helper,callback)
  local taller=helper and tap>32
  local titleSize=compact and 15 or 16
  local title=label(canvas,"Title",txt,left,y,helper and w-120 or w,taller and tap or 28,titleSize,P.soft,F.BuilderSansBold)
  if helper then UI.fit(title,titleSize,11) end
  local b,toggle,t
  if helper then
   local h=math.max(32,tap)
   b,toggle,t=button(canvas,"Reset"..txt,helper,left+w-116,taller and y or y-3,116,h,callback,"quiet",14)
   UI.set(t,0,0,115,h)
   t.TextXAlignment=right
  end
  y+=taller and tap+4 or 34
  return toggle,t,title
 end
 local function tileArea(btn,iLeft,iy,tw,th,kind,factory,angle,whole)
  local host=frame(btn,"Model",iLeft,iy,tw,th)
  host.ClipsDescendants=true
  local rec={p=host,kind=kind,look=factory,angle=angle,full=whole,block=block}
  table.insert(page.tiles,rec)
  return rec
 end
 local function each(list,cols,h,fn)
  local cell=(w+gap)/cols
  for i,item in list do
   local j=(i-1)%cols
   local x=math.floor(j*cell)
   local edge=math.floor((j+1)*cell)-gap
   local dy=math.floor((i-1)/cols)*(h+gap)
   fn(item,left+x,y+dy,edge-x,h,i)
  end
  y+=math.ceil(#list/cols)*(h+gap)+10
 end
 local function choices(key,rows,cols,h)
  if key=="stitch" then cols=columns(cols,86) end
  each(rows,cols,h or chipH,function(row,x,top,cw,ch)
   local id=row[1]
   local b,toggle,txt=button(canvas,key.."_"..id,row[2],x,top,cw,ch,function() choose(key,id) end,"tile",compact and 14 or 15)
   if key=="stitch" and stitches[id] then
    -- The motif is the same six-by-five grid woven into the actual shirt.
    local art=stitches[id]
    for j,line in art do
     for i=1,6 do if line:sub(i,i)=="1" then frame(b,"Thread",9+(i-1)*2,math.floor(ch*.5)-5+(j-1)*2,2,2,P.gold) end end
    end
    UI.set(txt,23,0,cw-27,ch)
   end
   bind(function(look) toggle(look[key]==id and (key~="mark" or look.paint~=nil)) end)
  end)
 end
 local function switches(rows)
  each(rows,#rows,chipH,function(row,x,top,cw,ch)
   local id=row[1]
   local b,toggle,txt=button(canvas,id,row[2],x,top,cw,ch,function() choose(id,not draft.look[id]) end,"tile",compact and 14 or 15)
   UI.set(txt,21,0,cw-27,ch)
   local dot=frame(b,"State",9,ch*.5-5,10,10,P.edge,6)
   bind(function(look)
    toggle(look[id])
    dot.BackgroundColor3=look[id] and P.gold or P.faint
   end)
  end)
 end
 local function colours(key,list,cols)
  local space=gap
  cols=columns(cols,math.max(36,tap))
  local pitch=(w+space)/cols
  local h=math.max(tap,math.floor(math.clamp(pitch-space,27,compact and 37 or 38)))
  for i,code in list do
   local j=(i-1)%cols
   local x=math.floor(j*pitch)
   local tileW=math.floor((j+1)*pitch)-space-x
   local b=Instance.new("TextButton")
   b.Name=key.."_"..code b.AutoButtonColor=false b.Text=""
   b.BorderSizePixel=0 b.BackgroundColor3=Color3.fromHex(code)
   UI.set(b,left+x,y+math.floor((i-1)/cols)*(h+space),tileW,h)
   local border=UI.stroke(b,P.edge,1)
   local dot=frame(b,"Selected",tileW*.5-10,h*.5-10,20,20,P.deep,12)
   dot:SetAttribute("Illuminated",true)
   Instance.new("UICorner",dot).CornerRadius=UDim.new(.5,0)
   UI.glyph(dot,"tick",10,10,1.55,P.gold)
   b.Activated:Connect(function() choose(key,code) end)
   local selected,hot,painted=false,false,false
   local function update()
    border.Thickness=selected and 3 or hot and 2 or 1
    border.Color=selected and P.gold or hot and P.soft or P.edge
    border.Transparency=selected and 0 or hot and .05 or .24
    dot.Visible=selected
   end
   b.MouseEnter:Connect(function() hot=true update() end)
   b.MouseLeave:Connect(function() hot=false update() end)
   bind(function(look)
    local on=look[key]==code and (key~="shirt" or look.dyed)
    if selected==on and painted then return end
    painted=true
    selected=on update()
   end)
   b.Parent=canvas
  end
  y+=math.ceil(#list/cols)*(h+space)+11
 end
 local function palette(title,key,list,cols,reset)
  local toggle,text=legend(title,reset,function() choose(key,nil) end)
  if text then bind(function(look)
   local active=(key=="shirt" and not look.dyed) or look[key]==nil
   text.TextColor3=active and P.gold or P.soft
   text.Text=active and "✓ "..reset or reset
  end) end
  colours(key,list,cols)
 end
 local function portraits(key,rows,cols,h)
  cols=columns(cols,key=="outfit" and 100 or 70)
  each(rows,cols,cardHeight(h),function(row,x,top,cw,ch)
   local id=row[1]
   local b,toggle,txt=button(canvas,key.."_"..id,row[2],x,top,cw,ch,function() choose(key,id) end,"portrait",compact and 13 or 14)
   UI.set(txt,3,ch-24,cw-6,21)
   local outfit=key=="outfit"
   tileArea(b,3,4,cw-6,ch-29,key,function(look)
    local l=table.clone(look)
    l[key]=id
    if outfit then
     if not l.dyed then l.shirt=L.OUTFIT[id].shirt end
    elseif key=="hairStyle" then
     l.beard="none"
    end
    return l
   end,outfit and -.3 or key=="beard" and -.075 or views[id] or -.27,outfit)
   bind(function(look) toggle(look[key]==id) end)
  end)
 end
 section("Start","Quick looks","Choose a preset")
 each(L.PRESETS,4,cardHeight(compact and 112 or math.clamp(math.floor(w*.246),128,170)),function(row,x,top,cw,ch,i)
  local look=L.clean(row.look,{})
  local b,toggle,txt=button(canvas,"Preset_"..i,row.name,x,top,cw,ch,function() a.preset(i) end,"portrait",compact and 14 or 16)
  local caption=short and 17 or 22
  UI.set(txt,3,ch-caption-1,cw-6,caption)
  tileArea(b,3,1,cw-6,ch-caption-1,"preset",function() return look end,-.3,true)
  bind(function() toggle(draft:matches(look)) end)
 end)
 legend("Body")
 choices("sex",L.SEX,2)
 palette("Skin tone","skin",skin,9)
 section("Hair","Hair",#L.HAIRSTYLE.." cuts")
 portraits("hairStyle",priority(L.HAIRSTYLE),tiny and 4 or compact and 5 or 6,compact and 78 or 87)
 palette("Hair colour","hair",L.HAIR,8)
 optional("Streak",function(l) return l.hairStyle~="bald" end,function() palette("Streak","streak",L.HAIR,8,"No streak") end)
 section("Face","Face")
 local _,eyeSwitch,eyeTitle=legend("Eye colour","Two colours",function()
  if draft.look.otherEye then choose("otherEye",nil)
  else choose("otherEye",draft.look.eyes=="d4ab59" and "43b2aa" or "d4ab59") end
 end)
 colours("eyes",L.EYES,8)
 bind(function(look)
  eyeSwitch.Text=look.otherEye and "Match eyes" or "Two colours"
  if mergedFace then
   eyeTitle.Text=look.otherEye and "Face · First eye" or "Face · Eyes"
  else
   eyeTitle.Text=look.otherEye and "First eye" or "Eye colour"
  end
 end)
 optional("IrisTwo",function(l) return l.otherEye~=nil end,function()
  palette("Second eye","otherEye",L.EYES,8)
 end)
 legend("Expression") choices("expression",L.EXPRESSIONS,4)
 legend("Brows") choices("brows",L.BROWS,4)
 optional("Lips",function(l) return l.sex=="female" end,function()
  legend("Lips") choices("lips",L.LIPS,4)
 end)
 optional("Beards",function(l) return l.sex=="male" end,function()
  legend("Facial hair")
  portraits("beard",L.BEARD,compact and 4 or 5,compact and 77 or 85)
 end)
 optional("BeardDye",function(l) return l.sex=="male" and l.beard~="none" end,function()
  palette("Beard colour","beardCol",L.HAIR,8,"Match hair")
 end)
 legend("Earrings") choices("jewels",L.JEWELS,compact and 3 or 6)
 section("Marks","Details")
 switches({{"freckles","Freckles"},{"scar","Scar"},{"blush","Blush"}})
 legend("Face detail") choices("detail",L.DETAILS,4)
 legend("War paint") choices("mark",L.MARKS,4)
 palette("Paint colour","paint",L.PAINT,9,"No paint")
 local clothesHint=section("Outfit","Outfit","Clothing")
 bind(function()
  local _,_,covered=a.clothing()
  clothesHint.Text=covered and (compact and "Under gear" or "Gear can cover clothing") or compact and "Clothing" or "Personal clothing"
 end)
 local fits={}
 for _,id in L.OUTFIT_ORDER do table.insert(fits,{id,L.OUTFIT[id].name}) end
 for _,id in L.LEGACY_OUTFITS do
  if L.canWear(id,draft.owned) then table.insert(fits,{id,L.OUTFIT[id].name}) end
 end
 portraits("outfit",fits,(compact or #fits==6) and 3 or 4,compact and 108 or 128)
 optional("Hood",function(l) return l.outfit=="traveller" end,function() switches({{"hoodDown","Hood down"}}) end)
 local _,clearText=legend("Dye sets","Clear dyes",function() a.dyes(nil) end)
 bind(function(l)
  clearText.TextColor3=(l.dyed or l.trim or l.leather) and P.soft or P.faint
 end)
 each(draft.palettes,compact and 3 or 6,48,function(p,x,top,cw,ch,i)
  local b,toggle,txt=button(canvas,"Dye_"..i,p.name,x,top,cw,ch,function() a.dyes(i) end,"tile",14)
  local start=math.floor(cw*.12)
  local swatch=math.floor((cw-2*start)/3)
  for k=1,3 do
   frame(b,"Colour"..k,math.floor((cw-swatch*3)*.5)+(k-1)*swatch,8,swatch,12,Color3.fromHex(p[k]))
  end
  UI.set(txt,2,22,cw-4,22)
  bind(function(l) toggle(l.dyed and l.shirt==p[1] and l.trim==p[2] and l.leather==p[3]) end)
 end)
 palette("Fabric","shirt",L.SHIRT,8,"Original")
 palette("Trim","trim",L.TRIM,8,"Automatic")
 palette("Boots & belt","leather",L.LEATHER,8,"Automatic")
 legend("Embroidery") choices("stitch",L.STITCH,compact and 3 or 6)
 section("Saved","Saved looks","3 slots")
 local function slotsTip()
  local noteH=mobile and w<310 and 55 or compact and 39 or 36
  local note=label(canvas,"SlotsTip","Try a look before applying it. Saving a slot keeps a separate copy.",left,y,w,noteH,compact and 14 or 15,P.soft)
  note.TextWrapped=true note.TextTruncate=Enum.TextTruncate.None
  y+=noteH+(compact and 12 or 11)
 end
 if not mobile then slotsTip() end
 for i=1,3 do
  local stacked=mobile and w<370
  local ch=stacked and 72 or compact and 70 or 88
  if mobile then ch=math.min(ch,windowHeight-sectionH-2) end
  local bg=frame(canvas,"LookSlot"..i,left,y,w,ch,P.top,8)
  local side=compact and 52 or 73
  if mobile then side=math.min(side,ch-12) end
  local view=frame(bg,"SavedPortrait",7,(ch-side)*.5,side,side,P.tile,6)
  UI.glyph(view,"sparkle",side*.5,side*.5,2,P.edge)
  local digits=label(bg,"Slot","Look "..i,side+16,9,108,ch*.5-5,compact and 15 or 18,P.ink,F.BuilderSansBold)
  local bw=math.floor(math.min(123,w*.229))
  local tryW=math.floor(bw*.77)
  local start=w-bw-tryW-gap-10
  local desc=label(bg,"Clothing","",side+16,ch*.5,start-side-19,ch*.5-9,compact and 13 or 15,P.soft)
  local buttonY=(ch-chipH)/2
  if stacked then
   -- Keep full outfit names and the replacement confirmation readable.
   start=side+16
   buttonY=math.max(23,ch-chipH-6)
   local span=w-start-10
   bw=math.floor(span*.55)
   tryW=span-gap-bw
   UI.set(digits,start,1,52,21)
   UI.set(desc,start+54,1,span-54,21)
   desc.TextXAlignment=right
  else
   UI.set(digits,side+16,mobile and 5 or 9,start-side-19,ch*.5-5)
  end
  if mobile then UI.fit(desc,compact and 13 or 15,10) end
  local try,avail=button(bg,"Load_"..i,"Try",start,buttonY,tryW,chipH,function() a.load(i) end,"tile",15)
  local save,mark,st=button(bg,"Save_"..i,"Save",w-bw-10,buttonY,bw,chipH,function() a.store(i) end,"tile",compact and 13 or 15)
  tileArea(view,0,0,side,side,"slot",function() return draft.slots[i] end,-.14,false)
  bind(function()
   local slot=draft.slots[i]
   desc.Text=slot and L.OUTFIT[slot.outfit].name or "Empty"
   st.Text=a.compare and "Back" or a.confirm==i and "Confirm" or slot and "Replace" or "Save"
   avail(false,not slot or a.busy) mark(a.confirm==i,a.busy)
   view.Glyph.Visible=not slot
  end)
  y+=ch+gap
 end
 if mobile then slotsTip() end

 -- Scroll positions are read in rendered pixels, including any user interface scale.
 local original=table.clone(page.heads)
 local rows={}
 for _,o in canvas:GetChildren() do
  table.insert(rows,{obj=o,x=o.Position.X.Offset,y=o.Position.Y.Offset})
 end
 local function shift(top)
  local d=0
  for _,q in page.ranges do
   if q.top<top and not q.root.Visible then d+=q.height end
  end
  return top-d
 end
 function page:reflow()
  local data=draft.look
  self.shape=shape(data)
  for _,q in self.ranges do q.root.Visible=q.show(data) end
  for _,r in rows do
   local y0=shift(r.y)
   if r.obj.Position.Y.Offset~=y0 then r.obj.Position=UDim2.fromOffset(r.x,y0) end
  end
  for k,top in original do self.heads[k]=shift(top) end
  self.height=math.max(shift(y)+10,self.heads.Saved+windowHeight)
  canvas.Size=UDim2.fromOffset(width-6,self.height)
  sf.CanvasSize=UDim2.fromOffset(0,self.height)
 end
 page:reflow()
 local function zoom()
  local s=sf.AbsoluteCanvasSize.Y/page.height
  return s>0 and s or 1
 end
 function page:offset()
  return sf.CanvasPosition.Y/zoom()
 end
 function page:scroll(to)
  sf.CanvasPosition=Vector2.new(0,math.max(0,math.floor(to*zoom()+.5)))
 end
 function page:section()
  local section="Start"
  local at=self:offset()+10
  for _,row in Fields.sections do if at>=self.heads[row[1]] then section=row[1] end end
  return section
 end
 function page:paint()
  for _,fn in self.bindings do fn(draft.look) end
 end
 -- Thumbnails are generated only near the visible rows. A stale page cannot
 -- attach images after a resize. Yield between small batches on slower devices.
 local busy=false
 function page:updateTiles()
  if busy or self.stale then return end
  busy=true
  task.defer(function()
   local budget=os.clock()
   repeat
    if self.stale or not canvas.Parent then break end
    local low=sf.AbsolutePosition.Y
    local high=low+sf.AbsoluteSize.Y
    local changed=false
    local here=draft.look
    local fc,gearKey=a.clothing()
    local headKey=table.concat({here.hair,here.streak or "",here.skin,here.sex,here.eyes,here.otherEye or "",
     here.brows,here.lips,here.jewels,here.expression,here.detail,here.mark,here.paint or "",
     tostring(here.freckles),tostring(here.blush),tostring(here.scar),
     here.trim or L.OUTFIT[here.outfit].trim,here.dyed and here.shirt or ""},"-")
    for _,r in self.tiles do
     local y0=r.p.AbsolutePosition.Y
     local y1=y0+r.p.AbsoluteSize.Y
     if (r.block and not r.block.Visible) or y1<low-150 or y0>high+150 then
      if r.view and r.kind~="preset" then r.view:Destroy() r.view=nil end
      continue
     end
     if y1<low-12 or y0>high+12 then continue end
     local candidate=r.look(here)
     if not candidate then continue end
     local cache=r.kind=="hairStyle" and headKey or
        r.kind=="preset" and "preset" or r.kind=="slot" and candidate or here
     if r.view and r.key==cache and (r.kind~="outfit" or r.gear==gearKey) then continue end
     if r.view then r.view:Destroy() r.view=nil end
     local ok,v=pcall(Portrait.thumb,r.p,candidate,r.angle,r.full,r.kind=="outfit" and fc or nil)
     r.gear=gearKey
     if ok then r.view=v r.key=cache
     else warn("Portrait unavailable",v) r.view=frame(r.p,"Empty",0,0,1,1) r.key=cache end
     changed=true
     if os.clock()-budget>.007 then
      task.wait()
      budget=os.clock()
      break
     end
    end
   until not changed
   busy=false
  end)
 end
 function page:destroy()
  self.stale=true
  canvas:Destroy()
 end
 return page
end
return table.freeze(Fields)
