-- © 2026 Naranxia • Naraige. Original code. All rights reserved.
-- Every potion of the game: what it does, how long, how it looks. Bottles
-- are kept in the profile (p.potions) and drunk from the Potions page. They
-- are found, never sold: wild bottles, rolls, quests, events, the ceremony.
local Potions={cap=99}
local function one(id,name,percent,seconds,effect,icon,colour,untilKey)
    return table.freeze({id=id,name=name,percent=percent,seconds=seconds,effect=effect,icon=icon,colour=colour,untilKey=untilKey})
end
Potions.list=table.freeze({
    one("tonic","Spiced Tea",30,600,"+%d%% Luck","spicedTea","21BC9F","TonicUntil"),
    one("cider","Apple Cider",40,600,"+%d%% crowns per roll","appleCider","EF872B","CiderUntil"),
    one("haste","Quicksilver",25,600,"Rolls %d%% faster","rapid","6FA8FF","HasteUntil"),
    one("twin","Echo Draught",20,600,"%d%% chance of an instant roll","replay","B07BFF","TwinUntil"),
    one("sage","Scholar's Brew",100,600,"+%d%% season points","season","F2C94C","SageUntil"),
    one("starlight","Starlight",50,600,"+%d%% Mythic+ odds","star","FF5C8A","StarlightUntil"),
})
Potions.byId={}
for _,p in Potions.list do Potions.byId[p.id]=p end
table.freeze(Potions.byId)

function Potions.count(p,id)
    local n=p and type(p.potions)=="table" and p.potions[id]
    if type(n)~="number" or n~=n then return 0 end
    return math.clamp(math.floor(n),0,Potions.cap)
end
-- Returns how many bottles fitted on the shelf.
function Potions.add(p,id,n)
    if not Potions.byId[id] then return 0 end
    if type(p.potions)~="table" then p.potions={} end
    local have=Potions.count(p,id)
    local now=math.min(Potions.cap,have+(n or 1))
    p.potions[id]=now
    return now-have
end
function Potions.random(rng)
    return Potions.list[rng:NextInteger(1,#Potions.list)].id
end
-- Several random bottles at once: {id=count}.
function Potions.gift(p,rng,n)
    local got={}
    for _=1,n do
        local id=Potions.random(rng)
        if Potions.add(p,id,1)>0 then got[id]=(got[id] or 0)+1 end
    end
    return got
end
function Potions.names(got)
    local parts={}
    for _,p in Potions.list do
        if got[p.id] then table.insert(parts,(got[p.id]>1 and got[p.id].."× " or "")..p.name) end
    end
    return table.concat(parts,", ")
end
-- A pixel bottle with the colour of its potion, scaled to its parent.
local art={
    "...ooooo...",
    "...okkko...",
    "....ogo....",
    "....ogo....",
    "...ogggo...",
    "..ogggggo..",
    ".ogggggggo.",
    ".obbbbbbbo.",
    "oblhllllddo",
    "ollhllllddo",
    "olllllldddo",
    ".ollllddd o",
    "..ooooooo..",
}
art[12]=".olllldddo."
function Potions.draw(parent,id,position,size,dim)
    local hex=Color3.fromHex
    local tone=hex(Potions.byId[id].colour)
    local black,white=Color3.new(),Color3.new(1,1,1)
    local ink={o=hex("0B0B10"),k=hex("A9713F"),g=hex("9FB4C4"),l=tone,b=tone:Lerp(white,.45),h=white,d=tone:Lerp(black,.28)}
    local box=Instance.new("Frame")
    box.Name="Bottle_"..id
    box.BackgroundTransparency=1
    box.Position,box.Size=position,size
    local shape=Instance.new("UIAspectRatioConstraint")
    shape.AspectRatio=11/13
    shape.Parent=box
    for y,row in art do
        local x=1
        while x<=11 do
            local c=row:sub(x,x)
            local first=x
            repeat x+=1 until x>11 or row:sub(x,x)~=c
            if ink[c] then
                local f=Instance.new("Frame")
                f.Name="Pixel"
                f.BorderSizePixel=0
                f.BackgroundColor3=dim and ink[c]:Lerp(hex("27292F"),.72) or ink[c]
                f.Position=UDim2.fromScale((first-1)/11,(y-1)/13)
                f.Size=UDim2.fromScale((x-first)/11+.004,1/13+.004)
                f.Parent=box
            end
        end
    end
    box.Parent=parent
    return box
end
return table.freeze(Potions)
