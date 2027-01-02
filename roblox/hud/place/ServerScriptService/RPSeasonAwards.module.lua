-- Naranxia • Invoked under the profile write lock. No yields, no external
-- calls and no changes to the live bag until every staged prize is valid.
local RP=game:GetService("ReplicatedStorage").RP
local Items=require(RP.RPItems)
local AutoSell=require(RP.RPAutoSell)
local Pass=require(RP.RPSeasonPass)
local Tree=require(RP.RPRollTree)
local Rolls=require(script.Parent.RPRolls)
local Potions=require(RP.RPPotions)
local rng=Random.new()
local Awards={}

function Awards.claim(p,a,now,random)
    if not Pass.valid(a) or not p or not p.rolls or p.swap then return nil,"Season unavailable." end
    local s=p.season
    local track,claimed,earned=Pass.available(s)
    if not track or track.id~=a.season or a.first~=claimed+1 or a.last>earned then
        return nil,"Refresh your season rewards."
    end

    local bag={inv=table.clone(p.inv),stacks=table.clone(p.stacks or {}),copySerial=p.copySerial,
        latest=p.latest,potions=table.clone(type(p.potions)=="table" and p.potions or {}),settings=table.clone(p.settings or {})}
    for _,key in {"saleLocks","knownGear"} do
        bag.settings[key]=table.clone(bag.settings[key] or {})
    end
    local space=Tree.capacity(p.rolls)-Rolls.size(p)
    local given={count=0,items=0,potions=0}
    for i=a.first,a.last do
        local row=Pass.list[i]
        if row.kind=="potion" then
            Potions.add(bag,row.drink,row.count)
            given.potions+=1
            given.name=row.name.." ×"..row.count
        else
            if space<=0 then given.full=true break end
            local id=row.id
            if row.kind=="divine" then
                -- Roll only when the item can actually enter the bag.
                id=Pass.divine[(random or rng):NextInteger(1,#Pass.divine)]
                given.divine=id
            end
            local it=Items.byId[id]
            local code=tostring(row.tier*3)
            if not it or not it.uv or not Items.validRank(it,code) then return nil,"Reward unavailable." end
            if bag.stacks[id] then bag.stacks[id]=table.clone(bag.stacks[id]) end
            local actual=Items.addReward(bag,{id=id,code=code})
            AutoSell.discover(bag,id)
            bag.latest={id=id,code=actual}
            given.items+=1
            given.name=it.name
            space-=1
        end
        given.count+=1
    end
    if given.count==0 then return nil,"Bag full. Your rewards are saved." end
    p.inv,p.stacks,p.copySerial,p.settings=bag.inv,bag.stacks,bag.copySerial,bag.settings
    p.latest,p.potions=bag.latest,bag.potions
    track.claimed=claimed+given.count
    if track~=s and track.claimed==earned then
        table.remove(s.pending,1)
        if #s.pending==0 then s.pending=nil end
    end
    local label=given.count==1 and given.name or ("Claimed ×"..given.count)
    if given.divine then label="Divine  ·  "..Items.byId[given.divine].name end
    if given.full then label..="  ·  Bag full" end
    return given,label
end
return table.freeze(Awards)