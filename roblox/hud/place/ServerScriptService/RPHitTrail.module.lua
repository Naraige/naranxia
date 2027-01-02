-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Where every character stood during the last third of a second. A player
-- aims at what the screen shows, which is a little older than the server.
-- Positions are the server's own. Nothing here comes from a client.
local Trail={keep=.34,step=1/30}
local rows=setmetatable({},{__mode="k"})
function Trail.add(char,at,pos)
    local list=rows[char]
    if not list then list={} rows[char]=list end
    table.insert(list,{at,pos})
    while #list>2 and at-list[1][1]>Trail.keep do table.remove(list,1) end
end
function Trail.at(char,at)
    local list=rows[char]
    if not list or #list==0 then return end
    for i=#list,1,-1 do
        local a=list[i]
        if a[1]<=at then
            local b=list[i+1]
            if not b then return a[2] end
            return a[2]:Lerp(b[2],(at-a[1])/math.max(1e-4,b[1]-a[1]))
        end
    end
    return list[1][2]
end
-- How far back the attacker sees: the trip to the player and the smoothing of
-- the engine. Never more than a fifth of a second, whatever the connection.
function Trail.delay(ping)
    return math.clamp((ping or 0)+.05,.05,.2)
end
function Trail.start()
    local Players=game:GetService("Players")
    local elapsed=0
    game:GetService("RunService").Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed<Trail.step then return end
        elapsed=0
        local now=os.clock()
        for _,p in Players:GetPlayers() do
            local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            if root then Trail.add(p.Character,now,root.Position) end
        end
    end)
end
return Trail
