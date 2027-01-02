-- Faction page: one banner on top, then one tab at a time. Requests,
-- confirmation state and navigation stay in RPHud.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local V=require(RP.RPVector)
local marks=require(RP.RPBoards)
local picker=require(RP.RPBannerPicker)
local U,hex=K.U2,Color3.fromHex
local ivory,gold,muted=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1")
local UI=require(RP.RPRobloxUI)
local mint,blue=UI.color.ok,UI.color.text
local ink,edge,wood=UI.color.card,UI.color.line,UI.color.raised
local Page={}
local function text(p,id,t,x,y,w,h,size,col,align)
    local l=Instance.new("TextLabel")
    l.Name=id
    l.BackgroundTransparency=1
    l.Position,l.Size=U(x,y),U(math.max(1,w),h)
    l.Font,l.TextScaled=Enum.Font.Arcade,true
    l.TextXAlignment=align or Enum.TextXAlignment.Left
    l.TextColor3=col or ivory
    l.Text=t
    local limit=Instance.new("UITextSizeConstraint")
    limit.MaxTextSize=math.round(size*2)
    limit.MinTextSize=7
    limit.Parent=l
    l.Parent=p
    return l
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
-- fill, words, fill under the mouse
local colors={
    brass={"335FFF","FFFFFF","4D74FF"},
    normal={"363841","F7F7F8","4A4C55"},
    cool={"363841","F7F7F8","4A4C55"},
    warn={"363841","FF8A92","4A4C55"},
    stop={"C9353F","FFFFFF","E2434E"},
}
local function button(p,name,label,x,y,w,h,kind,fn,size)
    local b=Instance.new("TextButton")
    b.Name,b.Text=name,""
    b.AutoButtonColor=false
    b.Position,b.Size=U(x,y),U(w,h)
    b.BorderSizePixel=0
    b:SetAttribute("Illuminated",true)
    UI.round(b,8)
    local tone=colors[kind]
    b.BackgroundColor3=hex(tone[1])
    b.Parent=p
    local l=text(b,"Label",label,2,0,w-4,h,size or 9.5,hex(tone[2]),center)
    if fn then
        UI.states(b,hex(tone[1]),hex(tone[3]))
        b.Activated:Connect(function() if b.Parent then fn() end end)
    else
        b.Selectable,b.Active=false,false
        l.TextColor3=muted
    end
    return b,l
end
local function title(f)
    return "["..f.tag.."]  "..f.name
end
local function card(p,name,x,y,w,h)
    local box=K.R(p,x,y,w,h,ink)
    box.Name=name
    box:SetAttribute("Illuminated",true)
    return UI.round(box,8)
end
local function caption(p,w,h,icon,label,extra,space)
    local bar=K.box(p,0,0,w,h)
    K.R(bar,7,h-.5,w-14,.5,edge,.14)
    local s=math.min(11,h-6)
    V.draw(bar,icon,7,(h-s)*.5,s,ivory)
    text(bar,"Section",label,12+s,0,w-18-s-(space or 0),h-1,11,ivory)
    if extra then text(bar,"Count",extra,w-space-7,0,space,h-1,9,muted,right) end
end
local function scroll(p,name,x,y,w,h,step,n,positions)
    local sf=Instance.new("ScrollingFrame")
    sf.Name=name
    sf.Position,sf.Size=U(x,y),U(w,h)
    sf.BackgroundTransparency,sf.BorderSizePixel=1,0
    sf.ScrollBarThickness=6
    sf.ScrollBarImageColor3=hex("BABBC1")
    sf.ScrollingDirection=Enum.ScrollingDirection.Y
    sf.ElasticBehavior=Enum.ElasticBehavior.WhenScrollable
    sf.CanvasSize=U(0,math.max(0,step*n))
    sf.Parent=p
    if positions[name] then sf.CanvasPosition=Vector2.new(0,positions[name]) end
    sf:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        if sf.Parent then positions[name]=sf.CanvasPosition.Y end
    end)
    return sf,w-(step*n>h and 5 or 0)
end

