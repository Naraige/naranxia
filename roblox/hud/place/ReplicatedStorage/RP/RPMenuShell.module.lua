-- One front page. A destination owns its whole panel; the other destinations
-- are never mounted inside it. A counter or shortcut can open a page directly.
local RP = script.Parent
local K = require(game.ReplicatedStorage.NaranxiaUI)
local icon = require(RP.RPVector).draw
local input = game:GetService("UserInputService")
local gui = game:GetService("GuiService")
local tweens = game:GetService("TweenService")
local settle = TweenInfo.new(.135,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local engage = TweenInfo.new(.082,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
local player = game:GetService("Players").LocalPlayer
local hex = Color3.fromHex
local UI = require(RP.RPRobloxUI)
local ivory, gold = UI.color.text, UI.color.text
local Layout = require(RP.RPMenuLayout)
local Book = require(RP.RPGrimoire)
local Style = require(RP.RPBookStyle)
local Scene=require(RP.RPMenuScene)
local Shell = {}

local function caption(p,x,y,w,h,t,color,size,center)
    local l=Instance.new("TextLabel")
    l.BackgroundTransparency=1
    l.Position, l.Size = K.U2(x,y), K.U2(w,h)
    l.Text, l.TextScaled, l.TextColor3 = t, true, color
    l.FontFace=UI.bold
    l.TextXAlignment=center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    local limit=Instance.new("UITextSizeConstraint")
    limit.MaxTextSize, limit.MinTextSize = math.max(9,math.round(size*1.68)), 8
    limit.Parent, l.Parent = l, p
    return l
end

-- Tiles carry a surface. The header buttons only show one under the mouse.
local function button(p,name,x,y,w,h,fn,visual)
    local b=Instance.new("TextButton")
    b.Name, b.Text, b.AutoButtonColor = name, "", false
    b.Position, b.Size = K.U2(x,y), K.U2(w,h)
    local base=visual and UI.color.card or UI.color.raised
    b.BackgroundColor3, b.BorderSizePixel = base, 0
    b.BackgroundTransparency=visual and .06 or 1
    b:SetAttribute("Illuminated",true)
    UI.round(b,8)
    b.Selectable=true
    local stroke=UI.line(b,UI.color.text,1,2)
    local hover, focus = false, false
    local function paint()
        local yes=hover or focus
        local color=yes and (visual and UI.color.raised or UI.color.press) or base
        local alpha=visual and (yes and 0 or .06) or (yes and .1 or 1)
        stroke.Transparency=focus and input.PreferredInput==Enum.PreferredInput.Gamepad and 0 or 1
        local reduced=player and player:GetAttribute("P_rm")
        if visual then visual(yes,reduced) end
        if reduced then
            b.BackgroundColor3,b.BackgroundTransparency=color,alpha
            return
        end
        tweens:Create(b,yes and engage or settle,{BackgroundColor3=color,BackgroundTransparency=alpha}):Play()
    end
    b.MouseEnter:Connect(function() hover=true paint() end)
    b.MouseLeave:Connect(function() hover=false paint() end)
    b.SelectionGained:Connect(function() focus=true paint() end)
    b.SelectionLost:Connect(function() focus=false paint() end)
    b.Activated:Connect(function() if b.Parent then fn() end end)
    b.Parent=p
    return b
end

-- Use the platform's own return glyph. RPHud owns the actual input binding.
local function returnKey(parent,w,h)
    local glyph=input:GetImageForKeyCode(Enum.KeyCode.ButtonB)
    if not glyph or glyph=="" then return false end
    local size=math.min(21,h*.72)
    local key=Instance.new("ImageLabel")
    key.Name="ReturnKey"
    key.BackgroundTransparency=1
    key.Image=glyph
    key.Size=K.U2(size,size)
    key.Position=K.U2(w-size-3,(h-size)/2)
    key.Parent=parent
    return true
end

function Shell.mount(holder,w,h,id,title,fromHome,back,close,short)
    local home=id=="home"
    local scale=holder.Parent:FindFirstChildOfClass("UIScale")
    local unit=2*(scale and scale.Scale or 1)
    local mobile=holder.Parent:GetAttribute("CompactMenu")==true
    local pad=input.PreferredInput==Enum.PreferredInput.Gamepad
    local offsetX,offsetY=0,0
    if id=="emotes" then
        local portrait=h>w
        local pw=math.min(w*(mobile and .89 or .82),portrait and 311 or 378)
        local ph=math.min(h*(mobile and .84 or .78),portrait and 424 or 222)
        offsetX,offsetY=math.floor((w-pw)*.5),math.floor((h-ph)*.5)
        local dismiss=Instance.new("TextButton")
        dismiss.Name="DismissEmotes" dismiss.Text="" dismiss.Selectable=false
        dismiss.BackgroundTransparency=1 dismiss.Size=K.U2(w,h)
        dismiss.Parent=holder
        dismiss.Activated:Connect(close)
        w,h=math.floor(pw),math.floor(ph)
    end
    local c=Layout.frame(w,h,id,unit,mobile,short,pad)
    local x,y,width,height,th=c.x,c.top,c.w,c.height,c.header
    local f=K.box(holder,offsetX,offsetY,w,h)
    f.Name="Page_"..id
    -- A modal page should never spill focus into a HUD behind its backdrop.
    f.SelectionGroup=true
    f.SelectionBehaviorLeft=Enum.SelectionBehavior.Stop
    f.SelectionBehaviorRight=Enum.SelectionBehavior.Stop
    f.SelectionBehaviorUp=Enum.SelectionBehavior.Stop
    f.SelectionBehaviorDown=Enum.SelectionBehavior.Stop
    local bg=K.R(f,0,0,w,h,UI.color.page)
    bg.Name,bg.Active="Window",true
    local accent=Style.page(bg,id,w,h,y+th+c.gap*.5)
    local hasBack=fromHome and not home
    local closeWidth=pad and not hasBack and math.max(th,48) or th
    local backWidth=pad and math.max(th,48) or th
    -- The name of the page stands on the left, after the way back.
    local lead=hasBack and backWidth+5 or id=="emotes" and 7 or 3
    -- A live receipt can replace the heading. Keep it scaled and centred
    -- between the actual buttons even when the safe area gets narrower.
    local heading=caption(f,x+lead,y,width-lead-closeWidth-5,th,home and "Naranxia" or title,ivory,home and 17 or 15)
    heading.Name="Title"
    local exit=button(f,"Close",x+width-closeWidth,y,closeWidth,th,close)
    local withKey=pad and not hasBack and returnKey(exit,closeWidth,th)
    local sign=math.min(math.max(13,22/unit),th*.55)
    local size=withKey and 13 or sign
    icon(exit,"close",withKey and 5 or (closeWidth-size)/2,(th-size)/2,size,ivory)
    if hasBack then
        local b=button(f,"Back",x,y,backWidth,th,back)
        local prompt=pad and returnKey(b,backWidth,th)
        local side=prompt and math.min(13,th*.5) or sign
        icon(b,"returnArrow",prompt and 5 or (backWidth-side)*.5,(th-side)/2,side,gold)
        b.NextSelectionRight,exit.NextSelectionLeft=exit,b
    end
    local divider=y+th+c.gap*.5
    Style.divider(f,x,divider,width,accent)
    return c,f
end

function Shell.home(p,c,links,open,hasTrade,resume)
    if #links==0 then return end
    c=table.clone(c)
    local tall=c.portrait or c.w<c.h*1.11
    local heroW=math.floor(c.w*.35)
    local x,y=c.x,c.y
    local buttonH=math.clamp(math.ceil((c.mobile and 43 or 50)/c.pixels),22,42)
    if not tall and heroW>=112 and c.h>112 then
        local bw=math.min(heroW-14,126)
        -- Reserve the full button and name height on shallow phone screens.
        local cy=y+math.min(c.h*.75,c.h-(resume and buttonH+24 or 18))
        local vh=math.max(45,cy-y-7)
        local _,ground=Scene.avatar(p,x-2,y+4,heroW+4,vh,player,Scene.shadow)
        if ground then cy=math.min(cy,math.ceil(ground+6)) end
        Scene.label(p,player and player.DisplayName or "Naranxia",x,cy,heroW,16,11,ivory,nil,true).Name="HeroName"
        if resume then
            local by=math.min(y+c.h-buttonH-3,cy+21)
            K.bevelBtn(p,x+(heroW-bw)*.5,by,bw,buttonH,"Resume","go",resume,{sc=.86}).Name="Resume"
        end
        c.x+=heroW+4 c.w-=heroW+12
        local space=math.max(1,math.min(c.h*.085,22))
        c.y+=space*.6 c.h-=space*2
    elseif tall and c.h>356 then
        local hh=math.floor(c.h*.26)
        Scene.avatar(p,x,y,c.w,hh,player,Scene.shadow)
        c.y+=hh+3 c.h-=hh+3
    end
    local grid=Layout.homeGrid(c,#links)
    local cols,gap=grid.cols,grid.gap
    local tw,th,size=grid.w,grid.h,math.min(grid.icon,27)
    local stacked=grid.stacked
    local keys=input.PreferredInput==Enum.PreferredInput.KeyboardAndMouse
    local buttons={}
    local exit=p.Close
    for i,link in ipairs(links) do
        local x=c.x+(i-1)%cols*(tw+gap)
        local y=c.y+math.floor((i-1)/cols)*(th+gap)
        local focusModel
        local b=button(p,"Open_"..link.id,x,y,tw,th,function() open(link.id) end,
            function(on,reduced) if focusModel then focusModel(on,reduced) end end,Book.tint(link.id))
        buttons[i]=b
        local sx=stacked and (tw-size)/2 or 5
        local sy=stacked and (th-size-grid.label-4)/2 or (th-size)/2
        focusModel=Style.card(b,link.id,sx,sy,size,tw,th,stacked)
        local pending=link.id=="trade" and hasTrade or link.id=="faction" and player and (player:GetAttribute("Invited") or (player:GetAttribute("FactionAsks") or 0)>0)
        local key=keys and link.key and (stacked or tw>=125)
        local lx=stacked and 3 or sx+size+4
        local tail=stacked and 3 or pending and 18 or key and 24 or 4
        local label=caption(b,lx,stacked and sy+size+4 or 2,tw-lx-tail,
            stacked and grid.label or th-4,link.label,ivory,math.max(grid.text,c.mobile and 13 or 13),stacked)
        label.Name="Label"
        if pending then
            local dot=UI.round(K.R(b,tw-15,stacked and 4 or (th-12)/2,12,12,UI.color.alert),UDim.new(.5,0))
            dot.Name="Pending"
            caption(dot,0,0,12,12,"!",ivory,9,true)
        elseif key then
            local chip=UI.key(b,link.key,(tw-18)*2,(stacked and 6 or (th-12)/2)*2,23)
            chip.Name="Shortcut"
            chip.Visible=th>58 and tw>84
            b.MouseEnter:Connect(function() chip.Visible=true end)
            b.MouseLeave:Connect(function() chip.Visible=th>58 and tw>84 end)
            b.SelectionGained:Connect(function() chip.Visible=true end)
            b.SelectionLost:Connect(function() chip.Visible=false end)
        end
    end
    for i,b in buttons do
        b.NextSelectionLeft=(i-1)%cols>0 and buttons[i-1] or nil
        b.NextSelectionRight=i%cols>0 and buttons[i+1] or nil
        b.NextSelectionUp=buttons[i-cols] or exit
        b.NextSelectionDown=buttons[i+cols]
    end
    exit.NextSelectionDown=buttons[cols]
    if c.gamepad then gui.SelectedObject=buttons[1] end
end
return Shell
