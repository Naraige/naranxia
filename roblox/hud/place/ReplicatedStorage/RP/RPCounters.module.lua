-- One icon per equipment ID. Only full, individual copy keys can enter a
-- sale review or bank transfer. The grouped view never mutates the bag.
local K=require(game.ReplicatedStorage.NaranxiaUI)
local I=require(script.Parent.RPItems)
local BagGrid=require(script.Parent.RPBagGrid)
local Sales=require(script.Parent.RPBulkSale)
local Art=require(script.Parent.RPGuideArt)
local Money=require(script.Parent.RPRollTree).money
local V=require(script.Parent.RPVector)
local C={}
local hex=Color3.fromHex
local gold,ivory,muted,edge=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1"),hex("868891")
local function button(p,name,x,y,w,h,body,fn,on,disabled)
    local skin=on=="red" and "red" or on and "gold" or "dark"
    local b=K.bevelBtn(p,x,y,w,h,body,skin,fn,{dis=disabled,sc=math.min(1,23/h)})
    if disabled then b.Active=false end
    b.Name=name
    return b
end
local gui=game:GetService("GuiService")
local function rowsFor(src,sale)
    local list=BagGrid.rows(src)
    local favourites=(src.settings or {}).favorites or {}
    local locks={}
    for _,row in list do
        row.id=row.it.id
        row.count=((src.stacks or {})[row.id] or {})[row.code] or 1
        row.favourite=favourites[row.key]==true
        if locks[row.id]==nil then locks[row.id]=Sales.locked(src,row.id,row.code) end
        row.locked=locks[row.id]
        row.price=sale and I.quote(row.id,row.code) or 0
        if row.on then row.status=row.locked and "Worn · Locked" or "Worn"
        elseif row.locked then row.status=sale and "Locked" or "Sale lock"
        elseif sale and row.price<=0 then row.status="Not for sale"
        elseif sale and (row.count~=1 or not I.validRank(row.it,row.code)) then row.status="Pending" end
        -- A sale lock travels with a bank transfer. Worn copies cannot move.
        row.disabled=row.on or (sale and row.status~=nil)
    end
    return list
end

local function stacksFor(rows)
    local groups,byId={},{}
    for _,row in rows do
        local group=byId[row.id]
        if not group then
            group={id=row.id,key=row.id,it=row.it,s=row.s,code=row.code,copies={},count=0,
                free=0,locked=false,on=false,favourite=false}
            byId[row.id]=group
            table.insert(groups,group)
        end
        group.count+=row.count
        group.locked=group.locked or row.locked
        group.on=group.on or row.on
        group.favourite=group.favourite or row.favourite
        if not row.disabled then
            group.free+=1
            group.price=row.price
        end
        table.insert(group.copies,row)
        row.ordinal=#group.copies
    end
    for _,g in groups do
        if #g.copies==1 then g.copies[1].ordinal=nil end
    end
    return groups,byId
end

local function identify(node,row)
    local stack=row.copies and #row.copies>1
    node:SetAttribute("ItemId",row.id)
    if not stack then node:SetAttribute("ItemCode",row.code) end
    node:SetAttribute("ItemKey",row.copies and not stack and row.copies[1].key or row.key)
    node:SetAttribute("CopyCount",row.count)
    node:SetAttribute("SaleLocked",row.locked)
    node:SetAttribute("Equipped",row.on)
    node:SetAttribute("Favorite",row.favourite)
end

