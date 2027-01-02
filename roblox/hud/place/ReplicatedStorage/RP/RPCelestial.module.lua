-- Original, square celestial tiles. Built once on the client and shared with
-- the small dial. Native Sky controls their position and horizon occlusion.
local Celestial={}
local Assets=game:GetService("AssetService")
local side,grain=40,3
local edge=side*grain
local function palette(list)
    local result={}
    for i,swatch in list do
        local c=Color3.fromHex(swatch)
        result[i]=math.round(c.R*255)+256*math.round(c.G*255)+65536*math.round(c.B*255)+4278190080
    end
    return result
end
local silver=palette({"405379","546D97","6C86AC","8CA5C6","ADC2DB","C5D8E9","D9E7F5","EEF5FF","FFFEF2"})
local gold=palette({"C9521B","DF6C19","EE8A23","F9A72B","FFBF3F","FFD866","FFE68A","FFF1AA","FFFFD7"})
-- Basins, bowl radius, and fractured raised rims. Light comes from top left.
local craters={
    {10,11,5.1},{15,15,2.4},{30,7,3.8},{26,25,6.1},{33,24,2.1},
    {10,30,3.4},{4,23,1.8},{22,5,1.5},{34,34,2.6},{15,25,1.4},{23,14,1.8},
}
local function lunar(x,y)
    local grainy=math.noise(x*.36,y*.36,4.2)
    local basalt=math.noise(x*.089+13,y*.089,1.75)
    local light=7.6-(x+y)*.036+grainy*1.35+basalt*2.7
    if basalt<-.16 then light-=.75 end
    for _,pit in craters do
        local u,v=(x-pit[1])/pit[3],(y-pit[2])/pit[3]
        local d=u*u+v*v+.095*grainy
        if d<.92 then
            light=light-2.6+(u+v)*1.38
            break
        elseif d<1.38 then
            light=light-(u+v)*1.05
        end
    end
    if x==0 or y==0 then light+=1.2 end
    if x>=38 or y>=38 then light-=1.1 end
    return silver[math.clamp(math.round(light),1,#silver)]
end
local function solar(x,y)
    local u,v=(x-19.5)/20,(y-19.5)/20
    local rim=math.max(math.abs(u),math.abs(v))
    local warp=math.noise(x*.092,y*.092,2.48)
    local flare=math.noise(x*.163+warp,y*.163-warp,8.62)
    local cells=math.noise(x*.41,y*.41,17.1)
    local heat=8.25-2.4*(u*u+v*v)-1.9*rim^8+warp*2.2+flare*3.1+cells
    -- Faceted convective arcs over a more luminous core.
    if math.abs(flare+.10)<.056 then heat+=.92 end
    if flare<-.33 and cells<.12 then heat-=1.15 end
    return gold[math.clamp(math.round(heat),1,#gold)]
end
function Celestial.pixels(name)
    local sample=if name=="Moon" then lunar else solar
    local dst=buffer.create(edge*edge*4)
    for y=0,side-1 do
        local row=y*grain*edge*4
        for x=0,side-1 do
            local color=sample(x,y)
            local pos=row+x*grain*4
            for k=0,grain-1 do buffer.writeu32(dst,pos+k*4,color) end
        end
        for i=1,grain-1 do buffer.copy(dst,row+i*edge*4,dst,row,edge*4) end
    end
    return dst,edge
end
local cache={}
function Celestial.content(name)
    if cache[name]~=nil then return cache[name] or nil end
    local image
    local ok,content=pcall(function()
        local size=Vector2.new(edge,edge)
        image=Assets:CreateEditableImage({Size=size})
        if not image then return nil end
        local pixels=Celestial.pixels(name)
        image:WritePixelsBuffer(Vector2.zero,size,pixels)
        return Content.fromObject(image)
    end)
    if not ok and image then image:Destroy() end
    cache[name]=ok and content or false
    return cache[name] or nil
end
-- Sky does not draw an image made at run time, which left the sky without a
-- sun or a moon. Both are boards now, far along the same directions as the
-- light, always behind the castle, hidden when the weather closes the sky.
local DISTANCE=1400
local function body(name,angle)
    local anchor=Instance.new("Part")
    anchor.Name="Sky"..name
    anchor.Anchored=true anchor.CanCollide=false anchor.CanTouch=false anchor.CanQuery=false anchor.CastShadow=false
    anchor.Transparency=1 anchor.Size=Vector3.one
    local board=Instance.new("BillboardGui")
    board.Name="Body"
    local span=2*DISTANCE*math.tan(math.rad(angle/2))
    board.Size=UDim2.fromScale(span*1.7,span*1.7)
    board.LightInfluence=0 board.MaxDistance=0 board.AlwaysOnTop=false
    board.Brightness=name=="Sun" and 1.6 or 1.15
    local tone=Color3.fromHex(name=="Sun" and "FFD866" or "C5D8E9")
    local layers={}
    for k,ring in {{1,.94},{.8,.86}} do
        local glow=Instance.new("Frame")
        glow.Name="Glow" glow.BorderSizePixel=0 glow.BackgroundColor3=tone
        glow.AnchorPoint=Vector2.new(.5,.5) glow.Position=UDim2.fromScale(.5,.5)
        glow.Size=UDim2.fromScale(ring[1],ring[1]) glow.ZIndex=k
        glow.Parent=board
        layers[glow]={"BackgroundTransparency",ring[2]}
    end
    local face=Instance.new("ImageLabel")
    face.Name=name face.BorderSizePixel=0
    face.AnchorPoint=Vector2.new(.5,.5) face.Position=UDim2.fromScale(.5,.5)
    face.Size=UDim2.fromScale(1/1.7,1/1.7) face.ZIndex=3
    face.ResampleMode=Enum.ResamplerMode.Pixelated
    local image=Celestial.content(name)
    if image then
        face.BackgroundTransparency=1 face.ImageContent=image
        layers[face]={"ImageTransparency",0}
    else
        face.BackgroundColor3=tone
        layers[face]={"BackgroundTransparency",0}
    end
    face.Parent=board
    board.Parent=anchor
    return anchor,layers,board
end
function Celestial.apply(sky)
    for _,name in {"Moon","Sun"} do
        local image=Celestial.content(name)
        if image then sky[name.."TextureContent"]=image end
    end
    local run=game:GetService("RunService")
    if not run:IsClient() or not run:IsRunning() then return end
    local lighting=game:GetService("Lighting")
    local bodies={}
    for name,angle in {Sun=7.5,Moon=8} do
        local anchor,layers,board=body(name,angle)
        bodies[name]={anchor=anchor,layers=layers,board=board,alpha=-1}
    end
    local shown=sky.CelestialBodiesShown and 1 or 0
    run:BindToRenderStep("NaranxiaSky",Enum.RenderPriority.Camera.Value+1,function(dt)
        local camera=workspace.CurrentCamera
        if not camera then return end
        local goal=sky.CelestialBodiesShown and 1 or 0
        shown+=math.clamp(goal-shown,-dt*.5,dt*.5)
        for name,b in bodies do
            local direction=name=="Sun" and lighting:GetSunDirection() or lighting:GetMoonDirection()
            local alpha=shown*math.clamp((direction.Y+.1)/.12,0,1)
            b.board.Enabled=alpha>.01
            if alpha<=.01 then continue end
            if b.anchor.Parent~=camera then b.anchor.Parent=camera end
            b.anchor.Position=camera.CFrame.Position+direction*DISTANCE
            if math.abs(alpha-b.alpha)>.01 then
                b.alpha=alpha
                for object,rule in b.layers do object[rule[1]]=1-(1-rule[2])*alpha end
            end
        end
    end)
end
return table.freeze(Celestial)
