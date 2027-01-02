-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- The Crown Ceremony, after the throne battle: the lights of the faction fall
-- on the king, a golden crown comes down on his head, petals and a fanfare.
-- Local only: the server has already chosen the king and hands out the gifts.
local RS=game:GetService("ReplicatedStorage")
local RP=script.Parent
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Sound=game:GetService("SoundService")
local Http=game:GetService("HttpService")
local UI=require(RP:WaitForChild("RPRobloxUI"))
local Quest=require(RP:WaitForChild("RPRoyalQuest"))
local Castle=require(RP:WaitForChild("RPCastle"))
local hex=Color3.fromHex
local gold=hex("FFD54A")
local Ceremony={}
local function part(parent,name,size,color,material,transparency)
    local p=Instance.new("Part")
    p.Name=name p.Size=size p.Color=color p.Material=material
    p.Transparency=transparency or 0
    p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false p.CastShadow=false
    p.Parent=parent
    return p
end
-- Eight faces of gold, points and rubies, on the pixel grid of the castle.
local function crown(parent)
    local m=Instance.new("Model")
    m.Name="CeremonyCrown"
    local base=part(m,"Centre",Vector3.new(.1,.1,.1),gold,Enum.Material.Neon,1)
    m.PrimaryPart=base
    local u=.17
    local function pixel(x,y,z,w,h,d,color,neon)
        local p=part(m,"Gold",Vector3.new(w,h,d)*u,color,neon and Enum.Material.Neon or Enum.Material.SmoothPlastic)
        p.CFrame=CFrame.new(x*u,y*u,z*u)
    end
    for i=0,3 do
        local turn=CFrame.Angles(0,i*math.pi/2,0)
        local function side(x,y,w,h,d,color,neon)
            local at=turn*Vector3.new(x,y,-4.5)
            local size=i%2==0 and Vector3.new(w,h,d) or Vector3.new(d,h,w)
            pixel(at.X,at.Y,at.Z,size.X,size.Y,size.Z,color,neon)
        end
        side(0,1,10,2,1,hex("E8A92E"))
        side(0,2.5,10,1,1,gold)
        side(0,4,2,2,1,gold) side(0,5.5,1,1,1,hex("FFF1A8"),true)
        side(-4,4,2,2,1,gold) side(-4.5,5.5,1,1,1,hex("FFF1A8"),true)
        side(0,1.4,1.6,1.6,1.3,hex("E2304A"),true)
        side(-3,1.4,1,1,1.3,hex("4B9DFF"),true) side(3,1.4,1,1,1.3,hex("4B9DFF"),true)
    end
    m.Parent=parent
    return m
