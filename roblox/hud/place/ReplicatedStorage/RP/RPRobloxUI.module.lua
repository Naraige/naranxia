-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- The look of the default Roblox menu, shared by every Naranxia screen: dark
-- see-through rounded panels, white line icons, Builder Sans, one blue button.
local UI={}
local hex=Color3.fromHex
local C=table.freeze({
    page=hex("121215"), card=hex("1C1D21"), raised=hex("27292F"), press=hex("363841"),
    line=hex("D0D9FB"), text=hex("F7F7F8"), soft=hex("BABBC1"), faint=hex("868891"),
    main=hex("335FFF"), over=hex("4D74FF"), dim=hex("26335F"),
    good=hex("1BFC6B"), half=hex("FAEB00"), low=hex("FF1C00"), alert=hex("E2434E"),
    -- the same green and red, softened for words
    ok=hex("5FE096"), bad=hex("FF8A92"), stop=hex("C9353F"),
})
UI.color=C
UI.glass=.14 -- transparency of a panel over the game
UI.hair=.85  -- transparency of a thin line
UI.medium=Font.fromEnum(Enum.Font.BuilderSansMedium)
UI.bold=Font.fromEnum(Enum.Font.BuilderSansBold)

function UI.round(o,r)
    local c=o:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
    c.CornerRadius=typeof(r)=="UDim" and r or UDim.new(0,r)
    c.Parent=o
    return o
end
function UI.line(o,color,transparency,thickness)
    local s=Instance.new("UIStroke")
    s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    s.BorderStrokePosition=Enum.BorderStrokePosition.Inner
    s.Color=color or C.line
    s.Transparency=transparency or UI.hair
    s.Thickness=thickness or 1
    s.Parent=o
    return s
end
function UI.panel(parent,name,x,y,w,h,r,color,transparency)
    local f=Instance.new("Frame")
    f.Name=name
    f.BorderSizePixel=0
    f.BackgroundColor3=color or C.page
    f.BackgroundTransparency=transparency or UI.glass
    f.Position=UDim2.fromOffset(x,y)
    f.Size=UDim2.fromOffset(w,h)
    f:SetAttribute("Illuminated",true)
    if r then UI.round(f,r) end
    f.Parent=parent
    return f
end
function UI.label(parent,name,text,x,y,w,h,size,color,bold,align)
    local t=Instance.new("TextLabel")
    t.Name=name
    t.BackgroundTransparency=1
    t.Position=UDim2.fromOffset(x,y)
    t.Size=UDim2.fromOffset(w,h)
    t.FontFace=bold and UI.bold or UI.medium
    t.TextColor3=color or C.text
    t.TextSize=size
    t.TextScaled=true
    t.TextXAlignment=align or Enum.TextXAlignment.Left
    t.Text=text
    local cap=Instance.new("UITextSizeConstraint")
    cap.MaxTextSize=size
    cap.MinTextSize=math.min(8,size)
    cap.Parent=t
    t.Parent=parent
    return t
end
-- The colours of Roblox's own health bar.
function UI.health(q)
    if q>=.8 then return C.good end
    if q>=.5 then return C.half:Lerp(C.good,(q-.5)/.3) end
    return C.low:Lerp(C.half,math.clamp((q-.1)/.4,0,1))
end
-- A key, drawn like those of Leave [L] and Respawn [R].
function UI.key(parent,key,x,y,side)
    local f=UI.panel(parent,"Key",x,y,side,side,math.max(2,side*.16),C.page,1)
    UI.line(f,C.text,.12,math.max(1,side*.08))
    local t=UI.label(f,"Letter",key,0,0,side,side,math.round(side*.6),C.text,true,Enum.TextXAlignment.Center)
    t.Size=UDim2.fromScale(1,1)
    return f
