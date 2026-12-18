-- RPWork (client): the job mini-games. Press E at a work station of your job's room, pick a recipe, and work the real piece on
-- the anvil or the bench, seen over your shoulder: no button panel, the piece itself shows what to do.
--   Blacksmith: Heat (hold to blow the bellows, let go when the steel glows the asked colour), Hammer (strike as each ring closes on
--   its glowing spot), Sharpen (hold on a dull stretch of the edge until it shines, not longer or it loses its temper).
--   Armourer: Shape (beat each dent out as its ring closes), Rivet (click the glowing hole, then two blows in time), Polish (hold
--   and rub the tarnish off).
-- Every blow goes to the server (WorkMotion), which replays it on the same puzzle (RPJobs) and pays the task (RPServer ACT.finishWork).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local PPS = game:GetService("ProximityPromptService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local lp = Players.LocalPlayer
local RP = RS:WaitForChild("RP")
local JOBS = require(RP:WaitForChild("RPJobs"))
local call = RP:WaitForChild("Call")

local GOLD, INK, DIM, BG, PANEL, EDGE = Color3.fromHex("f4d27a"), Color3.fromHex("eadfc4"), Color3.fromHex("9a8f7a"), Color3.fromHex("14110d"), Color3.fromHex("231d16"), Color3.fromHex("c9a24a")
local GOOD, BAD = Color3.fromHex("7bd36a"), Color3.fromHex("e0604a")

local gui = Instance.new("ScreenGui")
gui.Name = "RPWork"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 25; gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")
local scale = Instance.new("UIScale")
local function rescale() local cam = workspace.CurrentCamera; scale.Scale = math.min(1.25, cam.ViewportSize.Y / 480, cam.ViewportSize.X / 480) end
rescale()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do (o :: any)[k] = v end
	o.Parent = parent
	return o
end
local function frame(parent, x, y, w, h, col, tr) return new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or PANEL, BackgroundTransparency = tr or 0, BorderSizePixel = 0 }, parent) end
local function label(parent, text, x, y, w, h, size, col, font, align)
	return new("TextLabel", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, Text = text, TextSize = size or 16,
		TextColor3 = col or INK, Font = font or Enum.Font.Gotham, TextXAlignment = align or Enum.TextXAlignment.Center, TextWrapped = true }, parent)
end
local function button(parent, text, x, y, w, h, fn, col)
	local b = new("TextButton", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = col or Color3.fromHex("3a2f22"), BorderSizePixel = 0,
		Text = text, TextSize = 16, TextColor3 = INK, Font = Enum.Font.GothamBold, AutoButtonColor = true }, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, b)
	new("UIStroke", { Color = EDGE, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
	new("UIGradient",{Rotation=90,Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromHex("d3c4b8"))},b)
	local rim=b:FindFirstChildOfClass("UIStroke")
	b.MouseEnter:Connect(function() rim.Color=GOLD end)
	b.MouseLeave:Connect(function() rim.Color=EDGE end)
	b.Activated:Connect(fn)
	return b
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 4) }, o) end

-- a short notice under the middle of the screen
local note = label(gui, "", 0, 0, 0, 0, 18, GOLD, Enum.Font.GothamBold)
note.AnchorPoint = Vector2.new(0.5, 0.5); note.Position = UDim2.new(0.5, 0, 0.72, 0); note.Size = UDim2.new(.9,0,0,60)
note.TextStrokeTransparency = 0.3; note.Visible = false
local noteId = 0
local function notice(text, col)
	noteId += 1
	local my = noteId
	note.Text = text; note.TextColor3 = col or GOLD; note.Visible = true
	task.delay(3.5, function() if noteId == my then note.Visible = false end end)
end

local ding = new("Sound", { SoundId = "rbxassetid://9113447467", Volume = 0.12, PlaybackSpeed = 1.5 }, SoundService)
local miss = new("Sound", { SoundId = "rbxassetid://9113445305", Volume = 0.06, PlaybackSpeed = 1.8 }, SoundService)
local function blip(ok) local s = ok and ding or miss; s.TimePosition = 0; s:Play() end
-- the same two sounds, pitched for each blow: a deep clang on the anvil, a light tick on a rivet
local function clang(pitch, vol)
	local s = ding:Clone()
	s.PlaybackSpeed = pitch; s.Volume = vol or 0.14
	s.Parent = SoundService
	s:Play()
	task.delay(2, function() s:Destroy() end)
end

local Items=require(RP.RPItems)
local motion=RP:WaitForChild("WorkMotion")
local stations=workspace:WaitForChild("CastleServer"):WaitForChild("Stations")
local active={}
local session
local function burst(origin, col, n, speed, size, life, fall)
	for i=1,n do
		local p=new("Part",{Size=Vector3.one*(size or .075),Material=Enum.Material.Neon,Color=col,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,CastShadow=false,Position=origin},workspace)
		local a=math.random()*math.pi*2
		local vel=Vector3.new(math.cos(a)*speed,speed*(.8+math.random()),math.sin(a)*speed)
		task.spawn(function()
			local t=0
			while t<life do
				t+=RunService.Heartbeat:Wait()
				p.Position=origin+vel*t-Vector3.yAxis*fall*t*t
				p.Transparency=math.min(1,t/life)
			end
			p:Destroy()
		end)
	end
end
local function sparks(st,smith)
	local mode=st:GetAttribute("Activity")
	if mode=="polish" then return end
	local cooling=smith and mode=="heat" and (st:GetAttribute("Input") or 3)<3
	local origin=st.CFrame:PointToWorldSpace(smith and Vector3.new(0,.27,0) or Vector3.new(-1.28,.6,-.15))
	if cooling then burst(origin,Color3.fromRGB(193,225,244),7,1.2,.18,.36,1)
	else burst(origin,smith and Color3.fromRGB(255,173,54) or GOLD,7,3,.075,.36,14) end
