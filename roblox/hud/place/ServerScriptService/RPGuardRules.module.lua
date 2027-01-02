-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Only this server module defines transport limits. Individual handlers own
-- inventory, costs, equipment, targets, geometry and cooldowns.
local Rules={}
local speeds=require(game:GetService("ReplicatedStorage").RP.RPMovement).speeds
-- Only replicated character state sets the limit. Keep the existing
-- displacement reserve for changes of stance and delayed physics samples.
function Rules.travelLimit(character)
    if character:GetAttribute("Downed") then return 2.8 end
    if character:GetAttribute("Drawn") then
        if character:GetAttribute("Blocking") then return speeds.guard+2 end
        return speeds.drawnSprint+1.5
    end
    if character:GetAttribute("Blocking") then return 10 end
    return speeds.sprint+3
end
local function finite(n)
    return type(n)=="number" and math.abs(n)<1e14
end
local function user(n)
    return finite(n) and n%1==0 and n~=0
end
local function stringOK(s,bytes)
    return type(s)=="string" and #s<=bytes and not string.find(s,"%z") and utf8.len(s)~=nil
end
function Rules.vector(p,limit)
    return typeof(p)=="Vector3" and math.abs(p.X)<limit and math.abs(p.Y)<limit and math.abs(p.Z)<limit
end
function Rules.transform(cf)
    return typeof(cf)=="CFrame" and Rules.vector(cf.Position,5000) and Rules.vector(cf.RightVector,1.01)
        and Rules.vector(cf.UpVector,1.01) and Rules.vector(cf.LookVector,1.01)
        and math.abs(cf.RightVector.Magnitude-1)<.01 and math.abs(cf.UpVector.Magnitude-1)<.01
        and math.abs(cf.LookVector.Magnitude-1)<.01
        and (cf.RightVector:Cross(cf.UpVector)+cf.LookVector).Magnitude<.015
end
local function simple(a,budget,depth)
    local kind=type(a)
    if kind=="table" then
        if depth>=3 then return false end
        for key,x in a do
            budget[1]-=1
            if budget[1]<0 or not stringOK(key,48) then return false end
            if not simple(x,budget,depth+1) then return false end
        end
        return true
    elseif kind=="string" then return stringOK(a,192)
    elseif kind=="number" then return finite(a)
    else return kind=="boolean" or kind=="nil" end
end
local function selection(a)
    if type(a)~="table" or type(a.items)~="table" or type(a.rare)~="boolean"
        or not finite(a.value) or a.value<0 or a.value%1~=0 then return false end
    if a.manualRevision~=nil then
        local rev=a.manualRevision
        if a.bulk~=nil or a.revision~=nil or not finite(rev) or rev<0 or rev%1~=0 then return false end
    elseif a.bulk~=nil or a.revision~=nil then
        if a.bulk~=true or not finite(a.revision) or a.revision<0 or a.revision%1~=0 then return false end
    end
    for k in a do
        if k~="items" and k~="value" and k~="rare" and k~="bulk" and k~="revision" and k~="manualRevision" then return false end
    end
    local n=#a.items
    if n<1 or n>512 then return false end
    local count=0
    for i,entry in a.items do
        count+=1
        if count>n or type(i)~="number" or i%1~=0 or i<1 or i>n or type(entry)~="table"
            or not stringOK(entry.id,64) or not stringOK(entry.code,96) then return false end
        for k in entry do if k~="id" and k~="code" then return false end end
    end
    return count==n
end
local none={profile=true,lookSlots=true,factions=true,leaveFaction=true}
local text={visibility=true,selectHand=true,community=true,accept=true,renameFaction=true,changeFactionTag=true,joinFaction=true,drink=true}
-- Keep transport schemas aligned with the actual UI. Even a well-typed
-- request must pass the handler's own ownership and pricing checks.
local layout={
    saveLookSlot="slot look",createCharacter="look",editCharacter="look",setting="k v",
    favorite="id code on",saleLock="id code locked",equip="id code",skin="slot id",autoSell="kind tier id on",
    resident="key cost",bank="withdraw amount id code",banner="c1 c2 pat id",officer="uid enabled",rank="op uid name",answer="uid enabled",
    found="name tag c1 c2 pat",rollControl="op id rank price enabled",
    trade="op target key rev id code index",auction="op key rev id code price",
}
local form={}
for action,keys in layout do
    local schema={}
    for _,field in string.split(keys," ") do schema[field]=true end
    form[action]=schema
