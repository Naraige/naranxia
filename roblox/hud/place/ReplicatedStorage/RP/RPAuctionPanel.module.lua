-- The shell owns safe areas, font preferences, input focus and dismissal.
-- A confirmation always describes a snapshot of ONE mercantile operation.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Items=require(RP.RPItems)
local Money=require(RP.RPRollTree).money
local u,hex=K.U2,Color3.fromHex
local cream,gold,muted,green=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1"),hex("9CE6C1")
local Panel={}
local function caption(root,x,y,w,h,str,tint,size,align)
    local l=Instance.new("TextLabel")
    l.Position,l.Size=u(x,y),u(w,h)
    l.BackgroundTransparency=1
    l.Text,l.TextColor3,l.TextScaled=str,tint,true
    l.FontFace=K.BODYB
    l.TextXAlignment=align or Enum.TextXAlignment.Left
    local max=Instance.new("UITextSizeConstraint")
    max.MaxTextSize,max.MinTextSize=math.ceil(size*2),8
    max.Parent=l
    l.Parent=root
    return l
end
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function btn(p,name,x,y,w,h,label,fn,selected)
    local b=K.bevelBtn(p,x,y,w,h,label,selected and "gold" or "dark",fn,{sc=.66})
    b.Name=name
    return b
end
local function surface(p,x,y,w,h,col)
    local pane=K.R(p,x,y,w,h,col)
    Instance.new("UICorner",pane).CornerRadius=UDim.new(0,7)
    return pane
end
local function remaining(row)
    if row.unindexed then return "Sync pending" end
    if row.state=="sold" then return "Sold" end
    local t=row.expires-os.time()
    if t<=0 or row.state=="expired" then return "Expired" end
    return (t>=3600 and math.floor(t/3600).."h "..math.floor(t%3600/60).."m"
        or math.max(1,math.ceil(t/60)).."m").." left"
end
local function gear(profile)
    local rows={}
    local saved=profile.settings or {}
    for id in profile.inv or {} do
        local it=Items.byId[id]
        if not it or not it.uv or Items.saleLocked(profile,id) then continue end
        for code in (profile.stacks or {})[id] or {base=1} do
            local row={id=id,code=code}
            if Items.validRank(it,code) and Items.free(profile,row) and not (saved.favorites or {})[id..":"..code] then
                row.rev=profile.rollState and profile.rollState.rolls.removals or 0
                table.insert(rows,row)
            end
        end
    end
    table.sort(rows,function(a,b)
        local i,j=Items.byId[a.id],Items.byId[b.id]
        if i.tier~=j.tier then return i.tier>j.tier end
        if i.name~=j.name then return i.name<j.name end
        return a.code<b.code
    end)
    return rows
end

function Panel.price(input)
    if type(input)~="string" or #input>132 then return nil end
    local digits=input:gsub(" ","")
    if #digits>96 then return nil end
    local n=Money.parse(digits)
    if n and n~=0 then return Money.digits(n) end
end

