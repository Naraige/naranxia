--!strict
-- Castle server, session-locked profiles, purchases and auto roll.
local Players = game:GetService("Players")
Players.CharacterAutoLoads=false

-- Keep Studio's gallery editable. At runtime remove it from replication
-- before yielding for player startup. Dispose of the private copy in small
-- batches so that destruction cannot stall networking.
do
    local preview=workspace:FindFirstChild("Showcase")
    if preview then
        preview.Parent=game:GetService("ServerStorage")
		task.defer(function(root: Instance)
			local deadline=os.clock()+.03
			local function dispose(group: Instance)
				local children=group:GetChildren()
				local large=#children>128
				for _,child in children do
					if child:IsA("Model") or child:IsA("Folder") then
						dispose(child)
					elseif large then
						child:Destroy()
					end
					if os.clock()>=deadline then
						task.wait()
						deadline=os.clock()+.012
					end
				end
				group:Destroy()
			end
			dispose(root)
		end,preview)
		task.wait()
	end
end

local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local RP = RS:WaitForChild("RP")
require(game:GetService("ServerStorage"):WaitForChild("RPWorkshopBake")).provide()
local Castle = require(RP:WaitForChild("RPCastle"))
local Tree=require(RP:WaitForChild("RPRollTree"))
local Guard=require(script.Parent:WaitForChild("RPGuard"))
Guard.start()
local Rolls=require(script.Parent:WaitForChild("RPRolls"))
local AutoSell=require(RP:WaitForChild("RPAutoSell"))
local FusionServer=require(script.Parent:WaitForChild("RPFusionServer"))
local Looks = require(RP:WaitForChild("RPLooks"))
local ITEMS = require(RP:WaitForChild("RPItems"))
local Bank=require(script.Parent:WaitForChild("RPBank"))
local Rewards=require(script.Parent:WaitForChild("RPRewards"))
local Factions = require(script.Parent:WaitForChild("RPFactions"))
local TextService = game:GetService("TextService")
local STUDIO = game:GetService("RunService"):IsStudio()
-- Loading the optional event switch must never delay the first player.
task.defer(function()
    if STUDIO and game:GetService("ServerStorage"):GetAttribute("IsolatedPlaytest")==true then
        RP:SetAttribute("NewYearAt",require(RP:WaitForChild("RPNewYear")).midnight)
    else
        require(script.Parent:WaitForChild("RPNewYearSettings")).start(RP)
    end
end)

-- ===== the castle: invisible floors under every room (the clients draw them) and the spawn =====
local world = Instance.new("Folder")
world.Name = "CastleServer"
world.Parent = workspace
for _, room in pairs(Castle.ROOMS) do
	local W, D = room.w * Castle.B * Castle.P, room.d * Castle.B * Castle.P
	local floor = Instance.new("Part")
	floor.Name = room.name .. " floor"
	floor.Anchored, floor.CanCollide, floor.Transparency, floor.CastShadow = true, true, 1, false
	floor.Size = Vector3.new(W + 4, 2, D + 4)
	floor.CFrame = room.base * CFrame.new(W / 2, -1, D / 2)
	floor.Parent = world
end
Castle.innFloor(function(x,y,z,w,h,d)
 local part=Instance.new("Part")
 part.Name="InnFloorSupport"
 part.Anchored=true part.Transparency=1 part.CastShadow=false
 part.Size=Vector3.new(w,h,d)*Castle.P
 part.CFrame=Castle.at("tavern",x+w/2,y+h/2,z+d/2)
 part.Parent=world
end)
-- the passages and the Grand Hall
for i, w in ipairs(Castle.walk()) do
	local p = Instance.new("Part")
	p.Name = "Walk" .. i
	p.Anchored, p.CanCollide, p.Transparency, p.CastShadow = true, true, 1, false
	p.Size = w.size
	p.CFrame = w.cf
	p.Parent = world
end
-- the reign: the faction that holds the throne. Every banner and shield of the castle wears its colours and pattern
-- (the clients repaint them when this changes). Until a faction takes the throne (capture, lot 5) the Crown reigns.
local CROWN = { name = "The Crown", c1 = "2a3f8f", c2 = "e2b43c", pat = "chevron" }
local function setReign(t) RP:SetAttribute("Reign", HttpService:JSONEncode({ name = t.name, c1 = t.c1, c2 = t.c2, pat = t.pat })) end
if not RP:GetAttribute("Reign") then setReign(CROWN) end
local reignEvent = Instance.new("BindableEvent") -- the capture (lot 5) fires it with { name, c1, c2, pat }
reignEvent.Name = "SetReign"
reignEvent.Event:Connect(setReign)
reignEvent.Parent = game:GetService("ServerStorage")
-- Assign the central marker before LoadCharacterAsync. Roblox otherwise picks
-- a random neutral pad, including when a player joins an empty server.
local arrivals=Castle.spawns()
local arrivalPads: {SpawnLocation}={}
for i, cf in ipairs(arrivals) do
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "OverlookSpawn" .. i
	spawn.Anchored, spawn.CanCollide, spawn.CanQuery, spawn.Transparency = true, false, false, 1
	spawn.Size = Vector3.new(2, 0.2, 2)
	spawn.CanTouch = false
	spawn.CFrame = cf * CFrame.new(0, 0.1, 0)
	spawn.Neutral, spawn.Duration = true, 0
	local decal = spawn:FindFirstChildOfClass("Decal")
	if decal then decal:Destroy() end
	spawn.Parent = world
	arrivalPads[i] = spawn
end
local function arrivalFor(plr: Player): SpawnLocation
    local occupied: {Vector3}={}
    for _,other in Players:GetPlayers() do
        if other==plr then continue end
        local character=other.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then
            table.insert(occupied,root.Position)
        elseif other.RespawnLocation then
            -- A player still loading a character has already reserved a pad.
            table.insert(occupied,other.RespawnLocation.Position)
        end
    end
    return arrivalPads[Castle.arrivalIndex(arrivals,occupied)]
end

-- The bank is public. The merchant prompt lives inside the local stall.
do
    local bank=Instance.new("Part")
    bank.Name="BankCounter"
    bank.Anchored,bank.CanCollide,bank.CanQuery,bank.CanTouch,bank.Transparency=true,false,false,false,1
    bank.Size=Vector3.new(4,4,2)
    bank.CFrame=Castle.BANK*CFrame.new(0,2.5,-30*Castle.P)
    local prompt=Instance.new("ProximityPrompt")
    prompt.ObjectText="Royal Bank"
    prompt.ActionText="Access vault"
    prompt.KeyboardKeyCode=Enum.KeyCode.E
    prompt.MaxActivationDistance=10
    prompt.RequiresLineOfSight=false
    prompt.HoldDuration=0
    prompt:SetAttribute("RoomAction","bank")
    prompt.Parent=bank
    bank.Parent=world
end

-- ===== profiles =====
local STORE_NAME = "NaranxiaRP_Profile_1"
local store: DataStore? = nil
local isolated=STUDIO and game:GetService("ServerStorage"):GetAttribute("IsolatedPlaytest")==true
if not isolated then
	local ok, s = pcall(function() return DSS:GetDataStore(STORE_NAME) end)
	if ok then store = s end
end
-- All offers use the same session lease as trades. Studio's isolated
-- playtests get a private in-memory directory and never touch live offers.
local AuctionService=require(script.Parent.RPAuction)
local market:any
local function auctionService()
    if not market then market=AuctionService.new(STUDIO and not store) end
    return market
end
local function settleAuction(plr,p)
    local tries=0
    repeat
        local ok,won,msg=pcall(function()
            return auctionService():resolve(p)
        end)
        if ok then return won,msg end
        tries+=1
        if not p.auctionPending then return false,"Check your bag and listings." end
        if plr.Parent~=Players then break end
        if tries>=6 then
            -- Do not let an uncertain cross-server receipt be spent twice.
            plr:Kick("Could not verify the auction receipt. Rejoin to finish your exchange.")
            break
        end
        task.wait(math.min(8,2^tries))
    until false
    return false,"Your auction receipt will be checked on rejoin."
end
local LOCK_TTL = 150 -- seconds: a lock older than this belongs to a server that died
local START_CROWNS = 150
local Money = Tree.money

type Profile = { auctionPending:any?, auctionLots:any?, rolls:any?, rollDay:number?, contracts:any?, season:any?, questOwed:number?, loginDay:number?, craftAlerts:any?, treeAlert:any?, divineOffer:string?, stacks: {[string]:{[string]:number}}?, worn: {[string]:string}?, latest: {[string]:string}?, craft: { [string]: number }?, v: number, crowns: number | string, job: string?, jobDay: number, levels: { [string]: number }, xp: { [string]: number }?, inv: { [string]: boolean }, gear: { [string]: string }, renown: number, faction: string?, workDay: number?, streak: number?, created: number, settings: { [string]: any }, look: any?, first: string?, last: string?, outfits: { [string]: boolean }? }
local function fresh(): Profile
	local p: any={ v = 1, crowns = START_CROWNS, job = nil, jobDay = -1, levels = {}, inv = {}, gear = {}, renown = 0, created = os.time(), settings = {} }
	-- An isolated Studio test may start from a prepared profile (attribute TestProfile, JSON).
	local storage=game:GetService("ServerStorage")
	local seed=STUDIO and storage:GetAttribute("IsolatedPlaytest")==true and storage:GetAttribute("TestProfile")
	if seed then for key,value in HttpService:JSONDecode(seed) do p[key]=value end end
	return p
