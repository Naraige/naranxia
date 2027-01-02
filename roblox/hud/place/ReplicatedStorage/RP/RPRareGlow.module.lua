-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- A Mythic, Relic or Divine drop draws one fine line around the screen in the
-- colour of its rarity. Nothing else: no light, no text, no movement.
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
function Glow.show(player,item)
    if item.tier<6 then return end
    local parent=screen(player)
    serial+=1
    local mine=serial
    parent:ClearAllChildren()
    local rim=Instance.new("Frame")
    rim.Name="Rim"
    rim.BackgroundTransparency=1
    rim.Size=UDim2.fromScale(1,1)
    rim.Active=false
    local black=Items.fill[item.tier]
    local line=UI.line(rim,Color3.fromHex(black or Items.tint[item.tier]),1,black and 7 or 2)
    rim.Parent=parent
    Tween:Create(line,TweenInfo.new(.35,Enum.EasingStyle.Sine),{Transparency=.15}):Play()
    task.delay(2.4,function()
        if serial~=mine then return end
        Tween:Create(line,TweenInfo.new(.8,Enum.EasingStyle.Sine),{Transparency=1}):Play()
        task.wait(.9)
        if serial==mine then parent:ClearAllChildren() end
    end)
end
return table.freeze(Glow)
