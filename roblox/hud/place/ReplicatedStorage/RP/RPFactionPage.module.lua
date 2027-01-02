-- Faction ledger. Requests, confirmation state and navigation stay in RPHud.
-- Panels own independent lists so a long roster never pushes a control off screen.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local V=require(RP.RPVector)
local marks=require(RP.RPBoards)
local picker=require(RP.RPBannerPicker)
local heraldry=require(RP.RPHeraldry)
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
    local portrait=w<393 or (h>w*1.16 and w<510)
    local compact=h<270
    local gap=compact and 4 or 6
    local tap=touch and math.clamp(math.ceil((compact and 30 or 34)/c.pixels),22,35) or 20
    local head=compact and 18 or touch and 22 or 21
    local hero=math.max(compact and 32 or 43,tap+8)
    local start=hero+gap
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
    local leave
    if mine then
        for _,m in mine.members do if m.online then present+=1 end end
        marks.banner(K.box(header,7,3,side+2,hero-6),mine,U(1,1),U(side,hero-8))
        summary=title(mine)
        local rank=mine.leader and (mine.reign and "King" or "Leader") or mine.officer and "Officer" or "Member"
        subtitle=rank.."  /  "..(mine.reign and "Holds the throne" or mine.hours.." h of reign")
        local bw=math.min(103,w*.235)
        leave=button(header,"LeaveFaction",api.leaving and "Confirm leave" or (touch and w<400 and "Leave" or "Leave faction"),w-bw-6,(hero-tap)*.5,bw,tap,api.leaving and "stop" or "warn",api.leave,9.5)
        local stop=w-bw-12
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
        text(header,"MyRank",support.id and ("Helping ["..support.tag.."] until battle ends") or "Join by invitation or fly your own banner.",x,hero*.5,w-x-8,hero*.44,10,gold)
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
            local role=m.leader and (mine.reign and "King" or "Leader") or m.officer and "Officer" or "Member"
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
    local function invites(x,y,width,height)
        local rows=mine and data.present or data.invites
        local n=#rows
        local box=card(p,"Invitations",x,y,width,height)
        caption(box,width,head,"faction",mine and "Invite players" or "Invitations",tostring(n),28)
        if n==0 then
            text(box,"Empty",mine and "No free players in this server" or "No pending invitations",6,head,width-12,height-head,10,muted,center)
            return
        end
        local pitch=tap+(compact and 3 or 5)
        local sf,sw=scroll(box,"InviteList",3,head+1,width-6,height-head-3,pitch,n,positions)
        for i,item in rows do
            local y0=(i-1)*pitch
            local ready=mine or not support.id or support.id==item.id
            local bw=math.min(sw*.36,86)
            local who=mine and item.name or title(item)
            text(sf,"Player",who,4,y0,sw-bw-11,pitch-1,10.5,ivory)
            local action=if ready then function() api.send(mine and "invite" or "accept",mine and item.uid or item.id) end else nil
            local b=button(sf,mine and "Invite_"..item.uid or "Join_"..item.id,not ready and "After battle" or mine and "Invite" or "Join",sw-bw-2,y0+2,bw,tap,ready and "brass" or "normal",action)
            if ready then priority(b) end
        end
    end

    local function identity(x,y,width,height)
        local box=card(p,"Identity",x,y,width,height)
        local state=api.design
        local dest=mine and (touch and "Identity" or "Name and banner") or "Create faction"
        local titleH=math.max(head,tap+4)
        local actionW=math.min(width*.38,84)
        if not mine and (support.id or not api.founder) then
            caption(box,width,head,"faction",dest)
            local target=math.min(height-head-tap-30,width*.3,34)
            if target>20 then V.draw(box,"faction",(width-target)*.5,head+(height-head-tap-23-target)*.5,target,gold) end
            if support.id then
                text(box,"Locked","Create after battle",5,height-tap-18,width-10,tap,11,muted,center)
            else
                text(box,"Cost",data.cost.." crowns",6,height-tap-26,width-12,18,11,gold,center)
                priority(button(box,"FounderUpgrades","Unlock Founder  /  Upgrades",5,height-tap-5,width-10,tap,"brass",api.unlock,10))
            end
            return
        end
        local bottom=not mine and tap+5 or 0
        local need=mine and 2 or 1
        local base=need*(tap+3)
        local room=height-titleH-6-bottom
        local expand=touch and (room-base)*c.pixels<260
        local total=math.max(room,base+(expand and tap+7 or 112))
        local body,bw=scroll(box,"IdentityFields",4,titleH+3,width-8,room,total,1,positions)
        caption(box,width,titleH,"faction",dest,nil,(mine and not expand) and actionW+4 or 0)
        if mine then
            if not expand then
                local save=button(box,"SaveBanner",touch and "Save" or "Save banner",width-actionW-3,2,actionW,tap,"brass",function() api.send("banner",state) end)
                priority(save)
            end
            local action=math.min(bw*.36,72)
            local name=api.field(body,1,0,bw-action-6,tap,positions.rename or mine.name,"Name",24,function(t) positions.rename=t end)
            button(body,"RenameFaction","Rename",bw-action-1,0,action,tap,"normal",function() api.send("renameFaction",name.Text) end)
            local tag=api.field(body,1,tap+3,bw-action-6,tap,positions.retag or mine.tag,"Tag",4,function(t) positions.retag=t:upper() end)
            button(body,"ChangeTag","Set tag",bw-action-1,tap+3,action,tap,"normal",function() api.send("changeFactionTag",tag.Text:upper()) end)
        else
            local tagW=math.min(74,bw*.30)
            api.field(body,1,0,bw-tagW-5,tap,state.name,"Faction name",24,function(t) state.name=t api.changed() end)
            api.field(body,bw-tagW,0,tagW-1,tap,state.tag,"Tag",4,function(t) state.tag=t:upper() api.changed() end)
            local btn,l=button(box,"FoundFaction",api.cost,5,height-tap-4,width-10,tap,api.buy and "brass" or "normal",api.buy)
            if api.buy then priority(btn) end
            api.costLabel(l)
        end
        -- The picker previews the draft only. Server data drives the large
        -- banner until the save succeeds.
        local pickH=total-base
        local host=K.box(body,0,base,bw,pickH)
        if not expand then
            picker.draw(host,c,bw,pickH,state,data,api.preview,api.changed)
            return
        end

        -- On narrow screens give the colour rows the full safe width.
        -- Keep the live faction and the creation form intact until Apply.
        local open
        local function summary()
            local old=open:FindFirstChild("Insignia")
            if old then old:Destroy() end
            local fh=math.min(pickH-12,bw*.30,92)
            local emblem=marks.banner(open,state,U(7,(pickH-4-fh)*.5),U(fh*2/3,fh))
            emblem.Name="Insignia"
            local label=open.Label
            local roomy=pickH>=59
            local rightSpace=roomy and fh or 6
            local start=fh*.72+9
            local area=bw-start-rightSpace-8
            label.Position=U(start,roomy and pickH*.17 or 0)
            label.Size=U(area,roomy and pickH*.34 or pickH-5)
            label.Text="Choose banner"
            if roomy then
                local info=open:FindFirstChild("CurrentDyes")
                if info then info:Destroy() end
                info=K.box(open,0,0,bw-2,pickH-4)
                info.Name="CurrentDyes"
                text(info,"Combination",heraldry.names[state.pat] or "",start,pickH*.50,area,pickH*.28,9,gold,center)
                if api.preview then api.preview(info,bw-fh-5,(pickH-4-fh)*.5,fh,fh,state.c1,state.c2,state.pat) end
            end
        end
        local function browse()
            if not ledger.Visible then return end
            local draft=table.clone(state)
            local vw,vh=c.w-2,c.h-1
            local view=card(root,"BannerChoices",1,0,vw,vh)
            local foot=math.max(tap,math.ceil(40/c.pixels))
            local split=math.floor((vw-16)*.36)
            local gs=game:GetService("GuiService")
            local pad=gs.SelectedObject==open
            local function done(apply)
                if not view.Parent then return end
                view:Destroy()
                ledger.Visible=true
                if pad and open.Parent then gs.SelectedObject=open end
                if apply then
                    state.c1,state.c2,state.pat=draft.c1,draft.c2,draft.pat
                    api.changed()
                    summary()
                    if mine then api.send("banner",state) end
                end
            end
            picker.draw(K.box(view,5,4,vw-10,vh-foot-13),c,vw-10,vh-foot-13,draft,data,api.preview,function() end)
            local cancel=button(view,"CancelBanner","Cancel",5,vh-foot-4,split,foot,"normal",function() done(false) end,11)
            button(view,mine and "SaveBanner" or "UseBanner",mine and "Save banner" or "Use banner",split+11,vh-foot-4,vw-split-16,foot,
                "brass",function() done(true) end,11)
            ledger.Visible=false
            if pad then gs.SelectedObject=cancel end
        end
        open=button(host,"ChooseBanner","",1,2,bw-2,pickH-4,"normal",browse,11)
        priority(open)
        summary()
    end
    local edit=not mine or mine.leader
    local inviting=not mine or mine.canInvite
    -- The public standings live in the rankings. Give their old space to
    -- predefined banners or to the roster for other members.
    if portrait then
        local inviteH=inviting and (head+(tap+5)*2+5) or 0
        local rosterH=mine and (head+math.max(3,math.min(5,#mine.members))*(tap+5)+4) or 0
        local editH=edit and math.max(210,head+2*tap+145) or 0
        local sections=(mine and 1 or 0)+(inviting and 1 or 0)+(edit and 1 or 0)
        local wanted=rosterH+inviteH+editH+math.max(0,sections-1)*gap
        if wanted>free then
            p=scroll(p,"FactionSections",0,start,w,free,wanted,1,positions)
            w-=5 start=0
        elseif edit then editH+=free-wanted
        else rosterH+=free-wanted end
        if mine then roster(0,start,w,rosterH) start+=rosterH+gap end
        if inviting then invites(0,start,w,inviteH) start+=inviteH+gap end
        if edit then identity(0,start,w,editH) end
    else
        local need=head+tap+6
        if inviting and mine then need+=head+tap+6+gap end
        if edit then need=math.max(need,head+2*tap+65) end
        if free<need then
            p=scroll(p,"FactionSections",0,start,w,free,need,1,positions)
            start,free,w=0,need,w-5
        end
        local rw=edit and math.max(187,math.floor(w*(mine and .46 or .53))) or 0
        local lw=edit and w-rw-gap or w
        if mine then
            local inviteH=inviting and math.max(head+tap+6,math.min(100,math.floor(free*.29))) or 0
            local rosterH=inviting and free-inviteH-gap or free
            roster(0,start,lw,rosterH)
            if inviting then invites(0,start+rosterH+gap,lw,inviteH) end
        else
            invites(0,start,lw,free)
        end
        if edit then identity(lw+gap,start,rw,free) end
    end
    return entry
end
return table.freeze(Page)