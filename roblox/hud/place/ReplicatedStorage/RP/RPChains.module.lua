-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- The chain of a prisoner. A short one joins the two cuffs, a long one runs
-- from them to the hand of the guard. Drawn by each client, no physics.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Chains={count=14,range=170}
local iron,worn=Color3.fromRGB(96,103,122),Color3.fromRGB(62,67,82)
local folder
local sets={}
local function links(n)
    local list={}
    for i=1,n do
        local p=Instance.new("Part")
        p.Name="ChainLink"
        p.Anchored=true
        p.CanCollide=false p.CanQuery=false p.CanTouch=false
        p.Material=Enum.Material.Metal
        p.Color=i%2==0 and iron or worn
        p.Parent=folder
        list[i]=p
    end
    return list
end
-- Links hang on a shallow curve and turn a quarter from one to the next.
local function hang(list,a,b,sag)
    local n=#list
    local function at(t) return a:Lerp(b,t)-Vector3.yAxis*(4*sag*t*(1-t)) end
    for i,p in list do
        local from,to=at((i-1)/n),at(i/n)
        local span=(to-from).Magnitude
        if span<.01 then span=.01 to=from+Vector3.yAxis*.01 end
        local up=math.abs((to-from).Unit.Y)>.98 and Vector3.xAxis or Vector3.yAxis
        p.Size=Vector3.new(.2,.08,span+.07)
        p.CFrame=CFrame.lookAt((from+to)*.5,to,up)*CFrame.Angles(0,0,i%2*math.pi*.5)
    end
end
local function clear(set,key)
    for _,p in set[key] or {} do p:Destroy() end
    set[key]=nil
end
local function wrist(char,name)
    local arm=char:FindFirstChild(name)
    return arm and arm.CFrame*Vector3.new(0,-.67,-.2)
end
function Chains.drop(char)
    local set=sets[char]
    if not set then return end
    clear(set,"short") clear(set,"long")
    sets[char]=nil
end
-- char wears the cuffs. holder is the character of the guard, or nil in a cell.
function Chains.draw(char,holder)
    local a,b=wrist(char,"Left Arm"),wrist(char,"Right Arm")
    if not a or not b then Chains.drop(char) return end
    if not folder or not folder.Parent then
        folder=Instance.new("Folder")
        folder.Name="PrisonerChains"
        folder.Parent=workspace
    end
    local set=sets[char]
    if not set then set={} sets[char]=set end
    set.short=set.short or links(4)
    hang(set.short,a,b,.12)
    local arm=holder and holder:FindFirstChild("Right Arm")
    if not arm then clear(set,"long") return end
    set.long=set.long or links(Chains.count)
    local hand=arm.CFrame*Vector3.new(0,-.86,-.1)
    local middle=(a+b)*.5-Vector3.yAxis*.1
    -- A slack chain hangs low, a stretched one is almost straight.
    hang(set.long,hand,middle,math.clamp((5.4-(hand-middle).Magnitude)*.3,.06,1))
end
function Chains.start()
    Run.PreRender:Connect(function()
        local eye=workspace.CurrentCamera.CFrame.Position
        local seen={}
        for _,p in Players:GetPlayers() do
            local char=p.Character
            local root=char and char:FindFirstChild("HumanoidRootPart")
            if not root or not char:GetAttribute("Cuffed") or (root.Position-eye).Magnitude>Chains.range then continue end
            local guard=Players:GetPlayerByUserId(p:GetAttribute("EscortedBy") or 0)
            seen[char]=true
            Chains.draw(char,guard and guard.Character)
        end
        for char in sets do if not seen[char] and not char:GetAttribute("ChainSample") then Chains.drop(char) end end
    end)
end
return Chains