end
local function whole(n,min,max)
    return finite(n) and n%1==0 and n>=min and n<=max
end
local function item(a)
    return stringOK(a.id,64) and stringOK(a.code,96)
end
local function validTrade(a)
    if a.op=="invite" then return user(a.target) and not a.key end
    if not stringOK(a.key,64) or a.target~=nil then return false end
    if a.op=="accept" or a.op=="cancel" then return true end
    if not whole(a.rev,0,1e8) then return false end
    if a.op=="remove" then return whole(a.index,1,8) end
    if a.op=="add" then return item(a) end
    return a.op=="confirm" or a.op=="unlock"
end
local function validRoll(a)
    if a.op=="roll" then return a.enabled==nil and a.id==nil and a.pool==nil and a.rank==nil and a.price==nil end
    if a.op=="enable" then return type(a.enabled)=="boolean" and a.id==nil and a.pool==nil and a.rank==nil and a.price==nil end
    return a.op=="buy" and stringOK(a.id,40) and whole(a.rank,0,100) and whole(a.price,1,1e10)
        and a.enabled==nil and a.pool==nil
end
local physical={auction=true,sellSelection=true,bank=true,resident=true,community=true}
function Rules.physical(op)
    return physical[op]==true
end
function Rules.request(op,a)
    if not stringOK(op,32) then return false end
    if none[op] then return a==nil end
    if text[op] then return stringOK(a,128) end
    if op=="joinMode" then return a=="open" or a=="ask" or a=="closed" end
    if op=="invite" or op=="kick" or op=="transfer" then
        return user(a) or (stringOK(a,16) and string.match(a,"^%-?%d+$")~=nil and user(tonumber(a)))
    end
    if op=="sellSelection" then return selection(a) end
    if op=="bank" then
        if type(a)~="table" or type(a.withdraw)~="boolean" then return false end
        local bank=require(game:GetService("ServerScriptService").RPBank)
        if a.amount==nil then return bank.validItems(a) end
        -- This schema alone accepts canonical long decimals.
        for key in a do
            if key~="withdraw" and key~="amount" then return false end
        end
        return bank.validAmount(a.amount)
    end
    if op=="seasonClaim" then return require(game:GetService("ReplicatedStorage").RP.RPSeasonPass).valid(a) end
    if op=="fuseAll" then return require(game:GetService("ReplicatedStorage").RP.RPFusion).validPlan(a) end
    if op=="fuse" then return require(game:GetService("ReplicatedStorage").RP.RPFusion).validRequest(a) end
    if op=="equip" then
        if type(a)=="string" then return stringOK(a,64) end
    elseif not form[op] then return false end
    local schema=form[op]
    if not schema or type(a)~="table" or not simple(a,{80},0) then return false end
    for field in a do if not schema[field] then return false end end
    if op=="auction" then
        local key=stringOK(a.key,36) and #a.key==36 and a.key:match("^[%x%-]+$")~=nil
        if a.op=="browse" then return a.key==nil or key end
        if a.op=="mine" then return a.key==nil end
        if a.op=="collect" or a.op=="withdraw" then return key end
        if not item(a) or not stringOK(a.price,96) or not a.price:match("^[1-9]%d*$") then return false end
        if a.op=="buy" then return key end
        return a.op=="post" and a.key==nil and whole(a.rev,0,2e9)
    end
    if op=="officer" or op=="answer" then
        return type(a.enabled)=="boolean" and Rules.request("invite",a.uid)
    end
    if op=="rank" then
        if a.name~=nil and not stringOK(a.name,64) then return false end
        if a.op=="set" then return Rules.request("invite",a.uid) end
        return (a.op=="add" or a.op=="remove") and a.uid==nil and a.name~=nil
    end
    if op=="trade" then return validTrade(a) end
    if op=="rollControl" then return validRoll(a) end
    if op=="autoSell" then return require(game:GetService("ReplicatedStorage").RP.RPAutoSell).valid(a) end
    if op=="equip" then return item(a) end
    if op=="skin" then
        return (a.slot=="armour" or a.slot=="weapon" or a.slot=="ranged") and (a.id==nil or stringOK(a.id,64))
    end
    if op=="favorite" then return item(a) and type(a.on)=="boolean" end
    if op=="saleLock" then return item(a) and type(a.locked)=="boolean" end
    if op=="setting" then return stringOK(a.k,48) and a.v~=nil and type(a.v)~="table" end
    if op=="resident" then
        return a.key=="daily" and a.cost==nil
    end
    if op=="found" or op=="banner" then
        if op=="found" and not (stringOK(a.name,128) and stringOK(a.tag,16)) then return false end
        return stringOK(a.c1,8) and stringOK(a.c2,8) and stringOK(a.pat,32)
            and require(game:GetService("ReplicatedStorage").RP.RPHeraldry).valid(a.pat)
            and (a.id==nil or stringOK(a.id,80))
    end
    return type(a.look)=="table" and (op~="saveLookSlot" or whole(a.slot,1,3))
