-- Show the exact destination and quantity of every family in a single
-- order. Rows are frozen while the player reviews them, even on auto roll.
local RP=script.Parent
local A=require(RP.RPAlbumUI)
local Items=require(RP.RPItems)
local Fusion=require(RP.RPFusion)
local hex=Color3.fromHex

return function(root,w,h,tap,plan,inputs,outputs,icon,back,commit,focused)
    local compact=h<177
    local head=compact and 21 or 29
    local help=h>=195 and 19 or 0
    local gap=4
    local height=math.max(tap,compact and 33 or 44)
    local cols=w>=628 and 2 or 1
    local width=(w-6+gap)/cols-gap
    local review=A.frame(root,"ReviewAll",0,0,w,h,A.panel)
    A.text(review,"Fuse all",7,1,w*.42,head-1,13,A.gold,A.left)
    A.text(review,inputs.."  →  "..outputs,w*.44,1,w*.56-8,head-1,12,A.mint,A.right)
    local y=h-tap-4
    local frame=A.scroll(review,"Order",3,head,w-2,y-help-head-3,math.ceil(#plan.groups/cols)*(height+gap)-gap)
    -- An ambiguous recipe must be visible before the player confirms.
    -- Keep the actual groups in their original order for the server.
    local ordered={}
    for _,group in plan.groups do
        if Items.byId[group.id].alternative then table.insert(ordered,group) end
    end
    for _,group in plan.groups do
        if not Items.byId[group.id].alternative then table.insert(ordered,group) end
    end
    for i,group in ordered do
        local from=Items.byId[group.id]
        local tile=A.frame(frame,"Batch_"..group.id,(i-1)%cols*(width+gap),math.floor((i-1)/cols)*(height+gap),width,height,A.violet)
        local side=math.min(height-3,42,width*.17)
        local half=width*.5
        local span=half-side-17
        icon(tile,2,(height-side)*.5,side,side,from,group.codes[1])
        A.text(tile,A.short(from.name),side+4,0,span,height*.54,10.6,A.white,A.left)
        A.text(tile,"×"..#group.codes,side+4,height*.5,span,height*.46,10.5,A.faint,A.left)
        A.art(tile,"forward",half-8,(height-16)*.5,16,A.gold)
        local output
        local function paint()
            output:ClearAllChildren()
            local target=Items.byId[group.to]
            local n=#group.codes/Fusion.required(plan.rank,target.tier)
            icon(output,1,(height-side)*.5,side,side,target,tostring(target.tier*3))
            A.text(output,A.short(target.name),side+1,0,span,height*.54,10.6,A.rarity(target),A.left)
            local extra=from.alternative and " · Switch" or ""
            A.text(output,"×"..n..extra,side+1,height*.5,span,height*.46,10,from.alternative and A.gold or A.mint,A.left)
        end
        if from.alternative then
            output=A.button(tile,"ChangeBranch",half+9,0,half-9,height,hex("363841"),function()
                group.to=group.to==from.evolvesTo and from.alternative or from.evolvesTo
                paint()
            end)
        else
            output=A.frame(tile,"Output",half+9,0,half-9,height)
        end
        paint()
    end
    if help>0 then
        A.text(review,"One pass  ·  Locked, worn and favorite gear stays safe",4,y-help,w-8,help,10,A.faint)
    end
    local part=math.floor((w-12)*.38)
    local cancel=A.seal(review,"CancelAll",4,y,part,tap,"Cancel",hex("363841"),back)
    local confirm,caption
    confirm,caption=A.seal(review,"ConfirmAll",part+8,y,w-part-12,tap,"Confirm  "..inputs.." → "..outputs,A.main,function()
        if not confirm.Interactable then return end
        confirm.Interactable=false
        cancel.Interactable=false
        for _,button in frame:GetDescendants() do
            if button:IsA("GuiButton") then button.Interactable=false end
        end
        caption.Text="Fusing…"
        commit()
    end)
    caption.TextColor3=A.ink
    if focused then game:GetService("GuiService").SelectedObject=cancel end
end