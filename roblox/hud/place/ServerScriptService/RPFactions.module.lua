-- RPFactions (server module, required by RPServer): the factions players found (doc: Factions), the throne hour's capture
-- (doc: Le trône) and its fights (doc: Règles du combat). One castle, one server: every faction lives in one saved record.
-- The leader manages membership and grants officers the right to invite.
-- From :00 to :10 of every hour a circle lights before the throne: each second the faction with the most members standing in it
-- fills its gauge. Faction combat covers the Throne Room and Royal Way during those ten minutes, between members of
-- different factions. At :10 the highest gauge takes the throne: its colours go on every banner and shield (attribute Reign),
-- its leader wears the crown, every member present gets 20 crowns. Texts in English.
local Players = game:GetService("Players")
local DSS = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local RS = game:GetService("ReplicatedStorage")
local RP = RS:WaitForChild("RP")
local Money=require(RP.RPRollTree).money
local Guard=require(script.Parent:WaitForChild("RPGuard"))
local Castle = require(RP:WaitForChild("RPCastle"))
local ITEMS = require(RP:WaitForChild("RPItems"))
local strikeTiming = require(RP:WaitForChild("RPStrikeTiming"))
local Ballistics=require(RP:WaitForChild("RPBallistics"))
local Finish=require(RP:WaitForChild("RPFinish"))

local STUDIO = game:GetService("RunService"):IsStudio()
local F = {}
F.COST = 400
F.REWARD = 20
F.PALETTE = { "2a4aa8", "a3202a", "2f7a3a", "6a2c8a", "2a2830", "e8e2cc", "e2b43c", "c8642a",
	"16294f", "5c1626", "1f6f72", "5aa7d6", "8d95a5", "c9a06a" }
local Heraldry=require(RP:WaitForChild("RPHeraldry"))
F.PATTERNS=Heraldry.list
local api -- set by F.init: profile(plr), publish(plr, p)

-- ===== the record: every faction, the reign =====
local store: DataStore? = nil
if not STUDIO or game:GetService("ServerStorage"):GetAttribute("IsolatedPlaytest")~=true then
    pcall(function() store = DSS:GetDataStore("NaranxiaRP_Factions_1") end)
end
local History=require(script.Parent.RPThroneHistory)
local Officers=require(script.Parent.RPFactionOfficers)
local Seen=require(script.Parent.RPFactionPresence)
local Rewards=require(script.Parent.RPRewards)
local Potions=require(RP:WaitForChild("RPPotions"))
local giftRng=Random.new()
local W = { list = {}, reign = nil }
local function worldState() return W end
local allies = require(script.Parent.RPThroneAllies).new(worldState)
local orders
local dirty = false
local loaded, trusted = false, false -- trusted: the record was read, so it may be written (never overwrite what could not be read)
local function snapshot(w)
	local out = { list = {}, reign = w.reign, throneHistorySince = w.throneHistorySince }
	if type(w.throneHistory)=="table" then out.throneHistory=table.clone(w.throneHistory) end
	for id, f in pairs(w.list) do
		local copy = table.clone(f)
		copy.members = table.clone(f.members)
        copy.officers=Officers.copy(f)
        copy.lastSeen=Seen.copy(f)
		out.list[id] = copy
	end
	return out
end

local baseline
local function load()
    if not STUDIO and not store then
        pcall(function() store=DSS:GetDataStore("NaranxiaRP_Factions_1") end)
    end
	if store then
		for _ = 1, 3 do
            local ok,record,base=pcall(function()
                local world=(store :: DataStore):GetAsync("world")
                if world==nil then world={list={}} end
                assert(type(world)=="table" and (world.list==nil or type(world.list)=="table"))
                world.list=world.list or {}
                if not STUDIO and not world.throneHistorySince then world.throneHistorySince=os.time() end
                return world,snapshot(world)
            end)
            if ok then
                W,baseline=record,base
				trusted = true
				break
			end
			task.wait(2)
		end
	end
    loaded=trusted or STUDIO
end
-- Apply only local changes to the latest shared record.
local function merge(remote, before, after)
	local current = snapshot(remote or {list = {}})
	if after.throneHistorySince then
		current.throneHistorySince=math.min(tonumber(current.throneHistorySince) or after.throneHistorySince,after.throneHistorySince)
		current.throneHistory=History.merge(current.throneHistory,after.throneHistory,os.time())
	end
	for id, f in pairs(after.list) do
		local base, live = before.list[id], current.list[id]
		if not base then
			if not live then current.list[id] = f end
		elseif live then
			if live.leader==base.leader and (f.c1~=base.c1 or f.c2~=base.c2 or f.pat~=base.pat) then
				live.c1,live.c2,live.pat=f.c1,f.c2,f.pat
			end
            if live.leader==base.leader and f.join~=base.join then live.join=f.join end
            if live.leader==base.leader and f.rankStamp~=base.rankStamp then
                live.ranks,live.titles,live.rankStamp=f.ranks,f.titles,f.rankStamp
            end
			for uid, name in pairs(f.members) do
				if base.members[uid] ~= name and live.members[uid] == base.members[uid] then live.members[uid] = name end
			end
            Seen.merge(live,f)
			local delta = (f.hours or 0) - (base.hours or 0)
			if delta > 0 then live.hours = (live.hours or 0) + delta end
		end
	end
	for id, base in pairs(before.list) do
		local live, f = current.list[id], after.list[id]
		if live then
			for uid in pairs(base.members) do
                if not f or not f.members[uid] then
                    live.members[uid]=nil
                    Seen.forget(live,uid)
                    Officers.remove(live,uid)
                elseif base.officers and base.officers[uid] and live.officers[uid]==base.officers[uid]
                    and not (f.officers and f.officers[uid]) then
                    -- A departure followed by an immediate rejoin also ends that grant.
                    Officers.remove(live,uid)
                end
			end
			if not next(live.members) then
				current.list[id] = nil
				if current.reign == id then current.reign = nil end
			elseif not live.members[live.leader] then
				live.leader = Officers.heir(live)
                Officers.remove(live,live.leader)
			end
		end
	end
	if after.reign and after.reign ~= before.reign and current.list[after.reign] then current.reign = after.reign end
	return current
end
local writing = false
local committing = false
-- every server writes the same key "world"; Roblox takes one write per key every 6 s across all servers, so a server waits
-- WRITE_GAP between its own writes (with a little random spread) and gathers the changes made meanwhile into the next one
local WRITE_GAP = 12
local lastWrite = -math.huge
local function save(final)
	if writing or not (store and dirty and trusted and baseline) then return end
	writing = true
	while dirty do
		local wait = lastWrite + WRITE_GAP + math.random() * 4 - os.clock()
		if wait > 0 and not final then task.wait(wait) end
		lastWrite = os.clock()
		dirty = false
		local before, after = baseline, snapshot(W)
        committing=true
		local ok, result = pcall(function()
			return (store :: DataStore):UpdateAsync("world", function(remote)
				return merge(remote, before, after)
			end)
		end)
        committing=false
		if not ok or not result then
			dirty = true
			warn("Faction save failed", result)
			break
		end
		baseline = after
	end
	writing = false
end
local function changed() dirty = true; task.spawn(save) end

local function uidOf(plr: Player) return tostring(plr.UserId) end
local function nameOf(plr: Player) local n = plr:GetAttribute("RPName") return (n and n ~= "") and n or plr.DisplayName end
local function crier(text) RP:SetAttribute("Crier", text .. "|" .. os.clock()) end

-- the reign on every client: banners and shields (RPCastleClient), the crown, the faction board
local function royalStatus(plr,id,f)
    local uid=uidOf(plr)
    local member=f~=nil and id==W.reign and f.members[uid]~=nil
    plr:SetAttribute("RoyalCombat",member)
    plr:SetAttribute("CrownLuck",member)
    plr:SetAttribute("Crowned",(member and f.leader==uid) or nil)
end
local function setReign()
	local f = W.reign and W.list[W.reign]
	RP:SetAttribute("Reign", f and HttpService:JSONEncode({ id = W.reign, name = f.name, tag = f.tag, c1 = f.c1, c2 = f.c2, pat = f.pat }) or "")
	for _, plr in ipairs(Players:GetPlayers()) do
        royalStatus(plr,plr:GetAttribute("FactionId"),f)
	end
 if orders then orders.sync() end
end
-- The rank name a leader gave to an ordinary member. The list of a faction
-- and its members are replaced as a whole, never edited in place.
F.MAXRANKS=8
function F.title(f,uid)
    local title=type(f.titles)=="table" and f.titles[uid]
    if type(title)~="string" or uid==f.leader or Officers.grant(f,uid) then return nil end
    return type(f.ranks)=="table" and table.find(f.ranks,title) and title or nil
end
-- what a player shows of his faction: name and tag on his name tag, colours on his shield
local function show(plr: Player, id: string?, batch: boolean?)
	local f = id and W.list[id]
    if f and not f.members[uidOf(plr)] then f=nil end
    plr:SetAttribute("FactionTitle",f and F.title(f,uidOf(plr)) or nil)
	plr:SetAttribute("FactionId", f and id or nil)
    royalStatus(plr,id,f)
	plr:SetAttribute("Faction", f and f.name or "")
	plr:SetAttribute("FactionTag", f and f.tag or nil)
    if not f then plr:SetAttribute("FactionAsks",nil) end
	plr:SetAttribute("FactionColours", f and HttpService:JSONEncode({ c1 = f.c1, c2 = f.c2, pat = f.pat }) or nil)
	plr:SetAttribute("FactionLeader", (f and f.leader == uidOf(plr)) or nil)
    plr:SetAttribute("FactionOfficer",(f and f.leader~=uidOf(plr) and Officers.grant(f,uidOf(plr))~=nil) or nil)
 if f then plr:SetAttribute("ThroneSupport",nil) end
 if orders and not batch then orders.sync() end