local function stackTile(tile,g,w,h,bh,view,pixels)
    local colour=hex(g.s.color)
    local divine=g.s.tier>=8
    local rim=hex("27292F")
    local fill=Art.panel(tile,.8,.8,w-1.6,h-1.6,rim,2.5)
    if g.s.tier>1 then Art.panel(tile,w*.5-6,bh-1.6,12,.9,g.s.tier==8 and hex("F7F7F8") or colour,.5).Name="Rarity" end
    local side=math.min(w-3,bh-3)
    view(tile,(w-side)*.5,(bh-side)*.5,side,side,g.it,g.code,false)
    if g.favourite or divine then
        V.draw(tile,g.favourite and "heart" or "crown",w-9.5,2,7,gold)
    end
    if g.on then
        local flag=Art.panel(tile,2,2,7,7,hex("335FFF"),3.5)
        flag:SetAttribute("Illuminated",true)
        V.draw(flag,"check",1.2,1.2,4.6,gold)
    end
    if g.locked then
        local badge=Art.panel(tile,1.5,g.on and 9.5 or 1.5,8,8,hex("27292F"),2)
        badge.Name="SaleLock"
        badge.ZIndex=2
        V.draw(badge,"padlock",.3,.3,7.4,gold).ZIndex=3
    end
    local qty
    if g.count>1 then
        local width=math.min(w-2,math.max(13,8+4*#tostring(g.count)))
        local panel=Art.panel(tile,w-width-1,bh-10,width,9,hex("121215"),2)
        qty=Art.text(panel,"×"..g.count,0,0,width,9,9,gold)
        qty.Name="Quantity"
    end
    local band=h-bh
    if band>0 then
        local font=math.min(band-1,math.max(9.5,11/pixels))
        if g.free==0 then
            Art.text(tile,g.locked and "Locked" or g.on and "Worn" or "—",1.5,bh-1,w-3,band,font,muted)
        else
            local cost=tostring(g.price)
            local d=math.min(8,band-2)
            local textW=math.min(w-d-4,#cost*band*.56+1)
            local start=(w-textW-d-1)*.5
            V.draw(tile,"coin",start,bh+(band-d)*.5-1,d,gold)
            Art.text(tile,cost,start+d+1,bh-1,textW,band,font,gold).Name="UnitPrice"
        end
    end
    local previous,mark
    return function(count)
        if count==previous then return end
        previous=count
        local picked=count>0
        local pad=picked and 1.65 or .8
        tile.BackgroundColor3=picked and gold or rim
        fill.Position=K.U2(pad,pad)
        fill.Size=K.U2(w-2*pad,h-2*pad)
        if qty then
            local body=picked and count.."/"..g.count or "×"..g.count
            local width=math.min(w-2,math.max(13,5+4*utf8.len(body)))
            qty.Parent.Position=K.U2(w-width-1,bh-10)
            qty.Parent.Size=K.U2(width,9)
            qty.Size=K.U2(width,9)
            qty.Text=body
            qty.TextColor3=picked and ivory or gold
        elseif picked and not mark then
            -- A sale lock still permits a bank transfer. Keep both marks
            -- visible, including when a single copy is also a favourite.
            local size=g.locked and math.min(8.5,bh-11) or 8.5
            local top=g.locked and bh-size-1 or 1
            mark=Art.panel(tile,top,top,size,size,gold,2)
            V.draw(mark,"check",.5,.5,size-1,hex("1C1D21"))
        end
        if mark then mark.Visible=picked end
    end
end

-- Copy identity is useful for locks, favourites and equipped equipment.
local function copyTile(tile,row,w,h,sale)
    local inside=Art.panel(tile,1,1,w-2,h-2,hex("27292F"),3)
    -- In the vault a transferable copy can be both locked and selected.
    -- Stack the two glyphs in the existing gutter to preserve text width.
    local paired=row.locked and not row.disabled
    local size=math.min(14,h*(paired and .40 or .46))
    local marker=Art.panel(tile,4,h*(paired and .75 or .5)-size/2,size,size,hex("121215"),3)
    local check=V.draw(marker,"check",1,1,size-2,gold)
    local x=size+8
    local costW=sale and math.min(88,w*.24) or 0
    local room=w-x-costW-5
    local label="Copy "..row.ordinal
    if row.count>1 then label..="  ×"..row.count end
    if row.status then label..="  ·  "..row.status end
    if row.favourite then label..="  ·  Favorite" end
    if row.locked then
        V.draw(tile,"padlock",4,h*(paired and .25 or .5)-size/2,size,gold).Name="SaleLock"
    elseif row.on then
        V.draw(tile,"check",4,(h-size)/2,size,muted)
    end
    local align=Enum.TextXAlignment.Left
    local tone=row.disabled and muted or ivory
    Art.text(tile,label,x,1,room,h-2,11.6,tone,align).Name="CopyLabel"
    if sale then
        Art.text(tile,row.disabled and "—" or row.price.." cr",w-costW-5,0,costW,h,12,gold,Enum.TextXAlignment.Right)
    end
    return function(count)
        local on=count>0
        check.Visible=on
        marker.Visible=not row.disabled
        tile.BackgroundColor3=on and gold or edge
        inside.BackgroundColor3=on and hex("363841") or hex("27292F")
    end
end

-- Reuse the same scrollable area for the stack and its individual copies.
-- Store the visible ID/code separately on each side so a new roll or resize
-- does not turn a selection into an index in a different list.
local function grid(parent,name,x,y,w,h,rows,state,view,chosen,selectRow,mobile,pixels,landscape,sale,bank)
    local groups,byId=stacksFor(rows)
    local host=K.box(parent,x,y,w,h)
    host.Name=name.."Pane"
    local openKey=name.."Open"
    local refresh
    local function draw(group,refocus)
        if not host.Parent then return end
        local former=state[openKey]
        if group and #group.copies<=1 then group=nil end
        local listKey=group and name.."Copies" or name
        if group and former~=group.id then
            state[listKey]=nil state[listKey.."Anchor"]=nil
        end
        state[openKey]=group and group.id or nil
        host:ClearAllChildren()
        local data=group and group.copies or groups
        local cols,pitch,bh=BagGrid.dimensions(w,pixels,mobile)
        local y0,sx,sw=0,0,w
        local actionLabel,eligible,back,clearStack
        local touchH=mobile and math.clamp(math.ceil(42/pixels),26,53) or 28
        if group then
            -- On a very short phone, put the controls beside the copies.
            -- Leave the full list height for the thumbnail and a touch target.
            local across=landscape and sale and h*pixels<73
            y0=across and 0 or math.min(touchH+3,math.ceil((h+1)*.5))
            local bw=math.min(60,math.floor(w*.4))
            local bh2=(across and h or y0)-5
            back=button(host,"BackCopies",1,1,bw,bh2,"Back",function()
                if host.Parent and back.Parent then draw(nil,gui.SelectedObject==back) end
            end)
            back:SetAttribute("ItemKey",name..":"..group.id)
            local actionW=0
            if sale then
                eligible={}
                for _,row in group.copies do
                    if sale.marked[row.key] and not row.disabled then table.insert(eligible,row) end
                end
                if #eligible>0 then
                    actionW=math.min(127,math.floor(w*.36))
                    local act=button(host,"SelectAllCopies",w-actionW-1,1,actionW,bh2,"",function()
                        if host.Parent and back.Parent then sale.pickStack(group.copies,eligible,clearStack) end
                    end)
                    actionLabel=Art.text(act,"",4,1,actionW-6,bh2,11,ivory)
                end
            end
            if bank and group.free>0 then
                actionW=math.min(65,math.floor(w*.32))
                local act=button(host,"SelectStack",w-actionW-1,1,actionW,bh2,"",function()
                    if host.Parent and back.Parent then bank.pick(group.copies) end
                end)
                act:SetAttribute("BankSide",name)
                act:SetAttribute("ItemKey",group.id)
                actionLabel=Art.text(act,"",2,1,actionW-4,bh2,11,ivory)
            end
            local textWidth=w-bw-actionW-10
            local label=group.it.name.."  ×"..group.count
            local heading
            if across then
                local block=math.min(108,math.floor(textWidth*.36))
                local thumb=math.min(34,h-20,block-4)
                local y=math.floor((h-thumb-17)/2)
                view(host,bw+4+(block-thumb)*.5,y,thumb,thumb,group.it,group.code)
                heading=Art.text(host,label,bw+4,y+thumb,block,16,11.5,gold)
                sx=bw+block+8
                sw=w-sx-actionW-6
            else
                local thumb=textWidth>=110 and math.min(25,y0-6) or 0
                if thumb>0 then view(host,bw+4,(y0-thumb-3)/2,thumb,thumb,group.it,group.code) end
                heading=Art.text(host,label,bw+5+thumb,0,textWidth-thumb,y0-3,11.5,gold)
            end
            heading.Name="StackTitle"
            cols,pitch=1,sw-6
        end
        local room=h-y0
        local caption=sale and math.clamp(math.ceil(13/pixels),11,16) or 0
        bh=math.min(bh,math.max(16,math.floor(room)-caption-2))
        local stride=group and math.min(room,math.max(30,touchH+2)) or bh+caption+2
        if landscape then
            stride=BagGrid.fitRows(room,stride,pixels,group and 0 or caption)
            if not group then bh=stride-2-caption end
        end
        local sf=Instance.new("ScrollingFrame")
        sf.Name=listKey sf.BackgroundTransparency=1 sf.BorderSizePixel=0
        sf.Position=K.U2(sx,y0) sf.Size=K.U2(sw,room)
        sf.ScrollBarThickness=6 sf.ScrollBarImageColor3=gold
        sf.ScrollingDirection=Enum.ScrollingDirection.Y
        sf.ElasticBehavior=Enum.ElasticBehavior.Never
        local full=math.ceil(#data/cols)*stride
        sf.CanvasSize=K.U2(0,full) sf.Parent=host
        if #data==0 then Art.text(sf,"Empty",2,3,w-6,19,10.5,muted) end
        local visible={}
        local function highlight()
            if not sf.Parent then return end
            for i,cell in visible do
                local row=data[i]
                local count=0
                if group then
                    count=chosen(row) and 1 or 0
                else
                    for _,copy in row.copies do if chosen(copy) then count+=1 end end
                end
                cell.style(count)
                cell.tile:SetAttribute("SelectedCount",count)
                cell.tile.Name=count>0 and "SelectedItem" or "Item"
            end
            if actionLabel and bank then
                actionLabel.Text=bank.label(group.copies)
            elseif actionLabel then
                clearStack=true
                for _,row in group.copies do
                    if chosen(row)~=(sale.marked[row.key]==true) then clearStack=false break end
                end
                actionLabel.Text=(clearStack and "Clear all" or "Select all").." ("..#eligible..")"
            end
        end
        refresh=highlight
        local function unit()
            return sf.AbsoluteSize.Y>0 and sf.AbsoluteSize.Y/room or pixels
        end
        local function paint()
            if not sf.Parent then return end
            local top=sf.CanvasPosition.Y/unit()
            state[listKey]=top
            local line=math.floor(top/stride)
            local firstRow=data[line*cols+1]
            state[listKey.."Anchor"]=top>.5 and firstRow and {key=firstRow.key,fraction=top/stride-line} or nil
            local first,last=BagGrid.window(top,room,#data,cols,stride)
            for i,cell in visible do
                if i<first or i>last then
                    visible[i]=nil
                    cell.tile:Destroy()
                end
            end
            for i=first,last do
                if visible[i] then continue end
                local row=data[i]
                local tw,th=pitch-2,stride-2
                local tile=Art.panel(sf,(i-1)%cols*pitch,math.floor((i-1)/cols)*stride,tw,th,edge,3)
                identify(tile,row)
                tile:SetAttribute("Tier",row.s.tier)
                tile.LayoutOrder=i
                local style
                if group then style=copyTile(tile,row,tw,th,sale)
                else style=stackTile(tile,row,tw,th,bh,view,pixels) end
                local stack=not group and #row.copies>1
                local copy=group and row or row.copies[1]
                local hit=Instance.new("TextButton")
                hit.Name=group and "Copy" or row.it.name
                hit.BackgroundTransparency=1 hit.Text=""
                hit.Size=UDim2.fromScale(1,1) hit.ZIndex=4
                identify(hit,row)
                -- Item keys are local to a container. A bag and a vault
                -- may legitimately contain the same item and copy code.
                if not sale then hit:SetAttribute("BankSide",name) end
                hit.Selectable=stack or not copy.disabled
                hit.Active=hit.Selectable
                if sale then
                    local detail=stack and row or copy
                    local function show() sale.inspect(detail,true) end
                    local function hide() sale.inspect(detail,false) end
                    if not mobile then hit.MouseEnter:Connect(show) hit.MouseLeave:Connect(hide) end
                    hit.SelectionGained:Connect(show)
                    hit.SelectionLost:Connect(hide)
                    hit.Destroying:Connect(hide)
                end
                if hit.Active then
                    hit.Activated:Connect(function()
                        if not tile.Parent or not sf.Parent then return end
                        if stack then draw(row,gui.SelectedObject==hit) else selectRow(copy) end
                    end)
                end
                hit.Parent=tile
                visible[i]={tile=tile,style=style,hit=hit}
            end
            highlight()
        end
        local offset=state[listKey] or 0
        local anchor=state[listKey.."Anchor"]
        if anchor then
            for i,row in data do
                if row.key==anchor.key then
                    offset=(math.floor((i-1)/cols)+anchor.fraction)*stride
                    break
                end
            end
        end
        if landscape then offset=math.round(offset/stride)*stride end
        sf.CanvasPosition=Vector2.new(0,math.clamp(offset,0,math.max(0,full-room))*unit())
        sf:GetPropertyChangedSignal("CanvasPosition"):Connect(paint)
        sf:GetPropertyChangedSignal("AbsoluteSize"):Connect(paint)
        paint()
        if refocus then
            if group then gui.SelectedObject=back
            else
                for i,cell in visible do
                    if data[i].id==former and cell.hit.Selectable then gui.SelectedObject=cell.hit break end
                end
            end
        end
    end
    draw(byId[state[openKey]])
    return function() if refresh then refresh() end end
end
-- The shell measures physical pixels per layout unit. Bevel buttons have
-- three additional units of hit area. Native amount fields do not.
local function metrics(c,pixels)
    local mobile=c.mobile or c.touch
    local scale=math.max(.5,c.pixels or pixels or 1)
    local height=mobile and math.min(math.clamp(math.ceil(41/scale)-3,23,49),math.max(22,math.floor((c.h-24)*.5))) or 22
    return mobile,scale,height
end
function C.shop(p,c,profile,state,pixels,view,send,redraw)
    local mobile,scale,height=metrics(c,pixels)
    local titleH=mobile and math.min(math.clamp(math.ceil(22/scale),18,27),math.max(14,c.h-height-60)) or height
    local h=mobile and c.h-titleH-height-10 or math.max(40,c.h-2*height-13)
    local top=K.box(p,c.x,c.y,c.w,titleH)
    local foot=K.box(p,c.x,c.y+c.h-height-(mobile and 2 or 1),c.w,height)
    local purse=math.min(93,c.w*.36)
    local title=Art.text(top,"Select items to sell",0,0,c.w-purse-7,titleH,12,ivory,Enum.TextXAlignment.Left)
    Art.money(top,c.w-purse,0,purse,titleH,profile.crowns)

    -- Keep manual selections across a resize. A mass sale always needs a new
    -- review after a rebuild and must never turn into a manual selection.
    local data=rowsFor(profile,true)
    local revision=Sales.revision(profile)
    if state.sellRevision~=nil and state.sellRevision~=revision then state.picked=nil end
    state.sellRevision=revision
    local eligible=Sales.extras(profile)
    local offer,why=Sales.plan(profile,eligible)
    local marked={}
    for _,entry in eligible do marked[entry.id..":"..entry.code]=true end
    local picked,stackPicks={},{}
    for _,row in data do
        if row.disabled or not state.picked or not state.picked[row.key] then continue end
        if state.stackPicks and state.stackPicks[row.key] then
            if not marked[row.key] then continue end
            stackPicks[row.key]=true
        end
        picked[row.key]=true
    end
    if next(stackPicks) then
        for key in picked do if not marked[key] then picked[key]=nil end end
    end
    state.picked,state.stackPicks=picked,stackPicks
    state.saleReview,state.saleChanged=false,false
    local confirmed,all,busy,pickedCount=false,false,false,0
    local highlight,hovered,lastPicked
    local function describe()
        if busy or not title.Parent then return end
        local row=not all and (hovered or lastPicked)
        local note=row and (row.status or row.s.name)
        local label=all and "Sell all eligible items?" or "Select items to sell"
        if row and row.copies then
            label=row.it.name.."  ·  "..row.count.." copies"
        elseif row then
            label=row.it.name.."  ·  "..note
            local luck,coins=I.contribution(row.it,row.code)
            local bonus={}
            if luck>0 then table.insert(bonus,"+"..luck.."% Luck") end
            if coins>0 then table.insert(bonus,"+"..coins.." crowns") end
            if not row.ordinal and #bonus>0 then label=label..(c.w-purse>295 and "    /    " or "\n")..table.concat(bonus,"   ") end
        end
        title.Text=label
        title.TextColor3=row and row.s.tier>1 and hex(row.s.color):Lerp(ivory,.2) or ivory
    end
    local function inspect(row,show)
        if show then hovered=row elseif hovered==row then hovered=nil else return end
        describe()
    end
    local footer
    local function submit(order)
        if busy or not foot.Parent then return end
        if Sales.revision(profile)~=revision then
            state.picked=nil
            if redraw then redraw() end
            return
        end
        busy=true
        foot.Interactable=false
        title.Text="Selling…"
        send("shop","sellSelection",order)
        -- The HUD normally replaces this page when the response arrives.
        if foot.Parent then
            busy,all,confirmed=false,false,false
            foot.Interactable=true
            footer()
        end
    end
    footer=function()
        state.saleReview=confirmed or all
        if state.saleChanged and not state.saleReview and redraw then
            state.saleChanged=false
            redraw()
            return
        end
        local focus=gui.SelectedObject
        local refocus=focus and focus:IsDescendantOf(foot)
        foot:ClearAllChildren()
        if highlight then highlight() end
        if lastPicked and not picked[lastPicked.key] then lastPicked=nil end
        local items,bulkOnly={},true
        for _,row in data do
            if picked[row.key] then
                table.insert(items,{id=row.id,code=row.code})
                if not marked[row.key] then bulkOnly=false end
                lastPicked=lastPicked or row
            end
        end
        describe()
        pickedCount=#items
        if pickedCount==0 then
            -- Cancel occupies the exact hit box of Sell All. A second tap in
            -- the same place can only cancel, never approve the transaction.
            local right=math.clamp(math.floor(c.w*.32),78,143)
            local left=c.w-right-6
            if not all then
                local line,sub="Includes last copies",nil
                local disabled=not offer
                if not offer then
                    line=#eligible>0 and why or (#data>0 and "No eligible items" or "Roll for new equipment first.")
                else
                    sub=offer.count..(offer.count==1 and " item" or " items").."  ·  "..offer.value.." cr"
                end
                local align=Enum.TextXAlignment.Left
                if sub and (mobile or #line+#sub>44) then
                    Art.text(foot,line,1,0,left-3,height*.51,11.8,ivory,align)
                    Art.text(foot,sub,1,height*.51,left-3,height*.49,11,gold,align)
                else
                    Art.text(foot,sub and line.."   ·   "..sub or line,1,0,left-3,height,11,ivory,align)
                end
                local start=button(foot,"SellAll",left+6,0,right,height,"Sell All",function()
                    if busy or all or disabled or not foot.Parent then return end
                    all=true
                    footer()
                end,true,disabled)
                if refocus and start.Selectable then gui.SelectedObject=start end
                return
            end
            local cancel=button(foot,"CancelSellAll",left+6,0,right,height,"Cancel",function()
                if busy or not all then return end
                all=false
                footer()
            end)
            local action=offer.rare and "Confirm Mythic+" or "Confirm all"
            local label=action.." ("..offer.count..")"
            local amount=offer.value.." cr"
            local split=(#label+#amount+4)*6.4>left-12
            local sell=button(foot,"ConfirmSellAll",0,0,left,height,split and "" or label.."  ·  "..amount,function()
                if all and cancel.Parent==foot then
                    submit({items=eligible,value=offer.value,rare=offer.rare,bulk=true,revision=revision})
                end
            end,"red")
            if split then
                Art.text(sell,label,4,1,left-6,height*.51,12,ivory)
                Art.text(sell,amount,4,1+height*.51,left-6,height*.49,11.5,ivory)
            end
            sell.NextSelectionRight=cancel cancel.NextSelectionLeft=sell
            if refocus then gui.SelectedObject=cancel end
            return
        end
        local plan,reason=Sales.plan(profile,items)
        -- The right-hand Sell button becomes Cancel at exactly the same bounds.
        -- Only a deliberate move to the left can approve the reviewed copies.
        if not plan then confirmed=false state.saleReview=false end
        local review=confirmed
        local left=plan and math.floor((c.w-6)*.5) or math.min(75,c.w*.25)
        local right=c.w-left-6
        local reset
        reset=button(foot,review and "CancelSellSelected" or "Clear",
            review and left+6 or 0,0,review and right or left,height,review and "Cancel" or "Clear",function()
            if busy or not foot.Parent or reset.Parent~=foot or confirmed~=review then return end
            if not review then table.clear(picked) table.clear(stackPicks) end
            confirmed=false
            footer()
        end)
        if not plan then
            Art.text(foot,reason,left+6,0,right,height,11,ivory)
            if refocus then gui.SelectedObject=reset end
            return
        end
        local action=review and (plan.rare and "Confirm Mythic+" or "Confirm sale") or "Sell"
        local label=action.." ("..plan.count..")"
        local amount=plan.value.." cr"
        local width=review and left or right
        local split=(#label+#amount+4)*6.4>width-12
        local sell=button(foot,review and "ConfirmSellSelected" or "SellSelected",
            review and 0 or left+6,0,width,height,split and "" or label.."  ·  "..amount,function()
            if busy or not foot.Parent or reset.Parent~=foot or confirmed~=review then return end
            if not review then
                confirmed=true
                footer()
                return
            end
            local order={items=items,value=plan.value,rare=plan.rare}
            -- Pin both routes to the reviewed bag. Only an explicit
            -- favourite selection can use the manual route.
            if bulkOnly then
                order.bulk=true
                order.revision=revision
            else
                order.manualRevision=revision
            end
            submit(order)
        end,review and "red" or true)
        local first,last=review and sell or reset,review and reset or sell
        first.NextSelectionRight=last
        last.NextSelectionLeft=first
        if refocus then gui.SelectedObject=last end
        if split then
            local tone=ivory
            Art.text(sell,label,4,1,width-6,height*.51,12,tone)
            Art.text(sell,amount,4,1+height*.51,width-6,height*.49,11.5,tone)
        end
    end
    local function choose(row)
        if busy then return end
        if all then all=false footer() return end
        if not picked[row.key] and not marked[row.key] and next(stackPicks) then
            if confirmed then confirmed=false footer() end
            title.Text="Sell favorites separately"
            return
        end
        confirmed=false
        if not picked[row.key] and pickedCount>=Sales.maxItems then
            foot:ClearAllChildren()
            local notice=Art.text(foot,Sales.limitMessage,0,0,c.w,height,11,gold)
            task.delay(1.5,function()
                if notice.Parent==foot and foot.Parent then footer() end
            end)
            return
        end
        picked[row.key]=not picked[row.key] or nil
        stackPicks[row.key]=nil
        if picked[row.key] then lastPicked=row end
        footer()
    end
    local function chooseStack(copies,rows,clear)
        if busy then return end
        if all or confirmed then
            all,confirmed=false,false
            footer()
            return
        end
        -- Replace this stack only. Never downgrade an existing stack order
        -- to a manual sale because another stack has a favourite selected.
        if not clear then
            for _,row in data do
                if row.id~=rows[1].id and picked[row.key] and not marked[row.key] then
                    title.Text="Sell favorites separately"
                    return
                end
            end
        end
        local outside=pickedCount
        for _,row in copies do if picked[row.key] then outside-=1 end end
        if not clear and outside+#rows>Sales.maxItems then
            title.Text=Sales.limitMessage
            return
        end
        for _,row in copies do picked[row.key]=nil stackPicks[row.key]=nil end
        if not clear then
            for _,row in rows do picked[row.key]=true stackPicks[row.key]=true end
            lastPicked=rows[1]
        end
        footer()
    end
    highlight=grid(p,"SellItems",c.x,c.y+titleH+(mobile and 4 or 6),c.w,h,data,state,view,
        function(row) return (all and marked or picked)[row.key]==true end,choose,mobile,scale,c.landscape,
        {inspect=inspect,marked=marked,pickStack=chooseStack})
    footer()
end
function C.bank(p,c,profile,state,pixels,view,send)
    local mobile,scale,height=metrics(c,pixels)
    local fieldH=mobile and height+3 or height
    -- Keep both amount fields above their own inventory. On a low screen,
    -- move the receipt and transfer button beside them to free a whole row.
    local listMin=2*math.ceil(42/scale)+5
    local rail=mobile and c.h-height-8-fieldH-31<listMin
    local railW=rail and math.clamp(math.floor(c.w*.3),99,146) or 0
    local width=(c.w-7-(rail and railW+7 or 0))/2
    local tight=rail and c.h-fieldH-31<listMin
    local short=tight and c.landscape and (c.h-fieldH-15)*scale<70
    if short then fieldH=math.min(fieldH,math.max(35,math.floor((c.h-12)/3))) end
    local panelH=rail and c.h or c.h-height-8
    local foot=rail and K.box(p,c.x+c.w-railW,c.y,railW,c.h)
        or K.box(p,c.x,c.y+c.h-height-(mobile and 2 or 1),c.w,height)
    local fields,highlights,markers,balances={},{},{},{}
    local paintClock,enabled,unavailable
    local active,picked,count=nil,{},0
    local saved=state.transfer
    local revision=Sales.revision(profile)
    if saved and (saved.keys or saved.key) and state.bankRevision~=revision then saved=nil end
    state.bankRevision=revision
    local vault=profile.bank or {}
    local rows={rowsFor(profile,false),rowsFor(vault,false)}
    local maximum=require(script.Parent.RPFusion).maxCopies
    local roll=profile.rollState or {}
    local capacity=roll.capacity or require(script.Parent.RPRollTree).capacity(roll.rolls or profile.rolls)
    local occupied=0
    for _,row in rows[1] do occupied+=row.count end
    local limits={maximum,math.clamp(capacity-occupied,0,maximum)}
    local allButtons,available={},{}
    for side,data in rows do
        local n=0
        for _,row in data do if not row.disabled then n+=1 end end
        available[side]=n
    end
    local function clear()
        table.clear(picked)
        active,count=nil,0
    end
    if saved and (saved.keys or saved.key) and rows[saved.side] then
        local keys=saved.keys or {[saved.key]=true}
        for _,row in rows[saved.side] do
            if keys[row.key] and not row.disabled then
                active=saved.side
                picked[row.key]=true
                count+=1
            end
        end
        -- Never reduce a pending confirmation to a different transfer.
        if saved.count and count~=saved.count then clear() end
    end
    -- Only raw decimal digits reach the parser, including on a restored
    -- field. Never round a rejected paste down to an unintended transfer.
    local function readAmount(field)
        if not field then return nil end
        local raw=field.Text
        if #raw>1024 or not raw:match("^%d+$") then return nil end
        return Money.parse(raw)
    end
    local function funded()
        return Money.cmp(vault.crowns or 0,0)>0 or (vault.fraction or 0)>0
    end
    local function validTransfer()
        if not active then return false end
        if count>0 then return count<=limits[active] and Sales.revision(profile)==revision end
        local amount=readAmount(fields[active])
        local src=active==2 and vault or profile
        return amount~=nil and Money.cmp(amount,0)>0 and Money.cmp(amount,src.crowns or 0)<=0
    end
    local function refresh()
        if not foot.Parent then return end
        state.transfer=active and {side=active,keys=count>0 and table.clone(picked) or nil,count=count,
            text=fields[active] and fields[active].Text or ""} or nil
        for _,fn in highlights do fn() end
        for i,marker in markers do marker.Enabled=active==i end
        for side,buttonText in allButtons do
            local selected=side==active and count>0
            buttonText.Text=selected and "Clear all" or limits[side]==0 and "Full" or available[side]>limits[side] and "Max" or "All"
            buttonText.TextColor3=(selected or (available[side]>0 and limits[side]>0)) and ivory or muted
        end
        paintClock=nil
        foot:ClearAllChildren()
        local start=rail and 2 or math.floor(c.w*(mobile and .42 or .51))
        local infoW=rail and railW-4 or start-5
        local hasDeposit=funded()
        local amountH=rail and 18 or hasDeposit and height*.55 or height
        local align=rail and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        local full=active and count>limits[active]
        local actionW=rail and railW-4 or c.w-start
        local actionY=rail and c.h-height-3 or 0
        if count>0 then
            local hint=full and "Not enough space" or (count==1 and "1 item selected" or count.." items selected")
            local blurb=Art.text(foot,hint,1,0,infoW,rail and actionY*.53 or height*.53,12,full and hex("FFAB91") or gold,align)
            blurb.Name="SelectedCount"
            if rail then blurb.TextWrapped=true end
            local sub=active==2 and (limits[2].." bag slots free") or "Equipped items stay"
            local top=rail and actionY*.53 or height*.52
            local line=Art.text(foot,sub,1,top,infoW,rail and actionY-top-3 or height-top,10,muted,align)
            if rail then line.TextWrapped=true end
        else
            local headline=Art.text(foot,string.format("+%d%% daily  ·  10%% max",vault.interestRate or 1),0,0,infoW,amountH,10.8,gold,align)
            headline.Name="InterestTerms"
            if hasDeposit then
                local line=Art.text(foot,"",0,rail and 18 or height*.53,infoW,rail and 16 or height*.47,10,muted,align)
                line.Name="InterestClock"
                local timer
                local function tick()
                    timer=nil
                    if not line.Parent then return end
                    local accrued="+"..Money.short(vault.projectedInterest or 0).." cr"
                    local due=vault.nextInterest
                    if not due then line.Text="Reopen bank" return end
                    local now=workspace:GetServerTimeNow()
                    local left=math.max(0,math.ceil(due-now))
                    local waiting=unavailable and "Reopen bank" or "Crediting…"
                    line.Text=accrued.."  ·  "..(left>0 and string.format("in %02d:%02d:%02d",
                        math.floor(left/3600),math.floor(left/60)%60,left%60) or waiting)
                    if left>0 then timer=task.delay(math.max(.05,1-now%1),tick) end
                end
                paintClock=function()
                    if timer then task.cancel(timer) end
                    tick()
                end
                line.Destroying:Once(function() if timer then task.cancel(timer) timer=nil end end)
                tick()
            end
        end
        local amount=active and count==0 and readAmount(fields[active])
        enabled=validTransfer()
        local label=not active and "Transfer" or active==2 and "Withdraw" or "Deposit"
        local value=count>0 and ("×"..count) or amount and Money.cmp(amount,0)>0 and (Money.short(amount).." cr") or ""
        if count>0 then
            label..="  "..value
        elseif rail then
            local y=hasDeposit and 37 or 21
            local chosen=value~="" and value or (limits[2]==0 and "Bag full" or "Select items or enter an amount")
            Art.text(foot,chosen,3,y,railW-6,math.max(1,actionY-y-4),11,muted).TextWrapped=true
        elseif value~="" then
            label..="  ·  "..value
        end
        local transfer
        transfer=button(foot,"Transfer",start,actionY,actionW,height,label,function()
            if not active or not foot.Parent or transfer.Parent~=foot or not validTransfer() then return end
            local args={withdraw=active==2}
            if count>0 then
                args.items={}
                args.revision=revision
                for _,row in rows[active] do
                    if picked[row.key] then table.insert(args.items,{id=row.id,code=row.code}) end
                end
                if #args.items~=count then return end
            else
                if amount==nil or readAmount(fields[active])~=amount then return end
                args.amount=amount
            end
            send("bank","bank",args)
        end,true,not enabled)
        transfer:SetAttribute("SelectedCount",count)
        transfer:SetAttribute("Withdrawing",active==2)
    end
    local function selectFunds(side)
        clear()
        active=side
        for i,field in fields do
            if i~=side and field.Text~="" then field.Text="" end
        end
        refresh()
    end
    local function pick(side,choices,fill)
        -- An auto roll may have filled the last slot since the previous
        -- render. Existing withdrawals can still be cleared from the vault.
        if limits[side]==0 and (active~=side or count==0) then return end
        if active~=side or count==0 then
            clear()
            for _,field in fields do if field.Text~="" then field.Text="" end end
        end
        local remove=false
        if not fill then
            for _,row in choices do if picked[row.key] then remove=true break end end
        end
        for _,row in choices do
            if row.disabled then continue end
            if remove then
                if picked[row.key] then picked[row.key]=nil count-=1 end
            elseif not picked[row.key] and count<limits[side] then
                picked[row.key]=true count+=1
            end
        end
        active=count>0 and side or nil
        refresh()
    end
    for side=1,2 do
        local take=side==2
        local src=take and vault or profile
        local sidePanel=Art.panel(p,c.x+(side-1)*(width+7),c.y,width,panelH,hex("1C1D21"),5)
        sidePanel.Name=take and "Vault" or "Bag"
        local accent=gold
        if mobile then
            local stroke=Instance.new("UIStroke")
            stroke.Color=accent stroke.Thickness=1.5 stroke.Enabled=false stroke.Parent=sidePanel
            markers[side]=stroke
        end
        local selectW=math.min(57,math.max(32,math.floor(width*.27),mobile and math.ceil(39/scale) or 0))
        local fieldX=tight and math.floor(width*.36) or 5
        if tight then
            Art.text(sidePanel,sidePanel.Name,3,3,fieldX-6,fieldH*.5,11,accent)
            balances[side]=Art.text(sidePanel,Money.short(src.crowns or 0).." cr",3,3+fieldH*.5,fieldX-6,fieldH*.5,11,gold)
        else
            V.draw(sidePanel,take and "bank" or "bag",5,4,14,accent)
            Art.text(sidePanel,sidePanel.Name,22,3,width*.5-23,16,11,accent,Enum.TextXAlignment.Left)
            balances[side]=Art.money(sidePanel,width*.50,3,width*.50-3,16,src.crowns or 0)
        end
        local field=Instance.new("TextBox")
        field.Name=take and "WithdrawAmount" or "DepositAmount"
        field.Position=K.U2(fieldX,tight and 3 or 22) field.Size=K.U2(width-fieldX-selectW-9,fieldH)
        field.BackgroundColor3=hex("363841")
        field.BorderSizePixel=0 field.ClearTextOnFocus=false
        field.PlaceholderText=(width-fieldX-selectW<102 and "Crowns" or take and "Withdraw cr" or "Deposit cr")
        field.Text="" field.TextColor3=ivory field.PlaceholderColor3=muted
        field.Font=Enum.Font.BuilderSansBold field.TextScaled=true
        field.TextSize=mobile and 22 or 18
        field.TextWrapped=false
        field.ClipsDescendants=true
        Instance.new("UITextSizeConstraint",field).MaxTextSize=mobile and 26 or 22
        Instance.new("UICorner",field).CornerRadius=UDim.new(0,7)
        field.Parent=sidePanel fields[side]=field
        local data=rows[side]
        local none=available[side]==0
        local all=button(sidePanel,take and "SelectVault" or "SelectBag",width-selectW-5,tight and 3 or 22,
            selectW,fieldH-3,"",function()
                if foot.Parent then pick(side,data) end
            end,false,none)
        all:SetAttribute("BankSide",take and "VaultItems" or "PersonalItems")
        allButtons[side]=Art.text(all,"All",1,1,selectW-1,fieldH-1,11,none and muted or ivory)
        field.Focused:Connect(function() selectFunds(side) end)
        field:GetPropertyChangedSignal("Text"):Connect(function()
            local value=field.Text
            if value~="" and (#value>1024 or not value:match("^%d+$")) then
                field.Text=""
                return
            end
            -- Long amounts retain an editable, horizontally scrolling line.
            field.TextScaled=#value<=12
            field.TextXAlignment=#value>12 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
            if value~="" and (active~=side or count>0) then selectFunds(side)
            elseif active==side then refresh() end
        end)
        local pos=fieldH+(short and 5 or tight and 8 or 28)
        local room=math.max(18,panelH-pos-3)
        if saved and saved.side==side and not saved.key and not saved.keys and saved.text and saved.text~="" then
            active=side
            field.Text=saved.text
        end
        local function stackAction(list)
            local space=limits[side]-(active==side and count or 0)
            local chosen,free=0,0
            for _,copy in list do
                if copy.disabled then continue end
                if active==side and picked[copy.key] then chosen+=1 else free+=1 end
            end
            if free==0 or space<=0 then return chosen>0 and "None" or "Full" end
            return space<free and "Max" or "All"
        end
        local function pickStack(list)
            local action=stackAction(list)
            if action~="Full" then pick(side,list,action~="None") end
        end
        highlights[side]=grid(sidePanel,take and "VaultItems" or "PersonalItems",3,pos,width-6,room,data,state,view,
            function(row) return active==side and picked[row.key]==true end,
            function(row) pick(side,{row}) end,mobile,scale,c.landscape,nil,{label=stackAction,pick=pickStack})
    end
    refresh()
    -- Apply an authoritative balance in place. Never replace the amount boxes,
    -- restore their text or change the selection in response to a clock tick.
    return function(fresh,failed)
        if not foot.Parent or not fresh or not fresh.bank then return end
        local oldRate=vault.interestRate
        local hadDeposit=funded()
        profile,vault,unavailable=fresh,fresh.bank,failed
        for side,label in balances do
            local src=side==2 and vault or profile
            label.Text=Money.short(src.crowns or 0)..(tight and " cr" or "")
        end
        -- A newly credited crown can make a pending withdrawal affordable.
        -- Bevel buttons bind activation at creation, so rebuild only the footer
        -- if eligibility or the presence of the interest line changed.
        if oldRate~=vault.interestRate or enabled~=validTransfer() or hadDeposit~=funded() then
            local buttonBefore=foot:FindFirstChild("Transfer")
            local focused=buttonBefore and gui.SelectedObject==buttonBefore
            refresh()
            if focused and enabled then gui.SelectedObject=foot:FindFirstChild("Transfer") end
        elseif paintClock then
            paintClock()
        end
    end
end
return table.freeze(C)
