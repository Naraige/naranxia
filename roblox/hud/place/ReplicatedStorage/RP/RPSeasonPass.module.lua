-- Naranxia • The Crown Road. One point for each completed roll.
-- Both the reward track and the server read the same immutable schedule.
local Items=require(script.Parent.RPItems)
local Tree=require(script.Parent.RPRollTree)
local Pass={days=90,levels=50}
local prizes={
    [2]="watchSword", [5]="knightMan", [8]="groveSpear", [10]="elfScout",
    [13]="squireBlade", [15]="uvTemplar", [18]="crescentStaff", [20]="mageCrescent",
    [23]="jadeGuisarme", [25]="steel", [28]="vowBlade", [30]="templarMaster",
    [33]="furnaceBreaker", [35]="black", [38]="lilyBlade", [40]="lilyMarshal",
    [43]="ivoryBlade", [45]="angelAwakening", [48]="dawnLance", [49]="dawnPaladin",
}
local divine={}
for _,item in Items.LIST do
    if item.uv and item.tier==8 and Items.validRank(item,"24") then table.insert(divine,item.id) end
end
Pass.divine=table.freeze(divine)
local schedule={}
local threshold=0
local order=require(script.Parent:WaitForChild("RPPotions")).list
local turn=0
for level=1,Pass.levels do
    local cost=100+20*(level-1)
    threshold+=cost
    local row={level=level,threshold=threshold,cost=cost}
    if level==Pass.levels then
        row.kind="divine"
        row.tier=8
        row.name="Random Divine"
    elseif prizes[level] then
        row.kind="item"
        row.id=prizes[level]
        local item=Items.byId[row.id]
        row.tier=item.tier
        row.name=item.name
    else
        row.kind="potion"
        -- Bottles for the shelf: one at first, three near the end.
        local potion=order[turn%#order+1]
        turn+=1
        row.drink=potion.id
        row.count=1+math.floor((level-1)/20)
        row.name=potion.name
    end
    schedule[level]=table.freeze(row)
end
Pass.list=table.freeze(schedule)
Pass.maximum=threshold

function Pass.progress(s)
    local n=math.clamp(math.floor(tonumber(s and s.tasks) or 0),0,threshold)
    for i,row in schedule do
        if n<row.threshold then return i-1,n-row.threshold+row.cost,row.cost end
    end
    local last=schedule[Pass.levels].cost
    return Pass.levels,last,last
end

-- Keep earned but unclaimed levels on rollover. The old 250-roll counter
-- carries forward without manufacturing extra points or paying crowns twice.
function Pass.refresh(p,day)
    local id=math.floor(day/Pass.days)
    local s=p.season
    if type(s)~="table" or type(s.id)~="number" then
        s={id=id,tasks=0,claimed=0}
    elseif s.id<id then
        local pending=s.pending or {}
        local level=Pass.progress(s)
        if level>(s.claimed or 0) then
            table.insert(pending,{id=s.id,level=level,claimed=s.claimed or 0})
        end
        s={id=id,tasks=0,claimed=0,pending=#pending>0 and pending or nil}
    else
        s.tasks=math.clamp(math.floor(tonumber(s.tasks) or 0),0,threshold)
        s.claimed=math.clamp(math.floor(tonumber(s.claimed) or 0),0,Pass.levels)
    end
    p.season=s
    return s
end

-- Collect the oldest earned track first. The client names a range, never
-- the prize, its quality, its duration, or the result of a Divine draw.
function Pass.available(s)
    if not s then return nil,0,0 end
    local prior=s.pending and s.pending[1]
    if prior then return prior,prior.claimed,prior.level end
    local level=Pass.progress(s)
    return s,s.claimed or 0,level
end
function Pass.valid(a)
    if type(a)~="table" then return false end
    for key in a do if key~="season" and key~="first" and key~="last" then return false end end
    return type(a.season)=="number" and a.season%1==0 and a.season>=0 and a.season<1e6
        and type(a.first)=="number" and a.first%1==0 and a.first>=1
        and type(a.last)=="number" and a.last%1==0 and a.last>=a.first and a.last<=Pass.levels
end
return table.freeze(Pass)