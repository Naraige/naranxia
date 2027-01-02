-- Detached HUD fixtures only. No live controls, input or render loop.
local Glyphs=require(game:GetService("ReplicatedStorage").RP.RPRollGlyphs)

local function square(side,check)
    local host=Instance.new("Frame")
    local size=UDim2.fromOffset(side,side)
    local at=UDim2.fromOffset(7,11)
    host.Size=size
    host.Position=at
    host.ZIndex=4
    local ok,reason=pcall(function()
        check(host)
        assert(host.Size==size and host.Position==at and host.ZIndex==4,"Glyph changed its host")
    end)
    host:Destroy()
    assert(ok,tostring(reason))
end

-- Only pictures: nothing in an icon may take a click, and every part grows
-- with the button that carries it.
local function passive(host)
    local all=host:GetDescendants()
    assert(#all>0,"Empty glyph")
    for _,part in all do
        if not part:IsA("GuiObject") then continue end
        assert(not part:IsA("GuiButton") and not part.Active and not part.Selectable,part.Name)
        assert(part.Position.X.Offset==0 and part.Position.Y.Offset==0)
        assert(part.Size.X.Offset==0 and part.Size.Y.Offset==0)
    end
    return all
end

return function(t)
    t.test("Roll and Upgrades are passive icons that fill small and large buttons",function()
        for _,side in {34,46,58} do
            square(side,function(host)
                local glyph=Glyphs.upgrades(host)
                assert(glyph.Parent==host and glyph:IsA("ImageLabel") and glyph.Size==UDim2.fromScale(1,1))
                passive(host)
            end)
            square(side,function(host)
                Glyphs.die(host)
                passive(host)
                assert(host.Die.Visible and not host.Bag.Visible)
                assert(host.Die.Size==UDim2.fromScale(1,1) and host.Bag.Size==UDim2.fromScale(1,1))
            end)
            square(side,function(host)
                assert(Glyphs.auto(host).Size==UDim2.fromScale(1,1))
                passive(host)
            end)
        end
    end)

    t.test("The die stays still while a roll is on its way",function()
        square(34,function(host)
            local die=Glyphs.die(host)
            local all=passive(host)
            local cube=host.Die
            local at,size=cube.Position,cube.Size
            for i=0,180 do
                die:update(false)
                assert(cube.Visible and cube.Rotation==0 and cube.Position==at and cube.Size==size)
            end
            assert(#host:GetDescendants()==#all)
            for _,part in all do assert(part:IsDescendantOf(host)) end
        end)
    end)

    t.test("A full bag takes the place of the die, and gives it back",function()
        square(58,function(host)
            local die=Glyphs.die(host)
            for _,full in {true,false,true,true,false} do
                die:update(full)
                assert(host.Bag.Visible==full and host.Die.Visible~=full)
                assert(host.Bag.Rotation==0 and host.Die.Rotation==0)
            end
        end)
    end)
end