end
local function online(id: string)
	local out = {}
	for _, plr in ipairs(Players:GetPlayers()) do if plr:GetAttribute("FactionId") == id then out[#out + 1] = plr end end
	return out
end
local function refresh(id: string)
    local members=online(id)
    for _,plr in ipairs(members) do show(plr,id,true) end
    -- Publish the final court after every membership attribute is current.
    if orders and #members>0 then orders.sync() end
end

-- a name or a motto as every player may see it: refused when the filter hides any of it
local function clean(plr: Player, s: any, min: number, max: number): string?
	if type(s) ~= "string" then return nil end
	s = s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	if #s < min or #s > max then return nil end
	local ok, out = pcall(function() return TextService:FilterStringAsync(s, plr.UserId):GetNonChatStringForBroadcastAsync() end)
	if not ok or out ~= s then return nil end
	return s
end

-- ===== the menu's requests =====
local invites: { [Player]: { [string]: {sender:string,grant:string} } } = {}
local function validInvitation(group,ticket)
    return type(ticket)=="table" and Officers.grant(group,ticket.sender)==ticket.grant
end
local function revokeInvites(id,uid)
    for _,pending in invites do
        if pending[id] and pending[id].sender==uid then pending[id]=nil end
    end
end
-- A remote demotion must apply even before the next periodic roster refresh.
-- An unavailable read leaves the invitation intact for a later attempt.
local function currentGrant(id,group,sender,grant)
    if not grant or not group or W.list[id]~=group or Officers.grant(group,sender)~=grant then return false end
    if grant=="leader" or (STUDIO and not store) then return true end
    if not trusted or not store then return false end
    local ok,allowed=pcall(function()
        local options=Instance.new("DataStoreGetOptions")
        options.UseCache=false
        local latest=store:GetAsync("world",options)
        return Officers.grant(latest and latest.list[id],sender)==grant
    end)
    return ok and allowed and W.list[id]==group and Officers.grant(group,sender)==grant
end
local joining=setmetatable({},{__mode="k"})
local absent={}
-- Who may come in: "open" at once, "ask" after an answer, "closed" by
-- invitation. Requests live in this castle only, like invitations.
local MODES={open=true,ask=true,closed=true}
local function modeOf(f) return MODES[f.join] and f.join or "ask" end
local asks: { [string]: { [Player]: number } } = {}
local function asking(id)
    local list={}
    for plr,at in asks[id] or {} do
        if plr.Parent==Players and not plr:GetAttribute("FactionId") and W.list[id] then
            list[#list+1]={plr=plr,at=at}
        else asks[id][plr]=nil end
    end
    table.sort(list,function(a,b) return a.at<b.at end)
    return list
end
local function recruiters(id)
    local out={}
    for _,o in ipairs(online(id)) do if Officers.grant(W.list[id],uidOf(o)) then out[#out+1]=o end end
    return out
end
local function tellAsks(id,newcomer)
    local n=#asking(id)
    for _,o in ipairs(online(id)) do
        local may=Officers.grant(W.list[id],uidOf(o))~=nil
        o:SetAttribute("FactionAsks",may and n or nil)
        if may and newcomer then o:SetAttribute("FactionAsk",nameOf(newcomer).."|"..os.clock()) end
    end
end
local function dropAsks(plr)
    for id,list in asks do if list[plr] then list[plr]=nil tellAsks(id) end end
end
local function directory(plr)
    local here={}
    local staff={}
    for _,o in ipairs(Players:GetPlayers()) do
        local id=o:GetAttribute("FactionId")
        if id then
            here[id]=(here[id] or 0)+1
            if W.list[id] and Officers.grant(W.list[id],uidOf(o)) then staff[id]=true end
        end
    end
    local out={}
    for id,f in pairs(W.list) do
        if type(f.name)~="string" or type(f.tag)~="string" or type(f.members)~="table" then continue end
        local n=0
        for _ in pairs(f.members) do n+=1 end
        out[#out+1]={id=id,name=f.name,tag=f.tag,c1=f.c1,c2=f.c2,pat=f.pat,members=n,here=here[id] or 0,hours=f.hours or 0,
            reign=W.reign==id,mode=modeOf(f),staff=staff[id]==true,asked=asks[id]~=nil and asks[id][plr]~=nil,
            invited=invites[plr]~=nil and validInvitation(f,invites[plr][id])}
    end
    table.sort(out,function(a,b)
        if a.reign~=b.reign then return a.reign end
        if a.here~=b.here then return a.here>b.here end
        if a.members~=b.members then return a.members>b.members end
        return a.name<b.name
    end)
    for i=#out,81,-1 do out[i]=nil end
    return out
end
local ACT = {}
function ACT.factions(plr: Player, p: any)
    if not loaded or joining[plr] then return {ok=false,msg="Faction records are loading. Try again shortly."} end
	local id = plr:GetAttribute("FactionId")
	local f = id and W.list[id]
    local r: any = { ok=true, cost=F.COST, palette=F.PALETTE, patterns=F.PATTERNS, crowns=p.crowns, invites={}, present={}, requests={}, directory=directory(plr) }
    for fid,ticket in pairs(invites[plr] or {}) do
        local g=W.list[fid]
        if g and validInvitation(g,ticket) then
            table.insert(r.invites,{id=fid,name=g.name,tag=g.tag,c1=g.c1,c2=g.c2,pat=g.pat})
        end
    end
	if f then
		local list = {}
		local here = {}
		local present=Players:GetPlayers()
		for _, o in ipairs(present) do here[uidOf(o)] = true end
        for uid,nm in pairs(f.members) do
            list[#list+1]={uid=uid,name=nm,leader=uid==f.leader,online=here[uid]==true,lastSeen=Seen.at(f,uid),
                officer=uid~=f.leader and Officers.grant(f,uid)~=nil,title=F.title(f,uid)}
        end
        table.sort(list,function(a,b)
            if a.leader~=b.leader then return a.leader end
            if a.officer~=b.officer then return a.officer end
            return a.name<b.name
        end)
        local grant=Officers.grant(f,uidOf(plr))
		r.mine = { id = id, name = f.name, tag = f.tag, c1 = f.c1, c2 = f.c2, pat = f.pat, hours = f.hours or 0, leader = f.leader == uidOf(plr), members = list, reign = W.reign == id }
        r.mine.officer=grant~=nil and grant~="leader"
        r.mine.canInvite=grant~=nil
        r.mine.mode=modeOf(f)
        r.mine.ranks=type(f.ranks)=="table" and f.ranks or {}
        r.mine.maxRanks=F.MAXRANKS
        if r.mine.canInvite then
            for _,entry in asking(id) do table.insert(r.requests,{uid=uidOf(entry.plr),name=nameOf(entry.plr)}) end
			for _, o in ipairs(present) do
				if not o:GetAttribute("FactionId") then r.present[#r.present + 1] = { uid = uidOf(o), name = nameOf(o) } end
			end
		end
	end
	return r
end
function ACT.found(plr: Player, p: any, arg: any)
    if require(RP.RPRollTree).level(p.rolls,"founder")<1 then return {ok=false,msg="Unlock Founder in Upgrades first."} end
    if joining[plr] then return {ok=false,msg="Faction records are loading. Try again shortly."} end
    if not loaded or (not trusted and (not STUDIO or store~=nil)) then
        return {ok=false,msg="Faction records are unavailable. Try again shortly."}
    end
	if plr:GetAttribute("FactionId") then return { ok = false, msg = "Leave your faction before founding another." } end
	if not allies.canJoin(plr,nil) then return {ok=false,msg="You’re helping a side. Create a faction after this battle."} end
    if type(arg) ~= "table" then return { ok = false, msg = "Fill in the name and the tag." } end
	local cost = STUDIO and RP:GetAttribute("TestCost") or F.COST -- Studio tests may found for less
	if Money.cmp(p.crowns,cost)<0 then return { ok = false, msg = "Founding a faction costs " .. F.COST .. " crowns." } end
	local name = clean(plr, arg.name, 3, 24)
	if not name then return { ok = false, msg = "That name is not allowed: 3 to 24 letters, nothing the filter hides." } end
	local tag = type(arg.tag) == "string" and arg.tag:upper() or ""
	if not tag:match("^%u%u%u?%u?$") or not clean(plr, tag, 2, 4) then return { ok = false, msg = "The tag is 2 to 4 letters, A to Z." } end
    local unavailable={ok=false,msg="Faction records are unavailable. Try again shortly."}
    local function conflict(list)
        for _,g in pairs(list) do
            if type(g)~="table" or type(g.name)~="string" or type(g.tag)~="string" then return unavailable end
            if g.name:lower()==name:lower() then return {ok=false,msg="A faction already has that name."} end
            if g.tag:upper()==tag then return {ok=false,msg="A faction already has that tag."} end
        end
        return nil
    end
    local collision=conflict(W.list)
    if collision then return collision end
	if not table.find(F.PALETTE, arg.c1) or not table.find(F.PALETTE, arg.c2) or arg.c1 == arg.c2 then return { ok = false, msg = "Pick two different colours." } end
	if not Heraldry.valid(arg.pat) then return { ok=false, msg="Pick a banner pattern." } end
    -- The local directory may predate a faction founded on another server.
    -- Check the current directory and repeat the local checks after the read.
    local remoteList
    if not STUDIO then
        if not store or plr.Parent~=Players or api.profile(plr)~=p then return unavailable end
        local options=Instance.new("DataStoreGetOptions")
        options.UseCache=false
        local ok,record=pcall(function() return store:GetAsync("world",options) end)
        if not ok or (record==nil and next(W.list)~=nil) then return unavailable end
        if record~=nil then
            if type(record)~="table" or type(record.list)~="table" then return unavailable end
            remoteList=record.list
            collision=conflict(remoteList)
            if collision then return collision end
        end
        collision=conflict(W.list)
        if collision then return collision end
    end
    if plr.Parent~=Players or api.profile(plr)~=p or (not STUDIO and not plr:GetAttribute("Saving")) then
        return {ok=false,msg="Your profile is no longer active."}
    end
    if p.faction or plr:GetAttribute("FactionId") then return {ok=false,msg="You already have a faction."} end
    if not allies.canJoin(plr,nil) then return {ok=false,msg="You’re helping a side. Create a faction after this battle."} end
    if Money.cmp(p.crowns,cost)<0 then return {ok=false,msg="You need "..(cost-p.crowns).." more crowns."} end
    local id = HttpService:GenerateGUID(false):sub(1, 8)
    if W.list[id] or (remoteList and remoteList[id]) then return unavailable end
	local uid = uidOf(plr)
	W.list[id] = { name = name, tag = tag, c1 = arg.c1, c2 = arg.c2, pat = arg.pat, leader = uid, members = { [uid] = nameOf(plr) }, lastSeen = { [uid] = os.time() }, hours = 0, created = os.time() }
	p.crowns = Money.sub(p.crowns,cost)
	p.faction = id
	invites[plr] = nil
    dropAsks(plr)
	changed()
	show(plr, id)
	api.publish(plr, p)
    if api.save then task.defer(api.save,plr,false) end
	crier(nameOf(plr) .. " founds the faction " .. name .. " [" .. tag .. "].")
	return { ok = true, msg = "You founded " .. name .. " [" .. tag .. "]. Invite members from this menu." }
end
local function editIdentity(plr,p,arg,key)
 local id=plr:GetAttribute("FactionId")
 local group=id and W.list[id]
 local uid=uidOf(plr)
 if not group or group.leader~=uid or not group.members[uid] then
  return {ok=false,msg="Only the faction leader can change the "..key.."."}
 end
 local previous=group[key]
 local value
 if key=="tag" then
  local tag=type(arg)=="string" and arg:upper() or ""
  if not tag:match("^%u%u%u?%u?$") or not clean(plr,tag,2,4) then
   return {ok=false,msg="Choose a tag of 2 to 4 letters, A to Z, accepted by the filter."}
  end
  value=tag
 else
  value=clean(plr,arg,3,24)
  if not value then return {ok=false,msg="Choose a name of 3 to 24 letters accepted by the filter."} end
 end
 if value==previous then return {ok=false,msg="Choose a different "..key.."."} end
 local function allowed(world)
  local live=world and world.list and world.list[id]
  if not live or live.leader~=uid or not live.members[uid] or live[key]~=previous then return false end
  for other,g in pairs(world.list) do
   if other~=id and g[key]:lower()==value:lower() then return false end
  end
  return true
 end
 if plr:GetAttribute("FactionId")~=id or not allowed(W) then
  return {ok=false,msg="That "..key.." is taken or your faction changed."}
 end
 if not store or not trusted then return {ok=false,msg="Faction storage unavailable. Try again later."} end
 local ok,result=pcall(function()
  return store:UpdateAsync("world",function(remote)
   if not allowed(remote) then return nil end
   remote.list[id][key]=value
   return remote
  end)
 end)
 if not ok or not result then return {ok=false,msg="That "..key.." is taken or the faction is not synced. Try again later."} end
 if W.list[id]==group and group[key]==previous then
  group[key]=value
  refresh(id)
  if W.reign==id then setReign() end
 end
 return {ok=true,msg="Faction "..key.." updated.",board=ACT.factions(plr,p)}
end
function ACT.renameFaction(plr,p,arg)
 return editIdentity(plr,p,arg,"name")
end
function ACT.changeFactionTag(plr,p,arg)
 return editIdentity(plr,p,arg,"tag")
end
function ACT.banner(plr,p,arg)
	local id=plr:GetAttribute("FactionId")
	local f=id and W.list[id]
	if not f or f.leader~=uidOf(plr) or not f.members[uidOf(plr)] then return {ok=false,msg="Only the faction leader can edit the banner."} end
	if type(arg)~="table" or not table.find(F.PALETTE,arg.c1) or not table.find(F.PALETTE,arg.c2) or arg.c1==arg.c2 then
		return {ok=false,msg="Pick two different colours."}
	end
	if not Heraldry.valid(arg.pat) then return {ok=false,msg="Pick a banner pattern."} end
    if not loaded or joining[plr] or p.faction~=id or arg.id~=id then return {ok=false,msg="Reopen your faction."} end
	f.c1,f.c2,f.pat=arg.c1,arg.c2,arg.pat
	refresh(id)
	if W.reign==id then setReign() end
	changed()
	return {ok=true,msg="Faction banner updated.",board=ACT.factions(plr,p)}
end
function ACT.officer(plr,p,arg)
    local id=plr:GetAttribute("FactionId")
    local f=id and W.list[id]
    local leader=uidOf(plr)
    if not loaded or joining[plr] or not f or p.faction~=id or Officers.grant(f,leader)~="leader" then
        return {ok=false,msg="Only the faction leader can appoint officers."}
    end
    if type(arg)~="table" or type(arg.enabled)~="boolean" then return {ok=false,msg="Invalid rank."} end
    local member=tostring(arg.uid)
    if member==leader or not f.members[member] then return {ok=false,msg="Choose another member."} end
    local prior=Officers.grant(f,member)
    if (prior~=nil)==arg.enabled then return {ok=true,board=ACT.factions(plr,p),msg="Rank unchanged."} end
    local grant=arg.enabled and HttpService:GenerateGUID(false) or nil
    if STUDIO and not store then
        Officers.assign(f,leader,member,prior,grant)
    else
        if not store or not trusted then return {ok=false,msg="Faction storage unavailable."} end
        local ok,result=pcall(function()
            return store:UpdateAsync("world",function(remote)
                if W.list[id]~=f or p.faction~=id or not f.members[member] or f.leader~=leader then return nil end
                local group=remote and remote.list and remote.list[id]
                if not Officers.assign(group,leader,member,prior,grant) then return nil end
                return remote
            end)
        end)
        if not ok or not result or W.list[id]~=f or not f.members[member] or f.leader~=leader then
            return {ok=false,msg="Roster not synced. Reopen the faction and try again."}
        end
        Officers.sync(f,result.list[id])
        local base=baseline and baseline.list[id]
        if base then Officers.sync(base,result.list[id]) end
    end
    if not grant then revokeInvites(id,member) end
    refresh(id)
    return {ok=true,msg=f.members[member]..(grant and " is now an officer." or " is now a member."),board=ACT.factions(plr,p)}
end
function ACT.rank(plr,p,arg)
    local id=plr:GetAttribute("FactionId")
    local f=id and W.list[id]
    local leader=uidOf(plr)
    if not loaded or joining[plr] or not f or p.faction~=id or f.leader~=leader then
        return {ok=false,msg="Only the faction leader can change the ranks."}
    end
    local ranks=table.clone(type(f.ranks)=="table" and f.ranks or {})
    local titles=table.clone(type(f.titles)=="table" and f.titles or {})
    local msg
    if arg.op=="add" then
        if #ranks>=F.MAXRANKS then return {ok=false,msg=F.MAXRANKS.." ranks at most."} end
        local name=clean(plr,arg.name,2,16)
        if W.list[id]~=f or f.leader~=leader then return {ok=false,msg="Reopen your faction."} end
        if not name then return {ok=false,msg="Use 2 to 16 letters accepted by the filter."} end
        ranks=table.clone(type(f.ranks)=="table" and f.ranks or {})
        for _,taken in {"leader","officer","member","king","owner","royal guard"} do
            if name:lower()==taken then return {ok=false,msg="That rank already exists."} end
        end
        for _,old in ranks do if old:lower()==name:lower() then return {ok=false,msg="That rank already exists."} end end
        table.insert(ranks,name)
        msg="Rank "..name.." added."
    elseif arg.op=="remove" then
        local at=table.find(ranks,arg.name)
        if not at then return {ok=false,msg="That rank is gone."} end
        table.remove(ranks,at)
        for uid,title in titles do if title==arg.name then titles[uid]=nil end end
        msg="Rank removed."
    elseif arg.op=="set" then
        local uid=tostring(arg.uid)
        if not f.members[uid] or uid==f.leader or Officers.grant(f,uid) then return {ok=false,msg="Choose a member."} end
        if arg.name and not table.find(ranks,arg.name) then return {ok=false,msg="That rank is gone."} end
        titles[uid]=arg.name
        msg=f.members[uid].."  ·  "..(arg.name or "Member")
    else return {ok=false,msg="Invalid choice."} end
    for uid in titles do if not f.members[uid] then titles[uid]=nil end end
    f.ranks,f.titles,f.rankStamp=ranks,titles,HttpService:GenerateGUID(false)
    changed()
    refresh(id)
    return {ok=true,msg=msg,board=ACT.factions(plr,p)}
end
function ACT.invite(plr: Player, p: any, uid: any)
	local id = plr:GetAttribute("FactionId")
	local f = id and W.list[id]
    local sender=uidOf(plr)
    local grant=Officers.grant(f,sender)
    if not loaded or joining[plr] or p.faction~=id or not currentGrant(id,f,sender,grant)
        or plr:GetAttribute("FactionId")~=id or p.faction~=id then
        return {ok=false,msg="Only the leader and current officers can invite."}
    end
	local o = Players:GetPlayerByUserId(tonumber(uid) or 0)
	if not o then return { ok = false, msg = "That player has left the castle." } end
	if o:GetAttribute("FactionId") then return { ok = false, msg = nameOf(o) .. " already has a faction." } end
	invites[o] = invites[o] or {}
	invites[o][id] = {sender=sender,grant=grant}
	o:SetAttribute("Invited", f.name .. "|" .. os.clock()) -- the crier tells him
	return { ok = true, msg = nameOf(o) .. " is invited to " .. f.name .. "." }
end
-- Every way in ends here, once the checks of that way have passed.
local function enter(plr,p,id)
    local f=W.list[id]
	absent[id]=nil
    Officers.remove(f,uidOf(plr))
	f.members[uidOf(plr)] = nameOf(plr)
    Seen.touch(f,uidOf(plr),os.time())
	p.faction = id
	invites[plr] = nil
	changed()
	show(plr, id)
    dropAsks(plr)
	api.publish(plr, p)
    if api.save then task.defer(api.save,plr,false) end
	crier(nameOf(plr) .. " joins " .. f.name .. ".")
end
function ACT.joinFaction(plr,p,id)
    if not loaded or joining[plr] then return {ok=false,msg="Faction records are loading. Try again shortly."} end
    if p.faction or plr:GetAttribute("FactionId") then return {ok=false,msg="Leave your faction first."} end
    local f=type(id)=="string" and W.list[id]
    if not f then return {ok=false,msg="That faction is gone."} end
    if not allies.canJoin(plr,id) then return {ok=false,msg="You’re helping another side. You can join after this battle."} end
    local mode=modeOf(f)
    if mode=="closed" then return {ok=false,msg="This faction is invite only."} end
    if mode=="ask" then
        if asks[id] and asks[id][plr] then return {ok=false,msg="You already asked. Wait for an answer."} end
        if #recruiters(id)==0 then return {ok=false,msg="No officer of this faction is here."} end
        local open=0
        for _,list in asks do if list[plr] then open+=1 end end
        if open>=3 then return {ok=false,msg="You can ask three factions at most."} end
        asks[id]=asks[id] or {}
        asks[id][plr]=os.clock()
        tellAsks(id,plr)
        return {ok=true,msg="Request sent to "..f.name..".",board=ACT.factions(plr,p)}
    end
    -- Another castle may have closed or dissolved it since the last read.
    if not (STUDIO and not store) then
        local ok,live=pcall(function()
            local options=Instance.new("DataStoreGetOptions")
            options.UseCache=false
            local world=store:GetAsync("world",options)
            return world and world.list and world.list[id]
        end)
        local base=baseline and baseline.list[id]
        local pending=not base or base.join~=f.join
        if not ok or not trusted or not pending and (not live or live.join~="open") then
            return {ok=false,msg="This faction could not be verified. Try again shortly."}
        end
    end
    if W.list[id]~=f or modeOf(f)~="open" or p.faction or plr:GetAttribute("FactionId") or joining[plr]
        or plr.Parent~=Players or api.profile(plr)~=p or not allies.canJoin(plr,id) then
        return {ok=false,msg="That faction changed. Try again."}
    end
    enter(plr,p,id)
    return {ok=true,joined=true,msg="Welcome to "..f.name.."."}
end
function ACT.answer(plr,p,arg)
    local id=plr:GetAttribute("FactionId")
    local f=id and W.list[id]
    local grant=Officers.grant(f,uidOf(plr))
    if not loaded or joining[plr] or not f or p.faction~=id or not grant then
        return {ok=false,msg="Only the leader and officers answer requests."}
    end
    local o=Players:GetPlayerByUserId(tonumber(arg.uid) or 0)
    if not o or not asks[id] or not asks[id][o] then
        return {ok=true,msg="That request is gone.",board=ACT.factions(plr,p)}
    end
    if not arg.enabled then
        asks[id][o]=nil
        tellAsks(id)
        return {ok=true,msg="Request declined.",board=ACT.factions(plr,p)}
    end
    if not currentGrant(id,f,uidOf(plr),grant) then return {ok=false,msg="Your rank could not be verified. Try again."} end
    local op=api.profile(o)
    if not op or op.faction or o:GetAttribute("FactionId") or joining[o] or o.Parent~=Players
        or not asks[id] or not asks[id][o] then
        return {ok=false,msg="That player can no longer join."}
    end
    if not allies.canJoin(o,id) then return {ok=false,msg="That player helps another side until the battle ends."} end
    enter(o,op,id)
    return {ok=true,msg=nameOf(o).." joined.",board=ACT.factions(plr,p)}
end
function ACT.joinMode(plr,p,mode)
    local id=plr:GetAttribute("FactionId")
    local f=id and W.list[id]
    if not loaded or joining[plr] or not f or p.faction~=id or f.leader~=uidOf(plr) then
        return {ok=false,msg="Only the faction leader can change this."}
    end
    if not MODES[mode] then return {ok=false,msg="Invalid choice."} end
    if modeOf(f)~=mode then f.join=mode changed() end
    return {ok=true,msg=mode=="open" and "Anyone can join now." or mode=="ask" and "Players now ask to join." or "Invite only now.",
        board=ACT.factions(plr,p)}
end
-- The leader hands over to an officer and becomes an officer himself.
function ACT.transfer(plr,p,uid)
    local id=plr:GetAttribute("FactionId")
    local f=id and W.list[id]
    local leader,member=uidOf(plr),tostring(uid)
    if not loaded or joining[plr] or not f or p.faction~=id or f.leader~=leader then
        return {ok=false,msg="Only the faction leader can do this."}
    end
    local prior=Officers.grant(f,member)
    if member==leader or not prior then return {ok=false,msg="Choose one of your officers."} end
    local grant=HttpService:GenerateGUID(false)
    if STUDIO and not store then
        Officers.handover(f,leader,member,prior,grant)
    else
        if not store or not trusted then return {ok=false,msg="Faction storage unavailable."} end
        local ok,result=pcall(function()
            return store:UpdateAsync("world",function(remote)
                if W.list[id]~=f or p.faction~=id or not f.members[member] or f.leader~=leader then return nil end
                if not Officers.handover(remote and remote.list and remote.list[id],leader,member,prior,grant) then return nil end
                return remote
            end)
        end)
        if not ok or not result or W.list[id]~=f or not f.members[member] or f.leader~=leader then
            return {ok=false,msg="Roster not synced. Reopen the faction and try again."}
        end
        for _,group in {f,baseline and baseline.list[id] or nil} do
            group.leader=member
            Officers.sync(group,result.list[id])
        end
    end
    revokeInvites(id,leader)
    revokeInvites(id,member)
    refresh(id)
    tellAsks(id)
    if W.reign==id then setReign() end
    return {ok=true,msg=f.members[member].." now leads "..f.name..".",board=ACT.factions(plr,p)}
end
function ACT.accept(plr: Player, p: any, id: any)
    if not loaded or joining[plr] then return {ok=false,msg="Faction records are loading. Try again shortly."} end
	if p.faction or plr:GetAttribute("FactionId") then return { ok = false, msg = "Leave your faction first." } end
	local f = type(id) == "string" and W.list[id]
    local ticket=f and invites[plr] and invites[plr][id]
    if not validInvitation(f,ticket) then return {ok=false,msg="That invitation is gone."} end
    if not currentGrant(id,f,ticket.sender,ticket.grant) or not invites[plr] or invites[plr][id]~=ticket
        or p.faction or plr:GetAttribute("FactionId") or api.profile(plr)~=p then
        return {ok=false,msg="Invitation could not be verified. Check your faction menu."}
    end
    if not allies.canJoin(plr,id) then return {ok=false,msg="You’re helping another side. You can join after this battle."} end
    enter(plr,p,id)
	return { ok = true, msg = "Welcome to " .. f.name .. "." }
end
-- An officer succeeds first. Same rule here and in the saved record.
local function depart(id: string, uid: string)
	local f = W.list[id]
	if not f then return end
	absent[id]=nil
    Officers.remove(f,uid)
    revokeInvites(id,uid)
	f.members[uid] = nil
    Seen.forget(f,uid)
	if next(f.members) == nil then
		W.list[id] = nil
		if W.reign == id then W.reign = nil end
		crier(f.name .. " is no more.")
	elseif f.leader == uid then
		f.leader = Officers.heir(f)
        Officers.remove(f,f.leader)
        revokeInvites(id,f.leader)
	end
	changed()
	refresh(id)
	setReign()
end
function ACT.leaveFaction(plr: Player, p: any)
	local id = plr:GetAttribute("FactionId")
	if not id then return { ok = false, msg = "You have no faction." } end
	local name = W.list[id] and W.list[id].name or "the faction"
	p.faction = nil
	show(plr, nil)
	depart(id, uidOf(plr))
	api.publish(plr, p)
    if api.save then task.defer(api.save,plr,false) end
	return { ok = true, msg = "You left " .. name .. "." }
end
function ACT.kick(plr: Player, p: any, uid: any)
	local id = plr:GetAttribute("FactionId")
	local f = id and W.list[id]
	if not (f and f.leader == uidOf(plr)) then return { ok = false, msg = "Only the leader removes members." } end
	uid = tostring(uid)
	if uid == uidOf(plr) or not f.members[uid] then return { ok = false, msg = "Not a member." } end
	local nm = f.members[uid]
	local o = Players:GetPlayerByUserId(tonumber(uid) or 0)
	if o then
		local op = api.profile(o)
        if op and op.faction==id then
            op.faction=nil
            if api.save then task.defer(api.save,o,false) end
        end
        if o:GetAttribute("FactionId")==id then show(o,nil) end
	end
	depart(id, uid)
	return { ok = true, msg = nm .. " is no longer in " .. f.name .. "." }
end

-- ===== the throne hour =====
local P = Castle.P
local function roomHas(key: string, pos: Vector3): boolean
	local w, d, h = Castle.size(key)
	local lp = Castle.ROOMS[key].base:PointToObjectSpace(pos)
	return lp.X >= 0 and lp.X <= w * P and lp.Z >= 0 and lp.Z <= d * P and lp.Y > -6 and lp.Y < h * P
end
local function inZone(pos:Vector3)
	if roomHas("throne",pos) then return true end
	local g=Castle.ROOMS.throne.gallery
	local q=g.cf:PointToObjectSpace(pos)/P
	return q.X>=-16 and q.X<=g.L+16 and math.abs(q.Z)<=g.cd/2 and q.Y>=-4 and q.Y<=g.ch
end
local TW, TD = Castle.size("throne")
local CENTRE=Castle.at("throne",TW/2,0,Castle.ARENA.depth).Position
local RADIUS=Castle.ARENA.corner
local Capture=require(script.Parent.RPCapture)
RP:SetAttribute("ThroneDuration",Capture.duration)
-- the throne hour is :00 to :10 of the server's clock; in Studio tests the attribute TestShift on RP moves that clock
local function openNow() return (workspace:GetServerTimeNow() + (STUDIO and RP:GetAttribute("TestShift") or 0)) % 3600 < Capture.duration end

local function alive(plr: Player)
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return char, hum, root end
	return nil
end
local function protected(char: Model) return (char:GetAttribute("ProtectUntil") or 0) > workspace:GetServerTimeNow() end

local ring
local scores: { [string]: number } = {}
local wasOpen = openNow()
local fell: { [Player]: boolean } = {}
-- The Crown Ceremony: forty seconds in the Throne Room once the battle is over.
-- Whoever is still there when the crown comes down goes home with a potion
-- and a few crowns. RPCeremony draws it on every client.
local CEREMONY={wait=8,length=40,crowns=50}
local function ceremony(f,crowned)
    local starts=workspace:GetServerTimeNow()+CEREMONY.wait
    RP:SetAttribute("Ceremony",HttpService:JSONEncode({at=starts,length=CEREMONY.length,king=tonumber(f.leader),name=f.members[f.leader] or "The King",
        faction=f.name,tag=f.tag,c1=f.c1,c2=f.c2,pat=f.pat,new=crowned}))
    crier("The Crown Ceremony begins in the Throne Room. Stay for a gift!")
    task.delay(CEREMONY.wait+CEREMONY.length-8,function()
        for _,plr in Players:GetPlayers() do
            local char,_,root=alive(plr)
            local p=root and api.profile(plr)
            if not p or not roomHas("throne",root.Position) or char:GetAttribute("Downed") or plr:GetAttribute("JailUntil") then continue end
            local got=Potions.gift(p,giftRng,1)
            Rewards.credit(p,CEREMONY.crowns)
            Rewards.showPotions(plr,p)
            api.publish(plr,p)
            plr:SetAttribute("CeremonyGift",(next(got) and Potions.names(got).."  ·  " or "").."+"..CEREMONY.crowns.." crowns|"..os.clock())
            if api.save then task.defer(api.save,plr,false) end
        end
    end)
end
F.ceremony=function(id) local f=W.list[id or W.reign] if f then ceremony(f,true) end end
local function step()
	local open = openNow()
	ring.Transparency = open and .87 or 1
	local groups: {[string]:number}={}
	if open and not wasOpen then scores={} end
 allies.refresh(open)
 for _,plr in Players:GetPlayers() do
  local id=open and allies.side(plr) or nil
		if not id then
            -- A round ending in the throne room must not reset a duel in the
            -- Colosseum. Check participation before clearing the flag, and
            -- recheck position in case the player just walked through a door.
            if wasOpen and not open and plr:GetAttribute("ArenaCombat") then
                local body,hum,root=alive(plr)
                if body and hum and root and inZone(root.Position) and not body:GetAttribute("Downed") then
                    body:SetAttribute("Blocking",nil)
                    hum.Health=hum.MaxHealth
                end
            end
   if plr:GetAttribute("ThroneHolding") then plr:SetAttribute("ThroneHolding",nil) end
			if plr:GetAttribute("ArenaCombat")~=false then plr:SetAttribute("ArenaCombat",false) end
			continue
		end
		local char,hum,root=alive(plr)
		local eligible=root~=nil and Guard.position(plr) and inZone((root :: BasePart).Position)
		if plr:GetAttribute("ArenaCombat")~=eligible then plr:SetAttribute("ArenaCombat",eligible) end
  local holding = eligible and char and hum and root and W.list[id] and not plr:GetAttribute("JailUntil")
   and not protected(char) and not hum.Sit and not char:FindFirstChildOfClass("ForceField")
   and not char:GetAttribute("Downed") and not char:GetAttribute("Cuffed")
   and Castle.insideCrown((root :: BasePart).Position-CENTRE) or nil
  if plr:GetAttribute("ThroneHolding")~=holding then plr:SetAttribute("ThroneHolding",holding) end
  if holding then groups[id]=(groups[id] or 0)+1 end
 end
	if open then
		local holder,top,runner=Capture.lead(groups)
		if holder then scores[holder]=(scores[holder] or 0)+1 end
		ring.Color=holder and Color3.fromHex(W.list[holder].c1) or Color3.fromHex("ffd86b")
		local g = {}
		for id, s in pairs(scores) do local f = W.list[id] if f then g[#g + 1] = { id = id, name = f.name, tag = f.tag, c1 = f.c1, points = s, percent = Capture.percent(s) } end end
		table.sort(g, function(a, b) if a.points==b.points then return a.tag<b.tag end return a.points>b.points end)
		RP:SetAttribute("Throne", HttpService:JSONEncode({ open = true, g = g, top=top, runner=runner, holder=holder, control=holder and W.list[holder].tag or (top>0 and "Contested" or "Neutral") }))
	elseif wasOpen then
		-- the end: the highest gauge takes the throne, everyone is whole again and puts his weapon away
		local best, top = nil, 0
		local tied=false
		for id,s in scores do
			if W.list[id] then
				if s>top then best,top,tied=id,s,false elseif s==top then tied=true end
			end
		end
		if tied then best=nil end
		-- Use the same settled outcome as the reward and take the banner
		-- snapshot before the new owner overwrites the reigning faction.
		local recorded=not STUDIO and History.record(W,scores,best,tied,workspace:GetServerTimeNow(),game.JobId,Capture.duration)
		if best then
			local f = W.list[best]
			W.reign = best
			f.hours = (f.hours or 0) + 1
			changed()
			for _, plr in ipairs(online(best)) do
				local p = api.profile(plr)
				if p then
                    local paid=Rewards.credit(p,F.REWARD)
                    if paid>0 then
                        api.publish(plr,p)
                        if api.save then task.defer(api.save,plr,false) end
                    end
                end
			end
			crier(f.name .. " [" .. f.tag .. "] takes the throne! Members here earn up to " .. F.REWARD .. " crowns.")
		else
			if recorded then changed() end
			local result=tied and "Draw!" or "Nobody held the circle."
            crier(result..(W.reign and " The reign continues." or " The throne stays empty."))
		end
		setReign()
		if W.reign and W.list[W.reign] then ceremony(W.list[W.reign],best~=nil) end
		scores = {}
		RP:SetAttribute("Throne", HttpService:JSONEncode({open=false,winner=best,winnerName=best and W.list[best].name,tied=tied,claimed=W.reign~=nil,ended=workspace:GetServerTimeNow()}))
	end
	wasOpen = open
end

-- ===== the fights =====
local fight = RP:WaitForChild("Fight") :: RemoteEvent
local nextBlow: { [Player]: number } = {}

-- Clip the melee segment to the gate wall and require one continuous opening.
local function clearGate(a: Vector3,b: Vector3): boolean
	local base=Castle.ROOMS.throne.base
	local u,v=base:PointToObjectSpace(a)/P,base:PointToObjectSpace(b)/P
	if u.Z>v.Z then u,v=v,u end
	if u.Z>2 or v.Z< -Castle.B-2 then return true end
	local function lane(z: number)
		local t=v.Z==u.Z and 0 or math.clamp((z-u.Z)/(v.Z-u.Z),0,1)
		local q=u:Lerp(v,t)
		local x=q.X-TW/2
		if q.Y>=72 then return nil end
		if math.abs(x)<28 then return 0 end
		if math.abs(x)>36 and math.abs(x)<88 then return math.sign(x) end
		return nil
	end
	local first=lane(-Castle.B-2)
	return first~=nil and first==lane(2)
end
-- The Colosseum is always open. Position is checked at wind-up and impact.













































































































































































































local sight=game:GetService("ServerStorage"):WaitForChild("CastleSight") :: WorldModel
-- Match the visible sand exactly. This proxy lives only in the sight
-- WorldModel. It does not change player collisions or the combat boundary.
if not sight:FindFirstChild("ColosseumSand") then
	local h=Castle.COLOSSEUM.sandHeight*P
	local diameter=Castle.COLOSSEUM.radius*P*2
	local floor=Instance.new("Part")
	floor.Name="ColosseumSand"
	floor.Shape=Enum.PartType.Cylinder
	floor.Size=Vector3.new(h,diameter,diameter)
	floor.CFrame=Castle.colosseumFrame()*CFrame.new(0,h*.5,0)*CFrame.Angles(0,0,math.pi*.5)
	floor.Anchored=true
	floor.CanCollide=false
	floor.CanTouch=false
	floor.CanQuery=true
	floor.Transparency=1
	floor.Parent=sight
end
local fallen={}
local guards=setmetatable({},{__mode="k"})
local Trail=require(script.Parent:WaitForChild("RPHitTrail"))
Trail.start()
-- Hits landed in a row by a character, and the moment a parry opens a counter.
local chains,counters=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local draws=setmetatable({},{__mode="k"})
local function busyHands(c,now)
    -- A prompt still awaiting validation owns the hands until stopAssist.
    return c:GetAttribute("HoldUntil")~=nil or (c:GetAttribute("AssistUntil") or 0)>now
end
local function releaseString(c)
    draws[c]=nil
    c:SetAttribute("DrawAt",nil)
end
local function lowerShield(c)
    if guards[c] then strikeTiming.lower(guards[c]) end
    c:SetAttribute("Blocking",nil)
end
local function stopAssist(d,helper)
	local attempt=d.helpers[helper]
	if not attempt then return end
    local body=attempt.body
    if body:GetAttribute("HoldUntil")==attempt.untilTime then body:SetAttribute("HoldUntil",nil) end
    if body:GetAttribute("AssistUntil")==attempt.untilTime then body:SetAttribute("AssistUntil",nil) end
end
local function resolveDown(plr,die)
	local d=fallen[plr]
	if not d then return end
	fallen[plr]=nil
	if die or d.hum.Health<=0 then d.char:SetAttribute("FallenAt",workspace:GetServerTimeNow()) end
	d.char:SetAttribute("DownedBy",nil)
	for helper in d.helpers do stopAssist(d,helper) end
	table.clear(d.helpers)
	if d.health then d.health:Disconnect() end
	d.prompt:Destroy()
	d.char:SetAttribute("Downed",nil)
	if plr.Character~=d.char or not d.hum.Parent or d.hum.Health<=0 then return end
	d.hum.WalkSpeed=d.speed
	d.hum.JumpPower=d.power
	d.hum.JumpHeight=d.height
	if die then
		fell[plr]=true
		d.hum.Health=0
	else
  d.char:SetAttribute("WarDown",nil)
  d.hum.Health=d.hum.MaxHealth*.35
		d.char:SetAttribute("BeingFinished",nil)
		d.char:SetAttribute("ProtectUntil",workspace:GetServerTimeNow()+3)
	end
end
local function down(plr,c,h,by,zone)
	local root=c:FindFirstChild("HumanoidRootPart")
	if fallen[plr] or plr.Character~=c or not root or h.Health<=0 then return end
	local prompt=Instance.new("ProximityPrompt")
	local d={char=c,hum=h,prompt=prompt,speed=h.WalkSpeed,power=h.JumpPower,height=h.JumpHeight,helpers={},
		by=by and by.UserId,attacker=by and by.Character,zone=zone}
	fallen[plr]=d
	c:SetAttribute("DownedBy",d.by)
    lowerShield(c)
    releaseString(c)
    c:SetAttribute("AssistUntil",nil)
    c:SetAttribute("HoldUntil",nil)
	h.Sit=false h.Jump=false
	h.Health=1 h.WalkSpeed=Finish.crawlSpeed h.JumpHeight=0 h.JumpPower=0
	-- Default avatar regeneration continues to tick while the revival prompt is active.
	d.health=h.HealthChanged:Connect(function()
		if fallen[plr]==d and h.Health>1 then h.Health=1 end
	end)
	c:SetAttribute("Drawn",nil) c:SetAttribute("Blocking",nil) c:SetAttribute("Emote",nil)
	c:SetAttribute("WarDown",openNow() and inZone(root.Position) or nil)
 -- Ten seconds for a friend to come before the fallen player may give up.
 c:SetAttribute("GiveUpAt",workspace:GetServerTimeNow()+10)
 c:SetAttribute("Downed",workspace:GetServerTimeNow()+45)
    prompt.ActionText="Revive"
    prompt.ObjectText=plr.DisplayName
    prompt.Name="Revive"
    prompt.KeyboardKeyCode=Enum.KeyCode.E
    prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
    prompt.Exclusivity=Enum.ProximityPromptExclusivity.OnePerButton
    prompt.HoldDuration=3
    prompt.MaxActivationDistance=6
    prompt.RequiresLineOfSight=false
    prompt.Parent=root
	local function canHelp(helper)
		if helper==plr or d.finishing or fallen[plr]~=d or plr.Character~=c or not root.Parent or h.Health<=0 then return end
		if helper.Parent~=Players then return end
        if not Guard.position(helper) or not Guard.position(plr) then return end
        local hc,hh,hr=alive(helper)
		if not hc or not hr or hr.Anchored or hh.Sit or hh.PlatformStand or fallen[helper] or hc:GetAttribute("AtStation") or hc:GetAttribute("Cuffed")
			or helper:GetAttribute("JailUntil") or helper:GetAttribute("EscortedBy") or helper:GetAttribute("Escorting")
            or hc:GetAttribute("Finishing") or hc:GetAttribute("Blocking") or helper:GetAttribute("Creating") or helper:GetAttribute("Working") then return end
        if Castle.freePvP(hr.Position)~=Castle.freePvP(root.Position) then return end
        local attempt=d.helpers[helper]
        if attempt and (hc~=attempt.body or attempt.hit~=hc:GetAttribute("Hit") or hh.Health<attempt.health) then return end
		local delta=root.Position-hr.Position
		if delta.Magnitude>7 or sight:Raycast(hr.Position,delta) then return end
		return hc
	end
	prompt.PromptButtonHoldBegan:Connect(function(helper)
        if not Guard.assist(helper) then return end
		local hc=canHelp(helper)
        local now=workspace:GetServerTimeNow()
        if not hc or d.helpers[helper] or busyHands(hc,now) then return end
        local untilTime=now+prompt.HoldDuration
        local attempt={body=hc,start=os.clock(),untilTime=untilTime,
            health=hc:FindFirstChildOfClass("Humanoid").Health,hit=hc:GetAttribute("Hit")}
        d.helpers[helper]=attempt
        releaseString(hc)
        hc:SetAttribute("HoldUntil",untilTime)
        hc:SetAttribute("AssistUntil",untilTime)
        -- The whole hold must be in reach and uninterrupted. Leaving cover,
        -- taking a hit or crossing the sand edge cancels the attempt.
        task.spawn(function()
            while d.helpers[helper]==attempt do
                task.wait(.095)
                if d.helpers[helper]~=attempt then break end
                if not strikeTiming.checkHold(attempt,os.clock(),prompt.HoldDuration) or canHelp(helper)~=hc then
                    stopAssist(d,helper)
                    d.helpers[helper]=nil
                    break
                end
            end
        end)
	end)
    local function clearAttempt(helper,attempt)
        if d.helpers[helper]~=attempt then return end
        stopAssist(d,helper)
        d.helpers[helper]=nil
    end
    local function complete(helper,attempt)
        if d.helpers[helper]~=attempt or not attempt.triggered then return end
        local valid,remaining=strikeTiming.checkHold(attempt,os.clock(),prompt.HoldDuration)
        if not valid or not remaining or canHelp(helper)~=attempt.body then
            clearAttempt(helper,attempt)
            return
        end
        attempt.ended=nil -- Triggered arrived within the allowed interval.
        if remaining>0 then
            task.delay(remaining,complete,helper,attempt)
            return
        end
        clearAttempt(helper,attempt)
        resolveDown(plr,false)
    end
    prompt.Triggered:Connect(function(helper)
        local attempt=d.helpers[helper]
        if not attempt or attempt.triggered then return end
        attempt.triggered=true
        complete(helper,attempt)
    end)
    prompt.PromptButtonHoldEnded:Connect(function(helper)
        local attempt=d.helpers[helper]
        if not attempt or attempt.triggered then return end
        local valid,remaining,active=strikeTiming.checkHold(attempt,os.clock(),prompt.HoldDuration)
        if not valid or not remaining then
            clearAttempt(helper,attempt)
            return
        end
        -- HoldEnded can precede Triggered. The same watchdog that checks
        -- injury and distance expires this pending event after 200 ms.
        attempt.ended=attempt.ended or active
    end)
	task.delay(45,function() if fallen[plr]==d then resolveDown(plr,true) end end)
end
-- Mirror each portcullis in the server sight model using its original, closed position.
local sightGates={}
for _,p in sight:GetChildren() do
 local i=p:GetAttribute("CellGate")
 if not i or not p:IsA("BasePart") then continue end
 local gate=sightGates[i]
 if not gate then gate={raised=false,bars={},attribute="CellOpen"..i} sightGates[i]=gate end
 gate.bars[p]=p.CFrame
end
local function syncSightGates(now)
 for _,gate in sightGates do
  local raised=(RP:GetAttribute(gate.attribute) or 0)>now
  if raised==gate.raised then continue end
  gate.raised=raised
  for bar,closed in gate.bars do
   bar.CFrame=raised and closed+Castle.CELL_LIFT or closed
  end
 end
end
local custody={}
local escorting={}
local attackStages=setmetatable({},{__mode="k"})
local sandCombat=setmetatable({},{__mode="k"})
local warrants={}
local function clearWarrant(t)
 warrants[t]=nil
 t:SetAttribute("WantedUntil",nil)
end
Players.PlayerRemoving:Connect(function(p) warrants[p]=nil end)
local function validWarrant(t,now)
 local v=warrants[t]
 local f=W.reign and W.list[W.reign]
 return v and v.untilTime>now and v.reign==W.reign and f and f.leader==v.king and not f.members[uidOf(t)]
end
local function zoneFor(plr,pos)
	if Castle.freePvP(pos) then return "sand" end
	if roomHas("training",pos) then return end
	if openNow() and inZone(pos) then
  return allies.side(plr) and "throne" or nil
 end
 local id=plr:GetAttribute("FactionId")
 local faction=id and W.list[id]
 if not faction or not faction.members[uidOf(plr)] then return end
	if id==W.reign and faction.leader and faction.members[faction.leader] then return "royal" end
end
local function within(zone,pos)
	if zone=="sand" then return Castle.freePvP(pos) end
    if Castle.freePvP(pos) then return false end
	if roomHas("training",pos) then return false end
	if zone=="throne" then return inZone(pos) end
	return zone=="royal" and not (openNow() and inZone(pos))
end
local function opponent(plr,other,zone)
	if not other or other==plr or other.Parent~=Players or custody[other.UserId] or other:GetAttribute("JailUntil") then return end
	if zone=="throne" then
  local mine,theirs=allies.side(plr),allies.side(other)
  if not mine or not theirs or mine==theirs then return end
 elseif zone~="sand" then
  local oid=other:GetAttribute("FactionId")
  if not oid or oid==plr:GetAttribute("FactionId") then return end
 end
	local c,h,r=alive(other)
	if not c or not r or protected(c) or c:GetAttribute("AtStation") or other:GetAttribute("Creating")
        or c:FindFirstChildOfClass("ForceField") or not within(zone,r.Position) then return end
	return c,h,r
end
local function readied(plr)
	local c,h,r=alive(plr)
	if not c or not r or r.Anchored or h.Sit or h.PlatformStand or fallen[plr] or custody[plr.UserId]
		or escorting[plr] or plr:GetAttribute("JailUntil") or c:GetAttribute("AtStation") or c:GetAttribute("Finishing")
        or plr:GetAttribute("Creating") or plr:GetAttribute("Working") or c:GetAttribute("Downed") or c:GetAttribute("Cuffed")
        or busyHands(c,workspace:GetServerTimeNow())
		or not c:GetAttribute("Drawn") or c:GetAttribute("Blocking") or c:FindFirstChildOfClass("ForceField") or protected(c) then return end
	local zone=zoneFor(plr,r.Position)
	if not zone or (zone=="sand" and (c:GetAttribute("SandRecovery") or 0)>workspace:GetServerTimeNow()) then return end
	local p=api.profile(plr)
	local weapon=ITEMS.active(p)
	if not weapon or weapon.decorative or not p.inv[weapon.id] then return end
	return c,h,r,zone,weapon
end
local function drawString(plr,on)
    if on~=true then
        local c=plr.Character
        if c then releaseString(c) end
        return
    end
    local c,_,_,zone,weapon=readied(plr)
    if not c or not weapon.ranged or c:GetAttribute("DrawAt") or os.clock()<(nextBlow[plr] or 0) then return end
    local shot=Ballistics.config(weapon.model)
    if not shot or shot.hold<=0 then return end
    local stamp=workspace:GetServerTimeNow()
    if (c:GetAttribute("ReloadUntil") or 0)>stamp then return end
    draws[c]={player=plr,weapon=weapon,zone=zone,at=stamp}
    c:SetAttribute("DrawAt",stamp)
end
local function applyHit(plr,target,zone,weapon,b,source,attacker)
	if fallen[target] or plr.Character~=attacker then return end
	-- Check the place of the target too, but a correction of his own movement
	-- must not make him untouchable for a third of a second.
	Guard.position(target)
	local tc,tHum,tr=opponent(plr,target,zone)
	if not tc then return end
	local free=zone=="sand"
	local now=os.clock()
	if free then sandCombat[tc]=workspace:GetServerTimeNow()+5 end
 if not free and target:GetAttribute("RoyalCombat") and not plr:GetAttribute("RoyalCombat") then
  plr:SetAttribute("Aggro_"..uidOf(target),workspace:GetServerTimeNow()+90)
 end
 local dmg=b.dmg
 local swing=workspace:GetServerTimeNow()
 local count=not weapon.ranged and strikeTiming.chain(chains[attacker],swing) or 0
 local finisher=count==3
 local counter=not weapon.ranged and (counters[attacker] or 0)>swing
 if counter then dmg*=strikeTiming.counter counters[attacker]=nil
 elseif finisher then dmg*=strikeTiming.finisher end
    -- Visual feedback is only sent after the server has validated a real target.
    local cut=not weapon.ranged and attacker:GetAttribute("SwingAt")
    if cut then attacker:SetAttribute("ContactSwing",cut) end
    local style=attacker:GetAttribute("StrikeStyle")
    local side=weapon.paired and attacker:GetAttribute("StrikeStage") or style
    tc:SetAttribute("HitSide",not cut and 0 or side==2 and -1 or 1)
    local defender=api.profile(target)
    local guarded=false
    if tc:GetAttribute("Blocking") and tc:GetAttribute("Drawn") and (ITEMS.active(defender) or {}).guard then
        local back=source-tr.Position
        local flat=Vector3.new(back.X,0,back.Z)
        local direction=flat.Magnitude>.01 and flat.Unit or Vector3.zero
        local facing=tr.CFrame.LookVector:Dot(direction)
        local impactAt=workspace:GetServerTimeNow()
        local factor=strikeTiming.defence(guards[tc],impactAt,facing)
        if factor<1 then
            guarded=true
            tc:SetAttribute("GuardSide",tr.CFrame.RightVector:Dot(direction)>=0 and 1 or -1)
            tc:SetAttribute("HitWeapon",weapon.model)
            if factor==0 then
                if cut then attacker:SetAttribute("Deflect",impactAt) end
                tc:SetAttribute("GuardImpact",-impactAt)
                fight:FireClient(target,"feedback","PARRY")
                fight:FireClient(plr,"feedback","PARRIED")
                if cut then
                    chains[attacker]=nil
                    counters[tc]=impactAt+strikeTiming.counterTime
                    nextBlow[plr]=math.max(nextBlow[plr] or 0,os.clock()+strikeTiming.stagger)
                    attacker:SetAttribute("NextStrikeAt",math.max(attacker:GetAttribute("NextStrikeAt") or 0,impactAt+strikeTiming.stagger))
                end
                return false
            end
            if finisher and not counter then factor=strikeTiming.blockedFinisher end
            tc:SetAttribute("GuardImpact",impactAt)
            dmg*=factor
        end
    end
	if count>0 then chains[attacker]={count=count,at=swing} end
	if not guarded then
  tc:SetAttribute("HitMetal",defender~=nil and defender.gear~=nil and defender.gear.armour~=nil)
  tc:SetAttribute("HitWeapon",weapon.model)
  tc:SetAttribute("Hit",now)
 end
	if dmg>=tHum.Health then
		down(target,tc,tHum,plr,zone)
		fight:FireClient(plr,"feedback","DOWNED")
	else
		tHum:TakeDamage(dmg)
		fight:FireClient(plr,"feedback","+"..math.round(dmg)..(counter and " COUNTER" or finisher and " FINISHER" or count==2 and " ×2" or ""),guarded)
	end
	return true,guarded
end
local function embedImpact(weapon,hit,tangent,fc)
	local mark=Ballistics.impact(weapon.model,hit,tangent,fc)
	if mark then fight:FireAllClients("embed",mark) end
end
-- The replicated Revive prompt identifies this exact down, including after
-- a revive and another fall on the same body. Only its attacker gets F.
local function executeDown(p,prompt)
    if typeof(prompt)~="Instance" or not prompt:IsA("ProximityPrompt") then return end
    local root=prompt.Parent
    local victim=root and root.Parent
    if not victim or not victim:IsA("Model") then return end
    local t=Players:GetPlayerFromCharacter(victim)
    local d=t and fallen[t]
    if not d or d.finishing or d.prompt~=prompt or d.char~=victim or d.by~=p.UserId or d.attacker~=p.Character then return end
    local actor,_,r,zone,weapon=readied(p)
    if not actor or not weapon or not Finish.kits[weapon.id] or zone~=d.zone or p:GetAttribute("EscortedBy") then return end
    local body,_,target=opponent(p,t,zone)
    if body~=victim or root~=target or target.Anchored then return end
    local delta=target.Position-r.Position
    if delta.Magnitude>6.1 or math.abs(delta.Y)>2.2 or sight:Raycast(r.Position,delta) then return end
    if zone=="throne" and not clearGate(r.Position,target.Position) then return end

    -- One press is enough. The weapon's own execution plays from its first
    -- frame, the victim is held where he lies, and he dies on the blow. Only the
    -- fall, the death or the departure of the executioner can still save him.
    local kit=Finish.kits[weapon.id]
    local start=workspace:GetServerTimeNow()
    local flat=Vector3.new(delta.X,0,delta.Z)
    releaseString(actor)
    actor:SetAttribute("Emote",nil)
    actor:SetAttribute("FinishTarget",Vector3.new(0,delta.Y,-flat.Magnitude))
    actor:SetAttribute("FinishItem",weapon.id)
    actor:SetAttribute("Finishing",start)
    local function release()
        if actor.Parent and actor:GetAttribute("Finishing")==start then
            actor:SetAttribute("Finishing",nil)
            actor:SetAttribute("FinishItem",nil)
            actor:SetAttribute("FinishTarget",nil)
        end
    end
    d.finishing=start
    for helper in d.helpers do stopAssist(d,helper) end
    table.clear(d.helpers)
    d.hum.WalkSpeed=0
    victim:SetAttribute("FinishItem",weapon.id)
    victim:SetAttribute("BeingFinished",start)
    if flat.Magnitude>.01 then r.CFrame=CFrame.lookAlong(r.Position,flat) end
    task.delay(kit.impact,function()
        if fallen[t]~=d or d.finishing~=start then release() return end
        local _,life=alive(p)
        if p.Parent~=Players or p.Character~=actor or not life or life.Health<=0 or fallen[p] then
            d.finishing=nil
            d.hum.WalkSpeed=Finish.crawlSpeed
            victim:SetAttribute("BeingFinished",nil)
            victim:SetAttribute("FinishItem",nil)
            release()
            return
        end
        victim:SetAttribute("HitWeapon",weapon.model)
        victim:SetAttribute("Hit",os.clock())
        resolveDown(t,true)
        fight:FireClient(p,"feedback","EXECUTED")
        task.delay(kit.duration-kit.impact,release)
    end)
end
local function strike(plr,aim,ticket)
    local function reject()
        drawString(plr,false)
        if typeof(ticket)=="number" and math.abs(ticket-workspace:GetServerTimeNow())<12 then
            fight:FireClient(plr,"cancelStrike",ticket)
        end
    end
    local char,hum,root,zone,weapon=readied(plr)
    if not char then reject() return end
    local now=os.clock()
    if now<(nextBlow[plr] or 0) then reject() return end
    local committed=root.CFrame.LookVector
	local b=strikeTiming.stats(weapon,zone=="throne",ITEMS)
	local stamp=workspace:GetServerTimeNow()
	local shot,point
	if weapon.ranged then
		shot=Ballistics.config(weapon.model)
        local accepted=draws[char]
        local drawAt=char:GetAttribute("DrawAt")
        releaseString(char)
        if not shot or (shot.hold>0 and (not accepted or accepted.at~=drawAt or accepted.zone~=zone
            or accepted.weapon~=weapon or not strikeTiming.charged(drawAt,stamp,shot.hold))) then reject() return end
        local dir,dist=Ballistics.direction(root,aim)
        if not dir then reject() return end
		point=Ballistics.origin(root)+dir*math.min(dist,b.reach)
		char:SetAttribute("ReloadUntil",stamp+b.every)
	end
	-- Recovery belongs to the swing that started it, independent of later gear changes.
	nextBlow[plr]=now+b.every
    char:SetAttribute("NextStrikeAt",stamp+b.every)
    char:SetAttribute("RecoverySpan",b.every)
	local last=attackStages[char]
	local stage=strikeTiming.combo(last and last.weapon==weapon.id and last or nil,stamp,weapon.paired)
	attackStages[char]={weapon=weapon.id,time=stamp,stage=stage}
	char:SetAttribute("StrikeStage",stage)
    if not weapon.ranged then char:SetAttribute("StrikeStyle",strikeTiming.nextStyle(char:GetAttribute("StrikeStyle"))) end
    char:SetAttribute("SwingAt",stamp)
	if zone=="sand" then sandCombat[char]=stamp+5 end
	local function attackSide()
  if zone=="throne" then return allies.side(plr) end
  return plr:GetAttribute("FactionId")
 end
 local faction=attackSide()
 local event=openNow()
	local function remainsInBattle()
		return plr.Parent==Players and plr.Character==char and root.Parent==char and hum.Health>0 and not fallen[plr] and not custody[plr.UserId]
			and (zone=="sand" or (attackSide()==faction and event==openNow()))
			and Guard.position(plr) and zoneFor(plr,root.Position)==zone
	end
	task.wait(shot and shot.loose or strikeTiming.impact)
	if not remainsInBattle() or char:GetAttribute("SwingAt")~=stamp or hum.Sit or hum.PlatformStand or root.Anchored
		or not char:GetAttribute("Drawn") or char:GetAttribute("Blocking") or char:GetAttribute("AtStation")
		or escorting[plr] or ITEMS.active(api.profile(plr))~=weapon then return end
	local me=root.CFrame
	if shot then
		local origin=Ballistics.origin(root)
		local fromRoom=Castle.sightSector(me.Position)
		if not fromRoom or not Ballistics.direction(root,point) then return end
		local function inBounds(pos)
			if not within(zone,pos) then return false end
			if zone=="sand" then return true end
			return Castle.sightSector(pos)==fromRoom
		end
		-- No target selection here. A moving player can dodge or intercept the shot.
		Ballistics.launch(char,weapon.model,origin,point,b.reach,sight,inBounds,function(hit,tangent,fc)
			if not remainsInBattle() then return end
			-- A wall from CastleSight lives only on the server. Its world-space
			-- hit is enough. Never mark a protected or out-of-zone character.
			if hit.Instance:IsDescendantOf(sight) or (hit.Instance.Anchored and hit.Instance.CanCollide
				and not hit.Instance:FindFirstAncestorOfClass("Model")) then
				embedImpact(weapon,hit,tangent,fc)
				return
			end
			local body=hit.Instance:FindFirstAncestorOfClass("Model")
			local other=body and Players:GetPlayerFromCharacter(body)
			if not other then return end
			local oc,_,targetRoot=opponent(plr,other,zone)
			if oc~=body or not targetRoot or not inBounds(targetRoot.Position) then return end
			if zone=="throne" and not clearGate(origin,targetRoot.Position) then return end
			local damaged,guarded=applyHit(plr,other,zone,weapon,b,hit.Position-tangent.Unit*6,char)
            if damaged and not guarded then
				embedImpact(weapon,hit,tangent,fc)
			end
		end)
		return
	end
    -- Sample the short contact phase instead of a single frame. A miss can
    -- become a graze during follow-through. A hit or parry ends the swing.
    local endAt=stamp+strikeTiming.impact+strikeTiming.window
    local lag=Trail.delay(plr:GetNetworkPing())
    repeat
        me=root.CFrame
        local target,best=nil,math.huge
        -- Discard out-of-reach and off-axis players before checking their
        -- faction, protection and room on each sample of the same swing.
        for _,other in Players:GetPlayers() do
            if other==plr or fallen[other] then continue end
            local body=other.Character
            local pivot=body and body:FindFirstChild("HumanoidRootPart")
            if not pivot then continue end
            local position=pivot.Position
            local score=strikeTiming.candidate(me,committed,position,b.reach,stage,weapon.model)
            if not score and (position-me.Position).Magnitude<=b.reach+3.5 then
                -- Judge the swing on what the attacker had on screen.
                local seen=Trail.at(body,os.clock()-lag)
                score=seen and strikeTiming.candidate(me,committed,seen,b.reach,stage,weapon.model)
                if score then position=seen end
            end
            if not score or score>=best then continue end
            local oc,oh,orr=opponent(plr,other,zone)
            if not oc or orr~=pivot or (zone=="sand" and oh.SeatPart) then continue end
            if sight:Raycast(me.Position,position-me.Position) then continue end
            if zone=="throne" and not clearGate(me.Position,position) then continue end
            target,best=other,score
        end
        if target then
            if applyHit(plr,target,zone,weapon,b,me.Position,char)~=nil then return end
        end
        if workspace:GetServerTimeNow()>=endAt then break end
        game:GetService("RunService").Heartbeat:Wait()
        if workspace:GetServerTimeNow()>endAt or not remainsInBattle() or char:GetAttribute("SwingAt")~=stamp then break end
        local body,_,_,place,current=readied(plr)
        if body~=char or place~=zone or current~=weapon then break end
    until false
    -- The swing touched nobody: the row of hits starts again. Say so when an
    -- opponent stood just out of reach.
    chains[char]=nil
    if not remainsInBattle() then return end
    for _,other in Players:GetPlayers() do
        local pivot=other~=plr and not fallen[other] and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
        local away=pivot and pivot.Position-root.Position
        if away and away.Magnitude>b.reach and away.Magnitude<=b.reach+5 and root.CFrame.LookVector:Dot(away.Unit)>.6
            and opponent(plr,other,zone) then
            fight:FireClient(plr,"feedback","TOO FAR")
            return
        end
    end
end

local function hasShield(plr: Player)
	local p = api.profile(plr)
	return (ITEMS.active(p) or {}).guard~=nil
end
local EMOTES = {bow=2.6,kneel=math.huge,salute=math.huge,ease=math.huge,wave=3,point=math.huge,cheer=3.6,laugh=3,dance=math.huge,pledge=math.huge}
local function gesture(char,id)
	if type(id)~="string" then return end
	if id=="stop" then char:SetAttribute("Emote",nil) return end
	local stationary=id=="kneel" or id=="bow"
	local duration=EMOTES[id]
	if not duration then return end
	local now=workspace:GetServerTimeNow()
	if now-(char:GetAttribute("GestureAt") or 0)<.24 then return end
	local root=char:FindFirstChild("HumanoidRootPart")
	local h=char:FindFirstChildOfClass("Humanoid")
	local function ready()
		return char.Parent and root and root.Parent and h and h.Health>0 and not h.Sit
			and not char:GetAttribute("Drawn") and not char:GetAttribute("AtStation")
			and (not stationary or root.AssemblyLinearVelocity.Magnitude<1.6)
	end
	if not ready() then return end
	char:SetAttribute("GestureAt",now)
	local token=id.."@"..tostring(now)
	char:SetAttribute("Emote",token)
	local start=root.Position
	task.spawn(function()
		while char:GetAttribute("Emote")==token do
			if not ready() or (stationary and (root.Position-start).Magnitude>.7) or workspace:GetServerTimeNow()-now>=duration then
				char:SetAttribute("Emote",nil)
				break
			end
			task.wait(.1)
		end
	end)
end
-- Royal custody. The clock is server-owned and independent of character respawns.

local holds={}
local nextGuard={}
local nextTarget={}
local function sector(pos)
    if require(RP.RPCollectionWing).contains(Castle,pos) then return "Hall of Collections" end
    if require(RP.RPRecordRoom).contains(Castle,pos) then return "Leaderboards" end
	for k in Castle.ROOMS do if roomHas(k,pos) then return k end end
	for _,g in Castle.GALLERIES do
		local q=g.cf:PointToObjectSpace(pos)/P
		if q.X>=0 and q.X<=g.L and math.abs(q.Z)<=g.cd/2 and q.Y>=0 and q.Y<g.ch then return g.name end
	end
	local q=Castle.HALL:PointToObjectSpace(pos)/P
    if q.X>=0 and q.X<=640 and math.abs(q.Z)<=320 and q.Y>=0 and q.Y<150 then return "hall" end
    if Castle.exterior.where(q) then return "court" end
    if q.Z<=-320 and q.Z>=-336 and math.abs(q.X-320)<=64 and q.Y>=0 and q.Y<80 then return "hall" end
end
local function canCuff(p,t,now)
 -- The Crown War is settled by executions only: nobody is taken prisoner.
 if openNow() then return false end
	local id=W.reign
	local f=id and W.list[id]
 if not f or not f.leader or not f.members[f.leader] or not f.members[uidOf(p)] or p:GetAttribute("FactionId")~=id then return false end
	if not t or p==t or t:GetAttribute("FactionId")==id or f.members[uidOf(t)] or not api.profile(t) or custody[p.UserId] or custody[t.UserId] then return false end
 if fallen[p] or (not validWarrant(t,now) and (t:GetAttribute("Aggro_"..uidOf(p)) or 0)<=now) then return false end
 if now<(nextGuard[p.UserId] or 0) or now<(nextTarget[t.UserId] or 0) then return false end
 if not Guard.position(p) or not Guard.position(t) then return false end
	local a,h,r=alive(p)
	local b,j,s=alive(t)
 if not a or not b or h.Sit or j.Sit or r.Anchored or s.Anchored or escorting[p] or escorting[t] then return false end
 for _,c in {a,b} do
		if protected(c) or c:FindFirstChildOfClass("ForceField") or c:GetAttribute("AtStation") then return false end
	end
	local room=sector(r.Position)
 return room~=nil and room~="training" and room==sector(s.Position) and (r.Position-s.Position).Magnitude<=7 and not sight:Raycast(r.Position,s.Position-r.Position)
end
local function cuffs(c,on)
	c:SetAttribute("Cuffed",on or nil)
	for _,name in {"Left Arm","Right Arm"} do
		local arm=c:FindFirstChild(name)
		if not arm then continue end
		local old=arm:FindFirstChild("RoyalCuff")
		if not on then if old then old:Destroy() end continue end
		if old then continue end
		local band=Instance.new("Part")
		band.Name="RoyalCuff"
		band.Size=Vector3.new(1.16,.32,1.28)
		band.Color=Color3.fromRGB(57,62,76)
		band.Material=Enum.Material.Metal
		band.CanCollide=false band.CanQuery=false band.CanTouch=false band.Massless=true
		band.CFrame=arm.CFrame*CFrame.new(0,-.67,0)
		local weld=Instance.new("WeldConstraint")
		weld.Part0=arm weld.Part1=band weld.Parent=band
		band.Parent=arm
	end
end
local function gate(i,now)
 local key="CellOpen"..i
 if (RP:GetAttribute(key) or 0)<now+2 then RP:SetAttribute(key,now+4) end
end
local function detach(v)
 local guard=v.guard
 if guard then
  escorting[guard]=nil
  guard:SetAttribute("Escorting",nil)
  v.guard=nil
 end
end
local function release(t,v)
 detach(v)
 custody[t.UserId]=nil
 t:SetAttribute("EscortedBy",nil)
 t:SetAttribute("JailUntil",nil)
 local c,h,r=alive(t)
 if c and c==v.body then
  cuffs(c,false)
  h:Move(Vector3.zero)
  h.WalkSpeed=v.speed h.JumpPower=v.jump h.JumpHeight=v.height
  c:SetAttribute("ProtectUntil",workspace:GetServerTimeNow()+4)
  Guard.placed(t,c)
  if r:CanSetNetworkOwnership() then r:SetNetworkOwnershipAuto() end
 end
end
local function takeControl(t,v,c,h,r)
 if r.Anchored or not r:CanSetNetworkOwnership() then return false end
 r:SetNetworkOwner(nil)
 v.body=c v.speed=h.WalkSpeed v.jump=h.JumpPower v.height=h.JumpHeight
 h.Sit=false h.Jump=false h.JumpPower=0 h.JumpHeight=0
 v.stepping=nil
 c:SetAttribute("Drawn",nil) c:SetAttribute("Blocking",nil) c:SetAttribute("Emote",nil)
 cuffs(c,true)
 return true
end
local function walk(h,r,pos,speed)
 h.Sit=false
 h.WalkSpeed=speed
 h:MoveTo(Vector3.new(pos.X,r.Position.Y,pos.Z))
end
local function supervise(t,now)
 local v=custody[t.UserId]
 if not v then return end
 local c,h,r=alive(t)
 if not c then
  if not v.ends or now>=v.ends then release(t,v) end
  return
 end
 if v.body~=c then
  if not v.ends or now>=v.ends then release(t,v) return end
  -- Only a new character respawning during an existing sentence starts in its assigned cell.
  if not takeControl(t,v,c,h,r) then return end
  local x,z=Castle.cell(v.cell)
  c:PivotTo(Castle.at("prison",x,22,z))
  Guard.placed(t,c)
 end
 if v.stepping then
  h.Jump=false h.JumpPower=0 h.JumpHeight=0
  v.stepping=nil
 end
 local rel=Castle.ROOMS.prison.base:PointToObjectSpace(r.Position)/P
 if v.guard then
  local p=v.guard
  local gc,gh,gr=alive(p)
  if not gc or gc~=v.leaderBody or p.Parent~=Players or fallen[p] or p:GetAttribute("FactionId")~=W.reign
   or not p:GetAttribute("RoyalCombat") or gc:GetAttribute("AtStation") or now>=v.deadline
   or openNow() -- an escort still on its way ends when the war begins
   or (gr.Position-r.Position).Magnitude>24 then release(t,v) return end
  local q=Castle.ROOMS.prison.base:PointToObjectSpace(gr.Position)/P
  if not v.cell and q.Y>=0 and q.Y<48 and rel.Y>=0 and rel.Y<48 then
   for i=1,4 do
    local x,z=Castle.cell(i)
    local front=z-49
    if math.abs(q.X-x)<25 and q.Z>=front-32 and q.Z<front+4 and math.abs(rel.X-x)<55 and math.abs(rel.Z-front)<68 then
     v.cell=i v.entry=now
     break
    end
   end
  end
  if not v.cell then
   local path=v.path
   if #path==0 or (path[#path]-gr.Position).Magnitude>1.3 then table.insert(path,gr.Position) end
   while #path>1 and ((path[1]-r.Position)*Vector3.new(1,0,1)).Magnitude<2.6 do table.remove(path,1) end
   if #path>36 then release(t,v) return end
   local distance=(r.Position-gr.Position).Magnitude
   if distance>3.1 then
    walk(h,r,path[1],math.clamp(gh.WalkSpeed+3,12,23))
    if path[1].Y>r.Position.Y+1 and h.FloorMaterial~=Enum.Material.Air then
     v.stepping=true
     h.JumpPower=v.jump h.JumpHeight=v.height h.Jump=true
    end
   else
    table.clear(path) h:Move(Vector3.zero)
   end
   return
  end
  local x,z=Castle.cell(v.cell)
  if math.abs(q.X-x)>46 or math.abs(q.Z-(z-49))>58 or now-v.entry>12 then v.cell=nil return end
  gate(v.cell,now)
  if rel.Z<z-58 and math.abs(rel.X-x)>9 then
   walk(h,r,Castle.at("prison",x,18,z-65).Position,12)
  elseif rel.Z<z-28 or math.abs(rel.X-x)>16 then
   walk(h,r,Castle.at("prison",x,18,z-10).Position,11)
  else
   detach(v)
   clearWarrant(t)
   for key in t:GetAttributes() do if key:sub(1,6)=="Aggro_" then t:SetAttribute(key,nil) end end
   v.ends=now+60
   t:SetAttribute("EscortedBy",nil)
   t:SetAttribute("JailUntil",v.ends)
   nextTarget[t.UserId]=v.ends+60
   t:SetAttribute("CuffSafe",v.ends+60)
   h:Move(Vector3.zero)
  end
  return
 end
 local x,z=Castle.cell(v.cell)
 if now>=v.ends then
  gate(v.cell,now)
  if rel.Z<z-62 or now>=v.ends+5 then release(t,v) return end
  walk(h,r,Castle.at("prison",x,18,z-78).Position,12)
 elseif math.abs(rel.X-x)>10 or math.abs(rel.Z-z)>9 then
  walk(h,r,Castle.at("prison",x,18,z).Position,9)
 else
  h.WalkSpeed=0 h:Move(Vector3.zero)
 end
end
local function arrest(p,t,now)
 local c,h,r=alive(t)
 if not c or r.Anchored or not r:CanSetNetworkOwnership() then return end
 if fallen[t] then resolveDown(t,false) end
 local v={guard=p,leaderBody=p.Character,deadline=now+120,path={}}
 if not takeControl(t,v,c,h,r) then return end
 custody[t.UserId]=v escorting[p]=t
 p:SetAttribute("Escorting",t.UserId)
 t:SetAttribute("EscortedBy",p.UserId)
 nextGuard[p.UserId]=now+15
 p:SetAttribute("CuffReady",now+15)
 supervise(t,now)
end














































local function requestCuff(p,action,id)
	if typeof(id)~="number" or id~=id or math.abs(id)>9e15 or id%1~=0 then return end
	local now=workspace:GetServerTimeNow()
	local t=Players:GetPlayerByUserId(id)
	if action=="cuffBegin" then
		if canCuff(p,t,now) then
   holds[p]={target=t,start=now}
   if p.Character then
    p.Character:SetAttribute("Drawn",nil)
    p.Character:SetAttribute("Blocking",nil)
    p.Character:SetAttribute("AssistUntil",now+1.35)
   end
  else holds[p]=nil end
		return
	end
	local hold=holds[p] holds[p]=nil
 if hold and p.Character then p.Character:SetAttribute("AssistUntil",nil) end
	if not hold or not t or hold.target~=t or now-hold.start<1.35 or now-hold.start>4 then return end
	if canCuff(p,t,now) then arrest(p,t,now) end
end
local function tickCustody(now)
    -- Clear an accepted draw on a zone change, even if the player later
    -- walks back to the original side of the boundary without releasing.
    for char,draw in draws do
        local owner=draw.player
        if owner.Parent~=Players or owner.Character~=char then
            draws[char]=nil
        else
            local body,_,_,zone,weapon=readied(owner)
            if body~=char or zone~=draw.zone or weapon~=draw.weapon
                or char:GetAttribute("DrawAt")~=draw.at then releaseString(char) end
        end
    end
 syncSightGates(now)
 for t in warrants do if not validWarrant(t,now) then clearWarrant(t) end end
 for char,expires in sandCombat do
  local root=char:FindFirstChild("HumanoidRootPart")
  if not root or now>=expires then sandCombat[char]=nil
  elseif not Castle.freePvP(root.Position) then
   char:SetAttribute("SandRecovery",expires)
   sandCombat[char]=nil
  end
 end
	for p,v in holds do
		if now-v.start>4 or not v.target.Parent or not canCuff(p,v.target,now) then holds[p]=nil end
	end
	for id,v in custody do
		local p=Players:GetPlayerByUserId(id)
  if p then supervise(p,now) elseif not v.ends or now>=v.ends then detach(v) custody[id]=nil end
	end
	for id,t in nextTarget do if now>=t then nextTarget[id]=nil end end
	for id,t in nextGuard do if now>=t then nextGuard[id]=nil end end
end

local lookTimes=setmetatable({}, {__mode="k"})
local controlTimes=setmetatable({},{__mode="k"})
local warrantTimes=setmetatable({},{__mode="k"})
local focusPending=setmetatable({},{__mode="k"})
-- The bag and the hotkeys select the same owned slots. A quick change keeps
-- the weapon out and never shortens the attacker's recovery (nextBlow).
local handQueue=setmetatable({},{__mode="k"})
local function handItem(plr,slot)
	if slot~="weapon" and slot~="ranged" then return end
	local char,h,r=alive(plr)
	if not char or not r or r.Anchored or h.Sit or h.PlatformStand or fallen[plr] or custody[plr.UserId]
		or escorting[plr] or plr:GetAttribute("EscortedBy") or plr:GetAttribute("Escorting") or plr:GetAttribute("JailUntil")
		or plr:GetAttribute("Working") or char:GetAttribute("AtStation") or char:GetAttribute("Downed") or char:GetAttribute("Cuffed")
		or char:GetAttribute("Finishing") or busyHands(char,workspace:GetServerTimeNow()) then return end
	local p=api.profile(plr)
	if not p or not p.gear or p.swap then return end
	local item=ITEMS.byId[p.gear[slot] or ""]
	if item and item.uv and item.kind==slot and p.inv[item.id] then return char,p,item end
end
local function changeDelay(char,p)
	local waitFor=(char:GetAttribute("HandReady") or 0)-os.clock()
	local stamp=char:GetAttribute("SwingAt")
	if stamp then
		local item=ITEMS.active(p)
		local shot=item and item.ranged and Ballistics.config(item.model)
		-- Never exchange models before a committed swing hits or a missile leaves the string.
		waitFor=math.max(waitFor,stamp+(shot and shot.loose or strikeTiming.impact+strikeTiming.window)+.045-workspace:GetServerTimeNow())
	end
	return waitFor
end
local function changeHand(plr,char,p,item,quick)
	local changed=p.activeHand~=item.kind
	if not changed and (not quick or char:GetAttribute("Drawn")) then return end
	char:SetAttribute("HandReady",os.clock()+.18)
	if changed then
		p.activeHand=item.kind
        lowerShield(char)
        releaseString(char)
		char:SetAttribute("ReloadUntil",nil)
		char:SetAttribute("SwingAt",nil)
		char:SetAttribute("StrikeStage",nil)
		attackStages[char]=nil
		plr:SetAttribute("WeaponVariant",p.worn and p.worn[item.kind] or nil)
		plr:SetAttribute("ActiveHand",item.kind)
	end
	if quick then char:SetAttribute("Emote",nil) end
	char:SetAttribute("Drawn",quick or nil)
end
function F.selectHand(plr,slot)
	local char,p,item=handItem(plr,slot)
	if not char or changeDelay(char,p)>0 then return false end
	handQueue[char]=nil
	changeHand(plr,char,p,item,false)
	return true
end
local function quickHand(plr,slot)
	local char,p,item=handItem(plr,slot)
	if not char then return end
	local q=handQueue[char]
	if q then q.slot=slot q.id=item.id return end
	if p.activeHand==slot and char:GetAttribute("Drawn") then return end
	local delayFor=changeDelay(char,p)
	if delayFor<=0 then changeHand(plr,char,p,item,true) return end
	q={slot=slot,id=item.id}
	handQueue[char]=q
	local function finishSwitch()
		if handQueue[char]~=q then return end
		if plr.Parent~=Players or plr.Character~=char then handQueue[char]=nil return end
		local body,profile,equipped=handItem(plr,q.slot)
		if body~=char or equipped.id~=q.id then handQueue[char]=nil return end
		-- An attack committed during the input buffer can move the impact
		-- past the first wake-up. Preserve the most recent slot through it.
		local remaining=changeDelay(char,profile)
		if remaining>0 then task.delay(remaining,finishSwitch) return end
		handQueue[char]=nil
		changeHand(plr,char,profile,equipped,true)
	end
	task.delay(delayFor,finishSwitch)
end

fight.OnServerEvent:Connect(function(plr, what, arg, ticket)
    if plr.Parent~=Players or not Guard.fight(plr,what,arg,ticket) then return end
 if what=="focusAway" then
  if type(arg)~="boolean" then return end
  if focusPending[plr] then focusPending[plr].away=arg return end
  if (plr:GetAttribute("AFK")==true)==arg then return end
  local state={away=arg}
  focusPending[plr]=state
  task.delay(.25,function()
   focusPending[plr]=nil
   if plr.Parent and (plr:GetAttribute("AFK")==true)~=state.away then
    plr:SetAttribute("AFK",state.away)
   end
  end)
  return
 end
	if what=="controls" then
		if arg~="Desktop" and arg~="Touch" and arg~="Gamepad" then return end
		if plr:GetAttribute("Controls")==arg or os.clock()<(controlTimes[plr] or 0) then return end
		controlTimes[plr]=os.clock()+.4
		plr:SetAttribute("Controls",arg)
		return
	end
	if fallen[plr] then
		local body=plr.Character
		if what=="giveUp" and not fallen[plr].finishing and workspace:GetServerTimeNow()>=((body and body:GetAttribute("GiveUpAt") or 0)-.25) then resolveDown(plr,true) end
		return
	end
 if plr.Character and plr.Character:GetAttribute("Finishing") then return end
 if custody[plr.UserId] and what~="look" then return end
 if escorting[plr] and (what=="draw" or what=="strike" or what=="block" or what=="drawString") then return end


 if what=="execute" then executeDown(plr,arg) return end
 if what=="warrant" then
  local f=W.reign and W.list[W.reign]
  if not f or f.leader~=uidOf(plr) or not f.members[uidOf(plr)] or not plr:GetAttribute("Crowned") then return end
  local c,h,r=alive(plr)
  if not r or c:GetAttribute("AtStation") or (r.Position-Castle.at("prison",68,16,53).Position).Magnitude>8 then return end
  if typeof(arg)~="number" or not (math.abs(arg)<1e14) or arg%1~=0 then return end
  local t=Players:GetPlayerByUserId(arg)
  if not t or f.members[uidOf(t)] or custody[t.UserId] or not api.profile(t) then return end
  local now=workspace:GetServerTimeNow()
  if (warrantTimes[plr] or 0)>os.clock() then return end
  warrantTimes[plr]=os.clock()+.4
  if validWarrant(t,now) then clearWarrant(t) else
   warrants[t]={untilTime=now+300,king=f.leader,reign=W.reign}
   t:SetAttribute("WantedUntil",now+300)
  end
  return
 end
 if what=="cuffBegin" or what=="cuffEnd" then requestCuff(plr,what,arg) return end
	if what=="quickHand" then
		quickHand(plr,arg)
	elseif what=="drawString" then
		drawString(plr,arg)
	elseif what=="strike" then
		strike(plr,arg,ticket)
	elseif what=="look" then
		local char=plr.Character
		if not char or typeof(arg)~="Vector2" or not (math.abs(arg.X)<=1 and math.abs(arg.Y)<=.6) then return end
		local now=os.clock()
		if now-(lookTimes[char] or -1)<.09 then return end
		lookTimes[char]=now
		char:SetAttribute("Gaze",arg)
	elseif what=="draw" then
		local char=plr.Character
		if not char then return end
		local now=os.clock()
		if busyHands(char,workspace:GetServerTimeNow()) or now-(char:GetAttribute("LastDraw") or -1)<.38 then return end
		handQueue[char]=nil
		char:SetAttribute("LastDraw",now)
		if char:GetAttribute("Drawn") then
			char:SetAttribute("Drawn",nil)
			char:SetAttribute("Blocking",nil)
			return
		end
		local h=char:FindFirstChildOfClass("Humanoid")
		local p=api.profile(plr)
		local item=ITEMS.active(p)
		if not h or h.Health<=0 or h.Sit or h.PlatformStand or char:GetAttribute("AtStation") or char:GetAttribute("Downed")
			or char:GetAttribute("Cuffed") or not item or not p or not p.inv[item.id] then return end
		char:SetAttribute("Emote",nil)
		char:SetAttribute("Drawn",true)
    elseif what=="block" then
        local char=plr.Character
        if not char then return end
        if arg~=true then lowerShield(char) return end
        local h=char:FindFirstChildOfClass("Humanoid")
        local now=workspace:GetServerTimeNow()
        if not h or h.Health<=0 or h.Sit or h.PlatformStand or not h.RootPart or h.RootPart.Anchored
            or not char:GetAttribute("Drawn") or char:GetAttribute("AtStation") or char:GetAttribute("Cuffed")
            or char:GetAttribute("Downed") or busyHands(char,now) or not hasShield(plr) then
            lowerShield(char)
            return
        end
        if char:GetAttribute("Blocking") then return end
        local state=guards[char] or {}
        guards[char]=state
        strikeTiming.lower(state)
        strikeTiming.raise(state,now)
        -- Defending during a wind-up cancels that swing, including when
        -- the shield is released immediately. The recovery is preserved.
        local stamp=char:GetAttribute("SwingAt")
        if stamp and now<stamp+strikeTiming.impact+strikeTiming.window then
            char:SetAttribute("SwingAt",nil)
            char:SetAttribute("StrikeStage",nil)
            attackStages[char]=nil
        end
        char:SetAttribute("Blocking",true)

	elseif what == "emote" then
		local char = plr.Character
		if char then gesture(char,arg) end
	end
end)

-- ===== joining, leaving, falling =====
-- All arrivals and the periodic check share one uncached read. Never use a
-- response produced before a local commit, or edit the snapshot during one.
local inFlight
local function readRosters()
    if not trusted or not store or committing then return nil end
    local batch=inFlight
    if batch then
        batch.signal.Event:Wait()
    else
        batch={signal=Instance.new("BindableEvent"),base=baseline}
        inFlight=batch
        task.wait(.15)
        local ok,record=pcall(function()
            local options=Instance.new("DataStoreGetOptions")
            options.UseCache=false
            batch.at=os.clock()
            return store:GetAsync("world",options)
        end)
        if ok and type(record)=="table" and type(record.list)=="table" then batch.list=record.list end
        inFlight=nil
        batch.signal:Fire()
        task.defer(function() batch.signal:Destroy() end)
    end
    if batch.list and batch.base==baseline and not committing then return batch end
    return nil
end

-- A founding server may still be batching a join. Only two successful reads
-- separated by the write window establish that an existing member is gone.
local CONFIRM_GAP=18
local function applyRoster(batch,id)
    if not batch or batch.base~=baseline or committing then return false end
    local fresh=batch.list[id]
    if fresh~=nil then
        if type(fresh)~="table" or type(fresh.members)~="table" or type(fresh.leader)~="string" or not tonumber(fresh.leader)
            or not fresh.members[fresh.leader] or type(fresh.name)~="string" or type(fresh.tag)~="string" then return false end
        for uid,name in pairs(fresh.members) do
            if type(uid)~="string" or type(name)~="string" then return false end
        end
    end
    local cached,base=W.list[id],baseline.list[id]
    if not cached or not base then
        if cached~=base then return false end -- local creation or dissolution
        if fresh then
            W.list[id]=snapshot({list={[id]=fresh}}).list[id]
            baseline.list[id]=snapshot({list={[id]=fresh}}).list[id]
        end
        absent[id]=nil
        return true
    end
    -- Skip a locally edited roster until it commits. Never replace the group,
    -- its hours, history or the winner selected by this castle.
    if cached.leader~=base.leader then return false end
    for uid in pairs(cached.members) do if not base.members[uid] then return false end end
    for uid in pairs(base.members) do if not cached.members[uid] then return false end end

    local pending=absent[id] or {}
    local function confirmed(key)
        local since=pending[key]
        if not since or batch.at-since>120 then pending[key]=batch.at return false end
        return batch.at-since>=CONFIRM_GAP
    end
    local dissolved=false
    local designChanged=false
    local updated=false
    if not fresh then
        if dirty then return false end -- a dissolution would also discard unsaved non-roster changes
        absent[id]=pending
        if not confirmed("dissolved") then return true end
        W.list[id],baseline.list[id],absent[id]=nil,nil,nil
        if W.reign==id then W.reign=nil dissolved=true end
        updated=true
    else
        pending.dissolved=nil
        designChanged=Heraldry.syncDesign(cached,base,fresh,F.PALETTE)
        updated=designChanged
        for uid,name in pairs(fresh.members) do
            pending[uid]=nil
            if not cached.members[uid] then
                cached.members[uid],base.members[uid]=name,name
            end
        end
        for uid in pairs(cached.members) do
            if not fresh.members[uid] and confirmed(uid) then
                cached.members[uid],base.members[uid],pending[uid]=nil,nil,nil
                Seen.forget(cached,uid)
                Seen.forget(base,uid)
                updated=true
            end
        end
        Seen.merge(cached,fresh)
        Seen.merge(base,fresh)
        absent[id]=next(pending) and pending or nil
        -- Keep the previous leader until a missing membership is confirmed.
        if cached.leader~=fresh.leader and (fresh.members[cached.leader] or not cached.members[cached.leader]) then
            cached.leader,base.leader=fresh.leader,fresh.leader
            updated=true
        end
        if Officers.sync(cached,fresh) then updated=true end
        if cached.join==base.join then cached.join,base.join=fresh.join,fresh.join end
        Officers.sync(base,fresh)
    end
    if updated then
        for _,plr in ipairs(online(id)) do
            local p=api.profile(plr)
            if p and p.faction==id and not joining[plr] then
                if W.list[id] and W.list[id].members[uidOf(plr)] then
                    show(plr,id)
                else
                    p.faction=nil
                    show(plr,nil)
                    if api.save then task.defer(api.save,plr,false) end
                end
            end
        end
        if dissolved or (designChanged and W.reign==id) then setReign()
        elseif W.reign==id and orders then orders.sync() end
    end
    return true
end

local function pollRosters()
    local active={}
    local players=Players:GetPlayers()
    if #players>0 and W.reign then active[W.reign]=true end
    for _,plr in ipairs(players) do
        local id=plr:GetAttribute("FactionId")
        if id then active[id]=true end
    end
    if not next(active) then return end
    local batch=readRosters()
    if not batch then return end
    for id in pairs(active) do applyRoster(batch,id) end
end

local function currentMembership(plr,p,id,uid)
    local function state()
        local cached=W.list[id]
        local base=baseline and baseline.list[id]
        return cached and cached.members[uid]~=nil or false,base and base.members[uid]~=nil or false
    end
    local here,before=state()
    if not id or STUDIO or not trusted or not store or here~=before then return here end
    for attempt=1,2 do
        if attempt>1 then task.wait(CONFIRM_GAP) end
        if plr.Parent~=Players or api.profile(plr)~=p or p.faction~=id then return nil end
        local batch=readRosters()
        if plr.Parent~=Players or api.profile(plr)~=p or p.faction~=id then return nil end
        here,before=state()
        if here~=before then return here end
        if not batch or batch.base~=baseline or committing then return nil end
        local fresh=batch.list[id]
        if not applyRoster(batch,id) then
            -- A separate change to the roster may be pending. We can still
            -- verify an existing player against all three matching records.
            local group,base=W.list[id],baseline.list[id]
            if here and before and type(fresh)=="table" and type(fresh.members)=="table"
                and type(fresh.members[uid])=="string" and fresh.leader==group.leader
                and fresh.leader==base.leader and type(fresh.members[fresh.leader])=="string" then return true end
            return nil
        end
        if fresh and fresh.members[uid] then return true end
        if attempt==2 and not state() then return false end
    end
    return nil
end
function F.joined(plr: Player, p: any)
    if not loaded or joining[plr] or plr.Parent~=Players or api.profile(plr)~=p then return end
    local id=p.faction
    local uid=uidOf(plr)
    joining[plr]=p
    local success,member=pcall(currentMembership,plr,p,id,uid)
    if not success then member=nil end
    if joining[plr]~=p then return end
    if plr.Parent~=Players or api.profile(plr)~=p or p.faction~=id then joining[plr]=nil return end
    if member==nil then
        -- Do not erase the saved ID or grant privileges on a failed read.
        task.delay(15,function()
            if joining[plr]~=p then return end
            joining[plr]=nil
            if plr.Parent==Players and api.profile(plr)==p and p.faction==id then F.joined(plr,p) end
        end)
        return
    end
    joining[plr]=nil
    if member and W.list[id] then
        W.list[id].members[uid]=nameOf(plr)
        if Seen.touch(W.list[id],uid,os.time()) then changed() end
    else
        if trusted then p.faction=nil end
        id=nil
    end
    show(plr,id)
    orders.ready(plr)
end
local function clearAttacker(plr,keep)
	for _,d in fallen do
		if d.by==plr.UserId and d.attacker~=keep then
			d.by,d.attacker=nil,nil
			d.char:SetAttribute("DownedBy",nil)
		end
		local attempt=d.helpers[plr]
		if attempt and attempt.body~=keep then
			stopAssist(d,plr)
			d.helpers[plr]=nil
		end
	end
end
function F.left(plr: Player)
    dropAsks(plr)
 local id=plr:GetAttribute("FactionId")
 if id and Seen.touch(W.list[id],uidOf(plr),os.time()) then changed() end
 joining[plr]=nil
 if orders then orders.left(plr) end
 clearAttacker(plr,nil)

	holds[plr]=nil
 local prisoner=escorting[plr]
 if prisoner and custody[prisoner.UserId] then release(prisoner,custody[prisoner.UserId]) end
 local v=custody[plr.UserId]
 if v then
  if v.guard then release(plr,v) else v.body=nil end
 end
	if fallen[plr] then resolveDown(plr,false) end
	invites[plr], nextBlow[plr], fell[plr] = nil, nil, nil
end
-- Server-owned respawn deadlines survive a reconnect to the same server.
local deadlines={}
function F.enter(plr)
 local due=deadlines[plr.UserId]
 if due then
  fell[plr]=true
  if due.war then plr:SetAttribute("WarRespawnAt",due.at) end
  while plr.Parent==Players and workspace:GetServerTimeNow()<due.at do
   task.wait(math.clamp(due.at-workspace:GetServerTimeNow(),.04,.5))
  end
 end
 while plr.Parent==Players and deadlines[plr.UserId]==due do
  local current=plr.Character
  local existing=current and current:FindFirstChildOfClass("Humanoid")
  if existing and existing.Health>0 then return end
  local ok,err=pcall(function()
   -- Refresh the official pad after the wait. Custody still owns cell placement.
   if due and api and api.arrivalFor then plr.RespawnLocation=api.arrivalFor(plr) end
   plr:LoadCharacterAsync()
  end)
  if ok or plr.Parent~=Players then return end
  warn("Character load retry",err)
  task.wait(3)
 end
end
function F.spawned(plr:Player,char:Model)
 local hum=char:FindFirstChildOfClass("Humanoid")
 if not hum or plr.Character~=char or char:GetAttribute("RespawnBound") then return end
 if fallen[plr] and fallen[plr].char~=char then resolveDown(plr,false) end
 clearAttacker(plr,char)
 holds[plr]=nil
 char:SetAttribute("RespawnBound",true)
 -- A holstered blow must not carry over to the next weapon.
 char:GetAttributeChangedSignal("Drawn"):Connect(function()
  if not char:GetAttribute("Drawn") then
   lowerShield(char)
   releaseString(char)
   char:SetAttribute("ReloadUntil",nil)
   char:SetAttribute("SwingAt",nil)
   char:SetAttribute("StrikeStage",nil)
   attackStages[char]=nil
  end
 end)
 hum.BreakJointsOnDeath=false
 deadlines[plr.UserId]=nil
 plr:SetAttribute("WarRespawnAt",nil)
 hum.Died:Once(function()
  if plr.Parent~=Players or plr.Character~=char then return end
  if fallen[plr] and fallen[plr].char==char then resolveDown(plr,false) end
  clearAttacker(plr,nil)
  char:SetAttribute("Drawn",nil)
  char:SetAttribute("Blocking",nil)
  char:SetAttribute("Emote",nil)
  local root=char:FindFirstChild("HumanoidRootPart")
  local war=openNow() and (char:GetAttribute("WarDown")==true or (root and inZone(root.Position)) or (not root and plr:GetAttribute("ArenaCombat")==true))
  local entry={at=workspace:GetServerTimeNow()+(war and 15 or 3),war=war}
  deadlines[plr.UserId]=entry
  task.delay(60,function() if deadlines[plr.UserId]==entry then deadlines[plr.UserId]=nil end end)
  task.spawn(F.enter,plr)
 end)
 if fell[plr] then
  fell[plr]=nil
  char:SetAttribute("ProtectUntil",workspace:GetServerTimeNow()+5)
 end
end

function F.rankings() return W.list end
function F.init(a)
 api = a
 orders = require(script.Parent.RPRoyalOrders).start(a,worldState,allies)
	for k, fn in pairs(ACT) do a.act[k] = fn end


	task.spawn(function()
		while task.wait(.2) do
			local ok,err=pcall(tickCustody,workspace:GetServerTimeNow())
			if not ok then warn("Royal custody",err) end
		end
	end)
	ring = Instance.new("Part")
	ring.Name = "ThroneCircle"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.04, RADIUS * 2, RADIUS * 2)
 ring.CFrame=CFrame.new(CENTRE+Vector3.new(0,.082,0))*CFrame.Angles(0,0,math.pi/2)
	ring.Anchored, ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = true, false, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromHex("ffd86b")
	ring.Transparency = 1
	ring.Parent = a.world
	task.spawn(function()
        repeat
            load()
            if not loaded then task.wait(15) end
        until loaded
		setReign()
		for _, plr in ipairs(Players:GetPlayers()) do local p = api.profile(plr) if p then task.spawn(F.joined,plr,p) end end
        if not STUDIO and trusted then
            task.spawn(function()
                while task.wait(20+math.random()*4) do
                    local ok,err=pcall(pollRosters)
                    if not ok then warn("Faction refresh deferred",err) end
                end
            end)
        end
		while true do
			local ok,err=pcall(step)
			if not ok then warn("Throne update failed",err) end
			task.wait(1-workspace:GetServerTimeNow()%1)
		end
	end)
	task.spawn(function() while true do task.wait(30); save() end end)
	game:BindToClose(function()
		while writing do task.wait() end
		save(true)
	end)
end
return F
