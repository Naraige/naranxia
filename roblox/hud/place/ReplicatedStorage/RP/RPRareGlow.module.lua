-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- A Mythic, Relic or Divine drop lights the edges of the screen in the
-- colour of its rarity, over the HUD and over any open page.
local Tween=game:GetService("TweenService")
local RP=script.Parent
local Items=require(RP.RPItems)
local UI=require(RP.RPRobloxUI)
local Glow={}
local gui
local serial=0
local function screen(player)
    if gui and gui.Parent then return gui end
    gui=Instance.new("ScreenGui")
    gui.Name="RareGlow"
    gui.ResetOnSpawn=false
    gui.IgnoreGuiInset=true
    gui.ScreenInsets=Enum.ScreenInsets.None
    gui.DisplayOrder=60
    gui.Parent=player:WaitForChild("PlayerGui")
    return gui
end
-- Four soft bands that fade towards the middle, and a fine line at the rim.
local function bands(parent,color,depth)
    local list={}
    for i,side in {{0,0,1,depth,90},{0,1-depth,1,depth,-90},{0,0,depth*.62,1,0},{1-depth*.62,0,depth*.62,1,180}} do
        local f=Instance.new("Frame")
        f.Name="Band"..i
        f.BorderSizePixel=0
        f.BackgroundColor3=color
        f.BackgroundTransparency=1
        f.Position=UDim2.fromScale(side[1],side[2])
        f.Size=UDim2.fromScale(side[3],side[4])
        f.Active=false
        local g=Instance.new("UIGradient")
        g.Rotation=side[5]
        g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.35,.55),NumberSequenceKeypoint.new(1,1)})
        g.Parent=f
        f.Parent=parent
        table.insert(list,f)
    end
    return list
end
function Glow.show(player,item,chance)
    if item.tier<6 then return end
    local parent=screen(player)
    serial+=1
    local mine=serial
    parent:ClearAllChildren()
    local color=Color3.fromHex(Items.tint[item.tier])
    local strong=item.tier-5 -- 1 Mythic, 2 Relic, 3 Divine
    local still=player:GetAttribute("P_rm")==true
    local hold=2.2+strong*.9
    local parts=bands(parent,color,.16+.05*strong)
    local rim=Instance.new("Frame")
    rim.Name="Rim" rim.BackgroundTransparency=1 rim.Size=UDim2.fromScale(1,1) rim.Active=false
    local line=UI.line(rim,color,1,3+strong)
    rim.Parent=parent
    local label=Instance.new("TextLabel")
    label.Name="Rarity"
    label.BackgroundTransparency=1
    label.AnchorPoint=Vector2.new(.5,0)
    label.Position=UDim2.new(.5,0,.17,0)
    label.Size=UDim2.new(.7,0,0,64)
    label.FontFace=UI.bold
    label.RichText=true
    label.TextScaled=true
    local cap=Instance.new("UITextSizeConstraint",label) cap.MaxTextSize=30
    label.TextColor3=Color3.new(1,1,1)
    label.Text=("<font color=\"#%s\">%s</font>\n%s%s"):format(Items.tint[item.tier],Items.quality[item.tier]:upper(),item.name,chance and "  ·  "..chance or "")
    label.TextTransparency=1
    local stroke=Instance.new("UIStroke",label) stroke.Color=Color3.fromHex("121215") stroke.Thickness=2 stroke.Transparency=1
    label.Parent=parent
    local function to(seconds,band,edge,text)
        local info=TweenInfo.new(seconds,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
        for _,f in parts do Tween:Create(f,info,{BackgroundTransparency=band}):Play() end
        Tween:Create(line,info,{Transparency=edge}):Play()
        Tween:Create(label,info,{TextTransparency=text}):Play()
        Tween:Create(stroke,info,{Transparency=text}):Play()
    end
    task.spawn(function()
        to(.18,.12,0,0)
        task.wait(.3)
        if not still then
            for _=1,strong do
                if serial~=mine then return end
                to(.45,.5,.35,0)
                task.wait(.45)
                if serial~=mine then return end
                to(.3,.15,0,0)
                task.wait(.3)
            end
        end
        task.wait(hold*.45)
        if serial~=mine then return end
        to(.9,1,1,1)
        task.wait(1)
        if serial==mine then parent:ClearAllChildren() end
    end)
end
return table.freeze(Glow)