end
function Rules.fight(op,a,ticket)
    if not stringOK(op,24) then return false end
    if op=="strike" then
        return (a==nil or Rules.vector(a,1e6)) and (ticket==nil or finite(ticket))
    end
    if ticket~=nil then return false end
    if op=="look" then return typeof(a)=="Vector2" and math.abs(a.X)<=1 and math.abs(a.Y)<=.6 end
    if op=="drawString" or op=="block" or op=="focusAway" then return type(a)=="boolean" end
    if op=="draw" or op=="giveUp" then return a==nil end
    if op=="controls" then return a=="Desktop" or a=="Touch" or a=="Gamepad" end
    if op=="quickHand" then return a=="weapon" or a=="ranged" end
    if op=="emote" then return stringOK(a,40) end
    if op=="warrant" or op=="cuffBegin" or op=="cuffEnd" then return user(a) end
    if op=="execute" then return typeof(a)=="Instance" and a:IsA("ProximityPrompt") and a:IsDescendantOf(workspace) end
    return false
end
function Rules.royal(op,a)
    return op=="side" and stringOK(a,80)
end

-- Capacity absorbs packets delivered together. A long idle period never
-- creates unbounded credit. Only fixed server-owned keys reach this table.
function Rules.take(state,key,now,rate,capacity)
    local b=state[key]
    if not b then
        state[key]={at=now,left=capacity-1}
        return true
    end
    b.left=math.min(capacity,b.left+math.max(0,now-b.at)*rate)
    b.at=now
    if b.left<1 then return false end
    b.left-=1
    return true
end

-- Spend actual displacement rather than trusting client velocity or WalkSpeed.
-- A burst reserve handles network jitter. Checking more often never increases it.
function Rules.track(cf,t)
    return {last=cf,safe=cf,at=t,credit=10,rise=11,ground=t,blocked=0}
end
function Rules.move(s,cf,t,speed,grounded,reason)
    if t<s.blocked then return false,"settle" end
    if not Rules.transform(cf) then reason="transform" end
    if not reason then
        local dt=math.clamp(t-s.at,0,1.1)
        local d=cf.Position-s.last.Position
        local horizontal=Vector2.new(d.X,d.Z).Magnitude
        -- Account for one delayed sample, including after server hitches.
        local remaining=math.min(12,s.credit+dt*speed-horizontal)
        local climb=math.min(12,s.rise+dt*18)-math.max(0,d.Y)
        if remaining<-.025 or horizontal>32 then reason="travel"
        elseif climb<-.04 then reason="lift"
        elseif not grounded and (t-s.ground>1.8 or cf.Y-s.safe.Y>13.5) then reason="air"
        else
            s.last=cf
            s.at=t
            s.credit=remaining
            s.rise=climb
            if grounded then s.safe=cf s.ground=t end
            return true
        end
    end
    s.last=s.safe
    s.at=t
    s.ground=t
    s.rise=10
    s.credit=4
    s.blocked=t+.32
    return false,reason
end
return table.freeze(Rules)
