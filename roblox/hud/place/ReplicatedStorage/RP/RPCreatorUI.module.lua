-- Theme and responsive layout for the one-window character editor.
local UI={}
local Blocks=require(script.Parent:WaitForChild("RPBlockUI"))
local hex=Color3.fromHex
local size=UDim2.fromOffset
local F=Enum.Font
local Kit=require(script.Parent:WaitForChild("RPRobloxUI"))
local P={
 background=hex("121215"),panel=hex("1C1D21"),top=hex("121215"),tile=hex("27292F"),
 selected=hex("363841"),edge=hex("363841"),rule=hex("27292F"),ink=hex("F7F7F8"),
 soft=hex("BABBC1"),faint=hex("868891"),gold=hex("F7F7F8"),bright=hex("F7F7F8"),
 lowGold=hex("363841"),deep=hex("121215"),sea=Kit.color.ok,rust=Kit.color.bad,
 active=Kit.color.main,inactive=Kit.color.dim,rose=hex("F7F7F8")
}
UI.colors=P
function UI.set(o,x,y,w,h)
 o.Position=size(math.floor(x+.5),math.floor(y+.5))
 o.Size=size(math.max(1,math.floor(w+.5)),math.max(1,math.floor(h+.5)))
 return o
end
function UI.stroke(o,c,n)
 local l=Instance.new("UIStroke")
 l.Color=c l.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 l.LineJoinMode=Enum.LineJoinMode.Miter
 l.Thickness=n or 1
 l.Parent=o
 return l
end
function UI.shade(o,top,bottom)
 local g=Instance.new("UIGradient")
 g.Rotation=90 g.Color=ColorSequence.new(top,bottom) g.Parent=o
 return g
end
function UI.frame(parent,name,x,y,w,h,c)
 local o=Instance.new("Frame") o.Name=name
 UI.set(o,x,y,w,h)
 o.BorderSizePixel=0
 if c then o.BackgroundColor3=c else o.BackgroundTransparency=1 end
 o.Parent=parent
 return o
end
function UI.text(p,name,txt,x,y,w,h,n,col,_font,align)
 local t=Instance.new("TextLabel")
 t.Name=name UI.set(t,x,y,w,h)
 t.BackgroundTransparency=1 t.Text=txt t.Font=F.Arcade
 t.TextSize=n t.TextColor3=col or P.ink
 t.TextXAlignment=align or Enum.TextXAlignment.Left
 t.TextTruncate=Enum.TextTruncate.AtEnd
 if name:sub(-5)=="Title" and n>=16 then
  t.TextColor3=P.ink
  Blocks.title(t,n>21 and 2 or 1)
 elseif name=="Label" then
  Blocks.title(t,1)
 elseif name=="Slot" then
  UI.fit(t,n,10)
 end
 t.Parent=p
 return t
end
function UI.fit(t,limit,minimum)
 t.TextTruncate=Enum.TextTruncate.None
 t.TextScaled=true
 local bound=Instance.new("UITextSizeConstraint")
 bound.MinTextSize=minimum or 10 bound.MaxTextSize=limit
 bound.Parent=t
 return t
