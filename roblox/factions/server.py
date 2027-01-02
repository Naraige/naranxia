import json
s=open('/tmp/RPFactions.lua').read(); E=[]
def sw(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:80]); s=s.replace(a,b); E.append([a,b])
sw('"2a2830", "e8e2cc", "e2b43c", "c8642a" }','"2a2830", "e8e2cc", "e2b43c", "c8642a",\n\t"16294f", "5c1626", "1f6f72", "5aa7d6", "8d95a5", "c9a06a" }')
sw("""				live.c1,live.c2,live.pat=f.c1,f.c2,f.pat
			end
""","""				live.c1,live.c2,live.pat=f.c1,f.c2,f.pat
			end
            if live.leader==base.leader and f.join~=base.join then live.join=f.join end
""")
sw("""				local keys = {}
				for uid in pairs(live.members) do table.insert(keys, uid) end
				table.sort(keys)
				live.leader = keys[1]
""","""				live.leader = Officers.heir(live)
""")
sw("""		local keys = {}
		for k in pairs(f.members) do keys[#keys + 1] = k end
		table.sort(keys)
		f.leader = keys[1]
""","""		f.leader = Officers.heir(f)
""")
sw("-- Resolve succession by sorted member key here and in the saved record.","-- An officer succeeds first. Same rule here and in the saved record.")
sw("""local joining=setmetatable({},{__mode="k"})
local absent={}
local ACT = {}
""","""local joining=setmetatable({},{__mode="k"})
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
""")
sw("crowns=p.crowns, invites={}, present={} }","crowns=p.crowns, invites={}, present={}, requests={}, directory=directory(plr) }")
sw("table.insert(r.invites,{id=fid,name=g.name,tag=g.tag})","table.insert(r.invites,{id=fid,name=g.name,tag=g.tag,c1=g.c1,c2=g.c2,pat=g.pat})")
sw("""        r.mine.canInvite=grant~=nil
        if r.mine.canInvite then
""","""        r.mine.canInvite=grant~=nil
        r.mine.mode=modeOf(f)
        if r.mine.canInvite then
            for _,entry in asking(id) do table.insert(r.requests,{uid=uidOf(entry.plr),name=nameOf(entry.plr)}) end
""")
sw("""	p.faction = id
	invites[plr] = nil
	changed()
	show(plr, id)
	api.publish(plr, p)
    if api.save then task.defer(api.save,plr,false) end
	crier(nameOf(plr) .. " founds""","""	p.faction = id
	invites[plr] = nil
    dropAsks(plr)
	changed()
	show(plr, id)
	api.publish(plr, p)
    if api.save then task.defer(api.save,plr,false) end
	crier(nameOf(plr) .. " founds""")
sw("""function ACT.accept(plr: Player, p: any, id: any)
""","""-- Every way in ends here, once the checks of that way have passed.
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
""")
sw("""	absent[id]=nil
    Officers.remove(f,uidOf(plr))
	f.members[uidOf(plr)] = nameOf(plr)
    Seen.touch(f,uidOf(plr),os.time())
	p.faction = id
	invites[plr] = nil
	changed()
	show(plr, id)
	api.publish(plr, p)
    if api.save then task.defer(api.save,plr,false) end
	crier(nameOf(plr) .. " joins " .. f.name .. ".")
	return { ok = true,""","""    enter(plr,p,id)
	return { ok = true,""")
