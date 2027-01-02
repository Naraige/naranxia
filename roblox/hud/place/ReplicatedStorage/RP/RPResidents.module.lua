local M={}
local C=require(script.Parent.RPCastle)
local Tree=require(script.Parent.RPRollTree)
M.list={
	daily={"Quest Steward","Daily quest",C.HALL*CFrame.new(11.68,0,-54.4)*CFrame.Angles(0,math.pi,0),"leather"},
	-- The Envoy is gone: Divine drops come from the ordinary rolls. Her bay stays walled.
	divine={"Dawn Envoy","",C.HALL*CFrame.new(90.72,0,-54.4)*CFrame.Angles(0,math.pi,0)},
	tonic={"Innkeeper","",C.at("tavern",21,0,71)*CFrame.Angles(0,-math.pi/2,0)},
	cider={"Cellarer","",C.at("tavern",21,0,125)*CFrame.Angles(0,-math.pi/2,0)}
}
local function counter(folder,cf,key,title)
	local daily=key=="daily"
	local R=C.kit()
    local gold=daily and "e9bf68" or "ffd979"
	local wood=daily and "34544b" or key=="divine" and "352744" or "503529"
	local function block(x,y,z,w,h,d,col)
		local a=Instance.new("Part")
		a.Anchored=true a.CanCollide=false a.CanTouch=false a.CanQuery=false
		a.Size=Vector3.new(w,h,d) a.CFrame=cf*CFrame.new(x,y,z)
		a.Color=Color3.fromHex(col) a.Name="Counter" a.Parent=folder
		if col==wood or col=="956746" or col=="201c27" or col=="97603a" then
			local nx,ny=math.max(2,math.round(w/.16)),math.max(2,math.round(h/.16))
			local base=a.Color
			local function grain(u,v)
				local i=math.min(u,nx-1-u)
				local j=v
				if h>w then i,j=j,i end
				if col=="201c27" then
					if j%5==0 or (i+math.floor(j/5)*6)%12==0 then return base:Lerp(Color3.new(),.44) end
					return base:Lerp(Color3.fromHex("65576b"),.13+.05*(math.floor(i/12)%2))
				end
				if j%5==0 then return base:Lerp(Color3.new(),.23) end
				if (math.floor(i/4)+j*3)%7==0 then return base:Lerp(Color3.fromHex("e2be86"),.10) end
				return base
			end
			R.decal(a,"Front","Stall_"..col.."_"..nx.."_"..ny,nx,ny,grain)
		end
		return a
	end
	local half=(daily or key=="divine") and 6.4 or 5.12
	block(0,3.8,1.05,half*2,7.8,.22,"201c27")
	local desk=block(0,1.08,-1.27,half*2,2.25,1.25,wood)
	desk.CanCollide=true desk.CanQuery=true
	block(0,2.26,-1.45,half*2+.6,.27,1.63,"956746")
	block(0,1.88,-1.94,half*2,.12,.13,gold)
	for _,s in {-1,1} do
		block(s*half,3.75,-1.52,.68,7.7,.8,wood)
		for _,y in {.5,2.6,6.45} do block(s*half,y,-1.52,.88,.25,1,gold) end
		for j=0,2 do
			local x=s*(half-1.42)
			local y=2.55+j*1.35
			block(x,y,.04,2,.18,1.8,"97603a")
            for k=-1,1 do
                block(x+.52*k,y+.47,0,.4,.76,.53,k==0 and gold or j==1 and "48736e" or "893540")
            end
		end
		if daily then
			local x=s*2.88
			block(x,4.52,.68,1.67,2.38,.13,"dfc18d")
			for _,y in {3.35,5.69} do block(x,y,.51,1.97,.25,.32,"fae5b3") end
			for i=0,3 do block(x,5.18-i*.28,.58,1.13-(i%2)*.34,.095,.1,"775038") end
			block(x,3.8,.47,.42,.42,.22,"a73539")
			block(x,3.8,.32,.18,.18,.1,gold)
			for j=0,2 do
				block(s*4.62,2.49+j*.21,-1.47,1.32,.19,.78,({"872f35","245657","67412a"})[j+1])
				block(s*4.62,2.49+j*.21,-1.88,.97,.095,.05,"efd49b")
			end
			block(s*2.1,1.02,-1.93,.19,1.38,.12,gold)
		end
		local lamp=block(s*(half-.77),5.99,-1.74,.44,.74,.5,"ffdb95")
		lamp.Material=Enum.Material.Neon 
		local lx=s*(half-.77)
		block(lx,6.54,-1.74,.22,.12,.22,"403540").Name="LampHook"
		for _,dy in {-.43,.43} do
			block(lx,5.99+dy,-1.74,.58,.12,.62,"403540").Name="LampRim"
		end
		for _,dx in {-.22,.22} do
			block(lx+dx,5.99,-1.995,.06,.74,.07,gold).Name="LampRail"
		end
	end
	if daily then
		block(0,1.30,-1.99,.33,.79,.23,gold)
		block(0,.51,-1.99,.3,.3,.23,gold)
		block(0,1.65,-2.015,.43,.23,.25,gold)
	end
	block(0,7.28,-1.55,half*2+1.25,1.39,1,wood)
	block(0,8.04,-1.55,half*2+1.55,.18,1.22,gold)
	local sign=block(0,7.28,-2.1,half*2-.5,1.1,.16,"241e28")
	local g=Instance.new("SurfaceGui",sign) g.CanvasSize=Vector2.new(900,90) g.LightInfluence=0
	local l=Instance.new("TextLabel",g) l.BackgroundTransparency=1 l.Size=UDim2.fromScale(1,1)
	l.TextColor3=Color3.fromHex(gold) l.Font=Enum.Font.Arcade l.TextScaled=true Instance.new("UITextSizeConstraint",l).MaxTextSize=56 l.Text=string.upper(title)
