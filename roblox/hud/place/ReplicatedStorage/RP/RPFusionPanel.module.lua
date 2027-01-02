-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Fusion previews use the same icons as the bag. The server
-- validates the inventory snapshot and consumes only the confirmed codes.
local RP=script.Parent
local Gui=game:GetService("GuiService")
local K=require(game.ReplicatedStorage:WaitForChild("NaranxiaUI"))
local Art=require(RP.RPGuideArt)
local Vector=require(RP.RPVector)
local Items=require(RP.RPItems)
local Fusion=require(RP.RPFusion)
local Showcase=require(RP.RPBagShowcase)
local reviewAll=require(RP.RPFusionReview)
local Panel={}
local U,box,text=K.U2,Art.panel,Art.text
local hex=Color3.fromHex
local ivory,gold,dim=hex("F7F7F8"),hex("F7F7F8"),hex("BABBC1")
local UI=require(RP.RPRobloxUI)
local mint,rose,ink=UI.color.ok,UI.color.bad,ivory
local main,stop=UI.color.main,UI.color.stop
local surface,wood,well=hex("27292F"),hex("363841"),hex("1C1D21")
local selectedFill,selectedEdge=UI.color.dim,UI.color.over
local left,right=Enum.TextXAlignment.Left,Enum.TextXAlignment.Right
local function pigment(it)
    return it.tier==1 and ivory or hex(Items.tint[it.tier])
end
local function weaponName(it)
    return it.name:match("^(.-)%s+&%s+") or it.name
end
local function button(p,name,x,y,w,h,tone,fn)
    local b=Instance.new("TextButton")
    b.Name=name b.Text="" b.BackgroundColor3=tone b.BorderSizePixel=0
    b.Position=U(x,y) b.Size=U(w,h)
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,9)
    b.Parent=p
    b.Activated:Connect(function() if b.Parent then fn() end end)
    return b
end
local function edge(p,colour)
    local border=Instance.new("UIStroke")
    border.Color=colour border.Thickness=1.5
    border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    border.Parent=p
    return border
end
local function scroll(p,name,x,y,w,h,body)
    local f=Instance.new("ScrollingFrame")
    f.Name=name f.BackgroundTransparency=1 f.BorderSizePixel=0
    f.Position=U(x,y) f.Size=U(w,h) f.CanvasSize=U(0,body)
    f.ScrollingDirection=Enum.ScrollingDirection.Y
    f.ScrollBarThickness=4 f.ScrollBarImageColor3=gold
    f.Parent=p
    return f,body>h and w-5 or w
end
local function preview(p,x,y,w,h,it,code,itemView,mobile)
    local colour=pigment(it)
    local tile=box(p,x,y+1,w,h-2,well)
    tile.Name="Preview_"..it.id
    edge(tile,colour)
    local side=h<82
    local labelH=mobile and not side and #it.name>18 and 27 or 15
    local size=side and math.min(h-10,math.floor(w*.40)) or math.min(w-8,h-19-labelH)
    local tx=side and size+7 or 3
    local tw=w-tx-3
    local ty=side and math.floor(h*.5)-20 or 0
    local caption=text(tile,"",tx,ty,tw,15,10,colour)
    caption.Name="Rarity"
    local title=text(tile,mobile and side and weaponName(it) or it.name,tx,side and ty+15 or h-4-labelH,tw,side and 25 or labelH,10.5,ivory)
    title.TextWrapped=true
    itemView(tile,side and 4 or (w-size)*.5,side and (h-size)*.5-1 or 15,size,size,it,code)
    return caption
end
-- RollUpdate reaches the HUD after the inventory has been extended. A panel
-- can remain open through many auto rolls, including rolls unrelated to Fusion.
local active
function Panel.update(profile)
    if active then return active.refresh(profile) end
    return false
end

-- Pass this opaque, one-use snapshot to draw when remounting the same page.
-- It contains no GuiObjects. Copy identities survive a change of row numbers.
function Panel.dismissReview()
    if not active or not active.cancelReview then return false end
    active.cancelReview()
    return true
end
function Panel.capture()
    if active then return active.snapshot() end
end

-- CanvasPosition is measured in screen pixels. U2 offsets are doubled
-- before UIScale. Keep saved positions in design units across rotation.
local function unit(frame,pixels)
    local height=frame.Size.Y.Offset*.5
    local actual=frame.AbsoluteSize.Y
    return actual>0 and height>0 and actual/height or pixels
