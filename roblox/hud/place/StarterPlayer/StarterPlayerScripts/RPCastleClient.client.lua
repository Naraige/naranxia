-- Assemble and align all rooms before revealing the castle.
-- It tells the HUD where the player is: attributes Room (name shown under the clock), RoomKey and Level (the quarter's index).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local Castle = require(RP:WaitForChild("RPCastle"))

-- Bound construction bursts during entry. Count the time spent actually
-- building, not the frame spent waiting for the renderer.
local heartbeat=game:GetService("RunService").Heartbeat
local deadline=0
local function checkpoint()
    if os.clock()<deadline then return end
    -- Heartbeat supplies a whole frame interval, including the build time.
    local dt=heartbeat:Wait()
    deadline=os.clock()+math.clamp(.70*dt,.012,.022)
end
-- Only pass moving pieces to the ambient loop. Most of the castle is
-- masonry, so it never needs a second scan or a pending motion entry.
local motionNames={ChandelierCore=true,Flame=true,WindowGlow=true,BannerCloth=true,
    Stream=true,Ripple=true,WaterDetail=true,AmberLamp=true,Water=true,QuenchWater=true}
local function addLights(model)
    local Light=require(RP.RPLighting)
	for index,d in model:GetDescendants() do
		if index%256==0 then checkpoint() end
		local kind=d.ClassName
		if kind=="Texture" or not d.Parent then continue end
		if kind=="Part" or d:IsA("BasePart") then
			local name=d.Name
			if name=="HallWindow" or name=="LancetGlass" or name=="OculusGlass" or name=="FountainSound"
                or name=="Water" or name=="SkyLantern" or name=="Clerestory" then Light.detail(d) end
			if name=="FountainSound" then table.insert(Castle.fountains,d) end
            if motionNames[name] or d:GetAttribute("CourtWater") or d:GetAttribute("FireKind") or d:GetAttribute("AmberLamp") then
                table.insert(Castle.motionParts,d)
            end
		elseif kind=="ParticleEmitter" or kind=="Beam" or d:IsA("Light") then
			Light.collect(d)
			if kind=="PointLight" then table.insert(Castle.pointLights,d) end
		elseif kind=="Attachment" and d.Name=="Cascade" then
			table.insert(Castle.cascades,d)
		end
	end
	Light.ready()
end
local folder = Instance.new("Folder")
folder.Name = "Castle"
folder.Parent = workspace

local function here()
	local ch = lp.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	return root and root.Position or Castle.spawnCF().Position
end

-- the reign: banners and shields wear the colours of the faction that holds the throne, and change with it
local HttpService = game:GetService("HttpService")
local function reign()
	local ok, t = pcall(HttpService.JSONDecode, HttpService, RP:GetAttribute("Reign") or "")
	if not ok or type(t) ~= "table" or not t.c1 then t = { name = "The Crown", c1 = "2a3f8f", c2 = "e2b43c", pat = "chevron" } end
	return { name = t.name, c1 = Color3.fromHex(t.c1), c2 = Color3.fromHex(t.c2), pat = t.pat or "pale" }
end
local R=Castle.kit()
local H=reign()
R.HERALD,R.W3.HERALD=H,H
local mounted,dirty,queued=false,false,false
-- Coalesce rapid throne changes. Yield between objects so movement, water
-- and fire still get their frames while the castle takes its new colours.
local function requestPaint()
    if not mounted then dirty=true return end
    if queued then return end
    queued=true
    task.defer(function()
        queued=false
        local target=H
        local deadline=os.clock()+.002
        local function proceed()
            if H~=target or not folder.Parent then return false end
            if os.clock()>=deadline then
                task.wait()
                deadline=os.clock()+.002
            end
            return H==target and folder.Parent~=nil
        end
        if not proceed() then return end
        R.repaint(target,folder,proceed)
        if proceed() then R.W3.repaint(target,folder,proceed) end
    end)
end
RP:GetAttributeChangedSignal("Reign"):Connect(function()
    local nextHerald=reign()
    if H.c1==nextHerald.c1 and H.c2==nextHerald.c2 and H.pat==nextHerald.pat then
        H.name=nextHerald.name
        return
    end
    H=nextHerald
    R.HERALD,R.W3.HERALD=H,H
    requestPaint()
end)
-- Detached rooms are absent from CollectionService until mounted.
local function castlePaintReady()
    mounted=true
    if dirty then dirty=false requestPaint() end
end

-- The card is passive during normal entry. It only takes input if both
-- construction attempts fail, and each user retry has the same limit.
local card,button,bar,paintProgress
local function status(name,ratio,failed)
    if not card then
        local gui=lp:FindFirstChildOfClass("PlayerGui")
        if not gui then return end
        card=Instance.new("ScreenGui")
        card.Name="CastleEntry"
        card.ResetOnSpawn=false
        card.DisplayOrder=35
        button=Instance.new("TextButton")
        button.AnchorPoint=Vector2.new(.5,.5)
        button.Position=UDim2.fromScale(.5,.69)
        button.Size=UDim2.fromOffset(248,44)
        button.BackgroundColor3=Color3.fromHex("1C1D21")
        button.BackgroundTransparency=.08
        button.BorderSizePixel=0
        button.TextColor3=Color3.fromHex("F7F7F8")
        button.Font=Enum.Font.Arcade
        button.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint")
        limit.MaxTextSize=15
        limit.Parent=button
        local padding=Instance.new("UIPadding")
        padding.PaddingLeft=UDim.new(0,8)
        padding.PaddingRight=UDim.new(0,8)
        padding.Parent=button
        button.Parent=card
        local stroke=Instance.new("UIStroke")
        stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
        stroke.Color=Color3.fromHex("4A4C55")
        stroke.Parent=button
        bar=Instance.new("Frame")
        bar.AnchorPoint=Vector2.new(0,1)
        bar.Position=UDim2.fromScale(0,1)
        bar.BorderSizePixel=0
        bar.BackgroundColor3=Color3.fromHex("F7F7F8")
        bar.Parent=button
        -- Loading never depends on a graphics allocation or the artwork module.
        local ok,update=pcall(function()
            return require(RP.RPArrivalArt)(card,button,bar)
        end)
        if ok then paintProgress=update end
        card.Parent=gui
    end
    button.Active=failed==true
    button.Selectable=failed==true
    button.AutoButtonColor=failed==true
    button.Text=failed and "Load failed  •  Retry" or "Loading  •  "..name
    local fill=math.clamp(ratio,0,1)
    if paintProgress then
        local ok=pcall(paintProgress,fill,failed)
        if ok then return end
        paintProgress=nil
    end
    bar.Size=UDim2.new(fill,0,0,3)
end

local function prepare()
    local stages=#Castle.ORDER+8
    local step=0
    local function stage(name)
        step+=1
        status(name,step/stages)
    end
    local started=os.clock()
    deadline=started+.012
    local castle=Castle.assemble(true,checkpoint,stage)
    folder:SetAttribute("AssemblyMillis",math.round((os.clock()-started)*1000))
    for _,key in {"FittedCastle","FusedBlocks","TrimBlocks","TrimSolids"} do
        folder:SetAttribute(key,castle:GetAttribute(key))
    end
    -- Keep access gates in place before mounting any shop.
    local ok,err=pcall(function()
        require(RP.RPResidents).hallAccess(castle["Grand Hall"],lp,requestPaint)
    end)
    if not ok then
        castle:Destroy()
        error(err,0)
    end
    stage("Lighting")
    local lit,reason=xpcall(addLights,debug.traceback,castle)
    if not lit then warn("Castle lighting",reason) end
    stage("Entering")
    return castle
end

task.spawn(function()
    local tries=0
    local castle
    repeat
        local ok,result=pcall(prepare)
        if ok then castle=result break end
        warn("Castle assembly",result)
        tries+=1
        if tries<2 then
            status("Retrying",0)
            task.wait(.75)
        else
            if not card then lp:WaitForChild("PlayerGui") end
            status("",0,true)
            if game:GetService("UserInputService").GamepadEnabled then
                game:GetService("GuiService").SelectedObject=button
            end
            button.Activated:Wait()
            tries=0
        end
    until not lp.Parent
    if not castle then return end
    -- Mount the hall first. Group smaller rooms in the same frame.
    for _,section in castle:GetChildren() do
        section.Parent=folder
        checkpoint()
    end
    castle:Destroy()
    castlePaintReady()
    if card then card:Destroy() end
    lp:SetAttribute("CastleReady",true)
    local arena=folder:FindFirstChild(Castle.ROOMS.training.name)
    if arena then task.defer(function() require(RP.RPArenaFlags).start(arena) end) end
	task.defer(function() require(RP:WaitForChild("RPCourtLive"))(folder,Castle) end)
	task.defer(function() require(RP.RPResidentMotion).start(folder) end)
    task.defer(function()
        if folder.Parent then require(RP:WaitForChild("RPRevelry")).mount(folder,Castle,lp) end
    end)
end)

-- where the player is
task.spawn(function()
    local lastRoot,lastPosition
	while true do
		local ch = lp.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
        if root and root==lastRoot and root.Position==lastPosition then
            task.wait(.08)
            continue
        end
        lastRoot,lastPosition=root,root and root.Position
		local key, li, place
		if root then key, li, place = Castle.where(root.Position) end
		local name = place or ""
		if lp:GetAttribute("Room") ~= name then lp:SetAttribute("Room", name) end
		if lp:GetAttribute("RoomKey") ~= (key or "") then lp:SetAttribute("RoomKey", key or "") end
		if li and lp:GetAttribute("Level") ~= li then lp:SetAttribute("Level", li) end
		task.wait(.08)
	end
end)
