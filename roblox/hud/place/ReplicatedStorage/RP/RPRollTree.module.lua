-- The server owns the purse and ranks. Prerequisites only depend on purchased ranks.
-- Costs are charged once at purchase. Saved ranks never depend on their old price.
-- Speed steps use hundredths of a second, chance and Dividend use percent.
local Tree={bagLimit=200,maxRanks=0}
-- Keep ordinary saves and attributes numeric. Beyond the range of exact
-- integers, store decimal digits so even a one-crown transaction is lossless.
local Money={}
local MAX=9007199254740991
local function canonical(d)
    d=d:gsub("^0+","")
    if d=="" then return 0 end
    if #d<16 or (#d==16 and d<="9007199254740991") then return tonumber(d) end
    return d
end

function Money.parse(x)
    if type(x)=="number" and x>=0 and x<=MAX and x%1==0 then return x end
    if type(x)=="string" and x:match("^%d+$") then return canonical(x) end
    return nil
end

function Money.digits(x)
    if type(x)=="string" then return x end
    return x==0 and "0" or string.format("%.0f",x)
end
function Money.format(x)
    local text=Money.digits(x):reverse():gsub("(%d%d%d)","%1 "):reverse()
    return (text:gsub("^ ",""))
end
function Money.short(x)
    local d=Money.digits(x)
    if #d<=15 then return Money.format(x) end
    return d:sub(1,1).."."..d:sub(2,4).."e+"..(#d-1)
end

-- Arithmetic receives canonical values from the ledger or Money.parse.
function Money.cmp(a,b)
    if a==b then return 0 end
    if type(a)=="string" or type(b)=="string" then
        local x,y=Money.digits(a),Money.digits(b)
        if #x~=#y then return #x<#y and -1 or 1 end
        return x==y and 0 or (x<y and -1 or 1)
    end
    return a<b and -1 or 1
end

-- Exact linear-time decimal arithmetic. Used only for large balances.
local function combine(a,b,sign)
    local x,y=Money.digits(a),Money.digits(b)
    local count=math.max(#x,#y)
    local out=table.create(count)
    local carry=0
    for i=0,count-1 do
        local u=i<#x and x:byte(#x-i)-48 or 0
        local v=i<#y and y:byte(#y-i)-48 or 0
        local t=carry+u+sign*v
        carry=math.floor(t/10)
        out[count-i]=string.char(48+t%10)
    end
    assert(carry>=0,"Insufficient crowns")
    return canonical((carry>0 and "1" or "")..table.concat(out))
end
function Money.add(a,b)
    if type(a)=="number" and type(b)=="number" and a<=MAX-b then return a+b end
    return combine(a,b,1)
end
function Money.sub(a,b)
    if type(a)=="number" and type(b)=="number" then
        assert(a>=b,"Insufficient crowns")
        return a-b
    end
    return combine(a,b,-1)
end

-- Interest uses whole percent and carries unpaid hundredths to the next day.
function Money.rate(amount,rate,fraction)
    if type(amount)=="number" and amount<10000000000000 then
        local cents=amount*rate+fraction
        return math.floor(cents/100),cents%100
    end
    local x=Money.digits(amount)
    local out=table.create(#x)
    local carry=fraction
    for i=#x,1,-1 do
        local t=(x:byte(i)-48)*rate+carry
        out[i]=string.char(48+t%10)
        carry=math.floor(t/10)
    end
    local cents=tostring(carry)..table.concat(out)
    return canonical(cents:sub(1,-3)),tonumber(cents:sub(-2))
end
Tree.money=table.freeze(Money)

local Potions=require(script.Parent:WaitForChild("RPPotions"))
Tree.drinks=Potions.byId
Tree.nodes={
    -- One row per lane of the page, in the order they open from left to right.
    {id="auto",lane="Speed",name="Auto Roll",icon="auto",cost={75},effect="Roll automatically"},
    {id="tempo",lane="Speed",name="Tempo",icon="clock",parent="auto",prereq=1,cost={80,900,3200},step=40,seconds=true,effect="−%.2fs per roll"},
    {id="rapid",lane="Speed",name="Surge",icon="speed",parent="tempo",cost={6000,14200,28500},step=33,seconds=true,effect="−%.2fs per roll"},
    {id="swift",lane="Speed",name="Haste",icon="rapid",parent="rapid",cost={46500,75500,113000},step=27,seconds=true,effect="−%.2fs per roll"},
    {id="echo",lane="Speed",name="Echo",icon="replay",parent="swift",cost={180000,320000,600000},step=4,effect="+%d%% instant roll chance"},

    {id="luck",lane="Luck",name="Fortune",icon="clover",cost={85,800,2850},step=15,effect="+%d%% Epic+ odds"},
    {id="quality",lane="Luck",name="Finesse",icon="bonus",parent="luck",cost={4800,12200,25100},step=16,effect="+%d%% Rare odds"},
    {id="relic",lane="Luck",name="Radiance",icon="relic",parent="quality",cost={51000,86000,133000},step=20,effect="+%d%% Legendary+ odds"},
    {id="dawn",lane="Luck",name="Divinity",icon="sunburst",parent="relic",prereq=1,cost={60000,160000,400000},step=30,effect="+%d%% Divine odds"},
    {id="ascend",lane="Luck",name="Ascension",icon="hudRise",parent="dawn",prereq=1,cost={250000,450000,900000},step=15,effect="+%d%% Mythic+ odds"},

    {id="income",lane="Crowns",name="Bounty",icon="coin",cost={100,1100,3650},step=5,effect="+%d crowns per roll"},
    {id="study",lane="Crowns",name="Dividend",icon="bank",parent="income",cost={5100,8700,15200},step=20,effect="+%d%% base crowns"},
    {id="vault",lane="Crowns",name="Treasury",icon="vault",parent="study",cost={24500,31000,39500},step=10,effect="+%d crowns per roll"},
    {id="tithe",lane="Crowns",name="Royal Tithe",icon="crown",parent="vault",cost={90000,160000,280000},step=20,effect="+%d%% base crowns"},

    {id="fusion",lane="Forge",name="Fusion",icon="fusion",cost={500,12500,94500},effect="Use fewer copies"},
    {id="bag",lane="Forge",name="Bag",icon="bag",cost={350,5000,35000,120000,300000},step=100,effect="+%d bag slots"},
    {id="mentor",lane="Forge",name="Mentor",icon="season",parent="bag",prereq=1,cost={20000,60000,150000},step=10,effect="+%d%% season points"},

    {id="potion",lane="Potions",name="Potions",icon="alchemy",cost={850},effect="Find potions in rolls and around the castle"},
    {id="cider",lane="Potions",name="Forager",icon="search",parent="potion",prereq=1,cost={375,12000,40000},step=30,effect="+%d%% potion finds"},
    {id="alchemy",lane="Potions",name="Alchemy",icon="glass",parent="cider",prereq=1,cost={1600,5000,13500},step=15,effect="+%d%% potion duration"},
    {id="tonic",lane="Potions",name="Potency",icon="heat",parent="alchemy",prereq=1,cost={250,18000,60000},step=10,effect="+%d%% potion strength"},

    -- Merchant opens the sale counter and the Auction House together.
    {id="merchant",lane="Court",name="Merchant",icon="shop",cost={25},effect="Unlock Merchant and Auction House"},
    {id="favor",lane="Court",name="Favor",icon="quests",parent="merchant",prereq=1,cost={5000,20000,60000},step=25,effect="+%d%% quest crowns"},
    {id="founder",lane="Court",name="Founder",icon="faction",parent="merchant",prereq=1,cost={1000},effect="Create a faction"},
}
Tree.lanes=table.freeze({"Speed","Luck","Crowns","Forge","Potions","Court"})
Tree.byId={}
for _,node in Tree.nodes do
    Tree.byId[node.id]=node
    Tree.maxRanks+=#node.cost
    node.prereq=node.prereq or (node.parent and 2 or 0)
    if node.step then
        local value=node.seconds and node.step/100 or node.step
        node.effect=string.format(node.effect,value)
    end
    table.freeze(node.cost)
    table.freeze(node)
end
local function clampRank(x,node)
    if type(x)~="number" or x~=x then return 0 end
    return math.clamp(math.floor(x),0,#node.cost)
end
function Tree.level(state,id)
    local ranks=state and state.ranks
    local node=Tree.byId[id]
    if not node or type(ranks)~="table" then return 0 end
    return clampRank(ranks[id],node)
end
-- One replicated value, read only for local presentation. Server actions
-- always validate the corresponding saved rank again.
local worldRanks=table.freeze({merchant=1,potion=16})
function Tree.worldAccess(state)
    local mask=0
    for id,bit in worldRanks do
        if Tree.level(state,id)>0 then mask+=bit end
    end
    return mask
end
function Tree.canVisit(player,id)
    local bit=worldRanks[id]
    return bit~=nil and player~=nil and bit32.band(player:GetAttribute("WorldAccess") or 0,bit)~=0
end
local function gain(state,id)
    return Tree.level(state,id)*Tree.byId[id].step
end
-- Apply once to a new potion. An existing timer keeps its original expiry.
function Tree.potionDuration(state,seconds)
    return math.round(seconds*(100+gain(state,"alchemy"))/100)
end
function Tree.strength(state,key)
    return math.round(Potions.byId[key].percent*(100+gain(state,"tonic"))/100)
end
-- Effects that last a while (potions and the :30 event) reach the roll
-- through state.live, which the server refreshes and a client only reads.
local function live(state,key)
    local effects=state and state.live
    local n=type(effects)=="table" and effects[key]
    return type(n)=="number" and n==n and math.clamp(n,0,1000) or 0
end
function Tree.instant(state)
    return (gain(state,"echo")+live(state,"echo"))/100
end
-- One bottle in about 170 rolls, before Forager.
function Tree.potionChance(state)
    if Tree.level(state,"potion")<1 then return 0 end
    return .006*(100+gain(state,"cider"))/100
end
function Tree.questPay(state,amount)
    return math.round(amount*(100+gain(state,"favor"))/100)
end
function Tree.seasonBonus(state)
    return (gain(state,"mentor")+live(state,"season"))/100
end
function Tree.slots(rank)
    local bag=Tree.byId.bag
    return Tree.bagLimit+bag.step*clampRank(tonumber(rank),bag)
end
function Tree.capacity(state)
    return Tree.bagLimit+gain(state,"bag")
end
function Tree.count(state)
    local total=0
    for _,node in Tree.nodes do total+=Tree.level(state,node.id) end
    return total
end
function Tree.offer(state,node)
    local rank=Tree.level(state,node.id)
    local price=node.cost[rank+1]
    if not price then return nil,"Max rank" end
    if node.parent and Tree.level(state,node.parent)<node.prereq then
        local parent=Tree.byId[node.parent]
        return price,parent.name..(#parent.cost==1 and "" or " "..node.prereq)
    end
    return price,nil
end
function Tree.delay(state)
    local base=(600-gain(state,"tempo")-gain(state,"rapid")-gain(state,"swift"))/100
    local quick=live(state,"speed")
    return quick>0 and math.round(base*10000/(100+quick))/100 or base
end
function Tree.yieldFor(state)
    -- Base and both flat grants are multiples of five. Each Dividend rank
    -- therefore adds an exact integer before the daily, cider and gear bonuses.
    local base=5+gain(state,"income")+gain(state,"vault")
    return math.round(base*(100+gain(state,"study")+gain(state,"tithe"))/100)
end
function Tree.nextIncome(state)
    return state.income or Tree.yieldFor(state.rolls)
end
local function validBoost(value)
    return type(value)=="number" and value>0 and value<math.huge and value or 1
end
-- First choose a rarity, then a group and an item within it. Multipliers
-- increase the displayed probabilities directly. The last four rarities
-- start low because their upgrades, potions and events multiply together. Common and Uncommon
-- share the remainder. The legal maximum (three ×2 boosts, gear and tonic)
-- keeps every tier ordered and all three doublings exact.
function Tree.chances(state,mult)
    local boost=validBoost(mult)
    local luck=1+gain(state,"luck")/100
    local high=luck*(1+gain(state,"relic")/100)
    local mythic=high*(1+gain(state,"ascend")/100)*(1+live(state,"mythic")/100)
    local divine=mythic*(1+gain(state,"dawn")/100)*(1+live(state,"divine")/100)
    -- Secret: 1 in 10 million. Luck only counts by its square root, so that
    -- every bonus in the game together stays close to 1 in a million.
    local secret=.0000001*math.sqrt(mythic*boost)
    local odds={0,0,.135*(1+gain(state,"quality")/100),.006*luck*boost,
        .001*high*boost,.00012*mythic*boost,.000015*mythic*boost,.000002*divine*boost,secret}
    local low=1
    for i=3,9 do low-=odds[i] end
    -- Leave room for both low tiers even with future equipment bonuses.
    if low<.02 then
        local factor=.98/(1-low)
        for i=3,9 do odds[i]*=factor end
        low=.02
    end
    odds[1]=.645*low
    odds[2]=low-odds[1]
    return odds
end
-- Fortune and Radiance affect different tiers. Express the net gain
-- relative to a base Epic-or-better roll, after the shared probability cap.
local function high(odds)
    return odds[4]+odds[5]+odds[6]+odds[7]+odds[8]+odds[9]
end
local baseline=high(Tree.chances({ranks={}},1))
function Tree.luckInfo(data)
    if not data or not data.rolls then return nil end
    local boost=validBoost(data.luck)
    local odds=Tree.chances(data.rolls,boost)
    local epic=high(odds)
    return {boost=boost,epic=epic,relic=odds[7],divine=odds[8],infernal=odds[9],total=epic/baseline}
end
-- The random event of :30 (RPHourEvents on the server).
function Tree.event(now)
    local key,untilAt=tostring(script.Parent:GetAttribute("HourEvent") or ""):match("^(%a+)|([%d%.]+)$")
    if not key or now>=tonumber(untilAt) then return nil end
    return key,tonumber(untilAt)
end
function Tree.interval(state,from,now)
    local period=Tree.delay(state)
    local progress=from and math.clamp(1-(from.due-now)/from.period,0,1) or 0
    return {period=period,due=now+period*(1-progress)}
end
table.freeze(Tree.byId)
table.freeze(Tree.nodes)
return table.freeze(Tree)