end
-- the settings a player may keep (menu Settings): name -> allowed values
local SETTINGS = { hideRolls={true,false},rm={true,false},hud={true,false}, allies={true,false}, bagKey={"B","K","V"}, HideHelmet={true,false}, HideArmour={true,false}, ui = { 0.8, 1, 1.25 }, bubble = { 14, 16, 20 }, particles = { true, false }, glare = { true, false }, music = { 0, 0.5, 1 }, ambience = { 0, 0.5, 1 } }
local profiles: { [Player]: Profile } = {}
local leases=setmetatable({},{__mode="k"})
local function owns(plr,old)
 local token=leases[plr]
 return token~=nil and old and old.lock and old.lock.job==game.JobId and old.lock.session==token
end
local function releaseLoadingLock(plr,key)
 if not store or not leases[plr] then return end
 local ok,err=pcall(function()
  store:UpdateAsync(key,function(old)
   if not owns(plr,old) then return nil end
   old.lock=nil
   return old
  end)
 end)
 if not ok then warn("Interrupted profile load",plr.UserId,err) end
end
local saving: { [Player]: boolean } = {}
local pendingSave: {[Player]:boolean}={}

local function today(): number return math.floor(os.time() / 86400) end -- UTC days: one change per calendar day

local renderTag=require(script.Parent.RPNameplate)
local function nameTag(plr: Player)
	local char=plr.Character
	local head=char and char:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") then return end
	local name=plr:GetAttribute("RPName")
	local tag=plr:GetAttribute("FactionTag") or ""
	local faction=plr:GetAttribute("Faction") or ""
 local colours=plr:GetAttribute("FactionColours")
 local pledge=plr:GetAttribute("ThroneSupport")
 if faction=="" and type(pledge)=="string" and plr:GetAttribute("ArenaCombat") then
  local side=HttpService:JSONDecode(pledge)
  faction,tag,colours="Ally",side.tag,pledge
 end
 local info={}

	if faction~="" then table.insert(info,if tag~="" then "["..tag.."] "..faction else faction) end
	local roles: {string}={}
	if plr:GetAttribute("Rank")=="Owner" then table.insert(roles,"OWNER") end
	if plr:GetAttribute("Crowned") then table.insert(roles,"KING") end
	if plr:GetAttribute("FactionLeader") then table.insert(roles,"LEADER")
    elseif plr:GetAttribute("FactionOfficer") then table.insert(roles,"OFFICER") end
	if plr:GetAttribute("RoyalCombat") and not plr:GetAttribute("Crowned") then table.insert(roles,"Royal Guard") end
	renderTag(head,if name and name~="" then name else plr.DisplayName,roles,table.concat(info,"  ·  "),faction,colours,plr:GetAttribute("Controls"),plr:GetAttribute("FactionTitle"))
 local tagGui=head:FindFirstChild("NameTag")
 local badge=head:FindFirstChild("AwayStatus")
 if not plr:GetAttribute("AFK") then
  if badge then badge:Destroy() end
 elseif not badge and tagGui and tagGui:IsA("BillboardGui") then
  local away=Instance.new("BillboardGui")
  away.Name="AwayStatus" away.Size=UDim2.fromScale(1.02,.315)
  away.SizeOffset=Vector2.new(0,.5)
  away.StudsOffsetWorldSpace=tagGui.StudsOffsetWorldSpace
  away.LightInfluence=0 away.MaxDistance=tagGui.MaxDistance
  local t=Instance.new("TextLabel")
  t.Size=UDim2.fromScale(1,1) t.BackgroundTransparency=1
  t.Font=Enum.Font.BuilderSansExtraBold t.TextScaled=true t.Text="• AFK •"
  t.TextColor3=Color3.fromRGB(255,159,118)
  t.TextStrokeTransparency=.22 t.TextStrokeColor3=Color3.fromRGB(22,18,16)
  t.Parent=away away.Parent=head
 end
