-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Three dots over the head of whoever is writing in the chat. The server only
-- passes on "writing" or "not writing", never a word of the message.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Chat=game:GetService("TextChatService")
local UI=require(script.Parent:WaitForChild("RPRobloxUI"))
local Typing={}
local function bubble(head)
    local g=Instance.new("BillboardGui")
    g.Name="TypingBubble"
    g.Size=UDim2.fromScale(1.5,.78)
    g.SizeOffset=Vector2.new(0,.5)
    g.LightInfluence=0 g.MaxDistance=90 g.ResetOnSpawn=false
    local tag=head:FindFirstChild("NameTag")
    local base=tag and tag:IsA("BillboardGui") and tag.StudsOffsetWorldSpace.Y+tag.Size.Y.Scale or head.Size.Y/2+.5
    g.StudsOffsetWorldSpace=Vector3.new(0,base+.1,0)
    local card=Instance.new("Frame")
    card.Name="Card" card.BorderSizePixel=0
    card.BackgroundColor3=UI.color.text
    card.Size=UDim2.fromScale(1,.82)
    UI.round(card,UDim.new(.5,0))
    card.Parent=g
    local tail=Instance.new("Frame")
    tail.Name="Tail" tail.BorderSizePixel=0 tail.BackgroundColor3=UI.color.text
    tail.AnchorPoint=Vector2.new(.5,.5) tail.Position=UDim2.fromScale(.5,.82) tail.Size=UDim2.fromScale(.13,.25) tail.Rotation=45
    tail.Parent=g
    local dots={}
    for i=1,3 do
        local d=Instance.new("Frame")
        d.Name="Dot" d.BorderSizePixel=0 d.BackgroundColor3=UI.color.page
        d.AnchorPoint=Vector2.new(.5,.5) d.Position=UDim2.fromScale(.27+.23*(i-1),.5) d.Size=UDim2.fromScale(.13,.3)
        UI.round(d,UDim.new(.5,0))
        d.Parent=card
        dots[i]=d
    end
    g.Parent=head
    return g,dots
end
function Typing.start(player,remote)
    local shown={} -- character -> {gui,dots}
    local links={}
    local function paint(character)
        local on=character:GetAttribute("Typing")==true and character.Parent~=nil
        local view=shown[character]
        if on and not view then
            local head=character:FindFirstChild("Head")
            if not head then return end
            local g,dots=bubble(head)
            shown[character]={gui=g,dots=dots}
        elseif not on and view then
            shown[character]=nil
            view.gui:Destroy()
        end
    end
    local function follow(other)
        local function body(character)
            character:GetAttributeChangedSignal("Typing"):Connect(function() paint(character) end)
            character.Destroying:Once(function()
                local view=shown[character]
                shown[character]=nil
                if view then view.gui:Destroy() end
            end)
            paint(character)
        end
        if other.Character then body(other.Character) end
        links[other]=other.CharacterAdded:Connect(body)
    end
    for _,other in Players:GetPlayers() do follow(other) end
    Players.PlayerAdded:Connect(follow)
    Players.PlayerRemoving:Connect(function(other)
        if links[other] then links[other]:Disconnect() links[other]=nil end
    end)
    Run.Heartbeat:Connect(function()
        if not next(shown) then return end
        local t=os.clock()*5
        for _,view in shown do
            for i,d in view.dots do
                local up=math.max(0,math.sin(t-i*.85))
                d.Position=UDim2.fromScale(d.Position.X.Scale,.54-.16*up)
                d.BackgroundTransparency=.45-.45*up
            end
        end
    end)
    -- The chat bar of Roblox says when it holds the cursor.
    local bar=Chat:FindFirstChildOfClass("ChatInputBarConfiguration") or Chat:WaitForChild("ChatInputBarConfiguration",20)
    if not bar then return end
    local sent=false
    local function tell()
        local on=bar.IsFocused==true
        if on==sent then return end
        sent=on
        remote:FireServer(on)
    end
    bar:GetPropertyChangedSignal("IsFocused"):Connect(tell)
    tell()
end
return table.freeze(Typing)
