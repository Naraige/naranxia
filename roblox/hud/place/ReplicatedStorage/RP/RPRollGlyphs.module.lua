-- The icons of the roll button. The die never leaves its place, except for the
-- bag when there is no room left; the two signs hang on its corners.
local UI=require(script.Parent.RPRobloxUI)
local Glyphs={}
local function icon(host,id,name)
    local i=UI.icon(host,id,0,0,26)
    i.Name=name
    i.Size=UDim2.fromScale(1,1)
    i.ZIndex=host.ZIndex
    return i
end
local Die={}
Die.__index=Die
function Die:update(full)
    full=full==true
    if self.full==full then return end
    self.full=full
    self.die.Visible=not full
    self.bag.Visible=full
end
function Die:tint(color)
    self.die.ImageColor3=color
    self.bag.ImageColor3=color
end
function Glyphs.die(host)
    local die=setmetatable({die=icon(host,"hudDie","Die"),bag=icon(host,"bag","Bag")},Die)
    die:update(false)
    return die
end
function Glyphs.auto(host)
    return icon(host,"sync","Auto")
end
function Glyphs.upgrades(host)
    return icon(host,"hudRise","Arrow")
end
return table.freeze(Glyphs)
