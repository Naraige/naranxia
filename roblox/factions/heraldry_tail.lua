-- Every surface big enough for it shows the drawings on twenty columns. The
-- 8 x 12 grid above stays for clothes, shields, pennons and name tags.
H.W,H.H=20,30
local quiet={gems=5,walls=5,rivets=3,wreath=6,rays=6}
local function away(x) return math.abs(x-9.5) end
local fields={
    pale=function(x) return away(x)<3.5 end,
    fess=function(_,y) return y>=11 and y<19 end,
    chevron=function(x,y) local v=y-math.floor(away(x)) return v>=12 and v<18 end,
    bend=function(x,y) return math.abs((x-9.5)*1.5-(y-14.5))<5.6 end,
    cross=function(x,y) return away(x)<2.5 or (y>=9 and y<14) end,
    bordure=function(x,y) return x<3 or x>=17 or y<3 or y>=27 end,
    quarter=function(x,y) return (x<10)==(y<15) end,
    saltire=function(x,y) return math.abs((x-9.5)*1.5-(y-14.5))<4 or math.abs((x-9.5)*1.5+(y-14.5))<4 end,
    chequy=function(x,y) return (math.floor(x/5)+math.floor(y/5))%2==0 end,
    stripes=function(x) return math.floor(x/4)%2==1 end,
    chief=function(_,y) return y<10 or (y>=11 and y<12) end,
    bars=function(_,y) return (y>=6 and y<12) or (y>=18 and y<24) end,
    doublev=function(x,y) local v=y-math.floor(away(x)) return (v>=5 and v<9) or (v>=14 and v<18) end,
}
-- digits: hexadecimal digits of one row. Without a plus sign only the left
-- half is written, the other half mirrors it.
local function bits(code,digits)
    local rows={}
    for i=1,#code,digits do rows[#rows+1]=tonumber(code:sub(i,i+digits-1),16) end
    return rows
end
-- rows: the height of the cloth. A longer cloth keeps the emblem as it is
-- and gives the added length to the field.
local function compose(id,rows)
    local motif,border=H.parts(id)
    local edge=ends[border] and bits(ends[border],3)
    local charge=charges[motif]
    local field=fields[motif]
    local whole=charge and charge:sub(1,1)=="+"
    local art=charge and bits(whole and charge:sub(2) or charge,whole and 4 or 2)
    local function trimmed(x,y)
        if not edge or x<0 or x>19 or y<0 or y>=rows then return false end
        local i=math.min(y,rows-1-y)+1
        -- Long sides repeat their last four rows.
        local row=edge[i>15 and 12+(i-12)%4 or i]
        return row~=nil and bit32.btest(row,2^(9-math.min(x,19-x)))
    end
    local function inner(x,y)
        if field then return field(x,math.max(0,(y+.5)*30/rows-.5)) end
        local row=art[y-math.floor((rows-#art)/2)+1]
        local column=x-2
        if not row or column<0 or column>15 then return false end
        if whole then return bit32.btest(row,2^(15-column)) end
        return bit32.btest(row,2^(7-math.min(column,15-column)))
    end
    local map=table.create(rows)
    for y=0,rows-1 do
        local line=table.create(20,false)
        for x=0,19 do
            if trimmed(x,y) then line[x+1]=true continue end
            if edge then
                -- One clear pixel always separates the border from the motif.
                local near=math.min(y,rows-1-y)<(quiet[border] or 0)
                for dy=-1,1 do for dx=-1,1 do near=near or trimmed(x+dx,y+dy) end end
                if near then continue end
            end
            line[x+1]=inner(x,y)
        end
        map[y+1]=line
    end
    return map
end
local maps={}
function H.art(id,rows)
    rows=rows or 30
    if not approved[id] then id="pale" end
    local key=id.."/"..rows
    local map=maps[key]
    if not map then map=compose(id,rows) maps[key]=map end
    return map
end
-- The same picture as few rectangles: {column,row,width,height}.
local pieces={}
function H.rects(id)
    if not approved[id] then id="pale" end
    if pieces[id] then return pieces[id] end
    local map=H.art(id)
    local list,open={},{}
    for y=1,30 do
        local line={}
        local x=1
        while x<=20 do
            if not map[y][x] then x+=1 continue end
            local first=x
            repeat x+=1 until x>20 or not map[y][x]
            local key=first*32+x
            local rect=open[key]
            if rect then rect[4]+=1
            else
                rect={first-1,y-1,x-first,1}
                list[#list+1]=rect
            end
            line[key]=rect
        end
        open=line
    end
    pieces[id]=list
    return list
end
-- The cloths of the hall are 20 by 40. Their last row is the fringe.
function H.cloth(target)
    for id in approved do
        target[id]=function(x,y)
            local line=H.art(id,39)[y+1]
            return line~=nil and line[x+1]==true
        end
    end
    return target
end
-- Ready-made banners: name, field, emblem colour, design.
H.houses={
    {"Lionheart","a3202a","e2b43c","royalcrown_gilt"},
    {"Ravenmoor","2a2830","e8e2cc","raven"},
    {"Winterhold","16294f","e8e2cc","frost_canton"},
    {"Dragonfire","2a2830","c8642a","wyvern_mantle"},
    {"Ironvale","8d95a5","2a2830","anvil_bands"},
    {"Goldspire","2a4aa8","e2b43c","spire_walls"},
    {"Wolfsbane","5c1626","e8e2cc","wolf_gilt"},
    {"Greenwood","2f7a3a","e2b43c","oak_wreath"},
    {"Stormguard","16294f","5aa7d6","doublev"},
    {"Sunhaven","c8642a","e8e2cc","sun_rays"},
    {"Nightfall","6a2c8a","e8e2cc","moon_dawn"},
    {"Seabreaker","1f6f72","e8e2cc","anchor_bands"},
    {"Stagmere","2f7a3a","e8e2cc","antler_canton"},
    {"Bloodthorn","a3202a","2a2830","blades_steps"},
    {"Silverkeep","2a4aa8","e8e2cc","keep_gilt"},
    {"Lilyfield","6a2c8a","e2b43c","flower_gems"},
    {"Ashen Oath","2a2830","a3202a","sword_gilt"},
    {"Skyward","5aa7d6","16294f","wings_rivets"},
    {"Templar","e8e2cc","a3202a","cross"},
    {"Red Saltire","e8e2cc","a3202a","saltire_gilt"},
    {"Harlequin","6a2c8a","e2b43c","chequy"},
    {"Old Guard","16294f","e2b43c","helm_walls"},
    {"Emberfall","5c1626","c8642a","flame_mantle"},
    {"Dunewatch","c9a06a","5c1626","tower_steps"},
}
for _,house in H.houses do assert(H.valid(house[4]),house[1]) end
return H