end
local function watch(st)
	local function update()
		local old=active[st]
		if old then
			for _,m in pairs(old.joints) do if m.Parent then m.Transform=CFrame.identity end end
		end
		local uid=st:GetAttribute("WorkerId")
		active[st]=uid and {uid=uid,joints={},last=-10,smith=st:GetAttribute("Station")=="forge"} or nil
	end
	st:GetAttributeChangedSignal("WorkerId"):Connect(update)
	st:GetAttributeChangedSignal("Stroke"):Connect(function()
		local a=active[st]
		if a and a.uid~=lp.UserId and st:GetAttribute("Stroke") then a.last=math.max(st:GetAttribute("Stroke"),workspace:GetServerTimeNow()-.075) end
	end)
	st.Destroying:Connect(function() active[st]=nil end)
	update()
end
for _,st in stations:GetChildren() do watch(st) end
stations.ChildAdded:Connect(watch)
-- every worker's arms follow his blows, on every screen
RunService.PreSimulation:Connect(function()
	local now=workspace:GetServerTimeNow()
	for st,a in pairs(active) do
		local pl=Players:GetPlayerByUserId(a.uid)
		local char=pl and pl.Character
		if not char then continue end
		local j=a.joints
		if not j.Neck or not j.Neck.Parent then
			for _,p in char:GetDescendants() do if p:IsA("Motor6D") then j[p.Name]=p end end
		end
		local t=now-a.last
		local impact=math.clamp(math.min(t/.16,(.45-t)/.255),0,1)
		if t>=.17 and t<.5 and a.done~=a.last then
			a.done=a.last
			if a.uid~=lp.UserId and (workspace.CurrentCamera.CFrame.Position-st.Position).Magnitude<80 then sparks(st,a.smith) end
		end
		local function pose(name,angle,yaw,roll)
			local m=j[name]
			if m then
				local rot=m.C0.Rotation
				m.Transform=rot:Inverse()*CFrame.Angles(angle,yaw or 0,roll or 0)*rot
			end
		end
		local idle=math.sin(now*3)*.035*(1-impact)
		local mode=st:GetAttribute("Activity")
		local side=(st:GetAttribute("StrikeIndex") or 0)%2==0 and 1 or -1
		local tilt=.09+.09*impact
		pose("RootJoint",-tilt)
		pose("Right Hip",tilt)
		pose("Left Hip",tilt)
		pose("Neck",-.24+idle)
		local lift=(a.smith and 1.99 or 1.49)+idle-impact*(a.smith and .79 or .255)
		local assist=1.14+idle-impact*(a.smith and .09 or .28)
		local sweep,roll=0,0
		if mode=="sharpen" then
			lift=1.18+.16*impact sweep=side*.34*impact assist=1.24+.12*impact
		elseif mode=="heat" then
			lift=1.5-.46*impact sweep=.28*impact assist=1.35-.32*impact
		elseif mode=="hammer" then
			sweep=.19*side*impact lift=lift+.12*(1-impact)
		elseif mode=="rivet" then
			lift=1.76-.56*impact assist=1.12+.35*impact roll=.26*side*impact
		elseif mode=="polish" then
			lift=1.33-.19*impact sweep=.38*side*impact assist=1.36-.18*impact
		elseif mode=="shape" then
			lift=1.63-.43*impact roll=.29*impact assist=1.15
		end
		pose("Right Shoulder",lift,sweep,roll)
		-- Bring the working end of the held tool down to the actual bench.
		local shoulder=j["Right Shoulder"]
		if impact>0 and shoulder and shoulder.Part0 then
			local input=st:GetAttribute("Input") or 2
			local n=JOBS.SPOTS[mode or ""] or 5
			local at=(input-1)%n+1
			local fine=mode=="rivet" or mode=="polish" or mode=="heat" or mode=="sharpen"
			local x=a.smith and .08 or -1.28
			if mode=="sharpen" or mode=="hammer" then x+=(at-(n+1)/2)*.27 end
			if mode=="rivet" or mode=="polish" or mode=="shape" then x+=((at-1)%3-1)*.4 end
			local y=(a.smith and .4 or .71)+(fine and .1 or .42)
			local head=st.CFrame*CFrame.new(x,y,-.1)*CFrame.Angles(0,math.pi,0)*CFrame.Angles(.63,sweep*.4,roll*.5)
			local arm=head*CFrame.new(0,.78,fine and 1 or .91)
			local contact=shoulder.C0:Inverse()*shoulder.Part0.CFrame:ToObjectSpace(arm)*shoulder.C1
			shoulder.Transform=shoulder.Transform:Lerp(contact,impact*impact*(3-2*impact))
		end
		pose("Left Shoulder",assist,-sweep*.45,-roll*.5)
	end
end)

local function close()
	local s=session
	if not s then return end
	session=nil
	if s.tween then s.tween:Cancel() end
	motion:FireServer(s.id,"stop")
	for _,c in s.connections do c:Disconnect() end
	if s.stageEnd then s.stageEnd() end
	if s.scene then s.scene:Destroy() end
	for _,c in s.cleared or {} do if c[1].Parent then c[1].Transparency=c[2] end end
	for _,g in s.skins or {} do g.Enabled=true end
	scale.Parent=nil
	s.strip:Destroy()
	local cam=workspace.CurrentCamera
	cam.CameraType=s.cameraType
	cam.CFrame=s.camera
	cam.FieldOfView=s.fov
	if s.hum.Parent then
		s.hum.WalkSpeed=s.speed
		s.hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,s.jump)
	end
	if s.hud then s.hud.Enabled=s.showHUD end
	lp:SetAttribute("Working",nil)
end
local function ask(action,arg)
	local ok,r=pcall(call.InvokeServer,call,action,arg)
	return ok and r or {ok=false,msg="The castle did not answer."}
end
local function strike(s,value)
	local a=active[s.station]
	if a then a.last=workspace:GetServerTimeNow() end
	motion:FireServer(s.id,"strike",s.mode,value)
