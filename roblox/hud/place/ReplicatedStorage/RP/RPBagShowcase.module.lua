-- Shared rendering for the inventory. All actions and copy identities remain
-- owned by RPHud. Only the currently inspected object fills the large panel.
local RP=script.Parent
local K=require(game.ReplicatedStorage.NaranxiaUI)
local Scene=require(RP.RPMenuScene)
local Vector=require(RP.RPVector)
local Items=require(RP.RPItems)
local Timing=require(RP.RPStrikeTiming)
local Sets=require(RP.RPCollectionSets)
local Money=require(RP.RPRollTree).money
local hex=Color3.fromHex
local ivory,soft,gold,green=hex("F7F7F8"),hex("BABBC1"),hex("F7F7F8"),hex("95EAAA")
local left=Enum.TextXAlignment.Left
local right=Enum.TextXAlignment.Right
local label=Scene.label
local B={}
local UI=require(RP.RPRobloxUI)
local function line(p,x,y,w,h)
    return K.R(p,x,y,w,h,UI.color.line,.14)
end
-- One slot: a flat square, its rarity as a short line at the foot, and a white
-- outline around what is chosen.
function B.tile(f,w,h,active,col,empty)
    local base=K.R(f,0,0,w,h,empty and UI.color.card or UI.color.raised,empty and .5 or .96)
    base:SetAttribute("Illuminated",true)
    UI.round(base,8)
    local edge=UI.line(base)
    edge.Name="SlotRim"
    if not empty and col and col~=hex("FFFFFF") then
        UI.round(K.R(base,w*.5-math.min(9,w*.2),h-2.5,math.min(18,w*.4),1,col),2).Name="Rarity"
    end
    local function paint(over)
        local lit=active or over
        edge.Color=lit and ivory or UI.color.line
        edge.Transparency=active and 0 or over and .45 or empty and .94 or .9
        edge.Thickness=active and 2 or 1
        base.BackgroundColor3=empty and UI.color.card or over and UI.color.press or UI.color.raised
    end
    paint(false)
    return paint
end

function B.layout(p,c,pixels,rowH,src,lp)
    local hero=math.floor(c.w*.32)
    local mid=math.floor(c.w*.323)
    local dw=c.w-hero-mid-19
    if c.portrait or c.w<448 or c.h<177 or dw<137 or c.h<rowH*5.45 or (c.touch and (dw*pixels<211 or mid*pixels<182)) then return end
    local x,y=c.x,c.y
    local short=c.h<242
    local area=K.box(p,x,y,hero,c.h)
    area.Name="Loadout"
    local half=hero*.5
    local slot=math.floor(math.min((hero-12)*.30,c.h*(short and .236 or .205)))
    local top=short and 17 or 22
    local bottom=c.h-(short and 20 or 26)
    local vh=bottom-top-slot-6
    label(area,lp.DisplayName,2,0,hero*.63,top-2,short and 10 or 12,ivory,left,true).Name="CharacterName"
    local money=Money.short(src.crowns or 0)
    local icon=math.min(15,top-2)
    Vector.draw(area,"coin",hero*.65,1,icon,gold)
    label(area,money,hero*.65+icon,0,hero*.35-icon-2,top-2,11,ivory,right,true).Name="Crowns"
    local avatar=Scene.avatar(area,0,top+slot+2,hero,vh,lp,Scene.shadow)
    local luck,coins=Items.bonus(src)
    line(area,5,bottom,hero-10,.5)
    local side=short and 12 or 16
    for i,info in {{"clover","+"..luck.."% Luck",green},{"coin","+"..coins.." crowns",gold}} do
        Vector.draw(area,info[1],3+(i-1)*half,bottom+(c.h-bottom-side)*.5,side,info[3])
        label(area,info[2],4+side+(i-1)*half,bottom,half-side-7,c.h-bottom,10,info[3],left)
    end
    local center=x+hero+6
    local dx=center+mid+9
    line(p,dx-6,y+3,.5,c.h-6)
    local dx2=dx+1
    local info=K.box(p,dx2,y,dw,c.h)
    info.Name="ItemDetails"
    local tabs=math.min(math.max(rowH,22),c.h*.155)
    return {hero=hero,width=mid,left=center,dx=dx2,dw=dw,side=slot,avatar=avatar,top=top,
        vh=vh,tabH=tabs,panel=info,h=c.h,short=short,y=y,pixels=pixels}
end

local symbols={
    all={"11101110111","11101110111","11101110111","","11101110111","11101110111","11101110111","","11101110111","11101110111","11101110111"},
    weapon={"00000000011","00000000111","00000001110","000000111","000001110","0000111","010111","00111","001101","0110001","11"},
    ranged={"00111110001","00000011010","01000001100","00100010110","00010100010","00001000010","00010100001","00100010001","01110001001","01100000101","10000000011"},
    armour={"00011111","001111111","0111111111","0111111111","0111111111","0100010001","0100010001","0110010011","0110010011","001000001","001000001"},
    fav={"000001","0000111","0000111","11111111111","0111111111","001111111","00011111","001111111","001110111","0111000111","0100000001"},
}
local artwork={all="bag",weapon="badge_drawSword",ranged="badge_bow",armour="badge_cuirass",fav="badge_star"}
function B.symbol(p,id,x,y,side,color)
    local u=side/11
    local layer=K.box(p,x,y,side,side)
    layer.Name="Glyph_"..id
    local key=artwork[id]
    if key then
        local art=require(script.Parent.RPGrimoire).image(layer,key,0,0,side*2)
        if art then
            art.Size=UDim2.fromScale(1,1)
            return layer
        end
    end
    for i,row in symbols[id] do
        local a,b=row:find("1+")
        while a do
            local x0,x1=math.round((a-1)*u*2),math.round(b*u*2)
            local y0,y1=math.round((i-1)*u*2),math.round(i*u*2)
            K.R(layer,x0/2,y0/2,math.max(1,x1-x0)/2,math.max(1,y1-y0)/2,color)
            a,b=row:find("1+",b+1)
        end
    end
    return layer