end
-- Keep unavailable models out of the scene, including their prompts, signs,
-- lights and price boards. The client can mount them on the purchase event.
local function watch(root,player,id,models,closed,onShow)
    local shown
    local function refresh()
        local allowed=Tree.canVisit(player,id)
        if shown==allowed then return end
        local changed=shown~=nil
        shown=allowed
        if closed then closed.Parent=not allowed and root or nil end
        for _,model in models do model.Parent=allowed and root or nil end
        if changed and allowed and onShow then onShow() end
    end
    local link=player:GetAttributeChangedSignal("WorldAccess"):Connect(refresh)
    root.Destroying:Once(function()
        link:Disconnect()
        if closed and not closed.Parent then closed:Destroy() end
        for _,model in models do if not model.Parent then model:Destroy() end end
    end)
    refresh()
end

function M.hallAccess(hall,player,onShow)
    local R=C.kit()
    for _,kind in {"Merchant","Divine"} do
        local merchant=kind=="Merchant"
        local facade=hall:FindFirstChild(kind.."Facade")
        if not facade then continue end
        local models={facade}
        local actor=merchant and hall:FindFirstChild("MerchantNPC")
        if actor then table.insert(models,actor) end
        local anchor=merchant and C.MERCHANT or M.list.divine[3]*CFrame.new(0,0,10*C.P)
        -- These bays sit outside the walkable floor. Keep the same boundary
        -- on both clients so a purchase cannot open a route into the walls.
        local barrier=Instance.new("Part")
        barrier.Name="HallBoundary"
        barrier.Size=Vector3.new(124,84,C.B)*C.P
        barrier.CFrame=anchor*CFrame.new(0,42*C.P,(-30+C.B/2)*C.P)
        barrier.Transparency=1
        barrier.Anchored,barrier.CastShadow,barrier.CanTouch=true,false,false
        barrier.Parent=hall
        local closed=Instance.new("Model")
        closed.Name=kind.."Wall"
        local wall=R.frame(closed,anchor,0,0,0)
        local panel=wall.b(-62,0,-30,124,84,C.B,"stonebrick")
        local base=wall.b(-62,0,-33,124,6,3,"quartz")
        panel.CanTouch,base.CanTouch=false,false
        if merchant then
            local part=Instance.new("Part")
            part.Name="MerchantPrompt"
            part.Anchored,part.CanCollide,part.CanQuery,part.CanTouch,part.Transparency=true,false,false,false,1
            part.Size=Vector3.new(4,4,2)
            part.CFrame=anchor*CFrame.new(0,2.5,-30*C.P)
            part:SetAttribute("Merchant",true)
            local pr=Instance.new("ProximityPrompt")
            pr.ActionText="Sell items"
            pr.ObjectText="Merchant"
            pr.KeyboardKeyCode=Enum.KeyCode.E
            pr.MaxActivationDistance=10
            pr.RequiresLineOfSight=false
            pr.HoldDuration=0
            pr.Parent=part
            part.Parent=facade
            local house=hall:FindFirstChild("AuctionFacade")
            if house then
                table.insert(models,house)
                local point=Instance.new("Part")
                point.Name="AuctionPrompt"
                point.Anchored,point.CanCollide,point.CanQuery,point.CanTouch,point.Transparency=true,false,false,false,1
                point.Size=Vector3.new(2,2,1)
                point.Position=C.AUCTION_POINT
                local bid=Instance.new("ProximityPrompt")
                bid.ActionText="Browse auctions"
                bid.ObjectText="Auction House"
                bid.MaxActivationDistance=5
                bid.RequiresLineOfSight=false
                bid:SetAttribute("RoomAction","auction")
                bid.Parent=point
                point.Parent=house
            end
        end
        watch(hall,player,merchant and "merchant" or "dawn",models,closed,function()
            if actor then require(script.Parent.RPResidentMotion).start(actor) end
            local house=merchant and hall:FindFirstChild("AuctionFacade")
            if house then require(script.Parent.RPResidentMotion).start(house) end
            if onShow then onShow() end
        end)
    end
