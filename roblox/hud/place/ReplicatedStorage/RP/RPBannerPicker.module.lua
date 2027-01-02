-- Faction colours and insignia. Only the draft changes here.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Boards=require(RP.RPBoards)
local Heraldry=require(RP.RPHeraldry)
local U,hex=K.U2,Color3.fromHex
local gold,ivory=hex("F7F7F8"),hex("F7F7F8")
local ink,wood=hex("121215"),hex("27292F")
local Picker={}

local function caption(parent,x,y,w,h,size,color)
    local text=Instance.new("TextLabel")
    text.Position,text.Size=U(x,y),U(w,h)
    text.BackgroundTransparency=1
    text.Font=Enum.Font.Arcade
    text.TextScaled=true
    text.TextColor3=color
    local max=Instance.new("UITextSizeConstraint")
    max.MaxTextSize=size*2
    max.Parent=text
    text.Parent=parent
    return text
end

local function button(parent,name,x,y,w,h,fn)
    local b=Instance.new("TextButton")
    b.Name=name
    b.Text=""
    b.Font=Enum.Font.Arcade
    b.AutoButtonColor=false
    b.BorderSizePixel=0
    b.BackgroundColor3=ink
    b.Position,b.Size=U(x,y),U(w,h)
    b.Activated:Connect(function() if b.Parent then fn() end end)
    b.Parent=parent
    return b
end


