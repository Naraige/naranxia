-- Keep the live map visible during assembly. Only the wordmark is rasterized.
local hex=Color3.fromHex
local floor=math.floor
local function canvas(w,h,draw)
    local pixels=buffer.create(w*h*4)
    local palette={}
    local function ink(c)
        local k=palette[c]
        if not k then
            k=0xff000000+bit32.bor(bit32.lshift(bit32.band(c,255),16),bit32.band(c,65280),bit32.rshift(c,16))
            palette[c]=k
        end
        return k
    end
    local function box(x,y,s,t,c)
        local left,top=math.max(0,x),math.max(0,y)
        local right,bottom=math.min(w,x+s),math.min(h,y+t)
        if left>=right or top>=bottom then return end
        local col=ink(c)
        local offset=(top*w+left)*4
        local span=(right-left)*4
        buffer.writeu32(pixels,offset,col)
        local n=4
        while n<span do
            buffer.copy(pixels,offset+n,pixels,offset,math.min(n,span-n))
            n*=2
        end
        for row=top+1,bottom-1 do buffer.copy(pixels,(row*w+left)*4,pixels,offset,span) end
    end
    draw(box)
    local img=game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(w,h)})
    if img then img:WritePixelsBuffer(Vector2.zero,img.Size,pixels) end
    return img
end


