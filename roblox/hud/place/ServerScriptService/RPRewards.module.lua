local R={}
local RP=game.ReplicatedStorage.RP
local I=require(RP.RPItems)
local AutoSell=require(RP.RPAutoSell)
local locations=require(RP.RPResidents).list
local Tree=require(RP.RPRollTree)
local Potions=require(RP:WaitForChild("RPPotions"))
local luckRng=Random.new()
local Money=Tree.money
local Pass=require(RP.RPSeasonPass)
function R.credit(p,n)
    local added=Money.parse(n) or 0
    p.crowns=Money.add(p.crowns,added)
    return added
end
-- Migrate pending awards from saves made before uncapped payouts.
local Daily=require(RP:WaitForChild("RPDailyQuests"))
R.questUnit=Daily.unit
-- The small model history is saved with the private profile. Replicate
-- only the counters the HUD actually needs, not the list of today's IDs.
function R.progress(p)
    local d=p.contracts
    if not d then return d end
    local counters=table.clone(d)
    counters.seen=nil
    counters.weekly=p.weekly
    return counters
end
-- Preserve yesterday's unclaimed 3/3 objectives and partially completed
-- objectives when moving from the two legacy contracts.
local function migrate(d)
    if not d then return end
    for old,key in {blacksmith="weapons",armourer="armour"} do
        if d[key]==nil then d[key]=d[old] end
        d[old]=nil
    end
end
-- The names of the bottles given by the last settlement, for the message.
local notes=setmetatable({},{__mode="k"})
local function gift(p,n)
    local got=Potions.gift(p,luckRng,n)
    local all=notes[p] or {}
    for id,count in got do all[id]=(all[id] or 0)+count end
    notes[p]=all
end
function R.takeGifts(p)
    local got=notes[p]
    notes[p]=nil
    return got and next(got) and Potions.names(got) or nil
end
function R.settle(p)
    local owed=p.questOwed or 0
    local completed,awarded=0,0
    local d=p.contracts
    if d then
        migrate(d)
        for _,def in Daily.plan(d) do
            if d[def.id]==def.goal then
                d[def.id]=-1
                local pay=Tree.questPay(p.rolls,def.award)
                owed+=pay
                awarded+=pay
                completed+=1
            end
        end
        -- The last daily quest also fills the shelf.
        if completed>0 and d.v==3 and Daily.completed(d,d.day*86400)==#Daily.keys then gift(p,2) end
    end
    if owed>0 then R.credit(p,owed) end
    p.questOwed=nil
    return owed,completed,awarded
end
-- Server timestamps can straddle midnight while a previous transaction
-- finishes. A late completion belongs to the newest day already observed.
function R.time(p,now)
    local day=math.floor(now/86400)
    local ledger=p.contracts and p.contracts.day
    if type(ledger)=="number" and ledger>day then day=ledger end
    if type(p.loginDay)=="number" and p.loginDay>day then day=p.loginDay end
    if type(p.rollDay)=="number" and p.rollDay>day then day=p.rollDay end
    return math.max(now,day*86400)
end
function R.refresh(p,now)
    now=R.time(p,now)
    -- This also redeems old 3/3 saves, including the last day before a reset.
    local paid=R.settle(p)
    local day=math.floor(now/86400)
    Pass.refresh(p,day)
    if not p.contracts or p.contracts.day~=day or not Daily.started(p.contracts) then
        p.contracts=Daily.new(day)
    end
    for _,key in I.dailyQuests do
        if p.contracts[key]==nil then p.contracts[key]=0 end
    end
    if type(p.weekly)~="table" or p.weekly.week~=Daily.week(day) then p.weekly=Daily.newWeek(day) end
    if not p.loginDay or p.loginDay<day then
        p.loginDay=day
        return R.credit(p,25),paid
    end
    return nil,paid
end
function R.rolled(p,category,now,_reserve,itemId)
    R.refresh(p,now)
    Daily.advance(p.contracts,category,itemId)
    local s,season=p.season,0
    local bonus=Tree.seasonBonus(p.rolls)
    local points=1+math.floor(bonus)+(bonus%1>0 and luckRng:NextNumber()<bonus%1 and 1 or 0)
    for _=1,points do
        if s.tasks>=Pass.maximum then break end
        s.tasks+=1
        -- Preserve the introductory purse for the first 250 rolls.
        -- It is independent of the much longer equipment track.
        if s.tasks<=250 and s.tasks%5==0 then season+=R.credit(p,25) end
    end
    local paid,completed,awarded=R.settle(p)
    local item=I.byId[itemId]
    if Daily.advanceWeek(p.weekly,category,item and item.tier) then
        local pay=R.credit(p,Tree.questPay(p.rolls,Daily.weekly(p.weekly.week).award))
        paid=Money.add(paid,pay) awarded+=pay completed+=1
        gift(p,Daily.weeklyPotions)
    end
    return season,paid,completed,awarded,R.takeGifts(p)
