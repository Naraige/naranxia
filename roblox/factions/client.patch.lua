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
-- Emblems: {width,rows} on a plain cloth, then a smaller one inside a border.
-- Five hexadecimal digits are one row, the leftmost pixel first.
local charges={
    royalcrown={18,"0030000300103023c78f3c78f1e79e1fffe1fffe1fffe18cc60fffc0fffc0fffc0fffc0fffc",16,"00180001800c1830f3cf073ce07bde07ffe07ffe0666607ffe0000007ffe07ffe"},
    keep={16,"0018000180003c0003c006bd606a5606a5607e7e07e7e06ff606ff606ff606c3607c3e07c3e07c3e07c3e07c3e07c3e",16,"0018000180003c006bd606a5607e7e07e7e06ff606ff606c3607c3e07c3e07c3e07c3e"},
    tower={16,"00db000db000db000ff000ff000ff000ff0007e0007e0007e000660006600066000660007e0007e0007e0006600066001ff801ff801ff8",16,"00db000db000ff000ff000ff0007e0007e0006600066000660007e0007e0006600066001ff801ff8"},
    pine={16,"0018000180003c0003c0007e0007e0003c0007e0007e000ff001ff801ff800ff000ff001ff803ffc03ffc00180001800018000180",16,"00180003c0003c0007e0003c0007e000ff001ff8007e000ff001ff803ffc001800018000180"},
    lotus={18,"003000030000300017a0017a003ff013ff21bff61bff61dfee0fffc07ff8034b00000007ff8",16,"0018000180003c000bd000ff005ffa05ffa06ff607ffe03ffc01ff80000001ff8"},
    star={18,"003000030004308077b803ff003ff003ff01fffe1fffe03ff003ff003ff0077b8043080030000300",16,"00180001800118801ff800ff000ff007ffe07ffe00ff000ff001ff8019980018000180"},
    gem={18,"07ff807cf80cccc18cc61fffe1fffe08fc40cfcc06798037b0017a001fe000fc0007800030000300",16,"01ff80366c0666607ffe07ffe067e6033cc013c800bd000ff0007e0003c00018000180"},
    sun={18,"003000030000300020100601804fc801fe001fe039fe739fe701fe001fe004fc80631807038003000030000300",16,"00180001800018001818033cc007e000ff00eff70eff700ff0007e0033cc01818001800018000180"},
    chalice={16,"03ffc03ffc0300c03ffc03ffc03ffc03ffc01ff801ff800ff000ff0007e000180003c0003c0001800018000ff000ff000ff0",16,"03ffc0300c03ffc03ffc01ff801ff800ff0007e000180003c0003c00018000ff000ff0"},
    flower={16,"001800018000180013c8033cc07bde07ffe07ffe06ff606ff606ff600ff000ff000ff000db000db000bd001bd800bd000180",16,"0018000180013c807bde07ffe07ffe06ff606ff600ff000ff000db000bd001bd8003c000180"},
    wings={18,"0f33c1b7b61fb7e3ffff3bff73bff73bff73bff739fe720fc1237b103ff003ff0007800078000fc000840",16,"010080799e07dbe07ffe0ffff0ffff0ffff0eff70eff7087e109bd901ff8003c0003c0003c000420"},
    antler={18,"08004090240b0343f03f1f03e0ecdc07cf801ce000fc003ff001fe000b4000fc000fc000780007800078000300",16,"0600606816028140f81f07a5e01e7800e70007e000ff0007e0005a0003c0003c0003c0003c000180"},
    lance={16,"0018000180003c0007e0007e0007e0007e0003c00018000180007e003ffc03ffc01ff803ffc03ffc0018000180001800018000180",16,"00180003c0007e0007e0007e0003c000180007e003ffc01ff803ffc00180001800018000180"},
    sword={16,"0018000180003c0003c0003c0003c0003c0003c0003c0003c0003c0023c4023c403ffc03ffc03ffc0018000180003c0003c0003c0",16,"00180003c0003c0003c0003c0003c0003c0003c0023c403ffc03ffc0018000180003c0003c0"},
    anvil={18,"1fffe1fffe1fffe0fffe07ffc03ff000780007800078000fc003ff007ff807ff807ff8",16,"07ffe07ffe07ffe03ffc01ff0003c0003c0003c0007e001ff801ff801ff8"},
    hammer={16,"03ffc03ffc073ce073ce07ffe07ffe07ffe03ffc03ffc001800018000180001800018000180001800018000180001800018000180",16,"03ffc073ce07ffe07ffe07ffe03ffc001800018000180001800018000180001800018000180"},
    anchor={16,"00180003c00024000240003c0001800018000ff000ff00018004182061860718e0718e0e1870718e0318c03dbc01ff801ff800ff000180",16,"00180003c000240003c00018000ff000ff004182061860718e0e1870318c0399c01ff801ff8003c0"},
    hourglass={16,"03ffc03ffc03ffc01ff8018180181800ff000ff0007e0003c00018000180003c0007e000e7000c3001c3801ff801ff803ffc03ffc03ffc",16,"03ffc03ffc01ff80181801ff800ff0007e0003c000180007e000e7000c3001ff801ff803ffc03ffc"},
    mountain={18,"0080000c0001e00012000230002b0007f8007fd00fff80fffc1fffc1fffe3fffe3ffff3ffff3ffff",16,"002000060000b00009800118001fc003fc803ff807ffc07ffe0fffe0ffff0ffff0ffff"},
    bridge={18,"0884418cc61dcee3ffff3ffff3ffff3ffff3fcff278790303003030030303ffff3ffff",16,"06666066660ffff0ffff0ffff0ffff0fc3f01c3801c38018180ffff0ffff"},
    arrow={16,"001800018000180003c0003c0007e0007e000ff000ff000ff001ff801ff803dbc0318c0018000180003c0007e0007e0007e0005a0",16,"0018000180003c0007e0007e000ff000ff001ff801ff80399c00180003c0007e0007e0005a0"},
    flame={16,"00080000c0000c0000e0000e0001f0001f0013f001bf801ffc01ffc03f7c03f7c03f3c03e3c01c1801c3801c3800c3000ff0003c0",16,"000c0000c0000e0001e0001f0013f001ffc01ffc03f7c03f3c03e1c01c3801c3800e30007e0"},
    veil={18,"1fffe1fffe1b336133321b3361fffe1333213332133321fffe133321333213332133321132211322",16,"07ffe07ffe049920499207ffe04992049920499207ffe0499204992049920499204992"},
    moon={18,"01f0007c000f8000f0001f0001e0103e0383e07c3e0383f0101f0001f8000fc000fe0007ff001fc0",16,"00f8001e0003c0007800078080f8180f83c0f8180f80007c0007c0003f0001ff800fe000100"},
    lantern={16,"00180003c000240003c0003c0007e0007e000ff000ff000ff000bd000a5000a5000a5000a5000a5000e7000ff001ff801ff801ff8",16,"0018000240003c0003c0007e000ff000ff000bd000a5000a5000a5000a5000ff001ff801ff8"},
    wolf={18,"04008060180e01c0b0340bcf41fffe1fffe1cfce1efde1fffe0fffc03ff003ff001fe000cc000fc000780",16,"010080300c0281402c3407ffe07ffe067e6077ee07ffe03ffc00ff000ff000660007e0003c0"},
    rook={16,"0199801db801db801ff801ff801ff801ff8007e0007e0007e0007e0007e0007e0007e0007e000ff000ff003ffc03ffc03ffc",16,"01db801db801ff801ff801ff8007e0007e0007e0007e0007e000ff000ff003ffc03ffc03ffc"},
    key={16,"003c0007e0007e000e7000c3000c3000c3000e70007e0007e0003c0001800018000180001f0001f0001f00018000180001f8001f800180",16,"003c0007e000e7000c3000c3000e70007e0003c00018000180001f0001f00018000180001f800180"},
    wyvern={18,"0c00c1e01e1e31e1e31e3ffff1fffe1fffe067981e79e0fffc07ff80fffc0efdc00fc000b4000fc000fc0",16,"010080300c0700e0718e0fbdf0ffff07ffe03bdc07bde03ffc03ffc037ec007e000180003c0003c0"},
    raven={18,"07c000fe000fe0003f8003ff003ff803ffc01ffc01ffe00ffe00ff000f3000a0001a0000200",16,"01e0003e0003b0001f8000ff000ff800ffc00ffe007fe007f3007b8007080050000100"},
    harp={18,"00078000fc000fc001ec003cc007cc00f4c00f4c01d4c03d4c07d4c0f54c0f54c0f55c0fff807ff001fe0",16,"0003c0007c000fe001ee001ee003ae007ae00eae01eae03eae03aae03aae03ffc01ff800ff0"},
    oak={16,"003c000ff003ff807ffe07bbe0ffff0ffff07dfe03ffc01eb8001800018000180003c0007e0",16,"003c000ff003ff807ffe07bbe0ffff0ffff07dfe03ffc01eb8001800018000180003c0007e0"},
    heart={18,"070380fcfc18fc63ffff3ffff3ffff1fffe1fffe0fffc07ff803ff001fe000fc0007800078000300",16,"03c3c07e7e067e60ffff0ffff0ffff07ffe03ffc01ff800ff0007e0003c0003c000180"},
    helm={16,"0018000180007e000ff000ff001ff803ffc03ffc03ffc021840218403ffc03ffc03ffc035ac035ac035ac035ac03dbc03dbc01db800ff0",16,"00180003c000ff001ff801ff803ffc021840218403ffc03ffc035ac035ac035ac03dbc01db800ff0"},
    frost={18,"003000030001fe000fc0187861c30e0f33c3bff700fc000fc039fe70f33c1c30e3878700fc001fe00030000300",16,"00180005a0007e0003c00e1870399c07ffe007e0003c00eff70399c0e187003c0007e0005a000180"},
    tulip={16,"021840318c0399c03dbc03dbc03dbc03dbc03ffc01ff801ff800ff0007e0001800318c0399c03dbc03dbc01ff801ff800ff000180",16,"0318c0399c03dbc03dbc03dbc03ffc01ff800ff0001800318c03dbc03dbc01ff800ff000180"},
    chalice2={16,"01ff801ff801ff80ffff07ffe04e7204e7206e7607ffe01ff8003c0001800018000180001800018000180003c000ff001ff801ff801ff8",16,"01ff801ff80ffff07e7e04e7206e7603ffc007e000180001800018000180003c000ff001ff801ff8"},
    sail={18,"003000030000380003c0007c000fe000fe001ff001ff803ff803ffc07ffc003001fffe0fffe0fffc07ff803ff8",16,"0010000100001400016000360007700077000f7800f7c01f7c01d7c0018007ffe03ffc01ffc01ff8"},
    comet={18,"0004000060000e0007fe003fc019f8031f80e7f818798208800118002100042000860010400",16,"0002000030000fc001fc006f801cf8031f8042c8004400088001180021000420000200"},
    blades={18,"10002180063c00f1e01e0f03c0787803cf001fe000fc00078010fc219fe60fcfc078780f87c1d86e3800710002",16,"04002060060f00f0781e03c3c01e7800ff0007e0003c0047e206ff603e7c03c3c07c3e0e00704002"},
    horn={16,"000060000e0001e0603e073fe07bfe07bfc03bf803bf001bc00180001800",16,"000060000e0001e0603e073fe07bfe07bfc03bf803bf001bc00180001800"},
    spade={18,"003000078000fc000fc001fe003ff007ff80fffc1fffe1fffe1fffe0fffc07338007800078000fc000fc0",16,"00180003c0007e0007e000ff001ff803ffc07ffe07ffe07ffe03dbc00180003c0003c0007e0"},
    helmwing={18,"2000130003383071c30e1cfce1dfee0fffc0fffc0fffc0303003ff003ff003cf003cf001ce001ce000cc0",16,"080010c0030e1870718e077ee077ee03ffc03ffc0081000ff000e7000e7000e7000e7000660"},
    eye={18,"003000231006318020100030001fe003cf0078781f33e3f7bf1f7be0f03c0787803ff000780",16,"00180011880181800000003c000ff003c3c0799e0fbdf0799e03c3c01e78007e0"},
    well={16,"00e7001ff801bd801188011880118800180007e0087e100180001800018007ffe07ffe03ffc03ffc003c0003c001ff801ff8",16,"00c3001ff801188011880118800180007e0001800018007ffe07ffe03ffc003c0003c001ff8"},
    spire={16,"001800018000180003c0003c0003c0033cc0324c07a5e07a5e07a5e07bde04bd204bd204bd207ffe07e7e07e7e07e7e07e7e07e7e",16,"0018000180003c0003c0033cc0324c07a5e07bde07bde04bd204bd207e7e07e7e07e7e07e7e"},
    scroll={16,"03ff807ff807ff807ff803ff80181801ff801ff801ff80181801ff801ff80187801ff801ff801ffe01ffe01fff01ffe01ffe",16,"07ff807ff807ff80181801ff801ff80181801ff801ff80187801ffc01ffe01ffe01ffe"},
}
local ends={
    gilt="000007fffe7fffe400024000240002400024000240002400024000240002400024000240002",
    canton="fc03ff801ff000fe0007c000380001000000000000000000000000000000000000000000000",
    dawn="fffff07fe005fa002f4001f8000600000000000000000000000000000000000000000000000",
    bands="00000ffffffffff00000fffff00000000000000000000000000000000000000000000000000",
    gems="0000021084739ce210840000000000000000000000000000000000000000000000000000000",
    walls="ffffffffffccf33ccf330000000000000000000000000000000000000000000000000000000",
    rivets="000006666666666000000000060006600060000000000600066000600000000006000660006",
    wreath="49092490927fffe249242492400000000000000000000000000000000000000000000000000",
    steps="fffff3fffc0fff003fc000f0000000000000000000000000000000000000000000000000000",
    rays="db6dbdb6dbdb6db926499264900000000000000000000000000000000000000000000000000",
    mantle="fffffffffffffff7f9fe7f9fe1e078000000000000000000000000000000000000000000000",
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
local function bits(code)
    local rows={}
    for i=1,#code,5 do rows[#rows+1]=tonumber(code:sub(i,i+4),16) end
    return rows
end
-- rows: the height of the cloth. A longer cloth keeps the emblem as it is
-- and gives the added length to the field.
local function compose(id,rows)
    local motif,border=H.parts(id)
    local edge=ends[border] and bits(ends[border])
    local charge=charges[motif]
    local field=fields[motif]
    local w,art
    if charge then
        w,art=charge[edge and 3 or 1],bits(charge[edge and 4 or 2])
    end
    local function trimmed(x,y)
        if not edge or x<0 or x>19 or y<0 or y>=rows then return false end
        local row=edge[math.min(y,rows-1-y)+1]
        return row~=nil and bit32.btest(row,2^(19-x))
    end
    local function inner(x,y)
        if field then return field(x,(y+.5)*30/rows-.5) end
        local row=art[y-math.floor((rows-#art)/2)+1]
        local column=x-math.floor((20-w)/2)
        return row~=nil and column>=0 and column<w and bit32.btest(row,2^(w-1-column))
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