end
-- The small caption that shows while the mouse or the gamepad is on a button.
function UI.tip(button,text,side)
    local f=UI.panel(button,"Tip",0,0,0,30,8,C.page,.04)
    f.AutomaticSize=Enum.AutomaticSize.X
    f.AnchorPoint=Vector2.new(side=="left" and 1 or side=="top" and .5 or 0,side=="top" and 1 or .5)
    f.Position=side=="left" and UDim2.new(0,-14,.5,0) or side=="top" and UDim2.new(.5,0,0,-12) or UDim2.new(1,14,.5,0)
    f.Visible=false
    f.ZIndex=30
    local t=Instance.new("TextLabel")
    t.Name="Caption"
    t.BackgroundTransparency=1
    t.AutomaticSize=Enum.AutomaticSize.X
    t.Size=UDim2.new(0,0,1,0)
    t.FontFace=UI.medium
    t.TextSize=15
    t.TextColor3=C.text
    t.Text=text
    local pad=Instance.new("UIPadding")
    pad.PaddingLeft=UDim.new(0,11)
    pad.PaddingRight=UDim.new(0,11)
    pad.Parent=t
    t.Parent=f
    return f
end

-- Mouse on a button. A menu hides the HUD without a MouseLeave, so the state
-- also ends when the screen that carries the button goes away.
function UI.hover(b,fn)
    local on=false
    local function set(v)
        if on==v then return end
        on=v
        fn(v)
    end
    b.MouseEnter:Connect(function() set(true) end)
    b.MouseLeave:Connect(function() set(false) end)
    task.defer(function()
        local gui=b:FindFirstAncestorWhichIsA("ScreenGui")
        if not gui then return end
        local link=gui:GetPropertyChangedSignal("Enabled"):Connect(function() if not gui.Enabled then set(false) end end)
        b.Destroying:Once(function() link:Disconnect() end)
    end)
end
-- The states of a plain button: lighter under the mouse, darker while it is
-- held, a white line for the gamepad. Call the result with another colour to
-- change the button itself.
function UI.states(b,rest,over)
    local white,black=Color3.new(1,1,1),Color3.new()
    local line=UI.line(b,C.text,1,2)
    line.Name="Focus"
    line.ZIndex=5
    local lit,chosen=false,false
    local function paint()
        b.BackgroundColor3=(lit or chosen) and (over or rest:Lerp(white,.1)) or rest
        line.Transparency=chosen and game:GetService("UserInputService").PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
    end
    b.AutoButtonColor=false
    UI.hover(b,function(v) lit=v paint() end)
    b.SelectionGained:Connect(function() chosen=true paint() end)
    b.SelectionLost:Connect(function() chosen=false paint() end)
    b.MouseButton1Down:Connect(function() if b.Active and b.Interactable then b.BackgroundColor3=rest:Lerp(black,.18) end end)
    b.MouseButton1Up:Connect(paint)
    paint()
    return function(color,hovered)
        rest,over=color,hovered
        paint()
    end
end

-- ===== icons =====
-- The pictures of the HUD are ours: 24 by 24 units, one line of 1.7, round
-- ends. Each can be a line, full (switched on) or "off" (struck through).
-- The menus also use the icon font of Roblox, whose text is the name of the
-- icon; it is not documented, so a name it does not know falls back to ours.
local FAMILY="rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"
local regular=Font.new(FAMILY,Enum.FontWeight.Regular)
local filled=Font.new(FAMILY,Enum.FontWeight.Bold)
UI.iconFamily=FAMILY
local glyphs={
    hudLikes="thumb-up",hudSprint="person-running",swift="person-running",
    hudSword="sword",drawSword="sword",blade="sword",weapon="sword",melee="sword",
    menu="three-bars-horizontal",home="house",bag="backpack",codex="book-open",setBook="book-open",study="book-open",
    character="person",trade="two-arrows-left-right",season="circle-star",award="circle-star",founder="circle-star",
    settings="gear",pass="calendar",daily="calendar",quests="calendar",dailyLuck="calendar",
    rapid="lightning-bolt",speed="lightning-bolt",shop="building-store",merchant="building-store",
    ranking="trophy",rank="trophy",community="gift-box",gift="gift-box",
    star="star",merit="star",bonus="star",relic="diamond",trinket="diamond",quality="diamond",
    close="x",check="check",stamp="check",tick="check",returnArrow="arrow-large-left",previous="chevron-large-left",
    forward="chevron-large-right",fold="chevron-large-down",padlock="lock-closed",vault="lock-closed",
    eye="eye",speaker="speaker",talk="speech-bubble-align-center",clock="clock",
    friends="two-people",people="two-people",faction="flag",Gamepad="controller",shirt="shirt",heat="flame",info="circle-i",
    pause="pause-large",search="magnifying-glass",minus="minus-small",plus="plus-large",upgrades="circle-arrow-up",
}
local function ring(x,y,r)
    return ("M%g %ga%g %g 0 1 1 %g 0a%g %g 0 1 1 %g 0z"):format(x-r,y,r,r,2*r,r,r,-2*r)