sw("""	plr:SetAttribute("FactionTag", f and f.tag or nil)
""","""	plr:SetAttribute("FactionTag", f and f.tag or nil)
    if not f then plr:SetAttribute("FactionAsks",nil) end
""")
sw("        if Officers.sync(cached,fresh) then updated=true end\n","""        if Officers.sync(cached,fresh) then updated=true end
        if cached.join==base.join then cached.join,base.join=fresh.join,fresh.join end
""")
sw("function F.left(plr: Player)\n","function F.left(plr: Player)\n    dropAsks(plr)\n")
open('RPFactions.new.lua','w').write(s)
# Officers
O=[["-- Compare the original grant inside UpdateAsync, including after a retry.","""-- Who leads next: an officer first, else any member, always the same one.
function Officers.heir(group)
    local staff,others={},{}
    for uid in group.members do
        table.insert(Officers.grant(group,uid) and uid~=group.leader and staff or others,uid)
    end
    table.sort(staff)
    table.sort(others)
    return staff[1] or others[1]
end
function Officers.handover(group,leader,member,previous,grant)
    if not group or group.leader~=leader or member==leader or not group.members[leader]
        or Officers.grant(group,member)~=previous or previous==nil then return false end
    group.officers=Officers.copy(group)
    group.leader=member
    group.officers[member]=nil
    group.officers[leader]=grant
    group.officerRevision=(group.officerRevision or 0)+1
    return true
end

-- Compare the original grant inside UpdateAsync, including after a retry."""]]
G=[["renameFaction=true,changeFactionTag=true}","renameFaction=true,changeFactionTag=true,joinFaction=true}"],
['officer="uid enabled",\n','officer="uid enabled",answer="uid enabled",\n'],
['    if op=="invite" or op=="kick" then\n','    if op=="joinMode" then return a=="open" or a=="ask" or a=="closed" end\n    if op=="invite" or op=="kick" or op=="transfer" then\n'],
['    if op=="officer" then\n','    if op=="officer" or op=="answer" then\n']]
HUD=[["        lp:GetAttributeChangedSignal(\"Invited\"):Connect(membershipChanged),\n","        lp:GetAttributeChangedSignal(\"Invited\"):Connect(membershipChanged),\n        lp:GetAttributeChangedSignal(\"FactionAsks\"):Connect(membershipChanged),\n"],
['            if op=="accept" or op=="found" or op=="leaveFaction" then\n','            if op=="accept" or op=="found" or op=="leaveFaction" or reply.joined then\n'],
['        kick=kick,leave=leave,kickUid=pendingKick,leaving=pendingLeave,\n','        kick=kick,leave=leave,kickUid=pendingKick,leaving=pendingLeave,redraw=draw,\n        reset=function() if not sending then bannerEdit=nil draw() end end,\n'],
['lp:GetAttributeChangedSignal("Income"):Connect(function()','lp:GetAttributeChangedSignal("FactionAsk"):Connect(function()\n	local n = tostring(lp:GetAttribute("FactionAsk") or ""):match("^(.*)|[%d%.]+$")\n	if n then crier(n.." asks to join · Answer in Faction.",10) end\nend)\nlp:GetAttributeChangedSignal("Income"):Connect(function()']]
SH=[['link.id=="faction" and player and player:GetAttribute("Invited")','link.id=="faction" and player and (player:GetAttribute("Invited") or (player:GetAttribute("FactionAsks") or 0)>0)']]
RM=[['M.bannerPatterns = require(script.Parent.RPHeraldry).extend(BPAT,20,40)','M.bannerPatterns = require(script.Parent.RPHeraldry).cloth(BPAT)']]
B=[["""	local patterns=require(script.Parent.RPHeraldry).grid
	local paint=patterns[row.pat] or patterns.pale
	for y=0,11 do
		local x=0
		while x<8 do
			if not paint(x,y) then x+=1 continue end
			local first=x
			repeat x+=1 until x>=8 or not paint(x,y)
			local part=Instance.new("Frame")
			part.BorderSizePixel=0 part.BackgroundColor3=ink
			part.Position=UDim2.fromScale(first/8,y/12)
			part.Size=UDim2.fromScale((x-first)/8,1/12)
			part.Parent=mark
		end
	end
""","""	local art=require(script.Parent.RPHeraldry)
	for _,r in art.rects(row.pat) do
		local part=Instance.new("Frame")
		part.BorderSizePixel=0 part.BackgroundColor3=ink
		part.Position=UDim2.fromScale(r[1]/art.W,r[2]/art.H)
		part.Size=UDim2.fromScale(r[3]/art.W,r[4]/art.H)
		part.Parent=mark
	end
"""]]
# heraldry: data + engine in place of the final return
HE=[["    base.c1,base.c2,base.pat=fresh.c1,fresh.c2,fresh.pat\n    return true\nend\nreturn H","    base.c1,base.c2,base.pat=fresh.c1,fresh.c2,fresh.pat\n    return true\nend\n-- Emblems: sixteen columns, a few rows, the leftmost pixel first.\n"+open('data.lua').read()+open('heraldry_tail.lua').read().rstrip()]]
def q(x):
    e='===='; return '['+e+'[\n'+x+']'+e+']'
def call(path,edits): return "edit(%s,{\n%s})\n"%(path,''.join('{%s,%s},\n'%(q(a),q(b)) for a,b in edits))
HEAD='''local S=game.StarterPlayer.StarterPlayerScripts
local RP=game.ReplicatedStorage.RP
local SV=game.ServerScriptService
local out={}
local function edit(o,list)
	local src=o.Source
	for _,p in list do
		local i,j=src:find(p[1],1,true)
		if not i then error(o.Name.." missing: "..p[1]:sub(1,120)) end
		if src:find(p[1],j+1,true) then error(o.Name.." twice: "..p[1]:sub(1,120)) end
		src=src:sub(1,i-1)..p[2]..src:sub(j+1)
	end
	local ok,err=loadstring(src)
	if not ok then error(o.Name.." compile: "..tostring(err)) end
	table.insert(out,{o,src})
end
'''
TAIL='for _,e in out do e[1].Source=e[2] end\nlocal r={} for _,e in out do table.insert(r,e[1].Name.." "..#e[2]) end return table.concat(r,"\\n")'
open('p1.lua','w').write(HEAD+call('SV.RPFactions',E)+call('SV.RPFactionOfficers',O)+call('SV.RPGuardRules',G)+TAIL)
open('p2.lua','w').write(HEAD+call('S.RPHud',HUD)+call('RP.RPMenuShell',SH)+call('RP.RPRooms',RM)+call('RP.RPBoards',B)+call('RP.RPHeraldry',HE)+TAIL)