end
local tagHooked: { [Player]: boolean } = {}
-- the character: the RP name tag over the head (the clients dress the invisible rig with the look)
local function dressRig(plr: Player, p: Profile)
	local char = plr.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayName = plr.DisplayName -- the Roblox name is the name in the castle (the King's choice)
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- the name tag replaces Roblox's name
	end
	nameTag(plr)
	if not tagHooked[plr] then
		tagHooked[plr] = true
        -- A single membership change sets several attributes. Draw only the
        -- final crest and roles at the next scheduler resumption.
        local pending=false
        local function flush()
            pending=false
            if plr.Parent==Players and tagHooked[plr] then nameTag(plr) end
        end
        local function changed()
            if pending then return end
            pending=true
            task.defer(flush)
        end
        for _,a in ipairs({"RPName","Faction","FactionTag","FactionColours","Controls","FactionLeader","FactionOfficer","FactionTitle","Crowned","RoyalCombat","ArenaCombat","ThroneSupport","Rank","AFK"}) do
            plr:GetAttributeChangedSignal(a):Connect(changed)
        end
	end
end
local function noteItems(p)
	p.settings=p.settings or {}
	local recent=p.settings.acquired or {}
	local now=os.time()
	for id in p.inv do
        AutoSell.discover(p,id)
		for code in (p.stacks or {})[id] or {base=1} do
			local key=id..":"..code
			if not recent[key] then recent[key]=p.settings.acquired and now or 0 end
		end
	end
	p.settings.acquired=recent
end
local function syncContracts(plr,p)
  -- Include any unpaid quest awards inherited from an earlier save.
  local paid=Rewards.settle(p)
  if paid>0 then plr:SetAttribute("Income",paid.."@"..os.clock()) end
  plr:SetAttribute("QuestOwed",p.questOwed)
    Rewards.showPotions(plr,p)
 local payload=HttpService:JSONEncode(Rewards.progress(p) or {})
 if plr:GetAttribute("QuestProgress")==payload then return false end
 plr:SetAttribute("QuestProgress",payload)
 return true
end
local function syncSeraphin(plr,p)
    local id=p.gear.armour
    local suit=id and ITEMS.byId[id]
    plr:SetAttribute("Seraphin",suit~=nil and suit.angel==true and p.inv[id]==true and not plr:GetAttribute("HideArmour"))
end
local function syncWorldAccess(plr,p)
    local mask=Tree.worldAccess(p.rolls)
    if plr:GetAttribute("WorldAccess")~=mask then plr:SetAttribute("WorldAccess",mask) end
end
local function publish(plr: Player, p: Profile)
 syncContracts(plr,p)
 syncWorldAccess(plr,p)
	noteItems(p)
	for _,k in {"HideHelmet","HideArmour"} do plr:SetAttribute(k,p.settings~=nil and p.settings[k]==true) end
	local look = p.look or Looks.default()
	plr:SetAttribute("Look", HttpService:JSONEncode(look))
	plr:SetAttribute("NeedsLook", p.look == nil)
	plr:SetAttribute("RPName", "") -- no RP name: everyone shows the Roblox name

	dressRig(plr, p)
	plr:SetAttribute("Crowns", p.crowns)
	plr:SetAttribute("Today", today())
	plr:SetAttribute("Renown", p.renown)
	plr:SetAttribute("Faction", plr:GetAttribute("Faction") or "")
	ITEMS.loadout(p)
 local hand=(p :: any).activeHand
 local gearJson=HttpService:JSONEncode(p.gear or {})
	local skins=ITEMS.skins(p)
	local skinJson=next(skins) and HttpService:JSONEncode(skins) or nil
	if plr.Character and (plr:GetAttribute("Gear")~=gearJson or plr:GetAttribute("Skin")~=skinJson or plr:GetAttribute("ActiveHand")~=hand) then
		plr.Character:SetAttribute("Drawn",nil)
		plr.Character:SetAttribute("Blocking",nil)
	end
	syncSeraphin(plr,p)
 plr:SetAttribute("ActiveHand",hand)
 plr:SetAttribute("Gear",gearJson)
 plr:SetAttribute("Skin",skinJson)
	plr:SetAttribute("ArmourVariant",HttpService:JSONEncode(p.worn or {}))
	plr:SetAttribute("HiddenSlots",HttpService:JSONEncode((p :: any).hiddenSlots or {}))
	plr:SetAttribute("ShieldVariant",nil)
	plr:SetAttribute("WeaponVariant",hand and p.worn and p.worn[hand] or nil)
end

local function decision(key:string,want:string):boolean
	while true do
		local ok,value=pcall(function()
			return (store :: DataStore):UpdateAsync(key,function(old) return old or want end)
		end)
		if ok then return value=="commit" end
		task.wait(2)
	end
end
local function deliveryTime()
    return DateTime.now().UnixTimestampMillis/1000
end
local delivery
local closingAlerts=false
local function resumeAlerts(plr,p,saved)
    if STUDIO or not delivery or not saved then return end
    -- Only a profile read or an acknowledged UpdateAsync can authorize an
    -- alert. Copy its fields immediately, even when the queue is unavailable.
    local ok=pcall(delivery.accept,delivery,plr.UserId,p,saved)
    if not ok then warn("Naranxia Discord hand-off will resume on the next save") end
end
if not STUDIO and game.JobId~="" then
    delivery=require(script.Parent.RPDiscordDelivery).new(nil,deliveryTime)
end

local function load(plr: Player)
	local key = "u" .. plr.UserId
	local data: any = nil
	local saved = false
 local token=HttpService:GenerateGUID(false)
 leases[plr]=token
 while not store and not STUDIO and plr.Parent==Players do
  plr:SetAttribute("ProfileWaiting",true)
  task.wait(8)
  local ok,s=pcall(function() return DSS:GetDataStore(STORE_NAME) end)
  if ok then store=s end
 end
 if store then
  local attempt=0
  while plr.Parent==Players do
   attempt+=1
			local ok, res = pcall(function()
				return (store :: DataStore):UpdateAsync(key, function(old)
					old = old or { profile = nil, lock = nil }
					local lk = old.lock
     if lk and not owns(plr,old) and os.time()-(lk.t or 0)<LOCK_TTL then return nil end
     if plr.Parent~=Players then return nil end
     if plr.UserId==1586792914 and old.profile and not old.profile.romanIssue20261223 then
      local bag=old.profile
      bag.inv=bag.inv or {}
      bag.stacks=bag.stacks or {}
      for _,id in {"romanSoldier","romanOfficer","romanHasta","romanGladius","romanScutum"} do
       assert(ITEMS.validRank(ITEMS.byId[id],"4"))
       local stack=bag.stacks[id] or (bag.inv[id] and {base=1} or {})
       stack["4"]=(stack["4"] or 0)+100
       bag.stacks[id]=stack
       bag.inv[id]=true
      end
      bag.romanIssue20261223=true
     end
     old.lock={job=game.JobId,session=token,t=os.time()}
					return old
				end)
			end)
   if ok and owns(plr,res) then
				data, saved = res.profile, true
				break
			end
   if STUDIO and not ok and attempt>=6 then break end
   if plr.Parent~=Players then break end
   plr:SetAttribute("ProfileWaiting",true)
   task.wait(math.min(8,attempt+1))
		end
	end
 if plr.Parent~=Players then releaseLoadingLock(plr,key) return end
 if not saved and not STUDIO then return end
	local p: Profile = fresh()
 if data==nil then
  p.settings=p.settings or {}
  p.settings.tourPending=true
 end
 if type(data)=="table" then
		for k, v in pairs(data) do (p :: any)[k] = v end
	end
    local crowns=Money.parse(p.crowns)
    if crowns==nil then
        -- Never replace a malformed ledger with a starter balance on save.
        releaseLoadingLock(plr,key)
        plr:Kick("Could not read your crown balance. Please rejoin or contact support.")
        return
    end
    p.crowns=crowns
	p.inv = p.inv or {}
    -- Roblox reserves I for camera zoom. Keep existing B and V choices.
    if type(p.settings)~="table" then p.settings={} end
    p.settings.mapKey=nil
    for _,action in {"bagKey"} do
        if p.settings[action]~=nil and not table.find(SETTINGS[action],p.settings[action]) then
            p.settings[action]=SETTINGS[action][1]
        end
    end
	if p.auctionPending then
        settleAuction(plr,p)
        if p.auctionPending or plr.Parent~=Players then releaseLoadingLock(plr,key) return end
    end
    local swap=(p :: any).swap
	if swap then
		if decision(swap.key,"abort") then ITEMS.transfer(p,swap.give,swap.get) end
		(p :: any).swap=nil
  if plr.Parent~=Players then releaseLoadingLock(plr,key) return end
	end
	if type(p.craft) ~= "table" then p.craft = {} end
	p.gear = p.gear or {}
    p.outfits=p.outfits or {}
    if p.job and Looks.OUTFIT[p.job] then p.outfits[p.job]=true end
    Rolls.migrate(p)
    p.job=nil
    Bank.settle(p,os.time())
    ITEMS.normalizeArmour(p)
	ITEMS.normalizeArmour((p :: any).bank)
    ITEMS.mergeRelicSets(p)
    ITEMS.normalizeWeapons(p)
    ITEMS.normalizeWeapons((p :: any).bank)
    ITEMS.separateCopies(p)
    ITEMS.separateCopies((p :: any).bank)
    ITEMS.normalizeSaleLocks(p)
    ITEMS.normalizeSaleLocks((p :: any).bank)
    AutoSell.migrate(p)
    if plr.Parent~=Players then releaseLoadingLock(plr,key) return end
 local login,questGold=Rewards.refresh(p,os.time())
 if questGold>0 then plr:SetAttribute("QuestAtLogin",questGold) end
 if login and login>0 then plr:SetAttribute("LoginReward",login) end
	plr:SetAttribute("PlayClock",os.time())
 if saved then resumeAlerts(plr,p,p) end
 profiles[plr]=p
 plr:SetAttribute("TourPending",(p.settings or {}).tourPending==true)
 plr:SetAttribute("Saving",saved)
 plr:SetAttribute("ProfileWaiting",nil)
	publish(plr, p)
	task.spawn(Factions.joined, plr, p)
end

local function playtime(plr,p)
	local now=os.time()
	p.playSeconds=(p.playSeconds or 0)+math.max(0,now-(plr:GetAttribute("PlayClock") or now))
	plr:SetAttribute("PlayClock",now)
end
local Ranks=require(script.Parent.RPGlobalRanks)
local Relics=require(script.Parent.RPRelicLedger)
local displays=Instance.new("Folder")
displays.Name="Leaderboards"
displays.Parent=world
task.spawn(Relics.start,displays)
task.spawn(function()
    local B=require(RP.RPBoards)
    local labels=B.build(displays)
    local nextRefresh=os.clock()
    local currentStatus
    local function sendBoard(i,rows)
        local key="RankRows"..i
        local encoded=HttpService:JSONEncode(Ranks.publicRows(i,rows))
        if RP:GetAttribute(key)~=encoded then RP:SetAttribute(key,encoded) end
    end
    local function refreshBoards()
        if currentStatus and os.clock()<nextRefresh then
            local changes=Ranks.localChanges(profiles)
            if changes then
                for i,list in changes do
                    B.update({[i]=labels[i]},changes,currentStatus)
                    sendBoard(i,list)
                end
            end
            return
        end
        Ranks.start(store)
        for plr,p in profiles do playtime(plr,p) end
        local rows,status=Ranks.top(profiles,Factions.rankings())
        B.update(labels,rows,status)
        for i=2,3 do sendBoard(i,rows[i]) end
        local public=table.clone(rows)
        public[2]=Ranks.publicRows(2,rows[2])
        local packet=HttpService:JSONEncode({rows=public,status=status})
        if RP:GetAttribute("RankRows")~=packet then RP:SetAttribute("RankRows",packet) end
        currentStatus=status
        repeat nextRefresh+=5 until nextRefresh>os.clock()
    end
    while true do
        if not pcall(refreshBoards) then
            warn("Naranxia leaderboard refresh deferred")
            currentStatus=nil
            task.wait(5)
        else
            task.wait(math.clamp(nextRefresh-os.clock(),.03,.5))
        end
    end
end)
local inflight: {[Player]:boolean}={}
local releasing: {[Player]:boolean}={}
local finishSessionRoll: any
local function save(plr: Player, release: boolean)
	local p = profiles[plr]
    if release and finishSessionRoll then
        while releasing[plr] do task.wait() end
        releasing[plr]=true
        local ok,err=pcall(finishSessionRoll,plr,p)
        releasing[plr]=nil
        if not ok then warn("Final roll interrupted",plr.UserId,err) end
    end
	if not (store and p and plr:GetAttribute("Saving")) then return end
	playtime(plr,p)
	if release then
		while saving[plr] do task.wait() end
		if profiles[plr] ~= p or not plr:GetAttribute("Saving") then return end
	elseif saving[plr] then pendingSave[plr]=true return end
	pendingSave[plr]=nil
	saving[plr] = true
	local confirmed=false
    local tries=release and 5 or 3
	for attempt = 1, tries do
		local ok, result, info = pcall(function()
			return (store :: DataStore):UpdateAsync("u" .. plr.UserId, function(old)
    if not owns(plr,old) then return nil end
				old.profile = p
    if release then old.lock=nil else old.lock.t=os.time() end
				return old
			end)
		end)
		if ok then
			confirmed=result~=nil
   if result and not STUDIO then
    resumeAlerts(plr,p,result.profile)
    local ranked,why=pcall(Ranks.submit,tostring(plr.UserId),result.profile,info and info.UpdatedTime)
    if not ranked then warn("Ranks update deferred",why) end
   end
			if not result then warn("RP profile lock lost", plr.UserId) end
			if release or not result then plr:SetAttribute("Saving", false) end
			break
		end
		warn("RP profile save failed", plr.UserId, attempt, result)
		if attempt < tries then task.wait(attempt) end
	end
	saving[plr] = nil
	if pendingSave[plr] then
		pendingSave[plr]=nil
		if not release then task.defer(save,plr,false) end
	end
	return confirmed
end

-- The daily ledger follows midnight UTC. Each bank lot follows its own
-- 24-hour anniversary, whether or not a player opens the vault.
local function refreshDay(plr,p,stamp)
    local now=stamp or os.time()
    local dirty=Bank.settleDue(p,now)
    now=Rewards.time(p,now)
    local day=math.floor(now/86400)
    local rollover=p.loginDay~=day or not p.contracts or p.contracts.day~=day
        or not p.season or p.season.id~=math.floor(day/90)
    local publishDay=plr:GetAttribute("Today")~=day
    if rollover or publishDay or p.questOwed then
        local credit,paid=Rewards.refresh(p,now)
        syncContracts(plr,p)
        plr:SetAttribute("Today",day)
        plr:SetAttribute("Crowns",p.crowns)
        local amount=(credit or 0)+paid
        if amount>0 then plr:SetAttribute("Income",amount.."@"..now) end
        if rollover or credit~=nil or paid>0 then dirty=true end
    end
    if dirty then task.defer(save,plr,false) end
    return now
end

local relicNews=Instance.new("RemoteEvent")
relicNews.Name="RelicNews"
relicNews.Parent=RP
local connected=setmetatable({},{__mode="k"})
local function joined(plr: Player)
 if connected[plr] then return end
 connected[plr]=true
 plr.RespawnLocation=arrivalFor(plr)
 local function spawned(char)
  if not char:FindFirstChildOfClass("Humanoid") then char:WaitForChild("Humanoid",10) end
  if plr.Character~=char then return end
  Guard.spawn(plr,char)
  Factions.spawned(plr,char)
  task.wait()
  local p=profiles[plr]
  if p and plr.Character==char then dressRig(plr,p) end
 end
 plr.CharacterAdded:Connect(spawned)
 if plr.Character then task.spawn(spawned,plr.Character) else task.spawn(Factions.enter,plr) end
	load(plr)
	local p=profiles[plr]
	if p then
  -- Each profile has its own schedule even when the server was empty at startup.
  task.spawn(function()
   while profiles[plr]==p and plr.Parent==Players and plr:GetAttribute("Saving") do
    task.wait(math.random(65,85))
    if profiles[plr]==p and plr.Parent==Players then save(plr,false) end
   end
  end)

	end
end

Players.PlayerAdded:Connect(joined)
for _, plr in ipairs(Players:GetPlayers()) do task.spawn(joined, plr) end
Players.PlayerRemoving:Connect(function(plr)
	save(plr, true)
	profiles[plr] = nil
end)
-- Roblox moves the group and manages reconnection. Keep profile locks until departure.
local function scheduleUpdate(at: DateTime, reason: Enum.CloseReason)
	if reason ~= Enum.CloseReason.DeveloperUpdate then return end
	local deadline = at.UnixTimestamp
	if workspace:GetAttribute("UpdateAt") == deadline then return end
	workspace:SetAttribute("UpdateAt", deadline)
	task.delay(math.max(0, deadline - os.time() - 20), function()
		if workspace:GetAttribute("UpdateAt") ~= deadline then return end
		for player in pairs(profiles) do
			task.spawn(save, player, false)
		end
	end)
end
game.ServerRestartScheduled:Connect(scheduleUpdate)
game:BindToClose(function()
    closingAlerts=true
	local left = 0
	for plr in pairs(profiles) do
		left += 1
		task.defer(function() save(plr, true); left -= 1 end)
	end
	local t0 = os.clock()
    while os.clock()-t0<25 do
        if delivery then delivery:drain() end
        if left==0 and (not delivery or delivery:idle()) then break end
        task.wait(.2)
    end
	Ranks.flush()
    Relics.flush()
end)


-- ===== requests from the menus =====
local call = RP:WaitForChild("Call") :: RemoteFunction
local last: { [Player]: number } = {}
local lastRead: { [Player]: number } = {}
local lastSaleRule: { [Player]: number } = {}

local DiscordDrop=require(script.Parent.RPDiscordDrop)
local DiscordTransport=require(script.Parent.RPDiscordTransport)
local DiscordOutbox=require(script.Parent.RPDiscordOutbox)
local DiscordRecovery=require(script.Parent.RPDiscordRecovery)

-- Release announcements are independent of loot and cannot delay spawn.
if not STUDIO and not isolated then
    task.defer(function()
        local ok,state=pcall(function() return require(script.Parent.RPDiscordChangelog).start() end)
        if not ok then warn("Naranxia changelog unavailable")
        elseif state~="ignored" and state~="sent" and state~="skipped" then
            warn("Naranxia changelog",state)
        end
    end)
end
local DiscordRoute=require(script.Parent.RPDiscordRoute)
local function prepareDelivery(userId,alert,key)
    if STUDIO or not HttpService.HttpEnabled then return nil,{reason="http_disabled"} end
    local bot=script.Parent.RPDiscordRoute:GetAttribute("UseBot")==true
    local available,request,nonce=pcall(DiscordRoute.open,HttpService,bot,key)
    if not available then return nil,{reason="secret_unavailable"} end
    local player=Players:GetPlayerByUserId(userId)
    local username=if player then player.Name else Players:GetNameFromUserIdAsync(userId)
    local contentType,payload,row=DiscordDrop.prepare(username,alert,nil,nonce)
    if contentType=="application/json" then warn("Naranxia Discord illustration unavailable",alert.id) end
    return function()
        return DiscordTransport.send(contentType,payload,row,request,task.wait,true)
    end
end

local function prepareBacklog(slots,key)
    if STUDIO or not HttpService.HttpEnabled or closingAlerts then return end
    -- Group only webhook deliveries. The bot's nonce belongs to a single win.
    if script.Parent.RPDiscordRoute:GetAttribute("UseBot")==true then return end
    local request=DiscordRoute.open(HttpService,false,key)
    local rows,names={},{}
    for i,slot in slots do
        local id=slot.alert.userId
        if not names[id] then
            local plr=Players:GetPlayerByUserId(id)
            names[id]=if plr then plr.Name else Players:GetNameFromUserIdAsync(id)
        end
        rows[i]={username=names[id],alert=slot.alert}
    end
    local mime,payload,plain=require(script.Parent.RPDiscordBatchMessage).prepare(rows)
    return function()
        return DiscordTransport.send(mime,payload,plain,request,task.wait,true)
    end
end

local function startDelivery()
    delivery.box=DiscordOutbox.new({
        store=DSS:GetDataStore("NaranxiaDiscordDelivery_v1"),
        index=DSS:GetOrderedDataStore("NaranxiaDiscordDue_v1"),
        now=deliveryTime,
        guid=function() return HttpService:GenerateGUID(false) end,
        prepare=prepareDelivery,prepareGroup=prepareBacklog,
    })
    -- Older servers did not have a queue that survived an offline player.
    -- Only read the short index when idle, so late registrations are picked up.
    task.defer(function()
        while not closingAlerts do
            if not store then task.wait(10) continue end
            local ok,delay=pcall(DiscordRecovery.round,delivery.box,store,LOCK_TTL)
            task.wait(ok and (delay==0 and 180 or delay) or 60)
        end
    end)
end
if delivery then
    task.spawn(function()
        local retryOpen=0
        while not closingAlerts or (not delivery.box and not delivery:idle()) do
            if not delivery.box and deliveryTime()>=retryOpen then
                if not pcall(startDelivery) then
                    warn("Naranxia Discord queue unavailable")
                    retryOpen=deliveryTime()+10
                end
            end
            -- Check deadlines once per second, independently of HTTP latency.
            -- A blocked channel uses its local clock without polling Discord.
            if delivery.box and not closingAlerts then
                if not delivery.box.busy then task.spawn(delivery.tick,delivery) else delivery:pump() end
            end
            task.wait(1)
        end
    end)
end

local function rareDrop(plr,p,drop,origin,fullSet)
    local alert=DiscordDrop.alert(drop,origin,fullSet)
    if not alert then return end
    if not STUDIO then
        p.craftAlerts=p.craftAlerts or {}
        p.craftAlerts[HttpService:GenerateGUID(false)]=alert
    end
    relicNews:FireAllClients(plr.Name,drop.id,drop.code,plr.UserId,1,fullSet==true)
end
local ACT = {}
function ACT.resident(plr,p,a)
    local msg=Rewards.visit(plr,p,a)
    if not msg then return {ok=false,msg="Invalid request."} end
    if syncContracts(plr,p) then task.spawn(save,plr,false) end
    plr:SetAttribute("Crowns",p.crowns)
    return {ok=true,msg=msg,balance=p.crowns}
end
function ACT.drink(plr,p,id)
    local ok,msg
    if id=="all" then ok,msg=Rewards.drinkAll(p,os.time()) else ok,msg=Rewards.drink(p,id,os.time()) end
    if ok then
        syncContracts(plr,p)
        task.spawn(save,plr,false)
    end
    return {ok=ok,msg=msg}
end
function ACT.lookSlots(plr,p)
	return {ok=true,slots=(p.settings or {}).lookSlots or {}}
end
function ACT.saveLookSlot(plr,p,a)
	if type(a)~="table" or type(a.look)~="table" or type(a.slot)~="number" or a.slot%1~=0 or a.slot<1 or a.slot>3 then return {ok=false,msg="Select a valid appearance slot."} end
	p.settings=p.settings or {}
	local slots=p.settings.lookSlots or {}
	slots[tostring(a.slot)]=Looks.clean(a.look,p.outfits)
	p.settings.lookSlots=slots
	task.spawn(save,plr,false)
	return {ok=true,slots=slots,lookSlots=slots}
end
local lootRng=Random.new()
local deals:any={}
-- A private snapshot accompanies each result. Do not send the bag or
-- rebuild the character on an ordinary roll.
local rollEvent=RP:WaitForChild("RollUpdate") :: RemoteEvent
local rollClocks:any={}
local rollBlocks:any={}
local rollFlags:any={}
local exiting:any=setmetatable({},{__mode="k"})
local factionWait=setmetatable({},{__mode="k"})
local function trading(plr,p)
    local d=deals[plr]
    return p.auctionPending or p.swap or (d and (d.accepted or d.busy))
end
local function rollBlock(plr,p,size,closing)
    if not closing and (exiting[plr] or plr.Parent~=Players) then return "Leaving" end
    if not STUDIO and not plr:GetAttribute("Saving") then return "Saving unavailable" end
    if not p.look or plr:GetAttribute("Creating") then return "Create character" end
    -- Wait for the returning member's benefit, allowing time for a second
    -- membership read. A registry outage must not disable play indefinitely.
    if p.faction and (plr:GetAttribute("FactionId")~=p.faction or plr:GetAttribute("CrownLuck")==nil) then
        local start=factionWait[plr] or os.clock()
        factionWait[plr]=start
        if os.clock()-start<25 then return "Loading faction" end
    else
        factionWait[plr]=nil
    end
    if trading(plr,p) then return "Trading" end
    if (size or Rolls.size(p))>=Tree.capacity(p.rolls) then return "Bag full" end
    return nil
end
local function rollLuck(plr,p,now)
    return ITEMS.effectiveLuck(p,now,RP:GetAttribute("LikeLuckUntil"),plr:GetAttribute("CrownLuck")==true)
end
local function rollState(plr,p,stamp,measuredSize: number?)
    local size=measuredSize or Rolls.size(p)
    local clock=rollClocks[plr]
    local now=stamp or Rewards.time(p,os.time())
    Rolls.refreshLive(p,now)
    local luck,collectionLuck,gearLuck,completed=rollLuck(plr,p,now)
    return {rolls=p.rolls,balance=p.crowns,due=clock and clock.due,spinPool=clock and clock.pool,at=workspace:GetServerTimeNow(),
        luck=luck,collectionLuck=collectionLuck,completedCollections=completed,
        income=Rolls.income(p,now),period=Tree.delay(p.rolls),reason=rollBlock(plr,p,size),size=size,capacity=Tree.capacity(p.rolls),gearLuck=gearLuck,latest=p.latest,
        contracts=Rewards.progress(p),season=p.season,streak=(p.rollDay or -1)>=math.floor(now/86400)-1 and (p.streak or 0) or 0}
end
local function awardRoll(plr,p,stamp,clock)
    Rolls.refreshLive(p,stamp)
    local result=Rolls.grant(p,stamp,lootRng,RP:GetAttribute("LikeLuckUntil"),plr:GetAttribute("CrownLuck")==true,clock.pool)
    if result then
        noteItems(p)
        syncContracts(plr,p)
        plr:SetAttribute("Crowns",p.crowns)
        rareDrop(plr,p,result.drop,clock.auto and "Auto roll" or "Roll")
        Relics.record(plr,result.drop)
    end
    return result
end
-- Both PlayerRemoving and BindToClose can ask for the last save. Consume
-- an already earned spin once, before saving. Never start a successor here.
finishSessionRoll=function(plr,p)
    if exiting[plr] then return end
    exiting[plr]=true
    local clock=rollClocks[plr]
    rollClocks[plr],rollBlocks[plr],rollFlags[plr]=nil,nil,nil
    if not clock or workspace:GetServerTimeNow()<clock.due or not p or not p.rolls then return end
    if trading(plr,p) then return end
    -- Freeze the cut-off at departure. A menu transaction which was already
    -- writing may finish first, even if Guard has removed its player record.
    local stamp=os.time()
    while inflight[plr] or Guard.busy(plr) do
        if profiles[plr]~=p or (not STUDIO and not plr:GetAttribute("Saving")) then return end
        task.wait()
    end
    if profiles[plr]~=p or rollBlock(plr,p,nil,true) then return end
    if clock.auto and not p.rolls.enabled then return end
    awardRoll(plr,p,stamp,clock)
end
local stepRoll: any
local function serverTime()
    return workspace:GetServerTimeNow()
end
local function setClock(plr,p,clock)
    if rollClocks[plr]==clock then return end
    rollClocks[plr]=clock
    if not clock then return end
    Rolls.watch(clock,function()
        if profiles[plr]==p and not exiting[plr] then return rollClocks[plr] end
    end,function(now)
        if Guard.busy(plr) then return false end
        local ok,msg=pcall(stepRoll,plr,p,now)
        if not ok then warn("Roll deferred",plr.UserId,msg) end
        return true
    end,serverTime,task.delay)
end
stepRoll=function(plr,p,now,manual)
    if not p.rolls or exiting[plr] or plr.Parent~=Players or (not manual and Guard.busy(plr)) then return false,"Unavailable." end
    local stamp=os.time()
    if (STUDIO or plr:GetAttribute("Saving")) and not (deals[plr] and deals[plr].busy) then
        stamp=refreshDay(plr,p,stamp)
    end
    local size=Rolls.size(p)
    local reason=rollBlock(plr,p,size)
    local old=rollClocks[plr]
    local live=Rolls.refreshLive(p,stamp)
    local clock,due,started=Rolls.due(p.rolls,old,now,reason~=nil,manual)
    local flag=rollFlags[plr]
    local day=math.floor(stamp/86400)
    local luck,collectionLuck,gearLuck=rollLuck(plr,p,stamp)
    local cider=(p.cider or 0)>stamp
    local changed=not flag or flag.day~=day or flag.luck~=luck or flag.collectionLuck~=collectionLuck or flag.gearLuck~=gearLuck
        or flag.cider~=cider or flag.live~=live or flag.size~=size or flag.capacity~=Tree.capacity(p.rolls) or rollBlocks[plr]~=reason or clock~=old
    rollBlocks[plr]=reason
    setClock(plr,p,clock)
    if not changed and not due then return false,reason or "A roll is in progress." end
    local result
    if due then
        result=awardRoll(plr,p,stamp,old)
        if result then
            -- Only reuse this count inside one synchronous settlement.
            size=Rolls.size(p)
            rollBlocks[plr]=rollBlock(plr,p,size)
            if rollBlocks[plr] then rollClocks[plr]=nil end
        end
    end
    local state=rollState(plr,p,stamp,size)
    if result then
        -- A sale can finish a collection without adding a copy to the bag.
        -- Save that roll once, even if it was also a quest or rare reward.
        if state.collectionLuck>collectionLuck then
            local row=ITEMS.collectionBook.byItem[result.drop.id]
            if row then result.newCollection=row.id end
        end
        if result.potion or result.newCollection or result.drop.tier>=6 or result.completed>0 or result.first then
            task.defer(save,plr,false)
        end
    end
    rollFlags[plr]={day=day,luck=state.luck,collectionLuck=state.collectionLuck,gearLuck=state.gearLuck,
        cider=cider,live=live,size=state.size,capacity=state.capacity}
    if plr.Parent==Players then rollEvent:FireClient(plr,state,result) end
    if result or started then return true end
    return false,reason or "A roll is in progress."
end
function ACT.rollControl(plr,p,request)
    if exiting[plr] or trading(plr,p) then return {ok=false,msg="Finish the current exchange first."} end
    local now=workspace:GetServerTimeNow()
    if request.op=="roll" then
        local ok,msg=stepRoll(plr,p,now,true)
        return {ok=ok,msg=msg,rollState=rollState(plr,p)}
    end
    -- Settle a finished auto roll before pausing. The background tick
    -- may not yet have observed the finish during this server frame.
    local elapsed=rollClocks[plr]
    if request.op=="enable" and request.enabled==false and elapsed and elapsed.auto and elapsed.due<=now then
        stepRoll(plr,p,now,true)
    end
    local ok,message=Rolls.change(p,request)
    if ok then
        local reason=rollBlock(plr,p)
        rollBlocks[plr]=reason
        local old=rollClocks[plr]
        -- Preserve the current roll across upgrades. Only the server tick
        -- or a manual roll can settle an elapsed clock.
        setClock(plr,p,Rolls.configure(p.rolls,old,now,reason~=nil))
        syncContracts(plr,p)
        plr:SetAttribute("Crowns",p.crowns)
        if request.op=="buy" then
            syncWorldAccess(plr,p)
            task.defer(save,plr,false)
        end
    end
    return {ok=ok,msg=message,rollState=rollState(plr,p)}
end

function ACT.profile(plr: Player, p: Profile)
    local state=rollState(plr,p)
    local day=today()
	return { ok = true, crowns = p.crowns, rollState=state, today = day, renown = p.renown, streak = (p.rollDay or -1) >= day - 1 and (p.streak or 0) or 0, settings = p.settings or {}, lookSlots=(p.settings or {}).lookSlots or {}, saving = plr:GetAttribute("Saving"), inv = p.inv, gear = p.gear, activeHand=(p :: any).activeHand,
		season=(p :: any).season, contracts=state.contracts, hiddenSlots=(p :: any).hiddenSlots or {}, bank=Bank.summary(p,os.time()), stacks=p.stacks or {}, worn=p.worn or {}, skins=ITEMS.skins(p), latest=p.latest, outfits = p.outfits or {}, first = p.first, last = p.last, look = p.look }
end
do
    local Awards=require(script.Parent.RPSeasonAwards)
    function ACT.seasonClaim(plr,p,a)
        if exiting[plr] or p.swap or deals[plr] then return {ok=false,msg="Finish the current exchange first."} end
        if not p.look or plr:GetAttribute("Creating") then return {ok=false,msg="Finish creating your character."} end
        local now=Rewards.time(p,os.time())
        Rewards.refresh(p,now)
        local given,message=Awards.claim(p,a,now)
        if not given then return {ok=false,msg=message} end
        if given.items>0 then noteItems(p) end
        if given.divine then
            -- The great prize of the road is announced like any Divine, and says
            -- when it joins a copy the player already had.
            local owned=0
            for _,n in (p.stacks or {})[given.divine] or {} do owned+=n end
            if owned>1 then message..="  ·  ×"..owned.." in your bag" end
            relicNews:FireAllClients(plr.Name,given.divine,p.latest and p.latest.id==given.divine and p.latest.code or "24",plr.UserId,1,false)
        end
        syncContracts(plr,p)
        task.defer(save,plr,false)
        local reply=ACT.profile(plr,p)
        reply.msg=message
        reply.reward=given
        return reply
    end
end
local function applyFusion(plr,p,request,grouped)
    if exiting[plr] or p.swap or deals[plr] then return {ok=false,msg="Finish the current exchange first."} end
    if not p.look or plr:GetAttribute("Creating") then return {ok=false,msg="Finish creating your character."} end
    local exchange=grouped and FusionServer.commitAll or FusionServer.commit
    local drop,problem,drops=exchange(p,request)
    if not drop then return {ok=false,msg=problem} end
    noteItems(p)
    -- Fusion keeps one in-game banner per batch and never queues a webhook.
    if drop.tier==7 or drop.tier==8 then
        local same=0
        for _,result in drops do if result.id==drop.id then same+=1 end end
        relicNews:FireAllClients(plr.Name,drop.id,drop.code,plr.UserId,same,false)
    end
    task.defer(save,plr,false)
    local reply=ACT.profile(plr,p)
    reply.drop=drop
    reply.count=#drops
    reply.msg=grouped and ("Fused ×"..#drops.."  ·  "..#request.groups.." recipes")
        or ((#drops>1 and "Fused ×"..#drops or "Fused").."  ·  "..drop.name.."  ·  "..ITEMS.byId[drop.id].name)
    return reply
end
function ACT.fuse(plr,p,request)
    return applyFusion(plr,p,request,false)
end
function ACT.fuseAll(plr,p,request)
    return applyFusion(plr,p,request,true)
end
function ACT.visibility(plr,p,slot)
	if not table.find(ITEMS.armorSlots,slot) then return {ok=false} end
	p.hiddenSlots=p.hiddenSlots or {}
	p.hiddenSlots[slot]=not p.hiddenSlots[slot] or nil
	publish(plr,p)
	return ACT.profile(plr,p)
end
local pendingLocks=setmetatable({},{__mode="k"})
local function savePreferences(plr,p)
    -- Group fast taps. Release saves still capture the latest setting immediately.
    if not pendingLocks[plr] and plr:GetAttribute("Saving") then
        pendingLocks[plr]=true
        task.delay(2,function()
            pendingLocks[plr]=nil
            if profiles[plr]==p and plr:GetAttribute("Saving") then save(plr,false) end
        end)
    end
end
SETTINGS.tourPending={false}
function ACT.setting(plr: Player, p: Profile, arg: any)
	if type(arg) ~= "table" or type(arg.k) ~= "string" or not SETTINGS[arg.k] then return { ok = false } end
	if not table.find(SETTINGS[arg.k], arg.v) then return { ok = false } end
	p.settings = p.settings or {}
 local changed=p.settings[arg.k]~=arg.v
 p.settings[arg.k]=arg.v
 if changed and arg.k=="hideRolls" then savePreferences(plr,p) end
 if arg.k=="tourPending" then plr:SetAttribute("TourPending",false) end
	if arg.k=="HideHelmet" or arg.k=="HideArmour" then plr:SetAttribute(arg.k,arg.v) end
	if arg.k=="HideArmour" then syncSeraphin(plr,p) end
	return { ok = true }
end
-- the character: no name to choose, the player's Roblox name is his name in the castle (the King's choice)
function ACT.createCharacter(plr: Player, p: Profile, arg: any)
	if p.look then return { ok = false, msg = "Your character already exists. Open Looks to make changes." } end
	if type(arg) ~= "table" or type(arg.look) ~= "table" then return { ok=false, msg="Choose a valid character." } end
	p.first, p.last = nil, nil -- the Roblox name is used: no name is chosen
	p.look = Looks.clean(arg.look, p.outfits)
	publish(plr, p)
	task.spawn(save, plr, false)
	return { ok = true, msg = "Welcome to the castle, " .. plr.DisplayName .. "." }
end
-- the character menu: names and looks change whenever the player likes (the King's choice), free
function ACT.editCharacter(plr: Player, p: Profile, arg: any)
	if not p.look then return ACT.createCharacter(plr, p, arg) end
	if type(arg) ~= "table" or type(arg.look) ~= "table" then return { ok=false, msg="Choose a valid character." } end
	p.first, p.last = nil, nil
	p.look = Looks.clean(arg.look, p.outfits)
	publish(plr, p)
	task.spawn(save, plr, false)
	local r = ACT.profile(plr, p)
	r.msg = "Your character is saved."
	return r
end
-- Selling copies already in a bag requires a visit to the merchant.
local function nearMerchant(plr: Player): boolean
	local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and ((root :: BasePart).Position - Castle.MERCHANT.Position).Magnitude < 24
end
function ACT.bank(plr,p,a)
	local root=plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not root or (root.Position-Castle.BANK.Position).Magnitude>17 or type(a)~="table" or type(a.withdraw)~="boolean" then return {msg="Return to the bank."} end
    if exiting[plr] or p.swap or deals[plr] then return {ok=false,msg="Finish the current exchange first."} end
    local msg=a.withdraw and "Withdrawn" or "Deposited"
    if a.amount~=nil then
        local ok,reason=Bank.transfer(p,a.withdraw,a.amount,nil,os.time())
        if not ok then return {ok=false,msg=reason} end
        msg..=" "..Money.short(a.amount).." crowns."
    else
        local count,reason=Bank.transferItems(p,a)
        if not count then
            local fresh=ACT.profile(plr,p)
            fresh.ok=false
            fresh.bankReview=true
            fresh.msg=reason
            return fresh
        end
        msg..=" "..count..(count==1 and " item." or " items.")
    end
	publish(plr,p)
	task.spawn(save,plr,false)
	local r=ACT.profile(plr,p)
	r.msg=msg
	return r
end
function ACT.favorite(plr,p,a)
	if type(a)~="table" or type(a.id)~="string" or type(a.code)~="string" or type(a.on)~="boolean" then return {ok=false} end
	if not ITEMS.byId[a.id] or not p.inv[a.id] or (((p.stacks or {})[a.id] or {base=1})[a.code] or 0)<1 then return {ok=false,msg="Check your bag."} end
	p.settings=p.settings or {}
	p.settings.favorites=p.settings.favorites or {}
	p.settings.favorites[a.id..":"..a.code]=a.on or nil
	return ACT.profile(plr,p)
end

-- A preference can only describe future drops. No client-supplied price,
-- count, existing copy or purse is accepted here.
function ACT.autoSell(plr,p,arg)
    local settings=p.settings
    local before=settings.autoSell
    local rules=AutoSell.change(before,arg)
    if not rules then return {ok=false,msg="Invalid auto-sell rule."} end
    if not before or rules.rev~=before.rev then
        settings.autoSell=rules
        savePreferences(plr,p)
    end
    return {ok=true,autoSell=rules}
end
function ACT.saleLock(plr,p,a)
	if type(a)~="table" or type(a.id)~="string" or type(a.code)~="string" or type(a.locked)~="boolean" then return {ok=false} end
	local stack=(p.stacks or {})[a.id] or {base=1}
	if not ITEMS.byId[a.id] or not p.inv[a.id] or (stack[a.code] or 0)<1 then return {ok=false,msg="Item no longer in bag."} end
    if not ITEMS.setSaleLocked(p,a.id,a.locked) then return {ok=false,msg="Check your bag."} end
    savePreferences(plr,p)
    return ACT.profile(plr,p)
end

local exchange=Instance.new("RemoteEvent")
exchange.Name="Exchange"
exchange.Parent=RP
function ACT.sellSelection(plr,p,a)
    if Tree.level(p.rolls,"merchant")<1 then return {ok=false,msg="Unlock Merchant in Upgrades first."} end
	if deals[plr] then return {ok=false,msg="Close your trade first."} end
 if not nearMerchant(plr) then return {ok=false,msg="Return to the merchant."} end
 if p.swap then return {ok=false,msg="Finish the current exchange before selling."} end
	local plan,msg=require(RP.RPBulkSale).commit(p,a)
 if not plan then
  local current=ACT.profile(plr,p)
  current.ok=false current.msg=msg current.reviewSale=true
  return current
 end
	publish(plr,p)
	task.spawn(save,plr,false)
	local r=ACT.profile(plr,p)
    r.msg="Sold "..plan.count.." "..(plan.count==1 and "item" or "items").." for "..plan.value.." crowns."
	return r
end
local sent:any={}
local function notifyDeal(d,msg)
	for _,u in {d.a,d.b} do
		if msg then deals[u]=nil end
		if u.Parent==Players then
			local other=if u==d.a then d.b else d.a
			exchange:FireClient(u,if msg then false else {key=d.key,other=other.Name,first=u==d.a,accepted=d.accepted,rev=d.rev,mine=if u==d.a then d.x else d.y,theirs=if u==d.a then d.y else d.x,locked=d.locked==true,ready=d.ready[u]==true,otherReady=d.ready[other]==true},msg)
		end
	end
end
Players.PlayerRemoving:Connect(function(u)
	sent[u]=nil
	local d=deals[u]
	if d and not d.busy then notifyDeal(d,"Trade cancelled.") end
end)
-- Save both original inventories with a recovery record before committing a swap.
local function prepare(u,p,key,give,get,auctionJob)
	local function copy(t)
		local out={}
		for k,v in pairs(t) do out[k]=type(v)=="table" and copy(v) or v end
		return out
	end
	local snapshot=copy(p)
	if auctionJob then snapshot.auctionPending=auctionJob else snapshot.swap={key=key,give=give,get=get} end
	local retries=auctionJob and 4 or 1
    for attempt=1,retries do
        local ok,result=pcall(function()
            return store:UpdateAsync("u"..u.UserId,function(old)
                if not owns(u,old) then return nil end
                -- A timed-out UpdateAsync may already have written the intent.
                -- Acknowledge that exact receipt without replacing the snapshot.
                local waiting=old.profile and old.profile.auctionPending
                if auctionJob and waiting and waiting.tx==auctionJob.tx then return old end
                old.profile=snapshot
                old.lock.t=os.time()
                return old
            end)
        end)
        if ok then return result~=nil end
        if attempt<retries then task.wait(attempt) end
    end
    -- No decision may be submitted until a profile write is acknowledged.
    if auctionJob and u.Parent==Players then
        u:Kick("Could not verify the auction save. Rejoin to check your receipt.")
    end
    return false
end
-- The directory is a hint. Each confirmed action first saves the entire
-- pre-change profile and an idempotent intent, then resolves the lot.
function ACT.auction(u,p,a)
    local root=u.Character and u.Character:FindFirstChild("HumanoidRootPart")
    local point=Castle.AUCTION_POINT
    if not root or (root.Position-point).Magnitude>7 or Tree.level(p.rolls,"merchant")<1 then
        return {ok=false,msg="Visit the Auction House in the Grand Hall."}
    end
    if exiting[u] or p.swap or p.auctionPending or deals[u] then
        return {ok=false,msg="Finish your current exchange first."}
    end
    local service=auctionService()
    if not service:ready(u,a) then return {ok=false,msg="Wait a moment and try again."} end
    if a.op=="browse" or a.op=="mine" then
        local ok,page,reason=pcall(function()
            if a.op=="mine" then return service:mine(p) end
            return service:page(u,a.key)
        end)
        if not ok or not page then return {ok=false,msg=ok and reason or "Listings unavailable. Try refreshing."} end
        local r=ACT.profile(u,p)
        r.auction=page
        return r
    end
    if saving[u] or (not (STUDIO and not store) and not u:GetAttribute("Saving")) then
        return {ok=false,msg="Profile saving. Try again shortly."}
    end
    local job,reason=service:plan(u,p,a)
    if not job then return {ok=false,msg=reason} end
    saving[u]=true
    local ok,won,msg=pcall(function()
        if store and not prepare(u,p,nil,nil,nil,job) then
            return false,"Could not verify the save. Check your listings."
        end
        p.auctionPending=job
        return settleAuction(u,p)
    end)
    saving[u]=nil
    if not ok then
        if p.auctionPending and u.Parent==Players then u:Kick("Rejoin to recover your auction receipt.") end
        return {ok=false,msg="Could not confirm the transaction."}
    end
    if p.auctionPending or exiting[u] or profiles[u]~=p then return {ok=false,msg=msg} end
    service:invalidate(u)
    noteItems(p)
    u:SetAttribute("Crowns",p.crowns)
    task.defer(save,u,false)
    local r=ACT.profile(u,p)
    r.ok,r.msg=won,msg
    return r
end
local function canOffer(p,items)
	local used={}
	for _,item in ipairs(items) do
		if not ITEMS.free(p,item) then return false end
		local key=item.id..":"..item.code
		local slot=ITEMS.byId[item.id].slot or ITEMS.byId[item.id].kind
		local equipped=p.gear[slot]==item.id and ((p.worn or {})[slot] or "base")==item.code
		local counts=(p.stacks or {})[item.id] or {base=1}
		used[key]=(used[key] or 0)+1
		if used[key]>(counts[item.code] or 0)-(equipped and 1 or 0) then return false end
	end
	return true
end
function ACT.trade(u,p,arg)
	if type(arg)~="table" then return {msg="Invalid offer."} end
	local d=deals[u]
	if arg.op=="invite" and not d then
		local v=type(arg.target)=="number" and Players:GetPlayerByUserId(arg.target)
		if not v or v==u or not profiles[v] or deals[v] or profiles[v].auctionPending or Guard.busy(v) then return {msg="Player unavailable."} end
		if (sent[u] or 0)>time() then return {msg="Wait a moment before inviting again."} end
		sent[u]=time()+8
		d={a=u,b=v,key="t"..HttpService:GenerateGUID(false),x={},y={},rev=0,accepted=false,ready={}}
		deals[u],deals[v]=d,d
		notifyDeal(d)
		task.delay(30,function() if deals[u]==d and not d.accepted then notifyDeal(d,"Invitation expired.") end end)
		return {ok=true}
	end
	if not d or d.busy or d.key~=arg.key then return {msg="Trade unavailable."} end
	if arg.op=="cancel" then notifyDeal(d,d.accepted and "Trade cancelled." or u==d.b and "Invitation declined." or "Invitation cancelled.") return {ok=true} end
	if not d.accepted then
		if u~=d.b or arg.op~="accept" then return {msg="Waiting for an answer."} end
		d.accepted=true
		notifyDeal(d)
		task.delay(240,function() if deals[u]==d and not d.busy then notifyDeal(d,"Trade expired.") end end)
		return {ok=true}
	end
	local v=if u==d.a then d.b else d.a
	local q=profiles[v]
	if not q or not profiles[u] then notifyDeal(d,"Trade cancelled.") return {ok=false} end
	local mine=if u==d.a then d.x else d.y
	local theirs=if u==d.a then d.y else d.x
	if arg.op=="unlock" and d.locked then
		d.locked=false d.rev+=1 d.ready={} notifyDeal(d) return {ok=true}
	end
	if arg.op=="add" or arg.op=="remove" then
		if d.locked or arg.rev~=d.rev then return {msg="Review both offers before editing."} end
		if arg.op=="add" then
			if #mine>=8 then return {msg="Your offer is full."} end
			table.insert(mine,{id=arg.id,code=arg.code})
			if not canOffer(p,mine) then table.remove(mine) return {msg="No spare copy available."} end
		else
			local i=arg.index
			if arg.rev~=d.rev or type(i)~="number" or i%1~=0 or i<1 or i>#mine then return {msg="Check your offer."} end
			table.remove(mine,i)
		end
		d.rev+=1 d.ready={}
		notifyDeal(d)
		return {ok=true}
	end
	if arg.op~="confirm" or arg.rev~=d.rev then return {msg="Offers changed. Review them again."} end
	if #mine+#theirs==0 then return {msg="Add an item first."} end
	if not canOffer(p,mine) or not canOffer(q,theirs) then notifyDeal(d,"An item is no longer available.") return {ok=false} end
	if d.ready[u] then d.ready[u]=nil notifyDeal(d) return {ok=true} end
    -- Check the final balance of both inventories before either side commits.
    if not Rolls.canTrade(p,mine,theirs) or not Rolls.canTrade(q,theirs,mine) then
        return {ok=false,msg="Not enough bag space. Adjust the offers or free some slots."}
    end
	if not d.ready[v] then d.ready[u]=true notifyDeal(d) return {ok=true} end
	if not d.locked then
		d.locked=true d.rev+=1 d.ready={} notifyDeal(d) return {ok=true}
	end
    if Guard.busy(v) or exiting[u] or exiting[v] or p.swap or q.swap then
        return {ok=false,msg="Wait for both inventories to finish updating."}
    end
	if saving[u] or saving[v] then return {msg="Saving profiles. Try again shortly."} end
	local sandbox=STUDIO and not store
	if not sandbox and not (store and u:GetAttribute("Saving") and v:GetAttribute("Saving")) then return {msg="Both profiles need active saving."} end
	d.busy=true
	saving[u],saving[v]=true,true
	local commit=sandbox
	if not sandbox and prepare(u,p,d.key,mine,theirs,nil) and prepare(v,q,d.key,theirs,mine,nil) and u.Parent==Players and v.Parent==Players then
		commit=decision(d.key,"commit")
	end
	if commit then
		ITEMS.transfer(p,mine,theirs)
		ITEMS.transfer(q,theirs,mine)
		noteItems(p) noteItems(q)
	end
	saving[u],saving[v]=nil,nil
	notifyDeal(d,commit and "Trade completed." or "Trade cancelled. Items unchanged.")
	for _,who in {u,v} do task.spawn(save,who,false) end
	return {ok=true}
end
-- wear or take off an item you own
function ACT.selectHand(plr: Player, p: Profile, slot: any)
	if not Factions.selectHand(plr,slot) then return {ok=false} end
	return ACT.profile(plr,p)
end
function ACT.equip(plr: Player, p: Profile, id: any)
	local it,off=ITEMS.wear(p,id)
	if not it then return {ok=false,msg="That item is not in your bag."} end
	publish(plr, p)
	local r = ACT.profile(plr, p)
	task.spawn(save,plr,false)
	r.msg = off and ("You took off the " .. it.name .. ".") or ("You wear the " .. it.name .. ".")
	return r
end

-- Change only how an equipped piece looks.
function ACT.skin(plr: Player, p: Profile, a: any)
	if p.swap then return {ok=false,msg="Finish the current exchange first."} end
	local ok,msg=ITEMS.setSkin(p,a.slot,a.id)
	if not ok then return {ok=false,msg=msg} end
	publish(plr,p)
	local r=ACT.profile(plr,p)
	task.spawn(save,plr,false)
	r.msg=msg
	return r
end

-- Keep day rollover and settlement independent of player movement.
task.spawn(function()
    while true do
        task.wait(15)
        for plr,p in pairs(profiles) do
            if not exiting[plr] and not Guard.busy(plr) and (STUDIO or plr:GetAttribute("Saving"))
                and not (deals[plr] and deals[plr].busy) then refreshDay(plr,p) end
        end
    end
end)
if not isolated then task.spawn(function() require(game.ServerScriptService.RPLikeGoals).start(RP) end) end
require(game.ServerScriptService.RPCommunityRewards).install(world,ACT,save,function(plr,p)
 return deals[plr]~=nil or p.swap~=nil
end)
require(script.Parent:WaitForChild("RPHourEvents")).start(RP)
Rewards.startPotions(world,function(plr)
    if not exiting[plr] and not deals[plr] and not Guard.busy(plr) then return profiles[plr] end
    return nil
end,save)
Factions.init({ arrivalFor=arrivalFor, profile = function(plr: Player) return profiles[plr] end, publish = publish, save=save, act = ACT, world = world })
require(game:GetService("ServerScriptService"):WaitForChild("RPIdleReturn")).install(RP,function(plr)
 local p=profiles[plr]
 return not p or deals[plr]~=nil or p.swap~=nil or saving[plr]==true or Guard.busy(plr)
end,save)
-- Recovery tick for newly eligible profiles and changes to daily bonuses.
task.spawn(function()
    local function recover(player: Player,profile: Profile,now: number)
        local ok,msg=pcall(stepRoll,player,profile,now)
        if not ok then warn("Auto roll deferred",player.UserId,msg) end
    end
    while task.wait(.25) do
        local now=workspace:GetServerTimeNow()
        for player,profile in profiles do
            if player.Parent==Players then
                task.spawn(recover,player,profile,now)
            end
        end
    end
end)
-- "Writing in the chat": a flag on the character, two changes a second at most
-- to switch it on. Switching off always passes.
local typed=setmetatable({},{__mode="k"})
RP:WaitForChild("Typing").OnServerEvent:Connect(function(plr: Player,on: any)
    local char=plr.Character
    if type(on)~="boolean" or not char then return end
    if not on then char:SetAttribute("Typing",nil) return end
    local now=os.clock()
    if now-(typed[plr] or 0)<.5 then return end
    typed[plr]=now
    char:SetAttribute("Typing",true)
    task.delay(45,function() if typed[plr]==now and char.Parent then char:SetAttribute("Typing",nil) end end)
end)
call.OnServerInvoke = function(plr: Player, action: any, arg: any)
    if exiting[plr] or plr.Parent~=Players or not Guard.request(plr,action,arg) then
        return {ok=false,msg="Request unavailable. Please try again."}
    end
	local now = os.clock()
    -- Opening a page refreshes its data. It must not consume the next click.
    local reading=action=="profile" or action=="factions" or action=="lookSlots"
    -- Roll and Pause are governed by the active server clock, not the
    -- debounce on counter transactions. Guard still limits every request.
    local rollButton=action=="rollControl" and (arg.op=="roll" or arg.op=="enable" and arg.enabled==false)
    if not rollButton then
        local throttle=reading and lastRead or action=="autoSell" and lastSaleRule or last
        local interval=(action=="setting" or action=="trade" or action=="autoSell" or action=="saleLock") and 0.05 or 0.25
        if throttle[plr] and now-throttle[plr]<interval then return {ok=false,msg="Slow down."} end
        throttle[plr]=now
    end
	local p = profiles[plr]
	if not p then return { ok = false, msg = "Your profile is still loading." } end
    local cancel=action=="trade" and type(arg)=="table" and arg.op=="cancel"
    if action=="auction" or action=="sellSelection" or action=="bank" then
        local c=plr.Character
        local hum=c and c:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health<=0 or c:GetAttribute("Cuffed") or c:GetAttribute("Finishing")
            or plr:GetAttribute("JailUntil") or plr:GetAttribute("EscortedBy") then
            return {ok=false,msg="Finish your current action before using this counter."}
        end
    end
    if not STUDIO and not plr:GetAttribute("Saving") and not reading and not cancel then
        return {ok=false,msg="Saving is unavailable. Rejoin before making changes."}
    end
    if plr.Character and plr.Character:GetAttribute("Downed") and action~="profile" and not cancel then return {ok=false,msg="You are downed."} end
	if p.auctionPending and not reading then return {ok=false,msg="Checking auction receipt..."} end
    if deals[plr] and deals[plr].busy then return {ok=false,msg="Completing trade..."} end

	local f = type(action) == "string" and ACT[action]
	if not f then return { ok = false, msg = "Unknown request." } end
    if Guard.busy(plr) and not reading then return {ok=false,msg="Please wait for your previous action."} end
    if not Guard.busy(plr) and (STUDIO or plr:GetAttribute("Saving")) then refreshDay(plr,p) end
    if reading then return f(plr,p,arg) end
    inflight[plr]=true
    local reply=Guard.invoke(plr,p,f,arg)
    inflight[plr]=nil
    return reply
end
Players.PlayerRemoving:Connect(function(plr)
    last[plr]=nil
    lastRead[plr]=nil
    lastSaleRule[plr]=nil
    tagHooked[plr]=nil
    Factions.left(plr)
end)