end
local illustrations={die="hudDie",crown="character"}
local controls={tick="check",left="previous",back="undo",sparkle="plus"}
local glyphs={
 crown={"...a....b....a...","...b...aba...b...","b..a...aaa...a..b","abaaa.aaaaa.aaaba","aaabbaaaaaaabbaaa",".acaaabaaabaaaca.",".aaaaaaaaaaaaaaa.","..ddaaaaaaaaadd..","..aaaaaaaaaaaaa..","..babaaabaaabab..","..ddddddddddddd.."},
 die={"aaaaaaaaa","aaaaaaaaa","aa..aaaaa","aa..aaaaa","aaaaaaaaa","aaaaa..aa","aaaaa..aa","aaaaaaaaa","aaaaaaaaa"},
 tick={".......a","......aa",".....aa.","a...aa..","aa.aa...",".aaa....","..a....."},
 back={"...a......","..aa......",".aaaaaaa..","aaaaaaaaa.",".aaaa..aaa","..aa....aa","...a....aa",".......aa.","....aaaa.."},
 left={"....aa","...aa.","..aa..",".aa...","aa....",".aa...","..aa..","...aa.","....aa"},
 sparkle={"...a...","...a...","..aaa..","aaaaaaa","..aaa..","...a...","...a..."}
}
function UI.glyph(p,key,cx,cy,unit,col,flip)
 local data=glyphs[key]
 local w,h=#data[1],#data
 local art=UI.frame(p,"Glyph",cx-w*unit*.5,cy-h*unit*.5,w*unit,h*unit)
 local icon=illustrations[key]
 if icon then
  local side=math.floor(w*unit*(key=="die" and 1.24 or 1.1))
  local image=require(script.Parent.RPGrimoire).image(art,icon,(w*unit-side)*.5,(h*unit-side)*.5,side)
  if image then return art end
 end
 local symbol=controls[key]
 if symbol then
  if flip then symbol=key=="back" and "redo" or "forward" end
  local side=math.max(w,h)*unit*1.14
  local image=require(script.Parent.RPVector).draw(art,symbol,(w*unit-side)*.25,(h*unit-side)*.25,side*.5,col or P.gold)
  if image:IsA("ImageLabel") then return art end
  image:Destroy()
 end
 local inks={a=col or P.gold,b=P.bright,c=P.rose,d=hex("4A4C55")}
 for j,row in data do
  local i=1
  while i<=#row do
   local c=row:sub(i,i)
   local last=i+1
   while last<=#row and row:sub(last,last)==c do last+=1 end
   if inks[c] then UI.frame(art,"P",unit*(flip and (w-last+1) or i-1),(j-1)*unit,(last-i)*unit,unit,inks[c]) end
   i=last
  end
 end
 return art
end
function UI.button(p,name,label,x,y,w,h,action,style,fontSize)
 local b=Instance.new("TextButton")
 b.Name=name b.BorderSizePixel=0 b.AutoButtonColor=false b.Text=""
 UI.set(b,x,y,w,h)
 b:SetAttribute("Illuminated",true)
 Kit.round(b,8)
 local text=UI.text(b,"Label",label,3,0,w-6,h,fontSize or 15,P.ink,F.Arcade,Enum.TextXAlignment.Center)
 UI.fit(text,fontSize or 15,10)
 -- The white outline marks what is chosen.
 local stroke=Kit.line(b,P.gold,1,2)
 stroke.ZIndex=3
 local tab,accent,photo,quiet=style=="nav",style=="primary",style=="portrait",style=="quiet"
 local ribbon
 if tab then
  ribbon=Kit.round(UI.frame(b,"Selection",w*.5-12,h-3,24,2,P.gold),2)
 elseif photo then
  ribbon=Kit.round(UI.frame(b,"Selected",w-23,5,18,18,P.active),9)
  ribbon.ZIndex=4
  UI.glyph(ribbon,"tick",9,9,1.2,P.ink)
 end
 local hot,on,disabled=false,false,false
 local function paint()
  local hover=hot and not disabled
  local rest=accent and (disabled and P.inactive or P.active) or style=="glass" and P.deep or on and not tab and P.selected or P.tile
  b.BackgroundColor3=hover and rest:Lerp(P.ink,.1) or rest
  b.BackgroundTransparency=(quiet or tab) and not hover and 1 or style=="glass" and .14 or 0
  stroke.Transparency=on and not tab and 0 or 1
  if ribbon then ribbon.Visible=on end
  text.TextColor3=(quiet or tab) and not on and not hover and P.soft or P.ink
  text.TextTransparency=disabled and .52 or 0
  b.Selectable=not disabled
 end
 local function toggle(selected,off)
  if on==(not not selected) and disabled==(not not off) then return end
  on=not not selected disabled=not not off
  paint()
 end
 local function enter() hot=true paint() end
 local function leave() hot=false paint() end
 b.MouseEnter:Connect(enter) b.MouseLeave:Connect(leave)
 b.SelectionGained:Connect(enter) b.SelectionLost:Connect(leave)
 b.Activated:Connect(function()
  if not disabled then action() end
 end)
 paint() b.Parent=p
 return b,toggle,text