end
function R.visit(plr,p,a)
    if type(a)~="table" or a.key~="daily" or a.cost~=nil then return nil end
    local data=locations.daily
    local char=plr.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root or char:GetAttribute("Downed") or (root.Position-data[3].Position).Magnitude>11 then
        return "Move closer."
    end
    local now=os.time()
    R.refresh(p,now)
    local _,done=I.rollLuck(p.contracts,now)
    return done==#I.dailyQuests and "Daily ×2 Luck until 00:00 UTC." or
        (done.." / "..#I.dailyQuests.." daily quests  ·  Finish all for ×2 Luck and 2 potions.")
end
-- Open a bottle from the shelf. A second one of the same kind adds its time.
-- Every bottle of the shelf. Time adds up; what would pass two hours stays.
function R.drinkAll(p,now)
    local drunk,held=0,0
    for _,drink in Potions.list do
        while Potions.count(p,drink.id)>0 do
            if not R.drink(p,drink.id,now) then held+=Potions.count(p,drink.id) break end
            drunk+=1
        end
    end
    if drunk==0 then return false,held>0 and "Your potions already last two hours." or "You have no potions." end
    return true,"Drank "..drunk..(drunk==1 and " potion" or " potions")..(held>0 and "  ·  "..held.." kept, two hours is the limit" or "")
end
function R.drink(p,id,now)
    local drink=Potions.byId[id]
    if not drink then return false,"Unknown potion." end
    if Potions.count(p,id)<1 then return false,"You have no "..drink.name.."." end
    local left=math.max(0,(p[id] or 0)-now)
    if left>7200 then return false,drink.name.." already lasts two hours." end
    p.potions[id]-=1
    p[id]=now+left+Tree.potionDuration(p.rolls,drink.seconds)
    return true,drink.name.."  ·  "..string.format(drink.effect,Tree.strength(p.rolls,id))
end

local function potionSpots(C)
    -- Clear stone beside the fountain, paths between flowerbeds, and the
    -- open decking clear of the arch and spawn pads.
    local outside=C.exterior.landmarks(C).gate
    local spots={}
    local function add(frame,x,z)
        table.insert(spots,frame*CFrame.new(x*C.P,0,z*C.P))
    end
    for _,sign in {-1,1} do
        add(C.HALL,320+sign*104,0)
        add(C.HALL,320,sign*116)
        add(outside,sign*46,-214)
        add(outside,sign*201,-405)
        add(outside,sign*42,-812)
        add(outside,sign*132,-1040)
    end
    return spots
end

-- Stepped glass, a cork and a gilded collar on the workshop pixel grid.
-- All faces are solid colours so the vial needs no light or texture asset.
local function bottle(at,unit,key,expires)
    local model=Instance.new("Model")
    model.Name="WildPotion"
    model:SetAttribute("PotionKind",key)
    model:SetAttribute("ExpiresAt",expires)
    local tone=Color3.fromHex(Potions.byId[key].colour)
    local dark=tone:Lerp(Color3.new(),.5):ToHex()
    local liquid=tone:ToHex()
    local bright=tone:Lerp(Color3.new(1,1,1),.5):ToHex()
    local frame=at*CFrame.Angles(0,math.rad(22.5),0)
    local function pixel(name,x,bottom,z,w,h,d,hex,mat)
        local b=Instance.new("Part")
        b.Name=name
        b.Anchored=true
        b.CanCollide,b.CanTouch,b.CanQuery,b.CastShadow=false,false,false,false
        b.Material=mat or Enum.Material.SmoothPlastic
        b.Color=Color3.fromHex(hex)
        b.Size=Vector3.new(w,h,d)*unit
        b.CFrame=frame*CFrame.new(x*unit,(bottom+h/2)*unit,z*unit)
        b.Parent=model
        return b
    end
    pixel("Foot",0,0,0,8,2,8,"3A2944")
    pixel("Gilt rim",0,2,0,9,1,9,"ECB956",Enum.Material.Metal)
    pixel("Glass",0,3,0,7,1,7,dark)
    local core=pixel("Elixir",0,4,0,9,5,9,liquid)
    pixel("Meniscus",0,9,0,9,1,9,bright,Enum.Material.Neon)
    pixel("Shoulder",0,10,0,7,1,7,"B3DCE4")
    pixel("Neck",0,11,0,4,2,4,"739AB2")
    pixel("Collar",0,13,0,6,1,6,"FFD16A",Enum.Material.Metal)
    pixel("Cork",0,14,0,4,2,4,"98502E")
    pixel("Seal",0,16,0,4,1,4,"E7A75C")
    for _,s in {-1,1} do
        pixel("Star",0,5,5*s,1,1,1,bright,Enum.Material.Neon)
        pixel("Star",0,7,5*s,1,1,1,bright,Enum.Material.Neon)
        pixel("Star",0,6,5*s,3,1,1,"FFF9DF")
        pixel("Glint",3*s,7,5*s,1,2,1,"E8FFFF")
        pixel("Glint",5*s,6,-3*s,1,3,1,"E8FFFF")
    end
    model.PrimaryPart=core
    return model
end

-- Use a short footprint around the bottle's foot. Root height is measured
-- separately so walking over the vial works, but another floor cannot claim it.
local function overBottle(root,foot)
    local d=root.Position-foot
    return d.Y>=.5 and d.Y<=4.5 and d.X*d.X+d.Z*d.Z<=1.9*1.9
end

-- Several bottles stand in the castle at once. The Potion Rain of :30 fills
-- every spot and is open to all; otherwise the Potions upgrade is needed.
function R.startPotions(world,profile,save)
    local old=world:FindFirstChild("WildPotions")
    if old then return old end
    local C=require(RP.RPCastle)
    local Guard=require(script.Parent.RPGuard)
    local players=game:GetService("Players")
    local studio=game:GetService("RunService"):IsStudio()
    local spots=potionSpots(C)
    local rng=Random.new()
    local folder=Instance.new("Folder")
    folder.Name="WildPotions"
    folder.Parent=world
    local NORMAL=4
    local live={} -- spot index -> {model,key,expires}
    local resting={} -- spot index -> time it may be used again
    local function running() return folder.Parent==world and world:IsDescendantOf(workspace) end
    local function raining() return Tree.event(workspace:GetServerTimeNow())=="rain" end
    local function clear(index)
        local entry=live[index]
        live[index]=nil
        if entry then entry.model:Destroy() end
    end
    local function collect(player,index,rain)
        local entry=live[index]
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        if not entry or not root or not overBottle(root,spots[index].Position) then return false end
        if player.Parent~=players or Guard.busy(player) or (not studio and not player:GetAttribute("Saving")) then return false end
        if player:GetAttribute("NeedsLook") or player:GetAttribute("Creating") or player:GetAttribute("JailUntil")
            or player:GetAttribute("EscortedBy") then return false end
        local hum=char:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 or char:GetAttribute("Downed") or char:GetAttribute("Cuffed")
            or char:GetAttribute("Finishing") or char:GetAttribute("AtStation") then return false end
        local p=profile(player)
        if not p or p.swap or (not rain and Tree.level(p.rolls,"potion")<1) or not Guard.position(player) then return false end
        if Potions.count(p,entry.key)>=Potions.cap then return false end
        -- Retire this exact bottle before saving or checking the next player.
        clear(index)
        resting[index]=os.clock()+(rain and 9 or 45)
        Potions.add(p,entry.key,1)
        R.showPotions(player,p)
        player:SetAttribute("WildPotionReceipt",entry.key.."@"..os.time())
        task.spawn(save,player,false)
        return true
    end
    task.spawn(function()
        local nextSpawn=0
        while running() do
            local now=os.clock()
            local rain=raining()
            local count=0
            for index,entry in live do
                if now>=entry.ends then clear(index) resting[index]=now+10 else count+=1 end
            end
            if now>=nextSpawn and count<(rain and #spots or NORMAL) then
                nextSpawn=now+(rain and .25 or 12)
                local free={}
                for index in spots do
                    if not live[index] and (resting[index] or 0)<=now then table.insert(free,index) end
                end
                if #free>0 then
                    local index=free[rng:NextInteger(1,#free)]
                    local key=Potions.random(rng)
                    local model=bottle(spots[index],C.P,key,os.time()+150)
                    model:SetAttribute("Rain",rain or nil)
                    live[index]={model=model,key=key,ends=now+150}
                    model.Parent=folder
                end
            end
            for _,player in players:GetPlayers() do
                if not rain and not Tree.canVisit(player,"potion") then continue end
                for index in live do if collect(player,index,rain) then break end end
            end
            task.wait(1/12)
        end
    end)
    return folder
end
-- What the client needs to draw the shelf and the timers.
function R.showPotions(player,p)
    for id,drink in Potions.byId do
        player:SetAttribute(drink.untilKey,p[id])
    end
    local shelf={}
    for _,drink in Potions.list do
        local n=Potions.count(p,drink.id)
        if n>0 then shelf[drink.id]=n end
    end
    player:SetAttribute("PotionShelf",game:GetService("HttpService"):JSONEncode(shelf))
end
return R