-- © 2026 Naranxia • Naraige. Both sides of the actual offer stay together.
-- Only the scrollable body changes when browsing the bag. The caller owns
-- the live revision, the server request and the extra gift confirmation.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local I=require(RP.RPItems)
local Art=require(RP.RPGuideArt)
local gold,ivory=K.KC.gold,K.KC.txt
local blue=K.hex("9DCBF0")
local function button(p,name,x,y,w,h,body,primary,fn)
    local b=K.bevelBtn(p,x,y,w,h,body,primary and "gold" or "dark",fn,{sc=math.min(1,24/h)})
    b.Name=name
    return b
end

return function(p,c,d,available,state,view,send,refresh,confirm,caption,primary)
    local tap=math.clamp(math.ceil(40/c.pixels)-2,24,46)
    local x,y,w=c.x,c.y,c.w
    local bottom=y+c.h-tap-2
    local half=math.floor((w-6)/2)
    local adding=not d.locked and state.tradeBag==d.key
    local function switch()
        state.tradeBag=if adding then nil else d.key
        refresh()
    end
    local shallow=c.h<220
    if shallow and not d.locked and p:FindFirstChild("Title") then
        local heading=p.Title
        if heading.Text=="Trade" then
            heading.Text=(adding and "Add items" or "Offers").."  ·  "..#d.mine.." / 8"
        end
    end
    if not d.locked and not shallow then
        local tabs={"Offers  ·  "..#d.mine.." / 8","Add items"}
        for i,label in tabs do
            local isBag=i==2
            button(p,isBag and "TradeAdd" or "TradeReview",x+1+(i-1)*(half+5),y+1,half-1,tap,label,adding==isBag,function()
                if adding~=isBag then switch() end
            end)
        end
        y+=tap+7
    end
    local area=Instance.new("ScrollingFrame")
    area.Name=adding and "TradeBag" or "TradeOffers"
    local height=bottom-y-6
    area.Position,area.Size=K.U2(x,y),K.U2(w,height)
    area.Active=true
    area.BackgroundTransparency=1
    area.BorderSizePixel=0
    area.ScrollBarThickness=4
    area.ScrollBarImageColor3=gold
    area.ScrollingDirection=Enum.ScrollingDirection.Y
    area.ElasticBehavior=Enum.ElasticBehavior.Never
    area.Parent=p
    local key=area.Name..tostring(d.key)
    local prior=state[key]
    if not adding and prior and (prior.rev~=d.rev or prior.locked~=d.locked) then prior=nil end
    local cols=adding and w>=465 and 3 or 2
    local pitch=math.max(tap+6,64)
    local width=math.floor((w-5)/cols)
    local top=adding and 0 or 32
    local count=adding and math.ceil(#available/cols) or math.max(#d.mine,#d.theirs,1)
    local total=top+count*pitch+2
    area.CanvasSize=K.U2(0,total)
    if not adding then
        for i,offer in {d.mine,d.theirs} do
            local ready=if i==1 then d.ready else d.otherReady
            local tone=i==1 and gold or blue
            local value=0
            for _,a in offer do value+=I.quote(a.id,a.code) end
            local header=Art.panel(area,(i-1)*width,0,width-4,29,K.hex("363841"))
            Art.text(header,i==1 and "You" or "@"..d.other,3,0,width-10,15,12,tone)
            Art.text(header,(ready and "Ready" or #offer.."/8").."  ·  ~"..value.." cr",3,14,width-10,14,11,ivory)
            if #offer==0 then Art.text(area,"Empty",(i-1)*width,top,width-4,pitch-4,12,K.KC.dim) end
        end
    elseif #available==0 then
        Art.text(area,"Unequip an item to offer it.",4,3,w-12,pitch,12,K.KC.dim)
    end
    local function cell(a,col,row,op,index)
        local it=I.byId[a.id]
        local s=I.stats(a.code) or {tier=1,name=I.quality[1],color=I.tint[1]}
        local tone=K.hex(s.color)
        local size=math.min(pitch-8,math.floor(width*.28),46)
        local card=Art.panel(area,(col-1)*width,top+(row-1)*pitch,width-4,pitch-4,K.hex("27292F"))
        K.R(card,0,2,2,pitch-8,tone)
        view(card,3,(pitch-size-4)/2,size,size,it,a.code,false)
        local edge=size+6
        local room=width-edge-8
        local title=I.collections.title(it,s.tier)..((a.n or 1)>1 and " ×"..a.n or "")
        Art.text(card,title,edge,0,room,28,12,ivory,Enum.TextXAlignment.Left).TextWrapped=true
        Art.text(card,s.name,edge,28,room,15,11,tone,Enum.TextXAlignment.Left)
        local luck,goldBonus=I.contribution(it,a.code)
        Art.text(card,("+"..luck.."%  +"..goldBonus.." cr"),edge,43,room,pitch-47,10.5,K.KC.sec,Enum.TextXAlignment.Left)
        if op then
            local hit=Instance.new("TextButton")
            hit.Name=op=="remove" and "RemoveOffer" or "AddOffer"
            hit.BackgroundTransparency,hit.Text=1,""
            hit.Size=UDim2.fromScale(1,1)
            hit.ZIndex=6 hit.Parent=card
            hit.Activated:Connect(function()
                if area.Parent then send(op,op=="add" and a or nil,index) end
            end)
        end
        return card
    end
    local function unit()
        return math.max(.01,area.AbsoluteCanvasSize.Y/math.max(1,height,total))
    end
    local drawn={}
    local function paint()
        if not area.Parent then return end
        local pos=area.CanvasPosition.Y/unit()
        local index=math.floor(pos/pitch)*cols+1
        local topItem=adding and available[index]
        state[key]={pos=pos,index=index,id=topItem and topItem.id,code=topItem and topItem.code,rev=d.rev,locked=d.locked}
        if not adding then return end
        -- Only materialize the visible inventory rows plus one on each side.
        local first=math.max(0,math.floor(pos/pitch)-1)*cols+1
        local last=math.min(#available,(math.ceil((pos+height)/pitch)+1)*cols)
        for i,card in drawn do
            if i<first or i>last then card:Destroy() drawn[i]=nil end
        end
        for i=first,last do
            if not drawn[i] then
                drawn[i]=cell(available[i],(i-1)%cols+1,math.ceil(i/cols),"add")
            end
        end
    end
    if not adding then
        for col,offer in {d.mine,d.theirs} do
            for i,a in offer do cell(a,col,i,col==1 and not d.locked and "remove" or nil,i) end
        end
    end
    local scrollY=prior and prior.pos or 0
    if adding and prior then
        local first=prior.index
        for i,item in available do
            if item.id==prior.id and item.code==prior.code then first=i break end
        end
        scrollY=math.floor((first-1)/cols)*pitch
    end
    area.CanvasPosition=Vector2.new(0,math.clamp(scrollY,0,math.max(0,total-height))*unit())
    area:GetPropertyChangedSignal("CanvasPosition"):Connect(paint)
    area:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(paint)
    paint()
    if shallow and not d.locked and not adding then
        local third=math.floor((w-12)/3)
        button(p,"CancelTrade",x+1,bottom,third,tap,"Cancel",false,function() send("cancel") end)
        button(p,"TradeAdd",x+third+6,bottom,third,tap,"Add items",false,switch)
        button(p,"LockOrConfirmTrade",x+2*third+11,bottom,third,tap,caption,primary,confirm)
        return
    end
    local cancelW=d.locked and math.floor(half/2)-3 or half-1
    button(p,"CancelTrade",x+1,bottom,cancelW,tap,"Cancel",false,function() send("cancel") end)
    if d.locked then
        button(p,"UnlockTrade",x+cancelW+6,bottom,cancelW,tap,"Unlock",false,function() send("unlock") end)
    end
    button(p,adding and "ReviewTrade" or "LockOrConfirmTrade",x+half+6,bottom,w-half-7,tap,
        adding and "Review offers" or caption,adding or primary,adding and switch or confirm)
end