local function review(p,c,s,profile,icon,send,paint)
    local r=s.selected
    local item=Items.byId[r.id]
    local x,y,w,h=c.x,c.y,c.w,c.h
    local tab=s.tab
    local posting=tab=="sell"
    local buying=tab=="browse"
    local sold=r.state=="sold"
    local entry=posting and not s.review
    local op=posting and "post" or buying and "buy" or sold and "collect" or "withdraw"
    local amount=posting and Money.parse(s.review or "") or r.price
    local price=amount and Money.format(amount) or ""
    local bar=math.clamp(math.floor(h*.20),27,37)
    local info=math.min(88,math.floor((h-bar)*.48))
    local color=hex(Items.tint[item.tier])
    surface(p,x,y,w,info,hex("363841"))
    icon(p,x+3,y+3,info-6,info-6,item,r.code)
    local left=x+info+6
    caption(p,left,y+info*.09,w-info-16,info*.45,item.name,cream,20)
    local detail=Items.quality[item.tier].."  /  "..(posting and "48 hours" or buying and "@"..r.seller or remaining(r))
    caption(p,left,y+info*.54,w-info-16,info*.34,detail,color,14)
    local top=y+info+3
    local bottom=y+h-bar-2
    local room=bottom-top-4
    local box
    if entry then
        local amountH=math.min(38,math.floor(room*.57))
        caption(p,x,top,w,room-amountH,"Price in crowns  ·  No listing fee",muted,14,center)
        box=Instance.new("TextBox")
        box.Name="ListingPrice"
        box.Position,box.Size=u(x,top+room-amountH),u(w,amountH)
        box.Text,box.PlaceholderText=s.input or "","Enter a whole number"
        box.FontFace=K.BODYB
        box.ClearTextOnFocus=false
        box.TextScaled=true
        box.TextColor3,box.BackgroundColor3=gold,hex("121215")
        box.BorderSizePixel=0
        box.Selectable=true
        Instance.new("UITextSizeConstraint",box).MaxTextSize=36
        Instance.new("UICorner",box).CornerRadius=UDim.new(0,8)
        box.Parent=p
        box:GetPropertyChangedSignal("Text"):Connect(function() s.input=box.Text end)
    else
        local message=posting and "One copy will leave your bag." or buying and "Balance  ·  "..Money.short(profile.crowns).." crowns"
            or sold and "Transfer proceeds to your purse." or "One copy will return to your bag."
        caption(p,x,top,w,room*.57,(op=="withdraw" and "Cancel listing  ·  " or "")..price.." crowns",gold,21,center)
        caption(p,x,top+room*.57,w,room*.43,message,muted,14,center)
    end
    local function back()
        if s.review then s.review=nil else s.selected=nil s.input=nil end
        paint()
    end
    s.back=back
    local half=math.floor((w-8)/2)
    btn(p,"AuctionBack",x,bottom,half,bar,"Back",back)
    local label=entry and "Review price" or posting and "List item" or buying and "Buy now" or sold and "Collect" or "Withdraw"
    btn(p,"AuctionConfirm",x+half+8,bottom,w-half-8,bar,label,function()
        if entry then
            local value=Panel.price(box.Text)
            if not value then paint("Enter a positive whole price.") return end
            s.review=value
            paint()
        elseif posting then
            send({op=op,id=r.id,code=r.code,rev=r.rev,price=s.review})
        elseif buying then
            send({op=op,key=r.key,id=r.id,code=r.code,price=Money.digits(r.price)})
        else send({op=op,key=r.key}) end
    end,true)
end