-- Both choices are indices into a finite designer-made catalogue. The
-- server receives only an approved pattern name and two palette entries.
local selectedTab=setmetatable({},{__mode="k"})
function Picker.draw(parent,c,w,height,state,data,preview,changed)
    local palette=data.palette
    local motifs=data.patterns or Heraldry.list
    local motif,trim=Heraldry.parts(state.pat)
    local trims=selectedTab[state]==true
    local host=K.box(parent,0,0,w,height)
    host.Name="BannerPicker"
    local tall=c.mobile and height>w
    local side=math.floor(math.min(w*.245,height*.43,73))
    local railH=tall and math.floor(math.min(height*.29,w*.42)) or height
    local rail=K.box(host,0,0,tall and w or side,railH)
    local flagH=math.floor(tall and railH-12 or math.min(height*.43,(side-7)*1.5))
    local flagW=math.floor(flagH*2/3)
    local left=tall and 10 or (side-flagW)*.5
    local flagY=tall and 7 or 3
    local titleH=tall and 25 or math.clamp(math.floor(height*.09),11,16)
    local top=flagH+titleH*2+5
    local mirrorW=tall and railH*.79 or side-2
    local mirrorH=tall and railH-4 or math.max(1,height-top-1)
    local nameX=tall and left+flagW+6 or 1
    local nameY=tall and railH/2-titleH or flagH+4
    local nameW=tall and w-nameX-mirrorW-4 or side-2
    local name=caption(rail,nameX,nameY,nameW,titleH,tall and 14 or 10,gold)
    name.Name="PatternName"
    local border=caption(rail,nameX,nameY+titleH,nameW,titleH,tall and 12 or 9,ivory)
    border.Name="TrimName"
    local mirror=K.box(rail,tall and w-mirrorW-1 or 1,tall and 2 or top,mirrorW,mirrorH)
    mirror.Name="ArmourPreview"
    local x=tall and 0 or side+4
    local firstY=tall and railH+4 or 0
    local width=w-x
    local swatchH=c.mobile and math.clamp(math.floor((height-firstY)*.154),16,math.ceil(42/c.pixels))
        or math.clamp(math.floor(height*.146),15,22)
    local keyW=math.clamp(math.floor(width*.075),9,15)
    local pitch=(width-keyW)/#palette
    local colors,tiles={},{}
    local current
    local function refresh(recolor)
        if recolor then
            for _,chip in colors do
                local active=state[chip.key]==chip.value
                chip.button.BackgroundColor3=active and gold or hex("1C1D21")
                chip.marker.Visible=active
            end
        end
        for id,tile in tiles do
            local selected=id==(trims and trim or motif)
            tile.button.BackgroundColor3=selected and gold or wood
            tile.button:SetAttribute("Chosen",selected)
            if recolor then
                tile.flag.BackgroundColor3=hex(state.c1)
                for _,run in tile.flag:GetChildren() do
                    if run:IsA("Frame") then run.BackgroundColor3=hex(state.c2) end
                end
            end
        end
        if current then current:Destroy() end
        current=Boards.banner(rail,state,U(left,flagY),U(flagW,flagH))
        name.Text=Heraldry.names[motif]
        border.Text=Heraldry.trimNames[trim]
        mirror:ClearAllChildren()
        if preview and mirrorH>=23 then
            preview(mirror,0,0,mirrorW,mirrorH,state.c1,state.c2,state.pat)
        end
    end

    for row,key in {"c1","c2"} do
        local y=firstY+(row-1)*swatchH
        caption(host,x,y,keyW,swatchH,10,ivory).Text=tostring(row)
        local other=row==1 and "c2" or "c1"
        for i,tone in palette do
            local b=button(host,"Colour_"..key.."_"..tone,x+keyW+(i-1)*pitch,y,pitch-1,swatchH-1,function()
                if state[key]==tone then return end
                -- Selecting the other dye swaps both colours in one edit.
                if state[other]==tone then state[other]=state[key] end
                state[key]=tone
                refresh(true)
                changed()
            end)
            K.R(b,1.5,1.5,pitch-4,swatchH-4,hex(tone))
            local mark=K.R(b,(pitch-7)/2,(swatchH-7)/2,6,6,ink)
            K.R(mark,1.5,1.5,3,3,ivory)
            colors[#colors+1]={button=b,key=key,value=tone,marker=mark}
        end
    end
    local tabY=firstY+swatchH*2+2
    local tabH=math.min(swatchH+2,math.floor(height*.19))
    local start=tabY+tabH+3
    local available=height-start
    local list=Instance.new("ScrollingFrame")
    list.Name="Patterns"
    list.Position,list.Size=U(x,start),U(width,available)
    list.ScrollingDirection=Enum.ScrollingDirection.Y
    list.ScrollBarThickness=4 list.ScrollBarImageColor3=gold
    list.BorderSizePixel=0 list.BackgroundTransparency=1
    list.Parent=host
    local tabs={}
    local function populate()
        list:ClearAllChildren()
        table.clear(tiles)
        for i,b in tabs do
            local on=(i==2)==trims
            b.BackgroundColor3=on and gold or hex("363841")
            b.Label.TextColor3=on and ink or ivory
        end
        local options=trims and Heraldry.trims or motifs
        local wanted=c.mobile and math.clamp(40/c.pixels,21,44) or 20
        local cols=math.clamp(math.floor((width-4)/wanted),3,c.mobile and 12 or 9)
        if trims then cols=math.min(cols,(width>available*2 and 6 or 4)) end
        local dx=(width-4)/cols
        local rows=math.ceil(#options/cols)
        local target=math.min(c.mobile and wanted*1.22 or 40,dx*1.35)
        local visible=math.clamp(math.floor(available/target+.24),1,rows)
        if trims and available/rows>=wanted*.95 then visible=rows end
        local dy=available/visible
        list.CanvasSize=U(0,rows*dy)
        local size=math.max(3,math.min(dx-5,(dy-5)*2/3))
        for i,id in options do
            local code=trims and Heraldry.mix(motif,id) or Heraldry.mix(id,trim)
            local b=button(list,(trims and "Trim_" or "Pattern_")..id,(i-1)%cols*dx,math.floor((i-1)/cols)*dy,dx-1,dy-1,function()
                if state.pat==code then return end
                state.pat=code
                motif,trim=Heraldry.parts(code)
                refresh(false)
                changed()
            end)
            b:SetAttribute("Illuminated",true)
            local flag=Boards.banner(b,{c1=state.c1,c2=state.c2,pat=code},
                U((dx-1-size)/2,(dy-1-size*1.5)/2),U(size,size*1.5))
            tiles[id]={button=b,flag=flag}
        end
        local selected=math.floor(((table.find(options,trims and trim or motif) or 1)-1)/cols)
        local pixels=list.AbsoluteSize.Y>0 and list.AbsoluteSize.Y/available or c.pixels or 1
        list.CanvasPosition=Vector2.new(0,math.round(math.max(0,selected-visible+1)*dy*pixels))
        refresh(true)
    end
    for i,title in {"Motif","Trim"} do
        local tw=(width-3)/2
        local tab=button(host,"Choose"..title,x+(tw+3)*(i-1),tabY,tw,tabH,function()
            if trims==(i==2) then return end
            trims=i==2
            selectedTab[state]=trims
            populate()
        end)
        local label=caption(tab,2,0,tw-4,tabH,11,ivory)
        label.Text=title
        label.Name="Label"
        tabs[i]=tab
    end
    populate()
    return host
end
return table.freeze(Picker)
