-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- One random event every hour at :30, for five minutes. Every server draws
-- the same one. The attribute HourEvent = "key|end" carries it everywhere:
-- RPRollTree.event reads it, rolls and wild bottles follow.
local Events={at=1800,duration=300}
Events.list=table.freeze({
    table.freeze({key="luck",name="Lucky Stars",text="×2 Luck for 5 minutes"}),
    table.freeze({key="gold",name="Golden Hour",text="×2 crowns per roll for 5 minutes"}),
    table.freeze({key="speed",name="Swift Winds",text="Rolls 30% faster for 5 minutes"}),
    table.freeze({key="divine",name="Divine Light",text="×2 Divine odds for 5 minutes"}),
    table.freeze({key="rain",name="Potion Rain",text="Potions fall all over the castle"}),
})
-- A shuffled deck: each of the five comes once in five hours, and the first of
-- a deck is never the last of the one before.
local function deck(n)
    local order={}
    for i in Events.list do order[i]=i end
    local rng=Random.new(n*7919+13)
    for i=#order,2,-1 do
        local j=rng:NextInteger(1,i)
        order[i],order[j]=order[j],order[i]
    end
    return order
end
function Events.pick(hour)
    local n=#Events.list
    local round=math.floor(hour/n)
    local order,before=deck(round),deck(round-1)
    if order[1]==before[n] then order[1],order[2]=order[2],order[1] end
    return Events.list[order[hour%n+1]]
end
function Events.current(now)
    local since=now%3600-Events.at
    if since<0 or since>=Events.duration then return nil end
    local start=now-since
    return Events.pick(math.floor(now/3600)),start+Events.duration
end
function Events.start(rp)
    local studio=game:GetService("RunService"):IsStudio()
    local live
    task.spawn(function()
        while true do
            local now=workspace:GetServerTimeNow()
            local event,ends=Events.current(now)
            -- Studio can try one at once: TestEvent = "luck", "rain"…
            local wanted=studio and rp:GetAttribute("TestEvent")
            if wanted then
                for _,e in Events.list do if e.key==wanted then event,ends=e,math.floor(now/Events.duration+1)*Events.duration end end
            end
            local value=event and event.key.."|"..math.floor(ends) or nil
            if value~=live then
                live=value
                rp:SetAttribute("HourEvent",value)
                if event then rp:SetAttribute("Crier",event.name.."  ·  "..event.text.."|"..os.clock()) end
            end
            task.wait(.5)
        end
    end)
end
return table.freeze(Events)