end
function B.tabs(p,v,y,filter,favorite,hold,change)
    local w=v.width/5
    local h=v.tabH
    local side=math.floor(math.min(w*.51,h*.63))
    for i,kind in {"all","weapon","ranged","armour","fav"} do
        local active=filter==kind or (kind=="fav" and favorite)
        local b=Instance.new("TextButton")
        b.Name=kind=="fav" and "BagFavorites" or kind==filter and "BagType" or "Filter_"..kind
        b:SetAttribute("Filter",kind)
        b.Position=K.U2(v.left+(i-1)*w,y) b.Size=K.U2(w,h)
        b.BackgroundTransparency=1 b.BorderSizePixel=0 b.Text="" b.Parent=p
        b.AutoButtonColor=false
        local color=active and (kind=="fav" and gold or ivory) or hex("BABBC1")
        local glyph=B.symbol(b,kind,(w-side)*.5,(h-side)*.4,side,color)
        local bar=UI.round(K.R(b,w*.3,h-2,w*.4,1,active and gold or soft),2)
        bar.Visible=active==true
        local function highlight(yes)
            bar.Visible=yes or active==true
            glyph.Position=K.U2((w-side)*.5,(h-side)*.4-(yes and 1 or 0))
        end
        b.MouseEnter:Connect(function() highlight(true) end)
        b.MouseLeave:Connect(function() highlight(false) end)
        b.SelectionGained:Connect(function() highlight(true) end)
        b.SelectionLost:Connect(function() highlight(false) end)
        b.InputBegan:Connect(hold)
        b.Activated:Connect(function() change(kind) end)
    end
end

function B.detail(v,a,icon,actionsH)
    local p=v.panel
    p:ClearAllChildren()
    local h=v.h-actionsH
    local w=v.dw
    local short=h<174
    local it=a.it
    local accent=it.tier==8 and gold or hex(a.s.color)
    local group=Sets.byId[it.id]
    local kind=it.kind=="armour" and "Armour" or it.kind=="ranged" and "Ranged" or "Melee"
    local head=short and 12 or 15
    local chip=math.min(w*.58,math.max(43,#a.s.name*6.9+10))
    UI.round(K.R(p,0,1,chip,head,accent),UDim.new(.5,0))
    label(p,a.s.name,2,1,chip-4,head,9.5,hex("121215"),nil,true).Name="Rarity"
    label(p,kind,chip+3,1,w-chip-4,head,9.5,soft,right)
    local titleH=math.min(h*.18,short and 20 or 29)
    label(p,it.name,0,head+3,w,titleH,short and 13 or 19,ivory,left,true).Name="ItemName"
    local top=head+titleH+4
    local footer=math.min(short and 43 or 67,h*.31)
    local previewH=h-top-footer-3
    if previewH>=19 then
        local size=math.min(previewH,w*.9)
        -- A card of its own keeps a dark armour readable.
        local stage=K.R(p,0,top,w,previewH,UI.color.card)
        stage:SetAttribute("Illuminated",true)
        UI.round(stage,12)
        size*=.92
        icon(p,(w-size)*.5,top+(previewH-size)*.5,size,size,it,a.code)
    end
    local y=h-footer
    local luck,money=Items.contribution(it,a.code)
    local rows
    if it.kind=="armour" then
        rows={{"Luck","+"..luck.."%",luck/23},{"Crowns","+"..money,money/23}}
    else
        local hit=Timing.stats(it,false,Items)
        rows={{"Damage",tostring(hit.dmg),hit.dmg/40},{"Delay",(math.round(hit.every*100)/100).."s",hit.every/2},{"Reach",tostring(math.round(hit.reach*100)/100),hit.reach/(it.kind=="ranged" and 110 or 12)}}
    end
    local tall=footer>47
    if tall then
        local about=group and group.family or kind
        local tag=it.guard and "With shield" or it.kind=="armour" and "Full set" or Items.twoHanded(it) and "Two hands" or kind
        label(p,about.."   /   "..tag,1,y,w-2,footer*.28,10,soft,left).Name="Family"
        y+=footer*.32
    end
    local ww=(w+6)/#rows
    local rh=(h-y)*.38
    for i,metric in rows do
        local x=(i-1)*ww
        local wide=ww-6
        label(p,metric[1],x,y,wide,rh,9.5,soft,left)
        label(p,metric[2],x,y+rh,wide,rh,10,ivory,left,true)
        local t=math.clamp(metric[3],0,1)
        UI.round(K.R(p,x,y+rh*2+2,wide,1.5,hex("363841")),2)
        UI.round(K.R(p,x,y+rh*2+2,wide*t,1.5,ivory),2)
    end
    if actionsH==0 then p:SetAttribute("Preview",it.id) end
end
function B.empty(v,q,filtered,clear)
    local w,h,p=v.dw,v.h,v.panel
    local center=h*.46
    local size=math.min(58,h*.22,w*.47)
    require(RP.RPBookStyle).seal(p,"bag",w*.5,center-size-7,size)
    label(p,filtered and "No matches" or "Empty bag",0,center,w,21,14,ivory,nil,true)
    if filtered then
        K.bevelBtn(p,6,center+29,w-12,math.min(h*.18,28),"Clear filters","dark",clear)
    else
        label(p,"Roll to collect your first item",4,center+25,w-8,30,10.5,soft)
    end
end
return table.freeze(B)