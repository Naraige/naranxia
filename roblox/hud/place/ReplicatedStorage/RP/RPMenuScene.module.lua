-- Every page looks out on the live game world, behind a dark veil.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local UI=require(RP.RPRobloxUI)
local hex=Color3.fromHex
local Scene={}
-- A transparent window onto the current map. Leave the live camera (and
-- its zoom, subject and collision handling) alone. Mask only the local
-- avatar, whose front view is already in the CharacterPortrait viewport.
local function hideSelf(player)
    local char=player and player.Character
    if not char then return end
    local saved={}
    local function restore(o,state)
        state.link:Disconnect()
        if o.Parent and o[state.key]==state.hidden then o[state.key]=state.prior end
        saved[o]=nil
    end
    local function hide(o)
        if saved[o] or not o:IsDescendantOf(char) then return end
        local property,value
        if o:IsA("BasePart") or o:IsA("Decal") then
            property,value="LocalTransparencyModifier",1
        elseif o:IsA("SurfaceGui") then
            property,value="Enabled",false
        elseif o:IsA("BillboardGui") then
            property,value="PlayerToHideFrom",player
        else
            return
        end
        local state={key=property,prior=o[property],hidden=value}
        saved[o]=state
        o[property]=value
        -- The camera can change first-person transparency while the menu
        -- is open. Remember the most recent value to restore on close.
        state.link=o:GetPropertyChangedSignal(property):Connect(function()
            if o[property]~=value then
                state.prior=o[property]
                o[property]=value
            end
        end)
    end
    for _,o in char:GetDescendants() do hide(o) end
    local added=char.DescendantAdded:Connect(hide)
    local removed=char.DescendantRemoving:Connect(function(o)
        if saved[o] then restore(o,saved[o]) end
    end)
    return function()
        added:Disconnect()
        removed:Disconnect()
        for o,state in saved do restore(o,state) end
    end
end

local release
local function liveBackground(bg,window,inventory,portrait)
    bg.BackgroundColor3=UI.color.page
    bg.BackgroundTransparency=inventory and .07 or .16
    local gui=window:FindFirstAncestorOfClass("ScreenGui")
    if not gui or gui.Name~="RPMenu" then return end
    local player=game:GetService("Players").LocalPlayer
    local backdrop=bg:FindFirstAncestorOfClass("ScreenGui")
    local restore,subject
    local function sync()
        local visible=gui.Enabled and bg.Visible and window:IsDescendantOf(gui)
            and (not backdrop or backdrop.Enabled)
        local char=visible and portrait and player and player.Character or nil
        if subject~=char then
            if restore then restore() restore=nil end
            subject=char
            if char then restore=hideSelf(player) end
        end
    end
    local links={}
    local function watch(obj,property)
        table.insert(links,obj:GetPropertyChangedSignal(property):Connect(sync))
    end
    watch(gui,"Enabled")
    if backdrop and backdrop~=gui then watch(backdrop,"Enabled") end
    watch(bg,"Visible")
    if player then watch(player,"Character") end
    local function stop()
        for _,link in links do link:Disconnect() end
        if restore then restore() restore=nil end
        if release==stop then release=nil end
    end
    release=stop
    window.Destroying:Once(stop)
    sync()
end

function Scene.back(bg,id,window)
    if release then release() end
    -- Pages with a portrait hide the avatar of the world behind it.
    liveBackground(bg,window or bg,id~="home",id=="home" or id=="bag")
end

function Scene.label(p,t,x,y,w,h,size,col,align,strong)
    local f=Instance.new("TextLabel")
    f.BackgroundTransparency=1 f.Position=K.U2(x,y) f.Size=K.U2(w,h)
    f.FontFace=UI.bold f.TextColor3=col or UI.color.text
    f.TextScaled=true f.TextXAlignment=align or Enum.TextXAlignment.Center
    f.Text=t
    local limit=Instance.new("UITextSizeConstraint")
    limit.MaxTextSize=math.max(9,math.round(size*1.68)) limit.MinTextSize=6 limit.Parent=f
    f.Parent=p return f
end

function Scene.shadow(p,cx,y,w)
    local f=K.R(p,cx-.48*w,y-w*.05,.96*w,.1*w,hex("03030A"),.91)
    local g=Instance.new("UIGradient")
    g.Type=Enum.GradientType.Elliptical
    g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.48,.35),NumberSequenceKeypoint.new(1,1)})
    g.Parent=f
end

Scene.avatar=require(RP.RPMenuAvatar)
return table.freeze(Scene)