end
-- Two plain cards: the figure stands on one, the choices lie on the other.
function UI.wardrobe(p,z)
 local pad=z.compact and 3 or 6
 local function sheet(name,x,y,w,h)
  local f=UI.frame(p,name,x,y,w,h,P.panel)
  f:SetAttribute("Illuminated",true)
  Kit.round(f,12)
 end
 sheet("Wardrobe",z.right-pad,z.rightTop-pad,z.width+2*pad,z.height+2*pad)
 sheet("StageCard",z.margin-pad,z.top-pad,z.stageW+(z.tall and 2 or 1)*pad,z.stageH+(z.tall and 1 or 2)*pad)
end
function UI.band(p,w,h,top)
 p.BackgroundTransparency=0
 UI.frame(p,"Rule",0,top and h-1 or 0,w,1,P.rule)
end
function UI.emblem(p,cx,cy,side)
 return UI.glyph(p,"crown",cx,cy,math.max(1,side/24),P.gold)
end
function UI.divider(p,x,h)
 UI.frame(p,"Divider",x,math.floor(h*.3),1,math.floor(h*.40),P.edge)
end

-- The ScreenGui reports usable pixels. Never subtract the device insets twice.
local function mobileLayout(x,y,zoom)
 local tall=x<1.12*y
 -- Fit the full safe rectangle. Scale the controls on larger tablets,
 -- reserving the mirror, navigation and one complete row on small devices.
 local preferred=math.max(1,tall and x/392 or y/460)*zoom
 local s=math.min(math.max(.92,preferred),x/(tall and 280 or 454),y/(tall and 400 or 250))
 local w,h=math.floor(x/s+.0001),math.floor(y/s+.0001)
 local header,footer,margin=46,50,7
 local top=header+margin
 local body=h-header-footer-2*margin
 local stageW=tall and w-margin*2 or math.floor(math.min(w*.39,w-3*margin-264))
 local stageH=tall and math.floor(math.clamp(body*.45,130,body-160)) or body
 local right=tall and margin or stageW+2*margin
 local rightTop=tall and top+stageH+margin or top
 return {mobile=true,size=s,w=w,h=h,tall=tall,compact=true,small=true,header=header,footer=footer,margin=margin,
  top=top,stageW=stageW,stageH=stageH,right=right,rightTop=rightTop,width=w-right-margin,
  height=h-footer-margin-rightTop,navH=39,navGap=5}
end
function UI.layout(x,y,zoom,mobile)
 zoom=math.clamp(tonumber(zoom) or 1,.8,1.25)
 if mobile then return mobileLayout(x,y,zoom) end
 local tall=x<y*.97
 -- Keep design dimensions proportional at high resolutions and ultrawide ratios.
 local preferred=math.max(.92,tall and x/402 or y/666)*zoom
 local s=math.min(preferred,x/(tall and 344 or 624),y/(tall and 508 or 294))
 local w,h=math.floor(x/s+.0001),math.floor(y/s+.0001)
 local compact=h<508 or w<760
 local small=tall or w<800
 local header=compact and 48 or 64
 local footer=compact and 54 or 70
 local margin=compact and 9 or 15
 local top=header+margin
 local body=h-header-footer-2*margin
 local stageW=tall and w-margin*2 or math.floor(math.clamp(w*.401,211,w-394))
 local stageH=tall and math.floor(math.clamp(body*.393,164,body-181)) or body
 local right=tall and margin or stageW+2*margin
 local rightTop=tall and (top+stageH+margin) or top
 local width=w-right-margin
 local height=h-footer-margin-rightTop
 local navigation=compact and 37 or 43
 return {size=s,w=w,h=h,tall=tall,compact=compact,small=small,header=header,footer=footer,margin=margin,top=top,
  stageW=stageW,stageH=stageH,right=right,rightTop=rightTop,width=width,height=height,navH=navigation,navGap=9}
end
return table.freeze(UI)