end
local function finish(s)
	s.done=true
	-- the finished piece rises from the anvil and turns once toward you
	if s.piece then
		local base=s.piece:GetPivot()
		local t0=os.clock()
		local c
		c=RunService.RenderStepped:Connect(function()
			if session~=s or not s.piece.Parent then c:Disconnect() return end
			local k=math.min(1,(os.clock()-t0)/1.1)
			local e=1-(1-k)^3
			s.piece:PivotTo(base*CFrame.new(0,.55*e,-.25*e)*CFrame.Angles(-.9*e,0,0)*CFrame.Angles(0,.5*math.sin(e*math.pi),0))
			if k>=1 then c:Disconnect() end
		end)
		burst(base.Position+Vector3.yAxis*.6,GOLD,14,1.4,.06,.8,1)
	end
	clang(.9,.16)
	task.delay(1.25,function()
		if session~=s then return end
		local result=ask("finishWork",{id=s.id})
		if session==s then
			close()
			notice(result.msg or "Try again.",result.success and GOOD or BAD)
		end
	end)
end

-- ===== the piece on the anvil or the bench (this screen only; the others see the server's simple blank) =====
local STEEL=Color3.fromHex("9aa3ad")
local HEATCOL={Color3.fromRGB(70,64,66),Color3.fromRGB(120,26,18),Color3.fromRGB(196,38,24),Color3.fromRGB(246,118,28),Color3.fromRGB(255,208,80),Color3.fromRGB(255,250,236)}
local function heatColour(h)
	h=math.clamp(h,0,5.999)
	local i=math.floor(h)
	local a=i==0 and STEEL or HEATCOL[i]
	return a:Lerp(HEATCOL[i+1],h-i)
end
-- the piece is drawn at K times the size of its plan, to the scale of the anvil and the bench
local K=1.5
local function W(s,v) return s.wp:PointToWorldSpace(v*K) end
local function piecePart(s,size,cf,col,mat,shape)
	return new("Part",{Size=size*K,CFrame=s.wp*CFrame.new(cf.Position*K)*cf.Rotation,Color=col,Material=mat or Enum.Material.Metal,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=true,CastShadow=false,
		Shape=shape or Enum.PartType.Block,TopSurface=Enum.SurfaceType.Smooth,BottomSurface=Enum.SurfaceType.Smooth},s.piece)
end
local DISC=CFrame.Angles(0,0,math.pi/2) -- a cylinder lying flat
local function buildBlade(s)
	s.sec,s.edge={},{}
	for i=1,6 do
		local x=-.75+(i-1)*.27
		local p=piecePart(s,Vector3.new(.27,.06,.2),CFrame.new(x,.03,.02),STEEL)
		p:SetAttribute("Sec",i)
		s.sec[i]=p
		local e=piecePart(s,Vector3.new(.27,.035,.06),CFrame.new(x,.025,-.11),Color3.fromHex("4a4f57"))
		e:SetAttribute("Sec",i)
		s.edge[i]=e
	end
	piecePart(s,Vector3.new(.22,.05,.16),CFrame.new(.72,.03,-.01)*CFrame.Angles(0,.5,0),STEEL) -- the point
	piecePart(s,Vector3.new(.08,.08,.46),CFrame.new(-.93,.04,0),Color3.fromHex("6b5a3a"),Enum.Material.Metal) -- the guard
	piecePart(s,Vector3.new(.42,.09,.09),CFrame.new(-1.18,.045,0),Color3.fromHex("5a3a22"),Enum.Material.Wood) -- the grip
end
local function buildPlate(s)
	s.plate=piecePart(s,Vector3.new(1.3,.05,.95),CFrame.new(0,.025,0),STEEL)
	piecePart(s,Vector3.new(1.34,.04,.05),CFrame.new(0,.03,.49),Color3.fromHex("7b828c"))
	piecePart(s,Vector3.new(1.34,.04,.05),CFrame.new(0,.03,-.49),Color3.fromHex("7b828c"))
	s.spot={}
	for i=1,9 do s.spot[i]=Vector3.new(((i-1)%3-1)*.4,.05,(math.floor((i-1)/3)-1)*.28) end
	s.hole,s.holePos={},{}
	for i=1,8 do
		local pos=Vector3.new(({-.56,-.19,.19,.56})[(i-1)%4+1],.051,i<=4 and -.4 or .4)
		s.holePos[i]=pos
		local h=piecePart(s,Vector3.new(.012,.1,.1),CFrame.new(pos)*DISC,Color3.fromHex("1d1b1a"),Enum.Material.SmoothPlastic,Enum.PartType.Cylinder)
		h:SetAttribute("Hole",i)
		s.hole[i]=h
	end
end
-- a marker above a place of the piece, for the rings and the floating words
local function mark(s,pos)
	return new("Part",{Size=Vector3.one*.05,CFrame=s.wp*CFrame.new(pos*K),Transparency=1,Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false},s.scene)
end
-- a word rising from the piece: Perfect, Good, Too early...
local function pop(s,pos,text,col)
	local m=mark(s,pos)
	local b=new("BillboardGui",{Size=UDim2.fromOffset(180,40),StudsOffsetWorldSpace=Vector3.new(0,.35,0),LightInfluence=0,Adornee=m},m)
	local l=label(b,text,0,0,180,40,22,col or GOLD,Enum.Font.GothamBlack)
	l.TextStrokeTransparency=.2
	task.spawn(function()
		local t=0
		while t<.8 and m.Parent do
			t+=RunService.RenderStepped:Wait()
			b.StudsOffsetWorldSpace=Vector3.new(0,.35+t*.6,0)
			l.TextTransparency=math.max(0,(t-.45)/.35)
			l.TextStrokeTransparency=math.max(.2,(t-.45)/.35)
		end
		m:Destroy()
	end)
end
-- a closing ring over a place: the blow lands when the ring meets the gold circle
-- (the floating marks are depth-tested, held a little above the piece, rather than drawn over everything)
local function ring(s,pos,dur,colour)
	local m=mark(s,pos)
	local b=new("BillboardGui",{Size=UDim2.fromOffset(160,160),StudsOffsetWorldSpace=Vector3.new(0,.3,0),LightInfluence=0,Adornee=m},m)
	local function circle(sz,col,th)
		local f=new("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(sz,sz),BackgroundTransparency=1},b)
		corner(f,999)
		new("UIStroke",{Color=col,Thickness=th},f)
		return f
	end
	local glow=new("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(40,40),BackgroundColor3=colour or Color3.fromRGB(255,150,40),BackgroundTransparency=.45},b)
	corner(glow,999)
	circle(44,GOLD,3)
	local moving=circle(158,Color3.new(1,1,1),2)
	local r={t=0,dur=dur,m=m}
	function r.step(dt)
		r.t+=dt
		local k=math.clamp(r.t/dur,0,1.2)
		local sz=158-114*math.min(k,1)
		moving.Size=UDim2.fromOffset(sz,sz)
		moving.UIStroke.Color=k>=.85 and GOLD or Color3.new(1,1,1)
		glow.BackgroundTransparency=.45-.3*math.min(k,1)
	end
	-- how well a blow now lands: 2 perfect, 1 good, 0 missed
	function r.judge()
		local d=r.t-dur
		if math.abs(d)<=.085 then return 2 elseif math.abs(d)<=.17 then return 1 end
		return 0
	end
	function r.late() return r.t-dur>.17 end
	function r.kill() m:Destroy() end
	return r
end

-- ===== the stages =====
local MODE={}
local function pointer(s,io)
	local cam=workspace.CurrentCamera
	local ray
	if io and io.UserInputType==Enum.UserInputType.Touch then ray=cam:ScreenPointToRay(io.Position.X,io.Position.Y)
	else local m=UIS:GetMouseLocation() ray=cam:ViewportPointToRay(m.X,m.Y) end
	local rp=RaycastParams.new()
	rp.FilterType=Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances={s.piece}
	local hit=workspace:Raycast(ray.Origin,ray.Direction*30,rp)
	return hit and hit.Instance
end
local WORDS={[2]={"Perfect!",GOOD},[1]={"Good",GOLD},[0]={"Missed",BAD}}

-- Heat: hold to blow the bellows; the steel goes from black to white; let go on the colour asked
function MODE.heat(s,p,api)
	local h,holding=0,false
	local fire=new("Fire",{Size=1.1,Heat=2,Color=Color3.fromRGB(255,120,30),SecondaryColor=Color3.fromRGB(255,40,10)},mark(s,Vector3.new(0,-.1,0)))
	local light=new("PointLight",{Color=Color3.fromRGB(255,140,60),Range=6,Brightness=0},s.sec[3])
	-- the colour scale of the steel, the asked colour framed in gold, a needle for the heat now
	local bar=frame(api.board,10,6,440,30,BG,.2)
	local cells={}
	for i=1,6 do
		local c=frame(bar,(i-1)*73.3,0,72,30,HEATCOL[i])
		cells[i]=c
		local l=label(c,JOBS.HEAT[i],0,0,72,30,12,i>=5 and Color3.fromHex("3a2a10") or INK,Enum.Font.GothamBold)
		l.TextStrokeTransparency=i>=5 and 1 or .6
	end
	local frameT=frame(bar,0,-3,73,36,BG,1)
	new("UIStroke",{Color=GOLD,Thickness=3},frameT)
	local needle=frame(bar,0,-6,3,42,Color3.new(1,1,1))
	label(api.board,"Hold the mouse button or Space: the bellows blow. Let go when the steel glows the colour in gold.",10,40,440,34,13,DIM)
	local function show()
		local target=p.seq[p.step]
		if target then
			frameT.Position=UDim2.fromOffset((target-1)*73.3-1,-3)
			api.hint(p.step.."/"..#p.seq.."   ·   Bring the steel to "..JOBS.HEAT[target])
		end
	end
	show()
	local function release()
		if not holding then return end
		holding=false
		if h<.7 then return end
		local band=math.clamp(math.floor(h)+1,1,6)
		local target=p.seq[p.step]
		local hit=api.send(band)
		if hit==nil then return end
		if hit then
			api.pop(Vector3.new(0,.1,0),JOBS.HEAT[band].."  ·  just right",GOOD)
			clang(1.15,.12)
			h=.4
		elseif band>target then
			api.pop(Vector3.new(0,.1,0),"Too hot! The steel burns",BAD)
			burst(s.wp.Position+Vector3.yAxis*.15,Color3.fromRGB(255,240,200),12,2,.05,.5,6)
			h=1.6
		else
			api.pop(Vector3.new(0,.1,0),"Not hot enough",DIM)
		end
		show()
	end
	api.press=function() holding=true end
	api.release=release
	api.update=function(dt)
		if holding then h=math.min(5.999,h+dt*(1.0+.12*p.tier)) else h=math.max(0,h-dt*.3) end
		if holding and h>=5.99 then release() end
		local col=heatColour(h)
		for i=1,6 do s.sec[i].Color=col; s.sec[i].Material=h>2.4 and Enum.Material.Neon or Enum.Material.Metal; s.edge[i].Color=col:Lerp(Color3.new(0,0,0),.15) end
		fire.Size=holding and 2.2 or 1.1
		fire.Heat=holding and 6 or 2
		light.Brightness=h/6*3
		needle.Position=UDim2.fromOffset(math.clamp(h/6*440,0,437),-6)
	end
	return function() fire.Parent:Destroy(); light:Destroy() end
end

-- the rhythm stages: a ring closes on one place after another; a blow anywhere lands on it
local function rhythm(s,p,api,n,spotPos,onBlow,dur,gap)
	local r,wait=nil,.6
	local function blow(q)
		local at=p.seq[p.step]
		local k=q>0 and at or at+n
		r.kill(); r=nil
		local hit=api.send(k)
		if hit==nil then return end
		api.pop(spotPos(at),WORDS[q][1],WORDS[q][2])
		onBlow(at,q)
		wait=gap
	end
	api.press=function() if r then blow(r.judge()) end end
	api.update=function(dt)
		if r then
			r.step(dt)
			if r.late() then blow(0) end
		elseif not p.done then
			wait-=dt
			if wait<=0 and p.seq[p.step] then r=ring(s,spotPos(p.seq[p.step])+Vector3.new(0,.06,0),dur) end
		end
	end
	return function() if r then r.kill() end end
end

-- Hammer: the hot blade lengthens and flattens under each good blow
function MODE.hammer(s,p,api)
	local heat=3.6
	local function paint() local c=heatColour(heat) for i=1,6 do s.sec[i].Color=c; s.sec[i].Material=heat>2.4 and Enum.Material.Neon or Enum.Material.Metal end end
	paint()
	api.hint("Strike when the white ring meets the gold circle   ·   "..#p.seq.." blows")
	label(api.board,"Click, tap or press Space as each ring closes. Perfect blows draw the steel out; missed ones dent it.",10,8,440,60,14,DIM)
	local function spotPos(at) return Vector3.new(-.75+(at-1)*.27,.06,.02) end
	return rhythm(s,p,api,5,spotPos,function(at,q)
		local sec=s.sec[at]
		if q>0 then
			sec.Size=Vector3.new(math.min(.31,sec.Size.X+.008),math.max(.045,sec.Size.Y-.003),sec.Size.Z+.004)
			burst(W(s,spotPos(at)),Color3.fromRGB(255,173,54),q==2 and 10 or 6,3,.07,.4,14)
			clang(q==2 and 1.05 or .95,.16)
		else
			clang(.7,.08)
		end
		heat=math.max(1.8,heat-.12)
		paint()
		api.hint(math.min(p.step,#p.seq).."/"..#p.seq.."   ·   Strike when the white ring meets the gold circle")
	end,.95-.07*p.tier,.2)
end

-- Sharpen: hold on a dull stretch of the edge until it shines; let go in time or the steel blues and loses its temper
function MODE.sharpen(s,p,api)
	for i=1,6 do
		s.sec[i].Material=Enum.Material.Metal
		s.sec[i].Color=STEEL
		local todo=p.todo[i]
		s.edge[i].Color=todo and Color3.fromHex("4a4f57") or Color3.fromHex("e8eef5")
		s.edge[i].Reflectance=todo and 0 or .3
	end
	local prog,cur,holding,tick={},nil,false,0
	local OK1,OK2,MAX=1,1.5,1.7
	local bb=new("BillboardGui",{Size=UDim2.fromOffset(150,18),LightInfluence=0,Enabled=false,StudsOffsetWorldSpace=Vector3.new(0,.3,0)},s.scene)
	local back=frame(bb,0,0,150,18,BG,.1)
	frame(back,OK1/MAX*150,0,(OK2-OK1)/MAX*150,18,GOOD,.35)
	local fill=frame(back,0,4,0,10,GOLD)
	label(api.board,"Hold the mouse button on a dark stretch of the edge. Let go while the bar is in the green.",10,8,440,60,14,DIM)
	local function left() local n=0 for k in pairs(p.todo) do if not p.used[k] then n+=1 end end return n end
	api.hint(left().." dull stretches left   ·   Hold on the dark edge, let go in the green")
	local function done(sec,q)
		local hit=api.send(q and sec or sec+6)
		if hit==nil then return end
		local e=s.edge[sec]
		if hit then
			e.Color=Color3.fromHex("e8eef5"); e.Reflectance=.35
			api.pop(Vector3.new(-.75+(sec-1)*.27,.05,-.11),"Sharp!",GOOD)
			clang(1.6,.08)
		else
			e.Color=Color3.fromHex("4d5fc4")
			api.pop(Vector3.new(-.75+(sec-1)*.27,.05,-.11),"Overground!",BAD)
		end
		cur=nil; holding=false; bb.Enabled=false
		api.hint(left().." dull stretches left   ·   Hold on the dark edge, let go in the green")
	end
	api.press=function(io)
		local part=pointer(s,io)
		local sec=part and part:GetAttribute("Sec")
		if sec and p.todo[sec] and not p.used[sec] then cur=sec; holding=true; bb.Adornee=s.edge[sec]; bb.Enabled=true
		else api.pop(Vector3.new(0,.05,-.11),"Hold on a dark stretch",DIM) end
	end
	api.release=function()
		if not holding or not cur then return end
		holding=false
		local v=prog[cur] or 0
		if v>=OK1 then done(cur,true) else api.pop(Vector3.new(-.75+(cur-1)*.27,.05,-.11),"Not sharp yet",DIM) end
	end
	api.move=function(io)
		if not holding then return end
		local part=pointer(s,io)
		local sec=part and part:GetAttribute("Sec")
		if sec and sec~=cur and p.todo[sec] and not p.used[sec] then cur=sec; bb.Adornee=s.edge[sec] end
	end
	api.update=function(dt)
		if not (holding and cur) then return end
		local v=(prog[cur] or 0)+dt*(.85+.1*p.tier)
		prog[cur]=v
		fill.Size=UDim2.fromOffset(math.min(150,v/MAX*150),10)
		fill.BackgroundColor3=v>OK2 and BAD or v>=OK1 and GOOD or GOLD
		s.edge[cur].Color=Color3.fromHex("4a4f57"):Lerp(Color3.fromHex("e8eef5"),math.min(1,v))
		tick-=dt
		if tick<=0 then
			tick=.09
			burst(s.edge[cur].Position,Color3.fromRGB(255,190,90),3,2.2,.05,.3,10)
			clang(2.2,.025)
		end
		if v>OK2 then done(cur,false) end
	end
	return function() bb:Destroy() end
end

-- Shape: a dent appears in the plate with its ring; a blow in time beats it flat
function MODE.shape(s,p,api)
	local dent
	api.hint("Beat each dent flat when the ring meets the gold circle   ·   "..#p.seq.." dents")
	label(api.board,"Click, tap or press Space as each ring closes. A blow out of time leaves the plate marked.",10,8,440,60,14,DIM)
	local function spotPos(at) return s.spot[at] end
	local stop=rhythm(s,p,api,9,spotPos,function(at,q)
		if dent then dent:Destroy() dent=nil end
		if q>0 then
			clang(q==2 and 1.25 or 1.15,.13)
			burst(W(s,spotPos(at)),GOLD,q==2 and 8 or 5,2.2,.05,.35,12)
		else
			clang(.8,.07)
			piecePart(s,Vector3.new(.008,.12,.12),CFrame.new(spotPos(at)+Vector3.new(.05,.0,.04))*DISC,Color3.fromHex("6d737b"),Enum.Material.Metal,Enum.PartType.Cylinder)
		end
		api.hint(math.min(p.step,#p.seq).."/"..#p.seq.."   ·   Beat each dent flat when the ring meets the gold circle")
	end,1.0-.07*p.tier,.25)
	local base=api.update
	-- the dent of the place now asked, sunk in the plate
	api.update=function(dt)
		local at=p.seq[p.step]
		if at and not dent and not p.done then
			dent=piecePart(s,Vector3.new(.008,.22,.22),CFrame.new(spotPos(at))*DISC,Color3.fromHex("575d66"),Enum.Material.Metal,Enum.PartType.Cylinder)
		end
		base(dt)
	end
	return function() stop() if dent then dent:Destroy() end end
end

-- Rivet: click the glowing hole to set a rivet in it, then two blows in time close it
function MODE.rivet(s,p,api)
	local glow,r,head,blows,quality,wait=nil,nil,nil,0,2,.3
	api.hint("Click the glowing hole   ·   "..#p.seq.." rivets")
	label(api.board,"Click the hole that glows to set a rivet, then strike twice as the rings close.",10,8,440,60,14,DIM)
	local function showHole()
		local at=p.seq[p.step]
		if glow then glow:Destroy() glow=nil end
		if not at then return end
		glow=new("Highlight",{FillColor=GOLD,OutlineColor=GOLD,FillTransparency=.2,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,Adornee=s.hole[at]},s.scene)
		api.hint(p.step.."/"..#p.seq.."   ·   Click the glowing hole")
	end
	showHole()
	local function settle()
		local at=p.seq[p.step]
		local k=quality>0 and at or at+8
		local hit=api.send(k)
		if hit==nil then return end
		api.pop(s.holePos[at],hit and (quality==2 and "Tight!" or "Set") or "Loose",hit and GOOD or BAD)
		if head then head.Color=hit and Color3.fromHex("d9b25a") or Color3.fromHex("8a6a3a") end
		head=nil; blows=0; quality=2
		wait=.35
	end
	api.press=function(io)
		if r then
			local q=r.judge()
			r.kill(); r=nil
			quality=math.min(quality,q)
			blows+=1
			clang(q>0 and 1.5 or 1,.1)
			if head then head.Size=Vector3.new(head.Size.X,math.max(.05,head.Size.Y-.035),head.Size.Z) end
			if q>0 then burst(W(s,s.holePos[p.seq[p.step]]),GOLD,4,1.6,.04,.25,10) end
			if blows>=2 then settle() else wait=.12 end
			return
		end
		if head or wait>0 then return end
		local part=pointer(s,io)
		local at=p.seq[p.step]
		if not at then return end
		if part and part:GetAttribute("Hole")==at then
			if glow then glow:Destroy() glow=nil end
			head=piecePart(s,Vector3.new(.14,.12,.14),CFrame.new(s.holePos[at]+Vector3.new(0,.05,0)),Color3.fromHex("c9a24a"),Enum.Material.Metal,Enum.PartType.Ball)
			clang(2,.05)
			wait=.15
		else
			api.pop(Vector3.new(0,.06,0),"The glowing hole",DIM)
		end
	end
	api.update=function(dt)
		if r then
			r.step(dt)
			if r.late() then quality=0; blows+=1; r.kill(); r=nil; clang(.7,.05); if blows>=2 then settle() else wait=.12 end end
			return
		end
		if wait>0 then wait-=dt return end
		if head and blows<2 then r=ring(s,s.holePos[p.seq[p.step]]+Vector3.new(0,.08,0),.62-.04*p.tier,Color3.fromRGB(230,190,90))
		elseif not head and not glow and not p.done then showHole() end
	end
	return function() if glow then glow:Destroy() end if r then r.kill() end end
end

-- Polish: hold and rub over the dull tarnish until the steel shines under it
function MODE.polish(s,p,api)
	local patch,prog,at={},{},{}
	for k in pairs(p.todo) do
		local pos=Vector3.new(((k-1)%3-1)*.42,.053,k<=3 and -.22 or .22)
		at[k]=pos
		local t=piecePart(s,Vector3.new(.4,.004,.36),CFrame.new(pos),Color3.fromHex("6b5434"),Enum.Material.Slate)
		t:SetAttribute("Patch",k)
		patch[k]=t
	end
	s.plate.Reflectance=.25
	local holding,last,tick=false,nil,0
	label(api.board,"Hold the mouse button and rub back and forth over the dull patches until the steel shines.",10,8,440,60,14,DIM)
	local function left() local n=0 for k in pairs(p.todo) do if not p.used[k] then n+=1 end end return n end
	api.hint(left().." dull patches left   ·   Hold and rub")
	local function rub(io)
		local part=pointer(s,io)
		local k=part and part:GetAttribute("Patch")
		local m=io and io.UserInputType==Enum.UserInputType.Touch and Vector2.new(io.Position.X,io.Position.Y) or UIS:GetMouseLocation()
		local d=last and (m-last).Magnitude or 0
		last=m
		if not k or p.used[k] then return end
		prog[k]=(prog[k] or 0)+d/(380+45*p.tier)
		patch[k].Transparency=math.min(.9,prog[k])
		tick-=d
		if tick<=0 then tick=60; burst(patch[k].Position,Color3.new(1,1,1),2,.6,.03,.35,1) end
		if prog[k]>=1 then
			local hit=api.send(k)
			if hit==nil then return end
			patch[k]:Destroy()
			api.pop(at[k],"Shining",GOOD)
			burst(W(s,at[k]+Vector3.new(0,.05,0)),Color3.new(1,1,1),8,1,.05,.6,1)
			clang(2.4,.06)
			api.hint(left().." dull patches left   ·   Hold and rub")
		end
	end
	api.press=function(io) holding=true; last=nil; rub(io) end
	api.release=function() holding=false; last=nil end
	api.move=function(io) if holding then rub(io) end end
	return function() for _,t in pairs(patch) do t:Destroy() end end
end

local function playPuzzle(s)
	s.stage+=1
	local row=s.route[s.stage]
	local mode=row[1]
	s.mode=mode
	s.caption.Text=s.stage.."/3  ·  "..row[2].."  ·  "..s.product
	motion:FireServer(s.id,"advance",s.stage,s.recipe)
	local p=JOBS.puzzle(mode,s.seed+s.stage-1,s.tier)
	local board=frame(s.strip,0,66,460,79,BG,.1)
	new("UIStroke",{Color=EDGE,Thickness=1},board)
	for i=1,3 do frame(board,4+(i-1)*152,-4,148,3,i<=s.stage and GOLD or DIM) end
	local api={board=board}
	local ended=false
	function api.hint(t) s.hint.Text=t end
	function api.pop(pos,text,col) pop(s,pos,text,col) end
	local stop
	local function endStage()
		if ended then return end
		ended=true
		s.stageEnd=nil
		s.press,s.release,s.move,s.update=nil,nil,nil,nil
		if stop then stop() end
		board:Destroy()
	end
	s.stageEnd=endStage
	-- one blow: the same rule as the server's, then the end of the stage when the puzzle is done
	function api.send(k)
		if s.done or session~=s then return nil end
		local hit=JOBS.move(p,k)
		if hit==nil then return nil end
		strike(s,k)
		if p.done then
			if p.step<=#p.seq then
				task.defer(function() close() notice("Too many attempts. Try again.",BAD) end)
			elseif s.stage==3 then
				task.defer(function() endStage() finish(s) end)
			else
				s.hint.Text="Well done   ·   next: "..s.route[s.stage+1][2]
				task.delay(.9,function()
					if session~=s then return end
					endStage()
					playPuzzle(s)
				end)
			end
		end
		return hit
	end
	stop=MODE[mode](s,p,api)
	s.press,s.release,s.move,s.update=api.press,api.release,api.move,api.update
end

local function chooseTask(s,jb,begin)
	local panel=frame(s.strip,0,-140,460,285,BG,.04)
	panel.Name="RecipeBook"
	new("UIStroke",{Color=EDGE,Thickness=2},panel)
	frame(panel,12,42,436,1,EDGE,.46)
	frame(panel,12,83,436,1,EDGE,.46)
	corner(panel,6)
	frame(panel,0,0,460,3,EDGE)
	label(panel,"Choose a recipe",16,7,215,30,20,GOLD,Enum.Font.GothamBold,Enum.TextXAlignment.Left)
	label(panel,jb.name.."  ·  Lv. "..s.level,202,9,204,26,14,INK,Enum.Font.GothamBold,Enum.TextXAlignment.Right)
	button(panel,"X",416,7,34,32,close)
	local route=JOBS.MODES[jb.id]
	label(panel,"1  "..route[1][2].."    →    2  "..route[2][2].."    →    3  "..route[3][2],10,45,440,36,16,GOLD,Enum.Font.GothamBold)
	local rows=Items.recipes[jb.id] or {}
	local list=new("ScrollingFrame",{Name="Recipes",Position=UDim2.fromOffset(10,91),Size=UDim2.fromOffset(440,135),
		ScrollBarThickness=6,ScrollBarImageColor3=GOLD,BackgroundTransparency=1,BorderSizePixel=0,
		CanvasSize=UDim2.fromOffset(0,#rows*46),ScrollingDirection=Enum.ScrollingDirection.Y},panel)
	local sorted={}
	for i,row in ipairs(rows) do
		local id=row[1]
		local owned=s.owned[id]
		local locked=s.level<row[2]
		local progress=s.craft[id] or 0
		local rank=owned and 4 or locked and 3 or progress>0 and 1 or 2
		table.insert(sorted,{row=row,order=rank*100+i})
	end
	table.sort(sorted,function(a,b) return a.order<b.order end)
	local function pick(id,text)
		if session~=s or s.available then return end
		s.recipe=id
		s.available=true
		panel:Destroy()
		begin(text,id and Items.byId[id].name or nil)
	end
	for i,entry in ipairs(sorted) do
		local id,level,total=table.unpack(entry.row)
		local name=Items.byId[id].name
		local progress=s.craft[id] or 0
		local owned=s.owned[id]
		local locked=s.level<level
		local ready=not owned and not locked
		local y=(i-1)*46+1
		local count=progress.." / "..total
		local row
		if ready then
			row=button(list,"",2,y,425,41,function() pick(id,name.."  ·  "..count) end)
		else
			row=frame(list,2,y,425,41,PANEL)
		end
		row.Name=id
		label(row,name,11,0,177,40,15,ready and INK or DIM,Enum.Font.GothamBold,Enum.TextXAlignment.Left)
		label(row,owned and "Complete" or locked and total.." tasks" or count.." tasks",183,2,114,25,13,ready and INK or DIM)
		local track=frame(row,190,29,100,4,BG)
		frame(track,0,0,owned and 100 or math.floor(100*progress/total),4,GOOD)
		label(row,owned and "Owned" or locked and "Level "..level or progress>0 and "Continue" or "Craft",300,0,120,41,15,ready and GOLD or DIM,Enum.Font.GothamBold)
	end
	button(panel,"Regular work   ·   XP and crowns only",12,235,436,39,function() pick(nil,"Regular work") end,Color3.fromHex("303332"))
end

local function open(s,jb,st)
	local cam=workspace.CurrentCamera
	local hum=lp.Character:FindFirstChildOfClass("Humanoid")
	local smith=jb.key=="forge"
	s.start=os.clock(); s.connections={}; s.station=st
	s.cameraType=cam.CameraType; s.camera=cam.CFrame; s.fov=cam.FieldOfView
	s.hum=hum; s.speed=hum.WalkSpeed; s.jump=hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)
	-- the top of the anvil (Forge) or of the bench (Armoury), where the piece lies
	s.wp=st.CFrame*CFrame.new(smith and 0 or -1.28,smith and .06 or .54,-.08)
	s.strip=frame(gui,0,0,460,145,BG,1)
	s.strip.AnchorPoint=Vector2.new(.5,1)
	s.strip.Position=UDim2.new(.5,0,.98,0)
	scale.Parent=s.strip
	session=s
	lp:SetAttribute("Working",true)
	s.hud=lp.PlayerGui:FindFirstChild("RPHud")
	if s.hud then s.showHUD=s.hud.Enabled; s.hud.Enabled=false end
	hum.WalkSpeed=0
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
	cam.CameraType=Enum.CameraType.Scriptable
	-- first the whole station, while the recipe is chosen
	local center=st.CFrame*CFrame.new(smith and .3 or -.7,.25,-.9)
	local target=CFrame.lookAt(center:PointToWorldSpace(Vector3.new(3.8,3,5.6)),center.Position)
	s.tween=TweenService:Create(cam,TweenInfo.new(.36),{CFrame=target})
	s.tween:Play()
	-- the server's blank stays for the others; this screen draws the real piece instead
	local function hideServerPiece(d) if d:IsA("BasePart") then d.Transparency=1 end end -- a local change: the server never sets it
	local function watchPieces(f)
		for _,d in f:GetDescendants() do hideServerPiece(d) end
		table.insert(s.connections,f.DescendantAdded:Connect(hideServerPiece))
	end
	local f=st:FindFirstChild("ActiveWork")
	if f then watchPieces(f) end
	table.insert(s.connections,st.ChildAdded:Connect(function(c) if c.Name=="ActiveWork" then watchPieces(c) end end))
	chooseTask(s,jb,function(text)
		local title=label(s.strip,text,45,0,365,36,17,GOLD,Enum.Font.GothamBold)
		local plate=frame(s.strip,0,0,460,65,BG,.14)
		plate.ZIndex=0
		title.TextStrokeTransparency=.1
		title.TextScaled=true
		new("UITextSizeConstraint",{MaxTextSize=17},title)
		s.hint=label(s.strip,"",4,36,452,28,16,INK,Enum.Font.GothamBold)
		s.hint.TextStrokeTransparency=.1
		button(s.strip,"X",415,0,35,34,close)
		-- then close over the shoulder, on the piece itself
		s.scene=new("Folder",{Name="RPWorkScene"},workspace)
		s.piece=new("Model",{Name="Piece"},s.scene)
		-- the props lying on the anvil or the bench (an ingot, a hammer) step aside on this screen while the piece is worked
		-- with their pixel skins (Textures, or SurfaceGuis). A local Transparency, put back when the work ends.
		-- The room's decor does not answer spatial queries, so its parts are read one by one.
		s.cleared,s.skins={},{}
		local function clear(o) table.insert(s.cleared,{o,o.Transparency}); o.Transparency=1 end
		local room=workspace:FindFirstChild("Castle") and workspace.Castle:FindFirstChild(jb.room)
		for _,part in room and room:GetDescendants() or {} do
			if not part:IsA("BasePart") then continue end
			local l=s.wp:PointToObjectSpace(part.Position)
			if math.abs(l.X)<1.7 and math.abs(l.Z)<.9 and l.Y<1 and part.Position.Y-part.Size.Y/2>s.wp.Position.Y-.08 and part.Transparency<1 then
				clear(part)
				for _,g in part:GetChildren() do
					if g:IsA("Decal") then clear(g) end
					if g:IsA("SurfaceGui") and g.Enabled then table.insert(s.skins,g); g.Enabled=false end
				end
			end
		end
		if smith then buildBlade(s) else buildPlate(s) end
		-- across the anvil, facing the worker; else over his shoulder; else from above: the first view no wall hides
		local look=s.wp.Position+s.wp.UpVector*.1
		local rp=RaycastParams.new()
		rp.FilterType=Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances={s.scene,lp.Character,stations}
		local eye
		for _,v in {Vector3.new(.7,3.4,3.1),Vector3.new(-2.3,3.4,-2.8),Vector3.new(0,4.4,-.9)} do
			local at=s.wp:PointToWorldSpace(v)
			local d=at-look
			if not workspace:Raycast(look,d+d.Unit*.6,rp) then eye=at break end
		end
		eye=eye or s.wp:PointToWorldSpace(Vector3.new(0,4.4,-.9))
		s.tween:Cancel()
		s.tween=TweenService:Create(cam,TweenInfo.new(.5,Enum.EasingStyle.Quad),{CFrame=CFrame.lookAt(eye,look),FieldOfView=50})
		s.tween:Play()
		s.route=JOBS.MODES[jb.id]
		s.caption=title
		s.product=text
		s.stage=0
		playPuzzle(s)
	end)
	local function pressKind(io)
		return io.UserInputType==Enum.UserInputType.MouseButton1 or io.UserInputType==Enum.UserInputType.Touch or io.KeyCode==Enum.KeyCode.Space
	end
	table.insert(s.connections,hum.Died:Connect(close))
	table.insert(s.connections,UIS.InputBegan:Connect(function(io,gp)
		if gp then return end
		if io.KeyCode==Enum.KeyCode.X then close() return end
		if pressKind(io) and s.press then s.press(io) end
	end))
	table.insert(s.connections,UIS.InputEnded:Connect(function(io)
		if pressKind(io) and s.release then s.release(io) end
	end))
	table.insert(s.connections,UIS.InputChanged:Connect(function(io)
		if (io.UserInputType==Enum.UserInputType.MouseMovement or io.UserInputType==Enum.UserInputType.Touch) and s.move then s.move(io) end
	end))
	table.insert(s.connections,RunService.RenderStepped:Connect(function(dt)
		if s.update and not s.done then s.update(dt) end
	end))
	table.insert(s.connections,RunService.Heartbeat:Connect(function()
		if not s.done and os.clock()-s.start>1 and st:GetAttribute("WorkerId")~=lp.UserId then close() end
	end))
end
local pending=false
PPS.PromptTriggered:Connect(function(prompt,who)
	local st=prompt.Parent
	if who~=lp or pending or session or lp:GetAttribute("Creating") or not st or not st:GetAttribute("Station") then return end
	local jb=JOBS.byId[lp:GetAttribute("Job") or ""]
	if not jb then notice("Choose a job first: press J.") return end
	if jb.key~=st:GetAttribute("Station") then notice("Your station is in the "..jb.room..".") return end
	pending=true
	local r=ask("startWork",{station=st})
	pending=false
	if not r.ok then notice(r.msg or "Try again.",BAD) return end
	if lp:GetAttribute("Creating") then motion:FireServer(r.id,"stop") return end
	local ok,err=pcall(open,r,jb,st)
	if not ok then motion:FireServer(r.id,"stop"); close(); warn(err) end
end)
lp.CharacterRemoving:Connect(close)
