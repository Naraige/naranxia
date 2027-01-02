-- The icon of each page. The painted illustrations gave way to the line
-- icons of the Roblox menu (RPRobloxUI); callers keep the same functions.
local UI=require(script.Parent.RPRobloxUI)
-- RPVector lends its stroke drawings to RPRobloxUI.
require(script.Parent.RPVector)
local Book={}
local aliases={visor="character",rolls="upgrades",badge_coin="coin",badge_crown="crown",badge_cuirass="cuirass",badge_rolls="rolls",
    badge_drawSword="drawSword",badge_clover="clover",badge_padlock="padlock",badge_star="star",badge_visor="visor",badge_shield="shield",
    badge_faction="faction",badge_glass="glass",badge_friends="friends",badge_ranking="ranking",badge_bow="bow"}
-- One neutral accent: the pages no longer have a colour each.
function Book.tint()
    return UI.color.line
end
function Book.art() return nil end
-- x, y and size in pixels of the parent.
function Book.image(parent,id,x,y,size,color)
    return UI.icon(parent,aliases[id] or id,x,y,size,color or UI.color.text)
end
Book.draw=Book.image
return table.freeze(Book)
