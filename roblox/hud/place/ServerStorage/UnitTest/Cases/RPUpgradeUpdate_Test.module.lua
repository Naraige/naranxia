-- The update of 2027-01-02: lanes, potions on a shelf, direct Divine rolls,
-- harder daily quests, the weekly quest, the :30 events and rank names.
local RP=game.ReplicatedStorage.RP
local V=game.ServerScriptService
local Tree=require(RP.RPRollTree)
local Items=require(RP.RPItems)
local Daily=require(RP.RPDailyQuests)
local Potions=require(RP.RPPotions)
local Rolls=require(V.RPRolls)
local Rewards=require(V.RPRewards)
local AutoSell=require(RP.RPAutoSell)
local Events=require(V.RPHourEvents)
local Rules=require(V.RPGuardRules)
local now=1798800000
local function fresh()
    local p={crowns=150,inv={},stacks={},gear={},worn={},settings={}}
    Rolls.migrate(p)
    Rewards.refresh(p,now)
    AutoSell.migrate(p)
    return p
end
-- A generator that always draws the same ticket.
local function fixed(ticket)
    return {NextNumber=function() return ticket end,NextInteger=function(_,a) return a end}
end
return function(t)
    t.test("Every upgrade can be bought in the order of its lane, at the shown price",function()
        local p=fresh()
        p.crowns=1e9
        for _,node in Tree.nodes do
            assert(table.find(Tree.lanes,node.lane),node.id)
            for rank=0,#node.cost-1 do
                local cost,lock=Tree.offer(p.rolls,node)
                assert(cost==node.cost[rank+1] and not lock,node.id.." "..tostring(lock))
                assert(not Rolls.change(p,{op="buy",id=node.id,rank=rank,price=cost+1}),node.id)
                assert(Rolls.change(p,{op="buy",id=node.id,rank=rank,price=cost}),node.id)
            end
            assert(not Tree.offer(p.rolls,node))
        end
        assert(Tree.count(p.rolls)==Tree.maxRanks and Tree.capacity(p.rolls)==700 and Tree.delay(p.rolls)==3)
    end)
    t.test("Odds add up to one, keep their order and reach Divine at any luck",function()
        local top={} for _,node in Tree.nodes do top[node.id]=#node.cost end
        for _,ranks in {{},top} do
            for _,luck in {1,2,8,15,30} do
                local odds=Tree.chances({ranks=ranks,live={mythic=50,divine=100}},luck)
                local sum=0
                for i=1,8 do sum+=odds[i] assert(odds[i]>0) end
                assert(#odds==8 and math.abs(sum-1)<1e-9)
                assert(odds[5]>odds[6] and odds[6]>odds[7] and odds[7]>odds[8])
            end
        end
    end)
    t.test("An ordinary roll gives a Divine, which no sale rule can take",function()
        for _,pool in {"Weapons","Armour"} do
            local p=fresh()
            for tier=1,8 do p.settings.autoSell.tiers[tostring(tier)]=true end
            local r=assert(Rolls.grant(p,now,fixed(0),0,false,pool))
            local id=r.drop.id
            assert(r.drop.tier==8 and Items.byId[id].tier==8 and not r.sold and p.inv[id])
            assert(Items.validRank(Items.byId[id],r.drop.code))
        end
    end)
    t.test("Potions wait on the shelf, work when drunk and add their time",function()
        local p=fresh()
        assert(not Rewards.drink(p,"tonic",now) and not Rewards.drink(p,"wine",now))
        assert(Potions.add(p,"tonic",2)==2 and Potions.add(p,"tonic",500)==97 and Potions.count(p,"tonic")==99)
        local calm=Items.effectiveLuck(p,now)
        assert(Rewards.drink(p,"tonic",now) and p.tonic==now+600 and Potions.count(p,"tonic")==98)
        assert(Rewards.drink(p,"tonic",now+100) and p.tonic==now+1200)
        assert(math.abs(Items.effectiveLuck(p,now)-calm-.3)<1e-9 and Items.effectiveLuck(p,now+1200)==calm)
        p.rolls.ranks.alchemy,p.rolls.ranks.tonic=3,3
        Potions.add(p,"haste",1)
        assert(Rewards.drink(p,"haste",now) and p.haste==now+870)
        Rolls.refreshLive(p,now)
        assert(Tree.strength(p.rolls,"haste")==33 and Tree.delay(p.rolls)==math.round(600/1.33)/100)
        Rolls.refreshLive(p,now+870)
        assert(Tree.delay(p.rolls)==6)
    end)
    t.test("The three daily quests and the weekly quest pay once and fill the shelf",function()
        local p=fresh()
        local function bottles() local n=0 for _,x in Potions.list do n+=Potions.count(p,x.id) end return n end
        local day=math.floor(now/86400)
        assert(p.contracts.v==3 and p.weekly.week==Daily.week(day))
        for _,def in Daily.plan(p.contracts) do p.contracts[def.id]=def.goal end
        local balance=p.crowns
        local _,paid=Rewards.refresh(p,now)
        assert(paid==1200 and p.crowns==balance+1200 and bottles()==2)
        assert(select(2,Rewards.refresh(p,now))==0 and bottles()==2)
        local plan=Daily.weekly(p.weekly.week)
        p.weekly.n=plan.goal-1
        local kind=plan.kind=="armour" and "armour" or "weapons"
        local item
        for _,it in Items.LIST do if it.uv and it.tier==3 then item=it break end end
        local _,gold,done,_,gifts=Rewards.rolled(p,kind,now,0,item.id)
        assert(gold==plan.award and done==1 and gifts and p.weekly.n==-1 and bottles()==7)
        Rewards.rolled(p,kind,now,0,item.id)
        assert(p.weekly.n==-1 and bottles()==7)
        Rewards.refresh(p,now+7*86400)
        assert(p.weekly.n==0)
    end)
    t.test("A day started under the old schedule keeps its goals",function()
        local plan=Daily.plan({day=21000,v=2,daily=5,weapons=0,armour=0})
        assert(plan[1].goal<=30 and Daily.plan(Daily.new(21000))[1].goal>=400)
    end)
    t.test("Five events in five hours, never twice in a row, only from :30 to :35",function()
        local hour=math.floor(now/3600)
        local base=hour-hour%5
        for round=0,60 do
            local seen={}
            for i=0,4 do
                local key=Events.pick(base+round*5+i).key
                assert(not seen[key] and key~=Events.pick(base+round*5+i-1).key)
                seen[key]=true
            end
        end
        assert(not Events.current(hour*3600+1799) and Events.current(hour*3600+1800) and not Events.current(hour*3600+2100))
    end)
    t.test("Requests: ranks and potions pass, the closed counters do not",function()
        assert(Rules.request("rank",{op="add",name="Champion"}) and Rules.request("rank",{op="set",uid="12"}))
        assert(not Rules.request("rank",{op="add"}) and not Rules.request("rank",{op="set",name="Champion"}))
        assert(not Rules.request("rank",{op="set",uid="12",perm=true}) and Rules.request("drink","tonic"))
        assert(Rules.request("resident",{key="daily"}) and not Rules.request("resident",{key="divine",cost=5000})
            and not Rules.request("resident",{key="tonic",cost=150}))
    end)
end
