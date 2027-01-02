-- Personal route in the client-assembled castle. A moving crown points at the
-- next bend, so a player on the wrong side of a wall sees the way around it.
local RP = script.Parent
local Q = require(RP.RPRoyalQuest)
local Vector = require(RP.RPVector)
local Pathfinding = game:GetService("PathfindingService")
local Run = game:GetService("RunService")
local Trail = {}
local Landscape=require(RP:WaitForChild("RPLandscape"))
local input=game:GetService("UserInputService")
local gs=game:GetService("GuiService")
local up = Vector3.yAxis
local gold = Color3.fromHex("F7F7F8")
local glow = Color3.fromHex("FFE080") -- the steps on the ground

local function makeSign(screen)
    local sign=Instance.new("Frame")
    sign.Name="NextCrown"
    sign.BackgroundColor3=Color3.fromHex("1C1D21")
    sign.Size=UDim2.fromOffset(138,36)
    sign.AnchorPoint=Vector2.new(.5,.5)
    sign.BorderSizePixel=0
    sign.Visible=false
    sign.ZIndex=2
    sign.Parent=screen
    Instance.new("UICorner",sign).CornerRadius=UDim.new(0,9)
    Instance.new("UIStroke",sign).Color=gold
    Vector.draw(sign,"royalClock",3,2,14,gold)
    local text=Instance.new("TextLabel")
    text.Name="Nameplate"
    text.Size=UDim2.new(1,-42,1,-2)
    text.Position=UDim2.fromOffset(36,1)
    text.BackgroundTransparency=1
    text.TextScaled=true
    text.TextColor3=Color3.fromHex("F7F7F8")
    text.Font=Enum.Font.BuilderSansBold
    Instance.new("UITextSizeConstraint",text).MaxTextSize=16
    text.Parent=sign
    local arrow=Instance.new("Frame")
    arrow.Name="Pointer"
    arrow.AnchorPoint=Vector2.new(.5,.5)
    arrow.Size=UDim2.fromOffset(23,23)
    arrow.BorderSizePixel=0
    arrow.BackgroundColor3=gold
    Instance.new("UICorner",arrow).CornerRadius=UDim.new(1,0)
    local rim=Instance.new("UIStroke",arrow)
    rim.Color=Color3.fromHex("1C1D21")
    rim.Thickness=1.5
    Vector.draw(arrow,"returnArrow",1.25,1.25,9,Color3.fromHex("1C1D21"))
    arrow.Parent=sign
    return sign,text,arrow
end