end
local function topOf(frame,pixels)
    return math.max(0,frame.CanvasPosition.Y/unit(frame,pixels))
end
local function setTop(frame,top,pixels)
    local last=math.max(0,(frame.CanvasSize.Y.Offset-frame.Size.Y.Offset)*.5)
    frame.CanvasPosition=Vector2.new(0,math.round(math.clamp(top,0,last)*unit(frame,pixels)))
end
local function scrollOffset(position,oldCols,oldStep,cols,step)
    if not position or not oldCols or not oldStep then return position or 0 end
    if oldCols==cols and oldStep==step then return position end
    local row=position/oldStep
    local first=math.floor(row)*oldCols
    return (math.floor(first/cols)+row%1)*step
end

local function sameRecipes(before,after)
    if not before or #before~=#after then return false end
    for i,a in before do
        local b=after[i]
        if a.id~=b.id or a.to~=b.to or a.total~=b.total or a.have~=b.have or a.need~=b.need then return false end
        for j,code in a.codes do if code~=b.codes[j] then return false end end
    end
    return true
end

-- Keep recipe.need as the unit cost. The server verifies the exact list
-- and derives its batch count independently, including in an oversized bag.
local maxCopies=Fusion.maxCopies
local function selection(recipe,batches,serial,saved)
    local need=recipe.need*batches
    local codes,picked={},{}
    local count=0
    local function pick(i)
        picked[i]=true
        count+=1
    end
    if not saved then
        for i=1,math.min(need,#recipe.codes) do pick(i) end
        return recipe.codes,picked,count,false,false
    end
    -- Keep copy numbers stable when a lower-grade roll arrives. Confirmation
    -- belongs to the exact codes and destination, never to their row numbers.
    local present={}
    for _,code in recipe.codes do present[code]=true end
    for _,code in saved.codes do
        if present[code] then
            table.insert(codes,code)
            if saved.serial==serial and saved.chosen[code] and count<need then pick(#codes) end
            present[code]=nil
        end
    end
    for _,code in recipe.codes do
        if present[code] then table.insert(codes,code) end
    end
    local intact=saved.need==recipe.need and (saved.batches or 1)==batches
        and saved.serial==serial and count==saved.count
    local confirmed=intact and saved.id==recipe.id and saved.to==recipe.to and saved.confirm and count==need
    local edited=saved.edited or saved.confirm or not intact
    -- A live roll may complete the default suggestion. It never adds to
    -- an edited batch, replaces an absent code or grows a previous Max.
    if not edited then
        for i=1,#codes do
            if count>=need then break end
            if not picked[i] then pick(i) end
        end
    end
    return codes,picked,count,confirmed,edited
end

function Panel.draw(p,c,profile,itemView,ask,go,receive,savedSelection)
    local w,h=math.floor(c.w),math.floor(c.h)
    local mobile=c.mobile or c.touch
    local pixels=math.max(.5,c.pixels or 1)
    local tap=mobile and math.clamp(math.ceil(42/pixels),26,53) or 26
    -- A phone uses independent lists. Never put both inside another scrolling page.
    local minHeight=mobile and 95 or (w<390 and 295 or 180)
    if mobile then tap=math.min(tap,math.floor((math.max(h,minHeight)-27)/2)) end
    local host,x0,y0=p,c.x,c.y
    if h<minHeight then
        host,w=scroll(p,"FusionScroll",c.x,c.y,w,h,minHeight)
        x0,y0,h=0,0,minHeight
    end
    local root=box(host,x0,y0,w,h,well)
    root.BackgroundTransparency=1 root.Name="FusionPanel"
    local view={}
    local capture,refresh
    local latestProfile=profile
    local flight=savedSelection and savedSelection.flight
    if flight and flight.done then flight=nil end
    local busy=flight~=nil

    local function snapshot()
        if active~=view or not root.Parent then return end
        local saved=capture and capture() or {}
        if host~=p then saved.outerY=topOf(host,pixels) end
        local selected=Gui.SelectedObject
        if selected and selected:IsDescendantOf(root) then
            saved.focus=selected.Name
            local index=selected.Name:match("^Copy_(%d+)$")
            if index and saved.codes then saved.focusCode=saved.codes[tonumber(index)] end
        elseif not selected and flight then
            saved.focus=flight.focus
        end
        -- A resize may replace a page while InvokeServer is yielding.
        -- Carry the outstanding request, never its confirmation.
        if flight then saved.flight=flight saved.confirm=false end
        return saved
    end

    local function reachable(b)
        if not b or not b:IsA("GuiButton") or not b.Selectable then return false end
        while b and b~=root do
            if b:IsA("GuiObject") and not b.Visible then return false end
            b=b.Parent
        end
        return b==root
    end
    local function restore(saved)
        if not saved then return end
        if host~=p and saved.outerY then setTop(host,saved.outerY,pixels) end
        if not saved.focus then return end
        local selected=Gui.SelectedObject
        if selected and selected.Parent and not selected:IsDescendantOf(root) then return end
        local current=capture and capture()
        local name=saved.focus
        if saved.focusCode then
            local index=current and current.id==saved.id and table.find(current.codes,saved.focusCode)
            name=index and ("Copy_"..index)
        elseif name=="Fuse" or name=="CancelFusion" or (name:match("^Fusion") and name~="FusionUpgrades") then
            if not current or current.id~=saved.id or current.to~=saved.to then name=nil end
        end
        local b=name and root:FindFirstChild(name,true)
        if not reachable(b) then
            b=current and root:FindFirstChild("Recipe_"..current.id.."_"..current.to,true)
            if not reachable(b) then b=root:FindFirstChild("ShowRecipes",true) or root:FindFirstChild("FusionUpgrades",true) end
        end
        if reachable(b) then Gui.SelectedObject=b end
    end
    local function upgrades(host,x,y,bw,bh,caption)
        local b=button(host,"FusionUpgrades",x,y,bw,bh,wood,function()
            if not busy then go("rolls") end
        end)
        text(b,caption,3,0,bw-6,bh,11,gold)
    end
    local previousRecipes,previousNeed,previousSerial
    local function openOrder()
        if busy or not capture or view.cancelReview or not root.Parent then return end
        local saved=capture()
        local order,inputs,outputs=Fusion.plan(latestProfile,saved)
        if not order then
            refresh(latestProfile,"No complete groups available.")
            return
        end
        saved.confirm=false
        local focused=Gui.SelectedObject~=nil
        capture=function() return saved end
        root:ClearAllChildren()
        local function cancelOrder()
            if busy or not root.Parent then return end
            view.cancelReview=nil
            previousNeed=nil
            refresh(latestProfile)
            if focused then Gui.SelectedObject=root:FindFirstChild("FuseAll",true) end
        end
        view.cancelReview=cancelOrder
        reviewAll(root,w,h,tap,order,inputs,outputs,itemView,cancelOrder,function()
            if busy or active~=view or not root.Parent then return end
            busy=true
            view.cancelReview=nil
            local request={focus=focused and "FuseAll" or nil}
            flight=request
            local ok,response=pcall(ask,"fuseAll",order)
            if ok and type(response)=="table" and response.ok then
                request.done=true
                request.succeeded=true
                receive(response)
                return
            end
            -- A lost reply must never submit a second order.
            local reason=ok and type(response)=="table" and response.msg
            if type(reason)~="string" or reason=="" then reason="Check your bag before trying again." end
            local fetched,fresh=pcall(ask,"profile")
            request.done=true
            if not fetched or type(fresh)~="table" or not fresh.ok then fresh=nil end
            if active then active.failed(request,reason,fresh) end
        end,focused)
    end
    local function paint(rolls,baseCost,serial,recipes,saved,notice)
        if #recipes==0 then
            local locked=not baseCost
            local wrap=box(root,1,1,w-2,h-2,surface)
            local size=math.clamp(h*.22,29,53)
            local center=(w-2)*.5
            local compact=mobile and h<tap+size+80
            local y=math.max(2,math.floor((h-(compact and 0 or size+4)-tap-(mobile and 69 or 73))*.5))
            if not compact then
                require(RP.RPBookStyle).seal(wrap,"fusion",center,y,size)
                y+=size+4
            end
            text(wrap,locked and "Unlock Fusion I" or "No recipes yet",5,y,w-12,21,15,ivory)
            local info=locked and "Buy Fusion I in Upgrades. Combine matching copies to reach the next rarity. Relic and Divine need more copies."
                or "Roll more gear to find a recipe. Locked stacks, favorites and equipped gear stay protected."
            local span=math.min(305,w-20)
            local actionY=math.min(y+66,h-tap-4)
            local desc=text(wrap,notice or info,center-span*.5,y+22,span,math.min(38,actionY-y-24),10.5,dim)
            desc.TextWrapped=true
            upgrades(wrap,center-80,actionY,160,tap,locked and "Open Upgrades" or "Back to Upgrades")
            return
        end

        local narrow=not mobile and w<384
        -- A separate picker gives portrait users a full list without squeezing
        -- the previews or pushing the confirmation row beneath the window.
        local picker=mobile and w<360 and h>=tap*2+85
        local gap=5
        local listW=(narrow or picker) and w or mobile and math.min(math.floor(w*.4),210)
            or math.clamp(math.floor(w*.42),150,315)
        local cols=math.clamp(math.floor((listW-4)/math.max(49,math.ceil(44/pixels))),2,5)
        local rowH=math.max(tap,math.min(74,math.floor((listW-4)/cols)))
        local rows=math.ceil(#recipes/cols)
        local listY=tap+gap
        local listH=narrow and math.min(math.max(rowH+3,math.floor(h*.245)),rows*(rowH+3)) or h-listY
        local dx=(narrow or picker) and 0 or listW+gap
        local dy=narrow and listY+listH+gap or picker and listY or 0
        local dw,dh=w-dx,h-dy
        local backW=picker and math.floor(w*.65) or narrow and math.floor(w*.53) or listW
        local titleX=(narrow or picker) and backW+gap or dx
        local pickerW=picker and math.floor(w*.32) or 0
        local titleW=math.max(1,w-titleX-(picker and pickerW+gap or 0))
        local titleH=(narrow or picker) and tap or 19
        local part=math.floor((backW-3)*.51)
        upgrades(root,0,0,part,tap,"Upgrades")
        local bulk=button(root,"FuseAll",part+3,0,backW-part-3,tap,main,openOrder)
        local any=false
        for _,r in recipes do if r.have>=r.need then any=true break end end
        if not any then bulk.BackgroundColor3=surface end
        bulk.Interactable=any
        bulk.Selectable=any
        text(bulk,"Fuse all",2,0,backW-part-7,tap,11.3,any and ink or dim)
        local level=math.clamp((rolls.ranks or {}).fusion or 1,1,3)
        local levelCaption=text(root,"Fusion "..({"I","II","III"})[level],titleX,0,picker and titleW or titleW*.43,
            picker and titleH*.5 or titleH,12,gold,picker and Enum.TextXAlignment.Center or left)
        local price=text(root,"",picker and titleX or titleX+titleW*.43,picker and titleH*.5 or 0,
            picker and titleW or titleW*.57-2,picker and titleH*.5 or titleH,10.5,mint,picker and Enum.TextXAlignment.Center or right)
        price.Name="FusionCost"
        if picker then levelCaption.Visible=false price.Visible=false end
        local rowStep=rowH+3
        local visibleRows=math.max(1,math.floor(listH/rowStep))
        -- Leave enough room after the last row to align its first visible
        -- neighbour at the top even if the viewport fits a fractional row.
        local listBody=rows*rowStep
        if mobile and rows>visibleRows then listBody=(rows-visibleRows)*rowStep+listH end
        local recipesList,available=scroll(root,"FusionRecipes",0,listY,listW,listH,listBody)
        local recipeW=math.floor(available/cols)
        local detailsY=dy+((narrow or picker) and 0 or titleH+2)
        local detailsH=dh-(detailsY-dy)
        local detail=box(root,dx,detailsY,dw,detailsH,well)
        detail.BackgroundTransparency=1 detail.Name="FusionDetails"
        local actionH=math.max(29,tap)
        local copyH=math.max(29,tap)
        local controlsY=detailsH-actionH
        local batchH=math.max(26,tap)
        local room=controlsY-gap
        -- Keep a full copy row visible. In short landscape the quantity bar,
        -- models and grid scroll together above the fixed confirmation.
        local function layout(multiple)
            local extra=multiple and batchH+gap or 0
            local spare=room-extra
            if spare<copyH+68 then
                local compareH=math.clamp(room-extra-19,46,68)
                return 0,room,extra+compareH+19,extra,compareH
            end
            local compareH=math.clamp(math.floor(spare*.46),46,math.min(109,spare-copyH-22))
            local copiesY=extra+compareH+19
            return copiesY,room-copiesY,0,extra,compareH
        end
        local entries={}
        local current
        local choosing=picker and saved and saved.choosing and not busy or false
        local toggle,pickerLabel,dismiss
        local function showList(on)
            if not picker then return end
            choosing=on
            recipesList.Visible=on
            detail.Visible=not on
            pickerLabel.Text=on and "‹  Details" or "Recipes  "..#recipes
        end
        if picker then
            toggle=button(root,"ShowRecipes",w-pickerW,0,pickerW,tap,wood,function()
                if busy then return end
                if dismiss then dismiss() end
                showList(not choosing)
                if choosing and Gui.SelectedObject==toggle and entries[current] then
                    Gui.SelectedObject=entries[current].button
                end
            end)
            pickerLabel=text(toggle,"",3,0,pickerW-6,tap,11,gold)
            showList(choosing)
        end
        local function selectRecipe(index,previous)
            if (busy and current) or not root.Parent then return end
            if picker and current then
                local focused=Gui.SelectedObject
                showList(false)
                if focused and focused:IsDescendantOf(recipesList) then Gui.SelectedObject=toggle end
            end
            if current==index then return end
            -- Switching the output keeps the chosen copies. Confirmation
            -- only belongs to the exact destination shown in the preview.
            if not previous and current and capture and recipes[current].id==recipes[index].id then
                previous=capture()
            end
            current=index
            for i,entry in entries do
                entry.border.Enabled=i==index
                entry.button:SetAttribute("SelectedRecipe",i==index)
                entry.highlight(i==index)
            end
            detail:ClearAllChildren()
            local recipe=recipes[index]
            local from,to=Items.byId[recipe.id],Items.byId[recipe.to]
            local need=recipe.need
            local limit=math.floor(maxCopies/need)
            local maximum=math.min(limit,math.floor(recipe.have/need))
            -- Losing a copy must not silently reduce the reviewed quantity.
            local completed=previous and previous.flight and previous.flight.succeeded
            local stale=previous and previous.serial~=serial and not completed
            local batches=math.clamp(previous and previous.batches or 1,1,limit)
            if completed then batches=math.min(batches,math.max(1,maximum)) end
            local total=need*batches
            local multiple=maximum>1 or batches>1
            local copiesY,copyArea,prefix,compareY,compareH=layout(multiple)
            local codes,picked,count,confirm,edited=selection(recipe,batches,serial,previous)
            local preferred=previous and previous.preferred and table.clone(previous.preferred) or {}
            if completed then
                -- New suggestion, no stale confirmation, and preserve manual exclusions.
                count,confirm,edited=0,false,true
                table.clear(picked)
                for i,code in codes do
                    if count>=total then break end
                    if preferred[code]~=false then picked[i]=true count+=1 end
                end
            end
            local availableCount=#codes
            for _,code in codes do
                if preferred[code]==false then availableCount-=1 end
            end
            local function maxBatch()
                return math.max(1,math.min(limit,math.floor(availableCount/need)))
            end
            local colMin=mobile and math.max(76,math.ceil(84/pixels)) or 60
            local copyCols=math.clamp(math.floor((dw-(mobile and 5 or 0))/colMin),1,4)
            local copyRows=math.ceil(#codes/copyCols)
            local body=math.max(0,copyRows*(copyH+3)-1)
            if #codes==0 then body=copyArea end
            local grid,space=scroll(detail,"FusionCopies",0,copiesY,dw,copyArea,prefix+body)
            local previewParent=prefix>0 and grid or detail
            local pw=prefix>0 and space or dw
            local previewW=math.floor((pw-22)*.5)
            local before=preview(previewParent,1,compareY,previewW,compareH,from,codes[1] or tostring(3*from.tier),itemView,mobile)
            Vector.draw(previewParent,"forward",(pw-15)*.5,compareY+(compareH-15)*.5,15,gold)
            local after=preview(previewParent,pw-previewW-1,compareY,previewW,compareH,to,tostring(3*to.tier),itemView,mobile)
            local summaryY=compareY+compareH+1
            local choice=text(previewParent,"",1,summaryY,pw*.58-2,16,10.3,ivory,left)
            local protected=math.max(0,recipe.total-recipe.have)
            text(previewParent,protected.." protected",pw*.58,summaryY,pw*.42-2,16,9.5,dim,right)
            if #codes==0 then
                local noCopies=text(grid,"Unlock stacks first. Favorites and equipped gear stay safe.",5,prefix,space-10,copyArea,10,dim)
                noCopies.TextWrapped=true
            end
            local colW=math.floor(space/copyCols)
            local buttons={}
            capture=function()
                local chosen={}
                for i,code in codes do if picked[i] then chosen[code]=true end end
                return {id=recipe.id,to=recipe.to,need=need,batches=batches,serial=serial,confirm=confirm,edited=edited,
                    preferred=table.clone(preferred),
                    count=count,codes=codes,chosen=chosen,listY=topOf(recipesList,pixels),gridY=topOf(grid,pixels),
                    listCols=cols,listStep=rowStep,listH=listH,gridCols=copyCols,gridStep=copyH+3,
                    gridPrefix=prefix,choosing=choosing}
            end
            local footer=box(detail,0,controlsY,dw,actionH,surface)
            local actionW=math.floor(dw*.48)
            local note=text(footer,"",5,0,dw-actionW-10,actionH,10.1,dim,left)
            note.TextWrapped=true
            local action,caption,cancel,output
            local amount
            local selectors={}
            local function update(message)
                if message then confirm=false end
                local enough=count==total
                before.Text=total.."×  "..Items.quality[from.tier]
                after.Text=batches.."×  "..Items.quality[to.tier]
                if amount then
                    amount.Text="×"..batches
                    for _,option in selectors do
                        local enabled=not busy and (option.value()~=batches or (option.refill and not enough and availableCount>=total))
                        option.label.TextColor3=enabled and gold or dim
                        option.button.BackgroundColor3=enabled and wood or surface
                        option.button.AutoButtonColor=enabled
                        -- Keep focus when a controller reaches either end.
                        option.button.Selectable=not busy
                    end
                end
                for i,record in buttons do
                    local on=picked[i]==true
                    if record.on==on then continue end
                    record.on=on
                    record.edge.Enabled=on
                    record.button.BackgroundColor3=on and selectedFill or surface
                    record.title.Text=(on and "✓ " or "").."Copy "..i
                end
                choice.Text=(prefix>0 and "Copies ↓  " or "Copies  ·  ")..count.."/"..total..(mobile and "" or " selected")
                note.Visible=not confirm or busy
                cancel.Visible=confirm and not busy
                -- A rapid double-tap on the first action lands on Cancel.
                action.Position=U(cancel.Visible and 0 or dw-actionW,0)
                note.TextColor3=message and rose or dim
                note.Text=message or (busy and "Checking copies…" or enough and ("Use "..total.."× "..weaponName(from)) or
                    #codes<total and "Need "..(total-#codes).." more copies" or "Pick "..(total-count).." more")
                -- Even when the models are scrolled away, the confirmation
                -- identifies the precise output, not merely its rarity.
                local review=confirm and not busy
                price.Text=review and (total.."× "..weaponName(from)) or (need.." → 1  "..Items.quality[to.tier])
                price.TextColor3=review and pigment(from) or pigment(to)
                caption.Size=U(actionW-6,review and actionH*.5 or actionH)
                caption.Text=busy and "Fusing…" or review and ("Confirm "..total.." → "..batches)
                    or ("Fuse ×"..batches.."  ·  Free")
                caption.TextColor3=enough and ink or dim
                output.Visible=review
                output.Text=weaponName(to)
                action.BackgroundColor3=not enough and wood or review and stop or main
                action.AutoButtonColor=enough and not busy
                action.Selectable=enough and not busy
            end
            dismiss=function() if confirm then confirm=false update() end end
            cancel=button(footer,"CancelFusion",actionW+4,0,dw-actionW-4,actionH,wood,function()
                if busy or current~=index or active~=view then return end
                local focused=Gui.SelectedObject==cancel
                confirm=false
                update()
                if focused then Gui.SelectedObject=action end
            end)
            text(cancel,"Cancel",2,0,dw-actionW-8,actionH,11,ivory)
            action=button(footer,"Fuse",dw-actionW,0,actionW,actionH,main,function()
                if busy or count~=total or current~=index or active~=view or not root.Parent then return end
                if not confirm then
                    confirm=true edited=true
                    update()
                    if Gui.SelectedObject==action then Gui.SelectedObject=cancel end
                    return
                end
                local chosen={}
                for i,code in codes do if picked[i] then table.insert(chosen,code) end end
                if #chosen~=total or total>maxCopies then update("Review your copies.") return end
                local request={focus=Gui.SelectedObject==action and "Fuse" or nil}
                flight=request
                busy=true update()
                local ok,response=pcall(ask,"fuse",{id=recipe.id,to=recipe.to,serial=serial,codes=chosen})
                if ok and type(response)=="table" and response.ok then
                    request.done=true
                    request.succeeded=true
                    receive(response)
                    return
                end
                confirm=false
                local reason=ok and type(response)=="table" and response.msg
                if type(reason)~="string" or reason=="" then reason="Could not confirm. Check your bag." end
                -- Fetch once, even when the exchange reply was lost. Never retry
                -- the exchange itself. A replacement page may own this request.
                local fetched,fresh=pcall(ask,"profile")
                request.done=true
                if not fetched or type(fresh)~="table" or not fresh.ok then fresh=nil end
                if active then active.failed(request,reason,fresh) end
            end)
            caption=text(action,"",3,0,actionW-6,actionH,11,ink)
            output=text(action,"",3,actionH*.47,actionW-6,actionH*.51,10.5,ink)
            output.Name="FusionOutput"
            cancel.NextSelectionLeft=action

            -- Changing quantity is an explicit selection edit. Preserve
            -- manually chosen codes ahead of the default suggestion.
            local function resize(nextAmount,refill)
                if busy or current~=index or active~=view or not root.Parent then return end
                if nextAmount==batches and (not refill or count==total or availableCount<total) then return end
                confirm=false
                edited=true
                batches=nextAmount
                total=need*batches
                if count>total then
                    for _,manual in {false,true} do
                        for i=#codes,1,-1 do
                            if count<=total then break end
                            if picked[i] and (preferred[codes[i]]==true)==manual then
                                picked[i]=nil
                                count-=1
                            end
                        end
                    end
                else
                    -- Restore deliberate picks first. A deselected copy
                    -- stays excluded until the player taps it again.
                    for _,manual in {true,false} do
                        for i,code in codes do
                            if count>=total then break end
                            local rank=preferred[code]
                            if not picked[i] and rank~=false and (rank==true)==manual then
                                picked[i]=true
                                count+=1
                            end
                        end
                    end
                end
                update()
            end
            if multiple then
                local gapX=3
                local cell=math.floor((pw-2-4*gapX)/5)
                local bar=box(previewParent,1,0,pw-2,batchH,well)
                bar.Name="FusionQuantity"
                amount=text(bar,"",2*(cell+gapX),0,pw-2-4*(cell+gapX),batchH,13,mint)
                amount.Name="FusionBatches"
                local function option(name,label,x,value)
                    local refill=name=="FusionMax" or name=="FusionOne"
                    local b=button(bar,name,x,0,cell,batchH,wood,function() resize(value(),refill) end)
                    local l=text(b,label,2,0,cell-4,batchH,12,gold)
                    local beforeOption=selectors[#selectors]
                    if beforeOption then
                        beforeOption.button.NextSelectionRight=b
                        b.NextSelectionLeft=beforeOption.button
                    end
                    selectors[#selectors+1]={button=b,label=l,value=value,refill=refill}
                    return b
                end
                option("FusionOne","×1",0,function() return 1 end)
                option("FusionLess","−",cell+gapX,function() return math.max(1,batches-1) end)
                local more=option("FusionMore","+",pw-2-2*cell-gapX,function()
                    return batches<maxBatch() and batches+1 or batches
                end)
                local all=option("FusionMax","Max",pw-2-cell,maxBatch)
                more.NextSelectionDown=action
                all.NextSelectionDown=action
                action.NextSelectionUp=more
            end
            for i,code in codes do
                local x,y=(i-1)%copyCols*colW+1,prefix+math.floor((i-1)/copyCols)*(copyH+3)+1
                local b=button(grid,"Copy_"..i,x,y,colW-3,copyH,surface,function()
                    if busy or current~=index or active~=view or not root.Parent then return end
                    confirm=false
                    edited=true
                    if picked[i] then
                        picked[i]=nil count-=1
                        preferred[code]=false
                        availableCount-=1
                    elseif count<total then
                        picked[i]=true count+=1
                        if preferred[code]==false then availableCount+=1 end
                        preferred[code]=true
                    else
                        update("Deselect a copy first.")
                        return
                    end
                    update()
                end)
                local title=text(b,"",1,0,colW-5,copyH,11,ivory)
                buttons[i]={button=b,title=title,edge=edge(b,selectedEdge)}
                if i%copyCols==0 or i==#codes then b.NextSelectionRight=action end
            end
            if previous and previous.gridY then
                local oldTop=previous.gridPrefix or 0
                local y=previous.gridY
                if y<=oldTop then
                    setTop(grid,math.min(y,prefix),pixels)
                else
                    local first=scrollOffset(y-oldTop,previous.gridCols,previous.gridStep,copyCols,copyH+3)
                    setTop(grid,first+prefix,pixels)
                end
            end
            update(notice or (stale and "Bag changed. Reselect copies." or nil))
            notice=nil
        end
        local initial=1
        local found,restored=false,false
        for i,recipe in recipes do
            local it=Items.byId[recipe.id]
            local need=recipe.need
            local can=recipe.have>=need
            if saved and recipe.id==saved.id and recipe.to==saved.to then
                initial=i found=true restored=true
            elseif can and not found then initial=i found=true end
            local x,y=(i-1)%cols*recipeW+1,math.floor((i-1)/cols)*(rowH+3)+1
            local width=recipeW-3
            local b=button(recipesList,"Recipe_"..recipe.id.."_"..recipe.to,x,y,width,rowH,surface,function()
                selectRecipe(i)
            end)

            b.BackgroundTransparency=1
            b:SetAttribute("ItemKey",recipe.id)
            b:SetAttribute("CopyCount",recipe.have)
            local target=Items.byId[recipe.to]
            local tint=pigment(it)
            local glow=Showcase.tile(b,width,rowH,false,tint)
            local iconSize=math.min(width-4,rowH-8)
            itemView(b,(width-iconSize)/2,1,iconSize,iconSize,it,recipe.codes[1] or tostring(it.tier*3))
            if it.alternative then
                local s=math.min(23,width*.45)
                itemView(b,width-s-1,1,s,s,target,tostring(target.tier*3))
            end
            if recipe.have==0 then Vector.draw(b,"padlock",2,2,12,gold) end
            local badgeW=math.min(width-4,10+5.4*#(recipe.have.."/"..need))
            local badge=K.R(b,2,rowH-14,badgeW,12,hex("121215"),.9)
            badge.Name="StackCount" badge.ZIndex=4
            local number=text(badge,recipe.have.."/"..need,1,0,badgeW-2,12,9.5,can and mint or ivory)
            number.ZIndex=5
            local function highlight(hover)
                glow(hover or current==i)
            end
            b.MouseEnter:Connect(function() highlight(true) end)
            b.MouseLeave:Connect(function() highlight(false) end)
            b.SelectionGained:Connect(function() highlight(true) end)
            b.SelectionLost:Connect(function() highlight(false) end)
            local border=edge(b,gold)
            border.Thickness=2
            border.BorderStrokePosition=Enum.BorderStrokePosition.Inner
            entries[i]={button=b,border=border,highlight=highlight}
        end
        local selectedRow=math.floor((initial-1)/cols)
        local target=math.max(0,selectedRow-visibleRows+1)*rowStep
        if restored then
            local old=scrollOffset(saved.listY,saved.listCols,saved.listStep,cols,rowStep)
            if saved.listCols==cols and saved.listH==listH and saved.listStep==rowStep then
                -- A live roll must not pull the player back while browsing.
                target=old
            else
                local first=math.clamp(math.floor(old/rowStep+.01),math.max(0,selectedRow-visibleRows+1),selectedRow)
                target=first*rowStep
            end
        end
        setTop(recipesList,target,pixels)
        selectRecipe(initial,restored and saved or nil)
    end

    refresh=function(nextProfile,notice)
        if active~=view or not root.Parent or not nextProfile then return false end
        latestProfile=nextProfile
        if view.cancelReview or (busy and previousRecipes) then return false end
        local rolls=nextProfile.rolls or (nextProfile.rollState and nextProfile.rollState.rolls)
        local need=rolls and Fusion.cost(nextProfile)
        local serial=Fusion.revision(rolls)
        local recipes=need and Fusion.list(nextProfile) or {}
        if not notice and need==previousNeed and serial==previousSerial and sameRecipes(previousRecipes,recipes) then
            return false
        end
        local saved=previousRecipes and snapshot() or savedSelection
        savedSelection=nil
        if saved and notice then saved.confirm=false end
        capture=nil
        if previousRecipes then root:ClearAllChildren() end
        previousRecipes,previousNeed,previousSerial=recipes,need,serial
        paint(rolls,need,serial,recipes,saved,notice)
        restore(saved)
        return true
    end
    view.refresh=refresh
    view.snapshot=snapshot
    function view.failed(request,reason,fresh)
        if flight~=request or not root.Parent then return end
        busy=false
        refresh(fresh or latestProfile,reason)
        flight=nil
    end
    active=view
    root.Destroying:Once(function()
        if active==view then active=nil end
        capture=nil
    end)
    refresh(profile)
    return root,refresh
end
return table.freeze(Panel)