function Page.lastSeen(member,now)
    if member.online then return "Here" end
    local stamp=member.lastSeen
    if type(stamp)~="number" or stamp<=0 then return "—" end
    local elapsed=math.max(0,math.floor(now-stamp))
    if elapsed<60 then return "Just now" end
    if elapsed<3600 then return math.floor(elapsed/60).."m ago" end
    if elapsed<86400 then return math.floor(elapsed/3600).."h ago" end
    return math.floor(elapsed/86400).."d ago"
end

function Page.draw(root,c,api)
    local data,positions=api.data,api.positions
    local mine=data.mine
    local support=api.support
    local w,h=c.w-2,c.h-1
    local p=K.box(root,1,0,w,h)
    p.Name="FactionLedger"
    local ledger=p
    local touch=c.mobile
    local compact=h<270
    local gap=compact and 4 or 6
    local tap=touch and math.clamp(math.ceil((compact and 30 or 34)/c.pixels),22,35) or 20
    local head=compact and 18 or touch and 22 or 21
    local hero=math.max(compact and 32 or 43,tap+8)
    local bar=tap+2
    local start=hero+gap+bar+gap
    local free=h-start
    local entry=nil
    local function priority(b)
        if not entry then entry=b end
        return b
    end
    local header=card(p,"FactionSummary",0,0,w,hero)
    local summary,subtitle
    local side=math.floor((hero-8)*.67)
    local left=side+16
    local present=0
    if mine then
        for _,m in mine.members do if m.online then present+=1 end end
        marks.banner(K.box(header,7,3,side+2,hero-6),mine,U(1,1),U(side,hero-8))
        summary=title(mine)
        local rank=mine.leader and (mine.reign and "King" or "Leader") or mine.officer and "Officer" or "Member"
        subtitle=rank.."  /  "..(mine.reign and "Holds the throne" or mine.hours.." h of reign")
        local stop=w-6
        if w>428 then
            local stats=math.min(166,math.floor(w*.32))
            local sw=stats*.5
            stop-=stats
            for i,info in {{#mine.members,"Members","friends"},{present,"Here","shield"}} do
                local x=stop+(i-1)*sw
                K.R(header,x,10,.5,hero-20,edge,.16)
                local s=math.min(15,hero*.4)
                V.draw(header,info[3],x+7,(hero-s)*.5,s,gold)
                text(header,"Number",tostring(info[1]),x+s+13,1,sw-s-16,hero*.56,13,i==1 and gold or mint)
                text(header,"Stat",info[2],x+s+13,hero*.49,sw-s-15,hero*.45,9,muted)
            end
        end
        text(header,"FactionTitle",summary,left,1,stop-left-4,hero*.55,15,ivory)
        text(header,"MyRank",subtitle,left,hero*.5,stop-left-4,hero*.43,10.5,gold)
    else
        local s=math.min(18,hero*.5)
        V.draw(header,"faction",9,(hero-s)*.5,s,gold)
        local x=s+18
        text(header,"FactionTitle","Join or create a faction",x,1,w-x-8,hero*.55,14,ivory)
        text(header,"MyRank",support.id and ("Helping ["..support.tag.."] until battle ends") or "Browse the factions, or raise your own banner.",x,hero*.5,w-x-8,hero*.44,10,gold)
    end
    local function roster(x,y,width,height)
        local body=card(p,"Roster",x,y,width,height)
        local n=#mine.members
        local clocks={}
        local managed=mine.leader
        local tail=present.." here / "..n
        caption(body,width,head,"friends","Members",tail,math.min(104,width*.46))
        local available=height-head-3
        local pitch=math.clamp(math.floor(available/math.max(5,n)),managed and tap+(compact and 2 or 5) or 22,40)
        local sf,sw=scroll(body,"MemberList",2,head+1,width-4,available,pitch,n,positions)
        for i,m in mine.members do
            local row=K.R(sf,0,(i-1)*pitch+1,sw,pitch-2,wood)
            row:SetAttribute("Illuminated",true)
            UI.round(row,8)
            row.Name="FactionMember_"..m.uid
            local role=m.leader and (mine.reign and "King" or "Leader") or m.officer and "Officer" or m.title or "Member"
            local col=m.leader and gold or m.officer and blue or muted
            local size=math.min(14,pitch-8)
            V.draw(row,m.leader and "crown" or m.officer and "shield" or "visor",7,(pitch-2-size)*.5,size,col)
            local pos=sw-5
            if managed and not m.leader then
                local rw=math.min(sw*.184,57)
                local bw=math.min(sw*.245,84)
                local top=math.floor((pitch-2-tap)*.5)
                pos-=rw
                local armed=api.kickUid==m.uid
                button(row,"Remove_"..m.uid,armed and "Confirm" or "Remove",pos,top,rw,tap,armed and "stop" or "warn",function() api.kick(m.uid) end)
                pos-=bw+4
                local b=button(row,"Officer_"..m.uid,m.officer and "Demote" or (bw<58 or touch) and "Promote" or "Make officer",pos,top,bw,tap,m.officer and "cool" or "normal",function()
                    api.send("officer",{uid=m.uid,enabled=not m.officer})
                end)
                priority(b)
                -- One press gives the next rank name: a word, no rights.
                if not m.officer and #mine.ranks>0 then
                    local tw=math.min(sw*.2,72)
                    pos-=tw+4
                    local at=m.title and table.find(mine.ranks,m.title) or 0
                    button(row,"Rank_"..m.uid,m.title or "Set rank",pos,top,tw,tap,m.title and "cool" or "normal",function()
                        api.send("rank",{op="set",uid=m.uid,name=mine.ranks[at+1]})
                    end)
                end
                pos-=5
            end
            local startX=size+14
            local live=Page.lastSeen(m,workspace:GetServerTimeNow())
            if sw<298 then
                text(row,"Player",m.name,startX,0,pos-startX,pitch*.54,10.5,ivory)
                local clock=text(row,"Presence",role.." / "..live,startX,pitch*.46,pos-startX,pitch*.5,9,col)
                if not m.online and m.lastSeen then table.insert(clocks,{clock,m,role.." / "}) end
            else
                local roleW=math.min(71,math.max(54,sw*.158))
                if m.leader and managed then pos=sw-5-math.min(sw*.184,57)-math.min(sw*.245,84)-9 end
                text(row,"Player",m.name,startX,1,pos-startX-roleW-3,pitch-3,10.5,ivory)
                text(row,"Role",role,pos-roleW,0,roleW,pitch*.55,9.5,col)
                UI.round(K.R(row,pos-roleW+1,pitch*.66,3,3,m.online and UI.color.good or UI.color.faint),UDim.new(.5,0))
                local clock=text(row,"Presence",live,pos-roleW+7,pitch*.45,roleW-7,pitch*.53,8.5,m.online and mint or muted)
                if not m.online and m.lastSeen then table.insert(clocks,{clock,m,""}) end
                if m.leader and managed then
                    text(row,"Captain",mine.reign and "On the throne" or "You",pos+4,0,sw-pos-11,pitch-2,9,gold,right)
                end
            end
        end
        if #clocks>0 then
            local function tickClock()
                if not body.Parent then return end
                local now=workspace:GetServerTimeNow()
                for _,entry in clocks do
                    entry[1].Text=entry[3]..Page.lastSeen(entry[2],now)
                end
                task.delay(30,tickClock)
            end
            task.delay(30,tickClock)
        end
    end
    -- One line per player or faction, with its buttons on the right.
    local function rows(box,name,top,height,items,empty,pitch,paint)
        if #items==0 then
            text(box,"Empty",empty,8,top,box.Size.X.Offset/2-16,height,10,muted,center)
            return
        end
        local sf,sw=scroll(box,name,4,top+2,box.Size.X.Offset/2-8,height-5,pitch,#items,positions)
        for i,item in items do
            local row=K.R(sf,0,(i-1)*pitch,sw,pitch-3,wood)
            row:SetAttribute("Illuminated",true)
            UI.round(row,8)
            paint(row,item,sw,pitch-3)
        end
    end
    local function invitations(x,y,width,height)
        local box=card(p,"Invitations",x,y,width,height)
        caption(box,width,head,"faction","Invitations",tostring(#data.invites),28)
        rows(box,"InviteList",head,height-head,data.invites,"No invitation yet. Ask to join from Browse.",tap+10,function(row,item,sw,rh)
            row.Name="Invitation_"..item.id
            local bh=rh-6
            marks.banner(row,item,U(5,3),U(bh*2/3,bh))
            local ready=not support.id or support.id==item.id
            local bw=math.min(sw*.3,86)
            text(row,"Player",title(item),bh*.67+12,0,sw-bw-bh*.67-20,rh,11,ivory)
            local b=button(row,"Join_"..item.id,ready and "Join" or "After battle",sw-bw-4,(rh-tap)*.5,bw,tap,ready and "brass" or "normal",ready and function() api.send("accept",item.id) end or nil)
            if ready then priority(b) end
        end)
    end
    local function directory(x,y,width,height)
        local all=data.directory or {}
        local box=card(p,"Directory",x,y,width,height)
        local searchW=math.min(150,width*.42)
        caption(box,width,tap+5,"map","Factions")
        local list=K.box(box,0,tap+5,width,height-tap-5)
        list.Name="Results"
        local pitch=math.max(tap+13,compact and 32 or 40)
        local function show(query)
            list:ClearAllChildren()
            local found={}
            for _,f in all do
                if query=="" or (f.name.." "..f.tag):lower():find(query,1,true) then found[#found+1]=f end
            end
            rows(list,"FactionRows",0,height-tap-5,found,query=="" and "No faction yet. Be the first!" or "No faction with that name.",pitch,function(row,f,sw,rh)
                row.Name="Faction_"..f.id
                local bh=rh-6
                marks.banner(row,f,U(6,3),U(bh*2/3,bh))
                local left=bh*.67+14
                local own=mine and mine.id==f.id
                local bw=math.min(sw*.27,88)
                local room=sw-left-bw-12
                text(row,"Title",title(f),left,2,room,rh*.5,11.5,ivory)
                local about=f.members..(f.members==1 and " member" or " members").."  ·  "..f.here.." here"
                if f.reign then about="Holds the throne  ·  "..about
                elseif f.hours>0 and sw>300 then about..="  ·  "..f.hours.." h of reign" end
                text(row,"About",about,left,rh*.5,room,rh*.42,9,f.reign and ivory or muted)
                local label,kind,action="Invite only","normal",nil
                if own then label="Your faction"
                elseif mine then label=f.mode=="open" and "Open" or f.mode=="ask" and "On request" or label
                elseif support.id and support.id~=f.id then label="After battle"
                elseif f.invited then label,kind,action="Join","brass",function() api.send("accept",f.id) end
                elseif f.mode=="open" then label,kind,action="Join","brass",function() api.send("joinFaction",f.id) end
                elseif f.asked then label="Asked"
                elseif f.mode=="ask" then
                    if f.staff then label,kind,action="Ask to join","brass",function() api.send("joinFaction",f.id) end
                    else label="No officer here" end
                end
                if kind=="normal" then
                    text(row,"State",label,sw-bw-6,0,bw,rh,9.5,muted,right)
                else
                    priority(button(row,"Join_"..f.id,label,sw-bw-5,(rh-tap)*.5,bw,tap,kind,action,10))
                end
            end)
        end
        local seek=api.field(box,width-searchW-4,3,searchW,tap,positions.seek or "","Search",24,function(t)
            positions.seek=t
            show(t:lower())
        end)
        seek.Name="FactionSearch"
        show((positions.seek or ""):lower())
    end
    -- Who may come in, who asks, and who is free in this castle.
    local modes={{"open","Open","Anyone can join at once."},{"ask","On request","Players ask, you or an officer answer."},
        {"closed","Invite only","Only invited players can join."}}
    local function recruit(x,y,width,height)
        local top=head+tap+(compact and 6 or 22)
        local box=card(p,"JoinMode",x,y,width,top)
        caption(box,width,head,"faction","Who can join")
        local each=(width-16)/3
        for i,m in modes do
            local on=mine.mode==m[1]
            button(box,"Mode_"..m[1],m[2],5+(i-1)*(each+3),head+3,each,tap,on and "brass" or "normal",
                mine.leader and function() if not on then api.send("joinMode",m[1]) end end or nil,10)
            if on and not compact then text(box,"ModeHint",m[3],8,head+tap+4,width-16,16,9,muted) end
        end
        local ly=y+top+gap
        local lh=height-top-gap
        local stacked=width<330
        local cw=stacked and width or (width-gap)*.5
        local ch=stacked and (lh-gap)*.5 or lh
        local asks=card(p,"Requests",x,ly,cw,ch)
        caption(asks,cw,head,"talk","Requests",tostring(#data.requests),28)
        rows(asks,"RequestList",head,ch-head,data.requests,"Nobody is asking to join.",tap+7,function(row,item,sw,rh)
            local bw=math.min(sw*.27,62)
            text(row,"Player",item.name,8,0,sw-bw*2-18,rh,10.5,ivory)
            priority(button(row,"Accept_"..item.uid,"Accept",sw-bw*2-8,(rh-tap)*.5,bw,tap,"brass",function() api.send("answer",{uid=item.uid,enabled=true}) end))
            button(row,"Decline_"..item.uid,"Decline",sw-bw-4,(rh-tap)*.5,bw,tap,"warn",function() api.send("answer",{uid=item.uid,enabled=false}) end)
        end)
        local ix,iy=stacked and x or x+cw+gap,stacked and ly+ch+gap or ly
        local free2=card(p,"Invitations",ix,iy,cw,ch)
        caption(free2,cw,head,"friends","Players without a faction",tostring(#data.present),28)
        rows(free2,"InviteList",head,ch-head,data.present,"No free players in this server.",tap+7,function(row,item,sw,rh)
            local bw=math.min(sw*.34,74)
            text(row,"Player",item.name,8,0,sw-bw-14,rh,10.5,ivory)
            priority(button(row,"Invite_"..item.uid,"Invite",sw-bw-4,(rh-tap)*.5,bw,tap,"brass",function() api.send("invite",item.uid) end))
        end)
    end
    local function banner(x,y,width,height)
        local state=api.design
        local foot=tap+6
        local box=card(p,"Identity",x,y,width,height)
        picker.draw(K.box(box,5,5,width-10,height-foot-8),c,width-10,height-foot-8,state,data,api.preview,api.changed)
        priority(button(box,"SaveBanner","Save banner",width*.5,height-tap-4,width*.5-5,tap,"brass",function() api.send("banner",state) end,11))
        button(box,"ResetBanner","Undo changes",5,height-tap-4,width*.5-9,tap,"normal",api.reset,10)
    end
    local function create(x,y,width,height)
        local box=card(p,"Identity",x,y,width,height)
        if support.id or not api.founder then
            local mid=height*.5
            V.draw(box,"faction",(width-34)*.5,mid-46,34,gold)
            text(box,"Cost",support.id and "You can create a faction after this battle." or "Unlock Founder to raise your own banner.  "..data.cost.." crowns",8,mid-4,width-16,18,11,ivory,center)
            if not support.id then
                local bw=math.min(230,width-16)
                priority(button(box,"FounderUpgrades","Unlock Founder in Upgrades",(width-bw)*.5,mid+20,bw,tap,"brass",api.unlock,10.5))
            end
            return
        end
        local state=api.design
        local tagW=math.min(90,width*.26)
        api.field(box,5,5,width-tagW-14,tap,state.name,"Faction name",24,function(t) state.name=t api.changed() end)
        api.field(box,width-tagW-5,5,tagW,tap,state.tag,"Tag",4,function(t) state.tag=t:upper() api.changed() end)
        local top=tap+10
        local pickH=height-top-tap-8
        picker.draw(K.box(box,5,top,width-10,pickH),c,width-10,pickH,state,data,api.preview,api.changed)
        local btn,l=button(box,"FoundFaction",api.cost,5,height-tap-4,width-10,tap,api.buy and "brass" or "normal",api.buy,11)
        if api.buy then priority(btn) end
        api.costLabel(l)
    end
    local function settings(x,y,width,height)
        local box=card(p,"Settings",x,y,width,height)
        local heirs={}
        for _,m in mine.members do if m.officer then heirs[#heirs+1]=m end end
        local line=tap+6
        local total=line+12+(mine.leader and line*3+head*2+34+math.max(1,#heirs)*line+#mine.ranks*line or 0)
        local sf,sw=scroll(box,"SettingsList",6,6,width-12,height-12,total,1,positions)
        local at=0
        if mine.leader then
            local action=math.min(sw*.28,92)
            local name=api.field(sf,1,at,sw-action-8,tap,positions.rename or mine.name,"Name",24,function(t) positions.rename=t end)
            button(sf,"RenameFaction","Rename",sw-action-1,at,action,tap,"normal",function() api.send("renameFaction",name.Text) end)
            at+=line
            local tag=api.field(sf,1,at,sw-action-8,tap,positions.retag or mine.tag,"Tag",4,function(t) positions.retag=t:upper() end)
            button(sf,"ChangeTag","Set tag",sw-action-1,at,action,tap,"normal",function() api.send("changeFactionTag",tag.Text:upper()) end)
            at+=line+4
            text(sf,"Ranks","Rank names  ·  "..#mine.ranks.." / "..mine.maxRanks,3,at,sw-6,head-4,11,ivory)
            at+=head
            if #mine.ranks<mine.maxRanks then
                local rank=api.field(sf,1,at,sw-action-8,tap,positions.newRank or "","New rank name",16,function(t) positions.newRank=t end)
                button(sf,"AddRank","Add rank",sw-action-1,at,action,tap,"brass",function()
                    positions.newRank=nil
                    api.send("rank",{op="add",name=rank.Text})
                end)
            else text(sf,"RanksFull","Remove a rank to add another one.",3,at,sw-6,line-4,9.5,muted) end
            at+=line
            for i,rank in mine.ranks do
                local used=0
                for _,m in mine.members do if m.title==rank then used+=1 end end
                text(sf,"RankName",rank.."   ·   "..used..(used==1 and " member" or " members"),3,at,sw-action-14,tap,10.5,ivory)
                button(sf,"RemoveRank_"..i,"Remove",sw-action-1,at,action,tap,"warn",function() api.send("rank",{op="remove",name=rank}) end)
                at+=line
            end
            at+=10
            text(sf,"Heir","Hand over the faction",3,at,sw-6,head-4,11,ivory)
            at+=head
            if #heirs==0 then
                text(sf,"NoHeir","Make a member an officer first. An officer can become the leader.",3,at,sw-6,line-4,9.5,muted)
                at+=line
            end
            for _,m in heirs do
                local armed=positions.heir==m.uid
                text(sf,"Player",m.name,3,at,sw-action-50,tap,10.5,ivory)
                button(sf,"Transfer_"..m.uid,armed and "Confirm" or "Make leader",sw-action-1,at,action,tap,armed and "stop" or "normal",function()
                    if armed then positions.heir=nil api.send("transfer",m.uid)
                    else positions.heir=m.uid api.redraw() end
                end)
                at+=line
            end
            at+=10
        end
        local bw=math.min(sw-2,190)
        priority(button(sf,"LeaveFaction",api.leaving and "Confirm leave" or "Leave faction",1,at,bw,tap,api.leaving and "stop" or "warn",api.leave,10.5))
    end

    local tabs
    if mine then
        tabs={{"members","Members",roster}}
        if mine.canInvite then tabs[#tabs+1]={"recruit",#data.requests>0 and "Recruit  "..#data.requests or "Recruit",recruit} end
        if mine.leader then tabs[#tabs+1]={"banner","Banner",banner} end
        tabs[#tabs+1]={"browse","Factions",directory}
        tabs[#tabs+1]={"settings","Settings",settings}
    else
        tabs={{"browse","Browse",directory},{"invites",#data.invites>0 and "Invitations  "..#data.invites or "Invitations",invitations},{"create","Create",create}}
    end
    local open=tabs[1]
    for _,t in tabs do if positions.tab==t[1] then open=t end end
    local each=(w-(#tabs-1)*3)/#tabs
    for i,t in tabs do
        button(ledger,"Tab_"..t[1],t[2],(i-1)*(each+3),hero+gap,each,bar,t==open and "brass" or "normal",function()
            if t==open then return end
            positions.tab,positions.heir=t[1],nil
            api.redraw()
        end,10.5)
    end
    if free<(compact and 110 or 130) then
        p=scroll(p,"FactionSections",0,start,w,free,150,1,positions)
        start,free,w=0,150,w-5
    end
    open[3](0,start,w,free)
    return entry
end
return table.freeze(Page)