-- The lettering uses a raised edge and a stepped copper extrusion.
local function lettering(box)
    local glyphs={
        N={"###...###","####..###","#####.###","#########","#########","###.#####","###..####","###...###","###...###","###...###","###...###"},
        A={".#######.","#########","###...###","###...###","###...###","#########","#########","###...###","###...###","###...###","###...###"},
        R={"########.","#########","###...###","###...###","###...###","#########","#######..","###.####.","###..####","###...###","###...###"},
        X={"###...###","###...###","####.####",".#######.","..#####..","..#####..","..#####..",".#######.","####.####","###...###","###...###"},
        I={"#####","#####",".###.",".###.",".###.",".###.",".###.",".###.",".###.","#####","#####"},
    }
    local mask={}
    local left=22
    for glyph in string.gmatch("NARANXIA",".") do
        local rows=glyphs[glyph]
        for j,s in rows do
            for i=1,#s do
                if s:sub(i,i)=="." then continue end
                local x,y=left+(i-1)*3,3+(j-1)*3
                box(x-2,y-2,7,14,0x070817)
                for b=y,y+2 do
                    for a=x,x+2 do mask[b*268+a]=true end
                end
            end
        end
        left+=(#rows[1]+1)*3
    end
    for k in mask do
        if not mask[k+268] then
            local x,y=k%268,floor(k/268)
            box(x,y+1,1,7,0x712536)
            box(x,y+1,1,4,0xa84429)
            box(x,y+1,1,1,0xc96629)
        end
    end
    local shades={0xfffdea,0xfff4ce,0xffe6a3,0xffd77e,0xffbd4e,0xffa731}
    for k in mask do
        local x,y=k%268,floor(k/268)
        local tint=shades[1+floor((y-3)/6)]
        if not mask[k-268] then tint=0xffffff
        elseif not mask[k+268] then tint=0xde661e
        elseif not mask[k+1] then tint=0xe29b49
        elseif not mask[k-1] then tint=0xfff5bc end
        box(x,y,1,1,tint)
    end
    for _,x in {10,258} do
        for y=-8,8 do
            local d=8-math.abs(y)
            box(x-d-1,21+y,2*d+3,4,0x080719)
        end
        for y=-7,7 do
            local d=7-math.abs(y)
            box(x-d,21+y,2*d+1,1,y<0 and 0xffe8a4 or 0xf3a234)
            if d>2 then box(x-d+2,21+y,2*d-3,1,0x773848) end
            if d>4 then box(x-d+5,21+y,2*d-9,1,0xffc64b) end
        end
    end
end

local function image(root,name,w,h,painter)
    local ok,img=pcall(canvas,w,h,painter)
    if not ok or not img then return end
    local label=Instance.new("ImageLabel")
    label.Name=name
    label.BackgroundTransparency=1
    label.ImageContent=Content.fromObject(img)
    label.ResampleMode=Enum.ResamplerMode.Pixelated
    label.Size=UDim2.fromScale(1,1)
    label.Parent=root
    label.Destroying:Once(function() img:Destroy() end)
    return label
end

-- Release the lettering as soon as the hall has mounted.
local function decorate(card,button,bar)
    card.ScreenInsets=Enum.ScreenInsets.None
    card.ClipToDeviceSafeArea=false
    card.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    local sky=Instance.new("Frame")
    sky.Name="WorldShade"
    sky.BorderSizePixel=0
    sky.Size=UDim2.fromScale(1,1)
    sky.BackgroundColor3=hex("121215")
    sky.BackgroundTransparency=.22
    sky.ZIndex=0
    sky.Parent=card
    local fade=Instance.new("UIGradient")
    fade.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,.27),
        NumberSequenceKeypoint.new(.48,.81),
        NumberSequenceKeypoint.new(1,.20)})
    fade.Rotation=90
    fade.Parent=sky
    local fallback=Instance.new("TextLabel")
    fallback.Name="Wordmark"
    fallback.AnchorPoint=Vector2.new(.5,.5)
    fallback.Position=UDim2.fromScale(.5,.188)
    fallback.Size=UDim2.fromScale(.72,.175)
    fallback.Font=Enum.Font.Arcade
    fallback.BackgroundTransparency=1
    fallback.Text="NARANXIA"
    fallback.TextScaled=true
    fallback.TextColor3=hex("F7F7F8")
    fallback.TextStrokeTransparency=.1
    fallback.TextStrokeColor3=hex("121215")
    fallback.Parent=sky
    button:SetAttribute("Illuminated",true)
    button.Name="Progress"
    button.ZIndex=3
    button.Size=UDim2.new(.78,0,0,46)
    button.Position=UDim2.fromScale(.5,.855)
    button.TextColor3=hex("F7F7F8")
    button.BackgroundColor3=hex("121215")
    button.BackgroundTransparency=.22
    button.TextXAlignment=Enum.TextXAlignment.Left
    local stroke=button:FindFirstChildOfClass("UIStroke")
    if stroke then
        stroke.LineJoinMode=Enum.LineJoinMode.Miter
        stroke.Color=hex("868891")
        stroke.Transparency=.29
    end
    local size=Instance.new("UISizeConstraint")
    size.MaxSize=Vector2.new(466,46)
    size.Parent=button
    local pad=button:FindFirstChildOfClass("UIPadding")
    if pad then
        pad.PaddingLeft=UDim.new(0,13)
        pad.PaddingRight=UDim.new(0,74)
        pad.PaddingBottom=UDim.new(0,5)
    end
    local value=Instance.new("TextLabel")
    value.Name="Amount"
    value.AnchorPoint=Vector2.new(0,.5)
    value.Position=UDim2.fromScale(1,.5)
    value.Size=UDim2.new(0,60,1,0)
    value.BackgroundTransparency=1
    value.Font=Enum.Font.Arcade
    value.TextSize=15
    value.TextColor3=hex("F7F7F8")
    value.TextXAlignment=Enum.TextXAlignment.Right
    value.Parent=button
    local track=Instance.new("Frame")
    track.Name="Track"
    track.BorderSizePixel=0
    track.Size=UDim2.new(1,87,0,5)
    track.Position=UDim2.new(0,-13,1,0)
    track.BackgroundColor3=hex("363841")
    track.Parent=button
    bar.BackgroundColor3=hex("F7F7F8")
    bar.Parent=track
    local light=Instance.new("Frame")
    light.Name="Glint"
    light.BorderSizePixel=0
    light.Size=UDim2.new(1,0,0,1)
    light.BackgroundColor3=hex("F7F7F8")
    light.Parent=bar

    local title=image(sky,"Naranxia",268,46,lettering)
    if title then
        title.AnchorPoint=fallback.AnchorPoint
        title.Position=fallback.Position
        title.Size=fallback.Size
        title.ScaleType=Enum.ScaleType.Fit
        -- Whole magnification keeps the one-pixel gold bevel regular.
        local function placeTitle()
            local s=sky.AbsoluteSize
            if s.X<=0 or s.Y<=0 then return end
            local room=.3*s.Y
            local zoom=math.min(.72*s.X/268,.175*s.Y/46,(room-.02*s.Y)/46)
            local whole=math.round(zoom)
            if whole>=1 and math.abs(whole-zoom)<=zoom*.12 and whole*46<=room-.02*s.Y then
                zoom=whole
            end
            local height=math.round(46*zoom)
            title.Size=UDim2.fromOffset(math.round(268*zoom),height)
            title.Position=UDim2.fromOffset(math.round(s.X*.5),math.round(math.min(s.Y*.188,room-height*.5)))
        end
        sky:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeTitle)
        placeTitle()
        fallback.Visible=false
    end
    return function(ratio,failed)
        value.Text=failed and "" or string.format("%d%%",math.round(ratio*100))
        button.BackgroundColor3=failed and hex("973331") or hex("121215")
        if pad then pad.PaddingRight=UDim.new(0,failed and 13 or 74) end
        button.TextXAlignment=failed and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        track.Visible=not failed
        bar.Size=UDim2.fromScale(ratio,1)
    end
end
return decorate
