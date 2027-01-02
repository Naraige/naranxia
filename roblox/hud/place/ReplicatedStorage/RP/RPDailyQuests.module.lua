-- © 2026 Naranxia • Naraige. All rights reserved.
-- Three stable save slots. The server and HUD resolve the same frozen
-- programme using the saved UTC day. No randomness or inventory reads.
local Daily={}
local DAY=86400
local VERSION=3
local SAFETY={[2]=30,[3]=300}
Daily.keys=table.freeze({"daily","weapons","armour"})
Daily.unit=50
local captions={
    daily={"Rolls","Any gear, manual or auto"},
    weapons={"Weapons","Roll any weapon"},
    armour={"Armour","Roll any suit of armour"},
    distinct={"Different gear","Different items today"},
    pairs={"Gear pairs","One weapon + one suit"},
}
local function row(id,kind,goal,award)
    local label=captions[kind]
    return table.freeze({id=id,kind=kind,goal=goal,award=award,name=label[1],detail=label[2]})
end

local legacy=table.freeze({row("daily","daily",3,50),row("weapons","weapons",3,50),row("armour","armour",3,50)})
-- The focus switches every day. Repeating the five patterns with the
-- opposite focus gives ten days before the same combination returns.
local patterns={
    {20,8,6}, {24,10,5,"distinct"}, {28,11,7,"pairs"},
    {26,10,9}, {30,12,7,"distinct"},
}
-- Version 3 asks for about half an hour of rolls and pays accordingly.
local harder={
    {400,150,110}, {450,170,12,"distinct"}, {500,190,110,"pairs"},
    {550,210,150}, {600,230,16,"distinct"},
}
local cycles={}
for version,set in {[2]={patterns,50,100},[3]={harder,300,600}} do
local patterns,small,large=set[1],set[2],set[3]
local cycle={}
for day=0,#patterns*2-1 do
    local p=patterns[day%#patterns+1]
    local focus=day%2==0 and "weapons" or "armour"
    local function taskFor(id)
        if id==focus then return row(id,id,p[2],small) end
        return row(id,p[4] or id,p[3],small)
    end
    cycle[day+1]=table.freeze({row("daily","daily",p[1],large),taskFor("weapons"),taskFor("armour")})
end
cycles[version]=table.freeze(cycle)
end
-- One bigger quest a week, the same for everyone, from Monday 00:00 UTC.
local weeks=table.freeze({
    table.freeze({kind="rolls",goal=5000,award=6000,name="Weekly rolls",detail="Roll 5 000 times this week"}),
    table.freeze({kind="rare",goal=1200,award=6000,name="Weekly rares",detail="Roll 1 200 Rare items or better"}),
    table.freeze({kind="weapons",goal=2400,award=6000,name="Weekly weapons",detail="Roll 2 400 weapons this week"}),
    table.freeze({kind="armour",goal=2400,award=6000,name="Weekly armour",detail="Roll 2 400 suits of armour"}),
})
Daily.weeklyPotions=5
function Daily.week(day) return math.floor((day+3)/7) end
function Daily.weekEnds(now) return ((Daily.week(math.floor(now/DAY))+1)*7-3)*DAY end
function Daily.weekly(week) return weeks[week%#weeks+1] end
function Daily.newWeek(day) return {week=Daily.week(day),n=0} end
-- Returns true on the roll that completes the quest.
function Daily.advanceWeek(w,category,tier)
    local plan=Daily.weekly(w.week)
    if w.n<0 then return false end
    local kind=plan.kind
    if kind=="rolls" or kind==category or (kind=="rare" and (tier or 1)>=3) then w.n+=1 end
    if w.n>=plan.goal then w.n=-1 return true end
    return false
end

function Daily.new(day)
    return {day=day,v=VERSION,daily=0,weapons=0,armour=0}
end
function Daily.plan(d)
    local cycle=d and cycles[d.v]
    if cycle and type(d.day)=="number" then
        return cycle[d.day%#cycle+1]
    end
    return legacy
end
-- Active saves retain their old prices and targets until the next reset.
function Daily.started(d)
    if d.v~=nil then return true end
    for _,id in Daily.keys do
        if d[id] and d[id]~=0 then return true end
    end
    return false
end

function Daily.completed(d,now)
    if type(d)~="table" or d.day~=math.floor(now/DAY) then return 0 end
    local done=0
    for _,def in Daily.plan(d) do
        local n=d[def.id]
        if n==-1 or n==def.goal then done+=1 end
    end
    return done
end

-- Project tomorrow's empty tracker at the boundary, even if a replicated
-- profile or a pending roll receipt still refers to the previous day.
function Daily.rows(d,now,includeDone)
    local rows={}
    local today=math.floor(now/DAY)
    if type(d)~="table" or type(d.day)~="number" or d.day>today then return rows end
    local weekly=type(d.weekly)=="table" and d.weekly or nil
    if d.day<today then d=Daily.new(today) end
    for _,def in Daily.plan(d) do
        local n=d[def.id]
        if type(n)~="number" then continue end
        local done=n==-1 or n==def.goal
        if done and not includeDone then continue end
        local r=table.clone(def)
        r.done=done
        r.count=done and def.goal or math.clamp(n,0,def.goal)
        if def.kind=="distinct" and not done then
            r.detail="Or "..(d.attempts or 0).." / "..(SAFETY[d.v] or 30).." total rolls"
        elseif def.kind=="pairs" and not done then
            r.detail="Weapons "..(d.blades or 0).."/"..def.goal.."  ·  Armour "..(d.suits or 0).."/"..def.goal
        end
        table.insert(rows,r)
    end
    if weekly and type(weekly.n)=="number" then
        local week=Daily.week(today)
        local n=weekly.week==week and weekly.n or 0
        if n>=0 or includeDone then
            local plan=Daily.weekly(week)
            local r=table.clone(plan)
            r.id="weekly" r.done=n<0 r.count=n<0 and plan.goal or math.min(n,plan.goal)
            table.insert(rows,r)
        end
    end
    return rows
end

-- One call per actual grant, before auto-sale. IDs refer to the model,
-- never a copy code. At most six distinct IDs survive in a saved profile.
function Daily.advance(d,category,itemId)
    for _,def in Daily.plan(d) do
        local id,kind,goal=def.id,def.kind,def.goal
        local n=d[id]
        if type(n)~="number" or n<0 or n>=goal then continue end
        if kind=="daily" or kind==category then
            n+=1
        elseif kind=="distinct" then
            d.attempts=(d.attempts or 0)+1
            if type(itemId)=="string" and itemId~="" then
                d.seen=d.seen or {}
                if not d.seen[itemId] then
                    d.seen[itemId]=true
                    n+=1
                end
            end
            -- A completed index or a run of repeats can never block luck.
            if d.attempts>=(SAFETY[d.v] or 30) then n=goal end
            if n==goal then d.seen=nil d.attempts=nil end
        elseif kind=="pairs" then
            local field=category=="weapons" and "blades" or "suits"
            d[field]=math.min(goal,(d[field] or 0)+1)
            n=math.min(d.blades or 0,d.suits or 0)
            if n==goal then d.blades=nil d.suits=nil end
        end
        d[id]=n
    end
end

return table.freeze(Daily)