function Panel.mount(p,c,profile,s,icon,send,paint)
    local x,y,w,h=c.x,c.y,c.w,c.h
    s.back=nil
    if s.busy or not s.tab then
        caption(p,x,y,w,h,s.writing and "Checking your receipt..." or "Loading listings...",gold,17,center)
        return
    end
    if s.selected then review(p,c,s,profile,icon,send,paint) return end
    local tab=s.tab
    local browse,sell=tab=="browse",tab=="sell"
    local th=math.clamp(math.floor(h*.167),25,34)
    local gap=6
    local tw=math.floor((w-2*gap)/3)
    for i,link in {{"browse","Browse"},{"sell","Sell"},{"mine","My sales"}} do
        local id=link[1]
        local function go()
            s.page=1
            if id=="sell" then s.tab=id paint()
            else send({op=id}) end
        end
        btn(p,"Tab_"..id,x+(i-1)*(tw+gap),y,tw,th,link[2],go,id==tab)
    end

    local all=sell and gear(profile) or (s.data and s.data.rows or {})
    local rows={}
    for _,r in all do
        local it=Items.byId[r.id]
        if it and (not s.kind or (s.kind=="Armour")== (it.kind=="armour")) then table.insert(rows,r) end
    end
    local narrow=w<335
    local bar=math.min(th,30)
    local foot=y+h-bar-2
    local content=y+th+gap
    local available=foot-content-4
    local count=math.clamp(math.floor(available/(c.mobile and 41 or 46)),1,7)
    local height=math.min(60,math.floor(available/count))
    local pages=math.max(1,math.ceil(#rows/count))
    local page=math.clamp(s.page or 1,1,pages)
    s.page=page
    local function choose(r)
        if browse and r.mine then send({op="mine"}) return end
        s.selected=r
        s.input,s.review=nil,nil
        paint()
    end
    for i=1,count do
        local r=rows[(page-1)*count+i]
        if not r then break end
        local it=Items.byId[r.id]
        local tint=hex(Items.tint[it.tier])
        local rowH=height-4
        local bg=Instance.new("TextButton")
        bg.Position,bg.Size=u(x,content+(i-1)*height),u(w,rowH)
        bg.Name="AuctionRow"..i
        bg.BackgroundColor3=hex("27292F")
        bg.BorderSizePixel,bg.Text,bg.Selectable=0,"",true
        bg.Parent=p
        Instance.new("UICorner",bg).CornerRadius=UDim.new(0,7)
        Instance.new("UICorner",K.R(bg,2,6,1,rowH-12,tint)).CornerRadius=UDim.new(0,2)
        local edge=math.min(rowH-4,narrow and 39 or 51)
        icon(bg,5,(rowH-edge)/2,edge,edge,it,r.code)
        local left=edge+10
        local column=math.floor(w*(narrow and .345 or .34))
        local line=w-column-left-7
        local who=sell and (it.kind=="armour" and "Armour" or "Weapons") or browse and (r.mine and "Your listing" or "@"..r.seller) or remaining(r)
        caption(bg,left,1,line,rowH*.53,it.name,cream,13)
        caption(bg,left,rowH*.52,line,rowH*.42,Items.quality[it.tier].."  ·  "..who,tint,10.5)
        local price=sell and "Set price" or Money.short(r.price).." cr."
        local sub=sell and "48h" or browse and remaining(r) or (r.state=="sold" and "Collect" or "Withdraw")
        caption(bg,w-column,1,column-9,rowH*.53,price,gold,13,right)
        caption(bg,w-column,rowH*.52,column-9,rowH*.42,sub,r.state=="sold" and green or muted,10.5,right)
        bg.Activated:Connect(function() if bg.Parent then choose(r) end end)
    end
    if #rows==0 then
        local empty=s.error or (s.kind and "No matching equipment on this page."
            or sell and "No spare gear. Equipped, locked and favourite items stay in your bag."
            or browse and "No listings yet. Use Sell to list a piece of equipment."
            or "No active listings or proceeds to collect.")
        caption(p,x+7,content,w-14,available,empty,muted,12,center)
    end
    local arrow=math.max(29,bar)
    local kindW=math.min(90,math.floor(w*.25))
    local nav=math.min(132,math.floor(w*.41))
    local nx=x+w-nav
    btn(p,"FilterKind",x,foot,kindW,bar,s.kind or "All gear",function()
        if not s.kind then s.kind="Weapons" elseif s.kind=="Weapons" then s.kind="Armour" else s.kind=nil end
        s.page=1 paint()
    end)
    local midW=w-kindW-nav-12
    local mx=x+kindW+6
    if sell then
        caption(p,mx,foot,midW,bar,Money.short(profile.crowns).." cr.",gold,13,center)
    else
        btn(p,"MarketRefresh",mx,foot,midW,bar,"Refresh",function() send({op=tab}) end)
    end
    local more=browse and s.data and s.data.more
    if page>1 or s.older and browse then
        btn(p,"AuctionPrevious",nx,foot,arrow,bar,"<",function()
            if page>1 then s.page=page-1 paint() else send({op="browse"}) end
        end)
    end
    caption(p,nx+arrow,foot,nav-arrow*2,bar,page.."/"..pages,muted,13,center)
    if page<pages or more then
        btn(p,"AuctionNext",x+w-arrow,foot,arrow,bar,">",function()
            if page<pages then s.page=page+1 paint() else send({op="browse",key=more}) end
        end)
    end
end
return table.freeze(Panel)