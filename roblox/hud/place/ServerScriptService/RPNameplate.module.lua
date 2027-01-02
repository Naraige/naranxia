-- Naranxia • One world-space plate per character, in the look of the HUD: a
-- dark rounded card, framed and lit in the colours of the faction. The client
-- supplies the line icons and moves the plate above the current helmet.
local RP=game:GetService("ReplicatedStorage").RP
local Http=game:GetService("HttpService")
local Heraldry=require(RP.RPHeraldry)
local hex=Color3.fromHex
local white,soft,page,card=hex("F7F7F8"),hex("BABBC1"),hex("121215"),hex("1C1D21")
local ranks={
    OWNER={"trinket","9DEBFF","Owner"},
    KING={"crown","FFD54A","King"},
    LEADER={"faction",nil,"Leader"},
    OFFICER={"shield",nil,"Officer"},
    ["Royal Guard"]={"shield","FFD54A","Royal Guard"},
}
local function faction(colors)
    if type(colors)=="string" and colors~="" then
        local ok,c1,c2,pat=pcall(function()
            local t=Http:JSONDecode(colors)
            return hex(t.c1),hex(t.c2),t.pat
        end)
        if ok then return c1,c2,pat end
    end
    return hex("3A3C45"),hex("D0D9FB"),"pale"
end
local function chars(s) return utf8.len(s) or #s end
-- A dark faction colour still has to read on a dark card.
local function bright(c)
    local h,s,v=c:ToHSV()
    return Color3.fromHSV(h,math.min(s,.72),math.max(v,.86))
end