end
local RING=ring(12,12,8.7)
local HELM="M5 10.6a7 7 0 0 1 14 0V16.2l-3.3 4.3H8.3L5 16.2z"
local SUIT="M8.3 3.6 3.7 5.9l1.2 5.7 1.9-.6v8.3c0 .7.5 1.2 1.2 1.2h8c.7 0 1.2-.5 1.2-1.2V11l1.9.6 1.2-5.7-4.6-2.3c-.5 1.8-1.9 2.8-3.7 2.8s-3.2-1-3.7-2.8z"
local KEEP="M3.5 20.5v-15h2.2v2.2h2.1V5.5H10v5.2h4V5.5h2.2v2.2h2.1V5.5h2.2v15z"
local CUBE="M7.4 3.8h9.2a3.6 3.6 0 0 1 3.6 3.6v9.2a3.6 3.6 0 0 1 -3.6 3.6H7.4a3.6 3.6 0 0 1 -3.6 -3.6V7.4a3.6 3.6 0 0 1 3.6 -3.6z"
local LEAF="M6.3 17.7C2.9 10.3 8.6 4.1 19.9 4.1c0 11.3-6.2 17-13.6 13.6z"
local CROWN="M4.9 15.4 3.4 7.2l4.9 3.2L12 5.2l3.7 5.2 4.9-3.2-1.5 8.2z"
local HEART="M12 20.3c-.4 0-8.7-4.9-8.7-11A4.8 4.8 0 0 1 12 6.3a4.8 4.8 0 0 1 8.7 3c0 6.1-8.3 11-8.7 11z"
local MOON="M20 14.3A8.4 8.4 0 0 1 9.7 4 8.4 8.4 0 1 0 20 14.3z"
local PIN="M12 21c-.3 0-7-5.4-7-11a7 7 0 0 1 14 0c0 5.6-6.7 11-7 11z"
local PIPS={{8.3,8.3,1.35},{15.7,8.3,1.35},{12,12,1.35},{8.3,15.7,1.35},{15.7,15.7,1.35}}
local GRIN="M9 9.1v1.5M15 9.1v1.5M7.9 14.1c.9 1.5 2.3 2.3 4.1 2.3s3.2-.8 4.1-2.3"
local REGAL="M8.3 15V9.7l2.2 1.7L12 8.7l1.5 2.7 2.2-1.7V15z"
local SHIELD="M12 3.4 5 6v5.6c0 4.3 2.9 7.4 7 9 4.1-1.6 7-4.7 7-9V6z"
-- line, dots: the plain icon. solid: a filled part of it, with its own edge.
-- fill, extra: the full icon. cut, holes, hollow: what is taken out of it.
local drawings={
    castle={line=KEEP.."M9.7 20.5v-3.2a2.3 2.3 0 0 1 4.6 0v3.2",fill=KEEP,hollow="M9.7 21.8v-4.5a2.3 2.3 0 0 1 4.6 0v4.5z"},
    smile={line=RING..GRIN,fill=RING,cut=GRIN},
    helm={line=HELM.."M12 3.6V8M5 11.9h5.2v4.3M19 11.9h-5.2v4.3",fill=HELM,cut="M12 2V8M7.6 11.9h2.6v4.3M16.4 11.9h-2.6v4.3"},
    suit={line=SUIT.."M6.8 10.9 12 14.1l5.2-3.2M6.8 17.1h10.4",fill=SUIT,cut="M5.5 10.1 12 14.1l6.5-4M5.5 17.1h13"},
    rise={line="M12 20V4.6M5.4 11.2 12 4.6l6.6 6.6"},
    die={line=CUBE,dots=PIPS,fill=CUBE,holes=PIPS},
    auto={line="M19.9 10.4A8.1 8.1 0 0 0 5.7 6.9L3.9 8.8M3.9 4.3v4.5h4.5M4.1 13.6a8.1 8.1 0 0 0 14.2 3.5l1.8-1.9M20.1 19.7v-4.5h-4.5",
        solid="M10.7 10h2.6a1.1 1.1 0 0 1 1.1 1.1v2.6a1.1 1.1 0 0 1 -1.1 1.1h-2.6a1.1 1.1 0 0 1 -1.1 -1.1v-2.6a1.1 1.1 0 0 1 1.1 -1.1z",edge=.3},
    sync={line="M19.9 10.4A8.1 8.1 0 0 0 5.7 6.9L3.9 8.8M3.9 4.3v4.5h4.5M4.1 13.6a8.1 8.1 0 0 0 14.2 3.5l1.8-1.9M20.1 19.7v-4.5h-4.5"},
    leaf={line=LEAF.."M3.9 20.1 13.7 10.3",fill=LEAF,extra="M3.9 20.1 7 17",cut="M6.3 17.7 13.7 10.3"},
    crown={line=CROWN.."M5.1 19h13.8",fill=CROWN,extra="M5.1 19h13.8"},
    coin={line=RING,solid=REGAL,edge=.5,fill=RING,hollow=REGAL},
    heart={line=HEART,fill=HEART},
    moon={line=MOON,fill=MOON},
    sun={line=ring(12,12,3.8).."M12 3v1.6M12 19.4V21M3 12h1.6M19.4 12H21M5.6 5.6l1.2 1.2M17.2 17.2l1.2 1.2M5.6 18.4l1.2-1.2M17.2 6.8l1.2-1.2"},
    pin={line=PIN..ring(12,10,2.4),fill=PIN},
    bank={line="M3.5 9.2 12 4l8.5 5.2zM5.8 9.2v8M10 9.2v8M14 9.2v8M18.2 9.2v8M3.5 20.2h17M4.8 17.2h14.4"},
    anvil={line="M7.8 6h12.4c0 3.2-2.3 5.2-5.7 5.6v2.3c0 1.6 1 2.7 2.7 3.1v2.7H7.6V17c1.7-.4 2.7-1.5 2.7-3.1v-2C6.8 11.6 4.4 10 3.4 7.7h4.4z"},
    gavel={line="M9.5 7.3 13.3 3.5M17 15l3.8-3.8M14.3 4.5l5.5 5.5M10.5 6.3l5.5 5.5M12.3 12 4.3 20M3.8 20.4h8.5"},
    cup={line="M4.5 9.5h12v5.2a4.5 4.5 0 0 1 -4.5 4.5H9a4.5 4.5 0 0 1 -4.5 -4.5zM16.5 11h1.3a2.5 2.5 0 0 1 0 5h-1.5M8 3.6c-.8 1 .8 1.8 0 2.9M12.8 3.6c-.8 1 .8 1.8 0 2.9"},
    bottle={line="M9.8 3.6h4.4M10.3 3.6v4.2c0 1-3.3 1.9-3.3 4.7v6.3c0 .9.7 1.6 1.6 1.6h6.8c.9 0 1.6-.7 1.6-1.6v-6.3c0-2.8-3.3-3.7-3.3-4.7V3.6M7 13.4h10M7 17.3h10"},
    hammer={line="M4.3 9.7 9.7 4.3c2.9-.9 5.7-.3 7.7 1.7l-3.1 3.1 1.3 1.3-4.3 4.3L10 13.4l-1.3-.4zM12.9 12.9 20.3 20.3"},
    potion={line="M9.5 3.6h5M10.3 3.6v5.2l-5 8.3c-1 1.7.1 3.3 1.9 3.3h9.6c1.8 0 2.9-1.6 1.9-3.3l-5-8.3V3.6M7.3 14.2h9.4"},
    replay={line="M4.3 4.3v4.6h4.6M4.7 8.7A8.3 8.3 0 1 1 3.8 13"},
    shield={line=SHIELD,fill=SHIELD},
    hourglass={line="M6.3 3.6h11.4M6.3 20.4h11.4M7.5 3.6v3.1c0 2.4 4.5 3.9 4.5 5.3s-4.5 2.9-4.5 5.3v3.1M16.5 3.6v3.1c0 2.4-4.5 3.9-4.5 5.3s4.5 2.9 4.5 5.3v3.1"},
    skull={line="M8.6 20.3v-2.7C6 16.6 4.2 14.3 4.2 11.4 4.2 7 7.7 3.7 12 3.7s7.8 3.3 7.8 7.7c0 2.9-1.8 5.2-4.4 6.2v2.7zM12 20.3v-2",dots={{9,11.6,1.5},{15,11.6,1.5}}},
    bulb={line="M9.4 17.3c0-2.4-3.4-3.4-3.4-7.5a6 6 0 0 1 12 0c0 4.1-3.4 5.1-3.4 7.5zM9.8 20.4h4.4"},
}
local mine={
    hudMenu="castle",face="smile",hudSmile="smile",emotes="smile",hudHelm="helm",helmet="helm",visor="helm",armourer="helm",
    hudPlate="suit",cuirass="suit",armour="suit",hudRise="rise",hudDie="die",rolls="die",hudLeaf="leaf",clover="leaf",luck="leaf",
    hudCrown="crown",royalClock="crown",throne="crown",thanks="heart",night="moon",day="sun",dawn="sun",divine="sun",sunburst="sun",
    income="coin",fusion="anvil",auction="gavel",spicedTea="cup",tonic="cup",
    appleCider="bottle",cider="bottle",job="hammer",blacksmith="hammer",alchemy="potion",boosts="potion",water="potion",
    glass="hourglass",tempo="hourglass",
}
-- The six faces of the die of the HUD, die1 to die6.
do
    local a,b,m,r=8.3,15.7,12,1.35
    local spots={{{m,m}},{{a,a},{b,b}},{{a,a},{m,m},{b,b}},{{a,a},{b,a},{a,b},{b,b}},{{a,a},{b,a},{m,m},{a,b},{b,b}},
        {{a,a-.4},{a,m},{a,b+.4},{b,a-.4},{b,m},{b,b+.4}}}
    for n,list in spots do
        local dots={}
        for i,p in list do dots[i]={p[1],p[2],r} end
        drawings["die"..n]={line=CUBE,dots=dots}
    end
