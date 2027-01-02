-- RPItems: what the merchant of the Grand Hall sells (doc: Économie), shared by the server (prices, checks) and the clients
-- Gear is stored by individual copy. A player can equip one suit, one melee kit and one ranged kit.
local I = {}
local Tree=require(script.Parent.RPRollTree)
I.collections=require(script.Parent.RPCollections)
I.LIST = {
	{ id = "longsword", kind = "weapon", hand = 2, name = "Longsword", price = 120, model = "longsword", text = "A two-handed blade with a long leather grip, worn on the back." },
	{ id = "battleaxe", kind = "weapon", hand = 2, name = "Battle Axe", price = 150, model = "battleaxe", text = "A bearded axe with a back spike." },
	{ id = "spear", kind = "weapon", hand = "pole", name = "Spear", price = 90, model = "spear", text = "One-handed spear. Can be used with a shield." },
	{ id = "halberd", kind = "weapon", hand = "pole", name = "Halberd", price = 180, model = "halberd", text = "Axe, hook and spike on a tall shaft." },
	{ id = "lance", kind = "weapon", hand = "pole", name = "Jousting Lance", price = 140, model = "lance", text = "One-handed jousting lance. Can be used with a shield." },
	{ id = "sword", kind = "weapon", hand = 1, name = "Arming Sword", price = 100, model = "sword", text = "A one-handed sword with a ruby in its guard." },
	{ id = "dagger", kind = "weapon", hand = 1, name = "Dagger", price = 40, model = "dagger", text = "A short blade for the belt." },
	{ id = "hatchet", kind = "weapon", hand = 1, name = "Hatchet", price = 60, model = "hatchet", text = "A small axe, worn at the hip." },
	{ id = "mace", kind = "weapon", hand = 1, name = "Flanged Mace", price = 130, model = "mace", text = "An iron head with four flanges." },
	{ id = "warhammer", kind = "weapon", hand = 2, name = "War Hammer", price = 170, model = "warhammer", text = "Hammer, beak and spike, worn on the back." },
	{ id = "staff", kind = "weapon", hand = 2, name = "Crystal Staff", price = 200, model = "staff", text = "A mage's staff crowned with crystal." },
	{ id = "shield", kind = "shield", name = "Knight's Shield", price = 100, text = "Worn on the left forearm. Works with one-handed weapons, including spears and lances." },
	-- Armour is defined once in RPCollections.
}
table.insert(I.LIST,{id="dawnstar",kind="weapon",model="longsword",name="Dawnstar",exclusive=true,hand=2,price=5000,text="A two-handed longsword edged in gold."})
table.insert(I.LIST,{id="skyfall",kind="weapon",model="warhammer",name="Skyfall",exclusive=true,hand=2,price=5000,text="A two-handed war hammer with gold trim."})
table.insert(I.LIST,{id="bow",kind="weapon",model="bow",name="Hunting Bow",price=180,hand=2,ranged=true,text="Fast ranged shots."})
table.insert(I.LIST,{id="crossbow",kind="weapon",model="crossbow",name="Castle Crossbow",price=260,hand=2,ranged=true,text="Heavy ranged bolts."})
table.insert(I.LIST,{id="standard",kind="weapon",model="standard",name="Faction Banner",price=75,hand=2,decorative=true,text="Display your faction colours."})
for _,row in {
 {"back","Herald Cape",100},{"tabard","Herald Tabard",65},
	{"ring","Smith's Ring",200,2,0},{"neck","Amber Pendant",260,0,2},{"trinket","Guild Token",350,2,2}
} do
	table.insert(I.LIST,{id=row[1],name=row[2],kind=row[1],price=row[3],luck=row[4],gold=row[5],extra=true})
