-- Wild bottles are collected by walking. Only a local copy moves; the server
-- keeps its original footprint, independent of animation and client settings.
local Run=game:GetService("RunService")
local Audio=game:GetService("SoundService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local Effects={}

local function sound(parent,id,volume,speed,hold)
	local group=Audio:FindFirstChild("RPEffects")
	if not group or group.Volume<=0 or not parent.Parent then return end
	local s=Instance.new("Sound")
	s.Name="PotionCue"
	s.SoundId=id
	s.Volume=volume
	s.PlaybackSpeed=speed
	s.SoundGroup=group
	s.RollOffMinDistance=6
	s.RollOffMaxDistance=24
	s.Parent=parent
	s:Play()
	task.delay(hold,function()
		if s.Parent then Tween:Create(s,TweenInfo.new(.13),{Volume=0}):Play() end
	end)
	Debris:AddItem(s,hold+.18)
end

function Effects.receipt(token,now)
	if type(token)~="string" then return end
	local kind,stamp=token:match("^(%a+)@(%d+)$")
	if not kind or not require(script.Parent:WaitForChild("RPPotions")).byId[kind] then return end
	local age=now-tonumber(stamp)
	if age>=-.3 and age<3 then return kind end
end

function Effects.pose(base,t)
	local rise=(.19+.12*math.sin(2.35*t))*math.min(1,t*3)
	return base*CFrame.new(0,rise,0)*CFrame.Angles(0,t*.63,0)
end

local function visible(player,point)
	local char=player.Character
	local root=char and char:FindFirstChild("HumanoidRootPart")
	local cam=workspace.CurrentCamera
	if not root or not cam or (point-root.Position).Magnitude>24 then return false end
	local _,onScreen=cam:WorldToViewportPoint(point)
	if not onScreen then return false end
	local params=RaycastParams.new()
	params.FilterType=Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances={char}
	params.RespectCanCollide=true
	local eye=cam.CFrame.Position
	return not workspace:Raycast(eye,point-eye,params)
end

-- Keep the two small rising motes on the bottle itself, with no light,
-- billboard or emitter. The player's particle and motion settings both apply.
local function mote(parent,color)
	local p=Instance.new("Part")
	p.Name="Fizz"
	p.Anchored=true
	p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
	p.Material=Enum.Material.SmoothPlastic
	p.Size=Vector3.one*.095
	p.Color=color
	p.Transparency=1
	p.Parent=parent
	return p
end

function Effects.bind(player,folder,tree,scene)
	scene=scene or workspace
	local links={}
	-- Each bottle on the ground has its own floating copy.
	local shown={}
	local queued,closed=false,false
	local last=player:GetAttribute("WildPotionReceipt")
	local heard={}
	local function watch(signal,fn)
		table.insert(links,signal:Connect(fn))
	end
	local function clear(model)
		local view=shown[model]
		if not view then return end
		shown[model]=nil
		if view.motion then view.motion:Disconnect() end
		if view.copy then view.copy:Destroy() end
	end
	local function clearAll()
		for model in table.clone(shown) do clear(model) end
	end
	local function quiet()
		return closed or not player:GetAttribute("CastleReady") or player:GetAttribute("Creating")
			or player:GetAttribute("TourActive") or player:GetAttribute("P_ambience")==0
	end
	local function amount()
		local char=player.Character
		return char and char:GetAttribute("Drawn") and .38 or 1
	end
	-- Both sounds belong to one successful transaction. A despawn, an
	-- unrelated purchase, or someone else's pickup is deliberately silent.
	watch(player:GetAttributeChangedSignal("WildPotionReceipt"),function()
		local token=player:GetAttribute("WildPotionReceipt")
		if token==last then return end
		last=token
		local kind=Effects.receipt(token,workspace:GetServerTimeNow())
		if not kind or quiet() then return end
		local pitch=kind=="tonic" and 1.18 or .98
		sound(Audio,"rbxasset://sounds/snap.mp3",.38*amount(),pitch,.2)
		task.delay(.105,function()
			if quiet() or token~=last then return end
			sound(Audio,"rbxasset://sounds/impact_water.mp3",.26*amount(),pitch*1.73,.27)
		end)
		task.delay(.31,function()
			if quiet() or token~=last then return end
			sound(Audio,"rbxassetid://9113447467",.19*amount(),pitch*1.6,.33)
		end)
	end)
	local function show(model)
		local core=model:FindFirstChild("Elixir")
		if not core then return end
		local expires=model:GetAttribute("ExpiresAt") or 0
		local life=expires-workspace:GetServerTimeNow()
		if life<=0 then return end
		local base=core.CFrame
		local copy=model:Clone()
		copy.Name="ElixirDisplay"
		copy.PrimaryPart=copy.Elixir
		for _,p in copy:GetChildren() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier=0
				p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
			end
		end
		local view={copy=copy}
		shown[model]=view
		copy.Parent=scene
		if not heard[model] then
			heard[model]=true
			if life>147 and not model:GetAttribute("Rain") and not quiet() and visible(player,base.Position) then
				sound(copy.Elixir,"rbxassetid://9113447467",.18*amount(),1.44,.22)
			end
		end
		if player:GetAttribute("P_rm") then return end
		local bubbles={}
		local rim=copy:FindFirstChild("Meniscus")
		if rim and player:GetAttribute("P_particles")~=false then
			for i=1,2 do bubbles[i]=mote(copy,rim.Color) end
		end
		local elapsed,budget,interval=0,0,0
		local moving=false
		view.motion=Run.Heartbeat:Connect(function(dt)
			elapsed+=dt
			budget+=dt
			if budget<interval then return end
			budget=0
			if model.Parent~=folder or elapsed>=life then clear(model) return end
			local cam=workspace.CurrentCamera
			local dist=cam and (base.Position-cam.CFrame.Position).Magnitude or math.huge
			if dist>65 or not player:GetAttribute("CastleReady") then
				if moving then
					copy:PivotTo(base)
					for _,p in bubbles do p.Transparency=1 end
					moving=false
				end
				interval=.25
				return
			end
			moving=true
			interval=dist<32 and 1/30 or 1/15
			local pose=Effects.pose(base,elapsed)
			copy:PivotTo(pose)
			for i,p in bubbles do
				local u=(elapsed*.62+i*.5)%1
				p.Transparency=dist>32 and 1 or 1-.84*math.sin(math.pi*u)
				p.CFrame=pose*CFrame.new((i==1 and 1 or -1)*(.86+.12*u),.12+u*1.35,.17)
			end
		end)
	end
	local function refresh()
		if closed then return end
		local allowed=tree.canVisit(player,"potion")
		for model in table.clone(shown) do
			if model.Parent~=folder then clear(model) end
		end
		for _,model in folder:GetChildren() do
			if model.Name~="WildPotion" then continue end
			for _,p in model:GetChildren() do
				if p:IsA("BasePart") then p.LocalTransparencyModifier=1 end
			end
			if not tree.drinks[model:GetAttribute("PotionKind")] or not (allowed or model:GetAttribute("Rain")) then clear(model)
			elseif not shown[model] then show(model) end
		end
	end
	local function change()
		if queued or closed then return end
		queued=true
		task.defer(function() queued=false refresh() end)
	end
	local function rebuild()
		clearAll()
		change()
	end
	local function stop()
		closed=true
		clearAll()
		for _,link in links do link:Disconnect() end
		table.clear(links)
	end
	watch(folder.DescendantAdded,function(obj)
		if obj:IsA("BasePart") then obj.LocalTransparencyModifier=1 end
		-- A bottle can arrive piece by piece: draw it again once it is whole.
		local model=obj:FindFirstAncestorOfClass("Model")
		if model then clear(model) end
		change()
	end)
	watch(folder.ChildRemoved,function(model)
		heard[model]=nil
		clear(model)
	end)
	watch(folder.Destroying,stop)
	watch(player:GetAttributeChangedSignal("WorldAccess"),change)
	for _,key in {"P_particles","P_rm"} do watch(player:GetAttributeChangedSignal(key),rebuild) end
	refresh()
	return stop
end
return Effects