end
-- RPVector lends its stroke drawings here (weapons, maps and small marks).
UI.strokes={}

local function trace(d)
    local paths,line={},nil
    local x,y,sx,sy,px,py=0,0,0,0,nil,nil
    local at,op=1,nil
    local function num()
        local v,stop=d:match("^[%s,]*(%-?%d*%.?%d+)()",at)
        at=stop
        return tonumber(v)
    end
    local function push(a,b) table.insert(line,a) table.insert(line,b) end
    local function cubic(x1,y1,x2,y2,x3,y3)
        local n=8
        for i=1,n do
            local t=i/n
            local u=1-t
            push(u^3*x+3*u*u*t*x1+3*u*t*t*x2+t^3*x3,u^3*y+3*u*u*t*y1+3*u*t*t*y2+t^3*y3)
        end
        px,py=x2,y2
        x,y=x3,y3
    end
    local function arc(rx,ry,large,sweep,ex,ey)
        local hx,hy=(x-ex)/2,(y-ey)/2
        local k=hx*hx/(rx*rx)+hy*hy/(ry*ry)
        if k>1 then k=math.sqrt(k) rx*=k ry*=k end
        local q=(rx*rx*ry*ry-rx*rx*hy*hy-ry*ry*hx*hx)/(rx*rx*hy*hy+ry*ry*hx*hx)
        q=(large==sweep and -1 or 1)*math.sqrt(math.max(0,q))
        local cx,cy=q*rx*hy/ry,-q*ry*hx/rx
        local a=math.atan2((hy-cy)/ry,(hx-cx)/rx)
        local turn=math.atan2((-hy-cy)/ry,(-hx-cx)/rx)-a
        if sweep==1 and turn<0 then turn+=2*math.pi elseif sweep==0 and turn>0 then turn-=2*math.pi end
        local mx,my=cx+(x+ex)/2,cy+(y+ey)/2
        local n=math.max(2,math.ceil(math.abs(turn)/.19))
        for i=1,n do push(mx+rx*math.cos(a+turn*i/n),my+ry*math.sin(a+turn*i/n)) end
        x,y=ex,ey
    end
    while true do
        local letter,stop=d:match("^[%s,]*(%a)()",at)
        if letter then op,at=letter,stop elseif not d:match("^[%s,]*[%-%.%d]",at) then break end
        local low=op:lower()
        local ox,oy=op==low and x or 0,op==low and y or 0
        if low=="z" then
            push(sx,sy)
            x,y=sx,sy
            px=nil
        elseif low=="m" then
            x,y=num()+ox,num()+oy
            sx,sy=x,y
            line={x,y}
            table.insert(paths,line)
            op=op==low and "l" or "L"
            px=nil
        elseif low=="l" then x,y=num()+ox,num()+oy push(x,y) px=nil
        elseif low=="h" then x=num()+ox push(x,y) px=nil
        elseif low=="v" then y=num()+oy push(x,y) px=nil
        elseif low=="c" then cubic(num()+ox,num()+oy,num()+ox,num()+oy,num()+ox,num()+oy)
        elseif low=="s" then
            local a,b=px and 2*x-px or x,px and 2*y-py or y
            cubic(a,b,num()+ox,num()+oy,num()+ox,num()+oy)
        elseif low=="a" then
            local rx,ry=num(),num()
            num()
            local large,sweep=num(),num()
            arc(rx,ry,large,sweep,num()+ox,num()+oy)
            px=nil
        else break end
    end
    return paths
