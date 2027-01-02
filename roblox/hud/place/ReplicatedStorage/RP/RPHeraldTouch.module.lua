-- © 2026 Naranxia • Naraige. A single palette changes the active banner
-- colour. The draft keeps only the two approved colours and pattern ID.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Art=require(RP.RPGuideArt)
local heraldry=require(RP.RPHeraldry)
local marks=require(RP.RPBoards)
local icon=require(RP.RPVector).draw
local gold,ivory=K.KC.gold,K.KC.txt

return function(sf,y,w,state,board,unit,preview,cursor,changed)
    local patterns=board.patterns
    local offset=math.floor(((table.find(patterns,state.pat) or 1)-1)/6)
    local pages=math.max(1,math.ceil(#patterns/6))
    local tap=math.clamp(math.ceil(40/unit),28,48)
    local columns=#board.palette
    if w*unit/columns<37 then columns=math.ceil(columns/2) end
    local colourRows=math.ceil(#board.palette/columns)
    local height=96+tap+colourRows*(tap+3)+58
    local host=K.box(sf,1,y,w-2,height)
    host.Name="Heraldry"
    w-=2
    local active=cursor.active or "c1"
    offset=math.clamp(cursor.page or offset,0,pages-1)
    local function draw()
        cursor.page,cursor.active=offset,active
        host:ClearAllChildren()
        local mirror=Art.panel(host,0,0,w,81,K.hex("121215"))
        marks.banner(mirror,state,K.U2(7,6),K.U2(34,68))
        preview(mirror,46,3,math.min(82,w*.25),75,state.c1,state.c2,state.pat)
        local left=52+math.min(82,w*.25)
        local room=w-left-5
        Art.text(mirror,heraldry.names[state.pat] or state.pat,left,2,room,25,14,gold)
        local function arrow(direction)
            local bx=if direction<0 then left else left+room-tap
            local b=K.bevelBtn(mirror,bx,78-tap,tap-1,tap-2,direction<0 and "‹" or "›","dark",function()
                offset=(offset+direction)%pages
                draw()
            end)
            b.Name=direction<0 and "PreviousPatterns" or "NextPatterns"
        end
        arrow(-1)
        arrow(1)
        Art.text(mirror,(offset+1).." / "..pages,left+tap+1,78-tap,room-2*tap-2,tap,12,ivory)
        local slot=w/6
        for i=1,6 do
            local pat=patterns[offset*6+i]
            if not pat then break end
            local b=K.bevelBtn(host,(i-1)*slot+2,87,slot-4,49,"",state.pat==pat and "gold" or "dark",function()
                state.pat=pat
                changed()
                draw()
            end)
            b.Name="Pattern_"..pat
            marks.banner(b,{c1=state.c1,c2=state.c2,pat=pat},K.U2((slot-22)/2,5),K.U2(20,40))
        end
        for i,key in {"c1","c2"} do
            local label=i==1 and "Primary" or "Secondary"
            local b=K.bevelBtn(host,(i-1)*w/2+2,143,w/2-5,tap-2,label,active==key and "gold" or "dark",function()
                if active~=key then active=key draw() end
            end,{sc=math.min(1,24/tap)})
            b.Name=label.."Colour"
            local swatch=Art.panel(b,6,(tap-14)/2,14,14,K.hex(state[key]),4)
            Instance.new("UIStroke",swatch).Color=ivory
        end
        local pitch=w/columns
        for i,value in board.palette do
            local b=Instance.new("TextButton")
            b.Name="Colour_"..value
            b.Position=K.U2((i-1)%columns*pitch+2,147+tap+math.floor((i-1)/columns)*(tap+3))
            b.Size=K.U2(pitch-4,tap-1)
            b.BackgroundColor3=K.hex(value)
            b.Text="" b.BorderSizePixel=0 b.Parent=host
            Instance.new("UICorner",b).CornerRadius=UDim.new(0,7)
            if value==state[active] then
                local line=Instance.new("UIStroke",b)
                line.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                line.Color=gold line.Thickness=2
                local well=Art.panel(b,(pitch-26)/2,(tap-23)/2,22,22,K.hex("121215"),11)
                icon(well,"check",3,3,16,gold)
            end
            b.Activated:Connect(function()
                local other=active=="c1" and "c2" or "c1"
                if state[other]==value then state[other]=state[active] end
                state[active]=value
                changed()
                draw()
            end)
        end
    end
    draw()
    return y+height
end
