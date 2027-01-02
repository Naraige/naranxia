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
    self:face(self.shown)
    self.bag.Visible=full
end
-- Which of the six faces looks up.
function Die:face(n)
    self.shown=n
    for i,f in self.faces do f.Visible=i==n and not self.full end
end
-- Degrees and size around the middle of its case. Zero and one at rest.
function Die:pose(turn,size)
    for _,f in self.faces do
        f.Rotation=turn
        f.Size=UDim2.fromScale(size,size)
    end
end
function Die:tint(color)
    for _,f in self.faces do f.ImageColor3=color end
    self.bag.ImageColor3=color
end
function Glyphs.die(host)
    local faces={}
    for n=1,6 do
        local f=icon(host,"die"..n,n==5 and "Die" or "Face"..n)
        f.AnchorPoint=Vector2.new(.5,.5)
        f.Position=UDim2.fromScale(.5,.5)
        faces[n]=f
    end
    local die=setmetatable({die=faces[5],faces=faces,shown=5,bag=icon(host,"bag","Bag")},Die)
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