function Trail.new(screen,player)
    local sign,label,arrow=makeSign(screen)
    local folder=Instance.new("Folder")
    folder.Name="RoyalTrail"
    folder.Parent=workspace
    local pieces={}
    local function part()
        local p=Instance.new("Part")
        p.Name="Step"
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Material,p.Color,p.Size,p.Transparency=Enum.Material.Neon,glow,Vector3.new(.23,.05,.79),1
        p.Parent=folder
        return p
    end
    for i=1,10 do pieces[i]={part(),part()} end
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Include
    ray.FilterDescendantsInstances={workspace:WaitForChild("Castle"),workspace:WaitForChild("CastleServer")}
    ray.RespectCanCollide=true
    local target, focus, path, points, lastRoot
    local revision,lastTry,busy,needsPath=0,-math.huge,false,false
    local function clear()
        revision+=1
        if path then path:Destroy() path=nil end
        points, focus, lastRoot = nil,nil,nil
        busy,needsPath,lastTry=false,false,-math.huge
        sign.Visible=false
        for _,pair in pieces do for _,p in pair do p.Transparency=1 end end
    end
    local function compute(start)
        if busy or os.clock()-lastTry<.75 then return end
        busy,lastTry,needsPath=true,os.clock(),false
        local token,goal=revision,Q.targets[target]
        task.spawn(function()
            local p=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=false,WaypointSpacing=5})
            local ok=pcall(function() p:ComputeAsync(start,goal) end)
            if revision~=token then p:Destroy() return end
            busy=false
            if not ok or p.Status~=Enum.PathStatus.Success then
                p:Destroy()
                needsPath=true
                return
            end
            if path then path:Destroy() end
            path,points,lastRoot=p,{},nil
            for _,wp in p:GetWaypoints() do table.insert(points,wp.Position) end
            p.Blocked:Connect(function(i) if points and i>1 then needsPath=true end end)
        end)
    end
    local function step(root)
        local pos=root.Position
        local goal=Q.targets[target]
        if (pos-goal).Magnitude<7.5 then
            focus=goal+up*2.8
            for _,pair in pieces do for _,p in pair do p.Transparency=1 end end
            return
        end
        local moved=not lastRoot or (pos-lastRoot).Magnitude>.75
        local best,index,near=math.huge,1,nil
        if points then
            for i=2,#points do
                local a,b=points[i-1],points[i]
                local d=b-a
                local t=math.clamp((pos-a):Dot(d)/math.max(.001,d:Dot(d)),0,1)
                local point=a+d*t
                local error=(point-pos).Magnitude
                if error<=best then best,index,near=error,i,point end
            end
        end
        if (needsPath or best>6.5) and root.Parent and not root.Anchored then compute(pos) end
        if not moved and focus and best<6.5 and near then return end
        lastRoot=pos
        local count=0
        focus=goal+up*2.8
        if near and best<=8 then
            local remain,dist=2.7,0
            local a=near
            for j=index,#points do
                local b=points[j]
                local vec=b-a
                local len=vec.Magnitude
                if len<.01 then a=b continue end
                local dir=vec/len
                while remain<len and count<#pieces do
                    local at=a+dir*remain
                    local floor=workspace:Raycast(at+up*2,-up*5,ray)
                    local flat=Vector3.new(dir.X,0,dir.Z)
                    if floor and flat.Magnitude>.01 then
                        local v=floor.Position+up*.145
                        local cf=CFrame.lookAt(v,v+flat)
                        count+=1
                        for k,p in pieces[count] do
                            local s=k==1 and -1 or 1
                            p.CFrame=cf*CFrame.new(s*.238,0,0)*CFrame.Angles(0,s*.81,0)
                            p.Transparency=.05+count*.039
                        end
                    end
                    remain+=3.55
                end
                remain-=len
                dist+=len
                local nextPoint=points[j+1]
                if nextPoint and (dist>=23 or (dist>=8 and dir:Dot((nextPoint-b).Unit)<.65)) then
                    if (b-goal).Magnitude>7 then focus=b+up*5.45 end
                    break
                end
                a=b
            end
        end
        for i=count+1,#pieces do for _,p in pieces[i] do p.Transparency=1 end end
    end
    local elapsed=0
    local previousSize,lastPoint,lastWidth,lastAngle,lastCheck
    local function update(dt)
        local cam=workspace.CurrentCamera
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not target or not root or not cam then sign.Visible=false return end
        elapsed+=dt
        if elapsed>=.17 then
            elapsed=0
            step(root)
        end
        if not focus then return end
        local pt=cam:WorldToViewportPoint(focus)
        local size=screen.AbsoluteSize
        local center=cam.ViewportSize*.5
        local x,y=pt.X-center.X+size.X*.5,pt.Y-center.Y+size.Y*.5
        local lo,hi=91,math.max(91,size.X-91)
        local pin,angle=UDim2.new(.5,0,1,5),-90
        if pt.Z<0 then
            x=cam.CFrame:PointToObjectSpace(focus).X>=0 and hi+1 or lo-1
            y=size.Y*.45
        end
        if x<lo then pin,angle=UDim2.fromOffset(-6,18),0
        elseif x>hi then pin,angle=UDim2.new(1,6,0,18),180 end
        local top=math.min(108,size.Y*.32)
        local low=math.max(top,size.Y-math.max(player:GetAttribute("RoyalInset") or 0,player:GetAttribute("HandsInset") or 0)-35)
        if x<lo or x>hi then
            y=math.clamp(y,size.Y*.32,math.max(size.Y*.32,size.Y*.53))
            if x<lo and size.X>=410 then lo=math.min(hi,145) end
        elseif math.abs(x-size.X/2)<133 then
            -- Leave the character and the name tag visible when a bend is straight ahead.
            local head=player.Character:FindFirstChild("Head")
            if head then
                local point=cam:WorldToViewportPoint(head.Position+up*2.7)
                if point.Z>0 then y=math.min(y,point.Y-center.Y+size.Y*.5-44) end
            end
        end
        local goal=Vector2.new(math.round(math.clamp(x,lo,hi)),math.round(math.clamp(y,top,low)))
        if Landscape.active(size.X,size.Y,input.PreferredInput==Enum.PreferredInput.Touch) then
            local now=os.clock()
            if not lastCheck or now-lastCheck>=.1 or size~=previousSize or lastAngle~=angle then
                local first=math.ceil(math.max(44,gs.TopbarInset.Max.Y,gs:GetGuiInset().Y))+4
                lastPoint,lastWidth=Landscape.marker(screen,goal.X,goal.Y,first)
                lastCheck,previousSize,lastAngle=now,size,angle
            end
            if not lastPoint then sign.Visible=false return end
            goal=lastPoint
            label.Visible=lastWidth>38
            sign.Size=UDim2.fromOffset(lastWidth,36)
        elseif lastCheck then
            lastCheck=nil
            label.Visible=true
            sign.Size=UDim2.fromOffset(138,36)
        end
        sign.Position=UDim2.fromOffset(goal.X,goal.Y)
        arrow.Position,arrow.Rotation=pin,angle
        sign.Visible=true
    end
    local connection
    screen.Destroying:Once(function()
        if connection then connection:Disconnect() end
        clear()
        folder:Destroy()
    end)
    return function(key,name)
        if target==key then return end
        clear()
        target=key
        if connection then connection:Disconnect() connection=nil end
        if target then
            label.Text=name

            elapsed=1
            connection=Run.RenderStepped:Connect(update)
        end
    end
end
return Trail
