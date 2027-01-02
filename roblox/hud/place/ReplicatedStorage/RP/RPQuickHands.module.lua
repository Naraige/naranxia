-- The two tiles and their keyboard shortcuts use the same combat checks.
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Items=require(script.Parent.RPItems)
local player=game.Players.LocalPlayer
local Hands={}
local slots={"weapon","ranged"}
local uiBindings={}
local buttons={}
local UI=require(script.Parent.RPRobloxUI)
local C=UI.color

function Hands.bind(context,switch)
    for i,slot in slots do
        local function bind(name,button)
            local action=Instance.new("InputAction")
            action.Name=name
            action.Type=Enum.InputActionType.Bool
            action.Parent=context
            action.Pressed:Connect(function() switch(slot,button) end)
            return action
        end
        local keyAction=bind("Quick"..i,false)
        for _,key in (i==1 and {Enum.KeyCode.One,Enum.KeyCode.KeypadOne} or {Enum.KeyCode.Two,Enum.KeyCode.KeypadTwo}) do
            local binding=Instance.new("InputBinding")
            binding.KeyCode=key
            binding.Parent=keyAction
        end
        local binding=Instance.new("InputBinding")
        binding.UIButton=buttons[i]
        binding.Parent=bind("SelectHand"..i,true)
        uiBindings[i]=binding
    end
end

function Hands.mount(layer,gear,w,h,scale,touch,pad,itemView,phone)
    for i=1,2 do
        buttons[i]=nil
        if uiBindings[i] then uiBindings[i].UIButton=nil end
    end
    local size=touch and math.clamp(math.ceil(55/(scale*2)),32,40) or 34
    if phone then size=math.floor(phone.hands/(scale*2)) end
    local bottom=phone and math.ceil(phone.pad/(scale*2)) or touch and 8 or 6
    local width=size*2+4
    local center=phone and phone.handsCenter/(scale*2) or w*.5
    local bar=K.box(layer,center-width*.5,h-bottom-size,width,size)
    bar.Name="QuickHands"
    local cells,connections={},{}
    local function on(obj,attr,fn)
        table.insert(connections,obj:GetAttributeChangedSignal(attr):Connect(fn))
    end
    for i,slot in slots do
        local item=Items.byId[gear[slot] or ""]
        local x=(i-1)*(size+4)
        local tile=K.R(bar,x,0,size,size,C.page,1-UI.glass)
        tile.Name=i==1 and "Melee" or "Ranged"
        tile:SetAttribute("Illuminated",true)
        UI.round(tile,10)
        local edge=UI.line(tile)
        edge.ZIndex=3
        if item and item.uv and item.kind==slot then
            itemView(tile,3,3,size-6,size-6,item,"base",false)
            local hit=Instance.new("TextButton")
            hit.Name="Select"..tile.Name
            hit.Text="" hit.BackgroundTransparency=1
            hit.Size=UDim2.fromScale(1,1) hit.ZIndex=4
            hit.Parent=tile
            buttons[i]=hit
            if uiBindings[i] then uiBindings[i].UIButton=hit end
            local mark=UI.round(K.R(tile,8,size-4.4,size-16,1.5,C.text),2)
            mark.Name="Recovery"
            cells[i]={tile=tile,mark=mark,full=mark.Size,edge=edge}
            UI.hover(hit,function(on) tile.BackgroundColor3=on and C.press or cells[i] and cells[i].selected and C.raised or C.page end)
        else
            K.R(tile,size/2-3,size/2-.5,6,1,C.faint)
        end
        if not touch and not pad then
            UI.label(tile,"Key",tostring(i),7,3,18,18,15,C.text,true).ZIndex=5
        end
    end
    -- Reuse the underline. It refills during recovery, even when a
    -- player changes hands mid-swing. No new icon or separate countdown.
    local bodyLinks={}
    local function clearBody()
        for _,signal in bodyLinks do signal:Disconnect() end
        table.clear(bodyLinks)
    end
    local function refill(c,cell)
        if cell.recovery then cell.recovery:Cancel() cell.recovery=nil end
        cell.mark.Size=cell.full
        if not c or not cell.mark.Visible then return end
        local ready=c:GetAttribute("NextStrikeAt") or 0
        local duration=c:GetAttribute("RecoverySpan") or 0
        local predicted=c:GetAttribute("LocalStrikeReady") or 0
        if predicted>ready then
            ready=predicted
            duration=ready-(c:GetAttribute("LocalStrikeTime") or predicted)
        end
        local left=ready-workspace:GetServerTimeNow()
        if left<=0 or duration<=0 or player:GetAttribute("P_rm")==true then return end
        local u=math.clamp(1-left/duration,.045,1)
        local endSize=cell.full
        cell.mark.Size=UDim2.new(endSize.X.Scale*u,math.round(endSize.X.Offset*u),endSize.Y.Scale,endSize.Y.Offset)
        cell.recovery=game:GetService("TweenService"):Create(cell.mark,TweenInfo.new(left,Enum.EasingStyle.Linear),{Size=endSize})
        cell.recovery:Play()
    end
    local function highlight()
        local active=Items.active({gear=gear,activeHand=player:GetAttribute("ActiveHand")})
        local out=player.Character and player.Character:GetAttribute("Drawn")
        for i,cell in cells do
            local selected=active and active.kind==slots[i]
            cell.selected=selected
            cell.tile.BackgroundColor3=selected and C.raised or C.page
            cell.edge.Color=selected and C.text or C.line
            cell.edge.Transparency=selected and 0 or UI.hair
            cell.edge.Thickness=selected and 2 or 1
            cell.mark.Visible=out and selected or false
            refill(player.Character,cell)
        end
    end
    local function reserve()
        local inset=bar.Visible and math.ceil((bottom+size+4)*scale*2) or 0
        if player:GetAttribute("HandsInset")~=inset then player:SetAttribute("HandsInset",inset) end
    end
    bar:SetAttribute("Equipped",next(cells)~=nil)
    bar.Visible=next(cells)~=nil
    bar:GetPropertyChangedSignal("Visible"):Connect(reserve)
    on(player,"ActiveHand",highlight)
    on(player,"P_rm",highlight)
    local function bindBody(char)
        clearBody()
        if char then
            for _,key in {"Drawn","NextStrikeAt","RecoverySpan","LocalStrikeReady"} do
                table.insert(bodyLinks,char:GetAttributeChangedSignal(key):Connect(highlight))
            end
        end
        highlight()
    end
    table.insert(connections,player.CharacterAdded:Connect(bindBody))
    table.insert(connections,player.CharacterRemoving:Connect(clearBody))
    bindBody(player.Character)
    bar.Destroying:Once(function()
        clearBody()
        for _,c in connections do c:Disconnect() end
        for i,cell in cells do
            if cell.recovery then cell.recovery:Cancel() end
            local hit=buttons[i]
            if hit and hit.Parent==cell.tile then
                buttons[i]=nil
                if uiBindings[i] then uiBindings[i].UIButton=nil end
            end
        end
    end)
    reserve()
    return bar
end
return Hands