end

local HALF=.85 -- half the width of a line, in units of the 24 x 24 square
local function ink(out,n,paths,dots,half)
    local k=n/24
    local function segment(ax,ay,bx,by,r)
        local dx,dy=bx-ax,by-ay
        local len=math.max(1e-6,dx*dx+dy*dy)
        local reach=r+.8/k
        for py=math.max(0,math.floor((math.min(ay,by)-reach)*k)),math.min(n-1,math.ceil((math.max(ay,by)+reach)*k)) do
            for px=math.max(0,math.floor((math.min(ax,bx)-reach)*k)),math.min(n-1,math.ceil((math.max(ax,bx)+reach)*k)) do
                local u,v=(px+.5)/k-ax,(py+.5)/k-ay
                local t=math.clamp((u*dx+v*dy)/len,0,1)
                local du,dv=u-dx*t,v-dy*t
                local a=(r-math.sqrt(du*du+dv*dv))*k+.5
                if a>0 then
                    a=math.min(255,math.round(a*255))
                    local i=py*n+px
                    if a>buffer.readu8(out,i) then buffer.writeu8(out,i,a) end
                end
            end
        end
    end
    for _,p in paths or {} do
        for i=1,#p-3,2 do segment(p[i],p[i+1],p[i+2],p[i+3],half or HALF) end
    end
    for _,d in dots or {} do segment(d[1],d[2],d[1],d[2],d[3]) end