end

function M.build(parent,preview,only,viewer)
	local L=require(script.Parent.RPLooks)
	local I=require(script.Parent.RPItems)
	local Char=require(script.Parent.RPChar)
	local folder=Instance.new("Folder")
	folder.Name="CastleResidents"
	local i=0
    for index,key in {"daily","tonic","cider"} do
		if only and key~=only then continue end
		local data=M.list[key]
		local cf=only and preview or preview and preview*CFrame.new(i*5,0,0) or data[3]
		i+=1
		local look=L.default()
		look.hair=({"53372a","fff2c2","773b25","302128","a66b3c","362637","562f23","dcc57a"})[index]
		look.beard=index==3 and "full" or "none"
        -- The envoy is a court official. Keep the Angel set exclusive to gear displays and players.
        if key=="tonic" then
            look.outfit="innkeeper" look.shirt="27645e" look.trim="e5ae62"
            look.hairStyle="part" look.hair="5a3a22" look.streak="c8a060"
            look.eyes="5b9168" look.skin="d4a37c" look.expression="smile" look.stitch="leaf"
        elseif key=="cider" then
            look.outfit="baker" look.shirt="a34524" look.trim="ffd684"
            look.sex="female" look.hairStyle="sidebraid" look.hair="3a2416"
            look.jewels="gold" look.freckles=true look.eyes="bd893e"
            look.skin="b87a52" look.expression="smile" look.stitch="sun"
        end
        local m=Char.build(folder,cf,L.toChar(look,{armour=I.byId[data[4]],hideHelmet=true}))
		m.Name=key
        local shop=key=="daily"
		local tag=Instance.new("BillboardGui",m.Head)
		tag.Enabled=not shop or (preview~=nil and not only)
		tag.Size=UDim2.fromScale(5,.58) tag.StudsOffsetWorldSpace=Vector3.new(0,1.5,0)
		tag.MaxDistance=0
		local label=Instance.new("TextLabel",tag)
		label.Size=UDim2.fromScale(1,1) label.BackgroundColor3=Color3.fromHex("19152a") label.TextColor3=Color3.fromHex("ffe7ae")
		label.Font=Enum.Font.Arcade label.TextScaled=true label.Text=data[1]
		if not preview and shop then
			local pr=Instance.new("ProximityPrompt",m.Torso)
			pr:SetAttribute("Resident",key) pr.ObjectText=data[1] pr.ActionText=data[2]
			pr.HoldDuration=.4 pr.MaxActivationDistance=8 pr.RequiresLineOfSight=false
		end
	end
	folder.Parent=parent
	return folder
end
return M