end
-- ID, display name, animation family, tier, value, unlock level, description.
local additions={
 {"nailclub","Studded Club","mace",1,55,1,"Iron studs set into a heavy oak head."},
 {"cutlass","Cutlass","sword",2,95,10,"A curved boarding blade with a brass knuckle guard."},
 {"smithhammer","Smith's Hammer","mace",2,105,10,"A compact steel hammer with a square striking face."},
 {"rapier","Rapier","sword",3,155,15,"A narrow thrusting blade with a swept basket guard."},
 {"morningstar","Morningstar","mace",3,165,15,"A spiked iron head fixed to a short haft."},
 {"trident","Trident","spear",4,220,20,"Three steel points. Can be carried with a shield."},
 {"flail","Flail","mace",4,245,24,"A short articulated chain carrying an iron weight."},
 {"greatsword","Greatsword","longsword",5,345,31,"A broad two-handed sword with parrying lugs."},
 {"labrys","Double-Bit Axe","battleaxe",5,365,31,"One long haft with two crescent edges."},
 {"longbow","Royal Longbow","bow",7,740,45,"A tall yew bow with gilded tips and a bound grip."},
 {"arbalest","Heavy Arbalest","crossbow",7,780,45,"A steel prod, reinforced stock and heavy bolt."},
	{"cudgel","Oak Cudgel","mace",1,50,1,"Iron-bound oak club."},
	{"seax","Border Seax","dagger",2,85,6,"Long fighting knife with a brass guard."},
	{"falchion","Falchion","sword",3,145,15,"A broad single-handed blade."},
 {"glaive","Glaive","halberd",4,210,24,"A swept steel blade with a gilded socket and a two-handed grip."},
	{"executioner","Headsman's Axe","battleaxe",5,285,30,"A heavy single-bit axe with a hooked heel."},
	{"starbreaker","Starbreaker","warhammer",6,430,38,"A twin-faced hammer with a captive star."},
	{"oathkeeper","Oathkeeper","longsword",7,710,45,"An ancient greatsword with a split guard."},
	{"solstice","Solstice","staff",8,5000,nil,"A sun disc suspended above a ceremonial staff."}
}
for _,r in additions do
 table.insert(I.LIST,{id=r[1],name=r[2],kind="weapon",model=r[3],tier=r[4],price=r[5],exclusive=r[4]==8,ranged=r[3]=="bow" or r[3]=="crossbow",text=r[7]})
	local it=I.LIST[#I.LIST]
	for _,base in I.LIST do if base.id==it.model then it.hand=base.hand break end end
end
I.divine=require(script.Parent.RPDivine)
for _,r in I.divine.list do
 table.insert(I.LIST,{id=r[1],model=r[1],name=r[2],text=r[3],kind="weapon",hand=2,exclusive=true,tier=8,price=5000,ranged=r[1]=="twinbows",paired=I.divine.pair[r[1]]})
end
for _,set in I.collections.sets do table.insert(I.LIST,set) end
local wardrobe=require(script.Parent.RPLooks)
for _,row in wardrobe.wardrobe do
 local of=wardrobe.OUTFIT[row.key]
 table.insert(I.LIST,{id=row.id,kind="shirt",extra=true,name=of.name,price=row.price,
 text="Cosmetic outfit. Remove to restore your character's clothes."})
end
for _,row in wardrobe.heraldry do
 table.insert(I.LIST,{id=row.id,kind=row.kind,name=row.name,extra=true,price=row.price,tier=row.tier,
 text="Embroidered in your faction colours. Cosmetic only."})
end
-- Roman equipment, issued separately from shop and crafting pools.
for _,row in {{"romanHasta","Hasta","weapon","spear"},{"romanGladius","Gladius","weapon","sword"},{"romanScutum","Scutum","shield","scutum"},{"romanSoldier","Lorica segmentata","armour"},{"romanOfficer","Lorica musculata","armour"}} do
 local it={id=row[1],name=row[2],kind=row[3],model=row[4],tier=2,price=0,text="Roman equipment",hand=row[3]=="weapon" and 1 or nil}
 if it.kind=="armour" then
  it.arm={roman=it.id,tier=2,pat="lamellar",base="9da8b9",light="e1e6ed",dark="494d62",extra="e5ae46",belt="6d3722",gauntlet=true,sabaton=true}
  it.helm={kind="cap",b="a7b2c2",l="dbe3eb",d="505568"}
 end
 table.insert(I.LIST,it)
end
-- Legacy weapons retain their IDs and combat definitions.
for _,it in I.LIST do
 if it.kind=="weapon" and (it.exclusive or it.tier==8) then
  it.tier=7
  it.exclusive=false
  it.legacyDivine=true
  it.text=it.text:gsub("Divine","Relic"):gsub(" Cannot be forged%.","")
 end
end
I.seraphSet={"seraphArmour","seraphSpear","seraphShield"}
table.insert(I.LIST,{id="seraphArmour",name="Dawn Seraph",kind="armour",tier=8,exclusive=true,price=5000,
 text="Divine armour with four wings, a halo and hovering movement.",
 arm={seraph=true,tier=8,pat="regent",base="a9672f",light="e6b452",dark="64331c",extra="ffda73",belt="79401d"},helm={kind="hood",b="eee6d4",l="fff9ea",d="040309"}})
table.insert(I.LIST,{id="seraphSpear",name="Dawn Ray",kind="weapon",model="spear",hand=1,tier=8,exclusive=true,price=5000,text="Divine one-handed spear of the Dawn Seraph."})
table.insert(I.LIST,{id="seraphShield",name="Winged Sun",kind="shield",model="seraphShield",tier=8,exclusive=true,price=5000,text="Divine shield of the Dawn Seraph."})
I.byId = {}
for _, it in ipairs(I.LIST) do I.byId[it.id] = it end
I.armorSlots={"Head","Shoulders","Chest","Wrists","Hands","Waist","Legs","Feet"}
I.SLOTS={"armour","weapon","ranged"}
I.sets={}
local original=I.LIST
I.LIST={}
local ranks={dagger=1,hatchet=1,spear=2,sword=2,mace=3,lance=4,battleaxe=3,halberd=4,warhammer=5,staff=5,longsword=6}
for _,it in original do
	if it.kind~="armour" then
  it.tier=it.exclusive and 8 or it.ranged and 7 or it.tier or ranks[it.id] or 1
		table.insert(I.LIST,it)
		continue
	end
	I.sets[it.id]=it
	I.byId[it.id]=it
	table.insert(I.LIST,it)
end

local oldSets={iron=true,gambeson=true}
for id in I.sets do oldSets[id]=true end
function I.twoHanded(item)
	return item~=nil and (item.hand==2 or item.model=="halberd")
end

-- the throne hour's fights (doc: Règles du combat): damage, seconds between two blows, reach in studs; no weapon is stronger
-- than another (same damage per second), an empty hand fights like a one-handed weapon, armour protects no better
I.BLOW = { [1] = { dmg = 25, every = 0.6, reach = 7 }, [2] = { dmg = 34, every = 0.9, reach = 7 }, pole = { dmg = 25, every = 0.6, reach = 10 } }
-- All three legacy grades identify copies of the same rarity.
I.quality={"Common","Uncommon","Rare","Epic","Legendary","Mythic","Relic","Divine","Secret"}
-- One clear colour per rarity: grey, green, blue, violet, orange, red, turquoise, white gold.
I.tint={"a9adb8","4fd67a","4b9dff","b66bff","ffa726","ff3355","2fe6d0","fff1a8","ededf4"}
-- Secret is the black one. Its surfaces are black, its words and thin lines
-- stay pale because every panel of the game is dark.
I.fill={[9]="050507"}
local Daily=require(script.Parent:WaitForChild("RPDailyQuests"))
I.dailyQuests=Daily.keys
function I.rollLuck(contracts,now,likesUntil)
    local completed=Daily.completed(contracts,now)
    local daily=completed==#I.dailyQuests
    local boosted=(likesUntil or 0)>now
    return (boosted and 2 or 1)*(daily and 2 or 1),completed
end
function I.blank(id)
	local it=I.byId[id]
	return it.name
end
-- Copies may share a grade. Each has a distinct code in its container.
local function grade(code)
    return type(code)=="string" and (code:match("^(.+)@%d+$") or code) or code
end
local function insertOne(bag,items,code)
    if items[code] then
        local base=grade(code)
        local copy=bag.copySerial or 0
        repeat
            copy+=1
            code=base.."@"..copy
        until not items[code]
        bag.copySerial=copy
    end
    items[code]=1
    return code
end
-- One lock per inventory and catalogue entry. While upgrading an old
-- profile, only a flag naming a copy still present may protect the stack.
function I.saleLocked(p,id)
    if not (p and p.inv and p.inv[id]) then return false end
    local locks=p.settings and p.settings.saleLocks
    if type(locks)~="table" or not next(locks) then return false end
    if locks[id]==true then return true end
    local prefix=id..":"
    local stack=(p.stacks or {})[id]
    for key,on in locks do
        if on==true and type(key)=="string" and key:sub(1,#prefix)==prefix then
            local code=key:sub(#prefix+1)
            if (not stack and code=="base") or (stack and (stack[code] or 0)>0) then return true end
        end
    end
    return false
end

function I.setSaleLocked(p,id,locked)
    if type(locked)~="boolean" or not (I.byId[id] and p.inv and p.inv[id]) then return false end
    p.settings=p.settings or {}
    local locks=p.settings.saleLocks
    if type(locks)~="table" then locks={} p.settings.saleLocks=locks end
    local prefix=id..":"
    for key in locks do
        if type(key)=="string" and key:sub(1,#prefix)==prefix then locks[key]=nil end
    end
    locks[id]=locked or nil
    return true
end

function I.normalizeSaleLocks(p)
    if not (p and p.settings and p.settings.saleLocks) then return end
    local current={}
    for id in p.inv or {} do
        if I.byId[id] and I.saleLocked(p,id) then current[id]=true end
    end
    p.settings.saleLocks=current
end

-- Keep the old copy-based flag during grade and equipment conversions.
-- normalizeSaleLocks runs once those conversions have finished.
local itemFlags={"saleLocks","favorites","acquired"}
local function copyFlags(src,dst,id,code,target,newId)
    local oldKey,newKey=id..":"..code,(newId or id)..":"..target
    for _,field in itemFlags do
        local flags=src.settings and src.settings[field]
        local value=type(flags)=="table" and flags[oldKey]
        if value then
            dst.settings=dst.settings or {}
            local dest=dst.settings[field] or {}
            dst.settings[field]=dest
            if field=="acquired" and type(dest[newKey])=="number" and type(value)=="number" then
                value=math.min(value,dest[newKey])
            end
            dest[newKey]=value
        end
    end
end
local function clearFlags(bag,id,code)
    for _,field in itemFlags do
        local flags=bag.settings and bag.settings[field]
        if type(flags)=="table" then flags[id..":"..code]=nil end
    end
end
function I.rekeyFlags(src,dst,id,code,target,newId)
    if src==dst and id==(newId or id) and code==target then return end
    copyFlags(src,dst,id,code,target,newId)
    clearFlags(src,id,code)
end
function I.separateCopies(p)
    if not p then return end
    for _,it in I.LIST do
        local items=(p.stacks or {})[it.id]
        if not items then continue end
        local extra={}
        for code,count in items do
            if count>1 then extra[code]=count-1 items[code]=1 end
        end
        for code,count in extra do
            for _=1,count do
                local newCode=insertOne(p,items,code)
                copyFlags(p,p,it.id,code,newCode)
            end
        end
    end
end
local function validRelic(prefix)
    return prefix=="19" or prefix=="20" or prefix=="21"
end
local function plainGrade(code)
    local base=grade(code)
    if type(base)~="string" then return base end
    local old=base:match("^(%d+)#[%w%-]+$")
    return validRelic(old) and old or base
end
-- Keep "base" ungraded here. When converting old weapons, its rarity
-- comes from the original catalogue entry and can be higher than Common.
local function gradeTier(code)
    local v=tonumber(plainGrade(code))
    if not v or v%1~=0 or v<1 or v>27 then return nil end
    return math.ceil(v/3)
end
local function rarityBonus(tier)
    return 3*tier-1
end
function I.stats(code)
    local tier=gradeTier(code)
    if not tier then return nil end
    local bonus=rarityBonus(tier)
    return {tier=tier,name=I.quality[tier],color=I.tint[tier],luck=bonus,gold=bonus}
end
-- Keep alerts, the most recent drop and the worn instance attached to
-- the same physical copy, including when a numbered item shares a grade.
local function relink(p,id,code,key,newId)
    local function move(entry)
        if entry and entry.id==id and entry.code==code then entry.id=newId or id entry.code=key end
    end
    move(p.latest)
    move(p.treeAlert)
    for _,entry in p.craftAlerts or {} do move(entry) end
    for _,entry in p.retiredEquipment or {} do move(entry) end
    if newId and newId~=id then return end
    for slot,equipped in p.gear or {} do
        if equipped==id and (p.worn[slot] or "base")==code then p.worn[slot]=key end
    end
end
-- Some early saves only record one owned copy and its equipped grade.
-- Use that grade until the copy ledger is created. Never infer ownership
-- when the ledger already identifies the other copies.
local function legacyStack(p,id,slot)
    if p.stacks[id] then return p.stacks[id] end
    if not p.inv[id] then return nil end
    local saved=p.gear[slot]==id and p.worn[slot]
    local code=type(saved)=="string" and saved or "base"
    if code~="base" then I.rekeyFlags(p,p,id,"base",code) end
    return {[code]=1}
end
-- Only translate discontinued set IDs.
function I.normalizeArmour(p)
	if not p then return end
	p.inv=p.inv or {} p.stacks=p.stacks or {} p.gear=p.gear or {} p.worn=p.worn or {}
	local aliases={iron="chain",gambeson="leather"}
	local priority=0
	for id in oldSets do
		local target=aliases[id] or id
        local previous=legacyStack(p,target,"armour")
		local merged={}
		for i,slot in {"Chest","Head","Shoulders","Wrists","Hands","Waist","Legs","Feet","armour"} do
			local key=slot=="armour" and id or id.."_"..slot
			if key==target then continue end
			if p.orders and p.orders.armourer==key then p.orders.armourer=target end
			if p.craft and p.craft[key] then
				p.craft[target]=math.max(p.craft[target] or 0,p.craft[key]) p.craft[key]=nil
			end
			local counts=legacyStack(p,key,slot)
			if not counts then continue end
			for code,n in counts do
				local variant=grade(code):match("#%d+$") and (grade(code).."-"..slot..(code:match("(@%d+)$") or "")) or code
				merged[variant]=math.max(merged[variant] or 0,n)
				I.rekeyFlags(p,p,key,code,variant,target)
				relink(p,key,code,variant,target)
				if p.gear[slot]==key and (p.worn[slot] or "base")==code and 10-i>priority then
					priority=10-i p.gear.armour=target p.worn.armour=variant~="base" and variant or nil
				end
			end
			p.stacks[key]=nil p.inv[key]=nil
		end
		if next(merged) then
			local out=previous or {}
			for code,n in merged do out[code]=(out[code] or 0)+n end
			p.stacks[target]=out p.inv[target]=true
		end
	end
	for _,slot in I.armorSlots do p.gear[slot]=nil p.worn[slot]=nil end
end
function I.validRank(it,code)
	if not it then return false end
    if grade(code)=="base" then return it.tier==1 end
	local tier=gradeTier(code)
	return tier~=nil and tier==it.tier
end
-- Match only historic armour pieces of one old set across both containers.
-- Numbered whole drops, even with the same digits, stay independent.
-- Several copies of the same piece belong to different complete outfits.
local function mergePieces(bags,id)
    local order={Set=1,Chest=2,Head=3,Shoulders=4,Wrists=5,Hands=6,Waist=7,Legs=8,Feet=9}
    local groups,keys={},{}
    for side,bag in bags do
        for code,n in (bag.stacks or {})[id] or {} do
            local base=grade(code)
            local prefix,num,slot=base:match("^(%d+)#(%d+)%-(%a+)$")
            if not prefix then
                prefix,num=base:match("^(%d+)#S(%d+)$")
                slot="Set"
            end
            if not num or not order[slot] or not validRelic(prefix) then continue end
            if not groups[num] then groups[num]={} table.insert(keys,num) end
            local worn=bag.gear.armour==id and bag.worn.armour==code
            local rank=(worn and 0 or side*10)+order[slot]
            table.insert(groups[num],{bag=bag,slot=slot,side=side,code=code,n=n,rank=rank,prefix=prefix})
        end
    end
    table.sort(keys)
    for _,key in keys do
        local pieces=groups[key]
        table.sort(pieces,function(a,b)
            if a.rank~=b.rank then return a.rank<b.rank end
            if a.side~=b.side then return a.side<b.side end
            return a.code<b.code
        end)
        local used,sets={},{}
        for _,piece in pieces do
            local bag,code=piece.bag,piece.code
            for i=1,piece.n do
                local nth=(used[piece.slot] or 0)+1
                used[piece.slot]=nth
                local target=sets[nth]
                if not target then
                    target={bag=bag,code=insertOne(bag,bag.stacks[id],piece.prefix)}
                    sets[nth]=target
                end
                copyFlags(bag,target.bag,id,code,target.code)
                if i==1 then
                    for _,owner in bags do relink(owner,id,code,target.code) end
                end
            end
            clearFlags(bag,id,code)
            bag.stacks[id][code]=nil
        end
    end
    for _,bag in bags do
        if bag.stacks[id] and not next(bag.stacks[id]) then bag.stacks[id]=nil bag.inv[id]=nil end
    end
end

-- Reserve existing clean keys before mapping any old grade. Copy suffixes
-- are local identities, never shown to the player. A second load is a no-op.
local function cleanRelics(bag,it,owner)
    local id=it.id
    if not bag.inv[id] then return end
    local items=legacyStack(bag,id,it.slot or it.kind)
    bag.stacks[id]=items
    local old={}
    for code in items do
        if code:find("#",1,true) or not I.validRank(it,code) then table.insert(old,code) end
    end
    table.sort(old)
    for _,code in old do
        local rank=tonumber(code:match("^%d+")) or 2
        local key=tostring(19+(rank-1)%3)
        local suffix=code:match("(@%d+)$")
        if suffix then key..=suffix end
        for i=1,items[code] do
            local actual=insertOne(bag,items,key)
            copyFlags(bag,bag,id,code,actual)
            if i==1 then
                relink(bag,id,code,actual)
                if owner and owner~=bag then relink(owner,id,code,actual) end
            end
        end
        clearFlags(bag,id,code)
        items[code]=nil
    end
end
function I.mergeRelicSets(p)
    local bags={p,p.bank}
    for _,it in I.LIST do
        if it.tier~=7 then continue end
        if it.kind=="armour" then mergePieces(bags,it.id) end
        for _,bag in bags do cleanRelics(bag,it,p) end
    end
end
-- Match the saved quality first, then the closest weapon in that tier.
-- The old and new IDs are disjoint. Only move owned stacks, never award a set.
local replacements={
 [1]={default="uvFalchion",hatchet="uvHalberd",mace="uvHalberd",standard="uvHalberd",halberd="uvHalberd"},
 [2]={default="romanGladius",spear="romanHasta",hatchet="uvAxe",mace="uvAxe",crossbow="uvArbalest",bow="uvArbalest"},
 [3]={default="uvCrimsonSword",lance="romanCenturionSpear",spear="groveSpear",longsword="squireBlade"},
 [4]={default="uvSaber",bow="uvBow",crossbow="uvBow",twinbows="uvBow",dagger="uvMidnight",twinblades="uvMidnight",flail="uvStar",halberd="uvMidnight"},
 [5]={default="uvGlaive",staff="uvStaff",warhammer="uvStaff"},
 [6]={default="uvDrake"},[7]={default="uvOracle"},[8]={default="seraphSpear"},
}
local function convertWeapons(p)
 local sources={}
 for id,owned in p.inv do
  local it=I.byId[id]
  if owned and it and it.kind=="weapon" and not it.uv then table.insert(sources,id) end
 end
 table.sort(sources)
 for _,id in sources do
  local old=I.byId[id]
  local from=legacyStack(p,id,"weapon")
  local retired=p.retiredEquipment and p.retiredEquipment.weapon
  local previous=p.gear.weapon==id and (p.worn.weapon or "base")
  local restore=not p.gear.weapon and retired and retired.id==id and (retired.code or "base")
  local archive={}
  local unconverted={}
  for code,qty in from do
   if type(qty)~="number" or qty<=0 or qty%1~=0 then unconverted[code]=qty continue end
   local stats=I.stats(code)
   local tier=stats and stats.tier or old.tier
   local row=replacements[tier]
   local target=row[id] or row[old.model] or row.default
   local it=I.byId[target]
   assert(it and it.uv and it.tier==tier,"Invalid weapon conversion "..id)
   local stack=legacyStack(p,target,it.kind) or {}
   p.inv[target]=true p.stacks[target]=stack
   local key=stats and code or (tier==1 and "base" or tostring((tier-1)*3+2))
   local record={id=target,count=qty}
   archive[code]=record
   local function add(newCode,n)
    if tier==7 then newCode=insertOne(p,stack,plainGrade(newCode))
    else stack[newCode]=(stack[newCode] or 0)+n end
    copyFlags(p,p,id,code,newCode,target)
    if record.code then return end
    record.code=newCode
    if previous==code or (restore==code and not p.gear[it.kind]) then
     if previous then p.gear.weapon=nil p.worn.weapon=nil end
     if not p.gear[it.kind] then
      p.gear[it.kind]=target p.worn[it.kind]=newCode~="base" and newCode or nil
      p.activeHand=it.kind
     end
    end
    local function relink(entry)
     if entry and entry.id==id and entry.code==code then entry.id=target entry.code=newCode end
    end
    relink(p.latest) relink(p.treeAlert)
    for _,entry in p.craftAlerts or {} do relink(entry) end
   end
   if tier==7 then
    for _=1,qty do add(key,1) end
   else add(key,qty) end
   clearFlags(p,id,code)
  end
  if next(archive) then
   p.weaponConversions=p.weaponConversions or {}
   p.weaponConversions[id]=archive
   p.stacks[id]=next(unconverted) and unconverted or nil p.inv[id]=next(unconverted) and true or nil
   if retired and retired.id==id then p.retiredEquipment.weapon=nil end
  end
 end
end
function I.normalizeWeapons(p)
	if not p then return end
	convertWeapons(p)
	for _,it in I.LIST do
		local id=it.id
		if not (it.kind=="armour" or it.kind=="weapon" or it.kind=="ranged") or not p.inv[id] then continue end
        if it.tier==7 then cleanRelics(p,it) continue end
        -- Promote historical Knight grades without merging copies or moving
        -- their locks. Reserve all valid IDs before assigning replacements.
        local slot=it.slot or it.kind
        local saved=legacyStack(p,id,slot)
        local out={}
        for code,n in saved do
            if I.validRank(it,code) then out[code]=n end
        end
        for code,n in saved do
            if out[code] then continue end
            local focus=((tonumber(tostring(code):match("^%d+")) or 2)-1)%3
            local gradeCode=tostring((it.tier-1)*3+1+focus)
            local target=gradeCode..(tostring(code):match("(@%d+)$") or "")
            for copy=1,n do
                local actual=insertOne(p,out,target)
                copyFlags(p,p,id,code,actual)
                if copy==1 then relink(p,id,code,actual) end
            end
            clearFlags(p,id,code)
        end
		p.stacks[id]=out
	end
end
local function itemTier(item,code)
    -- Current equipment always uses its catalogue rarity, including
    -- Common copies stored as "base" or worn without an explicit code.
    if item.uv then return item.tier end
    return gradeTier(code)
end
function I.contribution(item,code)
    if item.extra then return item.luck or 0,item.gold or 0 end
    local tier=itemTier(item,code)
    if not tier then return 0,0 end
    local amount=rarityBonus(tier)/(item.slot and 8 or 1)
    return amount,amount
end
function I.bonus(p)
	local luck,gold=0,0
	for _,kind in I.SLOTS do
		local id=(p.gear or {})[kind]
		local code=(p.worn or {})[kind]
		local item=id and I.byId[id]
		local stack=(p.stacks or {})[id]
		if item and (item.slot or item.kind)==kind and p.inv[id] and (not code or stack and (stack[code] or 0)>0) then
			local dx,dg=I.contribution(item,code)
			luck+=dx gold+=dg
		end
	end
	return math.round(luck),math.round(gold)
end
function I.effectiveLuck(p,now,likesUntil,crown)
    local boosts=I.rollLuck(p.contracts,now,likesUntil)
    local gear=I.bonus(p)
    local tonic=(p.tonic or 0)>now and Tree.strength(p.rolls or p.rollState and p.rollState.rolls,"tonic") or 0
    if Tree.event(now)=="luck" then boosts*=2 end
    local collection,count=I.collectionBook.bonus(p.settings and p.settings.knownGear)
    return boosts*(crown and 2 or 1)*(1+(gear+tonic+collection)/100),collection,gear,count
end
function I.grantRoll(p,id,rng)
	local item=assert(I.byId[id])
	assert(item.tier>=8 or not item.exclusive,"Exclusive weapon")
	local tier=item.tier
	local code=tostring((tier-1)*3+rng:NextInteger(1,3))
    code=I.addReward(p,{id=id,code=code})
	p.latest={id=id,code=code}
	local drop=I.stats(code)
    drop.id=id drop.code=code drop.count=1
	drop.title=I.collections.title(I.byId[id],tier)
	return drop
end
function I.quote(id,code)
    local it=I.byId[id]
    return math.floor(it.price*(16+3*(itemTier(it,code) or 0))/40)
end
function I.free(p,a)
	if not p or type(a)~="table" or type(a.id)~="string" or type(a.code)~="string" then return false end
	local it=I.byId[a.id]
	if not it or not p.inv[a.id] then return false end
	local stack=(p.stacks or {})[a.id] or {base=1}
	local slot=it.slot or it.kind
	local used=(p.gear or {})[slot]==a.id and ((p.worn or {})[slot] or "base")==a.code
	return (stack[a.code] or 0)>(used and 1 or 0)
end
function I.move(p,out,incoming)
    local protected=I.saleLocked(p,out.id)
    -- Removing a copy frees its code for reuse. Invalidate pending fusion
    -- confirmations even if a subsequent roll restores the same grade.
    if p.rolls then p.rolls.removals=(p.rolls.removals or 0)+1 end
	p.stacks=p.stacks or {}
	local counts=p.stacks[out.id] or {base=1}
	counts[out.code]-=1
	if counts[out.code]==0 then
		counts[out.code]=nil
        if p.latest and p.latest.id==out.id and p.latest.code==out.code then p.latest=nil end
        clearFlags(p,out.id,out.code)
	end
	p.stacks[out.id]=next(counts) and counts or nil
	p.inv[out.id]=next(counts) and true or nil
    if protected then
        if p.inv[out.id] then
            if not p.settings.saleLocks[out.id] then I.setSaleLocked(p,out.id,true) end
        else
            p.settings.saleLocks[out.id]=nil
        end
    end
    if incoming then I.add(p,incoming) end
end
function I.add(p,incoming)
		p.stacks=p.stacks or {}
		local id,code=incoming.id,incoming.code
        if type(code)=="string" and code:find("#",1,true) then code=plainGrade(code) end
		local dest=p.stacks[id] or (p.inv[id] and {base=1} or {})
        local actual=insertOne(p,dest,code)
        p.stacks[id]=dest
        p.inv[id]=true
        return actual
end
-- Only a newly won copy relocks its model. Transfers and deposits still
-- honour a deliberate unlock, just like before.
function I.protectedReward(id)
    local it=I.byId[id]
    return it~=nil and it.tier>=7
end
function I.addReward(p,incoming)
    local code=I.add(p,incoming)
    if I.protectedReward(incoming.id) then I.setSaleLocked(p,incoming.id,true) end
    return code
end
-- A split between vault and bag keeps both stacks protected.
function I.storeItem(src,dst,a)
    local protected=I.saleLocked(src,a.id)
    local target=I.add(dst,a)
    copyFlags(src,dst,a.id,a.code,target)
    if protected and not (dst.settings and dst.settings.saleLocks and dst.settings.saleLocks[a.id]) then
        I.setSaleLocked(dst,a.id,true)
    end
    I.move(src,a,nil)
end
function I.transfer(p,give,get)
	-- Earlier pending trades stored a single item per side.
	if give.id then give,get={give},get and {get} or {} end
    -- A trade can replace every copy of a model in one operation. Keep
    -- this owner's model lock across that temporary gap, never the other
    -- player's flags or a departing copy's favourite.
    local restore={}
    for _,item in ipairs(get) do
        if I.saleLocked(p,item.id) then restore[item.id]=true end
    end
	for _,item in ipairs(give) do I.move(p,item,nil) end
	for _,item in ipairs(get) do I.add(p,item) end
    for id in restore do
        if not I.saleLocked(p,id) then I.setSaleLocked(p,id,true) end
    end
end
function I.wear(p,arg)
	local id=type(arg)=="table" and arg.id or arg
	local code=type(arg)=="table" and arg.code or "base"
	local it=type(id)=="string" and I.byId[id]
	if not it or not it.uv or not p.inv[id] or type(code)~="string" then return nil end
	local stack=(p.stacks or {})[id]
	if code=="base" then
		if stack and not stack.base then return nil end
    elseif (grade(code)~="base" and not I.stats(code)) or not stack or (stack[code] or 0)<1 then return nil end
	p.worn=p.worn or {}
	local slot=it.slot or it.kind
	if not I.validRank(it,code) then return nil end
	local off=p.gear[slot]==id and (p.worn[slot] or "base")==code
	p.gear[slot]=if off then nil else id
	p.worn[slot]=if off or code=="base" then nil else code
	if slot~="armour" and not off then p.activeHand=slot end
	I.loadout(p)
	return it,off
end
-- The active collection uses a whole suit and one loadout in each hand category.
-- Keep historic records in byId so saved stacks and escrow remain readable.
I.LIST={}
local function register(it)
 it.uv=true
 I.byId[it.id]=it
 table.insert(I.LIST,it)
 if it.price==0 and it.tier==2 then it.price=it.kind=="armour" and 220 or 115 end
end
local function suit(key,index,label,t,previousTier)
 local old=assert(I.byId[key])
 local it=table.clone(old)
 assert(it.tier==(previousTier or t),key)
 it.tier=t
 it.name=label it.text=label.." • Complete armour" it.pattern="A"..index
 it.number=index it.helm=table.clone(old.helm or {}) it.arm=table.clone(old.arm)
 it.arm.seraph=nil it.arm.roman=nil it.arm.tier=t
 it.helm.kind="cap"
 register(it) I.sets[key]=it
end
local function kit(id,name,kind,t,asset,handle,side,extra)
 local base=I.byId[id]
 local source=I.byId[kind]
 local item={id=id,kind="weapon",model=kind,hand=source and source.hand or 1,
  name=name,tier=t,price=base and base.price or ({70,115,155,220,345,430,710,5000,20000})[t],
  pattern=asset,handle=handle,guard=side,exclusive=t>=8,text=name}
 if extra then for key,v in extra do item[key]=v end end
 if item.ranged then
    item.kind="ranged"
    item.reach=assert(({bow=90,crossbow=110,dagger=36})[kind],"Missing range for "..name)
    item.text="Range · "..item.reach.." studs"
 end
 if side then item.text=name.." • Shield included" end
 register(item)
end
local function order(id,index,label,t,price,base,light,dark,embellishment)
    local arm={base=base,light=light,dark=dark,belt=dark,extra=embellishment,tier=t,pat="fluted",gauntlet=true,sabaton=true}
    local helm={kind="cap",b=base,l=light,d=dark,plume=false}
    local it={id=id,name=label,kind="armour",text=label.." • Complete armour",tier=t,price=price,arm=arm,helm=helm,
        number=index,pattern="A"..index}
    register(it)
    I.sets[id]=it
end
suit("leather",8,"Wanderer",1)
suit("hearth",2,"Iron Guard",1)
kit("uvFalchion","Falchion & Buckler","sword",1,"Coupe-ronces",22,"Rondache de fortune")
kit("uvHalberd","Crescent Halberd","halberd",1,"Hallebarde du garde",27.5)
suit("romanSoldier",9,"Roman Legionary",2)
suit("scout",6,"Border Sergeant",2)
kit("romanGladius","Gladius & Scutum","sword",2,"Glaive du Capitole",20,"Scutum de la foudre")
kit("romanHasta","Pilum & Scutum","spear",2,"Pilum de la troisième cohorte",24.7,"Scutum de la foudre",{x=.5})
kit("uvAxe","Hand Axe","hatchet",2,"Hache de main",12.1)
kit("uvArbalest","Border Crossbow","crossbow",2,"Arbalète du sergent",15.65,nil,{ranged=true,quiver="Étui de carreaux",z=1.14})
suit("brigandine",4,"Tournament Knight",4,3)
suit("march",3,"Azure Knight",5,3)
I.byId.uvCrimson=table.clone(I.byId.march)
I.byId.uvCrimson.id="uvCrimson" I.byId.uvCrimson.tier=3
suit("uvCrimson",5,"Crimson Knight",3)
kit("uvLance","Banner Lance & Shield","lance",4,"Lance à bannière",24,"Écu de lice")
kit("uvAzure","Azure Greatsword","longsword",5,"Espadon d’azur",28.08)
kit("uvCrimsonSword","Longsword & Shield","sword",3,"Épée du chevalier carmin",3.17,"Bouclier de bois",{reverse=true})
suit("scale",11,"Assassin",4)
suit("marshal",7,"Imperial Guard",4)
order("uvTemplar",16,"Templar",4,350,"858b95","e2e8e4","363541","c42636")
kit("uvOathblade","Oathblade & Kite Shield","sword",4,"Oathblade",0,"Templar Kite")
kit("uvMidnight","Midnight Daggers","twinblades",4,"Minuit",18,nil,{hand=2,paired=true,second="Minuit • Reflet"})
kit("uvStar","Throwing Star","dagger",4,"Étoile du guet",-4.1,nil,{ranged=true})
kit("uvSaber","Imperial Saber","sword",4,"Sabre impérial",3.5,nil,{reverse=true})
kit("uvBow","Imperial Longbow","bow",4,"Arc impérial",0,nil,{ranged=true,quiver="Carquois impérial",arrow="Flèche impériale"})
suit("steel",10,"Elven Sentinel",5)
suit("citadel",12,"Mage",5)
kit("uvGlaive","Canopy Glaive & Shield","spear",5,"Vouge de la canopée",24.3,"Égide du sous-bois")
kit("uvStaff","Solstice & Grimoire","staff",5,"Sceptre du solstice",26,nil,{book="Grimoire des deux lunes"})
suit("black",14,"Ember Drake",6)
kit("uvDrake","Lava Cleaver","battleaxe",6,"Fendrelave",32)
suit("gold",15,"Tide Oracle",7)
kit("uvOracle","Khopesh & Scarab Shield","sword",7,"Khopesh des marées",26,"Écu du scarabée")
suit("seraphArmour",13,"Angel",8)
kit("seraphSpear","Dawnblade & Sun Wheel","sword",8,"Aube • Épée des quatre ailes",36,"Roue solaire")
I.seraphSet=table.freeze({"seraphArmour","seraphSpear"})
-- The original fittings remain the reference for each playable evolution.
-- Only authored links in these lines are eligible for a fusion.
local function descendant(id,prototype,tier,index,title)
    local base=assert(I.byId[prototype])
    local nextItem=table.clone(base)
    nextItem.id=id nextItem.prototype=prototype nextItem.name=title
    nextItem.tier=tier nextItem.exclusive=tier>=8
    nextItem.text=title.." • Complete armour"
    nextItem.arm=table.clone(base.arm) nextItem.helm=table.clone(base.helm)
    nextItem.arm.tier=tier
    nextItem.pattern="A"..index nextItem.number=index
    nextItem.price=({70,120,190,350,490,700,1100,5000,20000})[tier]
    register(nextItem) I.sets[id]=nextItem
end
local function evolvedKit(id,prototype,tier,pattern,handle,side,x,z,book)
    local base=assert(I.byId[prototype])
    local name=pattern..(side and (" & "..side) or "")
    kit(id,name,base.model,tier,pattern,handle,not book and side or nil,
        {prototype=prototype,x=x,z=z,book=book and side or nil,hand=base.hand})
end
descendant("romanRecruit","romanSoldier",1,17,"Recruit")
evolvedKit("romanRecruitSword","romanGladius",1,"Field Gladius",2.1,"Recruit’s Scutum",0.5,0)
evolvedKit("romanRecruitSpear","romanHasta",1,"Light Pilum",0.6,"Recruit’s Scutum",0.5,0.5)
descendant("romanCenturion","romanSoldier",3,18,"Centurion")
I.byId.romanCenturion.price=240
evolvedKit("romanCenturionSword","romanGladius",3,"Eagle Gladius",-0.65,"Legion Scutum",0,0)
evolvedKit("romanCenturionSpear","romanHasta",3,"Centurion’s Pilum",0.35,"Legion Scutum",0.5,0.5)
descendant("templarSquire","uvTemplar",3,19,"Squire")
evolvedKit("squireBlade","uvOathblade",3,"Watchful Blade",1.6,"Border Shield",0,0)
descendant("templarMaster","uvTemplar",5,20,"Grand Master")
evolvedKit("vowBlade","uvOathblade",5,"Vowblade",1.6,"Chapter Aegis",0,0)
descendant("elfScout","steel",3,21,"Grove Scout")
evolvedKit("groveSpear","uvGlaive",3,"Grove Spear",3.42,"Bark Shield",0,0)
descendant("elfWarden","steel",4,22,"Bough Warden")
evolvedKit("jadeGuisarme","uvGlaive",4,"Jade Guisarme",4.92,"Frond Pavise",0,0)
descendant("mageSpark","citadel",3,23,"Spark")
evolvedKit("sparkStaff","uvStaff",3,"Spark Staff",1.5,"Apprentice’s Notebook",0.5,0,true)
descendant("mageCrescent","citadel",4,24,"Crescent")
evolvedKit("crescentStaff","uvStaff",4,"Crescent Scepter",3.5,"Star Atlas",0,0,true)
descendant("drakeCinder","black",4,25,"Cinder")
evolvedKit("cinderAxe","uvDrake",4,"Cinder Axe",7.42,nil,-1.5,0)
descendant("drakeFurnace","black",5,26,"Furnace")
evolvedKit("furnaceBreaker","uvDrake",5,"Furnace Breaker",9.42,nil,-1,0)
descendant("angelAwakening","seraphArmour",6,27,"Awakening")
evolvedKit("ivoryBlade","seraphSpear",6,"Ivory Dawnblade",9.42,"Morning Shield",0,0)
descendant("angelAscension","seraphArmour",7,28,"Ascension")
evolvedKit("twinwingBlade","seraphSpear",7,"Twinwing Dawnblade",12.42,"Dawn Wheel",0,0)
descendant("knightPage","uvCrimson",1,29,"Page")
evolvedKit("woodenSword","uvCrimsonSword",1,"Wooden Sword",1.8,nil,0,0)
descendant("knightMan","uvCrimson",2,30,"Man-at-Arms")
evolvedKit("watchSword","uvCrimsonSword",2,"Watch Sword",1,"Watch Buckler",0,0)
descendant("lilyMarshal","march",6,31,"Lily Marshal")
evolvedKit("lilyBlade","uvCrimsonSword",6,"Lily Greatsword",1.35,"Warhost Shield",0,0)
descendant("dawnPaladin","march",7,32,"Dawn Paladin")
evolvedKit("dawnLance","uvLance",7,"Dawn Lance",0.2,"Dawn Pavise",0,0)
descendant("zenithKnight","march",8,33,"Zenith Knight")
evolvedKit("zenithStar","uvCrimsonSword",8,"Zenith Star",1.35,"Solar Aegis",0,0)
evolvedKit("zenithStandard","uvLance",8,"Zenith Standard",0.2,"Solar Aegis",0,0)
-- Secret. The seraph that fell: same wings and flight as the Angel,
-- but no recipe leads here and none leaves. Rolls are the only way.
descendant("fallenSeraph","seraphArmour",9,34,"Fallen Seraph")
evolvedKit("ravenScythe","uvDrake",9,"Raven Scythe",32,nil,0,0)
for _,id in {"fallenSeraph","ravenScythe"} do
    local item=I.byId[id]
    item.family="Fallen" item.infernal=true
    -- The suit flies like the Angel. The scythe swings like the Lava Cleaver.
    item.angel=id=="fallenSeraph" or nil
end
local function line(family,ids)
    local previous
    for _,id in ids do
        local item=assert(I.byId[id],id)
        item.family=family
        if family=="Angel" then item.angel=true end
        if previous then
            assert(previous.tier+1==item.tier and previous.kind==item.kind and not previous.evolvesTo,id)
            previous.evolvesTo=id
        end
        previous=item
    end
end
line("Rome",{"romanRecruit","romanSoldier","romanCenturion"})
line("Rome",{"romanRecruitSword","romanGladius","romanCenturionSword"})
line("Rome",{"romanRecruitSpear","romanHasta","romanCenturionSpear"})
line("Templar",{"templarSquire","uvTemplar","templarMaster"})
line("Templar",{"squireBlade","uvOathblade","vowBlade"})
line("Grove",{"elfScout","elfWarden","steel"})
line("Grove",{"groveSpear","jadeGuisarme","uvGlaive"})
line("Mage",{"mageSpark","mageCrescent","citadel"})
line("Mage",{"sparkStaff","crescentStaff","uvStaff"})
line("Drake",{"drakeCinder","drakeFurnace","black"})
line("Drake",{"cinderAxe","furnaceBreaker","uvDrake"})
line("Angel",{"angelAwakening","angelAscension","seraphArmour"})
line("Angel",{"ivoryBlade","twinwingBlade","seraphSpear"})
line("Knighthood",{"knightPage","knightMan","uvCrimson","brigandine","march","lilyMarshal","dawnPaladin","zenithKnight"})
line("Knighthood",{"woodenSword","watchSword","uvCrimsonSword","uvLance","uvAzure","lilyBlade","dawnLance","zenithStandard"})
I.byId.zenithStar.family="Knighthood"
I.byId.dawnLance.alternative="zenithStar"

-- Set rewards refer to the current workshop models, including both
-- weapon variants of the Zenith Knight. Fusion still awards one item.
I.zenithSet=table.freeze({"zenithKnight","zenithStandard","zenithStar"})
I.divineSets=table.freeze({[I.seraphSet[1]]=I.seraphSet,[I.zenithSet[1]]=I.zenithSet})
table.sort(I.LIST,function(a,b)
    if a.tier~=b.tier then return a.tier<b.tier end
    if a.kind~=b.kind then return a.kind<b.kind end
    return a.name<b.name
end)
I.collectionBook=require(script.Parent.RPCollectionLuck)(I.LIST)
-- Appearance. A piece can wear the look of another one its owner has in the
-- bag or the vault. Damage, speed, reach, shield and bonuses never change, so
-- a weapon only borrows a look held and swung the same way.
function I.sameStyle(real,look)
 if not real or not look or not real.uv or not look.uv or real.kind~=look.kind then return false end
 if real.kind=="armour" then return true end
 if real.kind=="ranged" then return real.model==look.model end
 return real.hand==look.hand and (real.paired==true)==(look.paired==true)
  and not (real.guard and I.twoHanded(look))
end
function I.holds(p,id)
 local vault=p.bank and p.bank.inv
 return (p.inv and p.inv[id] or vault and vault[id])==true
end
function I.skins(p)
 local out={}
 for slot,id in p.skins or {} do
  local real=I.byId[(p.gear or {})[slot] or ""]
  if real and real.id~=id and I.sameStyle(real,I.byId[id]) and I.holds(p,id) then out[slot]=id end
 end
 return out
end
function I.setSkin(p,slot,id)
 local real=I.byId[(p.gear or {})[slot] or ""]
 if not real then return false,"Equip an item first." end
 p.skins=p.skins or {}
 if id==nil or id==real.id then p.skins[slot]=nil return true,"Original look." end
 local look=I.byId[id]
 if not look or not I.holds(p,id) then return false,"You do not own that item." end
 if not I.sameStyle(real,look) then return false,"That look does not fit this weapon." end
 p.skins[slot]=id
 return true,real.name.." now looks like "..look.name.."."
end
function I.skinChoices(p,slot)
 local real=I.byId[(p.gear or {})[slot] or ""]
 local out={}
 if not real then return out end
 for _,it in I.LIST do
  if it.id~=real.id and I.sameStyle(real,it) and I.holds(p,it.id) then table.insert(out,it) end
 end
 table.sort(out,function(a,b) if a.tier~=b.tier then return a.tier>b.tier end return a.name<b.name end)
 return out
end
function I.active(p)
 if not p or not p.gear then return nil end
 local g=p.gear
 local slot=(g.ranged and (p.activeHand=="ranged" or not g.weapon)) and "ranged" or "weapon"
 local item=I.byId[g[slot] or ""]
 if item and item.uv and item.kind==slot then return item end
end
function I.loadout(p)
 p.gear=p.gear or {} p.worn=p.worn or {}
 for slot,id in p.gear do
  local it=I.byId[id]
  local code=p.worn[slot] or "base"
  local stack=(p.stacks or {})[id]
  -- Profiles that predate per-copy stacks must be normalized before a
  -- missing grade can be inferred. Retain their active IDs until then.
  local present=not p.stacks or (not stack and code=="base" and I.validRank(it,code))
      or (stack and (stack[code] or 0)>0 and I.validRank(it,code))
  if not it or not it.uv or it.kind~=slot or not p.inv[id] or not present then
   p.retiredEquipment=p.retiredEquipment or {}
   p.retiredEquipment[slot]={id=id,code=p.worn[slot] or "base"}
   p.gear[slot]=nil p.worn[slot]=nil
  end
 end
 local item=I.active(p)
 p.activeHand=item and item.kind or nil
end
return I