end
local function play(player,data)
    local now=workspace:GetServerTimeNow()
    local ends=data.at+data.length
    if now>=ends then return end
    local camera=workspace.CurrentCamera
    local c1,c2=hex(data.c1),hex(data.c2)
    local centre=Quest.circle
    local still=player:GetAttribute("P_rm")==true
    local root=Instance.new("Folder")
    root.Name="CrownCeremony"
    root.Parent=camera
    local function inside()
        local char=player.Character
        local hrp=char and char:FindFirstChild("HumanoidRootPart")
        return hrp~=nil and (hrp.Position-centre).Magnitude<95
    end
    local function king()
        local owner=Players:GetPlayerByUserId(data.king or 0)
        local char=owner and owner.Character
        local head=char and char:FindFirstChild("Head")
        if head and (head.Position-centre).Magnitude<110 then return head.Position,head end
        return centre+Vector3.new(0,6,0)
    end
    -- ===== caption =====
    local gui=Instance.new("ScreenGui")
    gui.Name="CeremonyCaption" gui.ResetOnSpawn=false gui.DisplayOrder=44 gui.IgnoreGuiInset=true
    gui.Parent=player.PlayerGui
    local board=UI.panel(gui,"Caption",0,0,430,92,12)
    board.AnchorPoint=Vector2.new(.5,0)
    board.Position=UDim2.new(.5,0,0,-110)
    local fit=Instance.new("UIScale",board)
    fit.Scale=math.clamp(camera.ViewportSize.X/820,.55,1)
    local rim=UI.line(board,Color3.new(1,1,1),0,2)
    local wash=Instance.new("UIGradient",rim)
    wash.Color=ColorSequence.new(c1:Lerp(Color3.new(1,1,1),.25),c2:Lerp(Color3.new(1,1,1),.15))
    UI.icon(board,"crown",201,8,28,gold,true)
    local center=Enum.TextXAlignment.Center
    local headline=UI.label(board,"Headline","Crown Ceremony",16,36,398,26,22,UI.color.text,true,center)
    local detail=UI.label(board,"Detail","",16,62,398,20,15,UI.color.soft,false,center)
    local function slide(y) Tween:Create(board,TweenInfo.new(.45,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Position=UDim2.new(.5,0,0,y)}):Play() end
    slide(96)
    -- ===== light, petals, crown =====
    local beams={}
    for i=1,6 do
        local b=part(root,"Beam",Vector3.new(.8,64,.8),i%2==0 and c2 or c1,Enum.Material.Neon,1)
        beams[i]=b
    end
    local sky=part(root,"Petals",Vector3.new(58,1,58),gold,Enum.Material.SmoothPlastic,1)
    sky.CFrame=CFrame.new(centre+Vector3.new(0,30,0))
    local petals={}
    for _,tone in {gold,c1:Lerp(Color3.new(1,1,1),.2),c2} do
        local e=Instance.new("ParticleEmitter")
        e.Texture="rbxasset://textures/SelfView/whiteRect.png"
        e.Color=ColorSequence.new(tone)
        e.LightInfluence=.3 e.LightEmission=.2
        e.Size=NumberSequence.new(.24)
        e.Lifetime=NumberRange.new(7,9) e.Rate=0
        e.Speed=NumberRange.new(1,2.5) e.Acceleration=Vector3.new(0,-.9,0)
        e.EmissionDirection=Enum.NormalId.Bottom e.SpreadAngle=Vector2.new(35,35)
        e.Rotation=NumberRange.new(0,360) e.RotSpeed=NumberRange.new(-120,120)
        e.Drag=.2
        e.Parent=sky
        table.insert(petals,e)
    end
    local gem
    local group=Sound:FindFirstChild("RPEffects")
    local function note(pitch,volume,delay)
        task.delay(delay,function()
            if not root.Parent or not inside() then return end
            local s=Instance.new("Sound")
            s.SoundId="rbxassetid://9113447467" s.Volume=volume s.PlaybackSpeed=pitch
            if group then s.SoundGroup=group end
            s.Parent=Sound
            s:Play()
            game:GetService("Debris"):AddItem(s,5)
        end)
    end
    local function fanfare() for i,p in {.75,.75,1,1.25,1,1.5} do note(p,.45,(i-1)*.24) end end
    local crowned,sung=false,false
    local clock=0
    local link
    local function finish()
        if link then link:Disconnect() link=nil end
        slide(-130)
        for _,e in petals do e.Enabled=false end
        for _,b in beams do Tween:Create(b,TweenInfo.new(.8),{Transparency=1}):Play() end
        task.delay(1,function() gui:Destroy() root:Destroy() end)
    end
    link=Run.RenderStepped:Connect(function(dt)
        clock+=dt
        local t=workspace:GetServerTimeNow()-data.at
        if t>=data.length or not root.Parent then finish() return end
        if t<0 then
            detail.Text="In the Throne Room in "..math.ceil(-t).."s  ·  Stay for a gift"
            return
        end
        if not sung then sung=true fanfare() end
        local here=inside()
        headline.Text=crowned and data.name.." wears the crown" or "Crown Ceremony"
        detail.Text=here and "["..data.tag.."] "..data.faction.." reigns over Naranxia" or "The Throne Room is open  ·  Come for a gift"
        local spot,head=king()
        for i,b in beams do
            local a=(still and 0 or clock*.35)+i*math.pi/3
            local foot=Vector3.new(spot.X+math.cos(a)*9,centre.Y,spot.Z+math.sin(a)*9)
            local top=Vector3.new(spot.X+math.cos(a)*2,centre.Y+60,spot.Z+math.sin(a)*2)
            b.CFrame=CFrame.lookAt((foot+top)/2,top)*CFrame.Angles(math.pi/2,0,0)
            b.Transparency=here and .88+.06*math.sin(clock*1.7+i) or 1
        end
        for _,e in petals do e.Rate=here and player:GetAttribute("P_particles")~=false and 9 or 0 end
        -- From the vault to the head of the king, in twelve seconds.
        local down=math.clamp((t-6)/12,0,1)
        if t>6 and not gem then gem=crown(root) end
        if gem then
            local ease=1-(1-down)^3
            local lift=head and head.Size.Y/2+.45 or 1
            local height=lift+(1-ease)*22
            gem:PivotTo(CFrame.new(spot+Vector3.new(0,height,0))*CFrame.Angles(0,still and 0 or clock*(1.6-1.2*ease),0))
            if down>=1 and not crowned then
                crowned=true
                for i,p in {1,1.25,1.5,2} do note(p,.5,(i-1)*.16) end
                if here then
                    for _,e in petals do e:Emit(40) end
                    local flash=Instance.new("PointLight")
                    flash.Color=gold flash.Range=34 flash.Brightness=5
                    flash.Parent=gem.PrimaryPart
                    Tween:Create(flash,TweenInfo.new(3),{Brightness=.6}):Play()
                end
            end
        end
    end)
end
function Ceremony.start(player,say)
    local last
    local function read()
        local raw=RP:GetAttribute("Ceremony")
        if not raw or raw==last then return end
        last=raw
        local ok,data=pcall(Http.JSONDecode,Http,raw)
        if ok and type(data)=="table" and type(data.at)=="number" then play(player,data) end
    end
    RP:GetAttributeChangedSignal("Ceremony"):Connect(read)
    read()
    player:GetAttributeChangedSignal("CeremonyGift"):Connect(function()
        local gift=tostring(player:GetAttribute("CeremonyGift") or ""):match("^(.*)|[%d%.]+$")
        if gift then say("Royal gift  ·  "..gift,8) end
    end)
end
return table.freeze(Ceremony)