return function(head,display,roles,subtitle,team,colors,controls,title)
    local signature=table.concat({display,table.concat(roles,"/"),subtitle,team,colors or "",controls or "",title or ""},"\n")
    local old=head:FindFirstChild("NameTag")
    if old and old:GetAttribute("Layout")==signature then return old end
    local hasTeam=subtitle~=""
    local device=controls=="Desktop" or controls=="Touch" or controls=="Gamepad"
    local c1,c2,pat=faction(colors)
    -- The more vivid of the two colours writes the name of the faction.
    local function vivid(c) local _,s,v=c:ToHSV() return s*v end
    local accent=hasTeam and bright(vivid(c1)>=vivid(c2) and c1 or c2) or soft
    local chips={}
    for _,role in roles do
        local spec=ranks[role] or ranks.LEADER
        table.insert(chips,{spec[1],spec[2] and hex(spec[2]) or accent,spec[3]})
    end
    if title and title~="" then table.insert(chips,{"star",accent,title}) end
    local span=-.08
    for _,chip in chips do
        chip[4]=chars(chip[3])*.135+.52
        span+=chip[4]+.08
    end
    local nameW=math.clamp(chars(display)*.27+.2,1.3,5.6)
    local subW=hasTeam and math.clamp(chars(subtitle)*.185+.1,1.3,5.2) or 0
    local flagW=hasTeam and .62 or 0
    local textW=math.max(nameW+(device and .42 or 0),subW)
    local cardW=.16+flagW+(hasTeam and .12 or 0)+textW+.16
    local w=math.max(cardW,span+.1)
    local rise=#chips>0 and .44 or .04
    local cardH=hasTeam and 1.04 or .66
    local h=rise+cardH+.02
    local g=Instance.new("BillboardGui")
    g.Name="NameTag"
    g:SetAttribute("Layout",signature)
    g.Size=UDim2.fromScale(w,h)
    g.SizeOffset=Vector2.new(0,.5)
    g.StudsOffsetWorldSpace=old and old:IsA("BillboardGui") and old.StudsOffsetWorldSpace
        or Vector3.new(0,head.Size.Y/2+.5,0)
    g.LightInfluence=0
    g.MaxDistance=0
    g.AlwaysOnTop=false
    g.ResetOnSpawn=false
    g.ClipsDescendants=false

    local function rect(name,x,y,dx,dy,color,z,alpha,radius)
        local f=Instance.new("Frame")
        f.Name=name
        f.BorderSizePixel=0
        f.BackgroundColor3=color
        f.BackgroundTransparency=alpha or 0
        f.Position=UDim2.fromScale(x/w,y/h)
        f.Size=UDim2.fromScale(dx/w,dy/h)
        f.ZIndex=z
        if radius then
            local corner=Instance.new("UICorner")
            corner.CornerRadius=UDim.new(radius,0)
            corner.Parent=f
        end
        f.Parent=g
        return f
    end
    local function wash(f,from,to,rotation,alpha)
        local gradient=Instance.new("UIGradient")
        gradient.Color=ColorSequence.new(from,to)
        gradient.Rotation=rotation or 0
        if alpha then gradient.Transparency=alpha end
        gradient.Parent=f
    end
    local function label(key,body,x,y,dx,dy,col,font,align,z)
        local t=Instance.new("TextLabel")
        t.Name=key t.BackgroundTransparency=1
        t.Position=UDim2.fromScale(x/w,y/h)
        t.Size=UDim2.fromScale(dx/w,dy/h)
        t.TextScaled=true
        t.TextColor3=col
        t.Font=font
        t.Text=body
        t.TextXAlignment=align or Enum.TextXAlignment.Center
        t.ZIndex=z or 6
        t.Parent=g
        return t
    end
    local function icon(key,cx,cy,side)
        local f=rect("TagIcon",cx-side/2,cy-side/2,side,side,page,7,1)
        f:SetAttribute("Symbol",key)
        f:AddTag("NaranxiaNameIcon")
    end

    local x0=(w-cardW)/2
    -- Frame: both colours of the faction run around the card.
    local rim=rect("Frame",x0,rise,cardW,cardH,hasTeam and Color3.new(1,1,1) or hex("3A3C45"),1,0,.2)
    if hasTeam then wash(rim,bright(c1),bright(c2),20) end
    local line=hasTeam and .045 or .022
    rect("Card",x0+line,rise+line,cardW-2*line,cardH-2*line,page,2,0,.18)
    if hasTeam then
        -- The first colour glows from the side of the banner.
        local glow=rect("Glow",x0+line,rise+line,cardW-2*line,cardH-2*line,Color3.new(1,1,1),3,0,.18)
        wash(glow,bright(c1),bright(c1),0,NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.55,.9),NumberSequenceKeypoint.new(1,1)}))
        local fw,fh=.54,.81
        local fx,fy=x0+.15,rise+(cardH-fh)/2
        rect("Standard",fx-.03,fy-.03,fw+.06,fh+.06,page,4,0,.08)
        rect("Dye",fx,fy,fw,fh,c1,5)
        local paint=Heraldry.grid[pat] or Heraldry.grid.pale
        -- Merge matching runs vertically. One solid field takes one part.
        local last={}
        for row=0,11 do
            local col=0
            local runs={}
            while col<8 do
                if not paint(col,row) then col+=1 continue end
                local first=col
                repeat col+=1 until col>=8 or not paint(col,row)
                local k=first*9+col
                local previous=last[k]
                if previous then
                    previous[1].Size=UDim2.fromScale(fw*(col-first)/8/w,fh*(row-previous[2]+1)/12/h)
                    runs[k]=previous
                else
                    runs[k]={rect("Thread",fx+first*fw/8,fy+row*fh/12,fw*(col-first)/8,fh/12,c2,6),row}
                end
            end
            last=runs
        end
    end
    local tx=x0+.16+flagW+(hasTeam and .12 or 0)
    local align=hasTeam and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
    label("Name",display,tx,rise+(hasTeam and .1 or .09),textW-(device and .42 or 0),.48,white,Enum.Font.BuilderSansExtraBold,align,7)
    if device then icon(controls,tx+textW-.17,rise+(hasTeam and .35 or .33),.32) end
    if hasTeam then label("Sub",subtitle,tx,rise+.58,textW,.34,accent,Enum.Font.BuilderSansBold,align,7) end
    if #chips>0 then
        local x=(w-span)/2
        for _,chip in chips do
            rect("Chip",x,.02,chip[4],.37,card,2,.04,.5)
            icon(chip[1],x+.22,.205,.25)
            label("Role",chip[3],x+.4,.075,chip[4]-.5,.26,chip[2],Enum.Font.BuilderSansBold,nil,7)
            x+=chip[4]+.08
        end
    end
    if old then old:Destroy() end
    g.Parent=head
    return g
end
