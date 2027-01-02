-- All grants, the clock and the purchase decision live on the server.
local RP=game:GetService("ReplicatedStorage"):WaitForChild("RP")
local Tree=require(RP:WaitForChild("RPRollTree"))
local Items=require(RP.RPItems)
local AutoSell=require(RP.RPAutoSell)
local Rewards=require(script.Parent.RPRewards)
local Money=Tree.money
local Potions=require(RP.RPPotions)
local echo=Random.new()
local Rolls={}
local pools={Weapons={},Armour={}}
for _,item in Items.LIST do
    if item.uv and (item.tier==8 or not item.exclusive) then
        local group=pools[item.kind=="armour" and "Armour" or "Weapons"]
        group[item.tier]=group[item.tier] or {}
        table.insert(group[item.tier],item.id)
    end
end
for _,group in pools do
    for i=1,8 do assert(group[i] and #group[i]>0,"Empty roll tier "..i) end
end

local function whole(value,cap)
    if type(value)~="number" or value~=value then return 0 end
    return math.clamp(math.floor(value),0,cap or 2000000000)
end

function Rolls.migrate(p)
    local s=p.rolls
    if type(s)~="table" then
        s={pool="All",total=0,ranks={}}
        p.rolls=s
        p.rollDay=p.rollDay or p.workDay
    end
    -- Keep all purchased ranks. Retired category selectors must never
    -- strand a returning player on only weapons or only armour.
    s.version=2
    s.xp,s.points,s.starter=nil,nil,nil
    s.total=whole(s.total)
    s.fused=whole(s.fused)
    s.removals=whole(s.removals)
    -- Old versions saved a post-reward cooldown. New rolls start immediately
    -- and exist only while this server is actively processing the player.
    s.readyAt=nil
    s.pool="All"
    local old=type(s.ranks)=="table" and s.ranks or {}
    s.ranks={}
    for _,node in Tree.nodes do s.ranks[node.id]=whole(old[node.id],#node.cost) end
    -- Only profiles predating Founder qualify. Joining later never grants a free rank.
    if old.founder==nil and p.faction then s.ranks.founder=1 end
    s.live=nil
    s.enabled=s.ranks.auto>0 and s.enabled==true
    return s
end

function Rolls.size(p)
    local count=0
    for id,owned in p.inv do
        -- Only active catalogue entries occupy the roll bag. Retired IDs
        -- can still exist in a save without being sellable or bankable.
        local item=Items.byId[id]
        if not owned or not item or not item.uv then continue end
        local stack=p.stacks and p.stacks[id]
        if stack then
            for _,n in stack do count+=n end
        else
            count+=1
        end
    end
    return count
end

-- Allow neutral swaps and reductions for a profile that already exceeds
-- its capacity. Never discard inventory to make an older save fit.
function Rolls.fits(p,delta)
    return delta<=0 or Rolls.size(p)+delta<=Tree.capacity(p.rolls)
end

local function activeCopies(offer)
    local n=0
    for _,record in offer do
        local it=Items.byId[record.id]
        if it and it.uv then n+=1 end
    end
    return n
end
function Rolls.canTrade(p,giving,receiving)
    return Rolls.fits(p,activeCopies(receiving)-activeCopies(giving))
end

function Rolls.change(p,request)
    if type(request)~="table" then return false,"Invalid choice." end
    local s=p.rolls
    if request.op=="enable" and type(request.enabled)=="boolean" then
        if Tree.level(s,"auto")<1 then return false,"Unlock Auto Roll in Upgrades first." end
        s.enabled=request.enabled
        return true,s.enabled and "Auto roll enabled." or "Auto roll paused."
    end
    if request.op~="buy" or type(request.id)~="string" then return false,"Unknown upgrade." end
    local node=Tree.byId[request.id]
    if not node then return false,"Unknown upgrade." end
    local cost,lock=Tree.offer(s,node)
    if not cost then return false,"Max rank." end
    if lock then return false,"Requires "..lock.."." end
    local rank=Tree.level(s,node.id)
    if request.rank~=rank or request.price~=cost then return false,"The offer changed. Review it again." end
    if Money.cmp(p.crowns,cost)<0 then return false,"Need "..(cost-p.crowns).." more crowns." end
    p.crowns=Money.sub(p.crowns,cost)
    s.ranks[node.id]=rank+1
    if node.id=="auto" then s.enabled=true end
    return true,node.name.." "..(rank+1).."  ·  −"..cost.." crowns"
end

local function selectItem(p,rng,luck,spinPool)
    local s=p.rolls
    local category=spinPool or s.pool
    local randomPool=category=="All"
    if randomPool then category=rng:NextInteger(1,2)==1 and "Weapons" or "Armour" end
    local key=category=="Weapons" and "blacksmith" or "armourer"
    local legacy=p.orders and p.orders[key]
    local item=legacy and Items.byId[legacy]
    -- Honour a previously assigned item once, without re-rolling its quality.
    if item and item.uv and not item.exclusive and item.tier<8 and
        table.find(pools[category][item.tier],item.id) then
        return item.id,category:lower(),key
    end
    local odds=Tree.chances(s,luck)
    local roll=rng:NextNumber()
    local tier=1
    for i=8,2,-1 do
        if roll<odds[i] then tier=i break end
        roll-=odds[i]
    end
    local choices=pools[category][tier]
    -- Conditional on the original pool, before this drop can complete a
    -- quest or collection. Grades of the same model share one probability.
    local chance=odds[tier]*(randomPool and .5 or 1)/#choices
    return choices[rng:NextInteger(1,#choices)],category:lower(),nil,chance
end

-- Potions and the :30 event, as plain percentages on the roll state. The
-- text returned changes whenever one of them starts or ends.
local kinds={haste="speed",twin="echo",starlight="mythic",sage="season"}
function Rolls.refreshLive(p,now)
    local s=p.rolls
    local live={}
    for id,key in kinds do
        if (p[id] or 0)>now then live[key]=Tree.strength(s,id) end
    end
    local event=Tree.event(now)
    if event=="speed" then live.speed=(live.speed or 0)+30
    elseif event=="divine" then live.divine=100 end
    s.live=next(live) and live or nil
    return table.concat({live.speed or 0,live.echo or 0,live.mythic or 0,live.season or 0,live.divine or 0,event or "-"},"/")
end
-- Show the same amount in Upgrades as the next ordinary drop will earn.
-- One-time quest and season rewards are settled separately.
function Rolls.income(p,now)
    now=Rewards.time(p,now)
    local pay=Tree.yieldFor(p.rolls)
    local _,goldBonus=Items.bonus(p)
    local first=p.rollDay~=math.floor(now/86400)
    if first then pay*=3 end
    if (p.cider or 0)>now then pay=math.round(pay*(100+Tree.strength(p.rolls,"cider"))/100) end
    if Tree.event(now)=="gold" then pay*=2 end
    return pay+goldBonus,first
end
function Rolls.grant(p,now,rng,likesUntil,crown,spinPool)
    local s=p.rolls
    if not Rolls.fits(p,1) then return nil end
    now=Rewards.time(p,now)
    Rewards.refresh(p,now)
    local luck=Items.effectiveLuck(p,now,likesUntil,crown)
    local id,category,legacy,chance=selectItem(p,rng,luck,spinPool)
    local pay,first=Rolls.income(p,now)
    if first then
        local day=math.floor(now/86400)
        p.streak=p.rollDay==day-1 and (p.streak or 0)+1 or 1
        p.rollDay=day
    end
    local income=Rewards.credit(p,pay)
    local season,quests,count,award,gifts=Rewards.rolled(p,category,now,0,id)
    local found
    local luckyFind=Tree.potionChance(s)
    if luckyFind>0 and rng:NextNumber()<luckyFind then
        local kind=Potions.random(rng)
        if Potions.add(p,kind,1)>0 then found=kind end
    end
    -- Decide only after every normal payout. Keep the grade draw and the
    -- reveal, without allocating or removing a copy in the real bag on sale.
    local amount,kept=0,nil
    if not legacy then
        amount,kept=AutoSell.decision(p,id)
    end
    local drop=Items.grantRoll(amount>0 and {inv={}} or p,id,rng)
    if legacy then p.orders[legacy]=nil end
    if amount>0 then Rewards.credit(p,amount) end
    AutoSell.discover(p,id)
    s.total+=1
    return {drop=drop,itemChance=chance,gold=income+season+quests+amount,first=first,season=season,
        sold=amount>0 and amount or nil,kept=kept,potion=found,gifts=gifts,
        questGold=quests,questAward=award,questPending=p.questOwed,completed=count,legacy=legacy~=nil}
end

-- A clock represents an unpaid spin. The finish is the only point that
-- grants loot. Commands never create catch-up rolls or duplicate payouts.
local function start(s,now,auto)
    local clock=Tree.interval(s,nil,now)
    clock.auto=auto
    clock.pool=s.pool
    local instant=Tree.instant(s)
    if instant>0 and echo:NextNumber()<instant then clock.due=now+math.min(.35,clock.period) clock.instant=true end
    return clock
end

function Rolls.configure(s,clock,now,blocked)
    if blocked then return nil end
    local auto=s.enabled==true and Tree.level(s,"auto")>0
    if not clock then return auto and start(s,now,true) or nil end
    if clock.auto and not auto then return nil end
    if clock.due>now and not clock.instant and clock.period~=Tree.delay(s) then
        local adjusted=Tree.interval(s,clock,now)
        adjusted.pool,adjusted.auto=clock.pool,clock.auto
        return adjusted
    end
    return clock
end

function Rolls.due(s,clock,now,blocked,manual)
    if blocked then return nil,false,false end
    local auto=s.enabled==true and Tree.level(s,"auto")>0
    if clock and clock.auto and not auto then clock=nil end
    if clock and now<clock.due then
        return Rolls.configure(s,clock,now,false),false,false
    end
    local finished=clock~=nil
    if auto or manual then return start(s,now,auto),finished,true end
    return nil,finished,false
end
-- Wake at the deadline, independently of the slower housekeeping pass.
-- A pause, speed change or departure replaces the clock. Old callbacks
-- must then have no effect, even when two deadlines fall in one frame.
function Rolls.watch(clock,current,settle,readTime,after)
    if not clock then return end
    local function wake()
        if current()~=clock then return end
        local now=readTime()
        if now<clock.due then
            after(clock.due-now,wake)
            return
        end
        -- A profile transaction may still be in progress on this frame.
        if settle(now)==false and current()==clock then after(.03,wake) end
    end
    after(math.max(0,clock.due-readTime()),wake)
end
return Rolls