end
local function flood(out,n,paths)
    local cuts={}
    for _,p in paths do
        for y=0,n-1 do
            table.clear(cuts)
            local at=(y+.5)*24/n
            local j=#p-1
            for i=1,#p,2 do
                local x1,y1,x2,y2=p[j],p[j+1],p[i],p[i+1]
                if (y1>at)~=(y2>at) then table.insert(cuts,x1+(at-y1)*(x2-x1)/(y2-y1)) end
                j=i
            end
            table.sort(cuts)
            for i=1,#cuts-1,2 do
                for x=math.max(0,math.round(cuts[i]*n/24)),math.min(n-1,math.round(cuts[i+1]*n/24)-1) do buffer.writeu8(out,y*n+x,255) end
            end
        end
    end
end
-- The older stroke lists: {x,y,x,y,...} is a line, {x,y,r} a ring.
local function legacy(list)
    local paths={}
    for _,l in list do
        if #l==3 then
            if l[3]<1 then
                table.insert(paths,{l[1],l[2],l[1]+.01,l[2]})
            else
                local ring={}
                for i=0,32 do
                    table.insert(ring,l[1]+l[3]*math.cos(i*math.pi/16))
                    table.insert(ring,l[2]+l[3]*math.sin(i*math.pi/16))
                end
                table.insert(paths,ring)
            end
        else table.insert(paths,l) end
    end
    return paths
