-- Crown Road • The whole track remains scrollable while auto rolls arrive.
local RP=script.Parent
local A=require(RP.RPAlbumUI)
local Items=require(RP.RPItems)
local Tree=require(RP.RPRollTree)
local Pass=require(RP.RPSeasonPass)
local hex=Color3.fromHex
local Panel={}
local function prize(row)
    if row.kind=="potion" then
        local drink=Tree.drinks[row.drink]
        return drink.name,"×"..row.count,hex(drink.colour):Lerp(A.white,.35)
    end
    return A.short(row.name),Items.quality[row.tier],A.rarity(row)
end
local function rewardArt(p,row,x,y,side,icon)
    if row.kind=="item" then
        icon(p,x,y,side,side,Items.byId[row.id],tostring(row.tier*3))
    else
        local key=row.kind=="divine" and "divine" or Tree.drinks[row.drink].icon
        local size=math.min(side*.5,26)
        A.art(p,key,x+(side-size)*.5,y+(side-size)*.5,size,row.kind=="potion" and hex(Tree.drinks[row.drink].colour):Lerp(A.white,.25) or A.gold)
    end
end

function Panel.draw(p,c,profile,icon,redeem)
    local w,h=c.w,c.h
    local compact=h<210
    local head=compact and 40 or 48
    local foot=compact and 17 or 22
    local gap=compact and 4 or 6
    local wide=w>=496 and h>=235
    local rail=wide and math.min(172,math.floor(w*.265)) or 0
    local tracks=wide and w-rail-gap or w
    local cols=math.clamp(math.floor((tracks-5+gap)/(84+gap)),3,6)
    local cardW=(tracks-5+gap)/cols-gap
    local cardH=compact and 82 or c.mobile and 95 or 101
    local pitch=cardH+gap
    local view=A.frame(p,"CrownRoad",c.x,c.y,w,h)
    local top=A.frame(view,"Progress",0,0,w,head,A.panel)
    local emblem=w>=394 and math.floor(head*.5) or 0
    if emblem>0 then A.art(top,"season",10,(head-emblem)*.5,emblem,A.gold) end
    local start=emblem>0 and emblem+20 or 8
    local btnW=math.min(w*.32,140)
    local span=w-start-btnW-16
    local title=A.text(top,"",start,2,span*.57,head*.48,14,A.gold,A.left)
    title.Name="Level"
    local days=A.text(top,"",start+span*.57,3,span*.43,head*.46,10,A.faint,A.right)
    local round=require(RP.RPRobloxUI).round
    local bar=round(A.frame(top,"Gauge",start,head*.66,span*.5,3,hex("363841")),UDim.new(.5,0))
    local fill=round(A.frame(bar,"Earned",0,0,0,3,A.gold),UDim.new(.5,0))
    local points=A.text(top,"",start+span*.5,head*.45,span*.5,head*.45,10,A.white,A.right)
    local status=A.text(view,"",1,h-foot,w-2,foot,10.5,A.faint)
    status.Name="RewardDetails"
    local busy=false
    local sync
    local function claim(last)
        if busy or not view.Parent then return end
        local track,claimed,earned=Pass.available(profile.season)
        if not track or earned<=claimed then return end
        if last and (track~=profile.season or last>earned or last<=claimed) then return end
        busy=true
        status.Text="Claiming…"
        local result,current=redeem({season=track.id,first=claimed+1,last=last or earned})
        busy=false
        if not view.Parent then return end
        sync(current or profile,true)
        status.TextColor3=result.ok and A.mint or A.red
        status.Text=result.msg or (result.ok and "Claimed" or "Try again")
    end
    local cta,label=A.seal(top,"ClaimSeason",w-btnW-5,4,btnW,head-8,"",A.green,function() claim() end)
    local canvas=math.ceil(Pass.levels/cols)*pitch-gap
    local sf=A.scroll(view,"SeasonRewards",0,head+gap,tracks,h-head-gap-foot,canvas)
    local cards={}
    local function show(row)
        local title,extra=prize(row)
        status.TextColor3=A.white
        if row.kind=="divine" then
            status.Text="1 random Divine  ·  1 in "..#Pass.divine.." each"
        elseif row.kind=="potion" then
            status.Text=row.name.." "..extra.."  ·  "..string.format(Tree.drinks[row.drink].effect,Tree.drinks[row.drink].percent).." for 10 min"
        else
            status.Text=row.name.."  ·  "..extra
        end
    end
    local function jump(i)
        A.go(sf,math.floor((math.clamp(i,1,Pass.levels)-1)/cols)*pitch,c.pixels)
    end
    for i,row in Pass.list do
        local x=(i-1)%cols*(cardW+gap)
        local y=math.floor((i-1)/cols)*pitch
        local title,extra,tint=prize(row)
        local b=A.button(sf,"Level_"..i,x,y,cardW,cardH,A.panel,function()
            local s=profile.season
            if s and not s.pending and i>(s.claimed or 0) and i<=Pass.progress(s) then
                claim(i)
            else
                show(row)
            end
        end)
        b.MouseEnter:Connect(function() if not busy then show(row) end end)
        b.SelectionGained:Connect(function() if not busy then show(row) end end)
        local strip=round(A.frame(b,"Trim",cardW*.5-9,cardH-2.5,18,1,tint),2)
        strip.Visible=false -- the words below already carry the colour
        local rank=A.text(b,tostring(i),5,3,24,14,10.5,A.faint,A.left)
        local badge=A.text(b,"",cardW-27,3,21,14,12,A.mint,A.right)
        local side=math.min(cardW-9,cardH-42)
        rewardArt(b,row,(cardW-side)/2,14,side,icon)
        A.text(b,title,4,cardH-28,cardW-8,14,10.4,A.white)
        A.text(b,extra,4,cardH-15,cardW-8,12,9.5,tint)
        cards[i]={button=b,rank=rank,state=badge,strip=strip}
    end
    if wide then
        local high=h-head-gap-foot
        local side=A.button(view,"FinalPrize",w-rail,head+gap,rail,high,A.panel,function()
            jump(Pass.levels)
            show(Pass.list[Pass.levels])
        end)
        A.text(side,"Level 50",6,8,rail-12,16,13,A.gold)
        A.text(side,"Random Divine",4,24,rail-8,15,11,A.faint)
        local big=math.min(rail*.3,high*.24,40)
        local small=math.min((rail-6)/#Pass.divine,high*.19)
        local middle=(high-35-small+36)*.5
        A.art(side,"divine",(rail-big)*.5,middle-big*.5,big,A.gold)
        for i,id in Pass.divine do
            local x=(rail-#Pass.divine*small)/2+(i-1)*small
            icon(side,x,high-27-small,small,small,Items.byId[id],"24")
        end
        A.text(side,"1 in "..#Pass.divine.." each",6,high-23,rail-12,17,10,A.gold)
    end

    local seenId,seenLevel,seenClaim,prior
    sync=function(fresh,force)
        if not view.Parent then return end
        profile=fresh
        local s=profile.season or {}
        local level,n,goal=Pass.progress(s)
        local t=math.floor(workspace:GetServerTimeNow()/86400)
        local daysLeft=Pass.days-t%Pass.days
        days.Text=daysLeft..(daysLeft==1 and " day left" or " days left")
        points.Text=level==Pass.levels and "Complete" or (n.." / "..goal.." rolls")
        fill.Size=UDim2.fromScale(n/goal,1)
        local track,claimed,earned=Pass.available(s)
        local pending=track~=s
        if not force and seenId==s.id and seenLevel==level and seenClaim==s.claimed and prior==pending then return end
        title.Text="Level "..level.." / "..Pass.levels
        local has=earned>claimed
        cta.Interactable=has
        cta.BackgroundColor3=has and A.main or hex("27292F")
        label.TextColor3=has and A.white or A.faint
        label.Text=has and ((pending and "Past ×" or "Claim ×")..(earned-claimed)) or "Collected"
        if not has and level<Pass.levels then label.Text="Next  ·  "..(level+1) end
        for i,card in cards do
            local done=i<=(s.claimed or 0)
            local ready=not done and i<=level
            card.button.BackgroundColor3=ready and hex("27292F") or A.panel
            card.rank.TextColor3=ready and A.gold or done and A.mint or A.faint
            card.state.Text=done and "✓" or ready and "+" or ""
            card.state.TextColor3=ready and A.gold or A.mint
            card.strip.BackgroundTransparency=done and .67 or 0
        end
        if not seenLevel or seenId~=s.id then
            jump(math.min(level,s.claimed or 0)+1)
            status.Text=pending and "Unclaimed rewards from a past season" or "Level 50  ·  Random Divine"
        end
        seenId,seenLevel,seenClaim,prior=s.id,level,s.claimed,pending
    end
    sync(profile,true)
    return sync
end
return table.freeze(Panel)