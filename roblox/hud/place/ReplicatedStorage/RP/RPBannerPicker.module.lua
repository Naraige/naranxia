-- Faction colours and insignia. Only the draft changes here: an approved
-- design name and two palette entries ever reach the server.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Boards=require(RP.RPBoards)
local Heraldry=require(RP.RPHeraldry)
local UI=require(RP.RPRobloxUI)
local U,hex=K.U2,Color3.fromHex
local C=UI.color
local Picker={}
local tabs={{"houses","Presets"},{"motif","Symbol"},{"trim","Border"},{"dyes","Colours"}}

local function caption(parent,name,body,x,y,w,h,size,color,align)
    local text=Instance.new("TextLabel")
    text.Name=name
    text.Position,text.Size=U(x,y),U(math.max(1,w),h)
    text.BackgroundTransparency=1
    text.Font=Enum.Font.BuilderSansBold
    text.TextScaled=true
    text.TextColor3=color or C.text
    text.TextXAlignment=align or Enum.TextXAlignment.Center
    text.Text=body
    local max=Instance.new("UITextSizeConstraint")
    max.MaxTextSize,max.MinTextSize=math.round(size*2),7
    max.Parent=text
    text.Parent=parent
    return text
end
-- A choice: a flat tile, with a white line round the current one.
local function choice(parent,name,x,y,w,h,fn,tone)
    local b=Instance.new("TextButton")
    b.Name,b.Text=name,""
    b.AutoButtonColor=false
    b.BorderSizePixel=0
    b:SetAttribute("Illuminated",true)
    UI.round(b,8)
    b.BackgroundColor3=tone or C.raised
    b.Position,b.Size=U(x,y),U(w,h)
    local line=UI.line(b,C.text,1,2)
    b.MouseEnter:Connect(function() if not tone then b.BackgroundColor3=C.press end end)
    b.MouseLeave:Connect(function() if not tone then b.BackgroundColor3=C.raised end end)
    b.Activated:Connect(function() if b.Parent then fn() end end)
    b.Parent=parent
    return b,function(on)
        line.Transparency=on and 0 or 1
        b:SetAttribute("Chosen",on)
    end
end
local function flagOn(parent,look,x,y,w,h)
    local flag=Boards.banner(parent,look,U(x,y),U(w,h))
    local edge=flag:FindFirstChildOfClass("UIStroke")
    if edge then edge.Color,edge.Transparency=C.line,.7 end
    return flag
end