end
local STRIKE={{3,3,21,21}}
local GAP={{4.5,2.1,21.9,19.5}}
-- The traced paths of an icon, kept for every size it is asked in.
local shapes={}
local function shape(id)
    id=mine[id] or id
    local s=shapes[id]
    if s then return s end
    local d=drawings[id]
    if d then
        s={dots=d.dots,holes=d.holes,edge=d.edge}
        for _,key in {"line","solid","fill","extra","cut","hollow"} do s[key]=d[key] and trace(d[key]) end
    else
        local list=UI.strokes[id] or UI.strokes[(id:gsub("^badge_",""))]
        s={line=list and legacy(list) or trace("M6 6h12v12H6z")}
    end
    shapes[id]=s
    return s
end
local cache={}
local function picture(id,state,n)
    local key=id.."/"..tostring(state).."/"..n
    if cache[key]~=nil then return cache[key] or nil end
    local ok,content=pcall(function()
        local image=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(n,n)})
        if not image then return end
        local s=shape(id)
        local body,hole=buffer.create(n*n),nil
        if state==true and s.fill then
            flood(body,n,s.fill)
            ink(body,n,s.fill)
            if s.extra then ink(body,n,s.extra) end
            if s.cut or s.holes or s.hollow then
                hole=buffer.create(n*n)
                if s.hollow then flood(hole,n,s.hollow) ink(hole,n,s.hollow,nil,s.edge) end
                ink(hole,n,s.cut,s.holes)
            end
        else
            ink(body,n,s.line,s.dots)
            if s.solid then flood(body,n,s.solid) ink(body,n,s.solid,nil,s.edge) end
            if state=="off" then
                hole=buffer.create(n*n)
                ink(hole,n,GAP,nil,1.3)
            end
        end
        if hole then
            for i=0,n*n-1 do buffer.writeu8(body,i,math.floor(buffer.readu8(body,i)*(255-buffer.readu8(hole,i))/255)) end
            if state=="off" then ink(body,n,STRIKE) end
        end
        local out=buffer.create(n*n*4)
        for i=0,n*n-1 do buffer.writeu32(out,i*4,0xFFFFFF+16777216*buffer.readu8(body,i)) end
        image:WritePixelsBuffer(Vector2.zero,image.Size,out)
        return Content.fromObject(image)
    end)
    cache[key]=ok and content or false
    return cache[key] or nil
end
-- Without image memory the same lines are laid down as thin frames.
local function bars(root,id,state)
    local s=shape(id)
    local parts={}
    local function one(ax,ay,bx,by,r)
        local dx,dy=bx-ax,by-ay
        local f=Instance.new("Frame")
        f.Name="Stroke"
        f.BorderSizePixel=0
        f.BackgroundColor3=root.ImageColor3
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromScale((ax+bx)/48,(ay+by)/48)
        f.Size=UDim2.fromScale((math.sqrt(dx*dx+dy*dy)+2*r)/24,2*r/24)
        f.Rotation=math.deg(math.atan2(dy,dx))
        f.ZIndex=root.ZIndex
        Instance.new("UICorner",f).CornerRadius=UDim.new(1,0)
        f.Parent=root
        table.insert(parts,f)
    end
    for _,list in {s.line,s.solid or {},state=="off" and STRIKE or {}} do
        for _,p in list do for i=1,#p-3,2 do one(p[i],p[i+1],p[i+2],p[i+3],HALF) end end
    end
    for _,d in s.dots or {} do one(d[1],d[2],d[1],d[2],d[3]) end
    root:GetPropertyChangedSignal("ImageColor3"):Connect(function() for _,f in parts do f.BackgroundColor3=root.ImageColor3 end end)
    root:GetPropertyChangedSignal("ImageTransparency"):Connect(function() for _,f in parts do f.BackgroundTransparency=root.ImageTransparency end end)
    root:GetPropertyChangedSignal("ZIndex"):Connect(function() for _,f in parts do f.ZIndex=root.ZIndex end end)
