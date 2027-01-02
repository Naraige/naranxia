local S=game.StarterPlayer.StarterPlayerScripts
local RP=game.ReplicatedStorage.RP
local SV=game.ServerScriptService
local out={}
local function edit(o,list)
	local src=o.Source
	for _,p in list do
		local i,j=src:find(p[1],1,true)
		if not i then error(o.Name.." missing: "..p[1]:sub(1,120)) end
		if src:find(p[1],j+1,true) then error(o.Name.." twice: "..p[1]:sub(1,120)) end
		src=src:sub(1,i-1)..p[2]..src:sub(j+1)
	end
	local ok,err=loadstring(src)
	if not ok then error(o.Name.." compile: "..tostring(err)) end
	table.insert(out,{o,src})
end
edit(S.RPHud,{
{[====[
        lp:GetAttributeChangedSignal("Invited"):Connect(membershipChanged),
]====],[====[
        lp:GetAttributeChangedSignal("Invited"):Connect(membershipChanged),
        lp:GetAttributeChangedSignal("FactionAsks"):Connect(membershipChanged),
]====]},
{[====[
            if op=="accept" or op=="found" or op=="leaveFaction" then
]====],[====[
            if op=="accept" or op=="found" or op=="leaveFaction" or reply.joined then
]====]},
{[====[
        kick=kick,leave=leave,kickUid=pendingKick,leaving=pendingLeave,
]====],[====[
        kick=kick,leave=leave,kickUid=pendingKick,leaving=pendingLeave,redraw=draw,
        reset=function() if not sending then bannerEdit=nil draw() end end,
]====]},
{[====[
lp:GetAttributeChangedSignal("Income"):Connect(function()]====],[====[
lp:GetAttributeChangedSignal("FactionAsk"):Connect(function()
	local n = tostring(lp:GetAttribute("FactionAsk") or ""):match("^(.*)|[%d%.]+$")
	if n then crier(n.." asks to join · Answer in Faction.",10) end
end)
lp:GetAttributeChangedSignal("Income"):Connect(function()]====]},
})
edit(RP.RPMenuShell,{
{[====[
link.id=="faction" and player and player:GetAttribute("Invited")]====],[====[
link.id=="faction" and player and (player:GetAttribute("Invited") or (player:GetAttribute("FactionAsks") or 0)>0)]====]},
})
edit(RP.RPRooms,{
{[====[
M.bannerPatterns = require(script.Parent.RPHeraldry).extend(BPAT,20,40)]====],[====[
M.bannerPatterns = require(script.Parent.RPHeraldry).cloth(BPAT)]====]},
})
edit(RP.RPBoards,{
{[====[
	local patterns=require(script.Parent.RPHeraldry).grid
	local paint=patterns[row.pat] or patterns.pale
	for y=0,11 do
		local x=0
		while x<8 do
			if not paint(x,y) then x+=1 continue end
			local first=x
			repeat x+=1 until x>=8 or not paint(x,y)
			local part=Instance.new("Frame")
			part.BorderSizePixel=0 part.BackgroundColor3=ink
			part.Position=UDim2.fromScale(first/8,y/12)
			part.Size=UDim2.fromScale((x-first)/8,1/12)
			part.Parent=mark
		end
	end
]====],[====[
	local art=require(script.Parent.RPHeraldry)
	for _,r in art.rects(row.pat) do
		local part=Instance.new("Frame")
		part.BorderSizePixel=0 part.BackgroundColor3=ink
		part.Position=UDim2.fromScale(r[1]/art.W,r[2]/art.H)
		part.Size=UDim2.fromScale(r[3]/art.W,r[4]/art.H)
		part.Parent=mark
	end
]====]},
})
edit(RP.RPHeraldry,{
{[====[
    base.c1,base.c2,base.pat=fresh.c1,fresh.c2,fresh.pat
    return true
end
return H]====],[====[
    base.c1,base.c2,base.pat=fresh.c1,fresh.c2,fresh.pat
    return true
end
-- Emblems: sixteen columns, a few rows, the leftmost pixel first.
local charges={
    royalcrown="0101c1f3737b7f7f667f007f7f",keep="010101036b6b6a7e7e6f6f6f6c7c7c7c7c7c",
    tower="0d0d0f0f0f0f07070706060607070706061f1f1f",pine="01010307070307070f1f070f1f1f3f3f010101",
    lotus="0101030b0f5f5f6f7f3f1f001f",star="0101111f0f0f7f7f0f0f1f190101",gem="1f36667f7f6733130b0f07030101",
    sun="0101011833070fefef0f073318010101",chalice="3f3f303f3f3f1f1f0f0f07010301010f0f0f",
    flower="010101133b7b7f6f6f6f0f0f0f0d0b1b0b01",wings="10797d7fffffffefef879b1f03030304",
    antler="606828f87a1e0e070f07050303030301",lance="010303070707030301073f3f1f3f0101010101",
    sword="01030303030303030303233f3f3f0101030303",anvil="+7ffe7ffe7ffe3ffc1ff003c003c003c007e01ff81ff81ff8",
    hammer="3f7f737f7f7f7f3f0101010101010101010101",anchor="0103020203010f0f01416171f1f131393f1f0f01",
    hourglass="3f3f3f1f18180f0703010103070e1c1f1f3f3f3f",
    mountain="+020006000b00098011801fc03fc83ff87ffc7ffefffeffffffffffff",bridge="6666fffffffffc1c1c18ffff",
    arrow="010103030707070f0f1f1f3d31010307070705",
    flame="+00c000c000e000e001e001f003f013f81ffc1ffc3f7c3f3c3f3c1e1c1c381c380c300ff003c0",
    veil="7f7f49497f4949497f4949494949",moon="+0f801e003c0078007808f818f83cf818f8007c007c003f001ff80fe00100",
    lantern="0103020303070f0f0f0b0a0a0a0a0a0f1f1f1f",wolf="1030282c7f7f67777f3f0f0f060703",
    rook="191d1d1f1f1f070707070707070f0f3f3f3f3f",
    key="+03c007e007f00e700c300c300e3007f007e003c001800180018001f001f00180018001f801f80180",
    wyvern="10307071fbff7f3b7b3f3f3707010303",raven="+1e003e003b001f800ff00ff80ffc0ffe07fe07f307b8070805000100",
    harp="+003c007c00fe01ee01ee03ae07ae0eae1eae3eae3aae3aae3ffc1ff80ff0",
    oak="+03c00ff03ff87ffe7bbeffffffff7dfe3ffc1eb801800180018003c007e0",heart="3c7e67ffffff7f3f1f0f07030301",
    helm="0101070f1f1f3f3f21213f3f3f3535353d3d1d0f",frost="01050703e1397f0703ef39e103070501",
    tulip="2139393d3d3d3f1f1f0f0721313d3d3f1f0f01",chalice2="1f1f7f7f7e4e6e7f1f03010101010103070f1f1f",
    sail="+01000100014001600360077007700f780f7c1f7c1d7c01807ffe3ffc1ffc1ff8",
    comet="+0020003000fc01fc06f81cf831f842c8044008801180210042000200",blades="4060f0783c1e0f0703476f3e3c7ce040",
    horn="+0006000e001e603e73fe7bfe7bfc3bf83bf01bc018001800",spade="010307070f1f3f7f7f7f3d01030307",
    helmwing="80c0e17177773f3f080f0e0e0e0e06",eye="01111800030f3c79fb793c1e07",
    well="0f1f11111111078701017f7f7f3f03030f1f",spire="010101030333337a7a7a7b4b4b4b7e7e7e7e7e",
    scroll="+3ff87ff87ff83ff81ff818181ff81ff818181ff81ff818781ff81ffc1ffe1ffe1ffe1ffe",
}
local ends={
    gilt="0001ff1ff100100100100100100100100100100100100",
    canton="3f03e03c0380300200",
    dawn="3ff01f01700b007001",
    bands="0003ff3ff0003ff",
    gems="0000841ce084",
    walls="3ff3ff333333",
    rivets="000199199000000180180000000180180000000180180",
    wreath="1241241ff092092",
    steps="3ff0ff03f00f003",
    rays="36d36d36d249249",
    mantle="3ff3ff3ff1fe1fe078",
}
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
return H]====]},
})
for _,e in out do e[1].Source=e[2] end
local r={} for _,e in out do table.insert(r,e[1].Name.." "..#e[2]) end return table.concat(r,"\n")