local selectedTab=setmetatable({},{__mode="k"})
function Picker.draw(parent,c,w,height,state,data,preview,changed)
    local palette=data.palette
    local host=K.box(parent,0,0,w,height)
    host.Name="BannerPicker"
    local tab=selectedTab[state] or "houses"
    local tall=height>w*.95
    local tap=c.mobile and math.clamp(math.ceil(36/c.pixels),20,38) or 20

    -- The draft, large, beside the armour that will wear it.
    local railW=tall and w or math.floor(math.clamp(w*.27,72,150))
    local railH=tall and math.floor(math.min(height*.33,w*.5)) or height
    local rail=K.box(host,0,0,railW,railH)
    local diceH=math.min(tap,22)
    local flagH,flagW,names,mirror,dice
    if tall then
        flagH=railH-8 flagW=math.floor(flagH*2/3)
        names={flagW+14,railH*.14,railW-flagW-20-railH*.8}
        dice={names[1],railH-diceH-6,names[3],diceH}
        mirror={railW-railH*.8,2,railH*.8,railH-4}
    else
        local body=railH-diceH-24
        local worn=body>=150
        flagH=math.floor(math.min(worn and body*.58 or body-4,(railW-8)*1.5)) flagW=math.floor(flagH*2/3)
        names={2,flagH+6,railW-4}
        dice={2,railH-diceH-1,railW-6,diceH}
        mirror=worn and {2,flagH+26,railW-6,railH-diceH-flagH-30} or nil
    end
    local name=caption(rail,"PatternName","",names[1],names[2],names[3],17,11,nil,tall and Enum.TextXAlignment.Left or nil)
    local stage=mirror and K.box(rail,mirror[1],mirror[2],mirror[3],mirror[4])
    if stage then stage.Name="ArmourPreview" end

    local x=tall and 0 or railW+5
    local y=tall and railH+4 or 0
    local width=w-x
    local refresh
    local function edit(c1,c2,pat)
        if state.c1==c1 and state.c2==c2 and state.pat==pat then return end
        state.c1,state.c2,state.pat=c1,c2,pat
        refresh(true)
        changed()
    end
    local random=choice(rail,"Random",dice[1],dice[2],math.max(40,dice[3]),dice[4],function()
        local pick=math.random
        local c1=palette[pick(#palette)]
        local function light(v) local _,_,l=hex(v):ToHSV() return l end
        local c2
        for _=1,24 do
            c2=palette[pick(#palette)]
            if c2~=c1 and math.abs(light(c1)-light(c2))>.25 then break end
        end
        if c2==c1 then c2=palette[c1==palette[1] and 2 or 1] end
        edit(c1,c2,Heraldry.mix(Heraldry.list[pick(#Heraldry.list)],Heraldry.trims[pick(#Heraldry.trims)]))
    end)
    caption(random,"Label","Random",3,0,math.max(40,dice[3])-6,dice[4],9.5)

    local list
    local marks={}
    local current
    function refresh(recolor)
        if current then current:Destroy() end
        current=flagOn(rail,state,tall and 5 or (railW-flagW)*.5-1,3,flagW,flagH)
        local motif,trim=Heraldry.parts(state.pat)
        local label=Heraldry.names[motif]..(trim~="plain" and "  ·  "..Heraldry.trimNames[trim] or "")
        for _,house in Heraldry.houses do
            if house[2]==state.c1 and house[3]==state.c2 and house[4]==state.pat then label=house[1] end
        end
        name.Text=label
        if stage then
            stage:ClearAllChildren()
            if preview then preview(stage,0,0,mirror[3],mirror[4],state.c1,state.c2,state.pat) end
        end
        for _,m in marks do m(recolor) end
    end

    local heads={}
    local gap=3
    local tw=(width-gap*3)/4
    local listY=y+tap+5
    local room=height-listY
    local function grid(count,wanted,ratio)
        local cols=math.max(2,math.floor((width-5)/wanted))
        local dx=(width-5)/cols
        local dy=math.min(dx*ratio,math.max(30,room))
        list.CanvasSize=U(0,math.ceil(count/cols)*dy)
        return function(i) return (i-1)%cols*dx,math.floor((i-1)/cols)*dy,dx-3,dy-3 end
    end
    local function flags(options,code)
        local at=grid(#options,c.mobile and math.max(34,40/c.pixels) or 38,1.36)
        local now=1
        for i,id in options do
            local bx,by,bw,bh=at(i)
            local flag
            local b,mark=choice(list,(tab=="trim" and "Trim_" or "Pattern_")..id,bx+1,by+1,bw,bh,function()
                edit(state.c1,state.c2,code(id))
            end)
            local fh=math.min(bh-6,(bw-8)*1.5)
            local shown
            marks[#marks+1]=function()
                local pat=code(id)
                local key=state.c1..state.c2..pat
                if shown~=key then
                    shown=key
                    if flag then flag:Destroy() end
                    flag=flagOn(b,{c1=state.c1,c2=state.c2,pat=pat},(bw-fh*2/3)*.5,(bh-fh)*.5,fh*2/3,fh)
                end
                mark(pat==state.pat)
            end
            if code(id)==state.pat then now=by end
        end
        return now
    end
    local function populate()
        if list then list:Destroy() end
        table.clear(marks)
        list=Instance.new("ScrollingFrame")
        list.Name="Patterns"
        list.Position,list.Size=U(x,listY),U(width,room)
        list.ScrollingDirection=Enum.ScrollingDirection.Y
        list.ScrollBarThickness=4 list.ScrollBarImageColor3=C.soft
        list.BorderSizePixel=0 list.BackgroundTransparency=1
        list.Parent=host
        for id,head in heads do
            head.BackgroundColor3=id==tab and C.main or C.raised
        end
        local scroll=0
        if tab=="houses" then
            local at=grid(#Heraldry.houses,c.mobile and 62 or 66,1.24)
            for i,house in Heraldry.houses do
                local bx,by,bw,bh=at(i)
                local b,mark=choice(list,"House_"..house[1]:gsub(" ",""),bx+1,by+1,bw,bh,function() edit(house[2],house[3],house[4]) end)
                local fh=math.min(bh-20,(bw-8)*1.5)
                flagOn(b,{c1=house[2],c2=house[3],pat=house[4]},(bw-fh*2/3)*.5,4,fh*2/3,fh)
                caption(b,"Name",house[1],2,bh-15,bw-4,13,8.5)
                marks[#marks+1]=function() mark(state.c1==house[2] and state.c2==house[3] and state.pat==house[4]) end
            end
        elseif tab=="dyes" then
            local cols=#palette
            while (width-5)/cols<(c.mobile and 36/c.pixels or 20) do cols=math.ceil(cols/2) end
            local rows=math.ceil(#palette/cols)
            local dx=(width-5)/cols
            local dy=math.clamp((room-36)/(rows*2),tap*.9,34)
            list.CanvasSize=U(0,rows*2*dy+34)
            for part,key in {"c1","c2"} do
                local top=(part-1)*(rows*dy+17)
                caption(list,"Label_"..key,part==1 and "Cloth" or "Symbol",2,top,width-10,14,10,C.soft,Enum.TextXAlignment.Left)
                local other=part==1 and "c2" or "c1"
                for i,tone in palette do
                    local _,mark=choice(list,"Colour_"..key.."_"..tone,(i-1)%cols*dx+1,top+16+math.floor((i-1)/cols)*dy,dx-3,dy-3,function()
                        -- Picking the other dye swaps the two.
                        local swap=state[other]==tone and state[key] or state[other]
                        edit(part==1 and tone or swap,part==1 and swap or tone,state.pat)
                    end,hex(tone))
                    marks[#marks+1]=function() mark(state[key]==tone) end
                end
            end
        elseif tab=="motif" then
            scroll=flags(Heraldry.list,function(id) local _,trim=Heraldry.parts(state.pat) return Heraldry.mix(id,trim) end)
        else
            scroll=flags(Heraldry.trims,function(id) return Heraldry.mix((Heraldry.parts(state.pat)),id) end)
        end
        refresh(true)
        local px=list.AbsoluteSize.Y>0 and list.AbsoluteSize.Y/room or c.pixels or 1
        list.CanvasPosition=Vector2.new(0,math.max(0,(scroll-room*.4)*px))
    end
    for i,entry in tabs do
        local id=entry[1]
        local b=Instance.new("TextButton")
        b.Name,b.Text="Choose_"..id,""
        b.AutoButtonColor=false b.BorderSizePixel=0
        b:SetAttribute("Illuminated",true)
        UI.round(b,8)
        b.Position,b.Size=U(x+(i-1)*(tw+gap),y),U(tw,tap)
        caption(b,"Label",entry[2],3,0,tw-6,tap,10)
        b.Activated:Connect(function()
            if tab==id or not b.Parent then return end
            tab=id
            selectedTab[state]=id
            populate()
        end)
        b.Parent=host
        heads[id]=b
    end
    populate()
    return host
end
return table.freeze(Picker)