end
-- Painted at twice its real size on the screen, which keeps the lines sharp.
-- That size is only known once the icon is in its place.
local function paint(root,id,state,size)
    task.defer(function()
        if not root.Parent then return end
        local side=root.AbsoluteSize.X
        local n=2*math.clamp(math.round(side>1 and side or size),12,110)
        local content=picture(id,state,n)
        if content then root.ImageContent=content else bars(root,id,state) end
    end)
end

local known=true
local live=setmetatable({},{__mode="k"})
task.spawn(function()
    local ok,size=pcall(function()
        local q=Instance.new("GetTextBoundsParams")
        q.Text="three-bars-horizontal"
        q.Font=regular
        q.Size=32
        q.Width=4000
        return game:GetService("TextService"):GetTextBoundsAsync(q)
    end)
    if not ok or (size.X>0 and size.X<60) then return end
    known=false
    for root,info in live do
        if root.Parent then
            root.Glyph:Destroy()
            paint(root,info[1],info[2],info[3])
        end
    end
end)

-- x, y and size in pixels of the parent. state: nil for the line, true for the
-- full icon, "off" for the icon struck through. The root is always an
-- ImageLabel: callers tint or fade it without knowing where the picture is from.
function UI.icon(parent,id,x,y,size,color,state)
    local root=Instance.new("ImageLabel")
    root.Name="Icon_"..id
    root.BackgroundTransparency=1
    root.BorderSizePixel=0
    root.Image=""
    root.ImageColor3=color or C.text
    root.Position=UDim2.fromOffset(x,y)
    root.Size=UDim2.fromOffset(size,size)
    local glyph=glyphs[id]
    if glyph and known then
        local t=Instance.new("TextLabel")
        t.Name="Glyph"
        t.BackgroundTransparency=1
        t.Size=UDim2.fromScale(1,1)
        t.FontFace=state==true and filled or regular
        t.Text=glyph
        t.AutoLocalize=false
        t.TextScaled=true
        t.TextColor3=root.ImageColor3
        t.Parent=root
        root:GetPropertyChangedSignal("ImageColor3"):Connect(function() t.TextColor3=root.ImageColor3 end)
        root:GetPropertyChangedSignal("ImageTransparency"):Connect(function() t.TextTransparency=root.ImageTransparency end)
        root:GetPropertyChangedSignal("ZIndex"):Connect(function() t.ZIndex=root.ZIndex end)
        live[root]={id,state,size}
        root.Parent=parent
        if state=="off" then UI.slash(root) end
    else
        root.Parent=parent
        paint(root,id,state,size)
    end
    return root
end
-- Struck through, as the menu does for a microphone that is off.
function UI.slash(icon,under)
    for i,w in {3.4,1.6} do
        local f=Instance.new("Frame")
        f.Name=i==1 and "Gap" or "HiddenStrike"
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromScale(i==1 and .54 or .5,i==1 and .46 or .5)
        f.Size=UDim2.fromScale(1.06,w/24)
        f.Rotation=45
        f.BorderSizePixel=0
        f.BackgroundColor3=i==1 and (under or C.page) or C.text
        f.ZIndex=icon.ZIndex+i
        if i==2 then Instance.new("UICorner",f).CornerRadius=UDim.new(1,0) end
        f.Parent=icon
    end
end
return UI
